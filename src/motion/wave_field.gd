extends RefCounted
class_name WaveField

## WaveField - an analytic water surface: a sum of Gerstner components carrying its own closed-form gradient.
##
## No grid solver: the surface is a closed-form function of position and time, exact at any point and scale, with no
## state, resolution, CFL limit or warm-up.
##
## Gerstner, not plain sine: each particle moves in a circle, which sharpens crests and flattens troughs. The
## steepness `q` in 0..1 is how far toward the cusp each component leans.
##
## A sample returns what optics needs, the surface normal, which is not simply (-dh/dx, -dh/dy, 1) because the
## horizontal displacement warps the parameter grid. In parameter space:
##
##     H(u)  = SUM a_i cos(phase_i)
##     X(u)  = u - SUM q_i a_i d_i sin(phase_i)
##     phase_i = k_i (d_i . u) + w_i t + p_i
##
## the height gradient is `G = -SUM a_i k_i sin(phase_i) d_i` and the horizontal map's Jacobian is approximated by the
## scalar `jz = 1 - SUM q_i a_i k_i cos(phase_i)`. The normal is proportional to `(-G.x, -G.y, jz)`, so a sample
## returns `Vector4(h, G.x, G.y, jz)` and the caller normalizes once. Clamp jz off zero: where it goes negative the
## surface has folded over (a breaking wave) and no normal is defined.
##
## [member steep] scales every component's q at once ("choppier") without changing an amplitude or wavelength.
##
## [method sweep] walks a row and advances each component's (sin, cos) pair by a fixed angle with the angle-addition
## identity (no trig per cell), so a grid costs two trig calls per component per row.
##
## Rings come and go: [method sweep_ring] adds one compact packet of waves ([Ring]), worked out only over the band it is in. What
## makes one, moves it on and lets it go is its owner's.

## Deep-water dispersion constant: w = sqrt(g k), so long waves travel faster than short ones and a swell and a chop
## read as one body of water.
const GRAVITY := 9.8


## One ring: a packet of waves running out from a point.
class Ring:
	extends RefCounted
	var at := Vector2.ZERO
	var radius := 0.0                    # how far its front has run
	var width := 0.1                     # half the packet's
	var height := 0.0
	var k := 1.0                         # wavenumber, TAU / wavelength
	var phase := 0.0                     # its carrier's, so far
	var q := 0.5                         # steepness, 0..1
	var carried := 0.0                   # how far the field's height carries its front
	var most := 0.0                      # the highest the field stands, what `carried` is bounded by
	var worn := 0.0                      # how hard the field's steepness wears it away


var _dx := PackedFloat32Array()      # unit direction
var _dy := PackedFloat32Array()
var _k := PackedFloat32Array()       # wavenumber, TAU / wavelength
var _om := PackedFloat32Array()      # angular frequency
var _ph := PackedFloat32Array()      # phase offset
var _amp := PackedFloat32Array()     # amplitude (the audio-driven one)
var _q := PackedFloat32Array()       # per-component steepness, 0..1
var _n := 0

## Global multiplier on every component's steepness - the "chop" knob (see the class doc).
var steep := 1.0


## Add one traveling component. [param tempo] scales the dispersion-derived frequency (real ripples on a hand-sized
## pool cross it in well under a second), so a caller slows the whole field with one number. Returns the component's
## index.
func add(angle: float, wavelength: float, amp: float, q: float, phase: float,
		tempo := 1.0) -> int:
	var k := TAU / maxf(0.0001, wavelength)
	_dx.append(cos(angle))
	_dy.append(sin(angle))
	_k.append(k)
	_om.append(sqrt(GRAVITY * k) * tempo)
	_ph.append(phase)
	_amp.append(maxf(0.0, amp))
	_q.append(clampf(q, 0.0, 1.0))
	_n += 1
	return _n - 1


func count() -> int:
	return _n


## This component's wavelength, in the same world units as its positions.
func wavelength_of(i: int) -> float:
	if i < 0 or i >= _n:
		return 0.0
	return TAU / _k[i]


## Set every amplitude at once - the per-frame audio hand-off, a packed array so it can cross a thread boundary in a
## snapshot without being duplicated.
func set_amps(a: PackedFloat32Array) -> void:
	for i in mini(_n, a.size()):
		_amp[i] = maxf(0.0, a[i])


## The surface at one point: Vector4(height, dh/dx, dh/dy, jz). The reference form of the field; filling a grid is
## [method sweep]'s job.
func sample(p: Vector2, t: float) -> Vector4:
	var h := 0.0
	var gx := 0.0
	var gy := 0.0
	var jz := 1.0
	for c in _n:
		var a := _amp[c]
		if a <= 0.000001:
			continue
		var k := _k[c]
		var dxc := _dx[c]
		var dyc := _dy[c]
		var th := k * (dxc * p.x + dyc * p.y) + _om[c] * t + _ph[c]
		var s := sin(th)
		var co := cos(th)
		h += a * co
		gx -= a * k * dxc * s
		gy -= a * k * dyc * s
		jz -= _q[c] * steep * a * k * co
	return Vector4(h, gx, gy, jz)


## Accumulate the whole field onto a regular grid of [param gw] x [param gh] nodes whose
## node (ix, iy) sits at [code]org + Vector2(ix, iy) * step[/code], row-major.
##
## Additive, and it does not clear: the caller fills hh/gx/gy with 0 and jz with 1 first, so rings and any other
## contribution stack onto the same buffers. All four arrays must already be gw*gh long.
func sweep(t: float, org: Vector2, step: float, gw: int, gh: int,
		hh: PackedFloat32Array, gx: PackedFloat32Array,
		gy: PackedFloat32Array, jz: PackedFloat32Array) -> void:
	if gw <= 0 or gh <= 0:
		return
	for c in _n:
		var a := _amp[c]
		if a <= 0.000001:
			continue
		var k := _k[c]
		var dxc := _dx[c]
		var dyc := _dy[c]
		# The phase is affine in the grid indices, so stepping one cell is stepping the phase by a constant.
		var ax := k * dxc * step
		var ay := k * dyc * step
		var base := k * (dxc * org.x + dyc * org.y) + _om[c] * t + _ph[c]
		var ca := a
		var cgx := -a * k * dxc
		var cgy := -a * k * dyc
		var cj := _q[c] * steep * a * k
		var sax := sin(ax)
		var cax := cos(ax)
		var i := 0
		for row in gh:
			var th := base + float(row) * ay
			var s := sin(th)
			var co := cos(th)
			for _col in gw:
				hh[i] += ca * co
				gx[i] += cgx * s
				gy[i] += cgy * s
				jz[i] -= cj * co
				i += 1
				# rotate (s, co) by the constant per-cell angle: no trig in here
				var s2 := s * cax + co * sax
				co = co * cax - s * sax
				s = s2


## Add one ring onto the same four buffers: call it after [method sweep], when they hold the traveling field. What moves a ring
## on is its owner's; this only evaluates it.
##
## The envelope is `(1 - u^2)^2` over u = (r - radius)/width and not a gaussian: it ends exactly (a row's spans are the packet's
## true extent) and its derivative is a polynomial (no exp()). The carrier's phase runs faster than the front, so crests appear
## at the back of the packet and die at its leading edge.
##
## It rides the field it crosses. `carried` moves its front and its carrier by the height there, so it runs ahead on a crest and
## lags in a trough (the leading term of the shallow-water celerity c = sqrt(g(d + h))). `worn` takes it away where the field is
## already steep, read off the squared gradient, so no square root enters the inner loop.
static func sweep_ring(ring: Ring, org: Vector2, step: float, gw: int, gh: int,
		hh: PackedFloat32Array, gx: PackedFloat32Array,
		gy: PackedFloat32Array, jz: PackedFloat32Array) -> void:
	if gw <= 0 or gh <= 0 or step <= 0.0 or ring.height <= 0.000001:
		return
	var a := ring.height
	var cx := ring.at.x
	var cy := ring.at.y
	var rad := ring.radius
	var wdt := maxf(0.0005, ring.width)
	var kk := ring.k
	var qk := ring.q * a * kk
	var wrp := ring.carried
	var dmp := ring.worn
	# The rows' spans are widened by as far as the field can carry the front, or the packet is clipped where it rides a crest.
	var slack := absf(wrp * ring.most)
	var r_out := rad + wdt + slack
	var r_in := rad - wdt - slack
	var iy0 := maxi(0, int(ceil((cy - r_out - org.y) / step)))
	var iy1 := mini(gh - 1, int(floor((cy + r_out - org.y) / step)))
	for iy in range(iy0, iy1 + 1):
		var dy := org.y + float(iy) * step - cy
		var d2 := r_out * r_out - dy * dy
		if d2 <= 0.0:
			continue
		var xo := sqrt(d2)
		# One span across the disc, or two across the annulus when this row clears
		# the hole in the middle. Held in locals so a row allocates nothing.
		var xa0 := cx - xo
		var xb0 := cx + xo
		var xa1 := 0.0
		var xb1 := -1.0
		if r_in > 0.0 and absf(dy) < r_in:
			var xi := sqrt(r_in * r_in - dy * dy)
			xb0 = cx - xi
			xa1 = cx + xi
			xb1 = cx + xo
		for span in 2:
			var xa := xa0 if span == 0 else xa1
			var xb := xb0 if span == 0 else xb1
			if xb < xa:
				continue
			var ix0 := maxi(0, int(ceil((xa - org.x) / step)))
			var ix1 := mini(gw - 1, int(floor((xb - org.x) / step)))
			var i := iy * gw + ix0
			for ix in range(ix0, ix1 + 1):
				var dx := org.x + float(ix) * step - cx
				var rr := sqrt(dx * dx + dy * dy)
				if rr < 0.00001:
					i += 1
					continue
				# The swell at this node (sweep() has already run): the traveling field's height and gradient, not the ring's.
				var swell := hh[i]
				var rw := rr - wrp * swell            # the front, carried by the water
				var u := (rw - rad) / wdt
				if u <= -1.0 or u >= 1.0:
					i += 1
					continue
				var b := 1.0 - u * u
				var env := b * b
				if dmp > 0.0:
					var sgx := gx[i]
					var sgy := gy[i]
					env /= 1.0 + dmp * (sgx * sgx + sgy * sgy)   # chop eats ripples
				var denv := -4.0 * u * b / wdt
				var th := kk * rw - ring.phase
				var s := sin(th)
				var co := cos(th)
				var dhdr := a * (denv * co - env * kk * s)
				hh[i] += a * env * co
				gx[i] += dx / rr * dhdr
				gy[i] += dy / rr * dhdr
				jz[i] -= qk * env * co
				i += 1

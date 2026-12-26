extends RefCounted
class_name ClearWay

## ClearWay - how steeply an eye going round a place looks down on it for nothing to be in its way: neither what it flies by nor
## what stands between it and the place. What stands is told once ([method add], [method ground]) into a round map about the
## place, each cell as high as the highest in it, its rings each as many times farther out as the last; the way is then asked at
## every place along it ([method lifts]), raised where it must be long before it gets there and let down long after, so an eye
## on it is never pushed aside and never seen to swerve.
##
##   var clear := ClearWay.new(mid, 0.001, 30.0, 46.0)    # the place, the way's nearest and farthest (m), its least steepness
##   clear.add(low, high)                                  # a box standing (m)
##   clear.lifts(241, at)                                  # `at`: (0 to 1) -> [how far off, its bearing, its steepness]
##
## What holds the place itself, and what is much nearer to it than the eye, is never in the way: it is what is looked at. Pure.
## Test: tests/geometry/clear_way_unit.gd.

const RINGS := 128
const BEARINGS := 96
## How much room the eye keeps, a share of how far off it is, less the nearer to the place a thing is (it only has to be seen
## over); how much of the way in from it is kept clear, and how far past it.
const ROOM := 0.16
const INNER := 0.5
const PAST := 1.25
## How far to either side of its way it is kept clear (degrees), and the steepest it goes.
const ASIDE := 14.0
const STEEPEST := 72.0
## How long before a rise and after it the way is raised, and how far that is smoothed, twice (shares of the way).
const EARLY := 0.07
## What is smaller than this for how far from the place it is hides nothing of it: a speck hung in the air is no tower.
const SPECK := 0.04
## ...and never for what is this many times farther out than the eye is by then, or nearer in: a way that draws out fast goes
## through many sizes in that while, and what stands at one is nothing to another.
const SIZES := 1.7
const SMOOTH := 0.03

var _mid := Vector3.ZERO
var _near := 0.001
var _by := 1.0                 # the log of how many times farther out each ring is
var _least := 0.0              # what stands lower than this for how far off it is never matters
var _tops := PackedFloat32Array()


func _init(mid: Vector3, near: float, far: float, least_steep: float) -> void:
	_mid = mid
	_near = maxf(near * 0.2, 1e-7)
	_by = log(maxf(far * 1.5, near) / _near) / RINGS
	var b := deg_to_rad(clampf(least_steep, 0.0, STEEPEST))
	_least = maxf(tan(b) - ROOM / cos(b), 0.0) / PAST
	_tops.resize(RINGS * BEARINGS)
	_tops.fill(-INF)


## A box standing from [param low] to [param high] (m).
func add(low: Vector3, high: Vector3) -> void:
	var c := (low + high) * 0.5 - _mid
	var half := Vector2(high.x - low.x, high.z - low.z).length() * 0.5
	var off := Vector2(c.x, c.z).length()
	var top := high.y - _mid.y
	# (as wide and as deep as it is, never as the round it would fit in: a long house is not in the way beside its end)
	var wx := (high.x - low.x) * 0.5
	var wz := (high.z - low.z) * 0.5
	var from_it := Vector2(maxf(absf(c.x) - wx, 0.0), maxf(absf(c.z) - wz, 0.0)).length()
	if from_it <= 0.0 or top <= from_it * _least:
		return
	var size := high - low
	if maxf(size.x, maxf(size.y, size.z)) < c.length() * SPECK:
		return
	var r0 := _ring(from_it)
	var r1 := _ring(off + half)
	if r0 >= RINGS:
		return
	var bearing := atan2(c.x, c.z)
	var wide := asin(half / off) if half < off else PI
	var b0 := floori((bearing - wide) / TAU * BEARINGS)
	var b1 := mini(floori((bearing + wide) / TAU * BEARINGS), b0 + BEARINGS - 1)
	for r in range(maxi(r0, 0), mini(r1, RINGS - 1) + 1):
		var from := _near * exp((r + 0.5) * _by)
		var cell := from * maxf(_by, TAU / BEARINGS)
		for b in range(b0, b1 + 1):
			var a := (b + 0.5) / BEARINGS * TAU
			if absf(sin(a) * from - c.x) > wx + cell or absf(cos(a) * from - c.z) > wz + cell:
				continue
			var k := r * BEARINGS + posmod(b, BEARINGS)
			_tops[k] = maxf(_tops[k], top)


## The ground, [param height] (`(x, z) -> y`, m) all round.
func ground(height: Callable) -> void:
	for r in RINGS:
		var off := _near * exp((r + 0.5) * _by)
		for b in BEARINGS:
			var a := (b + 0.5) / BEARINGS * TAU
			var y := float(height.call(_mid.x + sin(a) * off, _mid.z + cos(a) * off)) - _mid.y
			_tops[r * BEARINGS + b] = maxf(_tops[r * BEARINGS + b], y)


func _ring(off: float) -> int:
	return floori(log(maxf(off, _near) / _near) / _by)


## How steeply (degrees) an eye [param off] m from the place at bearing [param bearing] (radians: 0 its front, +z) looks down for
## nothing to be in the way, at least [param steep].
func steep_at(off: float, bearing: float, steep: float) -> float:
	var out := steep
	var aside := ceili(ASIDE / 360.0 * BEARINGS)
	var mid := floori(bearing / TAU * BEARINGS)
	for _again in 5:
		var along := off * cos(deg_to_rad(out))
		var need := out
		for r in range(maxi(_ring(along * INNER), 0), mini(_ring(along * PAST), RINGS - 1) + 1):
			var there := minf(_near * exp((r + 0.5) * _by), along)
			var room := ROOM * off * pow(there / along, 3.0)
			for b in range(mid - aside, mid + aside + 1):
				var top := _tops[r * BEARINGS + posmod(b, BEARINGS)]
				if top > -INF:
					need = maxf(need, rad_to_deg(atan2(top + room, there)))
		need = minf(need, STEEPEST)
		if need <= out + 0.1:
			break
		out = need
	return out


## How much steeper (degrees) than it says the way [param at] (0 to 1 -> `[how far off, bearing, steepness]`) goes at each of
## [param n] places evenly along it.
func lifts(n: int, at: Callable) -> PackedFloat32Array:
	var raw := PackedFloat32Array()
	var off := PackedFloat32Array()
	for k in n:
		var here: Array = at.call(float(k) / (n - 1))
		off.append(maxf(here[0], 1e-9))
		raw.append(steep_at(here[0], here[1], here[2]) - float(here[2]))
	var early := ceili(EARLY * n)
	var out := PackedFloat32Array()
	for k in n:
		var most := 0.0
		for j in range(maxi(k - early, 0), mini(k + early, n - 1) + 1):
			if absf(log(off[j] / off[k])) <= log(SIZES):
				most = maxf(most, raw[j])
		out.append(most)
	var by := ceili(SMOOTH * n)
	for _twice in 2:
		var was := out.duplicate()
		for k in n:
			var sum := 0.0
			for j in range(k - by, k + by + 1):
				sum += was[clampi(j, 0, n - 1)]
			out[k] = sum / (2 * by + 1)
	return out

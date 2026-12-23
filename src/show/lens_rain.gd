extends Node
class_name LensRain

## LensRain - the water on the glass in front of the camera, simulated: each drop a volume of water held to the glass by
## surface tension, pulled down by gravity and across by the wind, and drawn by shaders/stage_filter.gdshader as one
## water surface (drops near each other run together before they merge).
##
## A drop holds where it lands until what pulls it (gravity on its volume, the wind on its face) beats what pins it (its
## rim); a heavy one lets go, runs, wanders where the glass is dry, leans and stretches the way it goes, and leaves beads
## behind it that thin it until it stops. A drop that meets another takes it in, stretched along the way they met and
## settling round. Small ones dry away; a pinned one sags and leans with the pull before it runs.
##
## [Filters] hangs one under the stage view while Rain on the lens is on. It steps on the show's clock (or the material's
## pinned `u_frame`, for a render of one moment); a jump in the clock (a seek, a probe's pinned frame) builds the glass
## again from [constant WARM] seconds before, from the seed of that moment, so the same time shows the same drops.
##
## The wind is the Rain wind dial plus [member air]: the scene's own wind across the frame, told by the world each frame
## ([method ShowState.tell_lens]).
##
## Test: tests/show/lens_rain_unit.gd.

## The scene's wind across the picture, -1 (to the left) to 1, written by whatever plays the world's wind.
static var air := 0.0

## The step the water moves by (seconds), the most drops on the glass, and how long a jump in the clock is warmed up.
const STEP := 1.0 / 30.0
const MOST := 600
const WARM := 5.0
const WARM_STEP := 0.2
## A clock moved farther than this in one frame is a jump.
const JUMP := 0.5
## The radius (frame heights, at drop size 0.5) at which gravity alone breaks a drop free, and the most a running one runs.
const PIN := 0.017
const SPEED := 0.55
## How hard the wind pushes on a drop's face, against its pin (at a full wind, a drop this many times [constant PIN]'s
## radius is pushed loose).
const WIND := 0.9
## How fast a small drop dries (frame heights a second off its radius).
const DRY := 0.0004

var material: ShaderMaterial = null
var amount := 0.5
var size := 0.5
var rate := 0.5
var wind := 0.0
var aspect := 16.0 / 9.0

var _t := -INF
var _rng := RandomNumberGenerator.new()
var _spawn := 0.0
# one row a drop: position, velocity, radius, whether it runs, the way it is stretched, how much (merge's jiggle), age,
# its run since the last bead, and its own wander
var _p := PackedVector2Array()
var _v := PackedVector2Array()
var _r := PackedFloat32Array()
var _run := PackedByteArray()
var _axis := PackedVector2Array()
var _jig := PackedFloat32Array()
var _age := PackedFloat32Array()
var _laid := PackedFloat32Array()
var _drift := PackedFloat32Array()
var _image: Image = null
var _texture: ImageTexture = null


## Told by [method Filters.apply] what the dials say.
func dial(m: ShaderMaterial, rain: float, rain_size: float, rain_rate: float, rain_wind: float, frame: Vector2) -> void:
	material = m
	amount = rain
	size = rain_size
	rate = rain_rate
	wind = rain_wind
	aspect = frame.x / maxf(frame.y, 1.0)
	if _texture == null:
		_image = Image.create(MOST, 2, false, Image.FORMAT_RGBAF)
		_texture = ImageTexture.create_from_image(_image)
	m.set_shader_parameter("u_rain_drops", _texture)
	_write()


func _process(_delta: float) -> void:
	advance(_clock())


## The show's time, or the moment the material is pinned to.
func _clock() -> float:
	if material != null:
		var f: Variant = material.get_shader_parameter("u_frame")
		if f != null and int(f) >= 0:
			return float(f) / 24.0
	# the clock is an autoload, absent where a test runs a script alone
	var clock := get_node_or_null(^"/root/Spectrum")
	var now: Variant = clock.get("current") if clock != null else null
	return float((now as Object).get("time")) if now is Object else float(Time.get_ticks_msec()) / 1000.0


## The glass brought to show time [param t].
func advance(t: float) -> void:
	if absf(t - _t) > JUMP or t < _t:
		_clear()
		_rng.seed = hash(["lens rain", int(floor(t))])
		_t = t - WARM
		# the warm-up in coarse steps: it runs on the app's thread at a seek
		while _t + WARM_STEP <= t - STEP:
			_step(WARM_STEP)
			_t += WARM_STEP
	while _t + STEP <= t:
		_step(STEP)
		_t += STEP
	_write()


func count() -> int:
	return _p.size()


func _clear() -> void:
	_p.clear(); _v.clear(); _r.clear(); _run.clear(); _axis.clear()
	_jig.clear(); _age.clear(); _laid.clear(); _drift.clear()
	_spawn = 0.0


func _add(p: Vector2, r: float) -> void:
	if _p.size() >= MOST:
		return
	_p.append(p)
	_v.append(Vector2.ZERO)
	_r.append(r)
	_run.append(0)
	_axis.append(Vector2.DOWN)
	_jig.append(0.0)
	_age.append(0.0)
	_laid.append(0.0)
	_drift.append(_rng.randf_range(-1.0, 1.0))


func _remove(i: int) -> void:
	_p.remove_at(i); _v.remove_at(i); _r.remove_at(i); _run.remove_at(i); _axis.remove_at(i)
	_jig.remove_at(i); _age.remove_at(i); _laid.remove_at(i); _drift.remove_at(i)


func _step(dt: float) -> void:
	# harder rain is heavier drops as well as more of them
	var scale := lerpf(0.5, 1.8, size) * lerpf(0.8, 1.5, amount)
	var pin := PIN * scale
	var blow := clampf(wind + air, -1.5, 1.5)
	# landing: many fine drops, now and then a heavy one
	_spawn += dt * amount * lerpf(30.0, 120.0, rate)
	while _spawn >= 1.0:
		_spawn -= 1.0
		var u := _rng.randf()
		var r := scale * (0.007 + 0.012 * _rng.randf() + 0.03 * u * u * u)
		_add(Vector2(_rng.randf() * aspect, _rng.randf_range(-0.05, 1.0)), r)
	var i := 0
	while i < _p.size():
		var r := _r[i]
		_age[i] += dt
		_jig[i] = maxf(0.0, _jig[i] - dt * 2.5)
		# what pulls it against what pins it: gravity on its volume, the wind on its face, both against its rim
		var pull := Vector2(blow * WIND * (r / pin), (r / pin) * (r / pin))
		var over := pull.length() - 1.0
		if over > 0.0 or _run[i] == 1:
			_run[i] = 1 if over > -0.15 else 0
		var want := Vector2.ZERO
		if _run[i] == 1:
			var way := pull.normalized()
			# the glass is never clean: where it is dry the drop is turned aside, and it wanders
			var cell := Vector2i(int(_p[i].x / (r * 3.0)), int(_p[i].y / (r * 3.0)))
			var dry := (float(absi(hash([cell, _drift[i] > 0.0])) % 1000) / 500.0 - 1.0) * 0.6
			want = (way + Vector2(-way.y, way.x) * (dry + _drift[i] * 0.15)) * SPEED * sqrt(maxf(over, 0.0) + 0.05) * scale
		_v[i] = _v[i].lerp(want, clampf(dt * 8.0, 0.0, 1.0))
		var moved := _v[i] * dt
		_p[i] += moved
		var lean := _v[i] if _run[i] == 1 else pull
		if lean.length() > 1e-5 and _jig[i] < 0.2:
			_axis[i] = _axis[i].lerp(lean.normalized(), clampf(dt * 10.0, 0.0, 1.0)).normalized()
		# a running drop leaves beads behind and is thinned by them
		_laid[i] += moved.length()
		if _run[i] == 1 and _laid[i] > r * _rng.randf_range(1.2, 2.6):
			_laid[i] = 0.0
			var b := r * _rng.randf_range(0.22, 0.4)
			_r[i] = pow(maxf(r * r * r - b * b * b, 0.0), 1.0 / 3.0)
			_add(_p[i] - _axis[i] * r * 1.4, b)
		# small ones dry
		if _run[i] == 0 and _r[i] < pin * 0.7:
			_r[i] -= DRY * scale * dt * (0.5 + _age[i] * 0.1)
		if _r[i] < 0.0012 or _p[i].y > 1.0 + _r[i] * 3.0 or _p[i].x < -0.1 or _p[i].x > aspect + 0.1:
			_remove(i)
			continue
		i += 1
	_merge()


## Drops that touch become one: their water summed, at its middle, stretched along the way they met.
func _merge() -> void:
	var cell := 0.05
	var grid := {}
	for i in _p.size():
		var k := Vector2i(floori(_p[i].x / cell), floori(_p[i].y / cell))
		if not grid.has(k):
			grid[k] = PackedInt32Array()
		(grid[k] as PackedInt32Array).append(i)
	var gone := {}
	for i in _p.size():
		if gone.has(i):
			continue
		var k := Vector2i(floori(_p[i].x / cell), floori(_p[i].y / cell))
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var near: Variant = grid.get(k + Vector2i(dx, dy))
				if near == null:
					continue
				for j: int in near:
					if j <= i or gone.has(j):
						continue
					var d := _p[j] - _p[i]
					if d.length() >= (_r[i] + _r[j]) * 0.8:
						continue
					var a := _r[i] * _r[i] * _r[i]
					var b := _r[j] * _r[j] * _r[j]
					var w := b / (a + b)
					_p[i] = _p[i].lerp(_p[j], w)
					_v[i] = _v[i].lerp(_v[j], w)
					_r[i] = pow(a + b, 1.0 / 3.0)
					_run[i] = maxi(_run[i], _run[j])
					if d.length() > 1e-6:
						_axis[i] = d.normalized()
					_jig[i] = 1.0
					gone[j] = true
	var order := gone.keys()
	order.sort()
	order.reverse()
	for j: int in order:
		_remove(j)


## Each drop as the shader reads it: (x, y, radius, how full it is) over (its axis, how far it reaches ahead, behind).
func _write() -> void:
	if _image == null:
		return
	var n := mini(_p.size(), MOST)
	var data := PackedFloat32Array()
	data.resize(MOST * 2 * 4)
	for i in n:
		var r := _r[i]
		var speed := _v[i].length()
		var grow := minf(1.0, _age[i] / 0.12)
		# a pinned drop sags the way it is pulled; a running one trails a smear the way it came
		var ahead := 1.0 + _jig[i] * 0.45 + minf(speed / maxf(r, 1e-4) * 0.02, 0.5) + (0.3 if _run[i] == 0 else 0.0)
		var behind := 1.0 + _jig[i] * 0.45 + minf(speed / maxf(r, 1e-4) * 0.12, 5.0)
		var o := i * 4
		data[o] = _p[i].x
		data[o + 1] = _p[i].y
		data[o + 2] = r * (0.6 + 0.4 * grow)
		data[o + 3] = 1.0
		var o2 := (MOST + i) * 4
		data[o2] = _axis[i].x
		data[o2 + 1] = _axis[i].y
		data[o2 + 2] = ahead
		data[o2 + 3] = behind
	_image.set_data(MOST, 2, false, Image.FORMAT_RGBAF, data.to_byte_array())
	_texture.update(_image)
	if material != null:
		material.set_shader_parameter("u_rain_count", n)

extends "res://tests/probe_case.gd"

## frame_blend_check - what a frame keeps of the last one ([FrameBlend]), read off the picture: a thin white bar on black.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/render/frame_blend_check.gd 60
##
## - A still picture is the same blended or not.
## - Where the bar was a frame ago, two pixels aside, some of it is kept. Control: after a long frame, and unblended, none is.
## - Where it was before it went far off (a cut), nothing is: the last frame is held within the colors round each pixel.
## - Nudged, a slanting edge takes more shades than it does unnudged at the same size, and a still picture does not flicker: one
##   frame is the next. Control: the two frames a nudge apart, unblended, differ.

const SIZE := Vector2i(320, 180)

var _st := SubViewport.new()
var _bar := MeshInstance3D.new()


func _ready() -> void:
	_run.call_deferred()


## The stage's light at [param x], the bar moved to [param to] (pixels from the middle).
func _drawn(to: int) -> Image:
	_bar.position.x = float(to) + 0.5
	await RenderingServer.frame_post_draw
	return _st.get_texture().get_image()


func _lit(img: Image, at: int) -> float:
	return img.get_pixel(SIZE.x / 2 + at, SIZE.y / 2).get_luminance()


## How many shades [param img] holds, to a hundredth.
func _shades(img: Image) -> int:
	var seen := {}
	for y in SIZE.y:
		for x in SIZE.x:
			seen[roundi(img.get_pixel(x, y).get_luminance() * 100.0)] = true
	return seen.size()


## The furthest any pixel of [param a] is from its own in [param b].
func _apart(a: Image, b: Image) -> float:
	var most := 0.0
	for y in SIZE.y:
		for x in SIZE.x:
			most = maxf(most, absf(a.get_pixel(x, y).get_luminance() - b.get_pixel(x, y).get_luminance()))
	return most


func _choose(scale: float) -> void:
	Graphics.overrides = {"supersample": scale}
	Graphics.apply()


func _run() -> void:
	_st.size = SIZE
	_st.own_world_3d = true
	_st.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_st)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SIZE.y
	cam.position.z = 50.0
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color.BLACK
	_st.add_child(cam)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.0, 400.0, 1.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	_bar.mesh = mesh
	_st.add_child(_bar)
	Graphics.bind_stage(_st)
	FrameBlend.step_told = 1.0 / 60.0

	var ways := {}
	for scale: float in [1.5, Graphics.BLENDED[0]]:
		_choose(scale)
		for _i in 12:
			await _drawn(0)
		var held := await _drawn(0)
		var aside := await _drawn(2)
		for _i in 12:
			await _drawn(0)
		ways[scale] = {"held": held, "aside": aside, "far": await _drawn(60)}
	var plain: Dictionary = ways[1.5]
	var kept: Dictionary = ways[Graphics.BLENDED[0]]
	_ok(_lit(plain["held"], 0) > 0.9 and _lit(kept["held"], 0) > 0.9, "a bar held still is as bright blended (%.2f) as not (%.2f)"
		% [_lit(kept["held"], 0), _lit(plain["held"], 0)])
	_ok(_lit(kept["held"], 6) < 0.01, "...and the black beside it is black (%.3f)" % _lit(kept["held"], 6))
	# (beside the new frame's bar, so what was there may stay)
	_ok(_lit(kept["aside"], 0) > _lit(plain["aside"], 0) + 0.1,
		"where it was a frame ago some of it is kept (%.2f, unblended %.2f)"
		% [_lit(kept["aside"], 0), _lit(plain["aside"], 0)])
	_ok(_lit(kept["far"], 0) < 0.01, "gone far off, as at a cut, it leaves no ghost (%.3f)" % _lit(kept["far"], 0))
	FrameBlend.step_told = 1.0
	for _i in 4:
		await _drawn(0)
	var long := await _drawn(2)
	_ok(_lit(long, 0) < _lit(plain["aside"], 0) + 0.05, "control: after a long frame none is kept (%.2f)" % _lit(long, 0))
	# nudged, through an eye with perspective: the bar slanting
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 120.0
	_bar.rotation.z = 0.3
	var shades := {}
	for on: bool in [false, true]:
		Graphics.overrides = {"supersample": 1.0, "nudge": on}
		Graphics.apply()
		for _i in 6:
			await _drawn(0)
		var one := await _drawn(0)
		shades[on] = _shades(one)
		if on:
			_ok(_apart(one, await _drawn(0)) < 0.02, "nudged, a still picture does not flicker (%.3f)"
				% _apart(one, await _drawn(0)))
			Graphics._lay_blend(_st, false)
			var bare := await _drawn(0)
			_ok(_apart(bare, await _drawn(0)) > 0.1, "control: unblended, the two frames differ")
	_ok(int(shades[true]) > int(shades[false]), "nudged, an edge takes more shades (%d, else %d)" % [shades[true], shades[false]])
	Graphics.overrides = {}
	FrameBlend.step_told = -1.0
	_choose(1.0)
	Graphics.overrides = {}
	print("frame_blend_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)

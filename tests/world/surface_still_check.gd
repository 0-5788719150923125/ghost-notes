extends "res://tests/check_case.gd"

## A surface holds still as the camera drifts over it: no detail drawn in a shader is narrower than a pixel. One that is (a cliff
## in a relief, a line of no width) is caught whole by a pixel or missed, so its lines break into dashes that crawl as the camera
## moves - as if two surfaces fought for one depth, where there is one.
##
## Every top [BuiltTop] makes (each of [constant BuiltTop.TOP_KINDS], boards, tiles, each of [constant BuiltTop.PATTERNS] inlaid, each
## of [constant BuiltTop.RELIEFS]) and every layer (each of [constant BuiltTop.FABRICS], the patterns and reliefs woven) lies flat
## under a low light, seen aslant as a desk is, at each of [constant FOOTPRINTS]; the camera moves one pixel in [constant STEPS]
## steps. What is wider than a pixel comes and goes over the steps; what is not SNAPS: one step takes more than [constant SNAP] of
## all a pixel changes by. The share of the picture that snaps keeps under [constant SNAPS_MOST].
##
## A hole's edge (a lace's) has only the levels of its pixel's samples ([constant WorldStage.STAGE]'s msaa), so there a step is
## read past what one sample makes ([constant A_SAMPLE]).
##
## Two-sided: the wood with its rings' fall given no width, and the lace cut without its samples, each snap past that bound.
##
##   tests/run_quiet.sh surface_still_check
##
## A real renderer (xvfb), no window on screen.

const W := 320
const H := 240
const STEPS := 8
## How much of a centimeter a pixel covers: a desk close up at 4K, and whole at 1080p.
const FOOTPRINTS := [0.012, 0.045]
const SNAP := 0.6
## The least a pixel must change by over the steps to be read (of white).
const LEAST := 0.03
const SNAPS_MOST := 0.002
## What one sample of four makes of a pixel at most, seen from black (of white).
const A_SAMPLE := 0.45
const SAMPLED := "	ALPHA = alpha;\n	ALPHA_SCISSOR_THRESHOLD = 0.05;\n	ALPHA_ANTIALIASING_EDGE = 0.45;\n	ALPHA_TEXTURE_COORDINATE = UV;"
const FALL := "float fall = clamp(2.5 * aa / max(grain, 0.1), 0.08, 0.5);"
const COLORS := ["#c9b48a", "#5a2a1c", "#27405a"]

var _vp: SubViewport
var _cam: Camera3D
var _ground: MeshInstance3D


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_stand()
	for name: String in _surfaces():
		var mat: ShaderMaterial = _surfaces()[name]
		for cm: float in FOOTPRINTS:
			var share := await _snaps(mat, cm, A_SAMPLE if name == "plain lace" else 0.0)
			_ok(share < SNAPS_MOST, "%s holds still at %.3f cm a pixel: %.3f%% of it snaps" % [name, cm, share * 100.0])
	var wood := BuiltTop._top_material({"look": BuiltTop.DEFAULT_WOOD}, 7)
	var cliff := Shader.new()
	cliff.code = wood.shader.code.replace(FALL, "float fall = 1e-5;")
	_ok(cliff.code != wood.shader.code, "the control takes the rings' fall away")
	wood.shader = cliff
	var snapped_share := await _snaps(wood, FOOTPRINTS[1])
	_ok(snapped_share > SNAPS_MOST * 2.0, "THE CONTROL: rings that end in a cliff snap: %.3f%%" % (snapped_share * 100.0))
	var lace: ShaderMaterial = _surfaces()["plain lace"]
	var cut := Shader.new()
	cut.code = lace.shader.code.replace(", alpha_to_coverage;", ";").replace(SAMPLED,
		"	ALPHA = step(0.5, alpha);\n	ALPHA_SCISSOR_THRESHOLD = 0.5;")
	_ok(lace.shader.code.contains(SAMPLED), "the control takes the lace's samples away")
	lace.shader = cut
	var cut_share := await _snaps(lace, FOOTPRINTS[0], A_SAMPLE)
	_ok(cut_share > SNAPS_MOST * 2.0, "THE CONTROL: a lace cut a whole pixel at a time snaps: %.3f%%" % (cut_share * 100.0))
	print("surface_still_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## Every surface to look at: its name -> its material, as [BuiltTop] makes it.
func _surfaces() -> Dictionary[String, ShaderMaterial]:
	var out: Dictionary[String, ShaderMaterial] = {}
	for kind: String in BuiltTop.TOP_KINDS:
		out["a %s top" % kind] = _top({"look": {"kind": kind, "color": "#6b4a2f", "color2": "#38220f", "grain": 1.2, "wear": 0.5},
			"relief": {"kind": "natural", "depth": float(BuiltTop.TOP_DEPTH[kind])}})
	out["boards"] = _top({"look": BuiltTop.DEFAULT_WOOD, "boards": {"width": 9.0, "turn": 20.0}})
	out["tiles"] = _top({"look": {"kind": "ceramic", "color": "#8a9aa0"}, "tiles": {"size": 5.0}})
	for p: String in BuiltTop.PATTERNS:
		if p == "painting":
			continue
		var pattern := {"kind": p, "colors": COLORS, "scale": 4.0, "turn": 12.0, "count": 8.0}
		out["%s sunk in a top" % p] = _top({"look": {"kind": "stone", "color": "#8d8a84"}, "pattern": pattern,
			"relief": {"kind": "sunk", "depth": 1.0}})
		out["%s raised on cotton"
			% p] = _layer({"fabric": "cotton", "pattern": pattern, "relief": {"kind": "raised", "depth": 1.0}})
	for f: String in BuiltTop.FABRICS:
		out["plain %s" % f] = _layer({"fabric": f, "pattern": {"kind": "plain", "colors": COLORS},
			"relief": {"kind": "natural", "depth": float((BuiltTop.FABRICS[f] as Dictionary)["depth"])}})
	for r: String in ["quilted", "tufted"]:
		out["%s felt" % r] = _layer({"fabric": "felt", "pattern": {"kind": "plain", "colors": COLORS},
			"relief": {"kind": r, "depth": 3.0, "scale": 4.0}})
	return out


func _top(top: Dictionary) -> ShaderMaterial:
	return BuiltTop._top_material(top, 7)


func _layer(layer: Dictionary) -> ShaderMaterial:
	return BuiltTop._layer_material(layer, {"half": Vector2(0.4, 0.4)}, 7)


## The flat ground, the low light and the camera aslant over it.
func _stand() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(W, H)
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for key: Variant in WorldStage.STAGE:
		_vp.set(key, WorldStage.STAGE[key])
	_vp.use_debanding = false
	get_root().add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.5)
	env.ambient_light_energy = 0.3
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.near = 0.05
	_cam.far = 10.0
	_cam.environment = env
	_vp.add_child(_cam)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 2.0
	sun.basis = Basis.looking_at(Vector3(0.6, -0.5, 0.45).normalized(), Vector3.UP)
	_vp.add_child(sun)
	# a square of the surface's own space: UV in centimeters from its middle, far in from any hem (UV2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_normal(Vector3.UP)
		st.set_uv(q * 40.0)
		st.set_uv2(Vector2(20.0, 0.0))
		st.add_vertex(Vector3(q.x * 0.4, 0.0, q.y * 0.4))
	_ground = MeshInstance3D.new()
	_ground.mesh = st.commit()
	_vp.add_child(_ground)


## The share of the picture of [param mat], [param cm] of it to a pixel, that snaps as the camera moves a pixel aslant, by more
## than [param least] in one step.
func _snaps(mat: ShaderMaterial, cm: float, least := 0.0) -> float:
	_ground.material_override = mat
	_cam.size = cm * 0.01 * H
	var view := Basis.looking_at(Vector3(0.0, -0.64, -0.77), Vector3.UP)
	var pixel := cm * 0.01
	var lows := PackedFloat32Array()
	var highs := PackedFloat32Array()
	var most := PackedFloat32Array()
	var last := PackedFloat32Array()
	for k in STEPS + 1:
		var by := float(k) / float(STEPS) * pixel
		_cam.transform = Transform3D(view, Vector3(0.05, 0.0, 0.04) + view.z * 1.0 + view.x * by * 0.37 + view.y * by)
		for i in (4 if k == 0 else 2):
			await RenderingServer.frame_post_draw
		var img := _vp.get_texture().get_image()
		img.convert(Image.FORMAT_L8)
		var now := PackedFloat32Array()
		now.resize(W * H)
		var bytes := img.get_data()
		for i in W * H:
			now[i] = float(bytes[i]) / 255.0
		if k == 0:
			lows = now.duplicate()
			highs = now.duplicate()
			most.resize(W * H)
		else:
			for i in W * H:
				lows[i] = minf(lows[i], now[i])
				highs[i] = maxf(highs[i], now[i])
				most[i] = maxf(most[i], absf(now[i] - last[i]))
		last = now
	var n := 0
	for i in W * H:
		var change := highs[i] - lows[i]
		if change > LEAST and most[i] > maxf(change * SNAP, least):
			n += 1
	return float(n) / float(W * H)

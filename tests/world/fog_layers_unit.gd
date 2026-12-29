extends "res://tests/unit_ok_case.gd"

## Fog lying in layers (src/world/fog_layers.gd): a unit of tests/world/world_units_check.gd (`-- --only=fog_layers_unit`)
##
## - A layer as written is made sure of: every number in its range, a shape it does not know smooth, its color a color.
## - A layer of a density hides that share of what is under it looked straight down through its depth, whatever its depth and
##   however low it lies (control: twice as deep at one thickness hides more).
## - Its thickness is whole below its floor (a hollow it fills), none over its top and past its reach.
## - Fog on the land fills a shallow hollow level, and sinks into a deep hole to lie on its floor a few of its depths deep, the
##   same however deep the hole (control: a layer hung over the land, and a falling one, sink nowhere).
## - Built, it is one node drawing every layer, its heights spanning the land it rides; its wind carries it as the show goes
##   (control: still air carries it nowhere); the Environment's Low fog, Clouds and Showers become layers.
## - Under a sky that changes its layers are lit as the sky is now (control: under one that does not, nothing asks again).


func _init() -> void:
	_sanitized()
	_hides()
	_profile()
	_sinks()
	_built()
	print("fog_layers_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _sanitized() -> void:
	var fx := FogLayers.sanitize({"height": 9999, "density": -1, "shape": "moon", "color": "bad", "fall": 0.5}, "room", "#abcdef")
	_ok(float(fx["height"]) == 400.0 and float(fx["density"]) == 0.0 and String(fx["shape"]) == "smooth"
		and String(fx["color"]) == "#abcdef" and float(fx["fall"]) == 0.5 and String(fx["where"]) == "room",
		"a layer as written is made sure of (%s)" % str(fx))
	_ok(float(fx["from"]) == 0.0 and float(FogLayers.sanitize({"from": 3.0}, "room", "#abcdef")["from"]) == 3.0,
		"it begins at the eye, or as far from it as it says")


## The share of what is under it a layer at its thickest [param most] hides looked straight down through [param height] m.
func _hidden(most: float, height: float, settle: float, shape: String) -> float:
	var tau := 0.0
	var n := 400
	for i in n:
		tau += FogLayers.thick(most, (float(i) + 0.5) / float(n), settle) * height / float(n)
	return 1.0 - exp(-tau * float((Effects.FOG_SHAPES[shape] as Dictionary)["fill"]))


func _hides() -> void:
	var worst := 0.0
	for c: Array in [[0.6, 0.05, 0.7, "smooth"], [0.3, 0.4, 0.2, "billows"], [0.9, 0.02, 0.95, "wisps"]]:
		var most := FogLayers.thickest(float(c[0]), float(c[1]), float(c[2]), String(c[3]))
		worst = maxf(worst, absf(_hidden(most, float(c[1]), float(c[2]), String(c[3])) - 0.95 * float(c[0])))
	_ok(worst < 0.02, "a layer hides its density's share looked straight down, whatever its depth (off by %.3f at most)" % worst)
	var most := FogLayers.thickest(0.5, 0.05, 0.7, "smooth")
	_ok(_hidden(most, 0.1, 0.7, "smooth") > 0.6, "THE CONTROL: twice as deep at one thickness hides more")


func _profile() -> void:
	_ok(FogLayers.thick(10.0, -0.5, 0.9) == 10.0 and FogLayers.thick(10.0, 1.2, 0.2) == 0.0
		and FogLayers.thick(10.0, 0.3, 0.7, 1.0, 0.0) == 0.0 and FogLayers.thick(10.0, 0.9, 0.9)
			< FogLayers.thick(10.0, 0.1, 0.9),
		"whole below its floor, none over its top or past its reach, thinner toward its top")


func _sinks() -> void:
	_ok(FogLayers.sunk(0.0, 0.13) == 0.0 and FogLayers.sunk(0.05, 0.13) < 0.005,
		"level ground and a shallow hollow: it lies level (%.4f m)" % FogLayers.sunk(0.05, 0.13))
	var pools: Array[float] = []
	for hollow: float in [2.0, 5.0]:
		pools.append(hollow - FogLayers.sunk(hollow, 0.13))
	_ok(absf(pools[0] - FogLayers.POOL * 0.13) < 0.01 and absf(pools[1] - pools[0]) < 0.01,
		"a deep hole: it lies %.2f m over its floor, however deep" % pools[0])
	var falls := true
	for i in 100:
		falls = falls and FogLayers.sunk(float(i + 1) * 0.05, 0.13) >= FogLayers.sunk(float(i) * 0.05, 0.13)
	_ok(falls, "never less for a deeper one")
	_ok(FogLayers.sunk(2.0, 0.13, 0.4) == 0.0 and FogLayers.sunk(2.0, 0.13, 0.0, 1.0) == 0.0,
		"THE CONTROL: hung over the land, or falling, it sinks nowhere")


func _built() -> void:
	var root := Node3D.new()
	var land := Landform.of({"shape": "hills", "height": 100, "reach": 1000}, 2, 100.0)
	var stage := {"regions": {"room": AABB(Vector3(-5, 0, -5), Vector3(10, 3, 10))},
		"land": {"image": land.image(), "rect": land.rect_m(), "low": land.low * 0.01, "high": land.high * 0.01}}
	var fxs := [FogLayers.sanitize({"height": 6.0, "follows": 1.0, "wind": 0.5, "turn": 0.0}, "room", "#ffffff"),
		FogLayers.sanitize({"height": 30.0, "lift": 1.2, "follows": 0.0, "wind": 0.0}, "room", "#ffffff")]
	var built := FogLayers.build(fxs, stage, root, 1)
	var mat: ShaderMaterial = built["mat"]
	var span: PackedVector4Array = mat.get_shader_parameter("span")
	_ok(root.get_child_count() == 1 and int(mat.get_shader_parameter("count")) == 2
		and absf(span[0].y - (land.high * 0.01 + 0.06)) < 1e-4 and absf(span[1].x - 1.2) < 1e-4,
		"one node draws every layer, the low one spanning the land it rides, the cloud its own heights")
	FogLayers.tick(built, 20.0)
	var carry: PackedVector4Array = mat.get_shader_parameter("carry")
	_ok(carry[0].x > 0.1 and absf(carry[0].y) < 1e-4, "its wind carries it as the show goes (%.2f m in 20 s)" % carry[0].x)
	_ok(carry[1].length() < 1e-6 or Vector2(carry[1].x, carry[1].y).length() < 1e-6, "THE CONTROL: still air carries it nowhere")
	var lit := [Color(0.4, 0.3, 0.2), Color(0.1, 0.1, 0.1, 0.5)]
	var under := FogLayers.build(fxs, stage.merged({"lit_by": func() -> Array: return lit}), root, 1)
	FogLayers.tick(under, 20.0)
	var first := (under["mat"] as ShaderMaterial).get_shader_parameter("light_now") as Vector3
	lit[0] = Color.BLACK
	FogLayers.tick(under, 20.0 + FogLayers.LIT_EVERY * 2.0)
	_ok(first.is_equal_approx(Vector3(0.4, 0.3, 0.2))
		and ((under["mat"] as ShaderMaterial).get_shader_parameter("light_now") as Vector3) == Vector3.ZERO,
		"under a sky that changes its layers are lit as it is now")
	_ok(mat.get_shader_parameter("light_now") == null, "THE CONTROL: under one that does not, nothing asks again")
	root.free()
	var spec := Surroundings.sanitize({"elements": [{"kind": "low_fog", "seed": 3}, {"kind": "clouds", "seed": 4},
		{"kind": "showers", "seed": 5}]})
	var fx := Surroundings.effects_of(spec, Color(0.2, 0.2, 0.25))
	var kinds := fx.map(func(e: Dictionary) -> String: return String(e["kind"]))
	_ok(kinds == ["layer", "layer", "layer"] and float((fx[1] as Dictionary)["lift"]) > 0.5
		and float((fx[2] as Dictionary)["fall"]) > 0.5,
		"the Environment's Low fog, Clouds and Showers become layers, each its own (%s)" % str(kinds))

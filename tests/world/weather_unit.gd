extends "res://tests/unit_ok_case.gd"

## A world's weather ([Weather]) and the fog that follows it: a unit of tests/world/world_units_check.gd (`--
## --only=weather_unit`)
##
## - How far the air has carried a thing is continuous and is the sum of its velocity, a finely stepped integral over the show
##   (control: a stretch's run knocked out of place jumps, and the sum then misses it).
## - Fog layers and showers share the wind's one way: each layer's own wind turned to it and carried on it, its swirls drawn out
##   along it, a shower leaning exactly downwind and thickening as the weather says (control: with no weather two layers go
##   their own ways).
## - A rig whose host names a recipe answers `wind_carried` from it and its fog follows it (control: no recipe or no Wind, {}).
## - With no Wind element nothing changes: no weather, fog layers carried by their own winds as built.
## - The arc stays in its recipe's bounds and is the same every time (control: another number, another arc; Weather 0, one
##   steady wind and rain as it is). The scale is the recipe's.

const WIND := {"kind": "wind", "seed": 5, "strength": 0.4, "gusts": 0.6, "turn": 30.0, "change": 0.6, "showers": 0.6}
## A recipe as a draws file gives one ([Draws]): two kinds of stretch, squalls, rain.
const RECIPE := {
	"air": {"scale": 0.001, "open": 20.0, "ease": 10.0},
	"stretch": {"one_of": [
		[{"kind": "calm", "long": {"roll": [30.0, 50.0]}, "breeze": {"roll": [0.4, 0.6]}, "squalls": 0.2, "wet": 0.1,
			"veer": {"roll": [-0.3, 0.3]}}, 1.0],
		[{"kind": "wild", "long": {"roll": [30.0, 50.0]}, "breeze": {"roll": [1.4, 1.6]}, "squalls": 2.0, "wet": 1.0,
			"veer": {"roll": [-0.3, 0.3]}}, 1.0]]},
	"squall": {"apart": {"roll": [20.0, 40.0]}, "rise": {"roll": [3.0, 6.0]}, "fall": {"roll": [6.0, 12.0]},
		"peak": {"roll": [0.4, 0.8]}, "veer": {"roll": [-0.3, 0.3]}},
	"rain": {"fall": 9.0, "lean": 0.6, "thicken": 0.7}}
const STAGE := {"regions": {"room": AABB(Vector3(-5, 0, -5), Vector3(10, 3, 10))}}


func _init() -> void:
	var base := Winds.plan({"from": 90.0, "strength": 0.4, "gusts": 0.6, "every": 30.0}, 3)
	var values := Surroundings.values_of(Surroundings.element(WIND))
	var p := Weather.plan(values, base, RECIPE, "weather test", 1)
	_ok(absf(rad_to_deg(p.way.angle()) - 30.0) < 0.01 and p.knots.size() > 10 and p.starts.size() > 10
		and is_equal_approx(p.scale, 0.001),
		"the Wind's way, its recipe's scale (%d stretches, %d squalls)" % [p.knots.size(), p.starts.size()])
	_carried(p, values)
	_one_way(p)
	_rig()
	_no_wind()
	_arc(values, base)
	print("weather_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## The largest step [method Weather.carried] takes over [param span] in [param dt], against the most the wind could carry it.
func _jumps(p: Weather.Plan, span: float, dt: float) -> float:
	var worst := 0.0
	var t := 0.0
	var a := Weather.carried(p, t)
	while t < span:
		var b := Weather.carried(p, t + dt)
		var most := maxf(Weather.velocity_at(p, t).length(), Weather.velocity_at(p, t + dt).length()) * dt * 1.5 + 1e-7
		worst = maxf(worst, a.distance_to(b) / most)
		a = b
		t += dt
	return worst


func _carried(p: Weather.Plan, values: Dictionary) -> void:
	var span := p.knots[4] + 1.0
	_ok(_jumps(p, span, 0.05) <= 1.0, "carried is continuous through four stretches and their squalls")
	var broken := Weather.plan(values, p.base, RECIPE, "weather test", 1)
	broken.ran[3] += Vector2(0.5, 0.0)
	_ok(_jumps(broken, span, 0.05) > 1.0, "THE CONTROL: a stretch's run knocked out of place jumps")
	var dt := 0.02
	var sum := Vector2.ZERO
	var bsum := Vector2.ZERO
	var t := 0.0
	var worst := 0.0
	var bworst := 0.0
	var at := Weather.carried(p, 0.0)
	var bat := Weather.carried(broken, 0.0)
	while t < span:
		sum += (Weather.velocity_at(p, t) + Weather.velocity_at(p, t + dt)) * 0.5 * dt
		bsum += (Weather.velocity_at(broken, t) + Weather.velocity_at(broken, t + dt)) * 0.5 * dt
		t += dt
		worst = maxf(worst, (Weather.carried(p, t) - at).distance_to(sum))
		bworst = maxf(bworst, (Weather.carried(broken, t) - bat).distance_to(bsum))
	var run := (Weather.carried(p, t) - at).length()
	_ok(worst < 1e-5 + run * 1e-4, "carried is the sum of the wind's velocity over %.0f s (off by %.7f m of %.3f m)"
		% [span, worst, run])
	_ok(bworst > 0.005, "THE CONTROL: the sum misses a stretch's run knocked out of place (%.3f m)" % bworst)
	var b := Weather.blowing(p, 77.0)
	var c := Weather.carried(p, 77.0)
	var v := Weather.velocity_at(p, 77.0)
	_ok(b["carried"] == Vector3(c.x, 0.0, c.y) and b["velocity"] == Vector3(v.x, 0.0, v.y)
		and float(b["strength"]) >= 0.0 and float(b["strength"]) <= 1.0 and Weather.blowing(null, 77.0).is_empty(),
		"what the format is asked is the wind carried and blowing now, in the world (none without weather)")


## The angle between [param a] and [param b] (degrees), 180 where either is nothing.
func _apart(a: Vector2, b: Vector2) -> float:
	if a.length() < 1e-9 or b.length() < 1e-9:
		return 180.0
	return rad_to_deg(absf(a.angle_to(b)))


func _one_way(p: Weather.Plan) -> void:
	var t0 := 40.0
	var t1 := 160.0
	var root := Node3D.new()
	var fxs := [FogLayers.sanitize({"height": 6.0, "wind": 0.3, "turn": -70.0}, "room", "#ffffff"),
		FogLayers.sanitize({"height": 30.0, "lift": 1.2, "wind": 0.2, "turn": 120.0}, "room", "#ffffff"),
		FogLayers.sanitize({"height": 120.0, "lift": 1.2, "wind": 0.2, "turn": 10.0, "fall": 0.8}, "room", "#ffffff")]
	var built := FogLayers.build(fxs, STAGE, root, 1)
	var mat: ShaderMaterial = built["mat"]
	FogLayers.tick(built, t0)
	var a: PackedVector4Array = (mat.get_shader_parameter("carry") as PackedVector4Array).duplicate()
	FogLayers.tick(built, t1)
	var own: PackedVector4Array = mat.get_shader_parameter("carry")
	var own_apart := _apart(Vector2(own[0].x - a[0].x, own[0].y - a[0].y), Vector2(own[1].x - a[1].x, own[1].y - a[1].y))
	FogLayers.follow(built, p)
	FogLayers.tick(built, t0)
	a = (mat.get_shader_parameter("carry") as PackedVector4Array).duplicate()
	FogLayers.tick(built, t1)
	var carry: PackedVector4Array = mat.get_shader_parameter("carry")
	var lean: PackedVector4Array = mat.get_shader_parameter("lean")
	var way: PackedVector4Array = mat.get_shader_parameter("way")
	var went := Weather.carried(p, t1) - Weather.carried(p, t0)
	var worst := 0.0
	var drawn := true
	for i in 3:
		worst = maxf(worst, _apart(Vector2(carry[i].x - a[i].x, carry[i].y - a[i].y), p.way))
		drawn = drawn and _apart(Vector2(way[i].x, way[i].y), p.way) < 0.01
	var rain := Vector2(lean[2].x, lean[2].y)
	var dry := Vector2(lean[0].x, lean[0].y).length() + Vector2(lean[1].x, lean[1].y).length()
	_ok(worst < 30.0 and _apart(went, p.way) < 30.0 and drawn,
		"every fog layer goes the wind's one way, its swirls drawn out along it (at most %.0f degrees off)" % worst)
	_ok(_apart(rain, Weather.breeze_at(p, t1)) < 0.5 and rain.length() > 0.01 and dry < 1e-9,
		"a shower leans downwind (%.2f m a meter), and nothing that does not fall" % rain.length())
	_ok(own_apart > 20.0, "THE CONTROL: with no weather two fog layers go their own ways (%.0f degrees apart)" % own_apart)
	var band0: PackedVector4Array = built["band"]
	var band: PackedVector4Array = mat.get_shader_parameter("band")
	_ok(is_equal_approx(band[0].z, band0[0].z) and is_equal_approx(band[2].z / band0[2].z,
		lerpf(1.0, Weather.showers_at(p, t1), 0.8)), "a shower thickens as the weather says, and nothing that does not fall")
	FogLayers.follow(built, null)
	var back: PackedVector4Array = mat.get_shader_parameter("way")
	var unlean: PackedVector4Array = mat.get_shader_parameter("lean")
	_ok(back == built["way"] and Vector2(unlean[2].x, unlean[2].y).length() == 0.0 and not built.has("weather"),
		"with the weather gone each layer is its own again")
	root.free()


func _rig() -> void:
	var root := Node3D.new()
	var rig := EnvironmentRig.new(Environment.new(), root)
	rig.regions = STAGE["regions"]
	rig.weather_key = "weather_city"
	rig.apply({"elements": [WIND, {"kind": "showers", "seed": 4}]})
	var asked := rig.wind_carried(50.0)
	var layers: Dictionary = rig.air.layers if rig.air != null else {}
	_ok(rig.weather != null and layers.get("weather") == rig.weather and asked.get("carried") is Vector3
		and (asked["carried"] as Vector3).length() > 0.0 and is_equal_approx(rig.weather.scale, 0.001),
		"a rig naming the city's recipe answers how far its wind has carried the air (%.3f m in 50 s), and its fog follows it"
			% (asked.get("carried", Vector3.ZERO) as Vector3).length())
	rig.weather_key = ""
	rig.apply({"elements": [WIND, {"kind": "showers", "seed": 4}]})
	var none := rig.wind_carried(50.0)
	layers = rig.air.layers if rig.air != null else {}
	rig.weather_key = "weather_city"
	rig.apply({"elements": [{"kind": "showers", "seed": 4}]})
	_ok(none.is_empty() and not layers.has("weather") and rig.wind_carried(50.0).is_empty(),
		"THE CONTROL: with no recipe, or no Wind, it answers nothing and its fog keeps its own winds")
	rig.release()
	root.free()


func _no_wind() -> void:
	var still := Surroundings.sanitize({"elements": [{"kind": "cumulus", "seed": 3}, {"kind": "showers", "seed": 7}]})
	_ok(Weather.of(still, 671212, "weather_city") == null and Weather.of(Surroundings.sanitize({}), 1, "weather_city") == null
		and Weather.of(Surroundings.sanitize({"elements": [WIND]}), 1, "") == null
		and Weather.of(Surroundings.sanitize({"elements": [WIND]}), 1, "weather_city") != null,
		"no weather with no Wind element or no recipe, and weather with both")
	var root := Node3D.new()
	var built := FogLayers.build([FogLayers.sanitize({"height": 6.0, "wind": 0.3, "fall": 0.5}, "room", "#ffffff")], STAGE,
		root, 1)
	var mat: ShaderMaterial = built["mat"]
	FogLayers.follow(built, null)
	FogLayers.tick(built, 30.0)
	var carry: PackedVector4Array = mat.get_shader_parameter("carry")
	var went := Effects.fog_run(built["runs"][0], 30.0)
	_ok(mat.get_shader_parameter("lean") == null and mat.get_shader_parameter("way") == built["way"]
		and Vector2(carry[0].x, carry[0].y) == Vector2(went.x, went.z),
		"a fog layer with no weather is carried by its own wind, as built")
	root.free()


func _arc(values: Dictionary, base: Dictionary) -> void:
	var bounds := true
	var lean_ok := true
	var wet_ok := true
	var said := ""
	var kinds := {}
	var change := float(values["change"])
	for seed in 12:
		var p := Weather.plan(values, base, RECIPE, "weather test", seed)
		var lo := p.breeze * (1.0 + change * (0.4 - 1.0)) - 1e-6
		var hi := p.breeze * (1.0 + change * (1.6 - 1.0)) + 1e-6
		var t := 0.0
		while t < 900.0:
			var b := Weather.breeze_at(p, t).length()
			var w := Weather.wet_at(p, t)
			var sh := Weather.showers_at(p, t)
			var s := Weather.strength_at(p, t)
			if b < lo or b > hi or s < 0.0 or s > 1.0:
				bounds = false
				said = "(breeze %.3f not in %.3f-%.3f at %.0f s)" % [b, lo, hi, t]
			wet_ok = wet_ok and w >= 0.0 and w <= 1.0 and sh >= 1.0 - p.showers * p.thicken - 1e-6 \
				and sh <= 1.0 + p.showers * p.thicken + 1e-6
			lean_ok = lean_ok and Weather.lean_at(p, t).length() <= p.lean_most + 1e-6
			kinds[Weather.kind_at(p, t)] = true
			t += 7.0
	_ok(bounds, "the breeze stays between the recipe's calmest and wildest stretch in twelve arcs %s" % said)
	_ok(wet_ok and lean_ok, "rain stays within what Showers allows and never leans past the recipe's most")
	_ok(kinds.size() == 2, "every kind of stretch comes (%s)" % ", ".join(PackedStringArray(kinds.keys())))
	var p1 := Weather.plan(values, base, RECIPE, "weather test", 4)
	var p2 := Weather.plan(values, base, RECIPE, "weather test", 4)
	var p3 := Weather.plan(values, base, RECIPE, "weather test", 5)
	var same := p1.knots == p2.knots and p1.starts == p2.starts
	for t: float in [0.0, 33.3, 150.0, 600.0]:
		same = same and Weather.carried(p1, t) == Weather.carried(p2, t)
	_ok(same, "one number, one arc")
	_ok(p3.knots != p1.knots and Weather.carried(p3, 300.0) != Weather.carried(p1, 300.0),
		"THE CONTROL: another number, another arc")
	var flat := values.duplicate()
	flat["change"] = 0.0
	var pf := Weather.plan(flat, base, RECIPE, "weather test", 4)
	var steady := true
	for t: float in [0.0, 50.0, 140.0, 400.0]:
		steady = steady and Weather.breeze_at(pf, t).is_equal_approx(pf.way * pf.breeze) \
			and is_equal_approx(Weather.showers_at(pf, t), 1.0)
	_ok(steady, "Weather 0: one steady wind, and the rain as it is")
	var small := RECIPE.duplicate(true)
	(small["air"] as Dictionary)["scale"] = 0.002
	var ps := Weather.plan(values, base, small, "weather test", 4)
	_ok(Weather.carried(ps, 200.0).is_equal_approx(Weather.carried(p1, 200.0) * 2.0),
		"the recipe's scale is the world's: twice the scale, twice as far")

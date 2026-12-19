extends "res://tests/unit_ok_case.gd"

## Cloth ([HungCloth]) and the everyday things that wear it ([method PropMakes.common]): a unit of
## tests/world/world_units_check.gd.
##
## - every common thing is made safe whole, stands on its foot, is life size, and no heavier than a world can hold many of
##   ([method TieredProps.for_weight]).
## - a part that says it is cloth carries where it is held and how; one that does not carries nothing (the control).
## - a copy's turn kept in its number is read back, and its number hardly moved.
## - a wind is told as it blows, and nothing is told in still air (the control).

const TRIS_MOST := 45000


static func _built(thing: Dictionary, mats: Dictionary) -> Dictionary:
	var safe := Props.sanitize({"things": [thing], "materials": InstancedProps.drawable(mats)}, ["#ffffff"])
	return Props.build((safe["things"] as Array)[0], safe["materials"], 1, false, true) \
		if not (safe["things"] as Array).is_empty() else {}


func _init() -> void:
	var common := PropMakes.common()
	_ok(common.size() >= 12, "the everyday things are there: %s" % ", ".join(PackedStringArray(common.keys())))
	var pole := PropMakes.spec("member", {"shipped": "power_pole"}, 1)
	var holds := LineNet.holds_of((pole["thing"] as Dictionary).get("holds"), _built(pole["thing"], pole["materials"]))
	_ok(holds.size() == 4 and holds[0].x < -0.4 and holds[3].x > 0.4 and holds[0].y > 0.9 and holds[0].y < 1.0,
		"a pole tells a line where it is held, at its arm's ends: %s" % holds)
	var bare := PropMakes.spec("member", {"shipped": "barrel"}, 1)
	_ok(LineNet.holds_of((bare["thing"] as Dictionary).get("holds"), _built(bare["thing"], bare["materials"])).is_empty(),
		"THE CONTROL: a barrel tells none")
	for k: String in common:
		var sp := PropMakes.spec("member", {"shipped": k}, 1)
		_ok(not sp.is_empty() and not String(common[k]).is_empty(), "%s is read" % k)
		if sp.is_empty():
			continue
		var wrong := Props.wrong(sp["thing"], sp["materials"])
		_ok(wrong.is_empty(), "%s: nothing written wrong (%s)" % [k, wrong])
		var b := _built(sp["thing"], sp["materials"])
		var size := (b["size"] as AABB).size * 100.0
		var tris := 0
		for m in InstancedProps.meshes_of(b):
			tris += MeshFaces.held(m["mesh"]).size() / 3
		_ok(tris <= TRIS_MOST and absf((b["size"] as AABB).position.y) < 0.03 and is_equal_approx(float(b["sized"]), 1.0),
			"%s is no heavier than a crowd of them can be, on its foot, its own size: %d triangles, %s cm"
				% [k, tris, size.round()])
		(b["node"] as Node).free()

	var flag := {"name": "a flag", "parts": [{"shape": "box", "size": [4, 100, 4], "at": [0, 0, 0], "material": "m"},
		{"shape": "cloth", "size": [60, 30], "at": [2, 98, 0], "material": "m", "cloth": {"held": "side"}}]}
	var mats := {"m": {"kind": "fabric", "color": "#ffffff"}}
	var b := _built(flag, mats)
	var cloths := HungCloth.of(InstancedProps.meshes_of(b))
	(b["node"] as Node).free()
	_ok(cloths.size() == 1, "one part of it is cloth")
	if cloths.size() == 1:
		_ok((cloths[0]["hold"] as Vector3).distance_to(Vector3(0, 0.98, 0)) < 0.001, "held at its hoist: %s" % cloths[0]["hold"])
		_ok(absf((cloths[0]["of"] as Vector4).y - 0.6) < 0.01 and (cloths[0]["of"] as Vector4).x == 1.0, "as long as it is")
	(flag["parts"] as Array).remove_at(1)
	b = _built(flag, mats)
	_ok(HungCloth.of(InstancedProps.meshes_of(b)).is_empty(), "THE CONTROL: a pole alone has no cloth")
	(b["node"] as Node).free()

	var worst := 0.0
	for own: float in [0.0, 0.3, 0.71, 0.9999]:
		for yaw: float in [0.0, 1.0, 3.0, -2.0, 6.2]:
			var said := PackedFloat32Array([HungCloth.with_turn(own, yaw)])[0]
			worst = maxf(worst, maxf(absf(angle_difference(fposmod(said * HungCloth.TURNS, 1.0) * TAU, yaw)), absf(said - own)))
	_ok(worst < 0.01, "a turn is read back from a copy's number (%.4f off)" % worst)
	_ok(HungCloth.with_turn(0.5, 1.0) != HungCloth.with_turn(0.5, 2.0), "...and another turn is another number")
	var element := {"kind": "wind", "seed": 5, "strength": 0.6, "gusts": 0.4, "turn": 30.0}
	var wind := Weather.plan(Surroundings.values_of(Surroundings.element(element)),
		Winds.plan({"from": 90.0, "strength": 0.6, "gusts": 0.4, "every": 30.0}, 3), {"air": {"scale": 0.001, "open": 20.0}},
			"cloth", 1)
	var blow := ShowState.blow_at(wind, 3.0)
	_ok(blow.length() > 0.05 and blow.length() <= 1.0 and absf(blow.angle_to(Weather.velocity_at(wind, 3.0))) < 0.001,
		"the wind is told the way it blows: %s" % blow)
	_ok(ShowState.blow_at(null, 3.0) == Vector2.ZERO, "THE CONTROL: still air moves nothing")
	quit(0 if _fails == 0 else 1)

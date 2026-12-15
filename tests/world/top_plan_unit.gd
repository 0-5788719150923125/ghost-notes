extends "res://tests/unit_ok_case.gd"

## top_plan_unit - what stands on a top as a plan from above ([TopPlan]), from a fixture alone: tests/fixtures/plans/stool.json, a
## round stool with a jar and a lamp on it, seen from nearly overhead, with nothing dealt on it and words of its own.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=top_plan_unit`)
##
## - Each thing on it is where it stands, its foot round it and its front ahead of it.
## - What is told of it is drawn over it as handed: a spot and a line, with no outline laid and no area.
## - It says only what it has words for (control: a word it was given is said).
## - The sheet takes in the whole top and every thing, and the eye's frame on it.

const FILE := "res://tests/fixtures/plans/stool.json"


func _init() -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var spec := EpisodePlan.set_of(f["set"], PrintedFace.look_safe({}), 11, {"places": "table"})
	var eye := Transform3D(Basis.looking_at(Vector3(0.0, -1.0, -0.2).normalized(), Vector3.UP),
		Vector3(BuiltTop.ORIGIN.x, 2.2, BuiltTop.ORIGIN.y + 0.44))
	var root := Node3D.new()
	var stood := LayoutPlacer.generate({"spec": spec, "seed": 11, "root": root, "top": spec["top"], "side": Vector3.ZERO,
		"middle": Vector3.ZERO,
		"names": {"camera": eye, "fov": 40.0, "heat": 1.0}, "kept_clear": func(_apart: AABB) -> Array: return []}, f["stands"])
	var placer: LayoutPlacer = stood["placer"]
	var plan := TopPlan.new()
	plan.data = TopPlan.of(placer, spec["top"], spec["layers"], [], {"words": f["words"],
		"spots": [{"at": Vector2(0.05, 0.02), "label": f["spot"]}], "lines": [{"z": -0.08, "label": f["line"]}]})

	var things: Array = plan.data["things"]
	_ok(things.map(func(t: Dictionary) -> String: return t["name"]) == ["a jar", "a lamp"], "what stands on it: %s" % [things.size()])
	_ok(things.all(func(t: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(t["at"], t["foot"]) and is_equal_approx((t["front"] as Vector2).length(), 1.0)),
		"each in its foot, with a front")
	_ok(not plan.data.has("laid") and not plan.data.has("areas") and (plan.data["spots"] as Array).size() == 1,
		"with what it is told of, and no more")
	_ok(plan._say("heading") == "THE STOOL, FROM ABOVE" and plan._say("near").is_empty() and plan._say("key_dots").is_empty(),
		"it says what it has words for")

	var v := TopPlan.view(plan.data)
	var room: Rect2 = v["room"]
	var round := Geo.bounds(TopPlan.outline(plan.data["top"]))
	_ok(absf(round.size.x - round.size.y) < 0.005, "its top is round: %s" % round.size)
	_ok([round.position, round.end].all(func(p: Vector2) -> bool: return room.grow(0.5).has_point(TopPlan._to_px(v, p))), "all of it is on the sheet: %s in %s" % [round, v])
	_ok(TopView.frame_on(eye, 40.0).size() > 8, "and the eye's frame is round it")
	plan.free()
	root.free()
	print("top_plan_unit: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	quit(0 if _fails == 0 else 1)

extends "res://tests/unit_ok_case.gd"

## A living figure redrawn for one episode (src/world/living_design.gd, living_figures.gd, distribution.gd): a unit of
## tests/world/cities_units_check.gd (`-- --only=living_design_unit`)
##
## - every figure there is reads back from its own text as it is, and goes on knowing what it does.
## - what cannot be a figure is said and not kept (the controls: broken JSON, a missing joint, a pose nobody made, an act its row
##   has it do taken out, a color that is none), each of the text changed in one place.
## - redrawn, it plays its row alone, under a name of its own that is the same for the same figure; a row not tuned, and the
##   figure's file, are as they were (the control).
## - by itself it acts on the spot: posed at two moments it stands differently, in its own place.
##
## Group: cities


func _init() -> void:
	for d: Dictionary in LivingFigures.told():
		var key := String(d["key"])
		var text := LivingDesign.text_of(key)
		var read := LivingDesign.read(text, key, LivingFigures.said(key)["does"].keys())
		_ok(String(read["fault"]).is_empty(), "%s reads back from its text (%s)" % [key, read["fault"]])
		var own := LivingFigures.own(read["kept"])
		_ok(LivingDesign.text_of(own) == text, "%s kept as an episode's own is the same figure" % key)
	var deer := LivingDesign.text_of("deer")
	for c: Array in [["{", "", "not JSON"], ["\"neck\": [\"chest\"", "\"neck\": [\"nowhere\"", "nowhere"],
			["\"poses\": [\"graze\"", "\"poses\": [\"grase\"", "grase"], ["\"grazes\": {", "\"crops\": {", "grazes"],
			["\"color\": \"#", "\"color\": \"~", "color"]]:
		var at := deer.find(String(c[0]))
		var read := LivingDesign.read(deer.substr(0, at) + String(c[1]) + deer.substr(at + String(c[0]).length()), "deer",
			["grazes"])
		_ok(at >= 0 and String(read["fault"]).contains(String(c[2])) and (read["kept"] as Dictionary).is_empty(),
			"CONTROL: %s is said (%s)" % [c[1], read["fault"]])

	# (as an episode's file gives it back: its keys sorted)
	var white := deer.replace(String(LivingFigures.said("deer")["skin"][0]["color"]), "#ffffff")
	var spec: Dictionary = JSON.parse_string(JSON.stringify(LivingDesign.read(white, "deer")["kept"]))
	var rows := [{"key": "a", "members": [], "acts": {"figure": "deer", "does": {"grazes": 1}}},
		{"key": "b", "members": [], "acts": {"figure": "deer"}}]
	var now := Distribution.tuned(rows, {"a": {"figure": spec, "many": 0.5}})
	var name := String(now[0]["acts"]["figure"])
	_ok(name.begins_with("own-") and LivingFigures.known(name) and now[0]["acts"]["does"] == {"grazes": 1}
		and not (now[0]["tuned"] as Dictionary).has("figure") and name == LivingDesign.figure_of(rows[0], {"figure": spec}),
		"redrawn, it plays its row under its own name (%s)" % name)
	_ok(now[1]["acts"]["figure"] == "deer" and rows[0]["acts"]["figure"] == "deer"
		and LivingFigures.said("deer")["skin"][0]["color"] != "#ffffff", "CONTROL: the other row and the deer are as they were")
	_ok(LivingFigures.digest(name) != LivingFigures.digest("deer") and LivingFigures.own(spec.duplicate(true)) == name,
		"another figure is made of something else, the same one has the same name")

	var b := LivingDesign.built(name)
	var who: LivingFigures = b["acting"]
	var acting := LivingDesign.ByItself.new(who)
	var bones: Skeleton3D = who._players[0].bones
	var poses: Array = []
	for t: float in [0.0, 1.3, 5.0, 9.0, 14.0]:
		acting.pose(t)
		poses.append(range(bones.get_bone_count()).map(func(i: int) -> Quaternion: return bones.get_bone_pose_rotation(i)))
	_ok(poses.any(func(p: Array) -> bool: return p != poses[0]) and bones.position.is_zero_approx(),
		"by itself it acts, on the spot (%s)" % bones.position)
	(b["node"] as Node).free()
	print("living_design_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)

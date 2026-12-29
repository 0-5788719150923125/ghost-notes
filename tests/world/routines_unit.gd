extends "res://tests/unit_ok_case.gd"

## THE CONTRACT OF A ROUTINE ([Routines]): every file of data/routines/ is one - held to what it does, told in words, run on a row
## with nothing but its key and where - and a run that names none, or runs on a row that is not there, is said. A row that comes
## once is told when, its material too, with its mesh's height, and one that leans with the swell how far (controls: a row that
## does neither is left as it is).


func _init() -> void:
	var rows := {"distributions": [{"key": "houses"}, {"key": "carts"}]}
	var all := ", ".join(Data.problems())
	for key in Data.keys("routines"):
		_ok(not all.contains(key), "%s keeps the contract (%s)" % [key, all.left(400)])
		var r := Routines.row(key)
		_ok(Routines.DOES.has(String(r.get("does", ""))) and not String(r.get("blurb", "")).is_empty(), "%s says what it does"
			% key)
	var file := rows.merged({"routines": [{"use": "no such routine", "of": "houses"}]})
	_ok(not Routines.problems(file).is_empty(), "THE CONTROL: a routine there is none of is said")
	file = rows.merged({"routines": [{"use": "lamps_come_on", "of": "nothing"}]})
	_ok(not Routines.problems(file).is_empty(), "a run on a row there is none of is said")
	file = rows.merged({"routines": [{"use": "lamps_come_on", "of": "houses"}, {"use": "great_bells"}]})
	_ok(Routines.problems(file).is_empty(), "a key and where is enough (%s)" % ", ".join(Routines.problems(file)))
	var twice := rows.merged({"routines": [{"use": "great_bells"}, {"use": "great_bells", "with": {"distance": [0.9, 1.0]}}]})
	var both := Routines.runs_of(twice)
	_ok(Routines.problems(twice).is_empty() and both.size() == 2 and both[0].key != both[1].key,
		"a place may have two peals, each its own")
	twice = rows.merged({"routines": [{"use": "lamps_come_on", "of": "houses"}, {"use": "lamps_come_on", "of": "houses"}]})
	_ok(not Routines.problems(twice).is_empty(), "...and a row no routine twice")
	var bells := Routines.bells_of(Routines.runs_of(file), 5)
	_ok(not bells.is_empty() and bells == Routines.bells_of(Routines.runs_of(file), 5), "its bells are the number's")
	_grown(rows)
	_once(rows)
	_surges(rows)
	_labeled()
	quit(0 if _fails == 0 else 1)


# A run on a label is every row's that has it, a row's own before it; what goes nowhere is not steered (control: the row with no
# label is told nothing).
func _labeled() -> void:
	var along := {"use": "along", "of": "streets"}
	var file := {"distributions": [{"key": "cars", "labels": ["driving"], "layout": along},
		{"key": "vans", "labels": ["driving", "slow"], "layout": along}, {"key": "boats", "layout": along},
		{"key": "houses", "labels": ["still"], "layout": {"use": "scatter"}}],
		"routines": [{"use": "street_traffic", "labeled": "driving"}, {"use": "river_traffic", "of": "boats"},
			{"use": "drives_by_hand", "labeled": "driving"}, {"use": "yaws", "of": "vans"}]}
	_ok(Routines.problems(file).is_empty(), "a label's run is a run (%s)" % ", ".join(Routines.problems(file)))
	var told := Routines.on_rows(file["distributions"], Routines.runs_of(file))
	var by := {}
	for r: Dictionary in told:
		by[r["key"]] = DataPath.record(r.get("moves"))
	_ok(by["cars"].get("does") == "travel" and by["vans"].get("does") == "travel", "both rows that have the label go")
	_ok(is_equal_approx(float(by["cars"]["steers"]["drifts"]), 0.5) and float(by["vans"]["steers"]["drifts"]) > 1.0,
		"steered as the label says, but for the one with its own")
	_ok(not (by["boats"] as Dictionary).has("steers") and (by["houses"] as Dictionary).is_empty(), "CONTROL: no other is")
	var off := Routines.runs_of(file, {"#driving.drives_by_hand": {"on": false}})
	_ok(not (DataPath.record((Routines.on_rows(file["distributions"], off)[0] as Dictionary)["moves"])).has("steers"),
		"turned off, it is every one's")
	for bad: Dictionary in [{"use": "drives_by_hand", "labeled": "still"}, {"use": "drives_by_hand", "labeled": "flying"},
		{"use": "drives_by_hand", "labeled": "driving", "of": "cars"}, {"use": "great_bells", "labeled": "driving"}]:
		_ok(not Routines.problems(file.merged({"routines": [{"use": "street_traffic", "labeled": "driving"}, bad]},
			true)).is_empty(),
			"CONTROL: refused - %s" % [bad])


# A row that grows is told when and how, its copies' material too; one that does not is not.
func _grown(rows: Dictionary) -> void:
	var runs := Routines.runs_of(rows.merged({"routines": [{"use": "creepers_climb", "of": "houses"}]}))
	var told := Routines.on_rows(rows["distributions"], runs)
	_ok((told[0] as Dictionary).has("grows") and not (told[1] as Dictionary).has("grows"),
		"a row that grows is told so, no other")
	var copies := InstancedProps.Copies.new()
	for y: float in [0.5, 2.0, 1.0]:
		copies.xforms.append(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/prop.gdshader")
	Routines.grow([mat], told[1], copies)
	_ok(mat.get_shader_parameter("copy_rise") == null, "CONTROL: what does not grow is left as it is")
	Routines.grow([mat], told[0], copies)
	var how: Vector4 = mat.get_shader_parameter("copy_grows")
	_ok(mat.get_shader_parameter("copy_rise") == Vector2(0.5, 2.0) and how.z > 0.0,
		"its material knows the lowest and the highest")


func _surges(rows: Dictionary) -> void:
	var runs := Routines.runs_of(rows.merged({"routines": [{"use": "surges", "of": "carts", "with": {"far": 0.3}}]}))
	var told := Routines.on_rows(rows["distributions"], runs)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/prop.gdshader")
	Routines.surge([mat], told[0], 2.0)
	_ok(mat.get_shader_parameter("copy_surge") == null, "CONTROL: what the swell does not move is left as it is")
	Routines.surge([mat], told[1], 2.0)
	var how: Vector4 = mat.get_shader_parameter("copy_surge")
	_ok(is_equal_approx(how.x, 0.3) and how.y > 0.0 and how.z > 0.0
		and is_equal_approx(float(mat.get_shader_parameter("copy_surge_tall")), 2.0),
			"how far it leans, how often, and its height")


func _once(rows: Dictionary) -> void:
	var runs := Routines.runs_of(rows.merged({"routines": [{"use": "surfaces_once", "of": "carts", "with": {"at": 0.8}}]}))
	var told := Routines.on_rows(rows["distributions"], runs)
	_ok((told[1] as Dictionary).has("once") and not (told[0] as Dictionary).has("once"),
		"a row that comes once is told so, no other")
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/prop.gdshader")
	Routines.once([mat], told[0], AABB(Vector3.ZERO, Vector3(1, 2, 1)))
	_ok(mat.get_shader_parameter("copy_once") == null, "CONTROL: what does not come once is left as it is")
	Routines.once([mat], told[1], AABB(Vector3.ZERO, Vector3(1, 2, 1)))
	var when: Vector4 = mat.get_shader_parameter("copy_once")
	var goes: Vector2 = mat.get_shader_parameter("copy_once_goes")
	_ok(is_equal_approx(when.x, 0.8) and when.y > 0.0 and is_equal_approx(goes.y, 2.0),
		"when, its own numbers over the routine's, and its height")

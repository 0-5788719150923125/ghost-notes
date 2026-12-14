extends "res://tests/unit_ok_case.gd"

## set_written_unit - the set of an episode as a hand holds it ([SetWritten]), its top and things as rows ([SetProps], [SetTop])
## and what its things wear ([SurfacesWorn]), for a show unlike the table's: two voices on the telephone, given a yard one
## stagehand sets.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=set_written_unit`)
##
## - Its set is its pipeline's to say: the step, what it is called in every line, and by a formula whether the file says what
##   stands (control: where it does not, nothing is read, though the file is there).
## - A change is a hand's version, kept, and read back at once; none is made before the set is (control: refused, and why, in its
##   own word).
## - An `aside` thing is taken off and put back; the set's groups are its own (control: none of the table's is there).
## - What its things wear is named once, however deep the part (control: a set whose things wear nothing names none).

const ROOT := "user://set_written_unit"
const FILE := "res://tests/fixtures/pipelines/two_voices"
const YARD := {"things": [{"name": "kiosk", "at": [0.0, 0.0],
	"parts": [{"shape": "box", "size": [10, 10, 20], "material": "tin"}]},
		{"name": "bench", "at": [20.0, 0.0], "parts": [{"shape": "box", "size": [30, 10, 8], "material": "tin"}]}],
	"materials": {"tin": {"color": "#445566"}}}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_check()
	_worn()
	Pipeline._held.erase("two_voices")
	Rules.clear()
	Files.remove_tree(ROOT)
	print("set_written_unit: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	quit(0 if _fails == 0 else 1)


func _check() -> void:
	Files.remove_tree(ROOT)
	Rules.hold("fixture/two_voices", FileAccess.get_file_as_string(FILE + ".md"))
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE + ".json"))
	(doc["steps"] as Dictionary)["yard"] = {"label": "Yard", "file": "yard.json", "blurb": "What stands round the telephone.",
		"by": "stagehand", "local": true}
	(doc["card"] as Dictionary)["set"] = {"step": "yard", "called": "yard", "places": "table", "listed": "turns"}
	var by := Pipeline.new(Schema.filled(doc, Pipeline.SCHEMA), "two_voices")
	_ok(by.problems().is_empty(), "its file is sound: %s" % "\n  ".join(by.problems()))
	var wrong := doc.duplicate(true)
	((wrong["card"] as Dictionary)["set"] as Dictionary)["step"] = "nowhere"
	_ok(Pipeline.new(Schema.filled(wrong, Pipeline.SCHEMA), "two_voices").problems().size() == 1,
		"control: a set no row makes is said")
	Pipeline._held["two_voices"] = by
	var ep := Episode.at_dir(ProjectSettings.globalize_path(ROOT.path_join("show").path_join("7")), "two_voices")
	ep.given = {"turns": 2}
	var maker: Object = (load("res://src/note/show_producer.gd") as GDScript).new(ep,
		{"title": "Long Distance", "turns": 2, "voices": ["Ada", "Bo"]})
	var hand: Object = (load("res://src/note/episode_hand.gd") as GDScript).new(func() -> Episode: return ep, func() -> Object: return maker,
		func(_steps: Array, _remake: bool, _note: String, _follow := false, _part := 0) -> void: pass)
	var of_set: Object = (load("res://src/world/set_written.gd") as GDScript).new(hand, by)
	_ok(not of_set.call("read") and (of_set.get("raw") as Dictionary).is_empty(), "nothing stands before it is set")
	_ok(of_set.call("change", func(_d: Dictionary) -> String: return "") == "this episode has no yard yet", "control: no change of it is made before it is")
	ep.write_json("yard", YARD.duplicate(true))
	_ok(of_set.call("read") == true and (of_set.call("listed", "things") as Array).size() == 2
		and (of_set.get("made") as Dictionary).has("top"),
		"set, it is read as written and made safe")
	var sec: Object = (load("res://src/world/set_props.gd") as GDScript).new(of_set)
	_rows(sec, ep)
	ep.given = {"turns": 0}
	_ok(not of_set.call("read") and (of_set.call("listed", "things") as Array).is_empty(),
		"control: where its formula says the file is not what stands, nothing is read")


func _rows(sec: Object, ep: Episode) -> void:
	var groups: Array = (sec.call("groups") as Array).map(func(g: Dictionary) -> String: return String(g["label"]))
	_ok(groups == ["The yard", "Used", "Set aside", "Surfaces worn"], "its groups are its own: %s" % [groups])
	_ok(_in(sec, "used") == ["kiosk", "bench"] and _in(sec, "aside").is_empty() and _in(sec, "top").size() >= 1,
		"its things and its top are rows")
	_ok(sec.call("set_on", "thing:bench", false) == "" and _in(sec, "used") == ["kiosk"] and _in(sec, "aside") == ["bench"],
		"unticked, one is set aside")
	_ok(ep.kept("yard") and String(ep.record("yard").get("by", "")) == "hand", "a change is a hand's version, kept")
	_ok(sec.call("set_on", "aside:bench", true) == "" and _in(sec, "used") == ["kiosk", "bench"], "ticked, it is used again")
	_ok(String(sec.call("remove", "thing:nobody")) == "nobody is not on the yard",
		"control: what is not there is said in its own word")


func _in(sec: Object, group: String) -> Array:
	return (sec.call("rows") as Array).filter(func(r: Dictionary) -> bool: return String(r["group"]) == group) \
		.map(func(r: Dictionary) -> String: return String(r["name"]))


func _worn() -> void:
	var doc := {"things": [{"name": "urn",
		"parts": [{"parts": [{"ornament": {"kind": " Ivy "}}]}, {"ornament": {"kind": "ivy"}}]}],
		"materials": {"clay": {"texture": "Crackle"}, "plain": {"color": "#ffffff"}}}
	var worn := load("res://src/world/surfaces_worn.gd") as GDScript
	_ok((worn.call("named_in", doc) as Dictionary).keys() == ["ivy", "crackle"], "what its things wear, each once: %s"
		% [worn.call("named_in", doc)])
	_ok((worn.call("named_in", YARD) as Dictionary).is_empty(), "control: things that wear nothing name none")

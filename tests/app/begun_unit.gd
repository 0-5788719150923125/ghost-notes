extends "res://tests/unit_ok_case.gd"

## begun_unit - an episode begun by a person in each format a show has ([method EpisodesCard.begin_by_hand]'s steps, `by_hand`), with
## nobody to ask, in folders of the test's own:
##
##   a unit of tests/app/app_units_check.gd (`-- --only=begun_unit`)
##
## - In every format an episode is shown in (its row's `mode`) it is whole and nothing is wrong with it, its plan in that format and
##   its script a silence (control: one not begun by hand has no plan).
## - A plan somebody made is left as it is.


func _init() -> void:
	var at := OS.get_temp_dir().path_join("begun_unit_%d" % OS.get_process_id())
	var was := Episode.root
	Episode.root = at
	var shown: Array = Array(Data.keys("formats")).filter(func(k: String) -> bool: return Format.mode_of(k) == "table")
	_ok(shown.size() >= 5, "%d formats show an episode" % shown.size())
	for format: String in shown:
		var ep := _begun(format)
		_ok(ep.complete() and ep.problems().is_empty() and (ep.read_json("plan") as Dictionary)["format"] == format
			and ReadingPlan.unspoken(ep.script()), "%s: whole, a silence to write over (%s; missing %s)" % [format,
			", ".join(ep.problems()), _missing(ep)])
	_ok(not _begun("table", {}, false).has("plan"), "control: one nobody begins by hand has no plan")
	var ep := _begun("table", {"episode_title": "Mine", "format": "table", "wordless": true, "minutes": [0.5, 0.5], "adds": [],
		"spread": {"positions": []}, "staging": {"source": "none"}})
	_ok((ep.read_json("plan") as Dictionary)["episode_title"] == "Mine", "a plan somebody made is left")
	Episode.root = was
	Files.remove_tree(at)
	quit(1 if _fails > 0 else 0)


func _begun(format: String, plan := {}, by_hand := true) -> Episode:
	var ep := Episode.open("%s-%d-%s" % [format, plan.size(), by_hand], 41, "table")
	ep.meant = format
	if not plan.is_empty():
		ep.write_json("plan", plan)
	var by := ShowProducer.of(ep)
	by.spec = {"title": "Plain", "format": format, "by_hand": by_hand}
	by.begin(by.standing())
	for i in 40:
		by.tick()
	by.stop()
	return ep


func _missing(ep: Episode) -> Array:
	return ep.steps().filter(func(s: String) -> bool: return not ep.has(s))

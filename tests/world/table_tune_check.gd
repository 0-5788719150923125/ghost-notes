extends SceneTree

## table_tune_check - the numbers a person has judged, as rows ([WorkTune]; next/editing.md step 11).
##
##   godot --headless --path . --script res://tests/world/table_tune_check.gd
##
## What it holds:
##   - told nothing, every row is the number the code had (a show with no `tune:` plays as it did) - each default against the
##     constant it took over;
##   - a number told is taken; one outside a row's bounds is brought inside them and said; a key with no row is said and left
##     out. The control: a show's tune changes the number the table reads;
##   - as a form shows them ([method WorkTune.fields] in a [SchemaForm]): a slider per row within its bounds (the control: a row
##     with no bound draws none); each offered by the laws it paces (the control: acts that only turn things are offered none);
##     the Episode card's Pacing rows ([EpisodePacing]) shown while the episode offers a row, a row moved handed back (the
##     control: nothing offered, no rows), looked at again only when told (episode_environment_check follows the acts).

var _fails := 0


class Offer:
	var offered := {}
	var told := {}

	func rows() -> Dictionary:
		return offered

	func values() -> Dictionary:
		return told

	func set_value(key: String, value: Variant) -> void:
		told[key] = value


func _initialize() -> void:
	_ok(WorkTune.value({}, "slow_most") == WorkPaint.SLOW_MOST and WorkTune.value({}, "rest_most") == WorkPaint.REST_MOST
		and WorkTune.value({}, "move_pace") == WorkPaint.MOVE_PACE and WorkTune.value({}, "laid_rest") == Work.LAID_REST,
		"told nothing, every row is the number the code had")
	var safe := WorkTune.sanitize({"slow_most": 3.5, "rest_most": 90, "pace_of_tide": 2, "move_pace": "fast"})
	var v: Dictionary = safe["values"]
	var said := " ".join(safe["notes"])
	_ok(float(v.get("slow_most", 0.0)) == 3.5, "a number told is taken")
	_ok(float(v.get("rest_most", 0.0)) == float(WorkTune.ROWS["rest_most"]["most"]) and said.contains("rest_most"),
		"one outside its bounds is brought inside them, and said")
	_ok(not v.has("pace_of_tide") and said.contains("pace_of_tide") and not v.has("move_pace") and said.contains("move_pace"),
		"a key with no row, and a value that is no number, are said and left out")
	_ok(WorkTune.value(v, "slow_most") != WorkTune.value({}, "slow_most"),
		"the control: a show's tune changes the number the table reads")
	# As a form (the Episode card's rows): a slider per row, its bounds the row's, a number told standing where it was told
	var form := SchemaForm.new()
	form.show_fields(WorkTune.fields(), {"slow_most": 3.0})
	var sliders := form.find_children("*", "HSlider", true, false)
	var first: HSlider = sliders[0] if not sliders.is_empty() else null
	_ok(sliders.size() == WorkTune.ROWS.size() and first != null and first.min_value == 1.0 and first.max_value == 5.0
		and first.value == 3.0,
		"as a form, each row a slider within its bounds, a number told where it was told (%d sliders)" % sliders.size())
	var loose := WorkTune.fields()
	(loose["rest_most"] as Dictionary).erase("max")
	form.show_fields(loose, {})
	_ok(form.find_children("*", "HSlider", true, false).size() == WorkTune.ROWS.size() - 1,
		"the control: a row with no bound draws no slider")
	form.free()
	# Offered by what the acts use: the brush's numbers to a show that paints, the laid rest to one that sets things down - the
	# control a show whose acts only turn things is offered none
	_ok(WorkTune.fields(["paint"]).keys() == ["slow_most", "rest_most", "move_pace"]
		and WorkTune.fields(["carry", "turn"]).keys() == ["laid_rest"],
		"each law brings the numbers that pace it: %s, %s"
			% [WorkTune.fields(["paint"]).keys(), WorkTune.fields(["carry", "turn"]).keys()])
	_ok(WorkTune.fields(["turn", "clock"]).is_empty(), "the control: acts that only turn things are offered nothing to pace")
	# The Episode card's Pacing rows: shown while the episode offers a row, a row moved handed back - the control: nothing
	# offered, no rows
	var offer := Offer.new()
	offer.offered = WorkTune.fields(["paint"])
	var pacing := EpisodePacing.new(offer.rows, offer.values, offer.set_value)
	root.add_child(pacing)
	pacing.refresh()
	_ok(pacing.visible and pacing.row_count() == 3, "the Pacing rows show what is offered (%d rows)" % pacing.row_count())
	var looks := (pacing.get_script() as Script).get_script_method_list().any(
		func(m: Dictionary) -> bool: return m["name"] == "_process")
	_ok(not looks,
		"...looked at again when its owner says the episode moved, never by a look of its own (no _process)")
	pacing._form.edited.emit("slow_most", 3.0)
	_ok(offer.told.get("slow_most") == 3.0, "a row moved is handed back to the episode")
	offer.offered = {}
	pacing.refresh()
	_ok(not pacing.visible and pacing.row_count() == 0, "the control: nothing offered, no Pacing rows")
	pacing.free()
	if _fails == 0:
		print("table_tune_check: ALL OK")
		quit(0)
		return
	print("table_tune_check: %d FAILED" % _fails)
	quit(1)


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails += 1

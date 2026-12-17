extends "res://tests/unit_ok_case.gd"

## episode_rows_unit - the rows of a show made in steps ([EpisodeRows]) and what a hand changes of it ([EpisodeHand]), for a show
## unlike any of data/pipelines/: tests/fixtures/pipelines/two_voices.json, which has no set, no cards and no acts.
##
##   a unit of tests/note/note_units_check.gd (`-- --only=episode_rows_unit`)
##
## - What is listed is its `card`'s: a group a turn, each saying what its row says, then the script under none (control: a step
##   its card does not list is no row). A row kept beside the steps stands only while its maker says so (control: it does). A step
##   says what it came to, and what one made again throws away (control: nothing is, before it is made).
## - A group's own redo makes its steps again and all made from them, but one locked stays.
## - What a hand writes is kept and a version back; what its row says follows is made again (control: nothing does where nothing
##   was changed), and undone it is what it was. A change of a step not made is refused.

const ROOT := "user://episode_rows_unit"
const FILE := "res://tests/fixtures/pipelines/two_voices"

var _ran: Array = []
var _landed: Array = []


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	_check()
	Pipeline._held.erase("two_voices")
	Rules.clear()
	Files.remove_tree(ROOT)
	print("episode_rows_unit: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	quit(0 if _fails == 0 else 1)


func _check() -> void:
	Files.remove_tree(ROOT)
	_ok(Rules.hold("fixture/two_voices", FileAccess.get_file_as_string(FILE + ".md")).is_empty(), "its words are sound")
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE + ".json"))
	var by := Pipeline.new(Schema.filled(doc, Pipeline.SCHEMA), "two_voices")
	_ok(by.problems().is_empty(), "its file is sound: %s" % "\n  ".join(by.problems()))
	var wrong := doc.duplicate(true)
	((wrong["card"] as Dictionary)["lists"] as Array).append("nobody")
	_ok(Pipeline.new(Schema.filled(wrong, Pipeline.SCHEMA), "two_voices").problems().size() == 1,
		"control: a card that lists what no row is, is said")
	Pipeline._held["two_voices"] = by
	var ep := Episode.at_dir(ProjectSettings.globalize_path(ROOT.path_join("show").path_join("7")), "two_voices")
	ep.given = {"turns": 2}
	var maker := ShowProducer.new(ep, {"title": "Long Distance", "turns": 2, "voices": ["Ada", "Bo"]})
	var rows := EpisodeRows.new(by)
	var runs := func(steps: Array, _remake: bool, _note: String, _follow := false, _part := 0) -> void: _ran.append(steps)
	rows.run = runs
	rows.moved = func() -> void: pass
	rows.tell = func(_text: String) -> void: pass
	_ok(rows.made_steps().is_empty() and not rows.made_shown(), "control: with no episode, no rows")
	rows.show(ep, maker)
	_listed(rows, ep)
	_hand(ep, maker, runs)


## A maker beside the steps whose row stands as [member on] says.
class Beside:
	extends RefCounted
	var on := false

	func stands() -> bool:
		return on

	func step_row(_step: String, _r: PipelineRow) -> void:
		pass

	func step_redo(_step: String) -> void:
		pass


func _listed(rows: EpisodeRows, ep: Episode) -> void:
	_ok(rows.made_steps() == ["caller:1", "answerer:1", "caller:2", "answerer:2", "script"], "its card's lists in order: %s"
		% [rows.made_steps()])
	var beside := Beside.new()
	rows.beside["script"] = beside
	_ok(not rows.made_steps().has("script"), "a row kept beside the steps that says it does not stand is not listed")
	beside.on = true
	_ok(rows.made_steps().has("script"), "control: ...and is, once it stands")
	rows.beside.erase("script")
	var row := _row(rows, "caller:2")
	_ok(row.group == "Turn 2" and row.state == "missing" and row.said.is_empty() and row.asks.is_empty(),
		"a turn is a group, nothing made in it yet")
	ep.write_text("caller:1", "I am out past the last lamp.")
	ep.write_json("call:1", {"hour": 3})
	ep.write_text("answerer:1", "You are closer than you think.")
	row = _row(rows, "caller:1")
	_ok(row.said == "7 words" and row.state != "missing", "what it came to is said: %s" % row.said)
	_ok(row.asks.contains("Answerer 1") and not row.asks.contains("Script"), "what made again throws away is named: %s"
		% row.asks)
	_ok(rows.made_group_said("Turn 1") == "at 3 o'clock" and rows.made_group_said("Turn 2").is_empty(),
		"a group says its hour: %s" % rows.made_group_said("Turn 1"))
	_ran.clear()
	rows.made_group_again("Turn 1").redo.call()
	_ok(_ran.size() == 1 and (_ran[0] as Array).slice(0, 2) == ["caller:1", "answerer:1"],
		"a group's redo makes its steps again: %s" % [_ran])
	ep.set_kept("caller:1", true)
	_ran.clear()
	rows.made_group_again("Turn 1").redo.call()
	_ok(_ran.size() == 1 and not (_ran[0] as Array).has("caller:1"), "one locked stays: %s" % [_ran])
	ep.set_kept("caller:1", false)


func _row(rows: EpisodeRows, step: String) -> PipelineRow:
	rows.made_steps()
	var r := PipelineRow.new(step, step)
	rows.step_row(step, r)
	return r


func _hand(ep: Episode, maker: ShowProducer, runs: Callable) -> void:
	var hand := EpisodeHand.new(func() -> Episode: return ep, func() -> ShowProducer: return maker, runs)
	hand.landed.connect(func(step: String, err: String) -> void: _landed.append([step, err]))
	ep.write_text("script", "All of it.")
	_ran.clear()
	_ok(hand.undo()["error"] == "nothing has been changed here yet", "control: nothing changed, nothing to undo")
	var write := func() -> String: return ep.write_text("caller:1", "I see your window.")
	_ok(hand.change("caller:1", write).is_empty() and ep.kept("caller:1"), "a hand's words are kept")
	_ok(_ran == [["script"]] and _landed == [["caller:1", ""]], "and the script follows: %s %s" % [_ran, _landed])
	var back := hand.undo()
	_ok(back["step"] == "caller:1" and String(back["error"]).is_empty() and ep.read_text("caller:1")
		== "I am out past the last lamp.", "undone, it is what it was: %s" % back)
	_ran.clear()
	var refused := hand.change("caller:1", func() -> String: return "no")
	_ok(refused == "no" and _ran.is_empty(), "control: one that was not written has nothing follow")
	_ok(not hand.change_map("call:2", func(_m: Dictionary) -> String: return "").is_empty(), "a step not made cannot be changed")
	_ok(not hand.ask("caller:1", "the window", " ").is_empty(), "an ask with no words is refused")

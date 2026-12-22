extends "res://tests/check_case.gd"

## episode_rows_check - an episode of a table show, as rows of the note's Pipeline card ([EpisodesCard], [MadeSteps]).
##
##   godot --headless --path . --script tests/reading/episode_rows_check.gd
##
## Every step the episode has is a row (the control: the fixture has steps) and no menu stands anywhere on the card or the list; a
## card's rows stand under its name. Every ⟳ says one thing, each its own. What throws other finished work away says so: Plan asks
## first, naming what goes - and a new Cloth does not (the control), for its depth is remade with it, nor the Close, for the
## script is only the readings put together. And only when that work exists (the control: the same row, on an episode with nothing
## made after it, asks nothing). A ⟳ only what can start: one whose inputs are not made is not offered, saying so. While the
## episode is being made other ⟳ buttons accept queued requests; an active or queued step takes no duplicate. Pressed and
## answered, no file goes: the step is made again over what stands, and what was made from it goes stale (the control: invalidate,
## which moves them a version back, out of place). No row carries a lock to set; a step a hand kept is let go by its ⟳. Generate
## includes stale unlocked outputs even when every file exists; Script, kept with no ⟳, can be let go. An unused optional Voice
## recording leaves a completed 15-step tally at 15; requested and saved recordings count normally. A take being said is its
## episode's alone: left, the episode stops it (the control: opened again, it goes on), a take still stopping for another is not
## this one's, Stop stops this episode's take and holds it back (the control: another's take is not busy), and a take is never
## kept into an episode thrown away while it was said. What it takes with it is worked out once, the same as [method
## Episode.dependents] says for every step (the control: a card's painting takes its reading), and read again only when the
## episode's files change (the control: a new file).

const ROOT := "user://episode_rows_check"
const Stub := preload("res://tests/ui/pipeline_stub_section.gd")

var _ed: Object
var _show: Object
var _pipe: Object
var _ep: Episode


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	var settings := root.get_node_or_null("Settings")
	if settings != null:
		settings.set("_read_only", true)
	var was: String = Episode.root
	Episode.root = ROOT
	_ed = (load("res://src/reading/reading_panel.gd") as GDScript).new()
	_ed.set("workspace", "table")
	_ed.call("_build_panel")
	(_ed.get("_doc") as Object).set("_sync", false)
	(_ed.get("_doc") as Object).set("_fields", {"title": "Rows"})
	_show = (_ed.get("_block_cards") as Dictionary)["table"]
	_pipe = _ed.call("pipeline")
	(_show.get("_knobs") as Dictionary)["show"] = "rows"
	(_show.get("_knobs") as Dictionary)["seed"] = 5
	_show.call("_open_episode")
	_ep = _show.get("_episode")
	_check()
	_stale_rows()
	_optional_voice()
	_ed.free()
	Episode.root = was
	Files.remove_tree(ROOT)
	print("episode_rows_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## [param steps], made: their files, as the episode finds them.
func _write(steps: Array) -> void:
	for s: Variant in steps:
		var path: String = _ep.file_of(String(s))
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string("{}" if path.ends_with(".json") else "Some words here.")
		f.close()


func _redo(key: String) -> Button:
	return _row(key)["redo"]


func _check() -> void:
	_ep.write_json("plan", {"episode_title": "Rows", "spread": {"positions": [{"name": "Past"}, {"name": "Future"}]}})
	_write(["image:surface", "image:backdrop"])
	_pipe.call("refresh")
	# Every step is a row
	var missing := []
	var all: Array = _ep.steps()
	for s: Variant in all:
		if _row(String(s)).is_empty():
			missing.append(s)
	_ok(all.size() > 10 and missing.is_empty(), "every one of the episode's %d steps is a row (not: %s)"
		% [all.size(), str(missing)])
	_ok(_menus(_show) == 0 and _menus(_pipe) == 0, "no menu on the card or the list")
	_ok((_pipe.call("group_names") as Array).has("Card 1") and (_pipe.call("group_names") as Array).has("Table"),
		"a card's rows stand under its name: %s"
		% str((_pipe.call("group_names") as Array)))
	var says := {}
	for key: Variant in ["plan", "image:surface", "image:backdrop", "table", "say:intro", "design:1", "image:card:1", "say:1",
		"say:close"]:
		says[_redo(key).tooltip_text] = true
	_ok(says.size() == 9, "every ⟳ says one thing, each its own: %s" % str(says.keys()))
	_ok(_redo("draw").modulate.a == 0.0 and _redo("script").modulate.a == 0.0,
		"a step that cannot be made again by itself has none: the draw is the seed's, the script its readings'")

	# What it throws away
	_ok(not _asks_first("say:intro") and not _redo("say:intro").tooltip_text.contains("goes stale"),
		"control: with nothing made from it yet, its ⟳ asks nothing - the same row asks once there is")
	_ep.write_json("draw", {"cards": [{"name": "The Tower", "key": "tower"}, {"name": "The Moon", "key": "moon"}], "deck_n": 78})
	_write(["design:1", "image:back", "table", "image:height", "image:card:1", "check:1", "say:intro", "say:1", "say:2",
		"say:close", "script"])
	_pipe.call("refresh")
	var plan := _redo("plan")
	_ok(_asks_first("plan") and plan.tooltip_text.contains("Card 1 Design") and plan.tooltip_text.contains("more"),
		"Plan throws the episode away: it asks, saying what (%s)" % plan.tooltip_text.replace("\n", " "))
	_ok(_asks_first("image:card:1") and _redo("image:card:1").tooltip_text.contains("Card 1 Reading"),
		"a painting throws its reading away, and says so")
	_ok(_asks_first("say:intro"), "the intro, asking nothing a moment ago, now has readings to take with it")
	_ok(not _asks_first("image:surface") and not _asks_first("image:backdrop"),
		"control: a new cloth or room keeps the table, and its depth is remade with it: it does not ask")
	_ok(not _asks_first("say:close"),
		"control: the close takes only the script, which is the readings put together: it does not ask")

	# A ⟳ only what can start
	Files.remove(_ep.file_of("say:1"))
	_pipe.call("refresh")
	_ok(_redo("say:2").disabled and _redo("say:2").tooltip_text.contains("once what it is made from is made")
		and not _redo("say:intro").disabled,
		"one whose inputs are not made is not offered, saying so (the control: the intro, whose are, is)")
	_write(["say:1"])
	_pipe.call("refresh")

	# While it is made (the list built again since: a row made carries a lock)
	plan = _redo("plan")
	_ok(not plan.disabled, "made and idle, its ⟳ is offered")
	_producer().running = true
	_producer()._jobs["table"] = "episode_rows_check"
	_pipe.call("refresh")
	_ok(not plan.disabled and not _redo("say:close").disabled and _redo("table").disabled,
		"while Set is being made, other rows accept requests and the active row takes no duplicate")
	_producer().again = ["say:close"]
	_pipe.call("refresh")
	_ok(_redo("say:close").disabled and _row("say:close")["row"].state == "queued"
		and _row("say:close")["row"].queueable and not _redo("say:intro").disabled,
		"a queued row says so and takes no duplicate, while other rows remain available")
	_producer().again.clear()
	_producer()._jobs.clear()
	_producer().running = false

	# Once, and the same
	var map: Dictionary = _ep.all_dependents()
	var differs := []
	for s: Variant in map:
		var a: Array = (map[s] as Array).duplicate()
		var b: Array = _ep.dependents(String(s)).duplicate()
		a.sort()
		b.sort()
		if a != b:
			differs.append(s)
	_ok(differs.is_empty() and (map["image:card:1"] as Array).has("say:1"),
		"what each takes with it, worked out at once, is what Episode.dependents says of every step (a painting takes its reading)")
	var rows: Object = _show.get("rows")
	rows.call(&"fresh")
	_pipe.call("refresh")
	_ok(not bool(rows.call(&"fresh")), "unchanged, the episode's files are not read again")
	_write(["acts"])
	_ok(bool(rows.call(&"fresh")), "the control: a new file, and they are")
	Files.remove(_ep.file_of("acts"))

	# Pressed and answered
	_pipe.call("refresh")
	_redo("image:card:1").pressed.emit()
	_ok(_ep.has("image:card:1") and _pipe.get("asking") != null, "pressed: it asks, nothing thrown away yet")
	(_pipe.get("asking") as ConfirmationDialog).canceled.emit()
	_ok(_ep.has("image:card:1") and _ep.has("say:1"), "no: all still there")
	_redo("image:card:1").pressed.emit()
	(_pipe.get("asking") as ConfirmationDialog).confirmed.emit()
	_ok(_ep.has("image:card:1") and _ep.has("say:1") and _ep.has("design:1") and _ep.has("image:surface"),
		"yes: no file goes - the painting is made again over what stands, and its reading goes stale")
	_pipe.call("refresh")
	_ok(_section().told.contains("read-only"), "a read-only process makes nothing, and says so over the rows")
	_ok(_ep.invalidate("image:card:1").has("say:1") and not _ep.has("image:card:1") and not _ep.has("say:1")
		and not _ep.versions("image:card:1").is_empty(), "the control: invalidate takes them out of place, each a version back")
	_write(["image:card:1", "check:1", "say:1", "say:2", "say:close", "script"])

	# No step is locked by a press: one a hand kept is let go by its ⟳
	_pipe.call("refresh")
	_ok(_row("say:1").get("lock") == null, "a made row carries no lock")
	_ep.set_kept("say:1", true)
	_pipe.call("refresh")
	_ok(_row("say:1").get("lock") == null and _ep.kept("say:1"), "...nor one a hand kept, which has its ⟳")
	_redo("say:1").pressed.emit()
	var asked: Variant = _pipe.get("asking")
	if asked is ConfirmationDialog:
		(asked as ConfirmationDialog).confirmed.emit()
	_ok(not _ep.kept("say:1"), "its ⟳ lets it go")
	_ep.set_kept("say:1", true)

	# ✎ on a row: what it made, changed by hand, kept as a hand's version
	_pipe.call("refresh")
	_ok(_row("script").get("edit") is Button and _row("say:intro").get("edit") is Button
		and _row("plan").get("edit") is Button and _row("image:surface").get("edit") is Button,
		"the script, a passage, the plan and a picture each carry a ✎: %s" % str(["script", "say:intro", "plan", "image:surface"].map(func(k: String) -> bool: return _row(k).get("edit") is Button)))
	Files.remove(_ep.file_of("say:2"))
	_pipe.call("refresh")
	_ok(_row("say:2").get("edit") == null, "the control: a step not made carries none")
	_write(["say:2"])
	_pipe.call("refresh")
	(_row("say:intro")["edit"] as Button).pressed.emit()
	var w: SourceWindow = _show.get("_source_window")
	_ok(w._ask_row.visible and w._ask_b.text == "Ask the reader again" and not w.ask_again("  ").is_empty() and w.visible,
		"a passage's window offers its reader asked again with a note (the control: no note, nothing asked)")
	var back: int = _ep.versions("say:intro").size()
	w.text_edit.text = "Hello, by hand."
	_ok(w.apply().is_empty() and _ep.read_text("say:intro") == "Hello, by hand." and _ep.kept("say:intro")
		and _ep.versions("say:intro").size() == back + 1,
		"a passage's ✎: its words, written as a hand's version, kept, what stood a version back")
	# ...and its versions: the words before the hand's put back from the same window, the hand's a version back
	_ok(w._versions.visible and w._versions.item_count >= 1, "the window offers the versions kept (%d)" % w._versions.item_count)
	w.open_on("Intro", _ep.read_text("say:intro"), _show)
	var vcount: int = _ep.versions("say:intro").size()
	_ok(w.put_back(vcount - 1).is_empty() and _ep.read_text("say:intro") != "Hello, by hand." and w.text_edit.text
		== _ep.read_text("say:intro")
		and _ep.versions("say:intro").size() == vcount + 1, "a version put back is shown, what stood a version back")
	(_row("plan")["edit"] as Button).pressed.emit()
	var plan_was: String = _ep.read_text("plan")
	w.text_edit.text = "{ not json"
	_ok(not w.apply().is_empty() and w.visible and _ep.read_text("plan") == plan_was,
		"the control: JSON that does not parse is refused, the window open, the file as it was")
	w.text_edit.text = JSON.stringify({"episode_title": "Retitled by hand", "spread": {"name": "", "positions": []}})
	_ok(w.apply().is_empty() and String((_ep.read_json("plan") as Dictionary)["episode_title"]) == "Retitled by hand"
		and _ep.kept("plan"),
		"the plan's ✎: its JSON taken back, kept")
	# The episode's entry counts its script's words, its marks left out, once there is a script
	Files.remove(_ep.file_of("script"))
	_show.call("_refresh")
	_ok(_entry_line().ends_with("no script yet"), "CONTROL: no script, no words on its entry (%s)" % _entry_line())
	_ep.write_text("script", "<!-- table: intro -->\nHello from the first line.\n")
	_show.call("_refresh")
	_ok(_entry_line() == "#%d · 5 words" % _ep.seed, "its entry counts the script's words: %s" % _entry_line())
	Files.remove(_ep.file_of("script"))
	var pic := Image.create(8, 8, false, Image.FORMAT_RGB8)
	pic.fill(Color(0.9, 0.1, 0.2))
	var own := ProjectSettings.globalize_path(ROOT).path_join("own.png")
	pic.save_png(own)
	_ok(String((_show.get("hand") as Object).call(&"picture", "image:surface", own)).is_empty() and _ep.kept("image:surface")
		and Image.load_from_file(_ep.file_of("image:surface")).get_pixel(2, 2).r > 0.8,
			"a picture of one's own, imported over the cloth, kept")
	# The real episode rows expose saved work through the shared Pipeline action.
	_ep.write_json("plan", {"episode_title": "Interrupted", "spread": {"positions": [{"name": "One", "work": "lift a cup"}]}})
	var p := _producer()
	var dir: String = _ep.job_dir("acts")
	var tools := PaperEpisode.tools_of(_ep, "acts")
	tools._looks = 29
	AgentResume.save(dir, tools, 1, 0)
	AgentResume.write_json(dir.path_join(AgentResume.REQUEST), {"version": AgentResume.VERSION, "step": "acts",
		"script": String(AskedSteps.SCRIPTS["draft_tools"]), "job": {"backend": "claude", "system": "s", "prompt": "p"},
		"inputs": AskedSteps.of(p)._resume_inputs("acts"), "output": ""})
	tools.release()
	_pipe.call("refresh")
	var resume_row: Dictionary = _row("acts")
	_ok(resume_row.get("make") is Button and resume_row["make"].text == "Resume" and resume_row["make"].disabled
		and _asks_first("acts"), "saved Work exposes Resume, respects read-only, and asks before regenerating")
	_ep.write_json("table", {"things": []})
	_pipe.call("refresh")
	_ok(_row("acts").get("make") == null, "changed inputs remove Resume from the real episode row")


func _stale_rows() -> void:
	(_show.get("_knobs") as Dictionary)["seed"] = 6
	_show.call("_open_episode")
	_ep = _show.get("_episode")
	_ep.write_json("plan", {"episode_title": "Stale rows", "spread": {"positions": [{"name": "One"}]},
		"staging": {"source": "none"}, "work_intro": "Turn the tile"})
	_ep.write_json("draw", {"cards": []})
	_ep.write_json("table", {"things": []})
	_ep.write_json("acts", {"acts": []})
	for step: Variant in _ep.steps():
		if not _ep.has(String(step)):
			_write([step])
		_ep.note_made(String(step), "gate")
	_ep.set_kept("say:1", true)
	_ep.set_kept("script", true)
	_pipe.call("refresh")
	var rows: Object = _show.get("rows")
	rows.call(&"fresh")
	_ok(not _section().missing() and _offers() != "generate", "a fresh episode has nothing for Generate")
	_ep.write_json("acts", {"acts": [], "revision": "new work"})
	_ep.note_made("acts", "gate")
	_ok(bool(rows.call(&"fresh")), "a file that says what steps there are, written again, lists the rows again")
	_ep.write_text("say:1", "Updated narration.")
	_ep.note_made("say:1", "gate")
	_pipe.call("refresh")
	_ok(_ep.complete() and _ep.stale("say:intro") and _ep.stale("say:close") and _ep.stale("script")
		and _section().missing() and _offers() == "generate",
		"Generate offers stale unlocked Intro and Close when every episode file already exists")
	_ok(not bool(rows.call(&"fresh")), "the control: a passage written again leaves the list as it was")
	for step: Variant in ["say:intro", "say:close"]:
		_ep.set_kept(step, true)
	_pipe.call("refresh")
	_ok(not _section().missing() and _offers() != "generate",
		"locked stale outputs are preserved by Generate")
	var script_lock: Variant = _row("script").get("lock")
	_ok(script_lock is Button and _ep.kept("script"), "Script exposes its saved lock despite having no regeneration button")
	if script_lock is Button:
		_ok(not (script_lock as Button).tooltip_text.contains("Its ⟳"),
			"a lock's tooltip does not name a regeneration button its row lacks")
		(script_lock as Button).pressed.emit()
	_pipe.call("refresh")
	_ok(not _ep.kept("script") and _section().missing() and _offers() == "generate",
		"unlocking stale Script immediately offers Generate without changing the file list")
	_pipe.call("generate")
	_ok(_section().told.contains("read-only"), "Generate reaches the episode with only stale unlocked Script to make")


func _optional_voice() -> void:
	var counter: Object = (load("res://src/ui/pipeline_card.gd") as GDScript).new()
	var section := Stub.new("Optional voice")
	section.has_missing = false
	var completed: Array = []
	for i in 15:
		var row := PipelineRow.new("completed_%d" % i, "Completed")
		row.state = "made"
		completed.append(row)
	counter.call("add", section)
	var voice: PipelineRow = (_show.call("pipeline") as MadeSteps).row_of("take")
	section.listed = completed + [voice]
	counter.call("refresh")
	_ok(String(counter.call(&"tally")) == "15" and voice.said.contains("on its own")
		and not bool((_show.get("take") as Object).call(&"busy")),
		"a Voice recording not yet said leaves a completed pipeline at 15 made, and a test never says it on its own")
	_ok(not voice.open and (counter.call("row", "take") as Dictionary)["redo"].disabled,
		"without a ready voice, the recording action is unavailable even when Script exists")
	(_show.get("take") as Object).set("_saying", _ep.dir)
	section.listed = completed + [(_show.call("pipeline") as MadeSteps).row_of("take")]
	counter.call("refresh")
	_ok(String(counter.call(&"tally")) == "15/1",
		"the control: a recording explicitly being made counts as work in progress")
	(_show.get("take") as Object).set("_saying", _ep.dir + "_another")
	section.listed = completed + [(_show.call("pipeline") as MadeSteps).row_of("take")]
	counter.call("refresh")
	_ok(String(counter.call(&"tally")) == "15",
		"a take still stopping for an episode left is not this episode's")
	# ...left: the take being said of it is stopped (the control: opening the episode it is of stops nothing)
	(_show.get("take") as Object).set("_stop", {})
	(_show.get("take") as Object).set("_saying", _ep.dir)
	_show.call("_open_episode")
	_ok(not bool(((_show.get("take") as Object).get("_stop") as Dictionary).get("stop", false)),
		"the control: the episode the take is of, opened again, keeps it going")
	(_show.get("take") as Object).set("_saying", _ep.dir + "_another")
	_show.call("_open_episode")
	_ok(bool(((_show.get("take") as Object).get("_stop") as Dictionary).get("stop", false)),
		"an episode left while its take is said stops it")
	# ...and Stop stops it, and holds it back from being said again on its own (the control: another episode's take is not busy)
	_ok(not bool((_show.get("rows") as Object).call("made_busy")),
		"the control: a take still stopping for another episode leaves this one not busy")
	(_show.get("take") as Object).set("_stop", {})
	(_show.get("take") as Object).set("_saying", _ep.dir)
	_ok(bool((_show.get("rows") as Object).call("made_busy")), "this episode's take being said is work Stop can stop")
	(_show.get("rows") as Object).call("made_stop")
	_ok(bool(((_show.get("take") as Object).get("_stop") as Dictionary).get("stop", false))
		and not String((_show.get("take") as Object).get("_stopped")).is_empty(),
		"Stop stops the take being said, and it is not said again on its own until what it is said from changes")
	(_show.get("take") as Object).set("_stopped", "")
	(_show.get("take") as Object).set("_saying", "")
	# ...and a take is never kept into an episode thrown away while it was said: its folder does not come back
	var gone := Episode.open("rows", 987654)
	DirAccess.make_dir_recursive_absolute(gone.dir)
	var said: String = _ep.dir.path_join("gone_take.wav")
	var gw := FileAccess.open(said, FileAccess.WRITE)
	gw.store_string("RIFF")
	gw.close()
	var gs := FileAccess.open(said.get_basename() + ".json", FileAccess.WRITE)
	gs.store_string(JSON.stringify({"sig": "x", "words": []}))
	gs.close()
	Files.remove_tree(gone.dir)
	_ok(not gone.keep_take(said).is_empty() and not DirAccess.dir_exists_absolute(gone.dir),
		"a take is never kept into an episode that is gone, nor its folder made again")
	var scratch: String = _ep.dir.path_join("recorded_voice.wav")
	var wav := FileAccess.open(scratch, FileAccess.WRITE)
	wav.store_string("RIFF")
	wav.close()
	var side := FileAccess.open(scratch.get_basename() + ".json", FileAccess.WRITE)
	side.store_string(JSON.stringify({"sig": (_show.get("take") as Object).call("sig"), "words": [{"text": "Hello", "t1": 1.0}]}))
	side.close()
	_ok(_ep.keep_take(scratch).is_empty(), "a saved recording is kept in the test's episode")
	section.listed = completed + [(_show.call("pipeline") as MadeSteps).row_of("take")]
	counter.call("refresh")
	_ok(String(counter.call(&"tally")) == "16",
		"the control: a matching saved Voice recording counts as completed")
	_ep.write_text("script", _ep.read_text("script") + " A changed script.")
	section.listed = completed + [(_show.call("pipeline") as MadeSteps).row_of("take")]
	counter.call("refresh")
	_ok(String(counter.call(&"tally")) == "15/1",
		"the control: a saved recording made stale by changed words remains visible as stale work")
	counter.free()


## Row [param key] of the Pipeline card: its widgets by name.
func _row(key: String) -> Dictionary:
	return _pipe.call("row", key)


## Whether row [param key]'s ⟳ asks before it throws other work away.
func _asks_first(key: String) -> bool:
	return _pipe.call("asks_first", key)


## The episode card's producer.
func _producer() -> ShowProducer:
	return _show.get("_producer")


## The episode card's section of the Pipeline card.
func _section() -> MadeSteps:
	return _show.get("_section")


func _menus(node: Node) -> int:
	var n := 1 if node is MenuButton else 0
	for c in node.get_children():
		n += _menus(c)
	return n


# What the open episode's entry on the card says under its name, "" where it lists none.
func _entry_line() -> String:
	for e: Node in (_show.get("_list") as VBoxContainer).get_children():
		if e is EntryCard and int(e.get_meta("seed", -1)) == _ep.seed:
			return (e as EntryCard).line_label.text
	return ""


# What the Pipeline's button does now ([PipelineState]).
func _offers() -> String:
	return (_pipe.get("_button") as StateButton).state.action

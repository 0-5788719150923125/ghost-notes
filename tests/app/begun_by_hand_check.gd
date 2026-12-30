extends "res://tests/probe_case.gd"

## begun_by_hand_check - an episode a person makes with nobody to ask, through the real main scene and with folders of the test's
## own, on a machine with every agent's program hidden:
##
##   tests/run_boot_probe.sh tests/app/begun_by_hand_check.gd 280
##
## - "+" offers a show, lit (its tooltip still says which agents could be had).
## - An episode with nothing made offers to be written by hand, and makes nothing until it is asked to (the control).
## - Asked, it has a plan under the note's title, the table its number draws and a script with no word in it, which opens; nothing
##   waits for anybody. The table says its code, and the code draws the same table again.
## - It plays, with no voice up: its time moves and what is on its table stands.
## - Words written into its script are its words, and the silence stays; its table is left as it was.

const App := preload("res://tests/app_reach.gd")
const AGENT_PROGRAMS := ["claude", "codex", "grok", "aws", "muse"]

var _main: App.Main
# (a folder a run: two of them at once would each take away the other's)
var _root := "user://begun_by_hand_check_%d" % OS.get_process_id()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Files.remove_tree(_root)
	NoteStore.root = _root.path_join("notes")
	Episode.root = _root.path_join("table")
	for prog: String in AGENT_PROGRAMS:
		Deps._resolved[prog] = ""
	# (its set stood as the app stands it, on a worker)
	EpisodeSetPart.away_in_tests = true
	_main = preload("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _frames(20)
	_ok(Components.cannot_attach("table", ["copies"]).is_empty(), "a show can be attached with no agent installed (%s)"
		% Components.cannot_attach("table", ["copies"]))
	App.open(_main, NoteStore.create("Plain talk", "", {"table": {}, "format": {"use": "table"}}))
	var panel: ReadingPanel = null
	var card: EpisodesCard = null
	for i in 3000:
		for n in _main.find_children("*", "ReadingPanel", true, false):
			panel = n as ReadingPanel
		for n in _main.find_children("*", "EpisodesCard", true, false):
			card = n as EpisodesCard
		if panel != null and panel._host != null and card != null and card.open_episode() != null:
			break
		await get_tree().process_frame
	_ok(card != null, "its note opens")
	if card == null:
		return _end()
	panel._host.stop()
	await _frames(30)
	var ep := card.open_episode()
	var write: Array = card._list.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Write it yourself")
	_ok(not ep.has("plan") and write.size() == 1, "control: nothing is made, and it offers to be written by hand (%d)"
		% write.size())
	if write.is_empty():
		return _end()
	# (a test's launch makes nothing: let for the press alone, every folder it writes in the test's own)
	Settings.allow_writes_for_test()
	(write[0] as Button).pressed.emit()
	Settings.set("_read_only", true)
	var from := Time.get_ticks_msec()
	while (card.open_episode() == null or not card.open_episode().has("script") or card._script_window == null) \
			and Time.get_ticks_msec() - from < 20000:
		await get_tree().process_frame
	ep = card.open_episode()
	var plan: Variant = ep.read_json("plan")
	_ok(plan is Dictionary and String((plan as Dictionary)["episode_title"]) == "Plain talk",
		"it is planned, under the note's title")
	var set: Variant = ep.read_json("table")
	_ok(set is Dictionary and ((set as Dictionary)["things"] as Array).size() >= 3, "its table is set")
	_ok(ep.has("script") and ReadingPlan.unspoken(ep.script()), "its script has no word in it (%s)" % ep.script().left(200))
	_ok(card._script_window != null and card._script_window.visible, "...and opens")
	_ok(not card.making() and not card._producer.needs_work(), "nothing waits for anybody (%s)" % [ep.steps()
		.filter(func(s: String) -> bool: return not ep.has(s))])
	var world: Array[Used] = EpisodeUsed.world(ep.dir)
	var code := world[0].copies if not world.is_empty() else ""
	var said := SeededWorld.read_code(code)
	_ok(not said.is_empty() and JSON.stringify(SeededWorld.made(said["kind"], said["seed"]).file, "", true)
		== JSON.stringify(set, "", true),
		"its code (%s) draws the same table again" % code)
	from = Time.get_ticks_msec()
	while not Spectrum.transport_can_play() and Time.get_ticks_msec() - from < 20000:
		await get_tree().process_frame
	_ok(Spectrum.transport_can_play() and not panel._host.is_up(), "Play is lit, with no voice up")
	Spectrum.transport_play()
	from = Time.get_ticks_msec()
	var longest := 0
	var last := from
	while Spectrum.current.time < 8.0 and last - from < 90000:
		await get_tree().process_frame
		longest = maxi(longest, Time.get_ticks_msec() - last)
		last = Time.get_ticks_msec()
	_ok(Spectrum.current.time >= 8.0, "it plays (%.1f s; the longest frame %d ms)" % [Spectrum.current.time, longest])
	_ok(card._list.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.text != "Write it yourself"),
		"its entry says it is made")
	var shown := Director.shown_format()
	_ok(shown != null and shown.part(EpisodeSetPart) != null, "...at its table")
	await _looked()
	Spectrum.transport_stop()
	var window := card._script_window
	if window == null:
		return _end()
	var was := ep.read_text("table")
	var wrote := window._write(window._text.text + "\n\nGood evening. This is all there is to it.\n")
	_ok(wrote.is_empty() and ep.script().contains("This is all there is to it.") and not ReadingPlan.unspoken(ep.script()),
		"words written in its script are its words (%s)" % wrote)
	await _frames(40)
	print("    (%s: %s)"
		% [ep.dir, DirAccess.get_files_at(ep.dir) if DirAccess.dir_exists_absolute(ep.dir) else PackedStringArray(["gone"])])
	_ok(ep.read_text("table") == was and not card._producer.needs_work(), "...and its table stands as it was, nothing owed")
	_end()


## (for a look at it: a picture where a folder is handed)
func _looked() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_main.find_children("*", "MadeText", true, false).map(func(w: Window) -> void: w.hide())
			await _frames(3)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--shot="))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _end() -> void:
	Files.remove_tree(_root)
	print("begun_by_hand_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)

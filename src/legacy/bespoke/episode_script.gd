extends Window
class_name EpisodeScript

## EpisodeScript - an episode's script, read and edited (its first lines on the Episode card, clicked): every word as it was made,
## its table marks each saying what it is (a picture its name and what it shows, a throw what came of it, [method
## TableProducer.readable_script]), highlighted as a note's words are ([ScriptHighlighter]), every mark one click away beside it
## as the Brief has them ([MarkPalette]), found and replaced in ([FindBar]), and talked over with a writer (Refine…, [TextRefine],
## [WriterChat]) who changes it here as the author watches.
##
## IT SAVES ITSELF, as every text in the app does: a moment after a change stops - a hand's or the writer's - it is written back
## ([QuietSave], [method TableProducer.write_script], its [SaveMark] in the foot): the passages changed here, and only those,
## taken as they stand and never locked; a picture's new words painted again, and that page alone (its own picture, [method
## TableEpisode.page_key]); a picture added or moved. Every other table mark stands as it stood - what was thrown was thrown - and
## one changed is refused, said above the text and on the mark, until the next change; so is a mark among the words that nothing
## plays. The words between table marks, and every mark among them (the studio's acts, looks and head), are the author's. The mark
## under the caret is said in full below it. While nothing typed waits, the window shows the episode as it now stands (a passage
## made again while it was open), each time it or its writer looks.
##
## THE WRITER KNOWS WHAT THE SHOW CAN DO: the format's own rules for a passage's marks (every verb, the things on this episode's
## set and what each takes, the show's sounds, where the eyes go: [method TableProducer.writer_rules]), and after each change it
## makes, what in the marks would not play as written ([method TableProducer.script_faults]). The conversation is kept in the
## episode's folder.
##
## Under the words, the versions the script has had ([TextVersions]): each as what has changed since, the one stopped on made the
## episode's as the window is left - where the show still makes the moves it is marked with, else it is refused and said.
##
## Done, the window's close and the window going away write what waits at once ([method _leave]); a write refused keeps the
## window open, and Done again leaves without it.

var episode: TableEpisode
var producer: TableProducer
## Called after a save is written, for the card to show what it changed.
var saved := Callable()
## Opens every state the script has had ([HistoryWindow]).
var history := Callable()

var _text: CodeEdit
var _said: Label
var _under: Label
var _find: FindBar
var _palette: MarkPalette
var _chat: WriterChat = null
var _refine: TextRefine = null
var _quiet: QuietSave = null
var _versions: TextVersions = null
var _refused := ""              # the text as it was when leaving found its write refused: Done again leaves it unsaved
var _base := ""                 # the script as it was last read or written here: what a save tells apart as changed


func _init() -> void:
	title = "Script"
	visible = false
	transient = true
	min_size = Vector2i(760, 440)
	close_requested.connect(_leave)
	var bg := PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	for side: Variant in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	bg.add_child(margin)
	var col := Controls.column(8)
	margin.add_child(col)
	_said = Label.new()
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.add_theme_color_override("font_color", Color(1.0, 0.75, 0.5))
	_said.visible = false
	col.add_child(_said)
	_text = CodeEdit.new()
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.custom_minimum_size = Vector2(420, 240)
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.highlight_current_line = true
	# Prose, not code: nothing may type a character the author did not.
	_text.auto_brace_completion_enabled = false
	_text.indent_automatic = false
	_text.code_completion_enabled = false
	_text.add_theme_font_size_override("font_size", 16)
	_text.add_theme_constant_override("line_spacing", 6)
	_text.syntax_highlighter = ScriptHighlighter.new("table")
	_text.caret_changed.connect(_say_under)
	_find = FindBar.new(_text)
	# (the words beside the Insert list every editor of marks has: the brief's)
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(split)
	var stack := _find.stack()
	_versions = TextVersions.new(_text, stack, _find, "table")
	split.add_child(_versions.column())
	_palette = MarkPalette.made(_text, "table")
	split.add_child(_palette)
	_text.text_changed.connect(func() -> void: _palette.take_text(_text.text))
	_versions.list = _past
	_versions.keep = func() -> String: return "" if producer == null or _quiet.flush() else _quiet.refused
	_versions.refused = func(why: String) -> void:
		_said.text = "That version is not taken: " + why
		_said.visible = true
	focus_exited.connect(func() -> void: _versions.stop())
	_under = Label.new()
	_under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_under.add_theme_font_size_override("font_size", 12)
	_under.modulate = Color(1, 1, 1, 0.75)
	col.add_child(_under)
	var foot := HBoxContainer.new()
	col.add_child(foot)
	var hint := Label.new()
	hint.text = ("The words between table marks, and the marks among them, are yours. "
		+ "What follows a picture's bar is what it shows: change it and that page is painted again; "
		+ "add one with \"picture new\". Every other table mark is what happened, and stands.")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_theme_font_size_override("font_size", 11)
	hint.modulate = Color(1, 1, 1, 0.55)
	foot.add_child(hint)
	foot.add_child(_find.button())
	foot.add_child(Controls.button("History…", HistoryWindow.TIP, func() -> void:
		if _quiet.flush() and history.is_valid():
			history.call()))
	var refine := Button.new()
	refine.text = "Refine…"
	refine.tooltip_text = ("Talk the script over with a writer: say what to change, and it changes it here as you watch - the words, "
		+ "the hands' marks, what each picture shows and where pictures fall - never what was thrown. "
		+ "Each change is a step Ctrl+Z takes back, and "
		+ "each is saved a moment after it lands.")
	refine.toggle_mode = true
	refine.pressed.connect(func() -> void: _open_refine(refine))
	foot.add_child(refine)
	_quiet = QuietSave.new()
	_quiet.where = "the episode's script"
	_quiet.read = func() -> String: return _text.text
	_quiet.write = _write
	_quiet.written.connect(_on_written)
	_quiet.save_changed.connect(_say_refused)
	add_child(_quiet)
	foot.add_child(SaveMark.of(_quiet))
	var done := Button.new()
	done.text = "Done"
	done.pressed.connect(_leave)
	foot.add_child(done)


## Opened on [param ep]'s script as it stands, over [param over].
func open_on(ep: TableEpisode, p: TableProducer, over: Node) -> void:
	episode = ep
	producer = p
	title = "Script - %s" % String((ep.read_json("plan") as Dictionary).get("episode_title", "")) \
		if ep.read_json("plan") is Dictionary else "Script"
	_text.text = p.readable_script()
	_palette.take_text(_text.text)
	_quiet.took(_text.text)
	_base = _text.text
	_refused = ""
	_text.clear_undo_history()
	_said.visible = false
	_say_under()
	TextField.pop_up(self, over, Vector2(0.82, 0.82))
	_text.grab_focus()
	_versions.look()


## The script's versions from the history, each as this window reads one.
func _past() -> Array:
	var ep := episode
	var p := producer
	var place := History.place_in(ep.dir)
	if place.is_empty():
		return []
	var got: Array = await History.versions(place.path_join("script.md"), ep.read_text("script"))
	for v: Dictionary in got:
		v["text"] = p.readable_script(String(v["text"]))
	return got


## Done or the window's close: what changed saved, then closed - or, where the save is refused, left open saying why, and closed
## unsaved on the next.
func _leave() -> void:
	if not _versions.stop().is_empty():
		return
	if _text.text == _refused or producer == null or _quiet.flush():
		hide()
		return
	_refused = _text.text
	_said.text = _quiet.refused + "\nDone again closes it without saving; Ctrl+Z takes back each change."


## [param text] written back ([QuietSave]'s writer): "" where it was, else why not.
func _write(text: String) -> String:
	return producer.write_script(text, _base) if producer != null else "no episode is open"


## A write in: the text as the episode now reads it, where that differs (a picture added takes its number), the caret where it
## was; and the card told.
func _on_written() -> void:
	_show(producer.readable_script())
	if saved.is_valid():
		saved.call()


## [param now] (the script as the episode reads it) shown, the caret where it was, and taken as what is kept.
func _show(now: String) -> void:
	_base = now
	if now == _text.text:
		return
	var line := _text.get_caret_line()
	var col := _text.get_caret_column()
	_text.text = now
	_text.set_caret_line(mini(line, _text.get_line_count() - 1))
	_text.set_caret_column(col)
	_quiet.took(now)


## The script as the episode now reads it, where nothing typed here waits to be saved: a passage made again while the window
## stood open shows as it was made.
func _fresh() -> void:
	if producer == null or episode == null or _quiet.save_state() != "saved":
		return
	_show(producer.readable_script())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_IN and visible:
		_fresh()


## A write refused is said above the text, until the next change is written.
func _say_refused() -> void:
	_said.visible = not _quiet.refused.is_empty()
	_said.text = _quiet.refused


## The table mark on the caret's line, said in full: what it is, and whether it may be changed.
func _say_under() -> void:
	var line := _text.get_line(_text.get_caret_line()) if _text.get_line_count() > 0 else ""
	var m := RegEx.create_from_string(TableProducer.MARK_RX).search(line)
	if m == null:
		_under.text = ""
		return
	var kind := m.get_string(1)
	var said := m.get_string(3).strip_edges()
	_under.text = ("%s %s: %s" % [kind.capitalize(), m.get_string(2), said if not said.is_empty() else "(nothing more)"]) \
		+ ("  - its words may be changed" if kind == "picture" else "  - stands as it happened")


# --- Refine… -------------------------------------------------------------------------------------------------------------

func _chat_of() -> WriterChat:
	if _chat == null:
		_chat = WriterChat.at(TextRefine.folder_for(episode.dir, "script"))
	_chat.read_text = func() -> String:
		_fresh()
		return _text.text
	_chat.apply = func(at: int, gone: int, put: String) -> void: TextRefine.splice(_text, at, gone, put)
	_chat.about = func() -> Dictionary:
		var plan: Variant = episode.read_json("plan")
		return {"what": "one episode's script", "title": String((plan as Dictionary).get("episode_title", ""))
			if plan is Dictionary else "",
			"episode": true, "marks": TextRefine.marks_of("table"),
			"format_rules": producer.writer_rules() if producer != null else ""}
	_chat.check = func(t: String) -> String: return producer.script_faults(t) if producer != null else ""
	return _chat


## The Refine button's toggle: the conversation docked into this window, or folded away ([param button] pressed while open).
func _open_refine(button: BaseButton = null) -> void:
	if episode == null:
		RefineDock.show_on(button, _refine)
		return
	if _refine == null or not is_instance_valid(_refine):
		_refine = TextRefine.new(_chat_of(), "Script")
		add_child(_refine)
	_refine.toggle(self, button)


func _exit_tree() -> void:
	# (the window going away with the note or its card: what changed is kept, as Done keeps it)
	if _quiet != null and _text.text != _refused and producer != null:
		_versions.stop()
		_quiet.flush()
	if _chat != null:
		_chat.let_go()

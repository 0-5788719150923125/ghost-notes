extends Window
class_name MadeText

## MadeText - the words a step of an episode made, read and edited in a window of their own: every word as it was made, a mark
## saying what it is where the step's row says how it `reads_as`, highlighted as a note's words are ([ScriptHighlighter]), every
## mark one click away beside them ([MarkPalette]), found and replaced in ([FindBar]), and talked over with a writer (Refine…,
## [TextRefine], [TalkedOver]) who changes them here as the author watches.
##
## IT SAVES ITSELF, as every text in the app does: a moment after a change stops - a hand's or the writer's - it is written back
## ([QuietSave], [method ShowProducer.take_back], its [SaveMark] in the foot), to what it was made from and only where it changed,
## taken as it stands and never locked. What may not be changed is refused, said above the text and on the mark, until the next
## change. The mark under the caret is said in full below it. While nothing typed waits, the window shows the step as it now
## stands (made again while it was open), each time it or its writer looks.
##
## THE WRITER KNOWS WHAT THE SHOW CAN DO: what the row has it `told`, and after each change it makes, the `faults` of it. The
## conversation is kept in the episode's folder. All three, `reads_as` and what is taken `back` are the step's row's ([method
## ShowProducer.edited], its `edits`), and so is what the window says of it in plain words: its `hint` in the foot, what `ask`
## says on hover, and `line`, what the mark on a line says.
##
## Under the words, the versions there have been ([TextVersions]): each as what has changed since, the one stopped on made the
## episode's as the window is left, or refused and said.
##
## Done, the window's close and the window going away write what waits at once ([method _leave]); a write refused keeps the
## window open, and Done again leaves without it.
##
## Use: MadeText.new("script", the format's parts) (whose marks it has) added to a card, then open_on(episode, producer, card,
## "script"). Test: tests/world/episode_script_check.gd, tests/ui/made_text_check.gd (a caller's turn, in a show of two voices).

var episode: Episode
var producer: ShowProducer
## The step whose words these are.
var step := "script"
## Whose marks they have ([ScriptMarks]), "" for a text with none.
var marks := ""
## The parts of the format its words are shown in, null where that is not known ([method ScriptMarks.for_mode]).
var parts: Variant = null
## Called after a save is written, for whoever opened it to show what it changed.
var saved := Callable()

var _text: CodeEdit
var _said: Label
var _under: Label
var _hint: Label
var _ask: Button
var _find: FindBar
var _palette: MarkPalette
var _chat: TalkedOver = null
var _refine: TextRefine = null
var _quiet: QuietSave = null
var _versions: TextVersions = null
var _refused := ""              # the text as it was when leaving found its write refused: Done again leaves it unsaved
var _base := ""                 # the words as they were last read or written here: what a save tells apart as changed


## [param marked] the marks its words have, [param of_parts] the parts of the format they are shown in ([method
## ScriptMarks.for_mode]).
func _init(marked := "", of_parts: Variant = null) -> void:
	marks = marked
	parts = of_parts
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
	_text.syntax_highlighter = ScriptHighlighter.new(marks)
	_text.caret_changed.connect(_say_under)
	_find = FindBar.new(_text)
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(split)
	var stack := _find.stack()
	_versions = TextVersions.new(_text, stack, _find, marks)
	split.add_child(_versions.column())
	_palette = MarkPalette.made(_text, marks, "Speakers", parts)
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
	_hint = Label.new()
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.modulate = Color(1, 1, 1, 0.55)
	foot.add_child(_hint)
	foot.add_child(_find.button())
	_ask = Button.new()
	_ask.text = "Refine…"
	_ask.visible = TalkedOver.offered()
	_ask.toggle_mode = true
	_ask.pressed.connect(func() -> void: _open_refine(_ask))
	foot.add_child(_ask)
	_quiet = QuietSave.new()
	_quiet.where = "the episode"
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


## Opened on what [param made_by] of [param ep] made as it stands, over [param over].
func open_on(ep: Episode, p: ShowProducer, over: Node, made_by := "script") -> void:
	episode = ep
	producer = p
	step = made_by
	var titled := String(ep.fact("titled")) if ep.pipeline.knows("titled") else ""
	title = named() + (" - " + titled if not titled.is_empty() else "")
	_hint.text = _row_says("hint")
	_ask.tooltip_text = _row_says("ask")
	_text.text = _readable()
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


## What the step is called, as its row says.
func named() -> String:
	return String(episode.pipeline.said(step, "label", step)) if episode != null else "Script"


## What the step's row says of [param what] in its `edits`, as it is written there; "" for nothing.
func _row_says(what: String) -> String:
	var edits: Variant = episode.pipeline.said(step, "edits") if episode != null else null
	var said: Variant = (edits as Dictionary).get(what) if edits is Dictionary else null
	return said if said is String else ""


## The words as a person reads them, [param text] a version of them there has been; as they are where the row says no other way.
func _readable(text: Variant = null) -> String:
	var read: Variant = producer.edited(step, "reads_as", text)
	return String(read) if read is String else (String(text) if text != null else episode.read_text(step))


## The words' versions from the history, each as this window reads one.
func _past() -> Array:
	var ep := episode
	var place := History.place_in(ep.dir)
	if place.is_empty():
		return []
	var got: Array = await History.versions(place.path_join(ep.file_of(step).get_file()), ep.read_text(step))
	for v: Dictionary in got:
		v["text"] = _readable(String(v["text"]))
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
	return producer.take_back(step, text, _base) if producer != null else "no episode is open"


## A write in: the text as the episode now reads it, where that differs (a picture added takes its number), the caret where it
## was; and the card told.
func _on_written() -> void:
	_show(_readable())
	if saved.is_valid():
		saved.call()


## [param now] (the words as the episode reads them) shown, the caret where it was, and taken as what is kept.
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


## The words as the episode now reads them, where nothing typed here waits to be saved: made again while the window stood open,
## they show as they were made.
func _fresh() -> void:
	if producer == null or episode == null or _quiet.save_state() != "saved":
		return
	_show(_readable())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_IN and visible:
		_fresh()


## A write refused is said above the text, until the next change is written.
func _say_refused() -> void:
	_said.visible = not _quiet.refused.is_empty()
	_said.text = _quiet.refused


## The mark on the caret's line said in full, as the step's row says one (its `line`).
func _say_under() -> void:
	_under.text = _answer("line", _text.get_line(_text.get_caret_line()) if _text.get_line_count() > 0 else "")


# --- Refine… -------------------------------------------------------------------------------------------------------------

func _chat_of() -> TalkedOver:
	if _chat == null:
		_chat = TalkedOver.at(TextRefine.folder_for(episode.dir, step.replace(":", "-")))
	_chat.read_text = func() -> String:
		_fresh()
		return _text.text
	_chat.apply = func(at: int, gone: int, put: String) -> void: TextRefine.splice(_text, at, gone, put)
	_chat.about = func() -> Dictionary:
		return {"what": "one episode's %s" % named().to_lower(), "title": String(episode.fact("titled"))
			if episode.pipeline.knows("titled") else "",
			"episode": true, "marks": TextRefine.marks_of(marks), "format_rules": _answer("told")}
	_chat.check = func(t: String) -> String: return _answer("faults", t)
	return _chat


## What the step's row answers to [param what] of [param text] ([method ShowProducer.edited]), "" where it says nothing.
func _answer(what: String, text: Variant = null) -> String:
	var said: Variant = producer.edited(step, what, text) if producer != null else null
	return String(said) if said is String else ""


## The Refine button's toggle: the conversation docked into this window, or folded away ([param button] pressed while open).
func _open_refine(button: BaseButton = null) -> void:
	if episode == null:
		RefineDock.show_on(button, _refine)
		return
	if _refine == null or not is_instance_valid(_refine):
		_refine = TextRefine.new(_chat_of(), named())
		add_child(_refine)
	_refine.toggle(self, button)


func _exit_tree() -> void:
	# (the window going away with the note or its card: what changed is kept, as Done keeps it)
	if _quiet != null and _text.text != _refused and producer != null:
		_versions.stop()
		_quiet.flush()
	if _chat != null:
		_chat.let_go()

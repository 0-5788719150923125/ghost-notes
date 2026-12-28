extends VBoxContainer
class_name CopyEditor

## CopyEditor - one copy beside a note ([NoteCopies]) written in the note's editor, a tab of its own beside the note's words
## ([ScriptWriter]): its file as it is, whole, in a text box of its own - so a copy edited never touches what the reading listens
## to. Find (Ctrl+F) and its versions from the history ([TextVersions]) as the note's words have, the marks for how it is read
## beside it ([MarkPalette], none for Notes).
##
## Saved into its file a moment after typing stops ([constant QUIET_MS]); a change to the file from outside is taken in while
## nothing typed here waits ([FileWatch]). A copy whose file is gone says so and saves nothing until it is written again.

## How long the typing rests before the file takes it (ms).
const QUIET_MS := 800

## The copy's path in the note's folder, its file, and how it is read.
var key := ""
var path := ""
var read := ""
## The marks it offers (a [ScriptMarks] mode), "" none.
var marks := ""
var text_edit: CodeEdit
## Something to say over the words (saved, waiting, refused), the copy's place under it.
var _said: Label
var _find: FindBar
var _versions: TextVersions
var _palette: MarkPalette = null
var _timer: Timer
## The file's words as last read or written: what the box held when nothing waited.
var _filed := ""
var _quiet := false
var _note := ""


## The editor of copy [param copy] of the note at [param note], offered the marks [param with_marks] (a [ScriptMarks] mode, ""
## none).
func _init(note: String, copy: NoteCopies.Copy, with_marks: String) -> void:
	_note = note
	key = copy.key
	path = copy.path
	read = copy.read
	marks = with_marks
	add_theme_constant_override("separation", 6)
	var top := HBoxContainer.new()
	add_child(top)
	_said = Label.new()
	_said.add_theme_font_size_override("font_size", 11)
	_said.modulate = Color(1, 1, 1, 0.6)
	_said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_said)
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	text_edit = CodeEdit.new()
	text_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_edit.custom_minimum_size = Vector2(420, 240)
	text_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text_edit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_edit.highlight_current_line = true
	text_edit.caret_blink = true
	# Prose, not code: nothing may type a character the author did not.
	text_edit.auto_brace_completion_enabled = false
	text_edit.indent_automatic = false
	text_edit.code_completion_enabled = false
	text_edit.gutters_draw_line_numbers = false
	text_edit.add_theme_font_size_override("font_size", 16)
	text_edit.add_theme_constant_override("line_spacing", 6)
	text_edit.placeholder_text = String((NoteCopies.READS.get(copy.read, {}) as Dictionary).get("blurb", ""))
	if not marks.is_empty():
		text_edit.syntax_highlighter = ScriptHighlighter.new(marks)
	_find = FindBar.new(text_edit)
	top.add_child(_find.button())
	_versions = TextVersions.new(text_edit, _find.stack(), _find, marks if not marks.is_empty() else "generative")
	_versions.list = _past
	_versions.keep = func() -> String: return _write()
	_versions.refused = func(why: String) -> void: _say("⚠  " + why)
	split.add_child(_versions.column())
	if not marks.is_empty():
		_palette = MarkPalette.made(text_edit, marks, "Voices")
		split.add_child(_palette)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = QUIET_MS / 1000.0
	_timer.timeout.connect(func() -> void:
		var why := _write()
		_say(("⚠  " + why) if not why.is_empty() else ""))
	add_child(_timer)
	text_edit.text_changed.connect(func() -> void:
		if _quiet:
			return
		_say("…")
		_timer.start())
	_read()
	FileWatch.watch(path, self, func(_p: String) -> void: _outside())


func _exit_tree() -> void:
	FileWatch.unwatch("", self)


## What a writer it is talked over with ([TalkedOver]) changes: [param gone] characters from [param at] replaced by [param put].
func splice(at: int, gone: int, put: String) -> void:
	TextRefine.splice(text_edit, at, gone, put)


## Shown: its versions looked up, the caret in it.
func shown() -> void:
	text_edit.grab_focus()
	_versions.look()


## Left: the version stopped on is its words from now on; "" for going on, else why not.
func left() -> String:
	var why := _versions.stop()
	if why.is_empty() and not _timer.is_stopped():
		_timer.stop()
		why = _write()
	return why


## Whether something typed waits for the file.
func waiting() -> bool:
	return not _timer.is_stopped() or text_edit.text != _filed


func _read() -> void:
	var there := FileAccess.file_exists(path)
	_filed = FileAccess.get_file_as_string(path) if there else ""
	_quiet = true
	text_edit.text = _filed
	_quiet = false
	_say("" if there else "Its file is gone: what is typed here writes it again.")


## The file changed outside: taken in where nothing typed here waits.
func _outside() -> void:
	if not waiting() and FileAccess.get_file_as_string(path) != _filed:
		var caret := text_edit.get_caret_line()
		_read()
		text_edit.set_caret_line(mini(caret, text_edit.get_line_count() - 1))


## The words into the file: "" once they are in, else why not.
func _write() -> String:
	var words := text_edit.text
	if words == _filed:
		return ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var why := Files.write_text(path, words)
	if why.is_empty():
		_filed = words
	return why


func _say(what: String) -> void:
	_said.text = what if not what.is_empty() else "%s - %s" % [key, path.get_base_dir()]
	_said.tooltip_text = path


## Its versions from the history: the note's place there, the copy under `beside/`.
func _past() -> Array:
	var place := "notes/%s/%s/%s" % [String(HistorySources.names_of(PackedStringArray([_note]))[_note]),
		HistorySources.BESIDE, key]
	return await History.versions(place, text_edit.text)

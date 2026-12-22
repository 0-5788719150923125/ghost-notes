extends VBoxContainer
class_name TextField

## TextField - words too long for a line on a card: a heading, their first lines, and a click from a
## window to write them in, the way the Episodes card shows a note's words ([ScriptWriter] draws its preview
## with this one's).
##
## Nothing on a card scrolls of its own: a box with a scroll of its own under a panel that scrolls takes
## the wheel from the panel the moment the pointer crosses it, and shows a few small lines of what wants
## reading. The preview hands the wheel on, and the words are read and written in the window, at a size
## meant for reading. docs.py's rule "one scroll" holds it.
##
## It answers as the box it took the place of: [member text], and [signal text_changed] for a hand's
## edit, as it is typed, never for a value arriving. A card asks [method editing] where it asked `has_focus()`.
## A writer's change ([method splice]) is said too, since the card keeps it as it keeps a hand's.
##
## A field with no heading shows none on the card; its window is called [member window_title] then.
##
## A card that gives it the words' versions ([member versions]) has them stepped through under the words.
##
## Ctrl+F, or the magnifier in the window's foot, finds and replaces in the words ([FindBar]).
##
## A field with a limit ([member most]) takes no hand's edit past it: the edit is taken back whole and the window says by how
## much, never cut to fit. Words that already stand longer are shown as they are, and may be shortened.

## The hand changed the words. Assigning [member text] does not say so.
signal text_changed

## How many lines of the words a card shows.
const PREVIEW_LINES := 6
## How much of them is laid out for those lines.
const PREVIEW_CHARS := 480

## The words, whole.
var text := "":
	set(v):
		text = v
		if _edit != null and _edit.text != v:
			_edit.text = v
		_show()

## What the window is called, where the heading is not (a field shown with none).
var window_title := ""

## The most characters a hand may make the words, 0 for no limit.
var most := 0

## The versions row a card puts under the words ([TextVersions]): `(edit: TextEdit, stack: Control, find: FindBar) -> Control`,
## asked as the window is first built. Made by the card and never named here: the row reads the history, which reads the
## settings, and what a prop's rows name must compile before they stand.
var versions := Callable()

var _title := ""
var _placeholder := ""
var _tip := ""
var _preview: Label
var _window: Window      # made when first opened: most never are
var _edit: TextEdit
## What a card does with the words, in the window beside them ([method add_action], [method add_line]): its
## own controls at the window's foot before Done, and lines above the foot.
var _actions: Array = []
var _lines: Array = []
var _foot: HBoxContainer
var _col: VBoxContainer
## Find and replace over the words (Ctrl+F, or its button in the foot).
var _find: FindBar
var _versions: Control = null
var _refused: Label             # why the hand's last edit was taken back, under the words while it is so


## [param heading] names it on the card and on its window, [param placeholder] stands in for no words, and [param
## tip] says what they are for, on the card's tooltip and at the window's foot.
func _init(heading := "", placeholder := "", tip := "") -> void:
	_title = heading
	_placeholder = placeholder
	_tip = tip
	add_theme_constant_override("separation", 2)
	var head := Controls.label(heading, 12)
	head.visible = not heading.is_empty()
	add_child(head)
	_preview = preview_label(open)
	_preview.tooltip_text = (tip + "\n\nClick to edit.") if not tip.is_empty() else "Click to edit."
	add_child(_preview)
	_show()


## Is the window open on it? Words arriving then would be written over the hand's.
func editing() -> bool:
	return _window != null and _window.visible


## The window, over whatever is playing: nothing behind it stops, and an edit is seen as it is typed.
func open() -> void:
	if _window == null:
		_build_window()
	pop_up(_window, self, Vector2(0.5, 0.6))
	_edit.grab_focus()
	if _versions != null:
		_versions.call("look")


func _show() -> void:
	if _preview != null:
		show_words(_preview, text, _placeholder)


## [param c] - a card's own control, a button that works on the words - at the window's foot, before Done.
func add_action(c: Control) -> void:
	_actions.append(c)
	if _foot != null:
		_foot.add_child(c)
		_foot.move_child(c, _foot.get_child_count() - 2)


## [param c] - a line of the card's own, what an action is doing - across the window, above its foot.
func add_line(c: Control) -> void:
	_lines.append(c)
	if _col != null:
		_col.add_child(c)
		_col.move_child(c, _col.get_child_count() - 2)


## The words replaced as one edit where the window has them, so its own undo (Ctrl+Z) takes the replacement
## back - what a card's action writes over them. [signal text_changed] is not emitted: it says a hand changed them.
func replace(v: String) -> void:
	if _edit == null:
		text = v
		return
	_edit.begin_complex_operation()
	_edit.select_all()
	_edit.insert_text_at_caret(v)
	_edit.end_complex_operation()
	text = v


## The window the words are written in, made if it is not yet.
func window() -> Window:
	if _window == null:
		_build_window()
	return _window


## [param gone] characters from [param at] replaced by [param put] - a writer's change - as one step the window's undo
## takes back, and said as an edit.
func splice(at: int, gone: int, put: String) -> void:
	if _edit != null:
		TextRefine.splice(_edit, at, gone, put)
		return                 # (the box's own text_changed says it)
	text = text.substr(0, at) + put + text.substr(at + gone)
	text_changed.emit()


func _build_window() -> void:
	_window = Window.new()
	_window.title = window_title if not window_title.is_empty() else _title
	_window.visible = false
	_window.transient = true
	_window.min_size = Vector2i(720 if versions.is_valid() else 560, 320)
	_window.close_requested.connect(_leave)
	_window.window_input.connect(func(e: InputEvent) -> void:
		if e is InputEventKey and (e as InputEventKey).pressed and (e as InputEventKey).keycode == KEY_ESCAPE \
			and not _find.visible and (_find.stand_in == null or not _find.stand_in.visible):
			_leave())
	add_child(_window)

	var bg := PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window.add_child(bg)
	var margin := MarginContainer.new()
	for side: Variant in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	bg.add_child(margin)
	var col := Controls.column(8)
	margin.add_child(col)
	_col = col

	_edit = TextEdit.new()
	_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_edit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_edit.placeholder_text = _placeholder
	_edit.caret_blink = true
	_edit.add_theme_font_size_override("font_size", 16)
	_edit.add_theme_constant_override("line_spacing", 6)
	_edit.text = text
	_edit.text_changed.connect(take)
	_find = FindBar.new(_edit)
	var stack := _find.stack()
	if versions.is_valid():
		_versions = versions.call(_edit, stack, _find)
		_window.focus_exited.connect(func() -> void: _versions.call("stop"))
		col.add_child(_versions.call("column") as Control)
	else:
		col.add_child(stack)
	for c: Variant in _lines:
		col.add_child(c)
	_refused = Controls.words("", 12)
	_refused.add_theme_color_override("font_color", Color(1.0, 0.55, 0.5))
	_refused.visible = false
	col.add_child(_refused)

	var foot := HBoxContainer.new()
	col.add_child(foot)
	_foot = foot
	var hint := Controls.words(_tip, 11)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.modulate = Color(1, 1, 1, 0.55)
	foot.add_child(hint)
	foot.add_child(_find.button())
	for c: Variant in _actions:
		foot.add_child(c)
	var done := Button.new()
	done.text = "Done"
	done.pressed.connect(_leave)
	foot.add_child(done)


## What is in the box is the words, and said. (...words that already stand were put there, never typed: [method replace])
func take() -> void:
	if _edit.text == text:
		return
	var n := _edit.text.length()
	if most > 0 and n > most and n > text.length():
		_take_back(n)
		return
	_refused.visible = false
	text = _edit.text
	text_changed.emit()


# The hand's edit to [param would] characters taken back whole, the caret where it stood before it, and said why.
func _take_back(would: int) -> void:
	var at := _offset_of(_edit.get_caret_line(), _edit.get_caret_column()) - (would - text.length())
	_edit.text = text
	var line := 0
	at = clampi(at, 0, text.length())
	while line < _edit.get_line_count() - 1 and at > _edit.get_line(line).length():
		at -= _edit.get_line(line).length() + 1
		line += 1
	_edit.set_caret_line(line)
	_edit.set_caret_column(at)
	_refused.text = "At most %d characters: that would make it %d. Nothing was cut - say it in %d fewer." \
		% [most, would, would - most]
	_refused.visible = true


func _offset_of(line: int, column: int) -> int:
	var at := column
	for i in line:
		at += _edit.get_line(i).length() + 1
	return at


## The window's close, Done and Escape: a version stopped on is the words from now on.
func _leave() -> void:
	if _versions == null or String(_versions.call("stop")).is_empty():
		_window.hide()


## The first lines of some words on a card, a click from [param on_click]: a few lines of what they hold, as tall as
## they are and no taller.
static func preview_label(on_click: Callable) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.max_lines_visible = PREVIEW_LINES
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(0.78, 0.8, 0.84))
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	l.mouse_default_cursor_shape = Control.CURSOR_IBEAM
	l.tooltip_text = "Click to edit."
	var box := Controls.box(Color(1, 1, 1, 0.035), 3)
	box.set_content_margin_all(6)
	l.add_theme_stylebox_override("normal", box)
	l.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			on_click.call())
	return l


## [param words] on a [method preview_label], dimmed [param placeholder] where there are none.
static func show_words(l: Label, words: String, placeholder: String) -> void:
	var shown := Manuscript.preview_of(words, PREVIEW_CHARS)
	l.text = shown if not shown.is_empty() else placeholder
	l.modulate = Color(1, 1, 1, 1.0 if not shown.is_empty() else 0.5)


## [param w] up, centered, sized as [param share] of the window it opens over. The size is set again after
## the popup: popup() and popup_centered() both came back 1280 wide whatever was asked for, which also left
## popup_centered's window left of center. One closed maximized opens so ([WindowFrame]).
static func pop_up(w: Window, over: Node, share: Vector2) -> void:
	var host := over.get_tree().root.get_visible_rect().size if over.is_inside_tree() \
		else Vector2(1600, 900)
	var want := Vector2i(int(host.x * share.x), int(host.y * share.y)).max(w.min_size)
	var full := WindowFrame.is_full(w)
	w.popup(Rect2i((Vector2i(host) - want) / 2, want))
	w.size = want
	if full:
		WindowFrame.fill(w, true)

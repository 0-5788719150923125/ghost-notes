extends HBoxContainer
class_name TextVersions

## TextVersions - the row under an editor that steps through the versions its text has had: ‹ previous, which one is shown, next
## ›.
##
## The text as it stands is shown first, in the editor. A step back shows an earlier version in the editor's place as what changed
## from it to the text as it stood, side by side ([DiffView]): red what only that version has, green what has come since. It is
## read, never written: written on, the text is always the current one.
##
## THE ONE STOPPED ON BECOMES THE CURRENT ONE: as the window is left for another or closed ([method stop]), and never while
## stepping. It is put in the editor as a step its undo takes back and saved as any change is, so the text left is a version like
## the others and no history forks. Stepping back to the current one before leaving changes nothing, and after, puts it back.
##
## Anything else that changes the text - a writer at work beside it, another program - ends the look at the past.
##
## Test: tests/ui/text_versions_check.gd.

## () -> Array, a coroutine: the versions before the text as it stands, newest first ([method History.versions]).
var list := Callable()
## () -> String: what is in the editor saved now; "" done, else why not.
var keep := Callable()
## (why: String) -> void: a version could not be made the current one.
var refused := Callable()

var _edit: TextEdit
var _find: FindBar
var _view: DiffView
var _back: Button
var _on: Button
var _label: Label
var _list: Array = []
var _listed := false             # _list is of the text as it stands
var _base := ""                  # the text as it stood when the first step back was taken
var _at := 0                     # the version shown: 0 the text as it stood, 1 the newest before it...
var _held := 0                   # the one in the editor, and saved
var _put := ""                   # ...as it was put there
var _busy := false               # a version is being compared
var _taking := false             # ...or put in the editor
var _asked := 0


## Over [param edit], which stands in [param hold] with its find bar [param find] ([method FindBar.stack]); its marks colored as
## [param mode]'s.
func _init(edit: TextEdit, hold: Control, find: FindBar, mode: String) -> void:
	_edit = edit
	_find = find
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)
	_view = DiffView.new(mode)
	find.stand_in = _view.find
	_view.visible = false
	hold.add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back = Controls.button("‹ previous", "The version before this one, as what has changed since.", step.bind(1))
	_on = Controls.button("next ›", "The version after this one.", step.bind(-1))
	for b: Button in [_back, _on]:
		b.custom_minimum_size = Vector2(100, 0)
	_label = Label.new()
	_label.custom_minimum_size = Vector2(430, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_label.tooltip_text = ("On the left is this version, what has gone since in red; on the right the current one, what has come since in green. The version you stop on becomes the current one when you "
		+ "leave this window; the one you left stays a version like the others.")
	_label.add_theme_font_size_override("font_size", 12)
	for c: Control in [_back, _label, _on]:
		add_child(c)
	_edit.text_changed.connect(_moved)
	_edit.text_set.connect(_moved)
	_say()


## The editor's holder with this row under it, as one column: what the window lays beside its Insert list, so the row stands
## centered on the words.
func column() -> Control:
	var col := Controls.column(8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var hold := _view.get_parent() as Control
	hold.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(hold)
	col.add_child(self)
	return col


## The editor opened: the text as it stands shown, and its versions read.
func look() -> void:
	_end()
	_read()


## [param by] versions further back (below 0: forward).
func step(by: int) -> void:
	if _busy:
		return
	if _at == 0:
		var why := String(keep.call())
		if not why.is_empty():
			_refuse(why)
			return
		if not _listed:
			await _read()
	await _show(clampi(_at + by, 0, _list.size()))


## The version shown made the current one, if it is not: the window is left. "" done, else why not - the text then as it was.
func stop() -> String:
	return _take(_at) if _at != _held else ""


## Whether an earlier version is shown.
func back() -> bool:
	return _at > 0


func _read() -> void:
	_asked += 1
	var mine := _asked
	var got: Array = await list.call() if list.is_valid() else []
	if mine != _asked or not is_inside_tree():
		return
	_list = got
	_listed = true
	_say()


func _show(to: int) -> void:
	if to == _at:
		_say()
		return
	if _at == 0 and _held == 0:
		_base = _edit.text
		_put = _base
	if to == 0:
		if not _take(0).is_empty():
			return
		_cover_up(false)
		_at = 0
		_say()
		return
	_busy = true
	var was := String(_list[to - 1]["text"])
	var now := _base
	var asked := _asked
	var rows: Array = await Workers.away(func() -> Array: return TextDiff.rows(was, now), "a diff", [])
	_busy = false
	if not is_inside_tree() or asked != _asked:
		return
	_at = to
	_view.show_rows(rows)
	_cover_up(true)
	_say()


func _cover_up(on: bool) -> void:
	if on == _view.visible:
		return
	if on:
		_find.close()
	else:
		_find.stand_in.close()
	_view.visible = on
	_edit.visible = not on
	if not on and _edit.is_inside_tree():
		_edit.grab_focus()


## Version [param i] (0: the text as it stood) put in the editor and saved.
func _take(i: int) -> String:
	if i == _held:
		return ""
	var before := _edit.text
	_taking = true
	_fill(_base if i == 0 else String(_list[i - 1]["text"]))
	var why := String(keep.call())
	if not why.is_empty():
		_fill(before)
		keep.call()
	_put = _edit.text
	_taking = false
	if why.is_empty():
		_held = i
		return ""
	_end()
	_refuse(why)
	return why


func _fill(text: String) -> void:
	TextRefine.splice(_edit, 0, _edit.text.length(), text)


func _refuse(why: String) -> void:
	if refused.is_valid():
		refused.call(why)


## The text changed, and not by this: it is the current one, and its versions are to be read again.
func _moved() -> void:
	if _taking or (_at > 0 or _held > 0) and _edit.text == _put:
		return
	_end()


func _end() -> void:
	_at = 0
	_held = 0
	_listed = false
	_asked += 1
	_cover_up(false)
	_say()


func _say() -> void:
	_back.disabled = _listed and _at >= _list.size()
	_on.disabled = _at == 0
	if _at == 0:
		_label.text = "Current version" if not _listed or not _list.is_empty() else "No version before this one"
		return
	var v: Dictionary = _list[_at - 1]
	var who := "  ·  " + HistoryRoll.who(String(v["by"])) if String(v["by"]) != "before" else ""
	_label.text = "Version %d of %d  ·  %s%s  ·  %s" \
		% [_list.size() + 1 - _at, _list.size() + 1, HistoryWindow.moment(float(v["at"])),
		who, _view.counts()]

extends GridContainer
class_name NameRows

## NameRows - what an entry of the Episodes card is called, as lines to edit: a label and a box each (a show's Title and Byline,
## an episode's Title and Hook, a copy's Name). Enter or leaving a box commits it, and the box then shows what its owner holds, so
## a refused name shows as a revert and its reason is told. A box is never drawn again under the hand typing in it.

## How wide the labels stand: room for the longest of them, the rest the box's (a hook is a whole line).
const LABEL_W := 48.0
## A name was refused: why.
signal refused(why: String)

## Each line's box, by key.
var boxes := {}
var _labels := {}
var _shown := {}         # key -> what its box was last filled with: only what is typed over it is written
var _read: Callable      # (key) -> String, what the owner holds
var _write: Callable     # (key, text) -> String, "" once written, else why not


## A line for each of [param rows] (key -> `{label, tip}`), shown as [param read] holds it and handed to [param write]; its
## labels [param label_w] wide, to stand in line with a form under it.
func _init(rows: Dictionary, read: Callable, write: Callable, label_w := LABEL_W) -> void:
	_read = read
	_write = write
	columns = 2
	add_theme_constant_override("h_separation", 6)
	add_theme_constant_override("v_separation", 2)
	for key: String in rows:
		var row: Dictionary = rows[key]
		var l := Controls.label(String(row["label"]), 12)
		l.custom_minimum_size.x = label_w
		l.tooltip_text = String(row["tip"])
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(l)
		var e := LineEdit.new()
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.add_theme_font_size_override("font_size", 12)
		e.tooltip_text = l.tooltip_text
		e.placeholder_text = "none"
		e.text_submitted.connect(func(_t: String) -> void: e.release_focus())
		e.focus_exited.connect(commit.bind(key))
		add_child(e)
		boxes[key] = e
		_labels[key] = l
	refresh()


## Line [param key] as its box has it, handed to its owner; the box then shows what the owner holds.
func commit(key: String) -> void:
	var e: LineEdit = boxes[key]
	var t := e.text.strip_edges()
	if t != String(_shown[key]):
		var why := String(_write.call(key, t))
		if not why.is_empty():
			refused.emit(why)
	_shown[key] = String(_read.call(key))
	e.text = _shown[key]


## Every box as its owner holds it now, but the one being typed in.
func refresh() -> void:
	for key: String in boxes:
		var e: LineEdit = boxes[key]
		if not e.has_focus():
			_shown[key] = String(_read.call(key))
			if e.text != String(_shown[key]):
				e.text = _shown[key]


## Line [param key] shown or hidden.
func show_row(key: String, on: bool) -> void:
	(boxes[key] as Control).visible = on
	(_labels[key] as Control).visible = on
	visible = boxes.values().any(func(b: LineEdit) -> bool: return b.visible)


## Whether line [param key] is shown.
func shows(key: String) -> bool:
	return boxes.has(key) and (boxes[key] as Control).visible


## The box being typed in under [param c], null for none.
static func typed_in(c: Control) -> LineEdit:
	var at := c.get_viewport().gui_get_focus_owner() as LineEdit if c.is_inside_tree() else null
	return at if at != null and c.is_ancestor_of(at) else null


## What is being typed in a box under [param c] committed, its box left.
static func settle(c: Control) -> void:
	var box := typed_in(c)
	if box != null:
		box.release_focus()

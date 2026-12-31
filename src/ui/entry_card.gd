extends PanelContainer
class_name EntryCard

## EntryCard - one entry in a card's list (a prop on the Props card, an element on the Environment card, a picture on the Pictures
## card), one look for every such list: a small card of its own inside the card it is on, framed in that card's color, its
## picture, its name and a line, and a × in its top-right corner as the card's own has. The × takes the entry away, pressed twice
## (the first arms it, [constant ARMED] seconds), or stands grayed saying why it cannot. One kept from episode to episode has a
## padlock beside it ([member Entry.locked]). A click on the entry opens it to show what can be done with it ([member options]),
## and again closes it; one with nothing to show never opens, and a [member fixed] one is always open. Opened by a click, it is
## brought into view whole ([method Card.reveal_part]).
##
## ONE EDITED IN A WINDOW OF ITS OWN ([member on_open]) IS SELECTED BY A CLICK AND OPENED BY THE NEXT, a double click both at
## once. A list that keeps which is selected is told of the first ([member on_select]) and draws it so ([member selected]);
## with nobody to keep it, a press anywhere else lets it go, and so does opening it. A list must not move its entries as one is
## selected, or a double click's second press lands on another.
##
## A list draws each entry from its data, an [Entry], by [method of], and keeps which are open ([signal toggled]): a list drawn
## again opens them again. A list of many fills what an entry can do only as it is first opened ([method fill_on_open]).

## The entry was opened ([param open] true) or closed by a click.
signal toggled(open: bool)

## How long a first press of the × stays armed (seconds).
const ARMED := 3.0
## How wide the time an entry comes at stands ([method set_when]).
const WHEN_WIDE := 42.0

## What it can do, shown while it is open: whoever makes the entry fills it.
var options: VBoxContainer
## Its name and its line, for whoever wants to say more on them (a status said as it changes).
var name_label: Label
var line_label: Label
## Always open, with no click to close it.
var fixed := false:
	set(v):
		fixed = v
		_show()
## Whether it is open now.
var open := false:
	set(v):
		open = v
		_show()

var _fill := Callable()      # fills [member options] the first time it is open

var _head: HBoxContainer
var _words: VBoxContainer
var _x: Button
var _tag: Label = null
var _when: Label = null
var _file: Label = null
var _act := Callable()
var _word := "Remove?"
var _hover := false
var _color := Color(0.72, 0.74, 0.78)
## A color of its own, for an entry of another kind than the rest of its list: its frame is drawn in it, and stronger.
## Transparent, its card's.
var tint := Color.TRANSPARENT:
	set(v):
		tint = v
		_style()
## Whether its head is its foot, its line and what it can do standing over its name: for a list that runs upward.
var upward := false:
	set(v):
		upward = v
		_head.get_parent().move_child(_head, -1 if v else 0)
		# (its line over its name, so the name stays at the foot whether it is open or not)
		_words.move_child(line_label, 0 if v else -1)
## Without a frame of its own, for one whose list draws what it stands on.
var bare := false:
	set(v):
		bare = v
		_style()
## What a drag of it carries, for a list its entries are dragged out of; null for one that stays. Its click is then taken as the
## button comes up, so a drag never opens it.
var drags: Variant = null:
	set(v):
		drags = v
		_head.set_drag_forwarding(_dragged if v != null else Callable(), Callable(), Callable())
var _lines := 0          # how many lines its line is held to, 0 for none
## Opens what it is edited in, a window of its own: called by a click on it once it is selected.
var on_open := Callable():
	set(v):
		on_open = v
		_show()
## Called as a click selects it, by the list that keeps which one is.
var on_select := Callable()
## Whether it is the one selected: it stands out, and the next click on it opens it.
var selected := false:
	set(v):
		selected = v
		set_process_input(v and not on_select.is_valid())
		_style()


## What is said over its head on hover.
func set_tip(tip: String) -> void:
	_head.tooltip_text = tip


## An entry called [param name], said by [param line] under it, [param tip] on hover.
func _init(name: String, line := "", tip := "") -> void:
	var col := Controls.column(4)
	add_child(col)
	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", 8)
	_head.mouse_filter = Control.MOUSE_FILTER_STOP
	_head.tooltip_text = tip
	_head.gui_input.connect(_pressed)
	_head.mouse_entered.connect(func() -> void:
		_hover = true
		_style())
	_head.mouse_exited.connect(func() -> void:
		_hover = false
		_style())
	col.add_child(_head)
	_words = VBoxContainer.new()
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.add_theme_constant_override("separation", 0)
	_words.mouse_filter = Control.MOUSE_FILTER_PASS
	_head.add_child(_words)
	name_label = Label.new()
	name_label.text = name
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_words.add_child(name_label)
	line_label = Label.new()
	line_label.text = line
	line_label.visible = not line.is_empty()
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line_label.add_theme_font_size_override("font_size", 11)
	line_label.modulate = Color(1, 1, 1, 0.65)
	line_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_words.add_child(line_label)
	_x = _snug(-1)
	_x.text = "×"
	_x.add_theme_font_size_override("font_size", 14)
	_x.pressed.connect(_x_pressed)
	_x.visible = false
	_head.add_child(_x)
	var calm := Timer.new()
	calm.name = "Calm"
	calm.one_shot = true
	calm.wait_time = ARMED
	calm.timeout.connect(_disarm)
	add_child(calm)
	options = VBoxContainer.new()
	options.add_theme_constant_override("separation", 4)
	col.add_child(options)
	set_process_input(false)
	_show()
	_style()


## [param entry] drawn, open as [param held] says: its list's record of which entries are open, key -> whether it is.
static func of(entry: Entry, held: Dictionary = {}) -> EntryCard:
	var e := EntryCard.new(entry.name, entry.line, entry.tip)
	if entry.picture != null:
		e.set_picture(entry.picture)
	if not entry.when.is_empty():
		e.set_when(entry.when)
	if entry.locked is bool:
		e.set_lock(bool(entry.locked), entry.lock_tip, entry.lock)
	if entry.remove.is_valid() or not entry.remove_off.is_empty():
		e.set_remove(entry.remove, entry.remove_tip, entry.remove_off, entry.remove_word)
	for c: Control in entry.opens:
		e.options.add_child(c)
	e.fixed = entry.fixed
	e.open = bool(held.get(entry.key, false))
	e.toggled.connect(func(on: bool) -> void: held[entry.key] = on)
	return e


## Its padlock beside its ×: [param on] locked, [param tip] on hover, [param act] called on a press. Said again, the same one
## shown so.
func set_lock(on: bool, tip: String, act: Callable) -> void:
	var lock := _head.get_node_or_null("Lock") as Button
	if lock == null:
		lock = _snug(4)
		lock.name = "Lock"
		_head.add_child(lock)
		_head.move_child(lock, _x.get_index())
	for c: Dictionary in lock.pressed.get_connections():
		lock.pressed.disconnect(c["callable"])
	lock.pressed.connect(act)
	lock.icon = Icons.padlock(on)
	lock.tooltip_text = tip


## A flat button snug at the top of its head, [param top] the room above it (-1 the theme's): its × and its padlock.
static func _snug(top: float) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var snug := StyleBoxEmpty.new()
	snug.content_margin_left = 4
	snug.content_margin_right = 4
	snug.content_margin_top = top
	for st: Variant in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, snug)
	return b


## When it comes, in a list of things that come one after another: [param at] at the very start of its head, as wide in every
## entry, so the times of a list stand in a column.
func set_when(at: String) -> void:
	if _when == null:
		_when = Controls.label("", 12)
		_when.mouse_filter = Control.MOUSE_FILTER_PASS
		_when.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_when.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_when.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_when.custom_minimum_size = Vector2(WHEN_WIDE, name_label.get_line_height())
		_when.modulate = Color(1, 1, 1, 0.75)
		_head.add_child(_when)
	_head.move_child(_when, 0)
	_when.text = at


## When it says it comes ([method set_when]), "" for none.
func when() -> String:
	return _when.text if _when != null else ""


## What kind of entry it is, in a list of several: [param kind] in small words at the end of its head, they and its frame in
## [param color].
func set_tag(kind: String, color: Color) -> void:
	if _tag == null:
		_tag = Controls.label("", 10)
		_tag.mouse_filter = Control.MOUSE_FILTER_PASS
		# (on the name's line, and clear of the frame where no × follows)
		_tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# (a line of the name's: a name that wraps, not laid out yet, says it is as tall as a word a line)
		_tag.custom_minimum_size.y = name_label.get_line_height()
		var room := StyleBoxEmpty.new()
		room.content_margin_right = 4
		_tag.add_theme_stylebox_override("normal", room)
		_head.add_child(_tag)
		_head.move_child(_tag, _words.get_index() + 1)
	_tag.text = kind
	_tag.add_theme_color_override("font_color", color.lightened(0.2))
	tint = color


## Its kind as [method set_tag] wrote it, "" for none.
func tag() -> String:
	return _tag.text if _tag != null else ""


## The file it is kept in said under its line: [param path] as it lies in the app's folder, or whole where it is elsewhere, its
## place on the disk on hover; "" for one in no file.
func set_file(path: String) -> void:
	if _file == null:
		if path.is_empty():
			return
		_file = Controls.label("", 10)
		_file.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_file.clip_text = true
		_file.mouse_filter = Control.MOUSE_FILTER_PASS
		_file.modulate = Color(1, 1, 1, 0.45)
		_words.add_child(_file)
	var whole := ProjectSettings.globalize_path(path) if not path.is_empty() else ""
	_file.text = whole.trim_prefix(OS.get_user_data_dir() + "/")
	_file.tooltip_text = whole
	_file.visible = not path.is_empty()


## The file it says it is kept in ([method set_file]), "" for none.
func file() -> String:
	return _file.text if _file != null else ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_LAYOUT_DIRECTION_CHANGED:
		_style()


func _ready() -> void:
	# framed in the color of the card it is on
	var card := Card.holding(self)
	if card != null:
		_color = card.color()
	_show()


## [param c] the whole width of the entry under its name, and its line under that: a picture that is most of what the entry is.
## A click on either opens it as a click on its head does.
func set_banner(c: Control) -> void:
	var col := _head.get_parent()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.gui_input.connect(_pressed)
	col.add_child(c)
	col.move_child(c, _head.get_index() + 1)
	_words.remove_child(line_label)
	col.add_child(line_label)
	col.move_child(line_label, c.get_index() + 1)
	line_label.mouse_filter = Control.MOUSE_FILTER_STOP
	line_label.gui_input.connect(_pressed)


## [param c] at the start of its head, before its name: its picture.
func set_picture(c: Control) -> void:
	_head.add_child(c)
	_head.move_child(c, 0)


## [param c] at the end of its head, before its padlock and its ×: something to press without opening it.
func add_button(c: Control) -> void:
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_head.add_child(c)
	var lock := _head.get_node_or_null("Lock")
	_head.move_child(c, (lock if lock != null else _x).get_index())


## Its name whole, over as many lines as it takes, rather than cut short.
func wrap_name() -> void:
	name_label.clip_text = false
	name_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Its ×: pressed twice, it calls [param act]; [param tip] on hover. With [param off] said, it stands grayed saying that instead.
## [param word] is what it says when armed.
func set_remove(act: Callable, tip: String, off := "", word := "Remove?") -> void:
	_act = act
	_word = word
	_x.visible = true
	_x.disabled = not off.is_empty() or not act.is_valid()
	_x.tooltip_text = off if not off.is_empty() else tip
	_disarm()


## Whether its × is armed: pressed once, waiting for the second.
func armed() -> bool:
	return bool(_x.get_meta("armed", false))


## [param fill] puts what it can do in [member options] the first time it is open, now if it is: a list of many builds only
## what is looked at.
func fill_on_open(fill: Callable) -> void:
	_fill = fill
	_show()


## Whether a click opens it: it has something to show and is not always open.
func opens() -> bool:
	return not fixed and (options.get_child_count() > 0 or _fill.is_valid())


func _pressed(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT and on_open.is_valid():
		_head.accept_event()
		if selected or not b.double_click:
			_clicked()              # (a double click's second press on another: the list moved under the pointer)
		return
	if b == null or b.pressed == (drags != null) or b.button_index != MOUSE_BUTTON_LEFT or not opens():
		return
	if drags != null and not Rect2(Vector2.ZERO, _head.size).has_point(b.position):
		return
	_head.accept_event()
	open = not open
	toggled.emit(open)
	var card := Card.holding(self)
	if open and card != null:
		card.reveal_part(self)


## A drag of it begun: its name under the pointer, and what it carries.
func _dragged(_at: Vector2) -> Variant:
	var held := Controls.label(name_label.text)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Controls.box(Color(0.12, 0.12, 0.14, 0.95), 4, Color(_color, 0.8), 1))
	box.add_child(held)
	_head.set_drag_preview(box)
	return drags


func _clicked() -> void:
	var kept := on_select.is_valid()
	if selected:
		if not kept:
			selected = false
		on_open.call()
		return
	selected = true
	if kept:
		on_select.call()


## A press anywhere else lets it go, where no list keeps it selected.
func _input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT \
		and not Rect2(Vector2.ZERO, size).has_point((make_input_local(b) as InputEventMouseButton).position):
		selected = false


func _x_pressed() -> void:
	if _x.disabled:
		return
	if not armed():
		_x.set_meta("armed", true)
		_x.text = _word
		_x.add_theme_color_override("font_color", Color(1.0, 0.55, 0.5))
		var calm := get_node_or_null("Calm") as Timer
		if calm != null and calm.is_inside_tree():
			calm.start()
		return
	_disarm()
	if _act.is_valid():
		_act.call()


func _disarm() -> void:
	_x.set_meta("armed", false)
	_x.text = "×"
	_x.remove_theme_color_override("font_color")


func _show() -> void:
	if options == null:
		return
	if (fixed or open) and _fill.is_valid():
		var f := _fill
		_fill = Callable()
		f.call()
	options.visible = fixed or open
	_head.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if opens() or on_open.is_valid() else Control.CURSOR_ARROW
	_style()


func _style() -> void:
	if options == null:
		return
	var lit := 0.1 if selected else 0.07 if _hover and (opens() or on_open.is_valid()) else 0.05 if open else 0.03
	var own := tint.a > 0.0
	var edge := 0.85 if selected else 0.45 if open or _hover else 0.28
	var s := Controls.box(Color(1, 1, 1, lit), 4, Color(tint if own else _color, minf(edge + 0.3, 1.0) if own else edge), 0
		if bare else 1)
	var turned := is_inside_tree() and is_layout_rtl()
	s.content_margin_left = 2 if turned else 6
	s.content_margin_right = 6 if turned else 2
	s.content_margin_top = 4
	s.content_margin_bottom = 6
	add_theme_stylebox_override("panel", s)


## Its line held to [param n] lines, always that tall whatever it says: a longer one cut short with "…" (whole on hover), a
## shorter one leaving the room - so what it says never moves what is under it.
func hold_lines(n: int) -> void:
	line_label.max_lines_visible = n
	line_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line_label.clip_text = true
	line_label.visible = true
	_lines = n
	_floor_lines()
	if not line_label.theme_changed.is_connected(_floor_lines):
		line_label.theme_changed.connect(_floor_lines)
	line_label.tooltip_text = line_label.text
	if not line_label.is_connected("draw", _tip_line):
		line_label.draw.connect(_tip_line)


## Its held line's least height, measured by its own lines (again whenever its look changes, as it enters a panel): that many and
## the spacing between them.
func _floor_lines() -> void:
	line_label.custom_minimum_size.y = (float(_lines) * float(line_label.get_line_height())
		+ float(_lines - 1) * float(line_label.get_theme_constant("line_spacing"))
		+ line_label.get_theme_stylebox("normal").get_minimum_size().y)


## The held line's whole words on hover, as it says now.
func _tip_line() -> void:
	line_label.tooltip_text = line_label.text

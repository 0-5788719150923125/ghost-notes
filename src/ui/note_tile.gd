extends PanelContainer
class_name NoteTile

## NoteTile - one note on the notes list, a square card. Every tile is the same size ([method set_side]):
## the note's title, the first of its words ([method Manuscript.preview_of]), a chip for each component on
## it and when it last changed. A click opens it; on the desktop an x asks to delete it.
##
## Drawn as a [Card] is: flat, a one-pixel border in the note's color, the title in a band tinted by it,
## the rest dark. Each chip is drawn the same way in its component's family color.
##
## The note's color is its own: a hue drawn from its file's path ([method color_of]), so a note keeps its color as components
## come and go, and two notes beside each other are seldom alike. Drawn at the cards' one saturation and value ([constant
## Card.SAT], [constant Card.VAL]); a note of words alone is the paper's gray. Nothing in the note's file says its color.
##
## A note with a part this platform cannot run ([method Components.out_of_reach]) is drawn gray, that part's chip with it, and
## opens all the same: its words can be written anywhere.
##
## A tap is a press and a release in place ([constant TAP_SLOP]): the tile passes its presses on, so a
## finger dragged across it scrolls the list on a phone instead of opening the note under it.

signal opened(path: String)
signal delete_asked(path: String)

## How far a press may move, in pixels at scale 1, and still be a tap.
const TAP_SLOP := 8.0
const COL_DATE := Color(0.5, 0.56, 0.66)
const COL_WORDS := Color(0.78, 0.8, 0.84)
const COL_BODY := Color(0.045, 0.045, 0.062)
## What cannot run on this platform.
const COL_AWAY := Color(0.36, 0.37, 0.4)

var path := ""
var title := ""
## The note's color ([method color_of]).
var color := Card.PAPER
## Whether it has a part this platform cannot run.
var grayed := false
## The size of everything on it: 1 on a desktop, larger on a phone.
var s := 1.0

var _band: PanelContainer
var _title: Label
var _words: Label
var _chips: HFlowContainer
var _x: Button
var _hover := false
var _down := Vector2.ZERO
var _pressing := false


## [param summary] is [method NoteStore.summary_of]'s; [param mtime] when the note last changed. With
## [param deletable] the tile carries an ×.
func _init(p_path: String, summary: Dictionary, mtime: int, p_scale := 1.0, deletable := true) -> void:
	path = p_path
	title = String(summary.get("title", p_path.get_file().get_basename()))
	s = p_scale
	var away := Components.out_of_reach(summary.get("attached", []))
	grayed = not away.is_empty()
	color = COL_AWAY if grayed else color_of(p_path, summary.get("attached", []))
	tooltip_text = p_path
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	var col := Controls.column(0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)

	_band = PanelContainer.new()
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_band)
	_title = _label(title, 16, color.lightened(0.35))
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_band.add_child(_title)

	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Variant in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, roundi((10.0 if side != "top" else 8.0) * s))
	col.add_child(pad)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", roundi(8 * s))
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(inner)

	_words = _label(String(summary.get("preview", "")), 13, COL_DATE if grayed else COL_WORDS)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_words.add_theme_constant_override("line_spacing", roundi(2 * s))
	inner.add_child(_words)

	_chips = HFlowContainer.new()
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chips.add_theme_constant_override("h_separation", roundi(4 * s))
	_chips.add_theme_constant_override("v_separation", roundi(4 * s))
	for k: Variant in chips_of(summary.get("attached", [])):
		_chips.add_child(chip(k, s, away.has(k)))
	inner.add_child(_chips)

	var foot := HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(foot)
	var date := _label(NoteTile.when(mtime), 11, COL_DATE)
	date.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	date.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(date)
	if deletable:
		_x = Button.new()
		_x.text = "×"
		_x.flat = true
		_x.focus_mode = Control.FOCUS_NONE
		_x.tooltip_text = "Delete this note"
		_x.add_theme_font_size_override("font_size", roundi(15 * s))
		_x.add_theme_color_override("font_color", COL_DATE)
		_x.add_theme_constant_override("h_separation", 0)
		_x.pressed.connect(func() -> void: delete_asked.emit(path))
		foot.add_child(_x)
	_style()


## Every tile this size: [param px] square, its title held to two lines.
func set_side(px: float) -> void:
	custom_minimum_size = Vector2(px, px)
	var font := _title.get_theme_font("font")
	var fs := _title.get_theme_font_size("font_size")
	var w := px - 2.0 - 2.0 * roundf(10.0 * s)
	var h := font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, w, fs, 2).y
	_title.custom_minimum_size = Vector2(0, ceilf(h))


## The pointer is over it: the border and the band brighten, as a card's title bar does.
func set_hover(on: bool) -> void:
	if on != _hover:
		_hover = on
		_style()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_down = mb.position
		_pressing = true
	elif _pressing:
		_pressing = false
		if mb.position.distance_to(_down) <= TAP_SLOP * s and Rect2(Vector2.ZERO, size).has_point(mb.position):
			opened.emit(path)


# Whether component [param k] is more than the words every note has.
static func _is_more(k: String) -> bool:
	return Components.REGISTRY.has(k) and k != "copies" and StringName(Components.REGISTRY[k]["family"]) != &"paper"


## Which components a tile names: all but the words (every note has them), in the order their cards stand.
static func chips_of(attached: Array) -> Array:
	var order: Array = Components.FAMILIES.keys()
	var keys: Array = Components.REGISTRY.keys()
	var out := attached.filter(_is_more)
	out.sort_custom(func(a: String, b: String) -> bool:
		var fa := order.find(Components.REGISTRY[a]["family"])
		var fb := order.find(Components.REGISTRY[b]["family"])
		return fa < fb if fa != fb else keys.find(a) < keys.find(b))
	return out


## The note at [param note_path]'s color, with the components on it [param attached] ([method Components.attached_of]): a hue
## drawn from its path, the same whatever is on it; the paper's gray for a note of words alone.
static func color_of(note_path: String, attached: Array) -> Color:
	var hued := attached.filter(_is_more)
	if hued.is_empty():
		return Card.PAPER
	return Color.from_hsv(float(note_path.md5_text().substr(0, 6).hex_to_int()) / float(0x1000000), Card.SAT, Card.VAL)


## When a note last changed, as a list says it: "today", "yesterday", "Oct 3", "2025-12-01".
static func when(mtime: int) -> String:
	if mtime <= 0:
		return ""
	var now := int(Time.get_unix_time_from_system())
	var today := Time.get_datetime_dict_from_unix_time(now)
	var then := Time.get_datetime_dict_from_unix_time(mtime)
	var day := func(d: Dictionary) -> int:
		return int(Time.get_unix_time_from_datetime_dict({"year": d["year"], "month": d["month"], "day": d["day"]}) / 86400)
	var ago: int = int(day.call(today)) - int(day.call(then))
	if ago <= 0:
		return "today"
	if ago == 1:
		return "yesterday"
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	if int(then["year"]) == int(today["year"]):
		return "%s %d" % [months[int(then["month"]) - 1], int(then["day"])]
	return "%04d-%02d-%02d" % [int(then["year"]), int(then["month"]), int(then["day"])]


func _label(text: String, size_px: int, c: Color) -> Label:
	return _said(text, roundi(size_px * s), c)


static func _said(text: String, font_px: int, c: Color) -> Label:
	var l := Controls.label(text)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_px)
	l.add_theme_color_override("font_color", c)
	return l


## The component [param key]'s chip at [param scale], in its family's color, or gray where it is [param away] (it cannot run
## here).
static func chip(key: String, scale: float, away := false) -> Label:
	var fc := COL_AWAY if away else Card.family_color(StringName(Components.REGISTRY[key]["family"]))
	var l := _said(Components.title_of(key), roundi(11 * scale), fc.lightened(0.35))
	var box := Controls.box(Color(fc, 0.12), roundi(3 * scale), Color(fc, 0.85), 1)
	box.content_margin_left = roundf(5 * scale)
	box.content_margin_right = roundf(5 * scale)
	box.content_margin_top = roundf(1 * scale)
	box.content_margin_bottom = roundf(1 * scale)
	l.add_theme_stylebox_override("normal", box)
	return l


func _style() -> void:
	var c := color
	var outer := Controls.box(COL_BODY, 4, Color(c.lightened(0.25), 1.0) if _hover else Color(c, 0.85), 1)
	outer.set_content_margin_all(1)
	add_theme_stylebox_override("panel", outer)
	var band := Controls.box(Color(c, 0.28 if _hover else 0.18))
	band.corner_radius_top_left = 3
	band.corner_radius_top_right = 3
	band.content_margin_left = roundf(10 * s)
	band.content_margin_right = roundf(10 * s)
	band.content_margin_top = roundf(7 * s)
	band.content_margin_bottom = roundf(7 * s)
	_band.add_theme_stylebox_override("panel", band)
	_title.add_theme_color_override("font_color", c.lightened(0.6 if _hover else 0.35))
	if _x != null:
		_x.modulate = Color(1, 1, 1, 1.0 if _hover else 0.45)

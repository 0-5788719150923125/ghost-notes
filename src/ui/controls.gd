extends RefCounted
class_name Controls

## Controls - the buttons and labels every card, window and bar builds, made one way. A button never takes the keyboard's focus,
## so a key meant for the show never presses the one last clicked. What a control sets beyond these (flat, a toggle, a color) its
## caller sets after.


## A button saying [param text], explained on hover by [param tip], doing [param act] when pressed.
static func button(text: String, tip := "", act := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	if act.is_valid():
		b.pressed.connect(act)
	return b


## A label of [param text] at [param size] points, the theme's size where 0.
static func label(text: String, size := 0) -> Label:
	var l := Label.new()
	l.text = text
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	return l


## A label of [param text] at [param size] points that wraps its words at the width it is given.
static func words(text: String, size := 0) -> Label:
	var l := label(text, size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A row of controls [param gap] pixels apart.
static func row(gap: int) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	return r


## A column of controls [param gap] pixels apart.
static func column(gap: int) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	return c


## A box filled [param bg], its corners rounded [param radius], edged [param border] [param width] pixels wide where [param width]
## is above 0.
static func box(bg: Color, radius := 0, border := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if width > 0:
		sb.border_color = border
		sb.set_border_width_all(width)
	return sb

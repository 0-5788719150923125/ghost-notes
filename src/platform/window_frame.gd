extends StyleBox
class_name WindowFrame

## WindowFrame - the maximize button in the title bar of every window in the app, beside its close: a click fills the app's
## window with it, another puts it back where it was; a double click on the title bar does the same.
##
## Godot draws a window's frame and title bar itself, with a close button and no other. This is that frame's style ([member
## under], Godot's own) with the button drawn over it, laid in the default theme once ([method install], by [Boot]), so no window
## builds one; the clicks are read from the app window's `window_input`, which hears them before the frame does. A window is
## maximized while it is as large as it goes ([method is_full]), so one sized since is simply not.
##
## A window that sizes itself as it opens asks [method is_full] first and [method fill] after ([method TextField.pop_up]), and so
## opens maximized where it was closed so.
##
## Test: tests/platform/window_frame_check.gd.

const STYLES := ["embedded_border", "embedded_unfocused_border"]
const INK := Color(0.88, 0.88, 0.88)
## How far the button stands left of the close, and how big its square is.
const APART := 30.0
const SQUARE := 11.0
## How far a press may wander and still be a click, not a drag of the window.
const STILL := 8.0
const BACK := &"window_frame_back"

## The frame Godot draws.
var under: StyleBox

static var _root: Window = null
static var _pressed: Window = null       # the window whose button, or title twice, was pressed
static var _from := Vector2.ZERO
static var _stood := Rect2i()            # ...and where it stood then
static var _was := Rect2i()              # what a full window stood on before the app's was sized


## Laid on every window shown in [param root] from now on.
static func install(root: Window) -> void:
	if _root != null:
		return
	_root = root
	var theme := ThemeDB.get_default_theme()
	for n: String in STYLES:
		var f := WindowFrame.new()
		f.under = theme.get_stylebox(n, "Window")
		theme.set_stylebox(n, "Window", f)
	_was = room()
	root.window_input.connect(_on_input)
	root.size_changed.connect(_on_sized)


## Godot's own frames put back: the theme outlives the scripts.
static func uninstall() -> void:
	if _root == null:
		return
	var theme := ThemeDB.get_default_theme()
	for n: String in STYLES:
		var f := theme.get_stylebox(n, "Window") as WindowFrame
		if f != null:
			theme.set_stylebox(n, "Window", f.under)
	_root = null


## What a maximized window stands on: the app's window, its own frame and title bar inside it.
static func room() -> Rect2i:
	if _root == null:
		return Rect2i()
	var theme := ThemeDB.get_default_theme()
	var edge := 8
	var all := Rect2i(_root.get_visible_rect())
	return all.grow_individual(-edge, -theme.get_constant("title_height", "Window"), -edge, -edge)


## Whether [param w] is as large as it goes. Its size alone says so, never where it stands: a press on the title bar takes hold of
## the window, so a click moves it as far as the hand wanders, and one dragged off its place is still to be put back.
static func is_full(w: Window) -> bool:
	return w.size == _room_for(w).size


## [param w] maximized, where it stood kept to go back to - or, [param again], what was kept before: it only opened anew.
static func fill(w: Window, again := false) -> void:
	if not is_full(w) and not (again and w.has_meta(BACK)):
		w.set_meta(BACK, _stood if w == _pressed else Rect2i(w.position, w.size))
	_put(w, _room_for(w))


## [param w] maximized, or put back.
static func toggle(w: Window) -> void:
	if not is_full(w):
		fill(w)
		return
	var all := room()
	var back: Rect2i = w.get_meta(BACK, Rect2i(all.position + all.size / 6, all.size * 2 / 3))
	back.size = back.size.min(all.size)
	back.position = back.position.clamp(all.position, all.end - back.size)
	_put(w, back)


static func _put(w: Window, r: Rect2i) -> void:
	w.size = r.size
	w.position = r.position


static func _room_for(w: Window) -> Rect2i:
	var r := room()
	if w.max_size.x > 0:
		r.size.x = mini(r.size.x, w.max_size.x)
	if w.max_size.y > 0:
		r.size.y = mini(r.size.y, w.max_size.y)
	return r


## The button's square, for a window standing on [param r].
static func button_rect(r: Rect2) -> Rect2:
	var theme := ThemeDB.get_default_theme()
	var close := theme.get_icon("close", "Window").get_size()
	var mid := Vector2(r.end.x - theme.get_constant("close_h_offset", "Window") + close.x / 2 - APART,
		r.position.y - theme.get_constant("close_v_offset", "Window") + close.y / 2)
	return Rect2(mid - Vector2.ONE * SQUARE / 2, Vector2.ONE * SQUARE)


static func _on_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var at := _root.get_final_transform().affine_inverse() * mb.position
	if mb.pressed:
		_from = at
		_pressed = _hit(at, mb.double_click)
		if _pressed != null:
			_stood = Rect2i(_pressed.position, _pressed.size)
	elif _pressed != null:
		var w := _pressed
		var still := at.distance_to(_from) <= STILL
		# (once the release has ended the drag the press began)
		(func() -> void:
			if still and is_instance_valid(w) and w.visible:
				toggle(w)
			_pressed = null).call_deferred()


## The window whose button is at [param at] - with [param twice], whose title bar - where no other stands over it there.
static func _hit(at: Vector2, twice: bool) -> Window:
	var all := _root.get_embedded_subwindows()
	all.reverse()
	var tall := ThemeDB.get_default_theme().get_constant("title_height", "Window")
	for w in all:
		if not w.visible:
			continue
		var r := Rect2(w.position, w.size)
		if w.borderless:
			if r.has_point(at):
				return null
			continue
		if not r.grow_individual(8, tall, 8, 8).has_point(at):
			if w.exclusive:
				return null
			continue
		if w.unresizable or at.y >= r.position.y:
			return null
		var b := button_rect(r)
		if b.grow(8).has_point(at) or twice and at.x < b.position.x:
			return w
		return null
	return null


## The app's window sized: what filled it fills it still.
static func _on_sized() -> void:
	var now := room()
	for w in _root.get_embedded_subwindows():
		if w.size == _was.size:
			_put(w, now)
	_was = now


func _draw(to: RID, rect: Rect2) -> void:
	under.draw(to, rect)
	var b := button_rect(rect)
	if Rect2i(rect).size == room().size:
		var off := Vector2(2.5, -2.5)
		_square(to, Rect2(b.position + off, b.size - Vector2(2, 2)))
		RenderingServer.canvas_item_add_rect(to, Rect2(b.position - off * 0.4, b.size - Vector2(2, 2)),
			(under as StyleBoxFlat).bg_color \
			if under is StyleBoxFlat else Color.BLACK)
		_square(to, Rect2(b.position - off * 0.4, b.size - Vector2(2, 2)))
	else:
		_square(to, b)


func _square(to: RID, r: Rect2) -> void:
	var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
	RenderingServer.canvas_item_add_polyline(to, p, PackedColorArray([INK]), 1.6, true)


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow_individual(8, ThemeDB.get_default_theme().get_constant("title_height", "Window"), 8, 8)

extends Node
class_name TypingTooltips

## TypingTooltips - a tooltip never covers what is being typed. A key pressed in a text box (a [LineEdit] or a [TextEdit] that
## has the focus, in any window) takes down the tooltip showing and holds back any that would come, until the pointer has moved
## [constant REACH] px from where it lay: from then tooltips come as ever, the caret still in its box.
##
## Use: one in the tree ([Chrome] makes it). It watches every window's keys ([signal Window.window_input]) and every node added.
##
## How: the engine cancels a tooltip for a click or Escape, never for a key, and gives a script no call to cancel one. A tooltip
## is a [PopupPanel] of the theme variation [constant TIP], a child of the control it speaks for: freed, the engine forgets it,
## and starts another only once the pointer has moved 5 px. One that comes while typing is freed as it is added, before a frame
## shows it.

## How far the pointer moves (px) before tooltips come again: more than a hand resting on the mouse moves it.
const REACH := 24.0
const TIP := &"TooltipPanel"
## What a window watched is marked with.
const WATCHED := &"typing_tooltips_watched"

## Whether tooltips are held back: a key was typed, and the pointer has not moved since.
var typing := false
var _at := Vector2.ZERO
var _tips: Array[PopupPanel] = []
var _windows: Array[Window] = []


func _ready() -> void:
	set_process(false)
	var tree := get_tree()
	_watch(tree.root)
	for w in tree.root.find_children("*", "Window", true, false):
		_added(w)
	tree.node_added.connect(_added)


func _process(_delta: float) -> void:
	if get_tree().root.get_mouse_position().distance_to(_at) > REACH:
		typing = false
		set_process(false)


func _added(n: Node) -> void:
	if n is PopupPanel and (n as PopupPanel).theme_type_variation == TIP:
		if typing:
			n.queue_free()
			return
		# (one the engine took down is freed by now: looked at untyped, as a freed thing fails a typed name)
		var live: Array[PopupPanel] = []
		for t: Variant in _tips:
			if is_instance_valid(t):
				live.append(t as PopupPanel)
		live.append(n as PopupPanel)
		_tips = live
	elif n is Window:
		_watch(n as Window)


func _watch(win: Window) -> void:
	if win.has_meta(WATCHED):
		return
	win.set_meta(WATCHED, true)
	_windows.append(win)
	win.window_input.connect(_keyed.bind(weakref(win)))


## A key in the window [param ref] holds: typed into a text box, it takes the tooltips down.
func _keyed(e: InputEvent, ref: WeakRef) -> void:
	var k := e as InputEventKey
	var win := ref.get_ref() as Window
	if k == null or win == null or not k.pressed or k.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_ESCAPE]:
		return
	# (the app's own window hears every key first: one for a window open in it is that window's)
	if win == get_tree().root and _another_has_focus():
		return
	var at := win.gui_get_focus_owner()
	var writes := (at is LineEdit and (at as LineEdit).editable) or (at is TextEdit and (at as TextEdit).editable)
	if not writes:
		return
	typing = true
	_at = get_tree().root.get_mouse_position()
	for t: Variant in _tips:
		if is_instance_valid(t):
			(t as PopupPanel).queue_free()
	_tips.clear()
	set_process(true)


func _another_has_focus() -> bool:
	# (a typed array's filter hands back an untyped one, and a freed window fails a typed argument: kept by hand)
	var live: Array[Window] = []
	for w: Variant in _windows:
		if is_instance_valid(w):
			live.append(w as Window)
	_windows = live
	for w in _windows:
		if w != get_tree().root and w.is_inside_tree() and w.visible and w.has_focus():
			return true
	return false

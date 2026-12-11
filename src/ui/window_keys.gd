extends RefCounted
class_name WindowKeys

## WindowKeys - the keys the whole app answers, heard in every window it opens. A prop's 3D view, the Dex and a Refine window are
## each a viewport of their own, so a key pressed while one has the keyboard never reaches the app's own window: [method watch]
## hands each window's key presses to the app before that window's controls take them. A text box keeps what it types: [method
## typing] says when one has the keyboard, so a key that is also a character (the feedback key's tilde) is typed there.
##
## Test: tests/app/feedback_ask_check.gd (the feedback key and F11 from another window, the tilde typed in a text box).


## Every window in [param tree] and each one that joins it hands its key presses (never a held key's repeats) to [param took]
## (`func(w: Window, key: InputEventKey) -> bool`); a key it takes goes no further in that window. [param mark] names the
## watcher, so each watcher hooks a window once. The app's own window is not watched: its own input reaches the app.
##
## A WATCHER MAY GO BEFORE ITS WINDOWS DO (the app's furniture is built again as a note opens): one that is gone hears nothing and
## hooks nothing more, and the watcher that takes its mark after it hooks the windows it had.
static func watch(tree: SceneTree, mark: StringName, took: Callable) -> void:
	var hook := func(n: Node) -> void:
		if not (n is Window) or n == tree.root or not took.is_valid():
			return
		# (asked whether it is there first: a default of null is no default to `get_meta`, which says the key is missing)
		if n.has_meta(mark) and n.get_meta(mark) is Callable and (n.get_meta(mark) as Callable).is_valid():
			return
		n.set_meta(mark, took)
		var w := n as Window
		w.window_input.connect(func(e: InputEvent) -> void:
			var k := e as InputEventKey
			if k != null and k.pressed and not k.echo and took.is_valid() and bool(took.call(w, k)):
				w.set_input_as_handled())
	tree.node_added.connect(hook)
	for w: Node in tree.root.find_children("*", "Window", true, false):
		hook.call(w)


## Whether [param key], pressed in [param where] (a window, or the app's own viewport), is typed into a text box there: one has
## the keyboard and can be written in, and the key makes a character.
static func typing(where: Viewport, key: InputEventKey) -> bool:
	if where == null or key.unicode == 0:
		return false
	var f := where.gui_get_focus_owner()
	return (f is LineEdit and (f as LineEdit).editable) or (f is TextEdit and (f as TextEdit).editable)

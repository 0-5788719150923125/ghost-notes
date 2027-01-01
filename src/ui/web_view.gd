extends Control
class_name WebView

## WebView - a web page shown and worked inside the app: the picture a browser with no window of its own sends as the page changes
## ([WebWindow], opened unseen), and the mouse, keys and clipboard handed back to it.
##
##   view.show_window(w)        # an open [WebWindow], whoever opened it
##   view.show_window(null)     # nothing
##
## The page is laid out at this control's size and drawn at the screen's own pixels. What a browser draws outside its page is made
## here: a drop-down's list, the pointer's shape, a file picked, a question the page asks ([signal asked]). A page it opens in a
## tab of its own is followed, and the one before is back as that closes. Pictures are read on a worker, one at a time, and the
## browser sends the next once the last is here: a page that stands still costs nothing. Those pictures are JPEG, quick while the
## page moves; once it has stood still [constant SETTLE] seconds one lossless picture is taken and shown in their place, so text
## at rest is as sharp as the browser draws it ([method _sharpen]).
##
## While it has the keyboard it takes every key ([method _input]), or Space would play the show; only the app's own F5, F11 and
## backtick go on.
##
## Test: tests/ui/web_view_check.gd.

## The page's address or title changed, or it began or finished loading.
signal changed
## The page asks [param words], and waits for [method answer]; "" once it no longer does.
signal asked(words: String)

const WebWindow := preload("res://src/platform/web_window.gd")
const QUALITY := 92
## Seconds a page stands still before its lossless picture is taken.
const SETTLE := 0.3
const WHEEL := 100.0
const AGAIN_MS := 400                 # a click this soon after the last, and as near, counts on
const ZOOMS := [0.5, 0.67, 0.8, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0]
## Keys that write nothing, or not what they are called: [the page's name, its number, what it writes].
const KEYS := {
	KEY_ENTER: ["Enter", 13, "\r"], KEY_KP_ENTER: ["Enter", 13, "\r"], KEY_TAB: ["Tab", 9, ""],
		KEY_BACKSPACE: ["Backspace", 8, ""],
	KEY_ESCAPE: ["Escape", 27, ""], KEY_DELETE: ["Delete", 46, ""], KEY_LEFT: ["ArrowLeft", 37, ""], KEY_UP: ["ArrowUp", 38, ""],
	KEY_RIGHT: ["ArrowRight", 39, ""], KEY_DOWN: ["ArrowDown", 40, ""], KEY_HOME: ["Home", 36, ""], KEY_END: ["End", 35, ""],
	KEY_PAGEUP: ["PageUp", 33, ""], KEY_PAGEDOWN: ["PageDown", 34, ""],
}
## The browser's own numbers for the keys of signs: their characters' are other keys' there (a period's is Delete).
const SIGNS := {KEY_SEMICOLON: 186, KEY_EQUAL: 187, KEY_COMMA: 188, KEY_MINUS: 189, KEY_PERIOD: 190, KEY_SLASH: 191,
	KEY_QUOTELEFT: 192, KEY_BRACKETLEFT: 219, KEY_BACKSLASH: 220, KEY_BRACKETRIGHT: 221, KEY_APOSTROPHE: 222}
const COMMANDS := {KEY_A: "selectAll", KEY_Z: "undo", KEY_Y: "redo"}
const CURSORS := {"pointer": CURSOR_POINTING_HAND, "text": CURSOR_IBEAM, "wait": CURSOR_WAIT, "progress": CURSOR_BUSY,
	"crosshair": CURSOR_CROSS, "move": CURSOR_MOVE, "grab": CURSOR_DRAG, "grabbing": CURSOR_CAN_DROP,
		"not-allowed": CURSOR_FORBIDDEN,
	"ew-resize": CURSOR_HSIZE, "col-resize": CURSOR_HSIZE, "ns-resize": CURSOR_VSIZE, "row-resize": CURSOR_VSIZE}
## Runs beside each page in a world of its own, which the page cannot see: says the pointer's shape, and a drop-down pressed.
const BESIDE := """(() => {
	if (window.__ghost) return; window.__ghost = {}; let last = '';
	const say = (o) => ghostSays(JSON.stringify(o));
	addEventListener('mousemove', (e) => {
		const t = e.target; let c = t instanceof Element ? getComputedStyle(t).cursor : 'auto';
		if (c === 'auto') c = t.isContentEditable || t.matches?.('textarea, input:not([type=button],[type=submit],[type=checkbox],[type=radio],[type=range],[type=file])')
			? 'text' : t.closest?.('a[href]') ? 'pointer' : 'default';
		if (c !== last) say({cursor: last = c});
	}, {capture: true, passive: true});
	addEventListener('mousedown', (e) => {
		const s = e.composedPath()[0]; const at = s instanceof Element ? s.closest('select') : null;
		if (!at || at.multiple || at.size > 1 || at.disabled) return;
		e.preventDefault(); at.focus(); window.__ghost.list = at;
		const r = at.getBoundingClientRect();
		say({list: [...at.options].map((o) => [o.label, o.disabled || o.hidden]), on: at.selectedIndex, x: r.left, y: r.bottom, w: r.width});
	}, true);
	window.__ghost.pick = (i) => { const s = window.__ghost.list; if (!s) return; s.selectedIndex = i;
		for (const n of ['input', 'change']) s.dispatchEvent(new Event(n, {bubbles: true})); };
})()"""
## What is selected, in a box or on the page.
const SELECTED := """(() => { const a = document.activeElement; return a && a.selectionStart != null && a.type !== 'password'
	? a.value.slice(a.selectionStart, a.selectionEnd) : String(getSelection()); })()"""

var address := ""
var title := ""
var loading := false
var zoom := 1.0

var _window: WebWindow
var _picture: ImageTexture
var _reading := false
## Lossless pictures shown since it opened ([method _sharpen]).
var sharpened := 0

var _cast_n := 0                      # pictures of the stream shown: a lossless one taken before the last is let go
var _laid := []                       # what the page was last laid out at
var _clicks := 0
var _clicked_at := Vector2.INF
var _clicked_ms := 0
var _buttons := 0
var _list: PopupMenu
var _list_world := 0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	_list = PopupMenu.new()
	_list.id_pressed.connect(func(i: int) -> void:
		_window.ask("Runtime.evaluate", {"expression": "window.__ghost.pick(%d)" % i, "contextId": _list_world}))
	add_child(_list)
	resized.connect(_lay)
	visibility_changed.connect(_seen)


## Show the page [param w] has open, null for none.
func show_window(w: WebWindow) -> void:
	if _window != null and is_instance_valid(_window):
		_window.heard.disconnect(_heard)
		_window.pictured.disconnect(_pictured)
		_window.turned.disconnect(_begin)
		if _window.is_open():
			_window.ask("Page.stopScreencast")
	_window = w
	_picture = null
	_laid = []
	address = ""
	title = ""
	loading = false
	asked.emit("")
	queue_redraw()
	if w == null:
		return
	w.follows = true
	w.heard.connect(_heard)
	w.pictured.connect(_pictured)
	w.turned.connect(_begin)
	await _begin()


func window() -> WebWindow:
	return _window


func is_shown() -> bool:
	return _window != null and is_instance_valid(_window) and _window.is_open()


# The page the window has now made ready to be shown and worked.
func _begin() -> void:
	var w := _window
	_laid = []
	asked.emit("")
	# (named as the browser it is, not as one nobody is looking at)
	var v: Dictionary = await w.ask_browser("Browser.getVersion")
	if w != _window or not is_shown():
		return
	w.ask("Emulation.setUserAgentOverride", {"userAgent": String(v.get("userAgent", "")).replace("HeadlessChrome", "Chrome")})
	w.ask("Emulation.setFocusEmulationEnabled", {"enabled": true})
	w.ask("Page.setInterceptFileChooserDialog", {"enabled": true})
	w.ask_browser("Browser.setDownloadBehavior",
		{"behavior": "allow", "downloadPath": OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)})
	w.ask("Runtime.enable")
	w.ask("Runtime.addBinding", {"name": "ghostSays", "executionContextName": "ghost"})
	w.ask("Page.addScriptToEvaluateOnNewDocument", {"source": BESIDE, "worldName": "ghost", "runImmediately": true})
	_lay()
	_seen()
	var at: Variant = await w.run("[location.href, document.title]")
	if w == _window and at is Array:
		address = str((at as Array)[0])
		title = str((at as Array)[1])
		changed.emit()


# The page laid out at this control's size, and its picture asked for at the screen's pixels.
func _lay() -> void:
	if not is_shown() or size.x < 16.0 or size.y < 16.0 or not is_inside_tree():
		return
	var sharp := get_screen_transform().get_scale().x
	var px := Vector2i((size * sharp).round())
	var now := [px, zoom]
	if now == _laid:
		return
	_laid = now
	_window.ask("Emulation.setDeviceMetricsOverride",
		{"width": maxi(roundi(size.x / zoom), 1), "height": maxi(roundi(size.y / zoom), 1),
		"deviceScaleFactor": sharp * zoom, "mobile": false})
	if is_visible_in_tree():
		_cast(px)


func _cast(px: Vector2i) -> void:
	_window.ask("Page.startScreencast", {"format": "jpeg", "quality": QUALITY, "maxWidth": px.x, "maxHeight": px.y})


func _seen() -> void:
	if not is_shown():
		return
	if is_visible_in_tree():
		_laid = []
		_lay()
	else:
		_window.ask("Page.stopScreencast")


func _pictured(packet: PackedByteArray) -> void:
	if _reading:
		return
	_reading = true
	var w := _window
	var got: Array = await Workers.away(picture_in.bind(packet), "a page's picture", [])
	_reading = false
	if got.is_empty() or w != _window or not is_shown():
		return
	w.ask("Page.screencastFrameAck", {"sessionId": got[0]})
	var img := got[1] as Image
	if img == null or img.is_empty():
		return
	_show(img)
	_cast_n += 1
	_sharpen(_cast_n)


func _show(img: Image) -> void:
	if _picture != null and Vector2i(_picture.get_size()) == img.get_size() and _picture.get_format() == img.get_format():
		_picture.update(img)
	else:
		_picture = ImageTexture.create_from_image(img)
	queue_redraw()


# The page stood still since picture [param n] of the stream: its lossless picture shown in its place.
func _sharpen(n: int) -> void:
	await get_tree().create_timer(SETTLE).timeout
	var w := _window
	if n != _cast_n or not is_shown() or not is_visible_in_tree():
		return
	var raw: PackedByteArray = await w.ask_raw("Page.captureScreenshot", {"format": "png", "fromSurface": true})
	if raw.is_empty() or n != _cast_n or w != _window:
		return
	var img: Variant = await Workers.away(sharp_in.bind(raw), "a page's sharp picture", null)
	if img is Image and n == _cast_n and w == _window and is_shown():
		_show(img as Image)
		sharpened += 1


## The lossless picture a browser answered with in [param packet]; null where there is none. For a worker.
static func sharp_in(packet: PackedByteArray) -> Variant:
	var msg: Variant = JSON.parse_string(packet.get_string_from_utf8())
	var res: Variant = (msg as Dictionary).get("result") if msg is Dictionary else null
	if not res is Dictionary:
		return null
	var img := Image.new()
	if img.load_png_from_buffer(Marshalls.base64_to_raw(str((res as Dictionary).get("data", "")))) != OK or img.is_empty():
		return null
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	return img


## The picture a browser sent as [param packet], as [its number, the picture]. For a worker.
static func picture_in(packet: PackedByteArray) -> Array:
	var msg: Variant = JSON.parse_string(packet.get_string_from_utf8())
	if not msg is Dictionary:
		return []
	var p: Dictionary = (msg as Dictionary).get("params", {})
	var img := Image.new()
	if img.load_jpg_from_buffer(Marshalls.base64_to_raw(str(p.get("data", "")))) != OK:
		img = null
	return [int(p.get("sessionId", 0)), img]


func _draw() -> void:
	if _picture != null:
		draw_texture_rect(_picture, Rect2(Vector2.ZERO, size), false)


# --- what the page says ------------------------------------------------------------------------------------------------------

func _heard(method: String, p: Dictionary) -> void:
	match method:
		"Page.frameNavigated":
			var f: Dictionary = p.get("frame", {})
			if not f.has("parentId"):
				address = str(f.get("url", ""))
				title = ""
				changed.emit()
		"Page.navigatedWithinDocument":
			if str(p.get("frameId", "")) == _window.page():
				address = str(p.get("url", ""))
				changed.emit()
		"Page.frameStartedLoading", "Page.frameStoppedLoading":
			if str(p.get("frameId", "")) == _window.page():
				loading = method.ends_with("StartedLoading")
				changed.emit()
		"Target.targetInfoChanged":
			var t: Dictionary = p.get("targetInfo", {})
			if str(t.get("targetId", "")) == _window.page() and title != str(t.get("title", "")):
				title = str(t.get("title", ""))
				changed.emit()
		"Page.javascriptDialogOpening":
			if str(p.get("type", "")) == "beforeunload":
				answer(true)
			else:
				asked.emit(str(p.get("message", "")))
		"Page.javascriptDialogClosed":
			asked.emit("")
		"Page.fileChooserOpened":
			_pick_file(int(p.get("backendNodeId", 0)), str(p.get("mode", "")) == "selectMultiple")
		"Runtime.bindingCalled":
			var said: Variant = JSON.parse_string(str(p.get("payload", "")))
			if str(p.get("name", "")) == "ghostSays" and said is Dictionary:
				_beside(said as Dictionary, int(p.get("executionContextId", 0)))


func _beside(said: Dictionary, world: int) -> void:
	if said.has("cursor"):
		mouse_default_cursor_shape = CURSORS.get(str(said["cursor"]), CURSOR_ARROW)
	elif said.has("list"):
		_list_world = world
		_list.clear()
		var rows: Array = said["list"]
		for i in rows.size():
			_list.add_radio_check_item(str(rows[i][0]), i)
			_list.set_item_disabled(i, bool(rows[i][1]))
			_list.set_item_checked(i, i == int(said["on"]))
		var at := get_screen_transform() * (Vector2(float(said["x"]), float(said["y"])) * zoom)
		_list.popup(Rect2i(Vector2i(at), Vector2i(int(float(said["w"]) * zoom * get_screen_transform().get_scale().x), 0)))


## The page's question ([signal asked]) answered.
func answer(yes: bool) -> void:
	if is_shown():
		_window.ask("Page.handleJavaScriptDialog", {"accept": yes})


func _pick_file(node: int, many: bool) -> void:
	var w := _window
	var took := func(ok: bool, paths: PackedStringArray, _filter: int) -> void:
		if ok and not paths.is_empty() and is_instance_valid(w):
			w.ask("DOM.setFileInputFiles", {"files": Array(paths), "backendNodeId": node})
	DisplayServer.file_dialog_show("Pick a file for this page", OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), "", false,
		DisplayServer.FILE_DIALOG_MODE_OPEN_FILES if many else DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(),
			took)


# --- what the person does ----------------------------------------------------------------------------------------------------

## To the page before: whether there was one, in this tab or the one it was opened from.
func back() -> bool:
	if not is_shown():
		return false
	var h: Dictionary = await _window.ask("Page.getNavigationHistory")
	var at := int(h.get("currentIndex", 0)) - 1
	var all: Array = h.get("entries", [])
	if at >= 0 and at < all.size() and str(all[at]["url"]) != "about:blank":
		_window.ask("Page.navigateToHistoryEntry", {"entryId": int(all[at]["id"])})
		return true
	return _window.turn_back()


func reload() -> void:
	if is_shown():
		_window.ask("Page.stopLoading" if loading else "Page.reload")


func zoom_by(way: int) -> void:
	zoom = 1.0 if way == 0 else float(ZOOMS[clampi(ZOOMS.find(zoom) + way, 0, ZOOMS.size() - 1)])
	_lay()


static func _mods(e: InputEventWithModifiers) -> int:
	return int(e.alt_pressed) | int(e.ctrl_pressed) << 1 | int(e.meta_pressed) << 2 | int(e.shift_pressed) << 3


func _gui_input(event: InputEvent) -> void:
	if not is_shown():
		return
	var mb := event as InputEventMouseButton
	var mm := event as InputEventMouseMotion
	if mm != null:
		_mouse("mouseMoved", mm.position, mm, {"button": "none"})
	elif mb != null and mb.button_index >= MOUSE_BUTTON_WHEEL_UP and mb.button_index <= MOUSE_BUTTON_WHEEL_RIGHT:
		if mb.pressed:
			var by := WHEEL * (mb.factor if mb.factor > 0.0 else 1.0)
			if mb.ctrl_pressed:
				zoom_by(1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
				accept_event()
				return
			var d: Vector2 = {MOUSE_BUTTON_WHEEL_UP: Vector2.UP, MOUSE_BUTTON_WHEEL_DOWN: Vector2.DOWN,
				MOUSE_BUTTON_WHEEL_LEFT: Vector2.LEFT,
				MOUSE_BUTTON_WHEEL_RIGHT: Vector2.RIGHT}[mb.button_index] * by
			if mb.shift_pressed:
				d = Vector2(d.y, d.x)
			_mouse("mouseWheel", mb.position, mb, {"deltaX": d.x, "deltaY": d.y})
	elif mb != null and mb.button_index == MOUSE_BUTTON_XBUTTON1:
		if mb.pressed:
			back()
	elif mb != null and mb.button_index <= MOUSE_BUTTON_MIDDLE:
		if mb.pressed:
			grab_focus()
			var near := mb.position.distance_to(_clicked_at) < 5.0 and Time.get_ticks_msec() - _clicked_ms < AGAIN_MS
			_clicks = _clicks + 1 if near else 1
			_clicked_at = mb.position
			_clicked_ms = Time.get_ticks_msec()
		var bit: int = {MOUSE_BUTTON_LEFT: 1, MOUSE_BUTTON_RIGHT: 2, MOUSE_BUTTON_MIDDLE: 4}[mb.button_index]
		_buttons = _buttons | bit if mb.pressed else _buttons & ~bit
		_mouse("mousePressed" if mb.pressed else "mouseReleased", mb.position, mb,
			{"button": {1: "left", 2: "right", 4: "middle"}[bit], "clickCount": _clicks})
	else:
		return
	accept_event()


func _mouse(kind: String, at: Vector2, e: InputEventWithModifiers, more: Dictionary) -> void:
	var p := {"type": kind, "x": at.x / zoom, "y": at.y / zoom, "modifiers": _mods(e), "buttons": _buttons}
	p.merge(more)
	_window.ask("Input.dispatchMouseEvent", p)


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not has_focus() or not is_visible_in_tree() or not is_shown() or k.keycode in [KEY_F5, KEY_F11] \
		or (k.unicode == 96 and not k.ctrl_pressed):
		return
	get_viewport().set_input_as_handled()
	_key(k)


func _key(k: InputEventKey) -> void:
	var held := k.ctrl_pressed or k.meta_pressed
	if held and not k.alt_pressed:
		if k.keycode in [KEY_C, KEY_X, KEY_V, KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT, KEY_0, KEY_R]:
			if k.pressed:
				_own_key(k)
			return
	var p := {"type": "keyDown" if k.pressed else "keyUp", "modifiers": _mods(k)}
	if KEYS.has(k.keycode):
		var row: Array = KEYS[k.keycode]
		p.merge({"key": row[0], "code": row[0], "windowsVirtualKeyCode": row[1]})
		if k.pressed and not String(row[2]).is_empty():
			p["text"] = row[2]
	else:
		var s := String.chr(k.unicode) if k.unicode >= 32 else ""
		var named := k.keycode == KEY_SPACE or (k.keycode >= KEY_0 and k.keycode <= KEY_9) \
			or (k.keycode >= KEY_A and k.keycode <= KEY_Z)
		var code := int(k.keycode) if named else int(SIGNS.get(k.keycode, 0))
		if s.is_empty() and code == 0:
			return
		p.merge({"key": s if not s.is_empty() else String.chr(k.keycode).to_lower(), "windowsVirtualKeyCode": code})
		if k.keycode >= KEY_A and k.keycode <= KEY_Z:
			p["code"] = "Key" + String.chr(code)
		# (AltGr writes with Ctrl and Alt both held)
		if k.pressed and not s.is_empty() and (not held or k.alt_pressed):
			p["text"] = s
	if k.pressed and held and COMMANDS.has(k.keycode):
		p["commands"] = ["redo" if k.keycode == KEY_Z and k.shift_pressed else COMMANDS[k.keycode]]
	if k.echo:
		p["autoRepeat"] = true
	_window.ask("Input.dispatchKeyEvent", p)


# A key this answers itself: the clipboard is the machine's, and a browser nobody sees has one of its own.
func _own_key(k: InputEventKey) -> void:
	match k.keycode:
		KEY_V:
			_window.type(DisplayServer.clipboard_get())
		KEY_C, KEY_X:
			var got: Variant = await _window.run(SELECTED)
			if got is String and not (got as String).is_empty():
				DisplayServer.clipboard_set(got as String)
				if k.keycode == KEY_X and is_shown():
					_window.ask("Input.dispatchKeyEvent",
						{"type": "keyDown", "key": "Delete", "code": "Delete", "windowsVirtualKeyCode": 46})
		KEY_EQUAL, KEY_KP_ADD:
			zoom_by(1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			zoom_by(-1)
		KEY_0:
			zoom_by(0)
		KEY_R:
			reload()

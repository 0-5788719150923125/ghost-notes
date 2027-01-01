extends "res://tests/probe_case.gd"

## web_view_check - a web page shown and worked inside the app ([WebView], [BrowserPanel]), with the machine's real browser and no
## window of it anywhere, on a page of its own (no network or account):
##
##   tests/run_boot_probe.sh tests/ui/web_view_check.gd 90
##
## - The page is laid out at the control's size and its picture comes at the screen's pixels, and again as either changes
##   (control: none before it is open).
## - Standing still, a lossless picture is shown in the stream's place, once (control: one for a picture since replaced is not).
## - A press, what is typed, Ctrl+A, the wheel, a drop-down and a question reach the page (control: each is read from it before).
## - Its keys are kept from the app; F5 and backtick go on.
## - A page in a tab of its own is followed, and Back returns.
## - ONE BROWSER ON THE PROFILE: a page ghost fills waits while the person's is in sight, and has it once that is hidden.
## - What is typed as an address is one, or a search.
## A machine with no browser holds the last alone, and says so.

const WebWindow := preload("res://src/platform/web_window.gd")
const ROOT := "user://web_view_check"
const PAGE := """<!doctype html><title>One</title><style>body { margin: 0; background: #00f; height: 3000px; }
* { position: absolute; width: 200px; height: 40px; } style, title, head { display: none; } html { width: 100%; height: auto; }</style>
<body style="position: static; width: 100%"><button style="left:10px; top:10px" onclick="window.pressed = (window.pressed || 0) + 1">go</button>
<input id=t style="left:10px; top:60px"><select id=s style="left:10px; top:110px"><option>a<option>b<option>c</select>
<button style="left:10px; top:160px" onclick="window.said = confirm('Sure?')">ask</button>
<a style="left:10px; top:210px" target=_blank href="two.html">two</a>"""

var _panel: BrowserPanel


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_ok(BrowserPanel.address_of("example.org/a") == "https://example.org/a" and BrowserPanel.address_of("http://a.b")
		== "http://a.b"
		and BrowserPanel.address_of("localhost:80/x") == "http://localhost:80/x", "an address is one")
	var asking := BrowserPanel.CONSENT + "v2/auth?client_id=x&redirect_uri=http%3A%2F%2F127.0.0.1%3A1"
	_ok(BrowserPanel.hand_page(asking) == asking
		and BrowserPanel.hand_page("https://a.b/?c=1") == BrowserPanel.ADD_ACCOUNT + "https%3A%2F%2Fa.b%2F%3Fc%3D1",
		"a sign-in made by hand is the one a program asked for, else one more account on the way to the page")
	_ok(BrowserPanel.address_of("what is.this").contains("search?q=what%20is.this")
		and BrowserPanel.address_of("ghosts").contains("search?q="),
		"anything else is searched for")
	if Browsing.program().is_empty():
		print("  (no browser on this machine: the page itself is not held)")
		_end()
		return
	Files.remove_tree(ROOT)
	Files.write_text(ROOT + "/one.html", PAGE)
	Files.write_text(ROOT + "/two.html", "<!doctype html><title>Two</title>")
	var profile := Browsing.profile
	Browsing.profile = ROOT + "/browser"
	WebWindow.extra_args = PackedStringArray(["--no-sandbox"])
	_panel = BrowserPanel.new()
	add_child(_panel)
	await _page()
	await _profile()
	_panel.home()
	var dir := ProjectSettings.globalize_path(Browsing.profile)
	_ok(await _until(func() -> bool: return Browsing.holder(dir) == 0), "the start page lets the browser go")
	_panel.free()
	Browsing.profile = profile
	WebWindow.extra_args = PackedStringArray()
	Files.remove_tree(ROOT)
	_end()


func _page() -> void:
	_panel.open()
	var view := _panel.view
	_ok(_panel.visible and not view.visible and view.get(&"_picture") == null, "CONTROL: the tiles alone, and no picture")
	_panel.open("file://" + ProjectSettings.globalize_path(ROOT + "/one.html"))
	# (a browser's first start on a fresh profile may take a while on a busy machine)
	var shown := await _until(func() -> bool: return view.get(&"_picture") != null and view.title == "One", 600)
	_ok(shown, "a page is shown (%s)" % view.title)
	if not shown:
		return
	var want := Vector2i((view.size * view.get_screen_transform().get_scale().x).round())
	_ok(await _until(func() -> bool: return _pixels(view) == want), "its picture is the screen's pixels (%s of %s)" % [_pixels(view), want])
	var blue := ((view.get(&"_picture") as ImageTexture).get_image()).get_pixel(want.x / 2, want.y / 2)
	_ok(blue.b > 0.9 and blue.r < 0.1, "...and the page's (%s)" % blue)
	# (as long as its first start: a busy machine is a while about a picture this large)
	_ok(await _until(func() -> bool: return int(view.get(&"sharpened")) > 0, 600), "standing still, its lossless picture is shown")
	var stood := int(view.get(&"sharpened"))
	for i in 120:
		await get_tree().process_frame
	_ok(int(view.get(&"sharpened")) - stood <= 1, "...once: taking it brings no picture that asks for another (%d more)"
		% (int(view.get(&"sharpened")) - stood))
	view.set(&"_cast_n", int(view.get(&"_cast_n")) + 1)
	var held := int(view.get(&"sharpened"))
	view.call(&"_sharpen", int(view.get(&"_cast_n")) - 1)
	for i in 60:
		await get_tree().process_frame
	_ok(int(view.get(&"sharpened")) == held, "CONTROL: one asked for a picture since replaced is not shown")
	_ok(int(await _says("innerWidth")) == roundi(view.size.x), "it is laid out at the control's width")
	view.zoom_by(1)
	_ok(absi(int(await _says("innerWidth")) - roundi(view.size.x / 1.1)) <= 1, "...and less of it where it is zoomed")
	view.zoom_by(0)

	_ok(await _says("window.pressed || 0") == 0, "CONTROL: nothing pressed yet")
	_press(view, Vector2(50, 30))
	_ok(await _comes("window.pressed", 1), "a press reaches it, once")
	_press(view, Vector2(50, 80))
	for c: String in "hé 1":
		_type(c)
	_ok(await _comes("t.value", "hé 1"), "what is typed is written (%s)" % await _says("t.value"))
	_key(KEY_A, 0, true)
	_type("z")
	_ok(await _comes("t.value", "z"), "Ctrl+A and a letter write over it")
	_key(KEY_BACKSPACE, 0)
	_ok(await _comes("t.value", ""), "and Backspace takes it")
	var signs := "a.b-c'd\"e!f#g$h%i&j(k)l*m+n,o/p:q;r<s=t>u?v@w[x\\y]z^_{|}~"
	for c: String in signs:
		_key(c.to_upper().unicode_at(0) as Key, c.unicode_at(0))
	_ok(await _comes("t.value", signs), "every sign is written, none taken for another key (%s)" % await _says("t.value"))
	_key(KEY_A, 0, true)
	_key(KEY_DELETE, 0)
	_ok(await _comes("t.value", ""), "CONTROL: Delete is still Delete")

	_press(view, Vector2(50, 130))
	var list: PopupMenu = view.get(&"_list")
	_ok(await _until(func() -> bool: return list.visible) and list.item_count == 3 and list.is_item_checked(0), "a drop-down's list is shown")
	list.id_pressed.emit(2)
	list.hide()
	_ok(await _comes("s.value", "c"), "...and what is picked is its")
	_press(view, Vector2(50, 180))
	var ask: Control = _panel.get(&"_ask")
	_ok(await _until(func() -> bool: return ask.visible), "a question is asked here")
	view.answer(true)
	_ok(await _comes("window.said", true) and not ask.visible, "...and its answer is heard")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = Vector2(400, 300)
	view._gui_input(wheel)
	_ok(await _until(func() -> bool: return int(await _says("scrollY")) > 50), "the wheel scrolls it")
	await _says("scrollTo(0, 0)")

	view.grab_focus()
	_ok(_kept(KEY_SPACE, 32) and not _kept(KEY_F5, 0) and not _kept(KEY_QUOTELEFT, 96),
		"its keys are kept from the app, F5 and backtick are not")
	view.release_focus()
	_ok(not _kept(KEY_SPACE, 32), "CONTROL: without the keyboard it keeps none")
	_press(view, Vector2(50, 230))
	_ok(await _until(func() -> bool: return view.title == "Two" and view.address.ends_with("two.html")), "a tab of its own is followed (%s)"
		% view.address)
	await _panel.call(&"_go_back")
	_ok(await _until(func() -> bool: return view.title == "One") and await _says("s.value") == "c", "...and Back is the page as it was")


func _profile() -> void:
	var filled := WebWindow.new(Browsing.profile)
	add_child(filled)
	var up := []
	var fill := func() -> void: up.append(await filled.open("file://" + ProjectSettings.globalize_path(ROOT + "/two.html"), true))
	fill.call()
	await get_tree().create_timer(1.0).timeout
	_ok(up.is_empty() and filled.held_up and _panel.has_page(), "a page ghost fills waits while theirs is in sight")
	_panel.close()
	_ok(_panel.has_page(), "hidden, theirs is kept")
	_ok(await _until(func() -> bool: return not up.is_empty()) and str(up[0]).is_empty(), "...until the profile is wanted")
	_panel.show_window(filled)
	_ok(_panel.visible and await _until(func() -> bool: return _panel.view.title == "Two"), "the page filled is shown in its place")
	_panel.home()
	_ok(not _panel.view.visible and await _until(func() -> bool: return not filled.is_open()), "and the start page lets it go")
	filled.free()


func _pixels(view: WebView) -> Vector2i:
	var p: ImageTexture = view.get(&"_picture")
	return Vector2i(p.get_size()) if p != null else Vector2i.ZERO


func _says(js: String) -> Variant:
	return await _panel.view.window().run(js)


func _comes(js: String, want: Variant) -> bool:
	for i in 60:
		var got: Variant = await _says(js)
		if typeof(got) == typeof(want) and got == want or (got is float and want is int and int(got as float) == want):
			return true
		await get_tree().create_timer(0.05).timeout
	return false


func _until(what: Callable, tries := 200) -> bool:
	for i in tries:
		if await what.call():
			return true
		await get_tree().create_timer(0.05).timeout
	return false


func _press(view: WebView, at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		view._gui_input(e)


func _type(c: String) -> void:
	_key(OS.find_keycode_from_string(c.to_upper()) if c != "é" else KEY_NONE, c.unicode_at(0))


func _key(code: Key, unicode: int, ctrl := false) -> void:
	for down: bool in [true, false]:
		_panel.view._key(_event(code, unicode, down, ctrl))


func _event(code: Key, unicode: int, down := true, ctrl := false) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = code
	k.unicode = unicode
	k.pressed = down
	k.ctrl_pressed = ctrl
	return k


# Whether the view takes key [param code] from what comes after it.
func _kept(code: Key, unicode: int) -> bool:
	var after := After.new()
	add_child(after)
	move_child(after, 0)
	get_viewport().push_input(_event(code, unicode))
	var heard := after.heard
	after.free()
	return not heard


func _end() -> void:
	print("web_view_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


class After extends Node:
	var heard := false

	func _input(e: InputEvent) -> void:
		heard = heard or e is InputEventKey

extends CanvasLayer
class_name BrowserPanel

## BrowserPanel - ghost's browser ([Browsing]) inside the app, behind the row's globe: a tile for each of [constant
## Browsing.SITES], or a page ([WebView]) under one bar - back, reload, the start page, its address.
##
##   panel.open()                        # as it was left, else the tiles
##   panel.open("https://...")           # that page
##   panel.show_window(w)                # a page ghost fills, open already: the person sees it and works it here too
##   panel.close()                       # out of sight, its page kept
##
## ONE BROWSER RUNS ON THE PROFILE AT A TIME. The person's page goes on while this is hidden, for [constant KEPT_S] or until a
## page ghost fills needs the profile ([method give_way]), and is never taken from them while it is in sight. The start page lets
## go of the page, and of the browser.
##
## GOOGLE TAKES NO SIGN-IN where a program can speak to the browser, as ghost does to show it. Where it says so, the sign-in is
## made in a window of its own ([method WebWindow.by_hand]), opened by itself and by a button: the very page asked for where that
## is a program's own asking, so its answer comes back to who waits for it, else one more account beside those signed in to
## ([method hand_page]). What is signed in to there is signed in to here.
##
## Test: tests/ui/web_view_check.gd.

## Shown or hidden.
signal opened(on: bool)

const WebWindow := preload("res://src/platform/web_window.gd")
const KEPT_S := 300.0
## Google's page for a browser it takes no sign-in from.
const REFUSED := "/signin/rejected"
## Google's page that takes one more account, whoever is signed in already, and the start of one asking for a program.
const ADD_ACCOUNT := "https://accounts.google.com/AddSession?continue="
const CONSENT := "https://accounts.google.com/o/oauth2/"
const TILE := Vector2(200, 110)

var view: WebView

var _room: PanelContainer
var _tiles: Control
var _bar: Control
var _address: LineEdit
var _back: Button
var _reload: Button
var _ask: Control
var _ask_words: Label
var _own: Button
var _said: Label
var _mine: WebWindow                  # the person's page
var _shown: WebWindow                 # what is shown: it, or a page ghost fills
var _asked := 0
var _wanted := ""                     # the page last asked for, which a sign-in may stand before
var _handed := false                  # the window a sign-in is made in is open, or opening
var _hidden_ms := 0


func _init() -> void:
	layer = 252
	visible = false
	_room = PanelContainer.new()
	_room.add_theme_stylebox_override("panel", Controls.box(Color(0.06, 0.07, 0.10), 8, Color(0.20, 0.26, 0.36), 1))
	add_child(_room)
	var col := Controls.column(0)
	_room.add_child(col)
	_bar = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		_bar.add_theme_constant_override("margin_" + side, 6)
	col.add_child(_bar)
	var row := Controls.row(4)
	_bar.add_child(row)
	_back = _button("‹", "Back", _go_back)
	_reload = _button("↻", "Load this page again (Ctrl+R)", func() -> void: view.reload())
	var start := _button("⌂", "The start page. This page closes.", home)
	_address = LineEdit.new()
	_address.placeholder_text = "Search, or an address"
	_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address.select_all_on_focus = true
	_address.text_submitted.connect(func(t: String) -> void:
		if not t.strip_edges().is_empty():
			open(address_of(t)))
	_own = Controls.button("Sign in in a window",
		"Google takes no sign-in inside the app. Its page opens in a window; sign in, close it, "
		+ "and you are signed in here.", _by_hand)
	for c: Control in [_back, _reload, start, _address, _own,
		_button("×", "Close. The page stays as it is for a few minutes.", close)]:
		row.add_child(c)
	_ask = MarginContainer.new()
	for side: String in ["left", "right", "bottom"]:
		_ask.add_theme_constant_override("margin_" + side, 8)
	col.add_child(_ask)
	var asks := Controls.row(8)
	_ask.add_child(asks)
	_ask_words = Controls.words("")
	_ask_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	asks.add_child(_ask_words)
	asks.add_child(Controls.button("OK", "", func() -> void: view.answer(true)))
	asks.add_child(Controls.button("Cancel", "", func() -> void: view.answer(false)))
	view = WebView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.changed.connect(_tell)
	view.asked.connect(func(words: String) -> void:
		_ask_words.text = words
		_ask.visible = not words.is_empty())
	col.add_child(view)
	_tiles = _start_page()
	col.add_child(_tiles)
	_ask.hide()
	_tell()


func _ready() -> void:
	place(0.0)
	Browsing.shown_in = open
	Browsing.page_shown = show_window
	Browsing.gives_way = give_way
	var every := Timer.new()
	every.wait_time = 5.0
	every.autostart = true
	every.timeout.connect(func() -> void:
		if not visible and _mine != null and Time.get_ticks_msec() - _hidden_ms > int(KEPT_S * 1000.0):
			_let_go())
	add_child(every)


func _exit_tree() -> void:
	if Browsing.shown_in == open:
		Browsing.shown_in = Callable()
		Browsing.page_shown = Callable()
		Browsing.gives_way = Callable()


## Over the frame, above the row, whose buttons have stepped up by [param inset].
func place(inset: float) -> void:
	_room.set_anchors_preset(Control.PRESET_FULL_RECT)
	_room.offset_left = Shell.ROW_MARGIN
	_room.offset_right = - Shell.ROW_MARGIN
	_room.offset_top = Shell.ROW_MARGIN
	_room.offset_bottom = - Shell.ROW_TOP - 8.0 - inset


static func _button(text: String, tip: String, act: Callable) -> Button:
	var b := Controls.button(text, tip, act)
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(32, 30)
	b.add_theme_font_size_override("font_size", 18)
	return b


func _start_page() -> Control:
	var mid := CenterContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := Controls.column(28)
	mid.add_child(col)
	var named := Controls.label(String(ProjectSettings.get_setting("application/config/name")), 28)
	named.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(named)
	var row := Controls.row(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	for site: Dictionary in Browsing.SITES:
		var c := Color(String(site["color"]))
		var b := Controls.button(String(site["name"]), "", open.bind(String(site["url"])))
		b.custom_minimum_size = TILE
		b.add_theme_font_size_override("font_size", 18)
		for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, c)
		b.add_theme_stylebox_override("normal", Controls.box(Color.TRANSPARENT, 10, c, 1))
		b.add_theme_stylebox_override("hover", Controls.box(Color(c, 0.14), 10, c, 1))
		b.add_theme_stylebox_override("pressed", Controls.box(Color(c, 0.22), 10, c, 1))
		row.add_child(b)
	_said = Controls.label("", 14)
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_said)
	return mid


## In sight, at [param url], else as it was left: "" once it is on its way, else why not.
func open(url := "") -> String:
	_up()
	if url.is_empty():
		return ""
	if Browsing.program().is_empty():
		return "" if OS.shell_open(url) == OK else WebWindow.NO_BROWSER
	_go(url)
	return ""


func _up() -> void:
	if not visible:
		visible = true
		opened.emit(true)
	if view.is_shown():
		view.grab_focus()
	else:
		_address.grab_focus()


# To [param url] in the person's page, opened where there is none. A page ghost fills is let go of first.
func _go(url: String) -> void:
	_asked += 1
	_wanted = url
	var mine := _asked
	if _shown != null and _shown == _mine and _mine.is_open():
		_mine.go(url)
		view.grab_focus()
		return
	_address.text = url
	_say("Opening %s" % url.get_slice("/", 2))
	if _shown != null and _shown != _mine:
		await _shown.close()
	if _mine == null:
		_mine = WebWindow.new(Browsing.profile)
		_mine.gone.connect(_gone.bind(_mine))
		add_child(_mine)
	var err: String = await _mine.open(url, true)
	if mine != _asked:
		return
	if err.is_empty():
		show_window(_mine)
	else:
		_say(err.left(1).to_upper() + err.substr(1) + ".")


## Show the page [param w] has open, in sight.
func show_window(w: WebWindow) -> void:
	_shown = w
	if w != _mine and not w.gone.is_connected(_gone):
		w.gone.connect(_gone.bind(w), CONNECT_ONE_SHOT)
	_say("")
	_up()
	view.show_window(w)
	_tell()
	view.grab_focus()


func _gone(w: WebWindow) -> void:
	if w == _shown:
		_shown = null
		view.show_window(null)
		_tell()


## Out of sight, its page kept.
func close() -> void:
	if visible:
		visible = false
		_hidden_ms = Time.get_ticks_msec()
		opened.emit(false)


## The start page, its page closed.
func home() -> void:
	_asked += 1
	_say("")
	_address.text = ""
	var was := _shown
	_shown = null
	view.show_window(null)
	_tell()
	if was != null:
		was.close()
	_address.grab_focus()


## The profile is wanted by a page ghost fills: the person's is let go of, unless it is in sight.
func give_way() -> void:
	if not visible:
		_let_go()


## Whether a page is open, in sight or not.
func has_page() -> bool:
	return _shown != null


func _let_go() -> void:
	if _mine != null and _mine.is_open():
		_mine.close()


func _go_back() -> void:
	if not await view.back():
		home()


## Where a sign-in to reach [param wanted] is made by hand.
static func hand_page(wanted: String) -> String:
	return wanted if wanted.begins_with(CONSENT) else ADD_ACCOUNT + wanted.uri_encode()


func _by_hand() -> void:
	var w := _mine
	if w == null or _handed:
		return
	_handed = true
	_asked += 1
	var mine := _asked
	var wanted := _wanted
	_say("Sign in in the window that opened, and close it.")
	var err: String = await w.by_hand(hand_page(wanted))
	_handed = false
	if mine != _asked:
		return
	_say(err)
	if not err.is_empty():
		return
	# (a program's asking was answered there; any other page is opened again, signed in to)
	if wanted.begins_with(CONSENT):
		close()
	elif visible:
		_go(wanted)


func _say(words: String) -> void:
	_said.text = words


func _tell() -> void:
	var on := _shown != null
	view.visible = on
	_tiles.visible = not on
	_back.disabled = not on
	_reload.disabled = not on
	_reload.text = "×" if view.loading else "↻"
	var refused := on and _shown == _mine and view.address.contains(REFUSED)
	_own.visible = refused
	if refused and visible and not _handed:
		_by_hand.call_deferred()
	if on and not _address.has_focus():
		_address.text = "" if view.address == "about:blank" else view.address
	elif not on and _said.text.is_empty() and not _address.has_focus():
		_address.text = ""


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if visible and k != null and k.pressed and k.keycode == KEY_ESCAPE and not view.has_focus():
		get_viewport().set_input_as_handled()
		close()


## What is typed in the address box as an address: itself where it is one, else a search for it.
static func address_of(typed: String) -> String:
	var t := typed.strip_edges()
	if t.contains("://") or t.begins_with("about:"):
		return t
	var host := t.get_slice("/", 0).get_slice(":", 0)
	if not t.contains(" ") and (host == "localhost" or host.is_valid_ip_address()):
		return "http://" + t
	if not t.contains(" ") and host.contains(".") and not host.ends_with("."):
		return "https://" + t
	return "https://www.google.com/search?q=" + t.uri_encode()

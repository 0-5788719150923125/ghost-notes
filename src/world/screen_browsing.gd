extends RefCounted
class_name ScreenBrowsing

## ScreenBrowsing - a hand browsing the web on a device's screen: one engine for every screen that does (the tablet format's,
## [BrowsingPart]; the Dispatch desk's tablet, [TabletPart]). Its driver says what the hand does as STEPS, each a few primitives
## timed by what drives it, every time in show seconds:
##
##     t0                      when the step begins (the steps in order of it); `pace`, how fast the hand goes (1 at speed 1)
##     on: Vector2(from, to)   the screen woken                lock: t    laid down at t: left lit, then locking itself
##     taps: [{t, at}]         a finger down at t on `at`: icon, back, plus, bar, or on a page - link (`from`'s word `word`),
##                             search (its box), reply (its message box), send, sound (its sound button)
##     opens: Vector2          the browser growing out of its icon on the home screen
##     adds: t, adds_page      a tab added at t: blank (-1, its bar taken and the keyboard up) or loading (-2)
##     field, text, edit,      typing into a field (bar, search - a page's own box, reply - its message box): taken at
##       keys, go              `edit` (the keyboard rising), each key at its time in `keys`, entered at `go` (Enter, or Send)
##     load: Vector2           the load line running; hops, hops0: through a redirect's addresses first
##     show, page, tab,        the page arriving in its tab, `behind` it how many pages Back goes to
##       behind
##     sound: Vector2          a page's sound on between the two times
##
## The screen is replayed from the steps at any moment ([method state_at]) - one model of what it shows, never what the last
## frame showed - and drawn one way ([method draw], under [BrowserChrome]'s furniture, the pages laid out by [WebPage]). How far
## a page is scrolled is its driver's (a reading kept in view, a room's words followed), handed in as a function and moved by
## the moves here ([method move], [method scroll_at]: a drag, a fling or an even glide).
##
## The state is a [State]: what the steps say, and what its driver adds - the words lit, the status bar's clock and battery, a
## notification up.
##
## What differs between screens is a setting, never a second path: what it wakes to ([member home]), pages padded with
## placeholder stories or ending where their writing does ([member placeholders]), how bold a finger's mark is for how near the
## screen is seen ([member touch]), how bright its glass glows ([member glow]), how often its clock moves ([member frame]).
##
## Test: tests/world/screen_browsing_unit.gd, tests/format/tablet_camera_check.gd, tests/dispatch/dispatch_check.gd.

## The screen, in texture pixels (portrait, 3:4); the page begins under the browser's furniture.
const SIZE := Vector2(1200.0, 1600.0)
const TOP := BrowserChrome.TOP
## A finger (seconds at the hand's pace): coming down, then the press and its ripple; how long a pressed link stays shaded.
const TOUCH_IN := 0.22
const TOUCH_OUT := 0.6
const PRESS_HOLD := 0.7
## The keyboard rises and goes down over KEYBOARD; a key under the finger shows for KEY_SHOWN, and Enter for ENTER_SHOWN
## before a field is entered (seconds at the hand's pace).
const KEYBOARD := 0.45
const KEY_SHOWN := 0.18
const ENTER_SHOWN := 0.25
## A screen laid down is left lit LOCK seconds, dimmed to DIMMED for the last DIM of them, then dark over OFF.
const LOCK := 30.0
const DIM := 5.0
const DIMMED := 0.35
const OFF := 0.4
## How far above the keyboard a live page's message box stands while a reply is typed (px).
const KEYBOARD_CLEAR := 18.0

## It wakes to its home screen, the browser opened from its icon (else to the browser on a blank tab).
var home := true
## Its pages padded with placeholder stories ([member WebPage.placeholders]), else ending where their writing does.
var placeholders := true
## How bold a finger's mark is: 1 for a screen seen whole from afar, less for one held up near the eye.
var touch := 1.0
## How bright its glass glows lit.
var glow := 1.15
## How often its clock moves (seconds; 0 every frame): a screen among many redrawn only as often as its picture changes.
var frame := 0.0
## The number its home screen's apps and a blank tab's favorites are made up from.
var seed := 0
## A picture on a page by its key.
var textures: Callable = func(_k: String) -> Texture2D: return null

## The pages ([WebScript]'s document), and each word's first letter's place in their text (for the hues they are lit in).
var doc := {}
var char0 := PackedInt32Array()

var _pages := {}                      # "page|orient" -> WebPage
var _vp: SubViewport = null
var _canvas: _Canvas = null
var _over: _Canvas = null
var _glass: ShaderMaterial = null


## The screen at a moment ([method state_at]), as [method draw] draws it.
class State:
	var on := 0.0                 # how lit it is
	var app := "home"             # home or browser, and how far it is open
	var open := 0.0
	var tabs: Array = []          # a page each (-1 blank, -2 loading), the tab up, how many pages are behind each tab
	var tab := 0
	var behind := {}
	var page := -2                # the page up (-3 the home screen), its scroll, what the bar says, whether Back can be pressed
	var scroll := 0.0
	var url := ""
	var can_back := false
	var field := ""               # the field typed into, what is typed there, whether the caret is in it
	var typed := ""
	var editing := false
	var kb := 0.0                 # the keyboard, and the key under the finger
	var key := ""
	var key_k := 0.0
	var touched := false          # a finger down: where, how long since it pressed, on which page
	var touch := Vector2.ZERO
	var touch_dt := 0.0
	var touch_page := -9
	var press_page := -9          # a link shaded under it: its page (-9 none), its word, how dark
	var press_word := -1
	var press_k := 0.0
	var load_line := -1.0         # the load line (-1 none), the page loading (-9 none), a redirect's address passed through
	var going := -9
	var hop := ""
	var hop_page := false
	var posting := false          # a reply being typed, and what was sent
	var sent: Array = []
	var sound := false            # a live page's sound on
	var orient := 0               # the layout it is drawn in, and its clock
	var now := 0.0
	# what its driver adds: the words lit, the status bar's clock and battery, a notification up ({} none) and how long
	var lit: WebPage.Lit = null
	var minutes := 0
	var battery := 70.0
	var note := {}
	var note_u := 0.0

	## A copy, its lists shared.
	func copy() -> State:
		var c := State.new()
		c.on = on
		c.app = app
		c.open = open
		c.tabs = tabs
		c.tab = tab
		c.behind = behind
		c.page = page
		c.scroll = scroll
		c.url = url
		c.can_back = can_back
		c.field = field
		c.typed = typed
		c.editing = editing
		c.kb = kb
		c.key = key
		c.key_k = key_k
		c.touched = touched
		c.touch = touch
		c.touch_dt = touch_dt
		c.touch_page = touch_page
		c.press_page = press_page
		c.press_word = press_word
		c.press_k = press_k
		c.load_line = load_line
		c.going = going
		c.hop = hop
		c.hop_page = hop_page
		c.posting = posting
		c.sent = sent
		c.sound = sound
		c.orient = orient
		c.now = now
		c.lit = lit
		c.minutes = minutes
		c.battery = battery
		c.note = note
		c.note_u = note_u
		return c

	## Whether it draws as [param o] does (null draws as nothing does): what it draws, what moves frame to frame first.
	func same(o: State) -> bool:
		return o != null and now == o.now and scroll == o.scroll and touch_dt == o.touch_dt and kb == o.kb and key_k == o.key_k \
			and press_k == o.press_k and load_line == o.load_line and on == o.on and open == o.open and note_u == o.note_u \
			and battery == o.battery and minutes == o.minutes and (o.lit == null if lit == null else lit.same(o.lit)) \
			and app == o.app and page == o.page and orient == o.orient and tabs == o.tabs and tab == o.tab and url == o.url \
			and can_back == o.can_back and field == o.field and typed == o.typed and editing == o.editing and key == o.key \
			and touched == o.touched and touch == o.touch and press_page == o.press_page and press_word == o.press_word \
			and hop == o.hop and hop_page == o.hop_page and sent == o.sent and sound == o.sound and note == o.note


# --- the screen ----------------------------------------------------------------------------------------------------------------

## Its screen mounted under [param parent]: drawn into a texture of its own, only when what it shows changes.
func mount(parent: Node) -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIZE)
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	parent.add_child(_vp)
	_canvas = _Canvas.new(self)
	_vp.add_child(_canvas)
	_over = _Canvas.new(self)
	_over.visible = false
	_vp.add_child(_over)


## Its screen's picture (null before it is mounted).
func texture() -> Texture2D:
	return _vp.get_texture() if _vp != null else null


## Its screen drawn on face [param face] of [param rig] (a [PropRig]) through the glass ([constant BrowserChrome.GLASS_SHADER]):
## the face's size and its rounded corners. Returns the face's node, null where the rig has no such face.
func glass_on(rig: Object, face: String) -> MeshInstance3D:
	_glass = null
	var node: MeshInstance3D = rig.call("face", face) if rig != null else null
	if node == null:
		return null
	var part: Dictionary = rig.call("face_part", face)
	_glass = ShaderMaterial.new()
	_glass.shader = BrowserChrome.glass()
	_glass.set_shader_parameter("screen_tex", texture())
	_glass.set_shader_parameter("size", (part.get("size", Vector2(15.0, 20.0)) as Vector2) * 0.01)
	_glass.set_shader_parameter("radius", float(part.get("round", 0.6)) * 0.01 if String(part.get("outline", "")) == "rounded"
		else 0.0)
	_glass.set_shader_parameter("glow", 0.0)
	node.material_override = _glass
	return node


## The screen shown as [param st] has it ([method state_at]), its glass glowing as lit as it is; during a turn the layout it
## turns to, [param over], dissolved in over it by [param over_k]. Drawn again only when that changed.
func show(st: State, over: State = null, over_k := 0.0) -> void:
	if _glass != null:
		_glass.set_shader_parameter("glow", glow * st.on)
	if _canvas == null or (st.same(_canvas.state) and (_over.state == null if over == null else over.same(_over.state))
			and is_equal_approx(over_k, _over.modulate.a)):
		return
	_canvas.state = st
	_over.state = over
	_over.visible = over != null
	_over.modulate.a = clampf(over_k, 0.0, 1.0)
	_canvas.queue_redraw()
	_over.queue_redraw()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- the pages -----------------------------------------------------------------------------------------------------------------

## The pages [param d] browsed ([WebScript]'s document): every page laid out again as it is shown.
func begin(d: Dictionary) -> void:
	doc = d
	_pages = {}
	char0 = PackedInt32Array()
	var letters := 0
	for w: Variant in doc.get("words", []):
		char0.append(letters)
		letters += String((w as Dictionary)["text"]).length() + 1


## Page [param p] laid out for orientation [param o] (0 upright, 1 on its side), null for no such page.
func page(p: int, o := 0) -> WebPage:
	if p < 0 or p >= (doc.get("pages", []) as Array).size():
		return null
	var k := "%d|%d" % [p, o]
	if not _pages.has(k):
		var lp := WebPage.new()
		lp.placeholders = placeholders
		var L := logical(o)
		lp.build(doc, p, L.x, view(o) * 2.4, view(o))
		_pages[k] = lp
	return _pages[k]


## The screen in logical pixels, upright (0) or on its side (1).
static func logical(o: int) -> Vector2:
	return SIZE if o == 0 else Vector2(SIZE.y, SIZE.x)


## How tall a page's view is under the browser's furniture, upright or on its side.
static func view(o: int) -> float:
	return logical(o).y - TOP


## Logical pixels to the screen's texture for orientation [param o]: upright as it is, on its side a quarter turn round.
static func content_xf(o: int) -> Transform2D:
	if o == 0:
		return Transform2D.IDENTITY
	return Transform2D(Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, SIZE.y))


## What a tab says of page [param p]: its title; a blank tab's, or one loading.
func tab_title(p: int) -> String:
	if p == -1:
		return "New Tab"
	var lp := page(p)
	return lp.title if lp != null else "Loading…"


## What the address bar says of page [param p]: its host - or, a search's results, what was searched for ("" for none).
func bar_text(p: int) -> String:
	var pages: Array = doc.get("pages", [])
	if p < 0 or p >= pages.size():
		return ""
	var pg: Dictionary = pages[p]
	if bool(pg.get("results", false)) and not String(pg.get("query", "")).is_empty():
		return String(pg["query"])
	return WebScript.host_of(String(pg["url"]))


## The tabs of [param st] by what each says.
func titles(st: State) -> Array:
	var out: Array = []
	for p: Variant in st.tabs:
		out.append(tab_title(int(p)))
	return out


## The words of a page lit as a voice reads them, for [method WebPage.draw]: when each was said ([param times], `{word:
## Vector2(from, to)}`), the word being said ([param cur]) and how far through it ([param frac]) at [param now].
func lit(times: Dictionary, cur: int, frac: float, now: float) -> WebPage.Lit:
	var out := WebPage.Lit.new()
	out.times = times
	out.cur = cur
	out.frac = frac
	out.now = now
	out.char0 = char0
	out.hue0 = float(hash([seed, "hue"]) & 0xFFFF) / 65535.0
	return out


# --- a page's scroll -----------------------------------------------------------------------------------------------------------

## A move of a page's scroll appended to [param moves]: from where it is at [param t] to [param to] over [param dur] seconds -
## a `drag` (eased in and out), a `fling` (fast at once, gliding to rest) or `even` (at one speed). Returns the move.
static func move(moves: Array, t: float, to: float, dur: float, law := "drag") -> Dictionary:
	var m := {"t": t, "from": scroll_at(moves, t), "to": to, "dur": dur, "law": law}
	moves.append(m)
	return m


## The page put at [param to] at [param t] at once.
static func jump(moves: Array, t: float, to: float) -> Dictionary:
	var m := {"t": t, "from": to, "to": to, "dur": 0.0, "law": "drag"}
	moves.append(m)
	return m


## Where [param moves] (in time order) have the page at [param t].
static func scroll_at(moves: Array, t: float) -> float:
	var pos := 0.0
	for m: Variant in moves:
		var d: Dictionary = m
		if float(d["t"]) > t:
			break
		var dur := float(d["dur"])
		var u := 1.0 if dur <= 0.0 else clampf((t - float(d["t"])) / dur, 0.0, 1.0)
		var e := u
		match String(d.get("law", "drag")):
			"drag":
				e = smoothstep(0.0, 1.0, u)
			"fling":
				e = (1.0 - exp(-4.5 * u)) / (1.0 - exp(-4.5))
		pos = lerpf(float(d["from"]), float(d["to"]), e)
	return pos


## How long a flick takes to send a page [param d] px.
static func fling_time(d: float) -> float:
	return clampf(0.45 + 0.22 * sqrt(d / 100.0), 0.55, 1.5)


## A reader's drag is unhurried: a second for a few lines, two for a screenful.
static func drag_time(d: float) -> float:
	return clampf(0.9 + 0.3 * sqrt(d / 100.0), 1.1, 2.2)


## How lit a screen is [param lain] seconds after it is laid down (0-1): left on for [constant LOCK], dimmed to
## [constant DIMMED] for the last [constant DIM] of them, then dark over [constant OFF].
static func locking(lain: float) -> float:
	if lain >= LOCK:
		return DIMMED * (1.0 - clampf((lain - LOCK) / OFF, 0.0, 1.0))
	return lerpf(1.0, DIMMED, smoothstep(0.0, 1.0, (lain - (LOCK - DIM)) / 0.6))


# --- the screen, replayed ------------------------------------------------------------------------------------------------------

## The whole screen at [param t] from [param steps] (in order of their `t0`), laid out for orientation [param o]; [param scroll]
## says how far page `p` is scrolled at a moment, `scroll.call(p, t)`.
func state_at(steps: Array, t: float, o: int, scroll: Callable) -> State:
	var st := State.new()
	st.app = "home" if home else "browser"
	st.open = 0.0 if home else 1.0
	st.tabs = [] if home else [-1]
	st.orient = o
	st.now = snappedf(t, frame) if frame > 0.0 else t
	var taps: Array = []
	for s: Variant in steps:
		var step: Dictionary = s
		if t < float(step["t0"]):
			break
		_step(st, step, t, taps)
	var tabs := st.tabs
	var pg := -3 if st.app != "browser" else (-2 if tabs.is_empty() else int(tabs[clampi(st.tab, 0, tabs.size() - 1)]))
	st.page = pg
	st.scroll = snappedf(float(scroll.call(pg, t)), 0.5) if pg >= 0 else 0.0
	st.url = bar_text(st.going) if st.going >= 0 else bar_text(pg)
	st.can_back = int(st.behind.get(st.tab, 0)) > 0
	for tp: Variant in taps:
		_touch(st, tp, t, o, scroll)
	_clear_keyboard(st)
	return st


## One step's primitives at [param t] into [param st]; its taps kept in [param taps] for the finger.
func _step(st: State, step: Dictionary, t: float, taps: Array) -> void:
	var pace := float(step.get("pace", 1.0))
	if step.has("on"):
		var on: Vector2 = step["on"]
		st.on = maxf(st.on, smoothstep(on.x, on.y, t))
	if step.has("lock"):
		st.on = locking(t - float(step["lock"]))
	for tp: Variant in step.get("taps", []):
		var tap: Dictionary = tp
		var dt := (t - float(tap["t"])) * pace
		# a field already typed into is not tapped again
		if String(tap["at"]) == "bar" and st.editing and st.field == "bar":
			continue
		if dt >= -TOUCH_IN and dt <= TOUCH_OUT:
			taps.append({"tap": tap, "dt": dt})
		if String(tap["at"]) == "link" and dt >= -0.05 and dt < PRESS_HOLD:
			st.press_word = int(tap["word"])
			st.press_page = int(tap["from"])
			st.press_k = 1.0 - clampf(dt / PRESS_HOLD, 0.0, 1.0) * 0.6
	if step.has("opens"):
		var op: Vector2 = step["opens"]
		if t >= op.x:
			st.app = "browser"
			st.open = smoothstep(op.x, op.y, t)
			if st.tabs.is_empty():
				st.tabs.append(-2)
	if step.has("adds") and t >= float(step["adds"]):
		var tabs := st.tabs
		var blank := int(step.get("adds_page", -1)) == -1
		tabs.append(-1 if blank else -2)
		st.tab = tabs.size() - 1
		if blank:
			# a blank tab takes an address: its bar ready, the keyboard up
			st.field = "bar"
			st.typed = ""
			st.editing = true
			st.kb = smoothstep(0.0, 1.0, (t - float(step["adds"])) * pace / KEYBOARD)
	if step.has("field"):
		_typing(st, step, t, pace)
	if step.has("sound"):
		var so: Vector2 = step["sound"]
		st.sound = t >= so.x and t < so.y
	_loading(st, step, t, pace)


## Typing into a field: taken (the keyboard rising, unless it is up for it already), each key as it is struck and shown under the
## finger, Enter before it is entered; entered, the keyboard going down - a page's box keeping its words while its page loads, a
## reply sent.
func _typing(st: State, step: Dictionary, t: float, pace: float) -> void:
	var f := String(step["field"])
	var edit := float(step["edit"])
	var go := float(step.get("go", INF))
	if t < edit:
		return
	var text := String(step.get("text", ""))
	var keys: PackedFloat32Array = step.get("keys", PackedFloat32Array())
	var n := 0
	while n < mini(keys.size(), text.length()) and keys[n] <= t:
		n += 1
	if f == "reply":
		st.posting = true
	if t < go:
		var was := st.editing and st.field == f
		st.field = f
		st.typed = text.substr(0, n)
		st.editing = true
		st.kb = 1.0 if was else smoothstep(0.0, 1.0, (t - edit) * pace / KEYBOARD)
		st.key = ""
		st.key_k = 0.0
		if n > 0 and (t - keys[n - 1]) * pace < KEY_SHOWN:
			st.key = text[n - 1]
			st.key_k = 1.0 - (t - keys[n - 1]) * pace / KEY_SHOWN
		elif f != "reply" and (go - t) * pace < ENTER_SHOWN:
			st.key = "\n"
			st.key_k = 1.0 - clampf((t - go) * pace / ENTER_SHOWN + 1.0, 0.0, 1.0)
		return
	st.editing = false
	st.key = ""
	st.key_k = 0.0
	st.kb = 1.0 - smoothstep(0.0, 1.0, (t - go) * pace / KEYBOARD)
	st.field = "search" if f == "search" else ""
	st.typed = text if f == "search" else ""
	if f == "reply":
		st.sent.append({"text": text, "at": go})


## A page loading and arriving: the load line, a redirect's addresses passed through, the page come up in its tab.
func _loading(st: State, step: Dictionary, t: float, pace: float) -> void:
	var tabs := st.tabs
	var show := float(step.get("show", INF))
	var pg := int(step.get("page", -9))
	if step.has("load"):
		var ld: Vector2 = step["load"]
		if t >= ld.x and t < ld.y:
			st.load_line = inverse_lerp(ld.x, ld.y, t)
		if t >= ld.x and t < show and pg >= 0:
			st.going = pg
			if tabs.is_empty():
				tabs.append(-2)
			if int(tabs[clampi(st.tab, 0, tabs.size() - 1)]) == -1:
				tabs[clampi(st.tab, 0, tabs.size() - 1)] = -2
	var hops: Array = step.get("hops", [])
	if not hops.is_empty() and t >= float(step["hops0"]) and t < show:
		var spans := WebScript.hop_spans(hops)
		var x := (t - float(step["hops0"])) * pace
		var k := 0
		while k < spans.size() - 1 and x >= spans[k]:
			x -= spans[k]
			k += 1
		var h := clampf(x / maxf(0.001, spans[k]), 0.0, 1.0)
		st.hop = String(hops[k])
		st.hop_page = WebScript.hop_shows(String(hops[k])) and h >= 0.3 and h < 0.8
		st.load_line = minf(h * 1.3, 0.92)
	if t < show:
		return
	var tab := int(step.get("tab", st.tab))
	while tabs.size() <= tab:
		tabs.append(-1)
	st.tab = tab
	tabs[tab] = pg
	if step.has("behind"):
		st.behind[tab] = int(step["behind"])
	st.going = -9
	st.hop = ""
	st.hop_page = false
	# a page come up has nothing typed into it yet, nothing sent from it, its sound off
	if st.field != "bar":
		st.field = ""
		st.typed = ""
	st.posting = false
	st.sent = []
	st.sound = false


## The finger down for tap [param tp] (`{tap, dt}`): where it is on the screen - on a page, where that is scrolled to now.
func _touch(st: State, tp: Dictionary, t: float, o: int, scroll: Callable) -> void:
	var tap: Dictionary = tp["tap"]
	var L := logical(o)
	var at := Vector2(-1.0, -1.0)
	match String(tap["at"]):
		"icon":
			at = BrowserChrome.icon_rect(L, 0, true).get_center()
		"back":
			at = BrowserChrome.back_at()
		"plus":
			at = BrowserChrome.plus_rect(L).get_center()
		"bar":
			at = BrowserChrome.bar_rect(L).get_center()
		_:
			var on := int(tap.get("from", st.page))
			var lp := page(on, o)
			if lp == null:
				return
			var r := Rect2()
			match String(tap["at"]):
				"link":
					r = lp.word_rect.get(int(tap["word"]), Rect2())
				"search":
					r = lp.search_rect
				"reply":
					r = lp.reply_rect
				"send":
					r = lp.send_rect() if lp.reply_rect.size != Vector2.ZERO else Rect2()
				"sound":
					r = lp.sound_rect
			if r.size == Vector2.ZERO:
				return
			var down := st.scroll if on == st.page else snappedf(float(scroll.call(on, t)), 0.5)
			at = r.get_center() + Vector2(0.0, TOP - down)
			st.touch_page = on
	st.touched = true
	st.touch = at
	st.touch_dt = float(tp["dt"])


## A live page with a reply being typed into it pushed up by as much as the keyboard covers of its message box, and down again as
## the keyboard goes: the words typed stay in sight. The finger on it goes with it.
func _clear_keyboard(st: State) -> void:
	var lp := page(st.page, st.orient)
	if lp == null or not lp.live or not st.posting:
		return
	var L := logical(st.orient)
	var keys_top := L.y - L.y * BrowserChrome.KEYBOARD * st.kb
	var push := maxf(lp.reply_rect.end.y + TOP - st.scroll + KEYBOARD_CLEAR - keys_top, 0.0)
	if push <= 0.0:
		return
	st.scroll = snappedf(st.scroll + push, 0.5)
	if st.touched and st.touch_page == st.page:
		st.touch -= Vector2(0.0, push)


# --- drawing -------------------------------------------------------------------------------------------------------------------

## The screen as [param st] has it, on [param ci]: dark when off (or null); awake, the home screen under the browser growing out
## of its icon, or the browser - the page up scrolled and lit, a blank tab's favorites, a redirect's page between two - under its
## tabs, back and the address bar; a box or a message box typed into; the status bar, the keyboard, the finger and a notification
## over all.
func draw(ci: CanvasItem, st: State) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, SIZE), Color.BLACK)
	var on := st.on if st != null else 0.0
	if on <= 0.001:
		return
	var o := st.orient
	var L := logical(o)
	var xf := content_xf(o)
	ci.draw_set_transform_matrix(xf)
	var browser := st.app == "browser"
	var k := st.open
	if home and (not browser or k < 1.0):
		BrowserChrome.draw_home(ci, L, seed)
	if browser:
		if k < 1.0:
			# the app grows out of its icon
			var ir := BrowserChrome.icon_rect(L, 0, true)
			var sc := lerpf(ir.size.x / L.x, 1.0, k)
			var at := ir.get_center().lerp(L * 0.5, k)
			ci.draw_set_transform_matrix(xf * Transform2D(0.0, Vector2(sc, sc), 0.0, at - L * 0.5 * sc))
		_draw_browser(ci, st, o)
		ci.draw_set_transform_matrix(xf)
	BrowserChrome.draw_status(ci, L, browser and k > 0.5, st.minutes, st.battery)
	BrowserChrome.draw_keyboard(ci, L, st.kb, st.key, st.key_k)
	if st.touched:
		_draw_touch(ci, st.touch, st.touch_dt)
	if not st.note.is_empty():
		BrowserChrome.draw_note(ci, L, st.note, st.note_u)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if on < 1.0:
		ci.draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0, 0, 0, 1.0 - on))


func _draw_browser(ci: CanvasItem, st: State, o: int) -> void:
	var L := logical(o)
	var pg := st.page
	var now := st.now
	var down := Vector2(0.0, TOP - st.scroll)
	ci.draw_rect(Rect2(Vector2.ZERO, L), Color.WHITE)
	var hop := st.hop
	var lp := page(pg, o)
	var field := st.field
	if not hop.is_empty():
		BrowserChrome.draw_hop(ci, L, hop, st.hop_page, now)
	elif lp != null:
		lp.draw(ci, TOP, st.scroll, TOP, L.y, st.lit, now, textures, st.sent, st.sound)
		if st.press_page == pg:
			_draw_press(ci, lp, st.press_word, st.press_k, down.y)
		if field == "search" and lp.search_rect.size != Vector2.ZERO:
			BrowserChrome.draw_typed(ci, Rect2(lp.search_rect.position + down, lp.search_rect.size), st.typed)
		elif field == "reply" and lp.reply_rect.size != Vector2.ZERO:
			BrowserChrome.draw_typed(ci, Rect2(lp.reply_rect.position + down, lp.reply_rect.size - Vector2(160.0, 0.0)),
				st.typed, 28.0)
	elif pg == -1:
		BrowserChrome.draw_start(ci, L, seed)
	var names := titles(st)
	if not hop.is_empty() and not names.is_empty():
		names[clampi(st.tab, 0, names.size() - 1)] = WebScript.host_of(hop)
	var bar := field == "bar" and st.editing
	BrowserChrome.draw_browser(ci, L, names, st.tab, st.can_back, st.url, bar, st.typed if bar else "", hop, st.load_line, now)


## The tap, made to read on a white page: a dark press that grows as the finger comes down, and on the press a ring of the
## system blue that spreads and fades - as bold as [member touch] says.
func _draw_touch(ci: CanvasItem, at: Vector2, dt: float) -> void:
	var blue := Color(0.16, 0.42, 1.0)
	var s := touch
	if dt < 0.0:
		var k := 1.0 - (-dt) / TOUCH_IN
		ci.draw_circle(at, lerpf(20.0, 38.0, k) * s, Color(0.08, 0.1, 0.16, 0.55 * k))
		return
	var f := clampf(dt / TOUCH_OUT, 0.0, 1.0)
	ci.draw_circle(at, 38.0 * s, Color(0.08, 0.1, 0.16, 0.55 * (1.0 - smoothstep(0.0, 0.5, f))))
	ci.draw_circle(at, lerpf(38.0, 90.0, f) * s, Color(blue, 0.25 * (1.0 - f)))
	ci.draw_arc(at, lerpf(40.0, 150.0, sqrt(f)) * s, 0.0, TAU, 64, Color(blue, 1.0 - f * f), lerpf(11.0, 5.0, f) * s, true)


## The link under a pressing finger shaded: every word of it, in its own color, softly.
func _draw_press(ci: CanvasItem, lp: WebPage, wi: int, k: float, dy: float) -> void:
	var dw: Array = doc.get("words", [])
	if wi < 0 or wi >= dw.size():
		return
	var link := String((dw[wi] as Dictionary)["link"])
	var pg := int((dw[wi] as Dictionary)["page"])
	var i := wi
	while i < dw.size() and String((dw[i] as Dictionary)["link"]) == link and int((dw[i] as Dictionary)["page"]) == pg \
			and lp.word_rect.has(i):
		var r: Rect2 = lp.word_rect[i]
		ci.draw_style_box(BrowserChrome.box(Color(lp.accent, 0.34 * k), 10),
			Rect2(r.position + Vector2(-4.0, dy), r.size + Vector2(8.0, 0.0)))
		i += 1


## The screen's drawing surface: holds the state it shows, its engine draws it.
class _Canvas extends Node2D:
	var screen: ScreenBrowsing
	var state: State = null

	func _init(s: ScreenBrowsing) -> void:
		screen = s

	func _draw() -> void:
		screen.draw(self, state)

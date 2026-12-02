extends RefCounted
class_name BrowserChrome

## BrowserChrome - the furniture any device screen that shows the web wears, in logical pixels, the page drawn under it from
## [constant TOP] down: the status bar (the time, the battery, the wifi) and, over a page, the browser - its tab strip, back and
## forward, the address bar (the host behind a padlock, the words being typed into it, or a redirect's whole address) and the
## load line; a blank tab's page, a box on a page while it is typed into, and the keyboard; the home screen under the apps, a
## notification banner over everything and a redirect's page between two; and the glass the screen is drawn on
## ([constant GLASS_SHADER]). Drawn one way for every screen, by the browsing engine they share ([ScreenBrowsing]: the tablet
## format's, the Dispatch desk's tablet).

## The status bar, the tab strip and the address bar's row (logical pixels); the page begins under them.
const STATUS := 40.0
const TABS := 62.0
const BAR := 86.0
const TOP := STATUS + TABS + BAR

## The keyboard's letters, a row a string; and how much of the screen's height it takes, upright and on its side.
const KEYS := ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
const KEYBOARD := 0.34
const KEYBOARD_WIDE := 0.44

static var _boxes := {}
static var _ring_box: StyleBoxFlat


## A rounded box of [param col], [param radius] px at its corners, made once.
static func box(col: Color, radius: int) -> StyleBoxFlat:
	var k := "%s|%d" % [col.to_html(), radius]
	if not _boxes.has(k):
		var b := StyleBoxFlat.new()
		b.bg_color = col
		b.set_corner_radius_all(radius)
		b.anti_aliasing = true
		_boxes[k] = b
	return _boxes[k]


## [param s] cut with an ellipsis to fit [param w] px at [param fs] in [param f].
static func fit(f: Font, s: String, fs: int, w: float) -> String:
	if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w:
		return s
	while s.length() > 1 and f.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		s = s.substr(0, s.length() - 1)
	return s + "…"


## The back chevron.
static func back_at() -> Vector2:
	return Vector2(44.0, STATUS + TABS + BAR * 0.5)


## The address bar, on a screen [param L] logical pixels across.
static func bar_rect(L: Vector2) -> Rect2:
	return Rect2(150.0, STATUS + TABS + 10.0, L.x - 300.0, BAR - 20.0)


## The new tab's plus.
static func plus_rect(L: Vector2) -> Rect2:
	return Rect2(L.x - 74.0, STATUS + 9.0, 46.0, 46.0)


## The status bar on a screen [param L] across: the time [param minutes] into the day, the battery at [param level] percent
## (its fill draining smoothly, its number a percent at a time) and the wifi; dark ink over a light app ([param light]).
static func draw_status(ci: CanvasItem, L: Vector2, light: bool, minutes: int, level: float) -> void:
	var col := Color(0.1, 0.1, 0.12) if light else Color.WHITE
	var f := WebPage.face(false, 2)
	ci.draw_string(f, Vector2(34.0, 30.0), "%d:%02d" % [(minutes / 60) % 24, minutes % 60],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)
	var pct := int(ceil(level))
	var bx := Rect2(L.x - 74.0, 12.0, 44.0, 20.0)
	ci.draw_rect(bx, Color(col, 0.9), false, 2.0)
	ci.draw_rect(Rect2(bx.end.x + 1.0, 18.0, 3.0, 8.0), col)
	ci.draw_rect(Rect2(bx.position + Vector2(3, 3), Vector2((bx.size.x - 6.0) * level / 100.0, bx.size.y - 6.0)), col)
	ci.draw_string(f, Vector2(L.x - 210.0, 30.0), "%d%%" % pct, HORIZONTAL_ALIGNMENT_RIGHT, 120, 22, col)
	# wifi
	var wc := Vector2(L.x - 290.0, 30.0)
	for k in 3:
		ci.draw_arc(wc, 6.0 + k * 7.0, -PI * 0.75, -PI * 0.25, 10, col, 3.0, true)


## The browser's chrome over the page on a screen [param L] across, as [param st] has it: `{tabs: [titles], tab (the active
## one), can_back, url (what the bar shows), editing (the bar being typed into), typed, hop (a redirect's address passed
## through, "" for none), load (0-1, -1 for none), now (the cursor's blink)}`.
static func draw_browser(ci: CanvasItem, L: Vector2, st: Dictionary) -> void:
	var chrome := Color(0.95, 0.95, 0.96)
	var ink := Color(0.12, 0.12, 0.14)
	ci.draw_rect(Rect2(0.0, 0.0, L.x, TOP), chrome)
	ci.draw_line(Vector2(0.0, TOP), Vector2(L.x, TOP), Color(0, 0, 0, 0.12), 2.0)
	var tabs: Array = st.get("tabs", [])
	var n := maxi(1, tabs.size())
	var tw := minf(330.0, (L.x - 140.0) / n)
	var f := WebPage.face(false, 0)
	for i in tabs.size():
		var r := Rect2(24.0 + i * (tw + 8.0), STATUS + 8.0, tw, TABS - 10.0)
		var active := i == int(st.get("tab", 0))
		ci.draw_style_box(box(Color.WHITE if active else Color(0.88, 0.88, 0.9), 14), r)
		ci.draw_string(f, r.position + Vector2(20.0, 33.0), fit(f, String(tabs[i]), 20, r.size.x - 40.0),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(ink, 0.9 if active else 0.55))
	var pr := plus_rect(L)
	ci.draw_line(pr.get_center() - Vector2(13, 0), pr.get_center() + Vector2(13, 0), ink, 3.0, true)
	ci.draw_line(pr.get_center() - Vector2(0, 13), pr.get_center() + Vector2(0, 13), ink, 3.0, true)
	# back / forward: back is live when there is somewhere to go back to
	var by := STATUS + TABS + BAR * 0.5
	var can_back := bool(st.get("can_back", false))
	for k in 2:
		var x := 44.0 + k * 52.0
		var d := -1.0 if k == 0 else 1.0
		var live := k == 0 and can_back
		ci.draw_polyline(PackedVector2Array([Vector2(x - 8.0 * d, by - 14.0), Vector2(x + 8.0 * d, by),
			Vector2(x - 8.0 * d, by + 14.0)]), Color(ink, 0.8 if live else 0.25), 4.0, true)
	var br := bar_rect(L)
	var editing := bool(st.get("editing", false))
	var hop := String(st.get("hop", ""))
	ci.draw_style_box(box(Color(0.87, 0.87, 0.89) if not editing else Color.WHITE, 18), br)
	if editing:
		ci.draw_rect(br, Color(0.25, 0.5, 1.0, 0.7), false, 3.0)
		var typed := String(st.get("typed", ""))
		var tx := br.position + Vector2(26.0, 44.0)
		ci.draw_string(f, tx, typed, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
		if fmod(float(st.get("now", 0.0)), 1.0) < 0.6:
			var cx := tx.x + f.get_string_size(typed, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 3.0
			ci.draw_line(Vector2(cx, br.position.y + 16.0), Vector2(cx, br.end.y - 16.0), Color(0.25, 0.5, 1.0), 3.0)
	elif not hop.is_empty():
		# the whole address, and no padlock: these are not places anyone chose to go
		var hu := fit(f, hop, 26, br.size.x - 60.0)
		ci.draw_string(f, Vector2(br.position.x, by + 10.0), hu, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 26,
			Color(ink, 0.75))
	else:
		var url := String(st.get("url", ""))
		if not url.is_empty():
			var w := f.get_string_size(url, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
			var x := br.get_center().x - w * 0.5
			# a padlock
			ci.draw_rect(Rect2(x - 34.0, by - 4.0, 18.0, 15.0), Color(ink, 0.6))
			ci.draw_arc(Vector2(x - 25.0, by - 4.0), 6.0, PI, TAU, 12, Color(ink, 0.6), 2.5, true)
			ci.draw_string(f, Vector2(x, by + 10.0), url, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
	var ld := float(st.get("load", -1.0))
	if ld >= 0.0:
		ci.draw_rect(Rect2(0.0, TOP - 4.0, L.x * (1.0 - pow(1.0 - ld, 2.0)), 4.0), Color(0.2, 0.48, 1.0))


## A blank tab's page on a screen [param L] across: a row of favorites, their colors and names made up from [param seed].
static func draw_start(ci: CanvasItem, L: Vector2, seed: int) -> void:
	ci.draw_rect(Rect2(0.0, TOP, L.x, L.y - TOP), Color(0.97, 0.97, 0.98))
	var f := WebPage.face(false, 2)
	ci.draw_string(f, Vector2(70.0, TOP + 90.0), "Favorites", HORIZONTAL_ALIGNMENT_LEFT, -1, 34,
		Color(0.12, 0.12, 0.14))
	var cols := 6 if L.x < L.y else 8
	var s := 110.0
	var gap := (L.x - 140.0 - cols * s) / float(cols - 1)
	for i in cols * 2:
		var r := Rect2(70.0 + (i % cols) * (s + gap), TOP + 140.0 + (i / cols) * (s + 80.0), s, s)
		var hue := float(hash([seed, "fav%d" % i]) & 0xFFFF) / 65535.0
		ci.draw_style_box(box(Color.from_hsv(hue, 0.35, 0.92), 22), r)
		WebPage.squiggle(ci, Vector2(r.position.x + 14.0, r.end.y + 30.0), s - 28.0, 6.0,
			Color(0.5, 0.5, 0.55), hash([seed, "fv", i]))


## A box on a page while it is typed into - [param r] where it is on the screen, [param typed] what it holds so far, set
## [param inset] in from its left (past its magnifying glass): ringed, as a field under a finger is.
static func draw_typed(ci: CanvasItem, r: Rect2, typed: String, inset := 74.0) -> void:
	if _ring_box == null:
		_ring_box = StyleBoxFlat.new()
		_ring_box.draw_center = false
		_ring_box.border_color = Color(0.25, 0.5, 1.0)
		_ring_box.set_border_width_all(3)
		_ring_box.anti_aliasing = true
	_ring_box.set_corner_radius_all(int(r.size.y * 0.5))
	ci.draw_rect(Rect2(r.position + Vector2(inset - 10.0, 6.0), Vector2(r.size.x - inset - 20.0, r.size.y - 12.0)), Color.WHITE)
	ci.draw_style_box(_ring_box, r)
	ci.draw_string(WebPage.face(false, 0), Vector2(r.position.x + inset, r.get_center().y + 11.0), typed,
		HORIZONTAL_ALIGNMENT_LEFT, r.size.x - inset - 26.0, 30, Color(0.12, 0.12, 0.14))


## Key [param col] of [param n] in row [param row] of a keyboard whose top is at [param top] on a screen [param L] across.
static func key_rect(L: Vector2, top: float, row: int, col: int, n: int) -> Rect2:
	var kw := L.x / 10.8
	var kh := (L.y - top - 30.0) / 4.0
	var x0 := (L.x - n * kw) * 0.5
	return Rect2(x0 + col * kw + 5.0, top + 14.0 + row * kh + 5.0, kw - 10.0, kh - 10.0)


## The keyboard risen [param up] (0-1) from the foot of a screen [param L] across: its letters, the space bar, the period
## and "go"; the key [param key] under the finger darkened, a letter's with its pop-up, while [param press] is above 0.
static func draw_keyboard(ci: CanvasItem, L: Vector2, up: float, key: String, press: float) -> void:
	if up <= 0.0:
		return
	var h := L.y * (KEYBOARD if L.x < L.y else KEYBOARD_WIDE)
	var top := L.y - h * up
	ci.draw_rect(Rect2(0.0, top, L.x, h), Color(0.8, 0.81, 0.84))
	var f := WebPage.face(false, 0)
	var down_key := key.to_lower()
	var ink := Color(0.1, 0.1, 0.12)
	for row in 3:
		var keys: String = KEYS[row]
		for col in keys.length():
			var r := key_rect(L, top, row, col, keys.length())
			var down := down_key == keys[col] and press > 0.0
			ci.draw_style_box(box(Color(0.62, 0.64, 0.68) if down else Color.WHITE, 10), r)
			ci.draw_string(f, r.position + Vector2(0.0, r.size.y * 0.66), keys[col], HORIZONTAL_ALIGNMENT_CENTER,
				r.size.x, 30, ink)
			if down:
				# the pop-up a key shows under the finger
				var pop := Rect2(r.position - Vector2(10.0, r.size.y * 1.3), r.size + Vector2(20.0, r.size.y * 0.3))
				ci.draw_style_box(box(Color.WHITE, 14), pop)
				ci.draw_string(f, pop.position + Vector2(0.0, pop.size.y * 0.7), keys[col],
					HORIZONTAL_ALIGNMENT_CENTER, pop.size.x, 44, ink)
	var space := key_rect(L, top, 3, 2, 10)
	space.size.x = space.size.x * 5.0 + 40.0
	ci.draw_style_box(box(Color(0.62, 0.64, 0.68) if down_key == " " and press > 0.0 else Color.WHITE, 10), space)
	var go := key_rect(L, top, 3, 8, 10)
	go.size.x = go.size.x * 2.0 + 10.0
	ci.draw_style_box(box(Color(0.15, 0.4, 0.95) if down_key == "\n" and press > 0.0 else Color(0.25, 0.5, 1.0), 10), go)
	ci.draw_string(f, go.position + Vector2(0.0, go.size.y * 0.66), "go", HORIZONTAL_ALIGNMENT_CENTER,
		go.size.x, 28, Color.WHITE)
	var dot := key_rect(L, top, 3, 7, 10)
	ci.draw_style_box(box(Color(0.62, 0.64, 0.68) if down_key == "." and press > 0.0 else Color.WHITE, 10), dot)
	ci.draw_string(f, dot.position + Vector2(0.0, dot.size.y * 0.66), ".", HORIZONTAL_ALIGNMENT_CENTER,
		dot.size.x, 30, ink)
	for c in 2:
		ci.draw_style_box(box(Color(0.68, 0.7, 0.74), 10), key_rect(L, top, 3, c, 10))


## Home screen icon [param i] on a screen [param L] across (in the dock when [param dock]): four columns upright, six on its
## side.
static func icon_rect(L: Vector2, i: int, dock: bool) -> Rect2:
	var s := 128.0
	if dock:
		var n := 4
		var gap := 52.0
		var w := n * s + (n - 1) * gap
		return Rect2((L.x - w) * 0.5 + i * (s + gap), L.y - 64.0 - s, s, s)
	var cols := 4 if L.x < L.y else 6
	var gx := (L.x - cols * s) / float(cols + 1)
	var row := i / cols
	var col := i % cols
	return Rect2(gx + col * (s + gx), 130.0 + row * (s + 90.0), s, s)


## A home screen on a screen [param L] across, its wallpaper, its apps and their names made up from [param seed]: sixteen
## apps on its page and four in the dock, the browser the dock's first.
static func draw_home(ci: CanvasItem, L: Vector2, seed: int) -> void:
	var h0 := _h01(seed, "wall")
	var c0 := Color.from_hsv(h0, 0.55, 0.42)
	var c1 := Color.from_hsv(fposmod(h0 + 0.18, 1.0), 0.6, 0.18)
	var bands := 24
	for i in bands:
		var y0 := L.y * float(i) / bands
		ci.draw_rect(Rect2(0.0, y0, L.x, L.y / bands + 1.0), c0.lerp(c1, float(i) / (bands - 1)))
	for b in 3:
		var bc := Vector2(_h01(seed, "bx%d" % b) * L.x, _h01(seed, "by%d" % b) * L.y)
		var br := L.x * lerpf(0.25, 0.5, _h01(seed, "br%d" % b))
		var col := Color.from_hsv(fposmod(h0 + 0.5 * _h01(seed, "bh%d" % b), 1.0), 0.5, 0.8)
		for k in 8:
			ci.draw_circle(bc, br * (1.0 - float(k) / 8.0), Color(col, 0.025))
	var f := WebPage.face(false, 0)
	for i in 16:
		_draw_icon(ci, icon_rect(L, i, false), 7 + i, app_name(seed, i), f, seed)
	var d0 := icon_rect(L, 0, true)
	var d3 := icon_rect(L, 3, true)
	var dock := Rect2(d0.position - Vector2(26, 26), Vector2(d3.end.x - d0.position.x + 52, d0.size.y + 52))
	ci.draw_style_box(box(Color(1, 1, 1, 0.22), 46), dock)
	for i in 4:
		_draw_icon(ci, icon_rect(L, i, true), i, "", f, seed)


## A made-up name for app [param i] of a screen of number [param seed]: two or three syllables. Not words, on purpose.
static func app_name(seed: int, i: int) -> String:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, "app", i])
	return made_up(r)


## A made-up name from [param r]: two or three syllables, each a consonant and a vowel, capitalized - an
## app's on a home screen, a dog's on its tag ([method DeskLook.tag_name]).
static func made_up(r: RandomNumberGenerator) -> String:
	var cons := "bcdfghklmnprstvz"
	var vow := "aeiou"
	var s := ""
	for k in r.randi_range(2, 3):
		s += cons[r.randi() % cons.length()] + vow[r.randi() % vow.length()]
	return s.capitalize()


static func _draw_icon(ci: CanvasItem, r: Rect2, i: int, label: String, f: Font, seed: int) -> void:
	var browser := i == 0
	var hue := 0.58 if browser else _h01(seed, "ih%d" % i)
	var col := Color.from_hsv(hue, 0.65, 0.85)
	ci.draw_style_box(box(col, 30), r)
	ci.draw_style_box(box(Color(1, 1, 1, 0.14), 30), Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)))
	var c := r.get_center()
	var s := r.size.x * 0.28
	var w := Color(1, 1, 1, 0.92)
	if browser:
		# a compass
		ci.draw_arc(c, s * 1.15, 0.0, TAU, 40, w, 5.0, true)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.7, -s * 0.7), c + Vector2(-s * 0.18, -s * 0.18),
			c + Vector2(s * 0.18, s * 0.18)]), Color(1.0, 0.3, 0.25))
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, s * 0.7), c + Vector2(s * 0.18, s * 0.18),
			c + Vector2(-s * 0.18, -s * 0.18)]), w)
	else:
		match hash([seed, "glyph", i]) % 6:
			0: ci.draw_circle(c, s, w)
			1: ci.draw_arc(c, s, 0.0, TAU, 32, w, 8.0, true)
			2: ci.draw_rect(Rect2(c - Vector2(s, s) * 0.8, Vector2(s, s) * 1.6), w)
			3: ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, s * 0.8), c
				+ Vector2(-s, s * 0.8)]), w)
			4:
				for k in 3:
					ci.draw_rect(Rect2(c.x - s + k * s * 0.75, c.y - s * (0.3 + 0.35 * k), s * 0.5, s * (0.3 + 0.35 * k) * 2.0),
						w)
			5:
				for k in 3:
					ci.draw_circle(c + Vector2((k - 1) * s * 0.8, 0.0), s * 0.28, w)
	if not label.is_empty():
		ci.draw_string(f, Vector2(r.position.x - 20.0, r.end.y + 34.0), label, HORIZONTAL_ALIGNMENT_CENTER,
			r.size.x + 40.0, 22, Color(1, 1, 1, 0.92))


## A notification banner on a screen [param L] across, [param u] seconds after it came ([param n] `{sender, title, body}`),
## over everything: it slides down from above the screen, holds, and slides back up
## - the app's icon, its name and "now", the sender, the subject, a line of the message.
static func draw_note(ci: CanvasItem, L: Vector2, n: Dictionary, u: float) -> void:
	var sl := WebScript.NOTE_SLIDE
	var k := minf(smoothstep(0.0, sl, u), 1.0 - smoothstep(WebScript.NOTE_HOLD + sl,
		WebScript.NOTE_HOLD + sl * 2.0, u))
	var w := minf(880.0, L.x - 120.0)
	var h := 172.0
	var r := Rect2((L.x - w) * 0.5, lerpf(-h - 30.0, 16.0, k), w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.97, 0.97, 0.98, 0.97)
	sb.set_corner_radius_all(30)
	sb.shadow_color = Color(0, 0, 0, 0.22)
	sb.shadow_size = 22
	sb.shadow_offset = Vector2(0, 6)
	sb.anti_aliasing = true
	ci.draw_style_box(sb, r)
	# the mail app's icon: a blue tile and an envelope
	var ic := Rect2(r.position + Vector2(26.0, 26.0), Vector2(70.0, 70.0))
	ci.draw_style_box(box(Color(0.16, 0.48, 1.0), 16), ic)
	var env := ic.grow(-16.0)
	env.position.y += 6.0
	env.size.y -= 12.0
	ci.draw_rect(env, Color.WHITE, false, 3.0)
	ci.draw_polyline(PackedVector2Array([env.position, Vector2(env.get_center().x, env.get_center().y + 2.0),
		Vector2(env.end.x, env.position.y)]), Color.WHITE, 3.0, true)
	var f := WebPage.face(false, 0)
	var fb := WebPage.face(false, 2)
	var gray := Color(0.42, 0.43, 0.47)
	var ink := Color(0.08, 0.08, 0.1)
	var x := ic.end.x + 22.0
	var tw := r.end.x - 30.0 - x
	ci.draw_string(f, Vector2(x, r.position.y + 42.0), "MAIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, gray)
	ci.draw_string(f, Vector2(x, r.position.y + 42.0), "now", HORIZONTAL_ALIGNMENT_RIGHT, tw, 19, gray)
	ci.draw_string(fb, Vector2(x, r.position.y + 78.0), fit(fb, String(n["sender"]), 26, tw),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
	ci.draw_string(fb, Vector2(x, r.position.y + 112.0), fit(fb, String(n["title"]), 24, tw),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ink)
	ci.draw_string(f, Vector2(x, r.position.y + 144.0), fit(f, String(n["body"]), 22, tw),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 22, gray)


## A page passed through on a redirect, on a screen [param L] across at [param now] seconds: white, and when it [param shows]
## anything, a spinner and where it is being sent.
static func draw_hop(ci: CanvasItem, L: Vector2, url: String, shows: bool, now: float) -> void:
	ci.draw_rect(Rect2(0.0, TOP, L.x, L.y - TOP), Color.WHITE)
	if not shows:
		return
	var c := Vector2(L.x * 0.5, TOP + (L.y - TOP) * 0.4)
	var a0 := fmod(now * 5.0, TAU)
	ci.draw_arc(c, 34.0, a0, a0 + TAU * 0.72, 40, Color(0.55, 0.57, 0.62), 6.0, true)
	var f := WebPage.face(false, 0)
	ci.draw_string(f, Vector2(0.0, c.y + 96.0), "Redirecting…", HORIZONTAL_ALIGNMENT_CENTER, L.x, 30,
		Color(0.3, 0.31, 0.35))
	ci.draw_string(f, Vector2(0.0, c.y + 140.0), fit(f, url, 22, L.x - 160.0), HORIZONTAL_ALIGNMENT_CENTER,
		L.x, 22, Color(0.55, 0.56, 0.6))


## A 0..1 fixed by [param seed] and [param salt].
static func _h01(seed: int, salt: Variant) -> float:
	return float(hash([seed, salt]) & 0xFFFF) / 65535.0


## A device's glass: its screen's picture drawn on a prop's face (its `size` and the `radius` of its corners, meters), shining
## by itself as lit as `glow` says, a matte glass over it ([method ScreenBrowsing.glass_on]).
const GLASS_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D screen_tex : source_color, filter_linear, repeat_disable;
uniform vec2 size = vec2(0.75, 1.0);
uniform float radius = 0.03;
uniform float glow = 1.15;
vec4 tap(vec2 uv) {
	vec2 dx = dFdx(uv) * 0.38;
	vec2 dy = dFdy(uv) * 0.38;
	vec4 c = texture(screen_tex, uv) * 2.0;
	c += texture(screen_tex, uv + dx + dy);
	c += texture(screen_tex, uv + dx - dy);
	c += texture(screen_tex, uv - dx + dy);
	c += texture(screen_tex, uv - dx - dy);
	return c / 6.0;
}
void fragment() {
	vec2 p = (UV - 0.5) * size;
	vec2 q = abs(p) - (size * 0.5 - radius);
	if (length(max(q, 0.0)) - radius > 0.0) discard;
	ALBEDO = vec3(0.012);
	EMISSION = tap(UV).rgb * glow;
	// glass, but a matte one: a sharp reflection of the lamp washed whole lines out
	ROUGHNESS = 0.45;
	SPECULAR = 0.12;
}
"""


static var _glass: Shader = null

## The glass ([constant GLASS_SHADER]) as a shader, made once.
static func glass() -> Shader:
	if _glass == null:
		_glass = Shader.new()
		_glass.code = GLASS_SHADER
	return _glass

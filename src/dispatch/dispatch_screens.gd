extends Node
class_name DispatchScreens

## DispatchScreens - what the desk's own little screens show, drawn in 2D (next/dispatch.md): a phone's two screens and the
## tablet's; and, drawn once, the chart of the council's hours, the receiver's dial at 20.1, the radar's gain scale and a phone's
## keypad. The devices draw their own glass ([TerminalPart], [RadarPart], [ReceiverPart], [ClockPart], [PrinterPart]). Words
## printed on a thing (a phone's tape, GOOD and BAD, the handbook's spine) are its make's own ([constant Props.SHAPES] `face`'s
## `text`).
##
## Each is a viewport of its own, drawn only as what it shows changes ([method DeskFormat]'s rule). The format hands each a state
## ([method show_phone], [method show_tablet]) and the set's glass shows its texture through `shaders/dispatch_screen.gdshader`.

const PHONE_SIZE := Vector2i(300, 368)
## A phone's keypad, drawn once for every phone: its size (px).
const KEYPAD_SIZE := Vector2i(262, 400)
const GAIN_SIZE := Vector2i(256, 256)
## The chart ([method _draw_chart]): its sheet, laid out in [constant CHART_SHEET] units and drawn [constant CHART_SCALE]
## times over so it reads close up; its plot's corner and side; and the three sources, each a box of Io's phase against
## the planet's central meridian (degrees, `cml` and `phase` from and to; Radio JOVE's), and its share of the pen's dots.
const CHART_SHEET := Vector2(840, 600)
const CHART_SCALE := 2.0
const CHART_PLOT := Vector2(78, 104)
const CHART_SIDE := 400.0
const CHART_SOURCES := {
	"Io-A": {"cml": Vector2(200, 270), "phase": Vector2(205, 260), "dots": 0.34},
	"Io-B": {"cml": Vector2(105, 185), "phase": Vector2(80, 110), "dots": 0.46},
	"Io-C": {"cml": Vector2(280, 360), "phase": Vector2(225, 250), "dots": 0.2},
}
## The pen's dots on it, one a night it was heard, and how many of them land in a box; how many nights before tonight it
## was printed.
const CHART_DOTS := 2400
const CHART_IN_BOXES := 0.7
const CHART_PRINTED := 2617
## The printer's type and the pen's hand on the chart.
const PRINT_FACE := "res://fonts/cards/CourierPrime-Regular.ttf"
const PEN_FACE := "res://fonts/hands/Caveat-Variable.ttf"
## Tonight's date, as the chart writes it ([method Macros.tonight]).
const Macros := preload("res://src/data/macros.gd")
## How many phone screens can be lit at once (the one in hand, the ones on the desk, one ringing or texting).
const PHONE_FACES := 5
## The screens' type.
const MONO := "res://fonts/cards/CourierPrime-Bold.ttf"
## The terminal's own phosphor and its dark ([TerminalPart] drawn in them): what is drawn is what the glass shows (its tint
## white), so a color picked is seen at its own hue.
const PHOSPHOR := Color(0.4315, 1.0, 0.5059)
const SCREEN_DARK := Color(0.0056, 0.016, 0.0074)

var keypad: SubViewport
var chart: SubViewport
## Tonight's date, {year, month, day}: the night the chart is printed round ([method set_night]); the clock's until handed.
var night := {}
var dial: SubViewport
var gain: SubViewport
var tablet: SubViewport
var faces: Array = []             # the phone screens' viewports
var _tablet: Face
var _faces: Array = []
var _mono: Font
# the chart's type and the pen's hand: held, as a font let go after a draw takes its glyphs with it
var _print: Font
var _pen: Font


func _init() -> void:
	name = "DispatchScreens"
	_mono = load(MONO)
	_print = load(PRINT_FACE)
	_pen = load(PEN_FACE)


## Build them, once: [param _labels] (the phones' names) are their makes' own to show now.
func build(_labels: PackedStringArray) -> void:
	if keypad == null:
		for k in PHONE_FACES:
			var vp := _vp(PHONE_SIZE, true)
			var f := Face.new(self, "phone")
			vp.add_child(f)
			faces.append(vp)
			_faces.append(f)
		chart = _vp(Vector2i(CHART_SHEET * CHART_SCALE), false)
		chart.add_child(Face.new(self, "chart"))
		dial = _vp(Vector2i(512, 256), false)
		dial.add_child(Face.new(self, "dial"))
		gain = _vp(GAIN_SIZE, false)
		gain.transparent_bg = true
		gain.add_child(Face.new(self, "gain"))
		keypad = _vp(KEYPAD_SIZE, false)
		keypad.add_child(Face.new(self, "keypad"))
		tablet = _vp(TabletPart.SIZE, true)
		_tablet = Face.new(self, "tablet")
		tablet.add_child(_tablet)


## What the desk's build is handed of these ([method DispatchSet.build]): the chart, the dial, the keypad and the gain scale, by
## name - taken on the main thread, so the build may run on a worker.
func textures() -> Dictionary:
	return {"chart": chart.get_texture(), "dial": dial.get_texture(), "keypad": keypad.get_texture(), "gain": gain.get_texture()}


func _vp(size: Vector2i, live: bool) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.set_meta("live", live)
	add_child(vp)
	return vp


# --- what the format hands them ---------------------------------------------------------------------------------------

## Tonight's date, `YYYY-MM-DD` (the clock's for anything else): the chart printed again round it where it changed.
func set_night(written: String) -> void:
	var d := Macros.date_of(written)
	if d.is_empty():
		d = Macros.tonight()
	if d == night:
		return
	night = d
	if chart != null:
		(chart.get_child(0) as CanvasItem).queue_redraw()
		chart.render_target_update_mode = SubViewport.UPDATE_ONCE

## [param own], a color made to go with [param from], made to go with [param to] instead: [param to]'s hue, its saturation and
## brightness scaled by how far [param to]'s are from [param from]'s (a pale tint stays paler than the color, a gray one goes
## gray). [param own] itself where the two are the same color to 8 bits.
static func tinted(own: Color, from: Color, to: Color) -> Color:
	if from.to_html(false) == to.to_html(false):
		return own
	var s := clampf(own.s * to.s / maxf(from.s, 0.001), 0.0, 1.0)
	var v := clampf(own.v * to.v / maxf(from.v, 0.001), 0.0, 1.0)
	return Color.from_hsv(to.h if to.s > 0.001 else own.h, s, v, own.a)


func show_tablet(st: Dictionary) -> void:
	_show(tablet, _tablet, st)


## A call's time as a phone shows it: minutes and seconds padded to two digits, and once it has run an hour, the
## [Clock]'s h:mm:ss.
static func call_time(secs: int) -> String:
	if secs >= 3600:
		return Clock.text(float(secs))
	return "%02d:%02d" % [secs / 60, secs % 60]


## Phone screen [param k]: `{mode: call | hold | calling | text | ring | idle, label, words, secs}`.
func show_phone(k: int, st: Dictionary) -> void:
	_show(faces[k], _faces[k], st)


func _show(vp: SubViewport, f: Face, st: Dictionary) -> void:
	if st == f.state:
		return
	f.state = st
	f.queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- the faces --------------------------------------------------------------------------------------------------------

## One face, drawn by its kind.
class Face extends Node2D:
	var screens: DispatchScreens
	var kind := ""
	var state := {}

	func _init(s: DispatchScreens, k: String) -> void:
		screens = s
		kind = k

	func _draw() -> void:
		match kind:
			"phone": screens._draw_phone(self, state)
			"chart": screens._draw_chart(self)
			"dial": screens._draw_dial(self)
			"gain": screens._draw_gain(self)
			"keypad": screens._draw_keypad(self)
			"tablet": screens._draw_tablet(self, state)


## A phone's screen: amber-lit monochrome - the one in hand, or one laid open on the desk mid-call (`hold`), its caller's
## name and the call's clock, one dialing CALLING; the little one outside a text's sender and words, or a ring's caller.
func _draw_phone(c: CanvasItem, st: Dictionary) -> void:
	var size := Vector2(PHONE_SIZE)
	var mode := String(st.get("mode", "idle"))
	var lit := Color(0.62, 0.78, 0.5) if mode != "idle" else Color(0.08, 0.1, 0.07)
	c.draw_rect(Rect2(Vector2.ZERO, size), lit)
	if mode == "idle":
		return
	var k := size.x / 200.0
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var w := size.x / k
	var ink := Color(0.04, 0.06, 0.03)
	var label := String(st.get("label", ""))
	var secs := int(float(st.get("secs", 0.0)))
	var clock := call_time(secs)
	for b in 4:
		c.draw_rect(Rect2(10 + b * 9, 30 - b * 5, 6, 6 + b * 5), ink)
	c.draw_rect(Rect2(w - 44, 14, 32, 16), ink, false, 2.0)
	c.draw_rect(Rect2(w - 40, 18, 20, 8), ink)
	match mode:
		"call", "hold", "calling":
			c.draw_string(_mono, Vector2(0, 98), label, HORIZONTAL_ALIGNMENT_CENTER, w, 30, ink)
			var under := "CALLING" if mode == "calling" else clock
			c.draw_string(_mono, Vector2(0, 150), under, HORIZONTAL_ALIGNMENT_CENTER, w, 26, ink)
		"dial":
			var digits := String(st.get("digits", ""))
			c.draw_string(_mono, Vector2(0, 118), digits, HORIZONTAL_ALIGNMENT_CENTER, w, 64, ink)
			if not digits.is_empty():
				c.draw_string(_mono, Vector2(0, 168), "SPEED DIAL", HORIZONTAL_ALIGNMENT_CENTER, w, 18, ink)
				c.draw_string(_mono, Vector2(0, 196), label, HORIZONTAL_ALIGNMENT_CENTER, w, 24, ink)
		"read":
			_draw_thread(c, st, w, ink)
		"text":
			c.draw_string(_mono, Vector2(10, 70), label, HORIZONTAL_ALIGNMENT_LEFT, w - 20, 26, ink)
			c.draw_multiline_string(_mono, Vector2(10, 108), String(st.get("words", "")), HORIZONTAL_ALIGNMENT_LEFT, w - 20, 24,
				4, ink)
		"ring":
			c.draw_string(_mono, Vector2(0, 100), label, HORIZONTAL_ALIGNMENT_CENTER, w, 30, ink)
			c.draw_string(_mono, Vector2(0, 150), "CALLING", HORIZONTAL_ALIGNMENT_CENTER, w, 24, ink)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A text thread on a phone held up: who it is with across the top, then each message in turn - theirs at the left, the
## answers at the right as they are typed, a cursor while one is, SENT under it once it goes - the newest at the bottom.
func _draw_thread(c: CanvasItem, st: Dictionary, w: float, ink: Color) -> void:
	var h := float(PHONE_SIZE.y) / (float(PHONE_SIZE.x) / 200.0)
	c.draw_string(_mono, Vector2(10, 64), String(st.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, w - 20, 24, ink)
	c.draw_line(Vector2(8, 74), Vector2(w - 8, 74), ink, 2.0)
	var thread: Array = st.get("thread", [])
	var size := 19
	var lines: Array = []                   # [text, at the right, a mark under it]
	for m in thread:
		var e: Array = m
		var out := String(e[0]) == "out"
		var words := String(e[1])
		var wrapped := _wrap(words + ("_" if out and not bool(e[2]) else ""), w - 50, size)
		for li in wrapped.size():
			lines.append([wrapped[li], out, ""])
		if out and bool(e[2]):
			lines.append(["SENT", true, "sent"])
		lines.append(["", false, ""])
	var line_h := float(size) + 5.0
	var room := int((h - 92.0) / line_h)
	if lines.size() > room:
		lines = lines.slice(lines.size() - room)
	var y := 96.0
	for l in lines:
		var ln: Array = l
		var text := String(ln[0])
		if not text.is_empty():
			var px := 14 if String(ln[2]) == "sent" else size
			if bool(ln[1]):
				c.draw_string(_mono, Vector2(40, y), text, HORIZONTAL_ALIGNMENT_RIGHT, w - 50, px, ink)
			else:
				c.draw_string(_mono, Vector2(10, y), text, HORIZONTAL_ALIGNMENT_LEFT, w - 50, px, ink)
		y += line_h


## [param text] in lines no wider than [param width] at [param px].
func _wrap(text: String, width: float, px: int) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
		var tried := word if line.is_empty() else line + " " + word
		if _mono.get_string_size(tried, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width and not line.is_empty():
			out.append(line)
			line = word
		else:
			line = tried
	if not line.is_empty():
		out.append(line)
	return out


## A phone's keypad: across the top Send (green, a handset) and End (red, a handset hung up) either side of a round
## navigation key; under them the twelve keys, 1 to 9, *, 0 and #, each its digit and the letters under it.
func _draw_keypad(c: CanvasItem) -> void:
	var size := Vector2(KEYPAD_SIZE)
	c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.055))
	var key := Color(0.62, 0.63, 0.65)
	var ink := Color(0.08, 0.08, 0.09)
	var top := size.y * 0.24
	var side := Vector2(size.x * 0.27, top * 0.62)
	for pair in [[Vector2(size.x * 0.03, top * 0.2), Color(0.16, 0.62, 0.28), false],
		[Vector2(size.x * 0.70, top * 0.2), Color(0.78, 0.18, 0.15), true]]:
		var at: Vector2 = pair[0]
		c.draw_rect(Rect2(at, side), key)
		_draw_handset(c, at + side * 0.5, side.y * 0.34, pair[1], bool(pair[2]))
	var mid := Vector2(size.x * 0.5, top * 0.5)
	c.draw_circle(mid, top * 0.42, key)
	c.draw_circle(mid, top * 0.17, key.darkened(0.25))
	for a in 4:
		var d := Vector2.UP.rotated(float(a) * PI * 0.5)
		var tip := mid + d * top * 0.34
		c.draw_colored_polygon(PackedVector2Array([tip, tip - d * 8.0 + d.orthogonal() * 6.0, tip - d * 8.0 - d.orthogonal()
			* 6.0]), ink)
	var keys := [["1", ""], ["2", "ABC"], ["3", "DEF"], ["4", "GHI"], ["5", "JKL"], ["6", "MNO"], ["7", "PQRS"], ["8", "TUV"],
		["9", "WXYZ"], ["*", ""], ["0", "+"], ["#", ""]]
	var cell := Vector2(size.x / 3.0, (size.y - top) / 4.0)
	for i in keys.size():
		var at := Vector2(float(i % 3) * cell.x, top + float(i / 3) * cell.y)
		var r := Rect2(at + Vector2(5, 4), cell - Vector2(10, 8))
		c.draw_rect(r, key)
		var kv: Array = keys[i]
		c.draw_string(_mono, Vector2(r.position.x, r.position.y + r.size.y * 0.58), String(kv[0]), HORIZONTAL_ALIGNMENT_CENTER,
			r.size.x, 40, ink)
		if not String(kv[1]).is_empty():
			c.draw_string(_mono, Vector2(r.position.x, r.position.y + r.size.y * 0.9), String(kv[1]), HORIZONTAL_ALIGNMENT_CENTER,
				r.size.x, 15, ink)


## A handset's mark at [param at], [param r] across: lifted (Send) or laid down (End).
func _draw_handset(c: CanvasItem, at: Vector2, r: float, col: Color, down: bool) -> void:
	var tilt := 0.0 if down else -0.6
	var pts := PackedVector2Array()
	for a in 13:
		var u := PI * float(a) / 12.0
		pts.append(at + Vector2(cos(u) * r, -sin(u) * r * 0.55).rotated(tilt))
	for a in range(12, -1, -1):
		var u := PI * float(a) / 12.0
		pts.append(at + Vector2(cos(u) * r * 0.62, -sin(u) * r * 0.25).rotated(tilt))
	c.draw_colored_polygon(pts, col)
	for e in [-1.0, 1.0]:
		c.draw_circle(at + Vector2(e * r * 0.82, r * 0.08).rotated(tilt), r * 0.24, col)



## The chart: the hobbyist's page printed out, a plot with no dates on it - Io's phase up its side against the planet's
## central meridian along its foot, the three sources each a hatched box, his rates and table beside it, and the browser's
## footer with the night it was printed, years before tonight ([member night]). Over it the pen's dots, one a night it was
## heard, the old ones faded, most in a box and the rest where they fell; tonight's dot in Io-B (the receiver opens on its
## crackle), circled.
func _draw_chart(c: CanvasItem) -> void:
	var pr := _print
	var at := func(rot: float, p: Vector2) -> void:
		c.draw_set_transform_matrix(Transform2D(rot, Vector2(CHART_SCALE, CHART_SCALE), 0.0, p * CHART_SCALE))
	at.call(0.0, Vector2.ZERO)
	c.draw_rect(Rect2(Vector2.ZERO, CHART_SHEET), Color(0.93, 0.91, 0.85))
	var ink := Color(0.1, 0.1, 0.12)
	var faint := Color(0.1, 0.1, 0.12, 0.22)
	var footer := Color(0.1, 0.1, 0.12, 0.6)
	var tonight: Dictionary = night if not night.is_empty() else Macros.tonight()
	# where it was folded once to fit a pocket, and a ring from a cup set down on it
	c.draw_line(Vector2(0, 300), Vector2(CHART_SHEET.x, 303), Color(1, 1, 1, 0.35), 3.0)
	c.draw_line(Vector2(0, 302), Vector2(CHART_SHEET.x, 305), Color(0.4, 0.36, 0.3, 0.12), 1.0)
	c.draw_arc(Vector2(790, 560), 46.0, PI * 0.9, PI * 1.75, 40, Color(0.55, 0.4, 0.22, 0.16), 4.0, true)
	c.draw_string(_mono, Vector2(36, 44), "JUPITER DECAMETRIC SOURCES", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
	c.draw_string(pr, Vector2(36, 70), "WHEN TO LISTEN AT 20.1 MHz - GOOD FOR ANY YEAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	# the plot: a degree's place, its grid every 30 and numbers every 90
	var o := CHART_PLOT + Vector2(0, CHART_SIDE)
	var pt := func(cml: float, phase: float) -> Vector2: return o + Vector2(cml, -phase) * (CHART_SIDE / 360.0)
	for d in range(0, 361, 30):
		var f := float(d)
		var w := 1.6 if d % 90 == 0 else 0.8
		var line := faint if d % 360 != 0 else ink
		c.draw_line(pt.call(f, 0.0), pt.call(f, 360.0), line, w)
		c.draw_line(pt.call(0.0, f), pt.call(360.0, f), line, w)
		if d % 90 == 0:
			var lab := str(d)
			var lw := pr.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			c.draw_string(pr, Vector2(pt.call(f, 0.0)) + Vector2(-lw * 0.5, 18), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
			c.draw_string(pr, Vector2(pt.call(0.0, f)) + Vector2(-lw - 6, 5), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
	c.draw_string(pr, o + Vector2(CHART_SIDE * 0.5 - 118, 40), "CENTRAL MERIDIAN (SYS III)", HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
		ink)
	at.call(-PI * 0.5, CHART_PLOT + Vector2(-44, CHART_SIDE * 0.5 + 40))
	c.draw_string(pr, Vector2.ZERO, "PHASE OF Io", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	at.call(0.0, Vector2.ZERO)
	for k in CHART_SOURCES:
		var src: Dictionary = CHART_SOURCES[k]
		var cml: Vector2 = src["cml"]
		var phase: Vector2 = src["phase"]
		var box := Rect2(pt.call(cml.x, phase.y), Vector2(cml.y - cml.x, phase.y - phase.x) * (CHART_SIDE / 360.0))
		var u := 0.0
		while u < box.size.x + box.size.y:
			var p0 := box.position + Vector2(minf(u, box.size.x), maxf(u - box.size.x, 0.0))
			var p1 := box.position + Vector2(maxf(u - box.size.y, 0.0), minf(u, box.size.y))
			c.draw_line(p0, p1, Color(0.1, 0.1, 0.12, 0.3), 1.0)
			u += 7.0
		c.draw_rect(box, ink, false, 1.6)
		c.draw_string(_mono, box.position + Vector2(3, -5), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	# beside it: how to read it, his rates, his table
	var lines := [
		"HOW TO USE",
		"Look up Io's phase and the CML",
		"for your hour. Where the two",
		"meet in a box, listen.",
		"",
		"CML  one turn   9h 55m 30s",
		"Io   one turn  42h 28m",
		"",
		"SOURCE  CML      Io PHASE",
		"Io-A   200-270  205-260",
		"Io-B   105-185   80-110",
		"Io-C   280-360  225-250",
		"",
		"Io-B  short bursts, popcorn",
		"Io-A  long bursts, like surf",
	]
	for i in lines.size():
		var head: bool = i == 0 or String(lines[i]).begins_with("SOURCE")
		c.draw_string(_mono if head else pr, Vector2(530, 128 + 22.0 * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	var printed := Macros.shifted(tonight, -CHART_PRINTED)
	c.draw_string(pr, Vector2(36, 584), Macros.written(printed, "MM/DD/YYYY") + "  11:52 PM", HORIZONTAL_ALIGNMENT_LEFT, -1, 12,
		footer)
	c.draw_string(pr, Vector2(720, 584), "Page 1 of 1", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, footer)
	# the pen: a dot a night, oldest first and faded, most of them in a box
	var r := RandomNumberGenerator.new()
	r.seed = "chart-dots".hash()
	var old_ink := Color(0.42, 0.4, 0.38, 0.5)
	var pen := Color(0.12, 0.18, 0.55, 0.85)
	var keys := CHART_SOURCES.keys()
	for i in CHART_DOTS:
		var cml := r.randf() * 360.0
		var phase := r.randf() * 360.0
		if r.randf() < CHART_IN_BOXES:
			var pick := r.randf()
			var src: Dictionary = CHART_SOURCES[keys[-1]]
			for k in keys:
				pick -= float((CHART_SOURCES[k] as Dictionary)["dots"])
				if pick <= 0.0:
					src = CHART_SOURCES[k]
					break
			var sc: Vector2 = src["cml"]
			var sp: Vector2 = src["phase"]
			cml = r.randf_range(sc.x, sc.y)
			phase = r.randf_range(sp.x, sp.y)
		var age := float(i) / float(CHART_DOTS)
		c.draw_circle(pt.call(cml, phase) + Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)), r.randf_range(1.2, 2.0),
			old_ink.lerp(pen, age * age))
	# tonight: one more in Io-B, ringed, and his word beside the box
	var tr := RandomNumberGenerator.new()
	tr.seed = ("chart-" + Macros.written(tonight)).hash()
	var bc: Vector2 = (CHART_SOURCES["Io-B"] as Dictionary)["cml"]
	var bp: Vector2 = (CHART_SOURCES["Io-B"] as Dictionary)["phase"]
	var mid: Vector2 = pt.call(tr.randf_range(bc.x + 15.0, bc.y - 15.0), tr.randf_range(bp.x + 6.0, bp.y - 6.0))
	var fresh := Color(0.06, 0.08, 0.4)
	c.draw_circle(mid, 3.4, fresh)
	for turn in 2:
		var ring := PackedVector2Array()
		for i in 41:
			var a := float(i) / 40.0 * TAU * 1.08 + 0.4 + float(turn) * 0.7
			ring.append(mid + Vector2(cos(a) * (24.0 + tr.randf_range(-2.0, 2.0)), sin(a) * (20.0 + tr.randf_range(-2.0, 2.0))))
		c.draw_polyline(ring, fresh, 2.6, true)
	var note: Vector2 = Vector2(pt.call(bc.y, bp.x)) + Vector2(8, 22)
	c.draw_string(_pen, note, "talks the most", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, pen)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## The radar's gain scale, printed round its knob: a tick and a number for each step, one to ten, from the lower left round
## over the top to the lower right ([method DispatchSet.gain_angle]); clear between, so the face shows through.
func _draw_gain(c: CanvasItem) -> void:
	var size := Vector2(GAIN_SIZE)
	var mid := size * 0.5
	var ink := Color(0.86, 0.84, 0.74)
	var knob := DispatchSet.GAIN_KNOB_R * size.x / DispatchSet.GAIN_FACE
	for n in range(DispatchScript.GAIN_LEAST, DispatchScript.GAIN_MOST + 1):
		var a := DispatchSet.gain_angle(float(n))
		var d := Vector2(-sin(a), -cos(a))
		c.draw_line(mid + d * (knob + 4.0), mid + d * (knob + 12.0), ink, 3.0, true)
		var label := "%d" % n
		var w := _mono.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
		c.draw_string(_mono, mid + d * (knob + 30.0) + Vector2(-w.x * 0.5, w.y * 0.3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24,
			ink)


## The receiver's dial: a white face (the prop tints it, [constant DispatchSet.RECEIVER_FIELDS] `paper`) with the band's
## megahertz along it in black, a tick every fifth of one, and the cursor where it is tuned - the SDR screen's own frequency
## ([constant SdrWaterfall.FREQ]).
const DIAL_MHZ := Vector2(18.0, 22.0)
const DIAL_X := Vector2(40.0, 472.0)


func _draw_dial(c: CanvasItem) -> void:
	var size := Vector2(512, 256)
	c.draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
	var ink := Color(0.02, 0.02, 0.02)
	var x_of := func(mhz: float) -> float: return lerpf(DIAL_X.x, DIAL_X.y, (mhz - DIAL_MHZ.x) / (DIAL_MHZ.y - DIAL_MHZ.x))
	var ticks := int(round((DIAL_MHZ.y - DIAL_MHZ.x) * 5.0))
	for k in ticks + 1:
		var x: float = x_of.call(DIAL_MHZ.x + float(k) * 0.2)
		c.draw_line(Vector2(x, 120), Vector2(x, 150 if k % 5 == 0 else 138), ink, 3.0)
	for mhz in range(int(DIAL_MHZ.x), int(DIAL_MHZ.y) + 1):
		var label := "%d" % mhz
		var w := _mono.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		c.draw_string(_mono, Vector2(float(x_of.call(float(mhz))) - w * 0.5, 190), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)
	c.draw_string(_mono, Vector2(40, 70), "MHz", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
	var tuned := SdrWaterfall.FREQ / 1e6
	var at: float = x_of.call(tuned)
	c.draw_line(Vector2(at, 90), Vector2(at, 230), Color(0.7, 0.05, 0.03), 4.0)
	var said := "%.1f" % tuned
	c.draw_string(_mono, Vector2(at - _mono.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x * 0.5, 250), said,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.7, 0.05, 0.03))


## The tablet ([TabletChrome]): dark when off; awake, the page set by the tablet format ([TabletPage]), scrolled, the
## words read off it lit as the tablet format lights them - a blank tab's page where there is none - under the browser: its
## tabs, back, the address bar (typed into while an address is typed, a line loading under it); a search typed into the
## page's own box, a reply into its message box; the status bar with the desk's time; the keyboard while anything is
## typed; a finger's tap a ring.
func _draw_tablet(c: CanvasItem, st: Dictionary) -> void:
	var size := Vector2(TabletPart.SIZE)
	c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0))
	var power := float(st.get("power", 0.0))
	if power <= 0.0:
		return
	c.draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
	var page: TabletPage = st.get("page", null)
	var top := TabletChrome.TOP
	var down := Vector2(0.0, top - float(st.get("scroll", 0.0)))
	if page != null:
		page.draw(c, top, float(st.get("scroll", 0.0)), top, size.y, st.get("lit", {}), float(st.get("now", 0.0)),
			st.get("textures", func(_k: String) -> Texture2D: return null),
			{"sent": st.get("sent", []), "sound": st.get("sound", false)})
		if st.has("box"):
			TabletChrome.draw_typed(c, Rect2(page.search_rect.position + down, page.search_rect.size), String(st["box"]))
		if st.has("post"):
			TabletChrome.draw_typed(c, Rect2(page.reply_rect.position + down, page.reply_rect.size - Vector2(160.0, 0.0)),
				String(st["post"]), 28.0)
	else:
		TabletChrome.draw_start(c, size, int(st.get("seed", 0)))
	var typing := bool(st.get("typing", false))
	TabletChrome.draw_browser(c, size,
		{"tabs": st.get("tabs", [""]), "tab": int(st.get("tab", 0)), "can_back": bool(st.get("can_back", false)),
		"url": String(st.get("url", "")), "editing": typing, "typed": String(st.get("typed", "")),
			"load": float(st.get("load", -1.0)),
		"now": float(st.get("now", 0.0))})
	TabletChrome.draw_status(c, size, true, int(st.get("minutes", 0)), float(st.get("battery", 70.0)))
	TabletChrome.draw_keyboard(c, size, float(st.get("kb", 0.0)), String(st.get("key", "")), float(st.get("key_k", 0.0)))
	var tap_u := float(st.get("tap_u", -1.0))
	if tap_u >= 0.0 and tap_u < 1.0:
		var at: Vector2 = st.get("tap", size * 0.5)
		c.draw_circle(at, lerpf(26.0, 56.0, tap_u), Color(0.16, 0.42, 1.0, 0.35 * (1.0 - tap_u)))
	if power < 1.0:
		c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 1.0 - power))

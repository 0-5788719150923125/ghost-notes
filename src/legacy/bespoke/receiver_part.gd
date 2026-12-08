extends FormatPart
class_name ReceiverPart

## ReceiverPart - a shortwave receiver over show time (next/formats_as_data.md): open in its storms (each `static` act, `storm`
## for its seconds) and under every act whose voice is heard through it (its `heard` the setting's, its words `from` to `to`),
## from the act's start to `tail` past its last word heard, a stretch begun within `join` of the last carrying it on; the storm
## brought down while the voice is said over it ([ReceiverSound]). The format hands it the desk's seed and when each word is said
## ([method build]); it says how open it is ([method storm_at]: the needle's), plays its own stretches ([method stretches]) and
## draws its oscilloscope - its own output, a voice's real waveform off the heard audio ([Oscilloscope]) - and its SDR screen
## ([SdrWaterfall]) each frame ([method tick]).
##
## Test: tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's receiver), tests/legacy/bespoke/dispatch_scope_unit.gd,
## tests/legacy/bespoke/dispatch_spectrum_unit.gd.

const FIELDS := {
	"role": {"label": "Role", "type": "text", "default": "receiver",
		"blurb": "What its thing plays in the set: the scope's glass is its face `scope` ([method Format.where])."},
	"sdr_role": {"label": "SDR's role", "type": "text", "default": "sdr",
		"blurb": "What the SDR screen standing on it plays in the set: its glass is that thing's face `screen`."},
	"heard": {"label": "Heard through it", "type": "text", "default": "receiver",
		"blurb": "What an act's `heard` says when its voice comes in on the receiver."},
	"voiced": {"label": "Voiced acts", "type": "list", "default": ["type", "receiver", "session"],
		"blurb": "The kinds of act whose voice can come in on it."},
	"tail": {"label": "Open after", "type": "number", "default": 1.2,
		"blurb": "How long it stays open past a voice's last word (seconds)."},
	"join": {"label": "Carried on", "type": "number", "default": 1.0,
		"blurb": "A stretch begun within this long of the last one's end carries it on (seconds)."},
	"under_lead": {"label": "Under from", "type": "number", "default": 0.25,
		"blurb": "How long before a voice's first word the storm is brought down under it (seconds)."},
	"under_tail": {"label": "Under until", "type": "number", "default": 0.35,
		"blurb": "How long past a voice's last word the storm stays down (seconds)."},
}
## The scope's and the SDR screen's glass (px).
const SCOPE_SIZE := Vector2i(256, 200)
## The SDR screen (a 5" panel's 5:3) and its parts top to bottom (px): the bar with the frequency, the spectrum, the scale
## of frequencies under it; the waterfall fills the rest.
const SPECTRUM_SIZE := Vector2i(500, 300)
const SPECTRUM_BAR := 24.0
const SPECTRUM_PLOT := 104.0
const SPECTRUM_SCALE := 16.0
## Where the SDR screen's frequencies are labeled (Hz off the dial's), the passband it is set to (Hz either side), and its colors:
## the program's grays, its line, the tuned frequency's mark, the values it reads out.
const SPECTRUM_TICKS := [-4000.0, -2000.0, 0.0, 2000.0, 4000.0]
const SPECTRUM_PASS := 3000.0
const SDR_GROUND := Color(0.075, 0.08, 0.09)
const SDR_BAR := Color(0.13, 0.14, 0.155)
const SDR_PLOT := Color(0.1, 0.105, 0.115)
const SDR_GRID := Color(0.32, 0.34, 0.37, 0.55)
const SDR_LABEL := Color(0.62, 0.65, 0.7)
const SDR_LINE := Color(0.36, 0.8, 0.92)
const SDR_TUNED := Color(0.95, 0.18, 0.12, 0.85)
const SDR_VALUE := Color(1.0, 0.7, 0.22)
const SDR_CENTER := Color(0.4, 0.95, 0.45)
## The scope's own trace and its glass, until [method set_ink] says otherwise.
const SCOPE_GLOW := Color(0.2863, 1.0, 0.3765)
const SCOPE_GLASS := Color(0.0045, 0.02, 0.009)
## How much of the glass's half height a full-scale trace reaches, and how bright the sweep before it still glows.
const SCOPE_REACH := 0.9
const SCOPE_AFTERGLOW := 0.3

var _open: Array = []
var _open_t0 := PackedFloat32Array()   # each stretch's start and end ([method build]): what a frame looks it up by
var _open_t1 := PackedFloat32Array()
var _scope := Oscilloscope.new()
var _scope_m: ShaderMaterial = null
var _sdr := SdrWaterfall.new()
var _ink := SCOPE_GLOW
var _glass := SCOPE_GLASS
var _scope_vp: SubViewport
var _scope_face: _Screen
var _sdr_vp: SubViewport
var _sdr_face: _Screen


func mount(_st: SubViewport) -> void:
	_scope_vp = _viewport(SCOPE_SIZE)
	_scope_face = _Screen.new(self, false)
	_scope_vp.add_child(_scope_face)
	_sdr_vp = _viewport(SPECTRUM_SIZE)
	_sdr_face = _Screen.new(self, true)
	# the waterfall's cells crisp, as the program draws them
	_sdr_face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sdr_vp.add_child(_sdr_face)


func _viewport(size: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	return vp


## The scope's glass and the SDR screen's (null before it is mounted).
func scope_texture() -> Texture2D:
	return _scope_vp.get_texture() if _scope_vp != null else null


func sdr_texture() -> Texture2D:
	return _sdr_vp.get_texture() if _sdr_vp != null else null


## The scope's trace drawn in [param ink] (its glass tinted with it, [method Glass.tinted]) and how ([param mode]: `figure` or
## `sweep`).
func set_ink(ink: Color, mode: String) -> void:
	var glass := Glass.tinted(SCOPE_GLASS, SCOPE_GLOW, ink)
	_scope.mode = mode
	if ink == _ink and glass == _glass:
		return
	_ink = ink
	_glass = glass
	_redraw(_scope_vp, _scope_face)


## Where it is open, made again from the format's acts ([method Format.act_plan]) for desk number [param seed], each word's said
## moments read off [param follower] (the first [param spoken] words the script's): each `static` act for its seconds, and each
## voiced act heard through it from its start to `tail` past its last word (open until its last word is heard), on the storm it
## last opened on; one begun within `join` of the last one's end carries it on, so a static runs straight into the voice and the
## voice out into the next.
func build(seed: int, follower: ReadingFollower, spoken: int) -> void:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var heard := String(setting("heard"))
	var voiced: Array = setting("voiced")
	var tail := float(setting("tail"))
	var parts: Array = []
	for i in acts.size():
		var a: Dictionary = acts[i]
		if t0s[i] == INF:
			continue
		if String(a["kind"]) == "static":
			parts.append({"t": t0s[i], "t1": t0s[i] + float(a["len"]) / sps[i], "storm": String(a["storm"]),
				"seed": hash([seed, i]),
				"words": []})
		elif String(a["kind"]) in voiced and String(a.get("heard", "")) == heard:
			var words: Array = []
			for n in range(int(a["from"]), int(a["to"])):
				var w0 := _said(follower.said0, n) if n < spoken else INF
				var w1 := _said(follower.said1, n) if n < spoken else INF
				if w0 == INF or w1 == INF:
					words = []
					break
				words.append([w0, w1])
			var t1 := float((words.back() as Array)[1]) + tail if not words.is_empty() else INF
			parts.append({"t": t0s[i], "t1": t1, "storm": String(a.get("storm", "popcorn")), "seed": hash([seed, i]),
				"words": words})
	parts.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t"]) < float(y["t"]))
	var join := float(setting("join"))
	var lead := float(setting("under_lead"))
	var trail := float(setting("under_tail"))
	_open = []
	for p: Variant in parts:
		var o: Dictionary = _open.back() if not _open.is_empty() else {}
		if o.is_empty() or float(p["t"]) > float(o["t1"]) + join:
			o = {"t": float(p["t"]), "t1": float(p["t1"]), "kind": "static", "storm": String(p["storm"]), "seed": int(p["seed"]),
				"under": [], "words": []}
			_open.append(o)
		o["t1"] = maxf(float(o["t1"]), float(p["t1"]))
		var words: Array = p["words"]
		if words.is_empty():
			continue
		var t := float(o["t"])
		(o["under"] as Array).append([float((words[0] as Array)[0]) - lead - t, float((words.back() as Array)[1]) + trail - t])
		for w: Variant in words:
			(o["words"] as Array).append([float((w as Array)[0]) - t, float((w as Array)[1]) - t])
	_open_t0 = PackedFloat32Array()
	_open_t1 = PackedFloat32Array()
	for o: Variant in _open:
		_open_t0.append(float(o["t"]))
		_open_t1.append(float(o["t1"]))
	_scope.seed = seed


static func _said(at: PackedFloat32Array, n: int) -> float:
	return INF if n < 0 or n >= at.size() or at[n] == ReadingFollower.NO_TIME else at[n]


## Where it is open, each stretch `{t, t1, kind: "static", storm, seed, under, words}`: `under` where a voice is said over it and
## `words` each word, `[from, to]` in seconds into it - what the live sound plays ([ReceiverSound]).
func stretches() -> Array:
	return _open


## What it is heard doing: its stretches ([method stretches]).
func sounds() -> Array:
	return _open


## How open it is at [param t]: `{storm, level, voice}` - how hard the storm is, and how hard a voice said over it moves the
## needle and the trace - {} for none.
func storm_at(t: float) -> Dictionary:
	for o: Variant in _open:
		if float(o["t"]) <= t and t < float(o["t1"]):
			var u := t - float(o["t"])
			return {"storm": String(o["storm"]), "level": ReceiverSound.receiver_level(o, u),
				"voice": ReceiverSound.voice_level(o, u)}
	return {}


## Its screens at [param t]: the scope traced off its own output and [param heard] (the frame's [AudioFeatures], null none) at
## [param share] of its level, worked out on a worker ([param wait]: a render waits for it); the SDR screen's rows made from the
## heard audio's bands where [param sdr] (an SDR stands on it); both dark with no [param power].
func tick(t: float, heard: AudioFeatures, power: float, share: float, wait: bool, sdr: bool) -> void:
	if _scope.tick(t, _open, heard, power, share, wait):
		_scope_face.state = _scope.shown()
		_redraw(_scope_vp, _scope_face)
	var bands := heard.bands if heard != null else PackedFloat32Array()
	if sdr and _sdr.tick(t, _open, bands, power):
		_sdr_face.state = {"tex": _sdr.texture, "top": _sdr.top(), "trace": _sdr.trace, "power": power}
		_redraw(_sdr_vp, _sdr_face)


func _redraw(vp: SubViewport, face: Node2D) -> void:
	if face != null:
		face.queue_redraw()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## The scope: a dim grid, and the receiver's output on it as [Oscilloscope] draws it - a figure turning in depth, its beam
## brightest where it moves slowest, the figures before it fading on the phosphor; or a sweep across the glass (its hiss a fine
## thread, a pop a spike, a voice its own wave), the sweep before it fading. What is louder than the glass holds runs off it.
func _draw_scope(c: CanvasItem, st: Dictionary) -> void:
	var size := Vector2(SCOPE_SIZE)
	c.draw_rect(Rect2(Vector2.ZERO, size), _glass)
	for k in range(1, 8):
		var x := size.x * float(k) / 8.0
		c.draw_line(Vector2(x, 0), Vector2(x, size.y), Color(_ink, 0.12), 1.0)
	for k in range(1, 6):
		var y := size.y * float(k) / 6.0
		c.draw_line(Vector2(0, y), Vector2(size.x, y), Color(_ink, 0.12), 1.0)
	var lit := _ink.lightened(0.2)
	if st.has("figure"):
		var trails: Array = st.get("trails", [])
		for k in range(mini(trails.size(), Oscilloscope.TRAILS.size()) - 1, -1, -1):
			_beam(c, (trails[k] as Array)[0], (trails[k] as Array)[1], float(Oscilloscope.TRAILS[k]), lit)
		_beam(c, st["figure"], st.get("glow", PackedFloat32Array()), 1.0, lit)
		return
	for which: Variant in [["was", SCOPE_AFTERGLOW], ["trace", 0.9]]:
		var v: PackedFloat32Array = st.get(which[0], PackedFloat32Array())
		if v.size() < 2:
			continue
		var pts := PackedVector2Array()
		pts.resize(v.size())
		for i in v.size():
			pts[i] = Vector2(size.x * float(i) / float(v.size() - 1), size.y * 0.5 * (1.0 - v[i] * SCOPE_REACH))
		c.draw_polyline(pts, Color(lit, float(which[1])), 2.0, true)


## A figure's [param points] (the glass's half height 1, its middle 0) drawn as the beam draws them on the scope's glass: each
## as bright as [param glow] says, at [param fade] of it, in [param lit].
func _beam(c: CanvasItem, points: PackedVector2Array, glow: PackedFloat32Array, fade: float, lit: Color) -> void:
	if points.size() < 2:
		return
	var size := Vector2(SCOPE_SIZE)
	var half := size.y * 0.5 * SCOPE_REACH
	var pts := PackedVector2Array()
	pts.resize(points.size())
	var cols := PackedColorArray()
	cols.resize(points.size())
	for i in points.size():
		pts[i] = size * 0.5 + Vector2(points[i].x, -points[i].y) * half
		cols[i] = Color(lit, (glow[i] if i < glow.size() else 1.0) * fade)
	c.draw_polyline_colors(pts, cols, 1.6, true)


## The SDR screen, as a hobbyist's program draws it: a bar with the frequency tuned and the mode, the spectrum's line over a
## grid of decibels with the passband shaded and the tuned frequency marked, the frequencies under it, and the waterfall
## filling the rest - its newest row at the top ([method SdrWaterfall.top]), drawn down to the ring's end and on from its
## start. Black with no power.
func _draw_spectrum(c: CanvasItem, st: Dictionary) -> void:
	var size := Vector2(SPECTRUM_SIZE)
	if float(st.get("power", 1.0)) < 0.5:
		c.draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		return
	var font := ThemeDB.fallback_font
	c.draw_rect(Rect2(Vector2.ZERO, size), SDR_GROUND)
	# the bar: the frequency, the mode and passband
	c.draw_rect(Rect2(0, 0, size.x, SPECTRUM_BAR), SDR_BAR)
	var mhz := SdrWaterfall.FREQ / 1e6
	c.draw_string(font, Vector2(8, 18), "%.3f.000" % mhz, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.88, 0.92, 0.96))
	c.draw_string(font, Vector2(104, 18), "MHz", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SDR_LABEL)
	var mode := "AM   BW %.1fk" % (SPECTRUM_PASS * 2.0 / 1000.0)
	c.draw_string(font, Vector2(size.x - 8 - font.get_string_size(mode, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 17), mode,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SDR_VALUE)
	# the spectrum: a grid of decibels and frequencies, the passband shaded, the tuned frequency's mark, the line
	var plot := Rect2(0, SPECTRUM_BAR, size.x, SPECTRUM_PLOT)
	c.draw_rect(plot, SDR_PLOT)
	var x_of := func(hz: float) -> float: return (hz / SdrWaterfall.SPAN + 0.5) * size.x
	var pass0: float = x_of.call(-SPECTRUM_PASS)
	c.draw_rect(Rect2(pass0, plot.position.y, float(x_of.call(SPECTRUM_PASS)) - pass0, plot.size.y), Color(1, 1, 1, 0.05))
	var db := -40.0
	while db > SdrWaterfall.DB_LOW:
		var y := plot.end.y - (db - SdrWaterfall.DB_LOW) / (SdrWaterfall.DB_HIGH - SdrWaterfall.DB_LOW) * plot.size.y
		c.draw_line(Vector2(0, y), Vector2(size.x, y), SDR_GRID, 1.0)
		c.draw_string(font, Vector2(4, y - 2), "%d dB" % int(db), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, SDR_LABEL)
		db -= 20.0
	for hz: Variant in SPECTRUM_TICKS:
		var x: float = x_of.call(float(hz))
		c.draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), SDR_GRID, 1.0)
	var trace: PackedFloat32Array = st.get("trace", PackedFloat32Array())
	if trace.size() == SdrWaterfall.COLS:
		var pts := PackedVector2Array()
		pts.resize(trace.size())
		for k in trace.size():
			pts[k] = Vector2((float(k) + 0.5) / float(trace.size()) * size.x, plot.end.y - trace[k] * plot.size.y)
		c.draw_polyline(pts, SDR_LINE, 1.5, true)
	c.draw_line(Vector2(size.x * 0.5, plot.position.y), Vector2(size.x * 0.5, plot.end.y), SDR_TUNED, 1.0)
	# the scale of frequencies
	var scale_y := plot.end.y
	c.draw_rect(Rect2(0, scale_y, size.x, SPECTRUM_SCALE), SDR_GROUND)
	for hz: Variant in SPECTRUM_TICKS:
		var x: float = x_of.call(float(hz))
		var label := "%.3f" % ((SdrWaterfall.FREQ + float(hz)) / 1e6)
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		c.draw_line(Vector2(x, scale_y), Vector2(x, scale_y + 3), SDR_LABEL, 1.0)
		c.draw_string(font, Vector2(clampf(x - w * 0.5, 2.0, size.x - w - 2.0), scale_y + 13), label, HORIZONTAL_ALIGNMENT_LEFT,
			-1, 11,
			SDR_CENTER if is_zero_approx(float(hz)) else SDR_LABEL)
	# the waterfall, newest at the top: the ring from its newest row to its end, then on from its start
	var tex: Texture2D = st.get("tex")
	if tex == null:
		return
	var wf := Rect2(0, scale_y + SPECTRUM_SCALE, size.x, size.y - scale_y - SPECTRUM_SCALE)
	var rows := float(SdrWaterfall.ROWS)
	var top := int(st.get("top", 0))
	var first := float(SdrWaterfall.ROWS - top)
	var row_h := wf.size.y / rows
	c.draw_texture_rect_region(tex, Rect2(wf.position, Vector2(wf.size.x, first * row_h)),
		Rect2(0, top, SdrWaterfall.COLS, first))
	if top > 0:
		c.draw_texture_rect_region(tex, Rect2(wf.position.x, wf.position.y + first * row_h, wf.size.x, float(top) * row_h),
			Rect2(0, 0, SdrWaterfall.COLS, top))


## A screen, drawn by the receiver.
class _Screen extends Node2D:
	var receiver: ReceiverPart
	var sdr := false
	var state := {}

	func _init(r: ReceiverPart, s: bool) -> void:
		receiver = r
		sdr = s

	func _draw() -> void:
		if sdr:
			receiver._draw_spectrum(self, state)
		else:
			receiver._draw_scope(self, state)


## When the eye turns to the receiver for act [param i] ([method Format.part_looks]): while it plays a storm (unless `unwatched`),
## and while a voice comes in on it, to a beat past its last word.
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	if i >= acts.size() or t0s[i] == INF:
		return []
	var a: Dictionary = acts[i]
	var t := t0s[i]
	var e := t + float(a["len"]) / sps[i]
	match String(a["kind"]):
		"static":
			return [] if bool(a.get("unwatched", false)) else [{"t0": t, "t1": e + 0.8, "spot": spot.call("receiver", 0.0)}]
		"receiver":
			var f: ReadingFollower = format.words_followed().get("follower")
			var n := int(a["to"]) - 1
			var heard := f.said1[n] if f != null and n >= 0 and n < f.said1.size() and f.said1[n] != ReadingFollower.NO_TIME \
				else INF
			return [{"t0": t, "t1": (heard if heard < INF else t + 3.0) + 1.0, "spot": spot.call("receiver", 0.0)}]
	return []

## The set stood: its glass bound to its thing's face ([Glass]).
func stood(on: Dictionary) -> void:
	_scope_m = Glass.bind(on, String(setting("role")), "scope", scope_texture())
	_sdr_m = Glass.bind(on, String(setting("sdr_role")), "screen", sdr_texture(), true)


## Its glass lit by the grid this frame ([method Format.grid], steady: a tube's glass takes the collapse without strobing).
func advance(features: Variant, _delta: float, _bookend: float) -> void:
	_heard = features as AudioFeatures if features is AudioFeatures else null
	if format == null:
		return
	var t := format.now()
	Glass.power(_scope_m, format.grid(t, false), format.grid_rising(t))


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"static": "mark_static"}
## Static: a bare mark's seconds.
const STATIC_BARE := 4.0
## How long the voice waits for a static of [param arg] (`5`, `5, surf`, `5, surf, unwatched`), which storm it is, and
## whether it is [constant ScriptWalk.UNWATCHED]: heard with the camera left where it is.
static func static_of(arg: String) -> Dictionary:
	var parts := arg.split(",", false)
	var secs := STATIC_BARE
	var kind := "popcorn"
	var unwatched := false
	for p in parts:
		var s := String(p).strip_edges().to_lower()
		if s.is_valid_float():
			secs = clampf(float(s), 0.5, 60.0)
		elif ReceiverSound.STORMS.has(s):
			kind = s
		elif s == ScriptWalk.UNWATCHED:
			unwatched = true
	return {"secs": secs, "kind": kind, ScriptWalk.UNWATCHED: unwatched}


## What a script has left this part as it is walked ([method ScriptWalk.of]).
class Marks extends RefCounted:
	var storm: String = "popcorn"  # the storm the receiver last opened on


static func walk_state(_c: ScriptWalk) -> Marks:
	return Marks.new()


## A paragraph heard through the receiver ([method ScriptWalk.on_para]): it opens under the words, on the storm last set.
static func before_said(c: ScriptWalk, _who: String, heard: String, text: String) -> void:
	if heard != ScriptWalk.RECEIVER:
		return
	var wn := ScriptWalk.words_of(text).size()
	c.act(c.spoken.size(), {"kind": "receiver", "heard": ScriptWalk.RECEIVER, "storm": (c.of("receiver") as Marks).storm,
		"from": c.spoken.size(), "to": c.spoken.size() + wn}, 0.0, 0.0)


## The `static` mark ([ScriptWalk]).
static func mark_static(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var m := c.of("receiver") as Marks
	var st := static_of(arg)
	m.storm = String(st["kind"])
	c.act(at, {"kind": "static", "storm": st["kind"], ScriptWalk.UNWATCHED: bool(st[ScriptWalk.UNWATCHED])},
		float(st["secs"]), float(st["secs"]))


var _sdr_m: ShaderMaterial = null
var _heard: AudioFeatures = null     # what the show's own bus heard this frame ([method advance])


## The receiver at [param t]: the scope drawing its own output (as much of it as the format lets through, its `receiver_share`),
## the SDR screen's rows made as show time passes them. Hands back what it hears: the storm, swelling in a word said over it,
## never quite still, as much as the grid gives it.
func pose(t: float) -> Dictionary:
	var power := format.grid(t)
	tick(t, _heard, power, float(format.asked("receiver_share", [], 1.0)), ShowFeed.render_waits(), _sdr_m != null)
	var level := 0.0
	var voice := 0.0
	for n in _open_t0.size():
		if _open_t0[n] <= t and t < _open_t1[n]:
			level = ReceiverSound.receiver_level(_open[n], t - _open_t0[n])
			voice = ReceiverSound.voice_level(_open[n], t - _open_t0[n])
			break
	if not _settings_taken:
		_take_settings()
	return {_role: {"signal": clampf(0.08 + level * 0.85 + voice * 0.45 + 0.03 * sin(t * 1.3), 0.0, 1.0) * power}}


## The settings its frame reads, read once into typed fields (again as a note sets one, [method settings_changed]).
func _take_settings() -> void:
	_settings_taken = true
	_role = String(setting("role"))


func settings_changed() -> void:
	_settings_taken = false


var _settings_taken := false
var _role := ""

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the receiver, for its static or a voice through it,
## unless unwatched.
func look_key(a: Dictionary) -> String:
	if String(a["kind"]) in ["static", "receiver"]:
		return "" if bool(a.get(ScriptWalk.UNWATCHED, false)) else "receiver"
	return ""


var _seed := 1


## The script read ([method Format.part_took]): the night's seed, its storms'.
func took(_parsed: Dictionary, seed: int, _fresh: bool) -> void:
	_seed = seed


## Its storms drawn again from [param seed].
func reseed(seed: int) -> void:
	_seed = seed
	_open_again()


## The acts placed again ([method SpinePart.plan_after]): where it is open made again for the words heard.
func planned() -> void:
	_open_again()


func _open_again() -> void:
	var w := format.words_followed()
	var f: ReadingFollower = w.get("follower")
	if f != null:
		build(_seed, f, int(w.get("spoken_n", 0)))

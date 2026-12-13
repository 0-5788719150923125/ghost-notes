extends FormatPart
class_name RadarPart

## RadarPart - a radar's scope over show time (next/formats_as_data.md): a target found at places and tracked between them, the
## sweep painting him a step further each round with a fading trail, aircraft crossing now and then, and with the gain knob turned
## up the clutter round him. A pure function of show time and the format's acts ([method Format.act_plan]): `ping` (`place`,
## `bearing`, `range`, `jump`), `moving` (`passing`, `leave`: seconds into it he sets off), `plane` and `gain` (`from`, `to`,
## `reach` and `turn`: seconds to the knob and to turn it). The format hands it the desk's seed and range rings ([method begin]),
## what crosses overhead as it is heard ([method build]), and asks it the scope's state ([method Swept.at]) to draw and the knob's
## place ([method Swept.gain_at]); it draws its own glass ([method show], [method texture]) - the coordinates beside the blip
## drawn as written, for the format to hide ([method redactions]) - and plays its own sounds ([method sounds]).
##
## Test: tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's radar).

const FIELDS := {
	"sweeps": {"label": "Scope", "type": "ref", "to": "sweeps", "default": "radar",
		"blurb": "What its sweep paints and how ([Swept])."},
	"face": {"label": "Face", "type": "key", "default": "scope",
		"blurb": "Which face of its thing its glass is (its make's `face`)."},
	"ping_hold": {"label": "Ping held", "type": "seconds", "default": 12.0,
		"blurb": "How long a ping holds the eye at least (seconds from its ring), on to the end of the sentence said then."},
	"ping_hold_most": {"label": "Ping held most", "type": "seconds", "default": 16.0,
		"blurb": "The furthest a ping holds the eye for its sentence to end (seconds from its ring)."},
	"moving_look": {"label": "Setting off", "type": "seconds", "default": 3.0,
		"blurb": "How long the eye stays on the radar at least as the target sets off."},
	"moving_most": {"label": "Walk watched", "type": "seconds", "default": 12.0,
		"blurb": "The most the eye watches him walk to the ping where he arrives: a drive is a glance, never a stare."},
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "radar",
		"blurb": "What its thing plays in the set: where it is heard from ([method Format.where])."},
	"leg_most": {"label": "Longest leg", "type": "seconds", "default": 14.0,
		"blurb": "The most seconds he walks to a ping no `moving` set off for."},
	"echo_after": {"label": "Echo after", "type": "seconds", "default": 0.36,
		"blurb": "Seconds after a ping's tone its echo is heard."},
	"rings": {"label": "Range rings", "type": "count", "default": 4.0,
		"blurb": "The scope's range rings, its edge the last, where the format's words name none."},
}

## Its glass (px), its glow and its dark until [method set_ink] says otherwise, and the type it writes in.
const FACE := "radar_scope"
const SIZE := Vector2i(512, 512)
const MID := Vector2(256, 256)
const RAD := 240.64
const GLOW := Color(0.2706, 1.0, 0.3569)
const GLASS := Color(0.0085, 0.05, 0.017)
## The radar's writing (px): its letters and lines (the readout's; the coordinates' smaller, held clear of the blip's halo by
## their gap, so the censor's box round them never meets the blip); how many degrees of the coordinates beside the blip the
## scope's radius spans from 0, 0 at its middle (hidden, never a real place: they only move as he moves); and the place's readout
## - its widest line, its margin, and how far below the scope's middle its foot is (a share of the radius, inside the bearing
## ticks); it is centered.
const RADAR_FONT := 15
const RADAR_LINE := 17.0
const TAG_FONT := 11
const TAG_LINE := 13.0
const TAG_GAP := 24.0
const RADAR_SPAN := 0.08
const READOUT_WIDE := 150.0
const READOUT_PAD := 7.0
const READOUT_FOOT := 0.8

var _glass_m: ShaderMaterial = null
var _font: Font
var _scope: Faces.Shown
var _shown := {}                # the radar drawn now ([method Swept.at])
var swept := Swept.new(Data.read("sweeps", FormatPart.default_of("radar", "sweeps")))
var _leg_known := {}            # a bare ping's act -> the show time a plan first placed it
var _acts: Array = []
var _t0 := PackedFloat32Array()
var _sp := PackedFloat32Array()
var _turn_of := {}              # a gain act -> its turn


func mount(_st: SubViewport) -> void:
	_font = Fonts.face("typed")
	_scope = Faces.shown(self, Data.read("faces", FACE))


## Its glass (null before it is mounted).
func texture() -> Texture2D:
	return _scope.texture() if _scope != null else null


## Its glow drawn in [param glow] from here, on its glass tinted with it ([method Glass.tinted]).
func set_ink(glow: Color) -> void:
	if _scope != null:
		_scope.fill({"ink": "#" + glow.to_html(), "glass": "#" + Glass.tinted(GLASS, GLOW, glow).to_html()})


## Its glass drawn as [param st] ([method Swept.at]) has it, only where that changed. The coordinates beside the blip and the
## readout of its place are laid out here, as what hides them reads where they are ([method redactions]).
func show(st: Dictionary) -> void:
	_shown = st
	if _scope == null:
		return
	var now := {"sweep": st["sweep"], "rings": st["rings"], "planes": _marks(st.get("planes", []), "heading"),
		"clutter": _marks(st.get("clutter", []), "fade"), "trail": _marks(st.get("trail", []), "fade"),
		"found": 0.0, "ping": -1.0, "beside": [], "place": [], "held": []}
	var blip: Dictionary = st.get("blip", {})
	if not blip.is_empty():
		var at: Vector2 = blip["at"]
		var place := String(blip["label"])
		now["found"] = 1.0
		now["blip_x"] = at.x
		now["blip_y"] = at.y
		now["fresh"] = clampf(1.0 - float(blip["since"]) / 1.2, 0.0, 1.0)
		if float(st["ping"]) < float(st["ping_len"]):
			now["ping"] = float(st["ping"]) / float(st["ping_len"])
		now["beside"] = _lines(_tag(at, MID, RAD, place))
		if not place.is_empty():
			var ro := _readout(place, MID, RAD)
			var box: Rect2 = ro["rect"]
			now["held"] = [{"x": box.position.x, "y": box.position.y, "wide": box.size.x, "tall": box.size.y}]
			now["place"] = _lines(ro["lines"])
	_scope.fill(now)


static func _marks(of: Array, more: String) -> Array:
	return of.map(func(m: Dictionary) -> Dictionary:
		return {"x": (m["at"] as Vector2).x, "y": (m["at"] as Vector2).y, more: float(m[more])})


static func _lines(of: Array) -> Array:
	return of.map(func(l: Dictionary) -> Dictionary:
		return {"x": (l["base"] as Vector2).x, "y": (l["base"] as Vector2).y, "said": String(l["text"])})


## The scope for desk number [param seed] with [param rings] range rings (the format's words', else its setting): the clutter
## laid out again and every ping's leg forgotten.
func begin(seed: int, rings := NAN) -> void:
	reseed(seed)
	swept.rings = rings if not is_nan(rings) else float(setting("rings"))
	_leg_known = {}


## The desk drawn again as number [param seed]: its clutter and its aircraft, never when anything happens.
func reseed(seed: int) -> void:
	swept.reseed(seed)


## The track made again from the format's acts as they are placed now ([method Format.act_plan]), at show time [param now] (a ping
## placed for the first time before its `moving` was known sets off no earlier); [param overhead] what crosses overhead as it is
## heard (`{t0, t1, closest}`: closest the seconds in it is nearest).
func build(now: float, overhead: Array = []) -> void:
	var plan := format.act_plan() if format != null else {}
	_acts = plan.get("acts", [])
	_t0 = plan.get("t0", PackedFloat32Array())
	_sp = plan.get("sp", PackedFloat32Array())
	swept.turns.clear()
	swept.crossings.clear()
	swept.overhead.clear()
	_turn_of.clear()
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		if _t0[i] == INF:
			continue
		match String(a["kind"]):
			"plane":
				var c := Swept.Crossing.new()
				c.i = i
				c.t = _t0[i]
				swept.crossings.append(c)
			"gain":
				var turn := Swept.Turn.new()
				turn.i = i
				turn.t = _t0[i]
				turn.begins = _t0[i] + float(a.get("reach", 0.0)) / _sp[i]
				turn.secs = float(a.get("turn", 0.0)) / _sp[i]
				turn.from = int(a["from"])
				turn.to = int(a["to"])
				swept.turns.append(turn)
				_turn_of[i] = turn
	for o: Dictionary in overhead:
		var over := Swept.Overhead.new()
		over.t0 = float(o["t0"])
		over.t1 = float(o["t1"])
		over.closest = float(o["closest"])
		swept.overhead.append(over)
	_build_track(now)


## The target's track: each ping's place a spot laid out from the acts alone ([method Swept.track_of]), and a leg to it under the
## voice
## - from the `moving` since the last ping, else over the moments before it (`leg_most` at most), arriving as it pings; the first
## found where he is. A live plan's leg without a `moving` never begins before the plan knew of its ping.
func _build_track(now: float) -> void:
	var stops: Array = []
	var idx: Array = []
	var set_off := -1
	var offs: Array = []
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		match String(a["kind"]):
			"moving":
				if set_off < 0:
					set_off = i
			"ping":
				var words := int(a["after"]) - int((_acts[set_off] as Dictionary)["after"]) if set_off >= 0 else 0
				stops.append({"place": String(a["place"]), "words": words, "bearing": float(a.get("bearing", INF)),
					"range": float(a.get("range", INF))})
				idx.append(i)
				offs.append(set_off)
				set_off = -1
	var spots := swept.track_of(stops, swept.rings)
	swept.legs.clear()
	var arrived := -INF
	for k in idx.size():
		var i: int = idx[k]
		var t0 := _t0[i]
		var leave := t0
		if t0 < INF and k > 0 and not bool((_acts[i] as Dictionary).get("jump", false)):
			var off: int = offs[k]
			if off >= 0 and _t0[off] < t0:
				leave = maxf(_t0[off] + float((_acts[off] as Dictionary).get("leave", 0.0)) / _sp[off], arrived)
			else:
				var known := float(_leg_known.get_or_add(i, now))
				leave = maxf(maxf(arrived, t0 - float(setting("leg_most"))), minf(known, t0))
		var leg := Swept.Leg.new()
		leg.i = i
		leg.place = String((stops[k] as Dictionary)["place"])
		leg.from = spots[maxi(k - 1, 0)]
		leg.to = spots[k]
		leg.t0 = leave
		leg.t1 = t0
		leg.rings = float((_acts[i] as Dictionary).get("len", 0.0))
		swept.legs.append(leg)
		if t0 < INF:
			arrived = t0


## What it feeds its thing at [param t]: where its gain knob stands (`gain`).
func feeds(t: float) -> Dictionary:
	return {String(setting("role")): {"gain": swept.gain_at(t)}}


## What the radar is heard doing, as sounds of the format's plan where its thing stands: a ping's tone and its echo, the
## sweep ticking as it passes him on the way there, the alarm as he sets off (none passing through a place on the way), a detent
## each step the knob turns.
func sounds() -> Array:
	var at := format.where(String(setting("role"))) if format != null else Vector3.ZERO
	var out: Array = []
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		var t := _t0[i]
		if t == INF:
			continue
		match String(a["kind"]):
			"ping":
				out.append({"t": t + 0.25, "what": "ping", "at": at})
				out.append({"t": t + 0.25 + float(setting("echo_after")), "what": "echo", "at": at})
				# ...the sweeps of this reading alone: a leg set off on before a mid-way start begins far in the past
				# ([constant ReadingFollower.START_PAST]), forty thousand sweeps ago, and none of those is heard
				for leg in swept.legs:
					if leg.i == i and leg.t0 < t:
						for passed in swept.passes(maxf(leg.t0, 0.0), t):
							out.append({"t": passed, "what": "tick", "at": at})
			"moving":
				if bool(a.get("passing", false)):
					continue
				out.append({"t": t, "what": "alarm", "at": at})
				out.append({"t": t + 0.16, "what": "alarm_hi", "at": at})
				out.append({"t": t + 0.34, "what": "alarm_hi", "at": at})
			"gain":
				var from := int(a["from"])
				var to := int(a["to"])
				var d := from
				while d != to:
					d += signi(to - from)
					out.append({"t": Swept.step_at(_turn_of[i], d), "what": "detent", "at": at})
	return out


## Where the coordinates beside the blip lie on the radar shown now: `{rect, key, line, size}` for each line (px, as [method
## redactions]; its key the same however they change, so one box follows them).
func redactions() -> Array:
	var blip: Dictionary = _shown.get("blip", {})
	if blip.is_empty():
		return []
	var size := Vector2(SIZE)
	var out: Array = []
	var k := 0
	for l: Variant in _tag(blip["at"] as Vector2, MID, RAD, String(blip.get("label", ""))):
		out.append({"rect": l["rect"], "key": hash(["radar coordinates", k]), "line": TAG_LINE, "size": size})
		k += 1
	return out


## The coordinates written beside a blip at [param at] (the scope's radius 1): its latitude and longitude, from 0, 0 at the
## scope's middle.
static func coordinates(at: Vector2) -> PackedStringArray:
	return PackedStringArray([_degrees(-at.y * RADAR_SPAN, "N", "S", 2), _degrees(at.x * RADAR_SPAN, "E", "W", 3)])


static func _degrees(deg: float, plus: String, minus: String, digits: int) -> String:
	var a := absf(deg)
	var d := floori(a)
	var m := "%.3f" % ((a - float(d)) * 60.0)
	return "%s %s°%s'" % [plus if deg >= 0.0 else minus, str(d).pad_zeros(digits), m.pad_zeros(2)]


## The coordinates beside a blip at [param at] (the scope's radius 1) on a scope of radius [param rad] round [param mid]:
## `{text, base, rect}` a line - its baseline's start and its rect a line high about the letters' middle (px) - [constant
## TAG_GAP] from the blip: on its right unless it is far right, else its left, above or below, the first where the censor's
## box round them clears the readout of [param place].
func _tag(at: Vector2, mid: Vector2, rad: float, place := "") -> Array:
	var p := mid + at * rad
	var lines := coordinates(at)
	var widths: Array = []
	var w := 0.0
	for l in lines:
		widths.append(_font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_FONT).x)
		w = maxf(w, float(widths[-1]))
	var h := TAG_LINE * float(lines.size())
	var right := Vector2(p.x + TAG_GAP, p.y - h * 0.5)
	var left := Vector2(p.x - TAG_GAP - w, p.y - h * 0.5)
	var sides := [right, left] if p.x < mid.x + rad * 0.3 else [left, right]
	sides.append_array([Vector2(p.x - w * 0.5, p.y - TAG_GAP - h), Vector2(p.x - w * 0.5, p.y + TAG_GAP)])
	var corner: Vector2 = sides[0]
	if not place.is_empty():
		var avoid: Rect2 = _readout(place, mid, rad)["rect"]
		var pad := Vector2(Redaction.PAD_X, Redaction.HALF_H) * TAG_LINE
		for c: Variant in sides:
			if not Rect2(c, Vector2(w, h)).grow_individual(pad.x, pad.y, pad.x, pad.y).intersects(avoid):
				corner = c
				break
	var out: Array = []
	for k in lines.size():
		var x := corner.x if corner.x >= p.x or corner.x + w <= p.x else p.x - float(widths[k]) * 0.5
		var y := corner.y + TAG_LINE * (float(k) + 0.5)
		out.append({"text": lines[k], "base": Vector2(x, y + float(TAG_FONT) * 0.32),
			"rect": Rect2(x, y - TAG_LINE * 0.5, widths[k], TAG_LINE)})
	return out


## The readout of the place [param place] on a scope of radius [param rad] round [param mid]: its box, centered with its foot
## held at [constant READOUT_FOOT], and its lines, each centered in it - parted at a comma, then wrapped to [constant
## READOUT_WIDE] - `{rect, lines: [{text, base}]}` (px).
func _readout(place: String, mid: Vector2, rad: float) -> Dictionary:
	var lines := PackedStringArray()
	var parts := place.split(", ", false)
	for i in parts.size():
		var line := ""
		for word in (parts[i] + ("," if i < parts.size() - 1 else "")).split(" ", false):
			var next := word if line.is_empty() else line + " " + word
			if not line.is_empty() and _font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, RADAR_FONT).x > READOUT_WIDE:
				lines.append(line)
				next = word
			line = next
		if not line.is_empty():
			lines.append(line)
	var widths := PackedFloat32Array()
	var w := 0.0
	for l in lines:
		widths.append(_font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, RADAR_FONT).x)
		w = maxf(w, widths[-1])
	var size := Vector2(w, RADAR_LINE * float(lines.size())) + Vector2.ONE * READOUT_PAD * 2.0
	var box := Rect2(mid + Vector2(-size.x * 0.5, READOUT_FOOT * rad - size.y), size)
	var out: Array = []
	for k in lines.size():
		out.append({"text": lines[k],
			"base": Vector2(mid.x - widths[k] * 0.5, box.position.y + READOUT_PAD + RADAR_LINE * (float(k) + 0.78))})
	return {"rect": box, "lines": out}


## Act [param i]'s [param look] as this part works it out ([method AttentionPart.looks_for]): a ping is held a while, to the end
## of a sentence ([method _ping_hold]); the target setting off is watched while he walks, to the ping where he arrives,
## `moving_most` at most.
func look_timed(i: int, look: Dictionary) -> void:
	var plan := format.held_plan()
	var a: Dictionary = plan.acts[i]
	var t := plan.t0[i]
	match String(a["kind"]):
		"ping":
			look["hold"] = _ping_hold(i, t, t + float(a["len"]) / plan.sp[i])
		"moving":
			var arrive := t + float(setting("moving_look"))
			for k in range(i + 1, plan.acts.size()):
				if String((plan.acts[k] as Dictionary)["kind"]) == "ping":
					if plan.t0[k] < INF:
						arrive = maxf(arrive, plan.t0[k])
					break
			look["t1"] = minf(arrive, t + float(setting("moving_most")))


## How long the ping at [param t] (its ring over at [param e]) holds the radar: `ping_hold`, on to the end of the sentence being
## said then if it ends by `ping_hold_most`, never before its ring is over.
func _ping_hold(i: int, t: float, e: float) -> float:
	var least := maxf(t + float(setting("ping_hold")), e + 0.5)
	return format.sentence_end(int((_acts[i] as Dictionary)["after"]), least,
		maxf(t + float(setting("ping_hold_most")), least))



## The set stood: its glass bound to its thing's face ([Glass]).
func stood(on: Dictionary) -> void:
	_glass_m = Glass.bind(on, String(setting("role")), String(setting("face")), texture())
	var rig: Variant = (on.get("rigs", {}) as Dictionary).get(String(setting("role")))
	_scope_mesh = (rig as Object).call("face", String(setting("face"))) if rig is Object else null
	var face: Variant = (rig as Object).call("face_part", String(setting("face"))) if rig is Object else null
	_curve = float(Glass.of_face(face).get("curve", 0.0))


## Its glass lit by the grid this frame ([method Format.grid], steady: a tube's glass takes the collapse without strobing).
func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if format == null:
		return
	var t := format.now()
	Glass.power(_glass_m, format.grid(t, false), format.grid_rising(t))


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"ping": "mark_ping", "moving": "mark_moving", "plane": "mark_plane", "gain": "mark_gain"}
const GAIN_REST := 3
const GAIN_BEAT := 0.6
## The radar's gain knob: its least and most, where it stands when the night begins; the hand reaching it, each step
## turned (a click), and the beat the voice waits after, as the sweep comes round.
const GAIN_LEAST := 1
const GAIN_MOST := 10
const GAIN_REACH := 0.25
const GAIN_STEP := 0.14
const MOVING := 0.7
const MOVING_LEN := 1.6
## The radar's ping: the voice's rest, and its ring's length. Its alarm as the target sets off: the voice's rest, and how
## long it sounds.
const PING := 1.2
const PING_LEN := 2.6
## Where a `gain:` mark turns the knob: its number, held to [constant GAIN_LEAST]-[constant GAIN_MOST]; -1 for no number.
static func gain_of(arg: String) -> int:
	var a := arg.strip_edges()
	return clampi(roundi(float(a)), GAIN_LEAST, GAIN_MOST) if a.is_valid_float() else -1
## How long the gain knob takes to turn from [param from] to [param to]: [constant GAIN_STEP] a step.
static func gain_turn(from: int, to: int) -> float:
	return GAIN_STEP * float(absi(to - from))
## A ping's words: `{place, bearing, range, travel, bad?}` - a comma inside the place kept (`the store, aisle seven`); after
## a bar, its bearing (degrees clockwise from the scope's top) and range (range rings from the desk), INF without (`bad` for
## a bar with no such numbers); a number after its place's last comma is taken off it (`travel`) and not read - where he
## sets off is a `moving` mark - so the parse can say so.
static func ping_of(arg: String) -> Dictionary:
	var place := arg.strip_edges()
	var out := {"bearing": INF, "range": INF, "travel": 0.0}
	if place.contains("|"):
		var m := ScriptWalk.rx("^\\s*(?:bearing\\s+)?(-?[0-9]+(?:\\.[0-9]+)?)\\s*,\\s*(?:range\\s+)?([0-9]+(?:\\.[0-9]+)?)\\s*$") \
			.search(place.get_slice("|", 1).to_lower())
		if m != null:
			out["bearing"] = fposmod(float(m.get_string(1)), 360.0)
			out["range"] = float(m.get_string(2))
		else:
			out["bad"] = true
		place = place.get_slice("|", 0).strip_edges()
	var cut := place.rfind(",")
	if cut >= 0:
		var m := ScriptWalk.rx("^\\s*([0-9]+(?:\\.[0-9]+)?)\\s*(?:s|secs?|seconds)?\\s*$").search(place.substr(cut + 1))
		if m != null:
			out["travel"] = float(m.get_string(1))
			place = place.substr(0, cut).strip_edges()
	out["place"] = place
	return out


## What a script has left this part as it is walked ([method ScriptWalk.of]).
class Marks extends RefCounted:
	var gain: int = GAIN_REST  # where the radar's gain knob stands
	var placed: Dictionary = {}  # the places a ping has given a bearing and range


static func walk_state(_c: ScriptWalk) -> Marks:
	return Marks.new()


## The `ping` mark ([ScriptWalk]).
static func mark_ping(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var m := c.of("radar") as Marks
	var stop := ping_of(arg)
	if float(stop["travel"]) > 0.0:
		c.warnings.append("ping: %s - seconds are not read; mark where he sets off with <!-- moving -->" % arg)
	if bool(stop.get("bad", false)):
		c.warnings.append("ping: %s - after the bar, a bearing in degrees and a range in rings: | 110, 2.9"
			% arg)
	var key := String(stop["place"]).to_lower()
	if float(stop["range"]) < INF:
		m.placed[key] = true
	elif not m.placed.has(key) and not m.placed.has(key.get_slice(",", 0).strip_edges()):
		c.warnings.append("ping: %s has no bearing and range (| 110, 2.9): laid out from its words"
			% String(stop["place"]))
		m.placed[key] = true
	c.act(at,
		{"kind": "ping", "place": String(stop["place"]), "bearing": float(stop["bearing"]),
		"range": float(stop["range"]), "jump": c.jump}, PING, PING_LEN)
	c.jump = false

## The `moving` mark ([ScriptWalk]).
static func mark_moving(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	# straight after a ping, in the same silence: he passes through it and goes on - no alarm, no wait
	var passing := not c.gap.is_empty() and int((c.gap.back() as Array)[1]) >= 0 \
		and String((c.actions[int((c.gap.back() as Array)[1])] as Dictionary)["kind"]) == "ping"
	c.act(at, {"kind": "moving", "passing": passing, "leave": MOVING * 0.5}, 0.0
		if passing else MOVING,
		MOVING_LEN)

## The `plane` mark ([ScriptWalk]).
static func mark_plane(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	c.act(at, {"kind": "plane"}, 0.0, 0.0)

## The `gain` mark ([ScriptWalk]).
static func mark_gain(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var m := c.of("radar") as Marks
	var to := gain_of(arg)
	if to < 0:
		c.warnings.append("gain: %s is no number from %d to %d" % [arg, GAIN_LEAST, GAIN_MOST])
		return
	var turned := GAIN_REACH + gain_turn(m.gain, to)
	c.act(at, {"kind": "gain", "from": m.gain, "to": to, "reach": GAIN_REACH,
		"turn": gain_turn(m.gain, to)}, turned + GAIN_BEAT, turned
		+ GAIN_BEAT)
	m.gain = to


## The scope at [param t].
func pose(t: float) -> void:
	show(swept.at(t))


## The script read ([method Format.part_took]): its rings and the night's seed.
func took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	begin(seed, float(parsed.get("rings", NAN)))


var _scope_mesh: MeshInstance3D = null    # its glass's mesh, and how it bulges (for what is hidden on it)
var _curve := 0.0


## The coordinates beside the blip, hidden on its glass while the grid lights it at [param t] ([CensorPart]).
func censored(t: float) -> Array:
	if _scope_mesh == null or format.grid(t) <= 0.0:
		return []
	var out: Array = []
	for r: Variant in redactions():
		(r as Dictionary)["glass"] = _scope_mesh
		(r as Dictionary)["curve"] = _curve
		out.append(r)
	return out


## The radar's range rings when the `desk:` block gives none (`rings:`): a ping's range is in rings, the scope's edge the
## last.
const SCOPE_RINGS := 4


## What the read says of the radar: how many rings its scope has, as the note's own block says (`rings`), else [constant
## SCOPE_RINGS].
static func read_out(c: ScriptWalk) -> Dictionary:
	var rings: Variant = c.block.get("rings", SCOPE_RINGS)
	return {"rings": maxf(float(rings), 1.0) if str(rings).is_valid_float() else float(SCOPE_RINGS)}


## The acts placed again ([method SpinePart.plan_after]): the tracks laid as the script and the show stand, what crosses
## over the world as it is heard the format's to say (its `overhead()`).
func planned() -> void:
	build(format.now(), format.asked("overhead", [], []))

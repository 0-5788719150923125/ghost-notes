extends FormatPart
class_name RadarPart

## RadarPart - a radar's scope over show time (next/formats_as_data.md): a target found at places and tracked between them, the
## sweep painting him a step further each round with a fading trail, aircraft crossing now and then, and with the gain knob turned
## up the clutter round him. A pure function of show time and the format's acts ([method Format.act_plan]): `ping` (`place`,
## `bearing`, `range`, `jump`), `moving` (`passing`, `leave`: seconds into it he sets off), `plane` and `gain` (`from`, `to`,
## `reach` and `turn`: seconds to the knob and to turn it). The format hands it the desk's seed and range rings ([method begin]),
## what crosses overhead as it is heard ([method build]), and asks it the scope's state ([method radar_at]) to draw and the
## knob's place ([method gain_at]); it draws its own glass ([method show], [method texture]) - the coordinates beside the blip
## drawn as written, for the format to hide ([method redactions]) - and plays its own sounds ([method sounds]).
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's radar).

const FIELDS := {
	"face": {"label": "Face", "type": "text", "default": "scope",
		"blurb": "Which face of its thing its glass is (its make's `face`)."},
	"ping_hold": {"label": "Ping held", "type": "number", "default": 12.0,
		"blurb": "How long a ping holds the eye at least (seconds from its ring), on to the end of the sentence said then."},
	"ping_hold_most": {"label": "Ping held most", "type": "number", "default": 16.0,
		"blurb": "The furthest a ping holds the eye for its sentence to end (seconds from its ring)."},
	"ping_linger": {"label": "Ping linger", "type": "number", "default": 4.0,
		"blurb": "How long the eye lingers after a ping's hold before it goes home (seconds): a still blip is not watched."},
	"moving_look": {"label": "Setting off", "type": "number", "default": 3.0,
		"blurb": "How long the eye stays on the radar at least as the target sets off (seconds)."},
	"moving_most": {"label": "Walk watched", "type": "number", "default": 12.0,
		"blurb": "The most the eye watches him walk to the ping where he arrives (seconds): a drive is a glance, never a stare."},
	"role": {"label": "Role", "type": "text", "default": "radar",
		"blurb": "What its thing plays in the set: where it is heard from ([method Format.where])."},
	"sweep": {"label": "Sweep", "type": "number", "default": 2.5,
		"blurb": "Seconds the sweep takes to go round once."},
	"trail": {"label": "Trail", "type": "whole", "default": 6,
		"blurb": "How many of the target's earlier paints fade behind him."},
	"paint_jitter": {"label": "Paint jitter", "type": "number", "default": 0.006,
		"blurb": "How far off where he is each paint lands, give or take (the scope's radius 1)."},
	"rings": {"label": "Range rings", "type": "number", "default": 4.0,
		"blurb": "The scope's range rings, its edge the last, where the format's words name none."},
	"plane_pass": {"label": "Plane crossing", "type": "number", "default": 70.0,
		"blurb": "Seconds an aircraft takes to drift from edge to edge."},
	"plane_every": {"label": "Plane every", "type": "number", "default": 900.0,
		"blurb": "Seconds between the aircraft that pass of their own accord (one somewhere in each stretch this long)."},
	"plane_in": {"label": "Plane in", "type": "number", "default": 0.4,
		"blurb": "Seconds after a `plane` act its aircraft comes over the glass's edge."},
	"plane_off": {"label": "Plane off middle", "type": "number", "default": 0.45,
		"blurb": "How far off the middle a `plane` act's aircraft's line may pass (the scope's radius 1), so it comes well in."},
	"track_pace": {"label": "Track pace", "type": "number", "default": 0.018,
		"blurb": "How far he goes on the scope a second of a walk given no numbers (its radius 1)."},
	"walk_word": {"label": "Walk a word", "type": "number", "default": 0.42,
		"blurb": "Seconds of walk each word said between a `moving` and its ping gives a place with no numbers."},
	"step_least": {"label": "Least step", "type": "number", "default": 0.05,
		"blurb": "The shortest step between two places with no numbers (the scope's radius 1)."},
	"step_most": {"label": "Most step", "type": "number", "default": 0.4,
		"blurb": "The longest step between two places with no numbers (the scope's radius 1)."},
	"step_bare": {"label": "Bare step", "type": "number", "default": 0.13,
		"blurb": "The step to a place with no numbers whose ping no `moving` set off for."},
	"step_off": {"label": "Comma step", "type": "number", "default": 0.04,
		"blurb": "How far a place's words after a comma put it off the place its head names."},
	"turn_most": {"label": "Most turn", "type": "number", "default": 0.7,
		"blurb": "How sharply a track laid out from words turns at each place, at most (radians)."},
	"track_edge": {"label": "Track reach", "type": "number", "default": 0.82,
		"blurb": "How far out a track laid out from words may reach (the scope's radius 1): made smaller to fit."},
	"leg_most": {"label": "Longest leg", "type": "number", "default": 14.0,
		"blurb": "The most seconds he walks to a ping no `moving` set off for."},
	"clutter_most": {"label": "Most clutter", "type": "whole", "default": 40,
		"blurb": "The most clutter blips the scope paints, with the gain at its most."},
	"clutter_curve": {"label": "Clutter curve", "type": "number", "default": 1.25,
		"blurb": "How sharply the clutter grows as the knob is turned up past its rest."},
	"clutter_building": {"label": "Clutter building", "type": "pair", "default": [0.4, 0.18],
		"blurb": "The building the clutter stands in round him, its width and depth (the scope's radius 1)."},
	"clutter_near": {"label": "Clutter nearest", "type": "number", "default": 0.022,
		"blurb": "How near him the nearest blip of clutter may stand."},
	"clutter_moving": {"label": "Clutter moving", "type": "whole", "default": 4,
		"blurb": "One blip in this many drifts as the rounds go by."},
	"clutter_drift": {"label": "Clutter drift", "type": "number", "default": 0.012,
		"blurb": "How far a drifting blip wanders."},
	"clutter_fade": {"label": "Clutter fade", "type": "number", "default": 4.0,
		"blurb": "Seconds a blip the knob no longer reaches takes to fade."},
	"clutter_jitter": {"label": "Clutter jitter", "type": "number", "default": 0.004,
		"blurb": "How far off where it stands each round paints a blip, give or take."},
	"chair_gain": {"label": "Chair from", "type": "whole", "default": 9,
		"blurb": "From this gain the scope paints whoever sits at the desk too, faint and unnamed."},
	"chair_at": {"label": "Chair at", "type": "pair", "default": [0.0, 0.04],
		"blurb": "Where the chair's own blip is on the scope, just off its middle."},
	"gain_rest": {"label": "Gain at rest", "type": "whole", "default": 3,
		"blurb": "Where the gain knob stands when the show begins: at or under it, no clutter."},
	"gain_most": {"label": "Gain most", "type": "whole", "default": 10,
		"blurb": "The knob's highest step: every blip of clutter painted."},
	"echo_after": {"label": "Echo after", "type": "number", "default": 0.36,
		"blurb": "Seconds after a ping's tone its echo is heard."},
}

## Its glass (px), its glow and its dark until [method set_ink] says otherwise, and the type it writes in.
const SIZE := Vector2i(512, 512)
const GLOW := Color(0.2706, 1.0, 0.3569)
const GLASS := Color(0.0085, 0.05, 0.017)
const FACE := "res://fonts/cards/CourierPrime-Bold.ttf"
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

var _ink := GLOW
var _glass_m: ShaderMaterial = null
var _glass := GLASS
var _font: Font
var _vp: SubViewport
var _face: _Scope
var _seed := 1
var _rings := 4.0
var _clutter: Array = []        # where the clutter stands round him, nearest first ([method clutter_of])
var _legs: Array = []           # the target's track: {i, place, from, to, t0 (he leaves), t1 (he arrives)}
var _leg_known := {}            # a bare ping's act -> the show time a plan first placed it
var _overhead: Array = []       # what crosses overhead as it is heard: {t0, t1, closest}
var _acts: Array = []
var _t0 := PackedFloat32Array()
var _sp := PackedFloat32Array()


func mount(_st: SubViewport) -> void:
	_font = load(FACE)
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	_face = _Scope.new(self)
	_vp.add_child(_face)


## Its glass (null before it is mounted).
func texture() -> Texture2D:
	return _vp.get_texture() if _vp != null else null


## Its glow drawn in [param glow] from here, on its glass tinted with it ([method Glass.tinted]): drawn again where either
## changed.
func set_ink(glow: Color) -> void:
	var glass := Glass.tinted(GLASS, GLOW, glow)
	if glow == _ink and glass == _glass:
		return
	_ink = glow
	_glass = glass
	_redraw()


## Its glass drawn as [param st] ([method radar_at]) has it, only when that changed.
func show(st: Dictionary) -> void:
	if _face == null or st == _face.state:
		return
	_face.state = st
	_redraw()


func _redraw() -> void:
	if _face != null:
		_face.queue_redraw()
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## The scope for desk number [param seed] with [param rings] range rings (the format's words', else its setting): the clutter
## laid out again and every ping's leg forgotten.
func begin(seed: int, rings := NAN) -> void:
	reseed(seed)
	_rings = rings if not is_nan(rings) else float(setting("rings"))
	_leg_known = {}


## The desk drawn again as number [param seed]: its clutter and its aircraft, never when anything happens.
func reseed(seed: int) -> void:
	_seed = seed
	_clutter = clutter_of(seed)


## The track made again from the format's acts as they are placed now ([method Format.act_plan]), at show time [param now] (a ping
## placed for the first time before its `moving` was known sets off no earlier); [param overhead] what crosses overhead as it is
## heard (`{t0, t1, closest}`: closest the seconds in it is nearest).
func build(now: float, overhead: Array = []) -> void:
	var plan := format.act_plan() if format != null else {}
	_acts = plan.get("acts", [])
	_t0 = plan.get("t0", PackedFloat32Array())
	_sp = plan.get("sp", PackedFloat32Array())
	_overhead = overhead
	_index()
	_build_track(now)
	_take_legs()


## The acts, the legs and what crosses overhead as a frame reads them ([method build]): each act's kind, its length, a gain's
## steps and its reach and turn; each leg's act, place, ends and times; each crossing's times.
enum Act { OTHER, PLANE, GAIN }
var _ix_kind := PackedByteArray()
var _ix_len := PackedFloat64Array()
var _ix_from := PackedInt32Array()
var _ix_to := PackedInt32Array()
var _ix_reach := PackedFloat64Array()
var _ix_turn := PackedFloat64Array()
var _lg_i := PackedInt32Array()
var _lg_place := PackedStringArray()
var _lg_from := PackedVector2Array()
var _lg_to := PackedVector2Array()
var _lg_t0 := PackedFloat64Array()
var _lg_t1 := PackedFloat64Array()
var _ov_t0 := PackedFloat64Array()
var _ov_t1 := PackedFloat64Array()
var _ov_closest := PackedFloat64Array()


func _index() -> void:
	var n := _acts.size()
	_ix_kind.resize(n)
	_ix_len.resize(n)
	_ix_from.resize(n)
	_ix_to.resize(n)
	_ix_reach.resize(n)
	_ix_turn.resize(n)
	for i in n:
		var a: Dictionary = _acts[i]
		var kind := Act.OTHER
		match String(a["kind"]):
			"plane": kind = Act.PLANE
			"gain": kind = Act.GAIN
		_ix_kind[i] = kind
		_ix_len[i] = float(a.get("len", 0.0))
		_ix_from[i] = int(a["from"]) if kind == Act.GAIN else 0
		_ix_to[i] = int(a["to"]) if kind == Act.GAIN else 0
		_ix_reach[i] = float(a.get("reach", 0.0)) if kind == Act.GAIN else 0.0
		_ix_turn[i] = float(a.get("turn", 0.0)) if kind == Act.GAIN else 0.0
	_ov_t0.clear()
	_ov_t1.clear()
	_ov_closest.clear()
	for o: Variant in _overhead:
		_ov_t0.append(float((o as Dictionary)["t0"]))
		_ov_t1.append(float((o as Dictionary)["t1"]))
		_ov_closest.append(float((o as Dictionary)["closest"]))


func _take_legs() -> void:
	var n := _legs.size()
	_lg_i.resize(n)
	_lg_place.resize(n)
	_lg_from.resize(n)
	_lg_to.resize(n)
	_lg_t0.resize(n)
	_lg_t1.resize(n)
	for k in n:
		var l: Dictionary = _legs[k]
		_lg_i[k] = int(l["i"])
		_lg_place[k] = String(l["place"])
		_lg_from[k] = l["from"]
		_lg_to[k] = l["to"]
		_lg_t0[k] = float(l["t0"])
		_lg_t1[k] = float(l["t1"])


## Its settings as a frame reads them, taken again where the settings are another (`sweep` to `chair_at`, [constant FIELDS]).
var _settings_seen: Variant = null
var _sweep := 0.0
var _trail := 0
var _jitter := 0.0
var _plane_pass := 0.0
var _plane_every := 0.0
var _plane_off := 0.0
var _plane_in := 0.0
var _chair_gain := 0
var _gain_rest := 0
var _gain_rest_at := 0.0
var _gain_most := 0
var _clutter_most := 0
var _clutter_curve := 0.0
var _clutter_moving := 0
var _clutter_drift := 0.0
var _clutter_fade := 0.0
var _clutter_jitter := 0.0
var _chair_at := Vector2.ZERO


func _settings() -> void:
	if not is_same(settings, _settings_seen):
		_take_settings()


func _take_settings() -> void:
	_settings_seen = settings
	_sweep = float(setting("sweep"))
	_trail = int(setting("trail"))
	_jitter = float(setting("paint_jitter"))
	_plane_pass = float(setting("plane_pass"))
	_plane_every = float(setting("plane_every"))
	_plane_off = float(setting("plane_off"))
	_plane_in = float(setting("plane_in"))
	_chair_gain = int(setting("chair_gain"))
	_gain_rest = int(setting("gain_rest"))
	_gain_rest_at = float(setting("gain_rest"))
	_gain_most = int(setting("gain_most"))
	_clutter_most = int(setting("clutter_most"))
	_clutter_curve = float(setting("clutter_curve"))
	_clutter_moving = int(setting("clutter_moving"))
	_clutter_drift = float(setting("clutter_drift"))
	_clutter_fade = float(setting("clutter_fade"))
	_clutter_jitter = float(setting("clutter_jitter"))
	_chair_at = vec2("chair_at")


func settings_changed() -> void:
	_settings_seen = null


## The target's track: each ping's place a spot laid out from the acts alone ([method track_of]), and a leg to it under the voice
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
	var spots := track_of(stops, _rings)
	_legs = []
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
		_legs.append({"i": i, "place": String((stops[k] as Dictionary)["place"]), "from": spots[maxi(k - 1, 0)],
			"to": spots[k], "t0": leave, "t1": t0})
		if t0 < INF:
			arrived = t0


## The track's legs ([method build]), in order: `{i, place, from, to, t0, t1}`.
func legs() -> Array:
	return _legs


## Where the target is on the scope at [param t] - between two places on a leg, eased - or Vector2(INF, INF) before the radar has
## found him.
func target_at(t: float) -> Vector2:
	var at := Vector2(INF, INF)
	for k in _lg_t0.size():
		var t0 := _lg_t0[k]
		var t1 := _lg_t1[k]
		if t0 > t:
			break
		if t >= t1:
			at = _lg_to[k]
			continue
		var u := clampf((t - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
		return _lg_from[k].lerp(_lg_to[k], u * u * (3.0 - 2.0 * u))
	return at


## When the sweep passes the target between [param t0] and [param t1]: once a round, where he is as it comes round.
func passes(t0: float, t1: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if t1 == INF or t0 == INF:
		return out
	var sweep := float(setting("sweep"))
	for n in range(int(floor(t0 / sweep)), int(ceil(t1 / sweep)) + 1):
		var p := target_at(float(n) * sweep)
		if p.x == INF:
			p = target_at(float(n + 1) * sweep)
		if p.x == INF:
			continue
		var swept := (float(n) + fposmod(p.angle() + PI * 0.5, TAU) / TAU) * sweep
		if swept >= t0 and swept <= t1 and target_at(swept).x < INF:
			out.append(swept)
	return out


## The sweep's angle at [param t] (radians, the scope's top -PI/2).
func sweep_at(t: float) -> float:
	_settings()
	return fposmod(t / _sweep, 1.0) * TAU - PI * 0.5


## The radar at [param t]: the sweep's clock and angle (`t`, `sweep`); the target as the sweep paints him (where he was as it last
## passed, the paints before it fading behind, a step apart where he is moving), with the place he last came to and its ping's
## ring (`blip`, `ping`, `trail`); the aircraft drifting across it and what crosses overhead while it is heard (`planes`); the
## range rings; with the gain past its rest, the clutter round him ([method clutter_at]).
func radar_at(t: float) -> Dictionary:
	_settings()
	var sweep_secs := _sweep
	var trail_n := _trail
	var jitter := _jitter
	var called: Array = []
	for i in _acts.size():
		if _t0[i] > t or _t0[i] == INF:
			continue
		if _ix_kind[i] == Act.PLANE:
			var mark := plane_of(i, t)
			if not mark.is_empty():
				called.append(mark)
	var st := {"t": t}
	var sweep := sweep_at(t)
	var now := target_at(t)
	if now.x < INF:
		var swept := t - fposmod(sweep - now.angle(), TAU) / TAU * sweep_secs
		var then := target_at(swept)
		if then.x < INF:
			swept = t - fposmod(sweep - then.angle(), TAU) / TAU * sweep_secs
		var paints: Array = []
		for k in trail_n + 1:
			var tk := swept - float(k) * sweep_secs
			var pk := target_at(tk)
			if pk.x == INF:
				break
			var n := int(floor(tk / sweep_secs))
			pk += Vector2(_unit(_seed + 43, n) - 0.5, _unit(_seed + 47, n) - 0.5) * 2.0 * jitter
			paints.append(pk)
		var came := -1
		for k in _lg_t1.size():
			if _lg_t1[k] <= t:
				came = k
		if not paints.is_empty() and came >= 0:
			st["blip"] = {"at": paints[0], "label": _lg_place[came].to_upper(), "since": t - _lg_t1[came]}
			st["ping"] = t - _lg_t1[came]
			st["ping_len"] = _ix_len[_lg_i[came]]
			var trail: Array = []
			for k in range(1, paints.size()):
				trail.append({"at": paints[k], "age": float(k), "fade": 1.0 - float(k) / float(trail_n + 1)})
			st["trail"] = trail
	var planes: Array = []
	var pass_secs := _plane_pass
	var every := _plane_every
	var k0 := int(floor((t - pass_secs) / every))
	for k in range(maxi(k0, 0), int(floor(t / every)) + 1):
		var start := float(k) * every + _unit(_seed + 31, k) * every * 0.5
		var u := (t - start) / pass_secs
		if u < 0.0 or u > 1.0:
			continue
		var ang := _unit(_seed + 37, k) * TAU
		var off := (_unit(_seed + 41, k) - 0.5) * 1.2
		var d := Vector2.from_angle(ang)
		planes.append({"at": d * lerpf(-1.05, 1.05, u) + d.orthogonal() * off, "heading": ang})
	for k in _ov_t0.size():
		if t >= _ov_t0[k] and t < _ov_t1[k]:
			# overhead as it is heard nearest; on past the glass's edge while its tail is heard
			var u := (t - _ov_t0[k]) / (2.0 * _ov_closest[k])
			planes.append({"at": Vector2(lerpf(-1.0, 1.0, u), 0.06), "heading": 0.0})
	planes.append_array(called)
	st["planes"] = planes
	st["rings"] = roundi(_rings)
	var clutter := clutter_at(t)
	if not clutter.is_empty():
		st["clutter"] = clutter
	var shown := snappedf(t, 1.0 / 30.0)
	st["t"] = shown
	st["sweep"] = sweep_at(shown)
	return st


## The gain knob at [param t]: where it stands (`gain_rest` when the show begins), turned steadily from step to step while a
## `gain` act turns it.
func gain_at(t: float) -> float:
	_settings()
	var level := _gain_rest_at
	for i in _acts.size():
		if _ix_kind[i] != Act.GAIN or _t0[i] > t or _t0[i] == INF:
			continue
		var start := _t0[i] + _ix_reach[i] / _sp[i]
		var turn := _ix_turn[i] / _sp[i]
		level = lerpf(float(_ix_from[i]), float(_ix_to[i]), clampf((t - start) / maxf(turn, 0.001), 0.0, 1.0))
	return level


## What it feeds its thing at [param t]: where its gain knob stands (`gain`).
func feeds(t: float) -> Dictionary:
	return {String(setting("role")): {"gain": gain_at(t)}}


## When gain act [param i] turns the knob onto step [param d]: its click.
func step_at(i: int, d: int) -> float:
	var from := _ix_from[i]
	var to := _ix_to[i]
	var start := _t0[i] + _ix_reach[i] / _sp[i]
	if to == from:
		return start
	return start + _ix_turn[i] / _sp[i] * float(d - from) / float(to - from)


## How many clutter blips the scope paints with its gain at [param level]: none at its rest or under, all `clutter_most` at its
## most.
func clutter_n(level: int) -> int:
	_settings()
	var rest := _gain_rest
	var u := clampf(float(level - rest) / float(maxi(_gain_most - rest, 1)), 0.0, 1.0)
	return roundi(float(_clutter_most) * pow(u, _clutter_curve))


## Where the clutter stands round him on desk number [param seed]: offsets on the scope, nearest him first (the rooms of one
## building turned its own way, with him in it off its middle), so each step the knob is turned up paints the next nearest. The
## same every time.
func clutter_of(seed: int) -> Array:
	var building := vec2("clutter_building")
	var nearest := float(setting("clutter_near"))
	var turn := _unit(seed + 51, 0) * PI
	var off := (Vector2(_unit(seed + 53, 0), _unit(seed + 53, 1)) - Vector2(0.5, 0.5)) * building * 0.6
	var out: Array = []
	for k in int(setting("clutter_most")):
		var p := (Vector2(_unit(seed + 55, k), _unit(seed + 57, k)) - Vector2(0.5, 0.5)) * building
		var at := (p + off).rotated(turn)
		if at.length() < nearest:
			at = (at if at.length() > 1e-4 else Vector2.RIGHT).normalized() * nearest
		out.append(at)
	out.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.length() < y.length())
	return out


## Where act [param i]'s aircraft (a `plane` act) is at [param t], `{at, heading}` as the ones passing now and then: on a line
## across the glass drawn from the seed, on its edge `plane_in` after the act, at the pace they cross; {} once it is gone.
func plane_of(i: int, t: float) -> Dictionary:
	_settings()
	var off_most := _plane_off
	var ang := _unit(_seed + 43, i) * TAU
	var off := (_unit(_seed + 47, i) * 2.0 - 1.0) * off_most
	var d := Vector2.from_angle(ang)
	# along its line, the glass's edge is where its distance from the middle comes to 1
	var edge := -sqrt(1.0 - off * off)
	var u := (edge + 1.05) / 2.1 + (t - _t0[i] - _plane_in) / _plane_pass
	if u > 1.0:
		return {}
	return {"at": d * lerpf(-1.05, 1.05, u) + d.orthogonal() * off, "heading": ang}


## The clutter on the scope at [param t]: `[{at, fade, chair?}]` - each blip the gain reaches, round where the target was when the
## knob was turned up past its rest, and from `chair_gain` the chair's own (`chair: true`); each painted once the sweep has passed
## it since the knob reached it and a little off where it was each round (the few who move drift); a blip the knob no longer
## reaches fades over a sweep or two and is never painted again.
func clutter_at(t: float) -> Array:
	const CHAIR := -1                    # the chair's key among the blips
	_settings()
	var chair_gain := _chair_gain
	var on := {}                         # a blip -> when the knob reached it
	var off := {}                        # ...and when it no longer did
	var mid := Vector2.ZERO
	var n := 0
	var seated := false                  # the chair painted at the knob's last step
	for i in _acts.size():
		if _ix_kind[i] != Act.GAIN or _t0[i] > t or _t0[i] == INF:
			continue
		var from := _ix_from[i]
		var to := _ix_to[i]
		if n == 0 and clutter_n(to) > 0:
			var here := target_at(_t0[i])
			mid = here if here.x < INF else Vector2.ZERO
		var d := from
		while d != to:
			d += signi(to - from)
			var at := step_at(i, d)
			if at > t:
				break
			var m := clutter_n(d)
			for k in range(n, m):
				on[k] = at
				off.erase(k)
			for k in range(m, n):
				off[k] = at
			n = m
			if (d >= chair_gain) != seated:
				seated = d >= chair_gain
				if seated:
					on[CHAIR] = at
					off.erase(CHAIR)
				else:
					off[CHAIR] = at
	var out: Array = []
	var sweep_secs := _sweep
	var sweep := sweep_at(t)
	var most := _clutter_most
	var moving := _clutter_moving
	var drift := _clutter_drift
	var fade_secs := _clutter_fade
	var jitter := _clutter_jitter
	var chair_at := _chair_at
	for key: Variant in on:
		var k := int(key)
		var fade := 1.0 - clampf((t - float(off[k])) / fade_secs, 0.0, 1.0) if off.has(k) else 1.0
		if fade <= 0.0:
			continue
		var at: Vector2 = chair_at if k == CHAIR else mid + (_clutter[k] as Vector2)
		if k % moving == 1:
			var w := TAU / lerpf(50.0, 110.0, _unit(_seed + 63, k))
			at += Vector2(sin(t * w + _unit(_seed + 65, k) * TAU), sin(t * w * 0.7 + _unit(_seed + 67, k) * TAU)) * drift
		var swept := t - fposmod(sweep - at.angle(), TAU) / TAU * sweep_secs
		if swept < float(on[k]):
			continue
		var rnd := int(floor(swept / sweep_secs)) * most + maxi(k, 0)
		var s := _seed + (73 if k == CHAIR else 69)
		at += (Vector2(_unit(s, rnd), _unit(s + 2, rnd)) - Vector2(0.5, 0.5)) * 2.0 * jitter
		var blip := {"at": at, "fade": fade}
		if k == CHAIR:
			blip["chair"] = true
		out.append(blip)
	return out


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
				for leg: Variant in _legs:
					if int((leg as Dictionary)["i"]) == i and float(leg["t0"]) < t:
						for swept in passes(maxf(float(leg["t0"]), 0.0), t):
							out.append({"t": swept, "what": "tick", "at": at})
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
					out.append({"t": step_at(i, d), "what": "detent", "at": at})
	return out


## Where each ping's place is on the scope (its middle the desk, its edge 1), from the acts alone - [param stops] `[{place, words,
## bearing?, range?}]` in order. A place given a bearing and a range is where a radar reports it: the bearing clockwise from the
## scope's top, the range in [param rings] range rings out from the desk ([method scope_at]); named again bare, it is that same
## spot, and one whose head (before a comma) was placed is a little off it. A place given no numbers is laid out from the words:
## the first its own spot ([method place_on_scope]); each after it a step on from the last, as long as the walk its words give it
## (`track_pace` a second, `walk_word` seconds a word said between its `moving` and its ping; `step_bare` for a ping with none),
## turning at most `turn_most` from the way he was going (a compass word sets the way: north is up). A track with no numbers at
## all is then centered on the scope, made smaller only if it would run off it. Nothing is to scale.
func track_of(stops: Array, rings := 4.0) -> Array:
	var out: Array = []
	var seen := {}
	var way := 0.0
	var fixed := false
	for k in stops.size():
		var stop: Dictionary = stops[k]
		var place := String(stop["place"]).strip_edges()
		var key := place.to_lower()
		var head := key.get_slice(",", 0).strip_edges()
		var rng := float(stop.get("range", INF))
		var at: Vector2
		if rng < INF:
			at = scope_at(float(stop.get("bearing", 0.0)), rng, rings)
			fixed = true
			seen[key] = at
		elif seen.has(key):
			at = seen[key]
		elif key != head and seen.has(head):
			at = (seen[head] as Vector2) + Vector2.from_angle(_unit(key.hash(), 3) * TAU) * float(setting("step_off"))
		elif out.is_empty():
			at = place_on_scope(place)
			way = _unit(key.hash(), 4) * TAU
		else:
			var prev: Vector2 = out.back()
			var words := int(stop.get("words", 0))
			var step := clampf(float(words) * float(setting("walk_word")) * float(setting("track_pace")),
				float(setting("step_least")), float(setting("step_most"))) if words > 0 else float(setting("step_bare"))
			var compass := compass_of(key)
			way = compass if not is_nan(compass) else way + (_unit(key.hash(), 5) - 0.5) * 2.0 * float(setting("turn_most"))
			at = prev + Vector2.from_angle(way) * step
		if not out.is_empty() and ((out.back() as Vector2) - at).length() > 1e-4:
			way = (at - (out.back() as Vector2)).angle()
		if not seen.has(key):
			seen[key] = at
		if not seen.has(head):
			seen[head] = at
		out.append(at)
	# a track laid out from words alone: its middle at the scope's, made smaller only where it would run off, keeping its shape
	# and its compass
	if out.is_empty() or fixed:
		return out
	var box := Rect2(out[0], Vector2.ZERO)
	for p: Variant in out:
		box = box.expand(p)
	var mid := box.get_center()
	var reach := 0.0
	for p: Variant in out:
		reach = maxf(reach, ((p as Vector2) - mid).length())
	var fit := minf(1.0, float(setting("track_edge")) / reach) if reach > 0.0 else 1.0
	for k in out.size():
		out[k] = ((out[k] as Vector2) - mid) * fit
	return out


## Where a contact at [param bearing] (degrees clockwise from the scope's top) and [param range] (range rings out from the desk,
## of [param rings]) is on the scope: its middle the desk, its edge 1.
static func scope_at(bearing: float, range: float, rings: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(bearing) - PI * 0.5) * clampf(range / maxf(rings, 1.0), 0.0, 1.0)


## The way a compass word in [param words] points on the scope (radians, north up), NAN for none.
static func compass_of(words: String) -> float:
	for w in words.to_lower().split(" ", false):
		match w.strip_edges().trim_suffix(","):
			"north", "northward", "northbound":
				return -PI * 0.5
			"south", "southward", "southbound":
				return PI * 0.5
			"east", "eastward", "eastbound":
				return 0.0
			"west", "westward", "westbound":
				return PI
	return NAN


## Where a place is on the scope (its middle the desk, its edge 1): from the place's words, the same every time - its first clause
## the spot, what follows a little off it. Nothing is to scale.
static func place_on_scope(place: String) -> Vector2:
	var head := place.get_slice(",", 0).strip_edges().to_lower()
	var a := _unit(head.hash(), 1) * TAU
	var r := lerpf(0.22, 0.82, _unit(head.hash(), 2))
	var at := Vector2.from_angle(a) * r
	if place.contains(","):
		var tail := place.get_slice(",", 1).strip_edges().to_lower()
		at += Vector2.from_angle(_unit(tail.hash(), 3) * TAU) * 0.06
	return at


## A number from 0 to 1 for [param seed] and [param k], the same every time.
static func _unit(seed: int, k: int) -> float:
	return float(absi(hash([seed, k])) % 100003) / 100003.0


## Where the coordinates beside the blip lie on the radar shown now: `{rect, key, line, size}` for each line (px, as [method
## redactions]; its key the same however they change, so one box follows them).
func redactions() -> Array:
	var blip: Dictionary = _face.state.get("blip", {}) if _face != null else {}
	if blip.is_empty():
		return []
	var size := Vector2(SIZE)
	var out: Array = []
	var k := 0
	for l: Variant in _tag(blip["at"] as Vector2, size * 0.5, size.x * 0.47, String(blip.get("label", ""))):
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


## The radar: dark green glass, its range rings and cross, the sweep going round with its glow fading behind it, the desk
## at its middle; the target's blip, lit as the sweep passes and fading after, his coordinates written small beside it (hidden
## over the frame, [method redactions]) and the place they come to held in the readout at its foot; the places
## before it fading out; a ping's ring opening out from the blip; an aircraft's small mark drifting across now
## and then; and with the gain turned up, clutter round him, smaller and dimmer, with no name (at the top of the knob one
## on the desk itself, the chair's). Only the glass shows marks: an aircraft comes in from past its edge and leaves past it.
func _draw(c: CanvasItem, st: Dictionary) -> void:
	var size := Vector2(SIZE)
	var mid := size * 0.5
	var rad := size.x * 0.47
	c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0))
	c.draw_circle(mid, rad, _glass)
	var sweep := float(st.get("sweep", -PI * 0.5))
	for k in 48:
		var a0 := sweep - float(k + 1) * 0.035
		var a1 := sweep - float(k) * 0.035
		var al := 0.32 * pow(1.0 - float(k) / 48.0, 2.0)
		c.draw_colored_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a0) * rad, mid + Vector2.from_angle(a1) * rad]),
			Color(_ink, al))
	var rings := clampi(int(st.get("rings", roundi(float(setting("rings"))))), 1, 12)
	for k in rings:
		c.draw_arc(mid, rad * float(k + 1) / float(rings), 0.0, TAU, 96, Color(_ink, 0.28), 1.6, true)
	c.draw_line(mid - Vector2(rad, 0), mid + Vector2(rad, 0), Color(_ink, 0.18), 1.2)
	c.draw_line(mid - Vector2(0, rad), mid + Vector2(0, rad), Color(_ink, 0.18), 1.2)
	for k in 36:
		var a := float(k) / 36.0 * TAU
		var inner := 0.95 if k % 3 == 0 else 0.975
		c.draw_line(mid + Vector2.from_angle(a) * rad * inner, mid + Vector2.from_angle(a) * rad, Color(_ink, 0.4), 1.4)
	c.draw_line(mid, mid + Vector2.from_angle(sweep) * rad, Color(_ink, 0.95), 2.6, true)
	c.draw_rect(Rect2(mid - Vector2(4, 4), Vector2(8, 8)), Color(_ink, 0.9))
	for p: Variant in st.get("planes", []):
		var pd: Dictionary = p
		var at := mid + (pd["at"] as Vector2) * rad
		var hd := Vector2.from_angle(float(pd.get("heading", 0.0)))
		var lit := _lit(at - mid, sweep)
		c.draw_colored_polygon(PackedVector2Array([at + hd * 7.0, at - hd * 5.0 + hd.orthogonal() * 4.5, at - hd * 2.5, at - hd
			* 5.0 - hd.orthogonal() * 4.5]),
			Color(_ink, 0.35 + 0.6 * lit))
	for cl: Variant in st.get("clutter", []):
		var cd: Dictionary = cl
		var at := mid + (cd["at"] as Vector2) * rad
		c.draw_circle(at, 3.3, Color(_ink, float(cd["fade"]) * (0.18 + 0.5 * _lit(at - mid, sweep))))
	for tr: Variant in st.get("trail", []):
		var td: Dictionary = tr
		var at := mid + (td["at"] as Vector2) * rad
		c.draw_circle(at, 3.6, Color(_ink, 0.55 * clampf(float(td.get("fade", 1.0 - float(td["age"]) / 4.0)), 0.0, 1.0)))
	var blip: Dictionary = st.get("blip", {})
	if not blip.is_empty():
		var at := mid + (blip["at"] as Vector2) * rad
		var lit := _lit(at - mid, sweep)
		var since := float(blip.get("since", 99.0))
		var fresh := clampf(1.0 - since / 1.2, 0.0, 1.0)
		c.draw_circle(at, 7.0 + 4.0 * fresh, Color(_ink, 0.25 + 0.4 * lit))
		c.draw_circle(at, 4.5, Color(_ink.lightened(0.4), 0.55 + 0.45 * maxf(lit, fresh)))
		for l: Variant in _tag(blip["at"] as Vector2, mid, rad, String(blip.get("label", ""))):
			c.draw_string(_font, l["base"], String(l["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_FONT, Color(_ink, 0.85))
		var ping := float(st.get("ping", -1.0))
		if ping >= 0.0 and ping < float(st.get("ping_len", 0.0)):
			var u := ping / float(st["ping_len"])
			for k in 2:
				var uu := clampf(u - float(k) * 0.18, 0.0, 1.0)
				if uu > 0.0:
					c.draw_arc(at, 8.0 + uu * rad * 0.55, 0.0, TAU, 72, Color(_ink, 0.85 * (1.0 - uu)), 2.2, true)
		var place := String(blip.get("label", ""))
		if not place.is_empty():
			var ro := _readout(place, mid, rad)
			c.draw_rect(ro["rect"], Color(_glass, 0.92))
			c.draw_rect(ro["rect"], Color(_ink, 0.35), false, 1.2)
			for l: Variant in ro["lines"]:
				c.draw_string(_font, l["base"], String(l["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, RADAR_FONT,
					Color(_ink, 0.7 + 0.3 * fresh))
	# the black round the glass goes on last, out to the corners: a mark past the glass's edge (a plane coming in or going,
	# clutter, a ping's ring, the coordinates) is never seen over it
	var far := mid.length() + 2.0
	c.draw_arc(mid, (rad + far) * 0.5, 0.0, TAU, 128, Color(0.0, 0.0, 0.0), far - rad)
	c.draw_arc(mid, rad, 0.0, TAU, 128, Color(0.0, 0.0, 0.0), 8.0, true)


## How lit a mark at [param at] (from the middle) still is: the sweep passed it, and its phosphor fades behind.
static func _lit(at: Vector2, sweep: float) -> float:
	var behind := fposmod(sweep - at.angle(), TAU)
	return exp(-behind / 1.6)


## Its glass, drawn by the radar.
class _Scope extends Node2D:
	var radar: RadarPart
	var state := {}

	func _init(r: RadarPart) -> void:
		radar = r

	func _draw() -> void:
		radar._draw(self, state)


## When the eye turns to the radar for act [param i] ([method Format.part_looks]): a ping held a while, to the end of a sentence,
## then let go of quickly; the target setting off, watched while he walks (to the ping where he arrives, `moving_most` at most;
## passing through a place on the way, nothing); the knob turned, held as a look holds until something else is active.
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
		"ping":
			return [{"t0": t, "t1": e + 0.5, "hold": _ping_hold(i, t, e), "spot": spot.call("radar", 0.0),
				"linger": float(setting("ping_linger"))}]
		"moving":
			if bool(a.get("passing", false)):
				return []
			var arrive := t + float(setting("moving_look"))
			for k in range(i + 1, acts.size()):
				if String((acts[k] as Dictionary)["kind"]) == "ping":
					if t0s[k] < INF:
						arrive = maxf(arrive, t0s[k])
					break
			return [{"t0": t, "t1": minf(arrive, t + float(setting("moving_most"))), "spot": spot.call("radar", 0.0)}]
		"gain":
			return [{"t0": t, "t1": INF, "spot": spot.call("radar", 0.0), "sticky": true}]
	return []


## How long the ping at [param t] (its ring over at [param e]) holds the radar: `ping_hold`, on to the end of the sentence being
## said then if it ends by `ping_hold_most`, never before its ring is over.
func _ping_hold(i: int, t: float, e: float) -> float:
	var least := maxf(t + float(setting("ping_hold")), e + 0.5)
	var most := maxf(t + float(setting("ping_hold_most")), least)
	var ends := _ends()
	for si in range(int((_acts[i] as Dictionary)["after"]), ends.size()):
		var w := _said_end(si)
		if w == INF or w > most:
			break
		if w >= least and ends[si] == 1:
			return w + 0.3
	return least


## The words heard so far and which of them end a sentence ([method Format.words_followed]).
func _said_end(si: int) -> float:
	var f: ReadingFollower = format.words_followed().get("follower") if format != null else null
	return INF if f == null or si < 0 or si >= f.said1.size() or f.said1[si] == ReadingFollower.NO_TIME else f.said1[si]


func _ends() -> PackedByteArray:
	return format.words_followed().get("ends", PackedByteArray()) if format != null else PackedByteArray()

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
	show(radar_at(t))


## The script read ([method Format.part_took]): its rings and the night's seed.
func took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	begin(seed, float(parsed.get("rings", NAN)))

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the radar, for a ping, its gain turned, or one
## moving (not one passing through).
func look_key(a: Dictionary) -> String:
	match String(a["kind"]):
		"ping", "gain":
			return "radar"
		"moving":
			return "" if bool(a.get("passing", false)) else "radar"
	return ""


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

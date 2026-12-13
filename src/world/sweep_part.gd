extends FormatPart
class_name SweepPart

## SweepPart - a round scope over show time ([Swept], data/sweeps/): a contact found at places and tracked between them, what
## crosses the scope, and its gain turned. Worked from the show time and the format's acts alone ([method Format.act_plan]):
## `ping` (found: `place`, `bearing`, `range`, `jump`), `moving` (setting off: `passing`, `leave` seconds into it), `plane` (a
## crossing called) and `gain` (`from`, `to`, `reach` and `turn`: seconds to the knob and to turn it). What it looks like, how
## it is lettered, what it is heard doing and how long its acts take are the sweep's row. It draws its own glass ([method show],
## [method texture]) - the coordinates beside the contact as written, for the format to hide ([method redactions]).
##
## Test: tests/world/swept_unit.gd (a boat's sonar), tests/legacy/bespoke/dispatch_check.gd (a desk's radar).

## Seconds a contact newly found is the brighter for it.
const FRESH := 1.2
const FIELDS := {
	"ink": {"label": "Glow", "type": "map", "fields": MakeDress.TOLD, "default": {},
		"blurb": "The color of what a note keeps that it glows in, its glass going with it (none: its face's own)."},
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
	"moving_most": {"label": "Way watched", "type": "seconds", "default": 12.0,
		"blurb": "The most the eye watches it go to the ping where it arrives: a long way is a glance, never a stare."},
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "radar",
		"blurb": "What its thing plays in the set: where it is heard from ([method Format.where]), its knob fed `gain`."},
	"leg_most": {"label": "Longest leg", "type": "seconds", "default": 14.0,
		"blurb": "The most seconds it takes to a ping no `moving` set off for."},
	"rings": {"label": "Range rings", "type": "count", "default": 4.0,
		"blurb": "The scope's range rings, its edge the last, where the script names none."},
}

var swept := Swept.new(Data.read("sweeps", String(FIELDS["sweeps"]["default"])))
var _glass: ShaderMaterial = null
var _mesh: MeshInstance3D = null    # its glass's mesh, and how it bulges (for what is hidden on it)
var _curve := 0.0
var _scope: Faces.Shown
var _dark := Color.BLACK        # its face's own glass
var _shown: Swept.Shown         # the scope drawn now
var _beside: Array[Callout.Line] = []  # ...and the coordinates on it
var _leg_known := {}            # a bare ping's act -> the show time a plan first placed it
var _acts: Array = []
var _t0 := PackedFloat32Array()
var _sp := PackedFloat32Array()
var _turn_of := {}              # a gain act -> its turn


func mount(_st: SubViewport) -> void:
	if String(setting("sweeps")) != String(FIELDS["sweeps"]["default"]):
		swept = Swept.new(Data.read("sweeps", String(setting("sweeps"))))
	_scope = Faces.shown(self, Data.read("faces", swept.glass.face))
	_scope.fill({"type": swept.glass.words.size, "held_type": swept.glass.words.held_size})
	_dark = Color.html(String(_scope.holds("glass")))


## Its glass (null before it is mounted).
func texture() -> Texture2D:
	return _scope.texture() if _scope != null else null


## What a note keeps of the set's things handed on ([LaidTopPart]): its glow in the color it reads of them (`ink`).
func took_makes(makes: Dictionary) -> void:
	var row: Dictionary = setting("ink")
	if not row.is_empty() and _scope != null:
		set_ink(Color.html(String(MakeDress.told(row, makes))), MakeDress.going_with(_dark, row, makes))


## Its glow drawn in [param glow] from here, on glass [param dark].
func set_ink(glow: Color, dark: Color) -> void:
	if _scope != null:
		_scope.fill({"ink": "#" + glow.to_html(), "glass": "#" + dark.to_html()})


## Its glass drawn as [param st] has it, only where that changed. The coordinates beside the contact and the name of its place
## are laid out here, as what hides them reads where they are ([method redactions]).
func show(st: Swept.Shown) -> void:
	_shown = st
	_beside.clear()
	if st.found:
		_beside = swept.glass.beside(st.at, st.place)
	if _scope == null:
		return
	var now := {"sweep": st.sweep, "rings": st.rings, "planes": _headings(st.planes), "clutter": _fades(st.clutter),
		"trail": _fades(st.trail), "found": 0.0, "ping": -1.0, "beside": _lines(_beside), "place": [], "held": []}
	if st.found:
		now["found"] = 1.0
		now["blip_x"] = st.at.x
		now["blip_y"] = st.at.y
		now["fresh"] = clampf(1.0 - st.since / FRESH, 0.0, 1.0)
		if st.since < st.ring:
			now["ping"] = st.since / st.ring
		if not st.place.is_empty():
			var held := swept.glass.held(st.place)
			now["held"] = [{"x": held.rect.position.x, "y": held.rect.position.y, "wide": held.rect.size.x,
				"tall": held.rect.size.y}]
			now["place"] = _lines(held.lines)
	_scope.fill(now)


static func _headings(of: Array[Swept.Paint]) -> Array:
	var out: Array = []
	for m in of:
		out.append({"x": m.at.x, "y": m.at.y, "heading": m.heading})
	return out


static func _fades(of: Array[Swept.Paint]) -> Array:
	var out: Array = []
	for m in of:
		out.append({"x": m.at.x, "y": m.at.y, "fade": m.fade})
	return out


static func _lines(of: Array[Callout.Line]) -> Array:
	var out: Array = []
	for l in of:
		out.append({"x": l.base.x, "y": l.base.y, "said": l.said})
	return out


## The scope for show number [param seed] with [param rings] range rings (the script's, else its setting): the clutter
## laid out again and every ping's leg forgotten.
func begin(seed: int, rings := NAN) -> void:
	reseed(seed)
	swept.rings = rings if not is_nan(rings) else float(setting("rings"))
	_leg_known = {}


## The scope drawn again as number [param seed]: its clutter and what crosses, never when anything happens.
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


## What it is heard doing, as sounds of the format's plan where its thing stands (its row's `heard`): the contact found, the sweep
## passing it on the way there, the contact setting off (silent passing through a place on the way), each step the knob turns.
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
				_heard(out, "found", t, at)
				# ...the sweeps of this reading alone: a leg set off on before a mid-way start begins far in the past
				# ([constant ReadingFollower.START_PAST]), forty thousand sweeps ago, and none of those is heard
				for leg in swept.legs:
					if leg.i == i and leg.t0 < t:
						for passed in swept.passes(maxf(leg.t0, 0.0), t):
							_heard(out, "passed", passed, at)
			"moving":
				if not bool(a.get("passing", false)):
					_heard(out, "leaves", t, at)
			"gain":
				var from := int(a["from"])
				var to := int(a["to"])
				var d := from
				while d != to:
					d += signi(to - from)
					_heard(out, "turned", Swept.step_at(_turn_of[i], d), at)
	return out


## What [param doing] at [param t] is heard as, laid on [param out].
func _heard(out: Array, doing: String, t: float, at: Vector3) -> void:
	for s: Dictionary in swept.heard[doing]:
		out.append({"t": t + float(s["after"]), "what": String(s["what"]), "at": at})


## Where the coordinates beside the contact lie on the scope shown now: `{rect, key, line, size}` for each line (px, as [method
## Redaction.seen] reads them; its key the same however they change, so one box follows them).
func redactions() -> Array:
	var out: Array = []
	for k in _beside.size():
		out.append({"rect": _beside[k].rect, "key": hash([String(setting("role")) + " coordinates", k]),
			"line": swept.glass.words.line, "size": swept.glass.size})
	return out


## Act [param i]'s [param look] as this part works it out ([method AttentionPart.looks_for]): a ping is held a while, to the end
## of a sentence ([method _ping_hold]); the contact setting off is watched on its way, to the ping where it arrives,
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


## How long the ping at [param t] (its ring over at [param e]) holds the eye: `ping_hold`, on to the end of the sentence being
## said then if it ends by `ping_hold_most`, never before its ring is over.
func _ping_hold(i: int, t: float, e: float) -> float:
	var least := maxf(t + float(setting("ping_hold")), e + 0.5)
	return format.sentence_end(int((_acts[i] as Dictionary)["after"]), least,
		maxf(t + float(setting("ping_hold_most")), least))



## The set stood: its glass bound to its thing's face ([Glass]).
func stood(on: Dictionary) -> void:
	_glass = Glass.bind(on, String(setting("role")), String(setting("face")), texture())
	var rig: Variant = (on.get("rigs", {}) as Dictionary).get(String(setting("role")))
	_mesh = (rig as Object).call("face", String(setting("face"))) if rig is Object else null
	var face: Variant = (rig as Object).call("face_part", String(setting("face"))) if rig is Object else null
	_curve = float(Glass.of_face(face).get("curve", 0.0))


## Its glass lit by the grid this frame ([method Format.grid], steady: a tube's glass takes the collapse without strobing).
func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if format == null:
		return
	var t := format.now()
	Glass.power(_glass, format.grid(t, false), format.grid_rising(t))


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"ping": "mark_ping", "moving": "mark_moving", "plane": "mark_plane", "gain": "mark_gain"}
## A ping's words: `{place, bearing, range, travel, bad?}` - a comma inside the place kept (`the store, aisle seven`); after
## a bar, its bearing (degrees clockwise from the scope's top) and range (range rings from the middle), INF without (`bad` for
## a bar with no such numbers); a number after its place's last comma is taken off it (`travel`) and not read - where it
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
	var swept: Swept             # the sweep its definition names, for how long its acts take
	var rings := 0.0             # its range rings where the script names none
	var gain := 0                # where the gain knob stands
	var placed: Dictionary = {}  # the places a ping has given a bearing and range


static func walk_state(c: ScriptWalk) -> Marks:
	var told: Dictionary = Schema.filled(c.part_settings.get("radar", {}), {"type": "record", "fields": FIELDS})
	var out := Marks.new()
	out.swept = Swept.new(Data.read("sweeps", String(told["sweeps"])))
	out.rings = float(told["rings"])
	out.gain = out.swept.gain_rest
	return out


## The `ping` mark ([ScriptWalk]).
static func mark_ping(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var m := c.of("radar") as Marks
	var stop := ping_of(arg)
	if float(stop["travel"]) > 0.0:
		c.warnings.append("ping: %s - seconds are not read; mark where it sets off with <!-- moving -->" % arg)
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
		"range": float(stop["range"]), "jump": c.jump}, float(m.swept.row["found_rest"]), float(m.swept.row["found_ring"]))
	c.jump = false

## The `moving` mark ([ScriptWalk]).
static func mark_moving(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	var row := (c.of("radar") as Marks).swept.row
	# straight after a ping, in the same silence: it passes through and goes on - no alarm, no wait
	var passing := not c.gap.is_empty() and int((c.gap.back() as Array)[1]) >= 0 \
		and String((c.actions[int((c.gap.back() as Array)[1])] as Dictionary)["kind"]) == "ping"
	c.act(at, {"kind": "moving", "passing": passing, "leave": float(row["leaves_after"])},
		0.0 if passing else float(row["leaves_rest"]), float(row["leaves_ring"]))

## The `plane` mark ([ScriptWalk]).
static func mark_plane(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	c.act(at, {"kind": "plane"}, 0.0, 0.0)

## The `gain` mark ([ScriptWalk]).
static func mark_gain(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var m := c.of("radar") as Marks
	var to := m.swept.gain_said(arg)
	if to < 0:
		c.warnings.append("gain: %s is no number from %d to %d" % [arg, m.swept.gain_least, m.swept.gain_most])
		return
	var reach := float(m.swept.row["gain_reach"])
	var turn := m.swept.gain_turn(m.gain, to)
	var all := reach + turn + float(m.swept.row["gain_beat"])
	c.act(at, {"kind": "gain", "from": m.gain, "to": to, "reach": reach, "turn": turn}, all, all)
	m.gain = to


## The scope at [param t].
func pose(t: float) -> void:
	show(swept.at(t))


## The script read ([method Format.part_took]): its rings and the show's seed.
func took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	begin(seed, float(parsed.get("rings", NAN)))


## The coordinates beside the contact, hidden on its glass while the grid lights it at [param t] ([CensorPart]).
func censored(t: float) -> Array:
	if _mesh == null or format.grid(t) <= 0.0:
		return []
	var out: Array = []
	for r: Variant in redactions():
		(r as Dictionary)["glass"] = _mesh
		(r as Dictionary)["curve"] = _curve
		out.append(r)
	return out


## What the read says of the scope: how many range rings it has, as the note's own block says (`rings`), else its setting. A
## contact's range is in rings, the scope's edge the last.
static func read_out(c: ScriptWalk) -> Dictionary:
	var bare := (c.of("radar") as Marks).rings
	var said: Variant = c.block.get("rings", bare)
	return {"rings": maxf(float(said), 1.0) if str(said).is_valid_float() else bare}


## The acts placed again ([method SpinePart.plan_after]): the tracks laid as the script and the show stand, what crosses
## over the world as it is heard the format's to say (its `overhead()`).
func planned() -> void:
	build(format.now(), format.asked("overhead", [], []))

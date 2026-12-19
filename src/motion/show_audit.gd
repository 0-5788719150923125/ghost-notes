extends RefCounted
class_name ShowAudit

## ShowAudit - what must always hold of the things a show moves, checked over its frames: nothing passes into another thing, sinks
## into the ground it stands on (the floor, a table's top) or comes up against the eye, nothing in view moves too fast, jerks,
## whips back and forth, pops in or out or jumps, nothing held is frozen, and no two things of one kind move as one. Each kind of
## wrong is a row ([constant RULES]) with what it allows; each is said once for every stretch it goes on for, with its worst and
## when ([method findings], [method report]).
##
## Pure: frames in, findings out, no nodes ([RigSamples] samples a mounted format; a probe drives a show over its time). A frame
## is `{t, eye: {xf, near, fov (vertical degrees), aspect}, things: {key: {kind, xf (world), box (AABB in its own space), held,
## shown, parts, ground}}, surfaces: [{name, y, outline, thick}]}`, handed in order of time to [method add]: `surfaces` the ground
## in the world (each top's height, the outline it holds - empty, everywhere - and how deep it is), a thing marked `ground` (a
## room) never sunk in it. `parts` (each `{xf (in the thing's space), box (in the part's own),
## round, soft, bends}`) are what `through` and `eye` measure where a thing has them - a round part as the ball inside its box,
## two soft parts (fur) giving to each other, and a part that bends (a brush's hairs) giving to anything - else the thing's box. A
## frame with no eye has everything in view.
##
## Speeds are a thing's middle over [constant SPAN], so what is found does not hang on how often frames are taken (30-60 a
## second). A pair already inside each other the first time both are seen is AS BUILT ([method built]): said apart, and found only
## where it goes deeper than that. Gate: tests/motion/show_audit_unit.gd.

## Every kind of wrong: `unit` what its worst is said in, `seen` whether it counts only while the thing is in view, and its own
## thresholds - each from what a person watching sees.
const RULES := {
	"through": {"label": "Through", "unit": "cm", "seen": false, "allow": 0.004,
		"blurb": "Two things inside each other deeper than 4 mm: a few millimeters at a touch reads as contact, more as one passing into the other."},
	"sunk": {"label": "Sunk", "unit": "cm", "seen": false, "allow": 0.004,
		"blurb": "A thing inside the floor or a table's top deeper than 4 mm: what stands on a surface rests on it, so more reads as one pushed into it."},
	"eye": {"label": "At the eye", "unit": "cm", "seen": true, "clear": 0.15,
		"blurb": "A thing in view whose nearest surface comes within 15 cm of the eye: that close it fills the frame and the near plane cuts it open."},
	"speed": {"label": "Too fast", "unit": "m/s", "seen": true, "most": 1.5,
		"blurb": "A thing in view moving faster than 1.5 m/s: quicker than a hand moves anything with care, across the frame in a blink."},
	"accel": {"label": "Jerked", "unit": "m/s²", "seen": true, "most": 10.0,
		"blurb": "A thing in view gaining or losing speed faster than 10 m/s² (1 m/s within a tenth of a second): a hand never starts or stops a thing that hard, so it reads as a step."},
	"reverse": {"label": "Whiplash", "unit": "m/s", "seen": true, "fast": 0.5, "within": 0.3, "reach": 0.04,
		"blurb": "A thing in view going one way faster than 0.5 m/s and back the other way as fast within 0.3 s, over more than 4 cm: whipped back and forth (a knock's few millimeters are not)."},
	"pop": {"label": "Pops", "unit": "cm", "seen": true, "jump": 6.0,
		"blurb": "A thing appearing or vanishing while it is in view, or moving faster than 6 m/s from one frame to the next: it jumps rather than moves."},
	"still": {"label": "Frozen", "unit": "s", "seen": true, "least": 0.00002, "longest": 1.5,
		"blurb": "A held thing not moving at all (no corner of it more than 0.02 mm) for over 1.5 s: a hand holding something is never that still."},
	"unison": {"label": "In unison", "unit": "", "seen": true, "match": 0.97, "window": 3.0, "moving": 0.003,
		"blurb": "Two things of one kind, both moving (each over 3 mm/s), whose motions over 3 s match closer than 0.97: two hands never move as one, nor start together to the frame."},
}
## How long a thing's speed is measured over (s), how long a rule may go quiet and still be the same stretch (s), and how much of
## a thing's past is kept (s).
const SPAN := 0.1
const GAP := 1.0
const KEEP := 1.0

var _found: Array = []          # every finding, in the order each began
var _peaks := {}                # rule -> {things, t, value}: the most it measured anywhere it counts, broken or not
var _open := {}                 # "rule|things" -> the finding that stretch is
var _built := {}                # "a|b" -> how deep the pair was in each other the first time both were seen (m)
var _depth := {}                # "a|b" -> how deep it was last measured (m)
var _was := {}                  # key -> the last frame's thing, worked out ([method _derive])
var _past := {}                 # key -> {t, p, v, ok}: its middle's past, and its speed's
var _still := {}                # key -> {since, xf}: a held thing's last move
var _pairs := {}                # "a|b" -> {t, a, b}: two things of one kind, their speeds over the unison window
var _first := true
var _last_t := -INF
var _t0 := INF
var _frames := 0


## How much faster than its average a smooth move goes at its quickest: a minimum-jerk ease's (10u³ - 15u⁴ + 6u⁵) peak.
const EASE_PEAK := 1.875
## The share of `speed`'s most a planned move keeps to, so a move planned at it is never found.
const PACE_SHARE := 0.9


## The least time (s) a move [param way] meters long takes, eased smoothly ([constant EASE_PEAK]), and never found `speed` - what
## a format's motion reads, so what moves things and what audits them hold one number.
static func least_secs(way: float, peak := EASE_PEAK) -> float:
	return absf(way) * peak / (float(Registry.field(RULES, "speed", "most", 1.5)) * PACE_SHARE)


## The frames [param frames] audited, in order.
static func run(frames: Array) -> ShowAudit:
	var out := ShowAudit.new()
	for f: Variant in frames:
		out.add(f)
	return out


## The next frame (a later moment than the last).
func add(frame: Dictionary) -> void:
	var t := float(frame.get("t", 0.0))
	var eye: Dictionary = frame.get("eye", {}) if frame.get("eye") is Dictionary else {}
	var things: Dictionary = frame.get("things", {}) if frame.get("things") is Dictionary else {}
	var now := {}
	for k: Variant in things:
		now[String(k)] = _derive(things[k], eye)
	var dt := t - _last_t
	_pop(t, dt, now)
	for k: Variant in now:
		_motion(String(k), t, now)
	_unison(t, now)
	_through(t, now)
	_sunk(t, now, frame.get("surfaces", []) if frame.get("surfaces") is Array else [])
	_eye(t, eye, now)
	_was = now
	_first = false
	_last_t = t
	_t0 = minf(_t0, t)
	_frames += 1


## Every wrong found: each `{rule, things, t0, t1, worst, at, seen, say}` - `things` the keys of what did it (a pair's sorted),
## `worst` in the rule's `unit` and `at` when, `seen` whether any of it was in view, `say` what the worst moment was in words. In
## the order each began.
func findings() -> Array:
	return _found


## The findings of rule [param rule].
func of(rule: String) -> Array:
	return _found.filter(func(f: Dictionary) -> bool: return String(f["rule"]) == rule)


## The most each rule measured anywhere it counts, whether it broke or not: `{rule: {things, t, value}}`, `value` in the rule's
## unit (`eye`: how far inside the clearance, below 0 outside it; `through`: how much deeper than as built). How near a show comes
## to each rule, so a clean report is seen to have looked.
func peaks() -> Dictionary:
	return _peaks


## How many frames were audited.
func frame_count() -> int:
	return _frames


## Each pair inside each other deeper than `through` allows the first time both were seen: `{things, depth}` (cm).
func built() -> Array:
	var out: Array = []
	var allow := float(Registry.field(RULES, "through", "allow", 0.0))
	for key: Variant in _built:
		if float(_built[key]) > allow:
			out.append({"things": String(key).split("|"), "depth": float(_built[key]) * 100.0})
	return out


## Going on from an audit that ended here: the pairs of [param met] (the things it had shown) were as deep in each other the first
## time as its [param was] says ([method built]'s), and the rest of them apart - so what is inside each other now is found.
func goes_on(met: Array, was: Array) -> void:
	for i in met.size():
		for j in range(i + 1, met.size()):
			var pair := [String(met[i]), String(met[j])]
			pair.sort()
			_built["|".join(PackedStringArray(pair))] = 0.0
	for b: Variant in was:
		_built["|".join(PackedStringArray((b as Dictionary)["things"] as Array))] = float((b as Dictionary)["depth"]) * 0.01


## What was found, a line each, then what was as built and how many of each kind - as Table's audit says it.
func report() -> String:
	var lines := PackedStringArray()
	var said := _found.duplicate()
	said.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t0"]) < float(b["t0"]))
	var counts := {}
	for f: Variant in said:
		var rule := String(f["rule"])
		counts[rule] = int(counts.get(rule, 0)) + 1
		lines.append("  AUDIT %8.2f - %8.2f  %-8s %s: %s at %.2f%s%s"
			% [float(f["t0"]), float(f["t1"]), rule, ", ".join(PackedStringArray(f["things"])),
			amount(rule, float(f["worst"])), float(f["at"]), (" - " + String(f["say"])) if not String(f["say"]).is_empty()
				else "",
			"" if bool(f["seen"]) else " (never in view)"])
	for b: Variant in built():
		var pair: PackedStringArray = (b as Dictionary)["things"]
		if pair.size() == 2 and pair[1].begins_with("@"):
			lines.append("  AUDIT as built: %s, %.1f cm into %s"
				% [pair[0], float((b as Dictionary)["depth"]), pair[1].substr(1)])
		else:
			lines.append("  AUDIT as built: %s, %.1f cm into each other" % [", ".join(pair), float((b as Dictionary)["depth"])])
	for rule: Variant in RULES:
		if _peaks.has(rule):
			var pk: Dictionary = _peaks[rule]
			var v := float(pk["value"])
			var amt := amount(rule, v)
			match rule:
				"through":
					amt = "%.1f cm into each other past as built" % v
				"sunk":
					amt = "%.1f cm into the ground past as built" % v
			lines.append("  AUDIT nearest  %-8s %s at %.2f (%s)"
				% [rule, amt, float(pk["t"]), ", ".join(PackedStringArray(pk["things"]))])
	if said.is_empty():
		lines.append("  AUDIT clean: no rule broken over %.1f s (%d frames)" % [maxf(_last_t - _t0, 0.0), _frames])
	else:
		var parts := PackedStringArray()
		for rule: Variant in RULES:
			if counts.has(rule):
				parts.append("%s %d" % [rule, int(counts[rule])])
		lines.append("  AUDIT %d finding%s over %.1f s (%d frames): %s"
			% [said.size(), "" if said.size() == 1 else "s", maxf(_last_t - _t0, 0.0),
			_frames, ", ".join(parts)])
	return "\n".join(lines)


## [param v] in rule [param rule]'s unit, as the report says it. `eye`'s worst is how far inside its clearance a thing came, so
## it is said as how far from the eye the thing was.
static func amount(rule: String, v: float) -> String:
	if rule == "eye":
		return "%.1f cm from the eye" % maxf(float(Registry.field(RULES, "eye", "clear", 0.0)) * 100.0 - v, 0.0)
	var unit := String(Registry.field(RULES, rule, "unit", ""))
	match unit:
		"":
			return "%.3f" % v
		"m/s":
			return "%.2f m/s" % v
	return "%.1f %s" % [v, unit]


# --- a frame's things --------------------------------------------------------------------------------------------------

## Thing [param d] as the rules read it: its own fields, its middle and corners in the world, its parts in the world, whether it
## is in view, and whether it is in front of the eye at all (the near plane left out).
func _derive(d: Dictionary, eye: Dictionary) -> Dictionary:
	var xf: Transform3D = d.get("xf", Transform3D.IDENTITY)
	var box: AABB = d.get("box", AABB())
	var corners := _corners(xf, box)
	var shown := bool(d.get("shown", true))
	var parts: Variant = d.get("parts") if d.get("parts") is Array and not (d.get("parts") as Array).is_empty() else null
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for c in corners:
		lo = lo.min(c)
		hi = hi.max(c)
	return {"kind": String(d.get("kind", "")), "xf": xf, "box": box, "held": bool(d.get("held", false)), "shown": shown,
		"ground": bool(d.get("ground", false)),
		"parts": parts, "middle": xf * box.get_center(), "corners": corners, "aabb": AABB(lo, hi - lo),
		"view": shown and _in_view(eye, corners, true), "front": shown and _in_view(eye, corners, false)}


## Box [param box]'s eight corners, placed by [param xf].
static func _corners(xf: Transform3D, box: AABB) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 8:
		out.append(xf * box.get_endpoint(i))
	return out


## Whether points [param pts] (a box's corners) are in eye [param eye]'s view, by its frustum (the near plane with [param near],
## else only what is behind the eye left out): a box every corner of which is outside one plane is out of it. With no eye, in
## view.
static func _in_view(eye: Dictionary, pts: PackedVector3Array, near: bool) -> bool:
	if not (eye.get("xf") is Transform3D):
		return true
	var inv := (eye["xf"] as Transform3D).affine_inverse()
	var ty := tan(deg_to_rad(float(eye.get("fov", 60.0))) * 0.5)
	var tx := ty * float(eye.get("aspect", 16.0 / 9.0))
	var least := float(eye.get("near", 0.05)) if near else 0.0
	var out := [true, true, true, true, true]
	for p in pts:
		var q := inv * p
		var z := -q.z
		out[0] = out[0] and z <= least
		out[1] = out[1] and q.x < -z * tx
		out[2] = out[2] and q.x > z * tx
		out[3] = out[3] and q.y < -z * ty
		out[4] = out[4] and q.y > z * ty
	return not out.has(true)


# --- the rules -----------------------------------------------------------------------------------------------------------

## Rule [param rule]'s measure of [param things] at [param t], [param value] in its unit, kept where it is the most yet - anywhere
## the rule counts ([param seen]).
func _peak(rule: String, things: Array, t: float, value: float, seen: bool) -> void:
	if bool(Registry.field(RULES, rule, "seen", false)) and not seen:
		return
	if not _peaks.has(rule) or value > float((_peaks[rule] as Dictionary)["value"]):
		_peaks[rule] = {"things": things, "t": t, "value": value}


## A wrong of rule [param rule] by [param things] at [param t], [param worst] in its unit: the stretch it is part of grown, or a
## new one begun where the last went quiet over [constant GAP].
func _note(rule: String, things: Array, t: float, worst: float, seen: bool, say := "") -> void:
	if bool(Registry.field(RULES, rule, "seen", false)) and not seen:
		return
	var key := rule + "|" + ",".join(PackedStringArray(things))
	var f: Dictionary = _open.get(key, {})
	if f.is_empty() or t - float(f["t1"]) > GAP:
		f = {"rule": rule, "things": things, "t0": t, "t1": t, "worst": worst, "at": t, "seen": seen, "say": say}
		_found.append(f)
		_open[key] = f
	f["t1"] = t
	f["seen"] = bool(f["seen"]) or seen
	if worst > float(f["worst"]):
		f["worst"] = worst
		f["at"] = t
		f["say"] = say


## `pop`: a thing that comes into being or goes while in view, and one that moves faster than a jump from one frame to the next.
func _pop(t: float, dt: float, now: Dictionary) -> void:
	if _first:
		return
	var jump := float(Registry.field(RULES, "pop", "jump", INF))
	for k: Variant in now:
		var d: Dictionary = now[k]
		var was: Dictionary = _was.get(k, {})
		var there := not was.is_empty() and bool(was["shown"])
		if bool(d["shown"]) and not there:
			_note("pop", [k], t, (d["aabb"] as AABB).size.length() * 100.0, bool(d["view"]), "appears in view")
		elif bool(d["shown"]) and dt > 0.0:
			var step := (d["middle"] as Vector3).distance_to(was["middle"])
			if step / dt > jump:
				_note("pop", [k], t, step * 100.0, bool(d["view"]) or bool(was["view"]), "jumps %.1f cm in %.3f s"
					% [step * 100.0, dt])
				# (measured afresh from here: the jump is said once, never as a speed too)
				_past.erase(k)
	for k: Variant in _was:
		var was: Dictionary = _was[k]
		if bool(was["shown"]) and (not now.has(k) or not bool((now[k] as Dictionary)["shown"])):
			_note("pop", [k], t, (was["aabb"] as AABB).size.length() * 100.0, bool(was["view"]), "vanishes in view")


## `speed`, `accel`, `reverse` and `still` for thing [param k]: its middle's past kept, its speed over [constant SPAN] from it.
func _motion(k: String, t: float, now: Dictionary) -> void:
	var d: Dictionary = now[k]
	if not bool(d["shown"]):
		_past.erase(k)
		_still.erase(k)
		return
	var p: Vector3 = d["middle"]
	if not _past.has(k):
		_past[k] = {"t": PackedFloat64Array(), "p": PackedVector3Array(), "v": PackedVector3Array(), "ok": PackedByteArray()}
	var h: Dictionary = _past[k]
	var ts: PackedFloat64Array = h["t"]
	var ps: PackedVector3Array = h["p"]
	var vs: PackedVector3Array = h["v"]
	var ok: PackedByteArray = h["ok"]
	var back: Variant = _at(ts, ps, t - SPAN)
	var v := Vector3.ZERO
	var has_v := back != null
	if has_v:
		v = (p - (back as Vector3)) / SPAN
	ts.append(t)
	ps.append(p)
	vs.append(v)
	ok.append(1 if has_v else 0)
	while ts.size() > 2 and ts[0] < t - KEEP:
		ts.remove_at(0)
		ps.remove_at(0)
		vs.remove_at(0)
		ok.remove_at(0)
	h["t"] = ts
	h["p"] = ps
	h["v"] = vs
	h["ok"] = ok
	var view := bool(d["view"])
	if has_v:
		var speed := v.length()
		_peak("speed", [k], t, speed, view)
		if speed > float(Registry.field(RULES, "speed", "most", INF)):
			_note("speed", [k], t, speed, view)
		var back2: Variant = _at(ts, ps, t - SPAN * 2.0)
		if back2 != null:
			var was_v := ((back as Vector3) - (back2 as Vector3)) / SPAN
			var accel := (v - was_v).length() / SPAN
			_peak("accel", [k], t, accel, view)
			if accel > float(Registry.field(RULES, "accel", "most", INF)):
				_note("accel", [k], t, accel, view, "%.2f m/s to %.2f m/s" % [was_v.length(), speed])
		_reverse(k, t, v, ts, ps, vs, ok, view)
	_frozen(k, t, d)


## `reverse`: thing [param k]'s speed [param v] now, fast, the way back from a speed as fast a little before - and far enough
## between to be a swing, not a knock.
func _reverse(k: String, t: float, v: Vector3, ts: PackedFloat64Array, ps: PackedVector3Array, vs: PackedVector3Array,
	ok: PackedByteArray,
		view: bool) -> void:
	var fast := float(Registry.field(RULES, "reverse", "fast", INF))
	var within := float(Registry.field(RULES, "reverse", "within", 0.0))
	# (looked at from a quarter of fast, so how near a show comes is known too)
	if v.length() <= fast * 0.25:
		return
	for j in range(ts.size() - 1, -1, -1):
		if ts[j] < t - within:
			break
		if ok[j] == 0 or ts[j] > t - SPAN or vs[j].length() <= fast * 0.25 or v.dot(vs[j]) > -0.5 * v.length() * vs[j].length():
			continue
		# how far it went between: from where it was as that speed began, the furthest it got
		var from: Variant = _at(ts, ps, ts[j] - SPAN)
		var o: Vector3 = from if from != null else ps[j]
		var reach := 0.0
		for i in range(j, ts.size()):
			reach = maxf(reach, o.distance_to(ps[i]))
		if reach <= float(Registry.field(RULES, "reverse", "reach", 0.0)):
			continue
		_peak("reverse", [k], t, minf(v.length(), vs[j].length()), view)
		if minf(v.length(), vs[j].length()) > fast:
			_note("reverse", [k], t, minf(v.length(), vs[j].length()), view,
				"%.2f m/s one way, %.2f m/s back %.2f s later, over %.1f cm" % [
				vs[j].length(), v.length(), t - ts[j], reach * 100.0])
			return


## `still`: a held thing [param d] not moving at all, for how long.
func _frozen(k: String, t: float, d: Dictionary) -> void:
	if not bool(d["held"]):
		_still.erase(k)
		return
	var xf: Transform3D = d["xf"]
	var s: Dictionary = _still.get(k, {})
	if s.is_empty():
		_still[k] = {"since": t, "xf": xf}
		return
	var box: AABB = d["box"]
	var was: Transform3D = s["xf"]
	var moved := 0.0
	for i in 8:
		moved = maxf(moved, (xf * box.get_endpoint(i)).distance_to(was * box.get_endpoint(i)))
	if moved > float(Registry.field(RULES, "still", "least", 0.0)):
		_still[k] = {"since": t, "xf": xf}
		return
	var held := t - float(s["since"])
	_peak("still", [k], t, held, bool(d["view"]))
	if held > float(Registry.field(RULES, "still", "longest", INF)):
		_note("still", [k], t, held, bool(d["view"]), "held without moving for %.1f s" % held)


## `unison`: every two things of one kind in view, their speeds over the window compared - how nearly one is the other.
func _unison(t: float, now: Dictionary) -> void:
	var window := float(Registry.field(RULES, "unison", "window", 0.0))
	var moving := float(Registry.field(RULES, "unison", "moving", 0.0))
	var match_ := float(Registry.field(RULES, "unison", "match", INF))
	var by_kind := {}
	for k: Variant in now:
		var kind := String((now[k] as Dictionary)["kind"])
		if not kind.is_empty():
			if not by_kind.has(kind):
				by_kind[kind] = []
			(by_kind[kind] as Array).append(String(k))
	var kept := {}
	for kind: Variant in by_kind:
		var keys: Array = by_kind[kind]
		keys.sort()
		for i in keys.size():
			for j in range(i + 1, keys.size()):
				var a := String(keys[i])
				var b := String(keys[j])
				var key := a + "|" + b
				var va: Variant = _speed_now(a)
				var vb: Variant = _speed_now(b)
				if va == null or vb == null or not bool((now[a] as Dictionary)["view"]) \
					or not bool((now[b] as Dictionary)["view"]):
					continue
				kept[key] = true
				if not _pairs.has(key):
					_pairs[key] = {"t": PackedFloat64Array(), "a": PackedVector3Array(), "b": PackedVector3Array()}
				var pr: Dictionary = _pairs[key]
				var ts: PackedFloat64Array = pr["t"]
				var av: PackedVector3Array = pr["a"]
				var bv: PackedVector3Array = pr["b"]
				ts.append(t)
				av.append(va)
				bv.append(vb)
				while ts.size() > 2 and ts[0] < t - window:
					ts.remove_at(0)
					av.remove_at(0)
					bv.remove_at(0)
				pr["t"] = ts
				pr["a"] = av
				pr["b"] = bv
				if t - ts[0] < window * 0.9:
					continue
				var na := 0.0
				var nb := 0.0
				var dot := 0.0
				for n in ts.size():
					na += av[n].length_squared()
					nb += bv[n].length_squared()
					dot += av[n].dot(bv[n])
				var count := float(ts.size())
				if sqrt(na / count) <= moving or sqrt(nb / count) <= moving:
					continue
				var m := dot / sqrt(na * nb)
				_peak("unison", [a, b], t, m, true)
				if m > match_:
					_note("unison", [a, b], t, m, true, "both moving %.0f and %.0f mm/s"
						% [sqrt(na / count) * 1000.0, sqrt(nb / count) * 1000.0])
	# a pair not both in view begins its window again
	for key: Variant in _pairs.keys():
		if not kept.has(key):
			_pairs.erase(key)


## Thing [param k]'s speed as it was last measured, null where it has none yet.
func _speed_now(k: String) -> Variant:
	var h: Dictionary = _past.get(k, {})
	if h.is_empty() or (h["ok"] as PackedByteArray).is_empty() or (h["ok"] as PackedByteArray)[-1] == 0:
		return null
	return (h["v"] as PackedVector3Array)[-1]


## `through`: every two things shown, how deep the one is in the other - measured again only where either moved.
func _through(t: float, now: Dictionary) -> void:
	var allow := float(Registry.field(RULES, "through", "allow", 0.0))
	var keys: Array = now.keys().filter(func(k: String) -> bool: return bool((now[k] as Dictionary)["shown"]))
	keys.sort()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a := String(keys[i])
			var b := String(keys[j])
			var key := a + "|" + b
			var da: Dictionary = now[a]
			var db: Dictionary = now[b]
			var depth := 0.0
			if _depth.has(key) and not _moved(a, da) and not _moved(b, db):
				depth = float(_depth[key])
			elif (da["aabb"] as AABB).intersects(db["aabb"]):
				depth = _depth_of(da, db)
			_depth[key] = depth
			if not _built.has(key):
				_built[key] = depth
			var was := float(_built[key])
			if depth > 0.0:
				_peak("through", [a, b], t, (depth - maxf(was, 0.0)) * 100.0, bool(da["view"]) or bool(db["view"]))
			if depth > maxf(was, 0.0) + allow:
				_note("through", [a, b], t, depth * 100.0, bool(da["view"]) or bool(db["view"]),
					"" if was <= allow else "%.1f cm as built" % (was * 100.0))


## `sunk`: every thing shown, how deep it is in each of [param surfaces] - a part counted where a corner of it is over the
## surface's outline and below its top, and the part reaches above the surface's underside - measured again only where it moved.
## A thing as deep the first time it is seen is as built ([method built]), found only where it goes deeper.
func _sunk(t: float, now: Dictionary, surfaces: Array) -> void:
	if surfaces.is_empty():
		return
	var allow := float(Registry.field(RULES, "sunk", "allow", 0.0))
	for k: Variant in now:
		var d: Dictionary = now[k]
		if not bool(d["shown"]) or bool(d["ground"]):
			continue
		for si in surfaces.size():
			var sf: Dictionary = surfaces[si]
			var name := String(sf.get("name", "the ground %d" % si))
			var key := String(k) + "|@" + name
			var depth := 0.0
			if _depth.has(key) and not _moved(String(k), d):
				depth = float(_depth[key])
			elif (d["aabb"] as AABB).position.y < float(sf["y"]):
				depth = _sunk_depth(d, sf)
			_depth[key] = depth
			if not _built.has(key):
				_built[key] = depth
			var was := float(_built[key])
			if depth > 0.0:
				_peak("sunk", [k, name], t, (depth - maxf(was, 0.0)) * 100.0, bool(d["view"]))
			if depth > maxf(was, 0.0) + allow:
				_note("sunk", [k, name], t, depth * 100.0, bool(d["view"]),
					"%.1f cm into %s" % [depth * 100.0, name] + ("" if was <= allow else ", %.1f cm as built" % (was * 100.0)))


## How deep thing [param d]'s parts reach into surface [param sf] (m), 0 for none.
static func _sunk_depth(d: Dictionary, sf: Dictionary) -> float:
	var y := float(sf["y"])
	var under := y - float(sf.get("thick", INF))
	var o: PackedVector2Array = sf.get("outline", PackedVector2Array())
	var deepest := 0.0
	for p: Variant in _placed(d):
		var c: Vector3 = p["c"]
		var corners: Array[Vector3] = []
		if bool(p["round"]):
			corners.append(c - Vector3(0.0, float(p["r"]), 0.0))
		else:
			var axes: Array = p["axes"]
			var half: Vector3 = p["half"]
			for i in 8:
				corners.append(c + (axes[0] as Vector3) * half.x * (1.0 if i & 1 else -1.0)
					+ (axes[1] as Vector3) * half.y * (1.0 if i & 2 else -1.0)
					+ (axes[2] as Vector3) * half.z * (1.0 if i & 4 else -1.0))
		var high := -INF
		for q in corners:
			high = maxf(high, q.y)
		if bool(p["round"]):
			high = c.y + float(p["r"])
		if high <= under:
			continue
		for q in corners:
			if q.y < y and (o.size() < 3 or KeepOut.inside(o, Vector2(q.x, q.z))):
				deepest = maxf(deepest, y - q.y)
	return deepest


## Whether thing [param k] ([param d] now) stands otherwise than it did the frame before.
func _moved(k: String, d: Dictionary) -> bool:
	var was: Dictionary = _was.get(k, {})
	return was.is_empty() or not (was["xf"] as Transform3D).is_equal_approx(d["xf"]) \
		or not (was["box"] as AABB).is_equal_approx(d["box"]) \
		or not is_same(was["parts"], d["parts"])


## How deep things [param da] and [param db] are in each other (m): the deepest any part of the one is in any part of the other, 0
## for apart; two soft parts give to each other, and a part that bends to anything.
static func _depth_of(da: Dictionary, db: Dictionary) -> float:
	var deepest := 0.0
	var pa: Array = _placed(da)
	var pb: Array = _placed(db)
	for x: Variant in pa:
		for y: Variant in pb:
			if (bool(x["soft"]) and bool(y["soft"])) or bool(x["bends"]) or bool(y["bends"]):
				continue
			if not (x["aabb"] as AABB).intersects(y["aabb"]):
				continue
			deepest = maxf(deepest, _part_depth(x, y))
	return deepest


## Thing [param d]'s parts where they are in the world: each `{c, axes (unit), half, round, r, soft, bends, aabb}` - worked out
## once a frame.
static func _placed(d: Dictionary) -> Array:
	if d.has("placed"):
		return d["placed"]
	var out: Array = []
	var xf: Transform3D = d["xf"]
	var parts: Array = d["parts"] if d["parts"] is Array else [{"xf": Transform3D.IDENTITY, "box": d["box"]}]
	for p: Variant in parts:
		var pxf: Transform3D = xf * ((p as Dictionary).get("xf", Transform3D.IDENTITY) as Transform3D)
		var box: AABB = (p as Dictionary).get("box", AABB())
		var axes: Array = []
		var half := Vector3.ZERO
		for n in 3:
			var col := pxf.basis[n]
			var stretch := col.length()
			axes.append(col / stretch if stretch > 1e-9 else Vector3.ZERO)
			half[n] = box.size[n] * 0.5 * stretch
		var c := pxf * box.get_center()
		var ext := Vector3.ZERO
		for n in 3:
			ext += ((axes[n] as Vector3) * half[n]).abs()
		var ball := bool((p as Dictionary).get("round", false))
		var r := minf(half.x, minf(half.y, half.z))
		var reach := Vector3(r, r, r) if ball else ext
		out.append({"c": c, "axes": axes, "half": half, "round": ball, "r": r, "soft": bool((p as Dictionary).get("soft", false)),
			"bends": bool((p as Dictionary).get("bends", false)), "aabb": AABB(c - reach, reach * 2.0)})
	d["placed"] = out
	return out


## How deep placed parts [param x] and [param y] are in each other (m), 0 for apart: two boxes by their separating axes, a ball by
## its middle's way to the other.
static func _part_depth(x: Dictionary, y: Dictionary) -> float:
	if bool(x["round"]) and bool(y["round"]):
		return maxf(float(x["r"]) + float(y["r"]) - (x["c"] as Vector3).distance_to(y["c"]), 0.0)
	if bool(x["round"]):
		return _ball_box(x, y)
	if bool(y["round"]):
		return _ball_box(y, x)
	return _box_box(x, y)


## How deep ball [param ball] and box [param box] are in each other (m).
static func _ball_box(ball: Dictionary, box: Dictionary) -> float:
	var rel: Vector3 = (ball["c"] as Vector3) - (box["c"] as Vector3)
	var half: Vector3 = box["half"]
	var axes: Array = box["axes"]
	var gap := 0.0
	var inside := INF
	for n in 3:
		var along := rel.dot(axes[n])
		var over := absf(along) - half[n]
		if over > 0.0:
			gap += over * over
		inside = minf(inside, -over)
	if gap > 0.0:
		return maxf(float(ball["r"]) - sqrt(gap), 0.0)
	return float(ball["r"]) + inside


## How deep boxes [param x] and [param y] are in each other (m): the least they overlap along any axis that could part them, 0
## where one does.
static func _box_box(x: Dictionary, y: Dictionary) -> float:
	var ax: Array = x["axes"]
	var ay: Array = y["axes"]
	var tests: Array = ax + ay
	for i in 3:
		for j in 3:
			var c := (ax[i] as Vector3).cross(ay[j])
			if c.length_squared() > 1e-8:
				tests.append(c.normalized())
	var rel: Vector3 = (y["c"] as Vector3) - (x["c"] as Vector3)
	var hx: Vector3 = x["half"]
	var hy: Vector3 = y["half"]
	var least := INF
	for axis: Vector3 in tests:
		if axis.is_zero_approx():
			continue
		var rx := absf((ax[0] as Vector3).dot(axis)) * hx.x + absf((ax[1] as Vector3).dot(axis)) * hx.y \
			+ absf((ax[2] as Vector3).dot(axis)) * hx.z
		var ry := absf((ay[0] as Vector3).dot(axis)) * hy.x + absf((ay[1] as Vector3).dot(axis)) * hy.y \
			+ absf((ay[2] as Vector3).dot(axis)) * hy.z
		var over := rx + ry - absf(rel.dot(axis))
		if over <= 0.0:
			return 0.0
		least = minf(least, over)
	return least if least < INF else 0.0


## `eye`: each thing in front of the eye whose nearest surface comes nearer it than the clearance.
func _eye(t: float, eye: Dictionary, now: Dictionary) -> void:
	if not (eye.get("xf") is Transform3D):
		return
	var at: Vector3 = (eye["xf"] as Transform3D).origin
	var clear := float(Registry.field(RULES, "eye", "clear", 0.0))
	var near := float(eye.get("near", 0.05))
	for k: Variant in now:
		var d: Dictionary = now[k]
		# (looked at from further than the clearance, so how near a show comes is known too)
		if not bool(d["front"]) or not (d["aabb"] as AABB).grow(clear * 3.0).has_point(at):
			continue
		var nearest := INF
		for p: Variant in _placed(d):
			nearest = minf(nearest, _distance(at, p))
		_peak("eye", [k], t, (clear - nearest) * 100.0, true)
		if nearest < clear:
			_note("eye", [k], t, (clear - nearest) * 100.0, true,
				("its nearest surface %.1f cm from the eye" % (maxf(nearest, 0.0) * 100.0))
				+ (", cut open by the near plane" if nearest < near else ""))


## How far point [param at] is from placed part [param p]'s surface (m), 0 inside it.
static func _distance(at: Vector3, p: Dictionary) -> float:
	if bool(p["round"]):
		return maxf(at.distance_to(p["c"]) - float(p["r"]), 0.0)
	var rel: Vector3 = at - (p["c"] as Vector3)
	var half: Vector3 = p["half"]
	var gap := 0.0
	for n in 3:
		var over := absf(rel.dot((p["axes"] as Array)[n])) - half[n]
		if over > 0.0:
			gap += over * over
	return sqrt(gap)


## Where a past of times [param ts] and places [param ps] was at time [param t], between the two either side; null before it
## begins.
static func _at(ts: PackedFloat64Array, ps: PackedVector3Array, t: float) -> Variant:
	if ts.is_empty() or t < ts[0] - 1e-6:
		return null
	for i in range(ts.size() - 1, -1, -1):
		if ts[i] <= t:
			if i == ts.size() - 1 or ts[i + 1] - ts[i] <= 1e-9:
				return ps[i]
			return ps[i].lerp(ps[i + 1], (t - ts[i]) / (ts[i + 1] - ts[i]))
	return ps[0]

extends RefCounted
class_name WorkLaws

## WorkLaws - the laws an act's tracks follow, worked (next/formats_as_data.md): each a closed form of time, so the same moment
## gives the same value and a render, a scrub and a tool's picture agree. A law is a Dictionary already made safe by whoever wrote
## it down (the table's [Motions] rows and sanitizers today); here it is only evaluated - a channel's number ([method scalar]), a
## color ([method tint]), a point ([method point_at]) and a held hand's unsteadiness ([method jitter_of]) - with the curves they
## ride ([Hands]: minimum jerk, eases by name, a monotone path through places). Nothing here knows a table, a format or a clock:
## time is handed in (`t` into the act, `d` its length, `T` the show), places in meters in the set's own space, and any number may
## be a formula ([Formula]).

## The names a formula in a law may use ([Formula]): seconds into the act, how far through it (0-1), its length, show time, whole
## periods done.
const VARS := ["t", "u", "d", "T", "n"]
## ...and a `follow` law's: the time, and what it is fed.
const FOLLOW_VARS := ["T", "v"]
## A clock's hands, each its degrees a second (the hour hand a turn in twelve hours) and the steps a turn ticks in.
const CLOCK_HANDS := {"hour": {"rate": 1.0 / 120.0, "tick": 0}, "minute": {"rate": 0.1, "tick": 0},
	"second": {"rate": 6.0, "tick": 60}}


## A number a law took (a value, or a formula `{f, lo, hi}` clamped to its bounds) worked out with [param vars].
static func num(v: Variant, vars: Dictionary) -> float:
	if v is Dictionary:
		return clampf(Formula.run((v as Dictionary)["f"], vars), float((v as Dictionary)["lo"]), float((v as Dictionary)["hi"]))
	return float(v)


## A scalar channel under [param law] at [param t] seconds into an act of [param d] seconds, from [param
## from] (where it was as the act began) - an angle, an offset or a state's number. [param T]: show time; [param feeds]: what a
## scene feeds the prop, by name (a `follow` law's).
static func scalar(law: Dictionary, from: float, t: float, d: float, T: float, feeds := {}) -> float:
	var u := clampf(t / maxf(d, 1e-6), 0.0, 1.0)
	var vars := {"t": t, "u": u, "d": d, "T": T, "n": 0.0}
	var out := from
	match String(law["law"]):
		"follow":
			# what the scene feeds it now ([param feeds], by the law's `feed`), or its rest where nothing is
			var fed: Variant = feeds.get(String(law.get("feed", "")), null) if law.has("feed") else null
			var v := float(fed) if (fed is float or fed is int) else float(law.get("rest", 0.0))
			out = num(law["value"], {"T": T, "v": v}) if law.has("value") else v
		"turn":
			var base := num(law["from"], vars) if law.has("from") else from
			var deg := num(law["rate"], vars) * t
			var tick := int(law.get("tick", 0))
			if tick > 0:
				# A tick: a jump to the next step, a quick settle past it and back (a clock's second hand) - either way round
				var step := 360.0 / float(tick)
				var at := absf(deg) / step
				var whole := floorf(at)
				var into := (at - whole) * step / maxf(absf(num(law["rate"], vars)), 1e-6)
				var settle := exp(-into * 18.0) * sin(into * 40.0) * 0.12 * step
				deg = signf(deg) * (whole * step + settle)
			out = base + deg
		"clock":
			# Clockwise seen from where the hinge's axis points: a turn the other way about it
			var hand: Dictionary = CLOCK_HANDS[String(law["hand"])]
			var deg := float(hand["rate"]) * t
			var tick := int(hand["tick"])
			if tick > 0:
				var step := 360.0 / float(tick)
				var whole := floorf(deg / step)
				var into := (deg - whole * step) / float(hand["rate"])
				deg = whole * step + exp(-into * 18.0) * sin(into * 40.0) * 0.12 * step
			out = from - float(law.get("ahead", 0.0)) - deg
		"swing":
			var period := num(law["period"], vars)
			vars["n"] = floorf(t / maxf(period, 1e-6))
			var amp := num(law["amount"], vars)
			var settle := float(law.get("settle", 0.0))
			var fade := exp(-t / settle) if settle > 0.0 else 1.0
			out = from + amp * fade * sin(TAU * (t / maxf(period, 1e-6) + float(law.get("phase", 0.0))))
		"to", "write":
			var a := num(law["from"], vars) if law.has("from") and not (law["from"] is String) else from
			var b := num(law["value"], vars) if not (law["value"] is String) else from
			var w: Vector2 = law.get("between", Vector2(0.0, 1.0))
			var s := 0.0
			if law.has("span"):
				var span: Vector2 = law["span"]
				s = Hands.ease_by((T - span.x) / maxf(span.y - span.x, 1e-6), String(law.get("ease", "both")))
			else:
				s = Hands.ease_by((u - w.x) / maxf(w.y - w.x, 1e-6), String(law.get("ease", "both")))
			out = lerpf(a, b, s)
		"path":
			var keys: Array = law["keys"]
			out = _key_value(keys, 0, vars, from)
			for i in range(keys.size() - 1):
				var k0: Dictionary = keys[i]
				var k1: Dictionary = keys[i + 1]
				if u >= float(k0["at"]) and u <= float(k1["at"]):
					var s := Hands.smooth((u - float(k0["at"])) / maxf(float(k1["at"]) - float(k0["at"]), 1e-6))
					out = lerpf(_key_value(keys, i, vars, from), _key_value(keys, i + 1, vars, from), s)
					break
				if u > float(k1["at"]):
					out = _key_value(keys, i + 1, vars, from)
	if law.has("jitter") and float(law["jitter"]) > 0.0:
		out += float(law["jitter"]) * Formula.noise1(t * float(law.get("rate", 0.7)) + 17.3)
	return out


## Key [param i]'s value, or [param from] for a key that names none (the first, most often).
static func _key_value(keys: Array, i: int, vars: Dictionary, from: float) -> float:
	var k: Dictionary = keys[i]
	return num(k["value"], vars) if k.has("value") else from


## A color under a `to` law at [param t] of [param d]: from [param from] toward its value.
static func tint(law: Dictionary, from: Color, t: float, d: float, T: float) -> Color:
	var u := clampf(t / maxf(d, 1e-6), 0.0, 1.0)
	var a := Color.html(String(law["from"])) if law.has("from") and law["from"] is String else from
	var b := Color.html(String(law["value"])) if law["value"] is String else from
	var s := 0.0
	if law.has("span"):
		var span: Vector2 = law["span"]
		s = Hands.ease_by((T - span.x) / maxf(span.y - span.x, 1e-6), String(law.get("ease", "both")))
	else:
		var w: Vector2 = law.get("between", Vector2(0.0, 1.0))
		s = Hands.ease_by((u - w.x) / maxf(w.y - w.x, 1e-6), String(law.get("ease", "both")))
	return a.lerp(b, s)


## Where a point is under a point law ([method _point_law]'s fields in [param law]) at [param t] of [param
## d]: round its middle [param center] (meters, the set's space, already found), at its fixed place
## [param fixed], or along its keys from [param rest] - every place in meters.
static func point_at(law: Dictionary, center: Vector3, fixed: Variant, rest: Vector3, t: float, d: float, T: float) -> Vector3:
	var u := clampf(t / maxf(d, 1e-6), 0.0, 1.0)
	var vars := {"t": t, "u": u, "d": d, "T": T, "n": 0.0}
	if law.has("radius"):
		var period := num(law["period"], vars)
		vars["n"] = floorf(t / maxf(period, 1e-6))
		var r: Vector2 = law["radius"]
		var a := deg_to_rad(float(law.get("start", 0.0))) + float(law.get("dir", 1.0)) * TAU * t / maxf(period, 1e-6)
		var lift := num(law.get("lift", 0.0), vars)
		# A round is never the same twice ([method Hands.round_of]): the hand's own pace, reach and middle, the same for
		# both ends of a tool so it goes round whole
		if law.has("_hand"):
			var h := Hands.round_of(t, period, int(law["_hand"]))
			a += float(h["phase"]) * float(law.get("dir", 1.0))
			r *= float(h["radius"])
			center += h["middle"]
		return center + Vector3(cos(a) * r.x, lift, sin(a) * r.y) * 0.01
	if law.has("rub"):
		# worked over its place by a verb's law ([method rub_at]): its middle the place it names
		return (fixed if fixed is Vector3 else center) + rub_at(law["rub"], t, d, int(law.get("_hand", 0)))
	if fixed is Vector3:
		return fixed
	if law.has("keys"):
		# through its keys, stopping only where it holds or turns back ([method Hands.slopes])
		var keys: Array = law["keys"]
		var at := PackedFloat32Array()
		var v := PackedVector3Array()
		for k: Variant in keys:
			at.append(float((k as Dictionary)["at"]))
			v.append(rest + ((k as Dictionary)["by"] as Vector3) * 0.01)
		return Hands.through(at, v, Hands.slopes(at, v), u)
	return rest


## Where a point worked over its place is at [param t] of [param d], off its middle (meters): rub [param rub]'s verb law (its
## `law`, [constant VerbLaws.LAWS] - `strokes`, `circles` - or `taps`), at its `pace` (cycles, or taps, a second), half a stroke
## `reach` (cm), lifted `lift` (cm) where it leaves the surface, its strokes headed `dir` degrees round from the reader's right as
## seen from above. A law's motion is drawn once for an act's length (its seed [param hand]'s) and kept.
static func rub_at(rub: Dictionary, t: float, d: float, hand: int) -> Vector3:
	var g := _rub_drawn(rub, d, hand)
	var at := clampf(t, 0.0, float(g["secs"]))
	var u := Gesture.at(g["u"], at)
	var w := Gesture.at(g["w"], at)
	var up := Gesture.at(g["lift"], at) if g.has("lift") \
		else (1.0 - clampf(Gesture.at(g["on"], at), 0.0, 1.0)) * float(rub.get("lift", RUB_LIFT)) * 0.01
	return Basis(Vector3.UP, -deg_to_rad(float(rub.get("dir", 0.0)))) * Vector3(u, up, w)


## How high a rub's tool rises where it leaves the surface (cm), unless it says.
const RUB_LIFT := 1.0
static var _rubs := {}               # a rub's settings, its length and seed -> its motion drawn ([method _rub_drawn])
static var _rubs_lock := Mutex.new() # (a table is built and posed on a worker)


## Rub [param rub]'s motion for an act of [param d] seconds, seed [param hand]: drawn once and kept (a few hundred at most).
static func _rub_drawn(rub: Dictionary, d: float, hand: int) -> Dictionary:
	var key := str([rub, snappedf(d, 0.01), hand])
	_rubs_lock.lock()
	var kept: Variant = _rubs.get(key)
	_rubs_lock.unlock()
	if kept is Dictionary:
		return kept
	var law := String(rub.get("law", "strokes"))
	var secs := maxf(d, 0.05)
	var seed := absi(hash([key, "rub"])) % 100000
	var reach := float(rub.get("reach", 2.4)) * 0.01
	var g: Dictionary
	if law == "taps":
		g = VerbLaws.taps(seed, secs, {"rate": float(rub.get("pace", 6.0)), "hover": reach})
	else:
		var pace := float(rub.get("pace", 1.5))
		g = VerbLaws.strokes(seed, secs, {"law": law, "pace": pace, "pace_to": pace, "reach": reach, "arc": reach * 0.2})
	_rubs_lock.lock()
	if _rubs.size() > 256:
		_rubs.clear()
	_rubs[key] = g
	_rubs_lock.unlock()
	return g


## A hand's unsteadiness on a pose, for a law's `jitter`: a small wander of place (meters) at [param t].
static func jitter_of(law: Dictionary, t: float) -> Vector3:
	var j := float(law.get("jitter", 0.0)) * 0.01
	if j <= 0.0:
		return Vector3.ZERO
	var r := float(law.get("rate", 0.7))
	return Vector3(Formula.noise1(t * r + 3.1), Formula.noise1(t * r + 11.7) * 0.5, Formula.noise1(t * r + 23.9)) * j

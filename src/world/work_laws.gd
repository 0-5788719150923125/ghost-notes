extends RefCounted
class_name WorkLaws

## WorkLaws - the laws an act's tracks follow, worked (next/formats_as_data.md): each a closed form of time, so the same moment
## gives the same value and a render, a scrub and a tool's picture agree. A law is an [ActTrack] already made safe by whoever
## wrote it down ([Motions]); here it is only evaluated - a channel's number ([method scalar]), a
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
static func scalar(law: ActTrack, from: float, t: float, d: float, T: float, feeds := {}) -> float:
	var u := clampf(t / maxf(d, 1e-6), 0.0, 1.0)
	var vars := {"t": t, "u": u, "d": d, "T": T, "n": 0.0}
	var out := from
	match law.law:
		"follow":
			# what the scene feeds it now ([param feeds], by the law's `feed`), or its rest where nothing is
			var fed: Variant = feeds.get(law.feed, null) if not law.feed.is_empty() else null
			var v := float(fed) if (fed is float or fed is int) else law.rest
			out = num(law.value, {"T": T, "v": v}) if law.has_value else v
		"turn":
			var base := num(law.from, vars) if law.has_from else from
			var deg := num(law.rate, vars) * t
			if law.tick > 0:
				# A tick: a jump to the next step, a quick settle past it and back (a clock's second hand) - either way round
				var step := 360.0 / float(law.tick)
				var at := absf(deg) / step
				var whole := floorf(at)
				var into := (at - whole) * step / maxf(absf(num(law.rate, vars)), 1e-6)
				var settle := exp(-into * 18.0) * sin(into * 40.0) * 0.12 * step
				deg = signf(deg) * (whole * step + settle)
			out = base + deg
		"clock":
			# Clockwise seen from where the hinge's axis points: a turn the other way about it
			var hand: Dictionary = CLOCK_HANDS[law.hand]
			var deg := float(hand["rate"]) * t
			var tick := int(hand["tick"])
			if tick > 0:
				var step := 360.0 / float(tick)
				var whole := floorf(deg / step)
				var into := (deg - whole * step) / float(hand["rate"])
				deg = whole * step + exp(-into * 18.0) * sin(into * 40.0) * 0.12 * step
			out = from - law.ahead - deg
		"swing":
			var period := num(law.period, vars)
			vars["n"] = floorf(t / maxf(period, 1e-6))
			var amp := num(law.amount, vars)
			var fade := exp(-t / law.settle) if law.settle > 0.0 else 1.0
			out = from + amp * fade * sin(TAU * (t / maxf(period, 1e-6) + law.phase))
		"to", "write":
			var a := num(law.from, vars) if law.has_from and not (law.from is String) else from
			var b := num(law.value, vars) if not (law.value is String) else from
			out = lerpf(a, b, _eased(law, u, T))
		"path":
			var keys := law.keys
			out = _key_value(keys, 0, vars, from)
			for i in range(keys.size() - 1):
				var k0 := keys[i]
				var k1 := keys[i + 1]
				if u >= k0.at and u <= k1.at:
					var s := Hands.smooth((u - k0.at) / maxf(k1.at - k0.at, 1e-6))
					out = lerpf(_key_value(keys, i, vars, from), _key_value(keys, i + 1, vars, from), s)
					break
				if u > k1.at:
					out = _key_value(keys, i + 1, vars, from)
	if law.jitter > 0.0:
		out += law.jitter * Formula.noise1(t * law.jitter_rate + 17.3)
	return out


## How far a `to` has gone at [param u] through its act (show time [param T]): eased over its `between`, or over its `span` of
## the video where it runs.
static func _eased(law: ActTrack, u: float, T: float) -> float:
	if law.has_span:
		return Hands.ease_by((T - law.span.x) / maxf(law.span.y - law.span.x, 1e-6), law.ease)
	var w := law.between
	return Hands.ease_by((u - w.x) / maxf(w.y - w.x, 1e-6), law.ease)


## Key [param i]'s value, or [param from] for a key that names none (the first, most often).
static func _key_value(keys: Array[PathKey], i: int, vars: Dictionary, from: float) -> float:
	var k := keys[i]
	return num(k.value, vars) if k.has_value else from


## A color under a `to` law at [param t] of [param d]: from [param from] toward its value.
static func tint(law: ActTrack, from: Color, t: float, d: float, T: float) -> Color:
	var u := clampf(t / maxf(d, 1e-6), 0.0, 1.0)
	var a := Color.html(String(law.from)) if law.has_from and law.from is String else from
	var b := Color.html(String(law.value)) if law.value is String else from
	return a.lerp(b, _eased(law, u, T))


## Where a point is under a point law ([method _point_law]'s fields in [param law]) at [param t] of [param
## d]: round its middle [param center] (meters, the set's space, already found), at its fixed place
## [param fixed], or along its keys from [param rest] - every place in meters.
static func point_at(law: PointWay, center: Vector3, fixed: Variant, rest: Vector3, t: float, d: float, T: float) -> Vector3:
	var u := clampf(t / maxf(d, 1e-6), 0.0, 1.0)
	var vars := {"t": t, "u": u, "d": d, "T": T, "n": 0.0}
	if law.has_radius:
		var period := num(law.period, vars)
		vars["n"] = floorf(t / maxf(period, 1e-6))
		var r := law.radius
		var a := deg_to_rad(law.start) + law.dir * TAU * t / maxf(period, 1e-6)
		var lift := num(law.lift, vars)
		# A round is never the same twice ([method Hands.round_of]): the hand's own pace, reach and middle, the same for
		# both ends of a tool so it goes round whole
		if law.has_hand_seed:
			var h := Hands.round_of(t, period, law.hand_seed)
			a += float(h["phase"]) * law.dir
			r *= float(h["radius"])
			center += h["middle"]
		return center + Vector3(cos(a) * r.x, lift, sin(a) * r.y) * 0.01
	if law.has_rub:
		# worked over its place by a verb's law ([method rub_at]): its middle the place it names
		return (fixed if fixed is Vector3 else center) + rub_at(law.rub, t, d, law.hand_seed)
	if fixed is Vector3:
		return fixed
	if not law.keys.is_empty():
		# through its keys, stopping only where it holds or turns back ([method Hands.slopes])
		var at := PackedFloat32Array()
		var v := PackedVector3Array()
		for k in law.keys:
			at.append(k.at)
			v.append(rest + k.by * 0.01)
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
static func jitter_of(law: ActTrack, t: float) -> Vector3:
	var j := law.jitter * 0.01
	if j <= 0.0:
		return Vector3.ZERO
	var r := law.jitter_rate
	return Vector3(Formula.noise1(t * r + 3.1), Formula.noise1(t * r + 11.7) * 0.5, Formula.noise1(t * r + 23.9)) * j

extends RefCounted
class_name Hands

## Hands - how a hand moves a thing (next/table_physics.md). Nobody is in the chair, but what moves moves as if held. Every move
## [CardsWork] plays is shaped here, from what the study of reaching has measured, each with a share of its own drawn from its
## act's seed - no two alike, every one a function of its act's time:
##
##   - minimum jerk in time (Flash and Hogan, 1985), skewed so a thing slows longer into a careful placing than it took to leave
##     (MacKenzie et al., 1987: the deceleration phase lengthens with the precision asked);
##   - a path that bows a little to one side (point-to-point hand paths are gently curved - Morasso, 1981), and a lift that rises
##     early and comes down late: lifted before it travels, lowered after it arrives;
##   - a held thing lags its hand, tilted as a pendulum from the grip by the hand's acceleration - back as it sets off, forward as
##     it stops (a carried liquid sloshes from the same acceleration);
##   - a held thing is never still: a slow drift and a smaller quicker waver while it is off the table, none where it rests - so a
##     move still begins and ends exactly where it was sent;
##   - a round is never the same twice: a stir's or a grind's pace, radius and middle wander a little.
##
## Pure functions of their arguments: [CardsWork] and its checker, the physics' bake and a picture all get the same move.

## The peak of a move's speed comes early by this much ([method timing]: a warp of time, 0 for the textbook's even
## minimum jerk) - a peak at 44% of the move, the slower half spent placing it.
const SKEW := 0.25
## A path's BOW to one side ([method carried]): a share of the distance, drawn between these, never more than BOW_MOST
## (meters) - and none on a move shorter than BOW_FROM.x, all of it from BOW_FROM.y.
const BOW := Vector2(0.015, 0.045)
const BOW_MOST := 0.012
const BOW_FROM := Vector2(0.02, 0.08)
## A lift's shape over the move's time ([method lift_at]): t^a (1 - t)^b, at its highest at a / (a + b) of the way.
const LIFT_SHAPE := Vector2(2.0, 3.0)
## A held thing's lag ([method lean]): this share of the angle a hanging thing would swing to under the hand's
## acceleration (the grip holds the rest), never more than LEAN_MOST (radians).
const LAG := 0.6
const LEAN_MOST := 0.14
## How far through a move its unsteadiness grows from nothing, and dies back to nothing ([method held]).
const HELD_IN := 0.18
## The drift of a held thing ([method drift]): each wave's frequency range (hertz), how far it moves the thing (meters)
## and how far it turns it (radians) - a slow drift, a waver over it, and a faint quick one - and how much of it is up
## and down.
const DRIFT := [
	{"hz": Vector2(0.3, 0.55), "move": 0.0008, "turn": 0.008},
	{"hz": Vector2(0.9, 1.5), "move": 0.00035, "turn": 0.004},
	{"hz": Vector2(2.3, 3.4), "move": 0.00012, "turn": 0.0015},
]
const DRIFT_UP := 0.5
## A hand holding a thing up, waiting, sways this many times as much as one moving it with care: an arm held out sways
## millimeters, where a stroke of a knife or a cork brought to a mouth is steady to a fraction of one - at that drift a held thing
## looks perfectly still.
const HOLD_SWAY := 3.0
## A round's wander ([method round_of]): how far its phase leads and lags (radians), how much its radius breathes (a
## share), and how far its middle wanders (meters), each over a few rounds.
const ROUND_PHASE := 0.2
const ROUND_RADIUS := 0.08
const ROUND_WANDER := 0.0012
const GRAVITY := 9.81


## Minimum jerk over 0..1 ([method Ease.smoother]).
static func smooth(x: float) -> float:
	return Ease.smoother(x)


## A move's progress at [param lin] of its time: minimum jerk through time warped by [param skew] (its speed's peak
## early, the placing slow).
static func timing(lin: float, skew := SKEW) -> float:
	var x := clampf(lin, 0.0, 1.0)
	return Ease.smoother(x + skew * x * (1.0 - x))


## A lift's height at [param lin] of the move, as a share of the most it rises: zero at both ends and level there,
## highest early.
static func lift_at(lin: float) -> float:
	var x := clampf(lin, 0.0, 1.0)
	var a := LIFT_SHAPE.x
	var b := LIFT_SHAPE.y
	var top := a / (a + b)
	return pow(x, a) * pow(1.0 - x, b) / (pow(top, a) * pow(1.0 - top, b))


## [param seed]'s share in 0..1 for [param salt].
static func share(seed: int, salt: int) -> float:
	return float(hash([seed, salt, "hand"]) & 0xFFFFFF) / float(0x1000000)


## Where a carried thing is at [param lin] of its move from [param a] to [param b] (meters), rising [param lift] meters on the
## way: minimum jerk along the way, or - [param ma], [param mb] not both zero (a move going on through its places) - the cubic
## through them with those slopes (meters, per the whole move); bowed to the side [param seed] draws; lifted early, lowered late.
## Up clear first, down among them last ([param rise], meters): it goes across only once it has risen [code]rise.x[/code], and is
## across before it comes down past [code]rise.y[/code] - a jar taken from among others comes up straight before it goes, and is
## let down straight among those where it goes (else it knocks the next).
static func carried(a: Vector3, b: Vector3, ma: Vector3, mb: Vector3, lift: float, lin: float, seed: int,
	rise := Vector2.ZERO) -> Vector3:
	var x := clampf(lin, 0.0, 1.0)
	var span := across(lift, rise)
	var h := clampf((x - span.x) / maxf(span.y - span.x, 1e-6), 0.0, 1.0)
	var p := a.lerp(b, timing(h)) if ma == Vector3.ZERO and mb == Vector3.ZERO else hermite(a, b, ma, mb, h)
	return p + bow(a, b, h, seed) + Vector3(0.0, lift * lift_at(x), 0.0)


## The stretch of a move ([param lift] meters at its highest) it goes across in: from when it has risen [code]rise.x[/code] to
## when it comes back down to [code]rise.y[/code] - shares of the move ([method carried]).
static func across(lift: float, rise: Vector2) -> Vector2:
	var top := LIFT_SHAPE.x / (LIFT_SHAPE.x + LIFT_SHAPE.y)
	var out := Vector2(0.0, 1.0)
	if lift <= 0.0:
		return out
	if rise.x > 0.0:
		var lo := 0.0
		var hi := top
		for _k in 24:
			var mid := (lo + hi) * 0.5
			if lift * lift_at(mid) < rise.x:
				lo = mid
			else:
				hi = mid
		out.x = hi
	if rise.y > 0.0:
		var lo := top
		var hi := 1.0
		for _k in 24:
			var mid := (lo + hi) * 0.5
			if lift * lift_at(mid) >= rise.y:
				lo = mid
			else:
				hi = mid
		out.y = lo
	if out.y - out.x < 0.2:
		var mid := (out.x + out.y) * 0.5
		out = Vector2(maxf(mid - 0.1, 0.0), minf(mid + 0.1, 1.0))
	return out


## The bow of a move from [param a] to [param b] at [param lin]: across the way, level, to the side [param seed] draws -
## nothing at either end, its slope nothing there too (a run of moves through its places stays smooth where they meet).
static func bow(a: Vector3, b: Vector3, lin: float, seed: int) -> Vector3:
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var dist := flat.length()
	if dist < BOW_FROM.x:
		return Vector3.ZERO
	var side := Vector3(-flat.z, 0.0, flat.x) / dist
	var amount := minf(lerpf(BOW.x, BOW.y, share(seed, 1)) * dist, BOW_MOST) * smoothstep(BOW_FROM.x, BOW_FROM.y, dist)
	var way := 1.0 if share(seed, 2) < 0.5 else -1.0
	var s := sin(PI * clampf(lin, 0.0, 1.0))
	return side * (amount * way * s * s)


## The lag of a thing held while it moves along [param where] (a Callable of 0..1 through the move, giving its place in
## meters) at [param lin], the move taking [param seconds]: the turn its hand's acceleration swings it by - its top
## toward the way the hand speeds it, as a thing hanging from a grip swings back - none at rest.
static func lean(where: Callable, lin: float, seconds: float) -> Basis:
	var x := lean_x(lin)
	return lean_of(where.call(x + LEAN_DL), where.call(x), where.call(x - LEAN_DL), lin, seconds)


## How far apart [method lean] samples its way (a share of the move).
const LEAN_DL := 0.01


## Where [method lean] samples its way at [param lin]: at this, and [constant LEAN_DL] either side of it.
static func lean_x(lin: float) -> float:
	return clampf(lin, LEAN_DL, 1.0 - LEAN_DL)


## [method lean] from its way's places [param ahead], [param at] and [param behind], at [method lean_x] and [constant LEAN_DL]
## either side of it.
static func lean_of(ahead: Vector3, at: Vector3, behind: Vector3, lin: float, seconds: float) -> Basis:
	var dl := LEAN_DL
	var dt := dl * maxf(seconds, 0.05)
	var acc: Vector3 = (ahead - 2.0 * at + behind) / (dt * dt)
	# at its very ends the move is at rest: no lag, so it stands where it was set
	acc *= smoothstep(0.0, 0.06, lin) * smoothstep(0.0, 0.06, 1.0 - lin)
	var flat := Vector3(acc.x, 0.0, acc.z)
	var amount := flat.length()
	if amount < 1e-4:
		return Basis.IDENTITY
	var angle := minf(atan2(amount, GRAVITY + acc.y) * LAG, LEAN_MOST)
	return Basis(Vector3.UP.cross(flat / amount).normalized(), angle)


## How held a thing is at [param lin] of a stretch it is held over: nothing at its ends, where it rests, wholly between.
static func held(lin: float) -> float:
	return smoothstep(0.0, HELD_IN, lin) * smoothstep(0.0, HELD_IN, 1.0 - lin)


## A held thing's drift at show time [param T] (its waves keep going through one move after another), as much of it as
## [param amount] (0..1, [method held]; to [constant HOLD_SWAY] for a thing held up between moves): `[place (meters), turn]`.
static func drift(T: float, seed: int, amount: float) -> Array:
	if amount <= 0.0:
		return [Vector3.ZERO, Basis.IDENTITY]
	var p := Vector3.ZERO
	var r := Vector3.ZERO
	for i in DRIFT.size():
		var w: Dictionary = DRIFT[i]
		var hz: Vector2 = w["hz"]
		for c in 3:
			var f := lerpf(hz.x, hz.y, share(seed, 10 + i * 6 + c))
			var ph := TAU * share(seed, 40 + i * 6 + c)
			var s := sin(TAU * f * T + ph)
			p[c] += s * float(w["move"]) * (DRIFT_UP if c == 1 else 1.0)
			r[c] += sin(TAU * f * 0.83 * T + ph * 1.7) * float(w["turn"])
	return [p * amount, Basis.from_euler(r * amount)]


## The fastest a held thing's drift ever moves it (meters a second): every wave at its quickest, all at once - what a
## thing held still is still to within.
static func drift_most() -> float:
	var most := 0.0
	for w: Variant in DRIFT:
		most += TAU * float(((w as Dictionary)["hz"] as Vector2).y) * float((w as Dictionary)["move"]) \
			* sqrt(2.0 + DRIFT_UP * DRIFT_UP)
	return most


## A round's wander at [param t] seconds into a law going round every [param period] seconds: `{phase (radians, added to
## where round it is), radius (a factor), middle (meters, added)}` - for a stir or a grind, its two ends taking the same.
static func round_of(t: float, period: float, seed: int) -> Dictionary:
	var p := maxf(period, 0.1)
	var phase := ROUND_PHASE \
		* (0.65 * sin(TAU * t / (p * 2.7) + TAU * share(seed, 70)) + 0.35 * sin(TAU * t / (p * 1.3) + TAU * share(seed, 71)))
	var radius := 1.0 + ROUND_RADIUS * sin(TAU * t / (p * 3.3) + TAU * share(seed, 72))
	var middle := Vector3(sin(TAU * t / 7.1 + TAU * share(seed, 73)), 0.0, sin(TAU * t / 5.3 + TAU * share(seed, 74))) \
		* ROUND_WANDER
	return {"phase": phase, "radius": radius, "middle": middle}


## Through its places, never stopping at one: each place's slope, for values [param v] at times [param at] - Steffen's monotone
## cubic: where a value goes on the same way it goes on through, where it holds or turns back it stops there, and it never passes
## beyond a place (a move kept low never dips through what it is kept above). [param m0] and [param m1]: the slopes at the first
## and the last (at rest, zero).
static func slopes(at: PackedFloat32Array, v: PackedVector3Array, m0 := Vector3.ZERO, m1 := Vector3.ZERO) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(v.size())
	for i in v.size():
		if i == 0 or i == v.size() - 1:
			out[i] = m0 if i == 0 else m1
			continue
		var h0 := maxf(at[i] - at[i - 1], 1e-6)
		var h1 := maxf(at[i + 1] - at[i], 1e-6)
		var m := Vector3.ZERO
		for c in 3:
			var d0 := (v[i][c] - v[i - 1][c]) / h0
			var d1 := (v[i + 1][c] - v[i][c]) / h1
			if d0 * d1 > 0.0:
				var p := (d0 * h1 + d1 * h0) / (h0 + h1)
				m[c] = 2.0 * signf(d0) * minf(minf(absf(d0), absf(d1)), 0.5 * absf(p))
		out[i] = m
	return out


## From [param a] to [param b] over 0..1 ([param s]), leaving with slope [param ma] and arriving with [param mb] (each
## per the whole stretch): a cubic through both - and, both at rest, minimum jerk ([method Ease.smoother]), as a single move is.
static func hermite(a: Vector3, b: Vector3, ma: Vector3, mb: Vector3, s: float) -> Vector3:
	var u := clampf(s, 0.0, 1.0)
	if ma == Vector3.ZERO and mb == Vector3.ZERO:
		return a.lerp(b, Ease.smoother(u))
	var u2 := u * u
	var u3 := u2 * u
	return a * (2.0 * u3 - 3.0 * u2 + 1.0) + ma * (u3 - 2.0 * u2 + u) + b * (3.0 * u2 - 2.0 * u3) + mb * (u3 - u2)


## The value at [param x] through values [param v] at times [param at] with slopes [param m] ([method slopes]): held
## at the first before it, at the last after.
static func through(at: PackedFloat32Array, v: PackedVector3Array, m: PackedVector3Array, x: float) -> Vector3:
	if v.is_empty():
		return Vector3.ZERO
	if x <= at[0]:
		return v[0]
	for i in v.size() - 1:
		if x <= at[i + 1]:
			var h := maxf(at[i + 1] - at[i], 1e-6)
			return hermite(v[i], v[i + 1], m[i] * h, m[i + 1] * h, (x - at[i]) / h)
	return v[v.size() - 1]


## [param x] through [param kind]'s ease: "both" minimum jerk, "in" and "out" cubic, "none" linear ([Ease]); any other name
## is reported and eased as "both".
static func ease_by(x: float, kind: String) -> float:
	match kind:
		"both":
			return Ease.smoother(x)
		"in":
			return Ease.in_cubic(x)
		"out":
			return Ease.out_cubic(x)
		"none":
			return Ease.linear(x)
	Ease.report(kind, "a hand's ease (both, in, out, none)")
	return Ease.smoother(x)

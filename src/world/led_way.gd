extends RefCounted
class_name LedWay

## LedWay - a way that is a creature's own, the camera going with it ([Passes]' `led`): one of the show's creatures ([Creatures])
## swims or flies the way's `path` over the whole of its turn, lazily - kicking and gliding, lingering where it is told to, never
## quite on its line ([constant SCHEMA]) - and the camera goes beside it from one place to the next, turned toward what is worth
## seeing only as far as leaves the creature in the frame.
##
## THE CAMERA RIDES A RAIL OF ITS OWN: it goes along with where the creature is headed on the whole ([constant EASES]), never with
## a kick, a glide or a drift, so the creature moves in a frame that is steady; and it is under way from the first frame of its
## turn to the last, so a cut into it or out of it begins and stops nothing.
##
## [Led] is all of it, worked out once its turn's length is known ([method of]) and read by all of them: the camera's shot
## ([method Led.shot]), the creature's flight ([method Led.flight], [method Flights.led]), and how its body goes about it - the
## way it faces, how it bends into a turn, how hard its tail works and how what hangs from it swings ([method Led.gait], [method
## Led.hung], [PropBody]) - so none ever part. A pure function of the turn's time and the way's name: a render, a scrub and the
## live show agree.
##
## THE CAMERA'S OWN WAY IS NOT MOVED OUT OF WHAT STANDS: it keeps where it is told to, so its places are through open water or
## air.
##
## Test: tests/world/led_way_unit.gd.

const POINT := {"type": "list", "of": {"type": "number"}}
const SCHEMA := {"type": "record", "blurb": "The way is a creature's own: it goes along `path` over the whole of the turn, and the camera goes with it, keeping it in the frame, in place of flying the path itself. Several ways led by one creature, each handing over with a `glide` of 0, are one creature followed from place to place in cuts. A creature that leads any way is seen in those alone.", "fields": {
	"by": {"type": "text", "required": true,
		"blurb": "The creature: its key in the plan (`creature_1`), or its name."},
	"camera": {"type": "list", "required": true, "length": true, "of": POINT,
		"blurb": "Where the camera is from the creature, [[right, up, ahead], ...] (m; `ahead` below 0 is behind it), one kept throughout or several gone through in order, evenly over the turn, as smoothly in near as far. One move a shot is steadiest: [[2, 1, -6], [3, 0.5, -3.5]] a slow push in, [[3, 0.5, -4], [4, 6, -40]] a pull far back. Never nearer than three of its lengths."},
	"turns_with": {"type": "toggle", "default": true,
		"blurb": "Whether those places turn as it turns. Off, they are by the compass: x, y and z from it, for a wide shot that holds still as it goes about."},
	"toward": {"type": "list", "length": true, "of": POINT, "default": [],
		"blurb": "Places worth seeing, [[x, y, z], ...] (m), gone through in order: the frame is turned toward each as far as `turned` says while the creature stays in it. None: it looks at the creature."},
	"turned": {"type": "list", "of": {"type": "number"}, "default": [1.0],
		"blurb": "How far the frame is turned toward them, 0 the creature in the middle to 1 the creature near its edge: one throughout, or several gone through in order."},
	"lingers": {"type": "list", "of": POINT, "default": [],
		"blurb": "Where it all but stops to nose at something, [[at, seconds], ...]: `at` how far into its turn, 0 to 1."},
	"kicks": {"type": "fraction", "default": 0.45,
		"blurb": "How unevenly it goes: 0 at one speed, 1 in kicks with long glides between."},
	"wander": {"type": "centimeters", "max": 400.0, "default": 0.25,
		"blurb": "How far off its path it drifts (m)."},
	"shines": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "How far the light it carries reaches (m), several gone through in order over the turn: a glow that swells until it lights a whole hall. None: as far as its own `reach`."}}}

## How often its places are kept (s), and how long before and after its turn it is followed: its body comes after its head, and
## the camera eases over what it is about to do.
const STEP := 0.1
const ROUND := 6.0
## How long the camera takes to go along with a change of its speed and of its heading (s, either side).
const EASES := 4.5
const TURNS := 4.0
## How long the creature itself takes to come round to another way (s, either side), how far ahead and behind along its way it
## takes that from (s, at the speed it goes on the whole), and how much of its drift it turns into.
const COMES_ROUND := 0.8
const LOOKS_ON := 0.7
const INTO_DRIFT := 0.35
## How far it casts about with its head as it lingers (radians, either way), and how level it keeps for how steeply it goes.
const CASTS := 0.2
const LEVEL := 0.7
## How far it bends and banks for how fast it turns (radians for a radian a second), and the most of either.
const BENDS := 0.75
const BENDS_MOST := 0.6
const BANKS := 0.3
const BANKS_MOST := 0.3
## How slowly it goes while it lingers, a share of its speed.
const LINGERS_AT := 0.14
## A kick and the glide after it (s), the least and the most.
const KICK := Vector2(2.2, 4.4)
## How far off the middle the creature may be put, a share of the half-frame across.
const EDGE := 0.5
## ...and how far it may drift before the frame gives way to keep it, and how softly it does.
const STAYS := 0.78
const GIVES := 0.07
## What hangs from it ([method Led.hung]): how often it swings (Hz), how soon that dies in water (a share of critical), and how
## finely it is worked (s).
const SWINGS := 0.62
const DIES := 0.3
const HUNG_STEP := 1.0 / 40.0


## A creature's way over a turn of [member lasts] seconds, and the camera's beside it.
class Led:
	var lasts := 0.0
	var by := ""
	## Where it is every [constant LedWay.STEP] seconds from [constant LedWay.ROUND] before its turn (m), where the camera takes
	## it to be, and the way it heads there (radians about the vertical, unwound).
	var at := PackedVector3Array()
	var eased := PackedVector3Array()
	var heads := PackedFloat32Array()
	var lens := 60.0
	var mini := 0.0
	var turns_with := true
	var toward := PackedVector3Array()
	var turned := PackedFloat32Array()
	var shines := PackedFloat32Array()         # logs of meters
	var _ways: Array[PackedFloat32Array] = []   # the camera's places: which way each is (x, y, z) and the log of how far
	## At each step the way it faces, how far it bends into its turn and banks (radians, left above 0), how hard its tail works (0
	## gliding to 1), and how many beats it has made, for one that beats once a second.
	var faces := PackedVector3Array()
	var bends := PackedFloat32Array()
	var banks := PackedFloat32Array()
	var works := PackedFloat32Array()
	var beaten := PackedFloat32Array()

	## Where it is [param t] seconds into its turn.
	func place(t: float) -> Vector3:
		return _in(at, t)

	func _in(list: PackedVector3Array, t: float) -> Vector3:
		var k := (t + ROUND) / STEP
		var last := list.size() - 1
		var i := clampi(int(floorf(k)), 0, last - 1)
		return list[i].cubic_interpolate(list[i + 1], list[maxi(i - 1, 0)], list[mini(i + 2, last)], clampf(k - i, 0.0, 1.0))

	## Which way it heads then, as the camera takes it.
	func heading(t: float) -> float:
		return _of(heads, t)

	func _of(list: PackedFloat32Array, t: float) -> float:
		var k := (t + ROUND) / STEP
		var last := list.size() - 1
		var i := clampi(int(floorf(k)), 0, last - 1)
		return cubic_interpolate(list[i], list[i + 1], list[maxi(i - 1, 0)], list[mini(i + 2, last)], clampf(k - i, 0.0, 1.0))

	## How its body goes then.
	func gait(t: float) -> Gait:
		var g := Gait.new()
		g.bend = _of(bends, t)
		g.works = clampf(_of(works, t), 0.0, 1.0)
		g.beaten = _of(beaten, t)
		return g

	## How far what hangs from the front of one [param long] (m) that beats [param beats] times a second lags behind it, all
	## through its turn: a weight on a springy stalk, thrown back by a kick, swung out by a turn and by its own head's going from
	## side to side ([method PropBody.sways], [param sway] of it), and settling. Begun before the turn, so it is already swinging
	## at a cut.
	func hung(long: float, beats: float, sway: float) -> Hung:
		var h := Hung.new()
		var w := TAU * SWINGS
		var n := int(ceilf((lasts + ROUND * 2.0) / HUNG_STEP)) + 1
		h.lag.resize(n)
		var before := _hangs_at(-ROUND, long, beats, sway)
		var here := _hangs_at(-ROUND + HUNG_STEP, long, beats, sway)
		var off := Vector3.ZERO
		var goes := Vector3.ZERO
		for i in n:
			h.lag[i] = off
			var next := _hangs_at(-ROUND + HUNG_STEP * (i + 2), long, beats, sway)
			var pull := (next - here * 2.0 + before) / (HUNG_STEP * HUNG_STEP)
			goes += (-off * w * w - goes * 2.0 * DIES * w - pull) * HUNG_STEP
			off += goes * HUNG_STEP
			before = here
			here = next
		return h

	# Where the front of one `long` that it hangs from is `t` seconds into its turn.
	func _hangs_at(t: float, long: float, beats: float, sway: float) -> Vector3:
		var on := clampf(t, STEP - ROUND, lasts + ROUND - STEP)
		var face := _in(faces, on).normalized()
		var across := Vector3.UP.cross(face).normalized()
		return _in(at, on) + across * long * PropBody.sways(0.1, _of(beaten, on) * beats * TAU) * sway \
			* PropBody.works_at(_of(works, on))

	## How far its light reaches then (m), below 0 where the way does not say.
	func shine(t: float) -> float:
		return exp(Passes.through(shines, t / lasts)) if not shines.is_empty() else -1.0

	## The camera's shot then.
	func shot(t: float) -> EyeShot:
		var x := clampf(t / lasts, 0.0, 1.0)
		var way := Vector3(Passes.through(_ways[0], x), Passes.through(_ways[1], x), Passes.through(_ways[2], x))
		way = way.normalized() * exp(Passes.through(_ways[3], x))
		var near := _in(eased, t)
		if turns_with:
			# (right, up and ahead of it, level however it climbs)
			way = Basis(Vector3.UP, heading(t)) * Vector3(-way.x, way.y, way.z)
		var eye := near + way
		var look := near - eye
		if not toward.is_empty():
			var place_there := Passes.turned_through(toward, x) if toward.size() > 1 else toward[0]
			look = LedWay.turned_to(look, place_there - eye, clampf(Passes.through(turned, x), 0.0, 1.0), lens)
		look = LedWay.kept_in(look, place(t) - eye, lens)
		var s := EyeShot.of(eye, eye + look, lens, mini)
		s.cleared = true
		return s

	## It as the small agents fly it, its turn begun at show time [param since].
	func flight(since: float) -> Flights.Flight:
		var f := Flights.Flight.new()
		f.points = at
		f.times.resize(at.size())
		f.vels.resize(at.size())
		for i in at.size():
			f.times[i] = since - ROUND + STEP * i
			f.vels[i] = (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]) \
				/ (STEP * (2.0 if i > 0 and i < at.size() - 1 else 1.0))
		f.tracks = PackedStringArray(["led"])
		f.track_times = PackedFloat32Array([since])
		f.faces = faces
		f.banks = banks
		f.gone = since + lasts + ROUND
		return f


## How a creature's body goes at a moment of its way: how far it bends into its turn (radians over the whole of it), how hard its
## tail works (0 to 1), and how many beats it has made, for one that beats once a second.
class Gait:
	var bend := 0.0
	var works := 1.0
	var beaten := 0.0


## How far what hangs from it lags behind it (m, the world's axes), all through its turn.
class Hung:
	var lag := PackedVector3Array()

	func at(t: float) -> Vector3:
		var k := (t + ROUND) / HUNG_STEP
		var last := lag.size() - 1
		var i := clampi(int(floorf(k)), 0, last - 1)
		return lag[i].cubic_interpolate(lag[i + 1], lag[maxi(i - 1, 0)], lag[mini(i + 2, last)], clampf(k - i, 0.0, 1.0))


## Look [param look] turned toward [param place] (both from the eye) as far as keeps what was looked at in a frame [param lens]
## degrees across, [param by] (0 to 1) of that.
static func turned_to(look: Vector3, place: Vector3, by: float, lens: float) -> Vector3:
	var apart := look.angle_to(place)
	var axis := look.cross(place)
	if by <= 0.0 or apart < 1e-4 or axis.length() < 1e-9:
		return look
	var most := atan(tan(deg_to_rad(lens) * 0.5) * EDGE)
	# (it slows into the edge, never stops at it)
	return look.rotated(axis.normalized(), most * tanh(apart / most) * by)


## Look [param look] given way toward [param place] (both from the eye) as far as keeps that in a frame [param lens] degrees
## across: not at all while it is well inside, ever more as it nears [constant STAYS] of the half-frame.
static func kept_in(look: Vector3, place: Vector3, lens: float) -> Vector3:
	var apart := look.angle_to(place)
	var axis := look.cross(place)
	if apart < 1e-4 or axis.length() < 1e-9:
		return look
	var most := atan(tan(deg_to_rad(lens) * 0.5) * STAYS)
	var soft := most * GIVES
	var over := (apart - most) / soft
	return look.rotated(axis.normalized(), soft * (log(1.0 + exp(over)) if over < 40.0 else over))


## Way [param led] ([constant SCHEMA], its lengths in m) along [param line] ([method Passes.of]'s, evenly spaced) over a turn of
## [param lasts] seconds, its frame [param lens] degrees across and [param mini] a miniature, drawn by [param salt].
static func of(led: Dictionary, line: PackedVector3Array, lasts: float, lens: float, mini: float, salt: int) -> Led:
	var t := Led.new()
	t.lasts = maxf(lasts, 0.1)
	t.by = String(led["by"])
	t.lens = lens
	t.mini = mini
	t.turns_with = bool(led["turns_with"])
	t.toward = led["toward"]
	t.turned = PackedFloat32Array(led["turned"])
	if t.turned.is_empty():
		t.turned = PackedFloat32Array([1.0])
	for m: float in led["shines"]:
		t.shines.append(log(maxf(m, 1e-6)))
	for k in 4:
		t._ways.append(PackedFloat32Array())
	for p: Vector3 in led["camera"]:
		var far := maxf(p.length(), 1e-6)
		for k in 3:
			t._ways[k].append(p[k] / far)
		t._ways[3].append(log(far))
	var n := int(ceilf((t.lasts + ROUND * 2.0) / STEP)) + 1
	var works := PackedFloat32Array()
	var gone := _gone(n, t.lasts, led, salt, works)
	var drift := float(led["wander"])
	var r := RandomNumberGenerator.new()
	r.seed = salt
	var phases := PackedFloat32Array()
	for k in 6:
		phases.append(r.randf() * TAU)
	var offs := PackedVector3Array()
	for i in n:
		var s := STEP * i - ROUND
		var off := Vector3(sin(s * 0.31 + phases[0]) + 0.5 * sin(s * 0.73 + phases[1]),
			0.6 * sin(s * 0.27 + phases[2]) + 0.3 * sin(s * 0.61 + phases[3]),
			sin(s * 0.36 + phases[4]) + 0.5 * sin(s * 0.67 + phases[5])) * drift / 1.5
		offs.append(off)
		t.at.append(_along(line, gone[i]) + off)
	t.at = _smooth(t.at, STEP * 3.0)
	t.eased = _smooth(_smooth(t.at, EASES), EASES * 0.5)
	t.heads = _headings(t.eased)
	_faced(t, line, gone, offs, led, phases[0])
	_worked(t, works)
	return t


# Which way it faces at each step, and how it bends and banks as it comes round: along its way on the whole, a little into its
# drift, casting about as it lingers. (Never the way it happens to be moving: one all but still would spin on its drift.)
static func _faced(t: Led, line: PackedVector3Array, gone: PackedFloat32Array, offs: PackedVector3Array, led: Dictionary,
		phase: float) -> void:
	var n := gone.size()
	var on := LOOKS_ON / t.lasts
	var ways := PackedVector3Array()
	ways.resize(n)
	for i in n:
		var way := (_along(line, gone[i] + on) - _along(line, gone[i] - on)) / (LOOKS_ON * 2.0)
		way += (offs[mini(i + 1, n - 1)] - offs[maxi(i - 1, 0)]) / (STEP * 2.0) * INTO_DRIFT
		way.y *= LEVEL
		way = way.normalized() if way.length() > 1e-9 else (ways[i - 1] if i > 0 else Vector3.BACK)
		var still := 0.0
		for l: Array in led["lingers"]:
			still = maxf(still, 1.0 - smoothstep(float(l[1]) * 0.4, float(l[1]) * 0.5 + 1.2,
				absf(STEP * i - ROUND - float(l[0]) * t.lasts)))
		ways[i] = way.rotated(Vector3.UP, sin(STEP * i * 1.05 + phase) * CASTS * still)
	ways = _smooth(ways, COMES_ROUND)
	var yaws := PackedFloat32Array()
	yaws.resize(n)
	for i in n:
		ways[i] = ways[i].normalized()
		var yaw := atan2(ways[i].x, ways[i].z)
		yaws[i] = yaw if i == 0 else yaws[i - 1] + wrapf(yaw - yaws[i - 1], -PI, PI)
	var rates := PackedFloat32Array()
	rates.resize(n)
	for i in n:
		rates[i] = (yaws[mini(i + 1, n - 1)] - yaws[maxi(i - 1, 0)]) / (STEP * 2.0)
	rates = _evened(rates, COMES_ROUND)
	t.faces = ways
	for i in n:
		t.bends.append(BENDS_MOST * tanh(rates[i] * BENDS / BENDS_MOST))
		t.banks.append(-BANKS_MOST * tanh(rates[i] * BANKS / BANKS_MOST))


# How hard its tail works at each step, and how many beats that makes: quick and deep as it kicks, slow and shallow as it glides,
# never still, and never starting over.
static func _worked(t: Led, works: PackedFloat32Array) -> void:
	t.works = _evened(works, 0.6)
	var sum := 0.0
	for w in t.works:
		t.beaten.append(sum)
		sum += lerpf(0.5, 1.3, w) * STEP


# `list` with each the mean of those within `secs` of it, nearer ones more.
static func _evened(list: PackedFloat32Array, secs: float) -> PackedFloat32Array:
	var wide := int(secs / STEP)
	var out := PackedFloat32Array()
	out.resize(list.size())
	for i in list.size():
		var sum := 0.0
		var all := 0.0
		for k in range(-wide, wide + 1):
			var w := 1.0 + cos(PI * k / (wide + 1))
			sum += list[clampi(i + k, 0, list.size() - 1)] * w
			all += w
		out[i] = sum / all
	return out


# How far along its line it is at each step (0 to 1 over its turn, and on past either end): its speed the kicks', the lingers' and
# what is left made to come out even. How hard it works for it goes into `works`.
static func _gone(n: int, lasts: float, led: Dictionary, salt: int, works: PackedFloat32Array) -> PackedFloat32Array:
	var kicks := float(led["kicks"])
	var speed := PackedFloat32Array()
	speed.resize(n)
	speed.fill(1.0)
	works.resize(n)
	works.fill(0.5)
	var r := RandomNumberGenerator.new()
	r.seed = hash([salt, "kicks"])
	var i := 0
	while i < n:
		var long := r.randf_range(KICK.x, KICK.y)
		var hard := r.randf_range(0.6, 1.0) * kicks
		var many := maxi(int(long / STEP), 2)
		for k in mini(many, n - i):
			# (quick to gather, long to glide: from low through its most and back to low)
			var u := pow(float(k) / many, 0.6)
			speed[i + k] = 1.0 - hard * 0.55 + hard * sin(PI * u) * sin(PI * u) * 1.1
			# (its tail has done most of its work by the time it is at its fastest)
			var push := sin(PI * minf(pow(float(k) / many, 0.6) * 1.35, 1.0))
			works[i + k] = lerpf(0.5, push * push, minf(hard * 2.0, 1.0))
		i += many
	for l: Array in led["lingers"]:
		var mid := float(l[0]) * lasts + ROUND
		var half := maxf(float(l[1]) * 0.5, 0.1)
		for k in n:
			var off := absf(STEP * k - mid)
			var goes := smoothstep(half * 0.7, half + 1.2, off)
			speed[k] *= lerpf(LINGERS_AT, 1.0, goes)
			works[k] *= lerpf(0.4, 1.0, goes)
	# (a kick is a push through water, never a jerk)
	for _pass in 3:
		var was := speed.duplicate()
		for k in range(1, n - 1):
			speed[k] = was[k] * 0.5 + (was[k - 1] + was[k + 1]) * 0.25
	var out := PackedFloat32Array()
	out.resize(n)
	var sum := 0.0
	for k in n:
		out[k] = sum
		sum += speed[k]
	var a := out[int(ROUND / STEP)]
	var end := (lasts + ROUND) / STEP
	var b := lerpf(out[int(end)], out[mini(int(end) + 1, n - 1)], end - int(end))
	for k in n:
		out[k] = (out[k] - a) / maxf(b - a, 1e-6)
	return out


# The place `x` of the way along `line`, straight on past either end.
static func _along(line: PackedVector3Array, x: float) -> Vector3:
	var last := line.size() - 1
	var k := x * last
	if k < 0.0:
		return line[0] + (line[mini(4, last)] - line[0]) * k / minf(4.0, last)
	if k >= last:
		return line[last] + (line[last] - line[maxi(last - 4, 0)]) * (k - last) / minf(4.0, last)
	return line[int(k)].lerp(line[int(k) + 1], k - int(k))


# `list` with each the mean of those within `secs` of it, nearer ones more.
static func _smooth(list: PackedVector3Array, secs: float) -> PackedVector3Array:
	var wide := int(secs / STEP)
	var out := PackedVector3Array()
	out.resize(list.size())
	for i in list.size():
		var sum := Vector3.ZERO
		var all := 0.0
		for k in range(-wide, wide + 1):
			var w := 1.0 + cos(PI * k / (wide + 1))
			var j := i + k
			# (past either end, as straight on as it goes there)
			var p := list[clampi(j, 0, list.size() - 1)]
			if j < 0:
				p += (list[1] - list[0]) * j
			elif j >= list.size():
				p += (list[-1] - list[-2]) * (j - list.size() + 1)
			sum += p * w
			all += w
		out[i] = sum / all
	return out


# Which way it heads at each step, unwound: the way it has gone and is to go, taken over [constant TURNS] either side.
static func _headings(list: PackedVector3Array) -> PackedFloat32Array:
	var n := list.size()
	var wide := int(TURNS / STEP)
	var raw := PackedFloat32Array()
	raw.resize(n)
	var was := 0.0
	for i in n:
		var d := list[mini(i + wide, n - 1)] - list[maxi(i - wide, 0)]
		var yaw := atan2(d.x, d.z) if Vector2(d.x, d.z).length() > 1e-7 else was
		was = yaw if i == 0 else was + wrapf(yaw - was, -PI, PI)
		raw[i] = was
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var sum := 0.0
		var all := 0.0
		for k in range(-wide, wide + 1):
			var w := 1.0 + cos(PI * k / (wide + 1))
			sum += raw[clampi(i + k, 0, n - 1)] * w
			all += w
		out[i] = sum / all
	return out


## What is wrong with a way's [param led] (as written), a line each, at [param at].
static func problems(led: Variant, path: Array, at: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not led is Dictionary:
		return out
	var d: Dictionary = led
	if path.size() < 2:
		out.append("%s: what a creature leads has a `path` of two places or more" % at)
	for k: String in ["camera", "toward"]:
		for p: Variant in d.get(k, []) if d.get(k) is Array else []:
			if not p is Array or (p as Array).size() != 3 or (p as Array).any(func(v: Variant) -> bool: return not Schema.is_number(v)):
				out.append("%s.%s: each is three numbers" % [at, k])
				break
	if (d.get("camera", []) as Array).is_empty():
		out.append("%s.camera: one place or more, each [right, up, ahead]" % at)
	for l: Variant in d.get("lingers", []):
		if not l is Array or (l as Array).size() != 2 or not Schema.is_number(l[0]) or float(l[0]) < 0.0 or float(l[0]) > 1.0:
			out.append("%s.lingers: each is [how far into its turn from 0 to 1, seconds]" % at)
			break
	return out


## Way [param led] as written and filled, its lengths in m and its lists typed: what [method of] takes. [param place] (a written
## place -> m) says where `toward` is.
static func read(led: Dictionary, place: Callable) -> Dictionary:
	var out := {"by": String(led["by"]), "turns_with": bool(led["turns_with"]), "turned": led["turned"],
		"lingers": led["lingers"],
		"kicks": float(led["kicks"]), "wander": float(led["wander"]) * 0.01}
	var camera := PackedVector3Array()
	for p: Array in led["camera"]:
		camera.append(Vector3(float(p[0]), float(p[1]), float(p[2])) * 0.01)
	out["camera"] = camera
	var toward := PackedVector3Array()
	for p: Array in led["toward"]:
		toward.append(place.call(p))
	out["toward"] = toward
	out["shines"] = (led["shines"] as Array).map(func(m: Variant) -> float: return float(m) * 0.01)
	return out

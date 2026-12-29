extends RefCounted
class_name EyeRoom

## EyeRoom - how far a camera is led aside from its way, all along a show, for nothing that stands to be in it: worked out ahead
## for the whole of each unbroken stretch and looked up by the frame ([method at]), so an eye goes round one side of a tower, or
## over a roof, on one easy curve it began seconds before. Never pushed off a wall as it is met: the shortest way out of a house
## is another from one frame to the next, and an eye that takes it leaps from side to side.
##
##   var room := EyeRoom.planned(runs, seen, boxes, land)     # `seen`: (run, t) -> EyeShot, the way as it is written
##   shot.eye += room.at(t)                                    # and its look with it, so it turns to nothing new
##
## A STRETCH ([param runs], from and to, s) is what is seen with no cut in it, going on under the shot it dissolves into. Only
## where something is near is anything worked: there the eye may be to either side of its way or over it, in steps, and the one
## whole way through those that costs the least is taken ([method _led]) - never in what stands, seldom close to it or facing it
## from close by, as near the written way as that leaves it, as few steps aside as it can. A stretch with no way through in small
## steps is tried in larger ones. Then it is smoothed over as long as each step was kept clear before and after it, so what is
## rounded off is never a corner of a wall.
##
## An eye whose way was led round what stands already ([member EyeShot.cleared]) is left alone.
##
## Pure, for a worker. Test: tests/world/eye_room_unit.gd.

## How often the eye is asked for (s).
const STEP := 0.1
## The room it always keeps from the face of anything (m), and the room it likes; each no more than a share of how far off what it
## looks at is: a beetle filling the frame is seen from nearer.
const LEAST := 0.014
const LEAST_NEAR := 0.07
const LIKED := 0.04
const LIKED_NEAR := 0.2
## How long before and after something the way aside is begun and let go of (s), and the time one is worked with to spare.
const EARLY: Array[float] = [0.9, 0.5, 0.2]
const SPARE := 2.6
## The steps it may be aside to one side, and up; how large they are, in the room it likes, one set tried after another.
const ASIDE := 7
const UP := 9
const SIZES: Array[float] = [0.4, 0.9, 2.0, 4.5]
## What each thing costs: being in what stands, close to it, facing it from close by; a step aside, for as long as it lasts; and
## going a step further aside.
const IN := 400.0
const CLOSE := 0.25
const FACED := 0.12
const OFF := 0.004
const GOING := 1.0
## How far ahead of the eye what it faces is looked for, in the room it likes.
const FACING: Array[float] = [1.5, 4.0]
const WIDE := ASIDE * 2 + 1
const STATES := WIDE * (UP + 1)


## A stretch's way aside: from when (s), and how far at every [constant STEP] of it (m).
class Run:
	var from := 0.0
	var to := 0.0
	var by := PackedVector3Array()


	func at(t: float) -> Vector3:
		if by.is_empty():
			return Vector3.ZERO
		var u := clampf((t - from) / STEP, 0.0, by.size() - 1.0)
		var i := mini(int(u), maxi(by.size() - 2, 0))
		var last := by.size() - 1
		return by[i].cubic_interpolate(by[mini(i + 1, last)], by[maxi(i - 1, 0)], by[mini(i + 2, last)], u - i)


## Everything standing, by where it is: boxes (m) found by the squares of ground they are over.
class Boxes:
	const CELL := 0.12
	## A box over more squares than this is kept by itself: a floor under all of it.
	const MANY := 400
	var lows := PackedVector3Array()
	var highs := PackedVector3Array()
	var _cells := {}
	var _large := PackedInt32Array()

	static func of(from: PackedVector3Array, to: PackedVector3Array) -> Boxes:
		var out := Boxes.new()
		for i in from.size():
			out.add(from[i], to[i])
		return out

	func add(low: Vector3, high: Vector3) -> void:
		var i := lows.size()
		lows.append(low)
		highs.append(high)
		var a := Vector2i(floori(low.x / CELL), floori(low.z / CELL))
		var b := Vector2i(floori(high.x / CELL), floori(high.z / CELL))
		if (b.x - a.x + 1) * (b.y - a.y + 1) > MANY:
			_large.append(i)
			return
		for x in range(a.x, b.x + 1):
			for z in range(a.y, b.y + 1):
				var k := Vector2i(x, z)
				var had: PackedInt32Array = _cells.get(k, PackedInt32Array())
				had.append(i)
				_cells[k] = had

	## Those that come within [param off] of [param p] on the ground (m) and stand higher than [param least], each once.
	func near(p: Vector3, off: float, least: float) -> PackedInt32Array:
		var seen := {}
		for i in _large:
			seen[i] = true
		for x in range(floori((p.x - off) / CELL), floori((p.x + off) / CELL) + 1):
			for z in range(floori((p.z - off) / CELL), floori((p.z + off) / CELL) + 1):
				for i: int in _cells.get(Vector2i(x, z), PackedInt32Array()):
					seen[i] = true
		var out := PackedInt32Array()
		for i: int in seen:
			if highs[i].y > least and p.x > lows[i].x - off and p.x < highs[i].x + off and p.z > lows[i].z - off \
					and p.z < highs[i].z + off:
				out.append(i)
		return out

	## Whether [param p] is within [param room] of any of [param among] (all near it, where none are told).
	func holds(p: Vector3, room: float, among: Variant = null) -> bool:
		for i: int in near(p, room, p.y - room) if among == null else among:
			var lo := lows[i]
			var hi := highs[i]
			if p.x > lo.x - room and p.x < hi.x + room and p.y > lo.y - room and p.y < hi.y + room and p.z > lo.z - room \
					and p.z < hi.z + room:
				return true
		return false


## Where the eye is over one stretch as it is written, a place each [constant STEP]: which way it faces, the room it keeps and
## likes (m; 0 one already led clear), and which way its side is.
class Way:
	var eyes := PackedVector3Array()
	var faces := PackedVector3Array()
	var least := PackedFloat32Array()
	var liked := PackedFloat32Array()
	var sides := PackedVector3Array()


var runs: Array[Run] = []


## The way aside for each of [param spans] (from, to: s of show time, in order), the eye at `t` of span `i` being what [param
## seen] answers for them (an [EyeShot], null for none), among [param boxes] over [param land] (null for none).
static func planned(spans: PackedVector2Array, seen: Callable, boxes: Boxes, land: Landform = null) -> EyeRoom:
	var out := EyeRoom.new()
	for i in spans.size():
		var run := Run.new()
		run.from = spans[i].x
		run.to = spans[i].y
		out.runs.append(run)
		var way := _way(seen.bind(i), spans[i])
		var n := way.eyes.size()
		var spare := ceili(SPARE / STEP)
		var from := -1
		var to := -1
		var windows: Array[Vector2i] = []
		for k in n:
			if way.least[k] <= 0.0 or not (boxes.holds(way.eyes[k], way.liked[k]) or _under(way.eyes[k], way.least[k], land)):
				continue
			if from >= 0 and k - to <= spare * 2:
				to = k
				continue
			if from >= 0:
				windows.append(Vector2i(maxi(from - spare, 0), mini(to + spare, n - 1)))
			from = k
			to = k
		if from >= 0:
			windows.append(Vector2i(maxi(from - spare, 0), mini(to + spare, n - 1)))
		if windows.is_empty():
			continue
		run.by.resize(n)
		for w in windows:
			_lead(way, w, boxes, land, run.by)
	return out


## How far the eye is led aside at show time [param t] (m); [param away]: the eye of the stretch before, still seen as it
## dissolves.
func at(t: float, away := false) -> Vector3:
	var i := runs.size() - 1
	while i > 0 and t < runs[i].from:
		i -= 1
	if away:
		i -= 1
	return runs[i].at(t) if i >= 0 else Vector3.ZERO


# The way as it is written, its side turned with where it is going, never faster than it is seen to turn.
static func _way(seen: Callable, span: Vector2) -> Way:
	var out := Way.new()
	var n := maxi(ceili((span.y - span.x) / STEP), 1) + 1
	for k in n:
		var s: EyeShot = seen.call(minf(span.x + k * STEP, span.y - 1e-4))
		if s == null:
			break
		var off := s.eye.distance_to(s.at)
		out.eyes.append(s.eye)
		out.faces.append((s.at - s.eye) / maxf(off, 1e-6))
		out.least.append(0.0 if s.cleared else minf(LEAST, off * LEAST_NEAR))
		out.liked.append(0.0 if s.cleared else minf(LIKED, off * LIKED_NEAR))
	n = out.eyes.size()
	var side := Vector3.RIGHT
	var raw := PackedVector3Array()
	for k in n:
		var going := out.eyes[mini(k + 5, n - 1)] - out.eyes[maxi(k - 5, 0)]
		var flat := Vector3(-going.z, 0.0, going.x)
		# (hardly moving, its side is as it was)
		if flat.length() > maxf(out.liked[k], 1e-5) * 0.02:
			var now := flat.normalized()
			side = now if raw.is_empty() or now.dot(side) > -0.5 else side
		raw.append(side)
	for k in n:
		var sum := Vector3.ZERO
		for j in range(maxi(k - 6, 0), mini(k + 6, n - 1) + 1):
			sum += raw[j]
		out.sides.append(sum.normalized() if sum.length() > 1e-4 else raw[k])
	return out


static func _under(p: Vector3, room: float, land: Landform) -> bool:
	return land != null and p.y < land.height_at(p.x * 100.0, p.z * 100.0) * 0.01 + room


# The way aside over places `w` of `way`, laid in `by`: begun the earliest, in the smallest steps, that keep it out of everything,
# or those that leave it in the least.
static func _lead(way: Way, w: Vector2i, boxes: Boxes, land: Landform, by: PackedVector3Array) -> void:
	var best := PackedVector2Array()
	var least := 1 << 30
	var costs: Array[PackedFloat32Array] = []
	for early in EARLY:
		for i in SIZES.size():
			if i >= costs.size():
				costs.append(_costs(way, w, SIZES[i], boxes, land))
			var got := _led(way, w, SIZES[i], costs[i], ceili(early / STEP))
			var bad := _met(way, w, got, boxes, land)
			if bad < least:
				least = bad
				best = got
			if bad == 0:
				break
		if least == 0:
			break
	for k in range(w.x, w.y + 1):
		by[k] = _aside(way, k, best[k - w.x])


static func _aside(way: Way, k: int, off: Vector2) -> Vector3:
	return way.sides[k] * off.x + Vector3.UP * off.y


# How many places of `w`, and half way between them, are in something with the way aside `off`.
static func _met(way: Way, w: Vector2i, off: PackedVector2Array, boxes: Boxes, land: Landform) -> int:
	var out := 0
	for k in range(w.x, w.y + 1):
		var room := way.least[k] * 0.8
		if room <= 0.0:
			continue
		var p := way.eyes[k] + _aside(way, k, off[k - w.x])
		out += int(boxes.holds(p, room) or _under(p, room, land))
		if k < w.y:
			var q := way.eyes[k + 1] + _aside(way, k + 1, off[k + 1 - w.x])
			out += int(boxes.holds(p.lerp(q, 0.5), room))
	return out


# What being at each step aside costs at each place of `w`, STATES to a place.
static func _costs(way: Way, w: Vector2i, size: float, boxes: Boxes, land: Landform) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize((w.y - w.x + 1) * STATES)
	for k in range(w.x, w.y + 1):
		var at := (k - w.x) * STATES
		for s in STATES:
			var a := s % WIDE - ASIDE
			var u := s / WIDE
			out[at + s] = OFF * (a * a + u * u)
		var least := way.least[k]
		if least <= 0.0:
			continue
		var liked := way.liked[k]
		var step := liked * size
		var side := way.sides[k]
		var eye := way.eyes[k]
		var next := way.eyes[mini(k + 1, way.eyes.size() - 1)]
		_stood(out, at, eye, side, step, least, IN, boxes)
		_stood(out, at, eye.lerp(next, 0.5), side, step, least, IN, boxes)
		_stood(out, at, eye, side, step, liked, CLOSE, boxes)
		for f in FACING:
			_stood(out, at, eye + way.faces[k] * liked * f, side, step, least, FACED, boxes)
		if land != null:
			for a in WIDE:
				var p := eye + side * (a - ASIDE) * step
				var ground := land.height_at(p.x * 100.0, p.z * 100.0) * 0.01 + least
				for u in UP + 1:
					if p.y + u * step >= ground:
						break
					out[at + u * WIDE + a] += IN
	return out


# `cost` laid on every step aside of `eye` that is within `room` of a box, once however many it is in.
static func _stood(out: PackedFloat32Array, at: int, eye: Vector3, side: Vector3, step: float, room: float, cost: float,
		boxes: Boxes) -> void:
	var held := PackedByteArray()
	for i in boxes.near(eye, ASIDE * step + room, eye.y - room):
		if held.is_empty():
			held.resize(STATES)
		var lo := boxes.lows[i] - Vector3.ONE * room
		var hi := boxes.highs[i] + Vector3.ONE * room
		var u0 := maxi(ceili((lo.y - eye.y) / step), 0)
		var u1 := mini(ceili((hi.y - eye.y) / step) - 1, UP)
		if u1 < u0:
			continue
		# (the steps to its side that are over the box: a stretch of a line through it)
		var from := -float(ASIDE)
		var to := float(ASIDE)
		for axis: Vector3 in [Vector3(side.x, lo.x - eye.x, hi.x - eye.x), Vector3(side.z, lo.z - eye.z, hi.z - eye.z)]:
			var each := axis.x * step
			if absf(each) < 1e-9:
				if axis.y >= 0.0 or axis.z <= 0.0:
					to = -INF
				continue
			from = maxf(from, minf(axis.y / each, axis.z / each))
			to = minf(to, maxf(axis.y / each, axis.z / each))
		if to < from:
			continue
		for a in range(ceili(from - 1e-6), floori(to + 1e-6) + 1):
			for u in range(u0, u1 + 1):
				held[u * WIDE + a + ASIDE] = 1
	for s in held.size():
		if held[s] == 1:
			out[at + s] += cost


# The way through the steps of `costs` that costs the least, each step kept clear `early` places before and after it and smoothed
# over as many: how far aside and up (m) at each place of `w`.
static func _led(way: Way, w: Vector2i, size: float, costs: PackedFloat32Array, early: int) -> PackedVector2Array:
	var n := w.y - w.x + 1
	var kept := _held(costs, n, early)
	# (it sets out from its way and comes back to it, but where the stretch itself begins or ends)
	var loose_from := w.x == 0
	var loose_to := w.y == way.eyes.size() - 1
	var sum := PackedFloat32Array()
	var from := PackedInt32Array()
	from.resize(n * STATES)
	sum.resize(STATES)
	for s in STATES:
		sum[s] = kept[s] if loose_from or s == ASIDE else INF
	for k in range(1, n):
		var now := PackedFloat32Array()
		now.resize(STATES)
		var at := k * STATES
		for u in UP + 1:
			for a in WIDE:
				var s := u * WIDE + a
				var low := sum[s]
				var by := s
				if a > 0 and sum[s - 1] + GOING < low:
					low = sum[s - 1] + GOING
					by = s - 1
				if a < WIDE - 1 and sum[s + 1] + GOING < low:
					low = sum[s + 1] + GOING
					by = s + 1
				if u > 0 and sum[s - WIDE] + GOING < low:
					low = sum[s - WIDE] + GOING
					by = s - WIDE
				if u < UP and sum[s + WIDE] + GOING < low:
					low = sum[s + WIDE] + GOING
					by = s + WIDE
				now[s] = low + kept[at + s]
				from[at + s] = by
		sum = now
	var s := ASIDE
	if loose_to:
		for i in STATES:
			if sum[i] < sum[s]:
				s = i
	var out := PackedVector2Array()
	out.resize(n)
	for k in range(n - 1, -1, -1):
		var step := way.liked[w.x + k] * size
		out[k] = Vector2(s % WIDE - ASIDE, s / WIDE) * step
		s = from[k * STATES + s]
	return _smoothed(out, early, loose_from, loose_to)


# `costs` with each place's the most any place within `early` of it has for the same step aside.
static func _held(costs: PackedFloat32Array, n: int, early: int) -> PackedFloat32Array:
	var out := costs
	var left := early
	# (a window as wide as three, from ones a third as wide)
	while left > 0:
		var by := maxi(ceili(left * 0.5), 1) if left > 2 else 1
		var was := out.duplicate()
		for k in n:
			var at := k * STATES
			var before := maxi(k - by, 0) * STATES
			var after := mini(k + by, n - 1) * STATES
			for s in STATES:
				var v := was[at + s]
				if was[before + s] > v:
					v = was[before + s]
				if was[after + s] > v:
					v = was[after + s]
				out[at + s] = v
		left -= by
	return out


# Smoothed over `early` places to either side in all, three times over: as smooth as it is to look out of.
static func _smoothed(off: PackedVector2Array, early: int, loose_from: bool, loose_to: bool) -> PackedVector2Array:
	var out := off
	var n := off.size()
	for by: int in [ceili(early / 3.0), ceili(early / 3.0), maxi(early - 2 * ceili(early / 3.0), 1)]:
		var was := out.duplicate()
		for k in n:
			var sum := Vector2.ZERO
			for j in range(k - by, k + by + 1):
				if j < 0:
					sum += was[0] if loose_from else Vector2.ZERO
				elif j >= n:
					sum += was[n - 1] if loose_to else Vector2.ZERO
				else:
					sum += was[j]
			out[k] = sum / (by * 2 + 1)
	return out

extends RefCounted
class_name Squares

## Squares - the open ground where ways meet, and ways that go somewhere: what any city's streets and roads are put right by
## ([StreetGrowth] as it grows them, and whatever paints or paves them).
##
## WHERE THREE OR MORE WAYS MEET, or several meet close together, there is one place of the roads' own ground, as large as how
## many come in, how wide they are and how sharply they come together ask ([method of]): two that run into each other at a slant
## are one place till there is room between them. Its outline is uneven ([method edge]).
##
## NO WAY STOPS SHORT: one whose end is near no other is drawn on to the first way ahead of it, else taken back to the last it
## met ([method mended]); one that ends where no street may run ends at the city's edge, and is left.
##
## Pure, for a worker. Test: tests/geometry/squares_unit.gd.

## How much wider than its widest way a place of three ways is, and each way more makes it (shares); the widest it is, in widths
## of that way and cm more.
const WIDER := 0.15
const EACH := 0.16
const MOST := Vector2(2.6, 2.0)
## How near two places are one (cm between their edges), and how far apart two ways are once there is ground between them (a
## share of the narrower).
const GATHER := 1.2
const BETWEEN := 0.7
## How uneven its outline is, a share of its size.
const UNEVEN := 0.14
## How near a way's end is to another to have come to it (cm past both their edges).
const MET := 0.8
const CELL := 8.0
## How far apart the points of what a way is drawn on by are (cm).
const STEP := 3.0


## A place where ways meet: where it is and how far out it goes (cm), and how many ways come in.
class Place:
	extends RefCounted
	var at := Vector2.ZERO
	var size := 0.0
	var ways := 0


## Places, to ask whether a point is on one.
class Open:
	extends RefCounted
	const APART := 20.0
	var places: Array[Place] = []
	var _at := Layouts.Buckets.new(APART)

	func _init(of_places: Array[Place]) -> void:
		places = of_places
		for i in places.size():
			_at.put(places[i].at, i)

	## Whether [param p] is on one, within [param share] of the way from its middle to its edge.
	func holds(p: Vector2, share := 1.0) -> bool:
		for r in 2:
			for square: Array in _at.ring(p, r):
				for e: Array in square:
					var q := places[int(e[1])]
					if p.distance_to(q.at) < Squares.edge(q, p - q.at) * share:
						return true
		return false


## The ways of a city, every piece of each by the ground it crosses: to ask what is near a place.
class Net:
	extends RefCounted
	var ways: Array[PackedVector2Array] = []
	var wide := PackedFloat32Array()
	var _at := {}

	func _init(of_ways: Array[PackedVector2Array], of_wide: PackedFloat32Array) -> void:
		ways = of_ways
		wide = of_wide
		for i in ways.size():
			put(i)

	func put(i: int) -> void:
		for k in ways[i].size() - 1:
			var a := ways[i][k]
			var b := ways[i][k + 1]
			var lo := Vector2i((a.min(b) / CELL).floor())
			var hi := Vector2i((a.max(b) / CELL).floor())
			for z in range(lo.y, hi.y + 1):
				for x in range(lo.x, hi.x + 1):
					# (a long piece aslant goes through few of the squares of its box)
					if hi.x - lo.x > 1 and hi.y - lo.y > 1:
						var mid := (Vector2(x, z) + Vector2.ONE * 0.5) * CELL
						if Geometry2D.get_closest_point_to_segment(mid, a, b).distance_to(mid) > CELL * 0.75:
							continue
					var c := Vector2i(x, z)
					if not _at.has(c):
						_at[c] = []
					(_at[c] as Array).append(Vector2i(i, k))

	func cell(c: Vector2i) -> Array:
		return _at.get(c, [])

	## The nearest way to [param p] but [param but]: `[how far past its edge, which, where on it]`, [] with none within [param
	## most] cm of its edge.
	func nearest(p: Vector2, but: int, most: float) -> Array:
		var out: Array = []
		var best := most
		var r := ceili((most + 4.0) / CELL)
		var c := Vector2i((p / CELL).floor())
		for z in range(c.y - r, c.y + r + 1):
			for x in range(c.x - r, c.x + r + 1):
				for e: Vector2i in cell(Vector2i(x, z)):
					if e.x == but or e.y >= ways[e.x].size() - 1:
						continue
					var q := Geometry2D.get_closest_point_to_segment(p, ways[e.x][e.y], ways[e.x][e.y + 1])
					var d := q.distance_to(p) - wide[e.x] * 0.5
					if d < best:
						best = d
						out = [d, e.x, q]
		return out


## The places where the ways of [param net] meet, each [param larger] times as large as they ask (0: none).
static func of(net: Net, larger := 1.0) -> Array[Place]:
	var out: Array[Place] = []
	if larger <= 0.0:
		return out
	# where two meet: where, which, and where along each
	var at := PackedVector2Array()
	var pairs: Array[Vector2i] = []
	var seen := {}
	for c: Vector2i in net._at:
		var here: Array = net._at[c]
		for m in here.size():
			var e: Vector2i = here[m]
			for n in range(m + 1, here.size()):
				var f: Vector2i = here[n]
				if e.x == f.x:
					continue
				var key := Vector4i(e.x, e.y, f.x, f.y)
				if seen.has(key):
					continue
				seen[key] = true
				var got: Variant = Geometry2D.segment_intersects_segment(net.ways[e.x][e.y], net.ways[e.x][e.y + 1],
					net.ways[f.x][f.y], net.ways[f.x][f.y + 1])
				if got is Vector2:
					at.append(got)
					pairs.append(Vector2i(e.x, f.x))
	for i in net.ways.size():
		var way := net.ways[i]
		for e: int in [0, way.size() - 1]:
			var got := net.nearest(way[e], i, MET)
			if not got.is_empty():
				at.append(got[2])
				pairs.append(Vector2i(i, int(got[1])))
	# those close together are one
	var near := Layouts.Buckets.new(CELL)
	var group := PackedInt32Array()
	for i in at.size():
		group.append(i)
	for i in at.size():
		var own := _reach(net, pairs[i])
		for r in 2:
			for square: Array in near.ring(at[i], r):
				for e: Array in square:
					var j := int(e[1])
					if (e[0] as Vector2).distance_to(at[i]) < own + _reach(net, pairs[j]) + GATHER:
						var a := _root(group, i)
						var b := _root(group, j)
						group[maxi(a, b)] = mini(a, b)
		near.put(at[i], i)
	var groups := {}
	for i in at.size():
		var g := _root(group, i)
		if not groups.has(g):
			groups[g] = []
		(groups[g] as Array).append(i)
	for g: int in groups:
		var p := _place(net, at, pairs, groups[g] as Array)
		if p != null:
			p.size *= larger
			out.append(p)
	return out


static func _reach(net: Net, pair: Vector2i) -> float:
	return minf(net.wide[pair.x], net.wide[pair.y]) * 0.5


static func _root(group: PackedInt32Array, i: int) -> int:
	while group[i] != i:
		i = group[i]
	return i


# The one place of meetings [param who]; null where only two ends come together, as one way going on.
static func _place(net: Net, at: PackedVector2Array, pairs: Array[Vector2i], who: Array) -> Place:
	var mid := Vector2.ZERO
	var ways := {}
	for i: int in who:
		mid += at[i]
		ways[pairs[i].x] = true
		ways[pairs[i].y] = true
	var out := Place.new()
	out.at = mid / float(who.size())
	var spread := 0.0
	for i: int in who:
		spread = maxf(spread, at[i].distance_to(out.at))
	var widest := 0.0
	var arms: Array[Vector3] = []          # each way out of it: where it goes (a unit vector), how wide
	for w: int in ways:
		widest = maxf(widest, net.wide[w])
		var line := net.ways[w]
		var k := 0
		var best := INF
		for j in line.size() - 1:
			var d := Geometry2D.get_closest_point_to_segment(out.at, line[j], line[j + 1]).distance_squared_to(out.at)
			if d < best:
				best = d
				k = j
		for s: int in [-1, 1]:
			var far := _along(line, k, s, out.at, spread + 6.0)
			if far.distance_to(out.at) > spread + net.wide[w] * 0.5 + 1.0:
				var dir := (far - out.at).normalized()
				arms.append(Vector3(dir.x, dir.y, net.wide[w]))
	if arms.size() < 3:
		return null
	out.ways = arms.size()
	out.size = widest * 0.5 * (1.0 + WIDER + EACH * float(arms.size() - 3)) + spread * 0.8
	# two that come in at a slant are one till there is ground between them
	for i in arms.size():
		for j in range(i + 1, arms.size()):
			var a := Vector2(arms[i].x, arms[i].y).angle_to(Vector2(arms[j].x, arms[j].y))
			if absf(a) < 1.1 and absf(a) > 0.05:
				var room := (arms[i].z + arms[j].z) * 0.5 + minf(arms[i].z, arms[j].z) * BETWEEN
				out.size = maxf(out.size, minf(room / (2.0 * sin(absf(a) * 0.5)), widest * 1.6 + 1.0))
	out.size = minf(out.size, widest * MOST.x * 0.5 + MOST.y + spread)
	return out


static func _along(line: PackedVector2Array, k: int, step: int, from: Vector2, far: float) -> Vector2:
	var i := k if step < 0 else k + 1
	while i > 0 and i < line.size() - 1 and line[i].distance_to(from) < far:
		i += step
	var got := line[i]
	if got.distance_to(from) > far:
		got = Geometry2D.get_closest_point_to_segment(from + (got - from).normalized() * far, line[maxi(i - 1, 0)] if step > 0
			else line[mini(i + 1, line.size() - 1)], got)
	return got


## How far out [param place] goes toward [param dir] (cm): uneven, the same for the same place.
static func edge(place: Place, dir: Vector2) -> float:
	var a := dir.angle()
	var salt := place.at.x * 0.37 + place.at.y * 0.61
	return place.size * (1.0 + UNEVEN * (0.6 * sin(a * 3.0 + salt) + 0.4 * sin(a * 5.0 - salt * 1.7)))


## The ways of [param net] gone over till none stops short: an end that meets nothing is drawn on to the first way within [param
## on] cm ahead of it, else taken back to the last way it met; one that meets none at all is taken away. [param may] says of a
## place whether a street may run there, and [param edge_ok] of an end that it is the city's edge. What is left, in the order it
## came: `{ways, wide, drawn_on, taken_back, gone}`.
static func mended(net: Net, on: float, may: Callable, edge_ok: Callable) -> Dictionary:
	var out: Array[PackedVector2Array] = []
	var wide := PackedFloat32Array()
	var counts := Vector3i.ZERO
	# (one taken back may leave another short)
	for _again in 3:
		var was_so := counts
		for i in net.ways.size():
			for last: bool in [true, false]:
				var way := net.ways[i]
				if way.size() < 2:
					break
				var end := way[way.size() - 1] if last else way[0]
				var was := way[way.size() - 2] if last else way[1]
				var dir := (end - was).normalized()
				if not net.nearest(end, i, MET).is_empty() or bool(edge_ok.call(end, dir)):
					continue
				var to := _ahead(net, i, end, dir, on, may)
				if to != Vector2.INF:
					way = way.duplicate()
					if not last:
						way.reverse()
					var n := maxi(1, roundi(end.distance_to(to) / STEP))
					for k in n:
						way.append(end.lerp(to, float(k + 1) / float(n)))
					if not last:
						way.reverse()
					counts.x += 1
				else:
					way = _taken_back(net, i, way, last)
					if way.size() < 2:
						counts.z += 1
					else:
						counts.y += 1
				net.ways[i] = way
				net.put(i)
		if counts == was_so:
			break
	for i in net.ways.size():
		if net.ways[i].size() >= 2:
			out.append(net.ways[i])
			wide.append(net.wide[i])
	return {"ways": out, "wide": wide, "drawn_on": counts.x, "taken_back": counts.y, "gone": counts.z}


# Where a way ending at [param end], going [param dir], comes to another within [param on] cm - straight on, or turning to one
# that is nearer beside it; INF where it does not.
static func _ahead(net: Net, own: int, end: Vector2, dir: Vector2, on: float, may: Callable) -> Vector2:
	if on <= 0.0:
		return Vector2.INF
	var to := Vector2.INF
	var gone := 0.0
	while gone < on and to == Vector2.INF:
		gone += 1.0
		if not bool(may.call(end + dir * gone)):
			break
		var got := net.nearest(end + dir * gone, own, 0.2)
		if not got.is_empty():
			to = got[2]
	var beside := net.nearest(end, own, on)
	if beside.is_empty():
		return to
	var near: Vector2 = beside[2]
	var away := near.distance_to(end)
	if to != Vector2.INF and away * 1.4 > to.distance_to(end) or (near - end).dot(dir) < -0.3 * away:
		return to
	for k in int(away):
		if not bool(may.call(end.lerp(near, float(k) / away))):
			return to
	return near


static func _taken_back(net: Net, own: int, way: PackedVector2Array, last: bool) -> PackedVector2Array:
	var line := way.duplicate()
	if not last:
		line.reverse()
	while line.size() >= 2 and net.nearest(line[line.size() - 1], own, MET).is_empty():
		# (a long piece is cut where it meets something)
		var a := line[line.size() - 2]
		var b := line[line.size() - 1]
		var n := int(a.distance_to(b) / 2.0)
		line.remove_at(line.size() - 1)
		for k in n:
			var p := b.lerp(a, float(k + 1) / float(n + 1))
			if not net.nearest(p, own, MET).is_empty():
				line.append(p)
				return _turned(line, last)
	return _turned(line if line.size() >= 2 else PackedVector2Array(), last)


static func _turned(line: PackedVector2Array, last: bool) -> PackedVector2Array:
	if not last:
		line.reverse()
	return line

extends RefCounted
class_name Grades

## Grades - the level each great road runs at, and the land cut back or banked up to it: a road along one of the [Courses] follows
## the land and climbs no steeper than [constant CLIMB]. A rise a little over it is cut through, a hollow filled, both with sloped
## sides; a hill too deep for a cutting is bored, the land left whole over it and a portal at each end ([member bores]).
##
## Over water it keeps clear of it, so the banks come up to the bridge ([Bridging] reads the land this leaves). Where two roads
## meet the second comes to the first's level.
##
## [method cut] writes the land's own heights ([member Landform.heights]) once, before anything stands on it: whatever asks the
## land its height is told the road's. A grown city's high streets are graded after the great roads ([method street],
## [method RoadStrips.graded]), and a grid's streets, never bored: where a hill is deeper than a cutting they climb it, and
## where it is steeper than a street goes the land is left as it is. Over a gorge they keep the level of its banks' tops, where
## their bridge is. On a strip ([Ribbon]) nothing is bored.
##
## Pure, for a worker. Test: tests/geometry/grades_unit.gd.

## How steep a road climbs (its rise over its run), how far apart it is measured (cm), and how far from the middle it is graded.
const CLIMB := 0.13
const PACE := 3.0
const REACH := 2600.0
## The deepest cutting and the highest bank (cm), and how far their sides run out for each cm of it.
const CUT := 9.0
const BANK := 5.0
const SIDES := 2.0
## The shortest bore (cm): a lower crest is cut through all the same.
const BORE := 24.0
## How far over water a road keeps (cm), and the level ground past each of its edges.
const CLEAR := 1.6
const VERGE := 1.2
## How steep the land is where no street is cut into it (its rise over its run), and how far along one that is measured (cm).
const SHEER := 0.6
const LOOK := 12.0
## The most a road stands up off the land to lie level, for each cm of half its width.
const BENCH := 0.6

## Each stretch of a road under a hill, its line at the road's own level (cm), and how wide that road is.
var bores: Array[PackedVector3Array] = []
var bore_wide := PackedFloat32Array()
var _fixed := {}                # a point of the grid -> its road is done
var _raw := PackedFloat32Array()         # the land before any of it
var _xs := PackedFloat32Array()
var _zs := PackedFloat32Array()


## The roads along [param courses] laid into [param land], whose heights are changed.
static func cut(land: Landform, courses: Array[Courses.Line]) -> Grades:
	var g := Grades.new()
	if land == null or land.heights.is_empty():
		return g
	g._raw = land.heights.duplicate()
	g._zs = land.lines_along()
	if land.strip:
		for i in land.grid:
			g._xs.append(land.rect.position.x + land.rect.size.x * float(i) / float(land.grid - 1))
	else:
		g._xs = g._zs
	for c in courses:
		var wide := float(c.spec.get("road", 0.0))
		if wide <= 0.0:
			continue
		for way in c.within(-1.0, minf(REACH, land.rect.size.x * 0.5), PACE):
			if land.strip:
				g.street(land, way, wide)
			else:
				g._lay(land, way, wide)
	return g


## High street [param line], [param wide] cm wide, laid into [param land] beside the roads done so far.
func street(land: Landform, line: PackedVector2Array, wide: float) -> void:
	if _xs.is_empty() or line.size() < 2:
		return
	var fine := PackedVector2Array([line[0]])
	for k in line.size() - 1:
		var n := maxi(1, roundi(line[k].distance_to(line[k + 1]) / PACE))
		for i in n:
			fine.append(line[k].lerp(line[k + 1], float(i + 1) / float(n)))
	var n := fine.size()
	var ground := PackedFloat32Array()
	var state := PackedByteArray()          # 0 a street's ground, 1 over water by a bridge, 2 none of a street's
	state.resize(n)
	for p in fine:
		ground.append(land.height_at(p.x, p.y))
	var far := roundi(LOOK / PACE)
	for k in n - far:
		if absf(ground[k + far] - ground[k]) > SHEER * LOOK:
			for m in range(k, k + far + 1):
				state[m] = 2
	var i := 0
	while i < n:
		if land.wet_at(fine[i].x, fine[i].y) <= -Bridging.DRY:
			i += 1
			continue
		var j := i
		while j < n - 1 and land.wet_at(fine[j + 1].x, fine[j + 1].y) > -Bridging.DRY:
			j += 1
		var span := Bridging.across(fine, fine[(i + j) / 2], wide, land, land.rect if land.strip else Rect2())
		var a := i
		var b := j
		if span != null:
			while a > 0 and fine[a].distance_to(fine[i]) < Vector2(span.from.x, span.from.z).distance_to(fine[i]):
				a -= 1
			while b < n - 1 and fine[b].distance_to(fine[j]) < Vector2(span.to.x, span.to.z).distance_to(fine[j]):
				b += 1
			for k in range(a, b + 1):
				state[k] = 1
				ground[k] = lerpf(span.from.y, span.to.y, float(k - a) / maxf(float(b - a), 1.0)) - Bridging.OVER
		else:
			# (the bank down to it is no street's)
			while a > 0 and absf(ground[a] - ground[a - 1]) > Bridging.GENTLE * PACE:
				a -= 1
			while b < n - 1 and absf(ground[b] - ground[b + 1]) > Bridging.GENTLE * PACE:
				b += 1
			for k in range(a, b + 1):
				state[k] = 2
		i = maxi(j, b) + 1
	i = 0
	while i < n:
		var j := i
		while j < n and state[j] != 2:
			j += 1
		if j - i >= 3:
			_lay(land, fine.slice(i, j), wide, false, ground.slice(i, j), state.slice(i, j))
		i = maxi(j, i + 1)


## The level a road [param line] (its points [constant PACE] apart) runs at over ground [param ground] (cm a point), where
## [param pinned] is a number at that height whatever the ground.
static func levels(line: PackedVector2Array, ground: PackedFloat32Array, pinned: PackedFloat32Array = PackedFloat32Array()) \
		-> PackedFloat32Array:
	var n := line.size()
	var over := ground.duplicate()
	var under := ground.duplicate()
	_eased(line, over, 1.0)
	_eased(line, under, -1.0)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = minf((over[i] + under[i]) * 0.5, ground[i] + BANK)
	_eased(line, out, 1.0)
	if pinned.size() == n:
		var least := PackedFloat32Array()
		var most := PackedFloat32Array()
		least.resize(n)
		most.resize(n)
		for i in n:
			least[i] = pinned[i] if not is_nan(pinned[i]) else -INF
			most[i] = pinned[i] if not is_nan(pinned[i]) else INF
		_eased(line, least, -1.0)
		_eased(line, most, 1.0)
		for i in n:
			out[i] = maxf(minf(out[i], most[i]), minf(least[i], most[i]))
	return out


# Heights [param h] along [param line] brought to where none is over ([param way] 1) or under (-1) what a road climbs to from its
# neighbors.
static func _eased(line: PackedVector2Array, h: PackedFloat32Array, way: float) -> void:
	for i in range(1, h.size()):
		var up := CLIMB * line[i].distance_to(line[i - 1])
		h[i] = minf(h[i], h[i - 1] + up) if way > 0.0 else maxf(h[i], h[i - 1] - up)
	for i in range(h.size() - 2, -1, -1):
		var up := CLIMB * line[i].distance_to(line[i + 1])
		h[i] = minf(h[i], h[i + 1] + up) if way > 0.0 else maxf(h[i], h[i + 1] - up)


# [param on] and [param carried] are a street's ground and where a bridge carries it, as [method street] finds them.
func _lay(land: Landform, line: PackedVector2Array, wide: float, through := true, on := PackedFloat32Array(),
		carried := PackedByteArray()) -> void:
	var n := line.size()
	var water := float((land.spec["water"] as Dictionary)["level"]) if land.spec.has("water") else -INF
	var ground := PackedFloat32Array()
	var pinned := PackedFloat32Array()
	var wet := PackedByteArray()
	for k in n:
		var p := line[k]
		var h := land.height_at(p.x, p.y)
		ground.append(maxf(on[k] if not on.is_empty() else h, water + CLEAR))
		wet.append(1 if h < water + Bridging.DRY or not carried.is_empty() and carried[k] == 1 else 0)
		pinned.append(h if wet[k] == 0 and _fixed.has(_near(p)) else NAN)
	var level := levels(line, ground, pinned)
	if not through:
		for k in n:
			level[k] = maxf(level[k], ground[k] - CUT)
	# what is under a hill
	var bored := PackedByteArray()
	bored.resize(n)
	var i := 0
	var deep := PackedByteArray()
	for k in n:
		# (the land beside it too: a road along a cliff's foot is under it)
		var dir := (line[mini(k + 1, n - 1)] - line[maxi(k - 1, 0)]).normalized()
		var side := Vector2(-dir.y, dir.x) * (wide * 0.5 + VERGE + _cell(line[k]))
		var most := maxf(land.height_at(line[k].x + side.x, line[k].y + side.y), land.height_at(line[k].x - side.x,
			line[k].y - side.y))
		deep.append(1 if ground[k] - level[k] > CUT or most - level[k] > CUT * 2.0 else 0)
		if not through:
			deep[k] = 0
	while i < n:
		if deep[i] == 0:
			i += 1
			continue
		var j := i
		while j < n - 1 and (deep[j + 1] == 1 or j + 2 < n and deep[j + 2] == 1):
			j += 1
		if float(j - i) * PACE >= BORE:
			var bore := PackedVector3Array()
			# (the cutting before it is level as far as a road's verge past its own end: the hill's face stands there)
			var face := ceili((wide * 0.5 + VERGE) / PACE)
			for k in range(i, j + 1):
				bored[k] = 1
				if k >= i + (face if i > 0 else 0) and k <= j - (face if j < n - 1 else 0):
					bore.append(Vector3(line[k].x, level[k] + Bridging.OVER, line[k].y))
			if bore.size() >= 2:
				bores.append(bore)
				bore_wide.append(wide)
		i = j + 1
	# each point of the land near it: how near, and the road's level there
	var told := {}
	for k in n - 1:
		if wet[k] + wet[k + 1] > 0 and (land.wet_at(line[k].x, line[k].y) > 0.0 or not carried.is_empty()) or bored[k] \
			+ bored[k + 1] == 2:
			continue
		var a := line[k]
		var b := line[k + 1]
		var off := maxf(absf(level[k] - ground[k]), absf(level[k + 1] - ground[k + 1]))
		var cell := _cell(a)
		var core := wide * 0.5 + VERGE + cell
		var past := core + maxf(off * SIDES, cell) + absf(off)
		var lo := Vector2i(_xs.bsearch(minf(a.x, b.x) - past), _zs.bsearch(minf(a.y, b.y) - past))
		var hi := Vector2i(_xs.bsearch(maxf(a.x, b.x) + past), _zs.bsearch(maxf(a.y, b.y) + past))
		var d := b - a
		var l2 := maxf(d.length_squared(), 1e-6)
		for z in range(lo.y, mini(hi.y, _zs.size())):
			for x in range(lo.x, mini(hi.x, _xs.size())):
				var q := Vector2(_xs[x], _zs[z])
				var f := clampf((q - a).dot(d) / l2, 0.0, 1.0)
				var away := q.distance_to(a + d * f)
				var key := z * land.grid + x
				if away > past or told.has(key) and (told[key] as Vector3).x <= away:
					continue
				told[key] = Vector3(away, lerpf(level[k], level[k + 1], f), core)
	for key: int in told:
		if _fixed.has(key):
			continue
		var t: Vector3 = told[key]
		var h := land.heights[key]
		# (a bank never stands out into the water)
		if h < water - 0.4:
			continue
		if not through:
			# (nor where a street stops, or two cross: the hill past it is no deeper cut than it, a hollow no higher filled)
			t.y = clampf(t.y, _raw[key] - CUT, _raw[key] + BANK)
		if t.x <= t.z:
			land.graded(key, t.y, 0.0)
			_fixed[key] = true
		else:
			var run := maxf(absf(h - t.y) * SIDES, _cell(Vector2(_xs[key % land.grid], _zs[key / land.grid])))
			land.graded(key, t.y, smoothstep(0.0, 1.0, clampf((t.x - t.z) / run, 0.0, 1.0)))


func _cell(p: Vector2) -> float:
	var i := clampi(_xs.bsearch(p.x), 1, _xs.size() - 1)
	var j := clampi(_zs.bsearch(p.y), 1, _zs.size() - 1)
	return maxf(_xs[i] - _xs[i - 1], _zs[j] - _zs[j - 1])


# The point of the grid nearest [param p].
func _near(p: Vector2) -> int:
	var i := clampi(_xs.bsearch(p.x), 1, _xs.size() - 1)
	var j := clampi(_zs.bsearch(p.y), 1, _zs.size() - 1)
	i -= 1 if p.x - _xs[i - 1] < _xs[i] - p.x else 0
	j -= 1 if p.y - _zs[j - 1] < _zs[j] - p.y else 0
	return j * _xs.size() + i


## How high a road lies at [param p] that is level [param half] cm to each side (cm): as high as the land is anywhere under it, so
## none of it comes up through the road. What drives there goes by it too ([Movers]).
static func bench(land: Landform, p: Vector2, half: float) -> float:
	var here := land.height_at(p.x, p.y)
	var out := here
	for k in 8:
		var q := p + Vector2.RIGHT.rotated(float(k) * PI * 0.25) * half
		out = maxf(out, land.height_at(q.x, q.y))
	return minf(out, here + half * BENCH)


## What carries roads over or under the land: bridges ([member Distribution.Placed.spans]) and bores ([member Grades.bores]).
class Carried:
	extends RefCounted
	const CELL := 6.0
	var _spans := PackedVector3Array()
	var _bores: Array[PackedVector3Array] = []
	var _at := {}                # a cell -> the pieces of bore in it, each its line and its place there

	func _init(spans := PackedVector3Array(), bores: Array[PackedVector3Array] = []) -> void:
		_spans = spans
		_bores = bores
		for i in bores.size():
			for k in bores[i].size() - 1:
				var c := Vector2i((Vector2(bores[i][k].x, bores[i][k].z) / CELL).floor())
				if not _at.has(c):
					_at[c] = []
				(_at[c] as Array).append(Vector2i(i, k))

	## Whether [param p] is at a bore's mouth, no more than [param far] cm from its end: a road is drawn on into it that far.
	func mouth(p: Vector2, far: float) -> bool:
		for line in _bores:
			for e: int in [0, line.size() - 1]:
				if Vector2(line[e].x, line[e].z).distance_to(p) <= far:
					return true
		return false

	## The road's level (cm) where [param p], going [param dir], is on a bridge or in a bore; NAN on open ground.
	func level(p: Vector2, dir: Vector2) -> float:
		for k in _spans.size() / 2:
			var a := Vector2(_spans[k * 2].x, _spans[k * 2].z)
			var b := Vector2(_spans[k * 2 + 1].x, _spans[k * 2 + 1].z)
			var l := a.distance_to(b)
			var f := (p - a).dot(b - a) / maxf(l * l, 0.001)
			if f < 0.0 or f > 1.0 or absf(dir.dot((b - a) / maxf(l, 0.001))) < 0.7:
				continue
			if p.distance_to(a.lerp(b, f)) < maxf(l * 0.08, 2.0):
				return lerpf(_spans[k * 2].y, _spans[k * 2 + 1].y, f)
		if _at.is_empty():
			return NAN
		var c := Vector2i((p / CELL).floor())
		for z in range(c.y - 1, c.y + 2):
			for x in range(c.x - 1, c.x + 2):
				for e: Vector2i in _at.get(Vector2i(x, z), []):
					var from := _bores[e.x][e.y]
					var to := _bores[e.x][e.y + 1]
					var a := Vector2(from.x, from.z)
					var b := Vector2(to.x, to.z)
					var at := Geometry2D.get_closest_point_to_segment(p, a, b)
					if at.distance_to(p) < PACE * 0.6 and absf(dir.dot((b - a).normalized())) > 0.7:
						return lerpf(from.y, to.y, at.distance_to(a) / maxf(a.distance_to(b), 0.001))
		return NAN

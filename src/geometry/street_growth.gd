extends RefCounted
class_name StreetGrowth

## StreetGrowth - a town's streets as it grows them, and the plots along both sides of each: what the layout `grown` lays
## ([Layouts]). No grid and no plan: at every place streets run one of two ways, square to one another, and which two is the sum
## of what is there - out from each of its hearts and round it, along the wall or the river it lies by, along a slope and straight
## up it - strayed by a slow noise; a street is followed from where it leaves another till it would run along beside one already
## there. So it has rings about its squares, lanes that hug its wall, terraces on its hills, and no two blocks alike.
##
## High streets first, far apart, through the hearts and where the courses named as its `roads` run; then the lanes between them,
## close about the hearts, farther apart the farther out ([method Site.heart]).
##
## No street stops short of another, and where they meet there are squares nothing is built on ([Squares]).
##
## Every nearness is asked of pictures of the ground ([member _ways], [member _built]), never of a list of what is there, so a
## city of thirty thousand plots is worked in a few seconds.
##
## Pure, for a worker. Test: tests/geometry/street_growth_unit.gd.

## How long each step of a street is (cm), the cells its ground is marked in (cm), and the cells its plots are.
const STEP := 3.0
const CELL := 3.0
const FINE := 0.7
const FIELD := 6.0
## The most streets, and the shortest worth keeping (cm).
const MOST := 6000
const SHORTEST := 12.0
## How far a course's own way is felt beside it (cm), and how much the noise turns streets at the most (radians).
const FELT := 110.0
const STRAY := 0.55
## How near its edge a street's end is at the city's (cm).
const EDGE := 9.0


## What the ground it grows on is like: where a street may run at all ([member open], a byte a cell, over [member box]), the
## land, and the courses across it.
class Site:
	extends RefCounted
	var box := Rect2()
	var cell := 8.0
	var across := 0
	var open := PackedByteArray()
	var land: Landform = null
	var courses: Array[Courses.Line] = []
	## Where the land is torn ([TornLand]): which of its levels this city keeps to, all the country round or one crater's shelf or
	## floor.
	var level := TornLand.OUT

	func _level_of(p: Vector2) -> int:
		var t := land.torn_at(p.x, p.y)
		return t.shelf_at(p.x, p.y) if t != null else TornLand.OUT

	## It grows from [param p]: the level there is its own.
	func from(p: Vector2) -> void:
		if land != null and not land.torn.is_empty():
			level = _level_of(p)

	func may(p: Vector2) -> bool:
		if land != null and not land.torn.is_empty() and _level_of(p) != level:
			return false
		if open.is_empty():
			return true
		var q := (p - box.position) / cell
		var i := int(q.x)
		var j := int(q.y)
		if q.x < 0.0 or q.y < 0.0 or i >= across or j * across + i >= open.size():
			return false
		return open[j * across + i] != 0


var _box := Rect2()
var _site: Site = null
var _hearts: Array[Vector3] = []          # each heart: x, z, how far it is felt
var _follow: Array[Courses.Line] = []
var _wander := 0.5
var _turn := 0.0
var _noise := FastNoiseLite.new()
var _across := 0
## Which street runs through each cell, the two ways apart (its number and 1; 0 none).
var _ways: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
var _built := PackedByteArray()
var _fine_across := 0
## The way streets run over each square of [constant FIELD] cm (radians; NAN not worked yet).
var _field := PackedFloat32Array()
var _field_across := 0
var _lines: Array[PackedVector2Array] = []
var _wide := PackedFloat32Array()
var _squares: Array[Squares.Place] = []


## The plots of layout `grown` as [param spec] says, drawn with [param seed] on [param site], into [param out]: its streets too,
## each with its own width.
static func lay(spec: Dictionary, seed: int, site: Site, out: Layouts.Points) -> void:
	var g := StreetGrowth.new()
	g._grow(spec, seed, site if site != null else Site.new())
	g._put_right(spec)
	for i in g._lines.size():
		var way := g._lines[i]
		for k in way.size() - 1:
			out.streets.append(way[k])
			out.streets.append(way[k + 1])
			out.street_wide.append(g._wide[i])
	out.winding = true
	out.extent = g._box
	g._plots(spec, seed, out)


## How near a heart of the town [param p] is: 1 in one, falling to 0 as far out as it is felt.
func heart(p: Vector2) -> float:
	var out := 0.0
	for h in _hearts:
		out = maxf(out, 1.0 - clampf(p.distance_to(Vector2(h.x, h.y)) / h.z, 0.0, 1.0))
	return out


func _grow(spec: Dictionary, seed: int, site: Site) -> void:
	_site = site
	var size := Layouts._v2(spec, "size", Vector2(200.0, 200.0))
	_box = Rect2(Layouts._v2(spec, "at", Vector2.ZERO) - size * 0.5, size)
	_wander = float(spec.get("wander", 0.5))
	_turn = deg_to_rad(float(spec.get("turn", 0.0)))
	var felt := float(spec.get("reach", 0.0))
	felt = felt if felt > 0.0 else size.length() * 0.35
	for h: Variant in spec.get("hearts", []):
		_hearts.append(Vector3(float(h[0]), float(h[1]), felt))
	if _hearts.is_empty():
		_hearts.append(Vector3(_box.get_center().x, _box.get_center().y, felt))
	site.from(Vector2(_hearts[0].x, _hearts[0].y))
	for k: Variant in spec.get("follow", []):
		var c := Courses.named(site.courses, String(k))
		if c != null:
			_follow.append(c)
	_noise.seed = (seed * 31 + 7) & 0x7FFFFFFF
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.fractal_octaves = 2
	_noise.frequency = 1.0 / maxf(float(spec.get("bend", 160.0)), 10.0)
	_across = ceili(_box.size.x / CELL) + 1
	var cells := _across * (ceili(_box.size.y / CELL) + 1)
	for f in 2:
		_ways[f].resize(cells)
	var block := Layouts._v2(spec, "block", Vector2(13.0, 34.0))
	var mains := float(spec.get("mains", 70.0))
	var width := float(spec.get("width", 1.2))
	var main_width := maxf(float(spec.get("main_width", 2.2)), width)
	var sparse := float(spec.get("sparse", 2.0))
	var dice := Roll.rng(seed, "grown")
	var queue: Array = []
	# the roads it grew on, as they run
	for k: Variant in spec.get("roads", []):
		var c := Courses.named(site.courses, String(k))
		if c == null:
			continue
		var r := _box.size.length()
		var part := PackedVector2Array()
		for p in c.line(-r - c.at.length(), r + c.at.length(), STEP):
			if _box.has_point(p) and site.may(p):
				part.append(p)
				continue
			_keep(part, _family(part), maxf(float(c.spec.get("road", 0.0)), main_width), queue)
			part = PackedVector2Array()
		_keep(part, _family(part), maxf(float(c.spec.get("road", 0.0)), main_width), queue)
	for h in _hearts:
		for f in 2:
			queue.append([Vector2(h.x, h.y) + Vector2(dice.randf() - 0.5, dice.randf() - 0.5) * 4.0, f])
	_spread(queue, Vector2(mains, mains), 1.0 + (sparse - 1.0) * 0.5, main_width, dice)
	if mains <= block.y * 1.2:
		return
	# the lanes: from all along the high streets, and from wherever nothing has reached
	queue.clear()
	for way in _lines:
		_seeds(way, _family(way), block, 1.0, queue)
	var n := Vector2i(ceili(_box.size.x / mains), ceili(_box.size.y / mains))
	for j in n.y:
		for i in n.x:
			queue.append([_box.position + Vector2((float(i) + dice.randf()) * mains, (float(j) + dice.randf()) * mains), 0])
	_spread(queue, block, sparse, width, dice)


## Streets followed from each place of [param queue] (`[where, which of its two ways]`), and from all along each of them, till
## none has room: those of the first way [param apart]'s x from one another, of the second its y, [param sparse] times as far
## where no heart is near, [param width] wide.
func _spread(queue: Array, apart: Vector2, sparse: float, width: float, dice: RandomNumberGenerator) -> void:
	var at := 0
	while at < queue.size() and _lines.size() < MOST:
		var q: Array = queue[at]
		at += 1
		var p: Vector2 = q[0]
		var f: int = q[1]
		if not _box.has_point(p) or not _site.may(p):
			continue
		var gap := (apart.x if f == 0 else apart.y) * lerpf(sparse, 1.0, sqrt(heart(p)))
		if not _clear(p, _way_at(p, f), f, gap, 0):
			continue
		var own := _lines.size() + 1
		# (a lane now and then goes only so far)
		var longest := INF if dice.randf() < 0.75 else gap * lerpf(2.0, 7.0, dice.randf())
		var back := _followed(p, f, -1.0, apart, sparse, own, longest)
		back.reverse()
		back.append(p)
		back.append_array(_followed(p, f, 1.0, apart, sparse, own, longest))
		if back.size() * STEP < SHORTEST:
			continue
		_keep(back, f, width, [])
		_seeds(back, f, apart, sparse, queue)


## [param way] kept as a street of family [param f], [param width] wide, marked on the ground.
func _keep(way: PackedVector2Array, f: int, width: float, queue: Array) -> void:
	if way.size() * STEP < SHORTEST:
		return
	_lines.append(way)
	_wide.append(width)
	for p in way:
		var c := _cell(p)
		if c >= 0:
			_ways[f][c] = _lines.size()
	if not queue.is_empty():
		queue.append([way[way.size() / 2], f])


## Places streets leave [param way] (of family [param f]) from, into [param queue]: across it every so often, and beside it, as
## far off as two of its own way stand apart.
func _seeds(way: PackedVector2Array, f: int, apart: Vector2, sparse: float, queue: Array) -> void:
	var own := apart.x if f == 0 else apart.y
	var other := apart.y if f == 0 else apart.x
	var gone := 0.0
	for i in way.size():
		gone += STEP
		var gap := other * lerpf(sparse, 1.0, sqrt(heart(way[i])))
		if gone < gap * 0.5:
			continue
		gone = 0.0
		queue.append([way[i], 1 - f])
		var dir := (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized()
		var side := Vector2(-dir.y, dir.x) * own * lerpf(sparse, 1.0, sqrt(heart(way[i]))) * 1.02
		queue.append([way[i] + side, f])
		queue.append([way[i] - side, f])


## A street followed from [param from] the way [param heading] of family [param f] says, at most [param longest] cm: till it
## leaves where streets may run, or would run along beside one of its own family.
func _followed(from: Vector2, f: int, heading: float, apart: Vector2, sparse: float, own: int, longest: float) \
		-> PackedVector2Array:
	var out := PackedVector2Array()
	var p := from
	var dir := _way_at(p, f) * heading
	var marked: Array[int] = []
	while out.size() * STEP < longest and out.size() < 3000:
		var w := _way_at(p + dir * STEP * 0.5, f)
		if w.dot(dir) < 0.0:
			w = -w
		dir = (dir * 0.45 + w * 0.55).normalized()
		p += dir * STEP
		if not _box.has_point(p) or not _site.may(p):
			break
		var c := _cell(p)
		# (come round on itself: a ring closed)
		if c < 0 or _ways[f][c] == own and marked.find(c) < marked.size() - 4 and marked.has(c):
			break
		var gap := (apart.x if f == 0 else apart.y) * lerpf(sparse, 1.0, sqrt(heart(p))) * 0.62
		if not _clear(p, dir, f, gap, own):
			out.append(p)
			break
		out.append(p)
		if marked.is_empty() or marked[marked.size() - 1] != c:
			marked.append(c)
			_ways[f][c] = own
	for c in marked:
		if _ways[f][c] == own:
			_ways[f][c] = 0
	return out


## Whether no street of family [param f] but [param own] runs within [param gap] cm to either side of [param p], going [param
## dir].
func _clear(p: Vector2, dir: Vector2, f: int, gap: float, own: int) -> bool:
	var side := Vector2(-dir.y, dir.x)
	var marks := _ways[f]
	var here := _cell(p)
	if here >= 0 and marks[here] != 0 and marks[here] != own:
		return false
	var far := CELL
	while far <= gap:
		for s: float in [1.0, -1.0]:
			var c := _cell(p + side * far * s)
			if c >= 0 and marks[c] != 0 and marks[c] != own:
				return false
		far += CELL
	return true


func _cell(p: Vector2) -> int:
	var q := (p - _box.position) / CELL
	if q.x < 0.0 or q.y < 0.0 or q.x >= float(_across):
		return -1
	var c := int(q.y) * _across + int(q.x)
	return c if c < _ways[0].size() else -1


## Which of the two ways streets run at each place line [param way] is nearer to running.
func _family(way: PackedVector2Array) -> int:
	if way.size() < 2:
		return 0
	var votes := 0.0
	for i in range(1, way.size(), maxi(way.size() / 12, 1)):
		var d := (way[i] - way[i - 1]).normalized()
		votes += absf(d.dot(_way_at(way[i], 0))) - absf(d.dot(_way_at(way[i], 1)))
	return 0 if votes >= 0.0 else 1


## The way streets of family [param f] run at [param p]: the sum of what is there, each a pull on twice the angle, so that a way
## and its opposite are one.
##
## Worked once for each square of [constant FIELD] cm and remembered: a street goes through one in two steps.
func _way_at(p: Vector2, f: int) -> Vector2:
	if _field.is_empty():
		_field_across = ceili(_box.size.x / FIELD) + 1
		_field.resize(_field_across * (ceili(_box.size.y / FIELD) + 1))
		_field.fill(NAN)
	var q := ((p - _box.position) / FIELD).clamp(Vector2.ZERO, (_box.size / FIELD).ceil())
	var c := int(q.y) * _field_across + int(q.x)
	var ang := _field[c]
	if is_nan(ang):
		ang = _angle_at(_box.position + (Vector2(int(q.x), int(q.y)) + Vector2.ONE * 0.5) * FIELD)
		_field[c] = ang
	if f == 1:
		ang += PI * 0.5
	return Vector2(cos(ang), sin(ang))


## The way the first of the two runs at [param p] (radians), worked.
func _angle_at(p: Vector2) -> float:
	var pull := Vector2(cos(2.0 * _turn), sin(2.0 * _turn)) * 0.22
	for h in _hearts:
		var d := p - Vector2(h.x, h.y)
		var far := d.length() / h.z
		if far < 2.0 and far > 0.0:
			var a := 2.0 * atan2(d.y, d.x)
			pull += Vector2(cos(a), sin(a)) * exp(-far * far * 3.0)
	for c in _follow:
		var off := absf(c.aside(p))
		if off < FELT * 2.5:
			var w := c.heading(c.along(p))
			var a := 2.0 * atan2(w.y, w.x)
			pull += Vector2(cos(a), sin(a)) * 1.5 * exp(-off * off / (FELT * FELT))
	if _site.land != null:
		var e := 9.0
		var up := Vector2(_site.land.height_at(p.x + e, p.y) - _site.land.height_at(p.x - e, p.y),
			_site.land.height_at(p.x, p.y + e) - _site.land.height_at(p.x, p.y - e)) / (2.0 * e)
		if up.length_squared() > 0.0004:
			var a := 2.0 * (atan2(up.y, up.x) + PI * 0.5)
			pull += Vector2(cos(a), sin(a)) * minf(up.length() * 3.0, 1.3)
	return atan2(pull.y, pull.x) * 0.5 + _noise.get_noise_2d(p.x, p.y) * 2.0 * STRAY * _wander


## Its streets drawn on to the next or taken back to the last they met, and the squares where they meet.
func _put_right(spec: Dictionary) -> void:
	var block := Layouts._v2(spec, "block", Vector2(13.0, 34.0))
	var may := func(p: Vector2) -> bool: return _box.has_point(p) and _site.may(p)
	var edge := func(end: Vector2, dir: Vector2) -> bool: return not bool(may.call(end + dir * EDGE)) \
		or not bool(may.call(end + dir * EDGE * 0.5))
	var got := Squares.mended(Squares.Net.new(_lines, _wide), minf(block.x * 1.6, block.y), may, edge)
	_lines = got["ways"]
	_wide = got["wide"]
	_squares = Squares.of(Squares.Net.new(_lines, _wide), float(spec.get("squares", 1.0)))


## Plots along both sides of every street, none on a street or on another plot: each as wide as it is drawn, its point the
## middle of it, facing its street.
func _plots(spec: Dictionary, seed: int, out: Layouts.Points) -> void:
	var plot := Layouts._v2(spec, "plot", Vector2(4.0, 5.0)).max(Vector2(0.5, 0.5))
	var gap := float(spec.get("gap", 0.3))
	var vary := float(spec.get("vary", 0.3))
	var dice := Roll.rng(seed, "grown plots")
	_fine_across = ceili(_box.size.x / FINE) + 1
	_built.resize(_fine_across * (ceili(_box.size.y / FINE) + 1))
	for i in _lines.size():
		var way := _lines[i]
		for k in way.size() - 1:
			var d := (way[k + 1] - way[k])
			_mark((way[k] + way[k + 1]) * 0.5, d.normalized(), Vector2(d.length() + FINE, _wide[i]), true)
	for q in _squares:
		# (a round place, in boxes turned three ways)
		for k in 3:
			_mark(q.at, Vector2.RIGHT.rotated(float(k) * PI / 6.0), Vector2.ONE * q.size * 1.5, true)
	var widest := _wide[0] if not _wide.is_empty() else 1.0
	for w in _wide:
		widest = minf(widest, w)
	for i in _lines.size():
		var way := _lines[i]
		var wide := _wide[i]
		var total := 0.0
		for k in way.size() - 1:
			total += way[k].distance_to(way[k + 1])
		for s: float in [1.0, -1.0]:
			var at := wide * 0.5 + gap
			var seg := 0
			var gone := 0.0
			while at < total:
				var w := plot.x * lerpf(1.0 - vary, 1.0 + vary, dice.randf())
				var deep := plot.y * lerpf(1.0 - vary * 0.5, 1.0 + vary * 0.5, dice.randf())
				var mid := at + w * 0.5
				while seg < way.size() - 2 and gone + way[seg].distance_to(way[seg + 1]) < mid:
					gone += way[seg].distance_to(way[seg + 1])
					seg += 1
				var dir := (way[seg + 1] - way[seg]).normalized()
				var away := Vector2(-dir.y, dir.x) * s
				var p := way[seg] + dir * (mid - gone) + away * (wide * 0.5 + deep * 0.5 + 0.05)
				if out.count() >= Layouts.MOST:
					push_warning("ghost: StreetGrowth - past the most plots a layout makes (%d): the rest left out"
						% Layouts.MOST)
					return
				if not _box.has_point(p) or not _site.may(p) or not _mark(p, dir, Vector2(w, deep), false):
					at += maxf(w * 0.5, 0.8)
					continue
				_mark(p, dir, Vector2(w, deep), true)
				at += w + gap
				out.add(p, Vector2(w, deep), rad_to_deg(atan2(-away.x, -away.y)), {"out": mid / total,
					"line": float(i) / float(maxi(_lines.size() - 1, 1)), "edge": deep * 0.5, "main": 1.0 if wide > widest
						else 0.0,
					"heart": heart(p)})


## The ground [param size] (along [param dir], and across it) round [param p] marked as built on ([param set]); or, not marking,
## whether none of it is.
func _mark(p: Vector2, dir: Vector2, size: Vector2, set: bool) -> bool:
	var across := Vector2(-dir.y, dir.x)
	# (asked a cell within its edges: what is marked fills whole cells, and two stand side by side)
	var by := size if set else (size - Vector2.ONE * FINE * 2.2).max(Vector2(0.1, 0.1))
	var nu := maxi(1, ceili(by.x / (FINE * 0.75)))
	var nv := maxi(1, ceili(by.y / (FINE * 0.75)))
	for i in nu + 1:
		for j in nv + 1:
			var q := (p + dir * by.x * (float(i) / float(nu) - 0.5) + across * by.y * (float(j) / float(nv) - 0.5)
				- _box.position) / FINE
			if q.x < 0.0 or q.y < 0.0 or q.x >= float(_fine_across):
				continue
			var c := int(q.y) * _fine_across + int(q.x)
			if c >= _built.size():
				continue
			if set:
				_built[c] = 1
			elif _built[c] != 0:
				return false
	return true

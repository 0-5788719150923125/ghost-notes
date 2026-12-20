extends RefCounted
class_name Courses

## Courses - lines that run across a whole world from one horizon to the other, each bending through the places written for it and
## wandering between and past them: a great wall, a river, a high road, a cliff's edge. A distribution's file names them
## (`courses`, [constant SCHEMA]) and everything in it may be told by one: what stands `along` it, what stands where two cross
## ([method crossings]), which side of it a place is on and how far (the name a law is handed: [method Line.aside]), the ground
## raised under it or cut by it ([Landform]), the lane worn along it.
##
## A course runs one way and never turns back on it: it is how far aside of a straight axis it is, at each place along that axis
## ([member Line.offs]), so a place's distance from it is worked at once, however long it is.
##
## Centimeters, x across and z toward the viewer, as everything laid on a land is. Pure, the same on any machine for the same
## numbers and seed.
##
## Test: tests/geometry/courses_unit.gd.

## The most courses a world has; how far each goes either way (cm), and how far apart the places along it are worked (cm).
const MOST := 12
const REACH := 14000.0
const STEP := 5.0
## How far short of a coast's line a road ends (cm).
const ASHORE := 85.0

const ROW := {"type": "record", "fields": {
	"key": {"type": "key", "required": true,
		"blurb": "Its name: what a layout follows it by, and what a law reads how far aside of it a place is by."},
	"label": {"type": "text", "default": "", "blurb": "What it is, in words."},
	"through": {"type": "list", "length": true, "of": {"type": "vec2"}, "default": [],
		"blurb": "The places it passes through, [[x, z], ...] (m), in the order it comes to them, none of them back the way it came."},
	"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Where it passes, with none written (m)."},
	"turn": {"type": "angle", "default": 0.0,
		"blurb": "The way it runs (degrees: 0 from left to right, 90 toward the viewer)."},
	"wander": {"type": "centimeters", "max": 1500.0, "default": 0.0,
		"blurb": "How far aside it strays between and past those places (m)."},
	"bend": {"type": "centimeters", "min": 20.0, "max": 6000.0, "default": 400.0,
		"blurb": "How far it goes from one bend to the next (m)."},
	"wide": {"type": "centimeters", "max": 2000.0, "default": 0.0,
		"blurb": "How wide the ground it raises or cuts is (m): a river's bed, a wall's ridge."},
	"rise": {"type": "centimeters", "min": -400.0, "max": 400.0, "default": 0.0,
		"blurb": "How far the ground is raised along it (m; below 0 sunk): the ridge a wall goes along."},
	"cut": {"type": "centimeters", "max": 400.0, "default": 0.0,
		"blurb": "How deep it is cut under the land's water (m; 0 not at all): a river, a harbor's channel, whatever height the land round it is."},
	"ease": {"type": "centimeters", "min": 0.5, "max": 4000.0, "default": 40.0,
		"blurb": "How far to each side the ground takes to come back to itself (m): short a gorge's walls, long a valley's."},
	"road": {"type": "centimeters", "max": 60.0, "default": 0.0,
		"blurb": "How wide a road is worn along it (m; 0 none)."},
	"sea": {"type": "choice", "options": ["none", "left", "right"], "default": "none",
		"blurb": "It is a coast: the side of it, the way it runs, where the land has fallen away under the land's water, `cut` deep, out to the horizon. A law reads its own side by the course's key."},
	"cliff": {"type": "centimeters", "max": 400.0, "default": 30.0,
		"blurb": "How high a coast's brink stands over the water (m)."},
	"face": {"type": "centimeters", "min": 2.0, "max": 400.0, "default": 14.0,
		"blurb": "How far out from its brink a coast's cliff takes to fall (m): short a sheer one."},
	"beach": {"type": "fraction", "default": 0.25,
		"blurb": "How much of a coast comes down to the water by a beach instead of a cliff: coves between the headlands."},
	"bays": {"type": "list", "default": [],
		"blurb": "Where a coast is sure to come down to the water by a low shore, for a harbor or a landing.",
		"of": {"type": "record", "fields": {
			"at": {"type": "vec2", "length": true, "required": true, "blurb": "Its middle (m), on the coast."},
			"size": {"type": "centimeters", "min": 20.0, "max": 3000.0, "default": 240.0,
				"blurb": "How far across it is (m)."}}}}}}
const SCHEMA := {"type": "list", "of": ROW, "default": [], "blurb": "Lines across the whole world ([Courses])."}


## One course, worked: how far aside of its axis it is at every step along it.
class Line:
	extends RefCounted
	var key := ""
	var spec := {}
	## Where its axis passes, the way it runs, and the way to its right.
	var at := Vector2.ZERO
	var way := Vector2.RIGHT
	var right := Vector2.DOWN
	## How far to the right of the axis it is, every [constant STEP] cm from [constant REACH] back to as far on.
	var offs := PackedFloat32Array()
	## Where along its axis it begins and ends (cm): a road ends where it comes to the sea.
	var first := -REACH
	var last := REACH

	## How far to the right of the axis it is [param s] cm along it.
	func off(s: float) -> float:
		var f := clampf((s + REACH) / STEP, 0.0, float(offs.size() - 1) - 0.001)
		var i := int(f)
		return lerpf(offs[i], offs[i + 1], f - float(i))

	## How much it leans away from its axis there (its offset's rise over its run).
	func lean(s: float) -> float:
		var i := clampi(int((s + REACH) / STEP), 1, offs.size() - 2)
		return (offs[i + 1] - offs[i - 1]) / (2.0 * STEP)

	## The place [param s] cm along its axis.
	func point(s: float) -> Vector2:
		return at + way * s + right * off(s)

	## The way it runs there (a unit vector).
	func heading(s: float) -> Vector2:
		return (way + right * lean(s)).normalized()

	## How far along its axis [param p] is (cm).
	func along(p: Vector2) -> float:
		return (p - at).dot(way)

	## How far aside of it [param p] is (cm): above 0 to its right as it runs, below 0 to its left.
	func aside(p: Vector2) -> float:
		var q := p - at
		var s := q.dot(way)
		var across := q.dot(right)
		var t := s
		# the foot of it there, found from straight across by how it leans
		for _k in 3:
			var m := lean(s)
			s += ((t - s) + m * (across - off(s))) / (1.0 + m * m)
		var d := Vector2(t - s, across - off(s))
		return d.length() * (1.0 if across >= off(t) else -1.0)

	## Whether it is a coast, the sea on one side of it.
	func is_coast() -> bool:
		return String(spec.get("sea", "none")) != "none"

	## How far out to sea of it [param p] is (cm; below 0 inland), a coast's.
	func out_to_sea(p: Vector2) -> float:
		return aside(p) * (1.0 if String(spec["sea"]) == "right" else -1.0)

	## The stretches of it lying between [param inner] and [param outer] cm of the middle of the world (the larger of x and z),
	## each a line with a point every [param pace] cm as it runs.
	func within(inner: float, outer: float, pace: float) -> Array[PackedVector2Array]:
		var out: Array[PackedVector2Array] = []
		var cur := PackedVector2Array()
		var s := first
		while s < last:
			var p := point(s)
			var far := maxf(absf(p.x), absf(p.y))
			if far <= outer and far > inner:
				cur.append(p)
			elif not cur.is_empty():
				out.append(cur)
				cur = PackedVector2Array()
			var m := lean(s)
			s += maxf(pace, 0.1) / sqrt(1.0 + m * m)
		if not cur.is_empty():
			out.append(cur)
		return out.filter(func(l: PackedVector2Array) -> bool: return l.size() >= 2)

	## It as a line from [param from] to [param to] cm along its axis, a point every [param step].
	func line(from: float, to: float, step := STEP) -> PackedVector2Array:
		var out := PackedVector2Array()
		var n := maxi(1, ceili((to - from) / maxf(step, 0.1)))
		for i in n + 1:
			out.append(point(lerpf(from, to, float(i) / float(n))))
		return out


## The courses [param rows] write ([constant SCHEMA]), worked with [param seed], in order.
static func of(rows: Variant, seed: int) -> Array[Line]:
	var out: Array[Line] = []
	if not rows is Array:
		return out
	for raw: Variant in (rows as Array).slice(0, MOST):
		if raw is Dictionary:
			out.append(_worked(Schema.filled(raw, ROW) as Dictionary, seed))
	for c in out:
		if float(c.spec["road"]) > 0.0 and not c.is_coast():
			for sea in out:
				if sea.is_coast():
					_end_ashore(c, sea)
	return out


# Road `c` ended where it comes to the sea of `coast`, either way from where it passes nearest the middle of the world.
static func _end_ashore(c: Line, coast: Line) -> void:
	var from := clampf(c.along(Vector2.ZERO), c.first, c.last)
	if coast.out_to_sea(c.point(from)) > -ASHORE:
		return
	for side: float in [-1.0, 1.0]:
		var s := from
		while s > c.first and s < c.last:
			s += side * STEP * 2.0
			if coast.out_to_sea(c.point(s)) > -ASHORE:
				if side < 0.0:
					c.first = s
				else:
					c.last = s
				break


## The course named [param key], null for none.
static func named(courses: Array[Line], key: String) -> Line:
	for c in courses:
		if c.key == key:
			return c
	return null


## What is wrong with [param rows] past their shape, a line each: a name twice or one of [param taken], places it would turn back
## for.
static func problems(rows: Variant, taken: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var out := PackedStringArray()
	if not rows is Array:
		return out
	var seen := {}
	if (rows as Array).size() > MOST:
		out.append("courses: at most %d" % MOST)
	for i in (rows as Array).size():
		var row: Dictionary = rows[i]
		var key := String(row.get("key", ""))
		if seen.has(key) or taken.has(key) or taken.has(key + "_at"):
			out.append("courses[%d]: the name \"%s\" is taken" % [i, key])
		seen[key] = true
		var axis := _axis(row)
		var at: Vector2 = axis[0]
		var way: Vector2 = axis[1]
		var last := -INF
		for p: Variant in row.get("through", []):
			var s := (Vector2(float(p[0]), float(p[1])) - at).dot(way)
			if s <= last:
				out.append("courses[%d] (%s).through: [%s, %s] is back the way it came - a course runs one way, by its `turn`"
					% [i, key, p[0], p[1]])
			last = s
	return out


## Where course [param row]'s axis passes and the way it runs: along its `turn`, or, with two places or more to pass through and
## no turn written, from the first of them to the last.
static func _axis(row: Dictionary) -> Array:
	var places: Array = row.get("through", [])
	var a := deg_to_rad(float(row.get("turn", 0.0)))
	var way := Vector2(cos(a), sin(a))
	if places.is_empty():
		var at: Variant = row.get("at", [0.0, 0.0])
		return [Vector2(float(at[0]), float(at[1])), way]
	var first := Vector2(float(places[0][0]), float(places[0][1]))
	var end := Vector2(float(places[-1][0]), float(places[-1][1]))
	if float(row.get("turn", 0.0)) == 0.0 and first.distance_to(end) > 1.0:
		way = (end - first).normalized()
	return [(first + end) * 0.5, way]


static func _worked(row: Dictionary, seed: int) -> Line:
	var c := Line.new()
	c.key = String(row["key"])
	c.spec = row
	var axis := _axis(row)
	c.at = axis[0]
	c.way = axis[1]
	c.right = Vector2(-c.way.y, c.way.x)
	var knots := PackedVector2Array()
	for p: Variant in row["through"]:
		var q := Vector2(float(p[0]), float(p[1])) - c.at
		knots.append(Vector2(q.dot(c.way), q.dot(c.right)))
	var wander := float(row["wander"])
	var bend := float(row["bend"])
	var noise := FastNoiseLite.new()
	noise.seed = (seed ^ c.key.hash()) & 0x7FFFFFFF
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.fractal_octaves = 3
	noise.frequency = 0.5 / bend
	var n := int(REACH * 2.0 / STEP) + 1
	c.offs.resize(n)
	var k := 0
	for i in n:
		var s := -REACH + float(i) * STEP
		var off := 0.0
		var free := 1.0
		if not knots.is_empty():
			while k < knots.size() - 2 and s > knots[k + 1].x:
				k += 1
			if s <= knots[0].x or knots.size() == 1:
				off = knots[0].y
			elif s >= knots[knots.size() - 1].x:
				off = knots[knots.size() - 1].y
			else:
				var a := knots[maxi(k - 1, 0)]
				var b := knots[k]
				var d := knots[k + 1]
				var e := knots[mini(k + 2, knots.size() - 1)]
				var span := d.x - b.x
				off = cubic_interpolate_in_time(b.y, d.y, a.y, e.y, (s - b.x) / span, span,
					minf(a.x - b.x, -1.0) if k > 0 else -span, e.x - b.x if k + 2 < knots.size() else span * 2.0)
			# (it strays from what it was told to pass through by nothing at all there)
			var near := INF
			for q in knots:
				near = minf(near, absf(s - q.x))
			free = smoothstep(0.0, bend * 0.5, near)
		c.offs[i] = off + noise.get_noise_1d(s) * 2.0 * wander * free
	return c


## Where [param course] is crossed by the line [param way], each `[the place, the way that line runs there]`.
static func crossings(course: Line, way: PackedVector2Array) -> Array:
	var out: Array = []
	if way.size() < 2:
		return out
	var was := course.aside(way[0])
	for i in range(1, way.size()):
		var now := course.aside(way[i])
		if (was < 0.0) != (now < 0.0):
			var a := way[i - 1]
			var b := way[i]
			var left := was < 0.0
			for _k in 12:
				var m := (a + b) * 0.5
				if (course.aside(m) < 0.0) == left:
					a = m
				else:
					b = m
			out.append([(a + b) * 0.5, (way[i] - way[i - 1]).normalized()])
		was = now
	return out

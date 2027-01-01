extends RefCounted
class_name Nestled

## Nestled - rows whose copies grow round each other and never through ([constant Distribution.ROW] `nestled`): a bank of coral, a
## hedge, a flower bed. Where each stands is its row's law; this is how it makes room, a stage of the city's ([CityStages]).
##
## THE TALLEST STAND AS THEY WERE, and each after it, of every such row together, is turned, leaned away from what it met and
## drawn aside, and where none of that frees it grown smaller, until it passes through nothing; one that finds no room at all is
## left out. What a copy is, is the cells its faces go through and those they shut in ([class Shape]), never its box: a small one
## stands among the branches of a large one, or under it.
##
## Test: tests/world/nestled_unit.gd.

const SCHEMA := {"type": "record", "blurb": "Its copies grow round each other and never through: each leans, turns, draws aside or stays smaller where it meets another, of this row or of any other row that is `nestled`. For what grows thick - coral, a hedge, a bed of flowers - where a camera comes near.", "fields": {
	"round": {"type": "list", "of": {"type": "key"}, "default": [],
		"blurb": "Rows before it that stay as they stand and are grown round too: rocks, walls, crystals."}}}

## How many cells a shape is across, the least and the most, and how wide one is where it may be (m).
const CELLS := Vector2i(28, 96)
const CELL := 0.0025
## How many cells across a shape is felt with.
const FELT := 20
## The most cells a shape is across whose inside is filled: no larger one has room in it for another to be lost in.
const FILLED := 48
## What is tried, in turn: how much smaller, and at each how far it leans and is drawn aside (degrees, and a share of its
## height), each with so many turns.
const SMALLER := [1.0, 0.86, 0.72, 0.58, 0.44, 0.32]
const AWAY := [Vector2(0, 0), Vector2(14, 0.08), Vector2(26, 0.2), Vector2(20, 0.4)]
const TURNS := 3
## How far past itself that may bring one, as a share of its height.
const REACH := 0.8
const GOLDEN := 2.39996
## How wide the squares are neighbors are looked for in (m).
const SQUARE := 0.04


## The cells a thing's faces go through and shut in, and points all over them.
class Shape:
	var box := AABB()
	var cell := 1.0
	var wide := Vector3i.ONE
	var full := PackedByteArray()
	var points := PackedVector3Array()

	## Of faces [param verts], three corners each, where it is drawn up to [param large] times its size.
	static func of(verts: PackedVector3Array, large: float) -> Shape:
		var out := Shape.new()
		if verts.is_empty():
			return out
		out.box = AABB(verts[0], Vector3.ZERO)
		for p in verts:
			out.box = out.box.expand(p)
		var longest := maxf(out.box.get_longest_axis_size(), 1e-6)
		out.cell = longest / clampf(longest * large / CELL, CELLS.x, CELLS.y)
		out.wide = Vector3i((out.box.size / out.cell).floor()) + Vector3i.ONE
		out.full.resize(out.wide.x * out.wide.y * out.wide.z)
		var felt := longest / FELT
		var had := {}
		for i in range(0, verts.size() - 2, 3):
			var a := verts[i]
			var b := verts[i + 1] - a
			var c := verts[i + 2] - a
			var n := ceili(maxf(b.length(), maxf(c.length(), (b - c).length())) / (out.cell * 0.7)) + 1
			for u in n + 1:
				for v in n + 1 - u:
					var p := a + b * (float(u) / n) + c * (float(v) / n)
					out.full[out._at(p)] = 1
					var near := Vector3i(((p - out.box.position) / felt).floor())
					if not had.has(near):
						had[near] = true
						out.points.append(p)
		if out.wide[out.wide.max_axis_index()] <= FILLED + 1:
			out._fill()
		return out

	# What can be come to from no side nor from over it, the ground being under it, is full: a dome's inside, never what is
	# between branches.
	func _fill() -> void:
		var w := wide.x
		var layer := w * wide.z
		var open := PackedByteArray()
		open.resize(full.size())
		var next := PackedInt32Array()
		for i in full.size():
			var x := i % w
			var z := (i / w) % wide.z
			if full[i] == 0 and (x == 0 or x == w - 1 or z == 0 or z == wide.z - 1 or i >= full.size() - layer):
				open[i] = 1
				next.append(i)
		while not next.is_empty():
			var i := next[-1]
			next.resize(next.size() - 1)
			# (one on an outer side is begun from already: from the rest every step is in the box, but down)
			for step: int in [1, -1, w, -w, layer, -layer]:
				var to := i + step
				if to < 0 or to >= full.size() or full[to] != 0 or open[to] != 0:
					continue
				open[to] = 1
				next.append(to)
		for i in full.size():
			if open[i] == 0:
				full[i] = 1

	func _at(p: Vector3) -> int:
		var k := Vector3i((p - box.position) / cell).clamp(Vector3i.ZERO, wide - Vector3i.ONE)
		return (k.y * wide.z + k.z) * wide.x + k.x

	## Whether any of [param pts], in its own space, is in it.
	func holds(pts: PackedVector3Array) -> bool:
		var from := box.position
		var end := box.end
		for p in pts:
			if p.x >= from.x and p.y >= from.y and p.z >= from.z and p.x <= end.x and p.y <= end.y and p.z <= end.z \
					and full[_at(p)] != 0:
				return true
		return false


## One that stands: its shape, where, and what it takes up.
class Stood:
	var shape: Shape
	var xf := Transform3D.IDENTITY
	var back := Transform3D.IDENTITY
	var box := AABB()
	var tall := 0.0

	func _init(of: Shape, at: Transform3D) -> void:
		shape = of
		xf = at
		back = at.affine_inverse()
		box = at * of.box
		tall = of.box.get_longest_axis_size() * at.basis.y.length()


## Whether row [param row] is one.
static func is_one(row: Dictionary) -> bool:
	return row.get("nestled") is Dictionary


## Whether [param a] and [param b] pass through each other: the smaller felt for in the larger.
static func meet(a: Stood, b: Stood) -> bool:
	if not a.box.intersects(b.box):
		return false
	var small := a if a.tall <= b.tall else b
	var large := b if a.tall <= b.tall else a
	return large.shape.holds((large.back * small.xf) * small.shape.points)


## The copies of rows [param rows] (a row's key -> a member's variant -> [InstancedProps.Copies]) grown round each other and round
## [param stands] (the same of what stays as it is), by row and variant. [param faces] is each variant's, three corners each (m),
## and [param ground] how high the ground is under a place (m; where there is none, level).
static func settled(rows: Dictionary, stands: Array, faces: Dictionary, ground := Callable()) -> Dictionary:
	var shapes := {}
	var larges := {}
	for by: Dictionary in rows.values() + stands:
		for vk: String in by:
			for xf in (by[vk] as InstancedProps.Copies).xforms:
				larges[vk] = maxf(larges.get(vk, 0.0), xf.basis.y.length())
	for vk: String in larges:
		shapes[vk] = Shape.of(faces[vk], larges[vk])
	var squares := {}
	for by: Dictionary in stands:
		for vk: String in by:
			for xf in (by[vk] as InstancedProps.Copies).xforms:
				_keep(squares, Stood.new(shapes[vk], xf))
	var all: Array = []                    # [row, variant, which, as it stands]
	for key: String in rows:
		for vk: String in rows[key]:
			var of: InstancedProps.Copies = rows[key][vk]
			for i in of.count():
				all.append([key, vk, i, Stood.new(shapes[vk], of.xforms[i])])
	all.sort_custom(func(a: Array, b: Array) -> bool: return (a[3] as Stood).tall > (b[3] as Stood).tall)
	var found := {}                        # [row, variant] -> which -> where it stands
	for one: Array in all:
		var at := _room(one[3], squares, ground)
		if at != null:
			_keep(squares, at)
			(found.get_or_add([one[0], one[1]], {}) as Dictionary)[one[2]] = at.xf
	var out := {}
	for key: String in rows:
		out[key] = {}
		for vk: String in rows[key]:
			var where: Dictionary = found.get([key, vk], {})
			var to := InstancedProps.Copies.new()
			for i in (rows[key][vk] as InstancedProps.Copies).count():
				if where.has(i):
					to.take(rows[key][vk], i)
					to.xforms[-1] = where[i]
			if to.count() > 0:
				out[key][vk] = to
	return out


# Where `was` finds room among those of `squares`, null for nowhere.
static func _room(was: Stood, squares: Dictionary, ground: Callable) -> Stood:
	var near := _near(squares, was.box.grow(was.tall * REACH))
	var away := Vector3.ZERO
	var met := false
	for n in near:
		if meet(was, n):
			met = true
			var off := was.xf.origin - n.xf.origin
			off.y = 0.0
			away += off.normalized() * (1.0 - clampf(off.length() / maxf(was.tall + n.tall, 1e-6), 0.0, 0.9))
	if not met:
		return was
	away = away.normalized() if away.length() > 1e-3 else Vector3.RIGHT
	var foot := was.xf.origin
	for smaller: float in SMALLER:
		for a: Vector2 in AWAY:
			for t in TURNS:
				var way := away.rotated(Vector3.UP, [0.0, 0.7, -0.7][t] if a.x > 0.0 else 0.0)
				var at := foot + way * a.y * was.tall * smaller
				if ground.is_valid():
					at.y += float(ground.call(at)) - float(ground.call(foot))
				var lean := Basis(Vector3.UP.cross(way).normalized(), deg_to_rad(a.x))
				var one := Stood.new(was.shape, Transform3D(
					lean * was.xf.basis * Basis(Vector3.UP, GOLDEN * t) * Basis.from_scale(Vector3.ONE * smaller), at))
				if not near.any(func(n: Stood) -> bool: return meet(one, n)):
					return one
	return null


static func _keep(squares: Dictionary, one: Stood) -> void:
	var from := Vector2i((Vector2(one.box.position.x, one.box.position.z) / SQUARE).floor())
	var to := Vector2i((Vector2(one.box.end.x, one.box.end.z) / SQUARE).floor())
	for x in range(from.x, to.x + 1):
		for z in range(from.y, to.y + 1):
			(squares.get_or_add(Vector2i(x, z), []) as Array).append(one)


static func _near(squares: Dictionary, box: AABB) -> Array[Stood]:
	var had := {}
	var out: Array[Stood] = []
	for x in range(floori(box.position.x / SQUARE), floori(box.end.x / SQUARE) + 1):
		for z in range(floori(box.position.z / SQUARE), floori(box.end.z / SQUARE) + 1):
			for one: Stood in squares.get(Vector2i(x, z), []):
				if not had.has(one) and one.box.intersects(box):
					had[one] = true
					out.append(one)
	return out

extends RefCounted
class_name Spans

## Spans - level ways through the air from one tall thing to another, each a smooth curve: the layout `spans` ([Layouts]). A thing
## is joined to those near it, every way leaving it by a side of its own, and a way is left out where it would run through a third
## thing or into another way at its height. What is laid is a choice (`what`): the way's own pieces end to end, its two edges, or
## the legs it stands on - rows that say the same numbers over the same things have the same ways, so an arcade, its piers and
## what hangs from it are three rows.
##
## Pure, for a worker. Test: tests/geometry/spans_unit.gd.

const LAYOUT := {"label": "Spans",
	"blurb": "Level ways curving through the air from one tall thing of a distribution to the next: viaducts, sky bridges, pipes, a rail. Rows with the same numbers over the same distribution share their ways: lay the pieces (`what` deck), then the legs under them (piers), then what hangs along them (edges).",
	"fields": {
		"of": {"type": "key", "required": true, "blurb": "The distribution whose things they join, written before this one."},
		"what": {"type": "choice", "options": ["deck", "edges", "piers"], "default": "deck",
			"blurb": "`deck` a piece in the middle of every step, as deep as `step` to meet the next; `edges` points along both its sides, facing out; `piers` points on the ground under it, `high` the way over them."},
		"spacing": {"type": "centimeters", "min": 0.05, "required": true,
			"blurb": "How far apart two points are along a way (m)."},
		"side": {"type": "centimeters", "default": 1.0, "blurb": "How far from its middle its edges are (m)."},
		"count": {"type": "vec2", "default": [1.0, 2.0], "blurb": "The least and most ways a thing has, drawn for each."},
		"reach": {"type": "vec2", "length": true, "default": [4.0, 60.0],
			"blurb": "The shortest and the longest from thing to thing (m)."},
		"up": {"type": "vec2", "default": [0.35, 0.7],
			"blurb": "How high up the lower of its two things a way runs, the least and the most: 0 its foot, 1 its top."},
		"bow": {"type": "vec2", "default": [10.0, 45.0],
			"blurb": "How far aside of straight a way leaves each thing, the least and the most (degrees): 0 a straight bridge, 45 a great curve."},
		"clear": {"type": "centimeters", "default": 4.0,
			"blurb": "How far over or under another a way crosses it at the least (m)."}},
	"names": {"out": "How far along its way, 0 to 1.", "line": "The number of its way, 0 to 1.",
		"step": "How far it is to the next point along it (m).",
		"high": "How high the way is over the ground there (m).", "long": "How long its way is (m)."}}
const MOST := 600
const PIECES := 24
## The least angle between two ways leaving one thing (as the cosine of it).
const FAN := 0.64
## How far into a thing a way's end goes (a share of half its width): it meets a wall that stands in from the widest of it.
const INTO := 0.3


class Way:
	extends RefCounted
	var line := PackedVector2Array()
	var level := 0.0
	var box := Rect2()


# Numbers kept in square cells by the boxes they cover, to be asked for by a box: every number whose box may meet it, each once.
class Near:
	extends RefCounted
	var _cell := 1.0
	var _cells := {}                 # Vector2i -> PackedInt32Array
	var _seen := PackedInt32Array()  # a number -> the ask it was last given in
	var _ask := 0

	func _init(cell: float) -> void:
		_cell = cell

	func add(n: int, box: Rect2) -> void:
		var lo := Vector2i((box.position / _cell).floor())
		var hi := Vector2i((box.end / _cell).floor())
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var c := Vector2i(x, y)
				if not _cells.has(c):
					_cells[c] = PackedInt32Array()
				var held: PackedInt32Array = _cells[c]
				held.append(n)
				_cells[c] = held
		if n >= _seen.size():
			_seen.resize(n + 1)

	func within(box: Rect2) -> PackedInt32Array:
		_ask += 1
		var out := PackedInt32Array()
		var lo := Vector2i((box.position / _cell).floor())
		var hi := Vector2i((box.end / _cell).floor())
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var held: Variant = _cells.get(Vector2i(x, y))
				if held == null:
					continue
				for n in held as PackedInt32Array:
					if _seen[n] != _ask:
						_seen[n] = _ask
						out.append(n)
		return out


## The ways [param spec] joins the things with, each at [param at], its foot [param bottom] high, [param size] large (cm).
## What is near is found by a grid of cells as wide as the longest way ([Near]): the same ways as looking at every thing.
static func ways(spec: Dictionary, at: PackedVector2Array, bottom: PackedFloat32Array, size: PackedVector3Array,
	seed: int) -> Array[Way]:
	var out: Array[Way] = []
	var reach := Layouts._v2(spec, "reach", Vector2(4.0, 60.0))
	var count := Layouts._v2(spec, "count", Vector2(1.0, 2.0))
	var up := Layouts._v2(spec, "up", Vector2(0.35, 0.7))
	var bow := Layouts._v2(spec, "bow", Vector2(10.0, 45.0))
	var dice := Roll.rng(seed, "spans")
	var may := PackedInt32Array()
	var left: Array[PackedVector2Array] = []
	var cell := maxf(reach.y, 1.0)
	var things := Near.new(cell)
	var widest := 0.0
	for i in at.size():
		may.append(roundi(dice.randf_range(count.x, count.y)))
		left.append(PackedVector2Array())
		things.add(i, Rect2(at[i], Vector2.ZERO))
		widest = maxf(widest, Vector2(size[i].x, size[i].z).length() * 0.5)
	var laid := Near.new(cell)
	var clear := float(spec["clear"])
	var side := float(spec["side"])
	for i in at.size():
		var others: Array[Vector2i] = []
		for j in things.within(Rect2(at[i], Vector2.ZERO).grow(reach.y)):
			if j <= i:
				continue
			var far := at[i].distance_to(at[j])
			if far >= reach.x and far <= reach.y:
				others.append(Vector2i(roundi(far * 100.0), j))
		others.sort()
		for o in others:
			var j := o.y
			if left[i].size() >= may[i] or out.size() >= MOST:
				break
			if left[j].size() >= may[j]:
				continue
			var way := _between(at, bottom, size, i, j, up, bow, dice)
			if way == null:
				continue
			var off := (way.line[1] - way.line[0]).normalized()
			var home := (way.line[PIECES - 1] - way.line[PIECES]).normalized()
			if _beside(left[i], off) or _beside(left[j], home) \
				or _meets(way, i, j, at, bottom, size, out, clear, side, things, laid, widest + side):
				continue
			left[i].append(off)
			left[j].append(home)
			laid.add(out.size(), way.box)
			out.append(way)
	return out


static func _between(at: PackedVector2Array, bottom: PackedFloat32Array, size: PackedVector3Array, i: int, j: int, up: Vector2,
	bow: Vector2,
		dice: RandomNumberGenerator) -> Way:
	var foot := maxf(bottom[i], bottom[j])
	var top := minf(bottom[i] + size[i].y, bottom[j] + size[j].y)
	var share := dice.randf_range(up.x, up.y)
	var bent := [deg_to_rad(dice.randf_range(bow.x, bow.y)), deg_to_rad(dice.randf_range(bow.x, bow.y))]
	var hand := 1.0 if dice.randf() < 0.5 else -1.0
	# (an S as often as not)
	var other := hand * (1.0 if dice.randf() < 0.5 else -1.0)
	var way := Way.new()
	way.level = minf(bottom[i] + size[i].y * share, bottom[j] + size[j].y * share)
	if way.level <= foot or way.level >= top:
		return null
	var straight := (at[j] - at[i]).normalized()
	var out := straight.rotated(float(bent[0]) * hand)
	var into := straight.rotated(-float(bent[1]) * other)
	var a := at[i] + out * minf(size[i].x, size[i].z) * 0.5 * (1.0 - INTO)
	var b := at[j] - into * minf(size[j].x, size[j].z) * 0.5 * (1.0 - INTO)
	var pull := a.distance_to(b) * 0.38
	for k in PIECES + 1:
		way.line.append(a.bezier_interpolate(a + out * pull, b - into * pull, b, float(k) / float(PIECES)))
	way.box = Rect2(way.line[0], Vector2.ZERO)
	for p in way.line:
		way.box = way.box.expand(p)
	return way


static func _beside(left: PackedVector2Array, way: Vector2) -> bool:
	for l in left:
		if l.dot(way) > FAN:
			return true
	return false


# Whether [param way], from thing [param i] to [param j], runs through a thing, or over or under another way too near it: only
# the things of [param things] within [param round_most] of it, and the ways of [param laid] whose boxes meet its, are looked at.
static func _meets(way: Way, i: int, j: int, at: PackedVector2Array, bottom: PackedFloat32Array, size: PackedVector3Array,
	others: Array[Way], clear: float, side: float, things: Near, laid: Near, round_most: float) -> bool:
	var box := way.box
	for k in things.within(box.grow(round_most)):
		if k == i or k == j or bottom[k] + size[k].y < way.level:
			continue
		var round_it := Vector2(size[k].x, size[k].z).length() * 0.5 + side
		if not box.grow(round_it).has_point(at[k]):
			continue
		for p in way.line:
			if p.distance_squared_to(at[k]) < round_it * round_it:
				return true
	for w in laid.within(box):
		var o := others[w]
		if absf(o.level - way.level) >= clear or not o.box.intersects(box, true):
			continue
		for a in o.line.size() - 1:
			for b in way.line.size() - 1:
				if Geometry2D.segment_intersects_segment(o.line[a], o.line[a + 1], way.line[b], way.line[b + 1]) != null:
					return true
	return false


## The points [param spec] lays on [param found], over ground as high as [param ground] answers at a place (cm).
static func points(spec: Dictionary, found: Array[Way], ground: Callable) -> Layouts.Points:
	var out := Layouts.Points.new()
	var what := String(spec["what"])
	var side := float(spec["side"])
	for w in found.size():
		var way := found[w]
		var even := Flowing.evened(way.line, float(spec["spacing"]))
		var n := even.size() - 1
		var long := 0.0
		for k in n:
			long += even[k].distance_to(even[k + 1])
		for k in n:
			var dir := (even[k + 1] - even[k]).normalized()
			var p := (even[k] + even[k + 1]) * 0.5
			out.extent = (out.extent if out.extent.has_area() else Rect2(p - Vector2.ONE * 0.01, Vector2.ONE * 0.02)).expand(p)
			var under := float(ground.call(p.x, p.y))
			var said := {"out": (float(k) + 0.5) / float(n), "line": float(w) / float(maxi(found.size() - 1, 1)),
				"step": even[k].distance_to(even[k + 1]), "high": way.level - under, "long": long}
			var yaw := rad_to_deg(atan2(dir.x, dir.y))
			match what:
				"edges":
					for s: float in [1.0, -1.0]:
						var off := dir.orthogonal() * s
						out.add(p + off * side, Vector2.ZERO, rad_to_deg(atan2(off.x, off.y)), said, way.level)
				"piers":
					out.add(p, Vector2.ZERO, yaw, said, under)
				_:
					out.add(p, Vector2.ZERO, yaw, said, way.level)
	return out

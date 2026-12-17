extends RefCounted
class_name Layouts

## Layouts - where the things of a distribution go ([Distribution]): a named primitive told its numbers, making points, each
## with the names the layout says of it. Centimeters throughout, in the place's own space: x right, z toward the viewer, the
## middle of the place at 0.
##
## Each layout is a row of [constant REGISTRY] (`use`), its numbers the row's `fields` (a distribution's schema is them,
## [constant SHAPES]). What every layout hands each point is [Points]: where it is, the lot it stands on (width and depth; 0 where
## a layout has none), which way it faces, and its own names (a lot's distance from the street, which block or arm it is in...);
## a layout with streets hands them too, the lines `along` follows. A region it fills is a rectangle or a disc (`shape`), less
## the `holes` written for it, where no point stands.
##
## `on` (points on the things another distribution stood) and `along` a distribution's streets are worked by [Distribution],
## which has the other's instances; [method points] makes every other.
##
## Pure, and the same points from the same numbers and seed on any machine ([method Roll.rng]).
##
## Test: tests/geometry/layouts_unit.gd.


## What a layout hands its distribution.
class Points:
	extends RefCounted
	## Where each point is (cm).
	var at := PackedVector2Array()
	## The lot each stands on, width and depth (cm; 0, 0 where the layout has no lots).
	var lot := PackedVector2Array()
	## The way each faces (degrees about the upright, 0 toward +z).
	var yaw := PackedFloat32Array()
	## How high each stands (cm: 0 on the floor; on another thing, its height there).
	var base := PackedFloat32Array()
	## What the layout says of each point, by name: one number a point ([constant REGISTRY]'s `names`).
	var names := {}
	## The streets a layout cuts, each a pair of points in [member streets] (from, to): what `along` follows.
	var streets := PackedVector2Array()
	## The box the layout fills (cm).
	var extent := Rect2()

	func count() -> int:
		return at.size()

	## A name's numbers, all 0 where the layout says nothing of it.
	func named(name: String) -> PackedFloat32Array:
		if names.has(name):
			return names[name]
		var out := PackedFloat32Array()
		out.resize(at.size())
		return out

	## A point added, with what the layout says of it (a name it leaves out is 0 for it). A packed array taken out of a
	## dictionary is a copy once written, so each is put back.
	func add(p: Vector2, lot_of: Vector2, yaw_of: float, said: Dictionary, base_of := 0.0) -> void:
		at.append(p)
		lot.append(lot_of)
		yaw.append(yaw_of)
		base.append(base_of)
		for k: Variant in said:
			if not names.has(k):
				var fresh := PackedFloat32Array()
				fresh.resize(at.size() - 1)
				names[k] = fresh
		for k: Variant in names:
			var col: PackedFloat32Array = names[k]
			col.append(float(said.get(k, 0.0)))
			names[k] = col


## The most points one layout makes: past it the layout stops, saying so.
const MOST := 60000

## A region a layout fills, or a hole in it.
const REGION := {"type": "record", "fields": {
	"shape": {"type": "choice", "options": ["rect", "disc"], "default": "rect",
		"blurb": "A rectangle `size` wide and deep, or a disc as wide as `size`'s first number."},
	"at": {"type": "vec2", "default": [0.0, 0.0], "blurb": "Its middle (cm)."},
	"size": {"type": "vec2", "required": true, "blurb": "How wide (x) and deep (z) it is (cm)."}}}

## Every layout's rows: its fields (each typed, centimeters where a length), and the names it hands each point.
const REGISTRY := {
	"one": {"label": "One",
		"blurb": "One thing, at the middle or where `at` says: the ground a place stands on, a landmark.",
		"fields": {"at": {"type": "vec2", "default": [0.0, 0.0], "blurb": "Where it stands (cm)."},
			"lot": {"type": "vec2", "default": [0.0, 0.0],
				"blurb": "How wide and deep it stands (cm), handed to the law as `lot_w` and `lot_d` (0: its own size)."}},
		"names": {}},
	"grid": {"label": "Grid",
		"blurb": "Rows and columns at an even step, over the region: a board's chips, a field's plants, a parade.",
		"fields": {"size": {"type": "vec2", "required": true, "blurb": "How wide and deep the grid is (cm)."},
			"step": {"type": "vec2", "required": true, "blurb": "How far apart two columns and two rows are (cm)."},
			"jitter": {"type": "fraction", "default": 0.0,
				"blurb": "How far each point strays from its place, a share of a step."},
			"shape": {"type": "choice", "options": ["rect", "disc"], "default": "rect",
				"blurb": "Whether the grid fills a rectangle or the disc inside it."},
			"turn": {"type": "angle", "default": 0.0, "blurb": "How far the whole grid is turned (degrees)."}},
		"names": {"col": "Which column, 0 at the left to 1 at the right.", "row": "Which row, 0 at the back to 1 at the front."}},
	"blocks": {"label": "Blocks",
		"blurb": "A city's grid: blocks of different sizes between streets, each block cut into lots, avenues cut across on the diagonal. A point is a lot's middle, its lot its size.",
		"fields": {"size": {"type": "vec2", "required": true, "blurb": "How wide and deep the city is (cm)."},
			"block": {"type": "vec2", "required": true,
				"blurb": "The least and most a block measures along a side (cm), drawn for each row and column of blocks."},
			"street": {"type": "centimeters", "max": 40.0, "default": 1.5, "blurb": "How wide a street is (cm)."},
			"lots": {"type": "vec2", "default": [1.0, 3.0],
				"blurb": "The least and most lots along a side of a block, drawn for each block."},
			"gap": {"type": "centimeters", "max": 10.0, "default": 0.15,
				"blurb": "How far apart two lots of a block stand (cm)."},
			"avenues": {"type": "whole", "min": 0, "max": 8, "default": 0,
				"blurb": "How many avenues cut across the grid on a slant, no lot standing on them."},
			"avenue": {"type": "centimeters", "max": 60.0, "default": 0.0,
				"blurb": "How wide an avenue is (cm; 0: twice a street)."},
			"shape": {"type": "choice", "options": ["rect", "disc"], "default": "rect",
				"blurb": "Whether the city fills a rectangle or the disc inside it."},
			"turn": {"type": "angle", "default": 0.0, "blurb": "How far the whole grid is turned (degrees)."}},
		"names": {"edge": "How far the lot's middle is from the nearest street or avenue (cm).",
			"block": "The block's own number, 0 to 1: every lot of one block has the same.",
			"corner": "1 for a lot at a corner of its block, else 0."}},
	"scatter": {"label": "Scatter",
		"blurb": "Points as close as `spacing` and no closer, everywhere in the region, in no order: a village, a wood, a field of stones.",
		"fields": {"size": {"type": "vec2", "required": true, "blurb": "How wide and deep the region is (cm)."},
			"spacing": {"type": "centimeters", "min": 0.05, "required": true,
				"blurb": "How close two points may stand (cm)."},
			"shape": {"type": "choice", "options": ["rect", "disc"], "default": "rect",
				"blurb": "A rectangle, or the disc inside it."}},
		"names": {}},
	"spiral": {"label": "Spiral",
		"blurb": "Arms winding out from a middle with open ground between them - water, a park, nothing - like a vortex or a galaxy. Each point faces along its arm.",
		"fields": {"radius": {"type": "centimeters", "min": 1.0, "required": true,
				"blurb": "How far out the arms reach (cm)."},
			"inner": {"type": "centimeters", "default": 0.0,
				"blurb": "How far out the arms begin (cm): inside it, the middle is open."},
			"arms": {"type": "whole", "min": 1, "max": 12, "default": 3, "blurb": "How many arms."},
			"turns": {"type": "number", "min": 0.0, "max": 4.0, "default": 0.75,
				"blurb": "How far round an arm winds from its start to its end (turns)."},
			"width": {"type": "fraction", "default": 0.5,
				"blurb": "How much of the way round from one arm to the next an arm takes; the rest is open."},
			"spacing": {"type": "centimeters", "min": 0.05, "required": true,
				"blurb": "How close two points may stand (cm)."}},
		"names": {"arm": "Which arm, 0 to 1.", "out": "How far out along its arm, 0 at its start to 1 at its end.",
			"edge": "How far the point is from its arm's nearer side (cm)."}},
	"rings": {"label": "Rings",
		"blurb": "Rings of lots round a middle with ring roads between them: a city round a hill, a castle's walls, a target.",
		"fields": {"radius": {"type": "centimeters", "min": 1.0, "required": true,
				"blurb": "How far out the outermost ring reaches (cm)."},
			"inner": {"type": "centimeters", "default": 0.0, "blurb": "How far out the first ring begins (cm)."},
			"rings": {"type": "whole", "min": 1, "max": 40, "default": 4, "blurb": "How many rings."},
			"road": {"type": "centimeters", "max": 40.0, "default": 1.5,
				"blurb": "How wide the road between two rings is (cm)."},
			"spacing": {"type": "centimeters", "min": 0.05, "required": true,
				"blurb": "How far apart two lots of a ring stand along it (cm)."}},
		"names": {"ring": "Which ring, 0 the innermost to 1 the outermost.",
			"edge": "How far the point is from the nearer road (cm)."}},
	"along": {"label": "Along",
		"blurb": "Points at an even step along lines: the `points` written, or the streets of the distribution `of` names - lamps down a road, trees along a river. Each faces along its line.",
		"fields": {"points": {"type": "points", "default": [],
				"blurb": "A line's points, [[x, z], ...] (cm); none where `of` names a distribution whose streets it follows."},
			"of": {"type": "key", "default": "", "blurb": "The distribution whose streets it follows, written before this one."},
			"spacing": {"type": "centimeters", "min": 0.05, "required": true,
				"blurb": "How far apart two points stand along a line (cm)."},
			"side": {"type": "centimeters", "max": 100.0, "default": 0.0,
				"blurb": "How far to each side of the line the points stand (cm; 0: on it)."}},
		"names": {"out": "How far along its line, 0 to 1.", "line": "Which line, 0 to 1."}},
	"on": {"label": "On",
		"blurb": "Points on the things another distribution stood: on their tops, up their sides, at their feet - the lights on a city's roofs and ledges, birds on the trees.",
		"fields": {"of": {"type": "key", "required": true, "blurb": "The distribution they stand on, written before this one."},
			"where": {"type": "choice", "options": ["top", "side", "foot"], "default": "top",
				"blurb": "On top of each, somewhere up its sides, or on the ground at its foot."},
			"count": {"type": "vec2", "default": [1.0, 1.0],
				"blurb": "The least and most points on each thing, drawn for each (a fraction is a chance of one more)."}},
		"names": {"on_h": "How tall the thing it stands on is (cm).", "up": "How far up the thing, 0 its foot to 1 its top."}},
}

## Each layout as the shape a distribution's `layout` is checked by ([Schema] `one_of`, by `use`).
static var SHAPES := _shapes()


static func _shapes() -> Dictionary:
	var shapes := {}
	for k: Variant in REGISTRY:
		var fields: Dictionary = (REGISTRY[k] as Dictionary)["fields"]
		var f := fields.duplicate()
		f["use"] = {"type": "key", "required": true, "blurb": "Which layout."}
		f["holes"] = {"type": "list", "of": REGION, "default": [], "blurb": "Where no point stands."}
		shapes[k] = {"type": "record", "fields": f}
	return {"type": "one_of", "by": "use", "shapes": shapes}


## The points layout [param spec] makes (its `use` and its numbers, as its row's fields say, every default laid in), drawn from
## [param seed]. `on` and `along` a distribution are [Distribution]'s; asked here, they make none.
static func points(spec: Dictionary, seed: int) -> Points:
	var use := String(spec.get("use", ""))
	var out := Points.new()
	match use:
		"one":
			var lot := _v2(spec, "lot", Vector2.ZERO)
			out.add(_v2(spec, "at", Vector2.ZERO), lot, 0.0, {})
			out.extent = Rect2(_v2(spec, "at", Vector2.ZERO) - lot * 0.5, lot)
		"grid":
			_grid(spec, seed, out)
		"blocks":
			_blocks(spec, seed, out)
		"scatter":
			var size := _v2(spec, "size", Vector2.ONE)
			var disc := String(spec.get("shape", "rect")) == "disc"
			out.extent = Rect2(-size * 0.5, size)
			for p in poisson(out.extent, float(spec.get("spacing", 1.0)), seed, "scatter"):
				if not disc or _in_disc(p, Vector2.ZERO, size.x * 0.5):
					out.add(p, Vector2.ZERO, Roll.rng(seed, "scatter yaw %d" % out.count()).randf() * 360.0, {})
		"spiral":
			_spiral(spec, seed, out)
		"rings":
			_rings(spec, seed, out)
		"along":
			var pts := PackedVector2Array()
			for p: Variant in spec.get("points", []):
				pts.append(Vector2(float((p as Array)[0]), float((p as Array)[1])))
			if pts.size() >= 2:
				var lines := PackedVector2Array()
				for i in pts.size() - 1:
					lines.append(pts[i])
					lines.append(pts[i + 1])
				along(lines, float(spec.get("spacing", 1.0)), float(spec.get("side", 0.0)), out)
		_:
			pass
	return without_holes(out, spec.get("holes", []) as Array)


## [param from] less every point in one of [param holes] (each a [constant REGION]).
static func without_holes(from: Points, holes: Array) -> Points:
	if holes.is_empty():
		return from
	var out := Points.new()
	out.streets = from.streets
	out.extent = from.extent
	for i in from.count():
		var p := from.at[i]
		var hit := false
		for h: Variant in holes:
			hit = hit or in_region(p, h as Dictionary)
		if not hit:
			var said := {}
			for k: Variant in from.names:
				said[k] = (from.names[k] as PackedFloat32Array)[i]
			out.add(p, from.lot[i], from.yaw[i], said, from.base[i] if i < from.base.size() else 0.0)
	return out


## Whether [param p] is in region [param r] ([constant REGION]).
static func in_region(p: Vector2, r: Dictionary) -> bool:
	var at := _v2(r, "at", Vector2.ZERO)
	var size := _v2(r, "size", Vector2.ZERO)
	if String(r.get("shape", "rect")) == "disc":
		return _in_disc(p, at, size.x * 0.5)
	return absf(p.x - at.x) <= size.x * 0.5 and absf(p.y - at.y) <= size.y * 0.5


## Points along [param lines] (pairs of ends, each a line), [param spacing] apart along each, [param side] to each side of it
## (0: on it), each facing along its line, added to [param out].
static func along(lines: PackedVector2Array, spacing: float, side: float, out: Points) -> void:
	var n_lines := lines.size() / 2
	var step := maxf(spacing, 0.05)
	for li in n_lines:
		var a := lines[li * 2]
		var b := lines[li * 2 + 1]
		var length := a.distance_to(b)
		if length < 0.001:
			continue
		var dir := (b - a) / length
		var across := Vector2(-dir.y, dir.x)
		var yaw := rad_to_deg(atan2(dir.x, dir.y))
		var n := maxi(1, int(floor(length / step)))
		for k in n + 1:
			if out.count() >= MOST:
				return
			var f := float(k) / float(n)
			var p := a.lerp(b, f)
			var said := {"out": f, "line": float(li) / float(maxi(n_lines - 1, 1))}
			if side > 0.0:
				out.add(p + across * side, Vector2.ZERO, yaw, said)
				out.add(p - across * side, Vector2.ZERO, yaw + 180.0, said)
			else:
				out.add(p, Vector2.ZERO, yaw, said)
		out.extent = (out.extent if out.extent.has_area() else Rect2(a, Vector2.ZERO)).expand(a).expand(b)


## Points no closer than [param spacing] filling [param box], in no order (Bridson's sampling): the same box, spacing, seed and
## salt give the same points.
static func poisson(box: Rect2, spacing: float, seed: int, salt: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	var r := maxf(spacing, 0.05)
	var cell := r / sqrt(2.0)
	var nx := maxi(1, int(ceil(box.size.x / cell)))
	var nz := maxi(1, int(ceil(box.size.y / cell)))
	if nx * nz > MOST * 4:
		push_error("ghost: Layouts - %d by %d cells for spacing %.2f cm over %s: past the most a layout fills" % [nx, nz, r, box])
		return out
	var grid := PackedInt32Array()
	grid.resize(nx * nz)
	grid.fill(-1)
	var dice := Roll.rng(seed, "poisson " + salt)
	var active := PackedInt32Array()
	var first := box.position + Vector2(dice.randf() * box.size.x, dice.randf() * box.size.y)
	out.append(first)
	grid[_cell_of(first, box, cell, nx, nz)] = 0
	active.append(0)
	var r2 := r * r
	while not active.is_empty() and out.size() < MOST:
		var ai := dice.randi_range(0, active.size() - 1)
		var base := out[active[ai]]
		var placed := false
		for _t in 24:
			var ang := dice.randf() * TAU
			var dist := r * (1.0 + dice.randf())
			var q := base + Vector2(cos(ang), sin(ang)) * dist
			if not box.has_point(q):
				continue
			var cx := int((q.x - box.position.x) / cell)
			var cz := int((q.y - box.position.y) / cell)
			var clear := true
			for dz in range(maxi(cz - 2, 0), mini(cz + 3, nz)):
				for dx in range(maxi(cx - 2, 0), mini(cx + 3, nx)):
					var j := grid[dz * nx + dx]
					if j >= 0 and out[j].distance_squared_to(q) < r2:
						clear = false
						break
				if not clear:
					break
			if clear:
				out.append(q)
				grid[clampi(cz, 0, nz - 1) * nx + clampi(cx, 0, nx - 1)] = out.size() - 1
				active.append(out.size() - 1)
				placed = true
				break
		if not placed:
			active.remove_at(ai)
	return out


# --- the layouts -------------------------------------------------------------------------------

static func _grid(spec: Dictionary, seed: int, out: Points) -> void:
	var size := _v2(spec, "size", Vector2.ONE)
	var step := _v2(spec, "step", Vector2.ONE).max(Vector2(0.05, 0.05))
	var jitter := float(spec.get("jitter", 0.0))
	var disc := String(spec.get("shape", "rect")) == "disc"
	var turn := deg_to_rad(float(spec.get("turn", 0.0)))
	var cols := maxi(1, int(floor(size.x / step.x)) + 1)
	var rows := maxi(1, int(floor(size.y / step.y)) + 1)
	if cols * rows > MOST:
		push_error("ghost: Layouts - a grid of %d by %d: past the most a layout makes (%d)" % [cols, rows, MOST])
		return
	out.extent = Rect2(-size * 0.5, size)
	var dice := Roll.rng(seed, "grid")
	var span := Vector2(step.x * (cols - 1), step.y * (rows - 1))
	for r in rows:
		for c in cols:
			var p := Vector2(c * step.x, r * step.y) - span * 0.5
			if jitter > 0.0:
				p += Vector2(dice.randf() - 0.5, dice.randf() - 0.5) * step * jitter
			if disc and not _in_disc(p, Vector2.ZERO, size.x * 0.5):
				continue
			out.add(p.rotated(-turn), step, rad_to_deg(turn),
				{"col": float(c) / float(maxi(cols - 1, 1)), "row": float(r) / float(maxi(rows - 1, 1))})


## Spans along one side: each `[from, to]` of a block, a street between two, drawn from [param lo] to [param hi] wide.
static func _spans(length: float, lo: float, hi: float, street: float, dice: RandomNumberGenerator) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var at := -length * 0.5 + street * 0.5
	var end := length * 0.5 - street * 0.5
	while at < end - lo * 0.5:
		var w := minf(lerpf(lo, hi, dice.randf()), end - at)
		out.append(Vector2(at, at + w))
		at += w + street
	return out


static func _blocks(spec: Dictionary, seed: int, out: Points) -> void:
	var size := _v2(spec, "size", Vector2(100.0, 100.0))
	var block := _v2(spec, "block", Vector2(10.0, 20.0))
	var street := float(spec.get("street", 1.5))
	var lots := _v2(spec, "lots", Vector2(1.0, 3.0))
	var gap := float(spec.get("gap", 0.15))
	var disc := String(spec.get("shape", "rect")) == "disc"
	var turn := deg_to_rad(float(spec.get("turn", 0.0)))
	var dice := Roll.rng(seed, "blocks")
	var lo := maxf(minf(block.x, block.y), 0.5)
	var hi := maxf(block.x, block.y)
	var cols := _spans(size.x, lo, hi, street, dice)
	var rows := _spans(size.y, lo, hi, street, dice)
	out.extent = Rect2(-size * 0.5, size)
	# the streets: between every two spans, and round the outside
	var streets := PackedVector2Array()
	var xs: Array[float] = [-size.x * 0.5]
	for c in cols:
		xs.append(c.y + street * 0.5)
	var zs: Array[float] = [-size.y * 0.5]
	for r in rows:
		zs.append(r.y + street * 0.5)
	for x in xs:
		streets.append(Vector2(x, -size.y * 0.5))
		streets.append(Vector2(x, size.y * 0.5))
	for z in zs:
		streets.append(Vector2(-size.x * 0.5, z))
		streets.append(Vector2(size.x * 0.5, z))
	# the avenues: straight across on a slant, each through a point near the middle
	var avenues := PackedVector2Array()
	var wide := float(spec.get("avenue", 0.0))
	wide = wide if wide > 0.0 else street * 2.0
	var reach := size.length()
	for k in int(spec.get("avenues", 0)):
		var ang := deg_to_rad(lerpf(25.0, 65.0, dice.randf())) * (1.0 if k % 2 == 0 else -1.0)
		var through := Vector2((dice.randf() - 0.5) * size.x * 0.6, (dice.randf() - 0.5) * size.y * 0.6)
		var dir := Vector2(cos(ang), sin(ang))
		avenues.append(through - dir * reach)
		avenues.append(through + dir * reach)
	for i in avenues.size() / 2:
		var a := _clipped(avenues[i * 2], avenues[i * 2 + 1], out.extent)
		if a.size() == 2:
			streets.append(a[0])
			streets.append(a[1])
	for ci in cols.size():
		for ri in rows.size():
			var cx := cols[ci]
			var rz := rows[ri]
			var own := dice.randf()
			var nx := clampi(int(round(lerpf(lots.x, lots.y, dice.randf()))), 1, 64)
			var nz := clampi(int(round(lerpf(lots.x, lots.y, dice.randf()))), 1, 64)
			var lw := (cx.y - cx.x) / nx
			var ld := (rz.y - rz.x) / nz
			for i in nx:
				for j in nz:
					if out.count() >= MOST:
						push_error("ghost: Layouts - blocks past the most a layout makes (%d)" % MOST)
						return
					var p := Vector2(cx.x + (i + 0.5) * lw, rz.x + (j + 0.5) * ld)
					if disc and not _in_disc(p, Vector2.ZERO, minf(size.x, size.y) * 0.5):
						continue
					var lot := Vector2(maxf(lw - gap, lw * 0.3), maxf(ld - gap, ld * 0.3))
					var edge := minf(minf(p.x - cx.x, cx.y - p.x), minf(p.y - rz.x, rz.y - p.y)) + street * 0.5
					var off_avenue := true
					for k in avenues.size() / 2:
						var d := _to_line(p, avenues[k * 2], avenues[k * 2 + 1])
						off_avenue = off_avenue and d > wide * 0.5 + lot.length() * 0.5
						edge = minf(edge, d - wide * 0.5)
					if not off_avenue:
						continue
					var corner := 1.0 if (i == 0 or i == nx - 1) and (j == 0 or j == nz - 1) else 0.0
					out.add(p.rotated(-turn), lot, rad_to_deg(turn), {"edge": maxf(edge, 0.0), "block": own, "corner": corner})
	if turn != 0.0:
		for i in streets.size():
			streets[i] = streets[i].rotated(-turn)
	out.streets = streets


static func _spiral(spec: Dictionary, seed: int, out: Points) -> void:
	var radius := float(spec.get("radius", 100.0))
	var inner := clampf(float(spec.get("inner", 0.0)), 0.0, radius * 0.95)
	var arms := maxi(1, int(spec.get("arms", 3)))
	var turns := float(spec.get("turns", 0.75))
	var width := clampf(float(spec.get("width", 0.5)), 0.02, 1.0)
	out.extent = Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	for p in poisson(out.extent, float(spec.get("spacing", 1.0)), seed, "spiral"):
		var r := p.length()
		if r > radius or r < inner:
			continue
		var out_f := (r - inner) / maxf(radius - inner, 0.001)
		# the angle an arm's middle line is at this far out, and how far round from it the point is, in arms
		var ang := fposmod(atan2(p.y, p.x) / TAU - out_f * turns, 1.0) * arms
		var arm := floori(ang)
		var off := ang - arm - 0.5
		if absf(off) > width * 0.5:
			continue
		var side := (width * 0.5 - absf(off)) / arms * TAU * r
		var tangent_ang := atan2(p.y, p.x) + PI * 0.5
		out.add(p, Vector2.ZERO, rad_to_deg(atan2(cos(tangent_ang), sin(tangent_ang))),
			{"arm": float(arm % arms) / float(maxi(arms - 1, 1)), "out": out_f, "edge": side})


static func _rings(spec: Dictionary, seed: int, out: Points) -> void:
	var radius := float(spec.get("radius", 100.0))
	var inner := clampf(float(spec.get("inner", 0.0)), 0.0, radius * 0.95)
	var n := maxi(1, int(spec.get("rings", 4)))
	var road := float(spec.get("road", 1.5))
	var spacing := maxf(float(spec.get("spacing", 2.0)), 0.05)
	var band := (radius - inner) / n
	var dice := Roll.rng(seed, "rings")
	out.extent = Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	var streets := PackedVector2Array()
	for k in n:
		var mid := inner + band * (k + 0.5)
		var deep := maxf(band - road, band * 0.3)
		var count := maxi(3, int(floor(TAU * mid / spacing)))
		var start := dice.randf() * TAU
		for i in count:
			if out.count() >= MOST:
				return
			var ang := start + TAU * i / count
			var p := Vector2(cos(ang), sin(ang)) * mid
			var face := rad_to_deg(atan2(-p.x, -p.y))
			out.add(p, Vector2(TAU * mid / count - 0.15, deep), face,
				{"ring": float(k) / float(maxi(n - 1, 1)), "edge": deep * 0.5})
		# the ring road outside this ring, as a polygon of short lines
		var rr := inner + band * (k + 1) - road * 0.5
		var segs := maxi(12, int(TAU * rr / 4.0))
		for s in segs:
			streets.append(Vector2(cos(TAU * s / segs), sin(TAU * s / segs)) * rr)
			streets.append(Vector2(cos(TAU * (s + 1) / segs), sin(TAU * (s + 1) / segs)) * rr)
	out.streets = streets


# --- helpers ----------------------------------------------------------------------------------

static func _v2(spec: Dictionary, key: String, otherwise: Vector2) -> Vector2:
	var v: Variant = spec.get(key)
	if v is Array and (v as Array).size() >= 2:
		return Vector2(float((v as Array)[0]), float((v as Array)[1]))
	if v is Vector2:
		return v
	return otherwise


static func _in_disc(p: Vector2, at: Vector2, r: float) -> bool:
	return p.distance_squared_to(at) <= r * r


static func _cell_of(p: Vector2, box: Rect2, cell: float, nx: int, nz: int) -> int:
	var cx := clampi(int((p.x - box.position.x) / cell), 0, nx - 1)
	var cz := clampi(int((p.y - box.position.y) / cell), 0, nz - 1)
	return cz * nx + cx


## How far [param p] is from the line through [param a] and [param b].
static func _to_line(p: Vector2, a: Vector2, b: Vector2) -> float:
	var d := b - a
	var l := d.length()
	if l < 0.0001:
		return p.distance_to(a)
	return absf(d.cross(p - a)) / l


## The part of the line from [param a] to [param b] inside [param box]: its two ends, or none.
static func _clipped(a: Vector2, b: Vector2, box: Rect2) -> PackedVector2Array:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	var lo := box.position
	var hi := box.end
	for axis in 2:
		var p0 := a[axis]
		var dd := d[axis]
		if absf(dd) < 1e-9:
			if p0 < lo[axis] or p0 > hi[axis]:
				return PackedVector2Array()
			continue
		var ta := (lo[axis] - p0) / dd
		var tb := (hi[axis] - p0) / dd
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	if t0 >= t1:
		return PackedVector2Array()
	return PackedVector2Array([a + d * t0, a + d * t1])

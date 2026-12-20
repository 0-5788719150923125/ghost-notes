extends RefCounted
class_name Flowing

## Flowing - rows winding over a place along smooth curves: the layout `flowing` ([Layouts]). Every place has a way the rows run
## there - straight out from the middle, round it, or a coil between the two, turning from one to another on the way out and swept
## aside by a slow noise - and each row is followed along it both ways until it would come too near one already there. No grid, no
## corner, and no two rows alike.
##
## Pure, for a worker. Test: tests/geometry/flowing_unit.gd.

const LAYOUT := {"label": "Flowing",
	"blurb": "Rows winding over a place along smooth curves that never cross: out from its middle, round it, or coiling between the two, and swept aside - a terraced hill, an old quarter, plots or towers along lanes that bend. What goes `along` it follows its curves.",
	"fields": {
		"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Its middle (m)."},
		"size": {"type": "vec2", "length": true, "required": true, "blurb": "How wide (x) and deep (z) it is (m), round."},
		"inner": {"type": "centimeters", "default": 0.0,
			"blurb": "How far out the rows begin (m): inside it the middle is open."},
		"turn": {"type": "vec2", "default": [90.0, 60.0],
			"blurb": "Which way the rows run, at the middle and at the edge (degrees): 0 straight out, 90 round the middle, 60 a wide coil. Two numbers apart bend every row as it goes."},
		"sway": {"type": "number", "min": 0.0, "max": 90.0, "default": 25.0,
			"blurb": "How far the rows are swept aside of that, here and there (degrees)."},
		"bend": {"type": "centimeters", "min": 1.0, "default": 120.0,
			"blurb": "How far it is from one such sweep to the next (m)."},
		"apart": {"type": "centimeters", "min": 0.5, "required": true, "blurb": "How far apart two rows run (m)."},
		"spacing": {"type": "centimeters", "min": 0.05, "required": true, "blurb": "How far apart two points of a row are (m)."},
		"side": {"type": "centimeters", "default": 0.0,
			"blurb": "How far to each side of a row's lane its points stand, facing it (m); 0: on the row, facing along it."},
		"shortest": {"type": "centimeters", "default": 20.0, "blurb": "The shortest row kept (m)."}},
	"names": {"out": "How far along its row, 0 to 1.", "line": "The number of its row, 0 to 1.",
		"step": "How far it is to the next point along the row (m).",
		"mid": "How far out from the middle, 0 to 1 at the edge."}}
const MOST := 400
## How many steps of a row lie between two rows, and how near another's a row may come before it ends (a share of `apart`).
const FINE := 6.0
const NEAR := 0.62


## The rows of [param spec] laid into [param out].
static func lay(spec: Dictionary, seed: int, out: Layouts.Points) -> void:
	var half := Layouts._v2(spec, "size", Vector2.ONE) * 0.5
	var apart := maxf(float(spec["apart"]), 0.5)
	var step := apart / FINE
	var noise := FastNoiseLite.new()
	noise.seed = hash([seed, "flowing"])
	noise.frequency = 0.5 / maxf(float(spec["bend"]), 1.0)
	noise.fractal_octaves = 2
	var turn := Layouts._v2(spec, "turn", Vector2(90.0, 60.0))
	var inner := float(spec["inner"])
	var r := func(p: Vector2) -> float: return Vector2(p.x / half.x, p.y / half.y).length()
	var way := func(p: Vector2) -> Vector2:
		var by := lerpf(turn.x, turn.y, clampf(r.call(p), 0.0, 1.0)) + noise.get_noise_2dv(p) * 2.0 * float(spec["sway"])
		return (p.normalized() if p.length() > 0.001 else Vector2.RIGHT).rotated(deg_to_rad(by))
	var open := func(p: Vector2) -> bool: return float(r.call(p)) <= 1.0 and p.length() >= inner
	var taken := {}                       # a cell `apart` wide -> the places of rows in it
	var near := func(p: Vector2, least: float) -> bool:
		var c := Vector2i((p / apart).floor())
		for i in range(-1, 2):
			for j in range(-1, 2):
				for q: Vector2 in taken.get(c + Vector2i(i, j), []):
					if q.distance_squared_to(p) < least * least:
						return true
		return false
	var rows: Array[PackedVector2Array] = []
	# (begun from beside the rows there are, so the place fills from one out; then wherever there is room left)
	var begins: Array[Vector2] = []
	var tries := Layouts.poisson(Rect2(-half, half * 2.0), apart, seed, "flowing")
	tries.sort()
	var next := 0
	while rows.size() < MOST and (not begins.is_empty() or next < tries.size()):
		var from: Vector2
		if begins.is_empty():
			from = tries[next]
			next += 1
		else:
			from = begins.pop_front()
		if not open.call(from) or near.call(from, apart * 0.98):
			continue
		var row := PackedVector2Array([from])
		for back: float in [1.0, -1.0]:
			var p := from
			var gone := 0
			while gone < 4000:
				# (by the way halfway there: a step keeps to its curve)
				var mid: Vector2 = p + (way.call(p) as Vector2) * step * 0.5 * back
				var q: Vector2 = p + (way.call(mid) as Vector2) * step * back
				if not open.call(q) or near.call(q, apart * NEAR) or gone > FINE * 4 \
					and _comes_back(row, q, apart * NEAR, back > 0.0):
					break
				if back > 0.0:
					row.append(q)
				else:
					row.insert(0, q)
				p = q
				gone += 1
		if step * (row.size() - 1) < float(spec["shortest"]):
			continue
		rows.append(row)
		for i in row.size():
			var c := Vector2i((row[i] / apart).floor())
			if not taken.has(c):
				taken[c] = []
			(taken[c] as Array).append(row[i])
			if i % int(FINE) == 0:
				var aside := (way.call(row[i]) as Vector2).orthogonal() * apart
				begins.append(row[i] + aside)
				begins.append(row[i] - aside)
	_place(rows, spec, half, out)


# Whether [param q], the next place of [param row] at its end ([param last]) or its start, is back beside where the row has been.
static func _comes_back(row: PackedVector2Array, q: Vector2, least: float, last: bool) -> bool:
	var skip := int(FINE) * 3
	for i in maxi(row.size() - skip, 0):
		if row[i if last else row.size() - 1 - i].distance_squared_to(q) < least * least:
			return true
	return false


static func _place(rows: Array[PackedVector2Array], spec: Dictionary, half: Vector2, out: Layouts.Points) -> void:
	var by := Layouts._v2(spec, "at", Vector2.ZERO)
	var side := float(spec["side"])
	out.extent = Rect2(by - half, half * 2.0)
	out.winding = true
	for i in rows.size():
		var row := rows[i]
		for k in row.size() - 1:
			out.streets.append(row[k] + by)
			out.streets.append(row[k + 1] + by)
		var even := evened(row, float(spec["spacing"]))
		var n := even.size() - 1
		for k in even.size():
			var dir := (even[mini(k + 1, n)] - even[maxi(k - 1, 0)]).normalized()
			var said := {"out": float(k) / float(maxi(n, 1)), "line": float(i) / float(maxi(rows.size() - 1, 1)),
				"step": even[0].distance_to(even[mini(1, n)]),
				"mid": Vector2(even[k].x / half.x, even[k].y / half.y).length()}
			if side <= 0.0:
				out.add(even[k] + by, Vector2.ZERO, rad_to_deg(atan2(dir.x, dir.y)), said)
				continue
			for s: float in [1.0, -1.0]:
				var off := dir.orthogonal() * s
				out.add(even[k] + by + off * side, Vector2.ZERO, rad_to_deg(atan2(-off.x, -off.y)), said)


## Line [param line] as points [param spacing] apart or as near it as ends on its end, as it bends.
static func evened(line: PackedVector2Array, spacing: float) -> PackedVector2Array:
	var total := 0.0
	for i in line.size() - 1:
		total += line[i].distance_to(line[i + 1])
	var n := maxi(1, roundi(total / maxf(spacing, 0.05)))
	var out := PackedVector2Array()
	var seg := 0
	var gone := 0.0
	for k in n + 1:
		var want := total * float(k) / float(n)
		while seg < line.size() - 2 and gone + line[seg].distance_to(line[seg + 1]) < want:
			gone += line[seg].distance_to(line[seg + 1])
			seg += 1
		out.append(line[seg].lerp(line[seg + 1],
			clampf((want - gone) / maxf(line[seg].distance_to(line[seg + 1]), 1e-5), 0.0, 1.0)))
	return out

extends RefCounted
class_name Quarters

## Quarters - several layouts side by side in one place, each on ground of its own: the layout `quarters` ([Layouts]). The ground
## nearest a quarter's middle is that quarter's, so where two meet is a straight line, and a wide street runs along it: the grid of
## one town coming up against the grid of another at a slant, rings round a square with blocks beyond them, lanes grown old inside
## a surveyed plan.
##
## A quarter's streets end where its ground does, and no lot of it stands over the line. Pure, for a worker. Test:
## tests/geometry/quarters_unit.gd.

## The layouts a quarter may be laid by: those that need nothing but their own numbers.
const LAID := ["blocks", "rings", "lanes", "grid", "scatter", "spiral"]
const QUARTER := {"at": {"type": "vec2", "length": true, "required": true, "blurb": "Its middle (m), from the place's."},
	"pull": {"type": "centimeters", "default": 0.0,
		"blurb": "How far its ground reaches over its neighbors' (m): 0 all share evenly, more for a larger quarter."}}
const LAYOUT := {"label": "Quarters",
	"blurb": "Several layouts side by side, each on the ground nearest its own middle, a wide street along every line where two meet: grids that come together at a slant, rings round a square with blocks beyond, old lanes inside a surveyed plan.",
	"fields": {
		"size": {"type": "vec2", "length": true, "required": true, "blurb": "How wide and deep the whole place is (m)."},
		"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Where its middle is (m)."},
		"shape": {"type": "choice", "options": ["rect", "disc"], "default": "disc",
			"blurb": "Whether it fills a rectangle or the disc inside it."},
		"width": {"type": "centimeters", "min": 0.0, "max": 80.0, "default": 6.0,
			"blurb": "How wide the street is where two quarters meet (m)."},
		"squares": {"type": "number", "min": 0.0, "max": 3.0, "default": 0.0,
			"blurb": "How large the open ground is where its streets meet, beside what their widths ask (0: they cross as they lie)."},
		"quarters": {"type": "list", "required": true, "of": {"type": "data"},
			"blurb": "The quarters, each `{\"at\", \"pull\", \"lay\"}`: `lay` a layout with its numbers (blocks, rings, lanes, grid, scatter, spiral), laid round the quarter's own middle."}},
	"names": {"quarter": "Which quarter, 0 the first to 1 the last.",
		"edge": "How far the lot's middle is from the nearest street of its quarter's own (m; 0 where its layout does not say).",
		"seam": "How far it is from the line where its quarter ends (m; 999 with one alone)."}}
const FAR := 999.0


## The quarters of [param spec] laid into [param out].
static func lay(spec: Dictionary, seed: int, out: Layouts.Points) -> void:
	var size := Layouts._v2(spec, "size", Vector2.ONE)
	var box := Rect2(-size * 0.5, size)
	var disc := minf(size.x, size.y) * 0.5 if String(spec.get("shape", "disc")) == "disc" else INF
	var width := float(spec.get("width", 6.0))
	var of: Array = spec["quarters"]
	var hearts := PackedVector2Array()
	var pulls := PackedFloat32Array()
	for q: Dictionary in of:
		hearts.append(Layouts._v2(q, "at", Vector2.ZERO))
		pulls.append(float(q.get("pull", 0.0)))
	out.extent = box
	for k in of.size():
		var laid := Layouts.points((of[k] as Dictionary)["lay"], hash([seed, "quarter", k]))
		var which := float(k) / float(maxi(of.size() - 1, 1))
		for i in laid.count():
			var p := laid.at[i] + hearts[k]
			if not box.has_point(p) or p.length() > disc - laid.lot[i].length() * 0.25 \
					or _over_seam(p, laid.lot[i], laid.yaw[i], k, hearts, pulls, width * 0.5):
				continue
			if out.count() >= Layouts.MOST:
				push_error("ghost: Quarters - past the most a layout makes (%d)" % Layouts.MOST)
				return
			var said := {"quarter": which, "seam": minf(seam_of(p, k, hearts, pulls), FAR)}
			for name: String in laid.names:
				if name != "seam":
					said[name] = (laid.names[name] as PackedFloat32Array)[i]
			out.add(p, laid.lot[i], laid.yaw[i], said)
		var own: Dictionary = (of[k] as Dictionary)["lay"]
		var wide := float(own.get("street", own.get("width", own.get("road", 0.0))))
		for i in laid.streets.size() / 2:
			var a := inside(laid.streets[i * 2] + hearts[k], laid.streets[i * 2 + 1] + hearts[k], k, hearts, pulls, box, disc)
			if a.size() == 2:
				_street(out, a, laid.street_wide[i] if i < laid.street_wide.size() else wide)
	for k in hearts.size():
		for j in range(k + 1, hearts.size()):
			var line := _seam(k, j, hearts, pulls, size.length())
			line = inside(line[0], line[1], k, hearts, pulls, box, disc, j)
			if line.size() == 2:
				_street(out, line, width)


# Whether a lot [param lot] cm at [param p], turned [param yaw] degrees, comes within [param off] cm of a line where quarter
# [param k]'s ground ends.
static func _over_seam(p: Vector2, lot: Vector2, yaw: float, k: int, hearts: PackedVector2Array, pulls: PackedFloat32Array,
		off: float) -> bool:
	for j in hearts.size():
		if j == k:
			continue
		var apart := hearts[j] - hearts[k]
		var side := (apart / maxf(apart.length(), 0.01)).rotated(deg_to_rad(yaw)).abs()
		if seam_of(p, k, hearts, pulls, j) < off + side.dot(lot) * 0.5:
			return true
	return false


## How far [param p] is from the line where quarter [param k] of [param hearts] ends (cm): below 0 on another's ground. [param with]: the
## line it has with that one alone.
static func seam_of(p: Vector2, k: int, hearts: PackedVector2Array, pulls: PackedFloat32Array, with := -1) -> float:
	var best := FAR * 100.0
	var own := p.distance_squared_to(hearts[k]) - pulls[k] * absf(pulls[k])
	for j in hearts.size():
		if j != k and (with < 0 or j == with):
			var other := p.distance_squared_to(hearts[j]) - pulls[j] * absf(pulls[j])
			best = minf(best, (other - own) / maxf(2.0 * hearts[j].distance_to(hearts[k]), 0.01))
	return best


## The part of the line from [param a] to [param b] on quarter [param k]'s ground, in [param box] and in the disc [param disc] cm
## round the middle: its two ends, or none. [param but]: a quarter whose ground is not asked of (the one across the line).
static func inside(a: Vector2, b: Vector2, k: int, hearts: PackedVector2Array, pulls: PackedFloat32Array, box: Rect2, disc: float,
		but := -1) -> PackedVector2Array:
	var line := Layouts._clipped(a, b, box)
	if line.size() == 2 and disc < INF:
		var d := line[1] - line[0]
		var by := d.dot(d)
		var half := line[0].dot(d)
		var root := half * half - by * (line[0].length_squared() - disc * disc)
		if by <= 0.0 or root <= 0.0:
			return PackedVector2Array()
		line = _cut(line, (-half - sqrt(root)) / by, (-half + sqrt(root)) / by)
	for j in hearts.size():
		if j == k or j == but or line.size() != 2:
			continue
		# (how much nearer each end is to the other's middle: even along the line)
		var two := PackedInt32Array([k, j])
		var from := _over(line[0], two, hearts, pulls)
		var to := _over(line[1], two, hearts, pulls)
		if from < 0.0 and to < 0.0:
			return PackedVector2Array()
		if from < 0.0:
			line = _cut(line, from / (from - to), 1.0)
		elif to < 0.0:
			line = _cut(line, 0.0, from / (from - to))
	return line


static func _over(p: Vector2, two: PackedInt32Array, hearts: PackedVector2Array, pulls: PackedFloat32Array) -> float:
	return p.distance_squared_to(hearts[two[1]]) - pulls[two[1]] * absf(pulls[two[1]]) \
		- p.distance_squared_to(hearts[two[0]]) + pulls[two[0]] * absf(pulls[two[0]])


static func _cut(line: PackedVector2Array, from: float, to: float) -> PackedVector2Array:
	from = maxf(from, 0.0)
	to = minf(to, 1.0)
	return PackedVector2Array([line[0].lerp(line[1], from), line[0].lerp(line[1], to)]) if to > from else PackedVector2Array()


# The line where quarters [param k] and [param j] meet, [param long] cm either way.
static func _seam(k: int, j: int, hearts: PackedVector2Array, pulls: PackedFloat32Array, long: float) -> PackedVector2Array:
	var apart := hearts[j] - hearts[k]
	var far := maxf(apart.length(), 0.01)
	var way := apart / far
	var at := hearts[k] + way * (far * far + pulls[k] * absf(pulls[k]) - pulls[j] * absf(pulls[j])) / (2.0 * far)
	return PackedVector2Array([at - way.orthogonal() * long, at + way.orthogonal() * long])


static func _street(out: Layouts.Points, line: PackedVector2Array, wide: float) -> void:
	out.streets.append(line[0])
	out.streets.append(line[1])
	out.street_wide.append(wide)

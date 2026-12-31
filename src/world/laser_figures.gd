extends RefCounted
class_name LaserFigures

## LaserFigures - what [LaserShow]'s beams draw: figures that are the same all the way down (curves folded out of themselves,
## circles in the gaps of circles, the edges of Julia sets) and what a plane's own lines become when it is mapped onto another
## (a grid through a function, the lines of a field, the straight lines of a round world).
##
## A FIGURE IS STROKES, one a beam: [method strokes] has so many of them, each of so many points, in a circle of radius 1. A curve
## in one line is cut into them end to end; one of many pieces has a piece a stroke. So any figure becomes any other, stroke by
## stroke.
##
## Test: tests/world/laser_show_unit.gd.

## Curves a turtle walks: what it starts as, what each letter becomes, how far it turns at a + or a - (degrees), and how many
## times over. `F`, `G`, `A` and `B` are steps, where [constant STILL] does not say they are none.
const CURVES := {
	"snowflake": ["F--F--F", {"F": "F+F--F+F"}, 60.0, 4],
	"island": ["F-F-F-F", {"F": "F-F+F+FF-F-F+F"}, 90.0, 2],
	"pentaflake": ["F-F-F-F-F", {"F": "F-F-F++F+F-F"}, 72.0, 3],
	"dragon": ["F", {"F": "F+G", "G": "F-G"}, 90.0, 10],
	"terdragon": ["F", {"F": "F+F-F"}, 120.0, 6],
	"levy": ["F", {"F": "+F--F+"}, 45.0, 10],
	"hilbert": ["A", {"A": "+BF-AFA-FB+", "B": "-AF+BFB+FA-"}, 90.0, 4],
	"gosper": ["A", {"A": "A-B--B+A++AA+B-", "B": "+A-BB--B-A++A+B"}, 60.0, 3],
	"arrowhead": ["A", {"A": "B-A-B", "B": "A+B+A"}, 60.0, 6]}
const STILL := {"hilbert": "AB"}
## Figures of other kinds.
const OTHERS := ["julia", "gasket", "round_world", "mapped", "field", "whirl", "sunflower", "frost", "roulette", "maurer"]
## Where Julia sets that are one piece are, and how many points round one are followed how many times back.
const JULIAS := [Vector2(-0.123, 0.745), Vector2(-0.391, -0.587), Vector2(-0.75, 0.05), Vector2(-0.12, -0.77), Vector2(0.27, 0.0),
	Vector2(-1.0, 0.1), Vector2(0.32, 0.043), Vector2(-0.52, 0.51)]
const ROUND := 2048
const BACK := 9


## Every figure's name.
static func names() -> PackedStringArray:
	return PackedStringArray(CURVES.keys() + OTHERS)


## Figure [param name] as [param many] strokes of [param points] points each, one after another, drawn by [param rng] where it may
## be more than one way.
static func strokes(name: String, many: int, points: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	if CURVES.has(name):
		return along(fitted(_walked(name)), many, points)
	match name:
		"julia": return along(fitted(_julia(JULIAS[rng.randi() % JULIAS.size()])), many, points)
		"gasket": return _gasket(many, points)
		"round_world": return _round_world(many, points, rng)
		"mapped": return _mapped(many, points, rng)
		"field": return _field(many, points, rng)
		"whirl": return _whirl(many, points, rng)
		"sunflower": return _sunflower(many, points, rng)
		"frost": return _frost(many, points, rng)
		"maurer": return along(fitted(_maurer(rng)), many, points)
	return along(fitted(_roulette(rng)), many, points)


## [param line] moved and sized to fill a circle of radius 1.
static func fitted(line: PackedVector2Array) -> PackedVector2Array:
	var lo := line[0]
	var hi := line[0]
	for p in line:
		lo = lo.min(p)
		hi = hi.max(p)
	var mid := (lo + hi) * 0.5
	var far := 1e-6
	for p in line:
		far = maxf(far, p.distance_to(mid))
	var out := PackedVector2Array()
	for p in line:
		out.append((p - mid) / far)
	return out


## [param line] cut into [param many] strokes of [param points] points, evenly along it, each begun where the last ends.
static func along(line: PackedVector2Array, many: int, points: int) -> PackedVector2Array:
	var gone := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		gone.append(gone[-1] + line[i].distance_to(line[i - 1]))
	var out := PackedVector2Array()
	var k := 0
	for b in many:
		for i in points:
			var want := gone[-1] * (b + float(i) / (points - 1)) / many
			while k > 0 and gone[k] > want:
				k -= 1
			while k < line.size() - 2 and gone[k + 1] < want:
				k += 1
			out.append(line[k].lerp(line[k + 1], clampf((want - gone[k]) / maxf(gone[k + 1] - gone[k], 1e-9), 0.0, 1.0)))
	return out


static func _walked(name: String) -> PackedVector2Array:
	var said: Array = CURVES[name]
	var word: String = said[0]
	var becomes: Dictionary = said[1]
	for _i in int(said[3]):
		var next := PackedStringArray()
		for c in word:
			next.append(String(becomes.get(c, c)))
		word = "".join(next)
	var still: String = STILL.get(name, "")
	var at := Vector2.ZERO
	var way := 0.0
	var turn := deg_to_rad(float(said[2]))
	var out := PackedVector2Array([at])
	for c in word:
		if c == "+":
			way += turn
		elif c == "-":
			way -= turn
		elif not still.contains(c):
			at += Vector2.from_angle(way)
			out.append(at)
	return out


# The edge of the Julia set of `c`: a circle round it followed back through z * z + c, each point to whichever root is by the
# last's.
static func _julia(c: Vector2) -> PackedVector2Array:
	var line := PackedVector2Array()
	for j in ROUND:
		line.append(Vector2.from_angle(TAU * j / ROUND) * 2.0)
	for _i in BACK:
		var next := PackedVector2Array()
		var last := Vector2(1.0, 0.0)
		for j in ROUND:
			var w := line[(2 * j) % ROUND] - c
			var root := Vector2.from_angle(w.angle() * 0.5) * sqrt(w.length())
			last = root if root.dot(last) >= 0.0 else -root
			next.append(last)
		line = next
	line.append(line[0])
	return line


static func _circle(mid: Vector2, r: float, points: int, out: PackedVector2Array, from := 0.0) -> void:
	for i in points:
		out.append(mid + Vector2.from_angle(from + TAU * i / (points - 1)) * r)


# Circles in the gaps between circles, the largest first: each is `(x, y, how sharply it bends)`, the outer one bending the other
# way.
static func _gasket(many: int, points: int) -> PackedVector2Array:
	var bend := 1.0 + 2.0 / sqrt(3.0)
	var off := 1.0 - 1.0 / bend
	var had: Array[Vector3] = [Vector3(0.0, 0.0, -1.0)]
	for k in 3:
		var p := Vector2.from_angle(TAU * k / 3.0 + PI * 0.5) * off
		had.append(Vector3(p.x, p.y, bend))
	# (a gap: the three round it, and the circle on their other side)
	var gaps: Array[PackedInt32Array] = [PackedInt32Array([1, 2, 3, 0]), PackedInt32Array([0, 1, 2, 3]),
		PackedInt32Array([0, 2, 3, 1]), PackedInt32Array([0, 1, 3, 2])]
	while had.size() < many:
		var best := -1
		var least := INF
		var fills := Vector3.ZERO
		for g in gaps.size():
			var q := gaps[g]
			var a := had[q[0]]
			var b := had[q[1]]
			var c := had[q[2]]
			var d := had[q[3]]
			var k := 2.0 * (a.z + b.z + c.z) - d.z
			if k < least:
				least = k
				best = g
				var p := (2.0 * (Vector2(a.x, a.y) * a.z + Vector2(b.x, b.y) * b.z + Vector2(c.x, c.y) * c.z)
					- Vector2(d.x, d.y) * d.z) / k
				fills = Vector3(p.x, p.y, k)
		var q := gaps[best]
		var n := had.size()
		had.append(fills)
		gaps.remove_at(best)
		gaps.append_array([PackedInt32Array([q[0], q[1], n, q[2]]), PackedInt32Array([q[1], q[2], n, q[0]]),
			PackedInt32Array([q[0], q[2], n, q[1]])] as Array[PackedInt32Array])
	var out := PackedVector2Array()
	for k in many:
		_circle(Vector2(had[k].x, had[k].y), absf(1.0 / had[k].z), points, out, k * 2.4)
	return out


# The straight lines of a world that is a disc, halved and halved again toward its edge.
static func _round_world(many: int, points: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var n := rng.randi_range(3, 7)
	var spans: Array[Vector2] = []
	for k in n:
		spans.append(Vector2(k, k + 1) * TAU / n)
	var i := 0
	while spans.size() < many:
		var s := spans[i]
		var mid := (s.x + s.y) * 0.5
		spans.append(Vector2(s.x, mid))
		spans.append(Vector2(mid, s.y))
		i += 1
	var out := PackedVector2Array()
	for k in many:
		var a := Vector2.from_angle(spans[k].x)
		var b := Vector2.from_angle(spans[k].y)
		var half := (spans[k].y - spans[k].x) * 0.5
		var mid := Vector2.from_angle((spans[k].x + spans[k].y) * 0.5) / cos(half)
		var from := (a - mid).angle()
		var turn := angle_difference(from, (b - mid).angle())
		for j in points:
			out.append(mid + Vector2.from_angle(from + turn * j / (points - 1)) * tan(half))
	return out


static func _times(a: Vector2, b: Vector2) -> Vector2:
	return Vector2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x)


static func _over(a: Vector2, b: Vector2) -> Vector2:
	return _times(a, Vector2(b.x, -b.y)) / maxf(b.length_squared(), 1e-6)


# A square grid as a function has it.
static func _mapped(many: int, points: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var kind := rng.randi() % 5
	var out := PackedVector2Array()
	var half := many / 2
	for b in many:
		var across := b < half
		var k := (b if across else b - half) + 0.5
		var u := k / (half if across else many - half) * 2.0 - 1.0
		for i in points:
			var v := float(i) / (points - 1) * 2.0 - 1.0
			var z := Vector2(u, v) if across else Vector2(v, u)
			match kind:
				0: z = _times(z, z) * 0.5
				1: z = _times(_times(z, z), z) * 0.36
				2:
					# (the half plane into the disc)
					var w := Vector2((z.x + 1.0) * 2.2, z.y * 3.4)
					z = _over(w - Vector2(1, 0), w + Vector2(1, 0))
				3: z = Vector2(sin(z.x * PI * 0.5) * cosh(z.y * 1.3), cos(z.x * PI * 0.5) * sinh(z.y * 1.3)) * 0.5
				4: z = Vector2.from_angle(z.y * PI) * exp((z.x - 1.0) * 1.3)
			out.append(z.limit_length(1.0))
	return out


# The lines of a field of a few poles and whirls.
static func _field(many: int, points: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var poles: Array[Vector4] = []
	for k in rng.randi_range(3, 5):
		var p := Vector2.from_angle(TAU * k / 4.0 + rng.randf()) * rng.randf_range(0.25, 0.7)
		poles.append(Vector4(p.x, p.y, (1.0 if k % 2 == 0 else -1.0) * rng.randf_range(0.6, 1.2), rng.randf_range(-0.7, 0.7)))
	var out := PackedVector2Array()
	for b in many:
		var pole := poles[b % poles.size()]
		var way := signf(pole.z)
		var p := Vector2(pole.x, pole.y) + Vector2.from_angle(TAU * (b + 0.5) / many * poles.size()) * 0.05
		for _i in points:
			out.append(p.limit_length(1.0))
			for _j in 2:
				var f := Vector2.ZERO
				for q in poles:
					var off := p - Vector2(q.x, q.y)
					f += (off * q.z + off.orthogonal() * q.w) / maxf(off.length_squared(), 0.0016)
				if p.length() < 1.0:
					p += f.normalized() * way * 0.026
	return out


# Shapes of straight sides one in another, each with its corners on the last one's sides.
static func _whirl(many: int, points: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var n := rng.randi_range(3, 7)
	var turn := rng.randf_range(0.07, 0.2) * (1.0 if rng.randf() < 0.5 else -1.0)
	var least := cos(PI / n) / cos(PI / n - absf(turn))
	least = maxf(least, pow(0.05, 1.0 / many))
	var out := PackedVector2Array()
	for b in many:
		var r := pow(least, b)
		for i in points:
			var side := float(i) / (points - 1) * n
			var k := minf(floorf(side), n - 1.0)
			out.append(Vector2.from_angle(TAU * k / n + turn * b).lerp(Vector2.from_angle(TAU * (k + 1.0) / n + turn * b), side
				- k) * r)
	return out


# The two families of spirals a sunflower's seeds lie along.
static func _sunflower(many: int, points: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var one := roundi(many * 0.382)
	var wind := rng.randf_range(1.2, 2.2)
	var out := PackedVector2Array()
	for b in many:
		var first := b < one
		var at := TAU * (float(b) / one if first else float(b - one) / (many - one))
		for i in points:
			var s := float(i) / (points - 1)
			out.append(Vector2.from_angle(at + (wind if first else -wind * 0.618) * log(lerpf(0.09, 1.0, s)))
				* lerpf(0.09, 1.0, s))
	return out


# Branches forking alike all round, each stroke the way from the middle to one tip.
static func _frost(many: int, points: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var arms := rng.randi_range(4, 6)
	var forks := maxi(ceili(log(ceilf(float(many) / arms)) / log(2.0)), 1)
	var turn := rng.randf_range(0.42, 1.05)
	var least := rng.randf_range(0.58, 0.72)
	var out := PackedVector2Array()
	for b in many:
		var way := TAU * (b % arms) / arms
		var bits := b / arms
		var line := PackedVector2Array([Vector2.ZERO])
		var long := 1.0
		for k in forks + 1:
			line.append(line[-1] + Vector2.from_angle(way) * long)
			way += turn if (bits >> k) & 1 == 1 else -turn
			long *= least
		out.append_array(along(line, 1, points))
	var far := 1e-6
	for p in out:
		far = maxf(far, p.length())
	for i in out.size():
		out[i] /= far
	return out


# What a pen in a wheel draws, rolled round inside another, and the wheel's own turn laid on it.
static func _roulette(rng: RandomNumberGenerator) -> PackedVector2Array:
	var a: int = [5, 7, 8, 9, 11, 12][rng.randi() % 6]
	var b: int = [2, 3, 4, 5][rng.randi() % 4]
	var arm := rng.randf_range(0.55, 1.4)
	var small := rng.randf_range(0.0, 0.3)
	var out := PackedVector2Array()
	for i in 1801:
		var t := TAU * i / 1800.0
		out.append(Vector2.from_angle(t * b) + Vector2.from_angle(-t * (a - b)) * arm + Vector2.from_angle(t * (a + b)) * small)
	return out


# A rose walked round in long straight steps.
static func _maurer(rng: RandomNumberGenerator) -> PackedVector2Array:
	var n := rng.randi_range(2, 7)
	var step: int = [29, 31, 47, 71, 97, 119][rng.randi() % 6]
	var out := PackedVector2Array()
	for k in 361:
		var a := deg_to_rad(k * step)
		out.append(Vector2.from_angle(a) * sin(a * n))
	return out

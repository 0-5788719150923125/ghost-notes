extends RefCounted
class_name Swell

## Swell - the sea's long waves as they come in on a coast: worked once over the land they run in on, then known at any moment.
##
## Waves of one period settle, and then every place only rises and falls at that period, each by its own much and in its own time.
## So what is worked is not the water through time but that: a complex number a place, for each of [constant TRAINS] periods close
## together (their sum comes in sets, some waves high and some low). A wave slows where it is shallow, so it bends toward the
## shore and stands up; it spreads round a headland into the lee of it; it spills where it is taller than the water can hold; and
## what reaches a cliff is thrown back through what is coming in.
##
## It is marched from the open sea toward the land, a line of places after another (the mild-slope equation in its parabolic form:
## the phase each gains, how it stands up, and how it spreads along the line, the last solved whole by [method _spread]), then
## back from the cliffs. No place is asked twice: a bay of 120,000 takes a worker a few seconds.
##
## What is kept is told apart from how it comes in (`A`, of exp(i k u)) and from what is thrown back (`R`, of exp(-i k u)), with
## `k` the open sea's, so that both change slowly from place to place and a picture a few meters a pixel holds them. A height is
## the real part of (A exp(iku) + R exp(-iku)) exp(-iwt), summed: [method at], and shaders/swell.gdshaderinc.
##
##   var swell := Swell.of(land, seed)          # null where its water has no swell
##   swell.at(p, t)                             # how high the sea stands there then (cm)
##   swell.hits                                 # where it strikes rock: what spray is thrown from ([SurfSpray])
##
## Lengths in a land's centimeters, which a place of true size has as meters ([TrueLengths]): waves run as fast as they do at sea.
##
## Pure. Test: tests/geometry/swell_unit.gd.

const TRAINS := 2
## The second train's period beside the first's: about eight waves to a set.
const APART := 0.885
const GRAVITY := 9.81
## How far apart its places are, across the way it goes and along it (cm), and the most there are either way.
const CELL := 5.0
const MOST := 420
## How far out it begins from the first land it meets, and how far from the middle of the place its shores are looked for (cm).
const OUT := 420.0
const LOOKS := 1500.0
## How tall a wave can be beside how deep it is before it spills (its half height).
const SPILLS := 0.39
## How much of it a cliff throws back, and how deep the water at its foot is at the least beside the wave, to be a cliff.
const BACK := 0.55
const DEEP := 1.6
## The least a wave is at a rock to be thrown up it (cm).
const STRIKES := 0.18
const DRY := 0.25


## Where the sea strikes rock: the place, which way out from the rock is, and each train's complex height there.
class Hit:
	extends RefCounted
	var at := Vector2.ZERO
	var out := Vector2.RIGHT
	var waves := PackedVector2Array()
	var foot := 0.0             # how deep the water is there

	func strength() -> float:
		var much := 0.0
		for w in waves:
			much += w.length()
		return much


## The way it goes, across that, where its grid begins (cm), and how many places it has along and across.
var way := Vector2.RIGHT
var aside := Vector2.DOWN
var from := Vector2.ZERO
var many := Vector2i.ZERO
var cell := CELL
var rates := PackedFloat32Array()      # each train's turn a second
var ks := PackedFloat32Array()         # ...and a centimeter, in the open sea
## A place each, along first: `A` then `R`, each train's.
var coming: Array[PackedVector2Array] = []
var thrown: Array[PackedVector2Array] = []
## How much of it spills at each place, and how near struck rock it is, 0 to 1.
var spilt := PackedFloat32Array()
var struck := PackedFloat32Array()
var deep := PackedFloat32Array()       # the water at each place (cm; below 0 land)
var hits: Array[Hit] = []


## The swell that runs in on [param land] as its water says (`swell` its height, `swell_seconds`, `swell_from`); null where it
## says none or no shore is near its middle.
##
## The land is read by its true shape, as its cliffs are drawn ([Crags]), where the [param courses] it was shaped by are handed.
static func of(land: Landform, courses: Array[Courses.Line] = []) -> Swell:
	var water: Dictionary = land.spec.get("water", {})
	var high := float(water.get("swell", 0.0))
	if high <= 0.0:
		return null
	var out := Swell.new()
	var level := float(water["level"])
	out.way = Vector2.RIGHT.rotated(deg_to_rad(float(water.get("swell_from", 0.0))))
	out.aside = Vector2(-out.way.y, out.way.x)
	if not out._lay(land, level):
		return null
	var second := maxf(float(water.get("swell_seconds", 9.0)), 2.0)
	var shape := land.shaped(courses) if not courses.is_empty() else null
	out.deep.resize(out.many.x * out.many.y)
	for j in out.many.y:
		for i in out.many.x:
			var p := out.place(i, j)
			out.deep[j * out.many.x + i] = level - (shape.at(p).x if shape != null else land.height_at(p.x, p.y))
	out.spilt.resize(out.deep.size())
	out.struck.resize(out.deep.size())
	for k in TRAINS:
		out._train(TAU / (second * (1.0 if k == 0 else APART)), high * 0.5 * (0.62 if k == 0 else 0.38))
	out._strikes()
	return out


func place(i: int, j: int) -> Vector2:
	return from + way * (float(i) * cell) + aside * (float(j) * cell)


# Where its grid lies: the shores near the land's middle, and the sea before them. Whether there are any.
func _lay(land: Landform, level: float) -> bool:
	const STEP := 30.0
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var n := int(LOOKS / STEP)
	for j in range(-n, n + 1):
		var was := false
		var sea := 0
		for i in range(-n, n + 1):
			var p := way * (float(i) * STEP) + aside * (float(j) * STEP)
			var wet := land.height_at(p.x, p.y) < level - 1.0
			# (a shore of open water, never a river's bank)
			if was and not wet and sea >= 6:
				var q := Vector2(float(i), float(j)) * STEP
				lo = lo.min(q)
				hi = hi.max(q)
			sea = sea + 1 if wet else 0
			was = wet
	if lo.x > hi.x:
		return false
	lo -= Vector2(OUT, 60.0)
	hi += Vector2(90.0, 60.0)
	cell = maxf(CELL, maxf(hi.x - lo.x, hi.y - lo.y) / float(MOST))
	many = Vector2i(((hi - lo) / cell).ceil()) + Vector2i.ONE
	from = way * lo.x + aside * lo.y
	return true


## How many turns a centimeter a wave of [param rate] turns a second has over water [param deep] (cm) deep: what satisfies
## rate^2 = g k tanh(k deep).
static func turns(rate: float, deep: float) -> float:
	var far := rate * rate / GRAVITY
	var kd := maxf(far * deep, 1e-6)
	# (near enough to begin from, then two steps nearer)
	var x := kd / sqrt(tanh(minf(kd, 20.0)))
	for _n in 3:
		var th := tanh(minf(x, 20.0))
		x -= (x * th - kd) / maxf(th + x * (1.0 - th * th), 1e-6)
	return x / deep


## How fast its waves' strength goes on, for turns [param k] over [param deep] water.
static func goes(rate: float, k: float, deep: float) -> float:
	var kd := minf(k * deep, 20.0)
	return rate / k * 0.5 * (1.0 + 2.0 * kd / sinh(2.0 * kd))


# One train of `rate`, `high` in the open sea, marched in and back.
func _train(rate: float, high: float) -> void:
	var w := many.x
	var h := many.y
	var k0 := rate * rate / GRAVITY
	rates.append(rate)
	ks.append(k0)
	# (a depth's numbers are read off a list: asked for at every place they are most of the work)
	var of_k := PackedFloat32Array()
	var of_c := PackedFloat32Array()
	for d in 241:
		var depth := maxf(float(d) * 0.25, DRY)
		var k := turns(rate, depth)
		of_k.append(k)
		of_c.append(goes(rate, k, depth))
	var a := PackedVector2Array()
	a.resize(w * h)
	var back := PackedVector2Array()
	back.resize(w * h)
	var line := PackedVector2Array()
	line.resize(h)
	line.fill(Vector2(high, 0.0))
	var was := PackedFloat32Array()
	was.resize(h)
	was.fill(of_c[240])
	for i in w:
		var across := 0.0
		for j in h:
			var d := deep[j * w + i]
			if d <= DRY:
				line[j] = Vector2.ZERO
				was[j] = of_c[1]
				continue
			var at := mini(int(d * 4.0), 240)
			var k := of_k[at]
			across += k
			var turned := (k - k0) * cell
			var much := sqrt(was[j] / of_c[at])
			was[j] = of_c[at]
			var z := line[j].rotated(turned) * minf(much, 1.6)
			var tall := z.length()
			var most := d * SPILLS * (0.62 if rates.size() == 1 else 0.38)
			if tall > most:
				spilt[j * w + i] = minf(spilt[j * w + i] + (tall - most) / maxf(high, 0.01) * 1.6 + 0.15, 1.0)
				z *= most / tall
			line[j] = z
		_spread(line, cell / (2.0 * maxf(across / h, k0)) / (cell * cell))
		for j in h:
			if deep[j * w + i] <= DRY:
				line[j] = Vector2.ZERO
			a[j * w + i] = line[j]
	# what a cliff throws back: what came to it, turned about at its foot
	line.fill(Vector2.ZERO)
	for i in range(w - 2, -1, -1):
		var u := float(i) * cell
		for j in h:
			var n := j * w + i
			var d := deep[n]
			if d <= DRY:
				line[j] = Vector2.ZERO
				continue
			line[j] = line[j].rotated((of_k[mini(int(d * 4.0), 240)] - k0) * cell)
			if deep[n + 1] <= DRY and d > a[n].length() * DEEP + 1.0:
				line[j] += a[n].rotated(2.0 * k0 * u) * BACK
		_spread(line, cell / (2.0 * k0) / (cell * cell))
		for j in h:
			if deep[j * w + i] <= DRY:
				line[j] = Vector2.ZERO
			back[j * w + i] = line[j]
	coming.append(a)
	thrown.append(back)


# A line of them spread along itself by `much` (i much d2/dv2, over one step): half of it as it was and half as it comes to be,
# solved for the whole line at once, so that no step is too long for it. Its ends go on as they are.
func _spread(line: PackedVector2Array, much: float) -> void:
	var h := line.size()
	var b := much * 0.5
	# (1 + 2ib) x[j] - ib (x[j-1] + x[j+1]) = (1 - 2ib) z[j] + ib (z[j-1] + z[j+1])
	var c := PackedVector2Array()
	var d := PackedVector2Array()
	c.resize(h)
	d.resize(h)
	for j in h:
		var side := (line[j - 1] if j > 0 else line[j]) + (line[j + 1] if j < h - 1 else line[j])
		var z := line[j]
		var right := Vector2(z.x + 2.0 * b * z.y - b * side.y, z.y - 2.0 * b * z.x + b * side.x)
		var diag := Vector2(1.0, 2.0 * b if j > 0 and j < h - 1 else b)
		if j > 0:
			# diag -= (-ib) c, right -= (-ib) d
			var cp := c[j - 1]
			var dp := d[j - 1]
			diag += Vector2(-b * cp.y, b * cp.x)
			right += Vector2(-b * dp.y, b * dp.x)
		var by := diag.length_squared()
		c[j] = Vector2(-b * diag.y, -b * diag.x) / by
		d[j] = Vector2(right.x * diag.x + right.y * diag.y, right.y * diag.x - right.x * diag.y) / by
	line[h - 1] = d[h - 1]
	for j in range(h - 2, -1, -1):
		var x := line[j + 1]
		line[j] = Vector2(d[j].x - c[j].x * x.x + c[j].y * x.y, d[j].y - c[j].x * x.y - c[j].y * x.x)


# Where it strikes rock: water with land beside it, and how near that each place is.
func _strikes() -> void:
	var w := many.x
	var h := many.y
	for j in range(1, h - 1):
		for i in range(1, w - 1):
			var n := j * w + i
			if deep[n] <= DRY:
				continue
			var out := Vector2.ZERO
			for dj in range(-1, 2):
				for di in range(-1, 2):
					if deep[n + dj * w + di] <= DRY:
						out -= way * di + aside * dj
			if out == Vector2.ZERO:
				continue
			var hit := Hit.new()
			hit.at = place(i, j)
			hit.out = out.normalized()
			hit.foot = deep[n]
			for k in TRAINS:
				var turn := ks[k] * float(i) * cell
				hit.waves.append(coming[k][n].rotated(turn) + thrown[k][n].rotated(-turn))
			var much := hit.strength()
			if much < STRIKES:
				continue
			hits.append(hit)
			const FAR := 4
			for dj in range(maxi(-FAR, -j), mini(FAR, h - 1 - j) + 1):
				for di in range(maxi(-FAR, -i), mini(FAR, w - 1 - i) + 1):
					var near := 1.0 - sqrt(float(di * di + dj * dj)) / float(FAR + 1)
					if near > 0.0:
						struck[n + dj * w + di] = maxf(struck[n + dj * w + di], near * minf(much / 1.2, 1.0))


## How high the sea stands over its level at [param p] at show time [param t] (cm); 0 out of its grid.
func at(p: Vector2, t: float) -> float:
	var q := p - from
	var i := roundi(q.dot(way) / cell)
	var j := roundi(q.dot(aside) / cell)
	if i < 0 or j < 0 or i >= many.x or j >= many.y:
		return 0.0
	var out := 0.0
	for k in rates.size():
		var turn := ks[k] * float(i) * cell
		out += (coming[k][j * many.x + i].rotated(turn) + thrown[k][j * many.x + i].rotated(-turn)).rotated(-rates[k] * t).x
	return out


## What a shader reads of it, along across and aside down: a picture a train (`A`, then `R`; cm), and one of how much spills, how
## near struck rock it is and how deep the water is (cm).
func pictures() -> Array[Image]:
	var out: Array[Image] = []
	var size := many.x * many.y
	for k in rates.size():
		var data := PackedFloat32Array()
		data.resize(size * 4)
		for n in size:
			data[n * 4] = coming[k][n].x
			data[n * 4 + 1] = coming[k][n].y
			data[n * 4 + 2] = thrown[k][n].x
			data[n * 4 + 3] = thrown[k][n].y
		var img := Image.create_from_data(many.x, many.y, false, Image.FORMAT_RGBAF, data.to_byte_array())
		img.convert(Image.FORMAT_RGBAH)
		out.append(img)
	var marks := PackedFloat32Array()
	marks.resize(size * 3)
	for n in size:
		marks[n * 3] = spilt[n]
		marks[n * 3 + 1] = struck[n]
		marks[n * 3 + 2] = deep[n]
	var told := Image.create_from_data(many.x, many.y, false, Image.FORMAT_RGBF, marks.to_byte_array())
	told.convert(Image.FORMAT_RGBAH)
	out.append(told)
	return out

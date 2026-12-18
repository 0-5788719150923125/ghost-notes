extends RefCounted
class_name Landform

## Landform - the ground a distribution stands on: a height at every point (cm) from a few numbers - rolling hills, ridged
## mountains, mesas, terraces, a valley the city lies along or a basin it lies in - level where the city stands and rising (or
## falling) away from it out to its reach. Its shapes are [Field]s; worked once into a grid ([method of]), then stood on ([method
## height_at], [method under] the lowest under a footprint, [method slope_at]), drawn ([method mesh]) and handed to fog as an
## image of its heights ([method image]).
##
## A land as written is made sure of by [method sanitize] ([constant FIELDS]; a shape it does not know is the plain); `flat` unset
## is the city's core, a share of its reach its maker hands in: its outskirts climb the land. Its heights never fall below the
## level the city stands at but where `rise` is below 0 (the land falling away from a city on a rise), so what lies low between
## hills is round the city.
##
## A WIDE LAND (a world of [Tiles]: [method of] told how far its tiles go) is worked on a grid that widens outward ([member
## wind]): a few centimeters between its points where the camera goes, a meter far off, so it runs to a horizon a hundred meters
## away for the cost of a small one. `beyond` is a second land risen past the first - mountains behind a plain - and `paint` what
## its ground is colored with ([constant PAINT], shaders/land.gdshader): all of it read by where a place is in the world, so none
## of it ends or repeats at a tile's edge.
##
## MOUNDS (`mounds`, [constant MOUND]) are ground raised or sunk where its maker says, over all of it: a castle's hill, a dell.
##
## A pure function of its numbers and the seed, with no tree: safe on a worker.
##
## Test: tests/geometry/landform_unit.gd.

## The shapes a land takes.
const SHAPES := {
	"plain": {"label": "Plain", "blurb": "Nearly level, gentle swells far apart."},
	"hills": {"label": "Rolling hills", "blurb": "Rounded hills running into one another, soft valleys between."},
	"ridges": {"label": "Ridges", "blurb": "Mountains with sharp ridges and deep folds between them."},
	"mesas": {"label": "Mesas", "blurb": "Flat-topped hills with steep sides, standing apart on a low floor."},
	"terraces": {"label": "Terraces", "blurb": "Hills in steps, each a level shelf with a short rise to the next."},
	"valley": {"label": "A valley", "blurb": "Two ranges with a long valley between them, the city on its floor."},
	"basin": {"label": "A basin", "blurb": "The land rising all round the city, a bowl among hills."},
}
## What a land is told: `[least, most, default, what]` each, but its shape and color.
const FIELDS := {
	"height": [0.0, 800.0, 60.0, "how high its hills rise at the most (cm)"],
	"size": [20.0, 3000.0, 300.0, "how far across a hill is (cm)"],
	"rough": [0.0, 1.0, 0.4, "how broken it is: 0 smooth swells, 1 crags and gullies"],
	"flat": [0.0, 3000.0, 0.0,
		"how far from the middle it is kept level (cm; 0 the city's core, its outskirts climbing the land)"],
	"rise": [-1.0, 1.0, 0.5, "how much it rises away from the city: 1 low near it and full height far off, 0 as high everywhere, below 0 falling away from a city on a rise"],
	"turn": [-180.0, 180.0, 0.0, "which way a valley runs (degrees round from left to right)"],
	"steps": [2.0, 12.0, 5.0, "how many shelves terraces have"],
	"reach": [200.0, 12000.0, 2000.0,
		"how far the land goes from the middle (cm); a world of tiles carries it past them to the horizon"],
}
## What the land risen past the first (`beyond`) is told beside its shape.
const BEYOND := {
	"height": [0.0, 4000.0, 900.0, "how high it rises at the most (cm)"],
	"size": [50.0, 8000.0, 1600.0, "how far across one of its hills or mountains is (cm)"],
	"rough": [0.0, 1.0, 0.6, "how broken it is"],
	"from": [0.0, 12000.0, 1500.0, "how far from the middle it begins to rise (cm)"],
	"full": [0.0, 12000.0, 4500.0, "how far from the middle it stands at its full height (cm)"],
	"steps": [2.0, 12.0, 5.0, "how many shelves terraces have"],
}
## The most mounds a land has, and what each is told beside `at` ([x, z], cm: its middle).
const MOUNDS_MOST := 12
const MOUND := {
	"size": [4.0, 4000.0, 60.0, "how far across it is at its foot (cm)"],
	"height": [-400.0, 800.0, 15.0, "how high it rises (cm); below 0 a hollow"],
	"top": [0.0, 0.9, 0.35, "how much of it is level at the top: 0 a round hill, 0.6 a table to build on"],
}
## What the ground is painted with (`paint`): the colors, then the numbers.
const PAINT_COLORS := {
	"ground": "the ground's own color: grass, sand, snow", "ground2": "another it is mottled with in broad patches",
	"rock": "bare rock, where it is steep", "high": "its color high up: snow, heather, scree",
	"path": "the lanes' color: earth, cobbles, sand", "field": "fields, the first of three kinds", "field2": "the second",
	"field3": "the third",
}
const PAINT := {
	"steep": [0.0, 3.0, 0.75, "how steep the ground is where rock shows (its rise over its run)"],
	"high_from": [0.0, 4000.0, 4000.0, "how high the ground is where `high` begins (cm)"],
	"path_width": [0.0, 60.0, 0.0, "how wide the lanes are worn (cm; 0: as wide as the lanes the layouts cut)"],
	"worn": [0.0, 1.0, 0.4, "how ragged and grassed over the lanes' edges are"],
	"field_size": [0.0, 400.0, 0.0,
		"how far across a field is (cm; 0 no fields): as `fields` is laid, for its hedges to stand on the lines between"],
	"field_from": [0.0, 12000.0, 120.0, "how far from the middle the fields begin (cm)"],
	"field_to": [0.0, 12000.0, 1500.0, "how far from the middle the last of them are (cm)"],
	"field_share": [0.0, 1.0, 0.7, "how much of the ground between is fields: the rest is left as the ground"],
	"furrows": [0.0, 1.0, 0.5, "how plainly the fields show their rows"],
}
## Its grid's points along a side; how much of the city's reach is level where `flat` is unset (its core: the outskirts climb the
## land); and how far past its level ground it eases into hills (a share of `flat`, at least a share of a hill's size).
const GRID := 193
const CORE := 0.55
const EASE := 0.6
const EASE_SIZE := 0.4
## A wide land's grid: its points along a side, and how much more closely they stand at the middle than at its edge (an
## exponent: e to it times as close).
const WIDE_GRID := 257
const WIND := 3.4
## How far past its tiles a world's land goes, a share of their reach, and the least it goes (cm): what is seen of it there is its
## shape through the haze.
const PAST_TILES := 3.0
const HORIZON := 5000.0
## How far from the middle of a wide land fog is handed its heights, at the least (cm).
const NEAR_LEAST := 1500.0

## The land, made sure of ([method sanitize]).
var spec := {}
## Its grid's points along a side, and how much it widens outward (0 evenly spaced, [constant WIND]).
var grid := GRID
var wind := 0.0
## How far from the middle its heights are handed to fog ([method image]; 0: all of it), and its lowest and highest there.
var near := 0.0
var near_low := 0.0
var near_high := 0.0
## Its heights (cm), [member grid] to a side, x fastest, over [member rect].
var heights := PackedFloat32Array()
## Where its grid lies (cm, x then z, the middle 0).
var rect := Rect2()
## Its lowest and highest heights (cm).
var low := 0.0
var high := 0.0
var _cell := 1.0
var _lines := PackedFloat32Array()   # where each of its grid's lines lies (cm)


## A land as written ([param raw]), every number in its range and its shape one it knows; its color a color (else [param color]).
static func sanitize(raw: Variant, color := "#0b0d12") -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	var out := {"shape": String(d["shape"]) if SHAPES.has(String(d.get("shape", ""))) else "plain",
		"color": String(d["color"]) if d.get("color") is String and Color.html_is_valid(String(d["color"])) else color}
	for k: String in FIELDS:
		var f: Array = FIELDS[k]
		var v: Variant = d.get(k)
		out[k] = clampf(float(v), float(f[0]), float(f[1])) if v is float or v is int else float(f[2])
	if d.get("beyond") is Dictionary:
		var b: Dictionary = d["beyond"]
		var safe := _numbers(b, BEYOND)
		safe["shape"] = String(b["shape"]) if SHAPES.has(String(b.get("shape", ""))) else "ridges"
		safe["full"] = maxf(float(safe["full"]), float(safe["from"]) + 1.0)
		out["beyond"] = safe
	if d.get("paint") is Dictionary:
		var p: Dictionary = d["paint"]
		var safe := _numbers(p, PAINT)
		for k: String in PAINT_COLORS:
			if p.get(k) is String and Color.html_is_valid(String(p[k])):
				safe[k] = String(p[k])
		out["paint"] = safe
	if d.get("mounds") is Array:
		var list: Array = []
		for m: Variant in (d["mounds"] as Array).slice(0, MOUNDS_MOST):
			if m is Dictionary and _a_place((m as Dictionary).get("at")):
				var safe := _numbers(m, MOUND)
				safe["at"] = Vector2(float(m["at"][0]), float(m["at"][1]))
				list.append(safe)
		out["mounds"] = list
	return out


static func _a_place(v: Variant) -> bool:
	return v is Array and (v as Array).size() == 2 and Schema.is_number(v[0]) and Schema.is_number(v[1])


## The numbers [param fields] names of [param raw], each in its range, its default where it says none.
static func _numbers(raw: Dictionary, fields: Dictionary) -> Dictionary:
	var out := {}
	for k: String in fields:
		var f: Array = fields[k]
		var v: Variant = raw.get(k)
		out[k] = clampf(float(v), float(f[0]), float(f[1])) if v is float or v is int else float(f[2])
	return out


## What is wrong with [param raw] as a land, a line each: a shape it does not know, a number that is not one.
static func problems(raw: Variant, at := "land") -> PackedStringArray:
	var out := PackedStringArray()
	if not (raw is Dictionary):
		out.append("%s: a land is a record ({shape, height, size, ...})" % at)
		return out
	var d: Dictionary = raw
	if d.has("shape") and not SHAPES.has(String(d["shape"])):
		out.append("%s.shape: \"%s\" is no shape (%s)" % [at, String(d["shape"]), ", ".join(PackedStringArray(SHAPES.keys()))])
	for k: Variant in d:
		if FIELDS.has(k) and not (d[k] is float or d[k] is int):
			out.append("%s.%s: a number" % [at, k])
		elif k == "beyond" or k == "paint":
			if not (d[k] is Dictionary):
				out.append("%s.%s: a record" % [at, k])
				continue
			var fields: Dictionary = BEYOND if k == "beyond" else PAINT
			for f: Variant in d[k]:
				var v: Variant = (d[k] as Dictionary)[f]
				if fields.has(f):
					if not (v is float or v is int):
						out.append("%s.%s.%s: a number" % [at, k, f])
				elif k == "paint" and PAINT_COLORS.has(f):
					if not (v is String and Color.html_is_valid(String(v))):
						out.append("%s.%s.%s: a color, \"#rrggbb\"" % [at, k, f])
				elif k == "beyond" and f == "shape":
					if not SHAPES.has(String(v)):
						out.append("%s.beyond.shape: \"%s\" is no shape (%s)"
							% [at, v, ", ".join(PackedStringArray(SHAPES.keys()))])
				else:
					out.append("%s.%s: \"%s\" is not what it is told (%s)" % [at, k, f, ", ".join(PackedStringArray(
						(["shape"] if k == "beyond" else PAINT_COLORS.keys()) + fields.keys()))])
		elif k == "mounds":
			if not (d[k] is Array) or (d[k] as Array).size() > MOUNDS_MOST:
				out.append("%s.mounds: a list, at most %d" % [at, MOUNDS_MOST])
				continue
			for m: Variant in d[k]:
				if not (m is Dictionary) or not _a_place((m as Dictionary).get("at")):
					out.append("%s.mounds: each is {at: [x, z], size, height, top}" % at)
					continue
				for f: Variant in m:
					if f != "at" and not (MOUND.has(f) and Schema.is_number(m[f])):
						out.append("%s.mounds: \"%s\" is not a number a mound is told (at, %s)" % [at, f,
							", ".join(PackedStringArray(MOUND.keys()))])
		elif not FIELDS.has(k) and k != "shape" and k != "color":
			out.append("%s: \"%s\" is not what a land is told (shape, color, beyond, paint, mounds, %s)"
				% [at, k, ", ".join(PackedStringArray(FIELDS.keys()))])
	return out


## What a land is told, a line a name, for whoever writes one: its own numbers, then those of `beyond` and `paint`.
static func told() -> Dictionary:
	var row := func(fields: Dictionary, k: String) -> Dictionary:
		var f: Array = fields[k]
		return {"name": k, "least": f[0], "most": f[1], "default": f[2], "what": f[3]}
	return {"shapes": SHAPES.keys().map(func(k: String) -> Dictionary: return {"name": k, "what": (SHAPES[k] as Dictionary)["blurb"]}),
		"own": FIELDS.keys().map(func(k: String) -> Dictionary: return row.call(FIELDS, k)),
		"mounds": MOUND.keys().map(func(k: String) -> Dictionary: return row.call(MOUND, k)), "mounds_most": MOUNDS_MOST,
		"beyond": BEYOND.keys().map(func(k: String) -> Dictionary: return row.call(BEYOND, k)),
		"colors": PAINT_COLORS.keys().map(func(k: String) -> Dictionary: return {"name": k, "what": PAINT_COLORS[k]}),
		"paint": PAINT.keys().map(func(k: String) -> Dictionary: return row.call(PAINT, k))}


## The land [param raw] worked with [param seed] round a city reaching [param city] (cm) from its middle: level over its core
## where its own `flat` is unset. Under a world whose tiles reach [param tiles] cm (0: none) it is a wide land, out past them to
## the horizon.
static func of(raw: Variant, seed: int, city := 300.0, tiles := 0.0) -> Landform:
	var l := Landform.new()
	l.spec = sanitize(raw)
	if tiles > 0.0:
		l.spec["reach"] = minf(maxf(maxf(float(l.spec["reach"]), tiles * PAST_TILES), HORIZON),
			float((FIELDS["reach"] as Array)[1]))
		l.near = minf(maxf(tiles, NEAR_LEAST), float(l.spec["reach"]))
		l.grid = WIDE_GRID
		l.wind = WIND
	l._work(seed, city)
	return l


func _work(seed: int, city: float) -> void:
	var reach := float(spec["reach"])
	var flat := float(spec["flat"]) if float(spec["flat"]) > 0.0 else city * CORE
	flat = minf(flat, reach * 0.8)
	var size := float(spec["size"])
	var ease := maxf(flat * EASE, size * EASE_SIZE)
	var rise := float(spec["rise"])
	var height := float(spec["height"])
	var shape := _shape(String(spec["shape"]), seed, float(spec["rough"]), int(spec["steps"]))
	var a := deg_to_rad(float(spec["turn"]))
	var along := Vector2(cos(a), sin(a))
	var mounds: Array = spec.get("mounds", [])
	var beyond: Dictionary = spec.get("beyond", {})
	var past: Field = null
	if not beyond.is_empty():
		past = _shape(String(beyond["shape"]), seed + 101, float(beyond["rough"]), int(beyond["steps"]))
	rect = Rect2(-reach, -reach, reach * 2.0, reach * 2.0)
	_cell = reach * 2.0 / float(grid - 1)
	_lines.resize(grid)
	for i in grid:
		_lines[i] = _line(i)
	heights.resize(grid * grid)
	low = INF
	high = -INF
	near_low = INF
	near_high = -INF
	for j in grid:
		for i in grid:
			var p := Vector2(_lines[i], _lines[j])
			var r := p.length()
			var raw := shape.at(p / size)
			match String(spec["shape"]):
				"valley":
					# low along a line through the middle, rising to either side
					var off := absf(p.dot(Vector2(-along.y, along.x)))
					raw *= 1.0 - exp(-pow(off / maxf(flat + size * 0.5, 1.0), 2.0))
				"basin":
					raw = raw * 0.45 + 0.55 * smoothstep(flat, reach, r)
			var out := smoothstep(flat, flat + ease, r)
			var far := smoothstep(flat, reach, r)
			var h := raw * height
			if rise >= 0.0:
				h *= lerpf(1.0 - rise, 1.0, far)
			else:
				h = h * (1.0 + rise * 0.5) + rise * height * far
			h *= out
			if past != null:
				var up := smoothstep(float(beyond["from"]), float(beyond["full"]), r)
				if up > 0.0:
					h += past.at(p / float(beyond["size"])) * float(beyond["height"]) * up
			for m: Dictionary in mounds:
				var off := p.distance_to(m["at"]) / (float(m["size"]) * 0.5)
				if off < 1.0:
					h += float(m["height"]) * (1.0 - smoothstep(float(m["top"]), 1.0, off))
			heights[j * grid + i] = h
			low = minf(low, h)
			high = maxf(high, h)
			if near <= 0.0 or maxf(absf(p.x), absf(p.y)) <= near:
				near_low = minf(near_low, h)
				near_high = maxf(near_high, h)


## The [Field] shape [param name] takes at a hill's size 1, its noise seeded by [param seed], as broken as [param rough].
static func _shape(name: String, seed: int, rough: float, steps: int) -> Field:
	var octaves := 2 + roundi(rough * 4.0)
	match name:
		"ridges":
			var peaks := Field.make("ridged", seed, 1.0, octaves).curve("smoothstep")
			var where := Field.make("fbm", seed + 1, 0.4).curve("sigmoid", 4.0)
			return Field.combine(peaks, "mask", where, 0.6)
		"mesas":
			return Field.make("fbm", seed, 0.8, octaves).curve("sigmoid", 14.0)
		"terraces":
			return _Stepped.new(Field.make("fbm", seed, 0.8, octaves).warp(Field.make("fbm", seed + 2, 0.5), 0.5), steps)
		"plain":
			return Field.make("fbm", seed, 0.6, octaves).scale(0.35)
		_:
			return Field.make("fbm", seed, 1.0, octaves).warp(Field.make("fbm", seed + 3, 0.5), 0.4 + 0.4 * rough)


## A field in steps: each a level shelf, rising to the next over a short way.
class _Stepped:
	extends Field
	var _of: Field
	var _n := 5

	func _init(of: Field, n: int) -> void:
		_of = of
		_n = maxi(n, 2)

	func at(p: Vector2) -> float:
		var v := _of.at(p) * float(_n)
		var shelf := floorf(v)
		return clampf((shelf + smoothstep(0.75, 1.0, v - shelf)) / float(_n), 0.0, 1.0)


## Where its grid's line [param i] lies (cm from the middle): evenly, or closer toward the middle ([member wind]).
func _line(i: int) -> float:
	var reach := rect.size.x * 0.5
	if wind <= 0.0:
		return -reach + float(i) * _cell
	var half := float(grid - 1) * 0.5
	var u := (float(i) - half) / half
	return signf(u) * reach * (exp(wind * absf(u)) - 1.0) / (exp(wind) - 1.0)


## Between which of its grid's lines [param at] (cm from the middle) lies: the line before it and the share of the way to the
## next.
func _between(at: float) -> float:
	var reach := rect.size.x * 0.5
	if wind <= 0.0:
		return clampf((at + reach) / _cell, 0.0, float(grid - 1))
	var half := float(grid - 1) * 0.5
	var u := signf(at) * log(1.0 + minf(absf(at) / reach, 1.0) * (exp(wind) - 1.0)) / wind
	var i := clampi(floori(half + u * half + 1e-4), 0, grid - 2)
	return float(i) + clampf((at - _lines[i]) / (_lines[i + 1] - _lines[i]), 0.0, 1.0)


## How far apart its grid's lines are round [param at] (cm).
func _step_at(at: float) -> float:
	if wind <= 0.0:
		return _cell
	var i := mini(int(_between(at)), grid - 2)
	return _lines[i + 1] - _lines[i]


## The land's height at [param x], [param z] (cm, the middle 0): its edge's past its reach.
func height_at(x: float, z: float) -> float:
	if heights.is_empty():
		return 0.0
	var fx := _between(x)
	var fz := _between(z)
	var i := mini(int(fx), grid - 2)
	var j := mini(int(fz), grid - 2)
	var u := fx - float(i)
	var v := fz - float(j)
	var a := lerpf(heights[j * grid + i], heights[j * grid + i + 1], u)
	var b := lerpf(heights[(j + 1) * grid + i], heights[(j + 1) * grid + i + 1], u)
	return lerpf(a, b, v)


## The lowest the land is under a footprint [param w] by [param d] (cm) at [param at], turned [param yaw] degrees: where a thing
## stands that never floats off a slope (its uphill side sinks in).
func under(at: Vector2, w: float, d: float, yaw: float) -> float:
	var b := Vector2(w * 0.5, 0.0).rotated(deg_to_rad(-yaw))
	var c := Vector2(0.0, d * 0.5).rotated(deg_to_rad(-yaw))
	var out := height_at(at.x, at.y)
	for s: Vector2 in [b + c, b - c, -b + c, -b - c]:
		out = minf(out, height_at(at.x + s.x, at.y + s.y))
	return out


## How steep the land is at [param x], [param z]: its rise over its run (0 level, 1 at 45 degrees).
func slope_at(x: float, z: float) -> float:
	var e := maxf(_step_at(x), _step_at(z))
	var gx := (height_at(x + e, z) - height_at(x - e, z)) / (2.0 * e)
	var gz := (height_at(x, z + e) - height_at(x, z - e)) / (2.0 * e)
	return Vector2(gx, gz).length()


## The land's heights as an image (meters, one float a pixel, [constant GRID] to a side, evenly spaced), for fog to lie on: what
## [method rect_m] covers.
func image() -> Image:
	var data := PackedFloat32Array()
	if wind <= 0.0:
		data.resize(heights.size())
		for i in heights.size():
			data[i] = heights[i] * 0.01
	else:
		data.resize(GRID * GRID)
		for j in GRID:
			for i in GRID:
				data[j * GRID + i] = height_at(near * (2.0 * float(i) / float(GRID - 1) - 1.0),
					near * (2.0 * float(j) / float(GRID - 1) - 1.0)) * 0.01
	return Image.create_from_data(GRID, GRID, false, Image.FORMAT_RF, data.to_byte_array())


## Where [method image] lies (meters, x then z).
func rect_m() -> Rect2:
	if near > 0.0:
		return Rect2(-near * 0.01, -near * 0.01, near * 0.02, near * 0.02)
	return Rect2(rect.position * 0.01, rect.size * 0.01)


## The land as a mesh (meters), its points [param every] grid points apart, its color darker in its hollows and paler on its
## heights: one surface, lit as the scene is.
func mesh(every := 1) -> ArrayMesh:
	var n := (grid - 1) / maxi(every, 1) + 1
	var step := maxi(every, 1)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	verts.resize(n * n)
	normals.resize(n * n)
	colors.resize(n * n)
	var base := Color.html(String(spec["color"]))
	var span := maxf(high - low, 1.0)
	for j in n:
		for i in n:
			var gi := mini(i * step, grid - 1)
			var gj := mini(j * step, grid - 1)
			var x := _lines[gi]
			var z := _lines[gj]
			var h := heights[gj * grid + gi]
			var k := j * n + i
			verts[k] = Vector3(x, h, z) * 0.01
			var e := maxf(_step_at(x), _step_at(z)) * float(step)
			var nx := height_at(x - e, z) - height_at(x + e, z)
			var nz := height_at(x, z - e) - height_at(x, z + e)
			normals[k] = Vector3(nx, 2.0 * e, nz).normalized()
			var up := (h - low) / span
			colors[k] = base.darkened(0.25 * (1.0 - up)).lightened(0.12 * up)
	idx.resize((n - 1) * (n - 1) * 6)
	var at := 0
	for j in n - 1:
		for i in n - 1:
			var k := j * n + i
			for c: int in [k, k + 1, k + n, k + 1, k + n + 1, k + n]:
				idx[at] = c
				at += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out

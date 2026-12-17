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
	"reach": [200.0, 6000.0, 2000.0, "how far the land goes from the middle (cm)"],
}
## Its grid's points along a side; how much of the city's reach is level where `flat` is unset (its core: the outskirts climb the
## land); and how far past its level ground it eases into hills (a share of `flat`, at least a share of a hill's size).
const GRID := 193
const CORE := 0.55
const EASE := 0.6
const EASE_SIZE := 0.4

## The land, made sure of ([method sanitize]).
var spec := {}
## Its heights (cm), [constant GRID] to a side, x fastest, over [member rect].
var heights := PackedFloat32Array()
## Where its grid lies (cm, x then z, the middle 0).
var rect := Rect2()
## Its lowest and highest heights (cm).
var low := 0.0
var high := 0.0
var _cell := 1.0


## A land as written ([param raw]), every number in its range and its shape one it knows; its color a color (else [param color]).
static func sanitize(raw: Variant, color := "#0b0d12") -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	var out := {"shape": String(d["shape"]) if SHAPES.has(String(d.get("shape", ""))) else "plain",
		"color": String(d["color"]) if d.get("color") is String and Color.html_is_valid(String(d["color"])) else color}
	for k: String in FIELDS:
		var f: Array = FIELDS[k]
		var v: Variant = d.get(k)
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
		elif not FIELDS.has(k) and k != "shape" and k != "color":
			out.append("%s: \"%s\" is not what a land is told (shape, color, %s)"
				% [at, k, ", ".join(PackedStringArray(FIELDS.keys()))])
	return out


## The land [param raw] worked with [param seed] round a city reaching [param city] (cm) from its middle: level over its core
## where its own `flat` is unset.
static func of(raw: Variant, seed: int, city := 300.0) -> Landform:
	var l := Landform.new()
	l.spec = sanitize(raw)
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
	rect = Rect2(-reach, -reach, reach * 2.0, reach * 2.0)
	_cell = reach * 2.0 / float(GRID - 1)
	heights.resize(GRID * GRID)
	low = INF
	high = -INF
	for j in GRID:
		for i in GRID:
			var p := Vector2(-reach + float(i) * _cell, -reach + float(j) * _cell)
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
			heights[j * GRID + i] = h
			low = minf(low, h)
			high = maxf(high, h)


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


## The land's height at [param x], [param z] (cm, the middle 0): its edge's past its reach.
func height_at(x: float, z: float) -> float:
	if heights.is_empty():
		return 0.0
	var fx := clampf((x - rect.position.x) / _cell, 0.0, float(GRID - 1))
	var fz := clampf((z - rect.position.y) / _cell, 0.0, float(GRID - 1))
	var i := mini(int(fx), GRID - 2)
	var j := mini(int(fz), GRID - 2)
	var u := fx - float(i)
	var v := fz - float(j)
	var a := lerpf(heights[j * GRID + i], heights[j * GRID + i + 1], u)
	var b := lerpf(heights[(j + 1) * GRID + i], heights[(j + 1) * GRID + i + 1], u)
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
	var e := _cell
	var gx := (height_at(x + e, z) - height_at(x - e, z)) / (2.0 * e)
	var gz := (height_at(x, z + e) - height_at(x, z - e)) / (2.0 * e)
	return Vector2(gx, gz).length()


## The land's heights as an image (meters, one float a pixel, [constant GRID] to a side), for fog to lie on: what [method rect]
## covers, in meters.
func image() -> Image:
	var data := PackedFloat32Array()
	data.resize(heights.size())
	for i in heights.size():
		data[i] = heights[i] * 0.01
	return Image.create_from_data(GRID, GRID, false, Image.FORMAT_RF, data.to_byte_array())


## Where [method image] lies (meters, x then z).
func rect_m() -> Rect2:
	return Rect2(rect.position * 0.01, rect.size * 0.01)


## The land as a mesh (meters), its points [param every] grid points apart, its color darker in its hollows and paler on its
## heights: one surface, lit as the scene is.
func mesh(every := 1) -> ArrayMesh:
	var n := (GRID - 1) / maxi(every, 1) + 1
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
			var gi := mini(i * step, GRID - 1)
			var gj := mini(j * step, GRID - 1)
			var x := rect.position.x + float(gi) * _cell
			var z := rect.position.y + float(gj) * _cell
			var h := heights[gj * GRID + gi]
			var k := j * n + i
			verts[k] = Vector3(x, h, z) * 0.01
			var e := _cell * float(step)
			var nx := height_at(x - e, z) - height_at(x + e, z)
			var nz := height_at(x, z - e) - height_at(x, z + e)
			normals[k] = Vector3(nx, 2.0 * e, nz).normalized()
			var up := (h - low) / span
			colors[k] = base.darkened(0.25 * (1.0 - up)).lightened(0.12 * up)
	for j in n - 1:
		for i in n - 1:
			var k := j * n + i
			idx.append_array(PackedInt32Array([k, k + 1, k + n, k + 1, k + n + 1, k + n]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out

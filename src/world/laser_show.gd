extends MeshInstance3D
class_name LaserShow

## LaserShow - light drawn on the ground by the people of what stands round it (`world.lasers`, [constant SCHEMA]): beams out of
## windows, each tracing a stroke of a figure ([LaserFigures]) on the street under it or far along it.
##
## A BEAM IS NOBODY'S BUT ITS OWN: it leaves any building there is, from where one of its floors meets the next, under the ceiling
## as a camera hangs ([method windows]), and draws wherever its figure happens to be, just below or at the street's other end, so
## they cross over one another all the way down.
##
## A FIGURE IS A LAYER, and each layer keeps its own time ([class Score]): where it lies and how large, how it turns, and when it
## steps toward its next figure. A STEP TAKES ONLY SOME OF ITS STROKES, in a wave that runs through them - along it, out from its
## middle, round it, or in no order - so a layer is mostly part one figure and part another, on its way to neither. Meanwhile the
## whole of it is mapped onto itself over and over (a disc turned inside its own edge, a swirl, a ripple), later for each stroke
## than for the last, so that too runs through it as a wave.
##
## A beam draws its stroke over and over, so quickly that the stroke is a line of light on the ground and the beam a thin sheet of
## it in the water, brightest at its two edges.
##
## THE FRAME COSTS THE APP'S THREAD NOTHING BUT THE CLOCK AND ONE NUMBER A LAYER: the mesh is laid once, the figures and every
## step of every stroke are pictures the shader reads (shaders/laser_show.gdshader). A pure function of the show's clock.
##
## Test: tests/world/laser_show_unit.gd.

const SHADER := preload("res://shaders/laser_show.gdshader")
const POINT := {"type": "list", "of": {"type": "number"}}
const SCHEMA := {"type": "list", "of": {"type": "record", "fields": {
	"key": {"type": "key", "required": true, "blurb": "Its name."},
	"from": {"type": "list", "of": {"type": "key"}, "required": true,
		"blurb": "The rows whose copies send out the beams: the buildings down both sides of a street."},
	"along": {"type": "list", "length": true, "of": POINT, "required": true,
		"blurb": "The line the figures lie along, [[x, z], ...] (m): down the middle of the street, as far as it is seen."},
	"wide": {"type": "centimeters", "min": 0.01, "max": 100000.0, "default": 14.0,
		"blurb": "How far to either side of that line the ground is drawn on (m): half the street's width."},
	"layers": {"type": "whole", "min": 1, "max": 12, "default": 7,
		"blurb": "How many figures there are at once, each going its own way in its own time, over one another where they meet."},
	"spots": {"type": "list", "length": true, "of": POINT, "default": [],
		"blurb": "Where the figures lie, [[x, z, how far across from its middle to its edge], ...] (m), one after another round the list: right where the camera looks. None: anywhere along the line."},
	"beams": {"type": "whole", "min": 6, "max": 48, "default": 36,
		"blurb": "How many beams draw each: 30 and more for a fine figure."},
	"sizes": {"type": "vec2", "default": [0.35, 1.0],
		"blurb": "How large the smallest and the largest are, shares of `wide`."},
	"long": {"type": "number", "min": 0.3, "max": 6.0, "default": 1.6,
		"blurb": "How much longer they are down the street than across it: more than 1 where it is looked along from low down."},
	"line": {"type": "centimeters", "min": 0.0001, "max": 1000.0, "default": 0.09, "blurb": "How wide a line of it is (m)."},
	"figures": {"type": "list", "of": {"type": "key"}, "default": [],
		"blurb": "Which they go through, in no order: snowflake, island, pentaflake, dragon, terdragon, levy, hilbert, gosper, arrowhead (curves folded out of themselves), julia, gasket (circles in the gaps of circles), round_world (the lines of a disc that is a world), mapped (a grid through a function), field (the lines between poles), whirl, sunflower, frost, roulette, maurer. None: all."},
	"colors": {"type": "list", "of": {"type": "color"}, "default": ["#3fffd8", "#ff4fb8", "#5a7dff"],
		"blurb": "The colors of its beams, at most six; each layer goes from one of them to another."},
	"holds": {"type": "vec2", "default": [0.4, 2.6],
		"blurb": "How long a layer rests between one step and the next, from and to (s)."},
	"shifts": {"type": "vec2", "default": [1.4, 4.0], "blurb": "How long a stroke takes over its step, from and to (s)."},
	"part": {"type": "fraction", "default": 0.6,
		"blurb": "How many of a layer's strokes a step takes with it: 1 the whole figure becomes the next, 0.5 half of it, so it is always part one thing and part another."},
	"waves": {"type": "fraction", "default": 0.6,
		"blurb": "How far each layer is bent, swirled and rippled as it goes: 0 it only turns."},
	"gaps": {"type": "fraction", "default": 0.1, "blurb": "How many of the strokes are left undrawn."},
	"bright": {"type": "number", "min": 0.0, "max": 8.0, "default": 1.0, "blurb": "How bright its lines are."},
	"sheets": {"type": "fraction", "default": 0.2, "blurb": "How much of the beams is seen in the water or the air."},
	"throws": {"type": "fraction", "default": 0.3, "blurb": "How much light the figures throw on what stands round them."},
	"during": {"type": "vec2", "default": [0.0, 1.0], "blurb": "From and to which share of the show it plays."}}},
	"default": [],
	"blurb": "Figures drawn on the ground in laser light from the windows round it: several at once, each changing in its own time, every beam from anywhere."}

const STROKE := 56                       # how many pieces a stroke is drawn in
const LAYERS_MOST := 12
const COLORS_MOST := 6
const LIGHTS_MOST := 6
## How many figures are made to go through, and how many steps are written for each layer; past them it begins again.
const MADE := 24
const STEPS := 128
## How long a wave takes to run through a layer (s), from and to.
const RUNS := Vector2(1.2, 5.0)
## How far up what it leaves a beam does, and how far from the line, in its widths, what sends one may stand.
const LEAVES := Vector2(0.04, 0.92)
## How far under a ceiling one hangs, a share of the floor below it.
const HANGS := 0.03
const STANDS := 5.0
## How many pieces the ground drawn on is measured in, along and across.
const GROUND := Vector2i(65, 9)
## How far down the street a layer strays from where it lies (widths), and how quickly it turns and changes (radians a second).
const ROAMS := Vector2(0.15, 1.3)
const TURNS := Vector2(0.03, 0.16)
## ...one that has a spot of its own strays no farther than this from it, in its own radius.
const KEEPS := 0.15


## What a layer does: how it lies and moves (`pose`, as the shader's `layers` has it), and each of its steps - when the next
## begins, and for each stroke `(the stroke it leaves, the one it goes to, when, how long that takes)`, a stroke being its
## figure's number times 64 and its own.
class Score:
	var pose := PackedVector4Array()
	var at := PackedFloat32Array()
	var steps := PackedVector4Array()    # [constant STEPS] times as many as it has strokes
	var lasts := 1.0

	static func of(d: Dictionary, layer: int, seed: int) -> Score:
		var out := Score.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed, "lasers", d["key"], layer])
		var beams := int(d["beams"])
		var layers := int(d["layers"])
		var sizes := Layouts._v2(d, "sizes", Vector2(0.35, 1.0))
		var waves := float(d["waves"])
		# (large ones and small in turn, and every third lies about the middle of the one before it)
		var size := lerpf(sizes.x, sizes.y,
			clampf(fposmod((layer + 1) * 0.6180339887, 1.0) + rng.randf_range(-0.1, 0.1), 0.0, 1.0))
		var by := layer - 1 if layer % 3 == 2 else layer
		var place := RandomNumberGenerator.new()
		place.seed = hash([seed, "lies", d["key"], by])
		var side := func(v: float) -> float: return v if rng.randf() < 0.5 else -v
		out.pose = PackedVector4Array([
			Vector4(clampf((by + 0.5 + place.randf_range(-0.4, 0.4)) / layers, 0.02, 0.98), place.randf_range(-1.0, 1.0)
				* maxf(1.0 - size, 0.0),
				size, float(d["long"]) * rng.randf_range(0.8, 1.2)),
			Vector4(side.call(rng.randf_range(TURNS.x, TURNS.y)), rng.randf() * TAU, rng.randf_range(0.1, 0.3), 0.18 * waves),
			Vector4(0.62 * waves * rng.randf_range(0.5, 1.0), side.call(rng.randf_range(0.11, 0.31)),
				side.call(rng.randf_range(0.09, 0.27)),
				rng.randf() * TAU),
			Vector4(0.07 * waves * rng.randf(), rng.randf_range(3.0, 8.0), side.call(rng.randf_range(0.3, 0.9)),
				side.call(1.5 * waves * rng.randf())),
			Vector4(rng.randf_range(ROAMS.x, ROAMS.y), side.call(rng.randf_range(0.05, 0.14)), rng.randf() * TAU,
				rng.randf_range(0.8, 5.0))])
		if d.has("lies"):
			var lies: Array = d["lies"]
			var spot: Vector3 = lies[layer % lies.size()]
			out.pose[0] = Vector4(spot.x, spot.y, spot.z, out.pose[0].w)
			out.pose[4].x = KEEPS * spot.z
		var holds := Layouts._v2(d, "holds", Vector2(0.4, 2.6))
		var takes := Layouts._v2(d, "shifts", Vector2(1.4, 4.0))
		var part := float(d["part"])
		var now := PackedInt32Array()
		var figure := rng.randi() % MADE
		for b in beams:
			now.append(figure * 64 + b)
		# (each begins somewhere in a step of its own)
		var t := -rng.randf_range(0.0, holds.y + RUNS.y)
		for k in STEPS:
			var next := (figure + 1 + rng.randi() % (MADE - 1)) % MADE
			var runs := rng.randf_range(RUNS.x, RUNS.y)
			var long := maxf(rng.randf_range(takes.x, takes.y), 0.05)
			var order := rng.randi() % 4
			var first := rng.randi() % beams
			var every := rng.randi() % 3
			var moved := rng.randi() % beams if rng.randf() < 0.35 else 0
			out.at.append(t)
			for b in beams:
				var share := float((b + first) % beams) / beams
				var goes := share < part
				if every == 1:
					# (some all through it, in place of a stretch of it)
					goes = fposmod((b + first) * 0.6180339887, 1.0) < part
				var after := share / maxf(part, 0.05) if every != 1 else share
				match order:
					1: after = absf(share * 2.0 - 1.0)
					2: after = fposmod(share * 3.0, 1.0)
					3: after = fposmod((b * 7 + first) * 0.7548776662, 1.0)
				var to := next * 64 + (b + moved) % beams if goes else now[b]
				out.steps.append(Vector4(now[b], to, t + clampf(after, 0.0, 1.0) * runs, long))
				now[b] = to
			figure = next
			t += runs + long + rng.randf_range(holds.x, holds.y)
		out.lasts = t
		return out

	## The step it is in at [param t], which is taken round again where that is past the last: `(the step, the time in it)`.
	func now(t: float) -> Vector2:
		var here := at[0] + fposmod(t - at[0], lasts - at[0])
		return Vector2(clampi(at.bsearch(here, false) - 1, 0, at.size() - 1), here)


var _scores: Array[Score] = []
var _during := Vector2(0.0, 1.0)
var _wide := 1.0
var _ground: Array[PackedVector3Array] = []
var _mat: ShaderMaterial = null
var _lamps: Array[OmniLight3D] = []


## The shows of [param world] (a place's `world`, drawn) over a place [param city] ([method DistributedPart.built]), numbered by
## [param seed], its rows written [param rows].
static func shows(world: Dictionary, city: Dictionary, seed: int, rows: Array = []) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var floors := {}
	for row: Variant in rows:
		if row is Dictionary and (row as Dictionary).get("insides") is Dictionary:
			floors[String(row["key"])] = float(Schema.filled(row["insides"], Insides.SCHEMA)["high"])
	for said: Variant in (world["lasers"] if world.get("lasers") is Array else []):
		if not said is Dictionary:
			continue
		var d: Dictionary = Schema.filled(said, SCHEMA["of"])
		var line := PackedVector2Array()
		for p: Array in d["along"]:
			line.append(Vector2(p[0], p[1]))
		var from := windows(city.get("placed", {}), d["from"], line, float(d["wide"]), int(d["layers"]) * int(d["beams"]), seed,
			floors)
		if line.size() < 2 or from.is_empty():
			push_warning("ghost: LaserShow - %s has %s"
				% [d["key"], "no line to lie on" if line.size() < 2 else "nothing near to come from"])
			continue
		if not (d["spots"] as Array).is_empty():
			d["lies"] = lain(line, float(d["wide"]), d["spots"])
		var show := LaserShow.new()
		show._laid(d, line, from, city.get("landform") as Landform, seed)
		out.append(show)
	return out


## [param many] places (cm) on the copies of rows [param from] of [param stands] that stand by [param line], each any of them, on
## the face of it toward the line: under the ceiling of one of its floors, as high as [param floors] says of its row (key -> cm;
## a row it does not name is one floor). Empty with none near.
static func windows(stands: Dictionary, from: Array, line: PackedVector2Array, wide: float, many: int,
	seed: int, floors := {}) -> PackedVector3Array:
	# the middle of each side at its foot, along it, and (how tall, a floor, _)
	var sides: Array[PackedVector3Array] = []
	for k: Variant in from:
		var row: Dictionary = stands.get(String(k), {})
		for i in (row["at"] as PackedVector2Array).size() if not row.is_empty() else 0:
			var at := (row["at"] as PackedVector2Array)[i]
			var size: Vector3 = row["size"][i]
			var to := nearest(line, at) - at
			# (which of its four faces is toward the line, as it is turned)
			var own := Basis(Vector3.UP, deg_to_rad(float(row["yaw"][i]))).inverse() * Vector3(to.x, 0.0, to.y)
			var fronts := absf(own.z) >= absf(own.x)
			var half := (size.z if fronts else size.x) * 0.5
			if to.length() <= half or to.length() - half > wide * STANDS:
				continue
			var turned := Basis(Vector3.UP, deg_to_rad(float(row["yaw"][i])))
			var front := turned * (Vector3(0.0, 0.0, signf(own.z)) if fronts else Vector3(signf(own.x), 0.0, 0.0)) * half
			var along := turned * (Vector3.RIGHT if fronts else Vector3.BACK) * (size.x if fronts else size.z) * 0.45
			sides.append(PackedVector3Array([Vector3(at.x + front.x, float(row["bottom"][i]), at.y + front.z), along,
				Vector3(size.y, minf(float(floors.get(String(k), size.y)), size.y), 0.0)]))
	var out := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "windows", many])
	for _i in many if not sides.is_empty() else 0:
		var s := sides[rng.randi() % sides.size()]
		# (more of them low down, where most of a street's floors look onto it)
		var high := s[2].x * lerpf(LEAVES.x, LEAVES.y, pow(rng.randf(), 1.5))
		var storey := clampf(ceilf(high / s[2].y), 1.0, maxf(floorf(s[2].x * LEAVES.y / s[2].y), 1.0))
		out.append(s[0] + s[1] * rng.randf_range(-1.0, 1.0) + Vector3(0.0, (storey - HANGS) * s[2].y, 0.0))
	return out


## Where [param spots] (`[x, z, how far to its edge]`, cm) are on the ground drawn on, [param wide] either side of [param line]:
## each how far along (a share), how far across (-1 to 1) and how large (a share of `wide`).
static func lain(line: PackedVector2Array, wide: float, spots: Array) -> Array[Vector3]:
	var long := 0.0
	for i in line.size() - 1:
		long += line[i].distance_to(line[i + 1])
	var out: Array[Vector3] = []
	for spot: Array in spots:
		var at := Vector2(spot[0], spot[1])
		var on := nearest(line, at)
		var gone := 0.0
		var way := Vector2.DOWN
		for i in line.size() - 1:
			way = (line[i + 1] - line[i]).normalized()
			if Geometry2D.get_closest_point_to_segment(on, line[i], line[i + 1]).distance_to(on) < 0.001 * wide:
				gone += line[i].distance_to(on)
				break
			gone += line[i].distance_to(line[i + 1])
		out.append(Vector3(gone / maxf(long, 1e-6), clampf((at - on).dot(way.orthogonal()) / wide, -1.0, 1.0),
			(float(spot[2]) if spot.size() > 2 else wide * 0.5) / wide))
	return out


## The point of [param line] nearest [param at].
static func nearest(line: PackedVector2Array, at: Vector2) -> Vector2:
	var best := line[0]
	for i in line.size() - 1:
		var p := Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])
		if p.distance_squared_to(at) < best.distance_squared_to(at):
			best = p
	return best


## The ground along [param line] (cm) and [param wide] to either side of it, in meters: [constant GROUND] points, a row across at
## a time.
static func ground_of(line: PackedVector2Array, wide: float, land: Landform) -> Array[PackedVector3Array]:
	var long := 0.0
	for i in line.size() - 1:
		long += line[i].distance_to(line[i + 1])
	var out: Array[PackedVector3Array] = []
	for j in GROUND.x:
		var left := long * j / (GROUND.x - 1)
		var i := 0
		while i < line.size() - 2 and left > line[i].distance_to(line[i + 1]):
			left -= line[i].distance_to(line[i + 1])
			i += 1
		var way := (line[i + 1] - line[i]).normalized()
		var across := PackedVector3Array()
		for k in GROUND.y:
			var p := line[i] + way * left + way.orthogonal() * wide * (float(k) / (GROUND.y - 1) * 2.0 - 1.0)
			across.append(Vector3(p.x, land.height_at(p.x, p.y) if land != null else 0.0, p.y) * 0.01)
		out.append(across)
	return out


static func _picture(of: PackedFloat32Array, across: int, down: int, format: Image.Format) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(across, down, false, format, of.to_byte_array()))


func _laid(d: Dictionary, line: PackedVector2Array, from: PackedVector3Array, land: Landform, seed: int) -> void:
	name = "%s lasers" % d["key"]
	_during = Layouts._v2(d, "during", Vector2(0.0, 1.0))
	_wide = float(d["wide"]) * 0.01
	var layers := int(d["layers"])
	var beams := int(d["beams"])
	var long := 0.0
	for i in line.size() - 1:
		long += line[i].distance_to(line[i + 1]) * 0.01
	_ground = ground_of(line, float(d["wide"]), land)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("figures", _figures(d, beams, seed))
	var steps := PackedFloat32Array()
	var poses := PackedVector4Array()
	for l in layers:
		_scores.append(Score.of(d, l, seed))
		poses.append_array(_scores[l].pose)
	for k in STEPS:
		for l in layers:
			for b in beams:
				var s := _scores[l].steps[k * beams + b]
				steps.append_array(PackedFloat32Array([s.x, s.y, s.z, s.w]))
	_mat.set_shader_parameter("steps", _picture(steps, layers * beams, STEPS, Image.FORMAT_RGBAF))
	poses.resize(LAYERS_MOST * 5)
	_mat.set_shader_parameter("layers", poses)
	var ground := PackedFloat32Array()
	var fills := AABB(_ground[0][0], Vector3.ZERO)
	for across in _ground:
		for p in across:
			ground.append_array(PackedFloat32Array([p.x, p.y, p.z, 1.0]))
			fills = fills.expand(p)
	_mat.set_shader_parameter("ground", _picture(ground, GROUND.y, GROUND.x, Image.FORMAT_RGBAF))
	var colors: Array = (d["colors"] as Array).slice(0, COLORS_MOST)
	if colors.is_empty():
		colors = (SCHEMA["of"]["fields"]["colors"]["default"] as Array)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "gaps", d["key"]])
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var tints := PackedColorArray()
	var leaves := PackedFloat32Array()
	var index := PackedInt32Array()
	for l in layers:
		var one := Color.html(String(colors[l % colors.size()]))
		var two := Color.html(String(colors[(l + 1 + rng.randi() % maxi(colors.size() - 1, 1)) % colors.size()]))
		for b in beams:
			if rng.randf() < float(d["gaps"]):
				continue
			var p := from[(l * beams + b) % from.size()] * 0.01
			fills = fills.expand(p)
			var tint := one.lerp(two, 0.5 - 0.5 * cos(TAU * b / beams))
			for sheet in 2:
				var first := verts.size()
				for i in STROKE + 1:
					for side in 2:
						verts.append(p)
						uv.append(Vector2(i, side))
						uv2.append(Vector2(b, sheet))
						tints.append(tint)
						leaves.append_array(PackedFloat32Array([p.x, p.y, p.z, l]))
				for i in STROKE:
					var a := first + i * 2
					index.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
		if _lamps.size() < LIGHTS_MOST and float(d["throws"]) > 0.0:
			var lamp := OmniLight3D.new()
			lamp.omni_range = _wide * 1.8
			lamp.light_color = one.lerp(two, 0.4)
			lamp.light_specular = 0.2
			lamp.shadow_enabled = false
			lamp.light_energy = float(d["throws"]) * float(d["bright"]) * _wide * 1.3 * _scores[l].pose[0].z
			add_child(lamp)
			_lamps.append(lamp)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = tints
	arrays[Mesh.ARRAY_CUSTOM0] = leaves
	arrays[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	if not verts.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh = m
	custom_aabb = fills.grow(_wide * 0.3)
	_mat.set_shader_parameter("wide", _wide)
	_mat.set_shader_parameter("reach", long)
	_mat.set_shader_parameter("line", float(d["line"]) * 0.01)
	_mat.set_shader_parameter("beams", float(beams))
	_mat.set_shader_parameter("bright", float(d["bright"]))
	_mat.set_shader_parameter("sheets", float(d["sheets"]))
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# The figures it goes through, as a picture: a stroke a row, [constant MADE] figures of 64 rows, each its own even where two are
# of one name.
static func _figures(d: Dictionary, beams: int, seed: int) -> ImageTexture:
	var known := LaserFigures.names()
	var names: Array = (d["figures"] as Array).filter(func(k: Variant) -> bool: return known.has(String(k)))
	if names.is_empty():
		names = Array(known)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "figures", d["key"]])
	var out := PackedFloat32Array()
	out.resize(MADE * 64 * (STROKE + 1) * 2)
	var bag: Array = []
	for f in MADE:
		if bag.is_empty():
			bag = names.duplicate()
		var points := LaserFigures.strokes(String(bag.pop_at(rng.randi() % bag.size())), beams, STROKE + 1, rng)
		var at := f * 64 * (STROKE + 1) * 2
		for i in points.size():
			out[at + i * 2] = points[i].x
			out[at + i * 2 + 1] = points[i].y
	return _picture(out, STROKE + 1, MADE * 64, Image.FORMAT_RGF)


## The ground [param along] the line and [param across] it (shares, 0 to 1 and -1 to 1), in meters.
func ground_at(along: float, across: float) -> Vector3:
	var j := clampf(along, 0.0, 1.0) * (GROUND.x - 1)
	var k := (clampf(across, -1.0, 1.0) * 0.5 + 0.5) * (GROUND.y - 1)
	var a := mini(int(j), GROUND.x - 2)
	var b := mini(int(k), GROUND.y - 2)
	return _ground[a][b].lerp(_ground[a][b + 1], k - b).lerp(_ground[a + 1][b].lerp(_ground[a + 1][b + 1], k - b), j - a)


## As it is at show time [param t], [param gone] of the show gone.
func tick(t: float, gone: float) -> void:
	visible = gone >= _during.x and gone < _during.y
	if not visible:
		return
	var nows := PackedVector2Array()
	for s in _scores:
		nows.append(s.now(t))
	nows.resize(LAYERS_MOST)
	_mat.set_shader_parameter("nows", nows)
	_mat.set_shader_parameter("clock", fposmod(t, 3600.0))
	var long := float(_mat.get_shader_parameter("reach"))
	for l in _lamps.size():
		var p := _scores[l].pose
		_lamps[l].position = ground_at(p[0].x + p[4].x * _wide * sin(p[4].y * t + p[4].z) / maxf(long, 1e-6), p[0].y) \
			+ Vector3(0.0, _wide * 0.3, 0.0)

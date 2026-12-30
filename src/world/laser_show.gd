extends MeshInstance3D
class_name LaserShow

## LaserShow - figures of light drawn on the ground by what stands round it (`world.lasers`, [constant SCHEMA]): out of each
## building's front a beam, all of them in time, tracing one figure, then turning it into the next. A figure holds quite still a
## while and shifts, no two holds or shifts as long ([class Score]).
##
## THEY DANCE TOGETHER where the row says a `tempo` ([method danced]): every figure of the line takes the same step on the same
## beat, or its partner's the other way round, a phrase of eight beats to a move and back where it began. `scatter` and `gaps`
## keep them from being a pattern: no two as large or as far apart, each with strokes of it left undrawn.
##
## A beam draws a stroke of the figure over and over, so quickly that the stroke is a line of light on the ground and the beam a
## thin sheet of it in the water, brightest at its two edges.
##
## THE FRAME COSTS THE APP'S THREAD NOTHING BUT TWO FIGURES TOLD: the mesh is laid once, each stroke's points worked out by
## shaders/laser_show.gdshader from the figure it leaves, the one it goes to and how far between them it is. A pure function of
## the show's clock.
##
## Test: tests/world/laser_show_unit.gd.

const SHADER := preload("res://shaders/laser_show.gdshader")
## Each figure: its number in the shader, and how many petals, points or rows it may have.
const FIGURES := {
	"rings": [0, 2, 4], "rose": [1, 3, 8], "star": [2, 5, 11], "rays": [3, 6, 24], "grid": [4, 3, 7], "spiral": [5, 2, 6],
	"waves": [6, 1, 3], "flower": [7, 6, 6], "cells": [8, 6, 6], "knot": [9, 2, 5], "fish": [10, 1, 1], "web": [11, 5, 9]}
const POINT := {"type": "list", "of": {"type": "number"}}
const SCHEMA := {"type": "list", "of": {"type": "record", "fields": {
	"key": {"type": "key", "required": true, "blurb": "Its name."},
	"from": {"type": "list", "of": {"type": "key"}, "required": true,
		"blurb": "The rows whose copies send out the beams: the buildings down both sides of a street."},
	"along": {"type": "list", "length": true, "of": POINT, "required": true,
		"blurb": "The line the figures lie on, [[x, z], ...] (m): down the middle of the street."},
	"every": {"type": "centimeters", "min": 0.01, "max": 100000.0, "default": 24.0,
		"blurb": "How far from the middle of one figure to the next (m)."},
	"wide": {"type": "centimeters", "min": 0.01, "max": 100000.0, "default": 10.0,
		"blurb": "How far a figure reaches from its middle (m)."},
	"line": {"type": "centimeters", "min": 0.0001, "max": 1000.0, "default": 0.12, "blurb": "How wide a line of it is (m)."},
	"beams": {"type": "whole", "min": 3, "max": 48, "default": 12,
		"blurb": "How many beams draw one figure: a multiple of 6 suits all."},
	"figures": {"type": "list", "of": {"type": "key"}, "default": [],
		"blurb": "Which it goes through, in no order: rings, rose, star, rays, grid, spiral, waves, flower, cells, knot, fish, web. None: all."},
	"colors": {"type": "list", "of": {"type": "color"}, "default": ["#3fffd8", "#ff4fb8", "#5a7dff"],
		"blurb": "The colors of its beams, at most six."},
	"holds": {"type": "vec2", "default": [2.0, 5.0], "blurb": "How long a figure holds still, from and to (s)."},
	"shifts": {"type": "vec2", "default": [0.7, 3.5], "blurb": "How long it takes to become the next, from and to (s)."},
	"lag": {"type": "seconds", "min": 0.0, "max": 10.0, "default": 0.35,
		"blurb": "How long after one figure the next down the line shifts (s): a wave going down the street."},
	"bright": {"type": "number", "min": 0.0, "max": 8.0, "default": 1.0, "blurb": "How bright its lines are."},
	"sheets": {"type": "fraction", "default": 0.35, "blurb": "How much of the beams is seen in the water or the air."},
	"throws": {"type": "fraction", "default": 0.3, "blurb": "How much light the figures throw on what stands round them."},
	"tempo": {"type": "number", "min": 0.0, "max": 240.0, "default": 0.0,
		"blurb": "The beat they dance to, all of them together (beats a minute): 60 to 80 slow and easy, 110 lively. 0: they stay where they are."},
	"dances": {"type": "fraction", "default": 0.5, "blurb": "How large their steps are."},
	"scatter": {"type": "fraction", "default": 0.0,
		"blurb": "How unevenly they lie: 0 all as large and as far apart down the middle, 1 large and small, off to one side and the other."},
	"gaps": {"type": "fraction", "default": 0.0,
		"blurb": "How much of each figure is left undrawn, whole strokes of it, so none is even all round: 0.3 is open, 0.6 only traces of it."},
	"during": {"type": "vec2", "default": [0.0, 1.0], "blurb": "From and to which share of the show it plays."}}},
	"default": [],
	"blurb": "Figures drawn on the ground in laser light by the buildings round it, in time: each holds still, shifts into the next, holds."}

## A phrase of the dance (beats), and each move of it: where a figure is at each beat, off its place across the line and along it (of
## its width), round (eighths of a turn), and how large across and along. All begin and end at rest.
const PHRASE := 8
const MOVES := [
	# from side to side
	[[0, 0, 0, 1, 1], [0.5, 0, 0.5, 1, 1], [0, 0, 0, 1, 1], [-0.5, 0, -0.5, 1, 1], [0, 0, 0, 1, 1], [0.5, 0, 0.5, 1, 1],
		[-0.5, 0, -0.5, 1, 1], [0, 0, 0, 1, 1]],
	# round, a step at a time, and back in two
	[[0, 0, 0, 1, 1], [0, 0, 1, 1.1, 1.1], [0, 0, 2, 1, 1], [0, 0, 3, 1.1, 1.1], [0, 0, 4, 1, 1], [0, 0, 4, 1.15, 1.15],
		[0, 0, 2, 0.9, 0.9], [0, 0, 0, 1, 1]],
	# bowing one way and the other
	[[0, 0, 0, 1, 1], [0, 0, 0, 1.3, 0.6], [0, 0, 0, 0.6, 1.3], [0, 0, 0, 1.3, 0.6], [0, 0, 0, 1, 1], [0, 0, 1, 0.6, 1.3],
		[0, 0, -1, 1.3, 0.6], [0, 0, 0, 1, 1]],
	# to its partner and away
	[[0, 0, 0, 1, 1], [0, 0.4, 0, 1, 1], [0, 0.7, 1, 0.9, 0.9], [0, 0.7, 2, 1.1, 1.1], [0, 0.3, 1, 1, 1], [0, -0.3, 0, 1, 1],
		[0, -0.5, -1, 1.1, 1.1], [0, 0, 0, 1, 1]],
	# round in a ring
	[[0, 0, 0, 1, 1], [0.35, 0.1, 0.5, 1, 1], [0.5, 0.45, 1, 1, 1], [0.35, 0.8, 1.5, 1, 1], [0, 0.9, 2, 1.1, 1.1],
		[-0.35, 0.8, 1.5, 1, 1], [-0.5, 0.4, 0.5, 1, 1], [0, 0, 0, 1, 1]],
	# drawn in small, and out
	[[0, 0, 0, 1, 1], [0, 0, 0.5, 0.6, 0.6], [0, 0, 1, 1.2, 1.2], [0, 0, 1, 1.2, 1.2], [0, 0, 0, 0.5, 0.5], [0, 0, -1, 1.2, 1.2],
		[0, 0, -1, 0.8, 0.8], [0, 0, 0, 1, 1]]]
## How much of a beat a step takes; the rest of it, it stands.
const STEPS_IN := 0.72

const STROKE := 28                       # how many pieces a stroke is drawn in
const FIGURES_MOST := 14
const COLORS_MOST := 6
const LIGHTS_MOST := 6
## How long a score is written for (s); past it, it begins again.
const WRITTEN := 1800.0
## How high over the ground its lines lie (a share of their width), and how high up a front a beam leaves it.
const OVER := 0.8
const LEAVES := Vector2(0.16, 0.62)


## What is drawn when: figures one after another, each `(number, count, turn, size)`, held and then shifted out of.
class Score:
	var figures: Array[Vector4] = []
	var at := PackedFloat32Array()        # when each begins to hold
	var shifts := PackedFloat32Array()    # when it begins to shift, and how long that takes
	var takes := PackedFloat32Array()

	static func of(d: Dictionary, seed: int) -> Score:
		var out := Score.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed, "lasers", d["key"]])
		var names: Array = (d["figures"] as Array).filter(func(k: Variant) -> bool: return FIGURES.has(String(k)))
		if names.is_empty():
			names = FIGURES.keys()
		var holds := Layouts._v2(d, "holds", Vector2(2.0, 5.0))
		var takes := Layouts._v2(d, "shifts", Vector2(0.7, 3.5))
		var t := 0.0
		var last := ""
		while t < WRITTEN:
			var name := String(names[rng.randi() % names.size()])
			if name == last and names.size() > 1:
				continue
			last = name
			var f: Array = FIGURES[name]
			out.figures.append(Vector4(f[0], rng.randi_range(f[1], f[2]), rng.randf() * TAU, rng.randf_range(0.8, 1.0)))
			out.at.append(t)
			t += rng.randf_range(holds.x, holds.y)
			if float(d["tempo"]) > 0.0:
				# (one that dances changes on a beat)
				t = maxf(snappedf(t, 60.0 / float(d["tempo"])), out.at[-1] + 0.05)
			out.shifts.append(t)
			out.takes.append(maxf(rng.randf_range(takes.x, takes.y), 0.05))
			t += out.takes[-1]
		return out

	## The figure held or left at [param t], and how far out of it toward the next one it is (0 to 1).
	func now(t: float) -> Vector2:
		t = fposmod(t, WRITTEN)
		var i := clampi(at.bsearch(t, false) - 1, 0, at.size() - 1)
		return Vector2(i, clampf((t - shifts[i]) / takes[i], 0.0, 1.0))


## Where figure [param f] of the line is at [param t] in a dance of [param tempo] beats a minute, [param seed]'s: off its place across
## and along the line (x, y; of its width), how far round (z, radians) - and [param swell], told how large it is each way.
static func danced(t: float, tempo: float, by: float, f: int, seed: int, swell: PackedVector2Array) -> Vector3:
	var beat := maxf(t, 0.0) * tempo / 60.0
	var phrase := floori(beat / PHRASE)
	var own := hash([seed, "dance", phrase])
	var was := hash([seed, "dance", phrase - 1])
	var move := posmod(own, MOVES.size())
	if move == posmod(was, MOVES.size()):
		move = (move + 1) % MOVES.size()
	var k := posmod(floori(beat), PHRASE)
	var a: Array = MOVES[move][k]
	var b: Array = MOVES[move][(k + 1) % PHRASE]
	var gone := smoothstep(0.0, STEPS_IN, fposmod(beat, 1.0))
	# (partners face each other, but for a phrase now and then where all go one way)
	var other := -1.0 if f % 2 == 1 and posmod(own / 7, 3) > 0 else 1.0
	swell[0] = Vector2.ONE.lerp(Vector2(lerpf(a[3], b[3], gone), lerpf(a[4], b[4], gone)), minf(by * 2.0, 1.0))
	return Vector3(lerpf(a[0], b[0], gone), lerpf(a[1], b[1], gone), lerpf(a[2], b[2], gone) * TAU / 8.0) * other * by


var _score: Score = null
var _tempo := 0.0
var _dances := 0.0
var _seed := 0
var _width := 1.0
var _way := Vector2.DOWN                 # down the line
var _sizes := PackedFloat32Array()       # of each figure, a share of the width
var _rests: Array[Vector3] = []          # where each lamp is while its figure rests
var _during := Vector2(0.0, 1.0)
var _mat: ShaderMaterial = null
var _lamps: Array[OmniLight3D] = []
var _lamp := 0.0


## The shows of [param world] (a place's `world`, drawn) over a place [param city] ([method DistributedPart.built]), numbered by
## [param seed].
static func shows(world: Dictionary, city: Dictionary, seed: int) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for said: Variant in (world["lasers"] if world.get("lasers") is Array else []):
		if not said is Dictionary:
			continue
		var d: Dictionary = Schema.filled(said, SCHEMA["of"])
		var sizes := PackedFloat32Array()
		var mids := scattered(places(d["along"], float(d["every"])), d, seed, sizes)
		var fronts := fronts_of(city.get("placed", {}), d["from"], mids, float(d["wide"]))
		if mids.is_empty() or fronts.is_empty():
			push_warning("ghost: LaserShow - %s has %s"
				% [d["key"], "no line to lie on" if mids.is_empty() else "nothing near to come from"])
			continue
		var show := LaserShow.new()
		show._sizes = sizes
		show._laid(d, mids, fronts, city.get("landform") as Landform, seed)
		out.append(show)
	return out


## The middle of each figure (cm) along [param line], [param every] apart from half of that in.
static func places(line: Array, every: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var left := every * 0.5
	for i in line.size() - 1:
		var a := Vector2(line[i][0], line[i][1])
		var b := Vector2(line[i + 1][0], line[i + 1][1])
		var long := a.distance_to(b)
		while left <= long and out.size() < FIGURES_MOST:
			out.append(a.lerp(b, left / maxf(long, 1e-6)))
			left += every
		left -= long
	return out


## [param mids] as unevenly as [param d]'s `scatter` says, and in [param sizes] how large each is, a share of the width.
static func scattered(mids: PackedVector2Array, d: Dictionary, seed: int, sizes: PackedFloat32Array) -> PackedVector2Array:
	var by := float(d["scatter"])
	var out := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "scatter", d["key"]])
	for i in mids.size():
		var way := (mids[mini(i + 1, mids.size() - 1)] - mids[maxi(i - 1, 0)]).normalized()
		var size := 1.0 - by * rng.randf_range(0.0, 0.6)
		out.append(mids[i] + way * float(d["every"]) * by * rng.randf_range(-0.35, 0.35)
			+ way.orthogonal() * float(d["wide"]) * (1.05 - size) * rng.randf_range(0.5, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0) * by)
		sizes.append(size)
	return out


## Where beams may leave the copies of rows [param from] of [param stands] (cm): up the front of each that is near one of [param
## mids], toward it - for each of those, nearest first.
static func fronts_of(stands: Dictionary, from: Array, mids: PackedVector2Array, wide: float) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var any := false
	for m in mids:
		var near: Array = []
		for k: Variant in from:
			var row: Dictionary = stands.get(String(k), {})
			for i in (row["at"] as PackedVector2Array).size() if not row.is_empty() else 0:
				var at := (row["at"] as PackedVector2Array)[i]
				var size: Vector3 = row["size"][i]
				var to := m - at
				var half := minf(size.x, size.z) * 0.52
				var off := to.length() - half
				if off > wide * 0.3 and off < wide * 6.0:
					for j in 3:
						var own := fposmod((i * 3 + j + 1) * 0.6180339887, 1.0)
						var aside := to.orthogonal().normalized() * half * (own - 0.5) * 1.1
						var p := at + to.normalized() * half + aside
						near.append([off + own * wide, Vector3(p.x, float(row["bottom"][i]) + size.y
							* lerpf(LEAVES.x, LEAVES.y, fposmod(own * 7.31, 1.0)), p.y)])
		near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var points := PackedVector3Array()
		for q: Array in near.slice(0, 48):
			points.append(q[1])
		any = any or not points.is_empty()
		out.append(points)
	if not any:
		out.clear()
	return out


func _laid(d: Dictionary, mids: PackedVector2Array, fronts: Array[PackedVector3Array], land: Landform, seed: int) -> void:
	name = "%s lasers" % d["key"]
	_score = Score.of(d, seed)
	_during = Layouts._v2(d, "during", Vector2(0.0, 1.0))
	var wide := float(d["wide"]) * 0.01
	var beams := int(d["beams"])
	_tempo = float(d["tempo"])
	_dances = float(d["dances"])
	_seed = hash([seed, d["key"]])
	_width = wide
	if mids.size() > 1:
		_way = (mids[-1] - mids[0]).normalized()
	var drawn := RandomNumberGenerator.new()
	drawn.seed = hash([seed, "gaps", d["key"]])
	var colors: Array = (d["colors"] as Array).slice(0, COLORS_MOST)
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var tints := PackedColorArray()
	var from := PackedFloat32Array()
	var mid := PackedFloat32Array()
	var index := PackedInt32Array()
	var fills := AABB(Vector3(mids[0].x, 0.0, mids[0].y) * 0.01, Vector3.ZERO)
	for f in mids.size():
		var points := fronts[f]
		if points.is_empty():
			continue
		var c := mids[f]
		var ground := land.height_at(c.x, c.y) * 0.01 if land != null else 0.0
		for b in beams:
			if drawn.randf() < float(d["gaps"]):
				continue
			var p := points[b % points.size()] * 0.01
			fills = fills.expand(p)
			var tint := Color.html(String(colors[b % colors.size()]))
			for sheet in 2:
				var first := verts.size()
				for i in STROKE + 1:
					for side in 2:
						verts.append(Vector3(c.x * 0.01, ground, c.y * 0.01))
						uv.append(Vector2(float(i) / STROKE, float(side)))
						uv2.append(Vector2((b + 0.5) / beams, float(sheet)))
						tints.append(tint)
						from.append_array(PackedFloat32Array([p.x, p.y, p.z, 1.0]))
						mid.append_array(PackedFloat32Array([float(f), float(b), fposmod((f * beams + b + 1) * 0.6180339887, 1.0),
							_sizes[f]]))
				for i in STROKE:
					var a := first + i * 2
					index.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
		fills = fills.expand(Vector3(c.x * 0.01, ground, c.y * 0.01))
		if _lamps.size() < LIGHTS_MOST and float(d["throws"]) > 0.0:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(c.x * 0.01, ground + wide * 0.35, c.y * 0.01)
			lamp.omni_range = wide * 2.2
			lamp.light_color = Color.html(String(colors[f % colors.size()]))
			lamp.light_specular = 0.2
			lamp.shadow_enabled = false
			add_child(lamp)
			_lamps.append(lamp)
			_rests.append(lamp.position)
			lamp.set_meta(&"figure", f)
	_lamp = float(d["throws"]) * float(d["bright"]) * wide * 2.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = tints
	arrays[Mesh.ARRAY_CUSTOM0] = from
	arrays[Mesh.ARRAY_CUSTOM1] = mid
	arrays[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	mesh = m
	custom_aabb = fills.grow(wide * 2.4)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("wide", wide)
	_mat.set_shader_parameter("line", float(d["line"]) * 0.01)
	_mat.set_shader_parameter("over", float(d["line"]) * 0.01 * OVER)
	_mat.set_shader_parameter("beams", float(beams))
	_mat.set_shader_parameter("bright", float(d["bright"]))
	_mat.set_shader_parameter("sheets", float(d["sheets"]))
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tell_lag(float(d["lag"]), mids.size())


var _lag := 0.0
var _many := 1


func _tell_lag(lag: float, many: int) -> void:
	_lag = lag
	_many = many


## As it is at show time [param t], [param gone] of the show gone.
func tick(t: float, gone: float) -> void:
	visible = gone >= _during.x and gone < _during.y
	if not visible:
		return
	# (each figure down the line shifts a little after the one before it, so each is told its own)
	var leaves := PackedVector4Array()
	var comes := PackedVector4Array()
	var far := PackedFloat32Array()
	var goes := PackedVector2Array()
	var turns := PackedFloat32Array()
	var swells := PackedVector2Array()
	var swell := PackedVector2Array([Vector2.ONE])
	for f in FIGURES_MOST:
		var k := _score.now(maxf(t - _lag * minf(f, _many - 1), 0.0))
		leaves.append(_score.figures[int(k.x)])
		comes.append(_score.figures[(int(k.x) + 1) % _score.figures.size()])
		far.append(k.y)
		var at := danced(t, _tempo, _dances, f, _seed, swell) if _tempo > 0.0 else Vector3.ZERO
		goes.append((_way.orthogonal() * at.x + _way * at.y) * _width)
		turns.append(at.z)
		swells.append(swell[0])
	_mat.set_shader_parameter("leaves", leaves)
	_mat.set_shader_parameter("comes", comes)
	_mat.set_shader_parameter("gone_over", far)
	_mat.set_shader_parameter("goes", goes)
	_mat.set_shader_parameter("turns", turns)
	_mat.set_shader_parameter("swells", swells)
	_mat.set_shader_parameter("clock", fmod(t, 3600.0))
	for i in _lamps.size():
		var f: int = _lamps[i].get_meta(&"figure")
		_lamps[i].light_energy = _lamp * (1.0 - 0.45 * sin(far[f] * PI))
		_lamps[i].position = _rests[i] + Vector3(goes[f].x, 0.0, goes[f].y)

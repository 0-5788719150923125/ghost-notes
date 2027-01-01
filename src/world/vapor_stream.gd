extends MeshInstance3D
class_name VaporStream

## VaporStream - a river of glowing vapor through the air or the water (`world.streams`, [constant SCHEMA]): many strands wound
## round one line like a rope's, each a long wisp that tears and closes as it runs, all of it going one way, fast and steady. Its
## line is written, or is a course of the place's ([Courses]): a vortex lying the length of a chasm, flattened onto its mouth,
## most of it a dim breath and a stretch of it here and there alight for a while.
##
## ONE WITH A `turn` IS A CORD: a slender see-through tube that is nothing but the sheets its whirling tails leave behind them,
## all of it drawn on one band by shaders/vapor_cord.gdshader, dim but for the light that goes down it every few seconds. Some way
## off it is drawn wider than it is, so it is still a whirl; from very far it is lost to sight.
##
## Each strand is a band turned to the camera, laid once and wound and torn by shaders/vapor_stream.gdshader on the show's clock,
## which is all a frame costs here. Test: tests/world/vapor_stream_unit.gd.

const SHADER := preload("res://shaders/vapor_stream.gdshader")
const CORD := preload("res://shaders/vapor_cord.gdshader")
const SCHEMA := {"type": "list", "of": {"type": "record", "fields": {
	"key": {"type": "key", "required": true, "blurb": "Its name."},
	"path": {"type": "list", "length": true, "of": {"type": "list", "of": {"type": "number"}}, "default": [],
		"blurb": "The line it runs along, [[x, y, z], ...] (m), from where it comes to where it goes."},
	"course": {"type": "text", "default": "", "blurb": "In place of `path`: the key of one of the place's `courses`, whose middle it runs down, as a wind lying along a river or a chasm."},
	"level": {"type": "number", "length": true, "min": -1000000.0, "max": 1000000.0, "default": 0.0,
		"blurb": "How high its line is where it runs down a course (m; below 0, down in a chasm)."},
	"reaches": {"type": "centimeters", "min": 0.01, "max": 10000000.0, "default": 3000.0,
		"blurb": "How far it goes each way from the place's middle where it runs down a course (m)."},
	"flat": {"type": "number", "min": 0.02, "max": 1.0, "default": 1.0,
		"blurb": "How high it is for how wide: 1 round, 0.1 lying flat on what it floats upon."},
	"glows": {"type": "fraction", "default": 1.0,
		"blurb": "How much of its length is alight at a time, the rest a dim breath of vapor: 1 all of it always; 0.2 a stretch here and there, coming and going."},
	"pulses": {"type": "fraction", "default": 0.0,
		"blurb": "How strongly light goes along it in slow pulses, as a heart sends blood: 0 steady, 1 all but dark between one and the next."},
	"wide": {"type": "centimeters", "min": 0.01, "max": 1000000.0, "default": 20.0,
		"blurb": "How far it reaches from that line (m)."},
	"strands": {"type": "whole", "min": 2, "max": 40, "default": 14, "blurb": "How many strands it is wound of."},
	"winds": {"type": "number", "min": -100.0, "max": 100.0, "default": 5.0,
		"blurb": "How many times they go round each other from one end to the other."},
	"turn": {"type": "centimeters", "length": true, "min": 0.0, "max": 1000000.0, "default": 0.0,
		"blurb": "How far along it goes in once round (m), for a slender whirl wound tight, with light going down it now and then: a see-through tube made by `strands` tails. `wide` 0.3, `turn` 2, `strands` 2. Its `winds`, `flat` and `glows` count for nothing then. 0: a loose stream, wound `winds` times."},
	"speed": {"type": "number", "length": true, "min": 0.0, "max": 1000000.0, "default": 60.0,
		"blurb": "How fast it runs (m a second)."},
	"color": {"type": "color", "default": "#8a3cff", "blurb": "Its color."},
	"heart": {"type": "color", "default": "#e6b8ff", "blurb": "Its color where it is brightest."},
	"bright": {"type": "number", "min": 0.0, "max": 8.0, "default": 1.0, "blurb": "How bright it is."},
	"during": {"type": "vec2", "default": [0.0, 1.0], "blurb": "From and to which share of the show it is there."}}},
	"default": [],
	"blurb": "Rivers of glowing vapor going by overhead or far off, like a rope of wind: seen as light, never touching anything."}

## How many pieces its length is drawn in: at least so many, and so many to each time its strands go round, up to a most.
const PIECES := 220
const PIECES_ROUND := 10
const PIECES_MOST := 3000


var _during := Vector2(0.0, 1.0)
var _mat: ShaderMaterial = null


## The streams of [param world] (a place's `world`, drawn), its courses [param courses].
static func streams(world: Dictionary, courses: Array[Courses.Line] = []) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var scale := float(world.get("scale", 0.0))
	for said: Variant in (world["streams"] if world.get("streams") is Array else []):
		if not said is Dictionary:
			continue
		var d: Dictionary = Schema.filled(said, SCHEMA["of"])
		var down := Courses.named(courses, String(d["course"]))
		if down != null:
			var far := float(d["reaches"])
			d["path"] = Array(down.line(-far, far, far / 24.0)).map(func(p: Vector2) -> Array: return [p.x, float(d["level"]), p.y])
		if (d["path"] as Array).size() > 1:
			var s := VaporStream.new()
			s._laid(d, 1.0 / (scale if scale > 0.0 else 100.0))
			out.append(s)
	return out


# (`per`: how long a true meter is in its world, m)
func _laid(d: Dictionary, per: float) -> void:
	name = "%s stream" % d["key"]
	_during = Layouts._v2(d, "during", Vector2(0.0, 1.0))
	var line := Curve3D.new()
	var pts: Array = d["path"]
	for i in pts.size():
		var p := Vector3(pts[i][0], pts[i][1], pts[i][2]) * 0.01
		var a := Vector3(pts[maxi(i - 1, 0)][0], pts[maxi(i - 1, 0)][1], pts[maxi(i - 1, 0)][2]) * 0.01
		var b := Vector3(pts[mini(i + 1, pts.size() - 1)][0], pts[mini(i + 1, pts.size() - 1)][1],
			pts[mini(i + 1, pts.size() - 1)][2]) * 0.01
		line.add_point(p, (a - b) / 6.0, (b - a) / 6.0)
	line.bake_interval = maxf(line.get_baked_length() / 2000.0, 1e-5)
	var long := line.get_baked_length()
	var wide := float(d["wide"]) * 0.01
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var ways := PackedFloat32Array()
	var uv := PackedVector2Array()
	var own := PackedColorArray()
	var index := PackedInt32Array()
	var cord := float(d["turn"]) > 0.0
	var many := int(d["strands"]) if not cord else 1
	var pieces := clampi(ceili(absf(float(d["winds"])) * PIECES_ROUND), PIECES, PIECES_MOST) if not cord else PIECES_MOST
	var fills := AABB(line.sample_baked(0.0), Vector3.ZERO)
	var at := PackedVector3Array()
	for i in pieces + 1:
		at.append(line.sample_baked(long * i / pieces, true))
		fills = fills.expand(at[i])
	for k in many:
		var r := fposmod((k + 1) * 0.6180339887, 1.0)
		var q := fposmod((k + 1) * 0.7548776662, 1.0)
		# (a few broad and faint, most of them thin and bright)
		var broad := 1.0 if k % 4 == 0 and not cord else 0.0
		var first := verts.size()
		for i in pieces + 1:
			var way := (at[mini(i + 1, pieces)] - at[maxi(i - 1, 0)]).normalized()
			for side in 2:
				verts.append(at[i])
				normals.append(way)
				ways.append_array(PackedFloat32Array([r * TAU, sqrt(q) * lerpf(0.85, 0.45, broad),
					lerpf(lerpf(0.05, 0.17, r), 0.75, broad),
					float(k)]))
				uv.append(Vector2(long * i / pieces / wide, float(side)))
				own.append(Color(float(i) / pieces, broad, q, r))
		for i in pieces:
			var a := first + i * 2
			index.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = own
	arrays[Mesh.ARRAY_CUSTOM0] = ways
	arrays[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh = m
	custom_aabb = fills.grow(wide * 2.0)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER if not cord else CORD
	_mat.set_shader_parameter("wide", wide)
	_mat.set_shader_parameter("winds", float(d["winds"]) * TAU)
	_mat.set_shader_parameter("speed", float(d["speed"]) * 0.01 / wide)
	_mat.set_shader_parameter("tint", Color.html(String(d["color"])))
	_mat.set_shader_parameter("heart", Color.html(String(d["heart"])))
	_mat.set_shader_parameter("bright", float(d["bright"]))
	_mat.set_shader_parameter("lies_flat", float(d["flat"]))
	_mat.set_shader_parameter("glows", float(d["glows"]))
	_mat.set_shader_parameter("pulses", float(d["pulses"]))
	if cord:
		_mat.set_shader_parameter("turns", float(d["wide"]) / float(d["turn"]))
		_mat.set_shader_parameter("strands", int(d["strands"]))
		_mat.set_shader_parameter("meter", per / wide)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## As it is at show time [param t], [param gone] of the show gone.
func tick(t: float, gone: float) -> void:
	visible = gone >= _during.x and gone < _during.y
	if visible:
		_mat.set_shader_parameter("clock", t)

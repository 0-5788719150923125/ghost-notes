extends RefCounted
class_name LeggedWalk

## LeggedWalk - the walk of a thing made with legs of its own: a machine on eight of them, a beast of four. Its prop says where
## each leg is hinged, bends and stands (`legs`, [constant SCHEMA], beside its parts); the walk is worked from that alone - each
## foot set down and left where it is while the body goes on over it, then lifted and put forward, the legs of either side by
## turns and each a little after the one behind it - and kept as a picture of its bones, as a figure's is
## ([LivingFigures.Gait]): the shader that moves copies about has each at its own step, as far on as it has gone, so no foot
## slides ([Movers]).
##
## What of its faces is a leg is told by where it is: within `thick` of the line from hip to knee to foot.
##
## Pure, with the engine's own picture and mesh made of it. Test: tests/world/legged_walk_unit.gd.

const POINT := {"type": "list", "length": true, "of": {"type": "number"}, "required": true}
const SCHEMA := {"type": "record",
	"blurb": "For what walks on legs of its own ([Movers]' `travel`): where they are, as the prop is made.", "fields": {
	"stride": {"type": "number", "default": 12.0, "blurb": "How far a foot is put forward at a step."},
	"lift": {"type": "number", "default": 5.0, "blurb": "How high a foot is lifted."},
	"thick": {"type": "number", "default": 2.0, "blurb": "How far from the line of a leg its faces are still the leg's."},
	"bob": {"type": "number", "default": 0.5, "blurb": "How much its body rises and falls."},
	"each": {"type": "list", "required": true,
		"blurb": "A leg each, those of one side in order from the front, then the other's.",
		"of": {"type": "record", "fields": {"hip": POINT, "knee": POINT, "foot": POINT}}}}}
const MOMENTS := 48
## How much of a step its foot is on the ground.
const STANDS := 0.62


## The walk of a thing whose faces are [param faces] ([method TieredProps.faces_of]) and whose legs are [param legs], [param unit]
## engine meters to one of its own; its foot's middle at [param pivot] (m). Null where it has none.
static func of(faces: Dictionary, legs: Variant, unit: float, pivot: Vector3) -> LivingFigures.Gait:
	if not legs is Dictionary or not Schema.problems(legs, SCHEMA, "legs").is_empty():
		return null
	var said: Dictionary = Schema.filled(legs, SCHEMA)
	var each: Array = said["each"]
	if each.is_empty():
		return null
	var rest: Array[PackedVector3Array] = []
	for leg: Dictionary in each:
		var line := PackedVector3Array()
		for k: String in ["hip", "knee", "foot"]:
			line.append(Vector3(float(leg[k][0]), float(leg[k][1]), float(leg[k][2])) * unit - pivot)
		rest.append(line)
	var out := LivingFigures.Gait.new()
	out.frames = MOMENTS
	out.rigid = true
	out.goes = float(said["stride"]) * unit / STANDS
	var image := Image.create_empty((1 + rest.size() * 2) * 3, MOMENTS, false, Image.FORMAT_RGBAF)
	for f in MOMENTS:
		var bones := bones_at(rest, float(f) / MOMENTS, float(said["stride"]) * unit, float(said["lift"]) * unit,
			float(said["bob"]) * unit)
		for b in bones.size():
			var xf := bones[b]
			for k in 3:
				image.set_pixel(b * 3 + k, f, Color(xf.basis.x[k], xf.basis.y[k], xf.basis.z[k], xf.origin[k]))
	out.image = image
	out.picture = ImageTexture.create_from_image(image)
	MadeOf.tell(out.picture, image)
	_skin(out, faces, rest, float(said["thick"]) * unit, pivot)
	return out


## Its bones [param at] of the way through a step (0 to 1), each from where it is at rest: its body, then each leg's thigh and
## shin.
static func bones_at(rest: Array[PackedVector3Array], at: float, stride: float, lift: float, bob: float) -> Array[Transform3D]:
	var body := Transform3D(Basis.IDENTITY, Vector3.UP * bob * sin(at * TAU * 2.0))
	var out: Array[Transform3D] = [body]
	var a_side := maxi(rest.size() / 2, 1)
	for k in rest.size():
		var line := rest[k]
		var foot := line[2] + step_at(phase_of(k, a_side), at, stride, lift)
		var hip := body * line[0]
		var knee := _knee(hip, foot, line)
		out.append(_turned(line[0], line[1], hip, knee))
		out.append(_turned(line[1], line[2], knee, foot))
	return out


## How far into its own step leg [param k] is as the first begins one, [param a_side] legs to a side.
static func phase_of(k: int, a_side: int) -> float:
	var row := k % a_side
	var side := k / a_side
	return fposmod(0.5 * float((row + side) % 2) + 0.06 * float(row), 1.0)


## Where a foot is from where it stands at rest, its leg [param phase] into its step as the walk is [param at]: carried back under
## the body as fast as that goes on, then up and forward.
static func step_at(phase: float, at: float, stride: float, lift: float) -> Vector3:
	var f := fposmod(at + phase, 1.0)
	if f < STANDS:
		return Vector3(0.0, 0.0, stride * (0.5 - f / STANDS))
	var u := (f - STANDS) / (1.0 - STANDS)
	return Vector3(0.0, lift * sin(PI * u), stride * (u * u * (3.0 - 2.0 * u) - 0.5))


# Where the knee of a leg at rest `line` is with its hip and its foot there: bent the way it bends.
static func _knee(hip: Vector3, foot: Vector3, line: PackedVector3Array) -> Vector3:
	var a := line[0].distance_to(line[1])
	var b := line[1].distance_to(line[2])
	var way := foot - hip
	var far := clampf(way.length(), absf(a - b) + 1e-5, (a + b) * 0.999)
	way = way.normalized()
	var on := (a * a - b * b + far * far) / (2.0 * far)
	var out := line[1] - line[0]
	out = (out - way * out.dot(way)).normalized()
	return hip + way * on + out * sqrt(maxf(a * a - on * on, 0.0))


static func _turned(from: Vector3, to: Vector3, now: Vector3, now_to: Vector3) -> Transform3D:
	var turn := Basis(Quaternion((to - from).normalized(), (now_to - now).normalized()))
	return Transform3D(turn, now - turn * from)


# Its faces as a skin: each point the bone's it is nearest, the body's where it is no leg's.
static func _skin(out: LivingFigures.Gait, faces: Dictionary, rest: Array[PackedVector3Array], thick: float,
	pivot: Vector3) -> void:
	var verts := PackedVector3Array()
	var bones := PackedFloat32Array()
	var much := PackedFloat32Array()
	var own := PackedFloat32Array()
	var index := PackedInt32Array()
	var uv := PackedVector2Array()
	var parts: PackedFloat32Array = faces["parts"]
	var colors: PackedColorArray = faces["colors"]
	var tall := 0.0
	var from: PackedVector3Array = faces["verts"]
	for t in from.size() / 3:
		# (a face is all of it one bone's)
		var mid := (from[t * 3] + from[t * 3 + 1] + from[t * 3 + 2]) / 3.0 - pivot
		var bone := 0
		var best := thick
		for k in rest.size():
			for s in 2:
				var off := Geometry3D.get_closest_point_to_segment(mid, rest[k][s], rest[k][s + 1]).distance_to(mid)
				if off < best:
					best = off
					bone = 1 + k * 2 + s
		for e in 3:
			var i := t * 3 + e
			verts.append(from[i] - pivot)
			tall = maxf(tall, from[i].y - pivot.y)
			bones.append_array(PackedFloat32Array([float(bone), 0.0, 0.0, 0.0]))
			much.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
			own.append_array(PackedFloat32Array([colors[i].r, colors[i].g, colors[i].b, colors[i].a]))
			uv.append(Vector2(parts[i], 0.0))
			index.append(i)
	out.tall = maxf(tall, 1e-4)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = faces["normals"]
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_CUSTOM0] = own
	arrays[Mesh.ARRAY_CUSTOM1] = bones
	arrays[Mesh.ARRAY_CUSTOM2] = much
	arrays[Mesh.ARRAY_INDEX] = index
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT \
		| Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
	out.mesh = ArrayMesh.new()
	out.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	out.surface = [Mesh.PRIMITIVE_TRIANGLES, arrays, flags]
	MadeOf.tell(out.mesh, out.surface)

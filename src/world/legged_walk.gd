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
	"strays": {"type": "number", "min": 0.0, "max": 0.3, "default": 0.08,
		"blurb": "How unlike one step is to the next, as a share of `stride`: where a foot comes down, how high it goes, how the body leans."},
	"each": {"type": "list", "required": true,
		"blurb": "A leg each, those of one side in order from the front, then the other's.",
		"of": {"type": "record", "fields": {"hip": POINT, "knee": POINT, "foot": POINT}}}}}
const MOMENTS := 48
## How many steps its walk is kept for before it comes round, no two of them alike.
const ROUNDS := 5
## How much of a step its foot is on the ground.
const STANDS := 0.68
## How far its body leans at the most for each 0.1 of `strays` (radians).
const LEANS := 0.02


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
	out.frames = MOMENTS * ROUNDS
	out.rigid = true
	out.goes = float(said["stride"]) * unit / STANDS * ROUNDS
	var image := Image.create_empty((1 + rest.size() * 2) * 3, out.frames, false, Image.FORMAT_RGBAF)
	for f in out.frames:
		var bones := bones_at(rest, float(f) / MOMENTS, float(said["stride"]) * unit, float(said["lift"]) * unit,
			float(said["bob"]) * unit, float(said["strays"]))
		for b in bones.size():
			var xf := bones[b]
			for k in 3:
				image.set_pixel(b * 3 + k, f, Color(xf.basis.x[k], xf.basis.y[k], xf.basis.z[k], xf.origin[k]))
	out.image = image
	out.picture = ImageTexture.create_from_image(image)
	MadeOf.tell(out.picture, image)
	_skin(out, faces, rest, float(said["thick"]) * unit, pivot)
	return out


## Its bones [param at] steps into its walk (0 to [constant ROUNDS]), each from where it is at rest: its body, then each leg's
## thigh and shin, every step [param strays] unlike the last.
static func bones_at(rest: Array[PackedVector3Array], at: float, stride: float, lift: float, bob: float,
	strays := 0.0) -> Array[Transform3D]:
	var slow := at / ROUNDS * TAU
	var lean := strays * 10.0 * LEANS
	var body := Transform3D(Basis.from_euler(Vector3(lean * 0.7 * sin(slow * 2.0 + 1.1), lean * 0.6 * sin(slow + 2.3),
		lean * sin(slow * 3.0))), Vector3(stride * strays * 0.5 * sin(slow + 0.4), bob * (sin(at * TAU * 2.0) * 0.6
		+ strays * 6.0 * sin(slow * 2.0 + 4.0)), 0.0))
	var out: Array[Transform3D] = [body]
	var a_side := maxi(rest.size() / 2, 1)
	for k in rest.size():
		var line := rest[k]
		var foot := line[2] + step_at(phase_of(k, a_side), at, stride, lift * (1.0 + strays * 3.0 * _any(k, at
			+ phase_of(k, a_side), 2))) + stray_at(k, phase_of(k, a_side), at, stride * strays)
		var hip := body * line[0]
		var knee := _knee(hip, foot, line)
		out.append(_turned(line[0], line[1], hip, knee))
		out.append(_turned(line[1], line[2], knee, foot))
	return out


## How far into its own step leg [param k] is as the first begins one, [param a_side] legs to a side.
static func phase_of(k: int, a_side: int) -> float:
	var row := k % a_side
	var side := k / a_side
	return fposmod(0.5 * float((row + side) % 2) + 0.09 * float(row), 1.0)


## Where a foot is from where it stands at rest, its leg [param phase] into its step as the walk is [param at]: carried back under
## the body as fast as that goes on, then up and forward, leaving the ground and meeting it at the ground's own pace.
static func step_at(phase: float, at: float, stride: float, lift: float) -> Vector3:
	var f := fposmod(at + phase, 1.0)
	if f < STANDS:
		return Vector3(0.0, 0.0, stride * (0.5 - f / STANDS))
	var u := (f - STANDS) / (1.0 - STANDS)
	var pace := -(1.0 - STANDS) / STANDS
	var on := u * u * (3.0 - 2.0 * u) - 0.5 + pace * u * (1.0 - u) * (1.0 - 2.0 * u)
	return Vector3(0.0, lift * 16.0 * u * u * (1.0 - u) * (1.0 - u), stride * on)


## ...and how far from there leg [param k] has set it down this time, [param most] at the most: held while it stands, and come to
## the next time's as it is lifted.
static func stray_at(k: int, phase: float, at: float, most: float) -> Vector3:
	var f := fposmod(at + phase, 1.0)
	var here := Vector3(_any(k, at + phase, 0), 0.0, _any(k, at + phase, 1))
	if f < STANDS:
		return here * most
	return here.lerp(Vector3(_any(k, at + phase + 1.0, 0), 0.0, _any(k, at + phase + 1.0, 1)),
		smoothstep(STANDS, 1.0, f)) * most


# A number from -1 to 1 for the step leg `k` is in at `at`, the same each time its walk comes round.
static func _any(k: int, at: float, which: int) -> float:
	return float(hash(Vector3i(k, posmod(floori(at), ROUNDS), which)) % 2001) / 1000.0 - 1.0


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
				# (a thigh from a little out of its hip: what it is hinged on is the body's)
				var top := rest[k][0].lerp(rest[k][1], 0.2) if s == 0 else rest[k][1]
				var off := Geometry3D.get_closest_point_to_segment(mid, top, rest[k][s + 1]).distance_to(mid)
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

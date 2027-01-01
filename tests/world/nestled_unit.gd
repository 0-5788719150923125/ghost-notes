extends "res://tests/unit_ok_case.gd"

## A unit of its folder's. [Nestled]: things that stood through each other grown round each other, the tallest as it was; what
## stays as it stands is grown round; a small thing stands among another's branches where a box would not let it.

const TALL := 0.05


func _init() -> void:
	var faces := {"post": _faces([[Vector3(0.006, TALL, 0.006), Vector3(0, TALL * 0.5, 0)]]),
		"table": _faces([[Vector3(0.006, TALL, 0.006), Vector3(0, TALL * 0.5, 0)],
			[Vector3(TALL, 0.004, TALL), Vector3(0, TALL, 0)]])}
	_of_a_bank(faces)
	_of_what_stays(faces)
	_of_what_is_under(faces)
	_of_what_is_inside()
	quit(1 if _fails > 0 else 0)


func _faces(boxes: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for b: Array in boxes:
		var m := BoxMesh.new()
		m.size = b[0]
		var a := m.get_mesh_arrays()
		for i in a[Mesh.ARRAY_INDEX] as PackedInt32Array:
			out.append((a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i] + (b[1] as Vector3))
	return out


func _copies(at: Array) -> InstancedProps.Copies:
	var out := InstancedProps.Copies.new()
	for a: Array in at:
		out.add(Transform3D(Basis.from_scale(Vector3.ONE * float(a[1])), a[0]))
	return out


# How many pairs of copies pass through each other.
func _through(by: Dictionary, faces: Dictionary, and_of: Dictionary = {}) -> int:
	var all: Array[Nestled.Stood] = []
	for of: Dictionary in [by, and_of]:
		for vk: String in of:
			var shape := Nestled.Shape.of(faces[vk], 1.3)
			for xf in (of[vk] as InstancedProps.Copies).xforms:
				all.append(Nestled.Stood.new(shape, xf))
	var out := 0
	for i in all.size():
		for j in i:
			out += int(Nestled.meet(all[i], all[j]))
	return out


func _of_a_bank(faces: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var at: Array = [[Vector3(0.1, 0, 0.1), 1.3]]
	for i in 40:
		at.append([Vector3(r.randf() * 0.2, 0, r.randf() * 0.2), r.randf_range(0.5, 1.0)])
	var was := {"table": _copies(at)}
	_ok(_through(was, faces) > 10, "as laid, many pass through each other (control)")
	var got := Nestled.settled({"bank": was}, [], faces)
	var now: InstancedProps.Copies = got["bank"]["table"]
	_ok(_through(got["bank"], faces) == 0, "grown round each other, none does (%d)" % _through(got["bank"], faces))
	_ok(now.count() > 25, "and most of them stand (%d of 41)" % now.count())
	_ok(now.xforms[0] == was["table"].xforms[0], "the tallest as it was")
	_ok(var_to_bytes(now.xforms) == var_to_bytes((Nestled.settled({"bank": was}, [], faces)["bank"]["table"]
		as InstancedProps.Copies).xforms), "the same each time")


func _of_what_stays(faces: Dictionary) -> void:
	var rock := {"post": _copies([[Vector3.ZERO, 0.6]])}
	var big := {"table": _copies([[Vector3(0.002, 0, 0), 1.0]])}
	var got := Nestled.settled({"bank": big}, [rock], faces)
	_ok(_through(big, faces, rock) == 1 and _through(got["bank"], faces, rock) == 0,
		"what stays as it stands is grown round, by what is larger too")
	var high := Nestled.settled({"bank": big}, [rock], faces, func(at: Vector3) -> float: return at.x * 0.5)
	var xf: Transform3D = (high["bank"]["table"] as InstancedProps.Copies).xforms[0]
	_ok(is_equal_approx(xf.origin.y, (xf.origin.x - 0.002) * 0.5), "drawn aside, one stands on the ground it came to")


func _of_what_is_under(faces: Dictionary) -> void:
	var by := {"table": _copies([[Vector3.ZERO, 1.0]]), "post": _copies([[Vector3(0.015, 0, 0.015), 0.5]])}
	var got := Nestled.settled({"bank": by}, [], faces)
	_ok((got["bank"]["post"] as InstancedProps.Copies).xforms[0] == (by["post"] as InstancedProps.Copies).xforms[0],
		"what stands clear under another is left where it is")


func _of_what_is_inside() -> void:
	var walls: Array = [[Vector3(TALL, 0.002, TALL), Vector3(0, TALL, 0)]]
	for s: float in [-0.5, 0.5]:
		walls.append([Vector3(0.002, TALL, TALL), Vector3(TALL * s, TALL * 0.5, 0)])
		walls.append([Vector3(TALL, TALL, 0.002), Vector3(0, TALL * 0.5, TALL * s)])
	var faces := {"hood": _faces(walls)}
	var by := {"hood": _copies([[Vector3.ZERO, 1.0], [Vector3.ZERO, 0.5]])}
	_ok(_through(by, faces) == 1, "one shut in whole by another has not its room, their faces never touching")
	_ok(_through(Nestled.settled({"bank": by}, [], faces)["bank"], faces) == 0, "...and comes out from under it, or is left out")

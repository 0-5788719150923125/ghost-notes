extends RefCounted
class_name FaceLaid

## FaceLaid - a thing's face where it lies in the world ([method of], a [PropRig]'s): its middle, its axes (x across, y up, z out
## of it) and its size, and the way between a point of the picture on it and a point in the world. What a camera that looks at a
## screen, a sheet or a sign aims by.
##
## Pure but for [method of], which reads where the thing stands. Test: tests/format/browsing_unit.gd.

var xf := Transform3D.IDENTITY
var size := Vector2.ONE          # meters


func _init(at := Transform3D.IDENTITY, of_size := Vector2.ONE) -> void:
	xf = at
	size = of_size


## Face [param face] of [param rig], as it lies in [param root]: null where the thing has no such face.
static func of(rig: PropRig, face: String, root: Node3D) -> FaceLaid:
	if rig == null or rig.face_part(face) == null:
		return null
	var stands := rig.node.transform
	if rig.node.is_inside_tree() and root.is_inside_tree():
		stands = root.global_transform.affine_inverse() * rig.node.global_transform
	var at := stands * rig.face_xf(face)
	at.basis = at.basis.orthonormalized()
	return FaceLaid.new(at, rig.face_size(face))


## Point [param p] of a picture [param of] big laid over the face (from its top left), in the world.
func point(p: Vector2, of_size: Vector2) -> Vector3:
	return xf * Vector3((p.x / of_size.x - 0.5) * size.x, (0.5 - p.y / of_size.y) * size.y, 0.0)


## ...and back: where [param at], a point in the world, falls on that picture, met square on.
func pixel(at: Vector3, of_size: Vector2) -> Vector2:
	var l := xf.affine_inverse() * at
	return Vector2(l.x / size.x + 0.5, 0.5 - l.y / size.y) * of_size


## Its plane, facing out of it.
func plane() -> Plane:
	return Plane(xf.basis.z, xf.origin)


## Which way its foot points, turned about the world's up (degrees): the way the thing lies.
func heading() -> float:
	var foot := -xf.basis.y
	return rad_to_deg(atan2(foot.x, foot.z))

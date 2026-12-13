extends RefCounted
class_name Reach

## Reach - a chain of hinges and slides solved for where its tip should be: a monitor's arm, a lamp's, a crane's. Pure: the chain
## is numbers ([method PropRig.chain] reads one off a built prop), and what comes back is each joint's value as the prop is fed
## it.
##
## A joint is `{slide: bool, at: Vector3, axis: Vector3, range: Vector2}`, base first, in the thing's own space as it stands with
## every joint at nought (meters): a hinge turns about `axis` through `at`, its value degrees; a slide moves by `axis` for each
## one of its value, so the axis carries its size. Each rides on the ones before it.
##
## The pose it starts from decides which way the chain bends: of the many that reach, the one found is the one nearest it.
##
## Test: tests/geometry/reach_unit.gd.

## How near the tip must end to where it should be (m).
const NEAR := 0.002


## The values that bring [param tip] (on the last joint) to [param to], each within its range, from the pose [param start]; empty
## where the chain cannot bring it within [constant NEAR] in [param passes] from the tip to the base.
static func solved(joints: Array, tip: Vector3, to: Vector3, start: PackedFloat32Array, passes := 32) -> PackedFloat32Array:
	var values := _bent(joints, tip, to, start, passes)
	return values if ((_frames(joints, values)[joints.size()]) * tip).distance_to(to) <= NEAR else PackedFloat32Array()


## The values of a chain whose first joints are already posed at [param held], the ones past them turned so [param tip] is as
## near [param to] as they bring it: a wrist past an arm. The first past [param held] is tried from each quarter of its turn
## until one brings the tip within [constant NEAR] (a joint can stop at the end of its range facing the wrong way), the rest from
## nought; the nearest is kept.
static func turned(joints: Array, tip: Vector3, to: Vector3, held: PackedFloat32Array, passes := 32) -> PackedFloat32Array:
	var still := joints.duplicate()
	var start := held.duplicate()
	start.resize(joints.size())
	for i in held.size():
		still[i] = (joints[i] as Dictionary).merged({"range": Vector2(held[i], held[i])}, true)
	var best := PackedFloat32Array()
	var off := INF
	for quarter: float in [0.0, 90.0, -90.0, 180.0]:
		if held.size() < joints.size() and not bool(joints[held.size()]["slide"]):
			start[held.size()] = quarter
		var values := _bent(still, tip, to, start, passes)
		var miss := (_frames(still, values)[joints.size()] * tip).distance_to(to)
		if miss < off:
			off = miss
			best = values
		if off <= NEAR:
			break
	return best


## Each joint's place posed at [param values], then the tip's: the chain as a line.
static func points(joints: Array, tip: Vector3, values: PackedFloat32Array) -> PackedVector3Array:
	var frames := _frames(joints, values)
	var out := PackedVector3Array()
	for i in joints.size():
		out.append((frames[i + 1] as Transform3D) * (joints[i]["at"] as Vector3))
	out.append((frames[joints.size()] as Transform3D) * tip)
	return out


## The chain bent from [param start] to bring its tip as near [param to] as [param passes] do: each joint in turn, the last first,
## takes the value that brings it nearest by itself, held to its range.
static func _bent(joints: Array, tip: Vector3, to: Vector3, start: PackedFloat32Array, passes: int) -> PackedFloat32Array:
	var n := joints.size()
	var values := PackedFloat32Array()
	values.resize(n)
	for i in n:
		var span: Vector2 = joints[i]["range"]
		values[i] = clampf(start[i] if i < start.size() else 0.0, span.x, span.y)
	for _pass in passes:
		var frames := _frames(joints, values)
		var at: Vector3 = frames[n] * tip
		if at.distance_to(to) <= NEAR * 0.5:
			break
		for k in n:
			var i := n - 1 - k
			var j: Dictionary = joints[i]
			var span: Vector2 = j["range"]
			if span.x == span.y:
				continue
			var base := frames[i]
			var axis: Vector3 = base.basis * (j["axis"] as Vector3)
			var was := values[i]
			if bool(j["slide"]):
				values[i] = clampf(was + (to - at).dot(axis) / maxf(axis.length_squared(), 1.0e-12), span.x, span.y)
				at += axis * (values[i] - was)
				continue
			var pivot: Vector3 = base * (j["at"] as Vector3)
			var a := (at - pivot).slide(axis)
			var b := (to - pivot).slide(axis)
			if a.length_squared() < 1.0e-8 or b.length_squared() < 1.0e-8:
				continue
			values[i] = _held(was + rad_to_deg(a.signed_angle_to(b, axis)), span)
			at = pivot + (at - pivot).rotated(axis, deg_to_rad(values[i] - was))
	return values


## The space each joint stands in, posed, base first, and last the one the tip is in.
static func _frames(joints: Array, values: PackedFloat32Array) -> Array[Transform3D]:
	var xf := Transform3D.IDENTITY
	var out: Array[Transform3D] = [xf]
	for i in joints.size():
		var j: Dictionary = joints[i]
		var axis: Vector3 = j["axis"]
		if bool(j["slide"]):
			xf = xf * Transform3D(Basis.IDENTITY, axis * values[i])
		else:
			var b := Basis(axis, deg_to_rad(values[i]))
			var at: Vector3 = j["at"]
			xf = xf * Transform3D(b, at - b * at)
		out.append(xf)
	return out


## Angle [param a] as the same turn inside [param span], else the nearer of its ends.
static func _held(a: float, span: Vector2) -> float:
	for turn: float in [0.0, -360.0, 360.0]:
		if a + turn >= span.x and a + turn <= span.y:
			return a + turn
	var w := wrapf(a, -180.0, 180.0)
	return span.x if absf(angle_difference(deg_to_rad(w), deg_to_rad(span.x))) \
		< absf(angle_difference(deg_to_rad(w), deg_to_rad(span.y))) else span.y

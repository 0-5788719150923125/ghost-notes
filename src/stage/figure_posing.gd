extends RefCounted
class_name FigurePosing

## FigurePosing - a 3D figure posed by where its joints go, never by angles (next/figures_3d.md): what dragging one joint does to
## every joint's turn, for a person in the figure's view ([FigureViewer]) as for an agent asking for a place.
##   - A JOINT DRAGGED TURNS THE ONE IT HANGS FROM ([method aimed]), so the bone between them points where it went: the elbow
##     swings the upper arm, the head's tip turns the head, a fingertip its last knuckle.
##   - A HAND OR A FOOT DRAGGED IS REACHED FOR ([method reached]): the two bones above it bent so it gets there (never longer than
##     they are), its elbow or knee bending the way it bent before, the hand or foot itself kept turned as it was.
##   - A TWIST turns a joint about its own bone ([method twisted]).
##   - Any of it MIRRORED onto the other side ([method mirrored]).
## Turns are as [method FigureBody.frames] takes them: each joint's from rest, about its own place, in its parent's frame - every
## rest frame the figure's own axes, so a turn is the same on any body of the class.
##
## Pure. Test: tests/stage/figure_posing_unit.gd.

## The joints a drag reaches for rather than turns (each has two bones above it).
const REACHED := ["hand_l", "hand_r", "foot_l", "foot_r"]


## [param turns] with the joint [param j] hangs from turned so [param j] (a joint or a tip) lies toward [param target]
## (centimeters, the figure's own space at its place): a new Dictionary. The joint at the top of the body, with none above it, is
## left as it is (it is moved, [FigureViewer]).
static func aimed(rest: Dictionary, turns: Dictionary, j: String, target: Vector3) -> Dictionary:
	var up := j.trim_suffix("_tip") if j.ends_with("_tip") else FigureBody.parent_in(j, rest)
	if up.is_empty() or not rest.has(up):
		return turns
	var f := FigureBody.frames(rest, turns)
	if not f.has(j) or not f.has(up):
		return turns
	var pf: Transform3D = f[up]
	var now: Vector3 = (f[j] as Transform3D).origin - pf.origin
	var want := target - pf.origin
	if now.length() < 0.001 or want.length() < 0.001:
		return turns
	var swing := Quaternion(now.normalized(), want.normalized()) if now.normalized().dot(want.normalized()) > -0.9999 \
		else Quaternion(_across(now), PI)
	var g := swing * pf.basis.get_rotation_quaternion()
	var out := turns.duplicate()
	out[up] = (_global(f, rest, FigureBody.parent_in(up, rest)).inverse() * g).normalized()
	return out


## [param turns] with hand or foot [param end] reached to [param target] (centimeters, the figure's own space at its place): the
## two bones above it bent so it gets there, its elbow or knee toward where it pointed before (where it was straight, the way its
## upper joint's `bend` says), [param end] kept turned in the world as it was. A new Dictionary; one that is no end of two bones
## is left as it is.
static func reached(rest: Dictionary, turns: Dictionary, end: String, target: Vector3) -> Dictionary:
	var mid := FigureBody.parent_in(end, rest)
	var top := FigureBody.parent_in(mid, rest)
	var body := FigureBody.parent_in(top, rest)
	if mid.is_empty() or top.is_empty() or body.is_empty():
		return turns
	var f := FigureBody.frames(rest, turns)
	var at_top: Vector3 = (f[top] as Transform3D).origin
	var at_mid: Vector3 = (f[mid] as Transform3D).origin
	var at_end: Vector3 = (f[end] as Transform3D).origin
	var rest_bend := FigureBody.v3(FigureBody.joint(top, "bend"), Vector3(0, 0, -1))
	# the way it bends now: its middle joint off the line from the top to the end
	var line := at_end - at_top
	var off := at_mid - at_top
	var pole := off - line.normalized() * off.dot(line.normalized()) if line.length() > 0.001 else Vector3.ZERO
	if pole.length() < 0.05:
		pole = (f[top] as Transform3D).basis * rest_bend
	pole = pole.normalized()
	var a := (rest[top] as Vector3).distance_to(rest[mid])
	var b := (rest[mid] as Vector3).distance_to(rest[end])
	var got := FigureBody.bend(at_top, target, a, b, pole)
	var knee: Vector3 = got[0]
	var tip: Vector3 = got[1]
	var g_top := FigureBody.aim((rest[mid] as Vector3) - rest[top], rest_bend, knee - at_top, pole)
	var g_mid := FigureBody.aim((rest[end] as Vector3) - rest[mid], rest_bend, tip - knee, pole)
	var g_end: Basis = (f[end] as Transform3D).basis
	var out := turns.duplicate()
	out[top] = (_global(f, rest, body).inverse() * g_top.get_rotation_quaternion()).normalized()
	out[mid] = (g_top.get_rotation_quaternion().inverse() * g_mid.get_rotation_quaternion()).normalized()
	out[end] = (g_mid.get_rotation_quaternion().inverse() * g_end.get_rotation_quaternion()).normalized()
	return out


## [param turns] with joint [param j] turned [param degrees] about its own bone (toward the joint after it): a new Dictionary.
static func twisted(rest: Dictionary, turns: Dictionary, j: String, degrees: float) -> Dictionary:
	var nxt := FigureBody.next_in(j, rest)
	var to: Vector3 = rest.get(nxt, rest.get(j + "_tip", Vector3.ZERO))
	if not rest.has(j) or to == Vector3.ZERO:
		return turns
	var axis := (to - (rest[j] as Vector3)).normalized()
	if axis.length() < 0.5:
		return turns
	var out := turns.duplicate()
	out[j] = ((turns.get(j, Quaternion.IDENTITY) as Quaternion) * Quaternion(axis, deg_to_rad(degrees))).normalized()
	return out


## [param turns] with every joint on side [param from] (`l` or `r`) turned on the other side as its mirror: a new Dictionary.
## The middle of the body (the hips, spine, head) is left as it is.
static func mirrored(turns: Dictionary, from := "l") -> Dictionary:
	var out := turns.duplicate()
	for j: Variant in turns:
		var name := String(j)
		var other := FigureBody.mirrored(name)
		if other == name or not _on_side(name, from):
			continue
		out[other] = mirror_of(turns[j])
	for j: Variant in turns.keys():
		var other := FigureBody.mirrored(String(j))
		if other != String(j) and _on_side(other, from) and not turns.has(other):
			out.erase(j)
	return out


## Turn [param q] seen in a mirror across the body's middle: the same turn about x, the other way about y and z.
static func mirror_of(q: Quaternion) -> Quaternion:
	return Quaternion(q.x, -q.y, -q.z, q.w)


# Joint [param j]'s turn in the world ([param f], [method FigureBody.frames]); none for the top of the body.
static func _global(f: Dictionary, rest: Dictionary, j: String) -> Quaternion:
	if j.is_empty() or not f.has(j):
		return Quaternion.IDENTITY
	return (f[j] as Transform3D).basis.get_rotation_quaternion()


static func _on_side(j: String, side: String) -> bool:
	return j.ends_with("_" + side) or j.contains("_%s_" % side)


static func _across(v: Vector3) -> Vector3:
	return v.cross(Vector3.UP).normalized() if absf(v.normalized().y) < 0.9 else v.cross(Vector3.RIGHT).normalized()

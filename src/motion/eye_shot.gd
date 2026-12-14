extends RefCounted
class_name EyeShot

## EyeShot - a camera's shot of a top: where the eye is, what it looks at (meters), its lens (degrees, the frame's short side:
## [method Cameras.lens]) and how much of a miniature it is (0 sharp throughout, 1 the most: [MiniatureSheet]).
##
## Pure. Test: tests/world/filmed_top_unit.gd.

var eye := Vector3.ZERO
var at := Vector3.ZERO
var fov := 0.0
var mini := 0.0


static func of(e: Vector3, a: Vector3, f: float, m := 0.0) -> EyeShot:
	var s := EyeShot.new()
	s.eye = e
	s.at = a
	s.fov = f
	s.mini = m
	return s


## A camera at [param cam] with [param lens]: what it looks at is where its middle falls on the ground, or a meter off where it
## looks level or up.
static func through(cam: Transform3D, lens: float, m := 0.0) -> EyeShot:
	var fwd := -cam.basis.z
	var far := -cam.origin.y / fwd.y if fwd.y < -0.01 else 1.0
	return EyeShot.of(cam.origin, cam.origin + fwd * far, lens, m)


func copy() -> EyeShot:
	return EyeShot.of(eye, at, fov, mini)


func transform() -> Transform3D:
	return Cameras.transform_at(eye, at)


## Toward [param b] by [param w], round [param center] ([method Cameras.blend_eye]).
func toward(b: EyeShot, w: float, center: Vector3) -> EyeShot:
	if w <= 0.0:
		return self
	if w >= 1.0:
		return b
	return EyeShot.of(Cameras.blend_eye(eye, b.eye, w, center), at.lerp(b.at, w), lerpf(fov, b.fov, w), lerpf(mini, b.mini, w))


## Looking down far enough that the top of a landscape frame is [param below] degrees under the horizon.
func under_horizon(below: float) -> EyeShot:
	var need := deg_to_rad(fov * 0.5 + below)
	var flat := Vector2(at.x - eye.x, at.z - eye.z)
	var drop := eye.y - at.y
	if drop <= 0.0 or flat.length() < 0.001 or atan2(drop, flat.length()) >= need:
		return self
	var p := Vector2(eye.x, eye.z) + flat.normalized() * (drop / tan(need))
	return EyeShot.of(eye, Vector3(p.x, at.y, p.y), fov, mini)


## As a frame [param aspect] wide for its height sees it: in one taller than landscape, turned down until its top edge is where a
## landscape frame's is, so what it gains in height is the top and what is in front of it, never more of the room past it.
func kept_top(aspect: float) -> EyeShot:
	var drop := atan(Cameras.lens(fov, aspect).y) - atan(Cameras.lens(fov).y)
	var ahead := at - eye
	var right := ahead.cross(Vector3.UP)
	if drop < 1e-4 or right.length() < 1e-4 * ahead.length():
		return self
	return EyeShot.of(eye, eye + ahead.rotated(right.normalized(), -drop), fov, mini)


## Where on the ground the bottom of the frame falls; INF where it never does.
func foot(aspect: float) -> Vector2:
	var d := transform().basis * Vector3(0.0, -Cameras.lens(fov, aspect).y, -1.0)
	if d.y >= -1e-4:
		return Vector2(INF, INF)
	var p := eye + d * (-eye.y / d.y)
	return Vector2(p.x, p.z)

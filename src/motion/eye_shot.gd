extends RefCounted
class_name EyeShot

## EyeShot - a camera's shot of a top: where the eye is, what it looks at (meters), its lens (degrees, the frame's short side:
## [method Cameras.lens]) and how much of a miniature it is (0 sharp throughout, 1 the most: [MiniatureSheet]).
##
## WHAT A CAMERA WANTS ([EyeShot.Want]) IS LAID OVER THE SHOT IT RESTS ON ([method laid]): each eased in from its start and out
## from its end, the last listed over the others, as far as its weight. It remembers nothing, so a seek, a render and the live
## show see one shot at one moment.
##
## Pure. Test: tests/world/filmed_top_unit.gd, tests/world/attention_unit.gd.

var eye := Vector3.ZERO
var at := Vector3.ZERO
var fov := 0.0
var mini := 0.0
## How much of the Look's bokeh it has ([CameraProfile]): 0, all of it is sharp however far off.
var bokeh := 1.0
## How far off all is sharp whatever the Look says, its bokeh whole at twice that (m); 0, as the Look says.
var sharp := 0.0
## Which way is up for it.
var up := Vector3.UP
## How far its frame is turned about the way it looks (radians): PI, upside down. Kept apart from [member up], so a shot turning
## over goes through every angle between.
var roll := 0.0
## The light it carries with it ([Passes]' `lamp`), its color times how bright: black, none.
var lamp := Color.BLACK
## Whether its whole way was led round what stands ahead of time ([Passes]' `spiral`): nothing puts it aside as it goes.
var cleared := false
## Where its camera would be were the ground it goes over level, for a shot over a [Ribbon] (a Transform3D; null: it is where it
## is).
var level: Variant = null


## A moment a camera wants: from when to when, how long it eases either way, how far it goes (1 all the way), and its shot: one
## that holds still, or [member frame] (the want, the moment) -> [EyeShot], one that moves.
class Want:
	var t0 := 0.0
	var t1 := 0.0
	var ease := Cameras.EASE
	var weight := 1.0
	var still: EyeShot = null
	var frame := Callable()


	func framed(t: float) -> EyeShot:
		return frame.call(self, t) if frame.is_valid() else still


	## How much of it there is at [param t].
	func by(t: float) -> float:
		return Hands.smooth(clampf((t - t0) / ease, 0.0, 1.0)) * (1.0 - Hands.smooth(clampf((t - t1) / ease, 0.0, 1.0))) * weight


## The shot at [param t]: [param out] with each of [param wants] laid over it, round [param center].
static func laid(out: EyeShot, wants: Array, t: float, center: Vector3) -> EyeShot:
	for w: Want in wants:
		var by := w.by(t)
		if by > 0.0:
			out = out.toward(w.framed(t), by, center)
	return out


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
	var s := EyeShot.of(eye, at, fov, mini)
	s.up = up
	s.roll = roll
	s.bokeh = bokeh
	s.sharp = sharp
	s.level = level
	return s


func transform() -> Transform3D:
	var xf := Cameras.transform_at(eye, at, up)
	if roll != 0.0:
		xf.basis = xf.basis * Basis(Vector3.BACK, roll)
	return xf


## Toward [param b] by [param w], round [param center] ([method Cameras.blend_eye]).
func toward(b: EyeShot, w: float, center: Vector3) -> EyeShot:
	if w <= 0.0:
		return self
	if w >= 1.0:
		return b
	var s := EyeShot.of(Cameras.blend_eye(eye, b.eye, w, center), at.lerp(b.at, w), lerpf(fov, b.fov, w), lerpf(mini, b.mini, w))
	s.up = up if up == b.up else up.slerp(b.up, w) if absf(up.dot(b.up)) < 0.999 else up.lerp(b.up, w).normalized()
	s.roll = lerpf(roll, b.roll, w)
	s.bokeh = lerpf(bokeh, b.bokeh, w)
	s.sharp = lerpf(sharp, b.sharp, w)
	return s


## Looking down far enough that the top of a landscape frame is [param below] degrees under the horizon.
func under_horizon(below: float) -> EyeShot:
	var need := deg_to_rad(fov * 0.5 + below)
	var flat := Vector2(at.x - eye.x, at.z - eye.z)
	var drop := eye.y - at.y
	if drop <= 0.0 or flat.length() < 0.001 or atan2(drop, flat.length()) >= need:
		return self
	var p := Vector2(eye.x, eye.z) + flat.normalized() * (drop / tan(need))
	var out := EyeShot.of(eye, Vector3(p.x, at.y, p.y), fov, mini)
	out.roll = roll
	out.bokeh = bokeh
	out.sharp = sharp
	return out


## As a frame [param aspect] wide for its height sees it: in one taller than landscape, turned down until its top edge is where a
## landscape frame's is, so what it gains in height is the top and what is in front of it, never more of the room past it. A frame
## turned over ([member roll]) is turned the other way, toward what is at its own top.
func kept_top(aspect: float) -> EyeShot:
	var drop := atan(Cameras.lens(fov, aspect).y) - atan(Cameras.lens(fov).y)
	var ahead := at - eye
	var right := ahead.cross(Vector3.UP)
	if drop < 1e-4 or right.length() < 1e-4 * ahead.length():
		return self
	var out := EyeShot.of(eye, eye + ahead.rotated(right.normalized(), -drop * cos(roll)), fov, mini)
	out.roll = roll
	out.bokeh = bokeh
	out.sharp = sharp
	return out


## Where on the ground the bottom of the frame falls; INF where it never does.
func foot(aspect: float) -> Vector2:
	var d := transform().basis * Vector3(0.0, -Cameras.lens(fov, aspect).y, -1.0)
	if d.y >= -1e-4:
		return Vector2(INF, INF)
	var p := eye + d * (-eye.y / d.y)
	return Vector2(p.x, p.z)

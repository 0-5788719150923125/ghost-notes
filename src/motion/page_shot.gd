extends RefCounted
class_name PageShot

## PageShot - what a page's owner hands the page camera each frame ([PageCameraPart], asked `page_shot`): the wide look and the
## close one in the world, how close it is between them, which page is up and what the moment makes of the camera's motion. A
## book's framing, the desk and the tablet each fill one; the camera moves by it. Typed, filled in place every frame. [method fit]
## works out a look that holds a page or a spread in the frame it is shown in.

## The eye it places.
var eye: Camera3D = null
## How close it is: 0 the wide look, 1 the close one.
var k := 0.0
## Where each look aims (the world), how far it stands (meters) and how steeply it looks down (degrees above the page).
var wide_aim := Vector3.ZERO
var close_aim := Vector3.ZERO
var wide_dist := 1.0
var close_dist := 1.0
var wide_pitch := 70.0
var close_pitch := 70.0
## The page up, whose own set-up it is seen from, and how much of that set-up (0 square on).
var page := 0
var setup := 1.0
## How much of the wander and the breath (0 still): a closed cover is seen still.
var calm := 1.0
## A turn of its own the spring follows (degrees: a book of frames' walk from shot to shot), and one it is seen from that no
## spring follows (degrees: a tablet turning to landscape, the way its screen lies on the desk).
var turn := 0.0
var heading := 0.0
## The clock it is at (a jump of more than a second is a cut) and the one its wander is read at (held through a still).
var now := 0.0
var wander_at := 0.0
## What the moment makes of the camera's pace: under 1 quicker (a new page, a still), over 1 slower.
var pace := 1.0


## Where a look aims and how far it stands ([method fit]).
class Fit:
	extends RefCounted
	var aim := Vector3.ZERO
	var dist := 1.0


## The look from [param pitch] degrees over the page, square on, that holds every point of [param pts] in the frame at
## [param fill] of it on the side that binds, the rest centered: its aim and distance. [param half] is the lens's spread
## (tangents across and up, [method Cameras.lens]), so a portrait frame fits the points' width and a landscape one their
## height wherever that binds. Perspective is measured, not assumed: the nearer edge of a page looks larger than its far one.
static func fit(pts: PackedVector3Array, pitch: float, half: Vector2, fill: float) -> Fit:
	var out := Fit.new()
	if pts.is_empty():
		return out
	var p := deg_to_rad(pitch)
	var back := Vector3(0.0, sin(p), cos(p))
	var right := Vector3.RIGHT
	var up := back.cross(right)
	var lo := pts[0]
	var hi := pts[0]
	for q in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	out.aim = (lo + hi) * 0.5
	out.dist = maxf((hi - lo).length() / maxf(2.0 * minf(half.x, half.y) * fill, 1e-4), 1e-3)
	for _i in FIT_STEPS:
		var eye := out.aim + back * out.dist
		var a := Vector2(INF, INF)
		var b := Vector2(-INF, -INF)
		for q in pts:
			var r := q - eye
			var z := maxf(-r.dot(back), 1e-4)
			var s := Vector2(r.dot(right) / (z * half.x), r.dot(up) / (z * half.y))
			a = a.min(s)
			b = b.max(s)
		var mid := (a + b) * 0.5
		var ext := (b - a) * 0.5
		out.aim += right * mid.x * half.x * out.dist + up * mid.y * half.y * out.dist
		out.dist *= maxf(ext.x, ext.y) / maxf(fill, 1e-3)
	return out


## How many times [method fit] measures and corrects: it settles to a hair well within these.
const FIT_STEPS := 40


## How much of the way from the wide look to the close one a camera moving by [Cameras] row [param sort] comes at Camera dial
## [param sev], as its row's defaults have it: its `near`, more by `near_dial` a step of the dial, as far as its `dial` reaches.
static func close_share(sort: String, sev: float) -> float:
	var e := {"sort": sort}
	return share_of(Cameras.value(e, "near"), Cameras.value(e, "near_dial"), Cameras.value(e, "dial"), sev)


## How much of the way to the close look a camera comes: [param near] at Camera 1, [param near_dial] more a step of the dial
## [param sev], as far as [param dial] lets the dial reach it.
static func share_of(near: float, near_dial: float, dial: float, sev: float) -> float:
	return clampf(near + near_dial * (lerpf(1.0, sev, dial) - 1.0), 0.0, 1.0)

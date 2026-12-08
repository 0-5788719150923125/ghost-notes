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
## [param lo] and [param hi] are how far the camera may be turned, rolled and tilted off the look (degrees, the least and the
## most of each: its set-up and wander) and [param breath] how much nearer it may drift (a share of its distance): the points
## are held from every corner of that, as the page camera places its eye ([method eye_at]).
static func fit(pts: PackedVector3Array, pitch: float, half: Vector2, fill: float, lo := Vector3.ZERO, hi := Vector3.ZERO,
		breath := 0.0) -> Fit:
	var out := Fit.new()
	if pts.is_empty():
		return out
	var p := deg_to_rad(pitch)
	var back := Vector3(0.0, sin(p), cos(p))
	var right := Vector3.RIGHT
	var up := back.cross(right)
	var least := pts[0]
	var most := pts[0]
	for q in pts:
		least = least.min(q)
		most = most.max(q)
	out.aim = (least + most) * 0.5
	out.dist = maxf((most - least).length() / maxf(2.0 * minf(half.x, half.y) * fill, 1e-4), 1e-3)
	# the looks it is held from (turn, tilt): each corner of the sway, each seen at both ends of its roll
	var looks := PackedVector2Array([Vector2(lo.x, lo.z)])
	if lo.x != hi.x or lo.z != hi.z:
		looks.append_array([Vector2(lo.x, hi.z), Vector2(hi.x, lo.z), Vector2(hi.x, hi.z)])
	var rolls := PackedVector2Array([Vector2(cos(deg_to_rad(lo.y)), sin(deg_to_rad(lo.y)))])
	if lo.y != hi.y:
		rolls.append(Vector2(cos(deg_to_rad(hi.y)), sin(deg_to_rad(hi.y))))
	for _i in FIT_STEPS:
		var a := Vector2(INF, INF)
		var b := Vector2(-INF, -INF)
		for lk in looks:
			var eye := eye_at(out.aim, out.dist * (1.0 - breath), pitch, lk.y, lk.x)
			var fwd := (out.aim - eye).normalized()
			var across := fwd.cross(Vector3.UP).normalized()
			var rise := across.cross(fwd)
			for q in pts:
				var r := q - eye
				var z := maxf(r.dot(fwd), 1e-4)
				var t := Vector2(r.dot(across), r.dot(rise)) / z
				for c in rolls:
					var s := Vector2(t.x * c.x - t.y * c.y, t.x * c.y + t.y * c.x) / half
					a = a.min(s)
					b = b.max(s)
		var mid := (a + b) * 0.5
		var ext := (b - a) * 0.5
		var k := maxf(ext.x, ext.y) / maxf(fill, 1e-3)
		out.aim += right * mid.x * half.x * out.dist + up * mid.y * half.y * out.dist
		out.dist *= k
		if absf(k - 1.0) < FIT_HAIR and absf(mid.x) + absf(mid.y) < FIT_HAIR:
			break
	return out


## Where an eye stands looking at [param aim] from [param dist] away, [param pitch] degrees over the page and [param tilt] more,
## turned [param yaw] degrees round it: the tilt paid for in distance - nearer as the page foreshortens, so it keeps its size in
## the frame.
static func eye_at(aim: Vector3, dist: float, pitch: float, tilt: float, yaw: float) -> Vector3:
	var p := deg_to_rad(pitch + tilt)
	var d := dist * sin(p) / maxf(sin(deg_to_rad(pitch)), 0.05)
	var y := deg_to_rad(yaw)
	return aim + Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * d


## How many times [method fit] measures and corrects at most, and the hair it stops within: it settles well within these.
const FIT_STEPS := 40
const FIT_HAIR := 1e-4


## How much of the way from the wide look to the close one a camera moving by [Cameras] row [param sort] comes at Camera dial
## [param sev], as its row's defaults have it: its `near`, more by `near_dial` a step of the dial, as far as its `dial` reaches.
static func close_share(sort: String, sev: float) -> float:
	var e := {"sort": sort}
	return share_of(Cameras.value(e, "near"), Cameras.value(e, "near_dial"), Cameras.value(e, "dial"), sev)


## How much of the way to the close look a camera comes: [param near] at Camera 1, [param near_dial] more a step of the dial
## [param sev], as far as [param dial] lets the dial reach it.
static func share_of(near: float, near_dial: float, dial: float, sev: float) -> float:
	return clampf(near + near_dial * (lerpf(1.0, sev, dial) - 1.0), 0.0, 1.0)


## How close a page's camera is meant to be at [param at] (0 wide, 1 close) on its arc from [param start] to [param end]: in over
## [param rise] from its start, out over [param fall] to its end, eased both ways. On a page's share read (0 to 1) or its clock
## (seconds); an [param end] of INF never lets go.
static func arc(at: float, start: float, end: float, rise: float, fall: float) -> float:
	var k := smoothstep(start, start + rise, at)
	return k if end == INF else minf(k, 1.0 - smoothstep(end - fall, end, at))


## Where a desk's camera frames its page before it is a shot ([method DeskPart._framing], a letter's own beside it): how close
## ([member k], 0 wide, 1 on the line), the page's point it frames ([member line], 60 px over where it aims), whether a page turns
## ([member turn]) and how high on the pad the aim may go ([member top], a share of it).
class Framing:
	var k := 0.0
	var line := Vector2.ZERO
	var turn := false
	var top := 0.3

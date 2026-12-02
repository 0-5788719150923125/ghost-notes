extends RefCounted
class_name PageShot

## PageShot - what a page's owner hands the page camera each frame ([PageCameraPart], asked `page_shot`): the wide look and the
## close one in the world, how close it is between them, which page is up and what the moment makes of the camera's motion. A
## book's framing, the desk and the tablet each fill one; the camera moves by it. Typed, filled in place every frame.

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


## How much of the way from the wide look to the close one a camera moving by [Cameras] row [param sort] comes at Camera dial
## [param sev], as its row's defaults have it: its `near`, more by `near_dial` a step of the dial, as far as its `dial` reaches.
static func close_share(sort: String, sev: float) -> float:
	var e := {"sort": sort}
	return share_of(Cameras.value(e, "near"), Cameras.value(e, "near_dial"), Cameras.value(e, "dial"), sev)


## How much of the way to the close look a camera comes: [param near] at Camera 1, [param near_dial] more a step of the dial
## [param sev], as far as [param dial] lets the dial reach it.
static func share_of(near: float, near_dial: float, dial: float, sev: float) -> float:
	return clampf(near + near_dial * (lerpf(1.0, sev, dial) - 1.0), 0.0, 1.0)

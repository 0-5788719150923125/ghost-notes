extends RefCounted
class_name LookedAt

## LookedAt - what a show's frame has in it, moment by moment, known ahead: whether a thing of some size at a place is in the
## picture, so that NOTHING IS SEEN TO COME FROM NOWHERE OR TO GO: it comes into the picture past its edge, or while it is too
## small to be made out, or with a cut, and leaves it the same ways.
##
##   var eyes := LookedAt.of(shots, length)                  # the app's thread's: it asks the shots
##   var steps := eyes.stepped(from, rate, many)             # ...the rest a worker's: the eye at each step of a way
##   var there := steps.there(places, long, shy, out_to)     # 1 where the thing is, 0 where it is not, a step each
##
## Lengths in cm. Test: tests/world/looked_at_unit.gd.

## How often the shots are asked (s), and how long before and after a cut.
const EVERY := 0.25
const AT_CUT := 0.02
## How far past its edge the frame is taken to go on (a share of half of it): a camera shakes, a shadow comes first.
const PAST := 0.12
## How many of its own lengths off a thing is too small to be made out: under five points of a frame 1080 wide, by a middling
## lens.
const FAR := 360.0

var times := PackedFloat64Array()
var eyes: Array[Transform3D] = []
## How much of the way ahead the frame reaches aside and up ([method Cameras.lens]).
var wide := PackedVector2Array()
var cuts := PackedFloat32Array()


## What [param shots] see in a show [param length] s long.
static func of(shots: ShownShots, length: float) -> LookedAt:
	var out := LookedAt.new()
	out.cuts = shots.cuts
	var asked := PackedFloat64Array()
	for i in ceili(length / EVERY) + 1:
		asked.append(minf(i * EVERY, length))
	for c in shots.cuts:
		asked.append(maxf(c - AT_CUT, 0.0))
		asked.append(c + AT_CUT)
	asked.sort()
	for t in asked:
		var shot := shots.eye.call(t) as EyeShot
		if shot != null and not shot.eye.is_equal_approx(shot.at):
			out.add(t, shot, shots.aspect)
	return out


func add(t: float, shot: EyeShot, aspect: float) -> void:
	var on := shot.transform()
	times.append(t)
	eyes.append(Transform3D(on.basis.orthonormalized(), on.origin * 100.0))
	wide.append(Cameras.lens(shot.fov, aspect))


## The eye at each of [param many] steps of [param rate] a second from [param from] s.
func stepped(from: float, rate: float, many: int) -> Steps:
	var out := Steps.new()
	out.rate = rate
	if times.is_empty():
		return out
	var k := 0
	var cut := 0
	for i in many:
		var t := from + i / rate
		while k < times.size() - 2 and times[k + 1] <= t:
			k += 1
		var next := mini(k + 1, times.size() - 1)
		var u := clampf((t - times[k]) / maxf(times[next] - times[k], 1e-6), 0.0, 1.0)
		out.eyes.append(eyes[k].interpolate_with(eyes[next], u))
		out.wide.append(wide[k].lerp(wide[next], u))
		var cuts_here := i == 0 and from <= 0.0
		while cut < cuts.size() and cuts[cut] <= t:
			cuts_here = cuts_here or cuts[cut] > t - 1.5 / rate
			cut += 1
		out.cut.append(int(cuts_here))
	return out


## The eye at each step of a way.
class Steps:
	var rate := 1.0
	var eyes: Array[Transform3D] = []
	var wide := PackedVector2Array()
	var cut := PackedByteArray()        # 1 where the picture is another than a step before


	## Whether a thing [param big] across at [param p] is in the picture at step [param i], or all but.
	func framed(i: int, p: Vector3, big: float) -> bool:
		var l := p - eyes[i].origin
		var on := eyes[i].basis
		var ahead := -l.dot(on.z)
		return ahead > -big and absf(l.dot(on.x)) < maxf(ahead, 0.0) * wide[i].x * (1.0 + PAST) + big \
			and absf(l.dot(on.y)) < maxf(ahead, 0.0) * wide[i].y * (1.0 + PAST) + big


	## Whether a thing that keeps to [param p] comes into the picture past its edge, or is there from a cut on, the eye no nearer
	## than [param shy] then; one never in it does.
	func comes_in(p: Vector3, big: float, shy: float, every: int) -> bool:
		for i in range(0, eyes.size(), every):
			if framed(i, p, big):
				return eyes[i].origin.distance_to(p) >= shy and (i > 0 or cut[0] == 1)
		return true


	## Whether a thing [param long] is there at each step, where it is then ([param places]): not while the eye is nearer than
	## [param shy] nor farther than [param out_to] - but what is in the picture stays there, and what is not stays away, until it
	## is out of it, is past [param out_to] or the picture is another.
	func there(places: PackedVector3Array, long: float, shy: float, out_to: float) -> PackedByteArray:
		var out := PackedByteArray()
		out.resize(places.size())
		var now := 0
		for i in places.size():
			var off := eyes[i].origin.distance_to(places[i])
			if cut[i] == 1 or off >= out_to or not framed(i, places[i], long):
				now = int(off >= shy)
			out[i] = now
		return out

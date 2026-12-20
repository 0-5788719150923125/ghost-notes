extends RefCounted
class_name ShownShots

## ShownShots - the shots a show's eye sees, known ahead: when each begins and ends and where the eye is at any moment of it, so
## that what moves by itself can come before it ([method Flights.before_eye]). One record for as long as the shots stand as they
## are: a new one is new shots.

## Each shot, from and to (s of show time), in order.
var spans := PackedVector2Array()
## `(t: float) -> EyeShot`: the eye at show time `t`.
var eye := Callable()
## How long the shot before takes to hand over to each of [member spans] (s, in their order; none told: at once).
var overs := PackedFloat32Array()
## The frame's width over its height.
var aspect := 9.0 / 16.0
## When the eye is somewhere else at once (s, in order): a cut, a dissolve's beginning, the middle of a change through black.
var cuts := PackedFloat32Array()
## `(t: float) -> EyeShot`: the shot a dissolve still fades away at show time `t`, null where none does.
var fading := Callable()
## What is asked to fly beside the eye in a shot: `{span, settled, side, to, size}` each, its shot (s), when it may come into it
## ([method settled]), the side of the frame it comes in
## from (1 the right), where it goes on toward (m) and how much of the frame's width it is long ([method Flights.beside]).
var beside: Array[Dictionary] = []


func _init(over: PackedVector2Array, seen_by: Callable, frame: float) -> void:
	spans = over
	eye = seen_by
	aspect = frame


## How long a shot is seen by itself once the one before has wholly handed over to it (s), and the most of what is left of it
## then that this takes.
const ALONE := 3.0
const ALONE_SHARE := 0.25


## When shot [param i] has been seen by itself long enough for something to come into it (s): nothing that flies enters a shot
## still being taken in.
func settled(i: int) -> float:
	var span := spans[i]
	var own := minf(span.x + (overs[i] if i < overs.size() else 0.0), span.y)
	return own + minf(ALONE, (span.y - own) * ALONE_SHARE)


## Where the eye was over the [param seconds] before show time [param t], [param many] places evenly, the latest first. One that
## was elsewhere before a cut, or before the show, was always where it was just after. [param away]: the eye of the shot a
## dissolve is fading away, which goes on from before the cut; none where none does.
func trail(t: float, seconds: float, many: int, away := false) -> PackedVector3Array:
	var out := PackedVector3Array()
	if spans.is_empty() or (away and (not fading.is_valid() or fading.call(t) == null)):
		return out
	var from := spans[0].x
	var turned := INF                    # when the shot fading away stopped being the one shown
	for c in cuts:
		if c > t:
			break
		if away:
			from = turned if turned < INF else spans[0].x
			turned = c
		else:
			from = c
	for i in many:
		var at := maxf(t - seconds * float(i) / float(maxi(many - 1, 1)), from)
		var was := fading.call(at) as EyeShot if away and at >= turned else null
		out.append(was.eye if was != null else (eye.call(minf(at, turned - 0.001)) as EyeShot).eye)
	return out

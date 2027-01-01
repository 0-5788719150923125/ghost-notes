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
## The shots a creature leads.
var led: Array[Lead] = []


## A shot a creature leads: which it is, its shot (s) and its way over it, as whoever flies it reads it.
class Lead:
	var by := ""
	var span := Vector2.ZERO
	var track: RefCounted = null

	static func of(name: String, over: Vector2, way: RefCounted) -> Lead:
		var lead := Lead.new()
		lead.by = name
		lead.span = over
		lead.track = way
		return lead


func _init(over: PackedVector2Array, seen_by: Callable, frame: float) -> void:
	spans = over
	eye = seen_by
	aspect = frame


## How long a shot is seen by itself once the one before has wholly handed over to it (s), and the most of what is left of it
## then that this takes.
const ALONE := 3.0
const ALONE_SHARE := 0.25


## The way the creature known as any of [param names] leads the eye at show time [param t]; null where it leads
## none then.
func led_by(names: PackedStringArray, t: float) -> Lead:
	for lead in led:
		if t >= lead.span.x and t < lead.span.y and names.has(lead.by):
			return lead
	return null


## The way the creature known as any of [param names] led the eye in the shot a dissolve still fades away at show time [param t]:
## it goes on there for as long as that is seen. Null where none is, or it led none in it.
func led_away(names: PackedStringArray, t: float) -> Lead:
	var last: Lead = null
	for lead in led:
		if lead.span.y <= t and names.has(lead.by) and (last == null or lead.span.y > last.span.y):
			last = lead
	if last == null or cuts.is_empty() or not fading.is_valid():
		return null
	var cut := cuts[maxi(cuts.bsearch(t, false) - 1, 0)]
	return last if absf(cut - last.span.y) < 0.01 and fading.call(t) != null else null


## When shot [param i] has been seen by itself long enough for something to come into it (s): nothing that flies enters a shot
## still being taken in.
func settled(i: int) -> float:
	var span := spans[i]
	var own := minf(span.x + (overs[i] if i < overs.size() else 0.0), span.y)
	return own + minf(ALONE, (span.y - own) * ALONE_SHARE)


## How often in show time the older places of a trail are worked out again (s): the latest is where the eye is now, every frame.
const TAIL_STEP := 0.1
## How much later than a cut its shot's first eye is asked for, a share of its time: a cut is kept as a float half as fine as the
## time it is told by, and may lie a hair before it, in the shot before.
const JUST_AFTER := 1.0 + 1.2e-7

var _tails := {}          # whether away -> [what they were worked out for, the places]


## Where the eye was over the [param seconds] before show time [param t], [param many] places evenly, the latest first. One that
## was elsewhere before a cut, or before the show, was always where it was just after. [param away]: the eye of the shot a
## dissolve is fading away, which goes on from before the cut; none where none does. The latest is the eye at [param t]; the rest
## are timed back from [param t] held to [constant TAIL_STEP] of show time, so a frame asks the eye twice, not [param many]
## times, and is the same however it is played. The app's thread's.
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
			from = turned * JUST_AFTER if turned < INF else spans[0].x
			turned = c
		else:
			from = c * JUST_AFTER
	out.append(_eye_at(maxf(t, from), away, turned))
	var held := floorf(t / TAIL_STEP) * TAIL_STEP
	var key := [held, from, turned, seconds, many]
	var kept: Array = _tails.get(away, [])
	if kept.size() == 2 and kept[0] == key:
		out.append_array(kept[1] as PackedVector3Array)
		return out
	var tail := PackedVector3Array()
	for i in range(1, many):
		tail.append(_eye_at(maxf(held - seconds * float(i) / float(maxi(many - 1, 1)), from), away, turned))
	_tails[away] = [key, tail]
	out.append_array(tail)
	return out


func _eye_at(at: float, away: bool, turned: float) -> Vector3:
	var was := fading.call(at) as EyeShot if away and at >= turned else null
	return was.eye if was != null else (eye.call(minf(at, turned - 0.001)) as EyeShot).eye

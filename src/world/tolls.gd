extends RefCounted
class_name Tolls

## Tolls - the bells of a place seen as they are heard: how far each has swung at a moment, from the same strokes its sound plays
## ([method Soundscape.strokes_of]). A bell hangs still until it is about to ring, is pulled up to its first stroke, strikes at
## each end of its swing, and dies down after the last.
##
## Every part named as a bell ([method InstancedProps.is_bell]) on a thing of many copies swings, each copy with one of the
## bells heard; with none heard none moves. [ShowState] tells the shaders.
##
## Pure. Test: tests/world/tolls_unit.gd.

## How many bells the shaders are told of, how far one swings at its hardest (rad), and how many swings it takes to die down.
const MOST := 4
const SWING := 0.42
const DIES := 7.0
## How far past a moment asked of its strokes are drawn (s).
const AHEAD := 60.0

var _bells: Array = []            # [the bell (made safe), what its strokes are drawn with]
var _strokes: Array[PackedVector2Array] = []
var _until := 0.0


## The bells of [param sound] ([method Soundscape.sanitize]d) in a place numbered [param seed].
static func of(sound: Dictionary, seed: int) -> Tolls:
	var out := Tolls.new()
	var all := Soundscape.layers_of(sound, "bells")
	for i in mini(all.size(), MOST):
		out._bells.append([all[i], SynthPlace.bell_salt(seed, SynthPlace.layer("bells", i))])
		out._strokes.append(PackedVector2Array())
	return out


## How far each of the four a shader is told has swung at show time [param t] (rad); fewer bells ring more than one.
func at(t: float) -> Vector4:
	if _bells.is_empty():
		return Vector4.ZERO
	if t + AHEAD * 0.5 > _until:
		_until = t + AHEAD
		for i in _bells.size():
			_strokes[i] = Soundscape.strokes_of(_bells[i][0], int(_bells[i][1]), 0.0, _until)
	var out := Vector4.ZERO
	for i in MOST:
		var k := i % _bells.size()
		out[i] = swung(_strokes[k], float((_bells[k][0] as Dictionary)["gap"]), t)
	return out


## How far a bell struck at [param strokes] (when, how hard), about [param gap] s apart, has swung at [param t] (rad).
static func swung(strokes: PackedVector2Array, gap: float, t: float) -> float:
	var next := strokes.bsearch(Vector2(t, INF))
	var apart := gap * 2.0
	var way := 1.0 if next % 2 == 0 else -1.0
	var before := next > 0
	var last := strokes[next - 1] if before else Vector2.ZERO
	var out := 0.0
	if next < strokes.size():
		var to := strokes[next]
		if before and to.x - last.x < apart:
			var u := (t - last.x) / maxf(to.x - last.x, 0.01)
			return -way * _deep(lerpf(last.y, to.y, u)) * cos(PI * u)
		# (pulled up from rest: there and back, farther each way)
		var v := 1.0 - (to.x - t) / (gap * 2.0)
		if v > 0.0:
			out = way * _deep(to.y) * v * v * cos(TAU * (1.0 - v))
	if before:
		var gone := (t - last.x) / gap
		if gone < DIES:
			out += -way * _deep(last.y) * cos(PI * gone) * pow(1.0 - gone / DIES, 2.0)
	return out


static func _deep(hard: float) -> float:
	return SWING * lerpf(0.6, 1.0, hard)

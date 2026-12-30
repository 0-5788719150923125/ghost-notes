extends RefCounted
class_name Ebb

## Ebb - the to and fro of the water a world stands in, or of its air ([constant SCHEMA], a world's `ebb`): one slow swell, never
## twice the same, that all that is afloat goes with - what falls through it ([FallingPart]) wholly, a creature that leads the
## camera ([LedWay]) as much and as late as its weight lets it ([method taken]), pushing back.
##
## A pure function of show time: a scrub, a render and the live show agree. Test: tests/world/ebb_unit.gd.

const SCHEMA := {"type": "record", "blurb": "For a world under water: the water's own to and fro. What drifts in it and the creature a way follows are carried with it, each as its weight lets it.", "fields": {
	"far": {"type": "centimeters", "min": 0.0, "max": 400.0, "default": 1.2,
		"blurb": "How far it carries a mote from the middle of its swing (m): 1 a sheltered place, 3 a swell that is felt."},
	"seconds": {"type": "seconds", "min": 2.0, "max": 60.0, "default": 9.0, "blurb": "How long it takes there and back (s)."},
	"toward": {"type": "degrees", "min": -360.0, "default": 60.0, "blurb": "Which way it goes: 0 along z, 90 along x."}}}

## The waves it is made of: how large each is beside the first, how fast, where in its round it begins, and whether it goes along
## (0), across (1) or up (2).
const WAVES := [[1.0, 1.0, 0.0, 0], [0.32, 1.23, 1.9, 0], [0.3, 0.79, 4.1, 0], [0.16, 2.37, 0.7, 0], [0.28, 0.67, 2.2, 1],
	[0.12, 1.91, 5.0, 1], [0.16, 1.31, 3.3, 2], [0.07, 2.9, 1.1, 2]]
## How late a body of a creature's weight goes with it (s).
const HEAVY := 1.1

var far := 0.0
var _turns := 0.0
var _ways: Array[Vector3] = []


## The ebb of a `distributions.json` [param file], null where its world has none.
static func of(file: Variant) -> Ebb:
	var said: Variant = DataPath.at(file, ["world", "ebb"], null)
	if not said is Dictionary:
		return null
	var d: Dictionary = Schema.filled(said, SCHEMA)
	var out := Ebb.new()
	out.far = float(d["far"]) * 0.01
	out._turns = TAU / maxf(float(d["seconds"]), 0.1)
	var a := deg_to_rad(float(d["toward"]))
	out._ways = [Vector3(sin(a), 0.0, cos(a)), Vector3(cos(a), 0.0, -sin(a)), Vector3.UP]
	return out


## Where it has carried a mote by show time [param t] (m).
func at(t: float) -> Vector3:
	return taken(t, 0.0)


## ...and a body that takes [param late] seconds to go along with it: less far, and after it.
func taken(t: float, late := HEAVY) -> Vector3:
	var out := Vector3.ZERO
	for w: Array in WAVES:
		var turns := _turns * float(w[1])
		var lag := turns * late
		out += _ways[int(w[3])] * far * float(w[0]) / sqrt(1.0 + lag * lag) * sin(turns * t + float(w[2]) - atan(lag))
	return out


## How fast it goes by a body it has carried that way (m a second): what a swimmer feels, and leans on.
func past(t: float, late := HEAVY) -> Vector3:
	return (at(t + 0.05) - at(t - 0.05) - taken(t + 0.05, late) + taken(t - 0.05, late)) * 10.0

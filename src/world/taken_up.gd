extends RefCounted
class_name TakenUp

## TakenUp - a thing lying on a crowded top taken up to be held before the eye, and laid back, clear of everything standing there
## ([StoodOn]): slid out first from under what reaches over it ([method drawn]), then carried over what is in its way by the
## straightest way that clears ([method route]) - each as a recipe's row sets it ([constant SCHEMA]: where it is held, how high it
## may go, how far it may be slid, the room it keeps) - and how long each takes at the least ([method secs]). The ways themselves
## are [CarryWays]', so what poses the thing walks the same ones.
##
## Worked out once as the set is built; every answer is the same for the same set. Any thread.
##
## Test: tests/world/taken_up_unit.gd.

## The recipe's row.
const SCHEMA := {
	"blurb": {"type": "text"},
	"held": {"type": "vec3", "required": true, "blurb": "Where it is held: across, over the top, toward the viewer (m)."},
	"tilt": {"type": "degrees", "default": 0.0, "blurb": "How far its far side is tipped up toward the viewer."},
	"over": {"type": "list", "of": {"type": "number"}, "default": [0.05, 0.45],
		"blurb": "How high over where it lies it is carried (m): least, most."},
	"draw": {"type": "meters", "default": 0.25,
		"blurb": "How far toward the viewer past the hand its way is drawn out where the straight one is not clear."},
	"slide_step": {"type": "meters", "default": 0.005,
		"blurb": "Its slide out from under a lip is looked for this far at a time..."},
	"slide_most": {"type": "meters", "default": 0.12, "blurb": "...no further than this..."},
	"slide_more": {"type": "meters", "default": 0.01, "blurb": "...and this much further where that is clear too."},
	"slide": {"type": "seconds", "default": 0.35, "blurb": "The least its slide takes."},
	"gap": {"type": "meters", "default": 0.025, "blurb": "The room it keeps from everything."},
}

var row: Dictionary
var key: String                   # what it is on the top: its own way skips it
var body := AABB()                # its box, in its own space
var home := Transform3D()         # where it lies
var held := Transform3D()         # where it is held

var _on: StoodOn


## Thing [param thing] of [param on], filling [param box] in its own space and lying at [param lies], taken up by [param by] (a
## recipe's row).
func _init(on: StoodOn, thing: String, box: AABB, lies: Transform3D, by: Dictionary) -> void:
	_on = on
	key = thing
	body = box
	home = lies
	row = Schema.filled(by, {"type": "record", "fields": SCHEMA})
	held = held_at(row, float(on.top["y"]))


## Where a thing is held by row [param by] over a top at [param y]: its far side tipped up toward the viewer.
static func held_at(by: Dictionary, y: float) -> Transform3D:
	var p: Array = by["held"]
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(by["tilt"]))), Vector3(float(p[0]), y + float(p[1]), float(p[2])))


func _number(k: String) -> float:
	return float(row[k])


## Where it is slid out to along the top before it is lifted ([method CarryWays.drawn]): where it lies unless something reaches
## over it there.
func drawn() -> Transform3D:
	return CarryWays.drawn(home, held, rises_clear, func(from: Transform3D, out: Transform3D) -> bool: return slides_clear(from, out),
		_number("slide_step"), _number("slide_most"), _number("slide_more"))


## What its way to the hand from [param out] ([method drawn]) bends by, as high as it is carried ([method CarryWays.route]).
func route(out: Transform3D) -> Vector3:
	var over: Array = row["over"]
	return CarryWays.route(out, held, CarryWays.vias(out.origin, held.origin, _number("draw")),
		Vector2(float(over[0]), float(over[1])), func(via: Vector3, high: float) -> bool:
			return _carries_clear(out, Vector3(via.x, out.origin.y + high, via.z)))


## Whether it rises straight up from [param out] to the hand's height clear of everything, what reaches over it counted.
func rises_clear(out: Transform3D) -> bool:
	return _on.slab_clear(body, out, CarryWays.rise(out, held.origin.y - out.origin.y), _number("gap"), [key], false)


## Whether it slides from [param from] to [param out] clear of what stands beside it (what it lies tucked under is over it, none
## of its way).
func slides_clear(from: Transform3D, out: Transform3D) -> bool:
	return _on.slab_clear(body, from, CarryWays.slide(from, out), _number("gap"), [key])


func _carries_clear(out: Transform3D, by: Vector3) -> bool:
	return _on.slab_clear(body, out, CarryWays.carry_way(out, held, by), _number("gap"), [key])


## Whether its whole way keeps clear: slid to [param out] and rising there clear, and carried by [param by] ([method route]).
func clear(out: Transform3D, by: Vector3) -> bool:
	var slid := out.origin.is_equal_approx(home.origin) or (slides_clear(home, out) and rises_clear(out))
	return slid and _carries_clear(out, by)


## How long its way takes (s), `(slide, carry)`: its slide to [param out] (none where it is not slid, at least the row's `slide`)
## and the least its carry by [param by] takes at the show audit's pace ([method ShowAudit.least_secs]).
func secs(out: Transform3D, by: Vector3) -> Vector2:
	var mid := body.get_center()
	var slide := 0.0
	if not out.origin.is_equal_approx(home.origin):
		slide = maxf(_number("slide"), ShowAudit.least_secs(CarryWays.rate(func(u: float) -> Vector3:
			return home.interpolate_with(out, Hands.smooth(u)) * mid), 1.0))
	var carry := ShowAudit.least_secs(CarryWays.rate(func(u: float) -> Vector3: return CarryWays.carry(out, held, u, by) * mid), 1.0)
	return Vector2(slide, carry)

extends RefCounted
class_name SatRound

## SatRound - people sat round something in the middle of a top, as a row of `data/rounds/` ([constant SCHEMA]) says: who sits
## where ([method seats]), where each keeps what is theirs and their hand reaches from ([method at]), what each throws toward the
## middle ([method throw_from], as [ThrownBake] is handed it), and the squares of what is laid there ([method cell], [method
## square]).
##
## A seat is degrees round the top: 0 the far side, 90 the right, -90 the left, 180 at the viewer's elbow. The way round is a
## rounded rectangle about the middle, of the half-sizes it is asked at. What is laid in the middle is a map, `{size: [across,
## deep], grid}`: in squares, or a free measure (`grid` false). Units are meters, x to the right, z toward the viewer.
##
## Pure. Test: tests/world/sat_round_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What they sit round."},
	"blurb": {"type": "text", "required": true, "blurb": "How, in a sentence."},
	"middle": {"type": "pair", "default": [0.0, 0.0], "blurb": "Its middle (meters)."},
	"top": {"type": "pair", "min": 0.1, "max": 10.0, "required": true, "blurb": "The least of a top it wants (meters)."},
	"board": {"type": "pair", "min": 0.01, "max": 10.0, "required": true,
		"blurb": "The most of it that may be covered in the middle (meters)."},
	"round": {"type": "number", "min": 1.0, "max": 20.0, "default": 2.0,
		"blurb": "How square the way round it is: 2 an ellipse, more a rounded rectangle."},
	"clear": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0, "blurb": "Kept free round the board (meters)."},
	"edge": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0,
		"blurb": "What comes to rest this near the top's edge is off it (meters)."},
	"sides": {"type": "pair", "min": 0.0, "max": 180.0, "default": [50.0, 125.0],
		"blurb": "Where those nobody placed sit on either hand, from the far side's first (degrees)."},
	"home": {"type": "pair", "min": 0.0, "max": 10.0, "required": true,
		"blurb": "Where each keeps their things: half across, half down (meters)."},
	"reach": {"type": "pair", "min": 0.0, "max": 10.0, "required": true,
		"blurb": "Where a hand comes from, out over the edge (meters)."},
	"aim": {"type": "pair", "min": 0.0, "max": 10.0, "required": true,
		"blurb": "What a throw is aimed at, in front of them (meters)."},
	"spread": {"type": "number", "min": 0.0, "max": 90.0, "default": 0.0,
		"blurb": "How far to either side of their seat it may be (degrees)."},
	"up": {"type": "pair", "min": 0.0, "max": 2.0, "default": [0.1, 0.1],
		"blurb": "How high over the top a hand lets go (meters)."},
	"tries": {"type": "count", "default": 10,
		"blurb": "How many times a throw that cannot be read is tried, each nearer what is theirs."},
	"figure": {"type": "record", "required": true, "blurb": "What stands on a square.", "fields": {
		"share": {"type": "fraction", "default": 1.0, "blurb": "How wide it is, of a square..."},
		"wide": {"type": "pair", "min": 0.0, "max": 1.0, "required": true, "blurb": "...never less or more than this (meters)."},
		"tall": {"type": "number", "min": 0.1, "max": 10.0, "default": 1.0, "blurb": "How tall, of its width."}}}}}

var middle := Vector2.ZERO
var top := Vector2.ONE
var board := Vector2.ONE
var home := Vector2.ONE
var reach := Vector2.ONE
## How tall what stands on a square is, of its width.
var figure_tall := 1.0
var _aim := Vector2.ONE
var _round := 2.0
var _row := {}


func _init(row: Dictionary) -> void:
	_row = Schema.filled(row, SCHEMA)
	middle = _pair("middle")
	top = _pair("top")
	board = _pair("board")
	home = _pair("home")
	reach = _pair("reach")
	_aim = _pair("aim")
	_round = float(_row["round"])
	figure_tall = float((_row["figure"] as Dictionary)["tall"])


static func of(key: String) -> SatRound:
	return SatRound.new(Data.read("rounds", key))


## Round [param key] as whoever builds its top is told, whole centimeters: its `top` and its `board` (across, down), how `deep`
## the board's middle lies from the top's own; and that `middle` in meters, for who looks over it.
static func told(key: String) -> Dictionary:
	var sat := of(key)
	return {"top": [roundf(sat.top.x * 100.0), roundf(sat.top.y * 100.0)],
		"board": [roundf(sat.board.x * 100.0), roundf(sat.board.y * 100.0)],
		"deep": roundi((sat.middle.y - BuiltTop.ORIGIN.y) * 100.0), "middle": sat.middle.y}


func _pair(key: String) -> Vector2:
	return Vector2(float(_row[key][0]), float(_row[key][1]))


# --- who sits where


## Where each of [param people] sits, by name: as [param given] says (degrees), and otherwise spread round from the far side - the
## first at its middle, the others on either hand, the emptier first.
func seats(people: PackedStringArray, given: Dictionary) -> Dictionary:
	var out := {}
	var right := PackedStringArray()
	var left := PackedStringArray()
	var on_right := 0
	var on_left := 0
	for who in people:
		if given.has(who) and absf(float(given[who])) > 0.5:
			out[who] = float(given[who])
			if float(given[who]) < 0.0:
				on_left += 1
			else:
				on_right += 1
	for k in people.size():
		if out.has(people[k]):
			continue
		if k == 0:
			out[people[k]] = 0.0
		elif on_right + right.size() <= on_left + left.size():
			right.append(people[k])
		else:
			left.append(people[k])
	for i in right.size():
		out[right[i]] = _between(i, right.size())
	for i in left.size():
		out[left[i]] = -_between(i, left.size())
	return out


func _between(i: int, n: int) -> float:
	return lerpf(float(_row["sides"][0]), float(_row["sides"][1]), (float(i) + 0.5) / float(n))


## The point at [param degrees] of the way round, [param half] half across and half down.
func at(degrees: float, half: Vector2) -> Vector2:
	var a := deg_to_rad(degrees)
	var d := Vector2(sin(a), -cos(a))
	return middle + d / pow(pow(absf(d.x) / half.x, _round) + pow(absf(d.y) / half.y, _round), 1.0 / _round)


# --- what is thrown


## Where what is thrown can come to rest and be read.
func landing() -> Rect2:
	var half := top * 0.5 - Vector2.ONE * float(_row["edge"])
	return Rect2(middle - half, half * 2.0)


## The top itself as a box things land on ([constant ThrownBake.BOX]).
func ground() -> Dictionary:
	return {"at": Vector3(middle.x, -0.2, middle.y), "half": Vector3(top.x * 0.5, 0.2, top.y * 0.5), "friction": 0.5,
		"bounce": 0.3}


## Throw [param id] of [param things] from the seat at [param degrees], [param figures] standing in its way (`{at, w, down}` each:
## one that is down lies flat): aimed at the open top in front of them, nearer what is theirs as it goes on being unreadable.
func throw_from(id: int, degrees: float, things: Array, figures: Array, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, id, "aims"])
	var spread := float(_row["spread"])
	var aims := PackedVector3Array()
	for attempt in int(_row["tries"]):
		var to := at(degrees + rng.randf_range(-spread, spread), _aim * rng.randf_range(0.97, 1.03)) \
			.lerp(at(degrees, home), clampf(float(attempt) * 0.08, 0.0, 0.7))
		aims.append(Vector3(to.x, 0.02, to.y))
	var boxes: Array = []
	for f: Dictionary in figures:
		var w := float(f["w"])
		var tall := w * figure_tall * 0.5
		var half := Vector3(w * 0.5, 0.002, tall) if bool(f["down"]) else Vector3(w * 0.5, tall, w * 0.4)
		boxes.append({"at": Vector3((f["at"] as Vector2).x, half.y, (f["at"] as Vector2).y), "half": half, "friction": 0.4,
			"bounce": 0.2})
	var hand := at(degrees, reach)
	return {"id": id, "hand": Vector3(hand.x, rng.randf_range(float(_row["up"][0]), float(_row["up"][1])), hand.y), "aims": aims,
		"things": things, "boxes": boxes}


# --- what is laid in the middle


## What nothing else stands on: as much as may be covered.
func keep_out() -> Rect2:
	return Rect2(middle - board * 0.5, board).grow(float(_row["clear"]))


static func _squares(map: Dictionary) -> Vector2:
	var size: Array = map.get("size", [20, 14])
	return Vector2(float(size[0]), float(size[1]))


## How wide one square of [param map] is: as big as lets the whole of it lie in the room it has.
func cell(map: Dictionary) -> float:
	var n := _squares(map)
	return minf(board.x / maxf(n.x, 1.0), board.y / maxf(n.y, 1.0))


## Where [param map] lies.
func lies(map: Dictionary) -> Rect2:
	var whole := _squares(map) * cell(map)
	return Rect2(middle - whole * 0.5, whole)


## The middle of the square at [param place] on [param map], (0, 0) its far left; a free measure's place is a point.
func square(map: Dictionary, place: Array) -> Vector2:
	var half := 0.5 if bool(map.get("grid", true)) else 0.0
	return lies(map).position + Vector2(float(place[0]) + half, float(place[1]) + half) * cell(map)


## How wide what stands on a square of [param map] is.
func figure_wide(map: Dictionary) -> float:
	var f: Dictionary = _row["figure"]
	return clampf(cell(map) * float(f["share"]), float(f["wide"][0]), float(f["wide"][1]))

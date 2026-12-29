extends RefCounted
class_name LevelGround

## LevelGround - where a thing that must stand level stands: what is built has a floor, so the ground under the whole of it may
## fall only so far from one side to the other ([member most], a share of how wide it is). One on steeper ground goes to the
## levelest spot near it ([method spot]); with none near enough, it is left out where its row says how level it must be ([member
## strict]), else it stands at the levelest there was.
##
## A spot is as good a place as the one it left: dry, no nearer a course than it was unless clear of it, on the same side of a
## crater's rim, on the floor of a deep course where it was on that, and no other of its row there.
##
## A THING AT A PLACE WRITTEN DOWN (the layout `places`) IS WANTED: it looks farther ([constant FAR_RINGS]) for a spot that is
## also clear of every course, of a crater's rim and, where its row is `only_on` land, of the water, and stands at the levelest of
## those however steep.
##
## WHAT MUST: every copy whose thing is built ([method built]: it does not grow, nor is its row `wild`), of a row laid over open
## ground with no thought of it ([constant OPEN]), and any row that writes `level` ([constant Distribution.ROW]). What is laid
## along a street or a wall, on a plot, or goes about stands where that put it.
##
## Test: tests/world/level_ground_unit.gd.

## Before a variant's key among the boxes: whether it is built.
const TOLD := "built:"
## How far the ground may fall under a copy whose row does not say, a share of its width.
const MOST := 0.3
## The layouts that set things over open ground, whatever its shape.
const OPEN := ["grid", "scatter", "spiral", "rings"]
## How far it looks: so many rings round where it was, each so many of its own widths on, and so many ways in each.
const RINGS := 5
const STEP := 0.6
const WAYS := 10
## How many rings one at a place written down looks through.
const FAR_RINGS := 14

var land: Landform = null
var most := MOST
var strict := false
var wanted := false
var dry := false
var courses: Array[Courses.Line] = []
var _cell := 0.0
var _taken := {}


## What row [param row] asks of the ground on [param on_land]: null for one that asks nothing. One that writes no `level` asks it
## only of what is built ([method spot]'s `must`).
static func of(row: Dictionary, on_land: Landform, lines: Array[Courses.Line]) -> LevelGround:
	if on_land == null or row.has("wanders") or row.has("acts") or row.get("moves") is Dictionary:
		return null
	var lay: Dictionary = row["layout"] if row.get("layout") is Dictionary else {}
	var said := float(row.get("level", 0.0))
	var at_places := String(lay.get("use", "")) == "places"
	if said <= 0.0 and not at_places and not OPEN.has(String(lay.get("use", ""))):
		return null
	var out := LevelGround.new()
	out.land = on_land
	out.courses = lines
	out.strict = said > 0.0 and not at_places
	out.wanted = at_places
	out.dry = at_places and String(row.get("only_on", "any")) == "land"
	out.most = said if said > 0.0 else MOST
	return out


## Whether a thing of materials [param materials] is built. What grows is made of `plant` and at most one kind of thing beside it:
## a trunk's wood, the earth of a bed. Walls, doors and windows under a roof of thatch are built.
static func built(materials: Variant) -> bool:
	if not materials is Dictionary:
		return false
	var grows := false
	var beside := {}
	for m: Variant in (materials as Dictionary).values():
		if m is Dictionary:
			var kind := String((m as Dictionary).get("kind", ""))
			if kind == "plant":
				grows = true
			else:
				beside[kind] = true
	return not (materials as Dictionary).is_empty() and (not grows or beside.size() > 1)


## How far the ground falls under a footprint [param w] by [param d] (cm) at [param at], turned [param yaw] degrees, a share of
## how wide it is.
func falls(at: Vector2, w: float, d: float, yaw: float) -> float:
	var lies := land.lies(at, w, d, yaw)
	return (lies.y - lies.x) / maxf(maxf(w, d), 0.001)


## Where the copy at [param at], [param w] by [param d] (cm) and turned [param yaw] degrees, stands: there where it is level
## enough or it need not be ([param must]), else the nearest level spot; [code]Vector2.INF[/code] where it is to be left out.
func spot(at: Vector2, w: float, d: float, yaw: float, must: bool) -> Vector2:
	var across := maxf(w, d)
	if _cell <= 0.0:
		_cell = maxf(across, 0.01)
	if wanted:
		return _wanted(at, w, d, yaw, across)
	var wet := land.wet_at(at.x, at.y)
	if not must and not strict or wet > 0.0:
		return at
	var least := falls(at, w, d, yaw)
	if least <= most:
		return _take(at)
	var best := at
	for ring in range(1, RINGS + 1):
		for k in WAYS:
			var a := TAU * (float(k) + 0.5 * float(ring % 2)) / float(WAYS)
			var c := at + Vector2(cos(a), sin(a)) * across * STEP * float(ring)
			if _taken.has(_square(c)) or land.wet_at(c.x, c.y) > maxf(wet, -0.1 * across) or _nearer(at, c, across) \
					or not land.torn.is_empty() and land.misplaced(c, w, d, yaw):
				continue
			var f := falls(c, w, d, yaw)
			if f < least:
				least = f
				best = c
		if least <= most:
			return _take(best)
	return Vector2.INF if strict else _take(best)


# The nearest spot to [param at] that is good and level, else the levelest good one, else [param at] itself.
func _wanted(at: Vector2, w: float, d: float, yaw: float, across: float) -> Vector2:
	var best := at
	var least := INF
	for ring in range(0, FAR_RINGS + 1):
		for k in (WAYS if ring > 0 else 1):
			var a := TAU * (float(k) + 0.5 * float(ring % 2)) / float(WAYS)
			var c := at + Vector2(cos(a), sin(a)) * across * STEP * float(ring)
			if _taken.has(_square(c)) or not _good(c, w, d, yaw, across):
				continue
			var f := falls(c, w, d, yaw)
			if f < least:
				least = f
				best = c
		if least <= most:
			break
	return _take(best)


# Whether what is wanted may stand at [param at]: off every course, on one side of a rim, and dry at each corner where it must be.
func _good(at: Vector2, w: float, d: float, yaw: float, across: float) -> bool:
	for c in courses:
		var wide := maxf(float(c.spec.get("wide", 0.0)), float(c.spec.get("road", 0.0)))
		if absf(c.aside(at)) < (wide + minf(w, d)) * 0.5:
			return false
	if not land.torn.is_empty() and land.misplaced(at, w, d, yaw):
		return false
	if dry:
		for corner: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			var p := at + (corner * Vector2(w, d) * 0.5).rotated(-deg_to_rad(yaw))
			if land.wet_at(p.x, p.y) > 0.0:
				return false
	return true


# Whether spot [param to] is nearer a course than [param from] was, and not clear of it - or, for what stands on the floor of one
# sunk deeper than it is wide, out of that.
func _nearer(from: Vector2, to: Vector2, across: float) -> bool:
	for c in courses:
		var off := absf(c.aside(to))
		var wide := maxf(float(c.spec.get("wide", 0.0)), float(c.spec.get("road", 0.0)))
		if float(c.spec.get("rise", 0.0)) < -across and absf(c.aside(from)) < wide * 0.5:
			if off >= wide * 0.5:
				return true
			continue
		if off < (wide + across) * 0.5 and off < absf(c.aside(from)):
			return true
	return false


func _square(at: Vector2) -> Vector2i:
	return Vector2i((at / _cell).floor())


func _take(at: Vector2) -> Vector2:
	_taken[_square(at)] = true
	return at

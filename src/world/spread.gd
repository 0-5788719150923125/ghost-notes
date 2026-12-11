extends RefCounted
class_name Spread

## Spread - where the things of many stand over a top, each by its own size ([SetPart], a thing's `spread`): a thing takes the
## spot, of the ones its own number draws, that stands it farthest from what stands there already - the footprints taken before
## it and the stretches kept clear - so a few things stand well apart and many fill the top, none in another. A rule with a
## `pull` has each prefer, of spots with room enough (`room`, more for one thing and less for another, by its number), the one
## nearer the first stretch kept clear (the middle of the top without one): a few stand loosely round it, each at its own
## distance, and many fill the top outward from it. A thing
## taller than the rule's `low` keeps out of the strip between a clear stretch and the viewer: what lies there is looked at over
## it.
##
## EACH THING'S SPOT IS ITS OWN NUMBER'S AND THOSE BEFORE IT: one added after moves none of them.
##
## Pure: footprints as rectangles across (x) and toward the viewer (y), meters. Test: tests/world/spread_unit.gd.

## Spots drawn for a thing, and how far from its nearest neighbor one need be to be as good as any where the rule writes no
## `room` (m).
const TRIES := 240
const FAR := 0.22
## The share of the rule's `room` a pulled thing wants, drawn between these by its number.
const ROOM_LEAST := 0.5
const ROOM_MOST := 1.6
## What a spot in another thing or a stretch kept clear loses against any clear one.
const IN_ANOTHER := 100.0


## A thing's `spread` as it is written ([param told]: `over` and `clear` as `[x0, z0, x1, z1]`, `clear` one or a list, `gap`,
## `low`, `room`: how far from its nearest neighbor a spot need be to be as good as any, `pull`: how much room a thing gives up
## to stand a meter nearer the middle) made a rule: `{over: Rect2, clear: Array[Rect2], gap, low, room, pull, toward: Rect2,
## tops}` - [param ground] the set's surfaces ([Resting]), of which those with an outline are the `tops` a thing must stand
## wholly on.
static func rule_of(told: Dictionary, ground: Array) -> Dictionary:
	var clear: Array[Rect2] = []
	var c: Variant = told.get("clear", [])
	if c is Array and not (c as Array).is_empty():
		for one: Variant in (c if (c as Array)[0] is Array else [c]):
			clear.append(_rect(one))
	var over := _rect(told.get("over", [-0.5, -0.5, 0.5, 0.5]))
	return {"over": over, "clear": clear, "gap": float(told.get("gap", 0.02)),
		"low": float(told.get("low", 0.0)), "room": maxf(float(told.get("room", FAR)), 0.0),
		"pull": maxf(float(told.get("pull", 0.0)), 0.0),
		"toward": clear[0] if not clear.is_empty() else Rect2(over.get_center(), Vector2.ZERO),
		"tops": ground.filter(func(s: Dictionary) -> bool: return not (s.get("outline", PackedVector2Array()) as PackedVector2Array).is_empty())}


static func _rect(v: Variant) -> Rect2:
	var a: Array = v if v is Array and (v as Array).size() == 4 else [0.0, 0.0, 0.0, 0.0]
	return Rect2(float(a[0]), float(a[1]), float(a[2]) - float(a[0]), float(a[3]) - float(a[1])).abs()


## Where a thing whose footprint is [param foot] (about its own place) and which stands [param high] tall stands by [param rule]
## ([method rule_of]) among the footprints [param taken], drawn with [param number]: its place across and toward the viewer. Where
## no spot is clear of them all, the one least in them.
static func spot(foot: Rect2, high: float, rule: Dictionary, taken: Array, number: int) -> Vector2:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var over: Rect2 = rule["over"]
	var gap := float(rule["gap"])
	var pull := float(rule.get("pull", 0.0))
	var toward: Rect2 = rule.get("toward", Rect2(over.get_center(), Vector2.ZERO))
	var room := float(rule.get("room", FAR))
	if pull > 0.0:
		room *= rng.randf_range(ROOM_LEAST, ROOM_MOST)
	var kept: Array = (rule["clear"] as Array).duplicate()
	if high > float(rule["low"]) and float(rule["low"]) > 0.0:
		for c: Rect2 in rule["clear"]:
			kept.append(Rect2(c.position.x, c.end.y, c.size.x, maxf(over.end.y - c.end.y, 0.0)))
	var best := over.get_center()
	var best_score := -INF
	for i in TRIES:
		var p := Vector2(rng.randf_range(over.position.x - foot.position.x, over.end.x - foot.end.x),
			rng.randf_range(over.position.y - foot.position.y, over.end.y - foot.end.y))
		var here := Rect2(foot.position + p, foot.size)
		if not _on_tops(here, rule["tops"]):
			continue
		var near := INF
		for t: Variant in kept:
			near = minf(near, apart(here, t))
		for t: Variant in taken:
			near = minf(near, apart(here, t))
		# (a spot in another thing is worse than any clear one, however near the middle)
		var score := minf(near - gap, room) - pull * maxf(apart(here, toward), 0.0) - (IN_ANOTHER if near < gap else 0.0)
		if score > best_score:
			best_score = score
			best = p
			if pull <= 0.0 and score >= room:
				break
	return best


## How far apart rectangles [param a] and [param b] are (m): below 0, how far one is in the other.
static func apart(a: Rect2, b: Rect2) -> float:
	var dx := maxf(a.position.x - b.end.x, b.position.x - a.end.x)
	var dy := maxf(a.position.y - b.end.y, b.position.y - a.end.y)
	if dx > 0.0 and dy > 0.0:
		return Vector2(dx, dy).length()
	return maxf(dx, dy)


## Whether every corner of [param r] is over one of [param tops] (surfaces with outlines; none: anywhere).
static func _on_tops(r: Rect2, tops: Array) -> bool:
	if tops.is_empty():
		return true
	for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		if not tops.any(func(s: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(corner, s["outline"])):
			return false
	return true

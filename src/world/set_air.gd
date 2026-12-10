extends RefCounted
class_name SetAir

## SetAir - the air a sticker book's set stands in, blowing on its people's hair and cloth ([member CelPuppet.wind]): one wind
## planned once for the set from its air row (data/figures/sticker_book.json `airs`: a wind as [method Winds.sanitize] reads one,
## and its `reach`) and the episode's seed ([method Winds.plan]), and at each moment how hard it blows along the picture, signed
## by the side it blows toward. A pure function of show time: a scrub, an export and the live show blow the same.
##
## Test: tests/legacy/bespoke/sticker_book_check.gd.

## The wind as planned ([method Winds.plan]).
var plan := {}
## The way it blows across the picture: 1 toward its right, -1 toward its left.
var side := 1.0
## How far its strongest pushes what blows most, a share of a drawing's height.
var reach := 0.0


## The air of air row [param row] planned for set [param key] of an episode of seed [param seed].
static func of(row: Dictionary, seed: int, key: int) -> SetAir:
	var out := SetAir.new()
	out.plan = Winds.plan(Winds.sanitize(row), hash([seed, key, "set air"]))
	out.side = 1.0 if (out.plan["dir"] as Vector2).x >= 0.0 else -1.0
	out.reach = clampf(float(row.get("reach", 0.0)), 0.0, 1.0)
	return out


## How hard it blows along the picture at show time [param t]: 0 still to 1 the strongest, signed by [member side].
func wind_at(t: float) -> float:
	return side * Winds.strength_at(plan, t)


## Puppet [param pup] handed the air at show time [param t]: the wind, the time its wave travels by, and the reach.
func blow(pup: CelPuppet, t: float) -> void:
	pup.wind = wind_at(t)
	pup.wind_t = t
	pup.wind_reach = reach

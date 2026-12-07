extends RefCounted
class_name PathKey

## PathKey - one key of a way through time ([ActTrack]'s `path` law, a point's `keys` in [PointWay]): how far through the act it
## falls (`at`, 0-1) and what holds there - a value for a scalar channel (a number or a formula, [WorkLaws.num]), a move `by`
## (centimeters off where the thing began), a `turn` (degrees about x, y and z), or a named `place` it passes. Made once by
## [Motions]; read, never written, once the acts are bound.

var at := 0.0
var has_value := false
var value: Variant = 0.0          # a number, or a formula `{f, lo, hi}`
var has_by := false
var by := Vector3.ZERO
var has_turn := false
var turn := Vector3.ZERO
var has_place := false
var place: Variant = null         # a point by name, or [x, y, z] centimeters on the table


## A key at [param u] moved [param move] centimeters.
static func by_at(u: float, move: Vector3) -> PathKey:
	var k := PathKey.new()
	k.at = u
	k.has_by = true
	k.by = move
	return k


## The key as it is written out (a tool's reply, a test): only what it holds.
func to_dict() -> Dictionary:
	var out := {"at": at}
	if has_value:
		out["value"] = value
	if has_by:
		out["by"] = by
	if has_turn:
		out["turn"] = turn
	if has_place:
		out["place"] = place
	return out

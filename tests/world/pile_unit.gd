extends "res://tests/unit_ok_case.gd"

## pile_unit - flat things lying on a floor and on each other ([Pile]). No renderer.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=pile_unit`)
##
## - Two things apart both lie on the floor, flat (the control for the rest: nothing under them).
## - A thing laid over another wholly lies on its top, flat; laid first instead, it lies on the floor and the other on it.
## - A thing laid half over another's end lies as high as its middle's support and tips toward the end it lies over.
## - A thing turned a quarter round is held by its turned outline: a point inside its length but past its width is not under it.

const CARD := Vector2(0.07, 0.12)
const T := 0.0004


func _initialize() -> void:
	print("pile_unit")
	var apart := _pile([Vector2(0, 0), Vector2(0.3, 0)], [0.0, 0.0], [0.0, 1.0])
	_ok(_all(apart["lies"], 0.0) and _all(apart["tip"], 0.0) and _all(apart["lean"], 0.0),
		"two things apart both lie on the floor, flat (%s)" % str(apart["lies"]))
	var over := _pile([Vector2(0, 0), Vector2(0, 0)], [0.0, 0.0], [0.0, 1.0])
	var under := _pile([Vector2(0, 0), Vector2(0, 0)], [0.0, 0.0], [1.0, 0.0])
	_ok(is_equal_approx(over["lies"][1], T) and is_zero_approx(over["lies"][0]) and is_zero_approx(over["tip"][1])
		and is_equal_approx(under["lies"][0], T) and is_zero_approx(under["lies"][1]),
		"one over the other lies on its top, flat; laid first, the other lies on it (%s; %s)"
			% [str(over["lies"]), str(under["lies"])])
	# the second's near half over the first's far end: its near corners are held up, its far ones on the floor
	var half := _pile([Vector2(0, 0), Vector2(0, -0.06)], [0.0, 0.0], [0.0, 1.0])
	_ok(is_equal_approx(half["lies"][1], T) and half["tip"][1] < -0.1,
		"half over another's end it lies as high as its middle's support and tips toward it (%.4f m, tip %.2f degrees)"
			% [half["lies"][1], half["tip"][1]])
	var turned := Pile._holds(Vector2.ZERO, PI * 0.5, CARD, Vector2(0.05, 0.0))
	var across := Pile._holds(Vector2.ZERO, PI * 0.5, CARD, Vector2(0.0, 0.05))
	_ok(turned and not across, "a thing turned a quarter round holds what lies along its turned length, not past its width")
	quit(1 if _fails > 0 else 0)


func _pile(at: Array, turns: Array, order: Array) -> Dictionary:
	var places := PackedVector2Array()
	var tu := PackedFloat32Array()
	var sizes := PackedVector2Array()
	var th := PackedFloat32Array()
	var ord := PackedFloat32Array()
	for k in at.size():
		places.append(at[k])
		tu.append(float(turns[k]))
		sizes.append(CARD)
		th.append(T)
		ord.append(float(order[k]))
	return Pile.settled(places, tu, sizes, th, ord)


func _all(a: PackedFloat32Array, v: float) -> bool:
	for x in a:
		if absf(x - v) > 1e-6:
			return false
	return true

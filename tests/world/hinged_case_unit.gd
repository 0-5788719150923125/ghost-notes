extends "res://tests/unit_ok_case.gd"

## hinged_case_unit - two boards and the panel between them, opened and shut ([HingedCase]): a box file, its boards thin and far
## apart.
##
## - Lying open, both boards lie flat, each half the panel's width out, the panel flat between them; shut, the front lies face
##   down over the back with the gap between them and the panel stands upright.
## - Anywhere between, the panel's two long edges stay on the boards' hinges: the case never comes apart (control: a panel left
##   flat as the case shuts leaves them).
## - Closed over its other side the front lies where it lay open, and the back comes over it.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=hinged_case_unit`)

const FLOOR := 0.5
const THICK := 0.02
const GAP := 0.4


func _init() -> void:
	var file := HingedCase.new(FLOOR, THICK, GAP)
	var half := (GAP + THICK) * 0.5
	var open := file.lies(1.0, 0.1)
	_ok(open.turns.is_equal_approx(Transform3D.IDENTITY) and absf(open.front.x - (0.1 - half)) < 1e-6
		and absf(open.back.x - (0.1 + half)) < 1e-6
		and open.panel.basis.is_equal_approx(Basis.IDENTITY), "lying open, flat")
	var shut := file.lies(0.0, 0.0)
	# (a point on the inside of the front board, a hand from the hinge)
	var inside := shut.turns * (shut.front + Vector3(-0.3, FLOOR, 0.0))
	_ok(inside.distance_to(Vector3(0.3, FLOOR + GAP, 0.0)) < 1e-5 and absf(shut.panel.basis.x.y) > 0.999,
		"shut, over the back by its gap (%s)" % inside)
	var apart := 0.0
	var flat := 0.0
	for k in 21:
		var lie := file.lies(float(k) / 20.0, 0.0)
		var hinge := lie.turns * (lie.front + Vector3(0.0, FLOOR - THICK * 0.5, 0.0))
		var other := lie.back + Vector3(0.0, FLOOR - THICK * 0.5, 0.0)
		apart = maxf(apart,
			maxf((lie.panel * Vector3(-half, 0, 0)).distance_to(hinge), (lie.panel * Vector3(half, 0, 0)).distance_to(other)))
		flat = maxf(flat, Vector3(-half, FLOOR - THICK * 0.5, 0.0).distance_to(hinge))
	_ok(apart < 1e-5 and flat > 0.1, "its hinges hold all the way (%.6f; control: a panel left flat, %.2f)" % [apart, flat])
	var front := file.over(0.0) * (shut.turns * (shut.front + Vector3(-0.3, FLOOR, 0.0)))
	var back := file.over(0.0) * (shut.back + Vector3(0.3, FLOOR, 0.0))
	_ok(absf(front.y - FLOOR) < 1e-5 and front.x < 0.0 and back.y > FLOOR + GAP - 1e-5 and back.x < 0.0
		and file.over(1.0).is_equal_approx(Transform3D.IDENTITY), "over its other side (%s under %s)" % [front, back])
	quit(0 if _fails == 0 else 1)

extends "res://tests/unit_ok_case.gd"

## cycled_unit - rows whose copies go through the same moves on one beat ([Cycled]):
##
## - a copy is where its moves say at their moments, halfway between two in between, and round again after the last;
## - one move that goes on evenly is a third of the way at a third of the time (control: one that starts softly is not);
## - each copy is so far behind the one before it, and all are where they were a whole round later;
## - a thing handed on ends where the next one stands as it begins;
## - it turns and grows about the point it is told, which stays where it is;
## - copies only carried, and all at once, are moved as one (control: those a share of the round apart are not);
## - a row cut up by distance still moves each copy as itself (control: the row has copies whose moves are not alike);
## - only the drawings the eye is given and has before it are told (control: one in range is);
## - moves out of their order are refused.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=cycled_unit`)

var _held: Array[Node3D] = []

const BOX := AABB(Vector3(-0.1, 0.0, -0.1), Vector3(0.2, 0.4, 0.2))


func _init() -> void:
	var up := _going({"every": 10.0, "apart": 0.25, "moves": [{"at": 0.0}, {"at": 0.5, "by": [0, 20, 0]}]})
	_ok(_by(up, 0.0, 0).is_zero_approx() and _by(up, 5.0, 0).is_equal_approx(Vector3(0, 0.2, 0)), "it is where its moves say")
	_ok(_by(up, 2.5, 0).is_equal_approx(Vector3(0, 0.1, 0)) and _by(up, 7.5, 0).is_equal_approx(Vector3(0, 0.1, 0)),
		"...between two, and back to the first")
	_ok(_by(up, 12.5, 1).is_equal_approx(_by(up, 10.0, 0)) and _by(up, 3.3, 0).is_equal_approx(_by(up, 13.3, 0)),
		"each behind the one before, round after round")
	var belt := _going({"every": 9.0, "moves": [{"at": 0.0, "even": true}, {"at": 1.0, "by": [90, 0, 0]}]})
	var soft := _going({"every": 9.0, "moves": [{"at": 0.0}, {"at": 1.0, "by": [90, 0, 0]}]})
	_ok(absf(_by(belt, 3.0, 0).x - 0.3) < 0.001, "a belt is a third of the way at a third of the time")
	_ok(absf(_by(soft, 3.0, 0).x - 0.3) > 0.03, "CONTROL: what starts softly is not")
	_ok(_by(belt, 8.9999, 0).distance_to(_by(belt, 9.0, 1) + Vector3(0.9, 0, 0)) < 0.001, "it ends where the next one begins")
	var lid := _going({"every": 4.0, "about": [0, 30, 5],
		"moves": [{"at": 0.0}, {"at": 0.5, "tilt": 80, "turn": 30, "size": 2.0, "tall": 0.5}]})
	var said := {"every": 2.4, "moves": [{"at": 0.0}, {"at": 0.5, "by": [0, 20, 0]}]}
	var crowd := _going(said.merged({"uneven": 0.6}))
	var drill := _going(said)
	var apart := 0.0
	var alike := 0.0
	for k in 40:
		apart = maxf(apart, _by(crowd, k * 0.31, 0).distance_to(_by(crowd, k * 0.31, 1)))
		alike = maxf(alike, _by(drill, k * 0.31, 0).distance_to(_by(drill, k * 0.31, 1)))
	_ok(apart > 0.05, "told to be uneven, each keeps its own time: %.3f m" % apart)
	_ok(alike < 0.0001, "CONTROL: else they are as one")
	var hinge := Vector3(0, 0.3, 0.05)
	_ok((lid.moved(2.0, 0) * hinge).distance_to(hinge) < 0.0001 and (lid.moved(2.0, 0) * Vector3.ZERO).distance_to(Vector3.ZERO)
		> 0.1,
		"it turns and grows about its point")
	_ok(not Cycled.problems({"moves": [{"at": 0.5}, {"at": 0.2}]}, "x").is_empty()
		and not Cycled.problems({"moves": []}, "x").is_empty(), "moves out of order, or none, are refused")
	_ok(Cycled.problems({"moves": [{"at": 0.2}, {"at": 0.5}]}, "x").is_empty(), "CONTROL: and these are not")
	_ok(belt._whole != null and up._whole == null and lid._whole == null,
		"copies carried all at once move as one; those apart, or that turn, each by itself")
	_cut()
	_seen()
	for c: Cycled in [up, belt, soft, lid]:
		c.free()
	for n in _held:
		n.free()
	quit(0 if _fails == 0 else 1)


# A drawing that holds the last two copies of four, and a color each besides.
func _cut() -> void:
	var copies := InstancedProps.Copies.new()
	var now: Array[Transform3D] = []
	for i in 4:
		copies.add(Transform3D(Basis.IDENTITY, Vector3(i, 0, 0)))
		now.append(Transform3D(Basis(Vector3.UP, 0.3 * i), Vector3(0, i, 0)))
	var some := InstancedProps.Copies.new()
	some.take(copies, 2)
	some.take(copies, 3)
	_ok(some.which == PackedInt32Array([2, 3]), "some of them say which they are")
	for i in 2:
		_ok(Cycled.gone(some.xforms, i, some.which, now).origin.is_equal_approx(now[2 + i] * some.xforms[i].origin),
			"copy %d goes as itself" % (2 + i))
	_ok(not Cycled.gone(some.xforms, 0, PackedInt32Array(), now).origin.is_equal_approx(now[2] * some.xforms[0].origin),
		"CONTROL: not said which, it goes as another")


# What the eye has before it is told, and nothing else.
func _seen() -> void:
	var c := _going({"every": 10.0, "apart": 0.25, "moves": [{"at": 0.0}, {"at": 0.5, "by": [0, 20, 0]}]})
	var root := (Engine.get_main_loop() as SceneTree).root
	var eye := Camera3D.new()
	root.add_child(eye)
	root.add_child(c)
	eye.look_at_from_position(Vector3(0.0, 0.5, 6.0), Vector3.ZERO)
	_ok(c._before(eye, c._fills), "copies in front of the eye are told")
	eye.look_at_from_position(Vector3(0.0, 0.5, 6.0), Vector3(0.0, 0.0, 20.0))
	_ok(not c._before(eye, c._fills), "...and none with its back to them")
	var far := MultiMeshInstance3D.new()
	far.custom_aabb = c._fills
	far.visibility_range_end = 3.0
	root.add_child(far)
	eye.look_at_from_position(Vector3(0.0, 0.5, 6.0), Vector3.ZERO)
	_ok(not c._shown(far, eye), "a drawing for nearer than the eye is is not told")
	far.visibility_range_end = 9.0
	_ok(c._shown(far, eye), "CONTROL: one for as far as that is")
	for n: Node in [eye, far, c]:
		n.free()


func _going(said: Dictionary) -> Cycled:
	var copies := InstancedProps.Copies.new()
	copies.xforms.append(Transform3D.IDENTITY)
	copies.xforms.append(Transform3D(Basis.IDENTITY, Vector3(0.9, 0, 0)))
	var node := Node3D.new()
	_held.append(node)
	return Cycled.over(node, copies, BOX, said)


func _by(c: Cycled, t: float, i: int) -> Vector3:
	return c.moved(t, i).origin

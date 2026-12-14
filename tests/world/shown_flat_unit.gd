extends "res://tests/unit_ok_case.gd"

## shown_flat_unit - flat pictures round a top ([ShownFlat]): a game's maps and what is held up there (the `shown` of
## data/played/board.json), and a teacher's charts and a big card, held far off:
##
## - a map slides in to lie where it belongs, and the next over it sends it off; only the last lies there (the control: both are
##   seen as they pass);
## - a picture held comes up square before the lens, fits the frame across in a narrow one, and goes at the next or once it has
##   been seen.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=shown_flat_unit`)

const CLASS := {"laid": {"takes": 3.0, "from": 2.0, "over": 0.5},
	"held": {"size": [1.0, 1.4], "far": 2.0, "across": 0.5, "takes": 1.0, "lasts": 5.0}}

var _when := {1: 10.0, 2: 50.0, 3: 100.0, 4: 103.0, 5: INF}


func _reached(id: int) -> float:
	return float(_when[id])


func _init() -> void:
	_play(Data.read("played", "board")["shown"])
	_play(CLASS)
	print("shown_flat_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _play(row: Dictionary) -> void:
	var root := Node3D.new()
	var f := ShownFlat.new(row)
	f.when = _reached
	f.lay(1, Rect2(0, 0, 1, 1), null, root)
	f.lay(2, Rect2(1, 0, 1, 1), null, root)
	f.hold(3, null, root)
	f.hold(4, null, root)
	f.hold(5, null, root)
	var s := EyeShot.of(Vector3(0, 2, 2), Vector3.ZERO, 40.0)
	var one := f.laid[0].node
	var two := f.laid[1].node
	f.tick(9.0, s, 1.5)
	_ok(not one.visible, "nothing before it is laid")
	f.tick(10.01, s, 1.5)
	_ok(one.visible and one.position.z < 0.5 - float(f.row["laid"]["from"]) * 0.9, "it slides in from the far side")
	f.tick(20.0, s, 1.5)
	_ok(one.position.is_equal_approx(Vector3(0.5, float(f.row["laid"]["over"]), 0.5)) and not two.visible,
		"to lie where it belongs")
	f.tick(50.0 + float(f.row["laid"]["takes"]) * 0.5, s, 1.5)
	_ok(one.visible and two.visible, "control: both are seen as they pass")
	f.tick(60.0, s, 1.5)
	_ok(not one.visible and two.visible, "only the last lies there")
	var takes := float(f.row["held"]["takes"])
	var up := f.held[0].node
	for aspect: float in [1.5, 0.5]:
		f.tick(100.0 + takes, s, aspect)
		var at := s.transform().affine_inverse() * up.position
		var lens := Cameras.lens(40.0, aspect).x
		var across := float(f.row["held"]["size"][0]) / (2.0 * -at.z * lens)
		_ok(up.visible and Vector2(at.x, at.y).length() < 1e-4 and across <= float(f.row["held"]["across"]) + 1e-4,
			"held before the lens, fitting it (%.2f)" % across)
	f.tick(103.0 + takes + 0.01, s, 1.5)
	_ok(not up.visible and f.held[1].node.visible and not f.held[2].node.visible, "the next takes it away")
	f.tick(103.0 + float(f.row["held"]["lasts"]) + takes + 0.01, s, 1.5)
	_ok(not f.held[1].node.visible, "and it goes once it has been seen")
	root.free()

extends "res://tests/unit_ok_case.gd"

## The sea thrown up the rocks (src/world/surf_spray.gd): a unit of tests/world/world_units_check.gd (`-- --only=surf_spray_unit`)
##
## - A burst stands at each place struck, none nearer another than they may be, the hardest struck kept.
## - Each hands its shader the swell's own turn there, and stands facing out from the rock.
## - Where nothing is struck there is none (the control).


func _hit(x: float, much: float) -> Swell.Hit:
	var hit := Swell.Hit.new()
	hit.at = Vector2(x, 10.0)
	hit.out = Vector2(0.0, 1.0)
	hit.waves = PackedVector2Array([Vector2(much, 0.0), Vector2(0.0, much * 0.5)])
	return hit


func _init() -> void:
	var swell := Swell.new()
	swell.rates = PackedFloat32Array([0.6, 0.7])
	_ok(SurfSpray.node(swell, 0.0) == null, "CONTROL: nothing struck, nothing thrown")
	swell.hits = [_hit(0.0, 1.0), _hit(3.0, 2.0), _hit(40.0, 0.5)]
	var at := SurfSpray.places(swell)
	_ok(at.size() == 2 and at[0].at.x == 3.0, "two too near are one, the harder struck: %d" % at.size())
	var node := SurfSpray.node(swell, 2.0)
	_ok(node.multimesh.instance_count == 2, "a burst each")
	var buffer := node.multimesh.buffer
	_ok(buffer.size() == 32 and is_equal_approx(buffer[12], 2.0) and is_equal_approx(buffer[15], 1.0),
		"told the swell's turn there")
	_ok(is_equal_approx(buffer[10], 1.0) and is_equal_approx(buffer[7], 0.02), "facing out from the rock, on the water")
	node.free()
	quit(1 if _fails > 0 else 0)

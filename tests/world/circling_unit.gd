extends "res://tests/unit_ok_case.gd"

## The world's eye circling what stands (src/world/circling_part.gd `shot`): a unit of tests/world/world_units_check.gd
## (`-- --only=circling_unit`)
##
## - with no wander it circles the middle of what stands at its height and distance in widths of it, round at its speed.
##   Control: a city twice as wide is circled twice as far out and as high.
## - with wander its height and distance move, never by more than a fifth.
## - a pure function of show time: one moment, one shot; nothing standing yet, the width it is given.

const BOX := AABB(Vector3(-1.0, 0.0, -0.8), Vector3(2.0, 0.3, 1.6))


func _init() -> void:
	_round()
	_wanders()
	_pure()
	print("circling_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _entry(more := {}) -> Dictionary:
	var e := {"sort": "circle", "wander": 0.0}
	e.merge(more, true)
	return e


func _round() -> void:
	var e := _entry({"height": 1.0, "reach": 1.5, "speed": 3.0, "start": 0.0})
	var a := CirclingPart.shot(0.0, e, BOX)
	var flat := Vector2(a.eye.x - a.at.x, a.eye.z - a.at.z)
	_ok(absf(flat.length() - 3.0) < 0.001 and absf(a.eye.y - a.at.y - 2.0) < 0.001,
		"it circles 1.5 widths out and 1 width up (%.3f out, %.3f up)" % [flat.length(), a.eye.y - a.at.y])
	_ok(Vector2(a.at.x, a.at.z).length() < 0.001, "it looks at the middle of what stands")
	var b := CirclingPart.shot(30.0, e, BOX)
	var turned := rad_to_deg(Vector2(a.eye.x, a.eye.z).angle_to(Vector2(b.eye.x, b.eye.z)))
	_ok(absf(absf(turned) - 90.0) < 0.1, "in 30 s at 3 degrees a second it goes a quarter round (%.2f)" % turned)
	var wide := CirclingPart.shot(0.0, e, AABB(BOX.position * 2.0, BOX.size * 2.0))
	_ok(absf(Vector2(wide.eye.x, wide.eye.z).length() - 6.0) < 0.001, "control: twice as wide, twice as far out")


func _wanders() -> void:
	var e := _entry({"height": 1.0, "reach": 1.5, "wander": 1.0})
	var lo := INF
	var hi := -INF
	var moved := false
	for i in 120:
		var s := CirclingPart.shot(i * 2.0, e, BOX)
		var up := s.eye.y - s.at.y
		lo = minf(lo, up)
		hi = maxf(hi, up)
		moved = moved or absf(up - 2.0) > 0.05
	_ok(moved and lo > 2.0 * 0.8 and hi < 2.0 * 1.2, "with wander it rises and falls, within a fifth (%.3f to %.3f)" % [lo, hi])


func _pure() -> void:
	var e := _entry({"wander": 0.5})
	var a := CirclingPart.shot(17.25, e, BOX)
	var b := CirclingPart.shot(17.25, e, BOX)
	_ok(a.eye == b.eye and a.at == b.at and a.fov == b.fov, "one moment, one shot")
	var empty := CirclingPart.shot(0.0, e, AABB(), 2.0)
	_ok(empty.eye.length() > 1.0 and empty.at == Vector3.ZERO, "with nothing standing it circles the width it is given")

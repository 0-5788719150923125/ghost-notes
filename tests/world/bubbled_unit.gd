extends "res://tests/unit_ok_case.gd"

## bubbled_unit - what lets go of bubbles now and then ([Bubbled]):
##
## - a row that says `bubbles` has them at the top of as many of its copies as it says, spread among them (control: one that does
##   not, none);
## - each of those has numbers of its own, drawn from where it stands, and its bubbles leave one after another; as they were laid
##   is nothing to when they do (control: numbered along a row in even steps, every fifth keeps time with the first);
## - what a row asks for is shared among its kinds;
## - none waits less than its bubbles take to rise (control: one asked to wait longer waits that long).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=bubbled_unit`)


func _init() -> void:
	var copies := InstancedProps.Copies.new()
	for i in 10:
		copies.xforms.append(Transform3D(Basis(), Vector3(i, 0, 0)))
	var box := AABB(Vector3(-0.1, 0, -0.1), Vector3(0.2, 0.4, 0.2))
	_ok(Bubbled.of("a", null, copies, box) == null, "CONTROL: a row that says nothing has none")
	var node := Bubbled.of("a", {"most": 5, "many": 4, "up": 1.0}, copies, box)
	var mm := node.multimesh
	var told := Bubbled.strings(Bubbled.places(copies, box, 5, 1.0), 4)
	_ok(mm.instance_count == 20, "a string for each of five of them: %d" % mm.instance_count)
	var places := {}
	var owns := {}
	for i in mm.instance_count:
		places[Vector3(told[i * 16 + 3], told[i * 16 + 7], told[i * 16 + 11])] = true
		owns[told[i * 16 + 12]] = true
	_ok(places.size() == 5 and places.keys().all(func(p: Vector3) -> bool: return is_equal_approx(p.y, 0.4)),
		"...from the tops of five: %s" % [places.keys()])
	_ok(owns.size() == 5, "...each with a number of its own")
	var row := PackedVector3Array()
	for i in 600:
		row.append(Vector3(i * 0.3, 0.0, 0.0))
	var of := Bubbled.strings(row, 1)
	var mine := PackedFloat32Array()
	var even := PackedFloat32Array()
	for i in 600:
		mine.append(of[i * 16 + 12])
		even.append(fposmod((i + 1) * 0.6180339887 * 31.7, 1.0))
	_ok(_in_step(mine) < 0.2 and _in_step(even) > 0.9,
		"they keep no time together: %.2f of them do with one near by; CONTROL: %.2f"
		% [_in_step(mine), _in_step(even)])
	var few := Bubbled.of("a", {"most": 5, "many": 4}, copies, box, 0.4)
	_ok(few.multimesh.instance_count == 8, "one kind of a row has its share of them: %d" % few.multimesh.instance_count)
	few.free()
	_ok(told[16 + 13] > told[13], "...and one bubble after another")
	_ok(node.custom_aabb.end.y > 0.4 + 9.0, "it is seen as far as they rise")
	node.free()
	_ok(Bubbled.waits(2.0, 10.0, 0.5) > 20.0, "none waits less than they take to rise: %.1f" % Bubbled.waits(2.0, 10.0, 0.5))
	_ok(is_equal_approx(Bubbled.waits(90.0, 10.0, 0.5), 90.0), "CONTROL: one that waits long waits as it is told")
	quit(0 if _fails == 0 else 1)


# How many of numbers `of`, laid in a row, are within a twentieth of the one five along from them.
func _in_step(of: PackedFloat32Array) -> float:
	var many := 0
	for i in of.size() - 5:
		var off := absf(of[i] - of[i + 5])
		many += int(minf(off, 1.0 - off) < 0.05)
	return float(many) / (of.size() - 5)

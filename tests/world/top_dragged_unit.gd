extends "res://tests/unit_ok_case.gd"

## top_dragged_unit - the things on a top seen from above, picked and dragged ([TopDragged]), on a stool with a jar and a lamp
## (tests/fixtures/plans/stool.json):
##
##   a unit of tests/world/world_units_check.gd (`-- --only=top_dragged_unit`)
##
## - A point of the top drawn is the point read back, whatever the size it is shown at.
## - A click on a thing's foot picks it, and one on the bare top picks nothing (the control).
## - A drag says how far the thing went in meters, the top's own way; let go where it was taken up, it says nothing (the control).

const R := 0.04


func _init() -> void:
	var of: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/plans/stool.json"))
	var things: Array = []
	for t: Dictionary in (of["set"] as Dictionary)["things"]:
		var at := Vector2(float(t["at"][0]), float(t["at"][1])) * 0.01
		things.append({"name": t["name"], "at": at, "bb": Rect2(at - Vector2(R, R), Vector2(R, R) * 2.0),
			"foot": PackedVector2Array([at + Vector2(-R, -R), at + Vector2(R, -R), at + Vector2(R, R), at + Vector2(-R, R)])})
	var top := TopDragged.new()
	top.show_plan({"things": things})
	var picked: Array = []
	var moved: Array = []
	top.picked.connect(func(n: String) -> void: picked.append(n))
	top.moved.connect(func(n: String, by: Vector2) -> void: moved.append([n, by]))
	var name := String((things[0] as Dictionary)["name"])
	for size: Vector2 in [Vector2(300, 220), Vector2(700, 500)]:
		top.size = size
		top._fit()
		# (dragged at the size before, it stands where it was put)
		var jar: Vector2 = (top.data["things"][0] as Dictionary)["at"]
		_ok(top.to_top(top.to_control(jar)).distance_to(jar) < 0.0005, "a point is read back where it is drawn, at %s" % size)
		picked.clear()
		moved.clear()
		_press(top, Vector2(0.0, 0.3), true)
		_press(top, Vector2(0.0, 0.3), false)
		_ok(picked.is_empty() and moved.is_empty(), "control: the bare top picks nothing")
		_press(top, jar, true)
		_press(top, jar, false)
		_ok(picked == [name] and moved.is_empty(), "a click picks the thing there, and moves nothing: %s %s" % [picked, moved])
		_press(top, jar, true)
		var drag := InputEventMouseMotion.new()
		drag.position = top.to_control(jar + Vector2(0.05, -0.02))
		top._gui_input(drag)
		_press(top, jar + Vector2(0.05, -0.02), false)
		_ok(moved.size() == 1 and moved[0][0] == name and (moved[0][1] as Vector2).distance_to(Vector2(0.05, -0.02)) < 0.002,
			"a drag says how far it went: %s" % [moved])
	top.free()
	print("top_dragged_unit: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	quit(0 if _fails == 0 else 1)


func _press(top: TopDragged, at: Vector2, down: bool) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = down
	b.position = top.to_control(at)
	top._gui_input(b)

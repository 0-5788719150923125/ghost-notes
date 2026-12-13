extends "res://tests/unit_ok_case.gd"

## room_shell_unit - the room a set stands in ([RoomShell]), of two sizes: seen from anywhere inside, every way out meets a wall
## (CONTROL: with one wall taken away, one does not), nothing of it stands in the room, and all of it wears one stuff.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=room_shell_unit`)


func _init() -> void:
	for row: Dictionary in [{"half": [3.0, 2.0], "high": 2.4, "middle": -0.5}, {"half": [1.0, 4.0], "high": 5.0}]:
		var r := RoomShell.row_of(row)
		var room := RoomShell.build(r, 3)
		var inside := AABB(Vector3(-float(r["half"][0]), 0.0, float(r["middle"]) - float(r["half"][1])),
			Vector3(float(r["half"][0]) * 2.0, float(r["high"]), float(r["half"][1]) * 2.0)).grow(-0.001)
		var walls := _walls(room)
		var free := walls.all(func(w: AABB) -> bool: return not w.intersects(inside))
		var shut := _closed(walls, inside)
		walls.remove_at(3)
		var stuff := {}
		for c: MeshInstance3D in room.get_children():
			stuff[c.material_override] = true
		_ok(free and shut and not _closed(walls, inside) and stuff.size() == 1,
			"%s by %s: shut on every side, its walls outside it, of one stuff (CONTROL: a wall away, it is open)" % r["half"])
		room.free()
	print("room_shell_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _walls(room: Node3D) -> Array[AABB]:
	var out: Array[AABB] = []
	for c: MeshInstance3D in room.get_children():
		out.append(c.transform * c.mesh.get_aabb())
	return out


static func _closed(walls: Array[AABB], inside: AABB) -> bool:
	for way: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var from := inside.get_center()
		if not walls.any(func(w: AABB) -> bool: return w.intersects_segment(from, from + way * 20.0) != null):
			return false
	return true

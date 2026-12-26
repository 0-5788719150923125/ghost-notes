extends "res://tests/unit_ok_case.gd"

## world_bill_unit - what a world costs to draw, counted ([WorldBill]):
##
## - what is in the frame and within its range is counted, all its copies' triangles, by row; what is behind the eye, or handed
##   over by then, is not (control: turned to it, it is);
## - a shadow is counted apart, and wherever the eye looks;
## - ...unless it looks down so close that what throws it is past what the sun's shadows reach for that shot;
## - the dearest moment of a show is the one told, its rows by share, the most first, and the same each time.


func _init() -> void:
	var root := Node3D.new()
	_put(root, "fur member_1 0", Vector3(0.0, 0.0, -10.0), 100)
	_put(root, "fur member_1 1", Vector3(0.0, 0.0, 10.0), 50)
	_put(root, "tower member_2 0", Vector3(0.0, 0.0, -20.0), 10)
	_put(root, "gone member_3 0", Vector3(0.0, 0.0, -30.0), 500).visibility_range_end = 20.0
	_put(root, "tower shade", Vector3(0.0, 0.0, 30.0), 5).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var bill := WorldBill.of(root)
	_ok(bill.size() == 5 and bill.rows == PackedStringArray(["fur", "tower", "gone"]), "each row once (%s)" % [bill.rows])
	var ahead := bill.seen(_eye(Vector3.ZERO, Vector3(0.0, 0.0, -1.0)), 9.0 / 16.0)
	_ok(ahead.triangles == 110 * 12 and ahead.draws == 2 and ahead.shadows == 5 * 12,
		"what is ahead and near enough, and the shadow behind (%d, %d draws, %d)" % [ahead.triangles, ahead.draws, ahead.shadows])
	_ok(int(ahead.by["fur"]) == 1200 and not ahead.by.has("gone"), "...by row")
	var back := bill.seen(_eye(Vector3.ZERO, Vector3(0.0, 0.0, 1.0)), 9.0 / 16.0)
	_ok(back.triangles == 50 * 12, "control: turned round, what was behind (%d)" % back.triangles)
	var near := bill.seen(_eye(Vector3(0.0, 0.0, -15.0), Vector3(0.0, 0.0, -30.0)), 9.0 / 16.0)
	_ok(near.by.has("gone"), "control: nearer, what was too far off")
	var down := bill.seen(_eye(Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -0.01)), 9.0 / 16.0)
	_ok(down.shadows == 0, "looking down close, the shadow of what is far off is not drawn (%d)" % down.shadows)
	var shots := ShownShots.new(PackedVector2Array([Vector2(0.0, 10.0)]), func(t: float) -> EyeShot:
		return _eye(Vector3.ZERO, Vector3(0.0, 0.0, -1.0 if t > 5.0 else 1.0)), 9.0 / 16.0)
	var worst := bill.worst(WorldBill.eyes(shots, 10.0), shots.aspect)
	_ok(worst.t > 5.0 and worst.triangles == ahead.triangles, "the dearest moment of a show (%.1f)" % worst.t)
	var told := worst.told()
	_ok((told["by"] as Dictionary).keys() == ["fur", "tower"] and told
		== bill.worst(WorldBill.eyes(shots, 10.0), shots.aspect).told(),
		"told by share, the same again (%s)" % [told])
	_ok(WorldBill.used(told, {"fur": "Moss"})[0].values["row_fur"] == "87%", "a person reads it")
	_ok(WorldBill.used({}, {}).is_empty() and WorldBill.line({}).is_empty(), "no bill says nothing")
	root.free()
	quit(1 if _fails > 0 else 0)


static func _eye(from: Vector3, to: Vector3) -> EyeShot:
	var e := EyeShot.new()
	e.eye = from
	e.at = to
	e.fov = 40.0
	return e


static func _put(root: Node3D, named: String, at: Vector3, copies: int) -> MultiMeshInstance3D:
	var top := Node3D.new()
	top.name = named
	top.position = at
	root.add_child(top)
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.mesh = BoxMesh.new()
	m.multimesh.instance_count = copies
	m.custom_aabb = AABB(Vector3.ONE * -0.5, Vector3.ONE)
	top.add_child(m)
	return m

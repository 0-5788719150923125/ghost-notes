extends SceneTree

## work_track_check - recorded motion played by the work ([Work]: a `track` law, [method Work.sampled], [method Work.track_at]): a
## motion made once, looked up at show time, in a set that is no table. It holds:
##
## - a recording is read back at its samples exactly, its turn slerped between them, held at its ends;
## - an act whose track is a recording has its thing where the recording has it at each moment of the act, and posed there by the
##   tick (its node, under the set's root); before the act the thing stands where it was set (the control: the recording is not
##   applied outside its act);
## - the work names no table: a set handed only its root and its things.
##
##   godot --headless --path . --script tests/world/work_track_check.gd

var _fails := 0


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	# a recording: a short arc and a quarter turn, 300 samples a second for 2 s
	var xfs: Array = []
	for i in 601:
		var u := float(i) / 600.0
		xfs.append(Transform3D(Basis(Vector3.UP, u * PI * 0.5), Vector3(sin(u * PI) * 0.3, 0.5 + u * 0.2, -0.4)))
	var rec := Work.sampled(xfs)
	var at_150: Transform3D = Work.track_at(rec, 0.5)
	var between: Transform3D = Work.track_at(rec, 0.5 + 0.5 / 300.0)
	_ok(at_150.origin.is_equal_approx((xfs[150] as Transform3D).origin)
		and at_150.basis.is_equal_approx((xfs[150] as Transform3D).basis)
		and between.origin.is_equal_approx(((xfs[150] as Transform3D).origin + (xfs[151] as Transform3D).origin) * 0.5)
		and Work.track_at(rec, 9.0).origin.is_equal_approx((xfs[600] as Transform3D).origin)
		and Work.track_at(rec, -1.0).origin.is_equal_approx((xfs[0] as Transform3D).origin),
		"a recording reads back at its samples, between them as they lie, and held at its ends")
	# a set with one thing, its act a recording
	var root := Node3D.new()
	get_root().add_child(root)
	var node := Node3D.new()
	node.position = Vector3(0.1, 0.0, 0.0)
	root.add_child(node)
	var work := Work.new()
	work.set_root = root
	work.take({"name": "block"}, {"size": AABB(Vector3(-0.02, 0.0, -0.02), Vector3(0.04, 0.04, 0.04))}, node)
	var track := rec.duplicate()
	track.merge({"law": "track", "_ch": "t0:pose", "_ti": 0, "between": Vector2(0.0, 1.0)})
	work.build({"acts": [{"name": "lift", "beat": "intro", "under": false, "length": 2.0, "tracks": [track]}], "found": true}, 0)
	var times := work.rehearse(1.0)
	var t0 := float((times["lift"] as Array)[0])
	var during: Transform3D = work.value("t0:pose", t0 + 0.5)
	work.tick(t0 + 0.5)
	var drawn := node.transform
	var before: Transform3D = work.value("t0:pose", t0 - 0.5)
	_ok(during.origin.is_equal_approx(at_150.origin) and during.basis.is_equal_approx(at_150.basis)
		and drawn.is_equal_approx(at_150),
		"the act's thing is where its recording has it (%s), and the tick poses it there" % during.origin)
	_ok(before.origin.is_equal_approx(Vector3(0.1, 0.0, 0.0)), "the control: before its act it stands where it was set (%s)"
		% before.origin)
	root.queue_free()
	print("work_track_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)

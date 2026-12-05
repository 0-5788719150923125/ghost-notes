extends SceneTree

## tripod_lens_check - the eye a tripod holds sees through its camera's own Lens ([method TripodPart.tick], the Camera card's At
## the table, [constant Cameras.REGISTRY] `lens`), else through the lens the table was made with. It holds:
##
## - the control: with no Lens set (0), the eye keeps the episode's own lens;
## - a Lens set is the eye's lens;
## - a game's shot keeps its own lens over it;
## - a Lens put back to 0 gives the episode's own lens back.
##
##   godot --headless --path . --script res://tests/world/tripod_lens_check.gd

var _fails := 0


class Shot:
	extends RefCounted
	func shot_at(_t: float, base: Transform3D) -> Transform3D:
		return base
	func fov_at(_t: float) -> float:
		return 29.0


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	var f := Format.new()
	root.add_child(f)
	var feed := ShowFeed.new()
	root.add_child(feed)
	f.feed = feed
	var cam := Camera3D.new()
	root.add_child(cam)
	f.world_camera = cam
	var tp := TripodPart.new()
	tp.format = f
	tp.settings = {"camera": "table"}
	var base := Transform3D(Basis.looking_at(Vector3(0.0, -0.6, -0.8)), Vector3(0.0, 0.5, 0.4))
	var own := 41.3

	tp.tick(0.0, base, Vector3.ZERO, null, own)
	_ok(is_equal_approx(cam.fov, own), "the control: no Lens set, the eye keeps the episode's own lens (%.2f)" % cam.fov)

	feed.cameras = [{"sort": "table", "lens": 60.0}]
	tp.tick(0.0, base, Vector3.ZERO, null, own)
	_ok(is_equal_approx(cam.fov, 60.0), "the At the table camera's Lens is the eye's (%.2f)" % cam.fov)

	tp.tick(0.0, base, Vector3.ZERO, Shot.new(), own)
	_ok(is_equal_approx(cam.fov, 29.0), "a game's shot keeps its own lens (%.2f)" % cam.fov)

	feed.cameras = [{"sort": "table", "lens": 0.0}]
	tp.tick(0.0, base, Vector3.ZERO, null, own)
	_ok(is_equal_approx(cam.fov, own), "a Lens put back to 0 gives the episode's own lens back (%.2f)" % cam.fov)

	tp.free()
	f.queue_free()
	feed.queue_free()
	cam.queue_free()
	await process_frame
	print("tripod_lens_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)

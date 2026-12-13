extends "res://tests/unit_case.gd"

## page_camera_unit - the page camera's numbers ([PageCameraPart], [PageShot]), with no renderer.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=page_camera_unit`)
##
## - Every format whose definition names the page camera names a row of [Cameras] of its own, and that row declares every field
##   the camera reads (control: a row of another format's is not its own; a sort that does not exist is reported).
## - How close it comes follows its row: the novel's and the tablet's from a little over half way at Camera 0 to the whole way at
##   Camera 2, the desk's and the Letter's the whole way at any Camera (control: the same row with the dial cut off keeps its
##   own).
## - Tilt is paid for in distance: a page seen more steeply keeps its size in the frame (control: the same eye unpaid does not),
##   and the eye stands where its turn has it round the aim.
## - It looks at whatever answers `page_shot`, here a map on a table and no page: at once where it is told on its first frame,
##   on slow springs after, at once again past a jump of the clock (control: the same move with no jump is under way), and with
##   nothing answering it leaves the eye alone.

## A map on a table, two places on it looked at.
class MapTable extends FormatPart:
	var shot := PageShot.new()

	func page_shot() -> PageShot:
		return shot


const FEEL := ["turn", "roll", "tilt", "wander", "wander_roll", "wander_tilt", "breathe", "near", "near_dial", "pace", "dial"]

var _fails := 0


func _init() -> void:
	_rows()
	_closeness()
	_tilt_paid()
	_a_map()
	print("page_camera_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _rows() -> void:
	var named := 0
	for fmt: Variant in Format.REGISTRY:
		var given: Dictionary = Format.part_settings(String(fmt), "page_camera")
		var named_row := false
		for p: Variant in (Format.REGISTRY[fmt] as Dictionary).get("parts", []):
			named_row = named_row or String((p as Dictionary).get("part", "")) == "page_camera"
		if not named_row:
			continue
		named += 1
		var sort := String(given.get("camera", ""))
		_ok(String(Registry.field(Cameras.REGISTRY, sort, "format", "")) == String(fmt),
			"%s's page camera moves by `%s`, which is no row of its own" % [fmt, sort])
		_ok(not Cameras.kept(sort).is_empty(), "%s's page camera row `%s` could be taken off the Camera card" % [fmt, sort])
		for k: Variant in FEEL:
			Cameras.value({"sort": sort}, k)
			_ok(not Cameras.told(sort, k), "%s's row `%s` has no field `%s`" % [fmt, sort, k])
	_ok(named >= 7, "only %d formats name the page camera (the novel, notebook, pop-up book, comic, tablet, Letter and desk)"
		% named)
	# the controls: another format's row is not the tablet's; a sort that does not exist is reported
	_ok(String(Registry.field(Cameras.REGISTRY, "desk", "format", "")) != "tablet",
		"control: the desk's row passes for the tablet's")
	Cameras.value({"sort": "page_camera_unit_none"}, "turn")
	_ok(Cameras.told("page_camera_unit_none", "turn"), "control: a sort that does not exist went unreported")


func _closeness() -> void:
	var book := [PageShot.close_share("book", 0.0), PageShot.close_share("book", 1.0), PageShot.close_share("book", 2.0)]
	_ok(is_equal_approx(book[0], 0.55) and is_equal_approx(book[1], 0.85) and is_equal_approx(book[2], 1.0),
		"the novel comes %s of the way at Camera 0, 1 and 2, not 0.55, 0.85 and all of it" % [book])
	_ok(is_equal_approx(PageShot.close_share("tablet", 0.0), 0.55), "the tablet comes %.2f of the way at Camera 0, not 0.55"
		% PageShot.close_share("tablet", 0.0))
	for sort: Variant in ["desk", "letter"]:
		for sev: Variant in [0.0, 1.0, 2.0]:
			_ok(is_equal_approx(PageShot.close_share(sort, sev), 1.0),
				"the %s comes %.2f of the way at Camera %.0f, not all of it"
				% [sort, PageShot.close_share(sort, sev), sev])
	_ok(is_equal_approx(PageShot.share_of(0.85, 0.3, 0.0, 0.0), 0.85),
		"control: a row the dial does not reach came %.2f of the way at Camera 0" % PageShot.share_of(0.85, 0.3, 0.0, 0.0))


func _tilt_paid() -> void:
	var aim := Vector3(0.1, 0.0, -0.2)
	var size_at := func(eye: Vector3) -> float:
		# a short piece of page along the line of sight's own direction on the desk, as the eye sees it (radians)
		var a := aim - Vector3(0.0, 0.0, 0.01)
		var b := aim + Vector3(0.0, 0.0, 0.01)
		return (a - eye).angle_to(b - eye)
	var flat := PageCameraPart.eye_at(aim, 0.8, 70.0, 0.0, 0.0)
	var steep := PageCameraPart.eye_at(aim, 0.8, 70.0, 6.0, 0.0)
	var unpaid := aim + Vector3(0.0, sin(deg_to_rad(76.0)), cos(deg_to_rad(76.0))) * 0.8
	var at_flat: float = size_at.call(flat)
	_ok(absf(size_at.call(steep) / at_flat - 1.0) < 0.01, "a page seen 6 degrees more steeply is %.3f its size"
		% (size_at.call(steep) / at_flat))
	_ok(absf(size_at.call(unpaid) / at_flat - 1.0) > 0.02, "control: the same eye unpaid keeps the page's size (%.3f)"
		% (size_at.call(unpaid) / at_flat))
	var turned := PageCameraPart.eye_at(aim, 0.8, 70.0, 0.0, 90.0) - aim
	_ok(turned.x > 0.2 and absf(turned.z) < 1e-4, "turned a quarter round, the eye stands at %s from the aim" % turned)


func _a_map() -> void:
	var f := Format.new()
	f.key = "tablet"
	f.feed = ShowFeed.new()
	var map := MapTable.new()
	var cam := PageCameraPart.new()
	cam.settings = {"camera": "tablet", "lead": 0.0}
	cam.format = f
	var eye := Camera3D.new()
	var off := eye.transform
	cam.begin_session()
	cam.after_advance(1.0 / 30.0)
	_ok(eye.transform == off, "control: with nothing to look at, the eye was moved")
	f.parts = [map, cam]
	map.shot.eye = eye
	map.shot.setup = 0.0
	map.shot.calm = 0.0
	map.shot.wide_aim = Vector3(0.4, 0.9, 0.0)
	map.shot.close_aim = Vector3(-0.5, 0.9, 0.2)
	map.shot.wide_dist = 1.5
	map.shot.close_dist = 0.4
	map.shot.now = 1.0
	cam.after_advance(1.0 / 30.0)
	_ok(cam.camera_aim().is_equal_approx(map.shot.wide_aim) and is_equal_approx(cam.distance(), 1.5)
		and (-eye.basis.z).angle_to(map.shot.wide_aim - eye.position) < 1e-3, "the map's first look is at %s from %.2f"
			% [cam.camera_aim(), cam.distance()])
	map.shot.k = 1.0
	map.shot.now += 1.0 / 30.0
	cam.after_advance(1.0 / 30.0)
	var left := cam.camera_aim().distance_to(map.shot.close_aim)
	_ok(left > 0.5, "control: a frame after it turns to the other place, it is already %.3f m from it" % left)
	map.shot.now += 5.0
	cam.after_advance(1.0 / 30.0)
	_ok(cam.camera_aim().distance_to(map.shot.close_aim) < 1e-4, "past a jump of the clock it is still %.3f m away"
		% cam.camera_aim().distance_to(map.shot.close_aim))
	f.parts = []
	eye.free()
	f.free()

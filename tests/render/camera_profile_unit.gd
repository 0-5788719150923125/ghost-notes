extends "res://tests/unit_ok_case.gd"

## camera_profile_unit - the lens a 3D show is seen through ([CameraProfile]).
##
##   a unit of tests/render/render_units_check.gd (`-- --only=camera_profile_unit`)
##
## - As made it leaves a camera what it has. Control: a tilt-shift does not.
## - A tilt-shift's band is where it says up the frame: a point of the ground seen at the band's edge is as far off as it goes
##   soft, for an eye high over it, low, and turned aside; what is looked at is sharp.
## - It blurs the same share of the frame at any size.
## - A macro lens is sharp as deep as it says, and soft behind sooner the less that is. Both at once are never softer than either
##   where both are sharp.
## - The Look's bokeh, with no profile: what is far behind what is looked at goes soft, later the farther it is said to begin, and
##   nothing nearer does; with less and less out there it goes by degrees, never at once. Control: its dial at none leaves the
##   camera as it was.
## - What is out of range or no number is held.


func _initialize() -> void:
	print("camera_profile_unit")
	var cam := Camera3D.new()
	var own := CameraAttributesPractical.new()
	cam.attributes = own
	cam.fov = 40.0
	var lens := CameraAttributesPractical.new()
	CameraProfile.choose({})
	WorldLook.choose({})
	_ok(not CameraProfile.on() and not CameraProfile.dress(cam, Vector3.ZERO, Vector2(1080, 1920), lens) and cam.attributes
		== own,
		"as made a camera keeps what it has")
	CameraProfile.choose({"tilt_shift": 0.7})
	for eye: Vector3 in [Vector3(0, 9, 3), Vector3(2, 1.6, 4), Vector3(0.002, 0.004, 0.003)]:
		cam.transform = Transform3D(Basis.IDENTITY, eye).looking_at(Vector3.ZERO)
		CameraProfile.dress(cam, Vector3.ZERO, Vector2(1080, 1920), lens)
		var off := eye.length()
		var band := lerpf(CameraProfile.BAND.x, CameraProfile.BAND.y, float(CameraProfile.MADE["tilt_band"]))
		var low := _ground(cam, -band)
		var high := _ground(cam, band)
		_ok(absf(lens.dof_blur_near_distance / low - 1.0) < 0.01 and absf(lens.dof_blur_far_distance / high - 1.0) < 0.01
			and lens.dof_blur_near_distance < off and lens.dof_blur_far_distance > off,
			"from %s it goes soft at the band's edges (%.4f to %.4f, the ground there %.4f to %.4f)"
			% [eye, lens.dof_blur_near_distance, lens.dof_blur_far_distance, low, high])
	_ok(cam.attributes == lens, "CONTROL: a tilt-shift dresses it")
	var tall := lens.dof_blur_amount
	CameraProfile.dress(cam, Vector3.ZERO, Vector2(540, 960), lens)
	_ok(is_equal_approx(lens.dof_blur_amount * 2.0, tall), "as wide a share of the frame at half the size")
	var xf := Transform3D(Basis.IDENTITY, Vector3.ZERO).looking_at(Vector3(0, -1, -1))
	var at := Vector3(0, -1, -1)
	var thin := CameraProfile.lens_of(CameraProfile.sanitize({"macro": 1.0, "macro_depth": 0.0}), xf, 0.4, at)
	var deep := CameraProfile.lens_of(CameraProfile.sanitize({"macro": 1.0, "macro_depth": 1.0}), xf, 0.4, at)
	var off := at.length()
	_ok(is_equal_approx(thin.far, off * (1.0 + CameraProfile.DEEP.x))
		and is_equal_approx(deep.near, off * (1.0 - CameraProfile.DEEP.y))
		and thin.far + thin.far_over < deep.far + deep.far_over, "a macro lens is sharp as deep as it says")
	var both := CameraProfile.lens_of(CameraProfile.sanitize({"macro": 0.5, "tilt_shift": 0.5}), xf, 0.4, at)
	_ok(both.near < off and both.far > off, "with both, what is looked at is sharp")
	_ok(CameraProfile.sanitize({"macro": 4.0, "tilt_shift": "much", "noir": 1.0})
		== {"tilt_shift": 0.0, "tilt_band": CameraProfile.MADE["tilt_band"], "macro": 1.0,
			"macro_depth": CameraProfile.MADE["macro_depth"]},
		"what is said is held to what it may be")
	CameraProfile.choose({"tilt_shift": 0.6})
	var plain := CameraAttributesPractical.new()
	CameraProfile.dress(cam, Vector3(0, 0, -10), Vector2(640, 360), plain)
	var pull := CameraAttributesPractical.new()
	pull.dof_blur_far_distance = 1.6
	pull.dof_blur_amount = 0.064
	var mixed := CameraAttributesPractical.new()
	pull.set_meta(CameraProfile.PULLED, 0.999)
	CameraProfile.dress_over(cam, Vector3(0, 0, -10), Vector2(640, 360), mixed, pull)
	_ok(absf(mixed.dof_blur_amount - plain.dof_blur_amount) < plain.dof_blur_amount * 0.01
		and absf(mixed.dof_blur_far_distance - plain.dof_blur_far_distance) < plain.dof_blur_far_distance * 0.01,
		"an opening's pull ends on the profile's lens, never sharp before it")
	pull.set_meta(CameraProfile.PULLED, 0.0)
	CameraProfile.dress_over(cam, Vector3(0, 0, -10), Vector2(640, 360), mixed, pull)
	_ok(is_equal_approx(mixed.dof_blur_far_distance, 1.6), "control: at its start the pull's own lens holds")
	CameraProfile.choose({})
	cam.attributes = own
	WorldLook.choose({"bokeh": 0.6, "bokeh_from": 0.2})
	_ok(CameraProfile.dress(cam, Vector3(0, 0, -10), Vector2(640, 360), lens) and lens.dof_blur_far_enabled
		and not lens.dof_blur_near_enabled,
		"the Look's bokeh softens what is far off, and nothing near")
	var near_from := lens.dof_blur_far_distance
	_ok(near_from > cam.global_position.distance_to(Vector3(0, 0, -10)) if cam.is_inside_tree() else near_from > 0.0,
		"...behind what is looked at")
	cam.set_meta(CameraProfile.SHARE, 0.0)
	CameraProfile.dress(cam, Vector3.ZERO, Vector2(1080, 1920), lens)
	_ok(not lens.dof_blur_far_enabled, "a shot with none of it is sharp however far off")
	cam.remove_meta(CameraProfile.SHARE)
	cam.set_meta(CameraProfile.SHARP, 60.0)
	CameraProfile.dress(cam, Vector3(0, 0, -10), Vector2(640, 360), lens)
	_ok(lens.dof_blur_far_enabled and is_equal_approx(lens.dof_blur_far_distance, 60.0)
		and is_equal_approx(lens.dof_blur_far_transition, 60.0),
			"one sharp as far as it says goes soft past that, whole at twice it")
	cam.remove_meta(CameraProfile.SHARP)
	WorldLook.choose({"bokeh": 0.6, "bokeh_from": 0.8})
	CameraProfile.dress(cam, Vector3(0, 0, -10), Vector2(640, 360), lens)
	_ok(lens.dof_blur_far_distance > near_from * 2.0, "...and farther off the farther it is said to begin")
	cam.set_meta(CameraProfile.SEES, 12.0)
	CameraProfile.dress(cam, Vector3(0, 0, -10), Vector2(640, 360), lens)
	_ok(not lens.dof_blur_far_enabled, "with nothing standing that far off, nothing is softened")
	cam.set_meta(CameraProfile.SEES, 1200.0)
	CameraProfile.dress(cam, Vector3(0, 0, -10), Vector2(640, 360), lens)
	_ok(lens.dof_blur_far_enabled, "control: with something there, it is")
	var full := lens.dof_blur_amount
	var most := 0.0
	var was := 0.0
	for i in 400:
		cam.set_meta(CameraProfile.SEES, lens.dof_blur_far_distance * (0.9 + i * 0.002))
		CameraProfile.dress(cam, Vector3(0, 0, -10), Vector2(640, 360), lens)
		var now := lens.dof_blur_amount if lens.dof_blur_far_enabled else 0.0
		most = maxf(most, absf(now - was))
		was = now
	_ok(most < full * 0.03 and is_equal_approx(was, full), "...and it comes a little at a time: %.3f of it at once"
		% (most / full))
	WorldLook.choose({})
	cam.attributes = own
	_ok(not CameraProfile.dress(cam, Vector3(0, 0, -10), Vector2(640, 360), lens) and cam.attributes == own,
		"control: with none of it the camera keeps what it has")
	cam.free()
	print("camera_profile_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## How far off the ground is that [param cam] sees [param share] of the frame's height over its middle.
func _ground(cam: Camera3D, share: float) -> float:
	var ray := cam.basis * Vector3(0.0, share * 2.0 * tan(deg_to_rad(cam.fov) * 0.5), -1.0)
	return -cam.position.y / ray.y

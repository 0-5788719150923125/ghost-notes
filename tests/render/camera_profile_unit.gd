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
## - What is out of range or no number is held.


func _initialize() -> void:
	print("camera_profile_unit")
	var cam := Camera3D.new()
	var own := CameraAttributesPractical.new()
	cam.attributes = own
	cam.fov = 40.0
	var lens := CameraAttributesPractical.new()
	CameraProfile.choose({})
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
	cam.free()
	print("camera_profile_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## How far off the ground is that [param cam] sees [param share] of the frame's height over its middle.
func _ground(cam: Camera3D, share: float) -> float:
	var ray := cam.basis * Vector3(0.0, share * 2.0 * tan(deg_to_rad(cam.fov) * 0.5), -1.0)
	return -cam.position.y / ray.y

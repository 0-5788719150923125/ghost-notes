extends "res://tests/unit_case.gd"

## free_look_unit - a paused show looked over ([method Format.look_over], [FreeLook], the stage's drag and wheel), on a plain
## format with an eye of the world and one part. It holds:
##
## - any format seen through a camera of the world can be looked over (control: one with no eye cannot, and a look at it does
##   nothing);
## - an eye no part poses turns once and holds, frame after frame (control: it did turn), and a part that reads the eye as
##   it advances reads the show's own, never the look's;
## - an eye a part poses every frame is that pose turned, and the part still reads the show's own;
## - bound to the camera, the eye turns about what the part that flies it looks at (its `look_reach`): turned, it still looks at
##   that point, as far from it as the wheel drew it (control: a point half as far ahead is no longer looked at);
## - a right-drag's lift raises the eye straight up, as it looks, held to its most, and breaks it free: a drag then turns it where
##   it stands (control: the same drag bound to the camera moved it) and a notch of the wheel moves it along where it looks, a
##   tenth of its reach;
## - once it plays the eye eases back to the show's own - most of the way within a few seconds, never in one frame - and the
##   look ends, bound to the camera again (a drag turns it about what it looks at); released, a format looked over is its own at
##   once.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=free_look_unit`)

const REACH := 0.7
const STEP := 1.0 / 30.0

var _fail := 0


## A feed whose pause the test holds.
class HeldFeed extends ShowFeed:
	var held := true

	func paused() -> bool:
		return held


## A part that flies the eye: it says how far ahead it looks, keeps what it read of the eye as it advanced, and poses the eye
## each frame where told to.
class Flies extends FormatPart:
	var poses := false
	var pose := Transform3D()
	var read := Transform3D()

	func look_reach() -> float:
		return REACH

	func advance(_features: Variant, _delta: float, _bookend: float) -> void:
		read = format.world_camera.transform
		if poses:
			format.world_camera.transform = pose


func _init() -> void:
	var feed := HeldFeed.new()
	var bare := Format.new()
	bare.feed = feed
	bare.look_over(0.4, 0.1, 1.2)
	_ok(not bare.can_look() and not bare.looked_over(), "control: a format with no eye of the world is not looked over")
	bare.free()

	var f := Format.new()
	f.feed = feed
	var cam := Camera3D.new()
	var own := Transform3D(Basis.looking_at(Vector3(0.0, -0.5, -0.6), Vector3.UP), Vector3(0.0, 0.5, 0.6))
	cam.transform = own
	f.world_camera = cam
	var part := Flies.new()
	part.format = f
	f.parts.append(part)
	_ok(f.can_look(), "a format seen through a camera of the world can be looked over")

	# an eye no part poses: turned once, held, and read as the show's own
	f.advance(null, STEP, 1.0)
	f.look_over(0.5, 0.15, 1.3)
	f.advance(null, STEP, 1.0)
	var turned := cam.transform
	var drift := 0.0
	var read_own := true
	for i in 40:
		f.advance(null, STEP, 1.0)
		drift = maxf(drift, cam.transform.origin.distance_to(turned.origin))
		read_own = read_own and part.read.is_equal_approx(own)
	_ok(turned.origin.distance_to(own.origin) > 0.1 and drift < 1e-5,
		"an eye no part poses turns once and holds while paused (%.3f m from its own; it drifts %.6f m)"
			% [turned.origin.distance_to(own.origin), drift])
	_ok(read_own, "a part that reads the eye as it advances reads the show's own, never the look's")

	# bound to the camera: about what it looks at
	var at := own.origin - own.basis.z.normalized() * REACH
	var to := (at - turned.origin).normalized()
	var near := own.origin - own.basis.z.normalized() * REACH * 0.5
	_ok(to.dot(-turned.basis.z.normalized()) > 0.9999 and absf(turned.origin.distance_to(at) - REACH * 1.3) < 1e-4,
		"bound to the camera, turned, it still looks at what its part says it looks at, %.2f times as far (%.3f m)"
			% [1.3, turned.origin.distance_to(at)])
	_ok((near - turned.origin).normalized().dot(-turned.basis.z.normalized()) < 0.999,
		"control: a point half as far ahead is no longer looked at")
	f.look_over(0.2, 0.0)
	f.advance(null, STEP, 1.0)
	var orbited := cam.transform.origin.distance_to(turned.origin)
	turned = cam.transform

	# lifted: straight up, held to its most, and broken free
	f.look_over(0.0, 0.0, 1.0, 0.25)
	f.advance(null, STEP, 1.0)
	var lifted := cam.transform
	_ok(lifted.origin.distance_to(turned.origin + Vector3.UP * 0.25) < 1e-4 and lifted.basis.is_equal_approx(turned.basis),
		"a lift raises the eye straight up, as it looks (%.3f m)" % (lifted.origin.y - turned.origin.y))
	f.look_over(0.0, 0.0, 1.0, 100.0)
	f.advance(null, STEP, 1.0)
	_ok(absf(cam.transform.origin.y - turned.origin.y - FreeLook.RISE_MOST) < 1e-4,
		"...held to its most (%.2f m)" % (cam.transform.origin.y - turned.origin.y))
	f.look_over(0.0, 0.0, 1.0, 0.25 - FreeLook.RISE_MOST)
	f.look_over(0.2, 0.0)
	f.advance(null, STEP, 1.0)
	var swung := (-cam.transform.basis.z).angle_to(-lifted.basis.z)
	_ok(cam.transform.origin.is_equal_approx(lifted.origin) and swung > 0.1 and orbited > 0.05,
		"broken free, a drag turns it where it stands (%.2f rad, %.4f m moved; control: bound to the camera, the same drag moved it %.3f m)"
			% [swung, cam.transform.origin.distance_to(lifted.origin), orbited])
	var flown := cam.transform
	f.look_over(0.0, 0.0, 0.9)
	f.advance(null, STEP, 1.0)
	var along := cam.transform.origin - flown.origin
	_ok(along.normalized().dot(-flown.basis.z.normalized()) > 0.9999 and absf(along.length() - 0.1 * REACH) < 1e-4,
		"...and a notch of the wheel moves it along where it looks, a tenth of its reach (%.3f m)" % along.length())
	turned = cam.transform

	# an eye a part poses every frame
	part.poses = true
	part.pose = Transform3D(own.basis, own.origin + Vector3(0.2, 0.0, 0.0))
	var posed_read := true
	for i in 10:
		f.advance(null, STEP, 1.0)
		if i > 0:
			posed_read = posed_read and part.read.is_equal_approx(part.pose)
	_ok(cam.transform.origin.distance_to(turned.origin + Vector3(0.2, 0.0, 0.0)) < 1e-4 and posed_read,
		"an eye a part poses each frame is that pose turned, and the part reads its own pose back")

	# played: eased back
	feed.held = false
	f.advance(null, STEP, 1.0)
	var first := cam.transform.origin.distance_to(part.pose.origin)
	var whole := turned.origin.distance_to(own.origin)
	for i in 120:
		f.advance(null, STEP, 1.0)
	var left := cam.transform.origin.distance_to(part.pose.origin)
	for i in 400:
		f.advance(null, STEP, 1.0)
	_ok(first > whole * 0.8 and left < whole * 0.05 and not f.looked_over() and cam.transform.is_equal_approx(part.pose),
		"once it plays the eye eases back (%.3f m of %.3f after a frame, %.4f m after four seconds) and the look ends"
			% [first, whole, left])
	feed.held = true
	f.look_over(0.2, 0.0)
	f.advance(null, STEP, 1.0)
	_ok(cam.transform.origin.distance_to(part.pose.origin) > 0.05,
		"...bound to the camera again: a drag turns it about what it looks at (%.3f m moved)"
			% cam.transform.origin.distance_to(part.pose.origin))
	f.release()
	f.advance(null, STEP, 1.0)
	feed.held = true
	f.look_over(0.3, 0.0, 1.0)
	f.release()
	f.advance(null, STEP, 1.0)
	_ok(not f.looked_over() and cam.transform.is_equal_approx(part.pose), "released, a format looked over is its own at once")

	f.parts.clear()
	part.free()
	cam.free()
	f.free()
	feed.free()
	print("free_look_unit: %s" % ("ALL OK" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   " + what)
	else:
		_fail += 1
		print("  FAIL: " + what)

extends "res://tests/unit_case.gd"

## Does an arm clamped to a surface's back edge hold a panel where its recipe says ([PanelArm]), mounted by a recipe that is not
## the Dispatch desk's (tests/fixtures/layouts/bench.json, its `arm` row: a 4:3 panel over a bench, a box standing behind it)?
## Each item names its control, which must fail the assertion.
##
## - The panel is held at one of the row's places on its side, turned to the eye, its clamp gripping the back edge the row's
##   `clamp_in` in, clear of the box standing there (control: a clamp set on the box meets it).
## - The arm bends from its clamp to behind the panel, meeting nothing standing and passing through no part of the panel (control:
##   the panel two meters off is out of its reach: no arm, and the worst misfit).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=panel_arm_unit`)

const FIXTURE := "res://tests/fixtures/layouts/bench.json"
const SURFACE := {"w": 1.4, "far": -0.35, "y": 0.9}
const PANEL := Vector3(0.42, 0.3, 0.03)
const GLASS := Vector2(0.38, 0.27)
const EYE := Vector3(0.0, 1.45, 0.9)

var _fails := 0


func _init() -> void:
	var rule: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(FIXTURE)) as Dictionary)["arm"]
	# a box standing at the back on the arm's side, where a clamp nearest behind the panel would grip
	var box := AABB(Vector3(0.36, 0.9, -0.34), Vector3(0.16, 0.2, 0.12))
	var corners := PackedVector3Array()
	for i in 8:
		corners.append(box.get_endpoint(i))
	var standing := {"bodies": {"box": box}, "parts": {"box": [Layout.part_of(corners)]},
		"blocks": {"box": [Layout.block(AABB(Vector3.ZERO, box.size), Transform3D(Basis(), box.position))]}}
	var arm := PanelArm.new(rule, SURFACE, PANEL, GLASS, standing, EYE)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var home := {"aim": Vector3(0.0, 1.0, -0.2), "eye": Vector3(0.0, 1.7, 1.6), "fov": 60.0}
	var close_up := func(glass: Vector3, normal: Vector3) -> Vector3: return glass + normal * 0.5
	var got := arm.place(1.0, r, 0.0, [], close_up, home)
	var xf: Transform3D = got["xf"]
	var clamp: Vector2 = got["clamp"]
	var places: Dictionary = rule["places"]
	var at_place := _among(xf.origin.x, places["x"]) and _among(xf.origin.z, places["z"]) \
		and _among(xf.origin.y - float(SURFACE["y"]), places["h"])
	var facing := (-xf.basis.z).dot((EYE - xf.origin).normalized())
	_ok(at_place and facing < -0.95, "the panel held at one of the row's places, turned to the eye (%s, %.2f)"
		% [xf.origin, facing])
	_ok(is_equal_approx(clamp.y, float(SURFACE["far"]) + float(rule["clamp_in"])) and absf(clamp.x) < float(SURFACE["w"]) * 0.5
		and not arm.clamp_in(clamp), "the clamp grips the back edge, clear of what stands there (%s)" % clamp)
	_ok(arm.clamp_in(Vector2(0.44, -0.32)), "control: a clamp set on the box meets it")

	var joints := arm.fold(xf, clamp)
	_ok(joints.size() == 3 and is_equal_approx((joints[0] as Vector3).x, clamp.x)
		and is_equal_approx((joints[0] as Vector3).z, clamp.y) and arm.meets(joints) == 0 and arm.through(joints, xf) == 0
		and (xf.affine_inverse() * (joints[2] as Vector3)).z < 0.0,
		"the arm bends from its clamp to behind the panel, through nothing (%d joints)" % joints.size())
	var off := Transform3D(xf.basis, xf.origin + Vector3(0.0, 0.0, 2.0))
	_ok(arm.fold(off, clamp).is_empty() and arm.misfit(off, clamp, [], close_up, home) >= 10000.0,
		"control: a panel two meters off is out of the arm's reach")
	print("panel_arm_unit: %s (%d failures)" % ["ALL OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


static func _among(v: float, row: Array) -> bool:
	for x: Variant in row:
		if absf(v - float(x)) < 1.0e-4:
			return true
	return false

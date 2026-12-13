extends "res://tests/unit_ok_case.gd"

## sight_fit_unit - a thing held over a surface stands where it is seen and hides least ([SightFit]), by two recipes that are not
## the Dispatch desk's:
##
## A PANEL ON AN ARM (tests/fixtures/layouts/bench.json's `arm`: a 4:3 panel over a bench, a box standing behind it), the shipped
## arm's own chain ([method PropRig.chain] of `monitor_arm`):
## - Held at one of the row's places on its side, turned to the eye, the arm's foot on the back edge clear of the box (control: a
##   foot set on the box meets it).
## - The arm bends from its foot to behind the panel, meeting nothing and through no part of the panel (control: the panel two
##   meters off is out of reach: no pose, the worst misfit).
## - THE PROP STANDS AS IT WAS SOLVED: posed at the values found, its `head` is at the chain's last point (control: posed at rest,
##   it is not).
##
## A LAMP OVER A PAGE (tests/fixtures/layouts/reading_lamp.json: a shade held facing down, its foot between the eye and the page):
## - The shade hides no more of the page than its sight allows, its chain meeting nothing (control: with `hides` at nought the
##   shortest reach wins and covers the page).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=sight_fit_unit`)

const BENCH := "res://tests/fixtures/layouts/bench.json"
const LAMP := "res://tests/fixtures/layouts/reading_lamp.json"
const SURFACE := {"w": 1.4, "far": -0.35, "y": 0.9}
const EYE := Vector3(0.0, 1.45, 0.9)


func _init() -> void:
	_panel()
	_lamp()
	print("sight_fit_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _row(path: String) -> Dictionary:
	return SightFit.row_of((JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary)["arm"])


static func _box(box: AABB) -> Dictionary:
	var corners := PackedVector3Array()
	for i in 8:
		corners.append(box.get_endpoint(i))
	return {"bodies": {"box": box}, "parts": {"box": [Layout.part_of(corners)]},
		"blocks": {"box": [Layout.block(AABB(Vector3.ZERO, box.size), Transform3D(Basis(), box.position))]}}


static func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	return r


func _panel() -> void:
	print("-- a panel on an arm")
	var row := _row(BENCH)
	var size := Vector3(0.42, 0.3, 0.03)
	var held := {"size": size, "face": Vector2(0.38, 0.27), "grip": Vector3(0, 0, -size.z * 0.5 - float(row["grip_back"]))}
	var rig := PropRig.new(PropMakes.made("monitor_arm", {}, 3))
	var holder := rig.chain(PackedStringArray(row["chain"]), String(row["tip"]), String(row["foot"]))
	var scene := {"surface": SURFACE, "side": 1.0, "eye": EYE, "sights": [],
		"standing": _box(AABB(Vector3(0.36, 0.9, -0.34), Vector3(0.16, 0.2, 0.12))),
		"eyes": func(glass: Vector3, normal: Vector3) -> Vector3: return glass + normal * 0.5,
		"home": {"aim": Vector3(0.0, 1.0, -0.2), "eye": Vector3(0.0, 1.7, 1.6), "fov": 60.0}}
	var got := SightFit.place(row, held, holder, scene, _rng())
	var xf: Transform3D = got["xf"]
	var foot: Vector2 = got["foot"]
	var places: Dictionary = row["places"]
	_ok(_among(xf.origin.x, places["x"]) and _among(xf.origin.z, places["z"]) and _among(xf.origin.y - 0.9, places["h"])
		and xf.basis.z.dot((EYE - xf.origin).normalized()) > 0.95, "held at one of the row's places, turned to the eye (%s)"
			% xf.origin)
	_ok(is_equal_approx(foot.y, -0.35 + float(row["foot_in"])) and absf(foot.x) < 0.7
		and not SightFit.foot_meets(row, holder, foot, scene),
		"its foot grips the back edge, clear of what stands there (%s)" % foot)
	_ok(SightFit.foot_meets(row, holder, Vector2(0.44, -0.32), scene), "control: a foot set on the box meets it")
	var points: PackedVector3Array = got["points"]
	_ok(not points.is_empty() and SightFit.meets(row, points, scene) == 0 and SightFit.through(row, points, held, xf) == 0
		and (xf.affine_inverse() * points[points.size() - 1]).z < 0.0,
			"the arm bends from its foot to behind the panel, through nothing")
	var off := Transform3D(xf.basis, xf.origin + Vector3(0, 0, 2))
	var none := SightFit.reached(row, holder, held, off, foot, scene)
	_ok((none["values"] as PackedFloat32Array).is_empty() and SightFit.misfit(row, held, off, none, scene) >= 10000.0,
		"control: a panel two meters off is out of the arm's reach")

	if points.is_empty():
		return
	var at_rest: Vector3 = rig.point("head")
	var feeds := {}
	for i in (row["chain"] as Array).size():
		feeds[row["chain"][i]] = (got["values"] as PackedFloat32Array)[i]
	rig.pose(0.0, feeds)
	var stood := points[points.size() - 1] - Vector3(foot.x, 0.9, foot.y)
	var foot_at: Vector3 = rig.point("foot")
	_ok(((rig.point("head") as Vector3) - foot_at).distance_to(stood) < 0.002 and (at_rest - foot_at).distance_to(stood) > 0.02,
		"the prop posed at the values found stands as it was solved (control: at rest it does not)")
	rig.node.free()


func _lamp() -> void:
	print("-- a lamp over a page")
	var row := _row(LAMP)
	var held := {"size": Vector3(0.14, 0.14, 0.1), "grip": Vector3(0, 0, -0.14)}
	var holder := {"tip": Vector3(0, 0.03, 0.4), "joints": [
		{"slide": false, "at": Vector3(0, 0.03, 0), "axis": Vector3.UP, "range": Vector2(-180, 180)},
		{"slide": false, "at": Vector3(0, 0.03, 0), "axis": Vector3.LEFT, "range": Vector2(0, 120)},
		{"slide": false, "at": Vector3(0, 0.03, 0.22), "axis": Vector3.LEFT, "range": Vector2(-150, 0)}],
		"foot": {"outline": Layout.box(Vector2(-0.06, -0.06), Vector2(0.06, 0.06)), "lo": 0.0, "hi": 0.03}}
	var page := PackedVector3Array()
	for i in 5:
		for j in 7:
			page.append(Vector3(-0.1 + 0.05 * i, 0.751, -0.14 + 0.28 * j / 6.0))
	var eye := Vector3(0.0, 1.2, 0.5)
	var sight := Layout.sight(page, eye, "page", 0.1)
	var scene := {"surface": {"w": 1.2, "far": 0.1, "y": 0.75}, "side": 1.0, "eye": eye, "sights": [sight],
		"standing": {"bodies": {}, "parts": {}, "blocks": {}}}
	var got := SightFit.place(row, held, holder, scene, _rng())
	var bare := row.duplicate(true)
	bare["weights"]["hides"] = 0.0
	var short := SightFit.place(bare, held, holder, scene, _rng())
	_ok(not (got["values"] as PackedFloat32Array).is_empty() and _hid(held, got["xf"], sight) <= 0.1
		and SightFit.meets(row, got["points"], scene) == 0 and SightFit.through(row, got["points"], held, got["xf"]) == 0,
		"the shade leaves the page in sight, its arms meeting nothing (%.2f of it hidden)" % _hid(held, got["xf"], sight))
	_ok(_hid(held, short["xf"], sight) > 0.1,
		"control: nothing charged for what it hides, the shortest reach covers the page (%.2f)"
		% _hid(held, short["xf"], sight))


static func _hid(held: Dictionary, xf: Transform3D, sight: Dictionary) -> float:
	var size: Vector3 = held["size"]
	return Layout.hidden([Layout.block(AABB(-size * 0.5, size), xf)], sight)


static func _among(v: float, row: Array) -> bool:
	return row.any(func(x: Variant) -> bool: return absf(v - float(x)) < 1.0e-4)

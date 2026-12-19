extends "res://tests/unit_ok_case.gd"

## A place a piece of land was lifted out of (src/geometry/torn_land.gd) and the land that has one: a unit of
## tests/geometry/geometry_units_check.gd (`-- --only=torn_land_unit`)
##
## - Its crater goes down from the rim in level shelves to a level floor as deep as it says (control: the land with none is as
##   high there as round it), dry though it lies under the land's water.
## - Aboard, the land is the piece's turf, as high over the land as it says.
## - Nothing is stood across its rim or a shelf's edge; places laid on its shelves each have one under them, facing its middle.
## - A grown town with its heart outside keeps out of it, one with its heart on its floor keeps in (control: the land with none,
##   whose town crosses the same ground).
## - The land's own mesh has no face over it, and its crater's and its piece's close on it.

const TORN := {"at": [40, -20], "size": 400, "deep": 120, "floor": 0.5, "steps": 4, "ragged": 0.5, "piece": 160, "up": 60,
	"thick": 80, "hill": 0}


func _init() -> void:
	var land := _land(true)
	var whole := _land(false)
	_shape(land, whole)
	_stood(land)
	_towns(land, whole)
	_drawn(land)
	print("torn_land_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _land(torn: bool) -> Landform:
	var said := {"shape": "plain", "height": 0, "water": {"level": -10}}
	if torn:
		said["torn"] = [TORN]
	return Landform.of(said, 3, 300.0, 1000.0)


func _shape(land: Landform, whole: Landform) -> void:
	_ok(Landform.problems({"torn": [TORN]}).is_empty() and Landform.problems({"torn": [{"size": 3}]}).size() == 1
		and Landform.problems({"torn": [{"at": [0, 0], "wide": 3}]}).size() == 1, "one is told by its numbers, and where it is")
	_ok(absf(land.height_at(40, -20) + 120.0) < 0.5 and absf(whole.height_at(40, -20)) < 0.5
		and absf(land.height_at(600, 0)) < 0.5, "its floor lies as deep as it says (%.1f cm)" % land.height_at(40, -20))
	var t := land.torn[0]
	var levels := {}
	for k in 200:
		var r := t.rim(0.7) * float(k) / 200.0
		var p := t.middle + Vector2(cos(0.7), sin(0.7)) * r
		var h := snappedf(land.height_at(p.x, p.y), 0.1)
		levels[h] = int(levels.get(h, 0)) + 1
	var level := levels.keys().filter(func(h: float) -> bool: return int(levels[h]) > 10)
	level.sort()
	_ok(level == [-120.0, -90.0, -60.0, -30.0], "four levels down its walls %s" % [level])
	_ok(land.wet_at(40, -20) < 0.0 and whole.wet_at(40, -20) < 0.0, "dry, under the water's level or over it")
	_ok(absf(land.aboard().height_at(40, -20) - 60.0) < 0.5, "aboard, its piece's turf")


func _stood(land: Landform) -> void:
	var t := land.torn[0]
	var at := t.middle + Vector2(1, 0) * t.rim(0.0)
	_ok(land.misplaced(at, 8, 8, 0) and not land.misplaced(at + Vector2(30, 0), 8, 8, 0)
		and not land.misplaced(t.middle, 8, 8, 0), "nothing stands across its rim")
	_ok(land.aboard().misplaced(t.middle + Vector2(90, 0), 30, 30, 0) and not land.aboard().misplaced(t.middle, 30, 30, 0),
		"nor out past its piece's edge")
	var pts := Layouts.shelves({"spacing": 9.0, "lane": 3.0}, t)
	var held := 0
	var faces := 0
	for i in pts.count():
		var p := pts.at[i]
		if not land.misplaced(p, pts.lot[i].x, pts.lot[i].y, pts.yaw[i]):
			held += 1
		var look := Vector2(sin(deg_to_rad(pts.yaw[i])), cos(deg_to_rad(pts.yaw[i])))
		if look.dot((t.middle - p).normalized()) > 0.98:
			faces += 1
	_ok(pts.count() > 200 and held > pts.count() * 0.97 and faces == pts.count(),
		"%d places on its shelves, %d with a shelf under all of them" % [pts.count(), held])


func _towns(land: Landform, whole: Landform) -> void:
	var lay := {"use": "grown", "size": [900, 900], "at": [0, 0], "hearts": [[-260, 0]], "plot": [8, 8], "block": [24, 60]}
	var outside := _town(lay, land)
	var floor := _town(lay.merged({"hearts": [[40, -20]]}, true), land)
	_ok(outside.x > 100 and outside.y == 0 and floor.y > 20 and floor.x == 0 and _town(lay, whole).y > 20,
		"a town keeps to its side of the rim: %s outside, %s within" % [outside, floor])


# How many streets' ends town [param lay] has outside the crater's floor, and on it.
func _town(lay: Dictionary, land: Landform) -> Vector2i:
	var site := StreetGrowth.Site.new()
	site.land = land
	var t := _land(true).torn[0]
	var out := Vector2i.ZERO
	for p in Layouts.points(lay, 5, Layouts.NOT_TILED, [], 1.0, site).streets:
		if t.shelf_at(p.x, p.y) == t.shelves() - 1:
			out.y += 1
		elif not t.holds(p.x, p.y):
			out.x += 1
	return out


func _drawn(land: Landform) -> void:
	var t := land.torn[0]
	var at := land.mesh().surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var idx := land.mesh().surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array
	var over := 0
	for i in range(0, idx.size(), 3):
		var mid := (at[idx[i]] + at[idx[i + 1]] + at[idx[i + 2]]) / 3.0 * 100.0
		over += 1 if t.inside(mid.x, mid.z) > 4.0 else 0
	_ok(over == 0, "no face of the land is over it (%d)" % over)
	var meshes := land.torn_meshes()
	var hole := (meshes[0] as Mesh).get_aabb()
	_ok(meshes.size() == 3 and absf(hole.position.y + 1.2) < 0.02 and absf(hole.end.y) < 0.02,
		"its crater runs from its floor up to the land %s" % hole)
	var under := (meshes[2] as Mesh).get_aabb()
	_ok(under.end.y < 0.61 and under.position.y > -0.4 and under.size.y > 0.4, "its earth and its roots hang under its piece %s"
		% under)
	for k in 3:
		var arrays := (meshes[k] as Mesh).surface_get_arrays(0)
		var ok := true
		for n: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			ok = ok and n.is_finite()
		_ok(ok, "its light is sound")

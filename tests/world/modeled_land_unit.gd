extends "res://tests/unit_ok_case.gd"

## modeled_land_unit - a land modeled from data ([LandKind], [ModeledLand]), on a tank's sea bed (tests/fixtures/lands/tank.json),
## unlike the board a game is played on in its size, its grid, its bounds, its colors and its one sort of tree:
##
## - a land is brought into ITS row's bounds: how many of each, how high, what is usual where nothing is said, a sort it has not
##   (the control: the game's board lets the same hill stand higher);
## - built, its ground is as wide as its row says, a hill over it, a river under it at its water, its trees on dry ground and no
##   more of them than it may have; off it is the table;
## - a place stands on flat ground and is in the way of a line through it (the control: not of one over it);
## - a floor has none of the outdoors; the same seed builds the same land, another one another;
## - a sort of tree is its row's parts: its colors, its height.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=modeled_land_unit`)

const LAND := {
	"hills": [{"at": [15, 20], "radius": 8, "height": 99}, {"at": [5, 5]}, {"at": [1, 1]}],
	"rivers": [{"path": [[40, -5], [40, 45]], "depth": 9}, {"path": [[0, 0], [5, 5]]}],
	"lakes": [{"at": [10, 10]}],
	"woods": [{"at": [52, 20], "radius": 7, "trees": 20, "sort": "oak"},
		{"at": [52, 20], "radius": 7, "trees": 20, "sort": "CORAL"}],
	"places": [{"name": "The Wreck", "at": [28, 20],
		"thing": {"name": "a sunken boat", "parts": [{"shape": "box", "size": [4, 3, 4], "material": "wood"}]}},
		{"name": "Another", "at": [5, 35]}],
	"materials": {"wood": {"color": "#8a6a3a"}},
}


func _init() -> void:
	var at := Vector2(2.0, 1.0)
	var tank := LandKind.new(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/lands/tank.json")) as Dictionary, at)
	var safe := tank.sanitize(LAND)
	var hills: Array = safe["hills"]
	_ok(hills.size() == 2 and float(hills[0]["height"]) == 8.0 and float(hills[1]["radius"]) == 5.0 and float(hills[1]["rough"])
		== 0.5
		and (safe["lakes"] as Array).is_empty() and (safe["places"] as Array).size() == 1, "brought into its own bounds (%s)"
			% [hills])
	_ok(String(safe["woods"][0]["sort"]) == "coral" and float(safe["rivers"][0]["depth"]) == 4.0
		and (safe["rivers"] as Array).size() == 1
		and String(safe["colors"]["water"]) == "#113355", "its usual tree, its river no deeper than it may be, its own water")
	_ok(float(LandKind.of("board").sanitize(LAND)["hills"][0]["height"]) == 35.0,
		"control: a game's board lets the hill stand higher")
	_ok(tank.sanitize(safe) == safe and tank.sanitize({"ground": "sky"})["ground"] == "land",
		"made safe twice is the same; no ground there is, is a land")

	var land := ModeledLand.new(tank, LAND, 4)
	var root := land.build()
	var ground := root.get_node("Ground") as MeshInstance3D
	var box := ground.mesh.get_aabb()
	_ok(absf(box.size.x - 0.6) < 1e-4 and absf(box.size.z - 0.4) < 1e-4 and absf(box.get_center().x - at.x) < 1e-4 and land.nx
		== 31, "as wide as its row, where it is put (%s)" % box)
	var up := func(x: float, z: float) -> float:
		var p := tank.world_of(Vector2(x, z))
		return land.height_at(p.x, p.y)
	_ok(float(up.call(15, 20)) > 0.05 + 0.05 and is_equal_approx(float(up.call(40, 20)), 0.04),
		"a hill over it, its river at its water")
	_ok(land.height_at(0.0, 0.0) == 0.0, "off it is the table")
	var corals: Array = land.planted()["coral"]
	var dry := corals.all(func(c: ModeledLand.Stood) -> bool: return c.ground >= 0.0 and c.at.distance_to(Vector2(52, 20)) <= 7.0 and c.at.x < 60.0)
	_ok(corals.size() > 5 and corals.size() <= 30 and dry
		and (root.get_node("Woods").get_child(0) as MultiMeshInstance3D).multimesh.instance_count == corals.size(),
			"its trees on dry ground (%d)" % corals.size())

	var p := tank.world_of(Vector2(28, 20))
	var base := land.height_at(p.x, p.y)
	_ok(absf(land.height_at(p.x + 0.02, p.y) - base) < 1e-4, "the ground is flat under a place")
	_ok(land.blocks(Vector3(p.x - 0.1, base + 0.01, p.y), Vector3(p.x + 0.1, base + 0.01, p.y))
		and not land.blocks(Vector3(p.x - 0.1, base + 0.2, p.y), Vector3(p.x + 0.1, base + 0.2, p.y)),
			"a place is in the way of a line through it, not over it")
	_ok(LandKind.place_at(safe, "wreck") == [28.0, 20.0] and LandKind.place_at(safe, "the reef").is_empty(),
		"a place's name is where it is")
	var img := land.plan_image(120)
	_ok(img.get_size() == Vector2i(120, 80) and img.get_pixel(57, 41).r > 0.6 and img.get_pixel(57, 41).g < 0.2,
		"drawn from above, its place marked")
	root.free()

	_ok(_heights(tank, 4, "land") == _heights(tank, 4, "land") and _heights(tank, 4, "land") != _heights(tank, 5, "land"),
		"a seed is a land")
	var floor := ModeledLand.new(tank,
		{"ground": "floor", "hills": LAND["hills"], "woods": LAND["woods"], "places": LAND["places"]}, 4)
	var bare := floor.build()
	_ok(bare.get_node_or_null("Water") == null and bare.get_node_or_null("Woods") == null and floor.places.size() == 1
		and Array(floor.heights).all(func(h: float) -> bool: return h == 0.0), "a floor is flat and dry, and keeps its places")
	bare.free()

	var coral := land._tree_mesh("coral")
	var colors: PackedColorArray = coral.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	_ok(is_equal_approx(coral.get_aabb().size.y, 1.0) and colors[0].is_equal_approx(Color("#dd5577")),
		"a sort of tree is its row's parts")
	print("modeled_land_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _heights(tank: LandKind, seed_of: int, ground: String) -> PackedFloat32Array:
	var land := ModeledLand.new(tank, {"ground": ground, "hills": LAND["hills"]}, seed_of)
	land.build().free()
	return land.heights

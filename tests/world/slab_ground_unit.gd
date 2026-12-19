extends "res://tests/unit_ok_case.gd"

## slab_ground_unit - the top of the slab a city with no land stands on ([SlabGround]), a unit of
## tests/world/world_units_check.gd (`-- --only=slab_ground_unit`):
##
## - of two broad flat things the one the city stands on is it, at the height its towers stand at, a little in from its edges;
## - the streets cut in it and what stands on it are in its pictures;
## - turned aside, what it ends at lies within it; a ground of it is told all that (control: a city with no slab has none).

const TOWER_BOX := AABB(Vector3(-0.05, 0.0, -0.05), Vector3(0.1, 0.3, 0.1))
const SLAB_BOX := AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 0.1, 1.0))
const ROWS := [
	{"key": "under", "members": [{"thing": "slab"}], "layout": {"use": "one"}, "law": [{"name": "w", "formula": "900"},
		{"name": "d", "formula": "900"}, {"name": "h", "formula": "2"}, {"name": "lift", "formula": "-9"}]},
	{"key": "slab", "members": [{"thing": "slab"}], "layout": {"use": "one"}, "law": [{"name": "w", "formula": "200"},
		{"name": "d", "formula": "160"}, {"name": "h", "formula": "4"}, {"name": "lift", "formula": "-4"}]},
	{"key": "towers", "members": [{"thing": "tower"}], "layout": {"use": "blocks", "size": [180, 140], "block": [12, 20],
		"street": 2, "lots": [2, 3]}, "law": [{"name": "h", "formula": "12"}, {"name": "w", "formula": "3"},
		{"name": "d", "formula": "3"}]}]


func _init() -> void:
	var placed := _placed(ROWS)
	var slab := SlabGround.of(placed)
	var ends: Vector4 = slab.get("ends", Vector4())
	_ok(is_zero_approx(float(slab.get("top", -1.0))) and ends.is_equal_approx(Vector4(-98.5, -78.5, 98.5, 78.5)),
		"the slab the towers stand on (%s cm high, %s)" % [slab.get("top"), ends])
	var lanes := slab.get("lanes") as Image
	var cover := slab.get("cover") as Image
	var streets := 0
	var covered := 0
	if lanes != null and cover != null:
		for y in range(0, lanes.get_height(), 7):
			for x in range(0, lanes.get_width(), 7):
				streets += int(lanes.get_pixel(x, y).r < 0.0)
		for y in cover.get_height():
			for x in cover.get_width():
				covered += int(cover.get_pixel(x, y).r > 0.5)
	_ok(streets > 100 and covered > 20, "its streets and what stands on it are pictured (%d, %d)" % [streets, covered])
	var turned: Array = ROWS.duplicate(true)
	((turned[1] as Dictionary)["law"] as Array).append({"name": "turn", "formula": "30"})
	var aside: Vector4 = SlabGround.of(_placed(turned)).get("ends", Vector4())
	var inside := aside.z > 20.0
	for c: Vector2 in [Vector2(aside.x, aside.y), Vector2(aside.z, aside.y), Vector2(aside.x, aside.w),
		Vector2(aside.z, aside.w)]:
		for way: float in [30.0, -30.0]:
			var q := c.rotated(deg_to_rad(way))
			inside = inside and absf(q.x) < 100.0 and absf(q.y) < 80.0
	_ok(inside, "turned aside, what it ends at is within it (%s)" % aside)
	var ground := GroundLife.ground_of({"slab": slab})
	_ok(ground != null and float(ground.told["slab_top"]) == 0.0 and ground.told["ends"] == ends and ground.told.has("cover"),
		"what lives there is told it")
	if ground != null:
		ground.holds.free()
	var bare := SlabGround.of(_placed([ROWS[2]]))
	_ok(bare.is_empty() and GroundLife.ground_of({"slab": bare}) == null, "control: a city with no slab has none")
	print("slab_ground_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _placed(rows: Array) -> Array[Distribution.Placed]:
	var boxes := {}
	for k: String in Distribution.variants_of(rows):
		boxes[k] = TOWER_BOX if k.contains("tower") else SLAB_BOX
	return Distribution.work(rows, boxes, 11)

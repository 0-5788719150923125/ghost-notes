extends "res://tests/unit_ok_case.gd"

## What stands by a paved road stands at its paving's height ([Kerbside]), a unit of tests/world/world_units_check.gd.
##
## - Over land that slopes across and along a road, houses let into the ground by their law open their doors on the pavement,
##   and none stands under it; one set back has a paved way to its door. Control: with nothing told of the road, each is buried.
## - A lamp on the paving stands on it; what its law sinks stays sunk.
## - A door is found at the front alone.

const HOUSE := AABB(Vector3(-0.02, 0.0, -0.02), Vector3(0.04, 0.06, 0.04))
const LAMP := AABB(Vector3(-0.002, 0.0, -0.002), Vector3(0.004, 0.04, 0.004))
const PAVED := {"of": ["way"], "least": 4.0}


# Land that falls along x and, less, along z.
func _land() -> Landform:
	var land := Landform.new()
	land.spec = {}
	land.grid = 201
	land.rows = 201
	land.rect = Rect2(-200, -200, 400, 400)
	land.heights.resize(201 * 201)
	for j in 201:
		for i in 201:
			land.heights[j * 201 + i] = i * 0.2 + j * 0.12
	land.set("_cell", 2.0)
	return land


func _meshes(door: Vector3) -> Array[Dictionary]:
	var wall := BoxMesh.new()
	wall.size = HOUSE.size
	var leaf := BoxMesh.new()
	leaf.size = Vector3(0.01, 0.02, 0.002)
	return [{"name": "wall", "mesh": wall, "xform": Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0))},
		{"name": "front door", "mesh": leaf, "xform": Transform3D(Basis.IDENTITY, door)}]


func _init() -> void:
	var door := Kerbside.door_of(HOUSE, _meshes(Vector3(0.005, 0.013, 0.019)))
	_ok(is_equal_approx(door.x, 0.125) and is_equal_approx(door.y, 0.05) and is_equal_approx(door.z, 0.25),
		"a door is found where it is: %s" % door)
	_ok(Kerbside.door_of(HOUSE, _meshes(Vector3(0.005, 0.013, -0.019))) == Vector4.ZERO,
		"CONTROL: one at the back is no front door")
	var land := _land()
	var courses := Courses.of([{"key": "way", "through": [[0.0, -190.0], [0.0, 190.0]], "road": 6.0}], 5)
	for set_back: float in [0.0, 2.0]:
		# (houses down both sides, their fronts on the pavement's edge or set back from it)
		var off := 3.0 + 0.7 + 2.0 + set_back
		var rows := Distribution.rows_of({"distributions": [
			{"key": "east", "members": [{"thing": "member"}], "layout": {"use": "along", "points": [[off, -100], [off, 100]],
				"spacing": 6}, "law": [{"name": "turn", "formula": "-90-face"}, {"name": "lift", "formula": "-0.5"}]},
			{"key": "west", "members": [{"thing": "member"}], "layout": {"use": "along", "points": [[-off, -100], [-off, 100]],
				"spacing": 6}, "law": [{"name": "turn", "formula": "90-face"}, {"name": "lift", "formula": "-0.5"}]}]})
		var boxes := {}
		for key: String in ["east", "west"]:
			boxes[Distribution.variant_key("member", 0, key)] = HOUSE
			boxes[LevelGround.TOLD + Distribution.variant_key("member", 0, key)] = true
			boxes[Kerbside.DOOR + Distribution.variant_key("member", 0, key)] = door
		var none: Array[PackedVector3Array] = []
		var forms: Array[RoundForm] = []
		for told: bool in [true, false]:
			var placed := Distribution.work(rows, boxes, 7, land, 0, [], {}, courses, Rect2(), {}, none, forms,
				PAVED if told else null)
			var worst := -INF
			var least := INF
			var high := -INF
			var many := 0
			for p in placed:
				for j in p.count():
					var front := Kerbside.place(door, p.at[j], p.size[j], p.yaw[j])
					var line := Vector2(0.0, front.y)
					var paving := Grades.bench(land, line, 3.7) + RoadStrips.OVER + 0.12
					var under := paving - (p.bottom[j] + door.y * p.size[j].y)
					worst = maxf(worst, under)
					least = minf(least, under)
					high = maxf(high, -under)
					many += 1
			var ways := placed[0].doorway_wide.size() + placed[1].doorway_wide.size()
			if told:
				_ok(many > 50 and worst < 0.02 and high < 0.4,
					"set back %.0f: no door of %d is under its pavement (%.2f) nor far over it (%.2f)"
					% [set_back, many, worst, high])
				_ok(ways == (many if set_back > 0.0 else 0), "...and those set back have a paved way each (%d)" % ways)
				_ok(placed[0].footing != null and placed[0].footing.count() > 0, "...and are walled down to the land")
				var laid := RoadStrips.built(Schema.filled(PAVED, RoadStrips.SCHEMA), placed, courses, land)
				_ok((laid.get_node_or_null("Doorways") != null) == (set_back > 0.0), "...drawn with the roads")
				laid.free()
			else:
				_ok(least > 0.25 and ways == 0, "CONTROL: told of no road, every door is buried (%.2f at the least)" % least)
	var lamps := Distribution.rows_of({"distributions": [
		{"key": "lamps", "members": [{"thing": "member"}],
			"layout": {"use": "along", "points": [[3.3, -60], [3.3, 60]], "spacing": 9}},
		{"key": "stones", "members": [{"thing": "member"}], "layout": {"use": "along", "points": [[3.3, -60], [3.3, 60]],
			"spacing": 9}, "law": [{"name": "lift", "formula": "-0.4"}]}]})
	var stood := Distribution.work(lamps, {Distribution.variant_key("member", 0, "lamps"): LAMP,
		Distribution.variant_key("member", 0, "stones"): LAMP}, 7, land, 0, [], {}, courses, Rect2(), {},
			[] as Array[PackedVector3Array],
		[] as Array[RoundForm], PAVED)
	var off_by := 0.0
	var sunk := true
	for j in stood[0].count():
		var paving := Grades.bench(land, Vector2(0.0, stood[0].at[j].y), 3.7) + RoadStrips.OVER + 0.12
		off_by = maxf(off_by, absf(stood[0].bottom[j] - paving))
	for j in stood[1].count():
		sunk = sunk and stood[1].bottom[j] < land.height_at(stood[1].at[j].x, stood[1].at[j].y)
	_ok(stood[0].count() > 5 and off_by < 0.15, "a lamp on the pavement stands on it (%.2f off)" % off_by)
	_ok(sunk, "CONTROL: what its law sinks stays sunk")
	quit(1 if _fails > 0 else 0)

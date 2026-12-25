extends "res://tests/unit_ok_case.gd"
## A flock and the ground's small creatures as small agents (src/world/flock_body.gd, src/world/critter_body.gd, their kinds in
## data/small_agents/), a unit of tests/world/world_units_check.gd:
##
## - every kind's file is right as its schema says, and draws its values inside their bounds;
## - a flock's length follows how many it is and how far apart they keep, never past its longest (control: one bird's own length
##   is not it), and it flies by that length;
## - a kind with no routine lives on the ground and has no weights (control: a flock and a dragon fly);
## - bodies: a squirrel's four legs and tail, a beetle's six and no tail, each even either side with its feet at the ground;
## - which ground each keeps to is its value: a squirrel off the lanes, static along them (control: set, it changes);
## - an agent of the ground's share of the land's cells follows how many live there;
## - its line, its words and its picture are its own.


func _init() -> void:
	_files()
	_lengths()
	_ground()
	_distances()
	_bodies()
	_said()
	quit(0 if _fails == 0 else 1)


func _of(kind: String, more := {}) -> Dictionary:
	return SmallAgent.clean({"seed": 5, "maker": kind}.merged(more))


func _files() -> void:
	for k: String in ["flock", "squirrel", "beetle", "static"]:
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/small_agents/%s.json" % k))
		var wrong := Schema.problems(raw, SmallAgent.SCHEMA, k, Data.catalogs())
		var out: Array[String] = []
		for s in 40:
			var v := SmallAgent.values_of(_of(k, {"seed": s}))
			for f: String in SmallAgent.fields(k):
				var row := Types.resolve(SmallAgent.fields(k)[f] as Dictionary)
				if String(row.get("control", "")) == "number" \
						and (float(v[f]) < float(row["min"]) - 1e-4 or float(v[f]) > float(row["max"]) + 1e-4):
					out.append(f)
		_ok(wrong.is_empty() and out.is_empty() and SmallAgent.kinds().has(k),
			"%s is a kind as its schema says, its values inside their bounds (%s %s)"
			% [k, str(wrong), str(out)])
	var broken: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/small_agents/flock.json"))
	(broken["proportions"] as Dictionary).erase("wrist")
	_ok(not Schema.problems(broken, SmallAgent.SCHEMA, "flock", Data.catalogs()).is_empty(), "control: one with no wrist is said")


func _lengths() -> void:
	var v := SmallAgent.values_of(_of("flock", {"many": 200, "length": 1.5, "apart": 3.0}))
	var more := v.merged({"many": 600}, true)
	var huge := v.merged({"many": 600, "length": 8.0, "apart": 12.0}, true)
	_ok(FlockBody.reach(more) > FlockBody.reach(v) * 1.3 and is_equal_approx(FlockBody.reach(huge), FlockBody.LONGEST),
		"more of them fill more sky, never past the longest (%.2f, %.2f, %.2f m)" % [FlockBody.reach(v), FlockBody.reach(more),
			FlockBody.reach(huge)])
	var f := SmallAgent.flier(v)
	_ok(is_equal_approx(f.length, FlockBody.reach(v)) and f.length > 0.3 and f.weights.size() > 0,
		"it flies by the flock's length; control: one bird is %.3f m" % (float(v["length"]) * 0.01))
	var eagle := SmallAgent.values_of(_of("raptor", {"length": 30.0}))
	_ok(is_equal_approx(SmallAgent.flier(eagle).length, 0.3), "control: an eagle flies by its own length")
	var coat := FlockBody.coat(v, SmallAgent.kind_of(v)["proportions"], f.length)
	_ok(coat.size() == 1 and (coat[0] as MultiMeshInstance3D).multimesh.instance_count == 200, "two hundred birds are one draw")
	coat[0].free()


func _ground() -> void:
	_ok(not SmallAgent.flies(_of("squirrel")) and not SmallAgent.flies(_of("beetle"))
		and SmallAgent.weights_of(SmallAgent.values_of(_of("squirrel"))).is_empty(), "a squirrel and a beetle live on the ground")
	_ok(SmallAgent.flies(_of("flock")) and SmallAgent.flies(_of("serpent")), "control: a flock and a dragon fly")
	_ok(GroundLife.KEEPS.find(SmallAgent.values_of(_of("squirrel"))["keeps"]) == 0
		and GroundLife.KEEPS.find(SmallAgent.values_of(_of("static"))["keeps"]) == 1
		and GroundLife.KEEPS.find(SmallAgent.values_of(_of("static", {"keeps": "anywhere"}))["keeps"]) == 2,
		"a squirrel keeps off the lanes, static to them; control: set, it changes")
	var few := GroundLife.share({"many": 10.0}, 6.0)
	_ok(is_equal_approx(few * 10000.0 / 36.0, 10.0) and GroundLife.share({"many": 40.0}, 6.0) > few,
		"ten to a square meter are in %.3f of its cells" % few)


# Each size of thing has its own distances, and what drifts as a row is a speck.
func _distances() -> void:
	var last := 0.0
	for k: String in ["germ", "slipper_animalcule", "water_bear", "cheese_mite"]:
		var v := SmallAgent.values_of(_of(k))
		_ok(float(v["shy"]) >= last and float(v["seen_to"]) > float(v["shy"]) * 4.0 and float(v["length"]) < float(v["seen_to"])
			* 0.1,
			"a %s is out from %s to %s" % [k, Measure.said(float(v["shy"])), Measure.said(float(v["seen_to"]))])
		last = float(v["shy"])
		var on := SmallAgent.staged(v, 0.2)
		_ok(is_equal_approx(float(on["seen_to"]), float(v["seen_to"]) * 500.0), "...as far in the model as its scale says")
		_ok(CritterBody.mesh(v, SmallAgent.kind_of(v)["proportions"]).get_faces().size() / 3 < 3000, "...of few enough faces")
	var row := func(thing: String, wanders: Dictionary) -> Dictionary:
		return {"distributions": [{"key": "a", "members": [{"thing": thing}], "wanders": wanders}]}
	var boxes := func(key: String) -> Array[AABB]:
		# (a body with a leg to each side; a lump with a tuft and a grain on it; a lantern, four posts round a flame)
		var of := {"beetle": [[0, 0, 3, 4], [-3, 1, 1, 1], [3, 1, 1, 1], [0, 3, 1, 1]],
			"speck": [[0, 0, 4, 4], [1.6, 0.9, 1.4, 1], [-0.7, 1.8, 0.8, 1]],
			"lantern": [[0, 0, 1, 1], [-2, -2, 0.3, 0.3], [2, -2, 0.3, 0.3], [-2, 2, 0.3, 0.3], [2, 2, 0.3, 0.3]]}
		var out: Array[AABB] = []
		for b: Array in of.get(key, []):
			out.append(AABB(Vector3(b[0] - b[2] * 0.5, 0, b[1] - b[3] * 0.5), Vector3(b[2], 1, b[3])))
		return out
	var stuffs := func(key: String) -> bool: return Wanders.bodied(boxes.call(key))
	_ok(Wanders.alive(row.call("beetle", {}), stuffs).size() == 1
		and Wanders.alive(row.call("speck", {"beats": 1.0}), stuffs).size() == 1,
		"a thing with a body, or wings that beat, is refused as a row that wanders")
	_ok(Wanders.alive(row.call("lantern", {}), stuffs).is_empty(), "CONTROL: a lantern, the same from behind, may drift")
	_ok(Wanders.alive(row.call("speck", {}), stuffs).is_empty() and Wanders.alive(row.call("unknown", {}), stuffs).is_empty()
		and Wanders.alive({"distributions": [{"key": "a", "members": [{"thing": "beetle"}]}]}, stuffs).is_empty(),
		"CONTROL: a speck is not, nor a thing not known, nor one that stands")


func _bodies() -> void:
	for row: Array in [["squirrel", 4, true], ["beetle", 6, false]]:
		var v := SmallAgent.values_of(_of(String(row[0])))
		var m := CritterBody.mesh(v, SmallAgent.kind_of(v)["proportions"])
		var arrays := m.surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var on: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var feet := {}
		var tail := false
		var low := INF
		var aside := Vector2.ZERO
		for i in at.size():
			var part := roundi(c[i].b * CritterBody.SCALE)
			tail = tail or part == CritterBody.Part.TAIL
			low = minf(low, at[i].y)
			if part != CritterBody.Part.TAIL:
				aside = Vector2(minf(aside.x, at[i].x), maxf(aside.y, at[i].x))
			if part in [CritterBody.Part.FORE, CritterBody.Part.HIND] and on[i].y > 0.99:
				feet[Vector2i(signi(int(at[i].x * 1000.0)), roundi(at[i].z * 3.0))] = true
		_ok(feet.size() >= int(row[1]) and feet.size() <= int(row[1]) * 2 and tail == bool(row[2]) and absf(low) < 0.04
			and absf(aside.x + aside.y) < 0.01 and at.size() / 3 < 3000,
			"a %s: its feet on the ground (%.3f), even either side, tail %s (%d faces)" % [row[0], low, tail, at.size() / 3])


func _said() -> void:
	var flock := _of("flock", {"many": 200, "length": 1.5})
	var squirrel := _of("squirrel", {"many": 20.0, "length": 0.9})
	_ok(SmallAgent.line_of(flock).begins_with("Flock of 200, 1.5 m, ") and SmallAgent.line_of(squirrel)
		== "Squirrel, 90 cm, on the ground, about 20 to a square meter", "their lines: %s; %s"
		% [SmallAgent.line_of(flock), SmallAgent.line_of(squirrel)])
	for a: Dictionary in [flock, squirrel]:
		_ok(SmallAgent.read_text(a, SmallAgent.text_of(a))["spec"] == a, "its own words read back are it")
	var seen := {}
	for a: Dictionary in [flock, squirrel, _of("beetle"), _of("static"), _of("serpent")]:
		seen[SmallAgent.picture(a).get_data()] = true
	_ok(seen.size() == 5, "each has a picture of its own")

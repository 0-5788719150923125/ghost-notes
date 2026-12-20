extends SceneTree

## Not a test. The doors of an episode's city measured against the roads before them ([RoadStrips]): for each row of built things,
## how far the pavement of the road each copy stands by is over its doorsill (cm; above 0 the door is buried that deep).
## Headless: one land, and the rows as far as the last one asked for.
##
##   godot --headless --path . --script tests/world/street_doors_probe.gd -- --dir=<an episode's folder> [--seed=N] \
##       [--rows=city,sprawl] [--near=x,z,r (those there told one by one)] \
##       [--within=x,z,r (the asked rows stood there alone: the quick way)] [--as-before (nothing told of roads or doors: the control)] [--parts (each house's parts near its foot)]


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return fallback


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	_run()
	quit()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var dir := _arg("dir", "")
	var seed := int(_arg("seed", dir.get_file()))
	var asked := _arg("rows", "city").split(",")
	var file: Dictionary = TrueLengths.read(dir.path_join("distributions.json"))
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("plan.json")))
	var own: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("own.json")))
	var makes: Dictionary = own["rows"]["set.makes"]
	var courses := Courses.of(file.get("courses", []), seed)
	var rows := Distribution.rows_of(file)
	var last := 0
	for i in rows.size():
		if asked.has(String((rows[i] as Dictionary)["key"])):
			last = i
	rows = rows.slice(0, last + 1)
	var within := _arg("within", "").split(",", false)
	for i in rows.size() if within.size() == 3 else 0:
		if asked.has(String((rows[i] as Dictionary)["key"])):
			rows[i] = (rows[i] as Dictionary).duplicate(true)
			for t: Dictionary in rows[i]["law"]:
				if String(t["name"]) == "keep":
					t["formula"] = "(%s) * step(sqrt((x-(%s))*(x-(%s))+(z-(%s))*(z-(%s))),%s)" \
						% [t["formula"], within[0], within[0],
						within[1], within[1], within[2]]
	var boxes := {}
	var sills := {}
	var doors := {}
	var variants := Distribution.variants_of(rows)
	for vk: String in variants:
		var v: Dictionary = variants[vk]
		var choice := PropMakes.make_for(String(v["thing"]), makes, plan.get("adds", []), "member")
		var sp := PropMakes.spec("member", choice, seed) if not choice.is_empty() else {}
		if sp.is_empty():
			print("no make: ", vk)
			continue
		var thing: Dictionary = (sp["thing"] as Dictionary).duplicate(true)
		thing["warps"] = ((thing.get("warps", []) as Array) if thing.get("warps") is Array else []) + (v["warps"] as Array)
		var safe := Props.sanitize({"things": [thing], "materials": InstancedProps.drawable(sp["materials"])}, ["#ffffff"])
		var b := Props.build((safe["things"] as Array)[0], safe["materials"], hash([seed, vk]), false, true)
		boxes[vk] = b["size"]
		if LevelGround.built(sp["materials"]):
			boxes[LevelGround.TOLD + vk] = true
			if not OS.get_cmdline_user_args().has("--as-before"):
				boxes[Kerbside.DOOR + vk] = Kerbside.door_of(b["size"], InstancedProps.meshes_of(b))
		if v.has("crosses"):
			boxes[Bridging.TOLD + vk] = Bridging.told_of(b["size"], InstancedProps.meshes_of(b), thing.get("bridge"))
		var sill := INF
		for m in InstancedProps.meshes_of(b):
			var box := (m["xform"] as Transform3D) * (m["mesh"] as Mesh).get_aabb()
			if String(m["name"]).to_lower().contains("door"):
				sill = minf(sill, box.position.y - (b["size"] as AABB).position.y)
			if OS.get_cmdline_user_args().has("--parts") and vk.ends_with("#0") and box.position.y < 0.02:
				print("  %s %s y %.4f to %.4f z %.4f to %.4f x %.4f to %.4f" % [vk, m["name"], box.position.y, box.end.y,
					box.position.z, box.end.z, box.position.x, box.end.x])
		doors[vk] = Kerbside.door_of(b["size"], InstancedProps.meshes_of(b))
		sills[vk] = sill / (b["size"] as AABB).size.y if is_finite(sill) else 0.0
		print("%s box %s sill %.3f of its height" % [vk, (b["size"] as AABB).size * 100.0, sills[vk]])
		(b["node"] as Node).free()
	var notes := PackedStringArray()
	var spec := AirField.land_of(file, seed, "#6f7a4a", notes)
	var tiles := Distribution.tiles_of(file)
	var tiers := WorldTiers.for_place("land", DataPath.record(file.get("world")))
	var land := Landform.of(spec, seed, 100.0, Tiles.reach(tiles), courses)
	print("land %d ms" % (Time.get_ticks_msec() - t0))
	var grades := Grades.cut(land, courses)
	var grown := RoadStrips.graded(file.get("roads"), rows, land, seed, courses, grades)
	var placed := Distribution.work(rows, boxes, seed, land, tiles, tiers.get("thin", []),
		ColorSets.of(file.get("colors"), {}), courses, Rect2(), grown, grades.bores, [] as Array[RoundForm],
		null if OS.get_cmdline_user_args().has("--as-before") else file.get("roads"))
	print("placed %d ms" % (Time.get_ticks_msec() - t0))
	var paved: Dictionary = Schema.filled(file["roads"], RoadStrips.SCHEMA)
	var roads := RoadStrips.roads_of(paved, placed, courses)
	var near := Layouts.Buckets.new(RoadStrips.CELL)
	for i in roads.size():
		for q in roads[i].line:
			near.put(q, i)
	var carried := Grades.Carried.new(Distribution.spans_of(placed), grades.bores)
	var by := _arg("near", "").split(",", false)
	for p in placed:
		if not asked.has(p.key):
			continue
		var ks := _which(p, boxes)
		var over := PackedFloat32Array()
		var base := PackedFloat32Array()
		var told := 0
		for j in p.count():
			var door: Vector4 = doors[ks[j]]
			var out := Vector2(0.0, 1.0).rotated(-deg_to_rad(p.yaw[j]))
			var across := Vector2(out.y, -out.x) * door.z * p.size[j].x * 0.5
			var mid := Kerbside.place(door, p.at[j], p.size[j], p.yaw[j])
			var best := INF
			var level := -INF
			for q: Vector2 in [mid - across, mid + across]:
				# (the paving as its mesh has it: between the two cross-sections it lies between)
				var off := INF
				var here := 0.0
				for r in 3:
					for cell in near.ring(q, r):
						for e: Array in cell:
							var road := roads[int(e[1])]
							var k := road.line.find(e[0])
							var half := road.wide * 0.5 + float(paved["pavement"])
							for m: int in [k - 1, k]:
								if m < 0 or m + 1 >= road.line.size():
									continue
								var on := Geometry2D.get_closest_point_to_segment(q, road.line[m], road.line[m + 1])
								var gone := on.distance_to(q) - half
								# (no paving is laid in water, on a bridge or under a hill)
								if land.wet_at(on.x, on.y) > -0.4 or not is_nan(carried.level(on,
										(road.line[m + 1] - road.line[m]).normalized())):
									continue
								if gone < off and (on - q).dot(out) > 0.0:
									off = gone
									here = lerpf(Grades.bench(land, road.line[m], half),
										Grades.bench(land, road.line[m + 1], half),
										on.distance_to(road.line[m]) / maxf(road.line[m].distance_to(road.line[m + 1]), 0.001)) \
										+ RoadStrips.OVER + float(paved["kerb"])
				best = minf(best, off)
				level = maxf(level, here) if off < 2.5 else level
			if best > 2.5:
				continue
			var sill := p.bottom[j] + float(sills[ks[j]]) * p.size[j].y
			over.append(level - sill)
			if level - sill > 0.05 and told < 12:
				told += 1
				print("  under: %s at %s size %s yaw %.0f foot %.2f sill %.2f pavement %.2f, %.2f off"
					% [ks[j], p.at[j], p.size[j], p.yaw[j],
					p.bottom[j], sill, level, best])
			base.append(level - p.bottom[j])
			if by.size() == 3 and p.at[j].distance_to(Vector2(float(by[0]), float(by[1]))) < float(by[2]):
				print("  %s at %s size %s foot %.2f sill %.2f pavement %.2f (%.2f off it): buried %.2f  ground in front %.2f"
					% [ks[j], p.at[j], p.size[j], p.bottom[j], sill, level, best, level - sill,
					land.before(p.at[j], p.size[j].x, p.size[j].z, p.yaw[j])])
		over.sort()
		base.sort()
		var n := over.size()
		if n == 0:
			print("%s: %d, none by a road" % [p.key, p.count()])
			continue
		var deep := 0
		for o in over:
			deep += 1 if o > 0.05 else 0
		print("%s: %d, %d by a road: %d with the door buried over 5 cm; buried by %.2f / %.2f / %.2f / %.2f (tenth, half, nine tenths, most); pavement over the foot %.2f / %.2f / %.2f"
			% [p.key, p.count(), n, deep, over[n / 10], over[n / 2], over[n * 9 / 10], over[n - 1], base[n / 10], base[n / 2],
			base[n * 9 / 10]])
	for p in placed:
		print("%s: %d ways to doors set back" % [p.key, p.doorway_wide.size()] if p.doorway_wide.size() > 0 else "", "")
	print("%d ms" % (Time.get_ticks_msec() - t0))


# Which variant each copy of [param p] is, by its size and place.
func _which(p: Distribution.Placed, _boxes: Dictionary) -> PackedStringArray:
	var at := {}
	for vk: String in p.copies:
		for xf in (p.copies[vk] as InstancedProps.Copies).xforms:
			at[_key((xf * (_boxes[vk] as AABB).get_center()))] = vk
	var out := PackedStringArray()
	for j in p.count():
		var c := Vector3(p.at[j].x, p.bottom[j] + p.size[j].y * 0.5, p.at[j].y) * 0.01
		out.append(String(at.get(_key(c), p.copies.keys()[0])))
	return out


func _key(p: Vector3) -> Vector3i:
	return Vector3i((p * 500.0).round())

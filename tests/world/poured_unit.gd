extends "res://tests/unit_ok_case.gd"

## A unit of its folder's. [Poured] with no bodies: what it says of a row, what it asks to be poured, what [PouredBake] sees of
## things that lie where they are put, those laid over mounds near a camera and nowhere it does not look, and which of them pass
## through a thing stood among them.

const ROW := {"key": "hoard", "members": [{"thing": "coin", "share": 40.0, "long": [30.0, 34.0]},
	{"thing": "urn", "share": 1.0, "long": [160.0, 190.0]}], "poured": {"near": 4000.0, "deep": 3, "rough": 0.5}, "colors": {}}


func _init() -> void:
	_of_a_row()
	_of_what_is_poured()
	_of_what_it_is_kept_under()
	_of_what_is_seen()
	_of_laid()
	_of_what_crosses()
	quit(1 if _fails > 0 else 0)


func _slab(wide: float, tall: float) -> Dictionary:
	var m := BoxMesh.new()
	m.size = Vector3(wide, tall, wide)
	var v := PackedVector3Array()
	var a := m.get_mesh_arrays()
	for i in a[Mesh.ARRAY_INDEX] as PackedInt32Array:
		v.append((a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i])
	var tones := PackedColorArray()
	var slots := PackedByteArray()
	for i in v.size() / 3:
		tones.append(Color.WHITE)
		slots.append(0)
	return {"points": Poured.corners(v), "verts": v, "tones": tones, "slots": slots}


func _of_a_row() -> void:
	_ok(Poured.problems(ROW, "x").is_empty(), "a row whose members say how long they are is sound")
	var bad := ROW.duplicate(true)
	(bad["members"][1] as Dictionary).erase("long")
	_ok(Poured.problems(bad, "x").size() == 1, "one that does not say so is told of (control)")
	_ok(is_equal_approx(Poured.piece(ROW), 32.0), "a piece is as long as its commonest member")
	_ok(not Poured.casts(ROW, {"long": [30, 34]}) and Poured.casts(ROW, {"long": [90, 110]}),
		"what stands up out of the rest throws a shadow, and what is small does not")


func _of_what_is_poured() -> void:
	var req := Poured.request(ROW, [_slab(1.0, 0.1), _slab(1.0, 0.9)], 7)
	_ok((req["squares"] as Array).size() == Poured.SQUARES, "every square is asked for")
	var sq: Dictionary = req["squares"][0]
	_ok((sq["poured"] as Array).all(func(p: Array) -> bool: return int(p[0]) == 0), "only what is small falls")
	_ok(not (sq["set"] as Array).is_empty(), "what is large is laid first")
	_ok(hash(var_to_bytes(req)) == hash(var_to_bytes(Poured.request(ROW, [_slab(1.0, 0.1), _slab(1.0, 0.9)], 7))),
		"the same seed asks the same")
	var limp := ROW.duplicate(true)
	limp["poured"]["limp"] = ["urn"]
	_ok(_steepest(ROW) > 60.0, "a large one may have toppled or stand on edge (control)")
	_ok(_steepest(limp) <= Poured.SLACK + 0.01, "a limp one lies down along what it fell on")
	_ok(Poured.pour_from(limp) != Poured.pour_from(ROW), "...and is poured again for it")


# How far off level the one of `row`'s large ones that leans most is laid (degrees).
func _steepest(row: Dictionary) -> float:
	var out := 0.0
	for sq: Dictionary in Poured.request(row, [_slab(1.0, 0.1), _slab(1.0, 0.9)], 7)["squares"]:
		for p: Array in sq["set"]:
			for of: Variant in p:
				if of is Transform3D:
					out = maxf(out, rad_to_deg((of as Transform3D).basis.y.angle_to(Vector3.UP)))
	return out


# A pile of slabs, one over another at the middle, and one by itself.
func _seen() -> Dictionary:
	var lies: Array[Transform3D] = []
	for i in 5:
		lies.append(Transform3D(Basis.IDENTITY, Vector3(0.0, i * 0.12, 0.0)))
	lies.append(Transform3D(Basis.IDENTITY, Vector3(5.0, 0.0, 5.0)))
	return PouredBake.seen(PackedInt32Array([0, 0, 0, 0, 0, 0]), PackedFloat32Array([1, 1, 1, 1, 1, 1]), lies, [_slab(1.0, 0.1)],
		Poured.ACROSS, 3)


## A square is kept under what is poured in it: another row's neighbor, or how far off its pieces are drawn, is no part of that.
func _of_what_it_is_kept_under() -> void:
	var things := [_slab(1.0, 0.1), _slab(1.0, 0.9)]
	var keys := Poured.keys_of(Poured.request(ROW, things, 7))
	_ok(keys.size() == Poured.SQUARES and not keys[0].is_empty() and keys[0] != keys[1], "each square is kept apart")
	var seen := ROW.duplicate(true)
	(seen["poured"] as Dictionary)["near"] = 9.0
	(seen["poured"] as Dictionary)["rough"] = 0.1
	_ok(Poured.keys_of(Poured.request(seen, things, 7)) == keys, "what its heaps look like from afar changes none of them")
	_ok(Poured.keys_of(Poured.request(ROW, things, 8))[0] != keys[0], "CONTROL: another seed does")
	_ok(Poured.keys_of(Poured.request(ROW, [_slab(1.0, 0.2), things[1]], 7))[0] != keys[0], "CONTROL: so does another thing")


func _of_what_is_seen() -> void:
	var s := _seen()
	_ok((s["of"] as PackedInt32Array).size() == 4, "three down are kept and what is under them is not")
	var top: PackedByteArray = s["top"]
	_ok(top.count(1) == 2, "two of them are on top")
	var shade: PackedFloat32Array = s["shade"]
	var lit := 0
	for i in top.size():
		lit += int(top[i] == 1 and shade[i] > 0.999)
		_ok(top[i] == 1 or shade[i] < 0.95, "one under others is in their shade")
	_ok(lit == 2, "one on top is in none")


func _of_laid() -> void:
	var placed := Distribution.Placed.new()
	placed.key = "hoard"
	placed.at = PackedVector2Array([Vector2.ZERO])
	placed.bottom = PackedFloat32Array([0.0])
	placed.size = PackedVector3Array([Vector3(20000.0, 3000.0, 20000.0)])
	placed.yaw = PackedFloat32Array([0.0])
	var boxes := {}
	for m: Dictionary in ROW["members"]:
		boxes[Distribution.variant_key(String(m["thing"]), 0, "hoard")] = AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 0.1, 1.0))
	var seen := Poured.Seen.new()
	seen.eyes.append(Vector3(0.0, 34.0, 0.0))
	seen.ways.append(Vector3(1.0, -0.5, 0.0).normalized())
	seen.half.append(deg_to_rad(30.0))
	Poured.laid(ROW, placed, [_seen()], boxes, {}, 3, seen, null)
	var many := 0
	var behind := 0
	var off := 0
	for vk: String in placed.copies:
		for xf in (placed.copies[vk] as InstancedProps.Copies).xforms:
			many += 1
			behind += int(xf.origin.x < -12.0)
			var up := placed.heaps.height_at(xf.origin.x * 100.0, xf.origin.z * 100.0)
			off += int(absf(xf.origin.y * 100.0 - up) > 60.0)
	_ok(many > 20, "pieces lie on the mound (%d)" % many)
	_ok(behind == 0, "none lie where no camera looks (%d)" % behind)
	_ok(off == 0, "each lies at the ground's height (%d do not)" % off)
	var all := many
	Poured.laid(ROW, placed, [_seen()], boxes, {}, 3, null, null)
	many = 0
	for vk: String in placed.copies:
		many += (placed.copies[vk] as InstancedProps.Copies).count()
	_ok(many > all, "with no camera said, they lie everywhere (control)")


# A plate on its edge among coins: those through it are told, those beside it and those that lie against it are not.
func _of_what_crosses() -> void:
	var coins := InstancedProps.Copies.new()
	for x: float in [0.0, 0.1, 0.17, 0.6]:
		coins.add(Transform3D(Basis.IDENTITY, Vector3(x, 0.0, 0.0)))
	var faces := {"coin": _slab(0.32, 0.03)["verts"], "plate": _slab(1.0, 0.02)["verts"]}
	var stood := [["plate", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)]]
	var got: PackedInt32Array = Poured.crossed({"coin": coins}, stood, faces, 0.32)["coin"]
	got.sort()
	_ok(got == PackedInt32Array([0, 1]), "what passes through a thing stood among it is told, and no other (%s)" % [got])
	_ok((Poured.crossed({"coin": coins}, [], faces, 0.32)["coin"] as PackedInt32Array).is_empty(),
		"CONTROL: with none stood, none is")
	_ok(Poured.without(coins, got).count() == 2, "...and the rest are left")
	# (as small as a place's model has them, a coin a millimeter wide)
	var by := Transform3D(Basis().scaled(Vector3.ONE / 400.0), Vector3.ZERO)
	var small := InstancedProps.Copies.new()
	for xf in coins.xforms:
		small.add(Transform3D(xf.basis, xf.origin / 400.0))
	var small_faces := {"coin": by * (faces["coin"] as PackedVector3Array), "plate": by * (faces["plate"] as PackedVector3Array)}
	var small_got: PackedInt32Array = Poured.crossed({"coin": small}, stood, small_faces, 0.32 / 400.0)["coin"]
	small_got.sort()
	_ok(small_got == got, "...the same however small they are drawn (%s)" % [small_got])

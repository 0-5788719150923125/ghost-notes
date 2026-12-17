extends "res://tests/unit_ok_case.gd"

## Many of a few props, placed by a layout and made their own by a law (src/world/distribution.gd): a unit of
## tests/world/world_units_check.gd (`-- --only=distribution_unit`)
##
## - a city of towers on blocks: every copy on a lot, its height the law's (taller toward the middle), its width within its lot,
##   its tint one of the palette's; the members by their shares.
## - lights `on` the towers stand on their roofs; street lights `along` the towers' streets stand on the floor.
## - `keep` drops points; a law that does not read, a member not of the city and a row stood on before it is written are said
##   (control: the fixture as written has no problem).
## - variants: each its warps drawn, stratified (the first variant's taper least, the last's most).
## - the same rows and seed give the same copies, another seed others.

const TOWER_BOX := AABB(Vector3(-0.05, 0.0, -0.05), Vector3(0.1, 0.3, 0.1))
const LIGHT_BOX := AABB(Vector3(-0.005, 0.0, -0.005), Vector3(0.01, 0.01, 0.01))

const CITY := {"distributions": [
	{"key": "towers", "members": [{"thing": "member", "share": 3, "variants": 3,
		"warps": [{"use": "taper", "by": {"roll": [0.0, 0.6]}}]}, {"thing": "member_2", "share": 1}],
		"layout": {"use": "blocks", "size": [120, 90], "block": [12, 20], "street": 1.6, "lots": [2, 3], "avenues": 1},
		"law": [{"name": "h", "formula": "lerp(4, 30, 1 - mid) * lerp(0.7, 1, r1)"},
			{"name": "w", "formula": "lot_w * 0.8"}, {"name": "d", "formula": "lot_d * 0.8"}],
		"palette": ["#8390bd", "#97a1c8"]},
	{"key": "lights", "members": [{"thing": "member_3"}],
		"layout": {"use": "on", "of": "towers", "where": "top", "count": [1, 1]},
		"law": [{"name": "glow", "formula": "3"}], "palette": ["#ff3fa4", "#3fff8a"], "shadows": false},
	{"key": "street_lights", "members": [{"thing": "member_3"}],
		"layout": {"use": "along", "of": "towers", "spacing": 3.0},
		"law": [{"name": "keep", "formula": "step(0.5, r1)"}], "shadows": false}]}


func _init() -> void:
	_city()
	_said()
	_variants()
	_same()
	print("distribution_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _boxes(rows: Array) -> Dictionary:
	var out := {}
	for k: String in Distribution.variants_of(rows):
		var thing := String((Distribution.variants_of(rows)[k] as Dictionary)["thing"])
		out[k] = LIGHT_BOX if thing == "member_3" else TOWER_BOX
	return out


static func _worked(file: Dictionary, seed := 7) -> Array[Distribution.Placed]:
	var rows := Distribution.rows_of(file)
	return Distribution.work(rows, _boxes(rows), seed)


func _city() -> void:
	var placed := _worked(CITY)
	var towers := placed[0]
	_ok(towers.count() > 100 and towers.problems.is_empty(), "towers stand on the blocks (%d)" % towers.count())
	var inner := 0.0
	var outer := 0.0
	var ni := 0
	var no := 0
	var within := true
	for i in towers.count():
		var r := towers.at[i].length() / Vector2(60, 45).length()
		if r < 0.25:
			inner += towers.size[i].y
			ni += 1
		elif r > 0.75:
			outer += towers.size[i].y
			no += 1
		within = within and towers.size[i].x <= 20.0 * 0.8 + 0.01
	_ok(ni > 0 and no > 0 and inner / ni > outer / no * 1.5, "taller toward the middle (%.1f against %.1f cm)"
		% [inner / maxi(ni, 1),
		outer / maxi(no, 1)])
	_ok(within, "every tower within its lot")
	var counts := {}
	var tinted := true
	for k: String in towers.copies:
		var c: InstancedProps.Copies = towers.copies[k]
		var thing := k.split("#")[1]
		counts[thing] = int(counts.get(thing, 0)) + c.count()
		for t in c.tint:
			tinted = tinted and (t.is_equal_approx(Color("#8390bd")) or t.is_equal_approx(Color("#97a1c8")))
	var share := float(counts.get("member", 0)) / float(towers.count())
	_ok(absf(share - 0.75) < 0.08, "members by their shares (%.2f of them the first)" % share)
	_ok(tinted, "every tower tinted from the palette")
	# a copy's transform: its box's foot on the floor, its height the law's
	var first: InstancedProps.Copies = towers.copies.values()[0]
	var xf := first.xforms[0]
	var top := (xf * Vector3(0.0, 0.3, 0.0)).y * 100.0
	var foot := (xf * Vector3(0.0, 0.0, 0.0)).y * 100.0
	_ok(absf(foot) < 0.001, "a tower stands on the floor")
	var hs := towers.size.duplicate()
	var found := false
	for s in hs:
		found = found or absf(s.y - top) < 0.01
	_ok(found, "its height is the law's (%.2f cm)" % top)
	var lights := placed[1]
	var on_roof := true
	for i in lights.count():
		on_roof = on_roof and lights.bottom[i] > 3.0
	_ok(lights.count() == towers.count() and on_roof, "one light on each roof (%d), above the floor" % lights.count())
	var lc: InstancedProps.Copies = lights.copies.values()[0]
	_ok(is_equal_approx(lc.glow[0], 3.0), "a light glows as its law says")
	var streets := placed[2]
	var on_floor := true
	for b in streets.bottom:
		on_floor = on_floor and absf(b) < 0.001
	_ok(streets.count() > 20 and on_floor, "street lights along the streets, on the floor (%d)" % streets.count())
	var all_kept := _worked({"distributions": [CITY["distributions"][0], (CITY["distributions"][2] as Dictionary).merged(
		{"law": []}, true)]})
	_ok(all_kept[1].count() > streets.count() * 1.5, "`keep` drops points (control: without it, %d)" % all_kept[1].count())


func _said() -> void:
	var members := PackedStringArray(["member", "member_2", "member_3"])
	_ok(Distribution.problems(CITY, members).is_empty(), "control: the fixture as written has no problem (%s)" % "; ".join(
		Distribution.problems(CITY, members)))
	var bad_law: Dictionary = CITY.duplicate(true)
	((bad_law["distributions"] as Array)[0] as Dictionary)["law"] = [{"name": "h", "formula": "lerp(4, 30"}]
	_ok(not Distribution.problems(bad_law, members).is_empty(), "a law that does not read is said")
	_ok(not Distribution.problems(CITY, PackedStringArray(["member"])).is_empty(), "a member not of the city is said")
	var early: Dictionary = CITY.duplicate(true)
	(early["distributions"] as Array).reverse()
	_ok(not Distribution.problems(early, members).is_empty(), "a row stood on before it is written is said")
	_ok(not Distribution.problems({"distributions": [{"key": "x", "members": [], "layout": {"use": "melt"}}]}).is_empty(),
		"an unknown layout is said")


func _variants() -> void:
	var v := Distribution.variants_of(Distribution.rows_of(CITY))
	var tapers: Array[float] = []
	for k in 3:
		var w: Array = (v[Distribution.variant_key("member", k, "towers")] as Dictionary)["warps"]
		tapers.append(float((w[0] as Dictionary)["by"]))
	_ok(tapers[0] < tapers[1] and tapers[1] < tapers[2] and tapers[0] > 0.0 and tapers[2] < 0.6,
		"each variant draws its warps, stratified (%s)" % str(tapers))


func _same() -> void:
	var a := _worked(CITY, 11)
	var b := _worked(CITY, 11)
	var c := _worked(CITY, 12)
	_ok(a[0].at == b[0].at and a[0].size == b[0].size and a[1].at == b[1].at, "the same seed gives the same copies")
	_ok(a[0].at != c[0].at, "another seed others")

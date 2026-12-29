extends "res://tests/unit_ok_case.gd"

## Many of a few props, placed by a layout and made their own by a law (src/world/distribution.gd): a unit of
## tests/world/world_units_check.gd (`-- --only=distribution_unit`)
##
## - What stands along the streets of rings among grids is its spacing apart. Control: a ring's street is cut far shorter.
## - Streets that are `lived` end where what stands along them does. Control: not asked, they run on.
## - a city of towers on blocks: every copy on a lot, its height the law's (taller toward the middle), its width within its lot,
##   its tint one of the palette's; the members by their shares.
## - lights `on` the towers stand on their roofs; street lights `along` the towers' streets stand on the floor.
## - `keep` drops points; a law that does not read, a member not of the city and a row stood on before it is written are said
##   (control: the fixture as written has no problem).
## - variants: each its warps drawn, stratified (the first variant's taper least, the last's most).
## - pieces laid end to end over a hill meet, top and foot, at every joint (control: the same pieces too short to meet stand
##   level).
## - a row of `unit` 0 keeps its thing's proportions whichever of its lengths its law says (control: `unit` 1 leaves the others as
##   drawn).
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


func _in_proportion() -> void:
	for said: Array in [[["h", "60"]], [["d", "20"]], [["w", "20"], ["h", "60"]]]:
		var law := said.map(func(l: Array) -> Dictionary: return {"name": l[0], "formula": l[1]})
		var row := {"key": "one", "members": [{"thing": "x"}], "layout": {"use": "one", "at": [0, 0]}, "law": law, "unit": 0.0}
		var stood := Distribution.work([row], {"one#x#0": TOWER_BOX}, 5)
		var by := (stood[0].copies.values()[0] as InstancedProps.Copies).xforms[0].basis.get_scale()
		_ok(by.is_equal_approx(Vector3.ONE * 2.0), "saying %s alone, all of it is twice as large (%s)"
			% [", ".join(said.map(func(l: Array) -> String: return l[0])), by])
	var plain := {"key": "one", "members": [{"thing": "x"}], "layout": {"use": "one", "at": [0, 0]},
		"law": [{"name": "h", "formula": "60"}], "unit": 1.0}
	var left := Distribution.work([plain], {"one#x#0": TOWER_BOX}, 5)
	_ok((left[0].copies.values()[0] as InstancedProps.Copies).xforms[0].basis.get_scale().is_equal_approx(Vector3(1, 2, 1)),
		"control: at `unit` 1 only its height is changed")


func _init() -> void:
	_in_proportion()
	_over_the_edge()
	_afloat()
	_bare()
	_city()
	_said()
	_variants()
	_left_out()
	_same()
	_clear()
	_off_the_track()
	_end_to_end()
	_as_written()
	_lived()
	_ring_among_grids()
	print("distribution_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


# Half a town is built, the rest of its plan left open: its streets end near its houses. Control: not asked, they run on past
# them.
func _lived() -> void:
	var row := {"key": "houses", "label": "", "members": [{"thing": "member", "variants": 1}],
		"layout": {"use": "blocks", "size": [300.0, 300.0], "block": [24.0, 30.0], "street": 5.0, "lots": [2.0, 3.0]},
		"law": [{"name": "keep", "formula": "step(x, 0)"}, {"name": "w", "formula": "8"}, {"name": "d", "formula": "8"},
			{"name": "h", "formula": "8"}]}
	var far := func(lived: bool) -> float:
		var said := row.duplicate(true)
		said["lived"] = lived
		var rows := Distribution.rows_of({"distributions": [said]})
		var most := -INF
		for p in Distribution.work(rows, _boxes(rows), 5)[0].streets:
			most = maxf(most, p.x)
		return most
	var built: float = far.call(true)
	_ok(built > 0.0 and built < 40.0, "a street ends where the houses along it do (%.0f cm past the last of them)" % built)
	var all: float = far.call(false)
	_ok(all > 100.0, "CONTROL: not asked, it runs to the edge of the plan (%.0f)" % all)


# Lamps down the streets of rings set among grids stand their spacing apart. Control: a ring's street is cut far shorter than
# that.
func _ring_among_grids() -> void:
	var rows := Distribution.rows_of({"distributions": [
		{"key": "houses", "label": "", "members": [{"thing": "member", "variants": 1}], "layout": {"use": "quarters",
			"size": [360.0, 240.0], "quarters": [
			{"at": [0, 0], "lay": {"use": "rings", "inner": 20.0, "radius": 90.0, "rings": 3, "road": 6.0, "spacing": 14.0}},
			{"at": [160, 0], "lay": {"use": "blocks", "size": [200.0, 200.0], "block": [30.0, 40.0], "street": 6.0,
				"lots": [2.0, 3.0]}}]}},
		{"key": "lamps", "label": "", "members": [{"thing": "member", "variants": 1}],
			"layout": {"use": "along", "of": "houses", "spacing": 25.0, "edge": true}}]})
	var all := Distribution.work(rows, _boxes(rows), 5)
	var houses: Distribution.Placed = all[0]
	var lamps: Distribution.Placed = all[1]
	var long := 0.0
	var short := 0
	for k in houses.streets.size() / 2:
		var each := houses.streets[k * 2].distance_to(houses.streets[k * 2 + 1])
		long += each
		short += int(each < 12.0)
	_ok(short > 20, "CONTROL: a ring's street is many short pieces (%d)" % short)
	_ok(lamps.count() > 10 and lamps.count() < long / 25.0 * 3.0, "lamps stand their spacing apart along it (%d down %.0f)"
		% [lamps.count(), long])


static func _boxes(rows: Array) -> Dictionary:
	var out := {}
	for k: String in Distribution.variants_of(rows):
		var thing := String((Distribution.variants_of(rows)[k] as Dictionary)["thing"])
		out[k] = LIGHT_BOX if thing == "member_3" else TOWER_BOX
	return out


static func _worked(file: Dictionary, seed := 7) -> Array[Distribution.Placed]:
	var rows := Distribution.rows_of(file)
	return Distribution.work(rows, _boxes(rows), seed)


# Nothing stands across the edge of a piece torn out of the land (control) but what `overhangs` it.
func _over_the_edge() -> void:
	var land := Landform.of({"shape": "plain", "height": 4, "size": 400, "reach": 800, "torn": [{"at": [0, 0], "size": 400,
		"deep": 120, "ragged": 0, "piece": 160, "up": 60, "thick": 80, "hill": 0}]}, 5, 200.0)
	var out := {}
	for over: bool in [false, true]:
		var rows := Distribution.rows_of({"distributions": [{"key": "falls", "members": [{"thing": "member_3"}], "aboard": true,
			"overhangs": over, "layout": {"use": "one", "at": [79, 0]}, "law": [{"name": "w", "formula": "10"}]}]})
		out[over] = Distribution.work(rows, {"falls#member_3#0": LIGHT_BOX}, 5, land)[0].at.size()
	_ok(out[false] == 0 and out[true] == 1, "only what overhangs an edge stands across it (%s)" % out)


# What is only on water, or only on land, is nowhere else (control: one that may be anywhere is on both).
func _afloat() -> void:
	var land := Landform.of({"shape": "plain", "height": 4, "size": 400, "reach": 800, "water": {"level": -6}}, 5, 200.0, 0.0,
		Courses.of([{"key": "coast", "at": [0, 0], "turn": 90, "sea": "right", "cut": 40, "cliff": 12, "face": 12, "ease": 60}],
			5))
	var wet := {}
	for on: String in ["any", "land", "water"]:
		var rows := Distribution.rows_of({"distributions": [{"key": "boats", "members": [{"thing": "member_3"}], "only_on": on,
			"layout": {"use": "grid", "size": [500, 500], "step": [25, 25]}, "law": []}]})
		var at := Distribution.work(rows, {"boats#member_3#0": LIGHT_BOX}, 5, land)[0].at
		var n := 0
		for p in at:
			n += int(land.wet_at(p.x, p.y) > 0.0)
		wet[on] = Vector2i(n, at.size() - n)
	_ok(wet["any"].x > 50 and wet["any"].y > 50 and wet["water"].y == 0 and wet["water"].x > 50 and wet["land"].x == 0
		and wet["land"].y > 50, "what is only on water or on land is nowhere else (wet, dry: %s)" % wet)


# A part another row colors is never left bare (control: one that says its own keeps it).
func _bare() -> void:
	var lay := {"use": "one"}
	var rows := Distribution.rows_of({"distributions": [
		{"key": "a", "members": [{"thing": "house"}], "layout": lay, "law": [], "colors": {"wall": "stones"}},
		{"key": "b", "members": [{"thing": "house"}], "layout": lay, "law": []},
		{"key": "c", "members": [{"thing": "house"}], "layout": lay, "law": [], "palette": ["#ffffff"]}]})
	_ok(rows[1].get("colors", {}) == {"wall": "stones"} and (rows[2].get("colors", {}) as Dictionary).is_empty(),
		"a row that says nothing of a thing's colors takes another's (control: one tinted whole)")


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


# Parts left out by name are gone with what is in them, wherever they are (CONTROL: none named, the thing is whole).
func _left_out() -> void:
	var hall := {"parts": [{"name": "wall"}, {"name": "crowd", "parts": [{"name": "body"}]}, {"name": "bay", "parts": [
		{"name": "crowd"}, {"name": "pane"}]}]}
	_ok(str(Distribution.left_out(hall.duplicate(true), PackedStringArray())) == str(hall), "CONTROL: nothing named, it is whole")
	var out := Distribution.left_out(hall.duplicate(true), PackedStringArray(["crowd"]))
	_ok(str(out) == str({"parts": [{"name": "wall"}, {"name": "bay", "parts": [{"name": "pane"}]}]}),
		"a hall without its crowd (%s)" % out)
	var member := {"thing": "hall", "without": ["crowd"], "clear": true}
	var v := Distribution.variants_of([{"key": "row", "layout": {"use": "one"}, "members": [member]}])
	var one: Dictionary = v[Distribution.variant_key("hall", 0, "row")]
	_ok(one["without"] == PackedStringArray(["crowd"]) and one["clear"] == true, "its row says so of every variant")
	var glass := {"pane": {"kind": "glass", "color": "#ffffff"}}
	_ok(InstancedProps.drawable(glass, true)["pane"]["kind"] == "glass" and InstancedProps.drawable(glass)["pane"]["kind"]
		!= "glass",
		"glass is seen through where its row says so (CONTROL: elsewhere it is solid)")


func _same() -> void:
	var a := _worked(CITY, 11)
	var b := _worked(CITY, 11)
	var c := _worked(CITY, 12)
	_ok(a[0].at == b[0].at and a[0].size == b[0].size and a[1].at == b[1].at, "the same seed gives the same copies")
	_ok(a[0].at != c[0].at, "another seed others")


# A row after another leaves room round what it stood and off the lanes it cut.
func _clear() -> void:
	var file := {"distributions": [
		{"key": "houses", "members": [{"thing": "member"}], "layout": {"use": "lanes", "size": [120, 120], "width": 2}},
		{"key": "trees", "members": [{"thing": "member_2"}], "layout": {"use": "scatter", "size": [120, 120], "spacing": 4},
			"law": [{"name": "keep", "formula": "step(1, clear) * step(0.5, lane)"}]}]}
	var box := AABB(Vector3(-0.02, 0.0, -0.02), Vector3(0.04, 0.04, 0.04))
	var boxes := {Distribution.variant_key("member", 0, "houses"): box, Distribution.variant_key("member_2", 0, "trees"): box}
	var near := func(placed: Array) -> int:
		var n := 0
		for p: Vector2 in (placed[1] as Distribution.Placed).at:
			for k in (placed[0] as Distribution.Placed).streets.size() / 2:
				var s: PackedVector2Array = (placed[0] as Distribution.Placed).streets
				if Geometry2D.get_closest_point_to_segment(p, s[k * 2], s[k * 2 + 1]).distance_to(p) < 1.4:
					n += 1
					break
		return n
	var placed := Distribution.work(Distribution.rows_of(file), boxes, 7)
	(file["distributions"][1] as Dictionary).erase("law")
	var without := Distribution.work(Distribution.rows_of(file), boxes, 7)
	_ok((placed[1] as Distribution.Placed).count() > 50 and int(near.call(placed)) == 0, "trees leave the lanes clear (%d on one)"
		% int(near.call(placed)))
	_ok(int(near.call(without)) > 0, "control: told nothing they do not")


# A track over hills: the end of each piece is at the height of the next one's beginning, and posts stay plumb.
func _end_to_end() -> void:
	var land := Landform.of({"shape": "hills", "height": 40, "size": 120, "reach": 800}, 5, 200.0)
	var box := AABB(Vector3(-0.775, 0.0, -0.75), Vector3(1.55, 0.26, 1.5))
	var steps: Array[float] = []
	var plumb := true
	for deep: String in ["step", "step * 0.5"]:
		var rows := Distribution.rows_of({"distributions": [{"key": "track", "members": [{"thing": "member"}],
			"layout": {"use": "along", "points": [[-150, 20], [150, -40]], "at": "between", "spacing": 3},
			"law": [{"name": "w", "formula": "3.1"}, {"name": "h", "formula": "0.5"}, {"name": "d", "formula": deep}]}]})
		var key := Distribution.variant_key("member", 0, "track")
		var placed := Distribution.work(rows, {key: box}, 7, land)
		var worst := 0.0
		var all: Array[Transform3D] = (placed[0].copies[key] as InstancedProps.Copies).xforms
		for j in all.size() - 1:
			worst = maxf(worst, absf((all[j] * Vector3(0.0, 0.0, 0.75)).y - (all[j + 1] * Vector3(0.0, 0.0, -0.75)).y) * 100.0)
			plumb = plumb and Vector2(all[j].basis.y.x, all[j].basis.y.z).length() < 0.0001
		_ok(all.size() > 90, "the track is laid over the hills (%d pieces)" % all.size())
		steps.append(worst)
	_ok(steps[0] < 0.02, "each piece meets the next at one height (%.3f cm at the worst)" % steps[0])
	_ok(steps[1] > 0.2, "control: pieces that do not reach each other stand level, a step between them (%.3f cm)" % steps[1])
	_ok(plumb, "what stands up on them stays plumb")
	# (over a chasm: a bridge that takes the land's height off is level from brink to brink; one that does not goes down its
	# walls)
	var cut := {"courses": [{"key": "gap", "through": [[0, -200], [0, 200]], "turn": 90, "wide": 60, "rise": -150, "ease": 5}]}
	var courses := Courses.of(cut["courses"], 7)
	var chasm := Landform.of({"shape": "plain", "height": 1, "size": 200, "reach": 800}, 5, 200.0, 0.0, courses)
	var strays: Array[float] = []
	for lift: String in ["3 - ground", "3"]:
		var rows := Distribution.rows_of({"courses": cut["courses"],
			"distributions": [{"key": "bridge", "members": [{"thing": "member"}],
			"layout": {"use": "along", "points": [[-60, 0], [60, 0]], "at": "between", "spacing": 6},
			"law": [{"name": "w", "formula": "3"}, {"name": "h", "formula": "3"}, {"name": "d", "formula": "step + 0.1"},
				{"name": "lift", "formula": lift}]}]})
		var key := Distribution.variant_key("member", 0, "bridge")
		var stray := 0.0
		for x in (Distribution.work(rows, {key: box}, 7, chasm, 0, [], {},
			courses)[0].copies[key] as InstancedProps.Copies).xforms:
			for end: float in [-0.75, 0.75]:
				stray = maxf(stray, absf((x * Vector3(0.0, 0.0, end)).y * 100.0 - 3.0))
		strays.append(stray)
	_ok(strays[0] < 0.1, "a bridge over a chasm is level to both its ends (%.2f cm out)" % strays[0])
	_ok(strays[1] > 50.0, "control: one that says nothing of the land follows it down (%.1f cm)" % strays[1])


# What is built stands clear of a road or a track with the whole of its ground, though its law asks only for its middle (control:
# the same row as what grows, which may lean over it); what is laid across the road stays.
func _off_the_track() -> void:
	var file := {"courses": [{"key": "railway", "through": [[-200, 10], [200, -30]], "road": 4.4}], "distributions": [
		{"key": "gates", "members": [{"thing": "member_2"}], "layout": {"use": "along", "of": "railway", "spacing": 20}},
		{"key": "barns", "members": [{"thing": "member"}], "layout": {"use": "scatter", "size": [300, 120], "spacing": 14},
			"law": [{"name": "keep", "formula": "step(1.5, lane)"}, {"name": "turn", "formula": "r4 * 360"}]}]}
	_ok(Distribution.problems(file).is_empty(), "a railway and barns are taken (%s)" % "; ".join(Distribution.problems(file)))
	var rows := Distribution.rows_of(file)
	var courses := Courses.of(file["courses"], 7)
	var barn := Distribution.variant_key("member", 0, "barns")
	var gate := Distribution.variant_key("member_2", 0, "gates")
	var boxes := {barn: AABB(Vector3(-0.07, 0.0, -0.04), Vector3(0.14, 0.09, 0.08)),
		gate: AABB(Vector3(-0.04, 0.0, -0.01), Vector3(0.08, 0.06, 0.02)), LevelGround.TOLD + gate: true}
	var on_it := func(p: Distribution.Placed) -> int:
		var n := 0
		for j in p.count():
			# (a point every half centimeter of its ground, asked of the railway itself)
			var met := false
			for a in 29:
				for b in 17:
					var q := p.at[j] + Vector2((a / 28.0 - 0.5) * p.size[j].x, (b / 16.0 - 0.5) * p.size[j].z).rotated(
						-deg_to_rad(p.yaw[j]))
					met = met or absf(courses[0].aside(q)) < 2.2 + Distribution.OFF_EDGE - 0.1
			n += 1 if met else 0
		return n
	var grows := Distribution.work(rows, boxes, 7, null, 0, [], {}, courses)
	boxes[LevelGround.TOLD + barn] = true
	var built := Distribution.work(rows, boxes, 7, null, 0, [], {}, courses)
	_ok(int(on_it.call(grows[1])) > 0, "control: what is not built lies over the railway or against it (%d)"
		% int(on_it.call(grows[1])))
	_ok(int(on_it.call(built[1])) == 0 and built[1].count() > 60, "no barn lies on the railway or against it (%d of %d)"
		% [int(on_it.call(built[1])), built[1].count()])
	_ok(grows[1].count() - built[1].count() <= int(on_it.call(grows[1])) + 4, "...and only those on it are left out (%d)"
		% (grows[1].count() - built[1].count()))
	var heaps: Array = rows.duplicate(true)
	(heaps[1] as Dictionary)["wild"] = true
	_ok(Distribution.work(heaps, boxes, 7, null, 0, [], {}, courses)[1].count() == grows[1].count(),
		"what its row says is `wild` stands where it comes to, whatever it is made of")
	_ok(built[0].count() == grows[0].count() and built[0].count() > 5, "what is laid along the railway stays on it")
	var mills := {"key": "mills", "layout": {"use": "scatter"}}
	_ok(Distribution.reads_of(mills, PackedStringArray(["city", "wood"]), [{"key": "city", "layout": {"use": "grown"}},
		{"key": "wood", "layout": {"use": "scatter"}}, mills]) == PackedStringArray(["city"]),
		"what is kept off streets reads the rows that cut them, and no others")


# What an agent writes and means is taken: a term of its own named as a constant is, and tiles on a row that follows another.
func _as_written() -> void:
	var file := {"world": {"tiles": 2, "why": "a plain"}, "distributions": [
		{"key": "farms", "members": [{"thing": "member"}], "tiles": [0, 2],
			"layout": {"use": "scatter", "size": [250, 250], "spacing": 60},
			"law": [{"name": "e", "formula": "(x * x + z * z) / 1000"}, {"name": "h", "formula": "2 + 0 * e"},
				{"name": "keep", "formula": "step(r1, 2) * step(1e3, 1e3 + e)"}]},
		{"key": "barns", "members": [{"thing": "member_2"}], "tiles": [0, 2],
			"layout": {"use": "on", "of": "farms", "where": "round", "count": [1, 1], "spacing": 8, "out": 5}}]}
	_ok(Distribution.problems(file).is_empty(), "a term named `e` and tiles on a row standing on another are taken (%s)"
		% ", ".join(Distribution.problems(file)))
	var box := AABB(Vector3(-0.02, 0.0, -0.02), Vector3(0.04, 0.04, 0.04))
	var placed := Distribution.work(Distribution.rows_of(file), {Distribution.variant_key("member", 0, "farms"): box,
		Distribution.variant_key("member_2", 0, "barns"): box}, 7, null, 2)
	var farms: Distribution.Placed = placed[0]
	var barns: Distribution.Placed = placed[1]
	var far := 0
	for p in barns.at:
		far += 1 if Tiles.ring(p) == 2 else 0
	_ok(farms.count() > 40 and is_equal_approx(farms.size[0].y, 2.0) and barns.count() >= farms.count() and far > 0,
		"...and stand: %d farms, %d barns with them, %d two tiles out" % [farms.count(), barns.count(), far])
	_round_a_tower()
	_ok(farms.afield and barns.afield and not Distribution.work(Distribution.rows_of(file), {Distribution.variant_key("member", 0,
		"farms"): box}, 7)[0].afield, "...both are round the place, never part of it; a row of a world of one tile is the place")
	(file["distributions"][0] as Dictionary)["tiles"] = [2, 0]
	_ok(not Distribution.problems(file).is_empty(), "control: tiles that do not read are said")
	_own_terms()


# A law's own term named as what only another layout hands its points (`long`, of `on_lines`) reads as written.
func _own_terms() -> void:
	var file := {"distributions": [{"key": "posts", "members": [{"thing": "member"}], "most": 9,
		"layout": {"use": "along", "points": [[0, 0], [40, 0]], "spacing": 10},
		"law": [{"name": "long", "formula": "3 + 1"}, {"name": "size", "formula": "long * 0.5"}]}]}
	var placed := _worked(file)
	_ok(Distribution.problems(file).is_empty() and placed[0].count() > 3
		and is_equal_approx(placed[0].size[0].y, TOWER_BOX.size.y * 200.0),
		"a term named as another layout's name is the law's own (%s)" % "; ".join(Distribution.problems(file)))
	var law: Array = ((file["distributions"] as Array)[0] as Dictionary)["law"]
	law[0] = {"name": "wide", "formula": "3 + 1"}
	law[1] = {"name": "size", "formula": "wide * 0.5"}
	_ok(not Distribution.problems(file).is_empty(), "control: named as one its own layout says, it is refused")


# A grid's streets go round a tower set before them, in a world of tiles as in one; none does where it is set after.
func _round_a_tower() -> void:
	var box := AABB(Vector3(-0.04, 0.0, -0.04), Vector3(0.08, 0.3, 0.08))
	var tower := {"key": "tower", "members": [{"thing": "member"}], "layout": {"use": "scatter", "size": [60, 60], "spacing": 22}}
	var town := {"key": "town", "members": [{"thing": "member"}],
		"layout": {"use": "blocks", "size": [160, 160], "block": [14, 20],
		"street": 1.6, "lots": [2, 3], "avenues": 1}, "law": [{"name": "keep", "formula": "0"}]}
	var boxes := {Distribution.variant_key("member", 0, "tower"): box, Distribution.variant_key("member", 0, "town"): box}
	for tiles: int in [0, 1]:
		var through: Array[int] = []
		for rows: Array in [[tower, town], [town, tower]]:
			var placed := Distribution.work(rows, boxes, 7, null, tiles)
			var stands := placed[rows.find(tower)]
			var streets := placed[rows.find(town)].streets
			var n := 0
			for at in stands.at:
				for k in streets.size() / 2:
					if Geometry2D.get_closest_point_to_segment(at, streets[k * 2], streets[k * 2 + 1]).distance_to(at) < 3.0:
						n += 1
						break
			through.append(n)
		_ok(through[0] == 0 and through[1] > 0,
			"no street runs through a tower set before it, %d tiles out (%d; control: set after, %d)"
			% [tiles, through[0], through[1]])

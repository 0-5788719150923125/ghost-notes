extends "res://tests/unit_ok_case.gd"

## Small agents as data (src/world/small_agent.gd) and the serpent's body (src/world/serpent_body.gd): a unit of
## tests/world/world_units_check.gd (`-- --only=small_agent_unit`)
##
## - Drawn: every value of an agent drawn by its number lies inside its row's safe range and bounds, the same number drawing the
##   same (control: another number draws others).
## - Made safe: a value past its bounds is held to them, a value it cannot have and a key it has not are left out (control: a
##   value inside them is kept as it is).
## - Rolled: a new number draws every value nobody set anew and keeps each one set; a locked agent keeps its number (control: a
##   value nobody set moves).
## - Its Refine's words: an agent read back from its own text is the same agent; a value changed in it is set, held to its bounds
##   and said (control: a key it has not is said).
## - Moved: a note's Environment dragons become its small agents once - one each, the element's colors and choices kept, the
##   element gone - and moved again nothing changes (control: a note with none is left as it is).
## - Read: a note's list is read from its `agents:` block as a note writes it, those set aside flying none (control: a block with
##   none gives none).
## - The body: every vertex placed along it with a color it knows, the whiskers sway; a part at 0 is not built (control: at 1 it
##   is).
## - THE THREE DRAGONS ARE AS THEY WERE: a note's three (their numbers and colors as it keeps them) draw the same values and
##   weights and are built the same bodies, vertex for vertex (control: another number draws another).
## - A kind is a file (data/small_agents/): one written beside the tests draws its values inside its own ranges, flies its own
##   routines with weights drawn round its own and is built in its own proportions, with no code (control: a kind naming a
##   routine there is not is a problem the loader says).

const SEEDS := 60
## A note's three dragons, as it keeps them, how fast and high each flies said.
const DRAGONS := [{"name": "Dragon", "seed": 638567, "speed": 35.0, "height": 41.0, "color": "#f2b631", "mane_color": "#d8322b"},
	{"name": "Dragon 2", "seed": 893527, "speed": 37.5, "height": 43.0, "color": "#d8322b", "mane_color": "#1fae7c"},
	{"name": "Dragon 3", "seed": 819242, "speed": 42.5, "height": 45.0, "color": "#1fae7c", "mane_color": "#f2b631"}]
## The values each draws, in this order, then its weights in its kind's order of routines.
const NUMBERS := ["length", "girth", "head", "speed", "height", "often", "stay", "wander", "glow", "wave"]
const VALUES := [[31.0, 0.91, 0.92, 35.0, 41.0, 136.0, 12.5, 0.35, 1.15, 0.5, 3.7, 1.0, 2.3, 1.5, 1.1, 1.0, 2.7],
	[31.5, 0.99, 1.18, 37.5, 43.0, 99.0, 11.0, 0.14, 1.3, 0.49, 4.3, 0.9, 1.6, 2.0, 1.0, 1.3, 3.6],
	[30.0, 0.98, 1.03, 42.5, 45.0, 153.0, 13.5, 0.18, 1.05, 0.38, 4.3, 0.9, 1.8, 1.4, 1.3, 1.0, 2.8]]
## Each body's vertices, and four of them (the 0th, 300th, 700th and 1200th).
const VERTICES := 1641
const BODIES := [[Vector3(0.0, 0.03094, 0.0), Vector3(-0.037828, -0.02184, 0.0), Vector3(0.0, -0.016435, 0.0),
	Vector3(0.032458, 0.051519, -0.038673)],
	[Vector3(0.0, 0.03366, 0.0), Vector3(-0.041154, -0.02376, 0.0), Vector3(0.0, -0.01788, 0.0),
	Vector3(0.04212, 0.067353, -0.051811)],
	[Vector3(0.0, 0.03332, 0.0), Vector3(-0.040738, -0.02352, 0.0), Vector3(0.0, -0.017699, 0.0),
	Vector3(0.042842, 0.074643, -0.072702)]]
const SLIM := "res://tests/fixtures/small_agents/slim.json"


func _init() -> void:
	_dragons()
	_written()
	_drawn()
	_clean()
	_rolled()
	_words()
	_moved()
	_read()
	_body()
	quit(1 if _fails > 0 else 0)


func _drawn() -> void:
	var inside := true
	var bad: Array = []
	var fields := SmallAgent.fields()
	var first := SmallAgent.values_of(SmallAgent.drawn(1))
	var others := 0
	for s in SEEDS:
		var v := SmallAgent.values_of(SmallAgent.drawn(s + 1))
		if v != first:
			others += 1
		for k: String in fields:
			var row := Types.resolve(fields[k] as Dictionary)
			var roll: Variant = row.get("roll")
			match String(row.get("control", "")):
				"number":
					var x := float(v[k])
					var ok := x >= float(row.get("min", -INF)) and x <= float(row.get("max", INF))
					if roll is Array:
						ok = ok and x >= float(roll[0]) - 1e-4 and x <= float(roll[1]) + 1e-4
					if not ok:
						bad.append("%s %s" % [k, str(x)])
				"color":
					if not (roll as Array).has(v[k]):
						bad.append("%s %s" % [k, str(v[k])])
				"choice":
					if not (row["options"] as Array).has(v[k]):
						bad.append("%s %s" % [k, str(v[k])])
		inside = inside and bad.is_empty()
	var again := SmallAgent.values_of(SmallAgent.drawn(1))
	_ok(inside and again == first,
		"every value drawn by %d numbers lies in its safe range and bounds, one number drawing the same (%s)"
		% [SEEDS, str(bad.slice(0, 4))])
	_ok(others >= SEEDS - 1, "the control: another number draws another agent (%d of %d)" % [others, SEEDS])


func _clean() -> void:
	var a := SmallAgent.clean({"name": "  Long  ", "seed": 4, "length": 1.0e7, "horns": -2.0, "color": "not a color",
		"maker": "no such", "shape": 3, "locked": true, "visit": 50.0})
	_ok(is_equal_approx(float(a["length"]), 100000.0) and is_equal_approx(float(a["horns"]), 0.0) and not a.has("color")
		and not a.has("maker") and not a.has("shape") and a["name"] == "Long" and a["locked"] == true
		and is_equal_approx(float(a["visit"]), float(SmallAgent.kind(SmallAgent.KIND)["weighs"]["most"])),
		"a value past its bounds is held to them; a value it cannot have and a key it has not are left out (%s)" % str(a))
	var b := SmallAgent.clean({"seed": 4, "length": 40.0})
	_ok(is_equal_approx(float(b["length"]), 40.0) and b["name"] == "Dragon", "the control: a value inside them is kept as it is")


func _rolled() -> void:
	var a := SmallAgent.clean({"name": "Dragon", "seed": 7, "color": "#1fae7c", "length": 30.0})
	var r := SmallAgent.rolled(a, 1234)
	var was := SmallAgent.values_of(a)
	var now := SmallAgent.values_of(r)
	_ok(int(r["seed"]) == 1234 and now["color"] == "#1fae7c" and is_equal_approx(float(now["length"]), 30.0),
		"rolled, a new number keeps each value set")
	var locked := a.duplicate()
	locked["locked"] = true
	_ok(SmallAgent.rolled(locked, 1234) == locked, "a locked agent keeps its number, and every value with it")
	_ok(not is_equal_approx(float(was["glow"]), float(now["glow"]))
		or not is_equal_approx(float(was["speed"]), float(now["speed"])),
		"the control: a value nobody set moves (glow %.2f to %.2f, speed %.1f to %.1f)"
		% [float(was["glow"]), float(now["glow"]), float(was["speed"]), float(now["speed"])])


func _words() -> void:
	var a := SmallAgent.clean({"name": "Dragon", "seed": 21, "mane_color": "#3c7fe0"})
	var back := SmallAgent.read_text(a, SmallAgent.text_of(a))
	_ok(back["spec"] == a and String(back["faults"]).is_empty(), "read back from its own words it is the same agent (%s)"
		% String(back["faults"]))
	var lines := SmallAgent.text_of(a).split("\n")
	for i in lines.size():
		if lines[i].begins_with("horns:"):
			lines[i] = "horns: 9"
		elif lines[i].begins_with("name:"):
			lines[i] = "name: Old one"
	var read := SmallAgent.read_text(a, "\n".join(lines))
	var spec: Dictionary = read["spec"]
	_ok(is_equal_approx(float(spec.get("horns", -1.0)), 2.0) and spec["name"] == "Old one"
		and String(read["faults"]).contains("horns is held"),
		"a value changed in its words is set, held to its bounds and said (%s)" % String(read["faults"]).replace("\n", "; "))
	var wrong := SmallAgent.read_text(a, "wings: 2")
	_ok(String(wrong["faults"]).contains("wings is no value"), "the control: a key it has not is said")


func _moved() -> void:
	var blocks := {"environment": {"elements": [{"kind": "city_lights", "seed": 7},
		{"kind": "dragons", "seed": 5, "often": 40.0, "size": 30.0}], "placed": true},
		"agents": {"writer": {"agent": "claude", "model": "", "effort": ""}}}
	var once := SmallAgent.adopted(blocks)
	var list := SmallAgent.list_of(once)
	var colors := list.map(func(a: Dictionary) -> String: return "%s/%s" % [a.get("color"), a.get("mane_color")])
	var kinds := (once["environment"]["elements"] as Array).map(func(e: Dictionary) -> String: return String(e["kind"]))
	var kept := list.all(func(a: Dictionary) -> bool:
		return is_equal_approx(float(a["often"]), 120.0) and is_equal_approx(float(a["length"]), 30.0) and not a.has("speed"))
	var names := list.map(func(a: Dictionary) -> String: return String(a["name"]))
	_ok(list.size() == 3 and colors == ["#f2b631/#d8322b", "#d8322b/#1fae7c", "#1fae7c/#f2b631"] and kept
		and kinds == ["city_lights"] and (once["agents"] as Dictionary).has("writer")
		and names == ["Dragon", "Dragon 2", "Dragon 3"],
		"a note's Environment dragons become three small agents, the element's colors and choices kept, the element gone (%s)"
		% str(list))
	_ok(SmallAgent.adopted(once) == once and SmallAgent.moved(once).is_empty(), "moved again, nothing changes")
	var none := {"environment": {"elements": [{"kind": "city_lights", "seed": 7}]}}
	_ok(SmallAgent.adopted(none) == none, "the control: a note with none is left as it is")


func _read() -> void:
	var doc := {"agents": {"small": [{"name": "Dragon", "seed": 3}, {"name": "Dragon 2", "seed": 4, "off": true}]}}
	var list := SmallAgent.list_of(doc)
	_ok(list.size() == 2 and SmallAgent.in_use(list).size() == 1, "a note's list is read from its agents block, one set aside")
	var kept: Array = [{"name": "A", "only": 7}, {"name": "B"}, {"name": "C", "only": 8}]
	_ok(SmallAgent.in_use(SmallAgent.in_use(kept), 7).size() == 2 and SmallAgent.in_use(kept, 8).size() == 2,
		"one kept for an episode flies in it, handed on by a card that names none (control: in another's it does not)")
	var each := SmallAgent.MOST + 2
	var many: Array = range(2 * each).map(func(i: int) -> Dictionary: return {"name": "D%d" % i, "only": 7 if i < each else 8})
	_ok(SmallAgent.clean_list(many).size() == 2 * SmallAgent.MOST and not SmallAgent.room(SmallAgent.clean_list(many), 7)
		and SmallAgent.room(SmallAgent.clean_list(many), 9) and not SmallAgent.room(SmallAgent.clean_list(many)),
		"each episode has room for %d of its own (control: none more there, nor one for every episode)" % SmallAgent.MOST)
	var written := MiniYaml.parse("agents:\n  writer:\n    agent: claude\n  small:\n    - name: Dragon\n      seed: 638567\n"
		+ "      color: \"#f2b631\"\n      mane_color: \"#d8322b\"\n    - name: Dragon 2\n      seed: 893527\n")["data"] as Dictionary
	var read := SmallAgent.list_of(written)
	_ok(read.size() == 2 and read[0]["color"] == "#f2b631" and int(read[1]["seed"]) == 893527
		and MiniYaml.parse(MiniYaml.emit(written))["data"] == written,
		"a list as a note writes it is read so, and written back the same (%s)" % str(read))
	_ok(SmallAgent.list_of({"agents": {"writer": {}}}).is_empty(), "the control: a block with none gives none")


## How agent [param spec] is not as dragon [param i] of [constant VALUES] and [constant BODIES] pins it, a line each.
func _unpinned(spec: Dictionary, i: int) -> Array:
	var bad: Array = []
	var v := SmallAgent.values_of(spec)
	var got: Array = NUMBERS.map(func(k: String) -> float: return float(v[k])) + SmallAgent.weights_of(v).values()
	# the weights of routines added since are drawn after these, so these hold
	for j in mini(got.size(), (VALUES[i] as Array).size()):
		if absf(float(got[j]) - float(VALUES[i][j])) > 1e-9:
			bad.append("%s's %s: %s" % [String(spec["name"]), str(j), str(got[j])])
	if v["color"] != spec["color"] or v["mane_color"] != spec["mane_color"]:
		bad.append("%s's colors" % String(spec["name"]))
	var m := SerpentBody.mesh(v, SmallAgent.kind_of(v)["proportions"])
	var verts: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if verts.size() != VERTICES:
		bad.append("%s's body: %d vertices" % [String(spec["name"]), verts.size()])
		return bad
	for j in 4:
		var at: Vector3 = verts[[0, 300, 700, 1200][j]]
		if at.distance_to(BODIES[i][j]) > 2e-6:
			bad.append("%s's body: %s" % [String(spec["name"]), str(at)])
	return bad


func _dragons() -> void:
	var bad: Array = []
	var specs := SmallAgent.clean_list(DRAGONS)
	for i in specs.size():
		bad.append_array(_unpinned(specs[i], i))
	_ok(specs.size() == 3 and bad.is_empty(),
		"the note's three dragons are as they were: the same values, weights and bodies, vertex for vertex (%s)"
			% str(bad.slice(0, 3)))
	var other: Dictionary = specs[0].duplicate()
	other["seed"] = 638568
	_ok(not _unpinned(other, 0).is_empty(), "the control: another number draws another")


func _written() -> void:
	var rows := SmallAgent.fields(SLIM)
	var kind := SmallAgent.kind(SLIM)
	var inside := true
	var colors := {}
	for s in SEEDS:
		var v := Roll.values(rows, {}, s + 1)
		inside = inside and float(v["length"]) >= 18.0 and float(v["length"]) <= 22.0 and (["#3c7fe0", "#2fc2cf"].has(v["color"]))
		inside = inside and float(v["pass"]) >= 1.0 and float(v["pass"]) <= 3.0 and float(v["visit"]) >= 0.5 \
			and float(v["visit"]) <= 1.5
		colors[v["color"]] = true
	var own := rows.keys() == ["maker", "length", "color", "pass", "visit"] and float(rows["pass"]["max"]) == 4.0
	var v := Roll.values(rows, {}, 3)
	var thin := _faces(SerpentBody.mesh(v, kind["proportions"]))
	var made := _faces(SerpentBody.mesh(SmallAgent.values_of({"name": "Dragon", "seed": 3}),
		SmallAgent.kind(SmallAgent.KIND)["proportions"]))
	_ok(inside and own and colors.size() == 2 and thin.y & 1 == 1 and thin.x < made.x - 100,
		"a kind written beside the tests draws inside its own ranges, its own routines and weights, built in its own proportions: %d faces to the serpent's %d (%s)"
		% [thin.x, made.x, str(rows.keys())])
	var astray: Dictionary = Data.parsed(SLIM, SmallAgent.SCHEMA)
	astray["routines"] = [{"routine": "loop", "weight": 1.0}]
	var said := Schema.problems(astray, SmallAgent.SCHEMA, SLIM, Data.catalogs(true))
	var fine := Schema.problems(Data.parsed(SLIM, SmallAgent.SCHEMA), SmallAgent.SCHEMA, SLIM, Data.catalogs(true))
	_ok(fine.is_empty() and said.size() == 1 and said[0].contains("loop"),
		"the control: a kind naming a routine there is not is a problem the loader says (%s; as written: %s)"
		% [", ".join(said), ", ".join(fine)])


## [param m]'s faces, and whether each vertex is placed along the body with a color it knows and the whiskers sway.
func _faces(m: ArrayMesh) -> Vector2i:
	var arrays := m.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var c: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var placed := v.size() > 0 and v.size() % 3 == 0 and uv.size() == v.size() and c.size() == v.size()
	var sways := false
	for i in uv.size():
		placed = placed and uv[i].x >= 0.0 and uv[i].x <= 1.0
		var slot := roundi(c[i].r * SerpentBody.SLOT_SCALE)
		placed = placed and slot >= 0 and slot <= SerpentBody.Slot.EYE
		sways = sways or uv[i].y > 0.5
	return Vector2i(v.size() / 3, int(placed) + 2 * int(sways))


func _body() -> void:
	var made := SmallAgent.values_of({"name": "Dragon", "seed": 1, "girth": 1.0, "head": 1.0, "horns": 1.0, "whiskers": 1.0,
		"mane": 1.0, "legs": 1.0})
	var p: Dictionary = SmallAgent.kind_of(made)["proportions"]
	var full := _faces(SerpentBody.mesh(made, p))
	_ok(full.y == 3 and full.x < 1500 and SerpentBody.mesh(made, p) == SerpentBody.mesh(made.duplicate(), p),
		"the body: %d faces, each vertex placed along it, a color it knows; the whiskers sway; built once for its numbers"
			% full.x)
	var bare := made.duplicate()
	for k: String in ["horns", "whiskers", "legs"]:
		bare[k] = 0.0
	var plain := _faces(SerpentBody.mesh(bare, p))
	_ok(plain.x < full.x - 100 and (plain.y & 2) == 0, "a part at 0 is not built (%d faces without horns, whiskers or legs)"
		% plain.x)
	_ok((full.y & 2) == 2, "the control: at 1 the whiskers are built, and sway")

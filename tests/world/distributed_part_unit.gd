extends "res://tests/unit_ok_case.gd"

## An episode's distributions drawn (src/world/distributed_part.gd): a unit of tests/world/world_units_check.gd
## (`-- --only=distributed_part_unit`)
##
## - members are named by the keys the set plays the plan's adds under, in order; a make is found by the plan's words for it
##   wherever it stands, else by its key (control: a make for other words is not taken).
## - a thing with a body is no row that wanders, whoever wrote it (control: sparks, a heap and a crumb are).
## - a reply is kept only where its distributions have no problem, a member of no add among them (control: a good reply is kept).
## - a fixture episode's file and plan, built from members as a designer writes them (named parts, a glass light): a drawn node
##   for each member's variant, each drawing its meshes, every copy counted, the box what stands fills, nothing said wrong.
##   Control: with no make for the lights, only the towers are drawn.
## - what a camera frames: the box most copies stand in, not one ground far wider than the rest (control: the whole box holds
##   it); every copy where there are too few to leave one out.
## - what the distributor and the reader are told: every layout, every name handed and each choice's options; the reader told no
##   table.
## - the streets a camera goes down: each street its layout cut, a point every piece, each on the lowest copy standing near it, a
##   point with none near on the floor it is given (control: the slab the city stands on, wider than any copy, is no street's
##   ground).

const ROOT := "user://distributed_part_unit"
const STUFF := {"pale": {"kind": "painted", "color": "#ffffff"}, "lamp": {"kind": "glass", "color": "#ffffff", "clarity": 0.25}}
const TOWER := {"name": "tower", "parts": [{"name": "body", "shape": "box", "size": [10, 100, 10], "material": "pale"}]}
const LIGHT := {"name": "light", "parts": [{"name": "bulb", "shape": "box", "size": [2, 2, 2], "material": "lamp"}]}
const ADDS := [{"thing": "member", "words": "a plain tower"}, {"thing": "member", "words": "a small light"}]
const CITY := {"distributions": [
	{"key": "towers", "members": [{"thing": "member", "variants": 2, "warps": [{"use": "taper", "by": {"roll": [0.0, 0.5]}}]}],
		"layout": {"use": "grid", "size": [60, 40], "step": [5, 5]},
		"law": [{"name": "h", "formula": "lerp(5, 20, 1 - mid)"}, {"name": "w", "formula": "3"}, {"name": "d", "formula": "3"}],
		"palette": ["#8390bd"]},
	{"key": "lights", "members": [{"thing": "member_2"}],
		"layout": {"use": "on", "of": "towers", "where": "top", "count": [1, 1]},
		"law": [{"name": "glow", "formula": "3"}, {"name": "size", "formula": "0.4"}], "shadows": false}]}


func _init() -> void:
	_alive()
	_left_out()
	_members()
	_kept()
	_built()
	_framed()
	_goes_on()
	_told()
	_streets()
	Files.remove_tree(ROOT)
	print("distributed_part_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _make(thing: Dictionary, words: String) -> Dictionary:
	return {"kept": String(thing["name"]), "asked": words, "draft": {"thing": thing, "materials": STUFF}}


## What the plan adds and the place has none of is told of; nothing is before the place is laid out, or once the plan is newer.
func _alive() -> void:
	var row := func(thing: String, wanders: Dictionary) -> Dictionary:
		return {"distributions": [{"key": "a", "members": [{"thing": thing}], "wanders": wanders}]}
	_ok(DistributedPart.living_rows(row.call("butterfly", {}), {}, []).size() == 1,
		"a shipped thing with a body is refused as a row that wanders")
	for k: String in ["spark_fly", "torch_fire", "spore_heap", "cheese_crumb"]:
		_ok(DistributedPart.living_rows(row.call(k, {}), {}, []).is_empty(), "CONTROL: a %s may drift" % k)


func _left_out() -> void:
	var dir := "user://distributed_part_unit_left"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var adds := [{"thing": "member", "words": "a well"}, {"thing": "member", "words": "a wall"},
		{"thing": "member", "words": "a gate"}]
	Files.write_json(dir.path_join("plan.json"), {"adds": adds})
	_ok(DistributedPart.left_out(dir).is_empty(), "nothing is left out of a place not laid out yet")
	var file := {"distributions": [{"key": "a", "members": [{"thing": "member_2"}]}]}
	Files.write_json(dir.path_join("distributions.json"), file)
	_ok(Array(DistributedPart.left_out(dir)) == ["a well", "a gate"],
		"what the place has none of is told of, in the plan's words")
	file["through"] = {"distributions": [{"key": "b", "members": [{"thing": "member"}, {"thing": "member_3"}]}]}
	Files.write_json(dir.path_join("distributions.json"), file)
	_ok(DistributedPart.left_out(dir).is_empty(), "THE CONTROL: none where each stands, one of them in the world seen through it")
	Files.remove_tree(ProjectSettings.globalize_path(dir))


func _members() -> void:
	var m := PropMakes.members_of(ADDS + [{"thing": "desk_thing", "words": "a lamp"}])
	_ok(m.size() == 2 and String(m[0]["key"]) == "member" and String(m[1]["key"]) == "member_2",
		"members are keyed as the set plays the plan's adds (%s)" % str(m))
	var told := PropMakes.members_told(ADDS)
	_ok(told.contains("`member_2`: a small light"), "the distributor is told each member's key and words")
	var makes := {"member": _make(TOWER, "a plain tower"), "member_9": _make(LIGHT, "a small light")}
	_ok(String(PropMakes.make_for("member", makes, ADDS).get("kept", "")) == "tower", "a make is found by its key")
	_ok(String(PropMakes.make_for("member_2", makes, ADDS).get("kept", "")) == "light",
		"a make under another key is found by the plan's words for it")
	var other := {"member_9": _make(LIGHT, "a lamp post")}
	_ok(PropMakes.make_for("member_2", other, ADDS).is_empty(), "control: a make for other words is not taken")
	var shifted := {"member": _make(LIGHT, "a small light"), "member_2": _make(TOWER, "a plain tower")}
	_ok(String(PropMakes.make_for("member", shifted, ADDS).get("kept", "")) == "tower",
		"the plan's words win over the key: a carried make moved the keys")


func _kept() -> void:
	var good := DistributedPart.distributions_kept(JSON.stringify(CITY.merged({"world": {"scale": 100}})), ADDS)
	_ok(not good.has("error") and (good["distributions"] as Array).size() == 2, "control: a good reply is kept whole")
	var bad := (CITY as Dictionary).duplicate(true)
	((bad["distributions"] as Array)[1] as Dictionary)["members"] = [{"thing": "member_5"}]
	_ok(String(DistributedPart.distributions_kept(JSON.stringify(CITY), ADDS).get("error", "")).contains("world.scale"),
		"one that says no scale is sent back for it")
	var toys := (CITY as Dictionary).duplicate(true).merged({"world": {"scale": 1000}})
	toys["distributions"][0]["law"] = [{"name": "turn", "formula": "90 * r1"}]
	_ok(String(DistributedPart.distributions_kept(JSON.stringify(toys), ADDS).get("error", "")).contains("how large"),
		"a thing designed for the episode that nothing says the size of is sent back for it")
	var one := CITY.merged({"world": {"scale": 100}})
	var left := String(DistributedPart.distributions_kept(JSON.stringify(one),
		ADDS + [{"thing": "member", "words": "a stone well"}]).get("error", ""))
	_ok(left.contains("`member_3` (a stone well) stands nowhere") and not left.contains("`member_2`"),
		"a thing of the plan's it leaves out is named back to its writer, and only that one (%s)" % left.get_slice("\n", 1))
	_ok(not DistributedPart.distributions_kept(JSON.stringify(one), ADDS + [{"thing": "member", "words": "a stone well"}], {}, "",
		true).has("error"), "...and on the last try the place is kept without it")
	var said := DistributedPart.distributions_kept(JSON.stringify(bad), ADDS)
	_ok(said.has("error") and String(said["error"]).contains("member_5"), "a member of no add is said (%s)"
		% String(said.get("error", "")).left(120))


func _built() -> void:
	var dir := ProjectSettings.globalize_path(ROOT)
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("distributions.json")
	var plan := dir.path_join("plan.json")
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(CITY))
	FileAccess.open(plan, FileAccess.WRITE).store_string(JSON.stringify({"adds": ADDS}))
	var makes := {"member": _make(TOWER, "a plain tower"), "member_2": _make(LIGHT, "a small light")}
	var city := DistributedPart.built(path, plan, makes, 5)
	var root := city["root"] as Node3D
	var names := PackedStringArray()
	for c in root.get_children():
		names.append(String(c.name))
	_ok(root.get_child_count() == 3, "a drawn node for each variant: two towers and the lights (%s)" % ", ".join(names))
	var empty := PackedStringArray()
	for c in root.get_children():
		if not c.get_children().any(func(n: Node) -> bool: return n is MultiMeshInstance3D):
			empty.append(String(c.name))
	_ok(empty.is_empty(), "each draws its meshes: a named part, a glass light (none drawn: %s)" % ", ".join(empty))
	_ok(int(city["count"]) == 13 * 9 * 2, "every copy counted: a tower on each grid point, a light on each (%d)"
		% int(city["count"]))
	var box: AABB = city["box"]
	_ok(absf(box.size.x - 0.63) < 0.02 and box.size.y > 0.19 and box.size.y < 0.22,
		"the box what stands fills: the grid's width, the tallest tower and its light (%s)" % str(box))
	_ok((city["problems"] as PackedStringArray).is_empty(), "nothing is said wrong (%s)" % str(city["problems"]))
	root.free()
	var none := DistributedPart.built(path, plan, {"member": _make(TOWER, "a plain tower")}, 5)
	_ok((none["root"] as Node).get_child_count() == 2 and int(none["count"]) == 13 * 9,
		"control: with no make for the lights only the towers are drawn (%d)" % int(none["count"]))
	(none["root"] as Node).free()


## A session's end lets no build go: the part outlives it, and the next is told nothing it was told before. Control: the part's
## own end does.
func _goes_on() -> void:
	var part := DistributedPart.new()
	part._dir = "an episode"
	part._task = WorkerThreadPool.add_task(func() -> void: pass)
	part.release()
	_ok(part._task >= 0 and part._dir == "an episode", "a session ended while the city is built leaves it being built")
	part._let_go()
	_ok(part._task == -1, "control: let go, it is not")
	part.free()


func _framed() -> void:
	var lows := PackedVector3Array()
	var highs := PackedVector3Array()
	for i in 200:
		var at := Vector3(float(i % 20) * 0.1 - 1.0, 0.0, float(i / 20) * 0.2 - 1.0)
		lows.append(at)
		highs.append(at + Vector3(0.05, 0.3, 0.05))
	lows.append(Vector3(-7.0, -0.03, -7.0))
	highs.append(Vector3(7.0, -0.02, 7.0))
	var box := DistributedPart.most_stand_in(lows, highs)
	_ok(box.size.x < 2.2 and box.size.z < 2.2 and box.size.x > 1.8 and box.position.y >= 0.0,
		"framed: the box the many copies stand in, not the ground under them (%s)" % str(box))
	var whole := AABB(lows[0], Vector3.ZERO)
	for i in lows.size():
		whole = whole.merge(AABB(lows[i], highs[i] - lows[i]))
	_ok(whole.size.x > 13.0, "control: the whole box holds the ground (%s)" % str(whole))
	var few := DistributedPart.most_stand_in(PackedVector3Array([Vector3(0, 0, 0), Vector3(-7, 0, -7)]),
		PackedVector3Array([Vector3(1, 1, 1), Vector3(7, 0.1, 7)]))
	_ok(is_equal_approx(few.size.x, 14.0), "every copy where there are too few to leave one out (%s)" % str(few))
	_ok(DistributedPart.most_stand_in(PackedVector3Array(), PackedVector3Array()) == AABB(), "nothing stands: an empty box")


func _told() -> void:
	var lang := DistributedPart.language()
	var missing := PackedStringArray()
	for k: Variant in Layouts.REGISTRY:
		if not lang.contains("`%s`" % k):
			missing.append(String(k))
	for k: Variant in Distribution.HANDED.keys() + Distribution.READS.keys():
		if not lang.contains("`%s`" % k):
			missing.append(String(k))
	_ok(missing.is_empty(), "the distributor is told every layout, name handed and name read (missing %s)" % str(missing))
	_ok(lang.contains("(one of `top`, `over`, `ridge`, `side`, `foot`, `middle`, `round`, `rim`)"),
		"...and the words a choice takes")
	for what: Array in [[Array(Data.keys("palettes")), "palette"], [SkyField.files().keys(), "sky"],
		[Landform.PAINT.keys(), "paint"],
			[Landform.MOUND.keys(), "mound"], [SkyField.NUMBERS.keys(), "sky number"], [Landform.BEYOND.keys(), "land beyond"]]:
		var left := (what[0] as Array).filter(func(k: Variant) -> bool: return not lang.contains("`%s`" % k))
		_ok(left.is_empty(), "...every %s (missing %s)" % [what[1], left])
	var from := lang.find("{\"world\"")
	var example: Variant = JSON.parse_string(lang.substr(from, lang.rfind("}") - from + 1))
	_ok(example is Dictionary and Distribution.problems(example).is_empty(), "the example it is shown reads (%s)"
		% ", ".join(Distribution.problems(example)))
	_ok(Distribution.tiles_of(example) > 0 and (example as Dictionary).has("colors"), "...a world of tiles, in colors of its own")
	var reader := DistributedPart.reader_rules("city")
	_ok(reader.contains("never filmed at a table"), "the reader is told the show is no table")


func _streets() -> void:
	var towers := Distribution.Placed.new()
	towers.streets = PackedVector2Array([Vector2(-50.0, 0.0), Vector2(50.0, 0.0)])
	towers.at = PackedVector2Array([Vector2(30.0, 3.0), Vector2(0.0, 0.0)])
	towers.bottom = PackedFloat32Array([2.0, -3.0])
	towers.size = PackedVector3Array([Vector3(3.0, 20.0, 3.0), Vector3(250.0, 2.5, 250.0)])
	var placed: Array[Distribution.Placed] = [towers]
	var lines := DistributedPart.streets_of(placed, -0.5)
	var line: PackedVector3Array = lines[0] if lines.size() == 1 else PackedVector3Array()
	_ok(line.size() == 11 and is_equal_approx(line[0].x, -0.5) and is_equal_approx(line[10].x, 0.5),
		"a street is a point every piece along it, in meters (%d points)" % line.size())
	if line.size() != 11:
		return
	_ok(is_equal_approx(line[8].y, 0.02), "a point near a copy is on it (%.3f m)" % line[8].y)
	_ok(is_equal_approx(line[0].y, -0.5), "a point with no copy near is on the floor it is given (%.3f m)" % line[0].y)
	_ok(is_equal_approx(line[5].y, -0.5), "control: the slab the city stands on is no street's ground (%.3f m)" % line[5].y)


extends "res://tests/unit_ok_case.gd"

## A city built by stages (src/world/city_stages.gd, src/platform/kept_stages.gd, scene_pack.gd): a unit of
## tests/world/cities_units_check.gd (`-- --only=city_stages_unit`)
##
## Small cities whose rows are laid on, along, across and clear of rows before them: on tiles, on level ground and on hills that
## begin where the city ends, with water, paved roads and traffic; and on a ribbon under mountains, a second world seen through
## it. Every node, mesh, buffer, picture and object of each ([CityLines]) is what the plain build gives (headless on one worker,
## which is all its rendering server bears; on a display, `tests/run_quiet.sh`, on several):
## - from nothing kept, everything kept, and any part of it kept, on one worker and on several, the stages taken in many orders.
## - a late row changed builds that row and what reads it; an early one, what is told by it too (control: each is another city).
## - a file cut short or changed is made again.
## - with nothing that can be built, what lies under the city still stands.
##
## Group: cities

const CityLines := preload("res://tests/world/city_lines.gd")
## (each run its own: two at once would take each other's stages away)
static var ROOT := "user://city_stages_unit_%d" % OS.get_process_id()
const STUFF := {"pale": {"kind": "painted", "color": "#ffffff"}, "lamp": {"kind": "glass", "color": "#ffffff", "clarity": 0.25}}
const ADDS := [{"thing": "member", "words": "a house"}, {"thing": "member", "words": "a light"}, {"thing": "member",
	"words": "a tree"}]
const HOUSE := {"name": "house", "parts": [{"name": "wall", "shape": "box", "size": [10, 12, 10], "at": [0, 6, 0],
	"material": "pale"}, {"name": "roof", "shape": "cone", "size": [13, 6, 13], "at": [0, 15, 0], "material": "pale"}]}
const LIGHT := {"name": "light", "parts": [{"name": "bulb", "shape": "ball", "size": 2, "material": "lamp"}]}
const TREE := {"name": "tree", "parts": [{"name": "crown", "shape": "ball", "size": 9, "at": [0, 9, 0], "material": "pale"}]}
const ROWS := [
	{"key": "town", "members": [{"thing": "member", "variants": 2, "warps": [{"use": "taper", "by": {"roll": [0.0, 0.4]}}]}],
		"layout": {"use": "blocks", "size": [160, 120], "block": [36, 30], "street": 8, "lots": [3, 2]},
		"law": [{"name": "w", "formula": "9"}, {"name": "d", "formula": "9"}, {"name": "h", "formula": "lerp(8, 20, r1)"}],
		"colors": {"roof": "warm"}},
	{"key": "gate", "members": [{"thing": "member"}], "layout": {"use": "crossing", "of": "river", "with": ["town"], "apart": 10},
		"law": [{"name": "size", "formula": "0.6"}]},
	{"key": "lamps", "members": [{"thing": "member_2"}], "layout": {"use": "along", "of": "town", "spacing": 9, "side": 0.6},
		"law": [{"name": "keep", "formula": "step(0.1, clear)"}, {"name": "lit", "formula": "2"}], "shadows": false},
	{"key": "smoke", "members": [{"thing": "member_2"}], "layout": {"use": "on", "of": "town", "where": "top", "count": [0, 1]},
		"law": [{"name": "glow", "formula": "1"}]},
	{"key": "trees", "members": [{"thing": "member_3", "variants": 2}], "layout": {"use": "scatter", "size": [500, 500],
		"spacing": 16}, "law": [{"name": "keep", "formula": "step(1, lane) * step(1, clear)"}],
			"palette": ["#507040", "#708040"]},
	{"key": "wires", "members": [{"thing": "member_2"}],
		"layout": {"use": "strung", "of": "town", "with": ["lamps"], "kind": "neat",
		"how": {"served": 1, "drop": 14}}, "law": []},
	{"key": "flags", "members": [{"thing": "member_2"}], "layout": {"use": "on_lines", "of": "wires", "spacing": 9},
		"law": [{"name": "size", "formula": "0.2"}]},
	{"key": "flocks", "members": [{"thing": "member_3"}], "layout": {"use": "scatter", "size": [300, 300], "spacing": 60},
		"law": [{"name": "size", "formula": "0.5"}]}]
const COLORS := {"sets": {"warm": {"blurb": "warm", "colors": ["#c08040", "#a06030"], "vary": 0.05}}}
const RIVER := {"key": "river", "label": "a river", "through": [[-30, -900], [-20, 0], [-30, 900]], "wander": 10, "bend": 200,
	"wide": 12, "cut": 3, "ease": 10}
const ROAD := {"key": "road", "at": [60, 0], "turn": 90, "wander": 10, "bend": 200, "road": 6}
const BAND := {"width": 300, "thick": 10, "wall": 20, "metal": "#808080", "ahead": [{"length": 1200, "bend": 200, "aside": 100,
	"roll": 0}], "behind": [{"length": 1200, "bend": 200, "aside": 100, "roll": 5}]}

## Hills that begin where the city ends (`flat` 0: how far it reaches is asked), and a ribbon's land under mountains.
const HILLS := {"shape": "hills", "height": 30, "size": 200, "flat": 0, "rise": 0.4, "rough": 0.3, "reach": 800,
	"color": "#4a4f2a", "water": {"level": -4}, "paint": {"ground": "#4c522b", "path_width": 0, "worn": 0.5, "lush": 0.5,
	"shade_under": 0.6}}
const VALE := {"shape": "hills", "height": 8, "size": 200, "flat": 100, "rise": 0, "rough": 0.2, "color": "#4a4f2a",
	"water": {"level": -2}, "paint": {"ground": "#4c522b", "lush": 0.3, "shade_under": 0.3},
	"rims": {"height": 30, "wide": 40, "rough": 0.7, "size": 60}}
const CARS := {"key": "cars", "members": [{"thing": "member"}], "layout": {"use": "along", "of": "road", "spacing": 60},
	"law": [{"name": "size", "formula": "0.2"}]}
const PAVED := {"of": ["road", "town"], "least": 4, "lane": 1.2, "pavement": 0.6}

var _dir := ""
var _makes := {}


func _init() -> void:
	_told_itself()
	_dir = ProjectSettings.globalize_path(ROOT)
	Files.remove_tree(ROOT)
	DirAccess.make_dir_recursive_absolute(_dir)
	for k: Array in [["member", HOUSE, "a house"], ["member_2", LIGHT, "a light"], ["member_3", TREE, "a tree"]]:
		_makes[k[0]] = {"kept": String((k[1] as Dictionary)["name"]), "asked": k[2], "draft": {"thing": k[1], "materials": STUFF}}
	FileAccess.open(_dir.path_join("plan.json"), FileAccess.WRITE).store_string(JSON.stringify({"adds": ADDS}))
	var was := DistributedPart.staged
	KeptStages.moved = ROOT.path_join("kept")
	CityStages.code_said = "a test"
	var flat := {"distributions": [ROWS[0], CARS] + ROWS.slice(1), "colors": COLORS, "courses": [RIVER, ROAD],
		"world": {"tiles": 2},
		"seen": {"land": HILLS}, "roads": PAVED, "routines": [{"use": "street_traffic", "of": "cars", "with": {"passes": true}}]}
	var band := {"distributions": ROWS, "colors": COLORS, "courses": [RIVER], "world": {"tiles": 4, "ribbon": BAND},
		"seen": {"land": VALE},
			"through": {"distributions": ROWS.slice(0, 3), "colors": COLORS, "courses": [RIVER],
			"world": {"tiles": 4, "ribbon": BAND}}}
	_all_ways("on level ground", {"distributions": ROWS, "colors": COLORS, "courses": [RIVER, ROAD], "world": {"tiles": 2}})
	_all_ways("on tiles", flat)
	_all_ways("on a ribbon", band)
	_changed(flat)
	_bare(flat)
	KeptStages.moved = ""
	CityStages.code_said = ""
	KeptStages.shuffled = 0
	DistributedPart.staged = was
	Files.remove_tree(ROOT)
	print("city_stages_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## What one node's copy of a shader is told for itself comes back with it (control: one told nothing is told nothing).
func _told_itself() -> void:
	var root := Node3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "shader_type spatial;\ninstance uniform float worn = 1.0;\nvoid fragment() { ALBEDO = vec3(worn); }"
	for told: bool in [true, false]:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.material_override = mat
		if told:
			ScenePack.tell_itself(mi, "worn", 0.25)
		root.add_child(mi)
	var again := ScenePack.made_of(bytes_to_var(var_to_bytes(ScenePack.of(root).data())) as Dictionary) as Node3D
	var got := again.get_child(0) as MeshInstance3D if again != null else null
	_ok(got != null and got.get_instance_shader_parameter("worn") == 0.25
		and (again.get_child(1) as MeshInstance3D).get_instance_shader_parameter("worn") != 0.25,
		"what a node's own copy of a shader is told is kept")
	root.free()
	if again != null:
		again.free()


## City [param file] built, what was made kept: `[its lines, the stages made, opened, its problems]`.
func _city(file: Dictionary, staged := true, makes := _makes) -> Array:
	var path := _dir.path_join("distributions.json")
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(file))
	DistributedPart.staged = staged
	var city := DistributedPart.built(path, _dir.path_join("plan.json"), makes, 5)
	var out: Array = [CityLines.of(city), [], [], city["problems"], int(city["count"])]
	if city.has("keeps"):
		(city["keeps"] as Callable).call()
	if city.get("graph") is KeptStages:
		out[1] = (city["graph"] as KeptStages).made
		out[2] = (city["graph"] as KeptStages).opened
	for w: Variant in [city.get("through"), city]:
		if w is Dictionary:
			((w as Dictionary)["root"] as Node).free()
	return out


func _kept() -> PackedStringArray:
	var out := PackedStringArray()
	var dir := _dir.path_join("kept/cache/cities")
	for f in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
		out.append(dir.path_join(f))
	return out


func _same(a: Array, b: Array, what: String) -> bool:
	var off := CityLines.differ(a[0], b[0])
	if not off.is_empty():
		_ok(false, "%s: %s" % [what, "\n      ".join(off)])
	return off.is_empty()


func _all_ways(name: String, file: Dictionary) -> void:
	var plain := _city(file, false)
	_ok(int(plain[4]) > 200 and (plain[3] as PackedStringArray).is_empty(), "%s: the fixture stands (%d copies; %s)" % [name,
		plain[4], ", ".join(plain[3])])
	_ok(_same(plain, _city(file, false), "plain again"), "%s: the plain build is the same city twice" % name)
	var cut := file.duplicate(true)
	(cut["distributions"] as Array).pop_back()
	_ok(not CityLines.differ(plain[0], _city(cut, false)[0]).is_empty(), "%s: CONTROL: without its last row it is another" % name)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var right := 0
	var runs := 0
	var fell := 0
	for k in 11:
		KeptStages.shuffled = k * 77 + 1 if k > 0 else 0
		CityStages.threads = [0, 1, 2, 4][k % 4]
		if k % 5 == 0:
			for path in _kept():
				Files.remove(path)
		elif k % 5 > 1:
			for path in _kept():
				if rng.randf() < 0.5:
					Files.remove(path)
		var got := _city(file)
		runs += 1
		fell += 1 if str(got[3]).contains("one piece") else 0
		right += 1 if _same(plain, got, "%s, run %d" % [name, k]) else 0
		if k % 5 == 0:
			_ok((got[2] as Array).is_empty() and not (got[1] as Array).is_empty(),
				"%s, run %d: with nothing kept all is made (%d)"
				% [name, k, (got[1] as Array).size()])
		if k % 5 == 1:
			_ok((got[1] as Array).is_empty() and not (got[2] as Array).is_empty(),
				"%s, run %d: kept, all is opened (%d; made: %s)"
				% [name, k, (got[2] as Array).size(), ", ".join(got[1])])
	CityStages.threads = 0
	KeptStages.shuffled = 0
	_ok(right == runs, "%s: the same city from nothing, all and any part of it kept, in every order (%d of %d)"
		% [name, right, runs])
	_ok(fell == 0, "%s: never by falling back on the plain build" % name)
	var one := _kept()[0]
	var bytes := FileAccess.get_file_as_bytes(one)
	FileAccess.open(one, FileAccess.WRITE).store_buffer(bytes.slice(0, bytes.size() / 2))
	var two := _kept()[1]
	bytes = FileAccess.get_file_as_bytes(two)
	bytes[bytes.size() - 3] ^= 255
	FileAccess.open(two, FileAccess.WRITE).store_buffer(bytes)
	_ok(_same(plain, _city(file), "damaged"), "%s: a file cut short and one changed are made again" % name)


func _changed(file: Dictionary) -> void:
	# (every stage kept, those too that a city opened whole never asks for)
	for path in _kept():
		Files.remove(path)
	_city(file)
	for k: Array in [[8, "late", "flocks"], [0, "early", "town"]]:
		var other := file.duplicate(true)
		((other["distributions"] as Array)[k[0]] as Dictionary)["law"] = [{"name": "size", "formula": "0.8"}]
		var plain := _city(other, false)
		var got := _city(other)
		var rows := (got[1] as Array).filter(func(s: String) -> bool: return s.begins_with("row:"))
		_ok(_same(plain, got, String(k[1])), "a row changed %s is the city built whole" % k[1])
		_ok(rows.has("row:" + String(k[2])) and (rows.size() == 1) == (String(k[1]) == "late"),
			"...and places again what reads it (%s)" % ", ".join(rows))
		_ok(not (got[1] as Array).any(func(s: String) -> bool: return s.begins_with("member:")), "...building no member again")


func _bare(file: Dictionary) -> void:
	var plain := _city(file, false, {})
	var got := _city(file, true, {})
	_ok(_same(plain, got, "bare") and (plain[0] as PackedStringArray).size() > 8 and not str(got[3]).contains("one piece"),
		"with no make at all the land still stands, by stages (%d lines; %s)" % [(got[0] as PackedStringArray).size(),
			str(got[3]).left(200)])

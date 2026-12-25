extends SceneTree

## thrown_bake_check - solids thrown as real bodies ([ThrownBake]), run for real in a process of its own: a game's dice from where
## each sits ([method SatRound.throw_from]), and glazed tiles (tests/fixtures/props/tile.prop.json) thrown at a shelf on a wall:
##
## - everything comes to rest where the request lets it, flat on the face the record names, in a throw's time;
## - it comes from the hand, goes away from it, is heard only while it is thrown, and is the same twice;
## - a tile tossed at the shelf comes to rest on it or on the floor, never in it or through the wall (the control: with no wall
##   there, some land past where it was);
## - gravity, measured from a thing in the air, is gravity (the control is its value: a moon's would read as a moon's).
##
##     timeout 300 godot --headless --path . --script tests/world/thrown_bake_check.gd

const OUT := "res://dist/check_thrown_bake"
const TILE := "res://tests/fixtures/props/tile.prop.json"
const WALL := -0.3
var fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(dir)
	var dice := _dice(dir.path_join("a.bin"))
	var first := await _bake(dice)
	var again := await _bake(_dice(dir.path_join("b.bin")))
	_check(not first.is_empty() and first == again, "two runs of the same throws are the same")
	if not first.is_empty():
		_read(dice, first)
		_falls(first)
	var tiles := _tiles(dir.path_join("c.bin"), true)
	var shelf := await _bake(tiles)
	_read(tiles, shelf)
	var past := _past(shelf)
	var open := _past(await _bake(_tiles(dir.path_join("d.bin"), false)))
	_check(past == 0, "%d tiles went through the wall" % past)
	_check(open > 0, "control: with no wall, tiles land past where it was (%d)" % open)
	print("thrown_bake_check: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)


static func _dice(out: String) -> Dictionary:
	var dice := func(shapes: Array, mat: String, size := 1.0) -> Array:
		return shapes.map(func(s: int) -> Dictionary: return {"solid": "res://data/props/die_%d.prop.json" % s, "size": size, "material": mat})
	var sat := PlayedKind.of("board").sat
	var req := {"out": out, "seed": 9, "within": sat.landing(), "solids": [], "boxes": [sat.ground()]}
	req["throws"] = [
		PlayedKind.of("board").sat.throw_from(1, 105.0, dice.call([20], "plastic"), [], 9),
		PlayedKind.of("board").sat.throw_from(2, -105.0, dice.call([20, 20], "metal"), [], 9),
		PlayedKind.of("board").sat.throw_from(3, 50.0, dice.call([6, 6, 6, 6, 6, 6, 6, 6], "plastic"),
			[{"at": Vector2(0.0, -0.03), "w": 0.03, "down": false}], 9),
		PlayedKind.of("board").sat.throw_from(4, -50.0, dice.call([4, 8, 10, 12], "stone"), [], 9),
		PlayedKind.of("board").sat.throw_from(5, 0.0, dice.call([20], "wood", 1.6), [], 9),
		PlayedKind.of("board").sat.throw_from(6, 180.0, dice.call([10, 10], "glass"), [], 9)]
	return req


static func _tiles(out: String, walled: bool) -> Dictionary:
	var throws: Array = []
	for k in 6:
		var aims := PackedVector3Array()
		for a in 10:
			aims.append(Vector3(-0.15 + 0.05 * float(k), 0.1, WALL + 0.05))
		throws.append({"id": k, "hand": Vector3(0.0, 0.25, 0.4), "aims": aims,
			"things": [{"solid": TILE, "material": "ceramic"}, {"solid": TILE, "material": "ceramic", "flat": false}]})
	var boxes: Array = [{"at": Vector3(0.0, -0.1, 0.0), "half": Vector3(2.0, 0.1, 2.0)}]
	if walled:
		boxes.append({"at": Vector3(0.0, 0.5, WALL - 0.05), "half": Vector3(2.0, 0.5, 0.05)})
		boxes.append({"at": Vector3(0.0, 0.09, WALL + 0.05), "half": Vector3(0.5, 0.01, 0.05)})
	return {"out": out, "seed": 4, "within": Rect2(-1.9, -1.9, 3.8, 3.8), "boxes": boxes, "throws": throws}


func _bake(request: Dictionary) -> Dictionary:
	var out := String(request["out"])
	var req := out + ".request"
	Files.write_bytes(req, var_to_bytes(request))
	Files.remove(out)
	var pid := OS.create_process(OS.get_executable_path(),
		PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "--log-file", out + ".log", "--headless",
		"--fixed-fps", str(ThrownBake.TICKS), "--script", "res://src/world/thrown_bake.gd", "--", req]))
	while pid > 0 and OS.is_process_running(pid):
		await process_frame
	if not FileAccess.file_exists(out):
		_check(false, "the bake wrote nothing")
		return {}
	var got: Variant = bytes_to_var(FileAccess.get_file_as_bytes(out))
	return (got as Dictionary)["throws"] if got is Dictionary else {}


func _read(request: Dictionary, throws: Dictionary) -> void:
	_check(throws.size() == (request["throws"] as Array).size(), "every throw is in the record")
	for rd: Dictionary in request["throws"]:
		var id := int(rd["id"])
		var got: Dictionary = throws.get(id, {})
		var things: Array = got.get("things", [])
		_check(things.size() == (rd["things"] as Array).size(), "throw %d has its things" % id)
		_check(float(got.get("dur", 0.0)) > 0.2 and float(got.get("dur", 9.0)) < ThrownBake.WATCH_MOST,
			"throw %d took a throw's time" % id)
		for k in things.size():
			var asked: Dictionary = rd["things"][k]
			var keys: PackedFloat32Array = things[k]["keys"]
			var n := keys.size() / 8
			_check(n >= 2, "throw %d thing %d moved" % [id, k])
			var last := Vector3(keys[(n - 1) * 8 + 1], keys[(n - 1) * 8 + 2], keys[(n - 1) * 8 + 3])
			var q := Quaternion(keys[(n - 1) * 8 + 4], keys[(n - 1) * 8 + 5], keys[(n - 1) * 8 + 6], keys[(n - 1) * 8 + 7])
			var solid := PropMakes.solid_of(String(asked["solid"]))
			var read := CutSolid.lies(solid, Basis(q.normalized()))
			if bool(asked.get("flat", true)):
				_check(read.y >= ThrownBake.flat_enough(solid), "throw %d thing %d lies flat: %.3f" % [id, k, read.y])
			_check(int(read.x) == int(things[k]["face"]), "throw %d thing %d says what it lies on" % [id, k])
			_check((request["within"] as Rect2).has_point(Vector2(last.x, last.z)), "throw %d thing %d is where it may be: %s"
				% [id, k, last])
			var reach := CutSolid.reach(solid) * float(asked.get("size", 1.0))
			_check(last.y > 0.0 and last.y < 0.1 + reach, "throw %d thing %d lies on something: %.3f" % [id, k, last.y])
			var first := Vector3(keys[1], keys[2], keys[3])
			var hand: Vector3 = rd["hand"]
			_check(first.distance_to(hand) < 0.25, "throw %d thing %d comes from the hand: %s, %s" % [id, k, first, hand])
			_check(Vector2(last.x - hand.x, last.z - hand.z).length() > Vector2(first.x - hand.x, first.z - hand.z).length(),
				"...and goes from it")
		var hits: PackedFloat32Array = got.get("hits", PackedFloat32Array())
		_check(hits.size() >= 6 and hits.size() / 6 == (got["against"] as PackedStringArray).size(), "throw %d is heard" % id)
		for j in range(0, hits.size(), 6):
			_check(hits[j] >= 0.0 and hits[j] <= float(got["dur"]) + 0.01 and hits[j + 2] >= -0.02,
				"a hit is during the throw, over the ground")


## Gravity, measured from nothing but where a thing was before it first landed.
func _falls(throws: Dictionary) -> void:
	var keys: PackedFloat32Array = throws[1]["things"][0]["keys"]
	var g := -(keys[34] - 2.0 * keys[18] + keys[2]) / pow((keys[32] - keys[0]) * 0.5, 2.0)
	_check(g > 8.0 and g < 11.5, "gravity reads as gravity: %.2f" % g)


static func _past(throws: Dictionary) -> int:
	var out := 0
	for id: int in throws:
		for d: Dictionary in throws[id]["things"]:
			var keys: PackedFloat32Array = d["keys"]
			out += 1 if keys[keys.size() - 5] < WALL else 0
	return out

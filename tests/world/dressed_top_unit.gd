extends "res://tests/unit_ok_case.gd"

## dressed_top_unit - a top with things set out on it round what is worked there, from rows alone ([DressedTop], [SetStock],
## [SetDown], [RoomDrawn]): a kitchen counter round a chopping board (tests/fixtures/sets/counter.json), with no pad, no pen, no
## mat and no light of its own, laid by its own recipe.
##
## - A number is a counter, the same again, another another; it has none of a desk's things in its look.
## - Over many numbers nothing stands on the board and what is tall stands behind it (control: the same counters laid by the
##   writing desk's recipe stand tall things beside it).
## - A thing that may lie there twice does now and then, the others never.
## - What is chosen lies there, each once, in the set's order; in a light that leads with nothing burning, what burns is set down
##   (control: by daylight it is not).
## - What a hand placed, turned and sized lies there, is, and settles on what is under it, the rest set down round it (control:
##   left to the recipe it lies elsewhere).
## - What a hand moves, turns and sizes is shown there at once on the top standing, where the top stood again has it (control: not
##   moved, it stands elsewhere); what a hand lets go of stays, for the recipe to place.
## - A lamp turns to the board wherever it stands and lights it no harder than it can take.
## - What has no room is left off what stood ([method DressedTop.stood_of]), and stands there with room.
## - A row's every name is one its files have, for the counter and each set of data/sets/ (control: a counter whose jar is worded
##   by what nothing draws).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=dressed_top_unit`)

const COUNTER := "res://tests/fixtures/sets/counter.json"
const SEEDS := 24
## What a layout must take for a top's things to be laid by it.
const TAKES: PackedStringArray = ["fills", "reach", "tall_h"]


func _init() -> void:
	var a := DressedTop.of(COUNTER, 3)
	_ok(var_to_str(a) == var_to_str(DressedTop.of(COUNTER, 3)) and var_to_str(a) != var_to_str(DressedTop.of(COUNTER, 4))
		and not a.has("pen") and not a.has("paper") and not a.has("lamp") and (a["layers"] as Array).is_empty()
			and DressedTop.unlit(a),
		"a number is a counter, with no pad, pen, mat or light (%s)" % str(a.keys()))
	_laid()
	_chosen()
	_by_hand()
	_shown_moved()
	_lamp()
	_room()
	var wrong := PackedStringArray()
	for key: String in Data.keys("sets") + PackedStringArray([COUNTER]):
		if Data.read("sets", key).has("top"):
			wrong.append_array(_unknown(key, DressedTop.row(key), DressedTop.stock(key).things))
	var worded: Dictionary = DressedTop.stock(COUNTER).things.duplicate(true)
	worded["pencil_cup"] = (worded["pencil_cup"] as Dictionary).merged({"says": {"front": "its label"}})
	var bad := _unknown(COUNTER, DressedTop.row(COUNTER), worded)
	_ok(wrong.is_empty() and bad.size() == 1 and bad[0].contains("its label"),
		"each name of a top's rows is one its files have (%s; control: %s)" % [", ".join(wrong), ", ".join(bad)])
	print("dressed_top_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _laid() -> void:
	var board := DressedTop.work_size(COUNTER) * 0.5
	var on := 0
	var count := 0
	var tall := Vector2i.ZERO
	var as_desk := Vector2i.ZERO
	var twice := {}
	for seed in SEEDS:
		var look := DressedTop.of(COUNTER, seed, {"mood": "daylight"})
		var kinds: Array = (look["things"] as Array).map(func(t: Dictionary) -> String: return String(t["kind"]))
		for k: String in kinds:
			if kinds.count(k) > 1:
				twice[k] = true
		for foot: Dictionary in _feet(look, seed, {}):
			count += 1
			on += int(Layout.overlap(foot["foot"], Layout.box(-board, board)))
			if bool(foot["tall"]):
				tall += Vector2i(int(foot["behind"]), 1)
		for foot: Dictionary in _feet(look, seed, {"layout": "desk"}):
			if bool(foot["tall"]):
				as_desk += Vector2i(int(foot["behind"]), 1)
	_ok(count > SEEDS and on == 0 and tall.y > SEEDS / 2 and tall.x == tall.y and as_desk.x < as_desk.y,
		"nothing of %d stands on the board, each of %d tall ones behind it (control: by a desk's recipe %d of %d)"
			% [count, tall.y, as_desk.x, as_desk.y])
	_ok(twice.keys() == ["mug"], "two cups may lie there, two of nothing else (%s)" % str(twice.keys()))


## Each thing of [param look] as it was set down, told [param told]: its footprint, whether its row is tall, and whether it is all
## behind the board.
func _feet(look: Dictionary, seed: int, told: Dictionary) -> Array:
	var got := DressedTop.generate({"look": look, "seed": seed}, told)
	var things := DressedTop.stock(COUNTER).things
	var back := -DressedTop.work_size(COUNTER).y * 0.5
	var out: Array = []
	for t: Dictionary in got["things"]:
		var node: Node3D = t["made"]["node"]
		var foot: PackedVector2Array = node.get_meta("foot")
		if foot.is_empty():
			continue
		out.append({"foot": foot, "tall": bool(things[t["key"]]["tall"]),
			"behind": Array(foot).all(func(p: Vector2) -> bool: return p.y < back)})
	(got["root"] as Node).free()
	return out


func _chosen() -> void:
	var by_day := DressedTop.of(COUNTER, 3, {"things": ["ruler", "mug", "mug"], "mood": "daylight"})
	var by_candle := DressedTop.of(COUNTER, 3, {"things": ["ruler", "mug"], "mood": "candlelight"})
	_ok(DressedTop.kinds(by_day) == ["mug", "ruler"] and DressedTop.kinds(by_candle) == ["mug", "ruler", "tealights"],
		"what is chosen lies there, and by candlelight what burns (%s; control: by day %s)"
			% [DressedTop.kinds(by_candle), DressedTop.kinds(by_day)])


func _by_hand() -> void:
	var picks := {"things": ["ruler", "mug", "eraser"], "mood": "daylight"}
	var placed := picks.merged({"places": {"mug": [0.5, 0.25]}, "turns": {"mug": 90.0}, "sizes": {"mug": 2.0, "ruler": 99.0}})
	var free := _stood(DressedTop.of(COUNTER, 5, picks), 5)
	var held := _stood(DressedTop.of(COUNTER, 5, placed), 5)
	_ok((held["mug"]["at"] as Vector3).is_equal_approx(Vector3(0.5, 0.25, PI * 0.5)) and bool(held["mug"]["settle"])
		and not bool(held["ruler"]["settle"]) and not (free["mug"]["at"] as Vector3).is_equal_approx(held["mug"]["at"])
		and is_equal_approx(held["mug"]["tall"], free["mug"]["tall"] * 2.0)
		and is_equal_approx(held["ruler"]["tall"], free["ruler"]["tall"] * SetDown.SIZED.y),
		"what a hand placed lies there as it turned and sized it (%s; control: the recipe's %s)"
			% [held["mug"]["at"], free["mug"]["at"]])
	var feet: Array = held.values().map(func(t: Dictionary) -> PackedVector2Array: return t["foot"])
	_ok(not Layout.overlap(feet[0], feet[1]) and not Layout.overlap(feet[0], feet[2]) and not Layout.overlap(feet[1], feet[2]),
		"the rest lie clear of it")


func _shown_moved() -> void:
	var picks := {"things": ["ruler", "mug", "eraser"], "mood": "daylight", "places": {"mug": [0.4, 0.2]}}
	var was := {"look": DressedTop.of(COUNTER, 5, picks), "seed": 5}
	var now := {"look": DressedTop.of(COUNTER, 5, picks.merged({"places": {"mug": [0.5, 0.25]}, "turns": {"mug": 90.0},
		"sizes": {"mug": 1.5}}, true)), "seed": 5}
	var a := DressedTop.generate(was, {})
	var b := DressedTop.generate(now, {})
	var stood := _node(a, "mug")
	var again := _node(b, "mug")
	var shown := DressedTop.moved_thing("mug", stood, stood.transform, was, now)
	_ok(shown.origin.distance_to(again.transform.origin) < 1e-4 and shown.basis.is_equal_approx(again.transform.basis)
		and stood.transform.origin.distance_to(again.transform.origin) > 0.05,
		"what a hand moved is shown where the top stood again has it (%s, %s; control: it stood at %s)"
			% [shown.origin, again.transform.origin, stood.transform.origin])
	picks.erase("places")
	var let_go := {"look": DressedTop.of(COUNTER, 5, picks), "seed": 5}
	_ok(DressedTop.moved_thing("mug", stood, stood.transform, was, let_go) == stood.transform,
		"what a hand lets go of stays until the recipe places it")
	(a["root"] as Node).free()
	(b["root"] as Node).free()


static func _node(got: Dictionary, kind: String) -> Node3D:
	for t: Dictionary in got["things"]:
		if String(t["key"]) == kind:
			return (t["made"] as Dictionary)["node"]
	return null


## Each thing of [param look] by its kind, as it stood.
func _stood(look: Dictionary, seed: int) -> Dictionary:
	var got := DressedTop.generate({"look": look, "seed": seed}, {})
	var out := {}
	for t: Dictionary in got["things"]:
		var node: Node3D = t["made"]["node"]
		out[t["key"]] = {"at": node.get_meta("at"), "foot": node.get_meta("foot"), "settle": bool(t.get("settle", false)),
			"tall": (t["made"]["size"] as AABB).size.y}
	(got["root"] as Node).free()
	return out


func _lamp() -> void:
	var look := DressedTop.of(COUNTER, 5, {"things": ["lamp"], "mood": "lamplight"})
	var got := DressedTop.generate({"look": look, "seed": 5}, {})
	var made: Dictionary = got["things"][0]["made"]
	var node: Node3D = made["node"]
	var to_board := -Vector2(node.position.x, node.position.z).normalized()
	var lights: Array = made["lights"]
	_ok(Vector2(node.basis.z.x, node.basis.z.z).normalized().dot(to_board) > 0.999 and not lights.is_empty()
		and lights.all(func(e: Dictionary) -> bool: return float(e["energy"]) > 0.0),
		"a lamp turns to the board, its %d lights as strong as it can take" % lights.size())
	(got["root"] as Node).free()


func _room() -> void:
	var look := DressedTop.of(COUNTER, 6, {"things": ["mug", "eraser"], "mood": "daylight"})
	var before := DressedTop.stood_of(look, 6)
	_stood(look, 6)
	var stood := DressedTop.stood_of(look, 6)
	var full := DressedTop.generate({"look": look, "seed": 6}, {"clear": [1.0, 1.0]})
	(full["root"] as Node).free()
	_ok(before == ["mug", "eraser"] and stood == before and DressedTop.placed_of(look, 6).is_empty()
		and DressedTop.stood_of(look, 6).is_empty(),
		"what has no room is left off what stood (control: with room, %s)" % str(stood))


## The names set [param key]'s [param top] and [param things] read that its files do not have.
func _unknown(key: String, top: Dictionary, things: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var draws: PackedStringArray = ["top"]
	var takes: PackedStringArray = TAKES.duplicate()
	draws.append_array(PackedStringArray(top["flat"]) + PackedStringArray(top["keyed"]))
	if not String(top["light_from"]).is_empty():
		takes.append(String(top["light_from"]))
	if top.has("lying"):
		for k: String in ["off", "at", "turn", "apart", "shift", "sway"]:
			takes.append(String(top["lying"][k]))
		if not (top["keyed"] as Array).has(top["lying"]["what"]):
			out.append("%s: lying `%s` is not keyed" % [key, top["lying"]["what"]])
	for kind: String in things:
		var row: Dictionary = things[kind]
		draws.append_array(PackedStringArray((row.get("says", {}) as Dictionary).values()))
		if row.has("stack"):
			draws.append(String(row["stack"]["draws"]))
	for what in draws:
		if not Draws.gives(String(top["draws"]), what):
			out.append("%s: nothing draws `%s`" % [key, what])
	for name in takes:
		if not (Layout.recipe(String(top["layout"]))["takes"] as Dictionary).has(name):
			out.append("%s: its layout takes no `%s`" % [key, name])
	return out

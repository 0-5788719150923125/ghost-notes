extends "res://tests/unit_ok_case.gd"

## draft_tools_unit - an agent's tools over a draft from their file alone ([DraftTools]): tests/fixtures/toolsets/walk.json, a
## day's walk, with no code beside it; and every file of data/toolsets/.
##
##   a unit of tests/agent/agent_units_check.gd (`-- --only=draft_tools_unit`)
##
## - Each tool is listed with its words, the numbers it was opened with in them; one whose `when` is nothing is not offered
##   (control: it is where it is).
## - A row of a name already there replaces it where it stands, whatever its case (control: another name goes after it); one is
##   taken out by name.
## - A part of the draft deeper in is begun and worked on at its `at`, the rest as it was.
## - What is worked out of the draft follows each change. A check turns it away (control: not once it is met), one marked `once`
##   one time only.
## - Handed in, it is what was written, and the tools are closed.
## - A draft saved and taken up again goes on as it was, with what it was sent back for.
## - The model maker's bench (data/toolsets/diorama.json): a thing is put by name with its materials, one with none is refused and
##   changes nothing, a block is sent back once, and what is wanted and not made is said (control: made, it is handed in by name);
##   a land's tools are not a figure's.
## - One opened beside another offers the other's tools with its own, and hands it its calls.
## - The puppeteer's (data/toolsets/acts.json), with no set to stand: an act goes by its slug and one with no name is numbered;
##   one is owed a look until it is marked looked at, and again once it is put again; what a toolset holds is let go of as it
##   closes, given up where a call is in hand.
## - Every file of data/toolsets/ asks only for gatherers that are there.

const ROOT := "user://draft_tools_unit"
const FILE := "res://tests/fixtures/toolsets/walk"


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await _check()
	_every()
	await _models()
	await _beside()
	await _acts()
	Rules.clear()
	Files.remove_tree(ROOT)
	print("draft_tools_unit: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	quit(0 if _fails == 0 else 1)


func _open(dir: String, feeds := true, keep := false) -> DraftTools:
	var doc: Dictionary = Schema.filled(JSON.parse_string(FileAccess.get_file_as_string(FILE + ".json")), DraftTools.SCHEMA)
	return DraftTools.new(doc, ProjectSettings.globalize_path(ROOT.path_join(dir)), {"far": 20, "feeds": feeds}, keep)


func _check() -> void:
	_ok(Rules.hold("fixture/walk", FileAccess.get_file_as_string(FILE + ".md")).is_empty(), "its words are sound")
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE + ".json"))
	_ok(Schema.problems(doc, DraftTools.SCHEMA, "walk").is_empty(), "its file is sound: %s"
		% [Schema.problems(doc, DraftTools.SCHEMA, "walk")])
	var t := _open("a")
	var listed := t.list_tools()
	_ok(listed.map(func(d: Dictionary) -> String: return d["name"]) == ["plan", "eat", "hand_in"] and String(listed[0]["description"]).contains("20 km"),
		"its tools, told how far: %s" % [listed])
	_ok(_open("b", false).list_tools().size() == 2, "one that is not offered is not listed")
	var got: Dictionary = await _open("b", false).call_tool("eat", {"day": "one"})
	_ok(got.has("error"), "nor answered")

	got = await t.call_tool("hand_in", {})
	_ok(got.has("error") and String(got["text"]).contains("no title"), "with no title it is not handed in: %s" % [got])
	got = await t.call_tool("plan", {"title": "Out and back", "stops": [{"name": "Mill", "km": 4}, {"name": "Ford", "km": 9}]})
	_ok(String(got["text"]) == "13 km: Mill, Ford.", "what it comes to: %s" % [got])
	got = await t.call_tool("plan", {"stops": [{"name": " MILL", "km": 8}, {"name": "Hill", "km": 7}]})
	_ok(String(got["text"]) == "24 km: MILL, Ford, Hill.", "one of its name in its place, another after: %s" % [got])
	await t.call_tool("eat", {"day": "one", "meals": [{"what": "bread"}]})
	await t.call_tool("eat", {"day": "two", "meals": [{"what": "pears"}]})
	_ok(t.draft()["days"] == {"one": {"meals": [{"what": "bread"}]}, "two": {"meals": [{"what": "pears"}]}}
		and (t.draft()["stops"] as Array).size() == 3,
		"a part deeper in: %s" % [t.draft()])
	got = await t.call_tool("hand_in", {})
	_ok(got.has("error") and String(got["text"]).contains("24 km is more than 20") and not t.submitted, "sent back once: %s"
		% [got])

	AgentResume.save(t.dir, t, 5, 0)
	var again := _open("a", true, true)
	_ok(AgentResume.restore(again, AgentResume.read_checkpoint(t.dir)) and again.draft() == t.draft(), "taken up again as it was")
	got = await again.call_tool("hand_in", {})
	_ok(not got.has("error") and String(got["text"]) == "Handed in: Out and back.", "and not sent back a second time: %s" % [got])
	_ok(JSON.parse_string(FileAccess.get_file_as_string(again.dir.path_join(AgentToolset.SUBMISSION)))
		== JSON.parse_string(JSON.stringify(again.draft())),
		"what is handed in is what was written")
	got = await again.call_tool("plan", {"drop": ["hill"]})
	_ok(got.has("error") and (again.draft()["stops"] as Array).size() == 3, "and it is closed")
	await t.call_tool("plan", {"drop": ["hill", "mill"]})
	_ok((t.draft()["stops"] as Array).size() == 1, "control: one that is open drops by name")


class Held extends RefCounted:
	var said := PackedStringArray()

	func release() -> void:
		said.append("released")

	func halt() -> void:
		said.append("halted")


func _acts() -> void:
	var held := Held.new()
	var t := DraftTools.of("acts", ProjectSettings.globalize_path(ROOT.path_join("acts")),
		{"stage": held, "table": {}, "beats": 2, "data": {}})
	var act := {"name": "Lift It", "beat": 1, "length": 2, "tracks": [{"thing": "cup", "law": "carry", "to": [0, 0, 0]}]}
	await t.call_tool("act", {"acts": [act, {"beat": 1}]})
	await t.call_tool("act", {"acts": act.merged({"name": "lift-it", "length": 3}, true)})
	_ok((t.draft()["acts"] as Array).map(func(a: Dictionary) -> Array: return [a["name"], a.get("length")]) == [["lift-it", 3], ["act-2", null]],
		"an act by its slug, in its place, and one numbered: %s" % [t.draft()])
	var row: Dictionary = (t.rows_of()["submit"]["checks"] as Array)[1]["told"]["names"]
	var owed := func() -> Variant: return DraftTools.Bench.new(t, {}, {"seen": t._seen}).read(row)
	_ok(owed.call() == "lift-it", "what is owed a look: %s" % [owed.call()])
	t._seen["lift-it"] = true
	_ok(owed.call() == "", "control: not once it is looked at: %s" % [owed.call()])
	await t.call_tool("act", {"acts": [act]})
	_ok(owed.call() == "lift-it", "and again once it is put again")
	var gone: Dictionary = await t.call_tool("remove", {"names": ["LIFT it"]})
	_ok(String(gone["text"]).contains("lift-it") and (t.draft()["acts"] as Array).size() == 1,
		"taken out by its name however it is said: %s" % [gone])
	t._busy = true
	t.release()
	t._busy = false
	t._answered()
	_ok(Array(held.said) == ["halted", "released"], "what it holds is given up, then let go of: %s" % [held.said])


func _models() -> void:
	var dir := ProjectSettings.globalize_path(ROOT.path_join("figures"))
	var t := DraftTools.of("diorama", dir, {"land": 0, "seed": 1, "wanted": [{"name": "Goat", "looks": "a goat"}]})
	_ok(t.list_tools().map(func(d: Dictionary) -> String: return d["name"]) == ["figure", "remove", "library", "look", "submit"], "a figure's tools")
	var part := {"shape": "box", "size": [1, 1, 1], "at": [0, 0.5, 0], "material": "clay"}
	var clay := {"clay": {"substance": "clay", "color": "#b08060"}}
	var got: Dictionary = await t.call_tool("figure", {"figures": [{"name": "Goat"}]})
	_ok(got.has("error") and (t.draft()["figures"] as Array).is_empty(), "one that is no thing is not put: %s" % [got])
	got = await t.call_tool("figure", {"figures": [{"looks": "nobody"}]})
	_ok(got.has("error") and String(got["text"]).contains("Nothing was put"), "nor one with no name: %s" % [got])
	got = await t.call_tool("submit", {})
	_ok(got.has("error") and String(got["text"]).contains("Not modeled yet: Goat"), "what is wanted is said: %s" % [got])
	got = await t.call_tool("figure", {"figures": [{"name": "Goat", "thing": {"parts": [part]}}], "materials": clay})
	_ok(not got.has("error") and String(got["text"]).contains("Goat: modeled"), "put, it is modeled: %s" % [got])
	got = await t.call_tool("submit", {})
	_ok(got.has("error") and String(got["text"]).contains("a block or two"), "a block is sent back once: %s" % [got])
	got = await t.call_tool("submit", {})
	var made: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(AgentToolset.SUBMISSION)))
	_ok(t.submitted and (made["figures"] as Dictionary).keys() == ["Goat"] and String(made["figures"]["Goat"]["name"]) == "Goat"
		and made["materials"] == clay,
		"and handed in by name, with what it is made of: %s" % [made])
	var land := DraftTools.of("diorama", ProjectSettings.globalize_path(ROOT.path_join("land")), {"land": 1, "seed": 1})
	_ok(land.list_tools().map(func(d: Dictionary) -> String: return d["name"]) == ["land", "place", "plan", "remove", "library", "look", "submit"], "a land's")
	got = await land.call_tool("land", {"name": "The Fens", "hills": [{"at": [40, 40], "radius": 10, "height": 4}]})
	_ok(String(got["text"]).contains("(1 hills"), "what stands is said: %s" % [got])
	got = await land.call_tool("submit", {})
	_ok(got.has("error") and String(got["text"]).contains("0 places"), "a board with no places is not handed in: %s" % [got])
	for n: String in ["Mill", "Keep"]:
		await land.call_tool("place",
			{"places": [{"name": n, "at": [30, 30], "thing": {"parts": [part, part, part, part, part]}}], "materials": clay})
	got = await land.call_tool("remove", {"names": ["nowhere"]})
	_ok(not got.has("error") and String(got["text"]).contains("Nothing of those names"), "what is not there is not taken")
	got = await land.call_tool("submit", {})
	_ok(not got.has("error") and land.submitted, "with two it is: %s" % [got])


func _beside() -> void:
	var walk := _open("beside")
	var asked: Array = []
	var state := {"state": "gone"}
	var t := DraftTools.of("act_sound", "", {"beside": walk, "heard": func(windows: int) -> Dictionary:
		asked.append(windows)
		return state})
	_ok(t.list_tools().map(func(d: Dictionary) -> String: return d["name"]) == ["plan", "eat", "hand_in", "listen"], "those it is beside are offered first")
	var got: Dictionary = await t.call_tool("listen", {})
	_ok(asked.size() == 1 and not String(got["text"]).is_empty(), "what it is handed to ask is asked: %s" % [got])
	got = await t.call_tool("plan", {"title": "By the river"})
	_ok(not got.has("error") and String(walk.draft()["title"]) == "By the river",
		"and a tool of the other's is the other's to answer")


func _every() -> void:
	_ok(not Data.keys("toolsets").is_empty(), "there are toolsets")
	for name: String in Data.keys("toolsets"):
		var missing := _asked_in(Data.read("toolsets", name)).filter(func(a: String) -> bool: return not Pipeline.ASKS.has(a))
		_ok(missing.is_empty(), "%s asks for what nothing gathers: %s" % [name, missing])
	_ok(_asked_in({"a": [{"asks": "x"}]}) == ["x"], "control: a gatherer deep in one is seen")


func _asked_in(v: Variant) -> Array:
	var out: Array = []
	if v is Dictionary:
		if (v as Dictionary).get("asks") is String:
			out.append(v["asks"])
		for k: Variant in v:
			out.append_array(_asked_in(v[k]))
	elif v is Array:
		for one: Variant in v:
			out.append_array(_asked_in(one))
	return out

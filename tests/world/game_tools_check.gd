extends SceneTree

## game_tools_check - the table, live: a scene played through the tools, the players answered by a stand-in, and what comes out is
## a script the rest of the show reads (next/tabletop.md). It holds that the tools write the script in the order things happened,
## that a line can only be someone at the table saying words, that nothing rolled can be hidden or thrown again, that a player's
## question reaches them with nothing the game master keeps from them, and that a game can end early and the scenes left are
## nothing. It holds that a roll's need is set before it lands and its verdict is the ledger's, that the answer carries no number
## but the dice's, that a scene is not handed in on a roll nobody answered, that a stretch with no dice is handed in only when
## asked twice, and that a chapter named at the end names the stretch. It holds it on a d20 game, a wargame's bucket of sixes on a
## board measured in inches, and a percentile game with no map. No game is named in the code: this test is where the three stand.
## The controls are the refused calls. It holds an episode's references ([References]): no step where nobody asked for any; its
## own, or those of the episode it was begun from, written before the plan and told to every agent after; each locked one kept as
## it is and the rest written anew, or, every one locked, kept with nothing asked; the pictures of the look the author attached
## shown to its writer, told to write the look from them (control: none attached, none shown and nothing said of them); a
## deleted episode's locked ones, ids and all, under the show's next episode begun from nothing, the rest still written anew
## (control: before the delete none, and another show's none). What a
## character carries and how it is built are read from its looks and kept for its stand-in (control: read with no build, none).
##
##     timeout 300 godot --headless --path . --script tests/world/game_tools_check.gd

const ROOT := "user://_game_tools_check"
const ROLLED := "table/game_master.heard_roll"
var fails := 0
var people := PackedStringArray(["Dell", "Bea", "Milo"])
## What each player asked was sent, in order.
var asked_of: Array = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	Episode.root = ROOT
	await _d20()
	await _wargame()
	await _percentile()
	await _honest()
	await _prep()
	_gather()
	await _prompts()
	_steps()
	_references()
	_pages()
	await _stickers()
	_budget()
	Files.remove_tree(ROOT)
	print("game_tools_check: ", "ALL OK" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)


func _tools(scene := "1", sheets := {"Bea": {"hit points": 12}, "Milo": {"hit points": 9, "pack": ["rope"]}},
	plan := {}) -> DraftTools:
	var ep := Episode.open("game-check", 77)
	DirAccess.make_dir_recursive_absolute(ep.dir)
	AgentJobs.stand_in = func(spec: Dictionary) -> String:
		asked_of.append(spec)
		return "says yes"
	return DraftTools.of("session", ep.job_dir("say:" + scene),
		{"played": {"kind": "board", "marks": "table", "rolled": ROLLED, "people": Array(people),
		"prepared": {"Bea": {"wants": "to pet the goat", "character": "BEA-CHARACTER"}, "Milo": {"wants": "to buy the bridge"}},
			"sheets": sheets, "land": {}, "seed": 77,
		"plan": {"episode_title": "The Toll Bridge"}, "stretch": _stretch(scene, 5, plan), "pace": Manuscript.SAID_WORD,
			"before": "Dell: Welcome.", "off": [],
		"context": "", "writer": {"backend": "claude", "model": "", "effort": ""}}})


## Stretch [param which] of a session of [param parts] planned as [param plan], as its master is told it.
func _stretch(which: String, parts: int, plan := {}) -> Dictionary:
	var ep := PaperEpisode.of("table", {"plan": {"game": true, "staging": {"source": "none"},
		"spread": {"positions": range(parts).map(func(_i: int) -> Dictionary: return {"name": "Part"})}}.merged(plan, true)},
		{"step": "say:" + which, "kind": "say:K" if which.is_valid_int() else "say:" + which})
	return ep.fact("stretch", int(which) if which.is_valid_int() else null)


func _words(which: String, parts: int, plan := {}) -> Vector2i:
	var told := _stretch(which, parts, plan)
	return Vector2i(int(told["lo"]), int(told["hi"]))


## The pages page [param k] of [param pages] is painted beside, oldest first.
func _beside(pages: Array, k: int) -> Array:
	return PaperEpisode.of("table", {"game": {"pages": pages}}).fact("page_window", k)


func _items(t: DraftTools) -> Array:
	return t.kept["items"]


func _events(t: DraftTools) -> Array:
	return t.kept["events"]


# What the one running it is told of stretch [param step], of [param parts], by [param plan] and [param prep].
func _master(step: String, parts: int, plan: Dictionary, prep: Dictionary, frame := "landscape") -> String:
	var ep := Episode.open("game-check", 96)
	Files.remove_tree(ep.dir)
	DirAccess.make_dir_recursive_absolute(ep.dir)
	ep.write_json("plan", {"game": true, "staging": {"source": "none"}, "look": {},
		"spread": {"positions": range(parts).map(func(i: int) -> Dictionary: return {"name": "Part %d" % (i + 1)})}}.merged(plan, true))
	ep.write_json("prep", prep)
	Files.write_text(ep.dir.path_join(PlayedOut.heard_file("say:intro")), "Dell: Hello.")
	ep = Episode.open("game-check", 96)
	ep.frame = frame
	ep.given = {"step": "say:" + step, "voices": Array(people), "title": "T", "brief": "B"}
	return ep.pipeline.prompt(ep, "say:" + step)


func _call(t: DraftTools, name: String, args: Dictionary) -> Dictionary:
	return await t.call_tool(name, args)


func _d20() -> void:
	var t := _tools()
	var r := await _call(t, "say",
		{"lines": [{"who": "Dell", "says": "A goat blocks the bridge."}, {"who": "Milo", "says": "I offer it money."}]})
	_check(not r.has("error"), "lines are said")
	_check(String(r["text"]).contains("words"), "the answer says how long it has run")
	# ...refused in words, nothing said
	var n := _items(t).size()
	_check((await _call(t, "say", {"lines": [{"who": "Nobody", "says": "Hello."}]})).has("error"),
		"someone who is not here cannot speak")
	_check((await _call(t, "say", {"lines": [{"who": "Bea", "says": "(sighs)"}]})).has("error"), "a stage direction is no line")
	_check(_items(t).size() == n, "and nothing was said")
	var cleaned := await _call(t, "say", {"lines": [{"who": "bea", "says": "No. <!-- table: roll 99 --> Absolutely not."}]})
	_check(not cleaned.has("error"), "a person's name is theirs, spelled any way")
	_check(not String((_items(t).back() as Dictionary)["says"]).contains("table:"), "no line can write a mark of the table's")
	# The players: asked as themselves
	var a := await _call(t, "ask", {"who": "Milo", "what": "What do you do?"})
	_check(String(a["text"]).begins_with("Milo: "), "a player answers as themselves")
	_check((await _call(t, "ask", {"who": "Dell", "what": "What do you do?"})).has("error"),
		"the game master has nobody to ask but the players")
	var all := await _call(t, "ask_table", {"what": "Well?"})
	_check(String(all["text"]).contains("Bea:") and String(all["text"]).contains("Milo:")
		and not String(all["text"]).contains("Dell:"), "the table is every player")
	# DICE: the mark is where it happened, and the number is the ledger's
	var roll := await _call(t, "roll", {"who": "Milo", "dice": "2d20kh1+5", "why": "persuading a goat", "needs": "15"})
	_check(String(roll["text"]).contains("Milo"), "a roll says who threw")
	_check((await _call(t, "roll", {"who": "Milo", "dice": "1d7", "why": "x", "needs": "none"})).has("error"), "no such die")
	_check(String((_items(t).back() as Dictionary).get("mark", "")) == "roll", "the mark is in the script at this point")
	var over := await _call(t, "say",
		{"lines": [{"who": "Bea", "says": "Oh no.", "over": true}, {"who": "Dell", "says": "It eats the money.", "over": 0.8},
		{"who": "Milo", "says": "Why.", "together": true}]})
	_check(not over.has("error"), "lines may overlap")
	# The board, and every refusal leaves it as it was
	_check((await _call(t, "place", {"figure": "Goat", "at": [1, 1], "looks": "a goat"})).has("error"), "no figure with no map")
	await _call(t, "map", {"name": "The Bridge", "looks": "a bridge over a gorge", "size": [20, 14]})
	await _call(t, "place", {"figure": "Goat", "at": [10, 7], "looks": "a large goat"})
	await _call(t, "place", {"figure": "Milo's figure", "at": [2, 7], "looks": "a small man", "owner": "Milo"})
	var far := await _call(t, "move", {"figure": "Milo's figure", "to": [8, 7]})
	_check(String(far["text"]).contains("6"), "a move says how far")
	_check((await _call(t, "move", {"figure": "Goat", "to": [50, 50]})).has("error"), "off the map is refused")
	await _call(t, "change", {"who": "Milo", "field": "hit points", "by": -9, "why": "the goat"})
	await _call(t, "fall", {"figure": "Milo's figure"})
	await _call(t, "reveal", {"name": "The Goat", "looks": "a very large goat, angry"})
	_check(String((await _call(t, "state", {}))["text"]).contains("hit points: 0"), "the sheet is what happened to it")
	await _call(t, "say", {"lines": [{"who": "Dell", "says": "Milo is down.", "chapter": "A Reasonable Goat"}]})
	var end := await _call(t, "end_scene", {})
	_check(not end.has("error") and t.submitted, "a scene ends")
	_check((await _call(t, "say", {"lines": [{"who": "Dell", "says": "One more thing."}]})).has("error"),
		"what is handed in is closed")
	# The script: it reads as the rest of the show reads it
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(t.dir.path_join(AgentToolset.SUBMISSION)))
	_check(got is Dictionary, "the scene is handed in")
	var text := String((got as Dictionary)["text"])
	var body := "<!-- table: begin -->\n\n%s" % text
	var parsed := MarkedScript.of("table").parse(body)
	var kinds: Array = (parsed["actions"] as Array).map(func(a: Dictionary) -> String: return String(a["kind"]))
	for k: Variant in ["roll", "map", "place", "move", "fall", "reveal"]:
		_check(kinds.has(k), "the script's moves include %s" % k)
	_check(int(parsed["count"]) == 0, "none of them draws a card")
	_check((parsed["chapters"] as Array).size() == 1, "a chapter named as it was played")
	var chunks: Array = ReadingPlan.make(String(parsed["speakable"]), "",
		{"reader": "Dell", "bare": 1.0, "outro": 0.0})["chunks"]
	var overlapping := 0
	var names := {}
	for c: Variant in chunks:
		names[String((c as Dictionary)["speaker"])] = true
		if ReadingJoin.overlaps(c):
			overlapping += 1
	_check(overlapping == 3, "its overlaps reach the voice: %d" % overlapping)
	_check(names.has("Bea") and names.has("Milo") and names.has("Dell"), "everyone speaks, in their own voice: %s"
		% str(names.keys()))
	# The events' ids match the marks: no mark names what did not happen
	var ids := {}
	for e: Variant in (got as Dictionary)["events"]:
		ids[int((e as Dictionary)["id"])] = String((e as Dictionary)["kind"])
	for a2: Variant in parsed["actions"]:
		var ad: Dictionary = a2
		if Moves.of("table").move(String(ad["kind"])).names == "event":
			_check(String(ids.get(int(ad["card"]), "")) == String(ad["kind"]), "mark %s %d names what happened"
				% [ad["kind"], ad["card"]])
	# What was heard: rolls and lines, for the next scene and the players
	var heard := PlayedOut.transcript((got as Dictionary)["items"], (got as Dictionary)["events"], ROLLED)
	_check(heard.contains("Milo: I offer it money.") and heard.contains("(Milo rolls"), "what was heard is lines and rolls")


## A board measured in inches, a bucket of sixes, and no one running it but one side: the same tools.
func _wargame() -> void:
	var t := _tools("2", {"Bea": {"models": 10}, "Milo": {"models": 10}})
	await _call(t, "map", {"name": "The Ridge", "looks": "a ridge", "size": [24, 24], "grid": false, "unit": "inch"})
	await _call(t, "place", {"figure": "Bea's squad", "at": [2.5, 3.0], "looks": "ten small soldiers", "owner": "Bea"})
	var m := await _call(t, "move", {"figure": "Bea's squad", "to": [5.5, 7.0]})
	_check(String(m["text"]).contains("5") and String(m["text"]).contains("inch"), "a move is measured in the game's own unit")
	var hit := await _call(t, "roll", {"who": "Bea", "dice": "20d6>=3", "why": "shooting", "needs": "none"})
	_check(String(hit["text"]).contains("successes"), "a bucket counts")
	await _call(t, "change", {"who": "Milo", "field": "models", "by": -4})
	await _call(t, "say", {"lines": [{"who": "Dell", "says": "Four come off."}]})
	await _call(t, "end_scene", {})
	_check(t.submitted, "a wargame's turn is a scene like any other")


## No map at all, a percentile, a game that ends: the scenes left are nothing.
func _percentile() -> void:
	var t := _tools("3", {"Bea": {"sanity": 50}, "Milo": {"sanity": 30}})
	var r := await _call(t, "roll", {"who": "Bea", "dice": "1d100", "why": "not screaming", "needs": "<=50"})
	_check(String(r["text"]).contains("="), "a percentile is a number")
	await _call(t, "change", {"who": "Bea", "field": "sanity", "by": -5})
	await _call(t, "say", {"lines": [{"who": "Milo", "says": "I buy a boat."}]})
	var hid := await _call(t, "roll",
		{"who": "Dell", "dice": "1d20", "why": "whether anyone noticed", "hidden": true, "needs": 12.0})
	_check(String(hid["text"]).contains("Behind the screen") and String(hid["text"]).contains("12 or more"),
		"a hidden roll says so, and a need may be a plain number")
	# the control: the game cannot end on dice nobody answered, and nothing of its ending is written
	_check((await _call(t, "game_over", {"how": "x"})).has("error") and not _events(t).any(func(e: Dictionary) -> bool: return e["kind"] == "over") and not t.submitted,
		"nothing ends on dice nobody answered")
	await _call(t, "say", {"lines": [{"who": "Dell", "says": "Nobody notices."}]})
	var end := await _call(t, "game_over", {"how": "the last of them bought a boat"})
	_check(not end.has("error") and t.submitted, "a game can end")
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(t.dir.path_join(AgentToolset.SUBMISSION)))
	_check(bool((got as Dictionary)["over"]), "and says it did")
	var ledger := Ledger.of("game", {}, (got as Dictionary)["events"])
	_check(ledger.over and ledger.over_how.contains("boat"), "the ledger stands over, from its events")
	_check(((got as Dictionary)["events"] as Array).filter(func(e: Dictionary) -> bool: return String(e["kind"]) == "over").size() == 1, "and ended once")
	# a hidden roll: what the table heard has no number
	var heard := PlayedOut.transcript((got as Dictionary)["items"], (got as Dictionary)["events"], ROLLED)
	_check(heard.contains("behind the screen"), "the table knows a hidden die landed")
	var hidden_words := String(((got as Dictionary)["events"] as Array).filter(func(e: Dictionary) -> bool: return bool(e.get("hidden", false)))[0]["words"])
	_check(not heard.contains(hidden_words), "...and not what it came to")


## The dice are answered as they landed: a need set first and judged by the ledger, no id that reads as a die, no scene handed in
## on a roll left hanging, and a stretch with no dice handed in only on asking again.
func _honest() -> void:
	var t := _tools("4")
	await _call(t, "say", {"lines": [{"who": "Dell", "says": "The rope bridge sways."}]})
	var n := _events(t).size()
	_check((await _call(t, "roll", {"who": "Bea", "dice": "1d20+4", "why": "crossing"})).has("error"),
		"a roll says what it needs")
	_check((await _call(t, "roll", {"who": "Bea", "dice": "1d20+4", "why": "crossing", "needs": "a lot"})).has("error"),
		"in a form that can be read")
	_check(_events(t).size() == n and _items(t).size() == 1, "and nothing was thrown")
	var r := await _call(t, "roll", {"who": "Bea", "dice": "1d20+4", "why": "crossing", "needs": "13"})
	var e: Dictionary = _events(t).back()
	_check(String(r["text"]).begins_with("Bea's throw: ") and not String(r["text"]).contains("Roll "),
		"the answer carries no event's id")
	_check(String(r["text"]).contains("SUCCEEDS" if bool(e["made"]) else "FAILS") and bool(e["made"]) == (int(e["total"]) >= 13),
		"and says what came of it, as the dice did")
	_check(not PlayedOut.transcript(_items(t), _events(t), ROLLED).contains("needed"),
		"what the table heard is the dice, not what they needed")
	# the control: handed in on the dice, it is refused; answered, it is not
	_check((await _call(t, "end_scene", {"chapter": "The Rope Bridge"})).has("error") and not t.submitted,
		"a scene is not handed in on dice nobody answered")
	await _call(t, "say", {"lines": [{"who": "Bea", "says": "Made it."}]})
	_check(not (await _call(t, "end_scene", {"chapter": "The Rope\nBridge"})).has("error") and t.submitted, "answered, it is")
	var text := String(JSON.parse_string(FileAccess.get_file_as_string(t.dir.path_join(AgentToolset.SUBMISSION)))["text"])
	_check(text.begins_with("<!-- chapter: The Rope Bridge -->"), "a chapter named at the end opens the stretch")
	var chapters: Array = MarkedScript.of("table").parse("<!-- table: work 4 -->\n\n" + text)["chapters"]
	_check(chapters.size() == 1 and bool((chapters[0] as Dictionary)["opens"]), "and names it")
	# a stretch with no dice is asked about once; an opening is not (the control)
	var quiet := _tools("5")
	await _call(quiet, "say", {"lines": [{"who": "Dell", "says": "You sit in the inn."}]})
	_check((await _call(quiet, "end_scene", {})).has("error") and not quiet.submitted, "a stretch with no dice is asked about")
	_check(not (await _call(quiet, "end_scene", {})).has("error") and quiet.submitted, "and handed in when asked again")
	var opening := _tools("intro")
	await _call(opening, "say", {"lines": [{"who": "Dell", "says": "Sit down, everyone."}]})
	_check(not (await _call(opening, "end_scene", {})).has("error") and opening.submitted, "an opening needs no dice")


static func _lacks(prep: Variant, players: PackedStringArray) -> PackedStringArray:
	return Described.lacking("preparation", prep, players, "table/game_prep.problems")


func _prep() -> void:
	var players := PackedStringArray(["Bea", "Milo"])
	_check(not _lacks("x", players).is_empty(), "a preparation is an object")
	_check(not _lacks({"starts": "a bridge"}, players).is_empty(), "it has people")
	_check(not _lacks({"starts": "a bridge", "people": {"Bea": {"sheet": {"hp": 1}, "wants": "x"}}},
		players).is_empty(), "everyone has a sheet")
	_check(not _lacks({"starts": "a bridge",
		"people": {"Bea": {"sheet": {"hp": 1}, "wants": "x"}, "Milo": {"sheet": {"hp": 1}}}}, players).is_empty(),
		"everyone wants something")
	_check(_lacks({"starts": "a bridge",
		"people": {"bea": {"sheet": {"hp": 1}, "wants": "x"}, "Milo": {"sheet": {"hp": 1}, "wants": "y"}}}, players).is_empty(),
		"a whole one is whole")
	var tools := DraftTools.of("preparation", ProjectSettings.globalize_path(ROOT).path_join("prep_job"),
		{"seed": 3, "players": Array(players)})
	var r: Dictionary = await tools.call_tool("roll", {"dice": "4d6dl1"})
	_check(not r.has("error") and String(r["text"]).contains("="), "prep's dice are real")
	r = await tools.call_tool("submit_prep", {"prep": {"starts": "a bridge"}})
	_check(r.has("error") and String(r["text"]).contains("`people`") and not tools.submitted,
		"one that lacks something is told what")
	var sheets: Dictionary = (PaperEpisode.of("table", {"prep": {"people": {"bea": {"sheet": {"hp": 7}}}}},
		{"voices": ["Dell", "Bea"]})
		.fact("session_played") as Dictionary)["sheets"]
	_check(int((sheets["Bea"] as Dictionary)["hp"]) == 7, "a sheet is found by the person as the table spells them")


func _gather() -> void:
	var g := Ledger.of("game")
	g.map_down("The Bridge", "a bridge", [20, 14])
	g.place("Goat", [1, 1], "a goat")
	g.place("Milo's figure", [2, 2], "a man", "Milo")
	g.roll("Milo", "1d20", "x", 3)
	g.move("Goat", [5, 5])
	g.roll("Bea", "1d20", "y", 3)
	g.map_down("The Boat", "a boat", [8, 8])
	g.place("Goat", [1, 1], "a goat")
	g.reveal("The Goat", "a goat")
	var board := PlayedKind.of("board").gather(g.events, people,
		{"people": {"Bea": {"dice": {"material": "metal", "color": "#112233", "size": 2.0}}}}, {"Bea": -100.0})
	_check((board["maps"] as Array).size() == 2, "each map is painted")
	_check((board["figures"] as Array).size() == 2, "a figure is painted once, however often it stands")
	_check((board["reveals"] as Array).size() == 1, "a picture is painted")
	_check(is_equal_approx(float((board["seats"] as Dictionary)["Bea"]), -100.0), "a seat is as the voice says")
	_check(absf(float((board["seats"] as Dictionary)["Dell"])) < 0.5, "the one running it is at the far side")
	_check(float((board["seats"] as Dictionary)["Milo"]) > 45.0, "the rest are round the table")
	_check(String(((board["dice"] as Dictionary)["Bea"] as Dictionary)["material"]) == "metal", "a person's dice are theirs")
	_check(((board["dice"] as Dictionary)["Dell"] as Dictionary)["color"]
		!= ((board["dice"] as Dictionary)["Milo"] as Dictionary)["color"], "and nobody's are alike by chance")
	var at := PlayedKind.of("board").in_the_way(board)
	var ids: Array = at.keys()
	_check((at[ids[0]] as Array).size() == 2 and (at[ids[1]] as Array).size() == 2, "what stands at each throw")
	# a map lies in its room, and its squares are where the figures stand
	for m: Variant in board["maps"]:
		var rect := PlayedKind.of("board").sat.lies(m)
		_check(rect.size.x <= PlayedKind.of("board").sat.board.x + 0.001 and rect.size.y <= PlayedKind.of("board").sat.board.y
			+ 0.001,
			"a map lies in the room it has")
		_check(is_equal_approx(rect.get_center().x, PlayedKind.of("board").sat.middle.x), "in the middle")
		_check(rect.has_point(PlayedKind.of("board").sat.square(m, [0, 0]))
			and rect.has_point(PlayedKind.of("board").sat.square(m, [(m["size"] as Array)[0] - 1, (m["size"] as Array)[1] - 1])),
			"a square of a map is on it")
	var throws := HandThrows.new(PlayedKind.of("board").row["throws"], PlayedKind.of("board").sat, 3)
	throws.seats = board["seats"]
	throws.sets = board["dice"]
	var holder := Node3D.new()
	for d: Dictionary in board["events"]:
		if String(d["kind"]) == "roll":
			throws.add(int(d["id"]), String(d["who"]), (d["thrown"] as Array).map(PlayedTop._thrown), false,
				at.get(int(d["id"]), []), holder)
	holder.free()
	var req := throws.request([])
	_check((req["throws"] as Array).size() == 2, "a bake is handed every throw")
	var hand: Vector3 = ((req["throws"] as Array)[1] as Dictionary)["hand"]
	_check(Vector2(hand.x, hand.z).distance_to(PlayedKind.of("board").sat.at(-100.0, PlayedKind.of("board").sat.reach)) < 0.001,
		"from where they sit")


## What the agents are told: whole, and with nothing kept from one reaching another.
func _prompts() -> void:
	Rules.clear()
	var plan := {"episode_title": "The Toll Bridge", "premise": "a bridge"}
	var prep := {"starts": "SECRET-START", "ends": ["SECRET-END"],
		"people": {"Bea": {"wants": "BEA-WANT", "sheet": {"hp": 3}}, "Milo": {"wants": "MILO-WANT", "sheet": {"hp": 4}}}}
	var aim := _words("1", 6)
	_check(aim.x > 0 and aim.y >= aim.x, "a stretch has a length: %s" % str(aim))
	for step: Variant in ["intro", "2", "close"]:
		var text := _master(String(step), 6, plan, prep)
		_check(text.contains("SECRET-START"), "the game master has their preparation (%s)" % step)
		_check(text.contains("ask"), "...and is told to ask")
		_check(not text.contains("{{"), "nothing is left unfilled (%s)" % step)
	var asked := _tools("1", {"Bea": {"hp": 3}, "Milo": {"hp": 4}})
	asked.given["played"]["prepared"] = {"bea": {"wants": "BEA-WANT", "character": "BEA-CHARACTER"},
		"Milo": {"wants": "MILO-WANT"}}
	asked_of.clear()
	for q: String in ["Q1", "What do you do?"]:
		await _call(asked, "ask", {"who": "Bea", "what": q})
	await _call(asked, "ask", {"who": "Milo", "what": "Who are you playing?"})
	var t := String(asked_of[1]["prompt"])
	_check(t.contains("BEA-WANT") and t.contains("hp: 3") and t.contains("Dell: Welcome.") and t.contains("What do you do?")
		and t.contains("Q1") and t.contains("says yes"), "a player knows what they know")
	_check(not t.contains("SECRET") and not t.contains("MILO-WANT"), "and nothing else")
	_check(not t.contains("{{"), "nothing is left unfilled (a player)")
	# who they play reaches them from the preparation, by their name as the table spells it; the control is a player it says
	# nothing of
	var other := String(asked_of[2]["prompt"])
	_check(t.contains("BEA-CHARACTER") and not t.contains("{{"), "a player knows who they are playing")
	_check(other.contains("MILO-WANT") and not other.contains("BEA-CHARACTER") and not other.contains("BEA-WANT")
		and not other.contains("Q1"),
		"and only what was prepared for them, and what they were asked")
	var pr := {"prompt": PaperEpisode.drawn_in({}, "prep", {"nights": []}, {"title": "T", "voices": Array(people)},
		{"plan": plan})}
	_check(String(pr["prompt"]).contains("Bea") and not String(pr["prompt"]).contains("{{"), "the preparation is whole")
	for kind: Variant in ["map", "figure", "reveal"]:
		var img := PaperEpisode.drawn_in({"palette": ["#112233"], "art": "gouache"}, "image:%s:1" % kind, {}, {},
			{"game": {"%ss" % kind: [{"name": "N", "looks": "L"}]}})
		_check(img.contains("L") and not img.contains("{{"), "a %s is told what it shows" % kind)
	_check(Rules.missing.is_empty(), "every name was given: %s" % str(Rules.missing))


## The episode's steps: the session before the pictures it needs; each stretch after the last.
func _steps() -> void:
	var ep := Episode.open("game-check", 88)
	ep.write_json("plan",
		{"game": true, "staging": {"source": "none"}, "spread": {"positions": [{"name": "Part 1"}, {"name": "Part 2"}]},
		"look": {}})
	var steps := ep.steps()
	for s: Variant in ["prep", "table", "say:intro", "say:1", "say:2", "say:close", "script"]:
		_check(steps.has(s), "a game has %s: %s" % [s, str(steps)])
	_check(not steps.has("design:1"), "no card is designed")
	_check(ep.needs("say:1") == ["say:intro"] and ep.needs("say:2") == ["say:1"], "a stretch follows the last")
	_check(ep.needs("say:intro").has("prep"), "the session follows the preparation")
	_check(ep.needs("say:close") == ["say:2"], "the close follows the last stretch")
	ep.write_json("game", {"maps": [{"name": "M"}], "figures": [{"name": "F"}, {"name": "G"}], "reveals": [{"name": "R"}]})
	var after := ep.steps()
	for s: Variant in ["image:map:1", "image:figure:1", "image:figure:2", "image:reveal:1"]:
		_check(after.has(s), "the session asked for %s" % s)
	_check(ep.needs("image:map:1") == ["script"], "a picture waits for what it shows to have happened")
	ep.write_json("game",
		{"maps": [{"name": "M"}], "figures": [{"name": "F"}, {"name": "G"}], "reveals": [{"name": "R"}],
		"pages": [{"name": "P"}]})
	var fig := FileAccess.open(ep.file_of("image:figure:2"), FileAccess.WRITE)
	fig.store_string("not a picture")
	fig.close()
	_check(ep.needs("image:page:1").has("image:figure:2") and ep.has("image:figure:2")
		and not ep.made_from("image:page:1").has("image:figure:2"),
		"a page waits for the figures' pictures it is painted beside, only for order (a figure painted again leaves it fresh)")
	_check(not ep.needs("image:figure:1").has("image:page:1"), "control: a figure's picture waits for no page")
	_check(ep.file_of("image:figure:2").ends_with("figure_2.png"), "a picture is kept by name: %s" % ep.file_of("image:figure:2"))
	# ...a session gathered again lists what it asks for now, even written again inside the same second (a file's clock is in
	# seconds)
	ep.write_json("game", {"pages": [{"name": "P"}]})
	_check(ep.steps().has("image:page:1") and not ep.steps().has("image:page:2"), "a session's pages are its steps")
	ep.write_json("game", {"pages": [{"name": "P"}, {"name": "Q"}, {"name": "S"}]})
	_check(ep.steps().has("image:page:3"), "gathered again with more pages, at once, it lists them all")
	_check(ep.steps().has("diorama") and ep.steps().has("minis") and ep.needs("say:intro").has("diorama"),
		"a game models its land before play and its figures after")
	# ...the view comes back from the pages for every throw unless told not to, and for a walk told to
	_check(PlayedTop.watched({"kind": "roll"}) and PlayedTop.watched({"kind": "roll", "extreme": "lowest"})
		and PlayedTop.watched({"kind": "move", "watch": true}),
		"every throw, and a walk watched, bring the view back to the table")
	_check(not PlayedTop.watched({"kind": "move"}) and not PlayedTop.watched({"kind": "roll", "watch": false})
		and not PlayedTop.watched({"kind": "roll", "hidden": true}),
			"control: a throw told not to be watched, one behind the screen, and a walk stay under the page")
	var not_game := Episode.open("game-check", 89)
	not_game.write_json("plan", {"staging": {"source": "none"}, "spread": {"positions": [{"name": "A"}]}, "look": {}})
	_check(not not_game.steps().has("prep"), "the control: a show with no game has none of this")


## A sticker book (next/tabletop.md): `picture` takes a set and its cast in the stand-in's poses, refused in words where something
## new has no looks or a pose is none of them (control: a stand-in's pose is shown); the session lists each set, character and
## thing as a step of its own, and each character's poses as one step (`poses:K`) made from its model and the script, its starter
## then the poses its pages stand it in, each once - no whole page or figure's picture. A pose its bank lacks is taken as its one
## new drawing of the episode, a second refused saying what it has (control: that one again, and its starter, are shown). A night
## made before banks lists each of its sticker poses as a step (control), a pose made from its character's model (a model painted
## again leaves its poses stale, control: a set painted again leaves them fresh); every sticker prompt renders whole, on its flat
## ground, and a pose says its model goes with it. The speaking drawing (CutoutWords.SPEAK) is the model again with its mouth
## alone changed, never offered to the game master; control: any other pose is drawn anew from the model.
func _stickers() -> void:
	var t := _tools("4")
	var tool: Dictionary = {}
	for d: Variant in t.list_tools():
		if String((d as Dictionary)["name"]) == "picture":
			tool = d
	_check(String(tool.get("description", "")).contains("explain_both") and String(tool.get("description", "")).contains("lines"),
		"the game master is told every pose and effect")
	_check((await _call(t, "picture", {"set": "The Barn", "cast": []})).has("error"), "a new set without its looks is refused")
	var marks := _items(t).size()
	var danced := await _call(t, "picture",
		{"set": "The Barn", "looks": "a dark barn",
		"cast": [{"who": "Bea", "pose": "shock", "looks": "a tall woman", "height": 180}], "close": "Bea"})
	_check(danced.has("error") and String(danced.get("text", "")).contains("explain_both") and _items(t).size() == marks,
		"a pose that is none of the stand-in's is refused, saying them, and nothing is shown: %s" % danced.get("text", ""))
	var shown := await _call(t, "picture",
		{"set": "The Barn", "looks": "a dark barn",
		"cast": [{"who": "Bea", "pose": "point", "looks": "a tall woman", "height": 180}], "close": "Bea"})
	_check(not shown.has("error") and String((_items(t).back() as Dictionary).get("mark", "")) == "picture",
		"control: a stand-in's pose is shown, its mark where it happened: %s" % shown.get("text", ""))
	# ...a new drawing of Bea's (pointing, her bank holding none) is her one this episode: another is refused, saying what she has
	var marked := _items(t).size()
	var more := await _call(t, "picture", {"set": "The Barn", "cast": [{"who": "Bea", "pose": "shrug"}]})
	_check(more.has("error") and String(more.get("text", "")).contains("point") and String(more.get("text", "")).contains("stand")
		and _items(t).size() == marked, "a second new drawing in one episode is refused, saying the ones it has: %s"
		% more.get("text", ""))
	var again := await _call(t, "picture", {"set": "The Barn", "cast": [{"who": "Bea", "pose": "point"}]})
	var still := await _call(t, "picture", {"set": "The Barn", "cast": [{"who": "Bea", "pose": "stand"}]})
	_check(not again.has("error") and not still.has("error"),
		"control: the one it asked for again, and its starter, are shown: %s %s" % [again.get("text", ""), still.get("text", "")])
	var banked := Episode.open("game-check", 91)
	banked.write_json("plan",
		{"game": true, "staging": {"source": "none"}, "spread": {"positions": [{"name": "Part 1"}]}, "look": {}})
	banked.write_json("game",
		{"sets": [{"name": "The Barn", "looks": "a dark barn"}],
		"cast": [{"name": "Bea", "looks": "a tall woman", "height": 180.0}], "poses": [], "things": [], "figures": [],
		"pages": [{"name": "", "set": "The Barn", "cast": [{"who": "Bea", "pose": "point"}], "fx": []},
			{"name": "", "set": "The Barn", "cast": [{"who": "Bea", "pose": "shrug"}, {"thing": "A Cake"}], "fx": []},
			{"name": "", "set": "The Barn", "cast": [{"who": "Bea", "pose": "point"}], "fx": []}]})
	var bsteps := banked.steps()
	_check(bsteps.has("poses:1") and not bsteps.has("image:pose:1") and bsteps.has("image:model:1"),
		"a night gathered now paints each character's poses as one step: %s" % str(bsteps))
	_check(banked.needs("poses:1").has("image:model:1") and banked.needs("poses:1").has("script"),
		"made from its model and the script")
	_check(Array(PoseMaker.wanted_of(banked.fact("played"), 1)) == ["stand", "bust", "point", "shrug"],
		"its starter, then the poses its pages stand it in, each once: %s"
		% str(PoseMaker.wanted_of(banked.fact("played"), 1)))
	# ...and every step the producer makes is a row the Pipeline card shows (control: a step there is none of is no row)
	var rows: Dictionary = ((load("res://src/note/episode_rows.gd") as GDScript).new(Pipeline.of("table")) as Object).get("step_rows")
	var rowless: Array = []
	for st: Variant in Pipeline.of("table").rows:
		if not rows.has(StepPlan.row_of(String(st), rows)):
			rowless.append(st)
	_check(rowless.is_empty() and not rows.has(StepPlan.row_of("nothing:2", rows)),
		"every step the producer makes has its row on the Pipeline card: %s" % str(rowless))
	var ep := Episode.open("game-check", 90)
	ep.write_json("plan",
		{"game": true, "staging": {"source": "none"}, "spread": {"positions": [{"name": "Part 1"}]}, "look": {}})
	ep.write_json("game",
		{"sets": [{"name": "The Barn", "looks": "a dark barn"}],
		"cast": [{"name": "Bea", "looks": "a tall woman", "height": 180.0}],
		"poses": [{"who": "Bea", "pose": "shock"}], "things": [{"name": "A Cake", "looks": "a cake", "height": 30.0}],
			"figures": [{"name": "Bea"}],
		"pages": [{"name": "", "set": "The Barn", "cast": [{"who": "Bea", "pose": "shock"}], "fx": []}]})
	var steps := ep.steps()
	for st: Variant in ["image:set:1", "image:model:1", "image:pose:1", "image:thing:1"]:
		_check(steps.has(st), "a night made before banks paints %s: %s" % [st, str(steps)])
	_check(not steps.has("poses:1"), "control: and no bank's poses")
	_check(not steps.has("image:page:1") and not steps.has("image:figure:1"), "and no whole page, nor a figure's own picture")
	_check(ep.needs("image:pose:1").has("image:model:1"), "a pose is made from its character's model")
	# ...each painting looked at by the art director right after it is painted, and what is painted from it waiting for that look
	for kind: Variant in ["set", "model", "pose", "thing"]:
		var at := steps.find("image:%s:1" % kind)
		_check(at >= 0 and steps.find("check:%s:1" % kind) == at + 1, "%s 1 is looked at right after it is painted" % kind)
	_check(ep.needs("image:pose:1").has("check:model:1"), "a pose waits for its model to pass")
	# ...what a character carries read from its looks before its model is painted
	_check(steps.has("kit:1") and steps.find("kit:1") < steps.find("image:model:1") and ep.needs("image:model:1").has("kit:1")
		and ep.file_of("kit:1").ends_with("kit_1.json"), "what a character carries is read before its model is painted")
	_check(CarriedKit.sanitized(DataPath.record(ep.read_json("kit:%d" % 1)).get("carries", [])).is_empty(),
		"control: nothing carried where it was not read")
	_check(ep.file_of("check:set:1").ends_with("check_set_1.json") and ep.file_of("check:2").ends_with("check_2.json"),
		"a check's file names what it looked at; control: a card's keeps its name")
	_check(ep._sent_file("image:set:1").ends_with("/sent_back_set_1.json")
		and ep._sent_file("image:face").ends_with("/sent_back_face.json")
		and ep._sent_file("image:card:3").ends_with("/sent_back_3.json"),
			"a painting's send-backs are kept by its own name, a card's by number")
	_check(ep.painted_of("image:pose:1").ends_with("painted/pose_1.png"),
		"a sticker's painting lands beside the episode, to be cut")
	for st: Variant in ["image:model:1", "image:set:1"]:
		var f := FileAccess.open(ep.file_of(st), FileAccess.WRITE)
		f.store_string("one")
		f.close()
	var pose_key := ep.pipeline.key_of(ep, "image:pose:1")
	var set_key := ep.pipeline.key_of(ep, "image:set:1")
	var f2 := FileAccess.open(ep.file_of("image:set:1"), FileAccess.WRITE)
	f2.store_string("another set")
	f2.close()
	_check(ep.pipeline.key_of(ep, "image:pose:1") == pose_key and ep.pipeline.key_of(ep, "image:set:1") == set_key,
		"control: a set painted again leaves a pose as it was")
	var f3 := FileAccess.open(ep.file_of("image:model:1"), FileAccess.WRITE)
	f3.store_string("another model")
	f3.close()
	_check(ep.pipeline.key_of(ep, "image:pose:1") != pose_key, "a model painted again leaves its poses stale")
	Rules.clear()
	var look := {"palette": ["#112233"], "art": "ink on brown paper"}
	for kind: Variant in ["set", "model", "thing"]:
		var entry: Dictionary = {"set": {"name": "The Barn", "looks": "a dark barn"},
			"model": {"name": "Bea", "looks": "a tall woman", "height": 180.0},
			"thing": {"name": "A Cake", "looks": "a cake", "height": 30.0}}[kind]
		var p := PaperEpisode.drawn_in(look, "image:%s:1" % kind, {}, {},
			{"game": {{"set": "sets", "model": "cast", "thing": "things"}[kind]: [entry]}})
		_check(p.contains(String(entry["looks"])) and p.contains("ink on brown paper") and not p.contains("{{"),
			"a %s's prompt is whole" % kind)
		_check(p.contains("MAGENTA") == (kind != "set"), "a %s is painted %s"
			% [kind, "empty, as it is" if kind == "set" else "on a flat ground to be cut away"])
	var posed := func(key: String) -> String: return PaperEpisode.drawn_in(look, "image:pose:1", {}, {"dir": ep.dir}, {"game": {"cast": [{"name": "Bea", "looks": "a tall woman"}],
		"poses": [{"who": "Bea", "pose": key}]}, "image:model:1": ""})
	var pose: String = posed.call("face_shock")
	_check(pose.contains("a tall woman") and pose.contains("CLOSE") and pose.contains("model drawing")
		and not pose.contains("{{"), "a pose is told its model goes with it, and a close one is close")
	var speak: String = posed.call(CutoutWords.SPEAK)
	_check(speak.contains("unchanged but for one thing") and not speak.contains("Never copy the model's pose")
		and pose.contains("Never copy the model's pose"),
		"the speaking drawing is its model again, its mouth alone changed; control: another pose is drawn anew")
	_check(not String(tool.get("description", "")).contains(CutoutWords.SPEAK + ":"), "the game master is never offered it")
	_check(Rules.missing.is_empty(), "every name was given: %s" % str(Rules.missing))
	_reuse()


## Drawn the same next time: a character this show drew on an earlier night, by its name and looks (or by name alone), is copied
## in rather than painted, and its pose with it where the model is the very same; control: other looks are painted afresh.
func _reuse() -> void:
	var before := Episode.open("sticker-reuse", 1)
	DirAccess.make_dir_recursive_absolute(before.dir)
	before.write_json("plan",
		{"game": true, "staging": {"source": "none"}, "spread": {"positions": [{"name": "Part 1"}]}, "look": {}})
	before.write_json("game",
		{"sets": [{"name": "The Barn", "looks": "a dark barn"}],
		"cast": [{"name": "Bea", "looks": "a tall woman", "height": 180.0}],
		"poses": [{"who": "Bea", "pose": "shock"}], "things": [], "pages": []})
	for st: Variant in ["image:model:1", "image:pose:1"]:
		var f := FileAccess.open(before.file_of(st), FileAccess.WRITE)
		f.store_string("drawing of " + st)
		f.close()
	var now := Episode.open("sticker-reuse", 2)
	DirAccess.make_dir_recursive_absolute(now.dir)
	now.write_json("plan",
		{"game": true, "staging": {"source": "none"}, "spread": {"positions": [{"name": "Part 1"}]}, "look": {}})
	now.write_json("game",
		{"sets": [{"name": "The Yard", "looks": "a yard"}],
		"cast": [{"name": "bea", "looks": ""}, {"name": "Milo", "looks": "a short man"}],
		"poses": [{"who": "Bea", "pose": "shock"}], "things": [], "pages": []})
	var prod := ShowProducer.new(now, {"title": "S", "brief": "B"})
	prod._make_painted("image:model:1")
	_check(String(prod._there("image:model:1").get("by", "")) == "earlier night"
		and now.has("image:model:1"),
		"a character drawn on an earlier night is copied in, by name alone")
	prod._make_painted("image:pose:1")
	_check(String(prod._there("image:pose:1").get("by", "")) == "earlier night" and now.has("image:pose:1"),
		"and its pose, from the very same model")
	_check(prod._there("image:model:2").is_empty(),
		"control: someone never drawn is painted")
	var other := Episode.open("sticker-reuse", 3)
	DirAccess.make_dir_recursive_absolute(other.dir)
	other.write_json("plan",
		{"game": true, "staging": {"source": "none"}, "spread": {"positions": [{"name": "Part 1"}]}, "look": {}})
	other.write_json("game",
		{"sets": [{"name": "The Yard", "looks": "a yard"}], "cast": [{"name": "Bea", "looks": "Bea, now a cow"}], "poses": [],
		"things": [], "pages": []})
	var p3 := ShowProducer.new(other, {"title": "S", "brief": "B"})
	_check(p3._there("image:model:1").is_empty(),
		"control: the same name with other looks is drawn afresh")
	# ...a painting never cut is cut, not painted again, only for the entry it was painted for
	var painted := other.painted_of("image:model:1")
	DirAccess.make_dir_recursive_absolute(painted.get_base_dir())
	var pf := FileAccess.open(painted, FileAccess.WRITE)
	pf.store_string("a painting")
	pf.close()
	_check(not p3._painted_fits("image:model:1"),
		"control: a painting with nothing beside it to say what it was made from is painted again")
	Files.write_text(painted + ShowProducer.KEY_SIDE, other.pipeline.key_of(other, "image:model:1"))
	_check(p3._painted_fits("image:model:1"), "and one whose key beside it is its entry's")
	Files.write_text(painted + ShowProducer.KEY_SIDE, "another entry")
	_check(not p3._painted_fits("image:model:1"), "control: one painted for another entry is painted again")
	# ...sent back by the art director: painted again, never cut again, its painter told every fault
	Files.write_text(painted + ShowProducer.KEY_SIDE, other.pipeline.key_of(other, "image:model:1"))
	_check(p3._lands("check:model:1", "{\"verdict\": \"keep\", \"faults\": []}").is_empty()
		and FileAccess.file_exists(painted), "control: a painting kept stays to be cut")
	_check(p3._lands("check:model:1", "{\"verdict\": \"repaint\", \"faults\": [\"the left hand has six fingers\"]}")
		.is_empty() and not FileAccess.file_exists(painted) and not p3._painted_fits("image:model:1"),
		"a painting sent back is painted again, never cut as it was")
	_check(str(other.sent_back("image:model:1")) == str([["the left hand has six fingers"]]),
		"and what was wrong is kept for its painter")
	var modeled := func(faults: Array, made := {}) -> String: return PaperEpisode.drawn_in({"palette": ["#112233"], "art": "ink"}, "image:model:1", {},
		{"game": {"cast": [{"name": "Bea", "looks": "Bea"}]}, "faults": faults}, made)
	var told: String = modeled.call(["the left hand has six fingers"])
	_check(told.contains("the left hand has six fingers") and told.contains("sent it back")
		and not String(modeled.call([])).contains("sent it back"),
			"its painter is told every fault; control: a first painting is told none")
	# ...what it carries kept as the kit step read it (never in the author's library: a test is read-only), and told to its
	# painter
	_check(p3._lands("kit:1", "{\"carries\": [{\"thing\": \"sword_hip\", \"side\": \"left\"}, {\"thing\": \"lute\"}]}")
		.is_empty() and CarriedKit.sanitized(DataPath.record(other.read_json("kit:%d" % 1)).get("carries", []))
			== [{"thing": "sword_hip", "side": "left"}]
			and FigureFit.written(DataPath.record(other.read_json("kit:%d" % 1)).get("build")).is_empty(),
			"a kit read is kept, what is not on the list left out; read with no build, it has none")
	_check(p3._lands("kit:1", "{\"carries\": [{\"thing\": \"sword_hip\", \"side\": \"left\"}], "
		+ "\"build\": {\"heads\": 4.5, \"legs\": 0.4, \"wide\": 1}}").is_empty()
		and FigureFit.written(DataPath.record(other.read_json("kit:%d" % 1)).get("build"))
			== {"heads": 4.5, "legs": 0.4, "wide": 1.0}
			and CarriedKit.sanitized(DataPath.record(other.read_json("kit:%d" % 1)).get("carries", [])).size() == 1,
		"how it is built is kept beside it, for its stand-in: %s"
			% [FigureFit.written(DataPath.record(other.read_json("kit:%d" % 1)).get("build"))])
	_check(not p3._lands("kit:1", "nothing to say").is_empty(), "control: a reply with no kit is an error")
	var carried: String = modeled.call([], {"kit:1": other.read_json("kit:1")})
	_check(carried.contains("WHAT IT CARRIES") and carried.contains("left hip") and carried.contains("its hands empty")
		and not told.contains("WHAT IT CARRIES"), "its model's painter is told what it carries, its hands empty; control: none")


## An episode's references: no step where nobody asked for any; its own, or the episode's it was begun from, kept where locked;
## a deleted episode's locked ones kept for the show's next episode begun from nothing, and the rest written anew.
func _references() -> void:
	EpisodeOwn.allow_writes_for_test(ROOT)
	var bare := Episode.open("refs", 1)
	DirAccess.make_dir_recursive_absolute(bare.dir)
	_check(not References.stands_on(bare.dir) and not bare.steps().has("references") and not bare.needs("plan").has("references"),
		"control: an episode nobody asked references of has no references step")
	var first := Episode.open("refs", 2)
	var juno := {"id": "character_a1", "kind": "character", "title": "Juno", "text": "pale as ash"}
	var lane := {"id": "place_b2", "kind": "place", "title": "Bark Lane", "text": "a muddy lane"}
	_check(References.write_episode(first.dir, {"entries": [juno, lane]}).is_empty(), "references kept in an episode by a hand")
	var order: Array = first.steps()
	_check(References.stands_on(first.dir) and order.has("references") and order.find("references") < order.find("plan")
		and first.needs("plan").has("references") and first.file_of("references").ends_with(References.EPISODE_FILE),
		"an episode that keeps references writes them before its plan, which is made from them: %s" % [order.slice(0, 4)])
	var prod := ShowProducer.new(first, {"title": "S", "brief": "B"})
	_check(AskedSteps.of(prod).with_direction("SYSTEM").contains("pale as ash")
		and not AskedSteps.of(prod).with_direction("SYSTEM", References.STEP).contains("pale as ash"),
		"every agent after is told them; control: the writer of the references is not")
	var next := Episode.open("refs", 3)
	EpisodeOwn.write(next.dir, EpisodeOwn.with_lock({"from": "2"}, "place_b2", false))
	_check(References.stands_on(next.dir) and String(References.of_episode(next.dir)["from"]) == "2"
		and References.entries((References.of_episode(next.dir)["block"] as Dictionary)).size() == 2,
			"a new episode stands on those of the one it was begun from")
	var next_maker := ShowProducer.new(next, {"title": "S", "brief": "B"})
	var asked := String(AskedSteps.of(next_maker).question(References.STEP)["prompt"])
	_check(asked.contains("pale as ash") and not asked.contains("muddy lane"),
		"its writer is told the locked one as it is, and not the unlocked")
	var p2 := ShowProducer.new(next, {"title": "S", "brief": "B"})
	var reply := ('{"references": [{"kind": "place", "title": "The river shed", "called": ["the shed"], "text": "planks"}, '
		+ '{"kind": "character", "title": "juno", "text": "another"}, {"kind": "spell", "title": "Sparks", "text": "y"}]}')
	_check(p2._lands("references", reply).is_empty(), "the writer's references landed")
	var got: Array = References.entries(References.of_episode(next.dir)["block"])
	var titles: Array = got.map(func(e: Dictionary) -> String: return String(e["title"]))
	_check(titles == ["Juno", "The river shed"] and String((got[0] as Dictionary)["id"]) == "character_a1"
		and String((got[0] as Dictionary)["text"]) == "pale as ash",
		"the locked one kept as it was, the rest anew; one named as a kept one and an unknown kind left out: %s" % [titles])
	_check(References.called_of(got[1]) == PackedStringArray(["the shed"]) and References.called_of(got[0]).is_empty(),
		"what the writer says one is called is kept with it (control: the kept one, called nothing)")
	_check(not p2._lands("references", "nothing to say").is_empty(), "control: a reply with no references is an error")
	var all_locked := Episode.open("refs", 4)
	EpisodeOwn.write(all_locked.dir, {"from": "2"})
	var p4 := ShowProducer.new(all_locked, {"title": "S", "brief": "B"})
	p4._make_step(References.STEP)
	_check(all_locked.has("references")
		and References.entries((References.of_episode(all_locked.dir)["block"] as Dictionary)).size() == 2
		and p4.error_of("references").is_empty(), "carried with every one locked, they are the episode's as they stand, unasked")
	var look := ProjectSettings.globalize_path(ROOT.path_join("look.png"))
	Image.create(8, 8, false, Image.FORMAT_RGBA8).save_png(look)
	var sent: Array = []
	for attached: Array in [[], [look]]:
		Illustrations.use_for_test({"refs_by_kind": {"image": attached}}, true)
		var writer := ShowProducer.new(next, {"title": "S", "brief": "B"})
		writer.again = [References.STEP]
		AskedSteps.of(writer)._submit_job = func(job: Dictionary) -> String:
			sent.append(job)
			return "job"
		writer._make_step(References.STEP)
	var unshown: Dictionary = sent[0] if sent.size() == 2 else {}
	var shown: Dictionary = sent[1] if sent.size() == 2 else {}
	var images: Array = shown.get("images", [])
	_check(images.size() == 1 and String((images[0] as Dictionary)["path"]) == look
		and String(shown.get("prompt", "")).contains("THE LOOK, SHOWN"),
		"the pictures of the look the author attached are shown to the references' writer, told to write the look from them")
	_check(not unshown.is_empty() and (unshown.get("images", []) as Array).is_empty()
		and not String(unshown.get("prompt", "")).contains("THE LOOK, SHOWN"),
		"CONTROL: none attached, none are shown and nothing is said of them")
	Illustrations.use_for_test({}, true)
	# ...what is locked outlives its episode: deleted, its locked ones stand under the show's next episode begun from nothing
	var doomed := Episode.open("kept", 1)
	References.write_episode(doomed.dir, {"entries": [juno, lane]})
	EpisodeOwn.write(doomed.dir, EpisodeOwn.with_lock({}, "place_b2", false))
	var fresh := Episode.open("kept", 2)
	_check(not References.stands_on(fresh.dir), "control: before the delete, an episode begun from nothing stands on none")
	var discard_was := Episode.discard
	Episode.discard = Files.remove_tree
	_check(doomed.trash().is_empty() and not DirAccess.dir_exists_absolute(doomed.dir), "the episode deleted")
	Episode.discard = discard_was
	var after := References.of_episode(fresh.dir)
	var stood: Array = References.entries(after["block"])
	_check(References.stands_on(fresh.dir) and bool(after.get("kept", false)) and stood.size() == 1
		and String((stood[0] as Dictionary)["id"]) == "character_a1",
		"its locked one, its id with it, stands under the next episode begun from nothing; the unlocked one is gone: %s"
			% [stood])
	_check(References.entries(References.of_episode(Episode.open("other", 1).dir)["block"]).is_empty(),
		"control: another show's episode stands on none of it")
	var rewrites := ShowProducer.new(fresh, {"title": "S", "brief": "B"})
	var wrote: Array = []
	AskedSteps.of(rewrites)._submit_job = func(job: Dictionary) -> String:
		wrote.append(job)
		return "job"
	rewrites._make_step(References.STEP)
	_check(wrote.size() == 1 and not fresh.has("references"),
		"with only what was kept, every one locked, the writer still writes the rest (control: carried, above, it is not asked)")
	EpisodeOwn.allow_writes_for_test("")


## A page of the book: painted beside the latest earlier pages that share something with it, never every page before it, each
## attachment told what it is for, and told the story said round it (the author, 2026-11-23: a bloody spear where no fight was).
func _pages() -> void:
	var pages := [{"name": "A", "shows": ["Tanner", "the tannery"]}, {"name": "B", "shows": ["Bea"]},
		{"name": "C", "shows": ["the Tannery", "Milo"]},
		{"name": "D", "shows": ["tanner", "milo"]}, {"name": "E"}, {"name": "F", "shows": ["the river"]}]
	_check(_beside(pages, 1).is_empty(), "the first page has nothing before it")
	_check(_beside(pages, 3) == [1],
		"a page has the latest page it shares something with, by name whatever its case: %s"
		% str(_beside(pages, 3)))
	_check(_beside(pages, 4) == [1, 3], "...oldest first, two at most: %s"
		% str(_beside(pages, 4)))
	_check(not _beside(pages, 3).has(2),
		"...and never one it shares nothing with (the control: B shows Bea alone)")
	_check(_beside(pages, 5) == [4], "a page that names nothing has the page just before it")
	_check(_beside(pages, 6).is_empty(), "a page somewhere else in the story has none, and paints at once")
	var far := [{"name": "A", "shows": ["X"]}, {}, {}, {}, {}, {"name": "F", "shows": ["X"]}]
	_check(_beside(far, 6).is_empty(),
		"nor one further back than four pages (the control: the same names, near)")
	_check(_beside([{"shows": ["X"]}, {"shows": ["X"]}], 2) == [1], "...which it has")
	var ep := Episode.open("game-check", 99)
	ep.write_json("plan",
		{"game": true, "staging": {"source": "none"}, "spread": {"positions": [{"name": "Part 1"}]}, "look": {}})
	ep.write_json("game", {"figures": [], "pages": pages})
	_check(ep.needs("image:page:4").has("image:page:3") and ep.needs("image:page:4").has("image:page:1")
		and not ep.needs("image:page:4").has("image:page:2"),
		"a page waits for the pages of its window: %s" % str(ep.needs("image:page:4")))
	_check(not ep.needs("image:page:6").has("image:page:5"), "...and for no other (the control)")
	_check(not ep.made_from("image:page:4").has("image:page:3"), "...only for order: a page painted again leaves the next fresh")
	# the story round a page, from the script: what was said before, what is said over it, up to the next page or the table
	var script := "<!-- speaker: Narrator -->\nThe door creaks open.\n\n<!-- speaker: Bea -->\nI go in first.\n\n<!-- table: picture 12 -->\n\nBea: still here\n\n<!-- speaker: Milo -->\n<!-- over -->\nWait for me.\n\n<!-- speaker: Narrator -->\nInside, a vat steams.\n\n<!-- table: picture 13 -->\n\n<!-- speaker: Milo -->\nNEXT PAGE WORDS"
	var story := PlayedKind.of("board").page_story(script, 12, people)
	_check(String(story.get("before", "")).contains("Dell: The door creaks open.")
		and String(story["before"]).contains("Bea: I go in first."),
		"the painter hears what was said before the page, the game master by name: %s" % str(story))
	_check(String(story.get("over", "")).contains("Milo: Wait for me.")
		and String(story["over"]).contains("Dell: Inside, a vat steams."), "...and what is said over it")
	_check(String(story["over"]).begins_with("Bea: Bea: still here"),
		"...a line before any new cue said by whoever spoke last: %s" % String(story["over"]))
	_check(not String(story["over"]).contains("NEXT PAGE") and not String(story["over"]).contains("<!--"),
		"...up to the next page, and no marks")
	_check(PlayedKind.of("board").page_story(script, 99, people).is_empty()
		and PlayedKind.of("board").page_story(script, -1, people).is_empty(),
		"a page with no mark has no story (the control)")
	# what the painter is told: each attachment by what it is for, who in an earlier page is not in this one, and the story as
	# context
	Rules.clear()
	var attached := [{"file": "f.png", "figure": true, "page": false, "name": "Tanner", "looks": "a big man", "n": 1},
		{"file": "p.png", "figure": false, "page": true, "name": "The yard", "looks": "a yard", "shared": "the tannery",
			"others": "Mike", "has_shared": true, "has_others": true, "just_before": true, "n": 2}]
	var img := PaperEpisode.drawn_in({"palette": ["#112233"], "art": "ink"}, "image:page:1",
		{"page_beside": attached, "page_said": {"before": "Dell: BEFORE-WORDS", "over": "Bea: OVER-WORDS"}},
		{}, {"game": {"pages": [{"name": "The vat", "looks": "Tanner stirs a vat", "shows": ["Tanner", "the tannery"]}]}})
	_check(img.contains("Image 1 is the figure of Tanner") and img.contains("Image 2 is the page just before this one")
		and img.contains("which this page keeps exactly: the tannery."),
		"each attachment is told what it is for")
	_check(img.contains("NOT in this page, so left out of it: Mike."), "...and who in an earlier page is not in this one")
	_check(img.contains("BEFORE-WORDS") and img.contains("OVER-WORDS") and img.contains("context only"),
		"the painter is told the story, as context")
	_check(img.contains("ONLY WHAT IS DESCRIBED"), "...and to paint only what is described")
	_check(not img.contains("{{") and Rules.missing.is_empty(), "nothing is left unfilled (a page): %s" % str(Rules.missing))
	var bare := PaperEpisode.drawn_in({"palette": ["#112233"], "art": "ink"}, "image:page:1", {"page_said": {}}, {},
		{"game": {"pages": [{"name": "N", "looks": "L"}]}})
	_check(not bare.contains("ATTACHED") and not bare.contains("THE STORY ROUND"),
		"a page with nothing beside it and no story is told of neither (the control)")
	# A portrait show's pages (TikTok): painted tall and composed for a phone held upright; a landscape page
	# painted before goes stale in portrait, and Generate paints it again. The control: in landscape a page's key is the one it
	# always had.
	var tall := PaperEpisode.drawn_in({"palette": ["#112233"], "art": "ink"}, "image:page:1", {"page_said": {}}, {"tall": true},
		{"game": {"pages": [{"name": "N", "looks": "L"}]}})
	_check(tall.contains("FORMAT: PORTRAIT 2:3") and tall.contains("TALL page") and not tall.contains("LANDSCAPE"),
		"a portrait show's page is painted tall")
	_check(bare.contains("FORMAT: LANDSCAPE 3:2") and bare.contains("its bottom trimmed") and not bare.contains("PORTRAIT"),
		"...a landscape one's wide (the control)")
	_check(not tall.contains("{{") and Rules.missing.is_empty(), "nothing is left unfilled (a tall page): %s"
		% str(Rules.missing))
	var flat_key := ep.pipeline.key_of(ep, "image:page:2")
	_check(flat_key == JSON.stringify(pages[1], "", true).sha256_text().left(16),
		"a landscape page's key is the one it always had (the control)")
	ep.frame = "portrait"
	_check(ep.tall() and ep.pipeline.key_of(ep, "image:page:2") != flat_key,
		"in a portrait frame a page is painted tall, from another key: a landscape one goes stale")
	ep.frame = "standard"
	_check(not ep.tall() and ep.pipeline.key_of(ep, "image:page:2") == flat_key, "...a 4:3 frame shows a landscape page")
	ep.frame = "landscape"


## A game's length is its plan's, where the plan gives one: a short show's stretches are short. And its pictures change as often
## as it says.
func _budget() -> void:
	var long_intro := _words("intro", 3)
	_check(long_intro == Vector2i(350, 700), "a plan with no minutes keeps the old opening (the control): %s"
		% str(long_intro))
	var plan := {"minutes": [3, 5]}
	var intro := _words("intro", 1, plan)
	var one := _words("1", 1, plan)
	var close := _words("close", 1, plan)
	var said := float(intro.y + one.y + close.y) * Manuscript.SAID_WORD / 60.0
	_check(said <= 5.0 and said >= 3.0, "a three-to-five-minute night says about five minutes at most: %.1f min (%s %s %s)"
		% [said, str(intro), str(one), str(close)])
	_check(intro.x <= intro.y and one.x <= one.y and intro.x >= 40,
		"each stretch has a length, and the least")
	var two := _words("1", 2, plan)
	_check(two.y < one.y, "two stretches share what one had: %s against %s" % [str(two), str(one)])
	var huge := _words("intro", 3, {"minutes": [120, 240]})
	_check(huge.y <= 700, "never past what a plan with none is given: %s" % str(huge))
	_check(int(_stretch("1", 1)["every"]) == 100 and int(_stretch("1", 1, {"picture_seconds": "often"})["every"]) == 100,
		"a plan with no pace keeps the old one (the control)")
	_check(int(_stretch("1", 1, {"picture_seconds": 10})["every"]) == roundi(10.0 / Manuscript.SAID_WORD),
		"a page held ten seconds at most is a new one every %d words" % roundi(10.0 / Manuscript.SAID_WORD))
	var t := _tools("1", {}, {"picture_seconds": 10.0 * Manuscript.SAID_WORD})
	await _call(t, "say", {"lines": [{"who": "Dell", "says": "one two three four five six seven eight nine ten eleven twelve"}]})
	var r := await _call(t, "say", {"lines": [{"who": "Bea", "says": "Yes."}]})
	_check(String(r.get("text", "")).contains("call `picture` now"),
		"the game master is told to show something at the plan's pace: %s" % String(r.get("text", "")))
	var p := {"prompt": _master("intro", 1, {"picture_seconds": 8, "previously": "THE-RECAP"}, {})}
	_check(String(p["prompt"]).contains("THE-RECAP") and String(p["prompt"]).contains("TONIGHT'S PACE"),
		"the opening is told what came before, and the pace")
	var q := {"prompt": _master("intro", 1, {}, {})}
	_check(not String(q["prompt"]).contains("WHAT CAME BEFORE") and not String(q["prompt"]).contains("TONIGHT'S PACE"),
		"...and a plan with neither is told of neither (the control)")
	var tall := {"prompt": _master("intro", 1, {}, {}, "portrait")}
	_check(String(tall["prompt"]).contains("TONIGHT'S PICTURES ARE TALL")
		and not String(q["prompt"]).contains("PICTURES ARE TALL"),
		"a portrait show's game master keeps each picture to one or two, close; a landscape one is not told so (the control)")

extends "res://tests/check_case.gd"

## Test for the art director's look at a sticker book's laid pages (data/toolsets/pages.json), on a book of three pages made here:
## two sets, two characters and a thing, and a script with a roll between its pages. Headless: no still is drawn.
##
## - THE PAGES ARE SAID WITH THEIR WORDS: each page's set, angle, cast and close, and the lines said while it is up, a roll
##   between them said as the view going to the table; a stretch of them alone (CONTROL: a page's words are never said under the
##   next).
## - A PAGE IS RESTAGED ONLY FROM WHAT WAS DRAWN: a known set and cast restage it; a character, a thing or a set never drawn, a
##   crowd, the camera close on someone not in it and a restaging with no reason are each refused, and nothing changes (CONTROL:
##   the page is as it was). Restaged back to how it was played, it is no restaging; undone, it is as played.
## - WHAT IS RESTAGED IS LAID OVER THE BOOK ONLY WHERE THE PAGE IS STILL AS PLAYED: the restaged page stands in its place and an
##   angle no page asked for is listed after the others, the cast's order untouched (CONTROL: a page played differently since is
##   left as it is). A page restaged to an angle nobody painted says it is painted after the look.
## - WHAT IS HANDED IN BEGINS THE NEXT LOOK: the file it writes, given to a new look, carries its restagings; one whose page was
##   played differently since is dropped.
## - A LOOK NEEDS A RENDERER: headless, a look is refused, saying so; more than a look's most at once is refused first.
## - ITS WORDS ARE ITS RULES FILE'S: every tool has its blurb, the prompt names the cast with their heights and the vocabularies,
##   and nothing it read is missing.
## - THE STEP COMES LAST: a composed night has its look after every painting and check, and the Pipeline card has its row
##   (CONTROL: a night of no sets has none).
##
##     godot --headless --path . --script tests/world/page_look_check.gd

const ROOT := "user://_page_look_check"

const BOOK := {
	"events": [{"id": 1, "kind": "picture", "pic": 1}, {"id": 2, "kind": "roll"}, {"id": 3, "kind": "picture", "pic": 2},
		{"id": 4, "kind": "picture", "pic": 3}],
	"sets": [{"name": "The Yard", "looks": "a muddy yard"}, {"name": "The Hall", "looks": "a long hall"}],
	"angles": [{"set": "The Hall", "angle": "low"}],
	"cast": [{"name": "Ann", "looks": "a tall ranger", "height": 180.0},
		{"name": "Bo", "looks": "a small goblin", "height": 110.0}],
	"things": [{"name": "Lantern", "looks": "a tin lantern", "height": 30.0}],
	"pages": [
		{"name": "Arrival", "set": "The Yard", "cast": [{"who": "Ann", "pose": "stand"}], "fx": []},
		{"name": "Who goes there", "set": "The Hall", "angle": "low", "cast": [{"who": "Ann", "pose": "stand"},
			{"who": "Bo", "pose": "point", "facing": "left"}], "fx": []},
		{"name": "The lantern", "set": "The Hall", "cast": [{"thing": "Lantern"}], "close": "Lantern", "fx": []}]}

const SCRIPT := """<!-- table: picture 1 -->

<!-- speaker: Narrator -->
Ann walks into the yard.

<!-- table: roll 2 -->

<!-- speaker: Ann -->
I made it.

<!-- table: picture 3 -->

<!-- speaker: Bo -->
Who goes there?

<!-- table: picture 4 -->

<!-- speaker: Narrator -->
The lantern gutters."""


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Rules.missing.clear()
	var t := _look()
	await _said(t)
	await _restage(t)
	_laid()
	await _kept()
	await _no_renderer()
	_words(t)
	_step()
	Files.remove_tree(ROOT)
	print("page_look_check: ", "ALL OK" if _fails == 0 else "%d failed" % _fails)
	quit(1 if _fails > 0 else 0)


func _look(kept := {}) -> DraftTools:
	var played := BOOK.duplicate(true)
	return DraftTools.of("pages", ROOT.path_join("job"), {"stage": CutoutShow.stills_of(ROOT, false), "played": played,
		"heard": PlayedTold.heard_over("board", played, SCRIPT), "begun": CutoutStills.taken_up(played, kept)})


# The book as [param t] has it, and what it has restaged by page.
func _book(t: DraftTools) -> Dictionary:
	return CutoutStills.restaged(BOOK, t.draft())


func _restaged(t: DraftTools) -> Dictionary:
	return t.draft()["pages"]


func _call(t: DraftTools, name: String, args: Dictionary) -> Dictionary:
	var got: Variant = await t.run(name, args)
	return got if got is Dictionary else {}


# THE PAGES ARE SAID WITH THEIR WORDS
func _said(t: DraftTools) -> void:
	var all := String((await _call(t, "pages", {})).get("text", ""))
	_ok(all.contains("PAGE 1 - Arrival: The Yard") and all.contains("Narrator: Ann walks into the yard.")
		and all.contains("the view goes to the table") and all.contains("Ann: I made it.")
		and all.contains("Bo (") and all.contains("facing left") and all.contains("Close on Lantern"),
		"each page said with its staging and its words, the roll as the view going to the table:\n%s" % all)
	var second := String((await _call(t, "pages", {"from": 2, "to": 2})).get("text", ""))
	_ok(second.contains("PAGE 2") and second.contains("Bo: Who goes there?") and not second.contains("PAGE 3")
		and not second.contains("Ann: I made it.") and not second.contains("The lantern gutters."),
		"CONTROL: a stretch of one page says only its own words:\n%s" % second)


# A PAGE IS RESTAGED ONLY FROM WHAT WAS DRAWN
func _restage(t: DraftTools) -> void:
	var refused := {
		"a character never drawn": {"page": 2, "cast": [{"who": "Cy"}], "why": "x"},
		"a thing never drawn": {"page": 3, "cast": [{"thing": "Sword"}], "why": "x"},
		"a set never drawn": {"page": 1, "set": "The Moon", "why": "x"},
		"a crowd": {"page": 2, "cast": [{"who": "Ann"}, {"who": "Bo"}, {"thing": "Lantern"}, {"who": "Ann"}, {"who": "Bo"},
			{"who": "Ann"}], "why": "x"},
		"the camera close on someone not in it": {"page": 1, "close": "Bo", "why": "x"},
		"no reason": {"page": 1, "where": "left", "why": " "},
		"no such page": {"page": 9, "where": "left", "why": "x"}}
	for what: String in refused:
		var got := await _call(t, "restage", refused[what])
		_ok(got.has("error") and bool(got["error"]) and _restaged(t).is_empty(), "%s is refused, nothing changed: %s"
			% [what, got.get("text", "")])
	_ok(_book(t)["pages"] == BOOK["pages"], "CONTROL: the pages are as they were played")
	var turned := await _call(t, "restage", {"page": 2, "cast": [{"who": "Bo", "pose": "point", "facing": "right"},
		{"who": "Ann", "pose": "stand", "facing": "left"}], "why": "they talked to the frame's edge"})
	var p2: Dictionary = _book(t)["pages"][1]
	_ok(not turned.has("error") and String(p2["cast"][0]["who"]) == "Bo" and String(p2["cast"][1]["facing"]) == "left"
		and String(p2.get("angle", "")) == "low" and _restaged(t).has("2"),
		"a known cast restages the page, what was left out as it was: %s" % turned.get("text", ""))
	var moved := await _call(t, "restage", {"page": 1, "set": "the hall", "angle": "high", "why": "she is inside already"})
	_ok(String(_book(t)["pages"][0]["set"]) == "The Hall" and String(moved.get("text", "")).contains("painted after you hand in"),
		"a known set restages it by its own name, an angle nobody painted said to be painted after: %s" % moved.get("text", ""))
	await _call(t, "restage", {"page": 1, "set": "The Yard", "angle": "wide", "why": "back"})
	_ok(not _restaged(t).has("1"), "restaged back to how it was played, it is no restaging")
	await _call(t, "restage", {"page": 3, "cast": [{"who": "Ann"}], "why": "she holds it"})
	_ok(not (_book(t)["pages"][2] as Dictionary).has("close"), "a cast without who the camera was close on leaves it wide")
	await _call(t, "undo", {"page": 3})
	_ok(not _restaged(t).has("3") and _book(t)["pages"][2] == BOOK["pages"][2], "undone, a page is as it was played")


# WHAT IS RESTAGED IS LAID OVER THE BOOK ONLY WHERE THE PAGE IS STILL AS PLAYED
func _laid() -> void:
	var p := (BOOK["pages"][0] as Dictionary).duplicate(true)
	p["angle"] = "overhead"
	p["set"] = "The Hall"
	var staging := {"pages": {"1": {"was": BOOK["pages"][0], "page": p, "why": "x"}}}
	var laid := CutoutStills.restaged(BOOK, staging)
	_ok(laid["pages"][0] == p and laid["pages"][1] == BOOK["pages"][1] and laid["cast"] == BOOK["cast"]
		and (laid["angles"] as Array).size() == 2 and laid["angles"][1] == {"set": "The Hall", "angle": "overhead"},
		"the restaged page stands in its place, its new angle listed after the others, the cast's order untouched")
	var replayed := BOOK.duplicate(true)
	(replayed["pages"][0] as Dictionary)["name"] = "Another arrival"
	_ok(CutoutStills.restaged(replayed, staging)["pages"][0] == replayed["pages"][0],
		"CONTROL: a page played differently since is left as it is")


# WHAT IS HANDED IN BEGINS THE NEXT LOOK
func _kept() -> void:
	var t := _look()
	await _call(t, "restage", {"page": 2, "where": "right", "why": "the door is on the right"})
	var handed := await _call(t, "submit", {"notes": "one moved"})
	var file := ROOT.path_join("job").path_join(AgentToolset.SUBMISSION)
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	_ok(not handed.has("error") and got is Dictionary and (got["pages"] as Dictionary).has("2") and String(got["notes"])
		== "one moved",
		"handed in, each restaged page kept with the page as played: %s" % handed.get("text", ""))
	var again := _look(got)
	_ok(_restaged(again).has("2") and String(_book(again)["pages"][1]["where"]) == "right",
		"a new look begins from what was handed in")
	var stale := (got as Dictionary).duplicate(true)
	((stale["pages"]["2"] as Dictionary)["was"] as Dictionary)["name"] = "played differently"
	_ok(_restaged(_look(stale)).is_empty(), "CONTROL: a restaging whose page was played differently since is dropped")


# A LOOK NEEDS A RENDERER
func _no_renderer() -> void:
	var t := _look()
	var many := await _call(t, "look", {"pages": [1, 2, 3, 1, 2, 3, 1, 2]})
	_ok(many.has("error") and not String(many.get("text", "")).contains("Nothing can be drawn"),
		"a look of more pages than it may hold at once is refused: %s" % many.get("text", ""))
	var dup := await _call(t, "look", {"pages": [1, 1, 2]})
	var none := await _call(t, "look", {"pages": [4]})
	_ok(String(dup.get("text", "")).contains("Nothing can be drawn") and String(none.get("text", "")).contains("no page 4"),
		"headless, a look is refused saying nothing can be drawn; a page there is none of, saying the pages there are")


# ITS WORDS ARE ITS RULES FILE'S
func _words(t: DraftTools) -> void:
	var blurbs := PackedStringArray()
	for d: Variant in t.list_tools():
		if String((d as Dictionary).get("description", "")).is_empty():
			blurbs.append(String((d as Dictionary)["name"]))
	_ok(blurbs.is_empty() and t.list_tools().size() == (t.file["tools"] as Dictionary).size(),
		"every tool has its blurb (none: %s)" % blurbs)
	var ep := PaperEpisode.of("table", {}, {"title": "A Show", "tall": false})
	ep.known["gathered_now"] = BOOK
	var p := {"prompt": ep.asked("page_look")}
	var said := String(p.get("prompt", ""))
	_ok(said.contains("Ann, 180 cm tall: a tall ranger") and said.contains("Bo, 110 cm tall") and said.contains("Lantern")
		and said.contains("The Yard, The Hall") and said.contains("3 pages") and not said.contains("{{"),
		"the prompt names who is drawn with their heights, the things and the sets")
	_ok(Rules.missing.is_empty(), "nothing it read is missing: %s" % str(Rules.missing))


# THE STEP COMES LAST
func _step() -> void:
	Episode.root = ROOT
	var ep := Episode.open("page-look", 5)
	ep.write_json("plan", {"game": true, "staging": {"source": "none"}, "spread": {"positions": [{"name": "Part 1"}]},
		"look": {}})
	ep.write_json("game", BOOK)
	var steps := ep.steps()
	var needs := ep.needs("page_look")
	_ok(steps.has("page_look") and steps.find("page_look") > steps.find("check:thing:1") and needs.has("check:model:2")
		and needs.has("image:angle:1") and needs.has("check:set:2") and needs.has("poses:2") and needs.has("script"),
		"a composed night has its look after every painting and check: %s" % str(needs))
	_ok((((load("res://src/note/episode_rows.gd") as GDScript).new(Pipeline.of("table")) as Object).get("step_rows") as Dictionary).has("page_look"),
		"the Pipeline card has its row")
	var plain := Episode.open("page-look", 6)
	plain.write_json("plan", {"game": true, "staging": {"source": "none"}, "spread": {"positions": [{"name": "Part 1"}]},
		"look": {}})
	plain.write_json("game", {"pages": [{"name": "", "looks": "a page", "shows": []}]})
	_ok(not plain.steps().has("page_look"), "CONTROL: a night of no sets has no look")

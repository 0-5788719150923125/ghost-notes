extends "res://tests/unit_case.gd"

## played_out_unit - a session is written by playing it ([PlayedOut]): lines by who said them, acts as marks where they happened,
## and the script they make. Two are played. One is only talk, two people with no board, no sheet and no act; the other is a
## board's, where an act turned away leaves nothing behind, one that only goes first is not done without what it is for, and
## several end at the first that cannot be. Controls: someone who is not there, a direction in place of words, and a place the
## land has not got.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=played_out_unit`)

const TALK := {"kind": "board", "people": ["Ada", "Ben"], "marks": "show"}
const BOARD := {"kind": "board", "people": ["Dell", "Bea"], "marks": "table", "sheets": {"Bea": {"luck": 2}},
	"land": {"name": "The Ford", "places": [{"name": "The Mill", "at": [20, 20]}]}}

var fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	_talk()
	_board()
	print("played_out_unit: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)


func _talk() -> void:
	var got := PlayedTold.played_out_said({},
		[{"who": "Ada", "says": "Who taught you?"}, {"who": "ben", "says": "Nobody.", "over": true, "chapter": "The\nStart"},
		{"who": "Ben", "says": "My aunt. <!-- show: 3 -->", "over": 9}, {"who": "Ada", "says": "So somebody.", "together": true}],
			4, TALK)
	var draft: Dictionary = got.get("draft", {})
	_check(PlayedOut.composed(draft.get("items", []), TALK)
		== "\n\n".join(["<!-- speaker: %s -->\nWho taught you?" % Manuscript.NARRATOR, "<!-- chapter: The Start -->",
		"<!-- speaker: Ben -->\n<!-- over -->\nNobody.", "<!-- speaker: Ben -->\n<!-- over: 3.0 -->\nMy aunt.",
			"<!-- speaker: %s -->\n<!-- together -->\nSo somebody." % Manuscript.NARRATOR]),
		"talk is a script: %s" % PlayedOut.composed(draft.get("items", []), TALK))
	_check(PlayedTold.heard(draft, "Ada: Hello.", 100, TALK)
		== "Ada: Hello.\nAda: Who taught you?\nBen: Nobody.\nBen: My aunt.\nAda: So somebody.",
		"and what was heard is who said what")
	_check(PlayedTold.heard(draft, "", 2, TALK) == "... So somebody.", "the last of it, where it is long")
	var named := PlayedTold.played_out_script(draft, "Again", TALK)
	_check(String(named["text"]).begins_with("<!-- chapter: Again -->") and (named["items"] as Array).size() == 6,
		"a chapter named at its end opens it")
	for wrong: Array in [[[{"who": "Cy", "says": "Hi."}], "nobody"], [[{"who": "Ben", "says": "(sighs)"}], "wordless"],
		[["x"], "not_a_line"], [[], "no_lines"], ["x", "no_lines"]]:
		_check(PlayedTold.played_out_said(draft, wrong[0], 4, TALK).get("refused") == wrong[1], "control: %s" % wrong[1])
	_check(PlayedTold.played_out_said(draft, [{"who": "Ben", "says": "a"}, {"who": "Ben", "says": "b"}], 1, TALK).get("refused")
		== "too_many", "control: more than a call takes")


func _board() -> void:
	var down := PlayedOut.acted({}, BOARD,
		[{"do": "place", "with": ["Goat", "the mill", "a goat", "", 0], "spot": 1, "mark": "place"},
		{"do": "place", "with": ["Ewe", "the mill", "an ewe", "", "tall"], "spot": 1, "mark": "place"}])
	var draft: Dictionary = down["draft"]
	var at: Array = (draft["events"] as Array).map(func(e: Dictionary) -> Array: return e["at"])
	_check(at[0] == [20.0, 20.0] and at[1] != at[0] and Vector2(at[1][0], at[1][1]).distance_to(Vector2(20, 20)) < 6.0,
		"two at one place stand side by side: %s" % [at])
	_check((draft["items"] as Array).map(func(i: Dictionary) -> int: return i["id"]) == [1, 2], "each a mark in the script where it happened")
	var nowhere := PlayedOut.acted(draft, BOARD, [{"do": "move", "with": ["Goat", "the moon"], "spot": 1}])
	_check(nowhere.get("refused") == "no_place" and not nowhere.has("draft"), "control: a place the land has not got")
	var some := PlayedOut.acted(draft, BOARD,
		[{"do": "move", "with": ["Goat", [1, 1]], "spot": 1, "mark": "move", "watch": true},
		{"do": "move", "with": ["Wolf", [1, 1]], "spot": 1}])
	_check((some["draft"]["events"] as Array).size() == 3 and some["draft"]["events"][2]["watch"] == true
		and not String(some["wrong"]).is_empty(), "several end at the first that cannot be")
	var turn := {"do": "turn_to", "with": ["Bea"], "first": true, "mark": "turn"}
	_check(PlayedOut.acted(draft, BOARD, [turn, {"do": "change", "with": ["Bea", "", {}, ""]}]).keys() == ["error"],
		"a turn taken for nothing is not taken")
	var thrown := PlayedOut.acted(draft, BOARD, [turn, {"do": "change", "with": ["Bea", "luck", {"by": -1}, ""]}])
	_check((thrown["words"] as Array).size() == 1 and (thrown["draft"]["items"] as Array).back()["mark"] == "turn",
		"taken for something, it is marked and not said")
	_check(PlayedTold.played_out_sheet(thrown["draft"], BOARD, "Bea") == "luck: 1"
		and PlayedTold.played_out_sheet(draft, BOARD, "Bea") == "luck: 2",
		"what is so is what happened, and the one before it stands")
	var far := PlayedTold.tally([{"who": "Dell", "says": "one two"}, {"mark": "move", "id": 3}, {"mark": "roll", "id": 4},
		{"who": "Dell", "says": "three"}], ["move"])
	_check(far == {"words": 3, "marks": {"move": 1, "roll": 1}, "last": "", "bare": 1}, "how far it has come: %s" % far)

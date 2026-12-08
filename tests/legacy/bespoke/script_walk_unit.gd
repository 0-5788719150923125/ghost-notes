extends "res://tests/unit_case.gd"

## Is a script read on its definition's grammar ([ScriptWalk]; next/formats_as_data.md)? Each item names its control, which must
## fail the assertion.
##
## - The marks a script may use are its parts' `MARKS` ([method ScriptGrammar.verbs], [method ScriptGrammar.mark_pattern]): a verb
##   written with a space (`new tab`) is matched with any space there, a closing mark with a space after its slash, a verb's words
##   read after its colon (control: a verb no part answers is no mark).
## - A line a part reads is its own (`classify`), a fence its own (`FENCES`), and the words' own lines are the walk's ([method
##   ScriptGrammar.blocks]): a speaker cue, a picture on a screen, a page fence and a paragraph in order (control: the same page
##   fence on a grammar with no part reading pages is no page).
## - A grammar's options are the walk's, never a reader's ([method ScriptGrammar.grammar]): a named mark run over lines kept as
##   written and the paragraph straight after it `joined` (control: not raw, the lines are stripped); a part's lines that run (a
##   table, a quote), a line that opens a paragraph (a list's item) and a region a mark opens (a chat, to the next mark) (control:
##   with no region the chat is a mark); passages, every line kept between two cuts (control: read as paragraphs, the note is
##   dropped).
## - The read ([method ScriptWalk.read]) says what each part read and has its say: the phones the note names, a tablet left up
##   (control: put down, it is not said).
##
##   a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=script_walk_unit`)

var _fails := 0


func _init() -> void:
	_marks()
	_blocks()
	_options()
	_read()
	print("script_walk_unit: %s (%d failures)" % ["ALL OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _marks() -> void:
	var verbs := ScriptGrammar.verbs("dispatch")
	var rx := RegEx.create_from_string(ScriptGrammar.mark_pattern(verbs))
	var tab := rx.search("<!-- new   tab -->")
	var hung := rx.search("<!-- / call: AISLE -->")
	var pinged := rx.search("<!-- ping: the bridge | 110, 2.9 -->")
	_ok(verbs.has("call") and verbs.has("new tab") and tab != null and hung != null and pinged != null
		and pinged.get_string(2) == "the bridge | 110, 2.9",
		"a part's marks are the script's: spaced, closed and with their words (%s %s %s)" % [tab != null, hung != null,
			pinged != null])
	_ok(rx.search("<!-- juggle: three balls -->") == null, "control: a verb no part answers is no mark")


func _blocks() -> void:
	var body := "<!-- speaker: ROOM -->\n\n<!-- image (tv): a quiet street -->\n\n```page\nurl: example.org\n\nA page.\n```\n\nThe words said.\n"
	var g := ScriptGrammar.grammar("dispatch")
	var kinds := ScriptGrammar.blocks(body, g).map(func(b: Dictionary) -> String: return String(b["kind"]))
	_ok(kinds == ["speaker", "image", "page", "para"], "the parts' lines and fences and the walk's own, in order (%s)"
		% str(kinds))
	var bare := {"scripts": [], "fences": {}, "open": "", "mark": ScriptGrammar.mark_pattern(PackedStringArray(["call"]))}
	var plain := ScriptGrammar.blocks(body, bare).map(func(b: Dictionary) -> String: return String(b["kind"]))
	_ok(not plain.has("page"), "control: with no part reading pages, a page fence is no page (%s)" % str(plain))


func _options() -> void:
	var desk := ScriptGrammar.grammar("", DeskScript)
	var lesson := "<!-- draw #fig: <svg\n  a -->\nSaid.\n\nNot.\n"
	var got := ScriptGrammar.blocks(lesson, desk)
	_ok(got.size() == 3 and String(got[0]["name"]) == "fig" and String(got[0]["arg"]) == "<svg   a" and bool(got[1]["joined"])
		and not bool(got[2]["joined"]), "a named mark over lines, kept as written, and its dictation joined (%s)" % str(got))
	var stripped := desk.duplicate()
	stripped["run_raw"] = false
	_ok(String(ScriptGrammar.blocks(lesson, stripped)[0]["arg"]) != "<svg   a", "control: not raw, the lines are stripped")
	var tablet := ScriptGrammar.grammar("", WebScript)
	var page := "| a |\n| b |\n> q\n> r\n- one\ncontinued\n<!-- chat: 2 -->\n- hi\n<!-- url: x.test -->\n"
	var kinds := ScriptGrammar.blocks(page, tablet).map(func(b: Dictionary) -> String: return String(b["kind"]))
	var parts := ScriptGrammar.blocks(page, tablet)
	_ok(kinds == ["table", "quote", "item", "chat", "mark"] and (parts[0]["lines"] as Array).size() == 2
		and String(parts[2]["text"]) == "one continued", "runs, an opened paragraph and a region, in order (%s)" % str(kinds))
	var no_region := tablet.duplicate()
	no_region["regions"] = {}
	_ok(not ScriptGrammar.blocks(page, no_region).map(func(b: Dictionary) -> String: return String(b["kind"])).has("chat"),
		"control: with no region the chat is a mark")
	var reading := "a\n\n<!-- table: shuffle -->\nb\n<!-- note -->"
	var cut := ScriptGrammar.blocks(reading, ScriptGrammar.grammar("", CardReading), true)
	_ok(cut.size() == 3 and String(cut[0]["text"]) == "a\n" and String(cut[1]["verb"]) == "shuffle"
		and String(cut[2]["text"]) == "b\n<!-- note -->", "passages, every line kept between two cuts (%s)" % str(cut))
	var paras := ScriptGrammar.blocks(reading, ScriptGrammar.grammar("", LetterScript))
	_ok(not str(paras).contains("note"), "control: read as paragraphs, the note is dropped")


func _read() -> void:
	var body := "<!-- speaker: ROOM -->\n\n<!-- call: AISLE -->\n\n<!-- speaker: AISLE -->\n\nHello.\n\n<!-- speaker: ROOM -->\n\n<!-- tablet -->\n\nWords.\n\n<!-- /call -->\n"
	var got := ScriptWalk.read(body, {}, {}, "dispatch")
	var warned := (got["warnings"] as PackedStringArray).has("tablet: still up at the end (<!-- /tablet --> puts it down)")
	_ok((got["phones"] as PackedStringArray).has("AISLE") and warned and got.has("terminal") and got.has("rings"),
		"the read says what each part read and has its say (%s, warned %s)" % [str(got["phones"]), warned])
	var down := ScriptWalk.read(body.replace("Words.\n", "Words.\n\n<!-- /tablet -->\n"), {}, {}, "dispatch")
	_ok(not (down["warnings"] as PackedStringArray).has("tablet: still up at the end (<!-- /tablet --> puts it down)"),
		"control: the tablet put down is not said to be up")

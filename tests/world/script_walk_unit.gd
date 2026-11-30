extends "res://tests/unit_case.gd"

## Is a script read on its definition's grammar ([ScriptWalk]; next/formats_as_data.md)? Each item names its control, which must
## fail the assertion.
##
## - The marks a script may use are its parts' `MARKS` ([method ScriptWalk.verbs], [method ScriptWalk.mark_pattern]): a verb
##   written with a space (`new tab`) is matched with any space there, a closing mark with a space after its slash, a verb's words
##   read after its colon (control: a verb no part answers is no mark).
## - A line a part reads is its own (`classify`), a fence its own (`FENCES`), and the words' own lines are the walk's
##   ([method ScriptWalk.blocks]): a speaker cue, a picture on a screen, a page fence and a paragraph in order (control: the same
##   page fence on a grammar with no part reading pages is no page).
## - The read ([method ScriptWalk.read]) says what each part read and has its say: the phones the note names, a tablet left up
##   (control: put down, it is not said).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=script_walk_unit`)

var _fails := 0


func _init() -> void:
	_marks()
	_blocks()
	_read()
	print("script_walk_unit: %s (%d failures)" % ["ALL OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _marks() -> void:
	var verbs := ScriptWalk.verbs("dispatch")
	var rx := RegEx.create_from_string(ScriptWalk.mark_pattern(verbs))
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
	var g := ScriptWalk.grammar("dispatch")
	var kinds := ScriptWalk.blocks(body, g).map(func(b: Dictionary) -> String: return String(b["kind"]))
	_ok(kinds == ["speaker", "image", "page", "para"], "the parts' lines and fences and the walk's own, in order (%s)"
		% str(kinds))
	var bare := {"scripts": [], "fences": {}, "open": "", "mark": ScriptWalk.mark_pattern(PackedStringArray(["call"]))}
	var plain := ScriptWalk.blocks(body, bare).map(func(b: Dictionary) -> String: return String(b["kind"]))
	_ok(not plain.has("page"), "control: with no part reading pages, a page fence is no page (%s)" % str(plain))


func _read() -> void:
	var body := "<!-- speaker: ROOM -->\n\n<!-- call: AISLE -->\n\n<!-- speaker: AISLE -->\n\nHello.\n\n<!-- speaker: ROOM -->\n\n<!-- tablet -->\n\nWords.\n\n<!-- /call -->\n"
	var got := ScriptWalk.read(body, {}, {}, "dispatch")
	var warned := (got["warnings"] as PackedStringArray).has("tablet: still up at the end (<!-- /tablet --> puts it down)")
	_ok((got["phones"] as PackedStringArray).has("AISLE") and warned and got.has("terminal") and got.has("rings"),
		"the read says what each part read and has its say (%s, warned %s)" % [str(got["phones"]), warned])
	var down := ScriptWalk.read(body.replace("Words.\n", "Words.\n\n<!-- /tablet -->\n"), {}, {}, "dispatch")
	_ok(not (down["warnings"] as PackedStringArray).has("tablet: still up at the end (<!-- /tablet --> puts it down)"),
		"control: the tablet put down is not said to be up")

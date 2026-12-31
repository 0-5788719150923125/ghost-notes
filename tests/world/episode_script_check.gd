extends SceneTree

## episode_script_check - a game's script read and edited ([MadeText], [method ScriptEdit.read_as], [method
## ScriptEdit.taken_back]), on an episode of the test's own (no agent, no renderer). It holds:
##
## - read, every table mark says what it is: a picture its name and what it shows, a throw what came of it;
## - a picture's words changed are the session's (every stretch's events, and the picture list) and stale that page alone; the
##   control, a page whose picture is the same, stays fresh;
## - words changed go back to their passage, taken as they stand and never locked, and nothing made from them goes stale (the
##   stretch after it, the figures made from the script): only a page whose picture changed does;
## - a picture added ("picture new") is the session's last, so no page painted already changes its number;
## - every other mark stands: a throw's mark taken out is refused (the control), and its words after the bar are only read;
## - the window has the Brief's Insert list ([MarkPalette]): every table mark, and a cue for each speaker the script names (the
##   control: a palette over no text cues none);
## - the window saves itself ([QuietSave]): a change waits ("pending") and its write is in; leaving writes what waits at once; a
##   write refused is said (on the mark, "failed", and above the text) and nothing is written, and Done again leaves without it
##   (the control: the passage as it was);
## - a version stepped back to ([TextVersions]) is the script once the window is left, its words back in their passages; one whose
##   marks are not the show's now is refused, said, and the script stands (the control).
##
##   godot --headless --path . --script tests/world/episode_script_check.gd

const ROOT := "user://episode_script_check"
var _fails := 0
var _checks := 0


func _init() -> void:
	var was := Episode.root
	Episode.root = ROOT
	Files.remove_tree(ROOT)
	var ep := Episode.open("script-check", 5)
	ep.write_json("plan",
		{"game": true, "episode_title": "The Mill", "staging": {"source": "none"}, "spread": {"positions": [{"name": "Part 1"}]},
		"look": {}})
	ep.write_text("say:intro", "<!-- speaker: Narrator -->\nYou come to the mill.\n\n<!-- table: picture 1 -->\n\nIt is very quiet.\n\n<!-- table: roll 2 -->\n\n<!-- speaker: Bea -->\nSeven.")
	ep.write_text("say:1",
		"<!-- speaker: Narrator -->\nThe wheel turns.\n\n<!-- table: picture 3 -->\n\nSomething moves in the race.")
	ep.write_text("say:close", "<!-- speaker: Bea -->\nMistakes were made.")
	var e1: Array = [{"id": 1, "kind": "picture", "name": "The mill", "looks": "a mill by a river at dusk", "shows": []},
		{"id": 2, "kind": "roll", "who": "Bea", "notation": "1d20", "why": "listening", "words": "7", "total": 7, "thrown": []}]
	_events(ep, "say:intro", e1)
	_events(ep, "say:1", e1
		+ [{"id": 3, "kind": "picture", "name": "The wheel", "looks": "the wheel turning, dark water", "shows": []}])
	for st: Variant in ["plan", "say:intro", "say:1", "say:close"]:
		ep.note_made(st, "gate")
	var mf := FileAccess.open(ep.file_of("minis"), FileAccess.WRITE)
	mf.store_string("{}")
	mf.close()
	var p := ShowProducer.new(ep, {"voices": ["Dell", "Bea"], "writer": "claude", "brief": "a game"})
	_ok(_joined(p) and ep.has("script") and ((ep.fact("played") as Dictionary).get("pages", []) as Array).size() == 2,
		"the script and its two pictures are put together")
	ep.note_made("script", "gate")
	ep.note_made("minis", "gate")
	for k: Variant in [1, 2]:
		var f := FileAccess.open(ep.file_of("image:page:%d" % k), FileAccess.WRITE)
		f.store_string("page %d" % k)
		f.close()
		ep.note_made("image:page:%d" % k, "painter")
	var read := String(p.edited("script", "reads_as"))
	_ok(read.contains("<!-- table: picture 1 | The mill: a mill by a river at dusk -->"),
		"a picture's mark says its name and what it shows")
	_ok(read.contains("<!-- table: roll 2 | Bea throws 1d20 for listening: 7 -->"), "a throw's says what came of it")
	# ...a picture's words, and a passage's
	var edited := read.replace("a mill by a river at dusk",
		"a mill in the rain, one lamp lit").replace("Something moves in the race.", "Something swims in the race.")
	edited = edited.replace("roll 2 | Bea throws 1d20 for listening: 7", "roll 2 | a natural twenty")
	_ok(p.take_back("script", edited).is_empty(), "the script written back")
	_ok(String(((ep.fact("played") as Dictionary)["pages"] as Array)[0]["looks"]) == "a mill in the rain, one lamp lit",
		"a picture's new words are the session's")
	var both := true
	for st: Variant in ["say:intro", "say:1"]:
		for e: Variant in JSON.parse_string(FileAccess.get_file_as_string(ep.dir.path_join(Episode.events_file(st)))):
			if int(e["id"]) == 1 and String(e["looks"]) != "a mill in the rain, one lamp lit":
				both = false
	_ok(both, "...in every stretch's events")
	_ok(ep.stale("image:page:1") and not ep.stale("image:page:2"),
		"that page alone is stale; the control, a page whose picture is the same, is not")
	_ok(ep.read_text("say:1").contains("Something swims") and not ep.kept("say:1"),
		"words changed go back to their passage, taken as they stand and never locked")
	_ok(not ep.stale("say:close") and not ep.stale("minis") and not ep.stale("script"),
		"an edit is no step's making: the stretch after a passage changed, and what is made from the script, stay fresh")
	var roll_said := false
	for e: Variant in JSON.parse_string(FileAccess.get_file_as_string(ep.dir.path_join(Episode.events_file("say:1")))):
		if int(e["id"]) == 2:
			roll_said = String(e["words"]) == "7"
	_ok(roll_said, "a throw's words after the bar are only read: what was thrown stands")
	# ...a picture added
	var added := String(p.edited("script", "reads_as")).replace("Something swims in the race.",
		"Something swims in the race.\n\n<!-- table: picture new | The eel: an eel in the mill race -->")
	_ok(p.take_back("script", added).is_empty(), "a picture added is written back")
	var pages: Array = (ep.fact("played") as Dictionary).get("pages", [])
	_ok(pages.size() == 3 and String(pages[2]["name"]) == "The eel" and String(pages[0]["name"]) == "The mill"
		and String(pages[1]["name"]) == "The wheel",
		"it is the session's last picture: no page painted already changes its number")
	_ok(ep.read_text("say:1").contains("<!-- table: picture 4 -->"), "its mark takes its number in its passage")
	# ...leaving the window keeps what changed
	var w := MadeText.new("script", Format.parts_of("table"))
	w.episode = ep
	w.producer = p
	w._text.text = String(p.edited("script", "reads_as"))
	w._quiet.took(w._text.text)
	# ...beside the Insert list: every mark a script of this format may have, none of a brief's alone, and a cue for each speaker
	# the script names
	var marks: Array = []
	var cues: Array = []
	for b: Node in w._palette.find_children("*", "Button", true, false):
		marks.append((b as Button).text)
	var named := MarkPalette.made(TextEdit.new(), "script")
	var bare := named._speakers.get_child_count()
	w._palette.take_text(w._text.text)
	for b: Node in w._palette._speakers.get_children():
		cues.append((b as Button).text)
	var want: Array = Array(ScriptMarks.for_mode("script", Format.parts_of("table"))).map(func(k: Variant) -> String:
		return String((ScriptMarks.REGISTRY[k] as Dictionary)["label"]))
	_ok(not want.is_empty() and want.all(func(l: String) -> bool: return marks.has(l)) and cues.has("Bea") and bare == 0
		and marks.has("Quiet") and not marks.has("The deck") and not marks.has("What the hands do"),
		"the script's window offers every mark its format reads and none it does not, and cues its speakers (the control: a text naming none, none)")
	named.free()
	w._text.text = w._text.text.replace("Something swims in the race.", "Something sings in the race.")
	_ok(w._quiet.save_state() == "pending", "a change waits to be written")
	_ok(w._quiet.flush() and w._quiet.save_state() == "saved" and ep.read_text("say:1").contains("Something sings"),
		"...and its write is in")
	w._text.text = w._text.text.replace("Something sings", "Something rings")
	w._leave()
	_ok(ep.read_text("say:1").contains("Something rings"), "leaving writes what waits at once")
	var thrown := RegEx.create_from_string("<!-- table: roll 2[^>]*-->")
	w._text.text = thrown.sub(w._text.text, "").replace("Something sings", "Something hums")
	w._leave()
	_ok(w._quiet.save_state() == "failed" and w._said.visible and not w._refused.is_empty()
		and ep.read_text("say:1").contains("Something rings"), "a write refused is said and nothing is written: %s"
			% w._said.text)
	w._leave()
	_ok(not w.visible and not ep.read_text("say:1").contains("Something hums"),
		"control: Done again leaves without it, the passage as it was")
	_ok(w.is_ancestor_of(w._versions) and w._versions.get_parent() == w._text.get_parent().get_parent(),
		"the versions are stepped through under the words")
	w._refused = ""
	w._said.visible = false
	w._text.text = String(p.edited("script", "reads_as"))
	w._quiet.took(w._text.text)
	w._base = w._text.text
	var v := w._versions
	v._listed = true
	v._list = [{"text": w._text.text.replace("Something rings", "Something drums"), "at": 1.0, "by": "hand"},
		{"text": thrown.sub(w._text.text, ""), "at": 0.5, "by": "hand"}]
	v._base = w._text.text
	v._at = 1
	w._leave()
	_ok(ep.read_text("say:1").contains("Something drums"), "the version stopped on is the script, its words in their passage")
	v._listed = true
	v._list = [{"text": thrown.sub(w._text.text, ""), "at": 0.5, "by": "hand"}]
	v._held = 0
	v._base = w._text.text
	v._at = 1
	w._leave()
	_ok(w._said.visible and w._said.text.begins_with("That version is not taken")
		and ep.read_text("say:1").contains("Something drums")
		and w._text.text == String(p.edited("script", "reads_as")),
			"control: one whose marks are not the show's is refused and said (%s)"
			% w._said.text)
	w.free()
	# ...the control: what happened stands
	var cut := String(p.edited("script", "reads_as"))
	var rx := RegEx.create_from_string("<!-- table: roll 2[^>]*-->")
	_ok(not p.take_back("script", rx.sub(cut, "")).is_empty(), "control: a throw's mark taken out is refused")
	Episode.root = was
	Files.remove_tree(ROOT)
	print("episode_script_check: %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


func _events(ep: Episode, step: String, list: Array) -> void:
	var f := FileAccess.open(ep.dir.path_join(Episode.events_file(step)), FileAccess.WRITE)
	f.store_string(JSON.stringify(list))
	f.close()


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


# The script of [param p]'s episode put together from its passages: whether it was.
static func _joined(p: ShowProducer) -> bool:
	p._make_step("script")
	return p.error_of("script").is_empty()

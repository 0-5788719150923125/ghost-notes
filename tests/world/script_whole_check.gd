extends "res://tests/check_case.gd"

## script_whole_check - the script is one text ([method MarkedScript.split],
## [method ShowProducer.take_back]).
##
##   godot --headless --path . --script res://tests/world/script_whole_check.gd
##
## On a cardless episode of its own (never the author's):
##   - what compose joined, split gives back: the marks and each passage's words;
##   - one passage's words edited inside the whole script are written to that passage alone, what stood a version back, and the
##     script put together again is the text as edited;
##   - AN EDIT LOCKS NOTHING: the passage is taken as it stands (no 🔒, not changed by hand) and the passage made from it stays
##     fresh (the control: the same words written straight to the file read as changed by hand);
##   - a passage the same as in the text the window read is left as the episode has it: one made again under the window is never
##     written back (the control: with nothing read, it is);
##   - a mark among the words that nothing plays is refused (the control: a voice's mark is taken);
##   - the controls: a script with a mark taken out, and one with words before its first mark, are refused, and no passage
##     is written.

const ROOT := "user://script_whole_check"


func _initialize() -> void:
	AgentJobs.allow_for_tool(false)        # read-only: nothing here may start an agent
	Episode.root = ROOT
	Files.remove_tree(ROOT)
	var ep := Episode.open("whole-show", 5)
	ep.write_json("plan", {"episode_title": "Whole", "spread": {"name": "", "positions": [{"name": "One"}, {"name": "Two"}]},
		"staging": {"source": "none"}, "look": PrintedFace.look_safe({})})
	ep.write_text("say:intro", "Hello there.")
	ep.write_text("say:1", "The first beat's words.")
	ep.write_text("say:2", "The second beat's words.")
	ep.write_text("say:close", "Goodbye.")
	for st: Variant in ["say:intro", "say:1", "say:2", "say:close"]:
		ep.note_made(String(st), "reader")
	var prod := ShowProducer.new(ep, {})
	_ok(_joined(prod) and ep.has("script"), "the script is put together")
	ep.note_made("script", "code")
	var script := ep.read_text("script")
	var parts := MarkedScript.of("table").split(script)
	_ok(MarkedScript.of("table").compose(parts.slice(1)) == script and String((parts[0] as Dictionary)["text"]).is_empty(),
		"what compose joined, split gives back (%d marks)" % (parts.size() - 1))
	var edited := script.replace("The first beat's words.", "The first beat, said again by hand.")
	var before := ep.versions("say:1").size()
	_ok(prod.take_back("script", edited).is_empty(), "the script edited whole is taken")
	_ok(ep.read_text("say:1") == "The first beat, said again by hand." and ep.versions("say:1").size() == before + 1,
		"one passage's words are written to it alone, what stood a version back: %s" % ep.read_text("say:1"))
	_ok(not ep.kept("say:1") and not ep.changed_by_hand("say:1") and not ep.stale("say:2") and not ep.kept("script"),
		"an edit locks nothing: the passage taken as it stands, the one made from it still fresh, the script as made")
	_ok(ep.read_text("say:2") == "The second beat's words." and not ep.kept("say:2"),
		"the passages not edited are left as they were")
	_ok(ep.read_text("script") == edited, "the script put together again is the text as edited")
	# ...a passage made again while the window stood open on the text before it
	ep.write_text("say:close", "Goodbye, made again.")
	ep.note_made("say:close", "reader")
	var again := edited.replace("said again by hand.", "said a third time.")
	_ok(prod.take_back("script", again, edited).is_empty() and ep.read_text("say:close") == "Goodbye, made again."
		and ep.read_text("say:1") == "The first beat, said a third time.",
		"a passage not changed in the window stands as the episode made it: %s" % ep.read_text("say:close"))
	_ok(prod.take_back("script", again).is_empty() and ep.read_text("say:close") == "Goodbye.",
		"CONTROL: with nothing read to tell it apart, the window's words go back over it")
	# ...a mark nothing plays
	var odd := prod.take_back("script",
		edited.replace("The first beat, said again by hand.", "<!-- click: blocks --> The first beat."))
	_ok(not odd.is_empty() and ep.read_text("say:1") == "The first beat, said a third time.",
		"a mark nothing plays is refused, and nothing is written: %s" % odd)
	_ok(prod.take_back("script", edited.replace("The first beat, said again by hand.", "<!-- delivery: soft --> The first beat."))
		.is_empty() and ep.read_text("say:1").begins_with("<!-- delivery: soft -->"), "CONTROL: a voice's mark is taken")
	edited = ep.read_text("script")
	# ...and the control for the lock: the same words written straight to the file are a change by hand
	ep.write_text("say:1", ep.read_text("say:1") + " Again.")
	_ok(ep.changed_by_hand("say:1") and not ep.kept("say:1"),
		"CONTROL: words written straight to the file read as changed by hand - never a lock, the author's alone")
	ep.write_text("say:1", ep.read_text("say:1").trim_suffix(" Again."))
	# The controls
	var marks := RegEx.create_from_string("(?m)^<!-- table: work 2 -->\\n")
	var cut := marks.sub(edited, "")
	_ok(cut != edited and not prod.take_back("script", cut).is_empty() and ep.read_text("say:2") == "The second beat's words.",
		"the control: a script with a mark taken out is refused, and nothing is written")
	_ok(not prod.take_back("script", "Words first.\n\n" + edited).is_empty(),
		"the control: words before the first mark are refused")
	# Asked again with a note: the author's note goes on that step's prompt alone
	prod.asked = {"say:1": "Say it in half the words."}
	var p1 := AskedSteps.of(prod)._with_asked("say:1", "THE PROMPT")
	_ok(p1.begins_with("THE PROMPT") and p1.contains("Say it in half the words.") and p1.contains("ASKS FOR IT AGAIN"),
		"a step asked again with a note carries it on its own prompt")
	_ok(AskedSteps.of(prod)._with_asked("say:2", "THE PROMPT") == "THE PROMPT", "the control: another step's prompt is as it was")
	# The way back, where keep a copy was (the Body card's Restore): a passage changed is listed among the episode's step
	# versions, and put back is the words as they were, kept, what changed since a version back - the control: a version not there
	# is refused
	ep.write_text("say:2", "Changed after the first words.")
	var listed := ep.step_versions().filter(func(v: Dictionary) -> bool: return String((v["key"] as Array)[0]) == "say:2")
	var back := ep.versions("say:2").size()
	_ok(not listed.is_empty() and float(listed[0]["at"]) > 0.0,
		"a passage changed is listed among the episode's step versions (%d)" % listed.size())
	_ok(not listed.is_empty() and ep.restore("say:2", int((listed[0]["key"] as Array)[1])).is_empty()
		and ep.read_text("say:2") == "The second beat's words." and ep.kept("say:2") and ep.versions("say:2").size() == back + 1,
		"put back: the words as they were, kept, what changed since a version back")
	_ok(not ep.restore("say:2", 99).is_empty(), "the control: a version that is not there is not put back")
	# The host's maps one back ([method Episode.swap_folder]): the new put in place, the old kept, the one before that gone
	for pass_n: Variant in [1, 2, 3]:
		var fresh := ep.dir.path_join("paint_next")
		DirAccess.make_dir_recursive_absolute(fresh)
		var m := FileAccess.open(fresh.path_join("elements.json"), FileAccess.WRITE)
		m.store_string("{\"pass\": %d}" % pass_n)
		m.close()
		_ok(ep.swap_folder("paint", fresh).is_empty(), "the host's maps put in place (pass %d)" % pass_n)
	var prev := ep.dir.path_join("versions/_paint_prev/elements.json")
	_ok(FileAccess.get_file_as_string(ep.dir.path_join("paint/elements.json")).contains("3")
		and FileAccess.get_file_as_string(prev).contains("2")
		and not DirAccess.dir_exists_absolute(ep.dir.path_join("paint_next")),
			"the new maps stand, the last kept one back, the one before that gone")
	# One layer laid again ([method ShowProducer.begin], its part): the control a start without one lays the whole
	# (the agents' queue read-only here, as a test's must be: the start lands nothing and starts no agent - bedrock_unit's seam)
	AgentJobs.allow_for_tool(false)
	prod._part = 3
	prod.begin(["say:1"], true)
	prod.stop()
	AgentJobs.allow_for_tool(false)
	_ok(prod._part == 0, "the control: any other start lays the whole painting, never a layer left over")
	# ...and the design after it (Skins.merged_layer): the other layers as they stood, a hand's edits kept, this one's
	# anew
	var stood := {"designs": [{"elements": [{"id": "a", "stage": "base"}, {"id": "b2", "stage": "rust", "plan": {"seconds": 3.0}},
		{"id": "c", "stage": "lines"}]}]}
	var fresh := [{"id": "a", "stage": "base"}, {"id": "n1", "stage": "rust"}, {"id": "n2", "stage": "rust"},
		{"id": "c", "stage": "lines"},
		{"id": "x", "stage": "lines"}]
	var merged := Skins.merged_layer(stood, fresh, [{"name": "base"}, {"name": "rust"}, {"name": "lines"}], 1)
	_ok(merged.map(func(e: Dictionary) -> String: return String(e["id"])) == ["a", "n1", "n2", "c"],
		"the other layers as they stood (a hand's edits kept), this one's new elements in its place: %s" % str(merged.map(func(e: Dictionary) -> String: return String(e["id"]))))
	Files.remove_tree(ROOT)
	Episode.root = Episode.ROOT
	if _fails == 0:
		print("script_whole_check: ALL OK")
		quit(0)
		return
	print("script_whole_check: %d FAILED" % _fails)
	quit(1)


# The script of [param p]'s episode put together from its passages: whether it was.
static func _joined(p: ShowProducer) -> bool:
	p._make_step("script")
	return p.error_of("script").is_empty()

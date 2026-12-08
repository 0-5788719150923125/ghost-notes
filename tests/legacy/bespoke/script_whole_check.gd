extends "res://tests/check_case.gd"

## script_whole_check - the script is one text ([method CardReading.split],
## [method TableProducer.write_script]).
##
##   godot --headless --path . --script res://tests/legacy/bespoke/script_whole_check.gd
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
	TableEpisode.root = ROOT
	# (its whole folder cleared first: a run that died left an episode begun by hand, and the next run's begin was refused)
	Files.remove_tree(ROOT)
	var ep := TableEpisode.open("whole-show", 5)
	ep.write_json("plan", {"episode_title": "Whole", "spread": {"name": "", "positions": [{"name": "One"}, {"name": "Two"}]},
		"staging": {"source": "none"}, "look": TableLook.sanitize_look({})})
	ep.write_text("say:intro", "Hello there.")
	ep.write_text("say:1", "The first beat's words.")
	ep.write_text("say:2", "The second beat's words.")
	ep.write_text("say:close", "Goodbye.")
	for st: Variant in ["say:intro", "say:1", "say:2", "say:close"]:
		ep.note_made(String(st), "reader")
	var prod := TableProducer.new(ep, {})
	_ok(prod._make_script().is_empty() and ep.has("script"), "the script is put together")
	ep.note_made("script", "code")
	var script := ep.read_text("script")
	var parts := CardReading.split(script)
	_ok(CardReading.compose(parts.slice(1)) == script and String((parts[0] as Dictionary)["text"]).is_empty(),
		"what compose joined, split gives back (%d marks)" % (parts.size() - 1))
	var edited := script.replace("The first beat's words.", "The first beat, said again by hand.")
	var before := ep.versions("say:1").size()
	_ok(prod.write_script(edited).is_empty(), "the script edited whole is taken")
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
	_ok(prod.write_script(again, edited).is_empty() and ep.read_text("say:close") == "Goodbye, made again."
		and ep.read_text("say:1") == "The first beat, said a third time.",
		"a passage not changed in the window stands as the episode made it: %s" % ep.read_text("say:close"))
	_ok(prod.write_script(again).is_empty() and ep.read_text("say:close") == "Goodbye.",
		"CONTROL: with nothing read to tell it apart, the window's words go back over it")
	# ...a mark nothing plays
	var odd := prod.write_script(edited.replace("The first beat, said again by hand.", "<!-- click: blocks --> The first beat."))
	_ok(not odd.is_empty() and ep.read_text("say:1") == "The first beat, said a third time.",
		"a mark nothing plays is refused, and nothing is written: %s" % odd)
	_ok(prod.write_script(edited.replace("The first beat, said again by hand.", "<!-- delivery: soft --> The first beat."))
		.is_empty() and ep.read_text("say:1").begins_with("<!-- delivery: soft -->"), "CONTROL: a voice's mark is taken")
	edited = ep.read_text("script")
	# ...and the control for the lock: the same words written straight to the file are a change by hand
	ep.write_text("say:1", ep.read_text("say:1") + " Again.")
	_ok(ep.changed_by_hand("say:1") and ep.kept("say:1"), "CONTROL: words written straight to the file read as changed by hand")
	ep.write_text("say:1", ep.read_text("say:1").trim_suffix(" Again."))
	# The controls
	var marks := RegEx.create_from_string("(?m)^<!-- table: work 2 -->\\n")
	var cut := marks.sub(edited, "")
	_ok(cut != edited and not prod.write_script(cut).is_empty() and ep.read_text("say:2") == "The second beat's words.",
		"the control: a script with a mark taken out is refused, and nothing is written")
	_ok(not prod.write_script("Words first.\n\n" + edited).is_empty(), "the control: words before the first mark are refused")
	# Asked again with a note: the author's note goes on that step's prompt alone
	prod.asked = {"say:1": "Say it in half the words."}
	var p1 := prod._with_asked("say:1", "THE PROMPT")
	_ok(p1.begins_with("THE PROMPT") and p1.contains("Say it in half the words.") and p1.contains("ASKS FOR IT AGAIN"),
		"a step asked again with a note carries it on its own prompt")
	_ok(prod._with_asked("say:2", "THE PROMPT") == "THE PROMPT", "the control: another step's prompt is as it was")
	# Begun by hand: every part made by a hand and kept, the pictures it has not got waiting for one -
	# Generate passes them by; the control a ⟳ asking for one, which it does not
	var hand := TableEpisode.open("whole-show", 6)
	var fixed := {"things": [{"name": "the mask", "shapes": []}]}
	_ok(hand.begin_by_hand(2, fixed).is_empty() and hand.has("plan") and hand.has("say:2") and hand.has("script")
		and hand.cardless(),
		"an episode begun by hand: a plan of two beats drawing no cards, its passages and its script")
	_ok(((hand.read_json("table") as Dictionary)["things"] as Array).size() == 1, "its table stands the brief's fixed things")
	_ok(hand.by_hand("say:1") and hand.kept("say:1") and String(hand.record("say:1")["by"]) == "hand"
		and not hand.by_hand("script"),
		"each part made by a hand, kept; the script put together, not a hand's")
	var hp := TableProducer.new(hand, {})
	_ok(not hand.has("image:surface") and hand.by_hand("image:surface") and hp.passes_by("image:surface"),
		"a picture it has not got waits for a hand: Generate passes it by")
	hp.again = ["image:surface"]
	_ok(not hp.passes_by("image:surface"), "the control: a ⟳ asking for it is not passed by")
	_ok(not hand.begin_by_hand().is_empty(), "an episode begun is not begun again")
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
	# The host's maps one back (TableProducer.swap_paint): the new put in place, the old kept, the one before that gone
	for pass_n: Variant in [1, 2, 3]:
		var fresh := ep.dir.path_join(TableProducer.PAINT_NEXT)
		DirAccess.make_dir_recursive_absolute(fresh)
		var m := FileAccess.open(fresh.path_join("elements.json"), FileAccess.WRITE)
		m.store_string("{\"pass\": %d}" % pass_n)
		m.close()
		_ok(prod.swap_paint(fresh).is_empty(), "the host's maps put in place (pass %d)" % pass_n)
	var prev := ep.dir.path_join("versions/_paint_prev/elements.json")
	_ok(FileAccess.get_file_as_string(ep.dir.path_join("paint/elements.json")).contains("3")
		and FileAccess.get_file_as_string(prev).contains("2")
		and not DirAccess.dir_exists_absolute(ep.dir.path_join(TableProducer.PAINT_NEXT)),
			"the new maps stand, the last kept one back, the one before that gone")
	# One layer laid again (TableProducer.lay_layer): refused where there is no such layer; the control a start without one lays
	# the whole
	_ok(not prod.lay_layer(1).is_empty() and prod.skin_layer == -1, "a layer the episode has not got is not laid again")
	# (the agents' queue read-only here, as a test's must be: the start lands nothing and starts no agent - bedrock_unit's seam)
	AgentJobs.allow_for_tool(false)
	prod.skin_layer = 3
	prod.start(["say:1"], true)
	prod.stop()
	AgentJobs.allow_for_tool(false)
	_ok(prod.skin_layer == -1, "the control: any other start lays the whole painting, never a layer left over")
	# ...and the design after it (TableProducer.merged_layer): the other layers as they stood, a hand's edits kept, this one's
	# anew
	var stood := {"designs": [{"elements": [{"id": "a", "stage": "base"}, {"id": "b2", "stage": "rust", "plan": {"seconds": 3.0}},
		{"id": "c", "stage": "lines"}]}]}
	var fresh := [{"id": "a", "stage": "base"}, {"id": "n1", "stage": "rust"}, {"id": "n2", "stage": "rust"},
		{"id": "c", "stage": "lines"},
		{"id": "x", "stage": "lines"}]
	var merged := TableProducer.merged_layer(stood, fresh, [{"name": "base"}, {"name": "rust"}, {"name": "lines"}], 1)
	_ok(merged.map(func(e: Dictionary) -> String: return String(e["id"])) == ["a", "n1", "n2", "c"],
		"the other layers as they stood (a hand's edits kept), this one's new elements in its place: %s" % str(merged.map(func(e: Dictionary) -> String: return String(e["id"]))))
	Files.remove_tree(ROOT)
	TableEpisode.root = TableEpisode.ROOT
	if _fails == 0:
		print("script_whole_check: ALL OK")
		quit(0)
		return
	print("script_whole_check: %d FAILED" % _fails)
	quit(1)

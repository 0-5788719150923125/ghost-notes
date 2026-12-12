extends "res://tests/check_case.gd"

## format_parts_check - a format made from its definition ([method Format.assemble], [FormatPart]): one [Format] with the parts
## the definition names, never a subclass. It holds:
##
## - the parts stand in the order named, each told its settings over its rows' defaults;
## - the format hands every part the show (mount, every frame, the end) and asks them the Director's questions: the first host a
##   part gives, the style each part vetoes in turn, the fade or the words owned where any part owns them;
## - a definition names a part by its key ([constant FormatPart.PARTS]; a test's own fixtures by [method
##   FormatPart.use_for_test]), and a part is found by its script ([method Format.part]);
## - a format with no part following its words keeps its name up through its whole intro, the settle before the first word
##   heard coming after the hold (control: a hold of two seconds, the name down by 8 s);
## - a reading its document says began part way opens on the picture, never on the name again, with no part following its words
##   (control: read from the top, the name is up);
## - controls, each reported and left out, never a silent default: a setting no row of its part has, a key no part has, a key
##   whose script is no part, a part named by its path instead of its key, and a file that is no definition;
## - a format whose definition names no part is the plain Format made of the opening every format is given ([method
##   Format._opened]: Full frame), which fades nothing itself; a bare format is given none;
## - A FORMAT MADE OF PARTS ALONE (tests/fixtures/formats/room.json: a world, a set, an environment - no script) stands its world,
##   stands its set in it on a worker, sees it with its eye and dresses its air; the control, the same definition without its set,
##   stands nothing for the eye to see.
## - A BOOK'S ANSWERS ARE THE PART BESIDE IT'S, set on what the book shares (the pop-up book's boards and paper, the notebook's
##   letters; the novel, the control, keeps its own); each book is framed by its framing part ([BookFramingPart]) and seen by its
##   page camera ([PageCameraPart]), and the pop-up book's wide view, asked as its desk is dressed, stands above the book looking
##   down (the novel, with no desk, has none: the control).
## - THE READING FORMATS SEE THROUGH THEIR DEFINITION'S WORLD (Novel, Notebook, Pop-up book, Tablet, Comic: [WorldPart]): mounted,
##   each format's eye is its world part's, current, at the lens and nearest its definition names, and its stage is set as every
##   3D world's ([constant WorldStage.STAGE]); the control, Full frame, names no world part and has no such eye. The comic's pages
##   are laid out by the part beside them that frames scenes (`book_layout`), which tells its camera the frame read
##   (`book_reading_at`); the novel's are typeset (the control).
##
## - A NOTE SETS WHAT ITS PARTS MARK `note` ([method Format.take_note], [PartRows]): over the definition's, the part told once,
##   and what the card keeps only what differs; the control, a row not marked, is refused. A setting an old note kept in its block
##   (the row's `was`) is taken into its parts once - the desk's number and cards' words, Dispatch's number, makes and parts
##   (control: a block with none keeps nothing).
##
## - A PART MAY BE ONLY ITS ROWS (a file of data/parts/ its row names): a plain FormatPart with those settings, laid over what it
##   is handed where they are set (control: none set, what it was handed as it was).
##
##   godot --headless --path . --script tests/format/format_parts_check.gd

const DEF := "res://tests/fixtures/formats/probe.json"
const COUNTING := preload("res://tests/fixtures/formats/counting_part.gd")
const HOSTING := preload("res://tests/fixtures/formats/hosting_part.gd")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	FormatPart.use_for_test("counting", "res://tests/fixtures/formats/counting_part.gd")
	FormatPart.use_for_test("hosting", "res://tests/fixtures/formats/hosting_part.gd")
	FormatPart.use_for_test("unparted", "res://src/format/book_layout.gd")
	var f := Format.assemble(Format.read_definition(DEF))
	var counting: COUNTING = f.part(COUNTING)
	var hosting: HOSTING = f.part(HOSTING)
	_ok(f.get_script() == Format and f.parts.size() == 2 and f.parts[0] == counting and f.parts[1] == hosting,
		"one Format with the two parts named, in order (%d parts)" % f.parts.size())
	_ok(counting.setting("tone") == "high" and counting.setting("count") == 3 and not counting.settings.has("nope"),
		"each part is told its settings over its rows' defaults: %s" % counting.settings)
	# a note's own settings of its parts: a row marked `note` laid over the definition's, the part told once; another row refused
	f.take_note({"counting": {"count": 7}})
	f.take_note({"counting": {"count": 7}})
	var set_by_note: bool = counting.setting("count") == 7 and counting.told == 1
	f.take_note({"counting": {"count": 7, "tone": "shrill"}})
	var refused: bool = counting.setting("tone") == "high" and Format.told("setting a note may set", "counting.tone")
	f.take_note({})
	_ok(set_by_note and refused and counting.setting("count") == 3,
		"a note sets a row its part marks `note` over the definition's, the part told once (%s); another row is refused (the control: %s); none set, the definition's again"
			% [set_by_note, refused])
	var rows := Format.note_rows("dispatch").map(func(r: Dictionary) -> String: return "%s.%s" % [r["part"], r["field"]])
	_ok(rows.has("attention.look_least") and not rows.has("environment.exposure") and not rows.has("attention.away_least"),
		"what a note may set of a format's parts is the rows they mark (%s)" % str(rows))
	var card := PartRows.for_note({"format": "dispatch"})
	card.apply({"parts": {"attention": {"look_least": 6.0}}})
	_ok(card != null and card.capture() == {"parts": {"attention": {"look_least": 6.0}}}
		and PartRows.for_note({"format": "likeness"}) == null,
		"the card keeps what the note set and nothing else (%s); a format whose parts mark nothing has none" % [card.capture()])
	card._put("attention", "look_least", 10.0)
	_ok(card.capture().is_empty(), "set back to the definition's, it is no longer kept (%s)" % [card.capture()])
	card.free()
	# a note that kept a setting in its block before it was a part's row (the row's `was`) has it taken into its `parts`
	var desk_card := PartRows.for_note({"format": "letter"})
	desk_card.apply({"use": "letter", "seed": 4230, "card_text": "milk, eggs"})
	var plain := PartRows.for_note({"format": "letter"})
	plain.apply({"use": "letter"})
	_ok(desk_card.capture() == {"parts": {"desk_look": {"seed": 4230, "card_text": "milk, eggs"}}} and plain.capture().is_empty()
		and int(desk_card.value("desk_look", "seed")) == 4230,
		"an old block's desk number and cards' words are taken into its parts (%s); the control, a block with none, keeps nothing (%s)"
			% [desk_card.capture(), plain.capture()])
	desk_card.free()
	plain.free()
	# the desk's look is a part with no script: its rows are a file
	var rowed := FormatPart.of_key("desk_look")
	for field: String in rowed.fields:
		rowed.settings[field] = Registry.field(rowed.fields, field, "default")
	var as_told := rowed.over({"seed": 3, "top": {"grain": 1}})
	rowed.settings["seed"] = 8
	var over := rowed.over({"seed": 3, "top": {"grain": 1}})
	_ok(rowed.get_script() == FormatPart and FormatPart.default_of("desk_look", "sizes") == {}
		and as_told == {"seed": 3, "top": {"grain": 1}} and over == {"seed": 8, "top": {"grain": 1}}
		and FormatPart.of_key("missing") == null,
		"a part that is only its rows is a plain part told them, its settings over what it is handed where they are set (%s; control, none set, %s)"
			% [over, as_told])
	rowed.free()
	# ...and Dispatch's: its desk's number, the makes that play its parts and how each of its own parts is drawn
	var disp := PartRows.for_note({"format": "dispatch"})
	disp.apply({"use": "dispatch", "seed": 12, "things": {"lamp": {"kept": "brass lamp"}}, "desk": {"seed": 5}})
	var disp_plain := PartRows.for_note({"format": "dispatch"})
	disp_plain.apply({"use": "dispatch"})
	var moved_d: Dictionary = (disp.capture().get("parts", {}) as Dictionary).get("dispatch", {})
	_ok(moved_d == {"seed": 12, "things": {"lamp": {"kept": "brass lamp"}}, "desk": {"seed": 5}}
		and disp_plain.capture().is_empty()
		and (disp.value("dispatch", "desk") as Dictionary) == {"seed": 5},
		"an old Dispatch block's desk number, makes and parts are taken into its parts (%s); the control, a block with none, keeps nothing (%s)"
			% [disp.capture(), disp_plain.capture()])
	disp.free()
	disp_plain.free()
	# ...and the Studio's: the set's makes, the hands' takes (kept as `act_takes`), words and levels
	var std := PartRows.for_note({"format": "studio"})
	std.apply({"use": "studio", "takes": {"2": 3}, "levels": {"all": {"db": -6.0, "muffle": 0.0}}})
	var moved_s: Dictionary = std.capture().get("parts", {})
	_ok((moved_s.get("hands", {}) as Dictionary) == {"act_takes": {"2": 3}, "levels": {"all": {"db": -6.0, "muffle": 0.0}}},
		"an old Studio block's takes and levels are taken into its hands' rows (%s)" % [std.capture()])
	std.free()
	# A document of a note its card has not yet moved (a render of it) sets the same: a row's `was` read from its Format block
	# where its `parts` say nothing of it - and its `parts` win where they do (the control)
	var studio := Format.make("studio")
	var old_doc: Dictionary = studio._note_of({"format": {"takes": {"2": 3}}})
	var both: Dictionary = studio._note_of({"format": {"takes": {"2": 3}}, "parts": {"hands": {"act_takes": {"2": 5}}}})
	_ok((old_doc.get("hands", {}) as Dictionary).get("act_takes") == {"2": 3}
		and (both.get("hands", {}) as Dictionary).get("act_takes") == {"2": 5},
		"an old document's row is read from its Format block (%s), and its `parts` win where they say it (%s)" % [old_doc, both])
	studio.free()
	var stage := SubViewport.new()
	root.add_child(stage)
	f.mount(stage)
	f.advance(null, 0.1, 1.0)
	f.advance(null, 0.1, 1.0)
	_ok(counting.mounted and counting.advanced == 2 and hosting.advanced == 2 and f.get_parent() == stage,
		"every part is mounted and handed every frame")
	_ok(f.host_for(null) == hosting.host and f.style_for(1) == 8 and f.owns_bookend() and not f.owns_cast()
		and f.bind_captions(null) and not f.hold_outgoing(),
		"the Director's questions: the host a part gives, the style vetoed, the fade and the words owned where a part owns them")
	_ok(Format.told("setting", "parts[counting] has the field 'nope'") and Format.told("part", "missing")
		and Format.told("part", "unparted") and Format.told("part", "res://tests/fixtures/formats/counting_part.gd"),
		"controls: a setting no row has, a key no part has, a key whose script is no part and a part named by its path are each reported and left out")
	_ok(Format.read_definition("res://tests/fixtures/formats/counting_part.gd").is_empty()
		and Format.told("definition", "res://tests/fixtures/formats/counting_part.gd"),
			"control: a file that is no definition is reported")
	f.release()
	_ok(counting.released, "the end of the session reaches every part")
	var full := Format.make("full")
	var book := Format.make("book")
	_ok(full.get_script() == Format and full.parts.size() == 1 and full.part(OpeningPart) != null
		and not full.part(OpeningPart).owns_bookend() and book.get_script() == Format and book.part(BoundBookPart) != null
		and book.part(OpeningPart) != null and not Format.uses("auto", "opening"),
		"Full frame is the plain Format, made of the opening every format is given and nothing else (it fades nothing itself); a "
			+ "book is given it beside its own parts; a bare format (Auto) is given none")
	# THE NAME STANDS FOR THE WHOLE INTRO where no part follows the words: nine seconds held, the settle the voice's rest after
	var op := full.part(OpeningPart) as OpeningPart
	var held := ShowFeed.new()
	held.intro_hold = 9.0
	held.opening = "title"
	full.feed = held
	var heard := Heard.new()
	heard.words = [{"t0": 12.4, "t1": 12.8}]
	op.bind_captions(heard)
	_ok(is_equal_approx(op.opening_from(), 9.4) and is_equal_approx(op.title_alpha_at(8.0), 1.0)
		and is_zero_approx(op.title_alpha_at(11.0)) and is_zero_approx(op.focus_at(7.9)),
		"a format with no part following its words keeps its name up through its intro: nine seconds held, a settle before the "
			+ "first word heard (its settle from %.1f s, the name %.2f up at 8 s)" % [op.opening_from(), op.title_alpha_at(8.0)])
	heard.words = [{"t0": 9.0, "t1": 9.3}]
	_ok(is_equal_approx(op.opening_from(), 9.0), "...and with its first word as the hold ends, to the hold's end (%.1f s)"
		% op.opening_from())
	held.intro_hold = 2.0
	_ok(is_zero_approx(op.title_alpha_at(8.0)), "control: two seconds held, the name is down by 8 s")
	# THE INTRO IS THE TOP'S: a reading the document says began part way (a scrub) opens on the picture, sharp
	held.intro_hold = 9.0
	heard.words = []
	heard.document = {"title": "A show", "start_words": PackedStringArray(["this", "was"]), "start_index": 640,
		"start_time": 346.0}
	op.bind_captions(heard)
	_ok(op.opens_as() == "none" and is_zero_approx(op.title_alpha_at(2.5)) and is_equal_approx(op.focus_at(2.5), 1.0),
		"a reading begun part way never shows the name again, in a format with no part following its words (it opens as %s)"
			% op.opens_as())
	heard.document = {"title": "A show", "start_words": PackedStringArray(), "start_index": -1, "start_time": 0.0}
	op.bind_captions(heard)
	_ok(op.opens_as() == "title" and is_equal_approx(op.title_alpha_at(2.5), 1.0) and is_zero_approx(op.focus_at(2.5)),
		"control: read from the top, the name is up 2.5 s in, the picture out of focus")
	op.release()
	heard.free()
	full.free()
	held.free()
	book.free()
	f.queue_free()
	stage.queue_free()
	await _books()
	await _room()
	_print_end()


func _print_end() -> void:
	print("format_parts_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## The words a session holds, as a part is handed them ([method FormatPart.heard_words]).
class Heard extends Object:
	var words: Array = []
	var document := {}



## The book base mounted: each one's eye its definition's world part's ([WorldPart]); Full frame, the control, has none.
func _books() -> void:
	for k: Variant in ["book", "notebook", "popup", "tablet", "comic", "full"]:
		var vp := SubViewport.new()
		vp.size = Vector2i(320, 180)
		vp.own_world_3d = true
		root.add_child(vp)
		var made := Format.make(k)
		made.mount(vp)
		await process_frame
		var w := Format.part_settings(k, "world")
		var cam := made.world_camera
		if k == "full":
			_ok(w.is_empty() and made.part(WorldPart) == null and cam == null,
				"control: Full frame names no world part and sees through no eye of one")
		else:
			# (what sees it: the part that holds the eye - the book's, as it lies ([OpenBook]), the tablet's)
			var eye: Variant = null
			var world: Variant = null
			for p in made.parts:
				var b: Variant = p.get("book")
				if b is OpenBook:
					eye = (b as OpenBook).cam
					world = (b as OpenBook).root3
				elif p.get("_cam") != null:
					eye = p.get("_cam")
					world = p.get("_root3")
			_ok(cam != null and cam.current and cam == eye and is_equal_approx(cam.fov, float(w["fov"]))
				and is_equal_approx(cam.near, float(w["near"])) and world == made.world_root,
				"%s sees through its definition's world: its eye current at lens %s and nearest %s"
					% [k, w.get("fov"), w.get("near")])
			_ok(vp.msaa_3d == WorldStage.STAGE["msaa_3d"] and vp.positional_shadow_atlas_size
				== WorldStage.STAGE["positional_shadow_atlas_size"],
				"%s's stage is set as every 3D world's" % k)
		if k == "comic":
			# the comic on the book's primitives: its pages laid out by the part that frames scenes and its camera told the frame
			# read by it (the novel's pages are typeset and read by their words: the control)
			var novel := Format.make("book")
			_ok(made.answerer("book_layout") == made.part_by("framed_scenes") and made.answerer("book_reading_at")
				== made.part_by("framed_scenes") and made.answerer("the_page") == made.part_by("book_page")
				and novel.answerer("book_layout") == null and novel.answerer("book_reading_at") == null,
				"the comic's pages are the book's, laid out by the part framing scenes, which tells its camera the frame read; a novel's are typeset")
			novel.free()
		# a book's questions answered by the part beside it: the pop-up book's boards and the notebook's pages theirs, the novel's
		# its own (the control)
		var bk := made.part(BoundBookPart) as BoundBookPart
		if bk != null:
			# (the pop-up book says whether a spread is bare; its camera's numbers are its definition's settings)
			# (the notebook's hand says where each letter goes; the pop-up book draws its paper)
			var pd := made.part(BookPagePart) as BookPagePart
			var by := _beside(bk.book.spread_bare, bk)
			var drawn := _beside(pd.drawing.glyph_xform if k == "notebook" else pd.drawing.draw_paper, pd)
			var want := {"book": [null, null], "comic": [null, null], "notebook": [null, made.part_by("book_hand")],
				"popup": [made.part(PopupPart), made.part(PopupPart)]}
			_ok([by, drawn] == want[k] and (k == "book" or k == "comic" or drawn != null),
				"%s's book takes the answers of the part beside it (a bare spread %s, the page %s)" % [k, by, drawn])
			# ...and is seen by its own camera part, which a book in another hand tells where to look: the pop-up book's wide view
			# stands above the book looking down on it, asked as its desk is dressed (the novel has no desk to dress: the control)
			_ok(made.part(BookFramingPart) != null and made.part(PageCameraPart) != null,
				"%s's book has no framing part or no page camera beside it" % k)
			var pp := made.part(PopupPart) as PopupPart
			var wide: Variant = null
			if pp != null:
				pp._desk.look = {"mood": "lamplight"}
				wide = pp.environment_inputs().get("camera")
				pp._desk.look = {}
			var down := wide is Transform3D and (wide as Transform3D).basis.z.y > 0.1
			_ok(down == (k == "popup"), "%s's wide view as its desk is dressed: %s" % [k, str(wide)])
		made.release()
		vp.queue_free()
	await process_frame


## The room: a format made of parts alone, stood and seen; and the control without its set.
func _room() -> void:
	var def := Format.read_definition("res://tests/fixtures/formats/room.json")
	var got := await _stand(def)
	var seen := 0
	for k: Variant in got["rigs"]:
		if (got["cam"] as Camera3D).is_position_in_frustum((got["rigs"][k] as PropRig).node.global_position):
			seen += 1
	_ok(got["script"] == Format and got["root"] and got["cam"] != null and (got["cam"] as Camera3D).current
		and is_equal_approx((got["cam"] as Camera3D).fov, 40.0),
		"a format made of parts alone is the plain Format with its world stood: its root, and its eye current at the lens it names")
	_ok((got["rigs"] as Dictionary).has("keyboard") and (got["rigs"] as Dictionary).has("mug") and seen == 2 and got["lit"],
		"its set stood in its world by role, both things in its eye's view, its light standing (%d seen)" % seen)
	_ok(got["air"], "its air is dressed by its environment part, laid out for the world's eye")
	var bare := def.duplicate(true)
	bare["parts"] = (bare["parts"] as Array).filter(func(p: Dictionary) -> bool: return String(p["part"]) != "set")
	var none := await _stand(bare)
	_ok((none["rigs"] as Dictionary).is_empty() and none["root"], "control: without its set, the world stands with nothing in it")
	(got["vp"] as Node).queue_free()
	(none["vp"] as Node).queue_free()


## Definition [param def] made, mounted in a viewport of its own and run until its set has stood (or a few seconds): what stood.
func _stand(def: Dictionary) -> Dictionary:
	var room := Format.assemble(def)
	room.key = "room"
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	vp.own_world_3d = true
	root.add_child(vp)
	room.mount(vp)
	for i in 300:
		room.advance(null, 1.0 / 60.0, 1.0)
		if not room.world_set.is_empty():
			break
		await process_frame
	room.advance(null, 1.0 / 60.0, 1.0)
	var lit := room.world_set.has("root") \
		and not (room.world_set["root"] as Node).find_children("*", "Light3D", true, false).is_empty()
	var env := room.part(EnvironmentPart) as EnvironmentPart
	return {"script": room.get_script(), "root": room.world_root != null and room.world_root.is_inside_tree(),
		"cam": room.world_camera,
		"rigs": room.world_rigs, "lit": lit, "vp": vp,
		"air": env != null and env.rig() != null and room.world_camera != null
			and env.rig().camera.is_equal_approx(room.world_camera.transform)}


## The part whose method answer [param c] is, where that is not [param owner] (a part beside it answering in its place); null
## for the owner's own.
static func _beside(c: Callable, owner: Object) -> Object:
	var o := c.get_object()
	return o if o is FormatPart and o != owner else null

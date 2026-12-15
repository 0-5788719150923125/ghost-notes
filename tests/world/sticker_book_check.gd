extends SceneTree

## sticker_book_check - the night's book as a sticker book (next/tabletop.md): a page is a set with its cast stuck on it in poses,
## each painted once and laid again. Holds, each against a control:
##
## - THE LEDGER: a page names a set; a new set, or someone drawn for the first time, comes with its looks, and after that by name
##   alone (control: the same page with the looks left out is refused, and nothing happened); the camera is close on one of the
##   cast or nobody; a crowd is refused; a pose is a stand-in's by its key in any case (`Explain Both`), one there is none of kept
##   as none (the picture tool refuses it, game_tools_check); only effects that are rows are kept.
## - THE GATHER: each set, character and thing listed once, a character's looks its figure's where its picture gave none, and no
##   sticker poses: each character's poses are its bank's; a page says its set and its cast by name. Control: a painted page
##   (looks alone) gathers as it did.
## - THE BANK: a character whose night says where its poses are (`poses_K.json`) is drawn by its puppet ([CelPuppet]) in the pose
##   its page gives, the nearest it has where its bank lacks it, its feet on the page's ground; on a page close on someone the
##   game master plays, its mouth moves with the game master's words (control: on the whole page it stays shut); it blinks now and
##   then, the same at the same moment. Control: a character with no bank is drawn as its model.
## - A NIGHT MADE BEFORE BANKS (its own sticker poses, gathered as they were) lays out and talks as it did:
## - THE LAYOUT: one character stands to one side of the middle facing into the frame; two face each other, the left one facing
##   right; a frame never leaves its set and is the show's frame's shape; a page after another on its set stands where it stood
##   unless told `where` (control: a page told `where: right` stands right); a close page frames tighter than a wide one; a close
##   pose is a face over the frame, and nobody else stands on the set behind it; a row too wide for a portrait frame steps back to
##   fit; of three whose depths are unsaid the tallest steps back between the others, never the small one listed second.
## - THE LIBRARY: a character kept with its poses is found by name and looks, or by name alone (control: other looks are not it),
##   a pose only from the very model kept (control: another model's digest finds none); a kept set is found by name; the Dex shows
##   each.
## - ANGLES AND CUTS: a page stands on its angle of its set (control: an angle never painted stands on the wide); a page cuts to
##   its framing whatever came before, and its cast stands still - only a page told `glide` moves from the framing before it; a
##   close shot of a creature wider than it is tall frames all of it. At an angle that stands its cast apart each of two is alone
##   in their single, facing in (control: at the wide both are in the frame).
## - THE TALK: a book that hears who says what ([Speech]) covers a scene's talk - close on a player as they say a line, back to
##   the whole page for the game master's - and a player standing at ease is drawn talking while their mouth is open, the model
##   while it is shut; someone the game master plays keeps their mouth shut in the whole page as the game master talks, and moves
##   it on a page close on them. Control: a book that hears nothing lays every page as it was laid out, every mouth shut. The
##   game master is never offered the speaking drawing. In a portrait frame a line too short for a landscape cut is on its
##   speaker (control: the landscape page stays whole).
## - THE MOTION: the talk's closes go from the waist to the head and shoulders to the eyes alone by how long each turn is, the
##   first very short one on the eyes and no other (control: a shot of the whole is no close); everyone turns to whoever spoke
##   last, who turns to the rest (control: before anyone speaks, as laid out); a body keeps its drawing through a line with no
##   beat (control: a beat naming another drawing it has changes it on that word), and one sitting keeps its own; a travelling
##   page walks its people through a walk's drawings a step apart, all one way, its backdrop moving behind them, the ground a
##   stride for every two drawings and what stands behind it slower (control: a page that stays put walks nobody); a page from far
##   off stands its people smaller (control: the wide's as they were); an extreme close and a page that says `tilt` turn the frame
##   off level (control: a plain page is level); a game whose look says `ink` is held to ink (control: one that does not, is not);
##   someone a page puts in `shadow` is drawn darkened, eyes lit white, a cloud behind them, and the ledger keeps it for someone
##   and never for a thing (control: the same person on a plain page, drawn as they are).
## - THE OPENING: no page comes up before the table has been seen from its head; several placed before then are one page, the
##   latest; a page placed after it comes up at its own moment; the opening's camera holds over every other until then.
##
##     godot --headless --path . --script tests/world/sticker_book_check.gd

const ROOT := "user://_sticker_book_check"
var fails := 0


## A work's member that reads a reading's marks as a table's does: a `picture` names its event, `begin` opens the show.
class Marks extends WorkMember:
	func work_event_of(a: Dictionary) -> Variant:
		return int(a["card"]) if String(a["kind"]) == "picture" else null

	func work_beat_of(a: Dictionary) -> Variant:
		return "intro" if String(a["kind"]) == "begin" else ""


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Files.remove_tree(ROOT)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	_ledger()
	_gather()
	_layout()
	_angles()
	_library()
	_talk()
	_bank()
	_moving()
	_opening()
	Files.remove_tree(ROOT)
	print("sticker_book_check: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)


func _ledger() -> void:
	var g := Ledger.of("game")
	var n := g.events.size()
	_check(not bool(g.page({"cast": []})["ok"]), "a page is set somewhere")
	_check(not bool(g.page({"set": "The Yard", "cast": []})["ok"]) and g.events.size() == n,
		"a new set says what it looks like, and nothing happened")
	_check(not bool(g.page({"set": "The Yard", "looks": "a muddy yard", "cast": [{"who": "Bea", "pose": "point"}]})["ok"]),
		"someone first drawn says what they look like")
	var ok := g.page({"set": "The Yard", "looks": "a muddy yard",
		"cast": [{"who": "Bea", "pose": "Point", "looks": "a tall woman", "height": 180},
		{"thing": "A Cake", "looks": "a lopsided cake"}], "close": "a cake", "fx": ["lines", "fireworks", "lines"],
			"where": "left"})
	_check(bool(ok["ok"]), "a page with its looks is shown: %s" % ok.get("words", ""))
	var e: Dictionary = ok["event"] if bool(ok["ok"]) else {}
	_check(String(e.get("set_looks", "")) == "a muddy yard" and String(e.get("close", "")) == "A Cake"
		and String(e.get("where", "")) == "left", "its set, close and where are kept")
	_check(e.get("fx", []) == ["lines"], "only effects that are rows, once: %s" % str(e.get("fx", [])))
	_check(String(((e.get("cast", [{}]) as Array)[0] as Dictionary).get("pose", "")) == "point", "a row's pose by its key")
	var again := g.page({"set": "the yard", "cast": [{"who": "bea", "pose": "Explain Both"}]})
	_check(bool(again["ok"]), "named again, a set and a character need nothing more: %s" % again.get("words", ""))
	_check(String(((again["event"] as Dictionary)["cast"] as Array)[0]["pose"]) == "explain_both",
		"a stand-in's pose by its key, in any case")
	var danced := g.page({"set": "the yard", "cast": [{"who": "bea", "pose": "doing a little dance"}]})
	_check(String(((danced["event"] as Dictionary)["cast"] as Array)[0]["pose"]) == "",
		"control: a pose there is none of is kept as none")
	_check(not (again["event"] as Dictionary).has("set_looks"), "a set already drawn is not drawn again")
	_check(not bool(g.page({"set": "The Yard", "cast": [{"who": "Bea"}], "close": "Milo"})["ok"]),
		"the camera is close only on one of the cast")
	var crowd: Array = []
	for i in int(CutoutWords.PAGES["cast"]) + 1:
		crowd.append({"who": "Bea"} if i == 0 else {"thing": "T%d" % i, "looks": "a thing"})
	_check(not bool(g.page({"set": "The Yard", "cast": crowd})["ok"]), "a crowd is refused")
	g.map_down("The Field", "a field", [10, 10])
	g.place("Milo", [0, 0], "a short man")
	_check(bool(g.page({"set": "The Yard", "cast": [{"who": "Milo", "pose": "shrug"}]})["ok"]),
		"a figure on the board is drawn as it was set down")
	_check(g.describe().contains("SETS DRAWN SO FAR: The Yard"), "what is drawn is in the state the game master reads")


func _events() -> Array:
	var g := Ledger.of("game")
	g.map_down("The Field", "a field", [10, 10])
	g.place("Milo", [0, 0], "a short man in a hat")
	g.page({"set": "The Yard", "looks": "a muddy yard",
		"cast": [{"who": "Milo", "pose": "stand"}, {"who": "Bea", "pose": "point", "looks": "a tall woman", "height": 180}]})
	g.page({"set": "The Yard", "cast": [{"who": "Milo", "pose": "recoil"}, {"who": "Bea", "pose": "point"}], "fx": ["shake"]})
	g.page({"set": "The Yard", "cast": [{"who": "Milo", "pose": "recoil"}], "close": "Milo"})
	g.page({"set": "The Barn", "looks": "a dark barn",
		"cast": [{"thing": "A Cake", "looks": "a cake", "height": 30}, {"who": "Bea", "pose": "wave"}]})
	g.page({"set": "The Yard", "where": "right", "cast": [{"who": "Bea", "pose": "stand"}]})
	g.apply({"id": g.next_id(), "kind": "picture", "name": "Old", "looks": "a painted page", "shows": []})
	return g.events


func _gather() -> void:
	var b := PlayedKind.of("board").gather(_events(), PackedStringArray(["Dell", "Bea"]), {}, {})
	_check((b["sets"] as Array).size() == 2 and String((b["sets"][1] as Dictionary)["name"]) == "The Barn",
		"each set listed once: %s" % str(b.get("sets")))
	_check((b["cast"] as Array).size() == 2, "each character once")
	var milo: Dictionary = (b["cast"] as Array)[0]
	_check(String(milo["looks"]) == "a short man in a hat", "a character's looks its figure's where its picture gave none")
	_check(is_equal_approx(float(((b["cast"] as Array)[1] as Dictionary)["height"]), 180.0), "a height kept")
	_check((b["poses"] as Array).is_empty(), "no sticker poses: each character's are its bank's (%s)" % str(b["poses"]))
	_check(String(((b["pages"] as Array)[1] as Dictionary)["cast"][0]["pose"]) == "recoil", "a page says each pose by its key")
	_check((b["things"] as Array).size() == 1 and float((b["things"][0] as Dictionary)["height"]) == 30.0, "each thing once")
	var pages: Array = b["pages"]
	_check(pages.size() == 6 and String((pages[0] as Dictionary)["set"]) == "The Yard"
		and not ((pages[0] as Dictionary)["cast"][1] as Dictionary).has("looks"), "a page says its set and cast by name")
	_check(String((pages[5] as Dictionary).get("looks", "")) == "a painted page" and not (pages[5] as Dictionary).has("set"),
		"control: a painted page gathers as it did")
	var plain := PlayedKind.of("board").gather([{"id": 1, "kind": "picture", "name": "P", "looks": "L"}],
		PackedStringArray(["Dell"]), {}, {})
	_check(not plain.has("sets") and not CutoutShow.composed(plain), "control: a session of painted pages is no sticker book")


## A drawing on a clear ground, [param w] by [param h] of it in a canvas of [param cw] by [param ch], saved at [param file].
func _sticker(file: String, cw: int, ch: int, w: int, h: int) -> void:
	var img := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.fill_rect(Rect2i((cw - w) / 2, ch - h - 4, w, h), Color(0.6, 0.4, 0.2, 1))
	img.save_png(ProjectSettings.globalize_path(ROOT).path_join(file))


## The night's book: as a night gathers now, or [param old] as one made before banks did, with its own sticker poses (each
## character's speaking drawing, Bea pointing, Milo's close shocked face on the third page).
func _book(aspect: float, extra := [], old := false) -> CutoutShow:
	var b := PlayedKind.of("board").gather(_events() + extra, PackedStringArray(["Dell", "Bea"]), {}, {})
	if old:
		b["poses"] = [{"who": "Milo", "pose": CutoutWords.SPEAK}, {"who": "Bea", "pose": CutoutWords.SPEAK},
			{"who": "Bea", "pose": "point"}, {"who": "Milo", "pose": "face_shock"}]
		((b["pages"] as Array)[2] as Dictionary)["cast"][0]["pose"] = "face_shock"
	var dir := ProjectSettings.globalize_path(ROOT)
	for i in (b["sets"] as Array).size():
		var img := Image.create(1536, 1024, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.3, 0.5, 0.3))
		img.save_png(dir.path_join("set_%d.png" % (i + 1)))
	_sticker("model_1.png", 400, 600, 160, 560)
	_sticker("model_2.png", 400, 600, 150, 580)
	_sticker("model_3.png", 400, 600, 155, 570)
	for i in (b["poses"] as Array).size():
		_sticker("pose_%d.png" % (i + 1), 400, 600, 220, 520)
	_sticker("thing_1.png", 300, 300, 200, 160)
	var book := CutoutShow.new(b, dir, StillStaging.of("front_row", aspect))
	book.build()
	return book


## THE TALK ([Speech], [Coverage]): Dell runs the game, Bea plays, Milo is Dell's to voice.
func _talk() -> void:
	var scene := {"id": 901, "kind": "picture", "name": "", "set": "The Yard",
		"cast": [{"who": "Milo", "pose": "stand"}, {"who": "Bea", "pose": "stand"}], "fx": []}
	var close := {"id": 902, "kind": "picture", "name": "", "set": "The Yard", "cast": [{"who": "Milo", "pose": "stand"}],
		"close": "Milo", "fx": []}
	var book := _book(16.0 / 9.0, [scene, close], true)
	# ...the six pages of the night, then these two
	var at := 6
	var l := book.layout(at)
	var bea: StickerMember = null
	var milo: StickerMember = null
	for d in l.members:
		if d.key == "who:bea":
			bea = d
		if d.key == "who:milo":
			milo = d
	_check(bea != null and bool(bea.own) and String(bea.voice) == "bea" and not String(bea.speak).is_empty(),
		"a player standing at ease talks, in their own voice")
	_check(milo != null and not bool(milo.own) and String(milo.voice) == "dell",
		"someone the game master plays is the game master's to voice")
	if bea == null or milo == null:
		return
	var words: Array = []
	var phones: Array = []
	for w: Array in [["Bea", 20.0, 22.5], ["Dell", 24.0, 26.0]]:
		words.append({"text": "aa", "t0": w[1], "t1": w[2], "speaker": w[0]})
		var t: float = w[1]
		while t < float(w[2]) - 0.01:
			phones.append({"p": "a", "t0": t, "t1": t + 0.25})
			t += 0.25
	var speech := Speech.new()
	speech.take(words, phones)
	var deaf := CutoutShow.new(book.book, book.dir, StillStaging.of("front_row", book.aspect))
	deaf.build()
	deaf.pose_at(21.0, at, 17.0, -1, 0.0, 30.0)
	var laid_frame := deaf._new.transform
	_check(deaf._on == "" and (deaf._new._members["who:bea"] as Sprite2D).texture == deaf.sticker(String(bea.sticker))["tex"],
		"control: a book that hears nothing lays the page as laid out, every mouth shut")
	book.speech = speech
	book.pose_at(18.0, at, 17.0, -1, 0.0, 30.0)
	_check(book._on == "", "the scene opens on the whole page")
	var bea_s: Sprite2D = book._new._members["who:bea"]
	_check(bea_s.texture == book.sticker(String(bea.sticker))["tex"], "before her line, Bea is her model, mouth shut")
	book.pose_at(21.0, at, 17.0, -1, 0.0, 30.0)
	_check(book._on == "who:bea", "as Bea says a line, the camera is close on her (%s)" % book._on)
	_check(not book._new.transform.is_equal_approx(laid_frame), "close is another framing than the page's")
	_check(bea_s.texture == book.sticker(String(bea.speak))["tex"], "and she is drawn talking while her mouth is open")
	book.pose_at(25.0, at, 17.0, -1, 0.0, 30.0)
	var milo_s: Sprite2D = book._new._members["who:milo"]
	_check(book._on == "", "the game master's line goes back to the whole page")
	_check(milo_s.texture == book.sticker(String(milo.sticker))["tex"],
		"there, Milo's mouth stays shut as the game master talks")
	book.pose_at(25.0, at + 1, 23.5, -1, 0.0, 30.0)
	_check(book._on == "who:milo" and milo_s.texture == book.sticker(String(milo.speak))["tex"],
		"on a page close on Milo, his mouth moves with the game master's words")
	_check(not CutoutWords.told().contains(CutoutWords.SPEAK + ":"), "the game master is never offered the speaking drawing")
	# ...in a portrait frame, too narrow for the group, even a short line of Bea's is on her (control: the landscape page stays
	# whole for it)
	var quick := Speech.new()
	var said: Array = []
	var t := 20.0
	while t < 20.99:
		said.append({"p": "a", "t0": t, "t1": t + 0.25})
		t += 0.25
	quick.take([{"text": "aa", "t0": 20.0, "t1": 21.0, "speaker": "Bea"}], said)
	var narrow := _book(9.0 / 16.0, [scene, close], true)
	narrow.speech = quick
	narrow.pose_at(20.6, at, 17.0, -1, 0.0, 30.0)
	_check(narrow._on == "who:bea", "in a portrait frame, a short line is on its speaker (%s)" % narrow._on)
	book.speech = quick
	book.pose_at(20.6, at, 17.0, -1, 0.0, 30.0)
	_check(book._on == "", "control: in a landscape one, the page stays whole for it (%s)" % book._on)
	narrow.viewport.free()


func _inside(f: Rect2, wide: float) -> bool:
	return f.position.x >= -0.0001 and f.position.y >= -0.0001 and f.end.x <= wide + 0.0001 and f.end.y <= 1.0001


func _layout() -> void:
	var book := _book(16.0 / 9.0, [], true)
	var l0 := book.layout(0)
	var ms: Array = l0.members
	_check(ms.size() == 2, "two on the first page")
	_check(not bool((ms[0] as StickerMember).flip) and bool((ms[1] as StickerMember).flip),
		"two face each other: the left one right, the right one left")
	_check(((ms[0] as StickerMember).rect as Rect2).get_center().x < ((ms[1] as StickerMember).rect as Rect2).get_center().x,
		"left to right as the page lists them")
	var f0: Rect2 = l0.frame
	_check(_inside(f0, 1.5), "a frame never leaves its set: %s" % str(f0))
	_check(absf(f0.size.x / f0.size.y - 16.0 / 9.0) < 0.001, "a frame is the show's frame's shape")
	for m: Variant in ms:
		_check(f0.encloses((m as StickerMember).rect) or ((m as StickerMember).rect as Rect2).end.y > f0.end.y,
			"everyone on a wide page is in its frame")
	var l1 := book.layout(1)
	_check(is_equal_approx(float(l1.center), float(l0.center)), "the next page on a set stands where the last stood")
	var l2 := book.layout(2)
	_check(String(l2.face) == "who:milo", "a close pose is a face over the frame")
	_check((l2.frame as Rect2).size.y < f0.size.y, "a close page frames tighter than a wide one")
	var l4 := book.layout(4)
	_check(float(l4.center) > float(l0.center), "control: a page told where: right stands to the right: %.2f, %.2f"
		% [float(l4.center), float(l0.center)])
	var l3 := book.layout(3)
	_check(int(l3.set) == 1, "a page on another set is laid on it")
	# ...the nodes posed from show time alone: a page cuts to the next, its cast standing still, a face up, nobody behind it
	book.pose_at(3.02, 1, 3.0, 0, 0.0)
	var cut_frame := book._new.transform
	book.pose_at(3.02, 1, 3.0, -1, 0.0)
	_check(cut_frame.is_equal_approx(book._new.transform), "a page cuts to its own framing at once, whatever came before it")
	var milo: Sprite2D = book._new._members["who:milo"]
	book.pose_at(3.3, 1, 3.0, 0, 0.0)
	var scale_a := milo.scale
	var at_a := milo.position
	book.pose_at(4.9, 1, 3.0, 0, 0.0)
	_check(milo.scale.is_equal_approx(scale_a) and milo.position.is_equal_approx(at_a),
		"its cast stands still on the set: nobody bounces or breathes")
	book.pose_at(6.5, 2, 6.0, 1, 3.0)
	_check(book._face.visible, "a face is over the frame")
	var behind := false
	for k: Variant in book._new._members:
		behind = behind or (book._new._members[k] as Sprite2D).visible
	_check(not behind, "and nobody stands on the set behind it")
	book.pose_at(3.1, 1, 3.0, 0, 0.0)
	_check(not book._face.visible, "control: a wide page has no face over it")
	# a portrait frame: the row too wide for it steps back, and the frame is tall
	var tall := _book(9.0 / 16.0,
		[{"id": 900, "kind": "picture", "name": "", "set": "The Yard",
		"cast": [{"who": "Milo", "pose": "stand"}, {"who": "Bea", "pose": "stand"},
		{"thing": "A Cake"}], "fx": []}])
	var lt := tall.layout(6)
	var ft: Rect2 = lt.frame
	_check(absf(ft.size.x / ft.size.y - 9.0 / 16.0) < 0.001 and _inside(ft, 1.5), "a portrait frame is tall and on its set: %s"
		% str(ft))
	var row := Rect2()
	for i in lt.members.size():
		var r: Rect2 = (lt.members[i] as StickerMember).rect
		row = r if i == 0 else row.merge(r)
	_check(row.size.x <= ft.size.x * 1.001, "a row too wide for a portrait frame steps back to fit: %.3f, %.3f"
		% [row.size.x, ft.size.x])
	# three people the page gives no depth stand in two ranks, the middle one a step behind and between the others (control: told
	# their depths, they stand in one line)
	var three := func(depth: String) -> Array:
		var cast: Array = []
		for who: String in ["Milo", "Cook", "Bea"]:
			var c := {"who": who, "pose": "stand"}
			if who == "Cook":
				c["looks"] = "a stout cook"
			if not depth.is_empty():
				c["depth"] = depth
			cast.append(c)
		return cast
	var ranked := _book(16.0 / 9.0, [{"id": 903, "kind": "picture", "name": "", "set": "The Yard", "cast": three.call(""),
		"fx": []}, {"id": 904, "kind": "picture", "name": "", "set": "The Yard", "cast": three.call("far"), "fx": []}])
	var r3: Array = ranked.layout(6).members
	var c3: Array = ranked.layout(7).members
	if r3.size() == 3 and c3.size() == 3:
		var a: Rect2 = (r3[0] as StickerMember).rect
		var b: Rect2 = (r3[1] as StickerMember).rect
		var c: Rect2 = (r3[2] as StickerMember).rect
		_check(b.end.y < a.end.y and b.end.y < c.end.y and b.get_center().x > a.get_center().x
			and b.get_center().x < c.get_center().x,
				"three with no depth said stand in two ranks, the middle one behind and between")
		_check(is_equal_approx((c3[0] as StickerMember).rect.end.y, (c3[1] as StickerMember).rect.end.y),
			"control: three told their depth stand in one line")
	else:
		_check(false, "three on the ranked pages: %d, %d" % [r3.size(), c3.size()])
	# ...nobody short stands behind: of Milo, a small goblin and Bea, the tallest steps back, between the other two (control: by
	# their order alone the goblin, second, would)
	var shorts := _book(16.0 / 9.0, [{"id": 905, "kind": "picture", "name": "", "set": "The Yard", "cast": [
		{"who": "Milo", "pose": "stand"}, {"who": "Tiny", "looks": "a small goblin", "height": 100, "pose": "stand"},
		{"who": "Bea", "pose": "stand"}], "fx": []}])
	var sm: Array = shorts.layout(6).members
	var feet := {}
	var mid := {}
	for d: Variant in sm:
		feet[String((d as StickerMember).key)] = ((d as StickerMember).rect as Rect2).end.y
		mid[String((d as StickerMember).key)] = ((d as StickerMember).rect as Rect2).get_center().x
	_check(feet.size() == 3 and float(feet["who:bea"]) < float(feet["who:tiny"]) and float(feet["who:bea"])
		< float(feet["who:milo"])
		and float(mid["who:bea"]) > minf(float(mid["who:milo"]), float(mid["who:tiny"]))
		and float(mid["who:bea"]) < maxf(float(mid["who:milo"]), float(mid["who:tiny"])),
		"the tallest steps back between the others, the small one in front: %s" % str(feet))
	book.viewport.free()
	tall.viewport.free()
	ranked.viewport.free()
	shorts.viewport.free()


## A set seen from its angles, a page that glides, and a creature framed whole.
func _angles() -> void:
	var g := Ledger.of("game")
	var angled: Dictionary = g.page({"set": "The Barn", "looks": "a barn", "angle": "Reverse", "cast": []})["event"]
	_check(String(angled.get("angle", "")) == "reverse", "an angle is kept by its key")
	_check(not (g.page({"set": "The Barn", "angle": "upside down", "cast": []})["event"] as Dictionary).has("angle"),
		"control: a name that is no angle is the wide")
	var b := PlayedKind.of("board").gather(g.events, PackedStringArray(["Dell"]), {}, {})
	_check((b["angles"] as Array).size() == 1 and String((b["angles"][0] as Dictionary)["angle"]) == "reverse",
		"each angle of a set but its wide is painted once")
	var dir := ProjectSettings.globalize_path(ROOT)
	var game := {"sets": [{"name": "The Barn", "looks": "a barn"}], "angles": [{"set": "The Barn", "angle": "reverse"}],
		"cast": [{"name": "Cow", "looks": "a cow", "height": 150.0}], "poses": [], "things": [],
		"pages": [{"set": "The Barn", "cast": [{"who": "Cow", "pose": "stand"}], "fx": []},
			{"set": "The Barn", "angle": "reverse", "cast": [{"who": "Cow", "pose": "stand"}], "fx": []},
			{"set": "The Barn", "angle": "reverse", "cast": [{"who": "Cow", "pose": "stand"}], "close": "Cow", "fx": ["glide"]},
			{"set": "The Barn", "angle": "side", "cast": [], "fx": []}]}
	var img := Image.create(1536, 1024, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.3, 0.3, 0.5))
	img.save_png(dir.path_join("set_1.png"))
	img.fill(Color(0.6, 0.3, 0.3))
	img.save_png(dir.path_join("angle_1.png"))
	_sticker("model_1.png", 800, 600, 700, 420)
	var book := CutoutShow.new(game, dir, StillStaging.of("front_row", 9.0 / 16.0))
	book.build()
	_check(String(book.layout(0).backdrop) == "0" and String(book.layout(1).backdrop) == "0:reverse",
		"a page stands on its angle of the set")
	_check(String(book.layout(3).backdrop) == "0", "control: an angle never painted stands on the set's wide")
	var cow: Rect2 = (book.layout(2).members[0] as StickerMember).rect
	_check((book.layout(2).frame as Rect2).encloses(cow.grow(-0.001)) or (book.layout(2).frame as Rect2).size.x
		>= cow.size.x * 0.99,
		"a close shot of a creature wider than tall frames all of it, its head with it")
	book.pose_at(9.1, 2, 9.0, 1, 6.0)
	var gliding := book._new.transform
	book.pose_at(9.1, 2, 9.0, -1, 6.0)
	_check(not gliding.is_equal_approx(book._new.transform), "a page that glides moves from the framing before it")
	book.pose_at(9.0 + float(book.shown["glide"]) + 0.01, 2, 9.0, 1, 6.0)
	var arrived := book._new.transform
	book.pose_at(9.0 + float(book.shown["glide"]) + 0.01, 2, 9.0, -1, 6.0)
	_check(arrived.is_equal_approx(book._new.transform), "and is at its own once the glide is done")
	book.viewport.free()
	_apart(dir)


## STANDING APART: at an angle that stands its cast apart (`waist`), each of two is alone in their single, the left one facing
## right; control: the same two at the wide are both in its frame.
func _apart(dir: String) -> void:
	var game := {"sets": [{"name": "The Hall", "looks": "a hall"}], "angles": [{"set": "The Hall", "angle": "waist"}],
		"cast": [{"name": "Ann", "looks": "a woman", "height": 175.0}, {"name": "Bo", "looks": "a man", "height": 175.0}],
		"poses": [], "things": [],
		"pages": [{"set": "The Hall", "cast": [{"who": "Ann", "pose": "stand"}, {"who": "Bo", "pose": "stand"}], "fx": []},
			{"set": "The Hall", "angle": "waist", "cast": [{"who": "Ann", "pose": "stand"}, {"who": "Bo", "pose": "stand"}],
				"fx": []}]}
	var img := Image.create(1536, 1024, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.3, 0.3, 0.5))
	img.save_png(dir.path_join("set_1.png"))
	img.save_png(dir.path_join("angle_1.png"))
	_sticker("model_1.png", 400, 600, 160, 560)
	_sticker("model_2.png", 400, 600, 150, 580)
	var book := CutoutShow.new(game, dir, StillStaging.of("front_row", 9.0 / 16.0))
	book.build()
	var waist := book.layout(1)
	_check(waist.apart and waist.members.size() == 2, "a page at the waist angle stands its cast apart")
	if waist.members.size() == 2:
		var a := waist.members[0] as StickerMember
		var b := waist.members[1] as StickerMember
		var on_a: Rect2 = (waist.closes[a.key]["medium"] as Array)[0]
		var on_b: Rect2 = (waist.closes[b.key]["medium"] as Array)[0]
		_check(not on_a.intersects(b.rect) and not on_b.intersects(a.rect),
			"standing apart, neither single shows the other: %s %s / %s %s" % [on_a, b.rect, on_b, a.rect])
		_check(not a.flip and b.flip, "the left one faces right, the right one left")
		_check((waist.frame as Rect2).is_equal_approx(on_a), "and there is no shot of the whole: it opens on a single")
	var wide := book.layout(0)
	var both := true
	for m: StickerMember in wide.members:
		both = both and (wide.frame as Rect2).grow(0.001).encloses(m.rect)
	_check(not wide.apart and wide.members.size() == 2 and both, "control: at the wide both are in its frame")
	book.viewport.free()


func _library() -> void:
	Library.root = ROOT.path_join("library")
	var dir := ProjectSettings.globalize_path(ROOT)
	_sticker("pose_1.png", 400, 600, 220, 520)
	_check(StickerLibrary.keep_character("Bea", "a tall woman", 180.0, dir.path_join("model_2.png"), "",
		{"point": dir.path_join("pose_1.png")}).is_empty(), "a character is kept")
	_check(StickerLibrary.find("model", "bea", "a tall woman").get("by", "") == "library", "found by name and looks")
	_check(StickerLibrary.find("model", "Bea", "").get("by", "") == "library", "and by name alone")
	_check(StickerLibrary.find("model", "Bea", "a short man").is_empty(), "control: other looks are someone else")
	_check(StickerLibrary.find("thing", "Bea", "").is_empty(), "control: a character is no thing")
	var model := FileAccess.get_sha256(dir.path_join("model_2.png"))
	_check(not StickerLibrary.find_pose("Bea", "point", model).is_empty(), "a pose of the very model kept")
	_check(StickerLibrary.find_pose("Bea", "point", "0123").is_empty(), "control: a pose drawn from another model is not hers")
	_check(StickerLibrary.kept_character("Bea", dir.path_join("model_2.png"))
		and not StickerLibrary.kept_character("Bea", dir.path_join("model_1.png")), "kept is the same picture")
	_check(StickerLibrary.keep_set("The Yard", "a muddy yard", dir.path_join("set_1.png")).is_empty()
		and StickerLibrary.find("set", "The Yard", "a muddy yard").get("by", "") == "library", "a set is kept and found")
	_check(StickerLibrary.characters().size() == 1 and (StickerLibrary.characters()[0] as Dictionary)["poses"] == ["point.png"],
		"what is kept is listed with its poses")
	# ...and on the Dex's shelves: a character, its pose, a set, each on its own shelf
	var shelf := StickerShelf.new()
	var on := {}
	for o: Variant in shelf.offers():
		on[String((o as Dictionary)["shelf"])] = String((o as Dictionary)["name"])
	_check(on.get("cast", "") == "Bea" and String(on.get("poses", "")).begins_with("Bea") and on.get("sets", "") == "The Yard",
		"the Dex shows each kept thing on its shelf: %s" % str(on))
	shelf.thumbs.settle()
	_check(shelf.picture("cast:Bea") is Image, "its pictures are read, small, off the app's thread")
	Library.root = Library.ROOT


## THE BANK: Milo's poses from a bank made here (standing and pointing, its open mouth and shut eyes), Bea with none.
func _bank() -> void:
	var dir := ProjectSettings.globalize_path(ROOT)
	var bank := dir.path_join("bank").path_join(PoseBank.DIR)
	DirAccess.make_dir_recursive_absolute(bank.path_join("cels"))
	for f: Array in [["cels/stand.png", 40, 100], ["cels/point.png", 70, 100], ["mouth_open.png", 6, 4], ["eyes_shut.png", 8, 3]]:
		var img := Image.create(int(f[1]), int(f[2]), false, Image.FORMAT_RGBA8)
		img.fill(Color(0.6, 0.4, 0.3))
		img.save_png(bank.path_join(String(f[0])))
	var face := {"at": [20, 15], "scale": 0.5, "turn": 0.0, "fits": true}
	Files.write_json(bank.path_join(PoseBank.FILE), {"tall": 90, "cels": {
		"stand": {"image": "cels/stand.png", "ground": [20, 95], "head": {"at": [20, 15], "up": [0, -1], "size": 10},
			"face": face},
		"point": {"image": "cels/point.png", "ground": [30, 95], "head": {"at": [30, 15], "up": [0, -1], "size": 10},
			"face": face}},
		"face": {"anchor": [10, 10], "stickers": {"mouth_open": {"image": "mouth_open.png", "at": [7, 14]},
			"eyes_shut": {"image": "eyes_shut.png", "at": [6, 8]}}}})
	Files.write_json(dir.path_join("poses_1.json"), {"bank": bank, "poses": ["stand", "point"]})
	var words: Array = [{"text": "aa", "t0": 24.0, "t1": 26.0, "speaker": "Dell"}]
	var phones: Array = []
	var t := 24.0
	while t < 25.99:
		phones.append({"p": "a", "t0": t, "t1": t + 0.25})
		t += 0.25
	var speech := Speech.new()
	speech.take(words, phones)
	var book := _book(16.0 / 9.0)
	book.speech = speech
	var milo: StickerMember = null
	var bea: StickerMember = null
	for d in book.layout(0).members:
		if d.key == "who:milo":
			milo = d
		if d.key == "who:bea":
			bea = d
	_check(String(milo.cel) == "stand" and int(milo.bank) == 0,
		"a character with a bank stands in its painting of the pose: %s" % str(milo.cel))
	_check(String(bea.cel) == "" and String(bea.sticker) == "model:2",
		"control: a character with no bank is drawn as its model")
	var recoiling: StickerMember = book.layout(1).members[0]
	_check(String(recoiling.cel) == "stand", "a pose its bank lacks shows the nearest it has (%s)"
		% String(recoiling.cel))
	book.pose_at(1.0, 0, 0.5, -1, 0.0, 30.0)
	var pup: CelPuppet = book._new._puppets.get("who:milo")
	_check(pup != null and pup.node.visible and not (book._new._members["who:milo"] as Sprite2D).visible,
		"it is drawn by its puppet, never as a sticker")
	if pup == null:
		return
	var cel: Sprite2D = pup.node.get_node("Turn/Cel")
	_check(cel.texture == pup.bank.texture("cels/stand.png"), "its painting of standing")
	var r: Rect2 = milo.rect
	var feet := pup.node.position
	_check(is_equal_approx(feet.y, r.end.y) and feet.x > r.position.x and feet.x < r.end.x,
		"its feet on the page's ground, inside its place (%s in %s)" % [feet, r])
	var mouth: Sprite2D = pup.node.get_node("Turn/Face/Mouth")
	book.pose_at(25.0, 2, 23.5, -1, 0.0, 30.0)
	_check(book._on == "who:milo" and mouth.visible, "close on Milo, his mouth moves with the game master's words")
	book.pose_at(25.0, 1, 23.5, -1, 0.0, 30.0)
	_check(not mouth.visible, "control: on the whole page, it stays shut as the game master talks")
	var shut := 0
	var same := true
	for i in 600:
		var at := i * 0.05
		var b := book.blink_of(milo, at)
		shut += int(b > 0.5)
		same = same and is_equal_approx(b, book.blink_of(milo, at))
	_check(shut > 0 and shut < 60 and same, "it blinks now and then, the same at the same moment (%d of 600 shut)" % shut)
	book.viewport.free()


## THE MOTION: Dell runs the game; Milo, Bea and Cy play, each drawn from a bank with a walk in it.
func _moving() -> void:
	# ...how close each of the talk's closes is
	var shots: Array = [{"on": "", "at": 0.0}, {"on": "bea", "at": 1.0}, {"on": "milo", "at": 4.0}, {"on": "bea", "at": 5.0},
		{"on": "cy", "at": 6.0}, {"on": "milo", "at": 7.0}, {"on": "bea", "at": 10.0}]
	var turns: Array = [{"who": "bea", "t0": 1.0, "t1": 3.5}, {"who": "milo", "t0": 4.0, "t1": 4.6},
		{"who": "bea", "t0": 5.0, "t1": 5.5}, {"who": "cy", "t0": 6.0, "t1": 7.0}, {"who": "milo", "t0": 7.0, "t1": 9.5},
		{"who": "bea", "t0": 10.0, "t1": 13.0}]
	var sizes := Coverage.sizes(shots, turns)
	_check(sizes == ["", "medium", "extreme", "close", "close", "medium", "close"],
		"a long turn from the waist, a short one close, the first very short one on the eyes, every third close: %s" % str(sizes))
	var dir := ProjectSettings.globalize_path(ROOT).path_join("moving")
	DirAccess.make_dir_recursive_absolute(dir)
	for k in 3:
		var bank := dir.path_join("bank_%d" % k).path_join(PoseBank.DIR)
		DirAccess.make_dir_recursive_absolute(bank.path_join("cels"))
		var cels := {}
		for q: String in ["stand", "point", "walk_1", "walk_2", "walk_3", "walk_4"]:
			var img := Image.create(40, 100, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.6, 0.4, 0.3))
			img.save_png(bank.path_join("cels/%s.png" % q))
			cels[q] = {"image": "cels/%s.png" % q, "ground": [20, 95], "head": {"at": [20, 15], "up": [0, -1], "size": 10},
				"face": {"at": [20, 15], "scale": 0.5, "turn": 0.0, "fits": true}}
		var eyes := Image.create(8, 3, false, Image.FORMAT_RGBA8)
		eyes.fill(Color(0.6, 0.4, 0.3))
		eyes.save_png(bank.path_join("eyes_shut.png"))
		Files.write_json(bank.path_join(PoseBank.FILE), {"tall": 90, "cels": cels, "face": {"anchor": [10, 10],
			"stickers": {"eyes_shut": {"image": "eyes_shut.png", "at": [6, 8]}}}})
		Files.write_json(dir.path_join("poses_%d.json" % (k + 1)), {"bank": bank, "poses": cels.keys()})
	var img := Image.create(1536, 1024, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.3, 0.3, 0.5))
	for f: String in ["set_1.png", "angle_1.png", "angle_2.png"]:
		img.save_png(dir.path_join(f))
	# ...a plain row, each given a depth (three whose depths are unsaid stand in two ranks)
	var three: Array = [{"who": "Milo", "pose": "stand", "depth": "near"}, {"who": "Bea", "pose": "stand", "depth": "near"},
		{"who": "Cy", "pose": "stand", "depth": "near"}]
	var game := {"people": ["Dell", "Milo", "Bea", "Cy"], "sets": [{"name": "Lane", "looks": "a lane"}],
		"angles": [{"set": "Lane", "angle": "travel"}, {"set": "Lane", "angle": "far"}],
		"cast": [{"name": "Milo", "height": 170.0}, {"name": "Bea", "height": 170.0}, {"name": "Cy", "height": 170.0}],
		"poses": [], "things": [],
		"pages": [{"set": "Lane", "cast": three, "fx": []},
			{"set": "Lane", "angle": "travel", "cast": three, "fx": []},
			{"set": "Lane", "angle": "far", "cast": three, "fx": []},
			{"set": "Lane", "cast": three, "close": "Milo", "shot": "extreme", "fx": []},
			{"set": "Lane", "cast": three, "fx": ["tilt"]},
			{"set": "Lane", "cast": [{"who": "Milo", "pose": "sit"}, {"who": "Bea", "pose": "stand"}], "fx": []},
			{"set": "Lane", "cast": [{"who": "Milo", "pose": "stand", "shadow": true}, {"who": "Bea", "pose": "stand"}],
				"fx": []},
			{"set": "Lane", "angle": "waist", "cast": [{"who": "Milo", "pose": "stand"}, {"who": "Bea", "pose": "stand"}],
				"fx": []}]}
	var book := CutoutShow.new(game, dir, StillStaging.of("front_row", 16.0 / 9.0))
	book.build()
	var by := func(l: StickerStill, key: String) -> StickerMember:
		return l.member(key)
	# ...everyone turns to whoever spoke last
	var speech := Speech.new()
	speech.take([{"text": "hey", "t0": 5.0, "t1": 6.0, "speaker": "Milo"}], [])
	book.speech = speech
	var l0 := book.layout(0)
	var bea: StickerMember = by.call(l0, "who:bea")
	_check(not bool(bea.flip) and book.flip_of(l0, bea, 5.5) and book.flip_of(l0, bea, 9.0),
		"Bea, laid out facing right, turns left to Milo once he speaks, and stays turned to him")
	_check(not book.flip_of(l0, bea, 2.0), "control: before anyone speaks, as laid out")
	var milo: StickerMember = by.call(l0, "who:milo")
	_check(not book.flip_of(l0, milo, 5.5), "Milo, speaking, turns to the rest")
	# ...bodies hold: through a line with no beat Bea keeps her page's drawing; a beat naming pointing changes it on its word
	var words: Array = []
	var phones: Array = []
	var t := 10.0
	for w: String in ["well", "I", "never", "said", "that", "to", "anyone", "at", "all"]:
		words.append({"text": w, "t0": t, "t1": t + 0.4, "speaker": "Bea"})
		phones.append({"p": "a", "t0": t, "t1": t + 0.4})
		t += 0.5
	book.heard(words, phones)
	_keys_now(book)
	var holds := true
	for k in 20:
		holds = holds and book.cel_at(bea, 10.0 + 0.25 * k) == String(bea.cel)
	_check(holds and bool(bea.moves), "a body keeps its drawing through a line with no beat (%s)" % String(bea.cel))
	book.book["acting"] = [{"who": "Bea", "says": "Bea", "at": "said that to", "pose": "point"}]
	_keys_now(book)
	_check(book.cel_at(bea, 10.2) == String(bea.cel) and book.cel_at(bea, 11.6) == "point",
		"control: a beat naming another drawing it has changes it on that word (%s, %s)"
			% [book.cel_at(bea, 10.2), book.cel_at(bea, 11.6)])
	book.book.erase("acting")
	var sitting: StickerMember = by.call(book.layout(5), "who:milo")
	_check(book.cel_at(sitting, 1.0) == String(sitting.cel) and not bool(sitting.moves),
		"control: one sitting keeps its own (%s)" % book.cel_at(sitting, 1.0))
	# ...a travelling page walks its people
	var l1 := book.layout(1)
	var walker: StickerMember = by.call(l1, "who:milo")
	var next: StickerMember = by.call(l1, "who:bea")
	var steps := [book.cel_at(walker, 0.0), book.cel_at(walker, book._walk_hold + 0.01),
		book.cel_at(walker, book._walk_hold * 2.0 + 0.01)]
	_check(steps == ["walk_1", "walk_2", "walk_3"], "a travelling page walks its people through a walk's drawings: %s"
		% str(steps))
	_check(book.cel_at(next, 0.0) == "walk_2", "the next a step apart (%s)" % book.cel_at(next, 0.0))
	_check(l1.members.all(func(d: StickerMember) -> bool: return not d.flip and not book.flip_of(l1, d, 5.5)),
		"all one way, never turning to whoever speaks")
	var o0 := float(book.wrap_at(l1, 0.0).get_shader_parameter("step"))
	var w1 := book.wrap_at(l1, 1.0)
	var o1 := float(w1.get_shader_parameter("step"))
	var f1 := float(w1.get_shader_parameter("far"))
	_check(o1 > o0, "its backdrop moves behind them (%.3f, %.3f)" % [o0, o1])
	_check(f1 > 0.0 and f1 < o1 * 0.5, "what stands behind the ground passes slower than the ground (%.3f of %.3f)" % [f1, o1])
	var stride := book._walk_stride * float(walker.stand) / float(l1.wide)
	_check(is_equal_approx(o1, stride / (2.0 * book._walk_hold)),
		"the ground passes a stride for every two drawings (%.3f a second)" % o1)
	book._keys = null
	_check(book.cel_at(milo, 0.0) == "stand" and not bool(milo.walks), "control: a page that stays put walks nobody")
	var talker: StickerMember = by.call(book.layout(7), "who:milo")
	_check(book.layout(7).apart and not talker.walks and book.cel_at(talker, 1.0) == "stand",
		"nor does one seen from the waist up")
	# ...a page from far off
	var near := (by.call(l0, "who:milo") as StickerMember).rect.size.y
	var far := (by.call(book.layout(2), "who:milo") as StickerMember).rect.size.y
	var tilted := (by.call(book.layout(4), "who:milo") as StickerMember).rect.size.y
	_check(far < near * 0.5, "a page from far off stands its people smaller (%.3f of %.3f)" % [far, near])
	_check(is_equal_approx(tilted, near), "control: the wide's as they were")
	# ...turned off level
	book.pose_at(1.0, 3, 0.5, -1, 0.0, 30.0)
	var close := book._roll
	var frame := book._new.transform
	book.pose_at(1.0, 4, 0.5, -1, 0.0, 30.0)
	var tilt := book._roll
	book.pose_at(1.0, 0, 0.5, -1, 0.0, 30.0)
	_check(close != 0.0 and absf(tilt) == deg_to_rad(CutoutWords.TILT) and book._roll == 0.0,
		"an extreme close and a page that says tilt turn off level (%.3f, %.3f), a plain page level" % [close, tilt])
	_check(frame.get_scale().x > book._new.transform.get_scale().x * 3.0, "an extreme close is far closer than the whole page")
	# ...someone in shadow
	book.pose_at(1.0, 6, 0.5, -1, 0.0, 30.0)
	var dark: CelPuppet = book._new._puppets.get("who:milo")
	var lit: CelPuppet = book._new._puppets.get("who:bea")
	var eyes: Sprite2D = dark.node.get_node("Turn/Face/Eyes") if dark != null else null
	var aura: Node2D = dark.node.get_node("Turn/Aura") if dark != null else null
	var veil: Node2D = dark.node.get_node("Turn/Veil") if dark != null else null
	_check(dark != null and dark.shadowed and (dark.node.get_node("Turn/Cel") as Sprite2D).self_modulate == CelPuppet.SHADED
		and eyes.visible and eyes.self_modulate == CelPuppet.EYES_LIT and aura.visible and veil.visible
		and dark.bank.outline("cels/stand.png").size() > 20,
		"someone in shadow is drawn shaded, an aura round their outline, a veil over their face, their eyes lit white")
	_check(lit != null and not lit.shadowed and not (lit.node.get_node("Turn/Aura") as Node2D).visible,
		"and nobody else on the page is")
	book.pose_at(1.0, 0, 0.5, -1, 0.0, 30.0)
	_check(dark != null and not dark.shadowed and (dark.node.get_node("Turn/Cel") as Sprite2D).self_modulate == Color.WHITE
		and not aura.visible and not veil.visible,
			"control: the same person on a plain page is drawn as they are, no aura or veil")
	var g := Ledger.of("game")
	var kept: Array = (g.page({"set": "Lane", "looks": "a lane", "cast": [{"who": "Ann", "looks": "a woman", "pose": "stand",
		"shadow": true}, {"thing": "Box", "looks": "a box", "shadow": true}, {"who": "Cy", "looks": "a man", "pose": "stand",
		"shadow": "yes"}]})["event"] as Dictionary)["cast"]
	_check(bool((kept[0] as Dictionary).get("shadow", false)) and not (kept[1] as Dictionary).has("shadow")
		and not (kept[2] as Dictionary).has("shadow"), "the ledger keeps shadow for someone, never for a thing or a word: %s"
			% str(kept))
	book.viewport.free()
	# ...held to ink
	game["ink"] = true
	var inked := CutoutShow.new(game, dir, StillStaging.of("front_row", 16.0 / 9.0))
	inked.build()
	var held := func(b: CutoutShow) -> bool:
		for n: Node in b.viewport.get_children():
			if n is CanvasLayer and (n.get_child(0) as CanvasItem).material is ShaderMaterial:
				return true
		return false
	var plain := CutoutShow.new(game.merged({"ink": false}, true), dir, StillStaging.of("front_row", 16.0 / 9.0))
	plain.build()
	_check(held.call(inked) and not held.call(plain),
		"a game whose look says ink is held to ink; control: one that does not, is not")
	inked.viewport.free()
	plain.viewport.free()


# Book [param book]'s motion made again from the words it has heard, waited for.
func _keys_now(book: CutoutShow) -> void:
	book._keys_n = 0
	book._refresh_keys()
	while book._keys_task >= 0 and not WorkerThreadPool.is_task_completed(book._keys_task):
		OS.delay_msec(5)
	book._refresh_keys()


func _opening() -> void:
	var game := {"events": [{"id": 1, "kind": "picture", "pic": 1}, {"id": 2, "kind": "picture", "pic": 2},
		{"id": 3, "kind": "picture", "pic": 3}]}
	var w := Work.new()
	w.join(Marks.new())
	var g := PlayedTop.new(w, PlayedKind.of("board"), game, "", 1, null)
	var holder := Node3D.new()
	for k: int in [1, 2, 3]:
		g.pages.add(k, k, null, holder)
	holder.free()
	var sees := float(g.film.row["opening"]["sees"])
	g.schedule([{"a": {"kind": "begin"}, "t0": 6.0}, {"a": {"kind": "picture", "card": 1}, "t0": 6.4},
		{"a": {"kind": "picture", "card": 2}, "t0": 6.0 + sees * 0.7},
		{"a": {"kind": "picture", "card": 3}, "t0": 20.0}])
	var held := g.film.opening_end()
	var page := g.pages.pages
	_check(is_equal_approx(held, 6.0 + sees), "the opening ends once the table has been seen: %.2f" % held)
	_check(is_equal_approx(page[0].at, held) and is_equal_approx(page[1].at, held), "no page comes up before it")
	_check(page[0].going <= page[0].at and not g.pages.shown.has(page[0]), "of two placed before it, the earlier never shows")
	_check(is_equal_approx(page[1].going, 20.0), "the latest shows until the next")
	_check(is_equal_approx(page[2].at, 20.0), "control: a page after the opening comes up at its own moment")
	var top: FilmedTop.Want = g.film.wants.back()
	_check(top.way == FilmedTop.OPENING and is_equal_approx(top.t1, held),
		"the opening's camera holds over every other until then")
	var still := float(g.film.row["opening"]["still"])
	var at1 := g.film.opening(held - still).eye
	_check(g.film.opening(0.0).eye.distance_to(at1) > 0.0 and at1.is_equal_approx(g.film.opening(held).eye),
		"it pushes in, and is still for its last moments")
	g.schedule([{"a": {"kind": "picture", "card": 3}, "t0": 20.0}])
	_check(is_equal_approx(g.film.opening_end(), held), "a schedule of the game's own events keeps the opening")
	g.schedule([{"a": {"kind": "begin"}, "t0": INF}, {"a": {"kind": "picture", "card": 1}, "t0": INF}])
	_check(g.film.opening_end() == INF and (g.film.wants.back() as FilmedTop.Want).t1 == INF,
		"an opening the voice has not reached holds the table until it does")
	g.schedule([{"a": {"kind": "spread"}, "t0": 1.0}, {"a": {"kind": "picture", "card": 1}, "t0": 2.0}])
	_check(g.film.opening_end() == -INF and is_equal_approx(page[0].at, 2.0), "control: a show with no opening holds nothing")

extends SceneTree

## Test for the Reference card ([ReferenceCard]), built out of the tree on an empty picture library in memory (nothing of
## the author's is read or written), from a made block: a character, a place, two beats and an entry of an unknown kind.
##
## - LISTED UNDER ITS KIND'S HEADING, characters before beats, the beats numbered in the story's order; the unknown kind is
##   not listed. CONTROL: an empty block lists nothing.
## - ADDED, EDITED, MOVED, REMOVED: Add reference makes an entry of the kind picked, opened; its name and words written are
##   in the block it hands back ([method ReferenceCard.capture]); a beat moved earlier goes past the place between it and the
##   beat before; one removed is gone and the rest kept. Each change tells the workspace.
## - A PICTURE PER VIEW: an opened character shows a row for its turnaround, faces and mouths, each Not painted yet with
##   Paint grayed in a read-only session; the missing are counted on Paint the missing.
## - BUILT ONLY WHERE IT CHANGED: a list drawn again with nothing changed keeps every entry's card; a picture begun builds its own
##   entry again and no other; what its painter is doing is no change to build, said in place on the entry and its row; Paint the
##   missing counts only what is not being painted, and says so with every missing one painting (CONTROL: none painting, it counts
##   them all); a closed entry builds nothing of what it can do until it is opened.
## - A CHARACTER SAYS WHAT IT CARRIES: words never read say so, with Read again grayed in a read-only session and Stand-in to see
##   its stand-in in 3D; a place says nothing of it.
## - A PAINTED PICTURE OPENS ON A LEFT CLICK: the wheel over it opens nothing (CONTROL: a left click opens it whole).
## - AN ENTRY'S PICTURE SPANS ITS WIDTH under its name, its line under the picture, as tall as the picture's shape; every entry's
##   line is held to its lines whatever it says, so a list painting keeps its height (CONTROL: one with nothing painted has no
##   picture, its line beside its name). A held line is as tall saying a paragraph as saying two words (CONTROL: a line not held
##   is not).
## - REFINE…, ON A PICTURE AND IN ITS WINDOW ([PictureRefine]): each picture's row has it, the painted one's to change it, grayed
##   in a read-only session (CONTROL: one not painted is grayed with nothing to refine), and the window it is shown whole in has
##   it.
## - WHAT WAS SENT IS SHOWN WITH IT: a version kept with what its painter was sent reads back its words and pictures in order,
##   each with what it was for, and its window gets What was sent - on, the words sent and a picture each beside Made; off, its
##   own words again (CONTROL: a version kept without it has none, and no toggle).
## - A PICTURE IS DELETED, PRESSED TWICE: Delete on a picture's row, pressed once, deletes nothing (CONTROL); twice, the version
##   shown is gone, its file and what was sent with it, and the one before it is shown. Delete all pictures, pressed twice, leaves
##   no reference painted, its files gone, and grays itself (CONTROL: it is grayed in a read-only session, and with nothing
##   painted).
## - AN EPISODE'S OWN, NEVER THE NOTE'S: on a note that makes episodes it shows the episode up now's ([method
##   References.of_episode]) - none for one with nothing and no history, with Write from the guide and a line saying so (CONTROL:
##   a note of no episodes has no Write from the guide and no padlocks); a new episode shows those of the one it was begun from,
##   each with its padlock, locked, said as carried, and one pressed is unlocked in the episode; a reference added is kept in the
##   episode, never the note's block; Write from the guide asks the episode's maker for the references step alone, made again,
##   an episode with none anywhere given an empty list first.
##
##     godot --headless --path . --script tests/world/reference_card_check.gd

var _fails: Array = []
var _touched := 0


# A note's panel showing an episode, as the card reads it: its feed and its word that the episode moved.
class Workspace extends Object:
	signal episode_changed
	var feed: Feed = null
	var touched := 0

	func episode_feed() -> EpisodeFeed:
		return feed

	func touch() -> void:
		touched += 1


# An episode's feed: its folder, and what was asked of its maker.
class Feed extends EpisodeFeed:
	var dir := ""
	var asked: Array = []

	func folder() -> String:
		return dir

	func make(steps: Array, again := false) -> String:
		asked.append([steps, again])
		return ""


# The card, its picture opened whole only counted.
class Probe extends ReferenceCard:
	var opened := 0

	func _show_whole(_p: Dictionary) -> void:
		opened += 1


func _init() -> void:
	Illustrations.use_for_test({}, true)
	var c := ReferenceCard.for_note({"workspace": self})
	c.apply({})
	_check(_entries(c).is_empty(), "CONTROL: an empty block lists nothing")
	c.apply({"entries": [
		{"id": "beat_a", "kind": "beat", "title": "Arrival", "text": "Wren reaches the mill."},
		{"id": "character_a", "kind": "character", "title": "Wren", "text": "A tall miller."},
		{"id": "place_a", "kind": "place", "title": "The mill", "text": "Stone, by a river."},
		{"id": "beat_b", "kind": "beat", "title": "The sack splits", "text": "Flour everywhere."},
		{"id": "odd_a", "kind": "odd", "title": "Unknown"},
	]})
	var heads := _headings(c)
	_check(heads == ["Characters", "Places", "Beats"], "listed under its kind's heading, characters first: %s" % [heads])
	var names := _entries(c).map(func(e: EntryCard) -> String: return e.name_label.text)
	_check(names == ["Wren", "The mill", "1. Arrival", "2. The sack splits"], "the beats numbered in order: %s" % [names])

	# ADDED, EDITED, MOVED, REMOVED
	c._add("thing")
	var made: Array = References.entries(c.capture()).filter(func(e: Dictionary) -> bool: return String(e["kind"]) == "thing")
	_check(made.size() == 1 and c._open.has(String(made[0]["id"])) and _touched == 1,
		"Add reference makes one of the kind picked, opened, and tells the workspace")
	c._edit("character_a", "text", "A short miller.")
	c._edit("character_a", "title", "Wren Ash")
	var wren := References.entry(c.capture(), "character_a")
	_check(String(wren["text"]) == "A short miller." and String(wren["title"]) == "Wren Ash",
		"its name and words written are in the block it hands back")
	c._move("beat_b", -1)
	var order: Array = References.entries(c.capture()).map(func(e: Dictionary) -> String: return String(e["id"]))
	_check(order.find("beat_b") < order.find("beat_a"), "a beat moved earlier goes before the beat before it: %s" % [order])
	c._remove("place_a")
	var left := References.entries(c.capture())
	_check(left.size() == 4 and References.entry(c.capture(), "place_a").is_empty(), "one removed is gone, the rest kept")

	# A PICTURE PER VIEW
	c._open["character_a"] = true
	c._draw()
	var card: EntryCard = c._cards["character_a"]
	var rows := card.options.get_children().filter(func(n: Node) -> bool: return n is HBoxContainer and n.get_child_count() == 2)
	var said := rows.map(func(r: Node) -> String: return ((r.get_child(1) as VBoxContainer).get_child(1) as Label).text)
	_check(rows.size() == 3 and said.all(func(s: String) -> bool: return s == "Not painted yet"),
		"an opened character shows a row each for its turnaround, faces and mouths, not painted yet: %s" % [said])
	var paint: Button = ((rows[0] as Node).get_child(1) as VBoxContainer).get_child(2).get_child(0)
	_check(paint.disabled, "Paint is grayed in a read-only session")
	_check(c._missing.text == "Paint the missing (6)", "the missing are counted: %s" % c._missing.text)

	# BUILT ONLY WHERE IT CHANGED
	var kept_cards: Dictionary = c._cards.duplicate()
	c._draw()
	_check(c._cards.keys().all(func(id: String) -> bool: return c._cards[id] == kept_cards.get(id)),
		"a list drawn again with nothing changed keeps every entry's card")
	var turn := References.key_of("character_a", "turnaround")
	TurnaroundPainter._doing[turn] = "reading what it carries"
	_check(c._changed(), "a picture begun is a change to build")
	c._draw()
	var begun: EntryCard = c._cards["character_a"]
	_check(begun != kept_cards["character_a"] and c._cards["beat_a"] == kept_cards["beat_a"],
		"a picture begun builds its own entry again, and no other")
	TurnaroundPainter._doing[turn] = "painting the turnaround"
	_check(not c._changed(), "what its painter is doing is no change to build")
	c._live()
	var row0: Node = begun.options.get_children().filter(func(n: Node) -> bool:
		return n is HBoxContainer and n.get_child_count() == 2)[0]
	_check(begun.line_label.text.ends_with("painting the turnaround")
		and ((row0.get_child(1) as VBoxContainer).get_child(1) as Label).text == "painting the turnaround",
		"...it is said in place, on the entry and its picture's row: %s" % begun.line_label.text)
	_check(c._missing.text == "Paint the missing (5)", "Paint the missing counts only what is not being painted: %s"
		% c._missing.text)
	for pics: Variant in c._all_pictures().values():
		for pic: Variant in pics:
			TurnaroundPainter._doing[String((pic as Dictionary)["key"])] = "painting"
	c._header()
	_check(c._missing.text == "Paint the missing"
		and c._missing.tooltip_text.begins_with("Every missing picture is being painted"),
		"with every missing one painting it counts none, and says why: %s" % c._missing.tooltip_text)
	TurnaroundPainter._doing.clear()
	c._draw()
	_check(c._missing.text == "Paint the missing (6)", "CONTROL: none painting, it counts them all: %s" % c._missing.text)
	var closed: EntryCard = c._cards["beat_a"]
	var built_before := closed.options.get_child_count()
	closed.open = true
	_check(built_before == 0 and closed.opens() and closed.options.get_child_count() > 0,
		"a closed entry builds nothing of what it can do until it is opened (%d, then %d)"
			% [built_before, closed.options.get_child_count()])
	closed.open = false
	card = c._cards["character_a"]

	# A CHARACTER SAYS WHAT IT CARRIES
	var carries: Array = card.options.get_children().filter(func(n: Node) -> bool:
		return n is VBoxContainer and n.get_child_count() == 2 and n.get_child(0) is Label \
			and (n.get_child(0) as Label).text.begins_with("Carries:"))
	_check(carries.size() == 1 and (carries[0].get_child(0) as Label).text.contains("not read"),
		"an opened character says its words were never read for what it carries")
	var buttons: Array = carries[0].get_child(1).get_children() if carries.size() == 1 else []
	_check(buttons.size() == 2 and (buttons[0] as Button).disabled and (buttons[1] as Button).text == "Stand-in",
		"Read again is grayed in a read-only session, and Stand-in is there")
	c._add("place")
	var place: Dictionary = References.entries(c.capture()).filter(func(e: Dictionary) -> bool:
		return String(e["kind"]) == "place")[0]
	c._draw()
	_check((c._cards[String(place["id"])] as EntryCard).options.get_children().all(func(n: Node) -> bool:
		return not (n is VBoxContainer and n.get_child_count() == 2 and n.get_child(0) is Label
			and (n.get_child(0) as Label).text.begins_with("Carries:"))), "a place says nothing of it")
	c._remove(String(place["id"]))

	# A PAINTED PICTURE OPENS ON A LEFT CLICK
	var scratch := DirAccess.create_temp("ghost-reference-card-check")
	var png := scratch.get_current_dir().path_join("turnaround.png")
	Image.create(8, 8, false, Image.FORMAT_RGBA8).save_png(png)
	Illustrations.use_for_test({"index": {References.key_of("character_a", "turnaround"): {"versions": [{"file": png}]}}}, true)
	var probe := Probe.new()
	probe._workspace = self
	probe.apply(c.capture())
	probe._open["character_a"] = true
	probe._draw()
	probe._small.settle()
	probe._fill_thumbs()
	var entry_a: EntryCard = probe._cards["character_a"]
	var col_a: Node = entry_a.get_child(0)
	var banner: Node = col_a.get_child(1)
	_check(banner is TextureRect and (banner as TextureRect).expand_mode == TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
		and (banner as TextureRect).texture != null and col_a.get_child(2) == entry_a.line_label,
		"a painted entry's picture spans its width under its name, its line under the picture, as tall as its shape")
	var bare_entry: EntryCard = probe._cards["beat_a"]
	_check(bare_entry.line_label.get_parent() != bare_entry.get_child(0)
		and not (bare_entry.get_child(0).get_child(1) is TextureRect),
		"CONTROL: one with nothing painted has no picture, its line beside its name")
	_check(entry_a.line_label.max_lines_visible == ReferenceCard.LINE_LINES
		and bare_entry.line_label.max_lines_visible == ReferenceCard.LINE_LINES,
		"every entry's line is held to its lines, whatever it says")
	# in the tree, as the panel's are; the height a container gives it (the combined size is held until a frame)
	var tall := func(l: Label, words: String) -> float:
		l.size.x = 300.0
		l.text = words
		return maxf(l.get_minimum_size().y, l.custom_minimum_size.y)
	var long_words := "A huge, blocky silhouette, heavy-browed, with stone skin drawn as cracks and fissures. ".repeat(4)
	var held := Controls.words("", 12)
	ReferenceCard._hold(held)
	var free_words := Controls.words("", 12)
	root.add_child(held)
	root.add_child(free_words)
	_check(is_equal_approx(tall.call(held, long_words), tall.call(held, "Waiting its turn")),
		"a held line is as tall saying a paragraph as saying two words")
	_check(tall.call(free_words, long_words) > tall.call(free_words, "Waiting its turn") + 1.0,
		"CONTROL: a line not held is not")
	held.free()
	free_words.free()
	var row: Node = (probe._cards["character_a"] as EntryCard).options.get_children().filter(func(n: Node) -> bool:
		return n is HBoxContainer and n.get_child_count() == 2)[0]
	var thumb: TextureRect = row.get_child(0)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	thumb.gui_input.emit(wheel)
	_check(thumb.texture != null and probe.opened == 0, "the wheel over a painted picture opens nothing")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	thumb.gui_input.emit(click)
	_check(probe.opened == 1, "CONTROL: a left click opens it whole")
	probe.free()

	# REFINE…, ON A PICTURE AND IN ITS WINDOW
	var ref_card := ReferenceCard.new()
	ref_card.apply(c.capture())
	ref_card._open["character_a"] = true
	ref_card._draw()
	var refines: Array = (ref_card._cards["character_a"] as EntryCard).options.find_children("*", "Button", true, false) \
		.filter(func(b: Button) -> bool: return b.text == "Refine…")
	_check(refines.size() == 3 and (refines[0] as Button).tooltip_text.begins_with("Have the painter")
		and refines.all(func(b: Button) -> bool: return b.disabled),
		"each picture's row has Refine…, the painted one's to change it, grayed in a read-only session")
	_check(refines.size() == 3 and (refines[1] as Button).tooltip_text.begins_with("Nothing painted"),
		"CONTROL: one not painted is grayed with nothing to refine")
	# (its window standing open already: filled again, never opened over a viewport, which a test out of the tree has not)
	ref_card._preview = PictureWindow.new()
	ref_card.add_child(ref_card._preview)
	ref_card._preview.visible = true
	ref_card._show_whole(ref_card._pictures(References.entry(ref_card._shown(), "character_a"))[0])
	var in_window: Array = ref_card._preview.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.text == "Refine…")
	_check(in_window.size() == 1, "...and the window it is shown whole in has Refine…")
	ref_card.free()

	# WHAT WAS SENT IS SHOWN WITH IT
	var key := References.key_of("character_a", "turnaround")
	_check(Illustrations.sent_of(key).is_empty(), "CONTROL: a version kept without what was sent has none")
	var bare := PictureWindow.new()
	bare.fill("t", png, "words", 0, 1)
	bare.sent(Illustrations.sent_of(key))
	_check(bare._bar.get_node_or_null("SentToggle") == null, "CONTROL: and its window has no What was sent")
	bare.free()
	var guide := scratch.get_current_dir().path_join("guide.png")
	Image.create(8, 4, false, Image.FORMAT_RGBA8).save_png(guide)
	var record := FileAccess.open(png.get_basename() + ".sent.json", FileAccess.WRITE)
	record.store_string(JSON.stringify({"prompt": "PAINT IT", "backend": "codex", "model": "m", "effort": "high",
		"refs": [{"path": png, "as": "model"}, {"path": guide, "as": "guide"}]}))
	record.close()
	var sent := Illustrations.sent_of(key)
	_check(String(sent.get("prompt", "")) == "PAINT IT" and (sent.get("refs", []) as Array).map(func(r: Dictionary) -> String:
		return String(r["as"])) == ["model", "guide"], "a version's words and pictures read back in order: %s" % [sent])
	var win := PictureWindow.new()
	win.fill("t", png, "its own words", 0, 1)
	win.sent(sent)
	var toggle := win._bar.get_node_or_null("SentToggle") as Button
	win.show_sent(true)
	var strip: HBoxContainer = win._sent_box.get_child(0) if win._sent_box != null else null
	var under := strip.get_children().map(func(n: Node) -> String: return (n.get_child(1) as Label).text) if strip != null \
		else []
	var words_sent: TextEdit = win._sent_box.get_child(2) if win._sent_box != null else null
	_check(toggle != null and toggle.button_pressed and win._sent_box.visible and not win._desc.visible
		and under == ["Made", "1 · model", "2 · guide"] and words_sent != null and words_sent.text == "PAINT IT",
		"What was sent on: the words sent, a picture each beside Made: %s" % [under])
	win.show_sent(false)
	_check(not win._sent_box.visible and win._desc.visible and not toggle.button_pressed, "off, its own words again")
	win.free()

	# A PICTURE IS DELETED, PRESSED TWICE
	var v1 := scratch.get_current_dir().path_join("v001.png")
	var v2 := scratch.get_current_dir().path_join("v002.png")
	var face := scratch.get_current_dir().path_join("face.png")
	for f: String in [v1, v2, face]:
		Image.create(8, 8, false, Image.FORMAT_RGBA8).save_png(f)
	Files.write_json(v2.get_basename() + ".sent.json", {"prompt": "PAINT IT", "refs": []})
	var face_key := References.key_of("character_a", "faces")
	var store := {"index": {key: {"versions": [{"file": v1}, {"file": v2}], "current": 1},
		face_key: {"versions": [{"file": face}]}}}
	Illustrations.use_for_test(store, true)
	var del_card := ReferenceCard.for_note({"workspace": self})
	del_card.apply(c.capture())
	_check(del_card._delete_all.disabled, "CONTROL: Delete all pictures is grayed in a read-only session")
	Illustrations.use_for_test(store, false)
	del_card._open["character_a"] = true
	del_card._draw()
	var del := _button_in(del_card._cards["character_a"] as EntryCard, "Delete")
	_check(del != null and del.visible and not del.disabled and not del_card._delete_all.disabled,
		"a painted picture's row has Delete, and Delete all pictures is pressable")
	del.pressed.emit()
	_check(Illustrations.versions(key).size() == 2 and FileAccess.file_exists(v2), "CONTROL: pressed once, nothing is deleted")
	del.pressed.emit()
	_check(Illustrations.versions(key).size() == 1 and not FileAccess.file_exists(v2)
		and not FileAccess.file_exists(v2.get_basename() + ".sent.json") and Illustrations.path_for(key).ends_with("v001.png"),
		"pressed twice, the version shown is gone with what was sent, and the one before it is shown: %s"
		% Illustrations.path_for(key))
	del_card._delete_all.pressed.emit()
	del_card._delete_all.pressed.emit()
	_check(Illustrations.current_index(key) < 0 and Illustrations.current_index(face_key) < 0 and not FileAccess.file_exists(v1)
		and not FileAccess.file_exists(face), "Delete all pictures, pressed twice, leaves no reference painted, its files gone")
	_check(del_card._delete_all.disabled, "CONTROL: with nothing painted, it is grayed")
	del_card.free()

	# AN EPISODE'S OWN, NEVER THE NOTE'S
	Illustrations.use_for_test({}, true)
	var show := scratch.get_current_dir().path_join("show")
	EpisodeOwn.allow_writes_for_test(show)
	var ws := Workspace.new()
	ws.feed = Feed.new()
	ws.feed.dir = show.path_join("1")
	var ep_card := ReferenceCard.for_note({"workspace": ws})
	ep_card.apply({"entries": [{"id": "character_n", "kind": "character", "title": "Noted", "text": "from the note"}]})
	_check(_entries(ep_card).is_empty() and ep_card._write.visible and ep_card._about.text.begins_with("None yet"),
		"an episode with nothing and no history shows none, with Write from the guide and a line saying so: %s"
		% ep_card._about.text)
	_check(not c._write.visible and _entries(c).all(func(e: EntryCard) -> bool: return e.find_child("Lock", true, false) == null),
		"CONTROL: a note of no episodes has no Write from the guide and no padlocks")
	ep_card._write_from_guide()
	_check(ws.feed.asked == [[[References.STEP], true]] and References.entries(References.of_episode(ws.feed.dir)["block"])
		.is_empty() and FileAccess.file_exists(ws.feed.dir.path_join(References.EPISODE_FILE)),
		"Write from the guide asks for the references step alone, made again, the episode given an empty list first: %s"
		% [ws.feed.asked])
	References.write_episode(ws.feed.dir, {"entries": [{"id": "character_j", "kind": "character", "title": "Juno",
		"text": "pale as ash"}]})
	ws.feed.dir = show.path_join("2")
	EpisodeOwn.write(ws.feed.dir, {"from": "1"})
	ws.episode_changed.emit()
	ep_card._episode_moved()
	var carried: Array = _entries(ep_card)
	var lock: Button = (carried[0] as EntryCard).find_child("Lock", true, false) if not carried.is_empty() else null
	_check(carried.size() == 1 and (carried[0] as EntryCard).name_label.text == "Juno" and lock != null
		and ep_card._about.text.begins_with("Carried from episode #1"),
		"a new episode shows those of the one it was begun from, with a padlock, said as carried: %s" % ep_card._about.text)
	_check(EpisodeOwn.locked(EpisodeOwn.read(ws.feed.dir), "character_j"), "each locked to begin with")
	lock.pressed.emit()
	_check(not EpisodeOwn.locked(EpisodeOwn.read(ws.feed.dir), "character_j"), "its padlock pressed unlocks it in the episode")
	var note_before := ep_card.capture()
	ep_card._add("place")
	ep_card._write_due.stop()
	ep_card._write_now()
	var kept: Array = References.entries(References.of_episode(ws.feed.dir)["block"])
	_check(kept.size() == 2 and String((kept[1] as Dictionary)["kind"]) == "place"
		and String(References.of_episode(ws.feed.dir)["from"]).is_empty() and ep_card.capture() == note_before
		and ws.touched == 0, "a reference added is kept in the episode, never the note's block")
	ep_card.free()
	ws.free()
	EpisodeOwn.allow_writes_for_test("")

	c.free()
	Illustrations.use_for_test()
	if _fails.is_empty():
		print("reference_card_check: ALL OK")
		quit(0)
	else:
		for f: Variant in _fails:
			print("reference_card_check: FAIL  " + f)
		quit(1)


## The button reading [param text] among [param card]'s options, else null.
func _button_in(card: EntryCard, text: String) -> Button:
	var found: Array = card.options.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.text == text)
	return found[0] if not found.is_empty() else null


## The workspace's word that the note changed.
func touch() -> void:
	_touched += 1


func _entries(c: ReferenceCard) -> Array:
	return c._list.get_children().filter(func(n: Node) -> bool: return n is EntryCard and not n.is_queued_for_deletion())


func _headings(c: ReferenceCard) -> Array:
	return c._list.get_children().filter(func(n: Node) -> bool: return n is Label and not n.is_queued_for_deletion()) \
		.map(func(l: Label) -> String: return l.text)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)

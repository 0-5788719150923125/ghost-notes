extends SceneTree

## Test for the Reference card ([ReferenceCard]), built out of the tree on an empty picture library in memory (nothing of
## the author's is read or written), from a made block: a character, a place, two beats and an entry of an unknown kind.
##
## - LISTED UNDER ITS KIND'S HEADING, characters before beats, the beats numbered in the story's order; the unknown kind is
##   not listed. CONTROL: an empty block lists nothing.
## - ADDED, EDITED, MOVED, REMOVED: Add reference makes an entry of the kind picked and opens its editor; its name and words
##   written are in the block it hands back ([method ReferenceCard.capture]); a beat moved earlier goes past the place between it
##   and the beat before; one removed is gone and the rest kept, and its editor closes with it. Each change tells the workspace.
## - EVERY ENTRY IS THE SAME SIZE: each is its name, a frame of one height ([constant ReferenceCard.BANNER_TALL]) with its first
##   picture in it, and its words held to their lines - one not painted says so in its frame, a painted one says nothing over it,
##   and what is said over one lies along its foot inside the frame (CONTROL: a strip growing down spills over the words); none
##   opens in place. A painted entry with a word is as tall as one not painted with a paragraph (CONTROL: the same with its
##   frame not held to one height is not). A held line is as tall saying a paragraph as saying two words (CONTROL: one not held is
##   not).
## - A CLICK ON AN ENTRY OPENS ITS EDITOR: on its picture or its name; the wheel over it opens nothing (CONTROL: a left click
##   does).
## - THE EDITOR IS THE PICTURE'S WINDOW: Paint (grayed in a read-only session) and Refine… in its row of buttons, its versions
##   stepped through in the row under it, last; and over them the entry's editor ([ReferenceEditor]) - a button each for a
##   character's turnaround, faces and mouths, its name, the names it is called by and its words. Words written there are in the
##   block and on its entry, which is not built again under the hand; another view picked shows that picture with the same editor;
##   the picture shown changing (begun painting) fills the window again with the editor kept over the new buttons. A beat's
##   Earlier and Later lead its window's row of buttons.
## - BUILT ONLY WHERE IT CHANGED: a list drawn again with nothing changed keeps every entry's card; a picture begun builds its own
##   entry again and no other; what its painter is doing is no change to build, said in place over its entry's picture and in its
##   window; a picture queued says what it waits for, never that it is painted (CONTROL: one painted after nothing waits its
##   turn); Paint the missing counts only what is not being painted, and says so with every missing one painting (CONTROL: none
##   painting, it counts them all).
## - A CHARACTER SAYS HOW IT IS BUILT AND WHAT IT CARRIES, in its editor: words never read say so of both; Read again (grayed
##   in a read-only session) and Stand-in to see its stand-in in 3D lead its window's row of buttons, none in the editor, and
##   3D figure… to open its figure only where the app offers 3D figures ([method FigureLibrary.offered]; CONTROL: offered, it
##   follows Stand-in); a place's editor says nothing of it.
## - REFINE… IN ITS WINDOW ([PictureRefine]): the painted picture's to change it, grayed in a read-only session (CONTROL: one not
##   painted is grayed with nothing to refine).
## - WHAT WAS SENT IS SHOWN WITH IT: a version kept with what its painter was sent reads back its words and pictures in order,
##   each with what it was for, and its window gets What was sent - on, the words sent and a picture each beside Made; off, its
##   own words again (CONTROL: a version kept without it has none, and no toggle).
## - A PICTURE IS DELETED, PRESSED TWICE: Delete in a picture's window, pressed once, deletes nothing (CONTROL); twice, the
##   version shown is gone, its file and what was sent with it, and the one before it is shown. Delete all pictures, pressed
##   twice, leaves no reference painted, its files gone, and grays itself (CONTROL: it is grayed in a read-only session, and with
##   nothing painted).
## - AN EPISODE'S OWN, NEVER THE NOTE'S: on a note that makes episodes it shows the episode up now's ([method
##   References.of_episode]) - none for one with nothing and no history, with Write from the guide and a line saying so (CONTROL:
##   a note of no episodes has no Write from the guide and no padlocks); a new episode shows those of the one it was begun from,
##   each with its padlock, locked, said as carried, and one pressed is unlocked in the episode; a reference added is kept in the
##   episode, never the note's block; Write from the guide asks the episode's maker for the references step alone, made again,
##   an episode with none anywhere given an empty list first; its pictures are painted by the episode's maker's painter
##   (CONTROL: a note's by the picture library's own).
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

	func painter() -> Dictionary:
		return {"agent": "codex", "model": "m", "effort": "low"}


# The card, its editor opened only counted.
class Probe extends ReferenceCard:
	var opened: Array = []

	func _open_editor(id: String, _view := "") -> void:
		opened.append(id)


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
	_check(made.size() == 1 and c._editing_id == String(made[0]["id"]) and c._preview.kept() is ReferenceEditor
		and _touched == 1, "Add reference makes one of the kind picked, opens its editor, and tells the workspace")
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

	# THE EDITOR IS THE PICTURE'S WINDOW
	# (its window standing open already: filled again, never opened over a viewport, which a test out of the tree has not)
	c._ensure_preview()
	c._preview.visible = true
	var card: EntryCard = c._cards["character_a"]
	_check(not card.opens() and card.options.get_child_count() == 0, "no entry opens in place")
	c._open_editor("character_a")
	var editor := c._preview.kept() as ReferenceEditor
	var views: Array = editor.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.toggle_mode)
	var edits: Array = editor.find_children("*", "LineEdit", true, false)
	var words: Array = editor.find_children("*", "TextEdit", true, false)
	var col_kids: Array = c._preview._col.get_children()
	_check(editor != null and editor.get_parent() == c._preview._col and editor.get_index() == c._preview._said.get_index() - 1
		and col_kids.back() == c._preview._steps and col_kids[col_kids.size() - 2] == c._preview._bar
		and views.map(func(b: Button) -> String: return b.text) == ["Turnaround", "Faces", "Mouths"]
		and (views[0] as Button).button_pressed and edits.size() == 2 and (edits[0] as LineEdit).text == "Wren Ash"
		and words.size() == 1 and (words[0] as TextEdit).text == "A short miller.",
		"over the line above its window's buttons, its versions last: a button for each picture, its name, what it is "
			+ "called and its words")
	var paint := _window_button(c, "Paint")
	_check(paint != null and paint.disabled and _window_button(c, "Refine…") != null,
		"Paint is in its bar, grayed in a read-only session, with Refine…")
	_check(c._missing.text == "Paint the missing (6)", "the missing are counted: %s" % c._missing.text)
	var drawn_before: EntryCard = c._cards["character_a"]
	(words[0] as TextEdit).text = "A short miller, flour to the elbows."
	(words[0] as TextEdit).text_changed.emit()
	_check(String(References.entry(c.capture(), "character_a")["text"]) == "A short miller, flour to the elbows."
		and drawn_before.line_label.text == "A short miller, flour to the elbows." and not c._changed()
		and c._cards["character_a"] == drawn_before,
		"words written there are in the block and on its entry, which is not built again under the hand")
	(views[1] as Button).pressed.emit()
	_check(String(c._preview.get_meta("key", "")) == References.key_of("character_a", "faces") and c._preview.kept() == editor
		and (views[1] as Button).button_pressed and not (views[0] as Button).button_pressed,
		"another view picked shows that picture, with the same editor")
	(views[0] as Button).pressed.emit()

	# BUILT ONLY WHERE IT CHANGED
	var kept_cards: Dictionary = c._cards.duplicate()
	c._draw()
	_check(c._cards.keys().all(func(id: String) -> bool: return c._cards[id] == kept_cards.get(id)),
		"a list drawn again with nothing changed keeps every entry's card")
	var turn := References.key_of("character_a", "turnaround")
	var col_before: Control = c._preview._col
	Readied._doing[turn] = TurnaroundPainter.READING
	_check(c._changed(), "a picture begun is a change to build")
	c._draw()
	var begun: EntryCard = c._cards["character_a"]
	_check(begun != kept_cards["character_a"] and c._cards["beat_a"] == kept_cards["beat_a"],
		"a picture begun builds its own entry again, and no other")
	_check(c._preview._col != col_before and c._preview.kept() == editor and editor.get_parent() == c._preview._col
		and editor.get_index() == c._preview._said.get_index() - 1 and c._preview._col.get_children().back() == c._preview._steps
		and c._preview._bar.get_index() == c._preview._steps.get_index() - 1,
		"the picture shown changing fills its window again, the editor kept over the new buttons")
	Readied._doing[turn] = "painting the turnaround"
	_check(not c._changed(), "what its painter is doing is no change to build")
	c._live()
	var over: Label = c._status["character_a"]
	_check(over.text == "Making its turnaround ready: painting the turnaround" and over.visible
		and c._preview._said.text == "Making its turnaround ready: painting the turnaround",
		"...it is said in place, over its entry's picture and in its window: %s, %s" % [over.text, c._preview._said.text])
	_check(c._missing.text == "Paint the missing (5)", "Paint the missing counts only what is not being painted: %s"
		% c._missing.text)
	for pics: Variant in c._all_pictures().values():
		for pic: Variant in pics:
			Readied._doing[String((pic as Dictionary)["key"])] = "painting"
	c._header()
	_check(c._missing.text == "Paint the missing"
		and c._missing.tooltip_text.begins_with("Every missing picture is being painted"),
		"with every missing one painting it counts none, and says why: %s" % c._missing.tooltip_text)
	Readied._doing.clear()
	c._draw()
	_check(c._missing.text == "Paint the missing (6)", "CONTROL: none painting, it counts them all: %s" % c._missing.text)
	var faces_key := References.key_of("character_a", "faces")
	Illustrations._queue.append({"key": faces_key, "after": [turn]})
	c._draw()
	var waits: String = (c._status["character_a"] as Label).text
	_check(waits == "Faces: waits for its turnaround", "a picture queued says what it waits for, never that it is painted: %s"
		% waits)
	Illustrations._queue.append({"key": turn, "after": []})
	c._draw()
	var turn_waits: String = (c._status["character_a"] as Label).text
	_check(turn_waits == "Turnaround: waiting its turn to be painted" and c._said_of(faces_key) == "Waits for its turnaround",
		"CONTROL: one painted after nothing waits its turn, and its window says the same of the one after it: %s, %s"
			% [turn_waits, c._said_of(faces_key)])
	Illustrations._queue.clear()
	c._draw()

	# A CHARACTER SAYS WHAT IT CARRIES
	var carries: Array = editor._col.get_children().filter(_says_carries)
	var lines: Array = carries[0].get_children().filter(func(n: Node) -> bool: return n is Label) if carries.size() == 1 else []
	_check(carries.size() == 1 and lines.size() == 2 and (lines[0] as Label).text.begins_with("Build: not read")
		and (lines[1] as Label).text.contains("not read"),
		"a character's editor says its words were never read for how it is built or what it carries")
	var buttons: Array = c._preview._bar.get_children().slice(0, 3)
	var named := func(list: Array) -> Array: return list.map(func(b: Node) -> String: return (b as Button).text)
	_check(not FigureLibrary.offered() and (buttons[0] as Button).disabled and (buttons[1] as Button).text == "Stand-in"
		and not named.call(c._preview._bar.get_children()).has("3D figure…")
		and editor.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.toggle_mode),
		"Read again (grayed in a read-only session) and Stand-in lead its window's row of buttons, none in the editor, and no "
			+ "3D figure… where the app does not offer 3D figures: %s" % [named.call(buttons)])
	FigureLibrary.offered_for_test = true
	c._open_editor("beat_a")
	c._open_editor("character_a")
	var offered: Array = named.call(c._preview._bar.get_children().slice(0, 3))
	_check(offered == ["Read again", "Stand-in", "3D figure…"],
		"CONTROL: where the app offers them, 3D figure… follows Stand-in: %s" % [offered])
	FigureLibrary.offered_for_test = null
	c._open_editor("beat_a")
	var moves: Array = c._preview._bar.get_children().slice(0, 2).map(func(b: Button) -> String: return b.text)
	_check(moves == ["Earlier", "Later"] and c._preview._kept_buttons.size() == 2,
		"a beat's Earlier and Later lead its window's row of buttons, the character's let go: %s" % [moves])
	c._add("place")
	_check((c._preview.kept() as ReferenceEditor)._col.get_children().filter(_says_carries).is_empty(),
		"a place's editor says nothing of it")
	c._remove(c._editing_id)
	_check(c._editing_id.is_empty() and c._preview.kept() == null and not c._preview.visible,
		"one removed closes its editor")

	# EVERY ENTRY IS THE SAME SIZE
	var scratch := DirAccess.create_temp("ghost-reference-card-check")
	var png := scratch.get_current_dir().path_join("turnaround.png")
	Image.create(8, 8, false, Image.FORMAT_RGBA8).save_png(png)
	Illustrations.use_for_test({"index": {References.key_of("character_a", "turnaround"): {"versions": [{"file": png}]}}}, true)
	var probe := Probe.new()
	probe._workspace = self
	var long_words := "A huge, blocky silhouette, heavy-browed, with stone skin drawn as cracks and fissures. ".repeat(4)
	probe.apply(References.edited(References.edited(c.capture(), "character_a", "text", "Short."), "beat_a", "text",
		long_words))
	probe._small.settle()
	probe._fill_thumbs()
	var entry_a: EntryCard = probe._cards["character_a"]
	var col_a: Node = entry_a.get_child(0)
	var frame: Node = col_a.get_child(1)
	var pic_a: TextureRect = frame.get_child(0) if frame.get_child_count() > 0 else null
	_check(frame is Panel and is_equal_approx((frame as Control).custom_minimum_size.y, ReferenceCard.BANNER_TALL)
		and pic_a != null and pic_a.texture != null and col_a.get_child(2) == entry_a.line_label
		and not (probe._status["character_a"] as Label).visible,
		"a painted entry's picture is in a frame of one height under its name, its words under it, nothing said over it")
	var bare_entry: EntryCard = probe._cards["beat_a"]
	var bare_frame: Node = bare_entry.get_child(0).get_child(1)
	_check(bare_frame is Panel and (bare_frame.get_child(0) as TextureRect).texture == null
		and (probe._status["beat_a"] as Label).text == "Not painted yet" and (probe._status["beat_a"] as Label).visible,
		"one not painted has the same frame, saying so")
	# (each sized to its words, measured from the frame's foot: before a frame, nothing is laid out against the frame's size)
	var lone := probe._banner(References.entry(probe._shown(), "character_a"),
		probe._pictures(References.entry(probe._shown(), "character_a")))
	var foot: Label = lone.get_child(1)
	foot.text = "Being painted: mouths"
	foot.visible = true
	foot.reset_size()
	var spill := Label.new()
	spill.text = foot.text
	spill.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	spill.reset_size()
	_check(is_equal_approx(foot.anchor_top, 1.0) and is_equal_approx(foot.anchor_bottom, 1.0) and foot.offset_bottom <= 0.5
		and foot.offset_top < -1.0, "what is said over a painted picture lies along its foot, inside its frame (%.0f to %.0f)"
			% [foot.offset_top, foot.offset_bottom])
	_check(spill.offset_bottom > 1.0, "CONTROL: a strip anchored there growing down spills over the words under it (%.0f to %.0f)"
		% [spill.offset_top, spill.offset_bottom])
	spill.free()
	lone.free()
	_check(entry_a.line_label.max_lines_visible == ReferenceCard.LINE_LINES
		and bare_entry.line_label.max_lines_visible == ReferenceCard.LINE_LINES,
		"every entry's words are held to their lines")
	# in the tree, as the panel's are, each measured fresh (the combined size is held until a frame)
	# (each measured again once in the tree at a width: what is measured as it enters is held until a frame)
	for e: EntryCard in [entry_a, bare_entry]:
		e.get_parent().remove_child(e)
		root.add_child(e)
		e.line_label.size.x = 300.0
		e.line_label.update_minimum_size()
	_check(is_equal_approx(entry_a.get_combined_minimum_size().y, bare_entry.get_combined_minimum_size().y),
		"a painted entry with a word is as tall as one not painted with a paragraph (%.0f, %.0f)"
			% [entry_a.get_combined_minimum_size().y, bare_entry.get_combined_minimum_size().y])
	var loose: EntryCard = probe._entry(References.entry(probe._shown(), "beat_a"), 1)
	(loose.get_child(0).get_child(1) as Control).custom_minimum_size.y = 0.0
	root.add_child(loose)
	_check(loose.get_combined_minimum_size().y < entry_a.get_combined_minimum_size().y - 1.0,
		"CONTROL: the same with its frame not held to one height is not (%.0f)" % loose.get_combined_minimum_size().y)
	for e: EntryCard in [entry_a, bare_entry, loose]:
		root.remove_child(e)
		e.free()
	probe._cards.clear()
	# (a held line's own height)
	var tall := func(l: Label, line_words: String) -> float:
		l.size.x = 300.0
		l.text = line_words
		return maxf(l.get_minimum_size().y, l.custom_minimum_size.y)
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

	# A CLICK ON AN ENTRY SELECTS IT, THE NEXT OPENS ITS EDITOR
	probe._draw()
	var place_entry: EntryCard = probe._cards["character_a"]
	var place_frame: Control = place_entry.get_child(0).get_child(1)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	place_frame.gui_input.emit(wheel)
	_check(probe.opened.is_empty(), "the wheel over an entry's picture opens nothing")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	place_frame.gui_input.emit(click)
	_check(probe.opened.is_empty() and place_entry.selected, "a left click on its picture selects it, opening nothing")
	place_entry._head.gui_input.emit(click)
	_check(probe.opened == ["character_a"], "CONTROL: the next, on its name, opens its editor")
	probe.free()

	# REFINE… IN ITS WINDOW
	var ref_card := ReferenceCard.new()
	ref_card.apply(c.capture())
	ref_card._ensure_preview()
	ref_card._preview.visible = true
	ref_card._open_editor("character_a")
	var refine := _window_button(ref_card, "Refine…")
	_check(refine != null and refine.tooltip_text.begins_with("Have the painter") and refine.disabled,
		"the painted picture's window has Refine… to change it, grayed in a read-only session")
	ref_card._open_editor("character_a", "faces")
	refine = _window_button(ref_card, "Refine…")
	_check(refine != null and refine.tooltip_text.begins_with("Nothing painted") and refine.disabled,
		"CONTROL: one not painted is grayed with nothing to refine")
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
	del_card._draw()
	del_card._open_editor("character_a")
	var del := _window_button(del_card, "Delete")
	_check(del != null and del.visible and not del.disabled and not del_card._delete_all.disabled,
		"a painted picture's window has Delete, and Delete all pictures is pressable")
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
	var juno: Dictionary = ep_card._pictures(References.entry(ep_card._shown(), "character_j"))[0]
	_check(ep_card._job(juno).get("painter") == {"agent": "codex", "model": "m", "effort": "low"},
		"an episode's picture is painted by its maker's painter: %s" % [ep_card._job(juno).get("painter")])
	_check(not c._job(juno).has("painter"), "CONTROL: a note's, by the picture library's own")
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


## The button reading [param text] in the bar of [param c]'s picture window, else null.
func _window_button(c: ReferenceCard, text: String) -> Button:
	var bar: Control = c._preview._bar if c._preview != null else null
	var found: Array = bar.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.text == text) if bar != null else []
	return found[0] if not found.is_empty() else null


## The workspace's word that the note changed.
func touch() -> void:
	_touched += 1


func _entries(c: ReferenceCard) -> Array:
	return c._list.get_children().filter(func(n: Node) -> bool: return n is EntryCard and not n.is_queued_for_deletion())


func _headings(c: ReferenceCard) -> Array:
	return c._list.get_children().filter(func(n: Node) -> bool: return n is Label and not n.is_queued_for_deletion()) \
		.map(func(l: Label) -> String: return l.text)


## Whether [param n] is a character's column of how it is built and what it carries.
func _says_carries(n: Node) -> bool:
	return n is VBoxContainer and n.get_children().any(func(l: Node) -> bool:
		return l is Label and (l as Label).text.begins_with("Carries:"))


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)

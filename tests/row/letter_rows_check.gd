extends SceneTree

## Does the Letter format hold together without an agent or TeX: its row, what the drawer is told, what is kept, and what its rows
## hand the reading ([LetterRows], its sketches' step [SketchStep] and [Sketches], [LetterRows.Walk]; next/letter.md)?
##
## - the row: a Letter is one of the Format card's formats: offered on a reading and not to a song alone (control), its own rows
##   named by path; its pictures' look is a block of the note's (`illustrations:`) that comes with the Format.
## - what the drawer is told ([constant LetterRows.SKETCHER]): the prompt renders whole, names each id a point needs, and on a
##   second try says what the last drawing lacked or why it could not be read (control: a first try says neither).
## - what lands: the SVG is taken out of an answer however wrapped (none from an answer with none, control); missing ids are
##   found.
## - what is kept (under a scratch root): a sketch not drawn is missing, one drawn from its words ready, the same sketch pointed
##   at a new part stale; the ink is ready with nothing to lay out, missing before it is laid out, ready for its drawings, stale
##   for others.
## - what the rows hand the reading (on the first frame: they name the Director): built for a note shown as a letter (none for a
##   tablet or a letter on a song alone: controls); their block round trips without a hand (the hand is the Format card's
##   Handwriting; Random is drawn from the note's number; an unknown one is Kalam: control); the Format card's one block holds the
##   format, the hand and the rows' keys; the walk reads the letter as [method LetterScript.speakable] does, with no title
##   announced.
## - what is on the desk is chosen: with nothing chosen the desk is what its number drew, an entry on the Props card for each
##   thing on it after the desk itself ([DeskMake]) and the rest offered on the Dex ([DeskProps]); another number keeps them
##   (control: that number's own desk is another) and is the desk's alone, the letter said the same at either (control: the hand
##   seeded by the number otherwise); a thing added from the Dex and one taken off by its × are kept in the block, carried by the
##   document and round trip through the frontmatter (an empty desk too; unknown things are dropped). Its light is no row of the
##   Format card's: a `mood` in the block is dropped, the Environment card's. The index cards' text box shows with the cards
##   ticked and hides without them (control), is kept in the block and carried to the desk.
## - the desk's candles are its light's: with the Environment's light candlelight, the desk lists the candles that light draws on
##   it, on the Props card and among what throws light for the Environment card (control: in the number's own light, none).
## - the steps the note's other cards add (the YouTube card's tags): the rows hand the reading how it goes out, so the Pipeline
##   card lists them under the Ink in the YouTube section only while the box is ticked (control: clear, no row). Generate makes it
##   once the sketches are drawn, here refused read-only and said on its row; a job landed gives ✓ and replaces the note's tags;
##   Stop stops one.
## - a note opened again keeps its format: the format is the Director's format, set from the block, and the old Format card
##   leaving after the new one applied the note leaves it a letter (control: a reset without the block is full frame).
##
##   godot --headless --path . --script tests/row/letter_rows_check.gd

## What the Letter's drawer is told ([constant LetterRows.SKETCHER]): named here, as the rows name the Director, which this
## script has no autoload for until its first frame.
const SKETCHER := "letter/sketcher"
const LETTER := """Dear Friend,

<!-- sketch: a cross and a dot on one line -->

A cross, and a dot.

<!-- point: sketch, the dot --> *That one is me.*

Yours,
"""

var _fails: Array = []
var _scratch := ""


func _init() -> void:
	_scratch = OS.get_user_data_dir().path_join("letter_rows_check")
	Files.remove_tree(_scratch)
	Sketches.root = _scratch
	_row()
	_prompt()
	_landing()
	_kept()
	process_frame.connect(_card, CONNECT_ONE_SHOT)


func _check(ok: bool, msg: String) -> void:
	print(("   ok   " if ok else "   FAIL ") + msg)
	if not ok:
		_fails.append(msg)


func _row() -> void:
	print("-- the row")
	_check(not Components.REGISTRY.has("letter") and Format.pickable().has("letter") and Format.mode_of("letter").is_empty()
		and (Components.WORKSPACES["reading"]["hosts"] as Array).has("format"),
		"a Letter is a format of the Format, which the reading shows - no component of its own, no mode")
	_check(Format.offered(["audio", "reading"]).has("letter") and not Format.offered(["audio"]).has("letter"),
		"offered on a reading, not to a song alone (the control)")
	# (not loaded here: the rows name the Director, and this runs before the autoloads are up)
	_check(ResourceLoader.exists(String(Format.REGISTRY["letter"]["card"]))
		and String(Format.REGISTRY["letter"]["card"]).ends_with("letter_rows.gd"),
		"its own rows are named by path")
	_check(Components.blocks_of("format").has("illustrations")
		and Components.with_parts(Components.attached_of({"voice": {}, "format": {"use": "letter"}})).has("illustrations"),
		"its pictures' look is kept in the note (`illustrations:`), with the Format")


func _prompt() -> void:
	print("-- what the drawer is told")
	var sketch: Dictionary = LetterScript.sketches(LETTER)[0]
	Rules.missing.clear()
	var p := Sketches.prompt(SKETCHER, sketch)
	var all := String(p["system"]) + String(p["prompt"])
	_check(Rules.missing.is_empty() and not all.contains("{{") and all.contains("id=\"the-dot\"")
		and all.contains("A cross, and a dot.") and all.contains("a cross and a dot on one line"),
		"the prompt renders whole, with the id the point needs and what is said as it is drawn")
	_check(not all.contains("had no element") and not all.contains("could not be read"), "a first try is told of no fault")
	var again := Sketches.prompt(SKETCHER, sketch, PackedStringArray(["the-dot"]), "a path could not be read")
	_check(Rules.missing.is_empty()
		and String(again["prompt"]).contains("had no element with these ids, and each one must be there: the-dot")
		and String(again["prompt"]).contains("could not be read: a path could not be read"),
		"a second try is told what the last drawing lacked and why it could not be read")


func _landing() -> void:
	print("-- what lands")
	var svg := "<svg viewBox=\"0 0 360 40\"><circle id=\"the-dot\" cx=\"300\" cy=\"20\" r=\"4\"/></svg>"
	_check(Sketches.svg_of("Here it is:\n```svg\n%s\n```\nDone." % svg) == svg
		and Sketches.svg_of("I could not draw that.").is_empty(),
		"the SVG is taken out of an answer however it is wrapped, none from an answer with none")
	_check(Sketches.lacking(svg, ["the-dot", "the-cross"]) == PackedStringArray(["the-cross"]),
		"the ids a drawing lacks are found, and the ones it has are not")


func _kept() -> void:
	print("-- what is kept")
	var store := Sketches.new("user://notes/letter check.md")
	_check(store.dir.begins_with(ProjectSettings.globalize_path(_scratch)) and store.dir.get_file().begins_with("letter-check-"),
		"a note's sketches are kept in a folder of its own, named after it")
	var sketch: Dictionary = LetterScript.sketches(LETTER)[0]
	_check(store.state(sketch) == "missing", "a sketch not drawn is missing")
	var svg := "<svg viewBox=\"0 0 360 40\"><circle id=\"the-dot\" cx=\"300\" cy=\"20\" r=\"4\"/></svg>"
	_check(store._write(store._file(String(sketch["key"])), {"svg": svg, "prompt": sketch["prompt"],
		"parts": sketch["parts"], "from": Sketches.fingerprint(sketch)}).is_empty(), "a drawing is written")
	_check(store.state(sketch) == "ready" and store.svgs([sketch]).get(String(sketch["key"])) == svg,
		"one drawn from its words is ready, and handed on")
	var moved := sketch.duplicate(true)
	moved["parts"] = ["the-dot", "the-cross"]
	_check(store.state(moved) == "stale", "the same sketch pointed at a new part is stale")
	_check(store.ink_state([]) == "ready", "the ink is ready with nothing to lay out")
	var items := LetterScript.items(LETTER, store.svgs([sketch]))
	_check(items.size() == 1 and store.ink_state(items) == "missing", "and missing before it is laid out")
	store._write(store.dir.path_join("ink.json"), {"items": [], "from": Sketches.ink_from(items)})
	var other := [{"id": "pzzz", "tex": "<svg/>", "mode": "figure"}]
	_check(store.ink_state(items) == "ready" and store.ink_state(other) == "stale",
		"ready for the drawings it was made from, stale for others")


func _card() -> void:
	print("-- what the rows hand the reading")
	# (by path: the panels' card list names the UI, which compiles only once the autoloads are up)
	_check((load("res://src/ui/note_cards.gd").get("KEYS") as Array).has("format")
		and not (load("res://src/ui/note_cards.gd").get("KEYS") as Array).has("letter"),
			"every panel builds the Format card, and no Letter card")
	var director: Node = root.get_node("Director")
	director.reset_show()
	var format_card: GDScript = load("res://src/show/format_card.gd")
	var as_letter: Control = format_card.new({"reading": true, "blocks": {"format": {"use": "letter"}}})
	var as_tablet: Control = format_card.new({"reading": true, "blocks": {"format": {"use": "tablet"}}})
	var on_song: Control = format_card.new({"reading": false, "blocks": {"format": {"use": "letter", "seed": 9}}})
	var rows: Control = as_letter.call("own")
	_check(rows != null and String(rows.get_script().resource_path).ends_with("letter_rows.gd")
		and as_tablet.call("own") == null and on_song.call("own") == null,
		"the Format card builds the Letter's rows for a letter - none for a tablet, nor for a letter on a song alone (the controls)")
	on_song.call("apply", {"use": "letter", "seed": 9})
	_check(on_song.call("capture") == {"use": "letter", "seed": 9} and director.format == "full",
		"a letter on a song alone is kept as it was, and not shown")
	var script: GDScript = load("res://src/row/letter_rows.gd")
	var card: Control = script.call("for_note", {})
	card.apply({"seed": 42, "hand": "patrick", "writer": "claude", "writer_model": "m", "writer_effort": ""})
	var block: Dictionary = card.capture()
	director.set_hand("caveat")
	_check(int(_desk_of(block)["seed"]) == 42 and String(block["writer_model"]) == "m" and not block.has("hand")
		and String((card.call("document") as Dictionary)["hand"]) == "caveat",
		"its block round trips without a hand: the document carries the Format card's Handwriting")
	director.set_hand("random")
	var drawn := String((card.call("document") as Dictionary)["hand"])
	_check(Handwriting.HANDS.has(drawn) and String((card.call("document") as Dictionary)["hand"]) == drawn,
		"Random is drawn from the note's own number, the same each time (%s)" % drawn)
	director.set("hand", "comic")
	_check(String((card.call("document") as Dictionary)["hand"]) == Handwriting.DEFAULT,
		"a hand it does not know is Kalam (the control)")
	director.set_hand("caveat")
	director.set_format("letter")
	as_letter.call("apply", {"use": "letter", "hand": "caveat", "seed": 7, "mood": "dusk"})
	var whole: Dictionary = as_letter.call("capture")
	_check(String(whole["use"]) == "letter" and String(whole["hand"]) == "caveat"
		and int(((whole.get("parts", {}) as Dictionary).get("desk_look", {}) as Dictionary).get("seed", 0)) == 7
		and not whole.has("mood") and not whole.has("camera") and not whole.has("scene_hold"),
		"the Format card's one block holds the format, the hand and the desk's rows (under its parts) - and nothing the letter does not use (its light is the Environment's)")
	# the hand back to the default the walk is compared against (the Format card's own, which the walk follows)
	director.set_hand(Handwriting.DEFAULT)
	card.apply({})
	_check(int(_rows(card).call("desk_seed")) == 1, "without a note, its desk is the first")
	var walk: TextWalk = load("res://src/row/letter_rows.gd").Walk.new(card)
	var read: Dictionary = walk.spoken(LETTER, "A Title")
	_check(String(read["title"]).is_empty() and String(read["body"]) == LetterScript.speakable(LETTER, 1),
		"the walk reads the letter as the letter's own format does, with no title announced")
	for c in [card, as_letter, as_tablet, on_song]:
		(c as Node).free()
	director.reset_show()
	_desk()
	_steps()
	_reopened()
	_finish()


## The Letter's desk rows ([DeskRows]).
func _rows(card: Object) -> Object:
	return card.get("_desk")


## What [param block] (the Letter's rows' own, built alone) keeps of the desk: its generic rows' `desk_look` ([DeskLookPart]).
static func _desk_of(block: Dictionary) -> Dictionary:
	return (block.get("parts", {}) as Dictionary).get("desk_look", {})


## What is on the desk, chosen on the rows: what the number drew until anything on the desk changes, then kept.
func _desk() -> void:
	_candles()
	print("-- what is on the desk, chosen")
	var script: GDScript = load("res://src/row/letter_rows.gd")
	var card: Control = script.call("for_note", {})
	# in the tree, as it is on a panel: a Range out of it never says its value changed
	root.add_child(card)
	card.apply({"seed": 42})
	var drawn := DeskLook.kinds(DeskLook.of(42))
	var props: PropSection = _rows(card).call("props")
	# (the desk itself first, which stays; then each thing on it)
	var things: Array = props.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]) != DeskProps.DESK)
	var listed: Array = things.map(func(r: Dictionary) -> String: return String(r["key"]))
	# (the desk's own things: the library's props are offered beside them, on a shelf of their own)
	var offered: Array = props.offers().filter(func(o: Dictionary) -> bool: return String(o["shelf"]) == "desk_things") \
		.map(func(o: Dictionary) -> String: return String(o["key"]))
	var rest := DeskLook.THINGS.keys().filter(func(k: String) -> bool: return not k in drawn)
	_check(_rows(card).call("desk_things") == drawn and not _desk_of(card.capture()).has("things") and listed == drawn
		and offered == rest
		and things.all(func(r: Dictionary) -> bool: return r.has("remove_tip")) and not props.adds().is_empty()
		and String((props.rows()[0] as Dictionary)["key"]) == DeskProps.DESK,
		"with nothing chosen the desk is what its number drew, an entry each on the Props card, its × taking it off, the rest offered on the Dex (%s)" % ", ".join(drawn))
	# another number, whose own desk is not this one's
	var other := 43
	while DeskLook.kinds(DeskLook.of(other)) == drawn:
		other += 1
	_rows(card).call("set_seed", other)
	var block: Dictionary = _desk_of(card.capture())
	_check(int(block["seed"]) == other and block.get("things") == drawn and not block.has("mood"),
		"another number keeps what was on the desk - the control, that number's own desk, is another (%s)"
		% ", ".join(DeskLook.kinds(DeskLook.of(other))))
	# the number is the desk's alone: the words written and said as they were
	var long := LETTER + "\n" \
		+ "I keep the tag by the lamp, where I can see it while I write to you about the days we had. ".repeat(6) + "\n"
	var walk: TextWalk = load("res://src/row/letter_rows.gd").Walk.new(card)
	var at_other: String = walk.spoken(long, "")["body"]
	_rows(card).call("set_seed", 777)
	var doc_now: Dictionary = card.call("document")
	_check(int(doc_now["desk"]) == 777 and int(doc_now["seed"]) == int(card.call("hand_seed"))
		and String(walk.spoken(long, "")["body"]) == at_other and LetterScript.speakable(long, 777)
			!= LetterScript.speakable(long, other),
		"the number is the desk's alone: the document's hand is the note's own, and the letter is said the same at either desk - the control, the hand seeded by the number, is said otherwise")
	var gone := String(drawn[0])
	props.remove(gone)
	_check(not (_desk_of(card.capture())["things"] as Array).has(gone) and props.offers().any(func(o: Dictionary) -> bool: return String(o["key"]) == gone),
		"a thing's × takes it off the desk, and the Dex offers it again")
	props.add("dog_tag")
	block = _desk_of(card.capture())
	var doc: Dictionary = card.call("document")
	_check((block["things"] as Array).has("dog_tag") and doc["things"] == block["things"] and not doc.has("mood"),
		"a thing added from the Dex is kept in the block, and the document a render reads carries it")
	# the block as the note keeps it: written and read back
	var again: Control = script.call("for_note", {})
	again.apply(MiniYaml.parse(MiniYaml.emit({"letter": card.capture()}))["data"]["letter"])
	var none: Control = script.call("for_note", {})
	none.apply(MiniYaml.parse(MiniYaml.emit({"letter": {"seed": other, "things": []}}))["data"]["letter"])
	var odd: Control = script.call("for_note", {})
	odd.apply({"seed": other, "things": ["mug", "a spaceship"], "mood": "dusk"})
	_check(_rows(again).call("desk_things") == block["things"]
		and (_rows(none).call("desk_things") as Array).is_empty() and _rows(odd).call("desk_things") == ["mug"]
		and not odd.capture().has("mood"),
		"the block round trips through the note's frontmatter, an empty desk too; a thing it does not know is dropped, and a light too")
	# what is written on the index cards (the Format card's generic rows: built alone, the rows' own)
	var address := "Send letters to:\nRyan Brooks\n1500 Southwest Chandler Avenue\nBend, OR 97702"
	(_rows(card).call("parts") as PartRows).put("desk_look", "card_text", address)
	var whole: Dictionary = card.capture()
	block = _desk_of(whole)
	doc = card.call("document")
	var picks := DeskLook.picks_of(doc)
	var back: Dictionary = MiniYaml.parse(MiniYaml.emit({"letter": whole}))["data"]["letter"]
	var reread: Control = script.call("for_note", {})
	reread.apply(back)
	_check(String(block["card_text"]) == address and String(doc["card_text"]) == address
		and String(picks.get("card_text", "")) == address and String(picks.get("hand", "")) == String(doc["hand"])
		and String(_desk_of(reread.capture())["card_text"]) == address and String(_rows(reread).call("card_text")) == address,
		"what is written on the index cards is kept in the block, carried by the document to the desk with the letter's hand, and round trips through the frontmatter, its lines and all")
	for c in [card, again, none, odd, reread]:
		(c as Node).free()


func _candles() -> void:
	print("-- the candles the desk's light sets on it")
	var lit_kinds := DeskLook.THINGS.keys().filter(func(k: String) -> bool:
		return bool((DeskLook.THINGS[k] as Dictionary).get("lit", false)))
	var n := 1
	while n < 200 and DeskLook.kinds(DeskLook.of(n)).any(func(k: String) -> bool: return k in lit_kinds):
		n += 1
	var rows := DeskRows.new(func() -> int: return n)
	var own := rows.desk_things()
	rows.environment = func() -> Variant: return {"elements": [{"kind": "light", "preset": "candlelight"}]}
	var lit_now := rows.desk_things().filter(func(k: String) -> bool: return k in lit_kinds)
	var named: Array = rows.props().lit().map(func(l: Dictionary) -> String: return String(l["key"]))
	_check(not lit_now.is_empty() and lit_now.all(func(k: String) -> bool: return named.has(k))
		and lit_now == DeskLook.kinds(DeskLook.of(n, {"mood": "candlelight"})).filter(func(k: String) -> bool:
			return k in lit_kinds)
		and not own.any(func(k: String) -> bool: return k in lit_kinds),
		"in candlelight the desk lists its candles, on the Props card and as lit (control: its own light, none): %s / %s"
			% [str(lit_now), str(own)])

func _steps() -> void:
	print("-- the steps the note's other cards add")
	var note_upload = load("res://src/reading/note_upload.gd")
	var keep: String = note_upload.root
	note_upload.root = _scratch.path_join("readings")
	# the note, read by a panel built by hand (its _ready would start the voice host)
	var ed = load("res://src/reading/reading_panel.gd").new()
	ed.workspace = "reading"
	ed._build_panel()
	ed._doc._sync = false
	ed._doc._fields = {"title": "A Letter", "tags": "letters"}
	ed.note_path = _scratch.path_join("notes/A Letter.md")
	ed._text.text = LETTER
	var card = load("res://src/row/letter_rows.gd").for_note({"workspace": ed})
	ed._add_block(card)
	ed._attach("youtube")
	var up = ed._note_upload
	var pipe = ed.pipeline()
	var step = ed._youtube.episode_steps()[0]
	_check(up != null and ed.episode_feed() == up.feed(), "the note is its own episode")
	_tick_steps(card, up, pipe)
	_check(pipe.row(step.key).is_empty() and step.shown == null, "control: with the box clear, no row")
	_check(not pipe.row("ink").is_empty() and not pipe.names().is_empty(),
		"the letter's own rows are on the Pipeline card: a sketch's, and the ink")
	ed._youtube._write_tags.button_pressed = true
	_tick_steps(card, up, pipe)
	var feed = up.feed()
	_check(step.shown == feed and not pipe.row(step.key, "Upload").is_empty() and pipe.row(step.key, "Letter").is_empty(),
		"ticked: its row is the YouTube section's, the note its episode, never the Letter's")
	var names: Array = pipe.names()
	_check(names.find("Ink") < names.find("Tags"), "the words' own steps stand above what is made from them (%s)" % str(names))
	ed._youtube._refresh_tags()
	var line: String = ed._youtube._tags_note.text
	_check(line.contains("Tags row in the Pipeline") and line.ends_with("and so does Generate, or an export that goes up."),
		"the YouTube card says where the row is and what makes it (%s)" % line)
	# Generate: the sketches first, then the note's tags
	card._step.sketches._jobs["held"] = {"id": "text-letter-format-check-sketch", "sketch": {}, "tries": 1}
	pipe.generate()
	_tick_steps(card, up, pipe)
	_check(step.state(feed) == "missing" and pipe._generate.disabled and not pipe._stop.disabled,
		"while a sketch is drawn, the tags wait for it (%s)" % step.state(feed))
	card._step.sketches._jobs.erase("held")
	_tick_steps(card, up, pipe)
	var r: Dictionary = pipe.row(step.key)
	_check(step.state(feed) == "failed" and (r["text"] as Label).text.contains("read-only"),
		"then Generate starts the tags - here refused, read-only, and said on its row (%s)" % (r["text"] as Label).text)
	# a job landed: its ✓, and the note's tags replaced
	step._errors.clear()
	AgentJobs._ended["text-letter-card-check"] = {"ok": true, "text": "{\"tags\": [\"handwriting\", \"a cross\", \"a dot\"]}"}
	step._jobs[feed.folder()] = {"id": "text-letter-card-check", "feed": feed, "stamp": feed.stamp()}
	_check(pipe.busy(), "while its job runs, Generate waits")
	_tick_steps(card, up, pipe)
	r = pipe.row(step.key)
	_check((r["glyph"] as Label).text == "✓" and (r["text"] as Label).text == "3 tags: handwriting, a cross, a dot"
		and ed._doc.field("tags") == "handwriting, a cross, a dot",
		"landed: its ✓, and the note's tags replaced (%s)" % (r["text"] as Label).text)
	# Stop stops a job writing them
	step._jobs[feed.folder()] = {"id": "text-letter-card-check-2", "feed": feed, "stamp": feed.stamp()}
	pipe._stop.pressed.emit()
	_check(not step.busy(feed) and not pipe.busy(), "Stop stops the tags being written")
	card.free()
	ed.free()
	note_upload.root = keep


## A note opened again keeps its format: the old panel's Format card leaves the tree after the new one has applied the note.
func _reopened() -> void:
	print("-- a note opened again keeps its format")
	var director: Node = root.get_node("Director")
	var format_card: GDScript = load("res://src/show/format_card.gd")
	var made: Array = []
	for _k in 2:
		var ed = load("res://src/reading/reading_panel.gd").new()
		ed.workspace = "reading"
		ed._build_panel()
		ed._doc._sync = false
		made.append([ed, format_card.new({"reading": true, "workspace": ed, "blocks": {"format": {"use": "letter"}}})])
	var old: Node = made[0][1]
	var new: Node = made[1][1]
	director.reset_show()
	root.add_child(old)
	old.call("apply", {"use": "letter"})
	var shown: bool = director.resolved_format() == "letter"
	# opened again: the new card comes up and applies the note, and the old one, only queued to be freed, leaves after it
	director.reset_show()
	var bare: String = director.resolved_format()
	root.add_child(new)
	new.call("apply", {"use": "letter"})
	root.remove_child(old)
	var kept: String = director.resolved_format()
	root.remove_child(new)
	_check(shown and kept == "letter" and director.resolved_format() == "letter" and String(director.format_override).is_empty()
		and bare == "full",
		"the old card leaving after the new one has applied the note leaves it a letter (%s), and nothing is pinned - the control, a reset without the block, is %s"
		% [kept, bare])
	for m in made:
		(m[1] as Node).free()
		(m[0] as Node).free()
	director.reset_show()


## A refresh of the note and the rows, as their _process makes one.
func _tick_steps(card: Object, up: Object, pipe: Object) -> void:
	card._step._seen = card._body()
	card._step.listed = LetterScript.sketches(card._step._seen)
	up.refresh()
	pipe.refresh()


func _finish() -> void:
	Files.remove_tree(_scratch)
	Sketches.root = Sketches.ROOT
	if _fails.is_empty():
		print("letter_rows_check: ALL OK")
		quit(0)
	else:
		print("letter_rows_check: %d FAILURE(S)" % _fails.size())
		for f in _fails:
			print("   ", f)
		quit(1)

extends VBoxContainer
class_name ReferenceCard

## ReferenceCard - the Reference card ([References]; next/animation_study.md): what a note's episodes are planned from and its
## agents come back to - the story's beats as storyboard panels, its characters as model sheets, its places, and anything else
## added - each an entry ([EntryCard]) with words and painted pictures, listed under its kind's heading.
##
## + Add reference… makes one of a kind, opened. Opened, an entry's name and words are written there, a beat moves up or down
## the story, and each of its pictures is painted, painted again or stepped between its versions by the picture library
## ([Illustrations]: the note's painter and look), a beat's panel drawing whoever and wherever it names as their sheets do. A
## click on a picture shows it whole ([PictureWindow]). Paint the missing paints every picture with none yet. × takes an entry
## away; its pictures stay in the library.
##
## It keeps the note's `references:` block ([constant KEY]), handed to the reading's document and to a show that plays as it
## changes; whatever runs agents reads it through [References], never this card.

const KEY := References.KEY
## How often it looks at what is being painted (seconds).
const LOOK_EVERY := 0.5
## How big a picture is shown on an entry, and on its own row.
const THUMB := 56
const ROW_THUMB := 120

var _workspace: Object = null
var _block := {}
var _list: VBoxContainer
var _missing: Button
var _open := {}              # ids of the entries opened
var _cards := {}             # id -> its EntryCard, as drawn
var _thumbs := {}
var _preview: PictureWindow = null
var _look := 0.0
var _drawn := ""             # what the list was drawn from: the block, the library's revision and every picture's state


## The card for a note's panel. From [param ctx]: `workspace` (told of a change).
static func for_note(ctx: Dictionary) -> ReferenceCard:
	var c := ReferenceCard.new()
	c._workspace = ctx.get("workspace")
	# what a show reads of it: its block in the reading's document ([member ReadingPanel.document_parts])
	var parts: Variant = c._workspace.get("document_parts") if c._workspace != null else null
	if parts is Dictionary:
		(parts as Dictionary)[KEY] = func() -> Dictionary: return {KEY: c.capture()} if is_instance_valid(c) else {}
	return c


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	add_child(_list)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var add := MenuButton.new()
	add.text = "+ Add reference…"
	add.flat = false
	add.tooltip_text = "A reference to plan from and come back to: a beat of the story, a character, a place, or anything else."
	var pop := add.get_popup()
	for k: String in References.KINDS:
		pop.add_item(String((References.KINDS[k] as Dictionary)["label"]))
		pop.set_item_metadata(pop.item_count - 1, k)
		pop.set_item_tooltip(pop.item_count - 1, String((References.KINDS[k] as Dictionary)["blurb"]))
	pop.index_pressed.connect(func(i: int) -> void: _add(String(pop.get_item_metadata(i))))
	row.add_child(add)
	_missing = Button.new()
	_missing.text = "Paint the missing"
	_missing.tooltip_text = "Paint every reference's pictures that have none yet, with the note's painter and look."
	_missing.pressed.connect(_paint_missing)
	row.add_child(_missing)
	add_child(row)


func capture() -> Dictionary:
	return _block.duplicate(true)


func apply(block: Dictionary) -> void:
	_block = block.duplicate(true)
	_draw()


func _process(delta: float) -> void:
	_look += delta
	if _look < LOOK_EVERY:
		return
	_look = 0.0
	if _state() != _drawn and not _editing():
		_draw()


# --- the list --------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	_drawn = _state()
	_cards.clear()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var all := References.entries(_block)
	var owed := 0
	for kind: String in ["character", "place", "thing", "beat"]:
		var of_kind := all.filter(func(e: Dictionary) -> bool: return String(e["kind"]) == kind)
		if of_kind.is_empty():
			continue
		var head := Label.new()
		head.text = String((References.KINDS[kind] as Dictionary)["heading"])
		head.tooltip_text = String((References.KINDS[kind] as Dictionary)["blurb"])
		head.mouse_filter = Control.MOUSE_FILTER_PASS
		_list.add_child(head)
		for i in of_kind.size():
			var e: Dictionary = of_kind[i]
			_list.add_child(_entry(e, i + 1 if kind == "beat" else 0))
			for p: Variant in _pictures(e):
				if Illustrations.current_index(String((p as Dictionary)["key"])) < 0:
					owed += 1
	_missing.disabled = owed == 0 or Illustrations.read_only()
	_missing.text = "Paint the missing (%d)" % owed if owed > 0 else "Paint the missing"


func _entry(e: Dictionary, beat: int) -> EntryCard:
	var id := String(e["id"])
	var pics := _pictures(e)
	var card := EntryCard.new(_title_of(e, beat), _line_of(e, pics), String(e.get("text", "")))
	_cards[id] = card
	var first := Illustrations.path_for(String((pics[0] as Dictionary)["key"])) if not pics.is_empty() else ""
	if not first.is_empty():
		var t := TextureRect.new()
		t.texture = _thumb(first, THUMB)
		t.custom_minimum_size = Vector2(THUMB, THUMB)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.mouse_filter = Control.MOUSE_FILTER_PASS
		card.set_picture(t)
	card.set_remove(_remove.bind(id), "Take this reference away (its pictures stay in the picture library).")
	card.open = _open.has(id)
	card.toggled.connect(func(on: bool) -> void:
		if on:
			_open[id] = true
		else:
			_open.erase(id))
	var name := LineEdit.new()
	name.text = String(e.get("title", ""))
	name.placeholder_text = "Its name"
	name.tooltip_text = "What it is called. A beat's panel draws whoever and wherever its words name as their sheets do."
	name.text_changed.connect(func(t: String) -> void:
		_edit(id, "title", t)
		card.name_label.text = _title_of(References.entry(_block, id), beat))
	card.options.add_child(name)
	var words := TextField.new("Words", "Say what it is - click to write", String((References.KINDS[String(e["kind"])] as
		Dictionary)["blurb"]))
	words.window_title = String(e.get("title", "Words"))
	words.text = String(e.get("text", ""))
	words.text_changed.connect(func() -> void: _edit(id, "text", words.text))
	card.options.add_child(words)
	if String(e["kind"]) == "beat":
		var move := HBoxContainer.new()
		for step: int in [-1, 1]:
			var b := Button.new()
			b.text = "Earlier" if step < 0 else "Later"
			b.tooltip_text = "Move this beat %s in the story." % ("one earlier" if step < 0 else "one later")
			b.pressed.connect(_move.bind(id, step))
			move.add_child(b)
		card.options.add_child(move)
	for p: Variant in pics:
		card.options.add_child(_picture_row(p))
	return card


func _title_of(e: Dictionary, beat: int) -> String:
	var t := String(e.get("title", "")).strip_edges()
	if t.is_empty():
		t = "Untitled"
	return "%d. %s" % [beat, t] if beat > 0 else t


func _line_of(e: Dictionary, pics: Array) -> String:
	for p: Variant in pics:
		var key := String((p as Dictionary)["key"])
		if Illustrations.status(key) in ["queued", "running"]:
			return "Being painted: %s" % String((p as Dictionary)["label"]).to_lower()
		if not Illustrations.error_of(key).is_empty() and Illustrations.current_index(key) < 0:
			return Illustrations.error_of(key)
	var words := String(e.get("text", "")).strip_edges()
	return words.get_slice("\n", 0) if not words.is_empty() else "No words yet"


func _picture_row(p: Dictionary) -> Control:
	var key := String(p["key"])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var path := Illustrations.path_for(key)
	var shown := TextureRect.new()
	shown.custom_minimum_size = Vector2(ROW_THUMB, ROW_THUMB * 2 / 3)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shown.texture = _thumb(path, ROW_THUMB) if not path.is_empty() else null
	shown.tooltip_text = "Click to see it whole." if not path.is_empty() else ""
	# a left click opens it; the wheel over it scrolls the panel as it does anywhere else
	shown.gui_input.connect(func(ev: InputEvent) -> void:
		var b := ev as InputEventMouseButton
		if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT and not path.is_empty():
			_show_whole(p))
	row.add_child(shown)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := Label.new()
	var count := Illustrations.versions(key).size()
	var at := Illustrations.current_index(key)
	head.text = String(p["label"]) + ("  ·  %d of %d" % [at + 1, count] if count > 1 else "") \
		+ ("  ·  stale" if Illustrations.is_stale(key) else "")
	col.add_child(head)
	var said := Label.new()
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.add_theme_font_size_override("font_size", 12)
	said.modulate = Color(1, 1, 1, 0.7)
	var state := Illustrations.status(key)
	said.text = (Illustrations.activity(key) if state in ["queued", "running"] else Illustrations.error_of(key)) \
		if state != "ready" else ""
	if path.is_empty() and said.text.is_empty():
		said.text = "Not painted yet"
	col.add_child(said)
	var buttons := HBoxContainer.new()
	var paint := Button.new()
	paint.text = "Paint again" if not path.is_empty() else "Paint"
	paint.tooltip_text = "Paint it from the words, with the note's painter and look; a new version, the last one kept."
	paint.disabled = state in ["queued", "running"] or Illustrations.read_only()
	paint.pressed.connect(func() -> void: _paint(p))
	buttons.add_child(paint)
	if count > 1:
		for step: int in [-1, 1]:
			var b := Button.new()
			b.text = "‹" if step < 0 else "›"
			b.tooltip_text = "The version before." if step < 0 else "The version after."
			b.disabled = at + step < 0 or at + step >= count
			b.pressed.connect(func() -> void:
				Illustrations.select_version(key, at + step)
				_draw())
			buttons.add_child(b)
	col.add_child(buttons)
	row.add_child(col)
	return row


func _show_whole(p: Dictionary) -> void:
	var key := String(p["key"])
	if _preview == null or not is_instance_valid(_preview):
		_preview = PictureWindow.new()
		add_child(_preview)
	var at := Illustrations.current_index(key)
	_preview.fill("Reference  ·  %s" % String(p["label"]), Illustrations.path_for(key), String(p["prompt"]), at,
		Illustrations.versions(key).size(), "(stale)" if Illustrations.is_stale(key) else "",
		func(dir: int) -> void:
			Illustrations.select_version(key, at + dir)
			_show_whole(p))
	if not _preview.visible:
		_preview.open_over(self)


func _thumb(path: String, px: int) -> Texture2D:
	var k := "%s|%d|%d" % [path, FileAccess.get_modified_time(path), px]
	if _thumbs.has(k):
		return _thumbs[k]
	var img := Image.new()
	if img.load(path) != OK:
		return null
	var s := float(px) / float(maxi(img.get_width(), img.get_height()))
	img.resize(maxi(1, int(img.get_width() * s)), maxi(1, int(img.get_height() * s)), Image.INTERPOLATE_BILINEAR)
	var tex := ImageTexture.create_from_image(img)
	_thumbs[k] = tex
	return tex


# --- changes ---------------------------------------------------------------------------------------------------------------

func _add(kind: String) -> void:
	var made := References.added(_block, kind, "New %s" % String((References.KINDS[kind] as Dictionary)["label"]).to_lower())
	_block = made["block"]
	_open[String(made["made"])] = true
	_touch()
	_draw()


func _edit(id: String, field: String, value: String) -> void:
	_block = References.edited(_block, id, field, value)
	_drawn = _state()
	_touch()


func _move(id: String, by: int) -> void:
	_block = References.moved(_block, id, by)
	_touch()
	_draw()


func _remove(id: String) -> void:
	_block = References.removed(_block, id)
	_open.erase(id)
	_touch()
	_draw()


func _paint(p: Dictionary) -> void:
	var why := Illustrations.generate(p)
	if not why.is_empty():
		var card: EntryCard = _cards.get(String(p["key"]).trim_prefix("ref_").rsplit("_", true, 1)[0])
		if card != null:
			card.line_label.text = why
		push_warning("ghost: reference %s not painted - %s" % [String(p["key"]), why])
	_draw()


func _paint_missing() -> void:
	for e: Variant in References.entries(_block):
		for p: Variant in _pictures(e):
			if Illustrations.current_index(String((p as Dictionary)["key"])) < 0 \
					and not Illustrations.status(String((p as Dictionary)["key"])) in ["queued", "running"]:
				Illustrations.generate(p)
	_draw()


# --- what it reads ---------------------------------------------------------------------------------------------------------

func _pictures(e: Dictionary) -> Array:
	return References.pictures_of(_block, e, func(k: String) -> String: return Illustrations.path_for(k))


# What the list is drawn from: the block, the library's revision and every picture's state and its painter's words.
func _state() -> String:
	var parts := PackedStringArray([str(_block.hash()), str(Illustrations.revision)])
	for e: Variant in References.entries(_block):
		for p: Variant in _pictures(e):
			var key := String((p as Dictionary)["key"])
			parts.append("%s=%s:%s" % [key, Illustrations.status(key), Illustrations.activity(key)])
	return "|".join(parts)


# Whether a hand is writing in the list now: drawing it again would take the words from under it.
func _editing() -> bool:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if f != null and _list.is_ancestor_of(f):
		return true
	for c: EntryCard in _cards.values():
		for o in c.options.get_children():
			if o is TextField and (o as TextField).editing():
				return true
	return false


func _touch() -> void:
	if _workspace != null and is_instance_valid(_workspace) and _workspace.has_method("touch"):
		_workspace.call("touch")
	if _workspace != null and is_instance_valid(_workspace) and _workspace.has_method("publish_live_block"):
		_workspace.call("publish_live_block", KEY, capture())

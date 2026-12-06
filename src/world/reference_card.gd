extends VBoxContainer
class_name ReferenceCard

## ReferenceCard - the Reference card ([References]; next/animation_study.md): what a note's episodes are planned from and its
## agents come back to - the story's beats as storyboard panels, its characters as model sheets, its places, and anything else
## added - each an entry ([EntryCard]) with words and painted pictures, listed under its kind's heading.
##
## + Add reference… makes one of a kind, opened. Opened, an entry's name and words are written there, a beat moves up or down
## the story, and each of its pictures is painted, painted again or stepped between its versions by the picture library
## ([Illustrations]: the note's painter and look), a beat's panel drawing whoever and wherever it names as their sheets do. A
## click on a picture shows it whole ([PictureWindow]) with What was sent: the words and every picture its painter was given
## ([method Illustrations.sent_of]). Paint the missing paints every picture with none yet. × takes an entry away; its pictures
## stay in the library. Delete, on a picture and in its window, deletes the version shown and what was sent to paint it; Delete
## all pictures, every version of every reference's pictures, so they are painted afresh (each pressed twice, [ArmedDelete]).
##
## A CHARACTER'S TURNAROUND IS PAINTED OVER ITS STAND-IN ([TurnaroundPainter]): what its words carry is read first where they
## never were, and shown on it (Carries, with Read again); Stand-in shows the stand-in carrying it whole in 3D ([PropViewer],
## [StandInGuide]), as every guide it is painted over draws it.
##
## It keeps the note's `references:` block ([constant KEY]), handed to the reading's document and to a show that plays as it
## changes; whatever runs agents reads it through [References], never this card.
##
## A NOTE THAT MAKES EPISODES KEEPS THEM IN EACH EPISODE, never its block ([method References.of_episode], the episode up now by
## [method ReadingPanel.episode_feed]): with no episode and no history, none. Each has a padlock ([EpisodeOwn]): a new episode
## shows those of the one it was begun from, and Generate keeps each locked one and has the show's writer write the rest anew
## from the guide. Write from the guide asks for that one step alone ([method EpisodeFeed.make]), so the references can be judged,
## and painted, before anything else of the episode is made; written by a hand, they are this episode's as they stand.

const KEY := References.KEY
## How often it looks at what is being painted, while a picture is (seconds).
const LOOK_EVERY := 0.5
## How big a picture is shown on an entry, and on its own row.
const THUMB := 56
const ROW_THUMB := 120
## How long a hand rests before its change is kept in the episode (seconds).
const WRITE_SETTLE := 0.6
## How long Write from the guide says it asked before its step is seen begun (ms).
const ASKED_MS := 8000

var _workspace: Object = null
var _block := {}
var _list: VBoxContainer
var _missing: Button
var _delete_all: Button
var _write: Button           # Write from the guide, while it shows an episode's
var _about: Label            # where an episode's come from, or what is being done for them
var _folder := ""            # the episode up now's folder, "" while it shows the note's own block
var _episode := {}           # its references as [method References.of_episode] gives them: {block, from}
var _write_due := Timer.new()  # a hand's change kept in the episode once the hand rests
var _asked_ms := 0           # when Write from the guide was pressed...
var _asked_in := ""          # ...for the episode in this folder
var _open := {}              # ids of the entries opened
var _cards := {}             # id -> its EntryCard, as drawn
var _thumbs := {}
var _preview: PictureWindow = null
var _viewer: PropViewer = null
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
	if c._workspace != null and (c._workspace as Object).has_signal(&"episode_changed"):
		(c._workspace as Object).connect(&"episode_changed", c._episode_moved, CONNECT_DEFERRED)
	return c


func _init() -> void:
	add_theme_constant_override("separation", 6)
	Illustrations.follow(_moved)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	add_child(_list)
	var row := _flow(6)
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
	_delete_all = ArmedDelete.button("Delete all pictures", _delete_all_pictures, "")
	row.add_child(_delete_all)
	_write = Controls.button("Write from the guide", "Have the show's writer write this episode's references from the guide: "
		+ "each locked one kept, the rest written anew. Nothing else of the episode is made.", _write_from_guide)
	_write.visible = false
	row.add_child(_write)
	add_child(row)
	_about = Controls.words("", 12)
	_about.modulate = Color(1, 1, 1, 0.7)
	_about.visible = false
	add_child(_about)
	_write_due.one_shot = true
	_write_due.wait_time = WRITE_SETTLE
	_write_due.timeout.connect(_write_now)
	add_child(_write_due)


func capture() -> Dictionary:
	return _block.duplicate(true)


func apply(block: Dictionary) -> void:
	_block = block.duplicate(true)
	_look_episode()
	_draw()


# --- an episode's own --------------------------------------------------------------------------------------------------------

## The references shown: the episode up now's, else the note's block.
func _shown() -> Dictionary:
	return _episode.get("block", {}) if not _folder.is_empty() else _block


func _feed() -> EpisodeFeed:
	var f: Variant = _workspace.call("episode_feed") if _workspace != null and is_instance_valid(_workspace) \
		and _workspace.has_method("episode_feed") else null
	return f if f is EpisodeFeed else null


## The episode up now looked at: another one's references read (a hand's change to the last kept first), the same one's read
## again where no change of a hand waits to be kept.
func _look_episode() -> void:
	var f := _feed()
	var folder := f.folder() if f != null else ""
	if folder != _folder:
		if not _write_due.is_stopped():
			_write_due.stop()
			_write_now()
		_folder = folder
	elif not _write_due.is_stopped():
		return
	_episode = References.of_episode(_folder) if not _folder.is_empty() else {}


## The episode up now moved, or a file of it changed ([signal ReadingPanel.episode_changed]).
func _episode_moved() -> void:
	if not is_instance_valid(self):
		return
	_look_episode()
	if not _editing():
		_draw()


## [param block] the references from now on: the episode's (kept in it once the hand rests), else the note's block.
func _put(block: Dictionary) -> void:
	if _folder.is_empty():
		_block = block
		_touch()
		return
	_episode = {"block": block, "from": ""}
	_write_due.start()


func _write_now() -> void:
	if _folder.is_empty():
		return
	var why := References.write_episode(_folder, _episode.get("block", {}) as Dictionary)
	if not why.is_empty():
		StatusLog.say("reference", why)


## Write from the guide: the episode's references step made alone ([method EpisodeFeed.make]) - one with none anywhere given an
## empty list first, so it is one that keeps references.
func _write_from_guide() -> void:
	var f := _feed()
	if f == null or _folder.is_empty():
		return
	if not _write_due.is_stopped():
		_write_due.stop()
		_write_now()
	var why := ""
	if References.entries(_shown()).is_empty() and not FileAccess.file_exists(_folder.path_join(References.EPISODE_FILE)):
		why = References.write_episode(_folder, {"entries": []})
	if why.is_empty():
		why = f.make([References.STEP], true)
	if not why.is_empty():
		StatusLog.say("reference", why)
		_about.text = why
		_about.visible = true
		return
	_asked_ms = Time.get_ticks_msec()
	_asked_in = _folder
	set_process(true)
	_draw()


## What the line under the buttons says of the episode's references: what is being done for them, why it stopped, where they come
## from, or that there are none; "" for the note's own.
func _about_text() -> String:
	if _folder.is_empty():
		return ""
	var f := _feed()
	var doing := f.doing(References.STEP) if f != null else ""
	if not doing.is_empty():
		return "Writing from the guide: " + doing
	if _just_asked():
		return "Asked the writer to write them from the guide."
	var failed := f.failed(References.STEP) if f != null else ""
	if not failed.is_empty():
		return "Not written: " + failed
	if not String(_episode.get("from", "")).is_empty():
		return ("Carried from episode #%s: Generate keeps each locked one and writes the rest anew from the guide; a change "
			+ "here makes them this episode's as they stand.") % String(_episode["from"])
	if References.entries(_shown()).is_empty():
		return "None yet: add one, or write them from the guide. Generate writes none until there are some."
	return ""


# Whether Write from the guide was pressed for the episode up now so lately that its step may not have begun yet.
func _just_asked() -> bool:
	return _asked_in == _folder and _asked_ms > 0 and Time.get_ticks_msec() - _asked_ms < ASKED_MS


## A picture's state moved ([method Illustrations.follow]): looked at at the next frame.
func _moved() -> void:
	_look = LOOK_EVERY
	set_process(true)


## Looked at while a picture is painted (what its painter is doing) or a change waits for words being written to end; at
## rest, nothing.
func _process(delta: float) -> void:
	_look += delta
	if _look < LOOK_EVERY:
		return
	_look = 0.0
	_look_episode()
	if _state() != _drawn and not _editing():
		_draw()
	set_process(Illustrations.busy() > 0 or _state() != _drawn or _readying() or _just_asked() or _writing())


# Whether the episode's references are being written from the guide.
func _writing() -> bool:
	var f := _feed() if not _folder.is_empty() else null
	return f != null and not f.doing(References.STEP).is_empty()


# Whether a character's turnaround is being made ready to paint.
func _readying() -> bool:
	for e: Variant in References.entries(_shown()):
		for p: Variant in _pictures(e):
			if TurnaroundPainter.working(String((p as Dictionary)["key"])):
				return true
	return false


# --- the list --------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	_drawn = _state()
	_cards.clear()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var all := References.entries(_shown())
	var owed := 0
	var painted := 0
	var busy := false
	for kind: String in ["character", "place", "thing", "beat"]:
		var of_kind := all.filter(func(e: Dictionary) -> bool: return String(e["kind"]) == kind)
		if of_kind.is_empty():
			continue
		var head := Controls.label(String((References.KINDS[kind] as Dictionary)["heading"]))
		head.tooltip_text = String((References.KINDS[kind] as Dictionary)["blurb"])
		head.mouse_filter = Control.MOUSE_FILTER_PASS
		_list.add_child(head)
		for i in of_kind.size():
			var e: Dictionary = of_kind[i]
			_list.add_child(_entry(e, i + 1 if kind == "beat" else 0))
			for p: Variant in _pictures(e):
				var key := String((p as Dictionary)["key"])
				if Illustrations.current_index(key) < 0:
					owed += 1
				else:
					painted += 1
				busy = busy or _busy(key)
	_missing.disabled = owed == 0 or Illustrations.read_only()
	_missing.text = "Paint the missing (%d)" % owed if owed > 0 else "Paint the missing"
	_delete_all.disabled = painted == 0 or busy or Illustrations.read_only()
	_write.visible = not _folder.is_empty()
	_write.disabled = _writing() or _just_asked() or Illustrations.read_only()
	_about.text = _about_text()
	_about.visible = not _about.text.is_empty()
	_delete_all.tooltip_text = "Nothing here is painted, so there is nothing to delete." if painted == 0 else \
		("A picture is being painted: delete once it is done." if busy else ("Delete every reference's pictures - %d " % painted
		+ "painted, every version of each and what was sent to paint it, the files too - so they are painted afresh. Press "
		+ "twice: it cannot be undone."))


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
	if not _folder.is_empty():
		var on := EpisodeOwn.locked(EpisodeOwn.read(_folder), id)
		card.set_lock(on, PropSection.lock_tip(on, not String(_episode.get("from", "")).is_empty(),
			"has it written anew from the guide"), func() -> void:
				var why := EpisodeOwn.set_lock(_folder, id, not on)
				if not why.is_empty():
					StatusLog.say("reference", why)
				_draw())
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
		card.name_label.text = _title_of(References.entry(_shown(), id), beat))
	card.options.add_child(name)
	var words := TextField.new("Words", "Say what it is - click to write", String((References.KINDS[String(e["kind"])] as
		Dictionary)["blurb"]))
	words.window_title = String(e.get("title", "Words"))
	words.text = String(e.get("text", ""))
	words.text_changed.connect(func() -> void: _edit(id, "text", words.text))
	card.options.add_child(words)
	if String(e["kind"]) == "character":
		card.options.add_child(_carries_row(e, pics))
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


# What character [param e] carries ([CarriedKit]), as read from its words, with Read again and Stand-in.
func _carries_row(e: Dictionary, pics: Array) -> Control:
	var col := Controls.column(4)
	var words := String(e.get("text", ""))
	var kit: Variant = CarriedKit.kept_for(words)
	var key := String((pics[0] as Dictionary)["key"]) if not pics.is_empty() else ""
	var said := Controls.words("Carries: " + (("nothing on its body" if (kit as Array).is_empty() else CarriedKit.label(kit))
		if kit is Array else "not read from its words yet - read when its turnaround is painted"), 12)
	said.tooltip_text = ("What its words give it to carry or wear on its body, drawn on the stand-in in every guide it is painted "
		+ "over, each on its own side.")
	col.add_child(said)
	var row := _flow(6)
	var again := Controls.button("Read again", "Have a writer read what it carries from its words again.", func() -> void:
		var why := TurnaroundPainter.read_again(key, String(e.get("title", "")), words)
		if not why.is_empty():
			StatusLog.say("reference", why)
		_draw())
	again.disabled = key.is_empty() or words.strip_edges().is_empty() or TurnaroundPainter.working(key) \
		or Illustrations.read_only()
	row.add_child(again)
	row.add_child(Controls.button("Stand-in", "See the stand-in its turnaround and poses are painted over, carrying what it "
		+ "carries, whole in 3D.", _show_stand_in.bind(e)))
	col.add_child(row)
	return col


# Character [param e]'s stand-in whole in 3D: carrying what its words carry, fitted to the build its key poses' guides were drawn
# at where it has them ([PoseMaker]), else as written.
func _show_stand_in(e: Dictionary) -> void:
	var kit: Variant = CarriedKit.kept_for(String(e.get("text", "")))
	var held: Array = kit if kit is Array else []
	var layout := PoseBank.folder_of(String(e.get("title", "")).strip_edges()).path_join(PoseMaker.SHEETS) \
		.path_join(PoseMaker.LAYOUT)
	var drawn: Variant = JSON.parse_string(FileAccess.get_file_as_string(layout)) if FileAccess.file_exists(layout) else null
	var build := StandInGuide.build_of((drawn as Dictionary).get("fitted", {})) if drawn is Dictionary else {}
	if _viewer == null or not is_instance_valid(_viewer):
		_viewer = PropViewer.new()
		add_child(_viewer)
	_viewer.view("%s's stand-in" % String(e.get("title", "")).strip_edges(), func() -> Dictionary:
		return StandInGuide.model(held, build))


func _title_of(e: Dictionary, beat: int) -> String:
	var t := String(e.get("title", "")).strip_edges()
	if t.is_empty():
		t = "Untitled"
	return "%d. %s" % [beat, t] if beat > 0 else t


func _line_of(e: Dictionary, pics: Array) -> String:
	for p: Variant in pics:
		var key := String((p as Dictionary)["key"])
		if TurnaroundPainter.working(key):
			return "%s: %s" % [String((p as Dictionary)["label"]), TurnaroundPainter.doing(key)]
		if not TurnaroundPainter.error_of(key).is_empty():
			return TurnaroundPainter.error_of(key)
		if Illustrations.status(key) in ["queued", "running"]:
			return "Being painted: %s" % String((p as Dictionary)["label"]).to_lower()
		if not Illustrations.error_of(key).is_empty() and Illustrations.current_index(key) < 0:
			return Illustrations.error_of(key)
	var words := String(e.get("text", "")).strip_edges()
	return words.get_slice("\n", 0) if not words.is_empty() else "No words yet"


func _picture_row(p: Dictionary) -> Control:
	var key := String(p["key"])
	var row := Controls.row(8)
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
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	if TurnaroundPainter.working(key):
		said.text = TurnaroundPainter.doing(key)
	elif not TurnaroundPainter.error_of(key).is_empty():
		said.text = TurnaroundPainter.error_of(key)
	if path.is_empty() and said.text.is_empty():
		said.text = "Not painted yet"
	col.add_child(said)
	var buttons := _flow(4)
	var paint := Button.new()
	paint.text = "Paint again" if not path.is_empty() else "Paint"
	paint.tooltip_text = "Paint it from the words, with the note's painter and look; a new version, the last one kept."
	paint.disabled = state in ["queued", "running"] or TurnaroundPainter.working(key) or Illustrations.read_only()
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
	buttons.add_child(_delete_button(p))
	col.add_child(buttons)
	row.add_child(col)
	return row


# Delete, for picture [param p]: its version shown deleted, pressed twice; hidden with none painted, grayed while it is painted.
func _delete_button(p: Dictionary) -> Button:
	var key := String(p["key"])
	var b := ArmedDelete.button("Delete", _delete_shown.bind(p), "Delete the version shown, its file and what was sent to "
		+ "paint it; the one before it is shown. Press twice: it cannot be undone.")
	b.visible = Illustrations.current_index(key) >= 0
	b.disabled = _busy(key) or Illustrations.read_only()
	if _busy(key):
		b.tooltip_text = "It is being painted: delete once it is done."
	return b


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
			_show_whole(p),
		[_delete_button(p)])
	_preview.set_meta("key", key)
	_preview.sent(Illustrations.sent_of(key))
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
	var made := References.added(_shown(), kind, "New %s" % String((References.KINDS[kind] as Dictionary)["label"]).to_lower())
	_put(made["block"])
	_open[String(made["made"])] = true
	_draw()


func _edit(id: String, field: String, value: String) -> void:
	_put(References.edited(_shown(), id, field, value))
	_drawn = _state()


func _move(id: String, by: int) -> void:
	_put(References.moved(_shown(), id, by))
	_draw()


func _remove(id: String) -> void:
	_put(References.removed(_shown(), id))
	_open.erase(id)
	_draw()


func _paint(p: Dictionary) -> void:
	var why := _start(p)
	if not why.is_empty():
		var card: EntryCard = _cards.get(String(p["key"]).trim_prefix("ref_").rsplit("_", true, 1)[0])
		if card != null:
			card.line_label.text = why
		push_warning("ghost: reference %s not painted - %s" % [String(p["key"]), why])
	_draw()


# Picture [param p]'s version shown deleted; its window shows the one before it, or closes with none left.
func _delete_shown(p: Dictionary) -> void:
	var key := String(p["key"])
	var at := Illustrations.current_index(key)
	if at < 0 or _busy(key) or not Illustrations.delete_version(key, at):
		return
	StatusLog.say("reference", "Deleted %s's version %d." % [String(p["label"]).to_lower(), at + 1])
	if _preview != null and is_instance_valid(_preview) and _preview.visible and String(_preview.get_meta("key", "")) == key:
		if Illustrations.current_index(key) >= 0:
			_show_whole(p)
		else:
			_preview.hide()
	_draw()


# Every version of every reference's pictures deleted, so they are painted afresh.
func _delete_all_pictures() -> void:
	var gone := 0
	for e: Variant in References.entries(_shown()):
		for p: Variant in _pictures(e):
			var key := String((p as Dictionary)["key"])
			if _busy(key):
				continue
			while not Illustrations.versions(key).is_empty() and Illustrations.delete_version(key, 0):
				gone += 1
	_thumbs.clear()
	if _preview != null and is_instance_valid(_preview):
		_preview.hide()
	StatusLog.say("reference", "Deleted %d picture%s." % [gone, "" if gone == 1 else "s"])
	_draw()


# A row of buttons [param gap] pixels apart that wraps onto a line below where the panel is narrower, never widening it.
static func _flow(gap: int) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap)
	f.add_theme_constant_override("v_separation", gap)
	return f


# Whether picture [param key] is being painted, or made ready to paint.
func _busy(key: String) -> bool:
	return Illustrations.status(key) in ["queued", "running"] or TurnaroundPainter.working(key)


func _paint_missing() -> void:
	for e: Variant in References.entries(_shown()):
		for p: Variant in _pictures(e):
			if Illustrations.current_index(String((p as Dictionary)["key"])) < 0 \
					and not Illustrations.status(String((p as Dictionary)["key"])) in ["queued", "running"]:
				_start(p)
	_draw()


# Picture [param p] painted: a character's turnaround over its stand-in, anything else from its words. "" or why not.
func _start(p: Dictionary) -> String:
	if String(p.get("view", "")) == "turnaround":
		var e := References.entry(_shown(), String(p.get("id", "")))
		set_process(true)
		return TurnaroundPainter.paint(p, String(e.get("title", "")), String(e.get("text", "")))
	return Illustrations.generate(p)


# --- what it reads ---------------------------------------------------------------------------------------------------------

func _pictures(e: Dictionary) -> Array:
	return References.pictures_of(_shown(), e, func(k: String) -> String: return Illustrations.path_for(k))


# What the list is drawn from: the block, the library's revision and every picture's state and its painter's words.
func _state() -> String:
	var f := _feed() if not _folder.is_empty() else null
	var parts := PackedStringArray([str(_block.hash()), str(Illustrations.revision), _folder, str(_episode.hash()),
		str(EpisodeOwn.read(_folder).get("unlocked", [])) if not _folder.is_empty() else "", str(_just_asked()),
		(f.doing(References.STEP) + "|" + f.failed(References.STEP)) if f != null else ""])
	for e: Variant in References.entries(_shown()):
		for p: Variant in _pictures(e):
			var key := String((p as Dictionary)["key"])
			parts.append("%s=%s:%s:%s:%s:%s" % [key, Illustrations.status(key), Illustrations.activity(key),
				TurnaroundPainter.doing(key), TurnaroundPainter.error_of(key),
				str(CarriedKit.kept_for(String((e as Dictionary).get("text", ""))) != null)])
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

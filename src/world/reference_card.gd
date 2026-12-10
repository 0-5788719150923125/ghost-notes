extends VBoxContainer
class_name ReferenceCard

## ReferenceCard - the Reference card ([References]; next/animation_study.md): what a note's episodes are planned from and its
## agents come back to - the story's beats as storyboard panels, its characters as model sheets, its places, and anything else
## added - each an entry ([EntryCard]) with words and painted pictures, listed under its kind's heading.
##
## EVERY ENTRY IS THE SAME SIZE: its name, its first picture in a frame of one height (what its painter is doing said over it,
## "Not painted yet" in an empty one), and the first lines of its words - so nothing it says or paints moves the list. A click on
## it opens its editor: the picture whole ([PictureWindow]) with its versions, Paint, Refine… ([PictureRefine]: the painter
## changes only what the author says), Delete and What was sent (the words and every picture its painter was given, [method
## Illustrations.sent_of]), and under them a button for each of its pictures, its name, the shorter names it is called by, its
## words and what else it has ([ReferenceEditor]) - kept as its pictures and versions are stepped through. ITS BUTTONS ARE AT ITS
## TOP, over the list, where the card opens: + Add reference… makes one of a kind and opens its editor. Pictures are painted by
## the picture library ([Illustrations]: the note's look, and its painter, or an episode's maker's, [method EpisodeFeed.painter]),
## a beat's panel drawing whoever and wherever it names as their sheets do ([method References.named_in]); the look's sample is
## the style alone, and a thing is painted by itself. Paint the missing paints every picture with none yet and none being painted.
## × takes an entry away; its pictures stay in the library. Delete, on a picture and in its window, deletes the version shown and
## what was sent to paint it; Delete all pictures, every version of every reference's pictures, so they are painted afresh (each
## pressed twice, [ArmedDelete]).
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
## How tall an entry's picture is framed, whatever its shape (px): every entry is the same size.
const BANNER_TALL := 170
## What a click on an entry does, said on hover.
const OPENS := "Click to see its pictures and write its words."
## How many lines an entry's words and the line under the buttons hold, whatever they say: a list whose height changes under
## the view throws it.
const LINE_LINES := 2
## The longest side of a picture made small (pixels): an entry's picture spans the panel's width.
const BANNER_SIDE := 512
## How long a picture waits for a worker to read its small picture before it is let go (ms).
const THUMB_WAIT_MS := 20000
## The kinds in the order they are listed.
const KIND_ORDER: Array[String] = ["look", "character", "place", "thing", "beat"]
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
var _editing_id := ""        # the entry its editor is open on, "" for none
var _shown_sign := 0         # what the picture its window shows was shown at ([method _picture_sign])
var _cards := {}             # id -> its EntryCard, as drawn
var _built := {}             # id -> what its EntryCard was built from ([method _sign_of])
var _order: Array = []       # the ids in the order drawn
var _heads := {}             # each kind's heading, by kind
var _status := {}            # id -> the line over its entry's picture of what its painter is doing, set in place ([method _live])
var _pics := {}              # id -> the pictures of its entry ([method _all_pictures])...
var _pics_at: Array = []     # ...for the block they were listed at
var _thumbs := {}            # "path|modified" -> its small picture's texture
var _small := StickerThumbs.new()  # each picture made small on a worker, [constant BANNER_SIDE] at most
var _unfilled: Array = []    # [TextureRect, path, when asked (ms)] still waiting for its small picture
var _preview: PictureWindow = null
var _viewer: PropViewer = null
var _refiner: PictureRefine = null  # Refine… on a picture
var _look := 0.0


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
	_small.side = BANNER_SIDE
	Illustrations.follow(_moved)
	_refiner = PictureRefine.new(func(p: Dictionary) -> PictureWindow:
		_show_whole(p)
		return _preview, func() -> PictureWindow: return _preview)
	add_child(_refiner)
	_refiner.changed.connect(_moved)
	# ...its buttons and the line under them first, over the list: the card opens at its top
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
	_hold(_about)
	_about.visible = false
	add_child(_about)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	add_child(_list)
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
		_close_editor()
	elif not _write_due.is_stopped():
		return
	_episode = References.of_episode(_folder) if not _folder.is_empty() else {}


## The episode up now moved, or a file of it changed ([signal ReadingPanel.episode_changed]).
func _episode_moved() -> void:
	if not is_instance_valid(self):
		return
	_look_episode()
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
	if not _unfilled.is_empty():
		_fill_thumbs()
	_look += delta
	if _look < LOOK_EVERY:
		return
	_look = 0.0
	_look_episode()
	if _changed():
		_draw()
	else:
		_header()
		_live()
	set_process(Illustrations.busy() > 0 or _readying() or _just_asked() or _writing() or not _unfilled.is_empty())


# Whether the episode's references are being written from the guide.
func _writing() -> bool:
	var f := _feed() if not _folder.is_empty() else null
	return f != null and not f.doing(References.STEP).is_empty()


# Whether a character's turnaround is being made ready to paint.
func _readying() -> bool:
	for pics: Variant in _all_pictures().values():
		for p: Variant in pics:
			if TurnaroundPainter.working(String((p as Dictionary)["key"])):
				return true
	return false


# --- the list --------------------------------------------------------------------------------------------------------------

## The list drawn: each entry's card built again only where what it is built from has changed ([method _sign_of]), the rest
## kept as they stand, and what is said of the pictures set in place ([method _header], [method _live]).
func _draw() -> void:
	var pics := _all_pictures()
	var own := EpisodeOwn.read(_folder) if not _folder.is_empty() else {}
	var all := References.entries(_shown())
	var want: Array = []
	var cards := {}
	var built := {}
	for kind: String in KIND_ORDER:
		var of_kind := all.filter(func(e: Dictionary) -> bool: return String(e["kind"]) == kind)
		if of_kind.is_empty():
			continue
		var head: Label = _heads.get(kind)
		if head == null or not is_instance_valid(head):
			head = Controls.label(String((References.KINDS[kind] as Dictionary)["heading"]))
			head.tooltip_text = String((References.KINDS[kind] as Dictionary)["blurb"])
			head.mouse_filter = Control.MOUSE_FILTER_PASS
			_heads[kind] = head
		want.append(head)
		for i in of_kind.size():
			var e: Dictionary = of_kind[i]
			var id := String(e["id"])
			var beat := i + 1 if kind == "beat" else 0
			var sign := _sign_of(e, beat, pics.get(id, []), own)
			var was: Variant = _cards.get(id)
			var card: EntryCard = was if is_instance_valid(was) else null
			if card == null or not _built.has(id) or int(_built[id]) != sign:
				card = _entry(e, beat)
			cards[id] = card
			built[id] = sign
			want.append(card)
	var keep := {}
	for c: Variant in want:
		keep[c] = true
	for c in _list.get_children():
		if not keep.has(c):
			_list.remove_child(c)
			c.queue_free()
	for k: Variant in _heads.keys():
		if not keep.has(_heads[k]):
			_heads.erase(k)
	for i in want.size():
		var c: Control = want[i]
		if c.get_parent() != _list:
			_list.add_child(c)
		if c.get_index() != i:
			_list.move_child(c, i)
	_cards = cards
	_built = built
	_order = all.map(func(e: Dictionary) -> String: return String(e["id"]))
	_header()
	_live()


## Whether the list drawn is not the one there is now: an entry come, gone or moved, or one whose card is built from what has
## changed ([method _sign_of]). What its painters are doing is no change: it is said in place ([method _live]).
func _changed() -> bool:
	var all := References.entries(_shown())
	if all.size() != _order.size():
		return true
	var pics := _all_pictures()
	var own := EpisodeOwn.read(_folder) if not _folder.is_empty() else {}
	var beat := 0
	for i in all.size():
		var e: Dictionary = all[i]
		var id := String(e["id"])
		if String(_order[i]) != id or not _built.has(id):
			return true
		beat += 1 if String(e["kind"]) == "beat" else 0
		if int(_built[id]) != _sign_of(e, beat if String(e["kind"]) == "beat" else 0, pics.get(id, []), own):
			return true
	return false


## What entry [param e]'s card is built from: its words, its place among the beats ([param beat]), its padlock (from [param own])
## and whether it was carried, what its words carry, and each of its pictures [param pics] - the one shown, how many, stale,
## being painted, why it failed. Never what a painter is saying: that changes by the second, and is set in place.
func _sign_of(e: Dictionary, beat: int, pics: Array, own: Dictionary) -> int:
	var id := String(e["id"])
	var parts: Array = [e, beat, _folder, EpisodeOwn.locked(own, id) if not _folder.is_empty() else false,
		String(_episode.get("from", "")).is_empty()]
	if String(e["kind"]) == "character":
		parts.append(CarriedKit.kept_for(String(e.get("text", ""))))
	for p: Variant in pics:
		var key := String((p as Dictionary)["key"])
		parts.append([Illustrations.path_for(key), Illustrations.versions(key).size(), Illustrations.is_stale(key), _busy(key),
			Illustrations.error_of(key), TurnaroundPainter.error_of(key)])
	return hash(parts)


## The buttons over the list and the line under them, as things stand: Paint the missing counts what is missing and not being
## painted already.
func _header() -> void:
	var owed := 0
	var painting := 0
	var painted := 0
	var busy := false
	for pics: Variant in _all_pictures().values():
		for p: Variant in pics:
			var key := String((p as Dictionary)["key"])
			var b := _busy(key)
			busy = busy or b
			if Illustrations.current_index(key) >= 0:
				painted += 1
			elif b:
				painting += 1
			else:
				owed += 1
	_missing.disabled = owed == 0 or Illustrations.read_only()
	_missing.text = "Paint the missing (%d)" % owed if owed > 0 else "Paint the missing"
	_missing.tooltip_text = ("Paint every reference's pictures that have none yet, with the note's painter and look." if owed > 0
		else ("Every missing picture is being painted (%d)." % painting if painting > 0 else "Every picture is painted."))
	_delete_all.disabled = painted == 0 or busy or Illustrations.read_only()
	_write.visible = not _folder.is_empty()
	_write.disabled = _writing() or _just_asked() or Illustrations.read_only()
	_about.text = _about_text()
	_about.tooltip_text = _about.text
	_about.visible = not _about.text.is_empty()
	_delete_all.tooltip_text = "Nothing here is painted, so there is nothing to delete." if painted == 0 else \
		("A picture is being painted: delete once it is done." if busy else ("Delete every reference's pictures - %d " % painted
		+ "painted, every version of each and what was sent to paint it, the files too - so they are painted afresh. Press "
		+ "twice: it cannot be undone."))


## What is said over each entry's picture and under the picture its editor shows, set in place: what its painter is doing
## changes by the second, and a label's words set again cost nothing where they are the same.
func _live() -> void:
	var pics := _all_pictures()
	var block := _shown()
	for id: Variant in _status.keys():
		var was: Variant = _status[id]
		if not is_instance_valid(was) or (was as Label).is_queued_for_deletion():
			_status.erase(id)
			continue
		var l: Label = was
		l.text = _status_of(References.entry(block, String(id)), pics.get(id, []))
		l.tooltip_text = l.text
		l.visible = not l.text.is_empty()
	var key := String(_preview.get_meta("key", "")) if _preview != null and is_instance_valid(_preview) else ""
	if key.is_empty() or not _preview.visible:
		return
	if _picture_sign(key) != _shown_sign and not _picture_by_key(key).is_empty():
		_show_whole(_picture_by_key(key))
	elif _refiner.refining() != key and _refiner.said_for(key).is_empty():
		_preview.say(_said_of(key))


# What picture [param key] is shown from: its file, its versions and the one shown, and whether it is being painted or failed.
func _picture_sign(key: String) -> int:
	return hash([Illustrations.path_for(key), Illustrations.versions(key).size(), Illustrations.current_index(key),
		Illustrations.is_stale(key), _busy(key), Illustrations.error_of(key)])


func _entry(e: Dictionary, beat: int) -> EntryCard:
	var id := String(e["id"])
	var pics := _pictures(e)
	var card := EntryCard.new(_title_of(e, beat), _words_of(e), OPENS)
	card.hold_lines(LINE_LINES)
	card.set_banner(_banner(e, pics))
	card.on_click = _open_editor.bind(id)
	card.set_remove(_remove.bind(id), "Take this reference away (its pictures stay in the picture library).")
	if not _folder.is_empty():
		var on := EpisodeOwn.locked(EpisodeOwn.read(_folder), id)
		card.set_lock(on, PropSection.lock_tip(on, not String(_episode.get("from", "")).is_empty(),
			"has it written anew from the guide"), func() -> void:
				var why := EpisodeOwn.set_lock(_folder, id, not on)
				if not why.is_empty():
					StatusLog.say("reference", why)
				_draw())
	return card


# How character [param e] is built and what it carries ([CarriedKit], [method FigureFit.written]), as read from its words.
func _carries_row(e: Dictionary) -> Control:
	var col := Controls.column(4)
	var words := String(e.get("text", ""))
	var kit: Variant = CarriedKit.kept_for(words)
	var build: Variant = CarriedKit.build_for(words)
	var built := Controls.words("Build: " + (FigureFit.said(build) if build is Dictionary and not (build as Dictionary).is_empty()
		else "not read from its words yet - read when its turnaround is painted"), 12)
	built.tooltip_text = ("How its words build it - how many heads tall, how long its legs, how broad: the stand-in its turnaround "
		+ "and poses are painted over is built to it.")
	col.add_child(built)
	var said := Controls.words("Carries: " + (("nothing on its body" if (kit as Array).is_empty() else CarriedKit.label(kit))
		if kit is Array else "not read from its words yet - read when its turnaround is painted"), 12)
	said.tooltip_text = ("What its words give it to carry or wear on its body, drawn on the stand-in in every guide it is painted "
		+ "over, each on its own side.")
	col.add_child(said)
	return col


# Read again, Stand-in and, where the app offers 3D figures ([method FigureLibrary.offered]), 3D figure… for character [param e],
# whose pictures are [param pics]: kept in its picture window's row of buttons.
func _carries_buttons(e: Dictionary, pics: Array) -> Array:
	var words := String(e.get("text", ""))
	var key := String((pics[0] as Dictionary)["key"]) if not pics.is_empty() else ""
	var again := Controls.button("Read again", "Have a writer read how it is built and what it carries from its words again.",
		func() -> void:
		var why := TurnaroundPainter.read_again(key, String(e.get("title", "")), words)
		if not why.is_empty():
			StatusLog.say("reference", why)
		_draw())
	again.disabled = key.is_empty() or words.strip_edges().is_empty() or TurnaroundPainter.working(key) \
		or Illustrations.read_only()
	var out: Array = [again,
		Controls.button("Stand-in", "See the stand-in its turnaround and poses are painted over, built as it is and "
			+ "carrying what it carries, whole in 3D.", _show_stand_in.bind(e))]
	if FigureLibrary.offered():
		out.append(Controls.button("3D figure…", "Open its 3D figure: begun from the plain body fitted to its build, posed by "
			+ "its joints, given faces, acted, and refined with a designer who sets it beside these pictures. Kept in the library with "
			+ "its versions.", _show_figure.bind(e, pics)))
	return out


# Character [param e]'s stand-in whole in 3D: carrying what its words carry, fitted to the build its key poses' guides were drawn
# at where it has them ([PoseMaker]), else to the build its words were read as (its turnaround's), else as written.
func _show_stand_in(e: Dictionary) -> void:
	var kit: Variant = CarriedKit.kept_for(String(e.get("text", "")))
	var held: Array = kit if kit is Array else []
	var build := _build_of(e)
	if _viewer == null or not is_instance_valid(_viewer):
		_viewer = PropViewer.new()
		add_child(_viewer)
	_viewer.view("%s's stand-in" % String(e.get("title", "")).strip_edges(), func() -> Dictionary:
		return StandInGuide.model(held, build))


# Character [param e]'s 3D figure opened in its view ([FigureShelf.view]), its pictures [param pics] the sheets its designer
# matches.
func _show_figure(e: Dictionary, pics: Array) -> void:
	var title := String(e.get("title", "")).strip_edges()
	if title.is_empty():
		StatusLog.say("reference", "Give the character a name first: its figure is kept under it.")
		return
	var sheets: Array = []
	for p: Variant in pics:
		var path := Illustrations.path_for(String((p as Dictionary)["key"]))
		if not path.is_empty() and FileAccess.file_exists(path):
			sheets.append(path)
	FigureShelf.view().open_character(title, _build_of(e), String(e.get("text", "")), sheets)


# Character [param e]'s build: the one its key poses' guides were drawn at where it has them ([PoseMaker]), else the one its words
# were read as (its turnaround's), else {} (as written).
func _build_of(e: Dictionary) -> Dictionary:
	var written: Variant = CarriedKit.build_for(String(e.get("text", "")))
	var layout := PoseBank.folder_of(String(e.get("title", "")).strip_edges()).path_join(PoseMaker.SHEETS) \
		.path_join(PoseMaker.LAYOUT)
	var drawn: Variant = JSON.parse_string(FileAccess.get_file_as_string(layout)) if FileAccess.file_exists(layout) else null
	var build := StandInGuide.build_of((drawn as Dictionary).get("fitted", {})) if drawn is Dictionary else {}
	if build.is_empty() and written is Dictionary:
		build = written
	return build


func _title_of(e: Dictionary, beat: int) -> String:
	var t := References.title_of(e)
	if t.is_empty():
		t = "Untitled"
	return "%d. %s" % [beat, t] if beat > 0 else t


# What is said over entry [param e]'s picture: what a painter of one of its pictures [param pics] is doing or why one stopped,
# else what one waits for, else that its first is not painted yet; "" for nothing to say. A picture queued is never said as
# being painted: most wait for the pictures they are painted after.
func _status_of(e: Dictionary, pics: Array) -> String:
	if e.is_empty():
		return ""
	for p: Variant in pics:
		var key := String((p as Dictionary)["key"])
		if TurnaroundPainter.working(key) or not TurnaroundPainter.error_of(key).is_empty() \
				or Illustrations.status(key) == "running" \
				or not Illustrations.error_of(key).is_empty() and Illustrations.current_index(key) < 0:
			return _state_of(p)
	for p: Variant in pics:
		if Illustrations.status(String((p as Dictionary)["key"])) == "queued":
			return "%s: %s" % [String((p as Dictionary)["label"]), _state_of(p)]
	return "Not painted yet" if not pics.is_empty() and Illustrations.current_index(String((pics[0] as Dictionary)["key"])) < 0 \
		else ""


# What picture [param p] is going through, as it is now: made ready to paint, painted (what its painter is doing), waiting for
# the pictures it is painted after (named) or its turn, or why it stopped; "" for none of these.
func _state_of(p: Dictionary) -> String:
	var key := String(p["key"])
	var label := String(p["label"]).to_lower()
	if TurnaroundPainter.working(key):
		return "Making its %s ready: %s" % [label, TurnaroundPainter.doing(key)]
	if not TurnaroundPainter.error_of(key).is_empty():
		return TurnaroundPainter.error_of(key)
	match Illustrations.status(key):
		"running":
			var doing := Illustrations.activity(key)
			return "Painting the %s" % label + (": " + doing if not doing.is_empty() else "")
		"queued":
			var on := _waits_for(p)
			return "waits for " + on if not on.is_empty() else "waiting its turn to be painted"
		"error":
			return Illustrations.error_of(key)
	return ""


# What picture [param p] waits for: each picture it is painted after that is not painted yet, by whose it is ("its
# turnaround", "Karma Sutra's turnaround"), the first two named; "" for none.
func _waits_for(p: Dictionary) -> String:
	var names: Array = []
	for k: Variant in p.get("after", []):
		if Illustrations.current_index(String(k)) >= 0 and not _busy(String(k)):
			continue
		var q := _picture_by_key(String(k))
		if q.is_empty():
			continue
		var whose := "its" if String(q.get("id", "")) == String(p.get("id", "")) \
			else "%s's" % References.title_of(References.entry(_shown(), String(q.get("id", ""))))
		names.append("%s %s" % [whose, String(q["label"]).to_lower()])
	if names.size() > 2:
		return "%s, %s and %d more" % [names[0], names[1], names.size() - 2]
	return " and ".join(names)


# The first lines of entry [param e]'s words, as its entry shows them.
func _words_of(e: Dictionary) -> String:
	var words := String(e.get("text", "")).strip_edges()
	return words if not words.is_empty() else "No words yet"


# [param l] held to [constant LINE_LINES] lines tall whatever it says (its whole words on hover): measured by its own lines, again
# whenever its look changes (as it enters the panel).
static func _hold(l: Label) -> void:
	l.max_lines_visible = LINE_LINES
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_floor(l)
	l.theme_changed.connect(_floor.bind(l))


# [param l]'s least height: [constant LINE_LINES] of its lines and the spacing between them.
static func _floor(l: Label) -> void:
	l.custom_minimum_size.y = (float(LINE_LINES) * float(l.get_line_height())
		+ float(LINE_LINES - 1) * float(l.get_theme_constant("line_spacing"))
		+ l.get_theme_stylebox("normal").get_minimum_size().y)


# What is said under picture [param key] in its window: what it is going through ([method _state_of]), or that it is not
# painted yet.
func _said_of(key: String) -> String:
	var p := _picture_by_key(key)
	var out := _state_of(p) if not p.is_empty() else ""
	if out.is_empty():
		return "Not painted yet" if Illustrations.current_index(key) < 0 else ""
	return out.left(1).to_upper() + out.substr(1)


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


# Entry [param id]'s editor opened: the picture of its view [param view] (its first where it has none such) shown whole, its words
# written under it ([ReferenceEditor]) - made again only for another entry, so what is being written stays.
func _open_editor(id: String, view := "") -> void:
	var e := References.entry(_shown(), id)
	var pics := _pictures(e)
	if pics.is_empty():
		return
	var p: Dictionary = pics[0]
	for q: Variant in pics:
		if String((q as Dictionary)["view"]) == view:
			p = q
	if _editing_id != id or _preview == null or not is_instance_valid(_preview) or not _preview.visible \
			or _preview.kept() == null:
		_editing_id = id
		var extras: Array = []
		var buttons: Array = []
		if String(e["kind"]) == "character":
			extras.append(_carries_row(e))
			buttons = _carries_buttons(e, pics)
		if String(e["kind"]) == "beat":
			for step: int in [-1, 1]:
				buttons.append(Controls.button("Earlier" if step < 0 else "Later", "Move this beat %s in the story."
					% ("one earlier" if step < 0 else "one later"), _move.bind(id, step)))
		var editor := ReferenceEditor.new(e, pics, extras)
		editor.edited.connect(func(field: String, value: String) -> void: _edit(id, field, value))
		editor.view_picked.connect(func(v: String) -> void: _open_editor(id, v))
		_ensure_preview()
		_preview.keep(editor, buttons)
	_show_whole(p)


func _ensure_preview() -> void:
	if _preview == null or not is_instance_valid(_preview):
		_preview = PictureWindow.new()
		add_child(_preview)


# Picture [param p] shown whole: its versions, Paint, Refine… and Delete, and its entry's editor under them where it is open on
# that entry.
func _show_whole(p: Dictionary) -> void:
	var key := String(p["key"])
	_ensure_preview()
	var at := Illustrations.current_index(key)
	var title := References.title_of(References.entry(_shown(), String(p.get("id", ""))))
	_preview.fill("%s  ·  %s" % [title, String(p["label"])], Illustrations.path_for(key), "", at,
		Illustrations.versions(key).size(), "(stale)" if Illustrations.is_stale(key) else "",
		func(dir: int) -> void:
			Illustrations.select_version(key, at + dir)
			_show_whole(p),
		[_paint_button(p), _refiner.button(_picture(p), at >= 0), _delete_button(p)])
	var editor := _preview.kept() as ReferenceEditor
	if editor != null:
		_preview.show_kept(_editing_id == String(p.get("id", "")))
		editor.shown(String(p.get("view", "")))
	_preview.set_meta("key", key)
	_shown_sign = _picture_sign(key)
	_preview.say(_refiner.said_for(key) if not _refiner.said_for(key).is_empty() else _said_of(key))
	_preview.sent(Illustrations.sent_of(key))
	if not _preview.visible and is_inside_tree():
		_preview.open_over(self)


# Paint, or Paint again, for picture [param p]: from its entry's words as they stand, after any picture it is painted after
# that is missing ([method _paint]).
func _paint_button(p: Dictionary) -> Button:
	var key := String(p["key"])
	var b := Controls.button("Paint again" if Illustrations.current_index(key) >= 0 else "Paint",
		"Paint it from the words, with the note's painter and look; a new version, the last one kept.", func() -> void:
			_paint(_picture(p))
			if _preview != null and is_instance_valid(_preview) and _preview.visible:
				_show_whole(p))
	b.disabled = _busy(key) or Illustrations.read_only()
	return b


# Entry [param e]'s first picture in a frame of [constant BANNER_TALL] px whatever its shape, what its painter is doing said over
# it (an empty frame saying "Not painted yet").
func _banner(e: Dictionary, pics: Array) -> Control:
	var frame := Panel.new()
	frame.custom_minimum_size.y = BANNER_TALL
	frame.add_theme_stylebox_override("panel", Controls.box(Color(0, 0, 0, 0.25), 3))
	frame.tooltip_text = OPENS
	var path := Illustrations.path_for(String((pics[0] as Dictionary)["key"])) if not pics.is_empty() else ""
	var pic := TextureRect.new()
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thumb_into(pic, path)
	frame.add_child(pic)
	var said := Label.new()
	said.set_anchors_preset(Control.PRESET_FULL_RECT if path.is_empty() else Control.PRESET_BOTTOM_WIDE)
	# (a strip along the picture's foot grows up from it, never down over the words under the frame)
	said.grow_vertical = Control.GROW_DIRECTION_BEGIN
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if path.is_empty() else VERTICAL_ALIGNMENT_BOTTOM
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.add_theme_font_size_override("font_size", 12)
	said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not path.is_empty():
		said.add_theme_stylebox_override("normal", Controls.box(Color(0, 0, 0, 0.6), 0))
	said.text = _status_of(e, pics)
	said.visible = not said.text.is_empty()
	frame.add_child(said)
	_status[String(e["id"])] = said
	return frame


# [param rect] showing the small picture of the file at [param path]: at once where it has been read, else once a worker has
# read it ([method _fill_thumbs]) - a picture is never read on the app's thread.
func _thumb_into(rect: TextureRect, path: String) -> void:
	var tex := _thumb(path) if not path.is_empty() else null
	if tex != null:
		rect.texture = tex
	elif not path.is_empty():
		_unfilled.append([rect, path, Time.get_ticks_msec()])
		set_process(true)


func _thumb(path: String) -> Texture2D:
	var k := "%s|%d" % [path, FileAccess.get_modified_time(path)]
	if _thumbs.has(k):
		return _thumbs[k]
	var img: Variant = _small.of(path)
	if not (img is Image) or (img as Image).is_empty():
		return null
	var tex := ImageTexture.create_from_image(img)
	_thumbs[k] = tex
	return tex


# Each picture waiting for its small picture given it, where a worker has read it; one that never could be read is let go after
# [constant THUMB_WAIT_MS].
func _fill_thumbs() -> void:
	var now := Time.get_ticks_msec()
	for w: Variant in _unfilled.duplicate():
		var rect: TextureRect = (w as Array)[0]
		if not is_instance_valid(rect) or now - int((w as Array)[2]) > THUMB_WAIT_MS:
			_unfilled.erase(w)
			continue
		var tex := _thumb(String((w as Array)[1]))
		if tex != null:
			rect.texture = tex
			_unfilled.erase(w)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_small.release()


# --- changes ---------------------------------------------------------------------------------------------------------------

func _add(kind: String) -> void:
	var made := References.added(_shown(), kind, "New %s" % String((References.KINDS[kind] as Dictionary)["label"]).to_lower())
	_put(made["block"])
	_draw()
	_open_editor(String(made["made"]))


# (its entry is not built again under the hand: what it is built from now is what it was built from, its name and words set in
# place)
func _edit(id: String, field: String, value: String) -> void:
	_put(References.edited(_shown(), id, field, value))
	var e := References.entry(_shown(), id)
	if _built.has(id) and not e.is_empty():
		var beat := 0
		if String(e["kind"]) == "beat":
			beat = References.entries(_shown()).filter(func(o: Dictionary) -> bool: return String(o["kind"]) == "beat") \
				.map(func(o: Dictionary) -> String: return String(o["id"])).find(id) + 1
		_built[id] = _sign_of(e, beat, _pictures(e), EpisodeOwn.read(_folder) if not _folder.is_empty() else {})
		var was: Variant = _cards.get(id)
		if is_instance_valid(was):
			var card: EntryCard = was
			card.name_label.text = _title_of(e, beat)
			card.line_label.text = _words_of(e)


func _move(id: String, by: int) -> void:
	_put(References.moved(_shown(), id, by))
	_draw()


func _remove(id: String) -> void:
	_put(References.removed(_shown(), id))
	if _editing_id == id:
		_close_editor()
	_draw()


# Its editor closed, what was written in it kept.
func _close_editor() -> void:
	_editing_id = ""
	if _preview != null and is_instance_valid(_preview):
		_preview.keep(null)
		_preview.hide()


# Picture [param p] painted, after each picture it is painted after that is missing, painted first ([method
# References.pictures_of]'s `after`): faces painted alone are still painted from the turnaround.
func _paint(p: Dictionary) -> void:
	for k: Variant in p.get("after", []):
		var first := _picture_by_key(String(k))
		if not first.is_empty() and Illustrations.current_index(String(k)) < 0 and not _busy(String(k)):
			_start(first)
	var why := _start(p)
	if not why.is_empty():
		var said: Variant = _status.get(String(p.get("id", "")))
		if is_instance_valid(said):
			(said as Label).text = why
			(said as Label).visible = true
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
		if Illustrations.current_index(key) >= 0 or _editing_id == String(p.get("id", "")):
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
	# (an editor stays, its picture shown again as the list is drawn: [method _live])
	if _preview != null and is_instance_valid(_preview) and _editing_id.is_empty():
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
			var key := String((p as Dictionary)["key"])
			if Illustrations.current_index(key) < 0 and not _busy(key):
				_start(p)
	_draw()


# Picture [param p] painted: a character's turnaround over its stand-in, anything else from its words. "" or why not.
func _start(p: Dictionary) -> String:
	var job := _job(p)
	if String(p.get("view", "")) == "turnaround":
		var e := References.entry(_shown(), String(p.get("id", "")))
		var f := _feed() if not _folder.is_empty() else null
		set_process(true)
		return TurnaroundPainter.paint(job, String(e.get("title", "")), String(e.get("text", "")),
			f.writer() if f != null else {})
	return Illustrations.generate(job)


# Picture [param p] as it is sent to be painted: an episode's by its maker's painter, and a turnaround's build read by its
# writer ([method EpisodeFeed.painter]); else by the picture library's own.
func _job(p: Dictionary) -> Dictionary:
	var f := _feed() if not _folder.is_empty() else null
	var job := p.duplicate()
	var who: Dictionary = f.painter() if f != null else {}
	if not String(who.get("agent", "")).is_empty():
		job["painter"] = who
	return job


# --- what it reads ---------------------------------------------------------------------------------------------------------

# The picture row of key [param key] among the entries shown, {} for none.
func _picture_by_key(key: String) -> Dictionary:
	for pics: Variant in _all_pictures().values():
		for p: Variant in pics:
			if String((p as Dictionary)["key"]) == key:
				return p
	return {}


func _pictures(e: Dictionary) -> Array:
	return (_all_pictures().get(String(e.get("id", "")), []) as Array).duplicate()


## The pictures of every entry shown, by id ([method References.pictures_of]): listed again only when the block has changed,
## never at every look.
func _all_pictures() -> Dictionary:
	var block := _shown()
	var at := [block.hash()]
	if at != _pics_at:
		_pics_at = at
		_pics = {}
		for e: Variant in References.entries(block):
			_pics[String((e as Dictionary)["id"])] = References.pictures_of(block, e)
	return _pics


# Picture [param p] as its entry's words ask for it now (what was written since it was shown included).
func _picture(p: Dictionary) -> Dictionary:
	var now := _picture_by_key(String(p["key"]))
	return now if not now.is_empty() else p


func _touch() -> void:
	if _workspace != null and is_instance_valid(_workspace) and _workspace.has_method("touch"):
		_workspace.call("touch")
	if _workspace != null and is_instance_valid(_workspace) and _workspace.has_method("publish_live_block"):
		_workspace.call("publish_live_block", KEY, capture())

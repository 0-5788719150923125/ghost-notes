extends VBoxContainer
class_name CopiesList

## CopiesList - the Contents card's list of a note's copies ([NoteCopies]): an entry each ([EntryCard]), the note's own words
## first ([member own], always there), then each copy beside the note - its name, how it is read, how many words it has and its
## file. A click selects an entry and shows below it what it is called ([NameRows]) and how it is read (Read as; a corpus's voice,
## how often and how loud: [constant NoteCopies.FIELDS]), the next opens the editor on it ([ScriptWriter], a tab each,
## which fills the note's own entry too). A copy's × throws its file away to the trash, its settings with it.
##
## A PERSON IS NEVER SHOWN THE WORD COPY: the card is titled after what the note makes ([method Components.contents_title]) and an
## entry called what its kind is. A corpus said by a crowd shows, grayed, how that crowd's voices are sampled ([UsedList]).
##
## A BOOK'S CHAPTERS stand in the order they are printed in ([method NoteCopies.in_order]), each under its heading, with ↑ and ↓
## to move it; only what the note can use is offered ([member attached], [method NoteCopies.offers]).
##
## EVERY ENTRY SAYS ITS KIND, in small words in its head and the color of its frame ([constant KINDS], [method mark]), the same
## for all of a kind: how a copy is read, a corpus said by one voice apart from one said by a crowd ([method kind_of]). What is no
## copy has its own: the note's Direction, told to every new episode ([DirectionCard], stood here by [method stand], last), and a
## show's episodes ([EpisodesCard], under the list).
##
## ONE BUTTON ADDS: "+ Add" lists what there can be another of - each kind of copy ([constant ADDS]), made beside the note, set
## to be read so and opened - and what else on the
## card offers ([method offer]): an episode, a direction.
##
## ONE ENTRY OF THE CARD IS SELECTED: the note's own from the start, or none here while something else listed on the card is
## ([method leave], [signal chose]: a show's episodes, [EpisodesCard]).
##
## Its block is the note's `copies:` ([constant KEY]), handed to the panel's autosave by [method capture] and taken from the note
## by [method apply], as every card's; a note that never had one is given none until a copy's settings change. The folder is
## read as the list is drawn, and again whenever it or a copy in it changes ([FileWatch]) - never under the hand typing a copy's
## name. A copy carrying settings of its own says so on its line (one note, one world).
##
## Test: tests/ui/copies_list_check.gd.

const KEY := NoteCopies.BLOCK
## Each kind of entry: what it says on the entry, and its color, a hue in degrees (under 0 the card's gray).
const KINDS := {
	"script": {"tag": "script", "hue": 130.0},
	"chapter": {"tag": "chapter", "hue": 275.0},
	"appendix": {"tag": "appendix", "hue": 300.0},
	"page": {"tag": "page", "hue": 300.0},
	"blurb": {"tag": "back cover", "hue": 20.0},
	"brief": {"tag": "brief", "hue": 210.0},
	"voice": {"tag": "one voice", "hue": 175.0},
	"crowd": {"tag": "crowd", "hue": 335.0},
	"notes": {"tag": "notes", "hue": -1.0},
	"direction": {"tag": "direction", "hue": 45.0},
	"episode": {"tag": "episode", "hue": 275.0},
}
## The kinds of copy "+ Add" makes: the settings each begins with (a `crowd` of true: the first there is), its file's name and
## what it is for.
const ADDS := {
	"Chapter": {"stem": "chapter", "with": {"read": "chapter"},
		"blurb": "The next chapter, headed by its file's name or a heading of its own."},
	"Appendix": {"stem": "appendix", "with": {"read": "appendix"},
		"blurb": "Attached after the paper on a page of its own: a transcript, a table, a source."},
	"Page": {"stem": "page", "with": {"read": "page"},
		"blurb": "A page of the book beside its chapters: a dedication, an author's note, an afterword."},
	"Back cover": {"stem": "back-cover", "with": {"read": "blurb"}, "blurb": "What the back of the book's cover says."},
	"Notes": {"stem": "notes", "with": {}, "blurb": "Words kept with the note that nothing reads."},
	"Brief": {"stem": "brief", "with": {"read": "brief"},
		"blurb": "Words handed to every agent with the note's own brief, never read aloud and never printed: its world, its people, its rules."},
	"One voice": {"stem": "voice", "with": {"read": "corpus"},
		"blurb": "Lines one of the note's voices says now and then: each paragraph or list item a line, drawn at random without end."},
	"Crowd": {"stem": "crowd", "with": {"read": "corpus", "crowd": true},
		"blurb": "Lines a crowd says: dozens of voices drawn anew for each episode, each heard from a place of its own."},
	"Episode's crowd": {"stem": "crowd", "with": {"read": "corpus", "crowd": NoteCopies.EPISODE_CROWD}, "episodic": true,
		"blurb": "Lines said by the crowd each episode writes for itself, among that crowd's own."},
}
## Seconds after a click before the entry it left folds: past a desktop's double click.
const FOLDS := 0.6
## The list was drawn again: the copies may be others ([method copies]).
signal listed
## What the copies read as a brief say changed: one's words, a copy read as one or no longer, one renamed or thrown away.
signal briefs_changed
## An entry here was selected by a click.
signal chose

## The note's file: `() -> String`, "" while it has none.
var note_path := Callable()
## Whether the note's own words are a brief: `() -> bool`.
var brief_own := Callable()
## The components the note is made of: `() -> Array`; unset, its copies alone.
var attached := Callable()
## The names of the note's voices, a corpus's Voice chosen among them: `() -> PackedStringArray`.
var voices := Callable()
## The number of the episode open, a corpus kept to it alone: `() -> int`, 0 for none.
var episode := Callable()
## The crowd the open episode is heard in (a key of [method Crowd.files]), "" for none: `() -> String`.
var episode_crowd := Callable()
## Opens the editor at a copy: `(key: String) -> void`, "" the note's own words.
var edit := Callable()
## Something said to the person: `(line: String) -> void`.
var say := Callable()
## The note's own words' entry, filled by whoever holds them; never drawn again.
var own: EntryCard
## "+ Add": what [member _offers] holds.
var add: MenuButton

var _block := {}
## Whether the block is the panel's to write: the note had one, or a setting here changed.
var _held := false
var _copies: Array[NoteCopies.Copy] = []
var _box: VBoxContainer
var _offers := {}        # what "+ Add" lists -> {tip, act, off}
var _standing := {}      # key -> an entry that is no copy, never drawn again
## The key of the entry selected, "" the note's own, kept as the list is drawn again; null for none.
var _chosen: Variant = ""
var _due := false
static var _counts := {}         # a file's path -> what [method _counted] says of it


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	add_child(_box)
	own = EntryCard.new("", " ", "The note's own words: click to select them, again for the editor.")
	own.set_meta("key", "")
	own.on_select = _choose.bind("")
	own.on_open = _edit.bind("")
	own.selected = true
	own.open = true
	_box.add_child(own)
	add = MenuButton.new()
	add.text = "+ Add"
	add.flat = false
	add.tooltip_text = "Add to this card."
	add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add.about_to_popup.connect(_list_offers)
	add.get_popup().index_pressed.connect(func(i: int) -> void: (_offers[add.get_popup().get_item_text(i)]["act"] as Callable).call())
	add_child(add)
	for what: String in ADDS:
		offer(what, String(ADDS[what]["blurb"]) + "\n\nA markdown file in the folder beside the note, opened in the editor.",
			_add.bind(what), _unheard if (ADDS[what] as Dictionary).has("episodic") else Callable(),
			_offers_read.bind(String((ADDS[what]["with"] as Dictionary).get("read", "notes"))))


## The color of entries of [param kind] ([constant KINDS]).
static func tint_of(kind: String) -> Color:
	var hue := float(KINDS[kind]["hue"])
	return Color.from_hsv(hue / 360.0, Card.SAT, Card.VAL) if hue >= 0.0 else Card.PAPER


## Entry [param e] marked as one of [param kind], called [param tag] where that is not the kind's own (a song's lyrics).
static func mark(e: EntryCard, kind: String, tag := "") -> void:
	e.set_tag(tag if not tag.is_empty() else String(KINDS[kind]["tag"]), tint_of(kind))


## The kind of entry [param copy] is.
static func kind_of(copy: NoteCopies.Copy) -> String:
	if copy.read != "corpus":
		return copy.read
	return "voice" if String(copy.setting("crowd")).is_empty() else "crowd"


## Why no corpus can be given to an episode's crowd, "" where one can.
func _unheard() -> String:
	return "" if episode.is_valid() and int(episode.call()) != 0 else "Only a show's episodes have crowds of their own."


## Whether this note is offered [param read] as a way a copy is read.
func _offers_read(read: String) -> bool:
	return NoteCopies.offers(read, attached.call() if attached.is_valid() else [])


## "+ Add" lists [param what], said by [param tip] on hover, and calls [param act] as it is picked. [param off], `() -> String`,
## is why it cannot be now, "" where it can; [param here], `() -> bool`, whether it is listed at all.
func offer(what: String, tip: String, act: Callable, off := Callable(), here := Callable()) -> void:
	_offers[what] = {"tip": tip, "act": act, "off": off, "here": here}


func _list_offers() -> void:
	var pop := add.get_popup()
	pop.clear()
	for what: String in _offers:
		var row: Dictionary = _offers[what]
		if (row["here"] as Callable).is_valid() and not bool((row["here"] as Callable).call()):
			continue
		var off := row["off"] as Callable
		var why := String(off.call()) if off.is_valid() else ""
		pop.add_item(what)
		pop.set_item_disabled(-1, not why.is_empty())
		pop.set_item_tooltip(-1, why if not why.is_empty() else String(row["tip"]))


## Entry [param e], no copy, stood after the copies as [param key] (a name no copy's file has) and selected with them.
func stand(key: String, e: EntryCard) -> void:
	e.set_meta("key", key)
	e.on_select = _choose.bind(key)
	_standing[key] = e
	_box.add_child(e)


func _ready() -> void:
	refresh()


func _exit_tree() -> void:
	FileWatch.unwatch("", self)


## The note's block as it is now, for its autosave; null where the note has none and nothing here changed.
func capture() -> Variant:
	return _block.duplicate(true) if _held else null


## The note's block [param block], as the note says it now.
func apply(block: Dictionary) -> void:
	_block = block.duplicate(true)
	_held = true
	refresh()


## The copies as the list last read them, the note's own first.
func copies() -> Array[NoteCopies.Copy]:
	return _copies


## The folder read again and the list drawn from it.
func refresh() -> void:
	_due = false
	var typing := NameRows.typed_in(_box)
	if typing != null and not own.is_ancestor_of(typing):
		if not typing.focus_exited.is_connected(refresh):
			typing.focus_exited.connect(refresh, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return
	var note := _note()
	_copies = NoteCopies.read(note, _block, bool(brief_own.call()) if brief_own.is_valid() else false) if not note.is_empty() \
		else ([] as Array[NoteCopies.Copy])
	_watch(note)
	if _chosen is String and not _standing.has(_chosen) and not _copies.any(func(c: NoteCopies.Copy) -> bool: return c.key == String(_chosen)):
		_chosen = ""
	# (an entry that says what it said is kept, with what its form was made for: one chapter of a book saved is one entry made;
	# the room one coming opens is [Comings]'s, and no entry)
	var held := {}
	for c in _box.get_children():
		if c is EntryCard and c != own and not _standing.values().has(c) and not c.is_queued_for_deletion():
			held[String(c.get_meta("key"))] = c
	for i in _copies.size():
		if _copies[i].own():
			continue
		var says := _says(_copies[i], i)
		var e: EntryCard = held.get(_copies[i].key)
		if e != null and not says.is_empty() and String(e.get_meta("says")) == says:
			held.erase(_copies[i].key)
			_copies[i] = e.get_meta("copy")
		else:
			e = _entry(_copies[i])
			e.set_meta("says", says)
			e.set_meta("copy", _copies[i])
			_box.add_child(e)
		_box.move_child(e, -1)
	for c: EntryCard in held.values():
		c.queue_free()
	for e: EntryCard in _standing.values():
		_box.move_child(e, -1)
	own.selected = _chosen is String and String(_chosen).is_empty()
	own.open = own.selected
	listed.emit()


## All the entry of [param copy], [param at] in the list, is made from; "" for a corpus, which shows what an episode has too.
func _says(copy: NoteCopies.Copy, at: int) -> String:
	if copy.read == "corpus":
		return ""
	return JSON.stringify([copy.settings, copy.read, [at, _copies.size()] if NoteCopies.PRINTED_FIELDS.has(copy.read) else [],
		_counted(copy.path)["words"], _counted(copy.path)["wrong"]])


func _note() -> String:
	return String(note_path.call()) if note_path.is_valid() else ""


## The folder, the folders under it and each copy watched: any change draws the list again on the next frame.
func _watch(note: String) -> void:
	FileWatch.unwatch("", self)
	if note.is_empty():
		return
	var again := func(_p: String) -> void:
		if not _due:
			_due = true
			refresh.call_deferred()
	var dir := NoteCopies.folder_of(note)
	FileWatch.watch(dir, self, again)
	var dirs := {}
	for copy in _copies:
		if copy.own():
			continue
		var brief := copy.read == "brief"
		FileWatch.watch(copy.path, self, func(p: String) -> void:
			if brief:
				briefs_changed.emit()
			again.call(p))
		var sub := copy.path.get_base_dir()
		while sub.length() > dir.length() and not dirs.has(sub):
			dirs[sub] = true
			FileWatch.watch(sub, self, again)
			sub = sub.get_base_dir()


## What the file at [param path] holds, `{words, wrong}`, counted again only once it has changed: a book has dozens.
static func _counted(path: String) -> Dictionary:
	var stamp := FileWatch.stamp(path)
	var held: Dictionary = _counts.get(path, {})
	if String(held.get("stamp", "")) != stamp:
		var raw := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
		held = {"stamp": stamp, "words": Manuscript.word_count(NoteCopies.words_of(raw)), "wrong": NoteCopies.wrong_of(raw)}
		_counts[path] = held
	return held


## The entry of [param copy], beside the note: its name, how it is read and its words; opened, its settings and what can be done
## with it.
func _entry(copy: NoteCopies.Copy) -> EntryCard:
	var read: Dictionary = NoteCopies.READS[copy.read]
	var said := _counted(copy.path)
	var words := int(said["words"])
	var line := ScriptWriter.count_of(words, "word")
	var wrong := String(said["wrong"])
	if not wrong.is_empty():
		line += " · ⚠ settings of its own"
	if copy.read == "corpus":
		var n := NoteCopies.lines_of(FileAccess.get_file_as_string(copy.path)).size()
		line += " · %d line%s" % [n, "" if n == 1 else "s"]
		var by := String(copy.setting("crowd"))
		if not by.is_empty():
			line += " · " + ("the episode's own" if by == NoteCopies.EPISODE_CROWD else String(Crowd.files().get(by, by)))
	var printed := NoteCopies.PRINTED_FIELDS.has(copy.read)
	if printed and not String(copy.setting("bound")).is_empty():
		line += " · in the %s alone" % String(Binding.labels().get(copy.setting("bound"), copy.setting("bound"))).to_lower()
	var e := EntryCard.new(copy.heading() if printed else copy.title(), line, String(read["blurb"])
		+ ("\n\n" + wrong if not wrong.is_empty() else ""))
	e.set_meta("key", copy.key)
	mark(e, kind_of(copy))
	e.set_file(copy.path)
	e.on_select = _choose.bind(copy.key)
	e.on_open = _edit.bind(copy.key)
	e.selected = _chosen is String and String(_chosen) == copy.key
	e.set_remove(_remove.bind(copy.key), "Throw this %s away: its file goes to the trash, and how it is read with it."
		% String(read["label"]).to_lower())
	e.open = e.selected
	e.fill_on_open(func() -> void: _fill(e, copy))
	return e


## Entry [param key] selected, what can be done with it shown under it.
func _choose(key: String) -> void:
	_mark(key)
	chose.emit()


## No entry here selected: another on the card is.
func leave() -> void:
	_mark(null)


## Whether an entry here is the one selected.
func chosen() -> bool:
	return _chosen != null


func _mark(key: Variant) -> void:
	NameRows.settle(_box)
	_chosen = key
	for c in _box.get_children():
		var e := c as EntryCard
		e.selected = key is String and String(e.get_meta("key")) == String(key)
		e.open = e.open or (e.selected and e.opens())
	fold(_box)


## The entries of [param box] not selected folded, once a double click would be over: folding moves the entries under them.
static func fold(box: Container) -> void:
	if box.is_inside_tree():
		await box.get_tree().create_timer(FOLDS).timeout
	if not is_instance_valid(box):
		return
	for c in box.get_children():
		if not (c as EntryCard).selected:
			(c as EntryCard).open = false


## What an opened copy shows: its name, to rename it, and how it is read (a corpus's voice, how often, how loud).
func _fill(e: EntryCard, copy: NoteCopies.Copy) -> void:
	for c in e.options.get_children():
		c.queue_free()
	e.options.add_child(NameRows.new({"name": {"label": "Name",
		"tip": "Its name in the folder beside the note (a folder in it, `people/vendor`, is made)."}},
		func(_k: String) -> String: return copy.title(),
		func(_k: String, t: String) -> String:
			_rename(copy.key, t)
			return "", SchemaForm.LABEL_W))
	var rows := {"read": (NoteCopies.FIELDS["read"] as Dictionary).duplicate(true)}
	var labels := {}
	var offered: Array = []
	for k: String in (rows["read"] as Dictionary)["options"]:
		if k == copy.read or _offers_read(k):
			offered.append(k)
			labels[k] = String((NoteCopies.READS[k] as Dictionary)["label"])
	(rows["read"] as Dictionary)["options"] = offered
	(rows["read"] as Dictionary)["labels"] = labels
	if NoteCopies.PRINTED_FIELDS.has(copy.read):
		e.options.add_child(_movers(copy.key))
		for f: String in NoteCopies.PRINTED_FIELDS[copy.read]:
			if f != "bound" or _offers_read("page"):
				rows[f] = (NoteCopies.FIELDS[f] as Dictionary).duplicate(true)
		(rows["title"] as Dictionary)["placeholder"] = NoteCopies.heading_of(copy.key)
		if rows.has("bound"):
			var in_all: Dictionary = rows["bound"]
			in_all["type"] = "choice"
			in_all["options"] = [""] + Binding.labels().keys()
			in_all["labels"] = {"": "Every binding"}
			(in_all["labels"] as Dictionary).merge(Binding.labels())
	if copy.read == "corpus":
		var crowds := Crowd.files()
		var crowded := crowds.has(String(copy.setting("crowd")))
		var joined := String(copy.setting("crowd")) == NoteCopies.EPISODE_CROWD
		for f: String in (NoteCopies.JOINED_FIELDS if joined else NoteCopies.CROWD_FIELDS if crowded
			else NoteCopies.CORPUS_FIELDS):
			rows[f] = (NoteCopies.FIELDS[f] as Dictionary).duplicate(true)
		var said_by: Dictionary = rows["crowd"]
		said_by["type"] = "choice"
		said_by["options"] = ["", NoteCopies.EPISODE_CROWD] + crowds.keys()
		said_by["labels"] = {"": "One voice", NoteCopies.EPISODE_CROWD: "The episode's crowd"}
		(said_by["labels"] as Dictionary).merge(crowds)
		var heard: Dictionary = rows["only"]
		var kept := int(copy.setting("only"))
		var open: int = episode.call() if episode.is_valid() else 0
		heard["type"] = "choice"
		heard["default"] = "0"
		heard["options"] = ["0"]
		heard["labels"] = {"0": "Every episode"}
		for seed: int in [open, kept]:
			if seed != 0:
				heard["options"] = (heard["options"] as Array) \
					+ ([str(seed)] if not (heard["options"] as Array).has(str(seed)) else [])
				heard["labels"][str(seed)] = "This episode alone" if seed == open else "Episode #%d alone" % seed
		var names: PackedStringArray = voices.call() if voices.is_valid() else PackedStringArray()
		if not names.is_empty():
			rows["voice"] = {"label": "Voice", "type": "choice", "options": [""] + Array(names), "labels": {"": "The first"},
				"default": "", "blurb": String((NoteCopies.FIELDS["voice"] as Dictionary)["blurb"])}
	var form := SchemaForm.bound(rows,
		func(field: String) -> Variant:
			var v: Variant = copy.settings.get(field, null)
			return str(int(v)) if field == "only" and v != null else v,
		func(field: String, value: Variant) -> void:
			_setting(copy.key, field, int(String(value)) if field == "only" else value))
	e.options.add_child(form)
	if copy.read == "corpus":
		var by := String(copy.setting("crowd"))
		if by == NoteCopies.EPISODE_CROWD:
			by = String(episode_crowd.call()) if episode_crowd.is_valid() else ""
		e.options.add_child(UsedList.new(Crowd.used(by), "How its voices are sampled"))


func _setting(key: String, field: String, value: Variant) -> void:
	var was := _read_of(key)
	_block = NoteCopies.with_setting(_block, key, field, value)
	_held = true
	if field in ["read", "crowd", "title", "bound", "stands"]:
		if field == "read" and "brief" in [was, String(value)]:
			briefs_changed.emit()
		refresh.call_deferred()
	else:
		for c in _copies:
			if c.key == key:
				c.settings = (_block.get(key, {}) as Dictionary).duplicate()


## Its place among those printed with it: ↑ and ↓, each grayed at that end.
func _movers(key: String) -> Control:
	var row := Controls.row(6)
	for by: int in [-1, 1]:
		var b := Controls.button("↑ Earlier" if by < 0 else "↓ Later", "Printed one place %s."
			% ("sooner" if by < 0 else "later"),
			_move.bind(key, by))
		b.disabled = NoteCopies.moved(_block, _copies, key, by) == _block
		row.add_child(b)
	return row


## Copy [param key] [param by] places on in the book.
func _move(key: String, by: int) -> void:
	_block = NoteCopies.moved(_block, _copies, key, by)
	_held = true
	refresh.call_deferred()


func _edit(key: String) -> void:
	if edit.is_valid():
		edit.call(key)


func _tell(line: String) -> void:
	if say.is_valid():
		say.call(line)


## A copy of the kind called [param what] ([constant ADDS]) made and opened.
func _add(what: String) -> void:
	var note := _note()
	if note.is_empty():
		_tell("Save the note into a file first: what is added is kept in the folder beside it.")
		return
	var taken := PackedStringArray()
	for c in _copies:
		taken.append(c.key)
	var with: Dictionary = ADDS[what]["with"]
	# (a chapter goes in the folder the last one is in, and after it)
	var alike := _copies.filter(func(c: NoteCopies.Copy) -> bool: return NoteCopies.PRINTED_FIELDS.has(c.read) and c.read == with.get("read"))
	var key := NoteCopies.new_key(taken, (alike[-1] as NoteCopies.Copy).key.get_base_dir().path_join(String(ADDS[what]["stem"]))
		if not alike.is_empty() else String(ADDS[what]["stem"]))
	var path := NoteCopies.folder_of(note).path_join(key)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var why := Files.write_text(path, "")
	if not why.is_empty():
		_tell("⚠  The %s could not be made: %s" % [what.to_lower(), why])
		return
	for field: String in with:
		_block = NoteCopies.with_setting(_block, key, field, with[field] if with[field] is String else Crowd.files().keys()[0])
		_held = true
	if not alike.is_empty():
		var now := NoteCopies.read(note, _block)
		while NoteCopies.moved(_block, now, key, 1) != _block:
			_block = NoteCopies.moved(_block, now, key, 1)
			now = NoteCopies.read(note, _block)
	_chosen = key
	refresh()
	_edit(key)


func _rename(from: String, asked: String) -> void:
	var to := NoteCopies.key_for(asked)
	if to.is_empty():
		_tell("⚠  A name here is a markdown file's in the folder beside the note: no hidden name, nothing outside it.")
		return
	if to == from:
		return
	var dir := NoteCopies.folder_of(_note())
	if FileAccess.file_exists(dir.path_join(to)):
		_tell("⚠  There is a file called %s already." % to)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir.path_join(to).get_base_dir()))
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(dir.path_join(from)),
		ProjectSettings.globalize_path(dir.path_join(to)))
	if err != OK:
		_tell("⚠  %s could not be renamed (error %d)." % [from, err])
		return
	_block = NoteCopies.renamed(_block, from, to)
	_held = true
	if _read_of(to) == "brief":
		briefs_changed.emit()
	if _chosen is String and String(_chosen) == from:
		_chosen = to
	refresh()


func _remove(key: String) -> void:
	var why := Files.trash(NoteCopies.folder_of(_note()).path_join(key))
	if not why.is_empty():
		_tell("⚠  %s could not be thrown away: %s" % [key, why])
		return
	var brief := _read_of(key) == "brief"
	_block = NoteCopies.without(_block, key)
	_held = true
	refresh()
	if brief:
		briefs_changed.emit()


## How copy [param key] beside the note is read, as the block says now.
func _read_of(key: String) -> String:
	return NoteCopies.read_of(_block.get(key, {}) as Dictionary if _block.get(key) is Dictionary else {})

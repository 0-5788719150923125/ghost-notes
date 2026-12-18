extends VBoxContainer
class_name CopiesList

## CopiesList - the Copies card's list of a note's copies ([NoteCopies]): an entry each ([EntryCard]), the note's own words
## first - its name, how it is read and how many words it has. A click selects a copy, the next opens the Copies editor on it
## ([ScriptWriter], a tab each); selected, one beside the note shows how it is read below (Read as; a corpus's voice, how often and how loud:
## [constant NoteCopies.FIELDS]) and its name, to rename it; its × throws its file away to the trash, its settings with it. "+
## Copy" makes a new one beside the note and opens it.
##
## Its block is the note's `copies:` ([constant KEY]), handed to the panel's autosave by [method capture] and taken from the note
## by [method apply], as every card's; a note that never had one is given none until a copy's settings change. The folder is
## read as the list is drawn, and again whenever it or a copy in it changes ([FileWatch]). A copy carrying settings of its own
## says so on its line (one note, one world).

const KEY := NoteCopies.BLOCK
## Seconds after a click before the entry it left folds: past a desktop's double click.
const FOLDS := 0.6
## The list was drawn again: the copies may be others ([method copies]).
signal listed
## What the copies read as a brief say changed: one's words, a copy read as one or no longer, one renamed or thrown away.
signal briefs_changed

## The note's file: `() -> String`, "" while it has none.
var note_path := Callable()
## Whether the note's own words are a show's brief: `() -> bool`.
var brief_own := Callable()
## The names of the note's voices, a corpus's Voice chosen among them: `() -> PackedStringArray`.
var voices := Callable()
## The number of the episode open, a corpus kept to it alone: `() -> int`, 0 for none.
var episode := Callable()
## Opens the editor at a copy: `(key: String) -> void`, "" the note's own words.
var edit := Callable()
## Something said to the person: `(line: String) -> void`.
var say := Callable()

var _block := {}
## Whether the block is the panel's to write: the note had one, or a setting here changed.
var _held := false
var _copies: Array[NoteCopies.Copy] = []
var _box: VBoxContainer
## The key of the copy selected, kept as the list is drawn again; null for none.
var _chosen: Variant = null
var _due := false


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	add_child(_box)
	var add := Button.new()
	add.text = "+ Copy"
	add.tooltip_text = "A new copy of the note's world: a markdown file in the folder beside the note, opened in the editor."
	add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add.pressed.connect(_add)
	add_child(add)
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
	var note := _note()
	_copies = NoteCopies.read(note, _block, bool(brief_own.call()) if brief_own.is_valid() else false) if not note.is_empty() \
		else ([] as Array[NoteCopies.Copy])
	_watch(note)
	if _box != null:
		for c in _box.get_children():
			c.queue_free()
		# (a list of the note's words alone is the card itself: its entry stands once a copy is beside it)
		for copy in _copies:
			if not copy.own() or _copies.size() > 1:
				_box.add_child(_entry(copy))
	listed.emit()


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


## Copy [param copy]'s entry: its name, how it is read and its words; opened, its settings and what can be done with it.
func _entry(copy: NoteCopies.Copy) -> EntryCard:
	var read: Dictionary = NoteCopies.READS[copy.read]
	var raw := FileAccess.get_file_as_string(copy.path) if FileAccess.file_exists(copy.path) else ""
	var words := Manuscript.word_count(NoteCopies.words_of(raw))
	var line := "%s · %d word%s" % [String(read["label"]), words, "" if words == 1 else "s"]
	var wrong := NoteCopies.wrong_of(raw) if not copy.own() else ""
	if not wrong.is_empty():
		line += " · ⚠ settings of its own"
	if copy.read == "corpus":
		var n := NoteCopies.lines_of(raw).size()
		line += " · %d line%s" % [n, "" if n == 1 else "s"]
	var e := EntryCard.new(copy.title(), line, String(read["blurb"]) + ("\n\n" + wrong if not wrong.is_empty() else ""))
	e.set_meta("key", copy.key)
	e.on_select = _choose.bind(copy.key)
	e.on_open = _edit.bind("" if copy.own() else copy.key)
	e.selected = _chosen is String and String(_chosen) == copy.key
	if copy.own():
		return e
	e.set_remove(_remove.bind(copy.key), "Throw this copy away: its file goes to the trash, and how it is read with it.")
	e.open = e.selected
	e.fill_on_open(func() -> void: _fill(e, copy))
	return e


## Copy [param key] selected, how it is read shown under it. The one it was before folds once a double click would be over: folding
## moves the entries under it.
func _choose(key: String) -> void:
	_chosen = key
	for c in _box.get_children():
		var e := c as EntryCard
		if e != null:
			e.selected = String(e.get_meta("key")) == key
			e.open = e.open or (e.selected and e.opens())
	await get_tree().create_timer(FOLDS).timeout
	for c in _box.get_children():
		var e := c as EntryCard
		if e != null and not e.selected:
			e.open = false


## What an opened copy shows: how it is read (a corpus's voice, how often, how loud) and its name, to rename it.
func _fill(e: EntryCard, copy: NoteCopies.Copy) -> void:
	for c in e.options.get_children():
		c.queue_free()
	var rows := {"read": (NoteCopies.FIELDS["read"] as Dictionary).duplicate(true)}
	var labels := {}
	for k: Variant in (rows["read"] as Dictionary)["options"]:
		labels[k] = String((NoteCopies.READS[k] as Dictionary)["label"])
	(rows["read"] as Dictionary)["labels"] = labels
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
	var row := Controls.row(6)
	e.options.add_child(row)
	var name := LineEdit.new()
	name.text = copy.key
	name.tooltip_text = "Its name in the folder beside the note (a folder in it, `people/vendor`, is made). Enter renames it."
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.text_submitted.connect(func(t: String) -> void: _rename(copy.key, t))
	row.add_child(name)


func _setting(key: String, field: String, value: Variant) -> void:
	var was := _read_of(key)
	_block = NoteCopies.with_setting(_block, key, field, value)
	_held = true
	if field in ["read", "crowd"]:
		if field == "read" and "brief" in [was, String(value)]:
			briefs_changed.emit()
		refresh.call_deferred()
	else:
		for c in _copies:
			if c.key == key:
				c.settings = (_block.get(key, {}) as Dictionary).duplicate()


func _edit(key: String) -> void:
	if edit.is_valid():
		edit.call(key)


func _tell(line: String) -> void:
	if say.is_valid():
		say.call(line)


func _add() -> void:
	var note := _note()
	if note.is_empty():
		_tell("Save the note into a file first: its copies are kept in the folder beside it.")
		return
	var taken := PackedStringArray()
	for c in _copies:
		taken.append(c.key)
	var key := NoteCopies.new_key(taken)
	var path := NoteCopies.folder_of(note).path_join(key)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var why := Files.write_text(path, "")
	if not why.is_empty():
		_tell("⚠  The copy could not be made: %s" % why)
		return
	_chosen = key
	refresh()
	_edit(key)


func _rename(from: String, asked: String) -> void:
	var to := NoteCopies.key_for(asked)
	if to.is_empty():
		_tell("⚠  A copy is a markdown file in the folder beside the note: no hidden name, nothing outside it.")
		return
	if to == from:
		return
	var dir := NoteCopies.folder_of(_note())
	if FileAccess.file_exists(dir.path_join(to)):
		_tell("⚠  There is a copy called %s already." % to)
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

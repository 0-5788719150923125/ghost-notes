extends HBoxContainer
class_name NoteKept

## NoteKept - what is kept of a note, on its Body card, the card every note has:
##
##   - Cache opens the folder of what is made for what the note shows: the picked episode's, else the note's own.
##   - Restore... lists every state it can go back to, newest first, each its moment and what changed: the note's every save
##     ([NoteHistory], kept as the note's file is written), its storyboard's every state ([method NoteHistory.record_data])
##     and, where it shows an episode, that episode's step versions ([method EpisodeFeed.versions]) and every state of what it
##     keeps of its own ([EpisodeOwn]: its things moved, locked, swapped). Going back keeps what stood: the note, storyboard or
##     episode's things put back is kept as its newest state, a step put back sends what stood a version back - so the list only
##     grows.
##   - Ctrl+Z and Ctrl+Y walk that timeline a change at a time, among a person's changes to the app's settings and the steps of
##     the note's things' store ([member things]: each value set, put back in the store with no file written and read back; a
##     save that changed nothing else is no step of its own, [method Things.held_alone]) by time: the
##     keys and the session's cursor ([UndoCursor]) are the [Shell]'s, this the note's keeper there ([method claim_undo]) -
##     its states listed ([method entries]), one put back ([method put_back]), what is waiting written first ([method
##     settle]). What an undo puts back is kept as an entry and never taken as a change. What was undone is said where the
##     panel says what it did ([member say]).
##
## Handed by its panel: the note's [member doc], where its cache is ([member cache_dir]) and its history
## ([member history_dir]), its storyboard's ([member board_history], [member board_restore]), the episode it
## shows ([member feed]) and its things' store ([member things]). Never written from a process that may not write the author's
## things.

## The note's source: what is put back is written through it, and each of its writes is kept.
var doc: DocSource
## What the note sets on its things ([Things]): its steps walked with the rest, each put back in it.
var things: Things = null
## () -> String: the folder of what is made for what the note shows now.
var cache_dir: Callable = Callable()
## () -> String: where the note's saved states are kept ("" for a note with no file).
var history_dir: Callable = Callable()
## () -> String: where the note's storyboard's states are kept ("" for none).
var board_history: Callable = Callable()
## (data: Dictionary) -> String: a storyboard state put back as the note's storyboard; "" done, else why not.
var board_restore: Callable = Callable()
## () -> EpisodeFeed: the episode the note shows, null for none.
var feed: Callable = Callable()
## () -> void: something was put back.
var after: Callable = Callable()
## (text: String) -> void: what an undo or a redo did, or why it did nothing, said on the panel.
var say: Callable = Callable()
## () -> void: the episode's own things as its folder now holds them, taken by the open cards and the playing show (a state of
## them put back).
var own_taken: Callable = Callable()

var _window: AcceptDialog = null
var _list: VBoxContainer
var _saves_for_test := false


func _init() -> void:
	add_theme_constant_override("separation", 6)
	var cache := Button.new()
	cache.text = "Cache"
	cache.focus_mode = Control.FOCUS_NONE
	cache.tooltip_text = ("Open the folder of what is made for this note: the picked episode's prompts, replies, pictures and versions, "
		+ "or the note's own takes and pictures. Your note itself is wherever you keep it.")
	cache.pressed.connect(open_cache)
	add_child(cache)
	var back := Button.new()
	back.text = "Restore…"
	back.focus_mode = Control.FOCUS_NONE
	back.tooltip_text = ("Every state this note can go back to, newest first, and what changed in each: its every save, and the "
		+ "episode's steps as they stood. Going back keeps what stood now as the newest entry, so nothing is lost either way.")
	back.pressed.connect(open_restore)
	add_child(back)


func _ready() -> void:
	# Every save kept: the note as it is opened, then each time its file is written
	if doc != null and not doc.written.is_connected(keep_now):
		doc.written.connect(keep_now)
	keep_now()
	# ...the timeline as the note opens on it, so what changes from here is told from what stood
	_claim()


func _exit_tree() -> void:
	var sh := Shell.of(self)
	if sh != null:
		sh.release_undo(self)


## This note's keeper handed to the shell's undo ([method Shell.claim_undo]), which takes the timeline as it stands.
func _claim() -> void:
	var sh := Shell.of(self)
	if sh != null:
		sh.claim_undo(self, {"entries": entries, "put_back": put_back, "settle": settle, "may": _may_write, "say": _say})


## A test's process is read-only: this one keeps and puts back all the same, in a note the test made its own (`NoteStore.root`,
## `NoteUpload.root`). Nothing but a test may call this.
func allow_saves_for_test() -> void:
	_saves_for_test = true
	keep_now()
	_claim()


func _may_write() -> bool:
	return _saves_for_test or not Settings.is_read_only()


## The note's file, as it stands, kept in its history (the same as the newest is kept once). "" kept, else why not.
func keep_now() -> String:
	if doc == null or not doc.is_sync() or not _may_write():
		return "nothing is kept from here"
	var dir := String(history_dir.call()) if history_dir.is_valid() else ""
	var path := doc.doc_path()
	if dir.is_empty() or path.is_empty() or not FileAccess.file_exists(path):
		return "the note has no file yet"
	return NoteHistory.record(dir, FileAccess.get_file_as_string(path), NoteHistory.KEPT,
		Things.held_alone if things != null else Callable())


func open_cache() -> void:
	var dir := String(cache_dir.call()) if cache_dir.is_valid() else ""
	if dir.is_empty() or Settings.is_read_only():
		return
	DirAccess.make_dir_recursive_absolute(dir)
	OS.shell_open(dir)


## Every state to go back to, newest first: `[{at, where, said, note?: entry, board?: entry, own?: entry (and its folder),
## key?: an episode's version, step?: a step of the things' store}]`, each with what [UndoCursor] tells it by: its `id`, its
## `store` and `group`, and whether it is a state a change `replaced` (an episode's version), a `change` itself (a step of the
## store) or a `quiet` save (one whose change the store holds as a step) rather than one a change made.
func entries() -> Array:
	var out: Array = []
	var mine := "kept%d/" % get_instance_id()      # this note opened: its ids and groups none other's
	var dir := String(history_dir.call()) if history_dir.is_valid() else ""
	if not dir.is_empty():
		for e: Variant in NoteHistory.entries(dir):
			out.append({"at": float((e as Dictionary)["at"]), "where": "The note", "said": String((e as Dictionary)["said"]),
				"note": e, "id": mine + "note/" + String((e as Dictionary)["file"]), "store": mine + "note",
				"group": mine + "note", "quiet": bool((e as Dictionary).get("quiet", false))})
	if things != null:
		for st: Variant in things.steps():
			out.append(_step_entry(st as Dictionary, mine + "things"))
	var bdir := String(board_history.call()) if board_history.is_valid() else ""
	if not bdir.is_empty():
		for e: Variant in NoteHistory.entries(bdir):
			out.append({"at": float((e as Dictionary)["at"]), "where": "The storyboard",
				"said": String((e as Dictionary)["said"]), "board": e, "id": mine + "board/" + String((e as Dictionary)["file"]),
				"store": mine + "board", "group": mine + "board"})
	var f: EpisodeFeed = feed.call() if feed.is_valid() else null
	if f != null and not f.folder().is_empty():
		var own := mine + "own/" + f.folder()
		for e: Variant in NoteHistory.entries(f.folder().path_join(EpisodeOwn.HISTORY)):
			out.append({"at": float((e as Dictionary)["at"]), "where": "The episode's things",
				"said": String((e as Dictionary)["said"]), "own": e, "folder": f.folder(),
				"id": own + "/" + String((e as Dictionary)["file"]), "store": own, "group": own})
	if f != null:
		var ep := mine + "episode/" + f.folder()
		for v: Variant in f.versions():
			var key: Variant = (v as Dictionary)["key"]
			var step := String((key as Array)[0]) if key is Array and not (key as Array).is_empty() else ""
			out.append({"at": float((v as Dictionary)["at"]), "where": "The episode", "said": String((v as Dictionary)["said"]),
				"key": key, "id": ep + "/" + String((v as Dictionary).get("id", str(key))), "store": ep + "/" + step, "group": ep,
				"replaced": true})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) > float(b["at"]))
	return out


## A step of the things' store ([method Things.steps]) as an entry of the timeline, in group [param group]: a change itself, said
## as each value went.
static func _step_entry(st: Dictionary, group: String) -> Dictionary:
	var back := PackedStringArray()
	var forth := PackedStringArray()
	var changes: Array = st["changes"]
	for c: Variant in changes.slice(0, 2):
		var d: Dictionary = c
		back.append(NoteHistory.change_said(Things.place_of(d), d["after"], d["before"]))
		forth.append(NoteHistory.change_said(Things.place_of(d), d["before"], d["after"]))
	var more := " and %d more" % (changes.size() - 2) if changes.size() > 2 else ""
	return {"at": float(st["at"]), "where": "The things", "said": ", ".join(forth) + more, "id": group + "/%d" % int(st["n"]),
		"store": group, "group": group, "change": true, "step": int(st["n"]), "undid": ", ".join(back) + more,
		"redid": ", ".join(forth) + more}


## Entry [param e] ([method entries]) put back: the note's text written as its file and read back into the panel - kept as its
## newest save - the storyboard or the episode's things written as they stood and taken by what shows them, an episode's
## step version put back, or a step of the things' store put back in it, to what it was before where `undo` is set on the entry
## (a change's undo and redo name one entry), else after. "" done, else why not.
func put_back(e: Dictionary) -> String:
	if not _may_write():
		return "this session is read-only"
	var err := ""
	if e.has("step"):
		err = things.put_step(int(e["step"]), bool(e.get("undo", false))) if things != null else "the note's things are gone"
	elif e.has("note"):
		var dir := String(history_dir.call()) if history_dir.is_valid() else ""
		var text := NoteHistory.text_of(dir, e["note"])
		var path := doc.doc_path() if doc != null else ""
		if text.is_empty() or path.is_empty():
			return "that state is no longer kept"
		doc.settle()
		keep_now()
		var wrote := Files.write_text(path, text)
		if not wrote.is_empty():
			return wrote
		doc.reload()
		keep_now()
	elif e.has("own"):
		var folder := String(e["folder"])
		var text := NoteHistory.text_of(folder.path_join(EpisodeOwn.HISTORY), e["own"])
		var data: Variant = JSON.parse_string(text) if not text.is_empty() else null
		if not (data is Dictionary):
			return "that state is no longer kept"
		err = EpisodeOwn.write(folder, data as Dictionary, true)
		if err.is_empty() and own_taken.is_valid():
			own_taken.call()
	elif e.has("board"):
		var bdir := String(board_history.call()) if board_history.is_valid() else ""
		var data := NoteHistory.data_of(bdir, e["board"]) if not bdir.is_empty() else {}
		if not (data.get("sequence") is Array) or not board_restore.is_valid():
			return "that state is no longer kept"
		err = String(board_restore.call(data))
	else:
		var fe: EpisodeFeed = feed.call() if feed.is_valid() else null
		err = fe.put_back(e["key"]) if fe != null else "no episode is shown"
	if err.is_empty() and after.is_valid():
		after.call()
	return err


## Ctrl+Z, as the keys do it ([method Shell.undo]): the newest change taken back - the note's, its storyboard's, its episode's
## or a setting's. "" done, else why not (said too).
func undo() -> String:
	var sh := Shell.of(self)
	return sh.undo() if sh != null else "there is no shell to undo in"


## Ctrl+Y, as the keys do it ([method Shell.redo]). "" done, else why not (said too).
func redo() -> String:
	var sh := Shell.of(self)
	return sh.redo() if sh != null else "there is no shell to redo in"


## What is waiting written and kept, before a step is walked (a change just made is the one undone): the store's open step
## closed, the note's autosave, its file kept, the episode's things a hand is still moving.
func settle() -> void:
	if things != null:
		things.settle()
	if doc != null:
		doc.settle()
	keep_now()
	var f: EpisodeFeed = feed.call() if feed.is_valid() else null
	if f != null and not f.folder().is_empty():
		EpisodeOwn.settle(f.folder())


func _say(text: String) -> void:
	if say.is_valid():
		say.call(text)
	else:
		StatusLog.say("undo", text)


func open_restore() -> void:
	if _window == null or not is_instance_valid(_window):
		_window = AcceptDialog.new()
		_window.title = "Restore"
		_window.ok_button_text = "Close"
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(640, 420)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_list = VBoxContainer.new()
		_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(_list)
		_window.add_child(scroll)
		add_child(_window)
	_fill()
	_window.popup_centered()


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var all := entries()
	if all.is_empty():
		var none := Controls.label("Nothing is kept for this note yet: each save is, from now on.")
		_list.add_child(none)
		return
	for e: Variant in all:
		var row := HBoxContainer.new()
		var said := Label.new()
		said.text = "%s   %s: %s" % [Time.get_datetime_string_from_unix_time(int(float(e["at"])), true).substr(5, 11),
			String(e["where"]), String(e["said"])]
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		said.clip_text = true
		said.tooltip_text = String(e["said"])
		said.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_child(said)
		var go := Button.new()
		go.text = "Restore"
		go.focus_mode = Control.FOCUS_NONE
		go.pressed.connect(func() -> void:
			var err := put_back(e)
			if not err.is_empty():
				said.text = "Not put back: " + err
			else:
				_fill())
		row.add_child(go)
		_list.add_child(row)

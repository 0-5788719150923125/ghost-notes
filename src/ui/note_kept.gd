extends HBoxContainer
class_name NoteKept

## NoteKept - what is kept of a note, on its Copies card, the card every note has:
##
##   - Cache opens the folder of what is made for what the note shows: the picked episode's, else the note's own.
##   - History... opens every state there has been of the note, its storyboard and the texts of the episode it shows
##     ([HistoryWindow], [History]), and among them its pictures as they stood ([method EpisodeFeed.versions]). Going back keeps
##     what stood: whatever is put back is kept as its newest state, so the history only grows.
##   - Ctrl+Z and Ctrl+Y walk the newest of it a change at a time - the note's saves ([NoteHistory], kept as its file is
##     written), its storyboard's ([method NoteHistory.record_data]), the episode's step versions and what it keeps of its own
##     ([EpisodeOwn]: its things moved, locked, swapped) - among a person's changes to the app's settings and the steps of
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
	back.text = "History…"
	back.focus_mode = Control.FOCUS_NONE
	back.tooltip_text = HistoryWindow.TIP
	back.pressed.connect(open_history)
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
	return NoteHistory.record(dir, FileAccess.get_file_as_string(path), 0,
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
				"text": bool((v as Dictionary).get("text", false)), "replaced": true})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) > float(b["at"]))
	return out


## A step of the things' store ([method Things.steps]) as an entry of the timeline, in group [param group]: a change itself, said
## as each value went.
static func _step_entry(st: Dictionary, group: String) -> Dictionary:
	var back := PackedStringArray()
	var forth := PackedStringArray()
	var changes: Array = st["changes"]
	for d: Dictionary in changes.slice(0, 2):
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
		err = _put_note(NoteHistory.text_of(String(history_dir.call()) if history_dir.is_valid() else "", e["note"]))
	elif e.has("own"):
		var folder := String(e["folder"])
		err = _put_own(folder, NoteHistory.text_of(folder.path_join(EpisodeOwn.HISTORY), e["own"]))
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


## Every state there has been, opened ([HistoryWindow]): the note's, its storyboard's and its episode's texts from the history,
## each put back through what holds it, and among them what only this keeps - an episode's pictures as they stood.
func open_history() -> void:
	settle()
	var path := doc.doc_path() if doc != null else ""
	var places := PackedStringArray()
	if not path.is_empty():
		var key := String(HistorySources.names_of(PackedStringArray([path]))[path])
		places = PackedStringArray(["notes/" + key, "readings/%s/storyboard.json" % key])
	var f: EpisodeFeed = feed.call() if feed.is_valid() else null
	if f != null and not f.folder().is_empty() and not History.place_in(f.folder()).is_empty():
		places.append(History.place_in(f.folder()))
	HistoryWindow.open_on(self, path.get_file().get_basename(), places, put_text, _only_here, put_back)


## The entries only this keeps: the episode's pictures as they stood - and every state, while there is no history to read.
func _only_here() -> Array:
	var open := History.is_open()
	return entries().filter(func(e: Dictionary) -> bool:
		if not open:
			return not e.has("step")
		return e.has("key") and not bool(e.get("text", false)))


## The text kept at [param place] of the history put back where it came from: the note through its file, a brief beside it, its
## storyboard, the episode's things or one of its steps. "" done, else why not.
func put_text(place: String, text: String) -> String:
	if not _may_write():
		return "this session is read-only"
	var path := doc.doc_path() if doc != null else ""
	var err := ""
	if place.begins_with("notes/") and place.contains("/beside/"):
		err = Files.write_text(path.get_basename().path_join(place.substr(place.find("/beside/") + 8)), text)
	elif place.begins_with("notes/"):
		err = _put_note(text)
	elif place.begins_with("readings/"):
		var data: Variant = JSON.parse_string(text)
		err = String(board_restore.call(data)) if data is Dictionary and board_restore.is_valid() \
			else "the storyboard is not open here"
	else:
		var f: EpisodeFeed = feed.call() if feed.is_valid() else null
		if f == null or History.place_in(f.folder()) != place.get_base_dir():
			return "its episode is not the one shown"
		err = _put_own(f.folder(), text) if place.get_file() == EpisodeOwn.FILE else f.put_text(place.get_file(), text)
	if err.is_empty() and after.is_valid():
		after.call()
	return err


## The note's file made to say [param text], and read back into the panel; what stood is kept.
func _put_note(text: String) -> String:
	var path := doc.doc_path() if doc != null else ""
	if text.is_empty() or path.is_empty():
		return "that state is no longer kept"
	doc.settle()
	keep_now()
	var wrote := Files.write_text(path, text)
	if wrote.is_empty():
		doc.reload()
		keep_now()
	return wrote


## The things the episode in [param folder] keeps of its own as [param text] has them.
func _put_own(folder: String, text: String) -> String:
	var data: Variant = JSON.parse_string(text) if not text.is_empty() else null
	if not (data is Dictionary):
		return "that state is no longer kept"
	var err := EpisodeOwn.write(folder, data as Dictionary, true)
	if err.is_empty() and own_taken.is_valid():
		own_taken.call()
	return err

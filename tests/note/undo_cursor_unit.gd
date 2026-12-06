extends "res://tests/unit_ok_case.gd"

## undo_cursor_unit - Ctrl+Z and Ctrl+Y over a note's kept states ([UndoCursor]), on a timeline made here: the note's saves, its
## storyboard's states and an episode's step versions, put back as [NoteKept] would put them back.
##
##   a unit of tests/note/note_units_check.gd (`-- --only=undo_cursor_unit`)
##
## Undo puts back the state before a change - a save's store's entry before it, an episode version itself - and walks back
## change by change, though each putting back is kept as a new entry; redo walks forward again, and an episode step's redo puts
## back the state its undo kept. A store's first entry is no change: undo stops there. A note's saves from before the session
## are undone too; an episode's versions from before it was shown are not. A change made after an undo drops the redo, and what
## an undo or a redo puts back is never a change; the control, a putting back not handed back as the cursor's own is one, and
## drops the redo. Another episode shown takes its steps with it, and a step whose state is no longer kept, let go of, is passed.
##
## One timeline with the settings ([Shell]): a setting's step is a change itself, undone and redone by its own entry. A person's
## settings changed before a note opens and the note's saves from before, interleaved by time: undo walks back newest first
## across both, redo forward, and a change of either after an undo drops the redo. A note closed takes its steps with it and,
## opened again, brings its saves back as steps among the settings' by time. The control: the same timeline without its times,
## the note's save from before is taken after the setting and undone first.
##
## The things' store's own steps: a step of the store is a change itself, and a save that changed only what the store keeps
## (`quiet`) is no step, yet the state a later save's undo puts back; a quiet save after an undo drops no redo. The control: the
## same saves not quiet are steps, the store's change undone by writing the note back.

var _clock := 0.0
var _all: Array = []        # every entry, oldest first
var _timed := true          # whether each entry carries its time


func _init() -> void:
	_run()


func _run() -> void:
	var c := UndoCursor.new()
	var a := _save("note", "as it was first kept")
	var b := _save("note", "look.vignette 0.4 → 0.35")
	var old_v := _version("acts", "Acts, made by the writer")
	_ok(c.take(_listed()) == 1, "the note's save from before the session is a step already done; the episode's version is not")
	var cc := _save("note", "intro 5 → 3")
	var d := _save("board", "as it was first kept")
	var e := _save("board", "sequence.0.hold 4 → 6")
	var v1 := _version("acts", "Acts, yours")
	_ok(c.take(_listed()) == 3 and c.counts() == Vector2i(4, 0), "each change is a step: %s" % str(c.counts()))
	# undo: the episode's step - its version put back, the state it replaced kept by the putting back
	var u := c.undo_step()
	_ok(String(u["put"]) == v1, "undo puts an episode step's version back")
	var v2 := _version("acts", "Acts, yours (kept as it stood)")
	c.undone(_listed())
	u = c.undo_step()
	_ok(String(u["put"]) == d, "undo after undo walks back: the storyboard's state before its change")
	var d2 := _save("board", "as it was")
	c.undone(_listed())
	u = c.undo_step()
	_ok(String(u["put"]) == b, "...then the note's save before the last change, though the undo kept a new entry")
	var b2 := _save("note", "intro 3 → 5")
	c.undone(_listed())
	u = c.undo_step()
	_ok(String(u["put"]) == a, "...then the one before that, from before the session")
	var a2 := _save("note", "look.vignette 0.35 → 0.4")
	c.undone(_listed())
	_ok(c.undo_step().is_empty() and c.counts() == Vector2i(0, 4), "a store's first entry is no change: nothing more to undo")
	# redo walks forward
	var r := c.redo_step()
	_ok(String(r["put"]) == b, "redo puts back the state after the first change")
	_save("note", "look.vignette 0.4 → 0.35")
	c.redone(_listed())
	r = c.redo_step()
	_ok(String(r["put"]) == cc, "...then the next")
	_save("note", "intro 5 → 3")
	c.redone(_listed())
	r = c.redo_step()
	_ok(String(r["put"]) == e, "...the storyboard's")
	_save("board", "sequence.0.hold 4 → 6")
	c.redone(_listed())
	r = c.redo_step()
	_ok(String(r["put"]) == v2, "...and the episode step's state its undo kept")
	var v3 := _version("acts", "Acts, made by the writer (kept as it stood)")
	c.redone(_listed())
	_ok(c.redo_step().is_empty() and c.counts() == Vector2i(4, 0), "everything redone: nothing more to redo")
	_ok(c.take(_listed()) == 0, "the control: what undo and redo put back is never a change")
	u = c.undo_step()
	_ok(String(u["put"]) == v3, "undoing the episode step again puts back the state its redo kept")
	_version("acts", "Acts, yours (kept again)")
	c.undone(_listed())
	# a change after an undo drops the redo
	_save("note", "outro 6 → 4")
	_ok(c.take(_listed()) == 1 and c.counts() == Vector2i(4, 0) and c.redo_step().is_empty(),
		"a change made after an undo drops the redo: %s" % str(c.counts()))
	_ok(_all.size() == 17, "...never an entry: the history keeps every state (%d)" % _all.size())
	# another episode shown takes its steps with it
	_version("acts", "Acts, made again")
	_ok(c.take(_listed()) == 1 and c.counts() == Vector2i(5, 0), "an episode step made again is a step")
	_all = _all.filter(func(x: Dictionary) -> bool: return String(x["group"]) != "episode/one")
	_version("acts", "Acts, as it was", "two")
	_ok(c.take(_listed()) == 0 and c.counts() == Vector2i(4, 0),
		"another episode shown: its versions from before are no change, and the first one's steps went with it (%s)"
		% str(c.counts()))
	_ok(not [old_v, a2, b2, d2].has(""), "every entry has an id")
	c.drop(true)
	_ok(c.counts() == Vector2i(3, 0) and String(c.undo_step()["put"]) == d,
		"a step whose state is no longer kept let go of, the next undo goes on past it")
	# the control: an undo's putting back handed on as a change (to take, never to undone) is a step, and drops the redo
	var bare := UndoCursor.new()
	bare.take(_listed())
	var steps := bare.counts().x
	_ok(not bare.undo_step().is_empty(), "a cursor that begins on this history has steps to undo (%d)" % steps)
	_save("note", "outro 4 → 6")
	bare.undone([])
	_ok(bare.counts() == Vector2i(steps - 1, 1) and bare.take(_listed()) == 1 and bare.redo_step().is_empty(),
		"the control: a putting back not handed to undone as the cursor's own is a change, and drops the redo")
	_merged(true)
	_merged(false)
	_quiet(true)
	_quiet(false)
	quit(0 if _fails == 0 else 1)


## A step of the things' store and the note's saves around it, the saves of its change alone [param quiet] (the control: not).
func _quiet(quiet: bool) -> void:
	print("-- the store's own steps" + ("" if quiet else " (the control: no quiet saves)"))
	_all = []
	_clock = 300.0
	_timed = true
	var c := UndoCursor.new()
	var n0 := _save("note", "as it was first kept")
	_ok(c.take(_listed()) == 0, "the note as it opened is no step")
	var s1 := _store_step("look.noir 0.2 → 0.4")
	var q1 := _save("note", "look.noir 0.2 → 0.4", quiet)
	var n1 := _save("note", "the words, 3 more")
	if not quiet:
		_ok(c.take(_listed()) == 3 and String(c.undo_step()["put"]) == q1,
			"the control: a save of the store's change alone is a step, its undo writing the note back (%s)" % str(c.counts()))
		return
	_ok(c.take(_listed()) == 2 and c.counts() == Vector2i(2, 0),
		"the store's step is a change, its save no step, the words' save one (%s)" % str(c.counts()))
	var u := c.undo_step()
	_ok(String(u["put"]) == q1, "the words' undo puts back the quiet save before it, the store's change kept in it")
	_save("note", "the words, 3 fewer")
	c.undone(_listed())
	u = c.undo_step()
	_ok(String(u["put"]) == s1 and bool(u.get("replaced", false)) == false and String(u["undid"]).contains("0.4 → 0.2"),
		"the store's change is undone by its own step: %s" % String(u["undid"]))
	c.undone(_listed())
	_save("note", "look.noir 0.4 → 0.2", true)
	_ok(c.take(_listed()) == 0 and c.counts() == Vector2i(0, 2) and String(c.redo_step()["put"]) == s1,
		"a quiet save after it drops no redo, and redo makes the store's change again first")
	_ok(not n0.is_empty() and not n1.is_empty(), "every entry has an id")


## A step of the things' store, as [NoteKept] lists it: a change itself. Its id.
func _store_step(said: String) -> String:
	_clock += 1.0
	var id := "things/%d" % int(_clock)
	var parts := said.split(" ")
	_all.append({"id": id, "store": "things", "group": "things", "said": said, "where": "The things", "change": true,
		"undid": "%s %s → %s" % [parts[0], parts[3], parts[1]], "redid": said, "at": _clock})
	return id


## The settings' steps and a note's saves on one timeline, each entry at its time ([param timed]; the control, none at all).
func _merged(timed: bool) -> void:
	print("-- one timeline with the settings" + ("" if timed else " (the control: no times)"))
	_all = []
	_clock = 100.0
	_timed = timed
	var c := UndoCursor.new()
	var n0 := _save("note", "as it was first kept")
	var n1 := _save("note", "intro 2 → 3")
	var s1 := _setting("live_supersample", "1.0", "2.0")
	_ok(c.take(_listed(false)) == 1 and c.counts() == Vector2i(1, 0), "a setting changed on the notes list is a step")
	_ok(c.take(_listed()) == 1 and c.counts() == Vector2i(2, 0), "the note opened brings its save from before as a step")
	if not timed:
		_ok(String(c.undo_step()["put"]) == n0,
			"the control: without times, the note's save from before is taken after the setting, and undone first")
		return
	var n2 := _save("note", "outro 4 → 6")
	var s2 := _setting("live_anisotropy", "2", "4")
	_ok(c.take(_listed()) == 2 and c.counts() == Vector2i(4, 0), "a save and a setting changed after it are steps")
	# undo walks back newest first across both
	var order: Array = []
	for i in 4:
		var u := c.undo_step()
		order.append(String(u["put"]) + ("" if String(u["undid"]).is_empty() else " (" + String(u["undid"]) + ")"))
		if String(u["store"]) == "note":
			_save("note", "as it was")        # what putting a save back keeps
		c.undone(_listed())
	_ok(String(order[0]).begins_with(s2) and String(order[0]).contains("4 → 2") and order[1] == n1
		and String(order[2]).begins_with(s1) and String(order[2]).contains("2.0 → 1.0") and order[3] == n0
			and c.undo_step().is_empty(),
		"undo walks back newest first across both, a setting's said as it went back: %s" % str(order))
	order = []
	for i in 4:
		var r := c.redo_step()
		order.append(String(r["put"]))
		if String(r["store"]) == "note":
			_save("note", "as it was")
		c.redone(_listed())
	_ok(order == [n1, s1, n2, s2] and c.redo_step().is_empty(), "redo walks forward: %s" % str(order))
	# a change of either after an undo drops the redo
	c.undone(_listed())
	_ok(c.counts() == Vector2i(3, 1), "a setting undone can be redone")
	_save("note", "intro 3 → 5")
	_ok(c.take(_listed()) == 1 and c.redo_step().is_empty() and c.counts() == Vector2i(4, 0),
		"a save after it drops the setting's redo")
	_ok(String(c.undo_step()["store"]) == "note", "...and is the next undone")
	c.undone(_listed().slice(0, 0))
	_setting("live_occlusion", "2", "4")
	_ok(c.take(_listed()) == 1 and c.redo_step().is_empty(), "a setting changed after a save undone drops the save's redo")
	# the note closed and opened again (the anisotropy's step went with the redo a save dropped)
	c.take(_listed(false))
	_ok(c.counts() == Vector2i(2, 0), "the note closed takes its steps with it, the settings' two kept (%s)" % str(c.counts()))
	var saves := _all.filter(func(e: Dictionary) -> bool: return String(e["group"]) == "note").size()
	_ok(c.take(_listed()) == saves - 1 and c.counts().x == saves + 1 and String(c.undo_step()["store"]) == "settings",
		"opened again, each of its saves after the first is a step among the settings' by time, the newest setting undone "
		+ "first (%d steps)" % c.counts().x)


## A save of [param store] ("note" or "board"): a state after a change, or ([param quiet]) one whose change the things' store
## holds as a step. Its id.
func _save(store: String, said: String, quiet := false) -> String:
	_clock += 1.0
	var id := "%s/%d" % [store, int(_clock)]
	_all.append({"id": id, "store": store, "group": store, "said": said, "where": store, "replaced": false,
		"at": _clock if _timed else 0.0, "quiet": quiet})
	return id


## A version of [param step] of episode [param ep]: a state a change replaced. Its id.
func _version(step: String, said: String, ep := "one") -> String:
	_clock += 1.0
	var id := "episode/%s/%s/v%d" % [ep, step, int(_clock)]
	_all.append({"id": id, "store": "episode/%s/%s" % [ep, step], "group": "episode/" + ep, "said": said, "where": "The episode",
		"replaced": true, "at": _clock})
	return id


## A person's step of the settings, as the shell lists it: [param key] from [param before] to [param after]. Its id.
func _setting(key: String, before: String, after: String) -> String:
	_clock += 1.0
	var id := "settings/%d" % int(_clock)
	_all.append({"id": id, "store": "settings", "group": "settings", "said": "graphics.%s %s → %s" % [key, before, after],
		"where": "Settings", "change": true, "undid": "graphics.%s %s → %s" % [key, after, before],
		"redid": "graphics.%s %s → %s" % [key, before, after], "at": _clock if _timed else 0.0})
	return id


## The timeline, newest first, as the shell lists it ([param note_open] false: the settings' alone).
func _listed(note_open := true) -> Array:
	var out := _all.filter(func(e: Dictionary) -> bool: return note_open or String(e["group"]) == "settings")
	out.reverse()
	return out

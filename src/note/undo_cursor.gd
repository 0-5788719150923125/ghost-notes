extends RefCounted
class_name UndoCursor

## UndoCursor - Ctrl+Z and Ctrl+Y over one timeline ([Shell]): a person's changes to the app's settings and, while a note is
## open, what is kept of it ([NoteKept]: its saves, its storyboard's states, its episode's), and where the session stands
## among them.
##
## A step is one change to one store. Undone, the store's state before it is put back; redone, its state after it. The
## history only grows: what an undo or a redo puts back is kept as an entry of its own, taken here as the cursor's ([method
## undone], [method redone]) and never as a change, and a change made after an undo drops the steps it could redo - from
## here, never from the history. The steps and the cursor are in memory, the session's.
##
## Handed the timeline newest first, by time, each entry `{id, store, group, at, said, where, replaced, change, quiet, undid,
## redid}`:
## - a state after a change (a note's save, a storyboard's state): undoing the change puts back the store's entry before it;
##   a store's first entry is no change;
## - a state a change replaced (an episode step's version; `replaced`): undoing the change puts that entry back, and putting
##   it back keeps the state it replaced, which a redo puts back in turn;
## - a change itself (a setting's step, its value before and after; `change`): undoing and redoing it name the entry, its
##   keeper putting back the one value or the other; always a change made in the session;
## - a state whose change another store holds as steps of its own (`quiet`: a note's save that changed only what its things'
##   store keeps): no step, but the state a later change of its store puts back.
## A group (the note, its storyboard, one episode) seen for the first time brings its states after as steps already done,
## each among the session's steps by its time (`at`), so an undo reaches back before the session; the states it replaced
## before it was seen are changes nobody can order. A group no longer listed (the note closed, another episode shown) takes
## its steps with it and is forgotten: listed again, it is seen for the first time. `undid` and `redid`, where an entry has
## them, are what an undo and a redo of its step say.
##
## Pure: no tree, no files. tests/note/undo_cursor_unit.gd holds it.

## Oldest first: `{store, group, at, said, where, undid, redid, replaced, back, forth}` - `back` the id an undo puts back,
## `forth` a redo's.
var _steps: Array[Dictionary] = []
## How many of the steps are done; those after it are what a redo puts back.
var _at := 0
## Every entry accounted for, id -> its group: a change taken, a state already there when its group was first seen, or the
## cursor's own.
var _seen := {}
## Every group seen, by name.
var _groups := {}


## [param entries] taken (newest first): each one not seen before is a change, a step done, and a change drops the steps that
## could be redone; a group seen for the first time brings its states as steps done before, by time, dropping nothing. A
## group not listed takes its steps with it. How many steps were taken.
func take(entries: Array) -> int:
	var listed := {}
	for e: Variant in entries:
		listed[String((e as Dictionary).get("group", ""))] = true
	_drop_unlisted(listed)
	var fresh: Array[Dictionary] = []
	var early: Array[Dictionary] = []   # of a group first seen: done before, among the steps by time
	var before := {}                 # store -> the id of its entry walked last, oldest first
	for i in range(entries.size() - 1, -1, -1):
		var e: Dictionary = entries[i]
		var id := String(e.get("id", ""))
		var store := String(e.get("store", ""))
		var group := String(e.get("group", ""))
		var was := String(before.get(store, ""))
		before[store] = id
		if id.is_empty() or _seen.has(id):
			continue
		_seen[id] = group
		if bool(e.get("quiet", false)):
			continue
		var replaced := bool(e.get("replaced", false))
		var change := bool(e.get("change", false))
		var first := not _groups.has(group)
		if (replaced and first) or (not replaced and not change and was.is_empty()):
			continue
		var step := {"store": store, "group": group, "at": float(e.get("at", 0.0)), "said": String(e.get("said", "")),
			"where": String(e.get("where", "")), "undid": String(e.get("undid", "")), "redid": String(e.get("redid", "")),
			"replaced": replaced, "back": id if replaced or change else was, "forth": id if change else ("" if replaced else id)}
		if first and not change:
			early.append(step)
		else:
			fresh.append(step)
	for g: Variant in listed:
		_groups[g] = true
	if not fresh.is_empty():
		_steps.resize(_at)
		_steps.append_array(fresh)
		_at = _steps.size()
	for st: Dictionary in early:
		var i := _at
		while i > 0 and float(_steps[i - 1]["at"]) > float(st["at"]):
			i -= 1
		_steps.insert(i, st)
		_at += 1
	return fresh.size() + early.size()


## The step an undo would take back, with `put`: the id of the entry to put back. {} with nothing to undo.
func undo_step() -> Dictionary:
	if _at <= 0:
		return {}
	var s: Dictionary = _steps[_at - 1].duplicate()
	s["put"] = s["back"]
	return s


## The step a redo would make again, with `put` ("" where the state it made is no longer kept). {} with nothing to redo.
func redo_step() -> Dictionary:
	if _at >= _steps.size():
		return {}
	var s: Dictionary = _steps[_at].duplicate()
	s["put"] = s["forth"]
	return s


## The step [method undo_step] named is undone: [param entries], the timeline after it was put back, holds what the putting
## back kept - the cursor's own, never a change. A state it replaced is what a redo puts back.
func undone(entries: Array) -> void:
	if _at <= 0:
		return
	var s: Dictionary = _steps[_at - 1]
	var kept := _own(entries, String(s["store"]))
	if bool(s["replaced"]) and not kept.is_empty():
		s["forth"] = kept
	_at -= 1


## The step [method redo_step] named is made again: [param entries] as in [method undone]. A state it replaced is what an undo
## puts back.
func redone(entries: Array) -> void:
	if _at >= _steps.size():
		return
	var s: Dictionary = _steps[_at]
	var kept := _own(entries, String(s["store"]))
	if bool(s["replaced"]) and not kept.is_empty():
		s["back"] = kept
	_at += 1


## The step [method undo_step] ([param back]) or [method redo_step] named let go of, its state no longer kept: the next undo or
## redo goes on past it.
func drop(back: bool) -> void:
	if back and _at > 0:
		_steps.remove_at(_at - 1)
		_at -= 1
	elif not back and _at < _steps.size():
		_steps.remove_at(_at)


## How many steps an undo can take back, and how many a redo can make again.
func counts() -> Vector2i:
	return Vector2i(_at, _steps.size() - _at)


## Every entry of [param entries] not seen before taken as the cursor's own; the newest of them in [param store], "" for none.
func _own(entries: Array, store: String) -> String:
	var newest := ""
	for e: Variant in entries:
		var id := String((e as Dictionary).get("id", ""))
		if id.is_empty() or _seen.has(id):
			continue
		_seen[id] = String((e as Dictionary).get("group", ""))
		if newest.is_empty() and String((e as Dictionary).get("store", "")) == store:
			newest = id
	return newest


func _drop_unlisted(listed: Dictionary) -> void:
	var kept: Array[Dictionary] = []
	var at := _at
	for i in _steps.size():
		if listed.has(String(_steps[i]["group"])):
			kept.append(_steps[i])
		elif i < _at:
			at -= 1
	_steps = kept
	_at = at
	for g: Variant in _groups.keys():
		if not listed.has(g):
			_groups.erase(g)
	for id: Variant in _seen.keys():
		if not listed.has(_seen[id]):
			_seen.erase(id)

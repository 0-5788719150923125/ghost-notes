extends RefCounted

## UndoWalk - the [Shell]'s undo and redo: one timeline ([UndoCursor]), in memory, of a person's changes to the app's settings
## ([method Settings.steps]) and of what each keeper hands in ([method claim]: an open note's [NoteKept]), ordered by time,
## and the walk along it - what is waiting written settled first, the step's state put back by whoever keeps it, what that
## kept handed to the cursor as its own, and what it did said. Loaded by path when Ctrl+Z is first pressed or a note first
## opens, so a launch never compiles it.

var _undo := UndoCursor.new()
## owner -> its keeper: `{entries: () -> Array, put_back: (entry) -> String, settle: () -> void, may: () -> bool,
## say: (text) -> void}` ([method Shell.claim_undo]).
var _undo_claims := {}


## [param owner]'s keeper walked with the rest from now on, the timeline taken as it stands.
func claim(owner: Object, keeper: Dictionary) -> void:
	_undo_claims.erase(owner)
	_undo_claims[owner] = keeper
	_undo.take(_undo_entries())


## [param owner]'s keeper let go of, and its steps with it.
func release(owner: Object) -> void:
	if _undo_claims.erase(owner):
		_undo.take(_undo_entries())


## The keepers that may write now.
func keepers() -> Array:
	return _keepers()


## The keepers that may write, oldest claim first (the ones gone let go of).
func _keepers() -> Array:
	var out: Array = []
	for owner: Variant in _undo_claims.keys():
		if not is_instance_valid(owner):
			_undo_claims.erase(owner)
			continue
		var may: Variant = (_undo_claims[owner] as Dictionary).get("may")
		if not (may is Callable) or not (may as Callable).is_valid() or bool((may as Callable).call()):
			out.append(owner)
	return out


## The one timeline, newest first: the settings' steps and every keeper's states, each marked with its keeper.
func _undo_entries() -> Array:
	var out: Array = []
	if Settings.records():
		for st: Variant in Settings.steps():
			out.append(_setting_entry(st as Dictionary))
	for owner: Variant in _keepers():
		var listed: Callable = (_undo_claims[owner] as Dictionary).get("entries", Callable())
		for e: Variant in (listed.call() if listed.is_valid() else []):
			(e as Dictionary)["keeper"] = owner
			out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("at", 0.0)) > float(b.get("at", 0.0)))
	return out


## A step of the settings ([method Settings.steps]) as an entry of the timeline: a change itself, said as each setting went.
static func _setting_entry(st: Dictionary) -> Dictionary:
	var back := PackedStringArray()
	var forth := PackedStringArray()
	var changes: Array = st["changes"]
	for c: Variant in changes.slice(0, 2):
		var d: Dictionary = c
		var name := "%s.%s" % [d["section"], d["key"]]
		back.append("%s %s → %s" % [name, _shown_value(d["after"]), _shown_value(d["before"])])
		forth.append("%s %s → %s" % [name, _shown_value(d["before"]), _shown_value(d["after"])])
	var more := " and %d more" % (changes.size() - 2) if changes.size() > 2 else ""
	return {"id": "settings/%d" % int(st["n"]), "store": "settings", "group": "settings", "at": float(st["at"]),
		"where": "Settings", "said": ", ".join(forth) + more, "change": true, "setting": int(st["n"]),
		"undid": ", ".join(back) + more, "redid": ", ".join(forth) + more}


static func _shown_value(v: Variant) -> String:
	if v == null:
		return "unset"
	var t := str(v)
	if v is Dictionary or v is Array:
		t = JSON.stringify(v)
	return t if t.length() <= 40 else t.left(39) + "…"


## A step of the timeline walked [param back] or forth: what is waiting written first (a change just made is the one undone),
## the state the step names put back by its keeper, and what that kept handed to the cursor as its own.
func walk(back: bool) -> String:
	var verb := "undo" if back else "redo"
	var keepers := _keepers()
	if keepers.is_empty() and not Settings.records():
		return _told("Not %s: this session is read-only." % ("undone" if back else "redone"), "this session is read-only")
	for owner: Variant in keepers:
		var settle: Variant = (_undo_claims[owner] as Dictionary).get("settle")
		if settle is Callable and (settle as Callable).is_valid():
			(settle as Callable).call()
	Settings.settle()
	var entries := _undo_entries()
	_undo.take(entries)
	var s := _undo.undo_step() if back else _undo.redo_step()
	if s.is_empty():
		return _told("Nothing to %s." % verb, "nothing to " + verb)
	var e := {}
	for x: Variant in entries:
		if String((x as Dictionary)["id"]) == String(s["put"]):
			e = x
	var err := "that state is no longer kept"
	if e.is_empty():
		# ...a state gone from its history (an episode keeps a few versions) is let go of, so the next press goes on past it
		_undo.drop(back)
	elif e.has("setting"):
		err = Settings.put_step(int(e["setting"]), back)
	else:
		# (a change's undo and redo name one entry: its keeper is told which)
		e["undo"] = back
		var put: Variant = (_undo_claims.get(e["keeper"], {}) as Dictionary).get("put_back")
		err = String((put as Callable).call(e)) if put is Callable and (put as Callable).is_valid() else err
	if not err.is_empty():
		return _told("Not %s: %s" % ["undone" if back else "redone", err], err)
	if back:
		_undo.undone(_undo_entries())
	else:
		_undo.redone(_undo_entries())
	var said := String(s["undid"] if back else s["redid"])
	if said.is_empty():
		var where := String(s["where"])
		said = String(s["said"]) if where == "The note" else "%s, %s" % [where.to_lower(), String(s["said"])]
	_told("%s: %s" % ["Undid" if back else "Redid", said], "")
	return ""


## [param text] said where the newest keeper says what it did, else in the log. Returns [param err].
func _told(text: String, err: String) -> String:
	var said := Callable()
	for owner: Variant in _undo_claims.keys():
		if is_instance_valid(owner):
			var say: Variant = (_undo_claims[owner] as Dictionary).get("say")
			if say is Callable and (say as Callable).is_valid():
				said = say
	if said.is_valid():
		said.call(text)
	else:
		StatusLog.say("undo", text)
	return err

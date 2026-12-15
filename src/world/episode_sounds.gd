extends ShowSounds
class_name EpisodeSounds

## EpisodeSounds - the sounds an episode's acts call, as classes ([SoundClasses]): one for each verb on a thing (`tap piece`), or
## what a thing makes of its own (`slosh piece`), each a generator every act that calls it is heard through, its calls made from
## their acts' motion ([HandsHeard]). The Sound card lists them ([MadeSounds]) and a row of the Pipeline card makes each again.
##
## EACH EPISODE KEEPS ITS OWN LIST (the hands' `sounds`), each a version in the library: one an act calls is put on it as it is
## first planned; a new episode begins with the last's, and Generate makes another of one whose padlock is open, or takes it off
## where no act calls it ([method anew]). Its × takes it off this episode alone, its acts silent here, and the Dex brings it back
## ([method attach]).
##
## ANOTHER PERFORMANCE of one is another seed, heard in every act that calls it; its Refine changes its knobs for all of them
## ([method chat_for]).
##
## Test: tests/world/kept_plan_check.gd, tests/studio/studio_live_check.gd.

## What a sound's key begins with.
const PREFIX := "sound:"

## Said to the person of what was just done.
signal told_of(text: String)

var hands: HandsHeard
var _kept_in := ""                      # the note's folder, where each one's Refine conversation is kept


func _init(by: HandsHeard, folder := "") -> void:
	hands = by
	_kept_in = folder
	hands.planned.connect(attach_called)
	hands.changed.connect(func() -> void: changed.emit())


func heading() -> String:
	return "The show's sounds, made from the hands' acts"


static func _cls(key: String) -> String:
	return key.trim_prefix(PREFIX) if key.begins_with(PREFIX) else ""


# --- as the Sound card asks of it --------------------------------------------------------------------------------------------

func sounds() -> Array:
	var out: Array = []
	for cls: String in names():
		var ks := windows_of(cls)
		var state := state_of(cls)
		var line: String = {"made": line_of(cls), "running": "being made", "failed": why_of(cls)}.get(state, "not made yet")
		out.append({"key": PREFIX + cls, "name": cls, "line": line, "tip": line_of(cls),
			"path": ProjectSettings.globalize_path(ContactSounds.wav_of(ks[0])) if state == "made" and not ks.is_empty() else ""})
	return out


func chat_of(key: String) -> TalkedOver:
	return chat_for(_cls(key))


## How loud and how muffled the sound of [param key] is heard ("": every sound's): `{db, muffle}` ([method HandsPart.levels_of]).
func level_of(key: String) -> Dictionary:
	var cls := _cls(key)
	var d: Dictionary = (hands.held["levels"] as Dictionary).get(cls if not cls.is_empty() else "all", {})
	return {"db": float(d.get("db", 0.0)), "muffle": float(d.get("muffle", 0.0))}


func set_level(key: String, db: float, muffle: float) -> void:
	var cls := _cls(key)
	var levels: Dictionary = (hands.held["levels"] as Dictionary).duplicate(true)
	levels[cls if not cls.is_empty() else "all"] = {"db": db, "muffle": muffle}
	hands.keep("levels", HandsPart.levels_of({"levels": levels}))


func locked_of(key: String) -> Variant:
	return locked(_cls(key)) if hands.makes.keeps_own() and not _cls(key).is_empty() else null


func set_locked(key: String, on: bool) -> String:
	var why := hands.makes.set_locked(SoundClasses.LOCK + _cls(key), on)
	changed.emit()
	return why


func lock_tip(key: String) -> String:
	return Rules.say("table/hands.sound_lock", {"locked": locked(_cls(key))})


func remove_off(_key: String) -> String:
	return ""


func remove(key: String) -> String:
	return take_off(_cls(key))


func remove_tip(_key: String) -> String:
	return Rules.say("table/hands.sound_remove")


func dex() -> Array:
	return [SoundClassShelf.new(attach)]


# --- the episode's list ------------------------------------------------------------------------------------------------------

## The sounds the acts call, in the order first called, none taken off the episode: as planned, else - before the plan - each
## act's verb on its thing.
func called() -> Array:
	var out: Array = []
	var row: Dictionary = hands.held.get("sounds", {})
	if hands.is_planned():
		for of: Variant in hands.of:
			for c in (of as PackedStringArray if of is PackedStringArray else PackedStringArray()):
				if not out.has(c):
					out.append(c)
	else:
		for a: Variant in hands.acts:
			var c := "%s %s" % [String((a as Dictionary)["verb"]), String((a as Dictionary)["thing"])]
			if not out.has(c):
				out.append(c)
	return out.filter(func(c: Variant) -> bool: return not SoundClasses.is_off(row, String(c)))


## The show's sounds as this episode lists them: each an act calls, then each on its list no act calls, none taken off it.
func names() -> Array:
	var row: Dictionary = hands.held.get("sounds", {})
	var out: Array = called()
	for k: Variant in row:
		if not out.has(k) and not SoundClasses.is_off(row, String(k)):
			out.append(String(k))
	return out


## Sound [param cls] as the episode has it: `{words, seed, tune, off}` ([method SoundClasses.resolve]).
func sound_of(cls: String) -> Dictionary:
	return SoundClasses.value_of(SoundClasses.resolve({cls: (hands.held.get("sounds", {}) as Dictionary).get(cls)}
		if (hands.held.get("sounds", {}) as Dictionary).has(cls) else {}), cls)


## The windows of every call of sound [param cls], in order.
func windows_of(cls: String) -> PackedStringArray:
	var out := PackedStringArray()
	for i in mini(hands.keys.size(), hands.of.size()):
		var ks: PackedStringArray = hands.keys[i] if hands.keys[i] is PackedStringArray else PackedStringArray()
		var of: PackedStringArray = hands.of[i] if hands.of[i] is PackedStringArray else PackedStringArray()
		for j in mini(ks.size(), of.size()):
			if of[j] == cls:
				out.append(ks[j])
	return out


## How many acts call sound [param cls]: as planned, else - before the plan - those whose verb on their thing it is.
func calls_of(cls: String) -> int:
	var n := 0
	if hands.is_planned():
		for of: Variant in hands.of:
			if of is PackedStringArray and (of as PackedStringArray).has(cls):
				n += 1
		return n
	for a: Variant in hands.acts:
		if "%s %s" % [String((a as Dictionary)["verb"]), String((a as Dictionary)["thing"])] == cls:
			n += 1
	return n


## Where sound [param cls] stands, every window of every call together ([constant PipelineRow.STATES]): made once every one is,
## failed where one could not be, running while one is being made, queued while its calls are planned; made where no act calls it.
func state_of(cls: String) -> String:
	var ks := windows_of(cls)
	if ks.is_empty():
		return "queued" if called().has(cls) else "made"
	var states := {}
	for k in ks:
		states[hands.maker.state_of(k)] = true
	for st: Variant in ["failed", "running", "queued", "missing"]:
		if states.has(st):
			return st
	return "made"


## Why sound [param cls] could not be made: its first window's reason.
func why_of(cls: String) -> String:
	for k in windows_of(cls):
		if not hands.maker.why(k).is_empty():
			return hands.maker.why(k)
	return ""


## What sound [param cls] is now, in words: how many acts call it in how many windows, and its knobs.
func line_of(cls: String) -> String:
	var n := calls_of(cls)
	var w := windows_of(cls).size()
	var words := String(sound_of(cls)["words"])
	var calls := "no act calls it in this episode" if n == 0 else "%d act%s%s" % [n, "" if n == 1 else "s",
		(", %d window%s" % [w, "" if w == 1 else "s"]) if w > 0 else ""]
	return "%s - %s" % [calls, words if not words.is_empty() else "as made"]


## The sounds the acts call put on the episode's list where they are not on it yet, as made (each a version in the library):
## what the next episode begins with.
func attach_called() -> void:
	var row: Dictionary = (hands.held.get("sounds", {}) as Dictionary).duplicate(true)
	var put := false
	for c: Variant in called():
		if not row.has(c):
			var ref := SoundClasses.refer(String(c), SoundClasses.made(String(c)), "as made")
			if not ref.is_empty():
				row[c] = ref
				put = true
	if put:
		hands.keep("sounds", row)


## Sound [param cls] kept as [param value] (`{words, seed}`): a version in the library, on the episode's list, made anew for this
## episode where it came unlocked from the one before; its calls made again and asked for at once.
func _put(cls: String, value: Dictionary, note: String) -> void:
	var ref := SoundClasses.refer(cls, value, note)
	if ref.is_empty():
		return
	var row: Dictionary = (hands.held.get("sounds", {}) as Dictionary).duplicate(true)
	row[cls] = ref
	hands.keep("sounds", row)
	hands.makes.kept.made_anew(SoundClasses.LOCK + cls, true)
	hands.ask_after_plan = true


## Another performance of sound [param cls]: another seed, its knobs as they are - heard in every act that calls it. The one
## before stays in the library.
func another(cls: String) -> void:
	var v := sound_of(cls)
	_put(cls, {"words": v["words"], "seed": (int(v["seed"]) + 1 + randi() % 999998) % 1000000}, "another performance")
	told_of.emit("Another performance of \"%s\": heard in every act that calls it." % cls)


## Sound [param cls] taken off this episode: its acts here are silent; it stays in the library and in every episode that keeps
## it, and the Dex brings it back. "" done.
func take_off(cls: String) -> String:
	SoundClasses.keep_made(cls)
	var row: Dictionary = (hands.held.get("sounds", {}) as Dictionary).duplicate(true)
	row[cls] = {"off": true}
	hands.keep("sounds", row)
	return ""


## The sound kept in the library as [param name] put on this episode's list (its version used now): heard in every act that
## calls it, and the episode's writer told of it.
func attach(name: String) -> void:
	var v := SoundClasses.kept.now(SoundClasses.shelf.path_of(name))
	_put(name, v if not v.is_empty() else SoundClasses.made(name), "from the Dex")


## Whether the next episode keeps sound [param cls] ([EpisodeOwn]).
func locked(cls: String) -> bool:
	return hands.makes.kept.locked(SoundClasses.LOCK + cls, true)


## Each sound carried unlocked from the episode before, on Generate: another of it where an act still calls it (a new seed, as
## made), taken off the list where none does - what the episode's writer left.
func anew() -> void:
	if not hands.makes.keeps_own():
		return
	var row: Dictionary = (hands.held.get("sounds", {}) as Dictionary).duplicate(true)
	var called := called()
	var put := false
	for k: Variant in row.keys():
		var lock := SoundClasses.LOCK + String(k)
		if not hands.makes.kept.to_replace(lock, true) or SoundClasses.is_off(row, String(k)):
			continue
		if called.has(k):
			var ref := SoundClasses.refer(String(k), {"words": "", "seed": randi() % 1000000}, "made anew")
			if ref.is_empty():
				continue
			row[k] = ref
		else:
			row.erase(k)
		hands.makes.kept.made_anew(lock, true)
		put = true
	if put:
		hands.keep("sounds", row)


## The conversation about sound [param cls] ([TextRefine], [TalkedOver]): a writer who changes its knobs - heard in every act
## that calls it - each change a version in the library, heard at once.
func chat_for(cls: String) -> TalkedOver:
	if cls.is_empty():
		return null
	var chat := TalkedOver.at(TextRefine.folder_for(_kept_in, "sound-" + Manuscript.slug(cls)))
	chat.role = "composer"
	chat.read_text = func() -> String: return String(sound_of(cls)["words"])
	chat.apply = func(at: int, gone: int, put: String) -> void:
		var v := sound_of(cls)
		var was := String(v["words"])
		_put(cls, {"words": was.substr(0, at) + put + was.substr(at + gone), "seed": v["seed"]}, "refined")
	chat.about = func() -> Dictionary:
		return {"what": "the sound \"%s\"" % cls, "title": "", "sound": true, "calls": calls_of(cls),
			"knobs": ActTune.told(), "layers": ActTune.layers_told(), "parts": [], "marks": [], "has_parts": false,
			"has_marks": false}
	# (heard as it stands, knobs and all, before and after each change)
	chat.toolset = func(t: Object) -> Object:
		return Asking.ask("draft_tools", ["act_sound", "", {"beside": t,
			"heard": func(windows: int) -> Dictionary: return heard_of(cls, windows)}])
	return chat


## Sound [param cls] as it stands, for its Refine's listen ([method ContactSounds.listened]): `{state}` - "planning" while the
## acts are planned again from it as it stands, "making" while the first [param windows] windows of its calls are made (asked for,
## where nothing makes them yet), "made" once they are (`heard`: each one's heard numbers, [method ContactSounds.heard_of];
## `windows`: how long its calls are in all, s), "failed" (`why`), or "gone" where no act calls it.
func heard_of(cls: String, windows: int) -> Dictionary:
	if hands.behind():
		return {"state": "planning"}
	var ks := windows_of(cls)
	if ks.is_empty():
		return {"state": "gone"}
	var heard: Array = []
	var total := 0.0
	for k in ks:
		total += hands.maker.length_of(k)
	for k in ks.slice(0, windows):
		match hands.maker.state_of(k):
			"made":
				heard.append(ContactSounds.heard_of(k))
			"failed":
				return {"state": "failed", "why": hands.maker.why(k)}
			"missing":
				hands.maker.ask(k)
	if heard.size() < mini(windows, ks.size()):
		return {"state": "making"}
	return {"state": "made", "heard": heard, "windows": total}

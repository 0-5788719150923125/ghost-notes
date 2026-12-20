extends VBoxContainer
class_name MadeSounds

## MadeSounds - the sounds a show made for the note on its own, on the Sound card under its sound effects: each a show says it
## makes ([ShowSounds]) an entry ([EntryCard]) - what it is, what it is now, and opened, Test (heard alone) and, where the show
## can change it, Refine… (a conversation with a writer, [TextRefine], [method ShowSounds.chat_of]); where the show sets one, its
## Level and Muffle, and the same for all of them at once, heard at once ([method ShowSounds.level_of]). Its × stands grayed
## where the show makes it whatever is asked (making it again is its row's on the Pipeline card); where the show keeps a list of
## its own per episode, its × takes it off, its padlock says whether the next episode keeps it, and "+ Add from the Dex…" brings
## one back ([method ShowSounds.dex]). Read again when a show
## says its sounds changed ([signal ShowSounds.changed]) or work began or ended ([WorkWatch]), and rebuilt only when what it lists
## changed.

## A sound's Level, least and most (dB).
const LEVEL_LEAST := -30.0
const LEVEL_MOST := 12.0
## A sound's Level and Muffle ([method _levels_row]), the `%s` in each blurb what they change.
const LEVEL_ROWS := {
	"db": {"type": "level", "label": "Level", "min": LEVEL_LEAST, "max": LEVEL_MOST,
		"blurb": "How loud %s is heard, in decibels: 0 as made, -6 about half, +6 about twice. Heard at once and in the export; nothing is made again."},
	"muffle": {"type": "fraction", "label": "Muffle",
		"blurb": "How muffled %s is, as if heard through cloth: 0 as made, 1 thick and dark. Heard at once; nothing is made again."},
}

var _sources := Callable()      # () -> Array of ShowSounds
var _stamp := "-"               # what is listed, by key and line: rebuilt only when that changes
var _owed := false              # read again at the end of this frame
var _list: VBoxContainer
var _rows: EntryList
var _anew := false             # a press was answered: every entry made again as the show has it now
var _player: AudioStreamPlayer
var _playing := ""               # the key heard now
var _open := {}                  # key -> whether its entry is open
var _paths := {}                 # key -> its sound file, as listed
var _chats := {}                 # key -> the show's conversation that changes it ([method ShowSounds.chat_of]), where it has one
var _refines := {}               # key -> its Refine… ([TextRefine]), once opened
var _sources_of := {}            # key -> the show that makes it, where it sets its level ([method ShowSounds.level_of])
var _dex: DexWindow = null
var _note: Label                 # what a press could not do


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_note = Controls.label("", 12)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.visible = false
	add_child(_note)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	add_child(_list)
	_rows = EntryList.new(_list)
	_player = Mixer.player(&"alone", self)
	_player.finished.connect(func() -> void:
		Mixer.muffle(&"alone", 0.0)
		_playing = ""
		_stamp = "-"
		_owe())
	visible = false


## Where its sounds come from: [param sources] () -> an Array of [ShowSounds].
func follow(sources: Callable) -> void:
	_sources = sources
	WorkWatch.follow(_owe)
	refresh()


## Read again once, at the end of this frame: a show's sounds or its work moved.
func _owe() -> void:
	if not _owed:
		_owed = true
		_owed_now.call_deferred()


func _owed_now() -> void:
	_owed = false
	refresh()


## What the shows make now, read again: rebuilt only when it changed (a sound's words, its file or its padlock). Whether there is
## any.
func refresh() -> bool:
	var groups: Array = []
	var parts := PackedStringArray([_playing])
	for s: Variant in (_sources.call() if _sources.is_valid() else []):
		if not (s is ShowSounds):
			continue
		if not (s as ShowSounds).changed.is_connected(_owe):
			(s as ShowSounds).changed.connect(_owe)
		var list: Array = (s as ShowSounds).sounds()
		if list.is_empty():
			continue
		groups.append({"heading": (s as ShowSounds).heading(), "sounds": list, "source": s})
		parts.append(str((s as ShowSounds).get_instance_id()))
		for r: Variant in list:
			parts.append("%s=%s=%s=%s"
				% [String((r as Dictionary)["key"]), String((r as Dictionary).get("line", "")),
				String((r as Dictionary).get("path", "")), str((s as ShowSounds).locked_of(String((r as Dictionary)["key"])))])
	var stamp := "|".join(parts)
	if stamp != _stamp:
		_stamp = stamp
		_build(groups)
	visible = not groups.is_empty()
	return visible


## The keys listed now, in order.
func listed() -> PackedStringArray:
	return PackedStringArray(_paths.keys())


func _build(groups: Array) -> void:
	var rows: Array[EntryList.Row] = []
	_paths = {}
	for g: Dictionary in groups:
		var heading := String(g["heading"])
		var src: ShowSounds = g["source"] if g.get("source") is ShowSounds else null
		var at := str(src.get_instance_id()) if src != null else heading
		rows.append(EntryList.Row.new("head:" + at, heading, func() -> Control:
			var head := Controls.label(heading, 12)
			head.modulate = Color(1, 1, 1, 0.7)
			return head))
		# a sound taken off brought back from the Dex, over the list
		if src != null and not src.dex().is_empty():
			rows.append(EntryList.Row.new("dex:" + at, 0, func() -> Control: return Controls.button("+ Add from the Dex…",
				"Bring back one of the show's sounds kept in your library: it is heard in every act that calls it from now on.",
				_from_dex.bind(src))))
		# every sound of the show at once: its Level and Muffle under each one's own
		if src != null and not src.level_of("").is_empty():
			rows.append(EntryList.Row.new("all:" + at, src.level_of(""), _levels_row.bind(src, "", "All of them",
				"every sound the show makes here")))
		for r: Dictionary in g["sounds"]:
			var key := String(r["key"])
			_paths[key] = String(r.get("path", ""))
			var chat: TalkedOver = src.chat_of(key) if src != null else null
			if chat != null:
				_chats[key] = chat
			if src != null and not src.level_of(key).is_empty():
				_sources_of[key] = src
			rows.append(EntryList.Row.new("%s:%s" % [at, key], [r, _playing == key, src.locked_of(key) if src != null else null,
				src.remove_off(key) if src != null else "", chat != null, src.level_of(key) if src != null else {}],
				_entry.bind(src, r)))
	_rows.show_rows(rows, _anew)
	_anew = false


## The entry of sound [param r] of [param src]: its name and line, its × and padlock; opened, its Test, its Refine… and its level.
func _entry(src: ShowSounds, r: Dictionary) -> EntryCard:
	var key := String(r["key"])
	var path := String(r.get("path", ""))
	var en := Entry.new(key, String(r["name"]), String(r.get("line", "")), String(r.get("tip", "")))
	en.remove_off = src.remove_off(key) if src != null else ShowSounds.new().remove_off(key)
	if en.remove_off.is_empty():
		en.remove = func() -> void: _said(src.remove(key))
		en.remove_tip = src.remove_tip(key)
	var lock: Variant = src.locked_of(key) if src != null else null
	if lock is bool:
		en.locked = lock
		en.lock_tip = src.lock_tip(key)
		en.lock = func() -> void: _said(src.set_locked(key, not bool(src.locked_of(key))))
	var test := Button.new()
	test.text = "■ Stop" if _playing == key else "▶ Test"
	test.tooltip_text = "Hear it alone, as it is made now." if not path.is_empty() \
		else "It is not made yet: Generate on the Pipeline card makes it."
	test.disabled = path.is_empty() and _playing != key
	test.focus_mode = Control.FOCUS_NONE
	test.pressed.connect(test_sound.bind(key))
	var row := Controls.row(6)
	row.add_child(test)
	if _chats.has(key):
		var refine := Controls.button("Refine…",
			"Talk it over with a writer: say what to change (softer, slower, more to the left, the other hand) and it changes what the hands do; the sound is made again from that.")
		refine.toggle_mode = true
		refine.visible = TalkedOver.offered()
		var open: TextRefine = _refines.get(key)
		refine.set_pressed_no_signal(open != null and is_instance_valid(open) and RefineDock.is_open(open))
		refine.pressed.connect(_refine.bind(key, String(r["name"]), refine))
		row.add_child(refine)
	en.opens.append(row)
	if src != null and not src.level_of(key).is_empty():
		en.opens.append(_levels_row(src, key, "", "this sound"))
	return EntryCard.of(en, _open)


## The Dex opened on [param src]'s shelves ([method ShowSounds.dex]): the one picked handed to the show, and the Dex closed.
func _from_dex(src: ShowSounds) -> void:
	if _dex == null or not is_instance_valid(_dex):
		_dex = DexWindow.new()
		add_child(_dex)
	var shelves: Array = []
	for sh: Variant in src.dex():
		var shelf := sh as KeptShelf
		var picked := shelf.picked
		shelf.picked = func(name: String) -> void:
			picked.call(name)
			_dex.hide()
		shelves.append(shelf)
	_dex.open(shelves, _said)


## What a press on the card could not do, said over the list and logged ([StatusLog]); nothing where it was done.
func _said(why: String) -> void:
	_note.text = ("⚠  " + why) if not why.is_empty() else ""
	_note.visible = not why.is_empty()
	StatusLog.say("Sound card", _note.text)
	_stamp = "-"
	_anew = true
	_owe()


## The Level and Muffle of sound [param key] of [param src] (`""`: all of them), titled [param title] ("" for none), each heard at
## once and kept by the show; [param what] says what they change.
func _levels_row(src: ShowSounds, key: String, title: String, what: String) -> Control:
	var box := Controls.column(2)
	if not title.is_empty():
		var t := Controls.label(title, 12)
		box.add_child(t)
	var rows := LEVEL_ROWS.duplicate(true)
	for k: Variant in rows:
		rows[k]["blurb"] = String(rows[k]["blurb"]) % what
	box.add_child(SchemaForm.bound(rows, func(k: String) -> Variant: return float(src.level_of(key).get(k, 0.0)),
		func(k: String, v: Variant) -> void:
			var now := {"db": float(src.level_of(key).get("db", 0.0)), "muffle": float(src.level_of(key).get("muffle", 0.0))}
			now[k] = float(v)
			src.set_level(key, now["db"], now["muffle"])
			if _playing == key or (key.is_empty() and not _playing.is_empty()):
				_tone_test(_playing)))
	return box


## The Test player heard as sound [param key] is: its level and every sound's, through its muffle and every sound's (the
## mixer's track for what is heard alone, muffled, [method Mixer.muffle]).
func _tone_test(key: String) -> void:
	var src: ShowSounds = _sources_of.get(key)
	var own: Dictionary = src.level_of(key) if src != null else {}
	var all: Dictionary = src.level_of("") if src != null else {}
	_player.volume_db = float(own.get("db", 0.0)) + float(all.get("db", 0.0))
	Mixer.muffle(&"alone", clampf(float(own.get("muffle", 0.0)) + float(all.get("muffle", 0.0)), 0.0, 1.0))


## Sound [param key]'s Refine… as a toggle, docked beside the card ([RefineDock]); [param button] pressed while it is open.
func _refine(key: String, name: String, button: BaseButton) -> void:
	var r: TextRefine = _refines.get(key)
	if r == null or not is_instance_valid(r):
		if not _chats.has(key):
			return
		r = TextRefine.new(_chats[key], name)
		add_child(r)
		_refines[key] = r
	r.toggle(self, button)


## Sound [param key] heard alone, or stopped where it is the one heard.
func test_sound(key: String) -> void:
	if _playing == key:
		_player.stop()
		Mixer.muffle(&"alone", 0.0)
		_playing = ""
		_stamp = "-"
		refresh()
		return
	var path := String(_paths.get(key, ""))
	var stream := AudioStreamWAV.load_from_file(path) if not path.is_empty() and FileAccess.file_exists(path) else null
	if stream == null:
		return
	_player.stream = stream
	_tone_test(key)
	_player.play()
	_playing = key
	_stamp = "-"
	refresh()


## Whatever is heard stopped.
func stop() -> void:
	_player.stop()
	Mixer.muffle(&"alone", 0.0)
	_playing = ""

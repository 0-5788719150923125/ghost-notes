extends Node
class_name HandsHeard

## HandsHeard - the sounds of what hands do on a note's set: the acts of the episode up now read from its script ([ActMarks],
## [HandsWork]), planned on a worker as the playing show plans them - placed on the words of its take, made on the set as it
## stands - and each window of their sound made on the music host ([ContactSounds]) as soon as it is missing, so what an export
## plays is what was made here.
##
## ITS ACTS ARE LISTED AS SOON AS THE SCRIPT IS READ ([method _read_acts]), their windows once the plan on the set is made
## ([signal planned]). Its script and take are watched ([FileWatch]), never looked at on a clock.
##
## EACH EPISODE'S LAST PLAN IS KEPT by what it was planned from ([method plan_parts]), and taken at once as it is opened again
## ([method take_kept_plan]); one not taken says in the log what changed since.
##
## What the acts are made on is the format's own set as its makes ([SetMakes]) and places ([SetMoves]) are, stood on a worker
## again whenever one changes - never for a format with no hands. MOVED WHILE THE SHOW STANDS STILL, nothing is made again until
## it plays or Generate is pressed ([method place_waits]).
##
## What the note keeps of it is the part `hands`' rows ([PartRows]): takes, words, levels, and the episode's list of sounds
## ([EpisodeSounds]). Test: tests/world/kept_plan_check.gd.

## The acts or their windows changed.
signal changed
## A plan is made: the sounds its acts call are known.
signal planned
## A file of the episode up now in folder [param dir] changed ("" for none up), or another is up.
signal folder_read(dir: String)

## Each thing it keeps -> its row of the part `hands`.
const KEPT_ON := {"takes": "act_takes", "marks": "marks", "levels": "levels", "sounds": "sounds"}
## The episode's files that what the acts are planned from is read from, in its folder, and the place laid out from its plan
## ([method SetMakes.read_adds]).
const WATCHED := ["script.md", "take.wav", "take.json", "plan.json", "distributions.json"]

var makes: SetMakes
var moves: SetMoves
var maker := ContactSounds.new()
## A change asked for: its sounds asked as soon as their motion is made ([method ask_due]).
var ask_after_plan := false
## What the rows keep ([constant KEPT_ON]), made safe ([method hold]).
var held := {}
## The acts of the script, with their takes; each one's windows' keys ([method ContactSounds.make_all]), and each window's sound
## ([SoundClasses]).
var acts: Array = []
var keys: Array = []
var of: Array = []

var _reader: ActMarks = null
var _geo := {}
var _geo_task := -1
var _geo_box := {}
var _geo_for := "-"                     # the makes and places the set was last stood with, as JSON
var _restand := true                    # ...changed since
var _plan_task := -1
var _plan_box := {}
var _plan_v := 0                        # how many times what the acts are planned from has changed
var _planned_v := -1                    # ...as they were last planned
var _acts_for := -1                     # ...and as they were last read
var _plan_for := ""                     # what the plan being made is made from ([method _plan_inputs])
var _plan_parts_for := {}               # ...each part of it
var _kept_tried := ""                   # what a kept plan was last looked for by
var _script := ""                       # the episode's script, as last read
var _take := {}                         # its take kept, as last read: `{words, intro, outro}`, {} for none
var _watched := "-"                     # its folder, whose files are watched
var _changed := true                    # one of them changed since they were last read
var _place_due := false                 # a thing was moved while the show stood still


func _init(of_set: SetMakes, at: SetMoves) -> void:
	makes = of_set
	moves = at
	maker.reads = false
	# (a sound missing is made as soon as it is: after a restart, a refine, a take or a script written again)
	maker.auto = true
	makes.changed.connect(func() -> void: _restand = true)
	moves.moved.connect(func(by_hand: bool) -> void:
		_restand = true
		if by_hand:
			_place_due = has_hands())


## Whether the format has hands that work.
func has_hands() -> bool:
	return not HandsPart.of(makes.key).is_empty()


## The episode up now's folder, "" for none.
func folder() -> String:
	return _watched if _watched != "-" else ""


## Whether it has a script, and a take of it.
func written() -> bool:
	return not _script.is_empty()


func said() -> bool:
	return not _take.is_empty()


## The rows taken again (the block read, another episode up): its files watched, the set stood and the acts planned again.
func retake() -> void:
	_watch()
	hold()
	_restand = true
	_plan_v += 1


## Read and planned now, moved things and all: what Generate asks.
func read_now() -> void:
	_place_due = false
	_read_script()
	_read_take()


## What was asked to be heard once its new motion is made, asked now that it is.
func ask_due() -> void:
	if ask_after_plan and _plan_task < 0 and _planned_v == _plan_v:
		ask_after_plan = false
		maker.ask_missing()


## [param v] kept as [param k] ([constant KEPT_ON]) where it changes, which hands it the playing show.
func keep(k: String, v: Dictionary) -> void:
	if v != makes.kept.value("hands", String(KEPT_ON[k])):
		makes.kept.put("hands", String(KEPT_ON[k]), v)
		hold()


## Whether the acts' windows are known: planned, each with its sounds.
func is_planned() -> bool:
	return of.size() == acts.size() and not of.is_empty()


## Whether what is heard now is not yet what the script, the set and the rows say.
func behind() -> bool:
	return _plan_task >= 0 or _planned_v != _plan_v or _changed or _geo.is_empty()


func _process(_delta: float) -> void:
	if _geo_task >= 0 and WorkerThreadPool.is_task_completed(_geo_task):
		WorkerThreadPool.wait_for_task_completion(_geo_task)
		_geo_task = -1
		_geo = _geo_box.get("geo", {})
		moves.take_slid(_geo_box.get("slid", {}), _geo_box.get("places", {}))
		# the acts made again on the set as it now stands
		_plan_v += 1
	if _restand and _geo_task < 0:
		_stand()
	if _plan_task >= 0 and WorkerThreadPool.is_task_completed(_plan_task):
		WorkerThreadPool.wait_for_task_completion(_plan_task)
		_plan_task = -1
		keys = _plan_box.get("keys", [])
		of = _plan_box.get("classes", [])
		maker.want(_plan_box.get("specs", {}))
		keep_plan()
		planned.emit()
		changed.emit()
	maker.pump()
	if _changed:
		_changed = false
		_read_script()
		_read_take()
		folder_read.emit(folder())
		take_kept_plan()
	if _acts_for != _plan_v and _plan_task < 0:
		_read_acts()
	if not _geo.is_empty() and _plan_task < 0 and _planned_v != _plan_v and not place_waits():
		_plan()


func _exit_tree() -> void:
	FileWatch.unwatch("", self)
	# (let go, never waited for as the card goes: each writes only into its own box)
	for task: Variant in [_geo_task, _plan_task]:
		if int(task) >= 0:
			Workers.release(int(task))
	_geo_task = -1
	_plan_task = -1
	maker.stop()


## The format's own set as its makes are, stood off the app's thread for what the acts are made on - again where a make changed.
func _stand() -> void:
	# (a set with no hands has nothing made on where its things stand; its own format stands it with what it hands its generator)
	if not has_hands():
		_restand = false
		return
	_restand = false
	var places := moves.places_all()
	var key := JSON.stringify([makes.makes, places])
	if key == _geo_for:
		return
	_geo_for = key
	_geo_box = {}
	var box := _geo_box
	var played := makes.make_of_all()
	var fmt := makes.key
	_geo_task = WorkerThreadPool.add_task(func() -> void:
		var built := SetPart.build_of(fmt, played, places)
		box["geo"] = built.get("geo", {})
		box["slid"] = SetPart.slid_of(built)
		box["places"] = places
		var root: Node = built.get("root")
		if root != null:
			root.free())


## Whether a place changed while the show stands still (paused or stopped), its acts and their sounds made again on it only once
## the show plays or Generate is pressed: a thing moved shows at once ([SetPart]), and nothing made on where it stands is made
## while it is still being placed. A card with no panel (a test's) waits for nothing.
func place_waits() -> bool:
	return _place_due and makes.panel != null and is_instance_valid(makes.panel) \
		and not (makes.panel.reading_live() and not Spectrum.paused)


## Whether the acts are about to be made again or are being made: the script or the set changed since they were last planned.
func planning() -> bool:
	return _plan_task >= 0 or (not _script.is_empty() and not _geo.is_empty() and _planned_v != _plan_v)


## The episode up now's folder watched for its script and its take changing ([FileWatch]), another episode's once it is up.
func _watch() -> void:
	var feed: EpisodeFeed = makes.panel.episode_feed() if makes.panel != null and is_instance_valid(makes.panel) else null
	var dir := feed.folder() if feed != null else ""
	if dir == _watched:
		return
	FileWatch.unwatch("", self)
	_watched = dir
	_changed = true
	if dir.is_empty():
		return
	for f: Variant in WATCHED:
		FileWatch.watch(dir.path_join(String(f)), self, func(_path: String) -> void: _changed = true)


## The episode up now's script (its folder's `script.md`), "" while there is none.
func _read_script() -> void:
	var path := _watched.path_join("script.md") if not _watched.is_empty() and _watched != "-" else ""
	var now := FileAccess.get_file_as_string(path) if not path.is_empty() and FileAccess.file_exists(path) else ""
	if now != _script:
		_script = now
		_plan_v += 1


## The episode's take kept, as the playing show will hear it: its words and its bookend (its sidecar), {} for none
## ([method EpisodeFeed.take]: one said from the script as it stands).
func _read_take() -> void:
	var feed: EpisodeFeed = makes.panel.episode_feed() if makes.panel != null and is_instance_valid(makes.panel) else null
	var path := feed.take() if feed != null else ""
	var now := {}
	if not path.is_empty() and FileAccess.file_exists(path.get_basename() + ".json"):
		var side: Variant = JSON.parse_string(FileAccess.get_file_as_string(path.get_basename() + ".json"))
		if side is Dictionary and (side as Dictionary).get("words") is Array:
			var ends: Dictionary = (side as Dictionary).get("bookend", {}) if (side as Dictionary).get("bookend") is Dictionary \
				else {}
			now = {"words": (side as Dictionary)["words"], "intro": float(ends.get("in", ShowFeed.INTRO_DEFAULT)),
				"outro": float(ends.get("out", ShowFeed.OUTRO_DEFAULT))}
	if now != _take:
		_take = now
		_plan_v += 1


## What the rows keep taken as they read, made safe: the acts planned again where their takes, words or sounds changed (their
## levels are heard as they are).
func hold() -> void:
	var cfg := {}
	for k: String in KEPT_ON:
		cfg[k] = makes.kept.value("hands", String(KEPT_ON[k]))
	var told: Dictionary = cfg["takes"] if cfg["takes"] is Dictionary else {}
	var takes := {}
	for k: Variant in told:
		if int(told[k]) > 0:
			takes[String(k)] = int(told[k])
	var now := {"takes": takes, "marks": HandsPart.marks_of(cfg), "levels": HandsPart.levels_of(cfg),
		"sounds": (cfg["sounds"] as Dictionary).duplicate(true) if cfg["sounds"] is Dictionary else {}}
	# (a sound only put on the list as made is heard as it was)
	if now["takes"] != held.get("takes") or now["marks"] != held.get("marks") \
			or SoundClasses.heard_of(now["sounds"]) != SoundClasses.heard_of(held.get("sounds", {})):
		_plan_v += 1
	held = now
	take_kept_plan()


## The acts and their sounds planned on a worker as the playing show plans them ([method HandsWork.of_take], [method
## HandsWork.made_of]): from the episode's script, the block's words and takes, the set as it stands, the episode's take (its
## words and bookend) and the head performed on it (the show's phrases and the Camera card's head camera, read as it is planned) -
## each sound made where what its act holds is drawn, pushed clear - so every window an export plays is made here.
func _plan() -> void:
	_planned_v = _plan_v
	_place_due = false
	_plan_parts_for = plan_parts()
	_plan_for = "%08x" % (hash(JSON.stringify(_plan_parts_for)) & 0xffffffff)
	var marks: Dictionary = (held["marks"] as Dictionary).duplicate(true)
	var takes: Dictionary = (held["takes"] as Dictionary).duplicate(true)
	acts = HandsWork.acts_of(marks_reader(), _script, marks, takes)["acts"]
	_acts_for = _plan_v
	changed.emit()
	_plan_box = {}
	var box := _plan_box
	var script := _script
	var geo := _geo
	var take := _take.duplicate(true)
	var live := makes.panel != null and is_instance_valid(makes.panel)
	var bank: Array = makes.panel.head_bank() if live else []
	var feel: Dictionary = makes.panel.head_feel() if live else HeadPlan.feel_of([])
	var reader := marks_reader()
	var classes := SoundClasses.resolve(held["sounds"] as Dictionary)
	_plan_task = WorkerThreadPool.add_task(func() -> void:
		var words: Array = take.get("words", [])
		var plan := HandsWork.of_take(reader, script, marks, takes, words,
			float(take.get("intro", ShowFeed.INTRO_DEFAULT)),
			float(take.get("outro", ShowFeed.OUTRO_DEFAULT)))
		box.merge(HandsWork.made_of(plan, geo, HeadPart.head_of(script, words, bank, geo, feel), classes), true))


## The marks reader for this format's hands ([ActMarks]), made once.
func marks_reader() -> ActMarks:
	if _reader == null:
		_reader = ActMarks.new(HandsPart.of(makes.key))
	return _reader


## The acts read from the script as it stands, its words and takes as the block has them, while no plan is being made: each one's
## row on the Pipeline card at once. The keys of a plan of other acts are let go (their rows would say another act's sound); the
## plan made on the set gives them again.
func _read_acts() -> void:
	_acts_for = _plan_v
	if _script.is_empty() or held.is_empty():
		return
	var read: Array = HandsWork.acts_of(marks_reader(), _script, (held["marks"] as Dictionary).duplicate(true),
		(held["takes"] as Dictionary).duplicate(true))["acts"]
	if _same_acts(read, acts):
		return
	acts = read
	keys = []
	of = []
	changed.emit()


## Whether [param a] and [param b] are the same acts: each one's own number, verb, words and take.
static func _same_acts(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		var x: Dictionary = a[i]
		var y: Dictionary = b[i]
		for k: Variant in ["own", "seed", "verb", "words", "take"]:
			if x.get(k) != y.get(k):
				return false
	return true


## What a plan of the episode up now is made from, as a word that changes where any of it does: its script and take, the acts'
## words and takes, the makes and where things are placed, the head's phrases and feel, its sounds, and the host that makes them.
func _plan_inputs() -> String:
	return "%08x" % (hash(JSON.stringify(plan_parts())) & 0xffffffff)


## What a plan is made from, each part as a word that changes where it does ([method _plan_inputs]): by name, so a kept plan not
## taken can say which changed.
func plan_parts() -> Dictionary:
	var live := makes.panel != null and is_instance_valid(makes.panel)
	var out := {}
	var parts := {"script": _script, "take": _take, "words": held.get("marks", {}), "takes": held.get("takes", {}),
		"makes": makes.makes, "places": moves.places_all(), "head phrases": makes.panel.head_bank() if live else [],
		"head feel": makes.panel.head_feel() if live else {}, "sounds": SoundClasses.heard_of(held.get("sounds", {})),
		"sound host": ContactSounds.key_of({})}
	for k: Variant in parts:
		out[k] = "%08x" % (hash(JSON.stringify(parts[k])) & 0xffffffff)
	return out


## Where the episode up now's last plan is kept: beside the sounds, by its folder.
func plan_path() -> String:
	return ContactSounds.root.path_join("plans").path_join("%08x.json" % (_watched.hash() & 0xffffffff))


## The plan just made kept for the episode up now ([method take_kept_plan]), where sounds may be kept.
func keep_plan() -> void:
	if _watched.is_empty() or _watched == "-" or _plan_for.is_empty() or not ContactSounds.writable():
		return
	var windows: Array = []
	var classes: Array = []
	for i in keys.size():
		windows.append(Array(keys[i]) if keys[i] is PackedStringArray else [])
		classes.append(Array(of[i]) if i < of.size() and of[i] is PackedStringArray else [])
	Files.write_json(plan_path(), {"for": _plan_for, "parts": _plan_parts_for, "keys": windows, "classes": classes})


## The episode up now's kept plan taken while nothing is planned yet, where it was made from what the episode is now: its acts
## read and their windows' keys, so a sound already made shows made at once. The plan made on the set as it stands replaces it.
func take_kept_plan() -> void:
	if not keys.is_empty() or _watched.is_empty() or _watched == "-" or _script.is_empty() or held.is_empty():
		return
	var parts := plan_parts()
	var now := "%08x" % (hash(JSON.stringify(parts)) & 0xffffffff)
	if now == _kept_tried:
		return
	_kept_tried = now
	var kept: Variant = Files.held(plan_path(), func(p: String) -> Variant:
		return JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null)
	if not (kept is Dictionary):
		return
	if String((kept as Dictionary).get("for", "")) != now:
		print("ghost: %s: the episode's kept plan is not taken - changed since it was made: %s"
			% [makes.key, ", ".join(kept_changes(kept as Dictionary, parts))])
		return
	var read: Array = HandsWork.acts_of(marks_reader(), _script, (held["marks"] as Dictionary).duplicate(true),
		(held["takes"] as Dictionary).duplicate(true))["acts"]
	var windows: Array = (kept as Dictionary).get("keys", [])
	var classes: Array = (kept as Dictionary).get("classes", []) if (kept as Dictionary).get("classes") is Array else []
	if windows.size() != read.size() or classes.size() != read.size():
		return
	acts = read
	_acts_for = _plan_v
	keys = []
	of = []
	for i in windows.size():
		keys.append(PackedStringArray(windows[i] as Array) if windows[i] is Array else PackedStringArray())
		of.append(PackedStringArray(classes[i] as Array) if classes[i] is Array else PackedStringArray())
	changed.emit()


## What of [param parts] ([method plan_parts]) changed since kept plan [param kept] was made, by name: all of them for one that
## kept none.
static func kept_changes(kept: Dictionary, parts: Dictionary) -> PackedStringArray:
	var was: Dictionary = kept.get("parts", {}) if kept.get("parts") is Dictionary else {}
	var out := PackedStringArray()
	for k: Variant in parts:
		if String(was.get(k, "")) != String(parts[k]):
			out.append(String(k))
	return out

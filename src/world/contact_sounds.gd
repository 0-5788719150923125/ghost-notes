extends RefCounted
class_name ContactSounds

## ContactSounds - what hands do heard: each act's sound made from its contact lanes by the music host
## (hosts/music/contact.py, on its own process), kept by the hash of what it was asked in [member root], read into frames on a
## worker, and played at the show time the act was placed at, over a quiet room tone (the silence between is never digital).
##
## A pure function of show time ([method tick]): begun again where the show jumps, what is sounding picks up where it would be,
## so a render hears what the live show heard. A sound not made yet is silent until it is. Levels are the host's, absolute:
## nothing here normalizes an act.
##
## AN ACT'S SOUND IS MADE IN WINDOWS ([method make_all]): an act longer than [constant WINDOW] is a run of windows, each made from
## its stretch of the act's motion with the motion before it settling the filters ([constant PRE]), each laid over the next at
## equal power ([constant OVERLAP]) - so a hand that goes on for minutes is heard as soon as its first window is made, the rest
## made as the show comes to them, and none of it depends on how long the act turns out to be. Where an act ends is the format's
## to say ([method place] `end`): the window sounding then dies away over the hand's lift ([constant RELEASE]), and those after
## are never laid. Only the windows near the show are held as frames ([constant AHEAD], [constant BEHIND]); the rest stay on the
## disk.
##
## AS LOUD AND AS MUFFLED AS ITS ACT IS TOLD, AS IT PLAYS: [method place]'s `gain` on each window as it is heard, its `muffle` as
## it is read ([method muffled]) - nothing is made again.
##
## [method want] hands it the acts' sounds (`{key: spec}`), [method place] when each begins; [method pump] each frame starts what
## must be made or read; [method peak_at] is what the hands' sounds give a meter. Two kinds use it: the part that plays them
## ([HandsPart]), which plays (it reads each sound into frames, and makes one still missing as it is wanted), and a format's rows
## on its card, which make every sound missing on their own as soon as it is (the Pipeline's: [member reads] off; a row's ⟳ asks
## for another take). A sound one of them is making the other waits for ([member _inflight]), never makes twice.

const ENV := SoundEffects.ENV
const VENV := SoundEffects.VENV
const SCRIPT := "res://hosts/music/contact.py"
const ROOT := "user://studio_sounds"
## The play an act's sound is (a recipe of [constant Synth.PLAYS], contact.py's spec) and the set it is made by
## (data/sounds/hands.json, the host's too).
const PLAY := "contact"
const SET := "hands"
## The rate the host makes at (the set's), how far ahead of the show the sound is kept, how far the show may jump before it
## begins again there, the player's buffer (s), and how many sounds are made at once.
static var RATE: int = int(Synth.number(SET, "rate"))
const LEAD := 0.15
const RESET := 0.35
const BUFFER := 0.5
const AT_ONCE := 2
## The meters' window (s).
const METER := 0.05
## An act's sound muffled ([method muffled]): its corner as it begins to muffle and fully muffled (Hz), and how much quieter fully
## muffled (dB).
const MUFFLE_FROM := Mixer.MUFFLE_FROM
const MUFFLE_TO := Mixer.MUFFLE_TO
const MUFFLE_DB := -4.0
## An act's sound's windows: how long each is, how far before it the motion it is made from begins, and how long it is laid
## over the next (s); and how long an act's sound dies away once it ends - the hand lifting.
const WINDOW := 8.0
const PRE := 0.6
const OVERLAP := 0.25
const RELEASE := 0.45
## The windows held as frames: those within [constant AHEAD] seconds after the show and [constant BEHIND] before it; and how many
## windows one process makes.
const AHEAD := 20.0
const BEHIND := 4.0
const BATCH := 4

## Where the sounds are kept: moved aside under test, so a test never writes the author's.
static var root := ROOT
## The sounds being made now, by whoever makes them: a key -> true.
static var _inflight := {}

## Whether it reads each sound into frames (to play it), or only knows it is made (to list it).
var reads := true
## When the show's last sound ends and how long its outro is (s): from a beat after it, everything heard here goes down to silence
## with the picture ([method Openings.fade_out]). INF until the format knows it.
var fade_from := INF
var outro := 0.0
## Whether it makes every sound it is handed that is missing, or only those asked for ([method ask]).
var auto := true
var _asked := {}                 # a sound's key -> true: asked to be made though [member auto] is off
var _made_files := {}            # a sound's key -> true: made, where it is not read
var _on_disk := {}               # a sound's key -> true: known made (its file there), read or not
var now := 0.0                   # the show's time, as the format last said it: what is read and kept near

var status := ""                 # what it is doing, said where a person can read it
var _specs := {}                 # a sound's key -> what it is asked (contact.py's spec, lanes as plain arrays)
var _clips := {}                 # a sound's key -> its frames, once read
var _reading := {}               # a sound's key -> {task, box}: its WAV being read on a worker
var _making := {}                # a sound's key -> {pid, done, wav}: being made on the host
var _failed := {}                # a sound's key -> why it could not be made (not asked again this session)
var _placed: Array = []          # {key, t0, len, end, gain, muffle}, in the order they begin
var _placed_key := PackedStringArray()   # ...each one's key, start, end and level, as a block is made ([method render])
var _placed_t0 := PackedFloat64Array()
var _placed_end := PackedFloat64Array()
var _placed_gain := PackedFloat64Array()
var _muffle := {}                # a sound's key -> how muffled it is read ([method muffled])
var _room := PackedVector2Array()
var _room_task := -1
var _room_box := {}
var _player := SynthPlayer.new()
var _at := NAN
var still: StillClock:
	get:
		return _player.still


## What each act sounds like: [param specs] `{key: spec}` ([method key_of]). What is kept is read; what is not is made.
func want(specs: Dictionary) -> void:
	_specs = specs
	var made := 0
	for k: Variant in specs:
		if ready_for(k):
			made += 1
	status = "" if made == specs.size() else "making the hands' sounds: %d of %d" % [made, specs.size()]


## When each sound begins: [param placed] `[{key, t0, end}]` - `end` (show time, INF while unknown) where its act ends: from there
## it dies away over [constant RELEASE]. Each is held to how long its sound is ([method length_of]).
func place(placed: Array) -> void:
	_placed = []
	for p: Variant in placed:
		var q := (p as Dictionary).duplicate()
		q["len"] = length_of(String(q["key"]))
		if not q.has("end"):
			q["end"] = INF
		q["gain"] = float(q.get("gain", 1.0))
		# a window muffled otherwise than it was read is read again, muffled as it is now ([method muffled])
		var k := String(q["key"])
		var m := snappedf(clampf(float(q.get("muffle", 0.0)), 0.0, 1.0), 0.01)
		if not is_equal_approx(float(_muffle.get(k, 0.0)), m):
			_muffle[k] = m
			_clips.erase(k)
		_placed.append(q)
	_placed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t0"]) < float(b["t0"]))
	_placed_key = PackedStringArray()
	_placed_t0 = PackedFloat64Array()
	_placed_end = PackedFloat64Array()
	_placed_gain = PackedFloat64Array()
	for q: Variant in _placed:
		_placed_key.append(String(q["key"]))
		_placed_t0.append(float(q["t0"]))
		_placed_end.append(float(q["end"]))
		_placed_gain.append(float(q["gain"]))


## How long sound [param key] runs (s): its spec's own length and tail (0 for one not handed).
func length_of(key: String) -> float:
	var sp: Dictionary = _specs.get(key, {})
	return float(sp.get("secs", 0.0)) + float(sp.get("tail", 0.0))


## The host's own code and its set, as a number: a sound is kept by what it was asked AND what made it, so a change to the
## synthesizer or its materials makes every sound again.
static var _stamp := -1

## A sound's key: the hash of what it is asked and of the host that makes it.
static func key_of(spec: Dictionary) -> String:
	if _stamp < 0:
		var text := ""
		for f: Variant in [SCRIPT, "res://hosts/music/dsp.py"]:
			text += FileAccess.get_file_as_string(BundledHosts.path(f)) if not BundledHosts.path(f).is_empty() else ""
		text += JSON.stringify(JSON.parse_string(FileAccess.get_file_as_string(Synth.DIR.path_join(SET + ".json"))))
		_stamp = absi(text.hash())
	return "%08x" % (hash([JSON.stringify(spec), _stamp]) & 0xffffffff)


## An act's sound ([method HandsWork.made]'s `sound`) as the host is handed it: a recipe of play [constant PLAY], every lane
## plain numbers, rounded to what is heard (a tenth of a millimeter, a thousandth of a newton).
static func spec_of(sound: Dictionary) -> Dictionary:
	var out := sound.duplicate(true)
	out["play"] = PLAY
	var contacts: Array = []
	for c: Variant in sound.get("contacts", []):
		var cc := (c as Dictionary).duplicate(true)
		var lanes := {}
		for k: Variant in (c as Dictionary)["lanes"]:
			var src: PackedFloat32Array = (c as Dictionary)["lanes"][k]
			var step := 0.001 if k == "force" else 0.0001
			var arr: Array = []
			arr.resize(src.size())
			for i in src.size():
				arr[i] = snappedf(src[i], step)
			lanes[k] = arr
		cc["lanes"] = lanes
		contacts.append(cc)
	out["contacts"] = contacts
	var hits: Array = []
	for h: Variant in sound.get("hits", []):
		var hh := (h as Dictionary).duplicate(true)
		hh["t"] = snappedf(float(hh["t"]), 0.00001)
		hh["speed"] = snappedf(float(hh["speed"]), 0.0001)
		hh["at"] = (hh["at"] as Array).map(func(v: Variant) -> float: return snappedf(float(v), 0.0001))
		hits.append(hh)
	out["hits"] = hits
	return out


## Where sound [param key] is kept.
static func wav_of(key: String) -> String:
	return root.path_join(key + ".wav")


## What sound [param key] sounds like, as the host wrote it beside it (contact.py's `heard`: its frames and its `layers`), {}
## where it is not made.
static func heard_of(key: String) -> Dictionary:
	var p := root.path_join(key + ".heard.json")
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null
	return d if d is Dictionary else {}


## Each frame: what is made read, what must be made started (a few at once), what was read taken.
func pump() -> void:
	if _room.is_empty() and _room_task < 0:
		_room_box = {}
		var box := _room_box
		_room_task = WorkerThreadPool.add_task(func() -> void: box["frames"] = room_tone())
	if _room_task >= 0 and WorkerThreadPool.is_task_completed(_room_task):
		WorkerThreadPool.wait_for_task_completion(_room_task)
		_room_task = -1
		_room = _room_box.get("frames", PackedVector2Array())
	for k: Variant in _reading.keys():
		var job: Dictionary = _reading[k]
		if WorkerThreadPool.is_task_completed(int(job["task"])):
			WorkerThreadPool.wait_for_task_completion(int(job["task"]))
			_reading.erase(k)
			var frames: PackedVector2Array = (job["box"] as Dictionary).get("frames", PackedVector2Array())
			# (read muffled otherwise than it is now: read again)
			if not frames.is_empty() and is_equal_approx(float(job.get("muffle", 0.0)), float(_muffle.get(k, 0.0))):
				_clips[k] = frames
				want(_specs)
	# a batch made: each of its windows read where it is near, or known made
	var done_jobs := {}
	for k: Variant in _making.keys():
		var m: Dictionary = _making[k]
		if Subprocess.alive(int(m["pid"])):
			continue
		_making.erase(k)
		_inflight.erase(k)
		var res: Variant = done_jobs.get(String(m["done"]))
		if res == null:
			res = JSON.parse_string(FileAccess.get_file_as_string(String(m["done"]))) \
				if FileAccess.file_exists(String(m["done"])) else {}
			done_jobs[String(m["done"])] = res
		var one: Variant = ((res as Dictionary).get("made", {}) as Dictionary).get(ProjectSettings.globalize_path(wav_of(k))) \
			if res is Dictionary else null
		if one is Dictionary and bool((one as Dictionary).get("ok", false)):
			_on_disk[k] = true
			if not reads:
				_made_files[k] = true
				_asked.erase(k)
		else:
			var e := String((one as Dictionary).get("error", "")) if one is Dictionary else ""
			_failed[k] = e if not e.is_empty() else "the host stopped (its log: %s)" % String(m["log"])
			status = "a sound of the hands could not be made: " + String(_failed[k])
	for d: Variant in done_jobs:
		Files.remove(String(d))
		Files.remove(String(d).trim_suffix(".done.json") + ".spec.json")
	# (how many are made, said again as a batch comes back)
	if not done_jobs.is_empty():
		want(_specs)
	if reads:
		_keep_near()
		_jumped_to_unmade()
	# what must be made, soonest first, a batch at a time
	var batch: Array = []
	var pids := {}
	for k: Variant in _making:
		pids[int((_making[k] as Dictionary)["pid"])] = true
	var procs := pids.size()
	var found := false
	for k: Variant in _order():
		if _on_disk.has(k) or _made_files.has(k) or _making.has(k) or _failed.has(k) or _inflight.has(k):
			continue
		if FileAccess.file_exists(wav_of(k)):
			_on_disk[k] = true
			found = true
			if not reads:
				_made_files[k] = true
			continue
		if procs >= AT_ONCE or not (auto or _asked.has(k)):
			continue
		batch.append(k)
		if batch.size() >= BATCH:
			_make(batch)
			procs += 1
			batch = []
	if not batch.is_empty() and procs < AT_ONCE:
		_make(batch)
	# (a sound found made - by the other maker, or before - counted at once)
	if found:
		want(_specs)


## Where the show jumps (a seek, a scrub, a reading begun again), the batches being made that hold no window near where it lands
## are stopped, so what it is about to play is made next rather than after them: a batch's windows made so far are kept (each is
## written whole, never in part), the rest made again as the show comes to them.
func _jumped_to_unmade() -> void:
	var jumped := now < _pumped_at - 0.001 or now > _pumped_at + RESET
	_pumped_at = now
	if not jumped or _making.is_empty():
		return
	var near := {}
	for p: Variant in _placed:
		var t0 := float((p as Dictionary)["t0"])
		var t1 := minf(t0 + float(p["len"]), float(p["end"]) + RELEASE)
		if t1 >= now - BEHIND and t0 <= now + AHEAD:
			near[String(p["key"])] = true
	var batches := {}
	for k: Variant in _making:
		var pid := int((_making[k] as Dictionary)["pid"])
		if not batches.has(pid):
			batches[pid] = []
		(batches[pid] as Array).append(k)
	for pid: Variant in batches:
		var keys: Array = batches[pid]
		if keys.any(func(k: String) -> bool: return near.has(k)):
			continue
		var m: Dictionary = _making[keys[0]]
		Subprocess.stop(int(pid))
		Files.remove(String(m["done"]))
		Files.remove(String(m["done"]).trim_suffix(".done.json") + ".spec.json")
		for k: Variant in keys:
			_making.erase(k)
			_inflight.erase(k)
			Files.remove(ProjectSettings.globalize_path(wav_of(String(k))) + _part())


var _pumped_at := 0.0


## Every sound handed, those placed first by when they begin from just before the show on, then the rest as handed: what is made
## first.
func _order() -> Array:
	var out: Array = []
	var seen := {}
	var later: Array = []
	for p: Variant in _placed:
		var k := String((p as Dictionary)["key"])
		if seen.has(k) or not _specs.has(k):
			continue
		seen[k] = true
		if float(p["t0"]) + float(p["len"]) < now - 1.0:
			later.append(k)
		else:
			out.append(k)
	out.append_array(later)
	for k: Variant in _specs:
		if not seen.has(k):
			out.append(k)
	return out


## The windows near the show read into frames; those far from it let go (read again when the show comes back to them).
func _keep_near() -> void:
	var near := {}
	for p: Variant in _placed:
		var t0 := float((p as Dictionary)["t0"])
		var t1 := minf(t0 + float(p["len"]), float(p["end"]) + RELEASE)
		if t1 >= now - BEHIND and t0 <= now + AHEAD:
			near[String(p["key"])] = true
	for k: Variant in _clips.keys():
		if not near.has(k):
			_clips.erase(k)
	for k: Variant in near:
		if _clips.has(k) or _reading.has(k) or _failed.has(k):
			continue
		if _on_disk.has(k) or FileAccess.file_exists(wav_of(k)):
			_on_disk[k] = true
			_read(k)


## Sound [param key]'s WAV read into frames on a worker - or, where it does not read, known made.
func _read(key: String) -> void:
	if not reads:
		_made_files[key] = true
		_asked.erase(key)
		return
	var box := {}
	var wav := wav_of(key)
	var m := float(_muffle.get(key, 0.0))
	var task := WorkerThreadPool.add_task(func() -> void: box["frames"] = muffled(SoundEffects.frames_of(wav), m))
	_reading[key] = {"task": task, "box": box, "muffle": m}


## [param frames] heard through cloth, [param m] of the way (0 as made, 1 through a thick muffle): two one-pole lowpasses, their
## corner from [constant MUFFLE_FROM] down to [constant MUFFLE_TO] Hz, and a little quieter. Pure; a worker's.
static func muffled(frames: PackedVector2Array, m: float) -> PackedVector2Array:
	if m <= 0.001 or frames.is_empty():
		return frames
	var fc := MUFFLE_FROM * pow(MUFFLE_TO / MUFFLE_FROM, clampf(m, 0.0, 1.0))
	var a := 1.0 - exp(-TAU * fc / float(RATE))
	var g := db_to_linear(MUFFLE_DB * m)
	var out := PackedVector2Array()
	out.resize(frames.size())
	var s1 := Vector2.ZERO
	var s2 := Vector2.ZERO
	for i in frames.size():
		s1 += (frames[i] - s1) * a
		s2 += (s1 - s2) * a
		out[i] = s2 * g
	return out


## Sounds [param keys] made on one of the music host's own processes (a batch), the music environment installed first if it must
## be.
func _make(keys: Array) -> void:
	var fail := ""
	if not writable():
		fail = "this session is read-only: a sound is made when the note plays"
	elif not Provision.unsupported(ENV).is_empty():
		fail = "the music environment cannot be installed here: " + Provision.unsupported(ENV)
	elif not Provision.ensure(ENV):
		status = Provision.installing(ENV)
		return
	var py := Deps.venv_bin(VENV, "python")
	var script := BundledHosts.path(SCRIPT)
	if fail.is_empty() and (not FileAccess.file_exists(py) or script.is_empty()):
		fail = "the music environment is not installed"
	if not fail.is_empty():
		for k: Variant in keys:
			_failed[String(k)] = fail
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root))
	var stem := ProjectSettings.globalize_path(wav_of(String(keys[0]))).get_basename() + ".%d" % OS.get_process_id()
	var batch: Array = []
	for k: Variant in keys:
		var spec := (_specs[String(k)] as Dictionary).duplicate()
		spec["seed"] = String(k).hex_to_int() % 99991
		spec["out"] = ProjectSettings.globalize_path(wav_of(String(k)))
		spec["part"] = _part()
		batch.append(spec)
	if not Files.write_text(stem + ".spec.json", JSON.stringify({"batch": batch, "done": stem + ".done.json"})).is_empty():
		for k: Variant in keys:
			_failed[String(k)] = "could not write " + stem + ".spec.json"
		return
	var pid := Subprocess.start_logged(py, PackedStringArray(["-I", script, stem + ".spec.json"]), stem + ".log", "studio")
	if pid <= 0:
		for k: Variant in keys:
			_failed[String(k)] = "the music host could not start"
		return
	for k: Variant in keys:
		_making[String(k)] = {"pid": pid, "done": stem + ".done.json", "log": stem + ".log"}
		_inflight[String(k)] = true


## What a sound still being written is called after its own name: this process's alone, as another may be making the same.
static func _part() -> String:
	return ".%d.part" % OS.get_process_id()


## Whether this session may make sounds where they are kept: a read-only one (a test, an export) uses only those already
## made, unless [member root] was moved aside for it.
static func writable() -> bool:
	return root != ROOT or Files.made_writable()


## Whether sound [param key] is as ready as it will be: made, or known not to be makeable.
func ready_for(key: String) -> bool:
	return _on_disk.has(key) or _clips.has(key) or _made_files.has(key) or _failed.has(key)


## Whether sound [param key] can be heard now: read into frames, or known not to be makeable.
func heard(key: String) -> bool:
	return _clips.has(key) or _failed.has(key)


## Whether sound [param key] is being made on the host now (here or by the other maker).
func making(key: String) -> bool:
	return _making.has(key) or _inflight.has(key)


## Sound [param key] asked to be made, though nothing makes it on its own ([member auto] off); [param again] forgets that it
## failed.
func ask(key: String, again := false) -> void:
	_asked[key] = true
	if again:
		_failed.erase(key)


## Every sound handed that is missing, asked to be made.
func ask_missing() -> void:
	for k: Variant in _specs:
		if not ready_for(k):
			ask(k, true)


## Where sound [param key] stands, as a Pipeline row says it ([constant PipelineRow.STATES]): made, running, queued, failed or
## missing.
func state_of(key: String) -> String:
	if _clips.has(key) or _made_files.has(key) or _on_disk.has(key) or (not reads and FileAccess.file_exists(wav_of(key))):
		return "made"
	if _failed.has(key):
		return "failed"
	if _making.has(key) or _inflight.has(key):
		return "running"
	if auto or _asked.has(key):
		return "queued"
	return "missing"


## Why sound [param key] could not be made, "" where nothing went wrong.
func why(key: String) -> String:
	return String(_failed.get(key, ""))


## Whether it is making anything.
func busy() -> bool:
	return not _making.is_empty() or (not auto and _asked.keys().any(func(k: String) -> bool: return not ready_for(k)))


## The acts [param acts] ([ActMarks]'s) made into motion and sound on the set [param geo], as made - nothing pushing what they
## hold ([method HandsWork.made_of] lays that on): `{made, keys, starts, specs}` - each act's motion ([method HandsWork.motions]),
## its sound's windows (their keys, and where each begins in the act, s) and every window as the host is handed it ([method
## keyed]). Pure; a worker's.
static func make_all(acts: Array, geo: Dictionary, horizons := {}) -> Dictionary:
	var made := HandsWork.motions(acts, geo, horizons)
	var keys: Array = []
	var starts: Array = []
	var specs := {}
	for m: Variant in made:
		var w := keyed((m as Dictionary)["sound"], bool((m as Dictionary).get("open", false)))
		keys.append(w["keys"])
		starts.append(w["starts"])
		specs.merge(w["specs"], true)
	return {"made": made, "keys": keys, "starts": starts, "specs": specs}


## An act's sound ([method HandsWork.made]'s, or as it is heard, [method HandsWork.heard]) as its windows the host makes: `{keys,
## starts, specs}` - each window's key ([method key_of]), where it begins in the act (s) and what the host is handed for it
## ([method spec_of]). [param open] for an act that goes on ([method windows_of]). Pure.
static func keyed(sound: Dictionary, open: bool) -> Dictionary:
	var ks := PackedStringArray()
	var st := PackedFloat32Array()
	var specs := {}
	for w: Variant in windows_of(sound, open):
		var spec := spec_of(w["sound"])
		var k := key_of(spec)
		ks.append(k)
		st.append(float(w["at"]))
		specs[k] = spec
	return {"keys": ks, "starts": st, "specs": specs}


## An act's sound ([method HandsWork.made]'s) as its windows: `[{at, sound}]`, `at` where the window begins in the act (s). One
## that fits a window is itself; a longer one is cut every [constant WINDOW] seconds, each window its stretch of the lanes from
## [constant PRE] before it, and the hits from then until it ends, laid [constant OVERLAP] over the next. An OPEN act's windows
## stop where its motion does (a window is made only once all of it is there); a timed act's last one keeps its tail.
static func windows_of(sound: Dictionary, open: bool) -> Array:
	var secs := float(sound["secs"])
	if not open and secs <= WINDOW + OVERLAP:
		return [{"at": 0.0, "sound": sound}]
	var lr := float(sound.get("lane_rate", Gesture.RATE))
	var out: Array = []
	var k := 0
	while true:
		var a := float(k) * WINDOW
		var last := not open and a + WINDOW + OVERLAP >= secs
		var b := secs if last else a + WINDOW + OVERLAP
		if open and b > secs - 0.05:
			break
		var pre := minf(PRE, a)
		var i0 := int(floor((a - pre) * lr))
		var i1 := int(ceil(b * lr)) + 2
		var w := {"secs": b - a, "tail": float(sound.get("tail", 0.0)) if last else 0.0, "skip": pre,
			"fade": [OVERLAP if k > 0 else 0.004, 0.03 if last else OVERLAP], "lane_rate": lr, "contacts": [], "hits": []}
		if sound.has("tune"):
			w["tune"] = sound["tune"]
		for c: Variant in sound.get("contacts", []):
			var cc := (c as Dictionary).duplicate()
			var lanes := {}
			for key: Variant in (c as Dictionary)["lanes"]:
				var src: PackedFloat32Array = (c as Dictionary)["lanes"][key]
				lanes[key] = src.slice(mini(i0, src.size() - 1), mini(i1, src.size()))
			cc["lanes"] = lanes
			(w["contacts"] as Array).append(cc)
		for h: Variant in sound.get("hits", []):
			var t := float((h as Dictionary)["t"])
			if t >= a - pre and t < b:
				var hh := (h as Dictionary).duplicate()
				hh["t"] = t - (a - pre)
				(w["hits"] as Array).append(hh)
		out.append({"at": a, "sound": w})
		if last:
			break
		k += 1
	return out


## How long an act that goes on is made before the format knows more (s).
const OPEN_LEAST := 60.0


## Whether every sound asked for is ready.
func ready() -> bool:
	for k: Variant in _specs:
		if not ready_for(k):
			return false
	return true


# --- playing -----------------------------------------------------------------------------------------------------------

## The show at [param t]: the sound kept [constant LEAD] ahead of it in a player under [param host] ([SynthPlayer]), begun again
## where the show jumped and held while the show stands still.
func tick(t: float, host: Node) -> void:
	if _player.made_to.is_null():
		_player.rate = RATE
		_player.lead = LEAD
		_player.reset = RESET
		_player.buffer = BUFFER
		_player.name = "ContactSounds"
		_player.made_to = _made_to
		_player.restart = _restart
		_player.make = _make_block
	_player.tick(t, host)


## How far its player has the sound made (show seconds), begun again at [param t0], and its next [param n] samples made.
func _made_to() -> float:
	return _at


func _restart(t0: float) -> void:
	_at = t0


func _make_block(n: int) -> PackedVector2Array:
	var out := render(_at, n)
	_at += float(n) / float(RATE)
	return out


## [param n] samples from show time [param t0]: every placed sound sounding then, and the room under it, faded with the outro.
## Pure.
func render(t0: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(n)
	var s0 := int(round(t0 * RATE))
	if not _room.is_empty():
		var rn := _room.size()
		for i in n:
			out[i] = _room[posmod(s0 + i, rn)]
	for j in _placed_key.size():
		var clip: PackedVector2Array = _clips.get(_placed_key[j], PackedVector2Array())
		if clip.is_empty():
			continue
		var c0 := int(round(_placed_t0[j] * RATE))
		var a := maxi(s0, c0)
		var b := mini(s0 + n, c0 + clip.size())
		var end := _placed_end[j]
		# where its act ends, the hand lifting: from there it dies away, and nothing of it is heard after
		var e0 := int(round(end * RATE)) if end < INF else 1 << 60
		var e1 := e0 + int(RELEASE * RATE)
		b = mini(b, e1)
		# (as loud as its act's Level says)
		var lv := _placed_gain[j]
		for s in range(a, b):
			if s < e0:
				out[s - s0] += clip[s - c0] * lv
			else:
				var g := 1.0 - float(s - e0) / float(e1 - e0)
				out[s - s0] += clip[s - c0] * (g * g * lv)
	# the outro: down with the picture, eased across the block
	var g0 := Openings.fade_out(t0, fade_from, outro)
	var g1 := Openings.fade_out(t0 + float(n) / float(RATE), fade_from, outro)
	if g0 < 1.0 or g1 < 1.0:
		for i in n:
			out[i] *= lerpf(g0, g1, float(i) / float(maxi(n, 1)))
	return out


## What the meters show at show time [param t]: each ear's level over the last [constant METER] seconds (dBFS).
func level_at(t: float) -> Vector2:
	var n := int(METER * RATE)
	var buf := render(t - METER, n)
	var l := 0.0
	var r := 0.0
	for v in buf:
		l += v.x * v.x
		r += v.y * v.y
	return Vector2(linear_to_db(sqrt(l / float(n)) + 1e-9), linear_to_db(sqrt(r / float(n)) + 1e-9))


## Each ear's peak over the last [constant METER] seconds at show time [param t] (dBFS): what a meter shows of the
## hands.
func peak_at(t: float) -> Vector2:
	var pk := Vector2.ZERO
	for v in render(t - METER, int(METER * RATE)):
		pk = Vector2(maxf(pk.x, absf(v.x)), maxf(pk.y, absf(v.y)))
	return Vector2(linear_to_db(pk.x + 1e-9), linear_to_db(pk.y + 1e-9))


## Let go: the player stopped and taken off its host, every job left to finish on its own.
func stop() -> void:
	_player.stop()
	for k: Variant in _reading:
		Workers.release(int((_reading[k] as Dictionary)["task"]))
	_reading = {}
	# a sound still being made goes on in its own process; another may wait for it no longer
	for k: Variant in _making:
		_inflight.erase(k)
	if _room_task >= 0:
		Workers.release(_room_task)
		_room_task = -1


## The room's tone: the hands' sound set's `room` (data/sounds/hands.json, [method SynthKinds.room]). Pure; a worker makes it.
static func room_tone() -> PackedVector2Array:
	return SynthKinds.room(Synth.sound(SET, "room"), RATE)


# --- as whoever changes one hears it --------------------------------------------------------------------------------------------

## How many windows of a sound's calls are heard, how long they are waited for (s), and how often they are looked at (s).
const HEARD_WINDOWS := 2
const HEARD_WAIT := 240.0
const HEARD_STEP := 0.25


## A sound as it stands, waited for while it is made: what it sounds like ([method told]), or `{error}`. [param now]:
## `func(windows: int) -> {state: "planning" | "making" | "made" | "failed" | "gone", heard, windows, why}`.
static func listened(now: Callable) -> Variant:
	var tree := Engine.get_main_loop() as SceneTree
	var waited := 0.0
	while tree != null and waited < HEARD_WAIT:
		var st: Dictionary = now.call(HEARD_WINDOWS) if now.is_valid() else {"state": "gone"}
		match String(st.get("state", "")):
			"made":
				return told(st)
			"failed":
				return {"error": Rules.say("sound/act_listen.replies.unmade", {"why": String(st.get("why", ""))})}
			"gone":
				return {"error": Rules.say("sound/act_listen.replies.closed")}
		await tree.create_timer(HEARD_STEP).timeout
		waited += HEARD_STEP
	return {"error": Rules.say("sound/act_listen.replies.slow")}


## What sound heard [param st] (`{heard: [each window's heard], windows: seconds in all}`) sounds like, in the rules' words: the
## whole sound's loudness and each layer's, its windows taken together (their power averaged, the loudest the loudest).
static func told(st: Dictionary) -> String:
	var secs := 0.0
	var power := 0.0
	var frames := 0
	var loudest := -120.0
	var by := {}                     # layer -> {p (power, seconds weighted), secs, loudest, bright (power weighted), lo, hi}
	for h: Variant in st.get("heard", []):
		var hd: Dictionary = h if h is Dictionary else {}
		var s := float(hd.get("seconds", 0.0))
		secs += s
		for fr: Variant in hd.get("frames", []):
			var p := (_power_of(float(fr[1])) + _power_of(float(fr[2]))) * 0.5
			power += p
			frames += 1
			loudest = maxf(loudest, _db_of(p))
		var layers: Dictionary = hd.get("layers", {})
		for k: Variant in layers:
			var l: Dictionary = layers[k]
			var p := _power_of(float(l.get("db", -120.0)))
			var b: Dictionary = by.get(k, {"p": 0.0, "secs": 0.0, "loudest": -120.0, "bright": 0.0, "lo": INF, "hi": 0.0})
			b["p"] = float(b["p"]) + p * s
			b["secs"] = float(b["secs"]) + s
			b["bright"] = float(b["bright"]) + float(l.get("brightness_hz", 0.0)) * p * s
			b["loudest"] = maxf(float(b["loudest"]), float(l.get("loudest_db", -120.0)))
			var band: Array = l.get("band_hz", [0, 0])
			b["lo"] = minf(float(b["lo"]), float(band[0]))
			b["hi"] = maxf(float(b["hi"]), float(band[1]))
			by[k] = b
	var top := -120.0
	for k: Variant in by:
		top = maxf(top, _db_of(float(by[k]["p"]) / maxf(float(by[k]["secs"]), 1e-9)))
	var told: Array = []
	for k: Variant in by:
		var b: Dictionary = by[k]
		var db := _db_of(float(b["p"]) / maxf(float(b["secs"]), 1e-9))
		told.append({"layer": k, "db": "%.0f" % db, "loudest": "%.0f" % float(b["loudest"]),
			"bright": "%d" % roundi(float(b["bright"]) / maxf(float(b["p"]), 1e-30)), "lo": "%d" % roundi(float(b["lo"])),
			"hi": "%d" % roundi(float(b["hi"])), "under": "%.0f" % (top - db)})
	return Rules.say("sound/act_listen.heard", {"seconds": "%.0f" % secs, "windows": "%.0f" % float(st.get("windows", secs)),
		"average": "%.0f" % _db_of(power / maxf(float(frames), 1.0)), "loudest": "%.0f" % loudest, "layers": told})


static func _power_of(db: float) -> float:
	return pow(10.0, db / 10.0)


static func _db_of(p: float) -> float:
	return 10.0 * log(maxf(p, 1e-12)) / log(10.0)

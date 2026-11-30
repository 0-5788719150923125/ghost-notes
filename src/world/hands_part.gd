extends FormatPart
class_name HandsPart

## HandsPart - what hands nobody sees can work in a format's world (next/formats_as_data.md): the things they work, as rows, and
## which things each of [HandActs]' verbs takes - a format's definition names it with its set. The verbs themselves are the
## engine's ([constant HandActs.VERBS]: rub, brush, scratch, tap, scrape, knock, cup), the same everywhere; what they are done to
## is the set's.
##
## A THING IS ITS SURFACE'S KIND, never its name: `ball` (a soft round thing stroked and pressed - a fur windscreen, measured as a
## ball and its fur), `body` (a hard thing in its place: worked at a point the set measures, `at`, out of it along `normal` - a
## measured direction or an axis of the listener, `x`, `y` or `z` - its strokes along `along`, swaying the thing `shakes` names as
## a tap sways it, `shake`: how fast it sways (Hz), how soon it settles (s) and how far a tap at 1 m/s turns it (radians)), `pair`
## (two things brought up in both hands, `holds` their roles, worked against each other) - each with its `material`
## (contact.py's), its ringing `body` where it rings, the other words a mark may call it by (`also`) and `both` where it is held
## in both hands. A body may say how much of a stroke fits on it (`fit`), how the brush comes at it (`brush_aside` from the hand's
## side, `brush_up`), how its rig rolls as it sways (`roll`, of its tip), that it sits in the ball's reach (`in_ball`: the brush's
## hard parts kept out of the fur round it) and what taps it (`tapped_by`).
##
## WHAT THE HANDS WORK IS MEASURED FROM THE MAKES USED, never assumed ([method measure], the set's `geo`): the listener
## (`listener`); a ball, its rig's part `part` (its radius, middle, how long its fur is and how far out it reaches - `radius` and
## `fur` where none stands); a body, its role `of`'s point `point` (`else` where its make has none, `missing` from where the role
## stands where it has no make); a pair, its box and face as its make is fitted and placed (`box` where none, `placed_as` its
## place); each tool's tip (`tool_tips`); the places a gaze aims at (`looks`); and where each thing that lies until used rests
## (the set's `lies`, the pair's top one stacked on the other).
##
## Test: tests/studio/studio_script_check.gd (the studio's hands, from its definition).

## HANDS AT WORK, PLAYED: mounted in a format with a set, the part reads the note's act marks ([ActMarks], with these rows),
## places each on the voice's words ([ActPlan]), makes its motion on a worker ([HandActs]), keeps what is held clear of the eye
## (the format's `eye_plan()`: a [HeadPlan], {} for the chair) and of the ball's fur, and hears it ([ContactSounds]) - the words
## heard handed in by the format ([method take_words]), its own clock the reading's. WHAT KEEPS A HELD THING CLEAR IS ONE TRACK,
## SEEN AND HEARD: the push is worked out ahead on a worker over show time ([method keep_clear], [method ActPlan.cleared]) and
## each act's sound windows are made from it ([method ActPlan.heard]), so what is seen moved is heard there; then everything is a
## pure function of show time ([method _pose]).

const FIELDS := {
	"things": {"label": "Things", "type": "map", "default": {}, "blurb": "What the hands work, by name: each a row (above)."},
	"takes": {"label": "Takes", "type": "map", "default": {},
		"blurb": "Which things each verb can be done to, by verb: a list, the first its own (what a mark naming none works)."},
	"tools": {"label": "Tools", "type": "map", "default": {},
		"blurb": "The role of the thing a verb is done with, by verb, where a hand brings one (`{\"brush\": \"brush\"}`)."},
	"listener": {"label": "Listener", "type": "map", "default": {},
		"blurb": "Where the hands are heard from: a role's point (`{of, point, else}`, `else` where its make has none), turned as the world's eye looks."},
	"tool_tips": {"label": "Tools' tips", "type": "map", "default": {},
		"blurb": "Each tool's working end, by verb: its make's point and how far out it is where the make has none (`{point, length}`, m)."},
	"looks": {"label": "Looks", "type": "map", "default": {},
		"blurb": "Places measured for what looks at them (a head's gaze), by name: a role's face's middle (`{of, face}`) or where it stands (`{of, origin}`)."},
	"rules": {"label": "Reader's rules", "type": "text", "default": "",
		"blurb": "What a show's reader is told of the marks, by its key in rules/ ([Rules]); none: the format writes no marks itself."},
	"sound": {"label": "Sound asked", "type": "map",
		"default": {"intro": 25, "close": 45, "share": [0.5, 0.8], "under": 0.85, "said_word": 0.52},
		"blurb": "How much of the hands' sound a passage's marks are asked for (s): the intro's and the close's own; a beat's `under` of its talk, and where the plan asks for quiet past `share`.x what that share gives; `said_word` a word's seconds where the producer says none."},
}


## What the hands of format [param key] work ({things, takes, tools}), as its definition says: {} where it has no hands.
static func of(key: String) -> Dictionary:
	var told := Format.part_settings(key, "hands")
	if told.is_empty():
		return {}
	var out := {}
	for k in FIELDS:
		out[k] = told.get(k, (FIELDS[k] as Dictionary)["default"])
	return out


## The marks reader for these hands ([ActMarks]), made once.
func reader() -> ActMarks:
	if _reader == null:
		_reader = ActMarks.new({"things": setting("things"), "takes": setting("takes"), "tools": setting("tools")})
	return _reader


var _reader: ActMarks = null
## The reading's clock as it was this frame, the words it is following, and where each act takes each thing up from.
var _now := 0.0
var _follower := ReadingFollower.new()
# "act|thing" -> where that act takes the thing up from ([method ActPlan.thing_in]); cleared as acts move
var _from := {}
var _subs: Object = null
var _placed_n := -1


func bind_captions(subs) -> bool:
	_subs = subs
	return false


func advance(_features, _delta: float, _bookend: float) -> void:
	_now = float(_subs.now()) if _subs != null and is_instance_valid(_subs) and _subs.has_method("now") \
		else maxf(format.feed.show_time(), 0.0)
	# (a set stood anew: every act's motion made again for it)
	if format.world_set != _made_on:
		_made_on = format.world_set
		_make_for = ""
	_read_document()
	# (a script loaded or the show sought back: the acts placed again on the words heard so far, not only when more come)
	if _placed_n < 0 and _subs != null and is_instance_valid(_subs) and _subs.get("words") is Array:
		take_words(_subs.get("words"), false)
	take_made()
	keep_clear()
	_pose(_now)
	_sounds.now = _now
	_sounds.pump()
	hold_for_sounds()
	_sounds.fade_from = last_sound()
	_sounds.outro = format.feed.tail()
	_sounds.tick(_now, self)
	if _sounds.status != _said:
		_said = _sounds.status
		if not _said.is_empty():
			print("ghost: %s: %s" % [format.key, _said])


var _said := ""
var _made_on: Dictionary = {}


## The session's end: the show no longer held for a sound, every sound stopped, nothing left making on a worker.
func release() -> void:
	if _waiting:
		_waiting = false
		format.feed.wait_for(WAIT_FOR, false)
	_subs = null
	_sounds.stop()
	_settle_tasks()


func _exit_tree() -> void:
	_sounds.stop()
	_settle_tasks()


## (nothing made on a worker for it is left running once it goes)
func _settle_tasks() -> void:
	for task in [_make_task, _clear_task]:
		if int(task) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(task))
	_make_task = -1
	_clear_task = -1
## How many scripts it has loaded ([method load_script]): what a format performing the same words another way watches.
var loaded_n := 0
var _doc_v := -2
var _start := PackedStringArray()      # the words a reading started part way began at, as the document said
var _loaded := false
## The rigs a stroke or a tap sways, as they stood when the set landed ({role: Transform3D}), and the set they are of.
var _bases := {}
var _work: Work = null                  # what poses the things the hands hold ([method _build_work])
var _posed := {}                        # ...where each is this frame, the acts' (pushed clear, at its size), and the moment
var _posed_t := NAN
var _stood: Dictionary = {}


## The reading's document taken in where it changed ([LiveDocument], counted): the script, the Format block's takes, the words its
## acts were changed to and their levels, and the recorder's input gain the take was brought up by (the hands' sounds come up with
## it).
func _read_document() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	var v := LiveDocument.version(_subs)
	if v >= 0 and v == _doc_v:
		return
	_doc_v = v
	var d: Dictionary = _subs.get("document") if _subs.get("document") is Dictionary else {}
	var src := String(d.get("source", ""))
	var start: PackedStringArray = d.get("start_words", PackedStringArray()) if d.get("start_words") is PackedStringArray \
		else PackedStringArray()
	var block: Dictionary = d.get("format", {}) if d.get("format") is Dictionary else {}
	var takes: Dictionary = block.get("takes", {}) if block.get("takes") is Dictionary else {}
	var marks := marks_of(block)
	var mg := float(d.get("mic_gain", 0.0)) if (d.get("mic_gain") is float or d.get("mic_gain") is int) else 0.0
	if not is_equal_approx(mg, _mic_gain):
		_mic_gain = mg
		place_sounds()
	# each act's sound as loud and as muffled as the Sound card says, heard at once (nothing is made again)
	var lv := levels_of(block)
	if lv != _levels:
		_levels = lv
		place_sounds()
	if src == _source and start == _start and takes == _takes and marks == _marks and _loaded:
		return
	_start = start
	_takes = takes
	_marks = marks
	_loaded = true
	load_script(src, start, int(d.get("start_index", -1)))


## Where the close begins (show time, s): the end of the last word - INF until it is heard. Nothing the hands do holds it: they go
## on under the outro and fade with it ([method ActPlan.end_of]).
func last_sound() -> float:
	var last := _follower.known_last()
	if _spoken_n == 0 or last < _spoken_n - 1:
		return INF
	return _follower.st1[last]


## The recorder's input gain the take was brought up by (dB): the hands' sounds come up with it.
func input_gain() -> float:
	return _mic_gain


## The words as these hands follow them ([method Format.words_followed]).
func followed() -> Dictionary:
	return {"follower": _follower, "spoken_n": _spoken_n, "midway": _midway, "heard_n": maxi(_placed_n, 0)}


## The hands' sounds' peak at show time [param t] (each ear, dBFS, at the recorder's gain): what a format's meters show of them.
func peak_at(t: float) -> Vector2:
	return _sounds.peak_at(t)


## The hands' world as the acts' motions and places stand now, as [method ActPlan.thing_in] reads it.
func scene() -> Dictionary:
	return {"made": _made, "t0": _t0, "t1": _t1, "acts": _acts, "geo": format.world_set.get("geo", {}), "from": _from}


## Everything the hands hold at show time [param t]: each thing where its act (or its rest) has it - the act's motion as it was
## made, handed on and swaying ([method ActPlan.thing_in]) and pushed clear as was worked out ahead ([method clear_at]) - the
## ball's fur pressed where it is touched, each rig a stroke or a tap sways swayed about where it stood ([member _bases]), a
## tool's bristles bent.
func _pose(t: float) -> void:
	var stood: Dictionary = format.world_set
	if stood.is_empty():
		return
	var rigs: Dictionary = stood["rigs"]
	var geo: Dictionary = stood["geo"]
	var things: Dictionary = HandActs.hands_of(geo).get("things", {})
	if stood != _stood:
		_stood = stood
		_bases = {}
		_build_work(stood)
		for k in things:
			var role := String((things[k] as Dictionary).get("shakes", ""))
			if not role.is_empty() and rigs.has(role) and not _bases.has(role):
				_bases[role] = (rigs[role] as PropRig).node.transform
	var rests: Dictionary = geo["rests"]
	var tool := HandActs.tool_role(geo, "brush")
	var touches := [null, null]
	var shake := {}
	for role in _bases:
		shake[role] = 0.0
	var posed := {}
	var brushing := -1
	var sc := scene()
	for i in mini(_made.size(), _t0.size()):
		if _t0[i] == INF or _made[i] == null:
			continue
		var m: Dictionary = _made[i]
		var u := t - _t0[i]
		var end := _t1[i]
		var timed := bool((_acts[i] as Dictionary)["timed"])
		var whole := timed and end >= _t0[i] + float(m["secs"]) - 0.05
		if u < 0.0 or t > end + float(m.get("go", HandActs.GO)) + ActPlan.latest(m, "go_late") + 0.3 \
			or (whole and u > float(m["secs"]) + 0.3):
			continue
		# where it ends the hand lifts and what it brought is carried back - unless the act, made whole, does that itself
		var lifted := 0.0 if end == INF else clampf((t - end) / ContactSounds.RELEASE, 0.0, 1.0)
		var held_u := u if (whole or end == INF) else minf(u, end - _t0[i])
		for k in (m["tracks"] as Dictionary):
			var xf: Variant = ActPlan.thing_in(sc, i, String(k), t)
			if xf != null:
				posed[k] = xf
				if String(k) == tool:
					brushing = i
		var hand := String((_acts[i] as Dictionary).get("hand", "right"))
		var slot := 0 if hand == "left" else 1
		for tc in m["touches"]:
			if slot < 2:
				touches[slot] = {"track": tc, "u": minf(held_u, float(m["secs"])), "fade": 1.0 - lifted}
			slot += 1
		for k in (m["shake"] as Dictionary):
			shake[k] = float(shake.get(k, 0.0)) + Gesture.at((m["shake"] as Dictionary)[k], minf(held_u, float(m["secs"]))) \
				* (1.0 - lifted)
	# what is held as clear as was worked out ahead for it ([method keep_clear])
	for k in posed:
		var clear := clear_at(String(k), t)
		if not clear.is_zero_approx():
			posed[k] = (posed[k] as Transform3D).translated(clear)
	var scales: Dictionary = geo.get("scales", {})
	_posed = {}
	for group in ActPlan.kept_of(geo).values():
		for k in group:
			if not rigs.has(k):
				continue
			(rigs[k] as PropRig).held = posed.has(k)
			# (held, as big as it is drawn at rest: a track carries no size; laid out of shot, it lies still)
			if posed.has(k):
				var xf: Transform3D = posed[k]
				var s := float(scales.get(k, 1.0))
				_posed[k] = Transform3D(xf.basis.scaled(Vector3(s, s, s)), xf.origin) if not is_equal_approx(s, 1.0) else xf
			else:
				_posed[k] = rests.get(k, Transform3D())
	_posed_t = t
	# the one act engine poses them where they are ([Work]: each thing along its own way, [method _build_work])
	if _work != null:
		_work.tick(t)
	if rigs.has(tool):
		bend_bristles(rigs[tool], t, brushing)
	# each rig swayed by what struck it, rolled as its row says
	for role in _bases:
		var a := float(shake.get(role, 0.0))
		(rigs[role] as PropRig).node.transform = (_bases[role] as Transform3D) \
			* Transform3D(Basis.from_euler(Vector3(a, 0.0, a * _roll_of(things, role))), Vector3.ZERO)
	# the ball's fur pressed where the fingertips touch it
	var lis: Transform3D = geo["listener"]
	for k in things:
		var row: Dictionary = things[k]
		if String(row.get("kind", "")) == "ball" and rigs.has(String(row.get("rig", ""))):
			(rigs[String(row["rig"])] as PropRig).touch_all(fingers(touches, lis, geo.get("fur_c", lis.origin)))


## What poses the things the hands hold on [param stood]: the one act engine ([Work]), each kept thing taken into it with one act
## the whole show long that follows its own way ([member Work.paths]) - where the acts have it this frame ([method _pose]: handed
## from act to act, waiting, carried back, pushed clear, at its size), else where it rests.
func _build_work(stood: Dictionary) -> void:
	_work = null
	var rigs: Dictionary = stood.get("rigs", {})
	var geo: Dictionary = stood.get("geo", {})
	if rigs.is_empty() or geo.is_empty():
		return
	var work := Work.new()
	work.set_root = stood.get("root")
	var acts: Array = []
	var runs: Array = []
	var paths := {}
	for group in ActPlan.kept_of(geo).values():
		for k in group:
			var rig: PropRig = rigs.get(k)
			if rig == null or rig.node == null:
				continue
			var b := rig.built
			work.take({"name": String(k)},
				{"size": b.get("size", AABB()), "meshes": b.get("meshes", []), "works": [], "wicks": []},
				rig.node)
			var ti := work.things.size() - 1
			var key := String(k)
			paths[key] = func(_u: float, _t: float) -> Transform3D: return _posed.get(key, rig.node.transform)
			runs.append({"i": acts.size(), "t0": -1.0e6, "t1": 1.0e6})
			acts.append({"name": key, "tracks": [{"_ch": "t%d:pose" % ti, "_ti": ti, "law": "follow", "path": key}]})
	work.paths = paths
	work.build({"acts": [], "notes": []}, 0)
	work.rebind({"acts": acts, "notes": []}, 0)
	work.place_runs(runs, 0.0)
	_work = work


## How rig [param role] rolls as it sways: the `roll` of the first thing that sways it.
static func _roll_of(things: Dictionary, role: String) -> float:
	for k in things:
		if String((things[k] as Dictionary).get("shakes", "")) == role:
			return float((things[k] as Dictionary).get("roll", 0.0))
	return 0.0


## The words heard so far (the format's, [method Format._hand_words]): followed, and the acts placed again where more came;
## [param again] where the show was sought back (what had begun lets go).
func take_words(words: Array, again: bool) -> void:
	if again:
		_held = {}
		_placed_n = -1
	_follower.extend(words)
	if words.size() == _placed_n:
		return
	_placed_n = words.size()
	place_acts()


## Where the eye is over show time, as the format performs it (its `eye_plan()`: a [HeadPlan]), {} for one that sits still.
func _eye_plan() -> Dictionary:
	return format.eye_plan() if format != null else {}


## The eye moves otherwise ([HeadPart]): what the hands hold is kept clear of it again.
func eye_moved() -> void:
	moved()


## A hand's fingertips on the windscreen: how far apart (m), and where each was a moment ago - how long ago (s) and how much of
## its press is left there.
const FINGER := 0.016
const TRAIL := [[0.0, 1.0], [0.1, 0.55], [0.2, 0.3]]
const WAIT_AHEAD := 0.3
## Who the show's clock is held for ([method ShowFeed.wait_for]).
const WAIT_FOR := "the studio's sounds"
var _source := ""
var _parsed := {}
var _acts: Array = []
var _made: Array = []                   # each act's motion ([method HandActs.make]), null until made
var _keys: Array = []                   # each act's sound's windows' keys, as it is heard ([method ActPlan.heard_all])
var _starts: Array = []                 # ...and where each window begins in the act (s)
var _specs := {}                        # every window handed to the sounds
var _made_n := 0                        # how many motions have been taken: each numbered as it is ([member _made_id])
var _made_id := {}                      # an act -> the number of the motion it has now
# an act -> what its windows were made from ([method _heard_sig]): its motion, place and push
var _heard := {}
var _heard_need := {}                   # ...and what they are to be made from as the acts and the head stand now
var _horizon := {}                      # an act that goes on -> how long its motion is made (s), or being made
var _t0 := PackedFloat32Array()         # each act's start (INF until placed)
var _t1 := PackedFloat32Array()         # each act's end (INF until known: the word it ends at not yet heard)
var _held := {}                         # an act begun -> its start, kept
var _spoken_n := 0
var _midway := false
var _make_task := -1
var _make_box := {}
var _make_for := ""                     # the source and takes the acts being made are of
var _making_key := ""                   # ...and what they are made of now ([method load_script])
# what keeps the held things clear, worked out ahead ([method keep_clear]): a stretch each, `{sig, track}`
var _clear := []
var _clear_sigs := {}                   # the stretches the acts make now, by what each is of ([method ActPlan.stretches])
var _clear_v := -1                      # ...as of which change to the acts' places, motions or the head
var _clear_task := -1
var _clear_box := {}
var _place_v := 0                       # how many times the acts' places, their motions or the head have changed
var _marks := {}                        # each act's words as a Refine changed them ([method marks_of])
var _takes := {}                        # each act made again: its own number -> its take ([method ActMarks.with_takes])
var _levels := {}                       # how loud and how muffled each act's sound is heard ([method levels_of])
# the recorder's input gain (dB): the take's, which the hands' sounds are brought up by too
var _mic_gain := 0.0
var _sounds := ContactSounds.new()
var _waiting := false                   # the show held for an act's sound
var _tufts: Array = []                  # the brush's tufts of hairs ([method _tufts_of]), and the make they are of
var _tufts_for: PropRig = null

# --- the document and the acts ----------------------------------------------------------------

## The words a Format block [param block] keeps for its acts as a Refine changed them: `{own number: words}`.
static func marks_of(block: Dictionary) -> Dictionary:
	var out := {}
	var m: Dictionary = block.get("marks", {}) if block.get("marks") is Dictionary else {}
	for k in m:
		if m[k] is String and String(k).is_valid_int() and not String(m[k]).strip_edges().is_empty():
			out[String(k)] = String(m[k]).strip_edges()
	return out


## How loud and how muffled a Format block [param block] has the acts' sounds heard: `{own number or "all": {db, muffle}}` - `db`
## a level (0 as made), `muffle` 0 (as made) to 1 (through thick cloth, [method ContactSounds.muffled]); "all" every act's, under
## its own.
static func levels_of(block: Dictionary) -> Dictionary:
	var out := {}
	var m: Dictionary = block.get("levels", {}) if block.get("levels") is Dictionary else {}
	for k in m:
		if not (m[k] is Dictionary) or not (String(k).is_valid_int() or String(k) == "all"):
			continue
		var d: Dictionary = m[k]
		var db := clampf(float(d.get("db", 0.0)) if (d.get("db") is float or d.get("db") is int) else 0.0, MadeSounds.LEVEL_LEAST,
			MadeSounds.LEVEL_MOST)
		var mu := clampf(float(d.get("muffle", 0.0)) if (d.get("muffle") is float or d.get("muffle") is int) else 0.0, 0.0, 1.0)
		if absf(db) > 0.001 or mu > 0.001:
			out[String(k)] = {"db": db, "muffle": mu}
	return out


## What act [param act] is heard as, from [param levels] ([method levels_of]): `{gain, muffle}` - its own level over every act's
## and its mark's (`-6 dB`, [ActMarks]), and its own muffle with every act's and its mark's.
static func tone_of(levels: Dictionary, act: Dictionary) -> Dictionary:
	var own: Dictionary = levels.get(str(int(act.get("own", act.get("seed", 0)))), {})
	var all: Dictionary = levels.get("all", {})
	return {"gain": db_to_linear(float(own.get("db", 0.0)) + float(all.get("db", 0.0)) + float(act.get("db", 0.0))),
		"muffle": clampf(float(own.get("muffle", 0.0)) + float(all.get("muffle", 0.0)) + float(act.get("muffle", 0.0)), 0.0, 1.0)}


## A script loaded: its acts read, the voice followed on its words (from [param start]'s run near word [param near], for a
## reading started part way), and the acts' motions made again on a worker where the script changed. Public for a test.
func load_script(source: String, start := PackedStringArray(), near := -1) -> void:
	_source = source
	loaded_n += 1
	var got := ActPlan.acts_of(reader(), source, _marks, _takes)
	_parsed = got["parsed"]
	_acts = got["acts"]
	# (what the acts are made of, worked out here once: the script, their takes and their words as changed)
	_making_key = _source + JSON.stringify(_takes) + JSON.stringify(_marks)
	moved()
	var spoken: PackedStringArray = _parsed["spoken"]
	_spoken_n = spoken.size()
	var from := TabletScript.find_run(spoken, start, near) if not start.is_empty() else -1
	_midway = not start.is_empty()
	_follower.reset(spoken, from, ActMarks.word_starts(_parsed) if from > 0 else PackedFloat32Array())
	_placed_n = -1
	_held = {}
	_t0 = PackedFloat32Array()
	_t0.resize(_acts.size())
	_t0.fill(INF)
	_t1 = _t0.duplicate()
	if _make_for != _making_key:
		_made = []
		_keys = []
		_starts = []
		_made_id = {}
		_heard = {}
		_heard_need = {}


## The acts' motions, made on a worker once the set stands ([method ContactSounds.motions], as the card makes them, [ActPlan]);
## taken when done, their sounds' windows made from them as they are heard ([method keep_clear]). An act that goes on is made a
## stretch ahead of the show and made longer as the show comes to the end of it (the same where they overlap, so the windows
## already made stay made); only the acts that want it are made again.
func take_made() -> void:
	if format.world_set.is_empty() or _acts.is_empty():
		return
	if _make_task >= 0:
		if not WorkerThreadPool.is_task_completed(_make_task):
			return
		WorkerThreadPool.wait_for_task_completion(_make_task)
		_make_task = -1
		var got := _make_box
		if String(got.get("for", "")) == _make_for:
			var which: Array = got.get("which", [])
			for j in which.size():
				var i := int(which[j])
				_made[i] = (got["made"] as Array)[j]
				_made_n += 1
				_made_id[i] = _made_n
			moved()
	if _make_for != _making_key:
		_make_for = _making_key
		_made = []
		_made.resize(_acts.size())
		_keys = []
		_keys.resize(_acts.size())
		_starts = []
		_starts.resize(_acts.size())
		_specs = {}
		_horizon = {}
		_made_id = {}
		_heard = {}
		_heard_need = {}
	var which: Array = []
	var horizons := {}
	for a in _acts:
		var i := int((a as Dictionary)["i"])
		var open := not bool((a as Dictionary)["timed"])
		var need := ActPlan.horizon(_t0[i], _t1[i], _now) if open else 0.0
		if _made[i] != null and (not open or need <= float(_horizon.get(i, 0.0))):
			continue
		if open:
			horizons[i] = need
			_horizon[i] = horizons[i]
		which.append((a as Dictionary).duplicate(true))
	if which.is_empty():
		return
	_make_box = {}
	var box := _make_box
	var geo: Dictionary = format.world_set["geo"]
	var of := _make_for
	var idx: Array = which.map(func(a: Dictionary) -> int: return int(a["i"]))
	_make_task = WorkerThreadPool.add_task(func() -> void:
		box["made"] = ContactSounds.motions(which, geo, horizons)
		box["which"] = idx
		box["for"] = of)


## Each hand on the windscreen ([param hands]: per hand `{track, u, fade}` or null) as the fingertips that press it: three across
## the stroke, each with where it was a moment ago pressing less ([constant TRAIL]), so the fur is combed along the stroke and
## springs back behind it. [param lis] is the listener; [param middle] the windscreen's own middle, what the fingertips spread
## round.
static func fingers(hands: Array, lis: Transform3D, middle: Vector3) -> Array:
	var out: Array = []
	for h in hands:
		if h == null:
			continue
		var tc: Dictionary = (h as Dictionary)["track"]
		var u := float(h["u"])
		var fade := float(h["fade"])
		for tr in TRAIL:
			var uu := u - float(tr[0])
			if uu < 0.0:
				continue
			var at := Gesture.at3(tc["at"], uu)
			var dep := Gesture.at(tc["depth"], uu) * float(tr[1]) * fade
			if dep <= 0.0:
				continue
			var push := Gesture.at3(tc["push"], uu)
			var nrm := (at - middle).normalized()
			var across := push.cross(nrm)
			if across.length() < 1e-5:
				across = lis.basis.y.cross(nrm)
			across = across.normalized()
			for f in [-1.0, 0.0, 1.0]:
				out.append({"at": at + across * f * FINGER, "depth": dep * (1.0 if f == 0.0 else 0.85), "push": push})
	return out


## Each act where it begins and ends: under the words, as the word after its mark begins, until the word it ends at begins (its
## closing mark's, or where another act takes its hand), its seconds, or past the last word; one said `alone` in the rest the
## voice left for it. One begun is kept where it began.
func place_acts() -> void:
	var p := ActPlan.placed(_acts, _follower, _spoken_n, format.feed.intro_hold if format.feed != null else 0.0,
		format.feed.tail() if format.feed != null else 0.0, _held)
	_t0 = p["t0"]
	_t1 = p["t1"]
	for i in _t0.size():
		if _t0[i] < INF and _now >= _t0[i]:
			_held[i] = _t0[i]
	moved()
	place_sounds()


## The show held while an act about to begin, or going on, has no sound for now yet - its motion not made this far, its windows
## not made from where what it holds is drawn now ([method keep_clear]), or the window sounding now not read (made on the host a
## few at a time, and quickly): it waits rather than play what an export would hear and the live show would not. A sound that
## cannot be made holds nothing.
func hold_for_sounds() -> void:
	var want := false
	for i in _t0.size():
		if _t0[i] == INF or _now < _t0[i] - WAIT_AHEAD or _now > _t1[i]:
			continue
		if i >= _made.size() or _made[i] == null \
			or (not bool((_acts[i] as Dictionary)["timed"]) and _now - _t0[i] > float((_made[i] as Dictionary)["secs"]) - 1.0):
			want = true
			break
		if i >= _keys.size() or _keys[i] == null or String(_heard.get(i, "")) != String(_heard_need.get(i, "-")):
			want = true
			break
		var ks: PackedStringArray = _keys[i] if _keys[i] != null else PackedStringArray()
		var st: PackedFloat32Array = _starts[i] if _starts[i] != null else PackedFloat32Array()
		for j in ks.size():
			var w0 := _t0[i] + st[j]
			if w0 <= _now + WAIT_AHEAD and w0 + _sounds.length_of(ks[j]) >= _now and not _sounds.heard(ks[j]):
				want = true
				break
		if want:
			break
	if want != _waiting:
		_waiting = want
		format.feed.wait_for(WAIT_FOR, want)


## Every act's windows laid where they sound: from where it begins, none past where it ends.
func place_sounds() -> void:
	var placed: Array = []
	for i in mini(_keys.size(), _t0.size()):
		if _t0[i] == INF or _keys[i] == null:
			continue
		var ks: PackedStringArray = _keys[i]
		var st: PackedFloat32Array = _starts[i]
		var tone := tone_of(_levels, _acts[i]) if i < _acts.size() else {"gain": 1.0, "muffle": 0.0}
		for j in ks.size():
			var w0 := _t0[i] + st[j]
			if w0 > _t1[i] + ContactSounds.RELEASE:
				break
			placed.append({"key": ks[j], "t0": w0, "end": _t1[i], "gain": float(tone["gain"]) * db_to_linear(_mic_gain),
				"muffle": tone["muffle"]})
	_sounds.place(placed)


# --- keeping the held things clear, seen and heard --------------------------------------------

## The acts' places, their motions or the head changed: the hand-offs worked out again as they are wanted, and what keeps the held
## things clear and the sounds made from it worked out again ahead ([method keep_clear]).
func moved() -> void:
	_from = {}
	_place_v += 1


## What keeps the held things clear, worked out ahead on a worker ([method ActPlan.cleared], [ThingTrack], [KeepOut]) wherever the
## acts' places, motions or the head changed - each group as the acts have it over each stretch a hand holds it in, pushed clear
## of the eye's path, the windscreen's fur and the other block, the blocks by one push - and, on the same worker from the same
## push, each act's sound's windows made where what it holds is drawn ([method ActPlan.heard_all]). A stretch whose acts and head
## are as they were keeps what was worked out for it, and an act whose motion, place and stretch are as they were keeps its
## windows ([method _heard_sig]); [method _pose] lays the push on, a lookup.
func keep_clear() -> void:
	if _clear_task >= 0:
		if not WorkerThreadPool.is_task_completed(_clear_task):
			return
		WorkerThreadPool.wait_for_task_completion(_clear_task)
		_clear_task = -1
		var kept: Dictionary = {}
		for c in _clear:
			kept[String((c as Dictionary)["sig"])] = c
		for c in _clear_box.get("done", []):
			kept[String((c as Dictionary)["sig"])] = c
		_clear = []
		for sig in _clear_sigs:
			if kept.has(sig):
				_clear.append(kept[sig])
		_take_heard(_clear_box)
	if _clear_v == _place_v or format.world_set.is_empty() or _make_task >= 0:
		return
	_clear_v = _place_v
	var spans := ActPlan.stretches(_made, _t0, _t1, _eye_plan(), format.world_set.get("geo", {}))
	_clear_sigs = {}
	var wanted: Array = []
	var have := {}
	for c in _clear:
		have[String((c as Dictionary)["sig"])] = true
	var of_act := {}
	for sp in spans:
		_clear_sigs[String(sp["sig"])] = true
		for i in sp["is"]:
			of_act[int(i)] = String(sp["sig"])
		if not have.has(String(sp["sig"])):
			wanted.append(sp)
	_clear = _clear.filter(func(c: Dictionary) -> bool: return _clear_sigs.has(String(c["sig"])))
	# each act's windows made again where what they are made from changed
	_heard_need = {}
	var needs := {}
	for i in mini(_made.size(), _t0.size()):
		if _made[i] == null:
			continue
		_heard_need[i] = _heard_sig(i, of_act)
		if String(_heard.get(i, "")) != String(_heard_need[i]):
			needs[i] = _heard_need[i]
	if wanted.is_empty() and needs.is_empty():
		return
	_clear_box = {}
	var box := _clear_box
	var s := ActPlan.scene_of(_made, _t0, _t1, _acts, format.world_set.get("geo", {}))
	var head := _eye_plan()
	var kept_now := _clear.duplicate()
	var of := _make_for
	_clear_task = WorkerThreadPool.add_task(func() -> void:
		var done := ActPlan.cleared(s, wanted, head)
		box["done"] = done
		box["heard"] = ActPlan.heard_all(s, needs.keys(), kept_now + done)
		box["needs"] = needs
		box["for"] = of)


## What act [param i]'s sound windows are made from as it stands: its motion, and - where it holds a thing kept clear and is
## placed - where it begins and the stretch whose push moves what it holds ([param of_act]: an act -> its stretch's `sig`, [method
## ActPlan.stretches]). Its windows are made again only where this changes.
func _heard_sig(i: int, of_act: Dictionary) -> String:
	var id := str(int(_made_id.get(i, 0)))
	if ActPlan.held_of(_made[i], format.world_set.get("geo", {})).is_empty() or _t0[i] == INF or not of_act.has(i):
		return id
	return "%s|%.4f|%s" % [id, _t0[i], String(of_act[i])]


## The windows a worker made from the push ([method keep_clear]'s [param got]) taken: each act's keys and starts, and every window
## wanted handed to the sounds and placed.
func _take_heard(got: Dictionary) -> void:
	var heard: Dictionary = got.get("heard", {})
	if heard.is_empty() or String(got.get("for", "")) != _make_for:
		return
	var needs: Dictionary = got.get("needs", {})
	var fresh := {}
	for i in heard:
		if int(i) >= mini(_keys.size(), _starts.size()):
			continue
		var w: Dictionary = heard[i]
		_keys[int(i)] = w["keys"]
		_starts[int(i)] = w["starts"]
		_heard[int(i)] = needs[i]
		fresh.merge(w["specs"], true)
	# (the sounds wanted are every act's windows as they stand: a window made again under another key is no longer wanted)
	var all: Dictionary = _specs.merged(fresh, true)
	_specs = {}
	for ks in _keys:
		for k in (ks if ks != null else PackedStringArray()):
			if all.has(k):
				_specs[k] = all[k]
	_sounds.want(_specs)
	place_sounds()


## Whether what keeps the held things clear, and the sounds made from it, are worked out for the acts as they stand now. Public
## for a probe.
func clear_ready() -> bool:
	return _clear_task < 0 and _clear_v == _place_v and _make_task < 0


## How far thing [param k] is pushed clear at show time [param t] ([method ActPlan.push_of]): zero where no stretch worked out
## holds it.
func clear_at(k: String, t: float) -> Vector3:
	return ActPlan.push_of(_clear, k, t)


## The brush's hairs at show time [param t] ([Bristles], as a brush laying paint bends them): trailing as it is dragged across
## what it sweeps and bent over as it is pressed leaning, a moment behind as a stiff spring follows; straight in the air. [param
## at] the act holding it now (-1 none).
func bend_bristles(rig: PropRig, t: float, at: int) -> void:
	var tufts := _tufts_of(rig)
	if tufts.is_empty():
		return
	var bent := [Vector3.ZERO, 0.0]
	if at >= 0:
		var m: Dictionary = _made[at]
		var track: Dictionary = (m["tracks"] as Dictionary)["brush"]
		var press: PackedFloat32Array = (m.get("press", {}) as Dictionary).get("brush", PackedFloat32Array())
		var normals: PackedVector3Array = (m.get("normals", {}) as Dictionary).get("brush", PackedVector3Array())
		var t0 := _t0[at]
		var end := _t1[at]
		var secs := float(m["secs"])
		var tip_v: Vector3 = (format.world_set["geo"] as Dictionary).get("brush_tip_v",
			Vector3(0.0, float((format.world_set["geo"] as Dictionary)["brush_tip"]), 0.0))
		var first: Dictionary = tufts[0]
		var target := func(tt: float) -> Array:
			var u := tt - t0
			if u < 0.0 or tt > end or press.is_empty():
				return [Vector3.ZERO, 0.0]
			var x := clampi(int(minf(u, secs) * Gesture.RATE), 0, press.size() - 1)
			var p0 := Work.track_at(track, minf(maxf(u - 0.03, 0.0), secs))
			var p1 := Work.track_at(track, minf(u + 0.03, secs))
			var v := ((p1 * tip_v) - (p0 * tip_v)) / 0.06
			var axis := (p1.basis * (first["axis"] as Vector3)).normalized()
			var n: Vector3 = normals[x] if x < normals.size() else Vector3.ZERO
			var ahead := -(axis - n * axis.dot(n)) if n.length_squared() > 0.5 else Vector3.ZERO
			return Bristles.target(v, press[x], float(first["len"]), axis, ahead, float(first["bends"]))
		bent = Bristles.response(target, t)
	for tf in tufts:
		if not is_instance_valid((tf as Dictionary)["mesh"]):
			_tufts_for = null
			return
		var mi: MeshInstance3D = (tf as Dictionary)["mesh"]
		var mat: ShaderMaterial = (tf as Dictionary)["mat"]
		mat.set_shader_parameter("bristle_bend", mi.global_basis.inverse() * (bent[0] as Vector3) if mi.is_inside_tree()
			else Vector3.ZERO)
		mat.set_shader_parameter("bristle_splay", float(bent[1]))
		mat.set_shader_parameter("bristle_lay", Vector2.ZERO)


## [param rig]'s tufts of hairs (a brush's: [Bristles]), each `{mesh, mat, axis, len, bends}` - its hairs' way out from their root
## in the rig's own space, and how long they are (m); gathered once a make.
func _tufts_of(rig: PropRig) -> Array:
	if _tufts_for == rig:
		return _tufts
	_tufts_for = rig
	_tufts = []
	if not rig.node.is_inside_tree():
		_tufts_for = null
		return _tufts
	var inv := rig.node.global_transform.affine_inverse()
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
		if mat == null or not mat.has_meta("tuft"):
			continue
		var tuft: Dictionary = mat.get_meta("tuft")
		var rel := inv * (mi as MeshInstance3D).global_transform
		_tufts.append({"mesh": mi, "mat": mat, "axis": (rel.basis * (tuft["axis"] as Vector3)).normalized(),
			"len": float(tuft["len"]) * (mi as MeshInstance3D).global_basis.get_scale().y
				/ maxf(rig.node.global_basis.get_scale().y, 1e-4),
			"bends": Bristles.bends_of(String(tuft.get("kind", "round")))})
	return _tufts


# --- for the agents who make an episode for it ([method Format.answer]: each with the format's key first) -----------------------

## [param text] (an episode's script) as its voice reads it in format [param key]: the voice talks over the hands, save an act
## said `alone` - a quiet rest as long as it, where it is written ([constant CardReading.QUIET_MARK]).
static func voiced(key: String, text: String, _doc: Dictionary = {}) -> String:
	var reader := ActMarks.new(of(key))
	var mark := RegEx.create_from_string(ActMarks.MARK)
	var out := ""
	var at := 0
	for m in mark.search_all(text):
		out += text.substr(at, m.get_end() - at)
		at = m.get_end()
		var act := reader.act_of(m.get_string(1), m.get_string(2), [])
		if not bool(act["under"]):
			out += " <!-- quiet: %s -->" % String.num(float(act["secs"]) + ActMarks.AFTER, 2)
	return out + text.substr(at)


## The marks a reader may write in its passages in format [param key]: the hands' acts and where they end ([constant
## ActMarks.EITHER]), and, where it performs a head ([HeadPart]), the head's phrases it calls ([constant HeadMarks.MARK]).
static func reader_marks(key: String) -> String:
	return "(?:%s)|(?:%s)" % [ActMarks.EITHER, HeadMarks.MARK] if _has_head(key) else ActMarks.EITHER


## What format [param key]'s reader is told of its marks: its `rules` ([Rules]), with every word an act's mark may use ([method
## HandActs.vocabulary]) and the show's head phrases where it performs a head - and, from [param told]
## ([method TableProducer._own_work_of]), its passage's planned work and about how long its sound runs ([method sound_seconds]).
static func reader_rules(key: String, told: Dictionary = {}) -> String:
	var rules := String(of(key).get("rules", ""))
	if rules.is_empty():
		return ""
	var planned := String(told.get("work", "")).strip_edges()
	var phrases := _phrases_told(String(told.get("show", ""))) if _has_head(key) else ""
	return Rules.say(rules, {"vocabulary": HandActs.vocabulary(of(key)), "work": not planned.is_empty(), "planned": planned,
		"seconds": sound_seconds(key, told), "phrases": phrases, "has_phrases": not phrases.is_empty()})


## What is wrong with the marks in passage [param text] ([param told] as [method reader_rules] has it), "" for nothing: a word a
## mark does not know, a closing mark that ends nothing, and far less of the hands' sound than the passage was asked for (an act
## that goes on counted for as long as a steady voice takes to reach where it ends) - the reader is asked once more, told this.
static func reader_check(key: String, text: String, told: Dictionary = {}) -> String:
	var faults := PackedStringArray()
	var d := ActMarks.new(of(key)).parse(text)
	var odd := PackedStringArray()
	for u in d["unknown"]:
		odd.append("\"%s\"" % String((u as Array)[1]))
	if _has_head(key):
		for n in HeadMarks.unknown(text, HeadBank.read(String(told.get("show", "")))):
			odd.append("\"%s\" (no phrase of the head is called that)" % n)
	if not odd.is_empty():
		faults.append("these words are in no list a mark may use: %s" % ", ".join(odd))
	var stray: PackedStringArray = d.get("stray", PackedStringArray())
	if not stray.is_empty():
		faults.append("these closing marks end nothing open: %s" % ", ".join(Array(stray).map(func(v: String) -> String: return "<!-- %s -->" % v)))
	var asked := sound_seconds(key, told)
	if not String(told.get("work", "")).strip_edges().is_empty() and asked > 0:
		var made := 0.0
		var lengths := ActMarks.lengths(d)
		for a in d["acts"]:
			made += float(lengths.get(int((a as Dictionary)["i"]), float((a as Dictionary)["secs"])))
		if made < float(asked) * 0.5:
			faults.append("its marks give the hands %d seconds of sound where about %d were asked for" % [roundi(made), asked])
	return "; ".join(faults)


## About how many seconds of the hands' sound a passage's marks take in format [param key] ([param told] as [method reader_rules]
## has it): its `sound`'s intro and close their own; a beat's `under` of its talk (the hands go on under the words), and what the
## episode's share with no words (past `share`.x, the plan's `quiet`) gives beside it where the plan asks for quiet.
static func sound_seconds(key: String, told: Dictionary) -> int:
	var sd: Dictionary = of(key).get("sound", {})
	match String(told.get("beat", "")):
		"intro":
			return int(sd.get("intro", 25))
		"close":
			return int(sd.get("close", 45))
	var words: Vector2i = told.get("words", Vector2i(60, 90)) if told.get("words") is Vector2i else Vector2i(60, 90)
	var talk := float(words.x + words.y) * 0.5 * float(told.get("said_word", sd.get("said_word", 0.52)))
	var quiet := float(told.get("quiet", 0.0))
	var share: Array = sd.get("share", [0.5, 0.8])
	var alone := talk * quiet / maxf(1.0 - quiet, 0.2) if quiet > float(share[0]) else 0.0
	return roundi((talk * float(sd.get("under", 0.85)) + alone) / 5.0) * 5


## The show's head phrases as the reader is told them, a line each ([HeadBank]); "" for a show with none yet.
static func _phrases_told(show: String) -> String:
	var out := PackedStringArray()
	for p in HeadBank.read(show):
		out.append("- %s: %s" % [String((p as Dictionary)["name"]), String((p as Dictionary)["line"])])
	return "\n".join(out)


## Whether format [param key] performs a head ([HeadPart]): its definition names one.
static func _has_head(key: String) -> bool:
	return not Format.part_settings(key, "head").is_empty() \
		or ((Format.REGISTRY.get(key, {}) as Dictionary).get("parts", []) as Array).any(
		func(p: Variant) -> bool: return p is Dictionary and String((p as Dictionary).get("part", "")) == "head")


# --- measured from the makes used (the set's `geo`) ----------------------------------------------------------------------------

## What the hands measure of set [param rigs] as format [param key]'s hands, world and set say it ([method spec_of]): on the set
## part's worker ([method SetPart.restand]) - it touches no tree.
func measure_set(rigs: Dictionary, places: Dictionary) -> Dictionary:
	return measure(rigs, places, spec_of(format.key))


## What [method measure] is told of format [param key]: its hands ([method of]), its world's eye and what it looks at, its set's
## things.
static func spec_of(key: String) -> Dictionary:
	var world := Format.part_settings(key, "world")
	return {"hands": of(key), "eye": FormatPart.as_vec3(world.get("eye", FormatPart.default_of("world", "eye"))),
		"look": FormatPart.as_vec3(world.get("look", FormatPart.default_of("world", "look"))),
			"things": Format.part_settings(key, "set").get("things", [])}


## The set's geometry worked out from where its things really stand ([method SetPart.stand] stood them by their relations and
## moved each where the note places it, [param places]), as [param spec] says (see the header): `{listener, eye, rests, scales,
## hands, ...}` and each thing's measures by the keys its rows name.
static func measure(rigs: Dictionary, places: Dictionary, spec: Dictionary) -> Dictionary:
	var hands: Dictionary = spec.get("hands", {})
	var things: Dictionary = hands.get("things", {})
	var eye: Vector3 = spec.get("eye", Vector3.ZERO)
	var view := Basis.looking_at((spec.get("look", Vector3.FORWARD) as Vector3) - eye, Vector3.UP)
	var geo := {"scales": {}, "hands": hands, "eye": Transform3D(view, eye)}
	var lis: Dictionary = hands.get("listener", {})
	geo["listener"] = Transform3D(view, _point(rigs, lis, spec, Vector3.ZERO))
	for k in things:
		var row: Dictionary = things[k]
		match String(row.get("kind", "body")):
			"ball":
				_ball(geo, rigs, row)
			"pair":
				pass
			_:
				if row.has("at") and row.has("of"):
					geo[String(row["at"])] = _point(rigs, row, spec, FormatPart.as_vec3(row.get("missing", [0.0, 0.0, 0.0])))
	for name in hands.get("looks", {}):
		var look: Dictionary = hands["looks"][name]
		var rig: PropRig = rigs.get(String(look.get("of", "")))
		if rig != null and look.has("face"):
			var face := rig.face(String(look["face"]))
			if face != null:
				geo[String(name)] = rig.node.transform * chain(face, rig.node).origin
		elif bool(look.get("origin", false)):
			geo[String(name)] = rig.node.position if rig != null else _role_at(spec, String(look.get("of", "")))
	# where each thing that lies until used rests, and how big it is drawn wherever a hand holds it (a track carries no size)
	var rests := {}
	for t in SetPlaces.each_thing(spec.get("things", [])):
		if not (t.get("lies") is Array):
			continue
		var key := String(t.get("key", ""))
		var l: Array = t["lies"]
		var deg: Vector3 = FormatPart.as_vec3(l[1])
		var rest := Transform3D(Basis.from_euler(Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z))),
			FormatPart.as_vec3(l[0]))
		if rigs.has(key):
			rest = (rigs[key] as PropRig).node.transform
			(geo["scales"] as Dictionary)[key] = rest.basis.get_scale().x
		rests[key] = rest
	# each tool's tip and its hard parts, as big as its make is drawn
	for verb in hands.get("tool_tips", {}):
		var tip_row: Dictionary = hands["tool_tips"][verb]
		var role := String((hands.get("tools", {}) as Dictionary).get(verb, verb))
		geo["%s_tip" % verb] = float(tip_row.get("length", 0.2))
		if rigs.has(role):
			var rig: PropRig = rigs[role]
			var kt := float((geo["scales"] as Dictionary).get(role, 1.0))
			var tip: Variant = rig.point_in_thing(String(tip_row.get("point", "tip")))
			if tip is Vector3:
				# (in its own space as a hand holds it: an act's track places it by that)
				geo["%s_tip_v" % verb] = (tip as Vector3) * kt
				geo["%s_tip" % verb] = (geo["%s_tip_v" % verb] as Vector3).length()
			geo["%s_hard" % verb] = hard_parts(rig, geo.get("%s_tip_v" % verb, Vector3(0.0, float(geo["%s_tip" % verb]), 0.0)),
				kt)
			geo["%s_box" % verb] = hard_box(rig, kt)
	# the pair: its box and face as its make is fitted and placed, the top one lying on the other
	for k in things:
		var row: Dictionary = things[k]
		if String(row.get("kind", "")) != "pair":
			continue
		var holds: Array = row.get("holds", ["", ""])
		var box := FormatPart.as_box(row.get("box", [-0.075, 0.0, -0.025, 0.15, 0.02, 0.05]))
		geo["block_box"] = box
		geo["block_size"] = box.size
		geo["block_face"] = Vector3(0.0, box.end.y, 0.0)
		var under := String(holds[1])
		if rigs.has(under):
			# (a make fitted to the role says its box as fitted, [method PropMakes.fitted])
			var block: PropRig = rigs[under]
			var bsize: Variant = block.built.get("size")
			if bsize is AABB and (bsize as AABB).size.length() > 0.0:
				var kb := float(SetPlaces.place_of(places.get(String(row.get("placed_as", under)), {})).get("scale", 1.0))
				geo["block_box"] = AABB((bsize as AABB).position * kb, (bsize as AABB).size * kb)
				geo["block_size"] = (geo["block_box"] as AABB).size
				var face: Variant = block.point_in_thing(String(row.get("face", "face")))
				var b: AABB = geo["block_box"]
				geo["block_face"] = (face as Vector3) * float((geo["scales"] as Dictionary).get(under, 1.0)) if face is Vector3 \
					else Vector3(b.get_center().x, b.end.y, b.get_center().z)
		var over := String(holds[0])
		if rests.has(over) and rests.has(under):
			rests[over] = stacked(rests[under], rests[over], geo["block_box"])
			if rigs.has(over):
				(rigs[over] as PropRig).node.transform = rests[over]
	geo["rests"] = rests
	if geo.has("fur_r") and float(geo.get("fur_out", 0.0)) <= float(geo["fur_r"]):
		geo["fur_out"] = float(geo["fur_r"]) + float(geo["fur_len"]) * FurStrands.REACH
	return geo


## A ball's measures ([param row]'s rig `rig`, its part `part`): its radius, middle, how long its fur is and how far out it
## reaches.
static func _ball(geo: Dictionary, rigs: Dictionary, row: Dictionary) -> void:
	geo["fur_r"] = float(row.get("radius", 0.088))
	geo["fur_len"] = float(row.get("fur", 0.024))
	geo["fur_out"] = geo["fur_r"]
	var rig: PropRig = rigs.get(String(row.get("rig", "")))
	if rig == null:
		return
	var screen := rig.part(String(row.get("part", "")))
	if screen == null:
		return
	for mi in screen.find_children("*", "MeshInstance3D", true, false):
		var box := (mi as MeshInstance3D).get_aabb()
		var xf := rig.node.transform * chain(mi, rig.node)
		geo["fur_r"] = maxf(box.size.x, box.size.z) * 0.5 * xf.basis.get_scale().x
		# the ball's own middle, wherever its rig stands: what the hands work round
		geo["fur_c"] = xf * box.get_center()
		# its fur: how long its strands are, and how far out they reach - the ball what is hard keeps out of
		for hair in mi.find_children("*", "MultiMeshInstance3D", true, false):
			if not (hair as Node).has_meta("fur"):
				continue
			var hx := rig.node.transform * chain(hair, rig.node)
			var mat := (hair as GeometryInstance3D).material_override as ShaderMaterial
			if mat != null and mat.get_shader_parameter("fur_len") != null:
				geo["fur_len"] = float(mat.get_shader_parameter("fur_len")) * hx.basis.get_scale().x
			# (the strip's own box: its strands' placeholders stand at the corners of all they may reach, [method
			# FurStrands.strip])
			var mm := (hair as MultiMeshInstance3D).multimesh
			if mm != null and mm.mesh != null:
				var reach := mm.mesh.get_aabb().size * 0.5 * hx.basis.get_scale()
				geo["fur_out"] = minf(reach.x, minf(reach.y, reach.z))
			break
		break


## Where role [param row]'s `of` has its point `point` (its make's, else `else` in its own space), in the world - or, where the
## role has no make, where the set stands it plus [param missing].
static func _point(rigs: Dictionary, row: Dictionary, spec: Dictionary, missing: Vector3) -> Vector3:
	var role := String(row.get("of", ""))
	var rig: PropRig = rigs.get(role)
	if rig == null:
		return _role_at(spec, role) + missing
	var p: Variant = rig.point_in_thing(String(row.get("point", "")))
	return rig.node.transform * (p as Vector3 if p is Vector3 else FormatPart.as_vec3(row.get("else", [0.0, 0.0, 0.0])))


## Where the set stands role [param key] (its `at`), zero where it says nothing.
static func _role_at(spec: Dictionary, key: String) -> Vector3:
	for t in SetPlaces.each_thing(spec.get("things", [])):
		if String(t.get("key", "")) == key:
			return FormatPart.as_vec3(t.get("at"))
	return Vector3.ZERO


## Thing [param over] laid on thing [param under] (both with box [param box], in their own space): where it stands across, turned
## as it is, its underside on the other's top ([constant STACK_GAP] over it).
static func stacked(under: Transform3D, over: Transform3D, box: AABB) -> Transform3D:
	var up := under.basis.y.normalized()
	return Transform3D(over.basis, Vector3(over.origin.x, under.origin.y, over.origin.z) + up
		* (box.end.y - box.position.y + STACK_GAP))


## The hair between two stacked things' faces (m): touching, never in one plane.
const STACK_GAP := 0.0005


## Where node [param n] stands in [param root]'s own space, through every node between.
static func chain(n: Node, root: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != root and at is Node3D:
		xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


## [param rig]'s hard parts (every mesh but a tuft's hairs, [Bristles]) as one box in its own space as a hand holds it ([param k]
## times as big as built).
static func hard_box(rig: PropRig, k: float) -> AABB:
	var out := AABB()
	var any := false
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		var mat := (mi as MeshInstance3D).material_override
		if mat != null and mat.has_meta("tuft"):
			continue
		var b := chain(mi, rig.node) * (mi as MeshInstance3D).get_aabb()
		b = AABB(b.position * k, b.size * k)
		out = b if not any else out.merge(b)
		any = true
	return out


## [param rig]'s hard parts (every mesh but a tuft's hairs, [Bristles]) as capsules along the way to its tip [param tip_v], in its
## own space as a hand holds it ([param k] times as big as built): each `[from, to, radius]` - as far along it and as far round it
## as each part's box reaches, so a capsule holds its part whole.
static func hard_parts(rig: PropRig, tip_v: Vector3, k: float) -> Array:
	var out: Array = []
	var axis := tip_v.normalized() if tip_v.length() > 1e-6 else Vector3.UP
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		var mat := (mi as MeshInstance3D).material_override
		if mat != null and mat.has_meta("tuft"):
			continue
		var box := (mi as MeshInstance3D).get_aabb()
		var xf := chain(mi, rig.node)
		var lo := INF
		var hi := -INF
		var r := 0.0
		for c in 8:
			var p := xf * (box.position + box.size * Vector3(c & 1, (c >> 1) & 1, (c >> 2) & 1)) * k
			var dd := p.dot(axis)
			lo = minf(lo, dd)
			hi = maxf(hi, dd)
			r = maxf(r, (p - axis * dd).length())
		if lo < INF:
			out.append([axis * lo, axis * hi, r])
	return out


## What format [param key]'s hands measure of set [param rigs] ([method measure] with [method spec_of]): a [method
## Format.answer]'s.
static func measure_of(key: String, rigs: Dictionary, places: Dictionary) -> Dictionary:
	return measure(rigs, places, spec_of(key))


## Where format [param key]'s hands are heard from as its set stands the listener's role (its `at`).
static func listener_at(key: String) -> Vector3:
	return _role_at(spec_of(key), String((of(key).get("listener", {}) as Dictionary).get("of", "")))


## The box format [param key]'s pair is measured as where its make says none (its row's `box`).
static func pair_box(key: String) -> AABB:
	var things: Dictionary = of(key).get("things", {})
	for k in things:
		if String((things[k] as Dictionary).get("kind", "")) == "pair":
			return FormatPart.as_box((things[k] as Dictionary).get("box", [-0.075, 0.0, -0.025, 0.15, 0.02, 0.05]))
	return AABB()

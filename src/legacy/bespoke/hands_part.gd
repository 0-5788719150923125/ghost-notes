extends FormatPart
class_name HandsPart

## HandsPart - what hands nobody sees can work in a format's world (next/formats_as_data.md): the things they work, as rows, and
## which things each of the verbs takes - a format's definition names it with its set. The verbs themselves are the engine's
## ([constant VerbLaws.VERBS]: rub, brush, scratch, tap, scrape, knock, cup, show, swirl), the same everywhere; what they are
## done to is the set's.
##
## A THING IS ITS SURFACE'S KIND, never its name ([constant THING], each field's meaning there): `ball` (a soft round thing
## stroked and pressed - a fur windscreen, measured as a ball and its fur), `body` (a hard thing in its place, worked at a point
## the set measures and swaying as a tap sways it), `pair` (two things brought up in both hands, worked against each other),
## `held` (a piece brought from where it lies to where its row shows it and put back, [HeldPiece]). A thing on the set only once a
## make plays it (`asked`) is told to the reader only where one stands, with what it is ([method present], [method asked_of]).
##
## WHAT THE HANDS WORK IS MEASURED FROM THE MAKES USED, never assumed ([method measure], the set's `geo`): the listener
## (`listener`); a ball, its rig's part `part` (its radius, middle, how long its fur is and how far out it reaches - `radius` and
## `fur` where none stands); a body, its role `of`'s point `point` (`else` where its make has none, `missing` from where the role
## stands where it has no make); a pair, its box and face as its make is fitted and placed (`box` where none, `placed_as` its
## place); each tool's tip (`tool_tips`); the places a gaze aims at (`looks`); and where each thing that lies until used rests
## (the set's `lies`, the pair's top one stacked on the other); each piece's box and where it is shown (`held`).
##
## Test: tests/studio/studio_script_check.gd (the studio's hands, from its definition).

## HANDS AT WORK, PLAYED: mounted in a format with a set, the part reads the note's act marks ([ActMarks], with these rows), has
## the spine follow the words and the placing part place each act on them ([SpinePart], [WordsPart]: told as they are placed,
## [method planned]), has the work make its motion on a worker ([method HandsWork.made]), keeps what is held clear of the eye (the
## format's `eye_plan()`: a [HeadPlan], {} for the chair) and of the ball's fur, hears it ([ContactSounds]) and hands its acts to
## the one act engine, whose member poses what they hold ([WorkPart]: [method work_things], [method work_acts], [method
## work_members]; [HandsWork]), its own clock the reading's. WHAT KEEPS A HELD THING CLEAR IS ONE TRACK, SEEN AND HEARD: the push
## is worked out ahead on a worker over show time ([method keep_clear], [method HandsWork.cleared]) and each act's sound windows
## are made from it ([method HandsWork.heard]), so what is seen moved is heard there; then everything is a pure function of show
## time.

const FIELDS := {
	"things": {"label": "Things", "type": "map", "default": {}, "of": THING,
		"blurb": "What the hands work, by name: each a row ([constant THING])."},
	"takes": {"label": "Takes", "type": "map", "default": {}, "of": {"type": "list", "of": {"type": "key"}},
		"blurb": "Which things each verb can be done to, by verb: a list, the first its own (what a mark naming none works)."},
	"tools": {"label": "Tools", "type": "map", "default": {}, "of": {"type": "ref", "to": "roles"},
		"blurb": "The role of the thing a verb is done with, by verb, where a hand brings one (`{\"brush\": \"brush\"}`)."},
	"listener": {"label": "Listener", "type": "map", "default": {}, "fields": {"of": {"type": "ref", "to": "roles"},
		"point": {"type": "key"}, "else": {"type": "vec3"}},
		"blurb": "Where the hands are heard from: a role's point (`{of, point, else}`, `else` where its make has none), turned as the world's eye looks."},
	"tool_tips": {"label": "Tools' tips", "type": "map", "default": {},
		"of": {"type": "record", "fields": {"point": {"type": "key"}, "length": {"type": "meters"}}},
		"blurb": "Each tool's working end, by verb: its make's point and how far out it is where the make has none (`{point, length}`, m)."},
	"looks": {"label": "Looks", "type": "map", "default": {},
		"of": {"type": "record",
			"fields": {"of": {"type": "ref", "to": "roles"}, "face": {"type": "key"}, "origin": {"type": "toggle"}}},
		"blurb": "Places measured for what looks at them (a head's gaze), by name: a role's face's middle (`{of, face}`) or where it stands (`{of, origin}`)."},
	"rules": {"label": "Reader's rules", "type": "map", "default": {},
		"fields": {"file": {"type": "ref", "to": "rules"}, "key": {"type": "key"}},
		"blurb": "What a show's reader is told of the marks, its file and key in rules/ ([Rules]); none: the format writes no marks itself."},
	"sound": {"label": "Sound asked", "type": "map",
		"default": {"intro": 25, "close": 45, "share": [0.5, 0.8], "under": 0.85, "said_word": 0.52},
		"fields": {"intro": {"type": "seconds"}, "close": {"type": "seconds"}, "share": {"type": "pair"},
			"under": {"type": "fraction"},
			"said_word": {"type": "seconds"}},
		"blurb": "How much of the hands' sound a passage's marks are asked for (s): the intro's and the close's own; a beat's `under` of its talk, and where the plan asks for quiet past `share`.x what that share gives; `said_word` a word's seconds where the producer says none."},
	"act_takes": {"was": "takes", "label": "Takes", "type": "map", "default": {}, "note": true, "of": {"type": "whole"},
		"blurb": "Each act done again, `{its own number: its take}` - another performance by the hands, made on the Pipeline card."},
	"marks": {"was": "marks", "label": "Acts' words", "type": "map", "default": {}, "note": true, "of": {"type": "text"},
		"blurb": "The words each act was refined to, `{its own number: words}`."},
	"levels": {"was": "levels", "label": "Levels", "type": "map", "default": {}, "note": true,
		"of": {"type": "record", "fields": {"db": {"type": "number"}, "muffle": {"type": "fraction"}}},
		"blurb": "How loud and how muffled each sound is heard, `{its class or \"all\": {db, muffle}}` - set on the Sound card."},
	"sounds": {"label": "Sounds", "type": "map", "default": {}, "note": true,
		"of": {"type": "record", "fields": {"kept": {"type": "key"}, "v": {"type": "whole"}, "off": {"type": "toggle"}}},
		"blurb": "The sound classes the episode keeps, `{class: {kept, v}}` (a version in the library), `{off: true}` for one taken off ([SoundClasses])."},
}


## A thing the hands work: the fields every kind has, and each kind's own.
const THING := {"type": "one_of", "by": "kind",
	"fields": {
		"label": {"type": "text"}, "blurb": {"type": "told"}, "material": {"type": "key", "blurb": "contact.py's."},
		"body": {"type": "record", "blurb": "Its ringing body, where it rings.",
			"fields": {"shape": {"type": "key"}, "size": {"type": "vec3"}, "material": {"type": "key"}}},
		"also": {"type": "list", "of": {"type": "text"}, "blurb": "The other words a mark may call it by."},
		"both": {"type": "toggle", "blurb": "Held in both hands."},
		"asked": {"type": "toggle", "blurb": "On the set only once a make plays it (the set's too: Generate designs none)."},
		"reach": {"type": "meters",
			"blurb": "How near the capsule the head stays while a hand works it ([method HeadMarks.near])."},
		"tapped_by": {"type": "key", "blurb": "What taps it."}},
	"shapes": {
		"ball": {"type": "record", "fields": {"rig": {"type": "ref", "to": "roles"},
			"part": {"type": "key", "blurb": "Its rig's part measured as the ball."},
			"radius": {"type": "meters", "blurb": "Where no part stands."},
				"fur": {"type": "meters", "blurb": "Where no part stands."}}},
		"body": {"type": "record", "fields": {"at": {"type": "key", "blurb": "The point the set measures it is worked at."},
			"normal": {"type": "data",
				"blurb": "Out of it: a measured direction `[x, y, z]`, or an axis of the listener, `x`, `y` or `z`."},
			"along": {"type": "choice", "options": ["x", "y", "z"], "blurb": "Its strokes' way."},
			"shakes": {"type": "ref", "to": "roles", "blurb": "What a tap on it sways."},
			"shake": {"type": "vec3",
				"blurb": "How fast it sways (Hz), how soon it settles (s), how far a tap at 1 m/s turns it (radians)."},
			"roll": {"type": "number", "blurb": "How its rig rolls as it sways, of its tip."},
			"of": {"type": "ref", "to": "roles", "blurb": "The role whose point `point` it is measured at."},
				"point": {"type": "key"},
			"else": {"type": "vec3", "blurb": "Where its make has no `point`."},
			"missing": {"type": "vec3", "blurb": "From where the role stands, where it has no make."},
			"in_ball": {"type": "toggle", "blurb": "In the ball's reach: the brush's hard parts kept out of the fur round it."},
			"fit": {"type": "fraction", "blurb": "How much of a stroke fits on it."},
			"brush_aside": {"type": "number", "blurb": "How the brush comes at it from the hand's side."},
			"brush_up": {"type": "number", "blurb": "How far up the brush comes at it."}}},
		"pair": {"type": "record",
			"fields": {"holds": {"type": "list", "of": {"type": "key"}, "blurb": "The set's things, by key."},
			"box": {"type": "box", "blurb": "Where no make is fitted."},
				"placed_as": {"type": "key", "blurb": "Its place's name."},
			"face": {"type": "key"}}},
		"held": {"type": "record", "fields": {"show": {"type": "vec3",
			"blurb": "Where it is shown: meters from the listener, the eye's axes (x right, -z toward the camera)."}}},
	}}


## What the hands of format [param key] work ({things, takes, tools}), as its definition says: {} where it has no hands.
static func of(key: String) -> Dictionary:
	var told := Format.part_settings(key, "hands")
	if told.is_empty():
		return {}
	var out := {}
	for k: Variant in FIELDS:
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
# "act|thing" -> where that act takes the thing up from ([method Work.thing_in]); cleared as acts move
var _from := {}
var _subs: Object = null
## The words heard so far, as the format hands them ([method take_words]), and whether the spine is to be handed them again: its
## follower starts over when the acts are placed on a script ([method SpineState.follow_words]), and the format hands words only
## as they grow or the show is sought back.
var _words: Array = []
var _rehand := false
## The spine that follows the words (reached by its key) and the words as it follows them ([SpineState]), taken once.
var _spine: FormatPart = null
var spine_st: SpineState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]): a format with hands has a
## spine.
func took_parts() -> void:
	_spine = format.part_by("spine")
	spine_st = SpineState.of(format)
	if spine_st == null:
		push_error("HandsPart: format '%s' has no spine to follow its words" % format.key)


func bind_captions(subs: Variant) -> bool:
	_subs = subs
	return false


func take_words(words: Array, _again: bool) -> void:
	_words = words


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	_now = heard_now(_subs, maxf(format.feed.show_time(), 0.0))
	# (a set stood anew: every act's motion made again for it)
	if format.world_set != _made_on:
		_made_on = format.world_set
		_make_for = ""
	_read_document()
	# (a script loaded: the acts placed again on the words heard so far, not only when more come)
	if _rehand and _spine != null:
		_rehand = false
		_spine.take_words(_words, false)
	take_made()
	keep_clear()
	# (what the hands hold is posed by the work ([HandsWork], law `hand`); the surfaces they touch drawn by its layers, members
	# beside it, as its frame begins)
	_hands.took(_made, _t0, _t1, _acts, _from, _clear, format.world_set)
	_sounds.now = _now
	_sounds.pump()
	hold_for_sounds()
	VoiceLift.tick()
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
	VoiceLift.let_go()
	_seen_now = false
	if _waiting:
		_waiting = false
		format.feed.wait_for(WAIT_FOR, false)
	_subs = null
	_sounds.stop()
	_settle_tasks()


func _exit_tree() -> void:
	_sounds.stop()
	_settle_tasks()


## (what is made on a worker for it let go as it goes, never waited for: each writes only into its own box, [Workers])
func _settle_tasks() -> void:
	# (what they would have brought is wanted again: a dropped clearing worked out anew, an act that goes on made out again)
	if _clear_task >= 0:
		_clear_v = -1
	if _make_task >= 0:
		_horizon = {}
	for task: Variant in [_make_task, _clear_task]:
		if int(task) >= 0:
			Workers.release(int(task))
	_make_task = -1
	_clear_task = -1
## How many scripts it has loaded ([method load_script]): what a format performing the same words another way watches.
var loaded_n := 0
var _doc_v := -2
var _start := PackedStringArray()      # the words a reading started part way began at, as the document said
var _loaded := false
## What the hands hold, a member of the work that poses it ([HandsWork], joined by [method work_members]).
var _hands := HandsWork.new()


## The reading's document taken in where it changed ([LiveDocument], counted): the script, the Format block's takes, the words its
## acts were changed to and their levels, and the recorder's input gain the take was brought up by (the hands' sounds come up with
## it).
func _read_document() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	if _document_changed():
		_take_document()


## Whether the reading's document is other than it was when last taken in (counted, [LiveDocument]; one that is not counted
## always is): its count kept.
func _document_changed() -> bool:
	var v := LiveDocument.version(_subs)
	if v >= 0 and v == _doc_v:
		return false
	_doc_v = v
	return true


## The reading's document taken in ([method _read_document]).
func _take_document() -> void:
	var d: Dictionary = _subs.get("document") if _subs.get("document") is Dictionary else {}
	var src := String(d.get("source", ""))
	var start: PackedStringArray = d.get("start_words", PackedStringArray()) if d.get("start_words") is PackedStringArray \
		else PackedStringArray()
	# (the note's own are this part's rows, laid over its settings by the format: [method Format.take_note])
	var block := {"marks": setting("marks"), "levels": setting("levels")}
	var takes: Dictionary = setting("act_takes") if setting("act_takes") is Dictionary else {}
	var marks := marks_of(block)
	# (every act's windows made again where a class it calls changed: its words, its seed, taken off)
	var classes := SoundClasses.resolve(setting("sounds") if setting("sounds") is Dictionary else {})
	if classes != _classes:
		_classes = classes
		moved()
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
## on under the outro and fade with it ([method WordsPart.end_of]).
func last_sound() -> float:
	var w := format.held_words()
	var f := w.follower
	var n := w.spoken_n
	if f == null or n == 0 or f.known_last() < n - 1:
		return INF
	return f.st1[f.known_last()]


## The recorder's input gain the take was brought up by (dB): the hands' sounds come up with it.
func input_gain() -> float:
	return _mic_gain


## The hands' sounds' peak at show time [param t] (each ear, dBFS, at the recorder's gain): what a format's meters show of them.
func peak_at(t: float) -> Vector2:
	return _sounds.peak_at(t)


## The moment the acts are placed against ([method Format.now]): the reading's own clock, as the hands follow it.
func acts_planned() -> Dictionary:
	return {"now": _now}


var _held_plan := Format.ActPlan.new()


## The moment the acts are placed against, typed ([method Format.held_plan]): no acts of its own.
func plan_held() -> Format.ActPlan:
	_held_plan.now = _now
	return _held_plan


## The things the hands hold, for the one act engine that poses them ([WorkPart]): each kept thing of the set as it stands.
func work_things() -> Array:
	var out: Array = []
	var stood: Dictionary = format.world_set
	var rigs: Dictionary = stood.get("rigs", {})
	var geo: Dictionary = stood.get("geo", {})
	if rigs.is_empty() or geo.is_empty():
		return out
	for group: Variant in HandsWork.kept_of(geo).values():
		for k: Variant in group:
			var rig: PropRig = rigs.get(k)
			if rig != null and rig.node != null:
				out.append({"name": String(k), "rig": rig, "node": rig.node})
	return out


## Each kept thing in the hands' keeping the whole show long, the thing [param thing_of] names: one track of law `hand`, which
## the work poses from the hands' acts ([HandsWork]).
func work_acts(thing_of: Callable) -> Array:
	var out: Array = []
	for th: Variant in work_things():
		var key := String((th as Dictionary)["name"])
		var ti := int(thing_of.call(key))
		if ti < 0:
			continue
		out.append({"name": key, "tracks": [{"_ch": "t%d:pose" % ti, "_ti": ti, "law": "hand", "thing": key}], "t0": -1.0e6,
			"t1": 1.0e6})
	return out


## What the hands bring to the work that poses their things: the member that holds them ([HandsWork]) and the layers of what
## they touch, each drawing its thing in the work's frame ([method HandsWork.layers]).
func work_members() -> Array:
	return [_hands] + _hands.layers()


## Where the eye is over show time, as the format performs it (its `eye_plan()`: a [HeadPlan]), {} for one that sits still.
func _eye_plan() -> Dictionary:
	return format.eye_plan() if format != null else {}


## The eye moves otherwise ([HeadPart]): what the hands hold is kept clear of it again.
func eye_moved() -> void:
	moved()


## How far ahead of the show (s) an act's sound holds it as it plays, and as it begins: where playback begins (a play, a jump)
## every sound within START_AHEAD is waited for there, so a show waits to start rather than stop a few seconds in. A start
## held past START_MOST (s) lets go and waits as it plays.
const WAIT_AHEAD := 0.3
const START_AHEAD := ContactSounds.AHEAD
const START_MOST := 60.0
## Who the show's clock is held for ([method ShowFeed.wait_for]).
const WAIT_FOR := "the studio's sounds"
var _source := ""
var _parsed := {}
var _acts: Array = []
var _made: Array = []                   # each act's motion ([method HandsWork.made]), null until made
var _secs := PackedFloat64Array()       # ...how long each is made (s)
var _act_i := PackedInt32Array()        # each act's own number, and whether it goes on (1) or is timed (0), as read
var _act_open := PackedByteArray()
var _keys: Array = []                   # each act's sound's windows' keys, as it is heard ([method HandsWork.heard_all])
var _starts: Array = []                 # ...and where each window begins in the act (s)
var _of: Array = []                     # ...and the class each window is heard in ([SoundClasses])
var _classes := {}                      # the sound classes the episode keeps, as read ([method SoundClasses.resolve])
var _specs := {}                        # every window handed to the sounds
var _made_n := 0                        # how many motions have been taken: each numbered as it is ([member _made_id])
var _made_id := {}                      # an act -> the number of the motion it has now
# an act -> what its windows were made from ([method _heard_sig]): its motion, place and push
var _heard := {}
var _heard_need := {}                   # ...and what they are to be made from as the acts and the head stand now
var _horizon := {}                      # an act that goes on -> how long its motion is made (s), or being made
var _t0 := PackedFloat32Array()         # each act's start (INF until placed)
var _t1 := PackedFloat32Array()         # each act's end (INF until known: the word it ends at not yet heard)
var _make_task := -1
var _make_box := {}
var _make_for := ""                     # the source and takes the acts being made are of
var _making_key := ""                   # ...and what they are made of now ([method load_script])
# what keeps the held things clear, worked out ahead ([method keep_clear]): a stretch each, `{sig, track}`
var _clear := []
var _clear_sigs := {}                   # the stretches the acts make now, by what each is of ([method HandsWork.stretches])
var _clear_v := -1                      # ...as of which change to the acts' places, motions or the head
var _clear_more := false                # ...worked out near the show first, the rest still to do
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
var _held_since := 0                    # ...since when (ms), and for what: said in the log as it lets go
var _held_for := ""
var _held_first := ""
var _starting := true                   # playback has just begun here: held for START_AHEAD ([method hold_for_sounds])
var _start_since := 0                   # ...since when (ms)
var _seen_now := false                  # ...a show time seen at all
var _last_now := 0.0

# --- the document and the acts ----------------------------------------------------------------

## The words a Format block [param block] keeps for its acts as a Refine changed them: `{own number: words}`.
static func marks_of(block: Dictionary) -> Dictionary:
	var out := {}
	var m: Dictionary = block.get("marks", {}) if block.get("marks") is Dictionary else {}
	for k: Variant in m:
		if m[k] is String and String(k).is_valid_int() and not String(m[k]).strip_edges().is_empty():
			out[String(k)] = String(m[k]).strip_edges()
	return out


## How loud and how muffled a Format block [param block] has the sounds heard: `{class or "all": {db, muffle}}` - `db` a level (0
## as made), `muffle` 0 (as made) to 1 (through thick cloth, [method ContactSounds.muffled]); "all" every class's, under its own.
static func levels_of(block: Dictionary) -> Dictionary:
	var out := {}
	var m: Dictionary = block.get("levels", {}) if block.get("levels") is Dictionary else {}
	for k: Variant in m:
		if not (m[k] is Dictionary) or String(k).strip_edges().is_empty() or String(k).is_valid_int():
			continue
		var d: Dictionary = m[k]
		var db := clampf(float(d.get("db", 0.0)) if (d.get("db") is float or d.get("db") is int) else 0.0, MadeSounds.LEVEL_LEAST,
			MadeSounds.LEVEL_MOST)
		var mu := clampf(float(d.get("muffle", 0.0)) if (d.get("muffle") is float or d.get("muffle") is int) else 0.0, 0.0, 1.0)
		if absf(db) > 0.001 or mu > 0.001:
			out[String(k)] = {"db": db, "muffle": mu}
	return out


## What act [param act]'s sound in class [param cls] is heard as, from [param levels] ([method levels_of]): `{gain, muffle}` - its
## class's level over every class's and its mark's (`-6 dB`, [ActMarks]), and its class's muffle with every class's and its
## mark's.
static func tone_of(levels: Dictionary, act: Dictionary, cls := "") -> Dictionary:
	var own: Dictionary = levels.get(cls, {}) if not cls.is_empty() else {}
	var all: Dictionary = levels.get("all", {})
	return {"gain": db_to_linear(float(own.get("db", 0.0)) + float(all.get("db", 0.0)) + float(act.get("db", 0.0))),
		"muffle": clampf(float(own.get("muffle", 0.0)) + float(all.get("muffle", 0.0)) + float(act.get("muffle", 0.0)), 0.0, 1.0)}


## A script loaded: its acts read, the voice followed on its words (from [param start]'s run near word [param near], for a
## reading started part way), and the acts' motions made again on a worker where the script changed. Public for a test.
func load_script(source: String, start := PackedStringArray(), near := -1) -> void:
	_source = source
	loaded_n += 1
	var got := HandsWork.acts_of(reader(), source, _marks, _takes)
	_parsed = got["parsed"]
	_acts = got["acts"]
	_act_i = PackedInt32Array()
	_act_open = PackedByteArray()
	for a: Variant in _acts:
		_act_i.append(int((a as Dictionary)["i"]))
		_act_open.append(0 if bool((a as Dictionary)["timed"]) else 1)
	# (what the acts are made of, worked out here once: the script, their takes and their words as changed)
	_making_key = _source + JSON.stringify(_takes) + JSON.stringify(_marks)
	moved()
	var spoken: PackedStringArray = _parsed["spoken"]
	var from := WordMatch.find_run(spoken, start, near) if not start.is_empty() else -1
	if spine_st != null:
		_rehand = true
		spine_st.follow_words(spoken, PackedByteArray(), from, ActMarks.word_starts(_parsed) if from > 0
			else PackedFloat32Array(), 0.0, false, not start.is_empty())
	format.asked("take_acts", [_acts], null)
	_t0 = PackedFloat32Array()
	_t0.resize(_acts.size())
	_t0.fill(INF)
	_t1 = _t0.duplicate()
	if _make_for != _making_key:
		_made = []
		_secs = PackedFloat64Array()
		_keys = []
		_starts = []
		_of = []
		_made_id = {}
		_heard = {}
		_heard_need = {}


## The acts' motions, made on a worker once the set stands ([method HandsWork.motions], as the card makes them);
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
				_secs[i] = float((_made[i] as Dictionary)["secs"])
				_made_n += 1
				_made_id[i] = _made_n
			moved()
	if _make_for != _making_key:
		_make_for = _making_key
		_made = []
		_made.resize(_acts.size())
		_secs = PackedFloat64Array()
		_secs.resize(_acts.size())
		_keys = []
		_keys.resize(_acts.size())
		_starts = []
		_starts.resize(_acts.size())
		_of = []
		_of.resize(_acts.size())
		_specs = {}
		_horizon = {}
		_made_id = {}
		_heard = {}
		_heard_need = {}
	var which: Array = []
	var idx: Array = []
	var horizons := {}
	for j in _acts.size():
		var i := _act_i[j]
		var open := _act_open[j] == 1
		var need := HandsWork.horizon(_t0[i], _t1[i], _now) if open else 0.0
		if _made[i] != null and (not open or need <= float(_horizon.get(i, 0.0))):
			continue
		if open:
			horizons[i] = need
			_horizon[i] = horizons[i]
		which.append((_acts[j] as Dictionary).duplicate(true))
		idx.append(i)
	if _make_task < 0 and not which.is_empty():
		_make_away(which, idx, horizons)


## Acts [param which] (their own numbers [param idx]) made on a worker ([method HandsWork.motions]), those that go on [param
## horizons] long.
func _make_away(which: Array, idx: Array, horizons: Dictionary) -> void:
	var box := {}
	_make_box = box
	var geo: Dictionary = format.world_set["geo"]
	var of := _make_for
	_make_task = WorkerThreadPool.add_task(func() -> void:
		box["made"] = HandsWork.motions(which, geo, horizons)
		box["which"] = idx
		box["for"] = of)


## Each act where it begins and ends, as the placing part has placed it on the words ([WordsPart], through the spine): its sounds
## laid where they fall.
func planned() -> void:
	_t0 = format.asked("starts", [], PackedFloat32Array())
	_t1 = format.asked("ends", [], PackedFloat32Array())
	moved()
	place_sounds()


## The show held while an act about to begin, or going on, has no sound for now yet - its motion not made this far, its windows
## not laid, or being laid out again ([method keep_clear]) and those it has running out before the show, or the window sounding
## now not read (made on the host a few at a time, and quickly): it waits rather than play what an export would hear and the live
## show would not. An act laid out again plays on over the windows it has. A sound that cannot be made holds nothing.
func hold_for_sounds() -> void:
	# (playback begun here - the first frame, or the show time gone back or jumped: held for what it is about to play)
	if not _seen_now or _now < _last_now - 0.001 or _now > _last_now + ContactSounds.RESET:
		_starting = true
		_start_since = Time.get_ticks_msec()
	_seen_now = true
	_last_now = _now
	if _starting and Time.get_ticks_msec() - _start_since > START_MOST * 1000.0:
		_starting = false
	var ahead := START_AHEAD if _starting else WAIT_AHEAD
	var want := false
	var why := ""
	# (as it begins: the acts read but not placed yet are waited for too)
	if _starting and _t0.size() < _act_i.size():
		want = true
		why = "the acts placed"
	for i in _t0.size():
		if want:
			break
		if _t0[i] == INF or _now < _t0[i] - ahead or _now > _t1[i]:
			continue
		if i >= _made.size() or _made[i] == null \
			or (_act_open[i] == 1 and _now - _t0[i] > _secs[i] - 1.0):
			want = true
			why = "act %d's motion" % (i + 1)
			break
		if i >= _keys.size() or _keys[i] == null \
			or (String(_heard.get(i, "")) != String(_heard_need.get(i, "-")) and not _laid_to(i, _now + ahead)):
			want = true
			why = "act %d's sound laid out again" % (i + 1)
			break
		var ks: PackedStringArray = _keys[i] if _keys[i] != null else PackedStringArray()
		var st: PackedFloat32Array = _starts[i] if _starts[i] != null else PackedFloat32Array()
		for j in ks.size():
			var w0 := _t0[i] + st[j]
			if not _laid(i, w0):
				continue
			if w0 <= _now + ahead and w0 + _sounds.length_of(ks[j]) >= _now and not _sounds.heard(ks[j]):
				want = true
				var state := "being made" if _sounds.making(ks[j]) \
					else ("being read" if _sounds.ready_for(ks[j]) else "waiting to be made")
				why = "act %d's sound, window %d (%s)" % [i + 1, j + 1, state]
				break
		if want:
			break
	if not want:
		_starting = false
	if want and not _waiting:
		_held_since = Time.get_ticks_msec()
		_held_first = why
	if want:
		_held_for = why
	if want != _waiting:
		_waiting = want
		format.feed.wait_for(WAIT_FOR, want)
		# (how long the show stood still for the hands, where, and for what, said once it goes on)
		if not want:
			print("ghost: the hands held the show %.1f s at %s, first for %s, last for %s" % [
				(Time.get_ticks_msec() - _held_since) / 1000.0, Clock.text(_now), _held_first, _held_for])


## Whether act [param i]'s windows as laid now sound as far as show time [param t] (or to where it ends, if sooner): while they
## are laid out again ([method keep_clear]) the show plays on over those it has, and is held only where they run out.
func _laid_to(i: int, t: float) -> bool:
	var ks: PackedStringArray = _keys[i]
	var st: PackedFloat32Array = _starts[i] if i < _starts.size() and _starts[i] != null else PackedFloat32Array()
	var to := -INF
	for j in mini(ks.size(), st.size()):
		to = maxf(to, _t0[i] + st[j] + _sounds.length_of(ks[j]))
	return to >= minf(t, _t1[i])


## Whether act [param i]'s window beginning at show time [param w0] is laid at all: none begins past where the act ends and its
## hand lifts. What is not laid is never read, so it is never waited for either ([method hold_for_sounds]).
func _laid(i: int, w0: float) -> bool:
	return w0 <= _t1[i] + ContactSounds.RELEASE


## Every act's windows laid where they sound: from where it begins, none past where it ends.
func place_sounds() -> void:
	var placed: Array = []
	for i in mini(_keys.size(), _t0.size()):
		if _t0[i] == INF or _keys[i] == null:
			continue
		var ks: PackedStringArray = _keys[i]
		var st: PackedFloat32Array = _starts[i]
		var of: PackedStringArray = _of[i] if i < _of.size() and _of[i] != null else PackedStringArray()
		for j in ks.size():
			var w0 := _t0[i] + st[j]
			if not _laid(i, w0):
				continue
			var tone := tone_of(_levels, _acts[i], of[j] if j < of.size() else "") if i < _acts.size() \
				else {"gain": 1.0, "muffle": 0.0}
			placed.append({"key": ks[j], "t0": w0, "end": _t1[i], "gain": float(tone["gain"]) * db_to_linear(_mic_gain),
				"muffle": tone["muffle"]})
	_sounds.place(placed)


# --- keeping the held things clear, seen and heard --------------------------------------------

## The acts' places, their motions or the head changed: the hand-offs worked out again as they are wanted, and what keeps the held
## things clear and the sounds made from it worked out again ahead ([method keep_clear]).
func moved() -> void:
	_from = {}
	_place_v += 1


## What keeps the held things clear, worked out ahead on a worker ([method HandsWork.cleared], [ThingTrack], [KeepOut]) wherever
## the acts' places, motions or the head changed - the stretches and acts near the show first ([constant ContactSounds.AHEAD]),
## the show held only for those, the rest the round after - each group as the acts have it over each stretch a hand holds it in,
## pushed clear of the eye's path, the windscreen's fur and the other block, the blocks by one push - and, on the same worker from
## the same push, each act's sound's windows made where what it holds is drawn ([method HandsWork.heard_all]). A stretch whose
## acts and head are as they were keeps what was worked out for it, and an act whose motion, place and stretch are as they were
## keeps its windows ([method _heard_sig]); the work lays the push on ([method HandsWork.push_of]), a lookup.
func keep_clear() -> void:
	if _clear_task >= 0:
		if not WorkerThreadPool.is_task_completed(_clear_task):
			return
		WorkerThreadPool.wait_for_task_completion(_clear_task)
		_clear_task = -1
		var kept: Dictionary = {}
		for c: Variant in _clear:
			kept[String((c as Dictionary)["sig"])] = c
		for c: Variant in _clear_box.get("done", []):
			kept[String((c as Dictionary)["sig"])] = c
		_clear = []
		for sig: Variant in _clear_sigs:
			if kept.has(sig):
				_clear.append(kept[sig])
		_take_heard(_clear_box)
	if _clear_stale():
		_clear_again()


## Whether the acts' places, motions or the head changed since what keeps the held things clear was last worked out, with a set
## standing and no motion being made.
func _clear_stale() -> bool:
	return (_clear_v != _place_v or _clear_more) and not format.world_set.is_empty() and _make_task < 0


## What keeps the held things clear worked out again for the acts as they stand ([method keep_clear]).
func _clear_again() -> void:
	_clear_v = _place_v
	_clear_more = false
	var spans := HandsWork.stretches(_made, _t0, _t1, _eye_plan(), format.world_set.get("geo", {}))
	_clear_sigs = {}
	var wanted: Array = []
	var have := {}
	for c: Variant in _clear:
		have[String((c as Dictionary)["sig"])] = true
	var of_act := {}
	for sp: Variant in spans:
		_clear_sigs[String(sp["sig"])] = true
		# (an act's sound follows what it holds as it is handed on within its stretch: made again where any act there is)
		var ids := PackedStringArray()
		for i: Variant in sp["is"]:
			ids.append(str(int(_made_id.get(int(i), 0))))
		for i: Variant in sp["is"]:
			of_act[int(i)] = String(sp["sig"]) + "|" + ",".join(ids)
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
	# (near the show first - what it is about to play, as the sounds' own windows are kept - the rest the round after)
	var lo := _now - ContactSounds.BEHIND
	var hi := _now + ContactSounds.AHEAD
	var near_w := wanted.filter(func(sp: Dictionary) -> bool: return float(sp["to"]) >= lo and float(sp["from"]) <= hi)
	var near_n := {}
	for i: Variant in needs:
		if _t1[int(i)] >= lo and _t0[int(i)] <= hi:
			near_n[i] = needs[i]
	if not (near_w.is_empty() and near_n.is_empty()) and (near_w.size() < wanted.size() or near_n.size() < needs.size()):
		wanted = near_w
		needs = near_n
		_clear_more = true
	if wanted.is_empty() and needs.is_empty():
		return
	var box := {}
	_clear_box = box
	var s := HandsWork.scene_of(_made, _t0, _t1, _acts, format.world_set.get("geo", {}))
	var head := _eye_plan()
	var kept_now := _clear.duplicate()
	var of := _make_for
	var classes := _classes.duplicate(true)
	_clear_task = WorkerThreadPool.add_task(func() -> void:
		var done := HandsWork.cleared(s, wanted, head)
		box["done"] = done
		box["heard"] = HandsWork.heard_all(s, needs.keys(), kept_now + done, classes)
		box["needs"] = needs
		box["for"] = of)


## What act [param i]'s sound windows are made from as it stands: its motion and its classes, and - where it holds a thing kept
## clear and is placed - where it begins and the stretch whose push moves what it holds ([param of_act]: an act -> its stretch's
## `sig`, [method HandsWork.stretches]). Its windows are made again only where this changes.
func _heard_sig(i: int, of_act: Dictionary) -> String:
	var id := "%d|%08x" % [int(_made_id.get(i, 0)), hash(_classes) & 0xffffffff]
	if HandsWork.held_of(_made[i], format.world_set.get("geo", {})).is_empty() or _t0[i] == INF or not of_act.has(i):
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
	for i: Variant in heard:
		if int(i) >= mini(_keys.size(), _starts.size()):
			continue
		var w: Dictionary = heard[i]
		_keys[int(i)] = w["keys"]
		_starts[int(i)] = w["starts"]
		if int(i) < _of.size():
			_of[int(i)] = w["classes"]
		_heard[int(i)] = needs[i]
		fresh.merge(w["specs"], true)
	# (the sounds wanted are every act's windows as they stand: a window made again under another key is no longer wanted)
	var all: Dictionary = _specs.merged(fresh, true)
	_specs = {}
	for ks: Variant in _keys:
		for k: Variant in (ks if ks != null else PackedStringArray()):
			if all.has(k):
				_specs[k] = all[k]
	_sounds.want(_specs)
	place_sounds()


## Whether what keeps the held things clear, and the sounds made from it, are worked out for the acts as they stand now. Public
## for a probe.
func clear_ready() -> bool:
	return _clear_task < 0 and _clear_v == _place_v and _make_task < 0


## How far thing [param k] is pushed clear at show time [param t] ([method HandsWork.push_of]): zero where no stretch worked out
## holds it.
func clear_at(k: String, t: float) -> Vector3:
	return HandsWork.push_of(_clear, k, t)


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
## ActMarks.EITHER]), and, where it performs a head ([HeadPart]), the head's phrases it calls and where its eyes look ([constant
## HeadMarks.EITHER]).
static func reader_marks(key: String) -> String:
	return "(?:%s)|(?:%s)" % [ActMarks.EITHER, HeadMarks.EITHER] if _has_head(key) else ActMarks.EITHER


## What format [param key]'s reader is told of its marks: its `rules` ([Rules]), with every word an act's mark may use ([method
## VerbLaws.vocabulary]) and the show's head phrases where it performs a head - and, from [param told]
## ([method TableProducer._own_work_of]), its passage's planned work and about how long its sound runs ([method sound_seconds]).
static func reader_rules(key: String, told: Dictionary = {}) -> String:
	var said: Variant = of(key).get("rules", {})
	var rules := "%s.%s" % [said["file"], said["key"]] if said is Dictionary and (said as Dictionary).has("file") else ""
	if rules.is_empty():
		return ""
	var planned := String(told.get("work", "")).strip_edges()
	var phrases := _phrases_told(String(told.get("show", ""))) if _has_head(key) else ""
	var own := EpisodeOwn.read(String(told.get("episode", "")))
	var asked := asked_of(key, own, told.get("adds", []) as Array)
	var sounds := sounds_told(own)
	# (told only a writer at work on an episode: the rules told with none are every episode's fingerprint, [method
	# TableEpisode.marks_rules], and a line more there would mark every episode's words stale)
	var sights := sights_told(key, own) if _has_head(key) and not String(told.get("episode", "")).is_empty() else []
	return Rules.say(rules, {"vocabulary": VerbLaws.vocabulary(present(key, asked)), "work": not planned.is_empty(),
		"planned": planned,
		"seconds": sound_seconds(key, told), "phrases": phrases, "has_phrases": not phrases.is_empty(), "sounds": sounds,
		"has_sounds": not sounds.is_empty(), "sights": sights, "has_sights": not sights.is_empty()})


## What format [param key]'s head can be told to look at ([method HeadMarks.look_of]: its head part's `sights`), as its reader is
## told them: `{name, blurb}` each - a thing an episode asked for ([param own]'s set makes, [EpisodeOwn]) told as it was asked.
static func sights_told(key: String, own: Dictionary) -> Array:
	var rows: Dictionary = Format.part_settings(key, "head").get("sights", {})
	var oth: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
	var makes: Dictionary = oth.get("set.makes", {}) if oth.get("set.makes") is Dictionary else {}
	var out: Array = []
	for name: Variant in rows:
		var row: Dictionary = rows[name]
		var made: Dictionary = makes.get(String(row.get("of", "")), {}) if makes.get(String(row.get("of", ""))) is Dictionary \
			else {}
		var asked := String(made.get("asked", "")).strip_edges()
		out.append({"name": String(name), "blurb": asked if not asked.is_empty() else String(row.get("blurb", ""))})
	return out


## The show's sounds an episode's own [param own] keeps ([EpisodeOwn], the hands' `sounds`, [SoundClasses]), as its reader is told
## them: `{name, locked}` each, none taken off it.
static func sounds_told(own: Dictionary) -> Array:
	var rows: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
	var row: Dictionary = rows.get("hands.sounds", {}) if rows.get("hands.sounds") is Dictionary else {}
	var out: Array = []
	for k: Variant in row:
		if not SoundClasses.is_off(row, String(k)):
			out.append({"name": String(k), "locked": EpisodeOwn.locked(own, SoundClasses.LOCK + String(k))})
	return out


## Format [param key]'s hands as its reader is told them: each thing on the set only once a make plays it (its row's `asked`)
## there where [param asked] has it (`{thing: what it is, in a few words}`, [method asked_of]) and told what it is, else left out
## - and so are the verbs that take nothing that is there. Such a thing is made of what its make is, where the set has measured
## it ([param heard]: `{thing: {material, wet}}`, the measure's `held`), else of nothing said.
static func present(key: String, asked: Dictionary, heard := {}) -> Dictionary:
	var h := of(key).duplicate(true)
	var things: Dictionary = h.get("things", {})
	for k: Variant in things.keys():
		if not bool((things[k] as Dictionary).get("asked", false)):
			continue
		if not asked.has(k):
			things.erase(k)
			continue
		var row: Dictionary = things[k]
		if not String(asked[k]).is_empty():
			row["blurb"] = "%s: %s" % [String(row.get("blurb", k)), String(asked[k])]
		# (what it is made of is its make's, as the set measures it: unmeasured, its words say)
		var made: Dictionary = heard.get(k, {}) if heard.get(k) is Dictionary else {}
		if made.has("material"):
			row["material"] = made["material"]
			row["wet"] = float(made.get("wet", 0.0))
		else:
			row.erase("material")
	var takes: Dictionary = h.get("takes", {})
	for v: Variant in takes.keys():
		var on: Array = (takes[v] as Array).filter(func(k: Variant) -> bool: return things.has(k))
		if on.is_empty():
			takes.erase(v)
		else:
			takes[v] = on
	return h


## The things of format [param key] on the set only once a make plays them (a hands row's `asked`) that an episode's own [param
## own] ([EpisodeOwn]: its `set.makes`) has a make for, or its plan adds ([param adds], `{thing, words}` each, [method
## SetPart.adds_of]): `{thing: what it is, in a few words}` - its kept make's line, else its name, else the plan's words.
static func asked_of(key: String, own: Dictionary, adds: Array = []) -> Dictionary:
	var makes: Dictionary = (own.get("rows", {}) as Dictionary).get("set.makes", {}) \
		if (own.get("rows", {}) as Dictionary).get("set.makes") is Dictionary else {}
	var out := {}
	var things: Dictionary = of(key).get("things", {})
	for k: Variant in things:
		var row: Dictionary = things[k]
		var c: Variant = makes.get(String(row.get("role", k)))
		if not bool(row.get("asked", false)) or not (c is Dictionary) or String((c as Dictionary).get("kept", "")).is_empty():
			continue
		var e := ThingLibrary.read(String(c["kept"]))
		if not e.is_empty():
			out[k] = String(e.get("line", "")) if not String(e.get("line", "")).is_empty() else String(e.get("name", k))
	# (what the plan adds is on the set before its design is: the words are said over it)
	for a: Variant in adds:
		if not (a is Dictionary):
			continue
		for k: Variant in things:
			var row: Dictionary = things[k]
			if bool(row.get("asked", false)) and not out.has(k) \
				and String(row.get("role", k)) == String((a as Dictionary).get("thing", "")) \
				and not String((a as Dictionary).get("words", "")).strip_edges().is_empty():
				out[k] = String((a as Dictionary)["words"]).strip_edges()
	return out


## What a reader is told is wrong with its marks, each a fault of rules/table/hands.yaml (its `fault_` parts).
const FAULTS := "table/hands.fault_"


## What is wrong with the marks in passage [param text] ([param told] as [method reader_rules] has it), "" for nothing: a word a
## mark does not know, a closing mark that ends nothing, far less of the hands' sound than the passage was asked for (an act
## that goes on counted for as long as a steady voice takes to reach where it ends), and a quiet voice under loud hands ([method
## buried]) - the reader is asked once more, told this.
static func reader_check(key: String, text: String, told: Dictionary = {}) -> String:
	var faults := PackedStringArray()
	var d := ActMarks.new(of(key)).parse(text)
	var odd := PackedStringArray()
	for u: Variant in d["unknown"]:
		odd.append("\"%s\"" % String((u as Array)[1]))
	if _has_head(key):
		for n in HeadMarks.unknown(text, HeadBank.read(String(told.get("show", "")))):
			odd.append(Rules.say(FAULTS + "no_phrase", {"name": n}))
		# (looked for as named: any sight stands for every one of them, the eyes and how far being the set's)
		var named := {}
		for r: Variant in Format.part_settings(key, "head").get("sights", {}):
			named[String(r)] = {"lo": Vector2.ZERO, "hi": Vector2.ZERO, "far": 1.0}
		for n in HeadMarks.unseen(text, {"things": named}):
			odd.append(Rules.say(FAULTS + "no_sight", {"name": n}))
	if not odd.is_empty():
		faults.append(Rules.say(FAULTS + "unknown", {"words": ", ".join(odd)}))
	var stray: PackedStringArray = d.get("stray", PackedStringArray())
	if not stray.is_empty():
		faults.append(Rules.say(FAULTS + "stray",
			{"marks": ", ".join(Array(stray).map(func(v: String) -> String: return "<!-- %s -->" % v))}))
	var asked := sound_seconds(key, told)
	if not String(told.get("work", "")).strip_edges().is_empty() and asked > 0:
		var made := 0.0
		var lengths := ActMarks.lengths(d)
		for a: Variant in d["acts"]:
			made += float(lengths.get(int((a as Dictionary)["i"]), float((a as Dictionary)["secs"])))
		if made < float(asked) * 0.5:
			faults.append(Rules.say(FAULTS + "short", {"made": roundi(made), "asked": asked}))
	var under := buried(text, d)
	if not under.is_empty():
		faults.append(Rules.say(FAULTS + "buried", {"where": " / ".join(under)}))
	return "; ".join(faults)


## A delivery is quiet from [constant QUIET_DB] dB down (its volume and its whisper, [constant WHISPER_DB] dB for all breath), an
## act loud from [constant LOUD_DB] dB over a rub ([method VerbLaws.loudness]), and the two together bury the voice from [constant
## BURIED_DB]; at most [constant BURIED_MOST] stretches are named, each by its first [constant BURIED_WORDS] words.
const QUIET_DB := 5.0
const WHISPER_DB := 10.0
const LOUD_DB := 2.0
const BURIED_DB := 14.0
const BURIED_MOST := 3
const BURIED_WORDS := 6


## Each stretch of passage [param text] ([param d], its [method ActMarks.parse]) said quietly over loud hands, in the words of
## rules/table/hands.yaml's `fault_buried_at`: its first words, how they are said and the acts going on under them. A delivery's
## words run to its closing mark or its paragraph's end ([constant Manuscript.DELIVERY]); an act's from its mark to where it ends,
## its seconds by a steady voice ([method ActMarks.word_starts]); the hands over a word are as loud as their acts together.
static func buried(text: String, d: Dictionary) -> PackedStringArray:
	var spoken: PackedStringArray = d["spoken"]
	var n := spoken.size()
	var out := PackedStringArray()
	if n == 0 or (d["acts"] as Array).is_empty():
		return out
	# how far down the voice is at each word, and the deliveries that put it there
	var down := PackedFloat32Array()
	down.resize(n)
	var how: Array = []
	how.resize(n)
	for span: Variant in _delivery_spans(text):
		var drop := _quiet_of(String(span[2]))
		for i in range(int(span[0]), mini(int(span[1]), n)):
			down[i] += drop
			if drop > 0.0:
				how[i] = String(span[2]) if how[i] == null else "%s + %s" % [how[i], span[2]]
	# how loud the hands are at each word: their acts' powers summed
	var power := PackedFloat32Array()
	power.resize(n)
	var acts_at: Array = []
	acts_at.resize(n)
	var starts := ActMarks.word_starts(d)
	for act: Dictionary in d["acts"]:
		if not bool(act["under"]):
			continue
		var i0 := int(act["after"])
		var i1 := n
		match String(act["ends"]):
			"mark", "hand":
				i1 = int(act["end"])
			"secs":
				var t1 := (starts[i0] if i0 < n else 0.0) + float(act["secs"])
				i1 = i0
				while i1 < n and starts[i1] < t1:
					i1 += 1
		var loud := VerbLaws.loudness(act)
		for i in range(i0, mini(i1, n)):
			power[i] += pow(10.0, loud / 10.0)
			acts_at[i] = [act] if acts_at[i] == null else (acts_at[i] as Array) + [act]
	var i := 0
	while i < n and out.size() < BURIED_MOST:
		var hands := 10.0 * log(maxf(power[i], 1e-6)) / log(10.0)
		if down[i] < QUIET_DB or hands < LOUD_DB or down[i] + hands < BURIED_DB:
			i += 1
			continue
		var j := i
		while j < n and down[j] >= QUIET_DB and power[j] > 0.0 and down[j] + 10.0 * log(power[j]) / log(10.0) >= BURIED_DB:
			j += 1
		var loud_acts := PackedStringArray()
		for act: Variant in acts_at[i]:
			if VerbLaws.loudness(act) >= LOUD_DB - 3.0:
				loud_acts.append("<!-- %s: %s -->" % [String((act as Dictionary)["verb"]), String((act as Dictionary)["words"])])
		out.append(Rules.say(FAULTS + "buried_at", {"words": " ".join(spoken.slice(i, mini(j, i + BURIED_WORDS))),
			"how": String(how[i]), "acts": ", ".join(loud_acts)}))
		i = j
	return out


## Passage [param text]'s deliveries ([constant Manuscript.DELIVERY]) as `[first word, past the last, terms]` in its spoken words
## ([method ActMarks.parse]'s, counted the same way): each from where it is written to its closing mark, else its paragraph's end.
static func _delivery_spans(text: String) -> Array:
	var out: Array = []
	var open: Array = []          # [first word, terms], innermost last
	var any := Manuscript._rx(Manuscript.COMMENT)
	var opens := Manuscript._rx(Manuscript.DELIVERY)
	var closes := Manuscript._rx(Manuscript.DELIVERY_END)
	var wi := 0
	for raw_line in Manuscript.strip_frontmatter(text).split("\n"):
		var line := String(raw_line)
		var stripped := line.strip_edges()
		if stripped.is_empty():
			for o: Variant in open:
				out.append([int(o[0]), wi, String(o[1])])
			open.clear()
			continue
		if stripped.begins_with("#") or stripped == "---" or stripped == "***":
			continue
		var at := 0
		for m in any.search_all(line):
			wi += HeadMarks.words_of(line.substr(at, m.get_start() - at)).size()
			at = m.get_end()
			var mark := m.get_string()
			var opened := opens.search(mark)
			if opened != null and opened.get_start() == 0:
				open.append([wi, opened.get_string(1)])
			elif closes.search(mark) != null and not open.is_empty():
				var o: Array = open.pop_back()
				out.append([int(o[0]), wi, String(o[1])])
		wi += HeadMarks.words_of(line.substr(at)).size()
	for o: Variant in open:
		out.append([int(o[0]), wi, String(o[1])])
	return out


## How far down delivery [param terms] puts the voice (dB, [DeliveryBank]): its lowest volume, and its most breath as a whisper's
## [constant WHISPER_DB] dB; 0 for one no quieter.
static func _quiet_of(terms: String) -> float:
	var axes: Dictionary = DeliveryBank.spec_of(terms).get("axes", {})
	var vol := 0.0
	for pt: Variant in axes.get("volume", []):
		vol = minf(vol, float(pt[1]))
	var breath := 0.0
	for pt: Variant in axes.get("whisper", []):
		breath = maxf(breath, float(pt[1]))
	return maxf(-vol + breath * WHISPER_DB, 0.0)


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
	for p: Variant in HeadBank.read(show):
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


## [method measure_set] as a function of nothing this part holds: what a worker standing the set calls while the part may go.
func measurer() -> Callable:
	return _measurer_of(spec_of(format.key))


static func _measurer_of(sp: Dictionary) -> Callable:
	return func(rigs: Dictionary, places: Dictionary) -> Dictionary: return measure(rigs, places, sp)


## What [method measure] is told of format [param key]: its hands ([method of]), its world's eye and what it looks at, its set's
## things.
static func spec_of(key: String) -> Dictionary:
	var world := Format.part_settings(key, "world")
	return {"hands": of(key), "eye": FormatPart.as_vec3(world.get("eye", FormatPart.default_of("world", "eye"))),
		"look": FormatPart.as_vec3(world.get("look", FormatPart.default_of("world", "look"))),
			"things": Format.part_settings(key, "set").get("things", []),
		"sights": Format.part_settings(key, "head").get("sights", {})}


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
	for k: Variant in things:
		var row: Dictionary = things[k]
		match String(row.get("kind", "body")):
			"ball":
				_ball(geo, rigs, row)
			"pair":
				pass
			_:
				if row.has("at") and row.has("of"):
					geo[String(row["at"])] = _point(rigs, row, spec, FormatPart.as_vec3(row.get("missing", [0.0, 0.0, 0.0])))
	for name: Variant in hands.get("looks", {}):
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
	for t: Dictionary in SetPlaces.each_thing(spec.get("things", [])):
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
	for verb: Variant in hands.get("tool_tips", {}):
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
			var hair := hair_of(rig, kt)
			if hair > 0.0:
				geo["%s_hair" % verb] = hair
	# each piece brought out: where it is shown and its box as its make is drawn, where one stands
	for k: Variant in things:
		var row: Dictionary = things[k]
		var role := String(row.get("role", k))
		if String(row.get("kind", "")) != "held" or not rigs.has(role):
			continue
		var built: Variant = (rigs[role] as PropRig).built.get("size")
		var kh := float((geo["scales"] as Dictionary).get(role, 1.0))
		var hbox := AABB((built as AABB).position * kh, (built as AABB).size * kh) if built is AABB \
			else AABB(Vector3(-0.04, 0.0, -0.04), Vector3(0.08, 0.1, 0.08))
		if not geo.has("held"):
			geo["held"] = {}
		var held := {"box": hbox, "show": (geo["listener"] as Transform3D)
			* FormatPart.as_vec3(row.get("show", [0.0, -0.05, 0.1]))}
		held.merge(sound_of(rigs[role] as PropRig, kh, String(row.get("material", "plastic"))))
		(geo["held"] as Dictionary)[k] = held
	# the pair: its box and face as its make is fitted and placed, the top one lying on the other
	for k: Variant in things:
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
	if spec.get("sights") is Dictionary and not (spec["sights"] as Dictionary).is_empty():
		geo["sights"] = sights_of(rigs, geo, spec["sights"])
	if geo.has("fur_r") and float(geo.get("fur_out", 0.0)) <= float(geo["fur_r"]):
		geo["fur_out"] = float(geo["fur_r"]) + float(geo["fur_len"]) * FurStrands.REACH
	return geo


## What the head sees of the set from the chair, each of [param rows] (the head part's `sights`: a role's make, `{of}`, or a place
## [param geo] measured, `{at}`) as [method HeadMarks.look_of] takes it: `{eyes, things: {name: {lo, hi, far, pts}}}` - where the
## eyes rest (the listener frame, [constant HeadPlan.HOME]) and each thing's leftmost and lowest way and its rightmost and highest
## (degrees round from facing the camera, positive right, and up), how far off it is (m), and WHERE IT IS: `pts`, ways to points
## on it (`(aside, up, far)`) - its parts' middles, a strand's points along its line (a string of lights hung round a window is
## where its line runs, never the window's middle) and every light it throws - counting only what is ahead (within [constant
## HeadPlan.LOOK_ROUND]: what is behind is never looked at). A thing with nothing ahead is left out. A make is seen by its parts
## as written and its drawn boxes, never its triangles (what a worker may read of a mesh).
static func sights_of(rigs: Dictionary, geo: Dictionary, rows: Dictionary) -> Dictionary:
	var lis: Transform3D = geo.get("listener", Transform3D())
	var inv := lis.affine_inverse()
	var eyes := HeadPlan.HOME + HeadPlan.EYES
	var things := {}
	for name: Variant in rows:
		var row: Dictionary = rows[name] if rows[name] is Dictionary else {}
		var pts := PackedVector3Array()
		var on := PackedVector3Array()   # points on the thing itself
		if row.has("at") and geo.get(String(row["at"])) is Vector3:
			pts.append(geo[String(row["at"])] as Vector3)
			on.append(geo[String(row["at"])] as Vector3)
		elif rigs.get(String(row.get("of", ""))) is PropRig:
			var rig: PropRig = rigs[String(row["of"])]
			if rig.node != null:
				for vi: Node in rig.node.find_children("*", "VisualInstance3D", true, false):
					if not (vi as VisualInstance3D).visible:
						continue
					var xf := rig.node.transform * chain(vi, rig.node)
					var b := (vi as VisualInstance3D).get_aabb()
					for c in 8:
						pts.append(xf * b.get_endpoint(c))
				on = points_on(rig)
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var far := 0.0
		var n := 0
		for pt in pts:
			var w := _way_to(inv * pt - eyes)
			if absf(w.x) > HeadPlan.LOOK_ROUND:
				continue
			lo = Vector2(minf(lo.x, w.x), minf(lo.y, w.y))
			hi = Vector2(maxf(hi.x, w.x), maxf(hi.y, w.y))
			far += w.z
			n += 1
		var ways := PackedVector3Array()
		for pt in on:
			var w := _way_to(inv * pt - eyes)
			if absf(w.x) <= HeadPlan.LOOK_ROUND:
				ways.append(w)
		if n > 0:
			things[String(name)] = {"lo": lo, "hi": hi, "far": far / float(n), "pts": ways}
	return {"eyes": eyes, "things": things}


## The way to [param q] (listener frame, from the eyes): `(aside, up, far)` - degrees round from facing the camera (positive
## right), degrees up, and meters.
static func _way_to(q: Vector3) -> Vector3:
	return Vector3(rad_to_deg(atan2(q.x, -q.z)), rad_to_deg(atan2(q.y, Vector2(q.x, q.z).length())), q.length())


## How many points along a strand's line [method points_on] takes at most.
const ON_STRAND := 24


## Points on [param rig]'s thing itself, in the frame its node stands in: each part's middle as it is placed, a strand's points
## along its line in its place of that ([method Props.strand_line]: a hung one's exactly, one laid down near enough), and every
## light it throws. What the eyes are turned to, so a look lands on the thing, never in a hollow its box closes round.
static func points_on(rig: PropRig) -> PackedVector3Array:
	var out := PackedVector3Array()
	var root := rig.node
	for solid: Dictionary in (rig.built.get("solids", []) as Array):
		var holder: Node = solid.get("holder")
		var xf := root.transform * (chain(holder, root) if holder != null else Transform3D.IDENTITY) \
			* (solid.get("xform", Transform3D.IDENTITY) as Transform3D)
		var part: PropPart = solid.get("part")
		if part != null and String(part.shape) == "strand":
			var rng := RandomNumberGenerator.new()
			rng.seed = 1
			var line := Props.strand_line(part, rng)
			var step := maxi(1, ceili(float(line.size()) / float(ON_STRAND)))
			for i in range(0, line.size(), step):
				out.append(xf * line[i])
			if not line.is_empty():
				out.append(xf * line[line.size() - 1])
			continue
		out.append(xf * (solid.get("box", AABB()) as AABB).get_center())
	for l: Light3D in rig.lights():
		if l != null:
			out.append(root.transform * chain(l, root).origin)
	return out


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
	for t: Dictionary in SetPlaces.each_thing(spec.get("things", [])):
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


## How long [param rig]'s longest tuft of hairs is ([Bristles]), in its own space as a hand holds it ([param k] times as big as
## built): 0 where it has none.
static func hair_of(rig: PropRig, k: float) -> float:
	var out := 0.0
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		var mat := (mi as MeshInstance3D).material_override
		if mat == null or not mat.has_meta("tuft"):
			continue
		var tuft: Dictionary = mat.get_meta("tuft")
		out = maxf(out, float(tuft.get("len", 0.0)) * chain(mi, rig.node).basis.get_scale().y * k)
	return out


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


## What thing [param rig] (drawn [param k] times its size) sounds as, from its make: `{material, body, wet}` - `material` the
## hands' material ([constant Synth.SETS] `hands`, its `materials`) whose `props` names the kind of its largest part that holds no
## liquid ([constant Props.MATERIALS]), [param fallback] where none does; `body` what rings when it is struck, as big as those
## parts are drawn - a tube where it holds a liquid (a glass, a cup), else a bar, with how full it is - none where its material
## does not ring; and `wet` how much of its inside its liquid fills (0 none: a swirl sloshes nothing).
static func sound_of(rig: PropRig, k: float, fallback: String) -> Dictionary:
	var by_code := {}
	for kind: Variant in Props.MATERIALS:
		by_code[int((Props.MATERIALS[kind] as Dictionary)["code"])] = String(kind)
	var wet: Variant = rig.built.get("liquids")
	var liquids: PropLiquids = wet as PropLiquids if wet is PropLiquids and is_instance_valid(wet) else null
	var most := -1.0
	var kind := ""
	var solid := AABB()
	var liquid := AABB()
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		var sm := (mi as MeshInstance3D).material_override as ShaderMaterial
		var code: Variant = sm.get_shader_parameter("kind") if sm != null else null
		var named := String(by_code.get(int(code), "")) if code != null else ""
		var box := chain(mi, rig.node) * (mi as MeshInstance3D).get_aabb()
		if named == "liquid" or (liquids != null and liquids.holds(mi)):
			liquid = box if liquid.size == Vector3.ZERO else liquid.merge(box)
			continue
		solid = box if solid.size == Vector3.ZERO else solid.merge(box)
		var v := box.size.x * box.size.y * box.size.z
		if v > most and not named.is_empty():
			most = v
			kind = named
	var mats: Dictionary = (Synth.SETS.get("hands", {}) as Dictionary).get("materials", {})
	var material := fallback
	for m: Variant in mats:
		if ((mats[m] as Dictionary).get("props", []) as Array).has(kind):
			material = String(m)
	var out := {"material": material, "body": null, "wet": 0.0}
	if solid.size.y > 0.0:
		# (a liquid's mesh is its vessel's whole inside, cut at its surface as it is drawn: how full it is, its liquids')
		if liquids != null:
			out["wet"] = liquids.share()
		elif liquid.size != Vector3.ZERO:
			out["wet"] = clampf(liquid.size.y / solid.size.y, 0.0, 1.0)
		if mats.has(material) and not bool((mats[material] as Dictionary).get("soft", false)):
			var s := solid.size * k
			out["body"] = {"shape": "tube" if liquid.size != Vector3.ZERO else "bar", "material": material,
				"size": [maxf(s.y, 0.005), maxf(s.x, 0.005), maxf(s.z, 0.005)], "wet": float(out["wet"])}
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
	for k: Variant in things:
		if String((things[k] as Dictionary).get("kind", "")) == "pair":
			return FormatPart.as_box((things[k] as Dictionary).get("box", [-0.075, 0.0, -0.025, 0.15, 0.02, 0.05]))
	return AABB()

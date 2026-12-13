extends FormatPart
class_name ScriptPart

## ScriptPart - a show walked from its script ([ScriptWalk]) as it is read aloud: the document's words read where they changed (on
## a worker in the app, taken as they land), what the document gives beside them handed on, and the acts held as the placing part
## places them ([RestsPart]). Every other part is told once: what the document gives (its `given(told, again)`: its block `doc`,
## [param again] where the same words stand), then the script ([method Format.part_took]), another number to draw by (its
## `reseed(seed)`), and a jump of the show's clock (its `snap()`). The words heard are handed to the spine ([SpinePart]), which
## asks this what follows from where they fell ([method planned_first]). It answers the acts as placed ([method acts_planned],
## [method plan_held]). What stands round the script - a set, its lights - is never known here. A pure function of show time: a
## render draws what the live reading drew, and a scrub lands where the reading is.
##
## Test: tests/world/script_part_unit.gd (a show of rows alone), tests/legacy/bespoke/dispatch_seek_check.gd and
## tests/legacy/bespoke/dispatch_check.gd (a desk's).

const FIELDS := {
	"doc": {"label": "Document's block", "type": "key", "default": "script",
		"blurb": "The document's entry that gives what the script needs beside its words: `{seed, head, pictures, clips, films, sounds}`, any missing."},
	"block": {"label": "Note's block", "type": "text", "default": "",
		"blurb": "The note's own block that its parts' marks read (`desk`: the phones' names in order, the radar's rings), none where it says nothing."},
}

## A note read on a worker in a test too, as in the app (a test of the read landing).
static var read_away_in_tests := false

var acts: Array = []
## Each act's start (INF until placed), its speed (1, or quicker where its silence was short), and a typed one's characters'
## moments, by the act.
var t0 := PackedFloat32Array()
var sp := PackedFloat32Array()
var chars := {}
## The script as walked ([method ScriptWalk.read]), the number the show is drawn by, and its moment.
var parsed := {}
var seed := 1
var now := 0.0
var spine_st: SpineState

var _subs: Variant = null
var _spine: FormatPart
var _rests: FormatPart
var _changed := false                       # the document is to be looked at ([method read_document])
var _key := ""                          # ...as last loaded, but for its number
var _key_seed := 0
var _parsed_of := ""                    # the source it was walked from: handed again (a reading started part way), it is kept
var _est := PackedFloat32Array()        # each word's moment by the steady voice's estimate, made once a source
var _last := -1.0
var _last_tick := 0                     # when the show last advanced (the machine's clock, usec): a stall told from a seek
var _plan := Format.ActPlan.new()


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	spine_st = SpineState.of(format)
	_spine = format.part_by("spine")
	for p in format.parts:
		if p.has_method("place") and p.has_method("forget_begun"):
			_rests = p


func begin_session() -> void:
	seed = format.feed.session_seed()
	_tell("snap")


func release() -> void:
	_subs = null
	_key = ""


func bind_captions(subs: Variant) -> bool:
	_subs = subs
	_key = ""
	_changed = true
	return false


func took_document(_doc: Dictionary, _which: PackedStringArray) -> void:
	_changed = true


## Its frame before the parts': the document read, where the reading is, the eye snapped where the show jumped, the words handed
## to the spine.
func before_advance(_features: Variant, _delta: float, _bookend: float) -> void:
	land_read()
	if _changed:
		read_document()
	var bound := _subs != null and is_instance_valid(_subs)
	now = float((_subs as Object).call(&"now")) if bound else maxf(format.feed.show_time(), 0.0)
	var waited := float(Time.get_ticks_usec() - _last_tick) / 1e6 if _last_tick > 0 else 0.0
	_last_tick = Time.get_ticks_usec()
	if jumped(now - _last, waited):
		_tell("snap")
	if now < _last - 1.0:
		if _rests != null:
			_rests.call(&"forget_begun")
		spine_st.built_n = -1
	_last = now
	if bound and not parsed.is_empty():
		_spine.take_words(_subs.words, false)
	if spine_st.fade_at(now) >= 0.999:
		_tell("snap")


## Whether the clock moving [param moved] seconds while [param waited] went by on the machine's clock is a jump the camera is put
## across (a seek, a reading begun elsewhere) - not a stall of the app's thread (a heavy frame, a note coming up on a screen),
## which moves the clock as far as the time it took and is eased out of.
static func jumped(moved: float, waited: float) -> bool:
	return moved > waited + 1.0 or moved < -1.0


## Every other part answering [param what] told it.
func _tell(what: StringName, args := []) -> void:
	for p in format.parts:
		if p != self and p.has_method(what):
			p.callv(what, args)


# --- the document --------------------------------------------------------------------------------------------------------

## The document as it stands ([member Format.document]), where it changed since last looked at and nothing is being read: its
## words and what they need loaded again where any changed, else only drawn by another number or given what is beside them.
func read_document() -> void:
	if not _changed or _subs == null or not is_instance_valid(_subs) or _task >= 0:
		return
	_changed = false
	var d := format.document
	var src := String(d.get("source", ""))
	var told := _dict(d, String(setting("doc")))
	var start: PackedStringArray = d.get("start_words") if d.get("start_words") is PackedStringArray else PackedStringArray()
	var number := int(told.get("seed", 0))
	var key := "%d|%d|%d|%d|%d|%s" % [src.hash(), String(told.get("head", "")).hash(), hash(told.get("pictures", {})),
		hash(told.get("clips", {})), hash(FilmLengths.of(_dict(told, "films"))), " ".join(start)]
	if key == _key:
		if number != _key_seed:
			_key_seed = number
			reseed(_seed_of(number, src))
		_tell("given", [told, true])
		return
	var load_of := Load.new()
	load_of.key = key
	load_of.number = number
	load_of.text = src
	load_of.told = told
	load_of.start = start
	load_of.near = int(d.get("start_index", -1))
	load_of.since = float(d.get("start_time", 0.0))
	if not read_away(load_of):
		_load(load_of, {})


## A note to be loaded: its words, what its document gives beside them, and where its reading starts.
class Load:
	var key := ""
	var number := 0
	var text := ""
	var told := {}
	var start := PackedStringArray()
	var near := -1
	var since := 0.0


## Note [param a] walked on a worker in the app where it must be walked anew (a long note's walk is a quarter second), loaded as
## it lands ([method land_read]): false where it is walked here (a render, a test, the same words again).
func read_away(a: Load) -> bool:
	if not read_away_in_tests and (not is_inside_tree() or ShowFeed.render_waits()):
		return false
	var source := FrontMatter.with_head(a.text, String(a.told.get("head", "")))
	var films := _dict(a.told, "films")
	var made := _dict(a.told, "sounds")
	if not parsed.is_empty() and _heard(source, films, made) == _parsed_of:
		return false
	var of := format.key
	ScriptWalk.warm(of)
	var box := [{}]
	_box = box
	_loading = a
	_task = WorkerThreadPool.add_task(func() -> void: box[0] = ScriptWalk.read(source, films, made, of), false, "the show's script")
	return true


## The note walked on a worker, loaded as it lands ([method read_away]).
func land_read() -> void:
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_load(_loading, _box[0])


func _load(a: Load, walked: Dictionary) -> void:
	_key = a.key
	_key_seed = a.number
	load_note(a.text, a.told, a.start, a.near, a.since, walked)


var _task := -1                         # the note being walked on a worker ([method read_away]), what it fills, and its load
var _box: Array = [{}]
var _loading: Load = null


## The note's walk let go, never waited for, as the show goes ([Workers]).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		Workers.release(_task)


## What a walk is a function of: the source, how long its films are, the sounds made for it.
static func _heard(source: String, films: Dictionary, made: Dictionary) -> String:
	return source + "\n" + JSON.stringify(FilmLengths.of(films)) + JSON.stringify(made)


static func _dict(d: Dictionary, key: String) -> Dictionary:
	return d[key] if d.get(key) is Dictionary else {}


## The number a document's [param number] names, or the words' own where it names none.
static func _seed_of(number: int, text: String) -> int:
	return number if number > 0 else 1 + absi(text.hash()) % 99999


## The show drawn again by number [param n] while it plays: how things lie and wander - never when anything happens, so the
## reading keeps its place.
func reseed(n: int) -> void:
	seed = n
	_tell("reseed", [n])


## Load a note: [param text] (its marks in it) and [param told] (the document's block, any of it missing: `head` the note's
## frontmatter, put on words that come without it); for a reading started part way its first words [param start] (normalized),
## [param near] the index they are about, [param since] how far into the reading it starts (seconds; 0 when not known); [param
## walked] its walk where it was made on a worker. The same words are walked once: a seek starts the reading again part way and
## hands them over again, and walking a long note is a quarter of a second of this thread. A test hands it one by hand.
func load_note(text: String, told: Dictionary, start := PackedStringArray(), near := -1, since := 0.0, walked := {}) -> void:
	var source := FrontMatter.with_head(text, String(told.get("head", "")))
	seed = _seed_of(int(told.get("seed", 0)), text)
	var films := _dict(told, "films")
	var made := _dict(told, "sounds")
	var of := _heard(source, films, made)
	var fresh := parsed.is_empty() or of != _parsed_of
	if fresh:
		_parsed_of = of
		parsed = walked if not walked.is_empty() else ScriptWalk.read(source, films, made, format.key)
		_est = PackedFloat32Array()
	acts = parsed["actions"]
	chars = {}
	_tell("given", [told, false])
	# each part takes its own of the script, the placing part first of what reads the plan: nothing placed yet
	spine_st.built_n = -1
	format.part_took(parsed, seed, fresh)
	var spoken: PackedStringArray = parsed["spoken"]
	var from := WordMatch.find_run(spoken, start, near) if not start.is_empty() else -1
	spine_st.follow_words(spoken, ScriptWalk.sentence_ends(parsed), from, _estimate() if from > 0 else PackedFloat32Array(),
		since,
		bool(parsed.get("dark", false)), not start.is_empty())
	_tell("snap")


## The script's acts, none placed yet ([method Format.part_took]).
func took(_parsed: Dictionary, _seed: int, _fresh: bool) -> void:
	_take_places()


## Each spoken word's moment as a steady voice would say the note ([method SteadyVoice.words]): where a reading started part
## way puts what came before it. A pass over every word, made once for the note loaded.
func _estimate() -> PackedFloat32Array:
	if _est.is_empty():
		for w: Dictionary in SteadyVoice.words(parsed):
			_est.append(float(w["t0"]))
	return _est


# --- the acts as placed ---------------------------------------------------------------------------------------------------

## What follows first from where the acts fell ([method SpinePart.plan_after]): their starts and speeds, and each typed one's keys
## ([method Format.part_keys]).
func planned_first() -> void:
	_take_places()
	chars = format.part_keys(chars)


func _take_places() -> void:
	t0 = _rests.call(&"starts")
	sp = _rests.call(&"speeds")


## When act [param i] ends: its start and its length, at its speed.
func end_of(i: int) -> float:
	return t0[i] + float((acts[i] as Dictionary)["len"]) / sp[i]


## The acts as placed ([method Format.act_plan]): each one's start and speed, each typed one's keys, what has begun and the show's
## time.
func acts_planned() -> Dictionary:
	return {"acts": acts, "t0": t0, "sp": sp, "chars": chars, "begun": _rests.call(&"held"), "now": now}


## The acts as placed, typed ([method Format.held_plan]): [method acts_planned]'s arrays, no dictionary made.
func plan_held() -> Format.ActPlan:
	_plan.acts = acts
	_plan.t0 = t0
	_plan.sp = sp
	_plan.chars = chars
	_plan.now = now
	return _plan

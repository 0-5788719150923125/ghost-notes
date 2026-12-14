extends RefCounted
class_name FacePlay

## FacePlay - what one thing in a world shows and does over show time, worked from the acts that concern it: a clock's wheels, a
## printer's paper, a scope's sweep. What kind it is is its row's `play` (data/plays/, [constant FacePlaysPart.PLAYS]), each a
## script extending this. [FacePlaysPart] makes it, hands it its acts as they are placed ([method take]), asks it once a frame
## what its face is told ([method shown]) and once a plan what is heard ([method heard]), and does the rest - the face, the
## glass, where its sounds are, where the eye goes.
##
## One with keys typed ahead of the voice answers `keys(given, was)` ([method Format.part_keys]), one that shows the words said
## `shown_words()` ([method SpinePart.captioned]).
##
## A play keeps no plan of its own and asks nothing of the show: it is a pure function of what it was handed and the moment.
## What it answers of a script being walked is static ([ScriptWalk]): its `MARKS`, `walked`, ...
##
## Test: tests/world/counted_unit.gd, tests/world/line_printer_unit.gd (the plays), tests/world/dispatch_check.gd.

## Its acts as they are placed: `acts` (each a Dictionary with its `kind`), `i` each one's place in the script, `at` when each
## begins and `sp` its speed, `said` and `said_sp` the same as the reading has them (a mid-way start's earlier acts just before
## it, not far in the past). Only acts that are placed, and those that are not yet at INF for a play that [method awaits] them.
## `now`: the show time they were placed at; `told`: what its thing's row `asks` the others, by name; `sentence_end`: when the
## sentence going on after a spoken word ends (`func(after, least, latest) -> float`). `chars`: each typed act's keys' moments, by
## its place in the script; `begun` the acts a reading is past the start of; [method word_from] and [method word_to] when a spoken
## word is said.
class Given extends RefCounted:
	var acts: Array[Dictionary] = []
	var i := PackedInt32Array()
	var at := PackedFloat64Array()
	var said := PackedFloat64Array()
	var sp := PackedFloat32Array()
	var said_sp := PackedFloat64Array()
	var now := 0.0
	var told := {}
	var sentence_end := Callable()
	var chars := {}
	var begun := {}
	var said0 := PackedFloat32Array()
	var said1 := PackedFloat32Array()

	func add(act: Dictionary, begins: float, speed := 1.0, place := -1, on_reading := NAN,
			reading_speed := NAN) -> Given:
		acts.append(act)
		i.append(place)
		at.append(begins)
		said.append(begins if is_nan(on_reading) else on_reading)
		sp.append(speed)
		said_sp.append(speed if is_nan(reading_speed) else reading_speed)
		return self

	## When spoken word [param n] begins and ends being said; INF where it is not heard yet.
	func word_from(n: int) -> float:
		return INF if n < 0 or n >= said0.size() or said0[n] == ReadingFollower.NO_TIME else said0[n]

	func word_to(n: int) -> float:
		return INF if n < 0 or n >= said1.size() or said1[n] == ReadingFollower.NO_TIME else said1[n]


## What its thing is told at a moment: its face's `states` (numbers, by name) and `fill` (a layer's lines, grid or picture, by
## name), and `feeds` (numbers its prop's own parts follow). `out`: how many lines of paper are out of it, `a_sheet` to a sheet.
## `hides`: what is never to be read on it, `{rect, key, line, size}` (px of its face, as [method Redaction.seen] reads them; its
## key the same however it changes, so one box follows it). `lit`: how much its glass throws on the world (0-1), under 0 for one
## that throws none.
class Told extends RefCounted:
	var states := {}
	var fill := {}
	var feeds := {}
	var out := 0.0
	var a_sheet := 1.0
	var hides: Array[Dictionary] = []
	var lit := -1.0


## Its row of data/plays/, filled.
var row: Dictionary
## Which field of its acts each of its own names is read from, where an act calls it something else (`{name: field}`).
var reads := {}


## What [param act] says of [param name], by the field its thing reads it from.
func field(act: Dictionary, name: String, otherwise: Variant = null) -> Variant:
	return act.get(reads.get(name, name), otherwise)


## Whether [param act], one of the kinds it plays, does anything to it.
func takes(_act: Dictionary) -> bool:
	return true


## Whether it is handed acts not placed yet too: what it shows now follows from where it goes later.
func awaits() -> bool:
	return false


## The face it is drawn on where its own row says which (data/faces/), "" where its thing's does.
func face() -> String:
	return ""


## A script read as [param parsed] (what its walk's `read_out` said among it), its show drawn by number [param seed].
func begin(_parsed: Dictionary, seed: int) -> void:
	reseed(seed)


## Drawn again by number [param seed]: never when anything happens.
func reseed(_seed: int) -> void:
	pass


## The eye's [param look] at act [param i] (its place in the script) as it works it out: `t1` when it ends, `hold` until when it
## is held.
func look(_i: int, _look: Dictionary) -> void:
	pass


## Its acts as they are placed now: called again whenever they are placed anew.
func take(_given: Given) -> void:
	pass


func shown(_t: float) -> Told:
	return Told.new()


## Each thing it is heard doing up to [param until]: `{t, what}` or `{t, t1, kind}`, and whatever its sound's recipe reads.
func heard(_until: float) -> Array:
	return []


## How long [param act] takes, at speed 1: what the voice rests for.
func secs(_act: Dictionary) -> float:
	return 0.0


## The fields of the act a mark makes of [param said], what the mark was told or asked for.
func act_of(_said: String) -> Dictionary:
	return {}


## What the definition being walked says of its first thing whose play is [param play], by the thing's key (`{}` for none): for a
## play's own statics.
static func thing_in(c: ScriptWalk, play: String) -> Dictionary:
	return c.part_settings.get(key_in(c, play), {})


## That thing's key, "" for none: what its state is kept under as the script is walked ([method ScriptWalk.of]).
static func key_in(c: ScriptWalk, play: String) -> String:
	for key: String in c.part_settings:
		var told: Dictionary = c.part_settings[key]
		if told.has("plays") and String(Data.read("plays", String(told["plays"])).get("play", "")) == play:
			return key
	return ""

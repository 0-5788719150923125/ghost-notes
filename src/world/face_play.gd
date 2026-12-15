extends RefCounted
class_name FacePlay

## FacePlay - what one thing in a world shows and does over show time, worked from the acts that concern it: a clock's wheels, a
## printer's paper, a scope's sweep. What kind it is is its row's `play` (data/plays/, [constant FacePlaysPart.PLAYS]), each a
## script extending this. [FacePlaysPart] makes it, hands it its acts as they are placed ([method take]), asks it once a frame
## what its face is told ([method shown]) and once a plan what is heard ([method heard]), and does the rest - the face, the
## glass, where its sounds are, where the eye goes.
##
## One with keys typed ahead of the voice answers `keys(given, was)` ([method Format.part_keys]), one that shows the words said
## `shown_words()` ([method SpinePart.captioned]), one whose face draws what is heard `drawn(now: Frame)`: what its face is filled
## with this frame beside what [method shown] says, nothing where it stands as it was; one whose glass shows a picture itself says
## so ([method pictured]) and answers [method on_glass]. One told what the document gives beside the words answers `given(told)`.
##
## ONE A HAND TAKES UP, or one that draws its own screens, stands in the world itself: told when its thing is mounted
## (`mounted(part)`), stood (`stood(on)`), its acts placed and the eye's looks laid (`laid()`), and posed (`posed(t)`); it answers
## what a hand does with it (`work_acts(thing_of)`, `work_things()`, `work_places()`, [WorkPart]) and where the audit finds it
## (`audit_things()`, `holds(key)`). What it needs of the show it asks through [member show].
##
## A play keeps no plan of its own: it is a pure function of what it was handed and the moment.
## What it answers of a script being walked is static ([ScriptWalk]): its `MARKS`, `walked`, ...
##
## Test: tests/world/counted_unit.gd, tests/world/printed_lines_unit.gd (the plays), tests/world/dispatch_check.gd.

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
	var said_n := 0                  # how many words the script says

	func add(act: Dictionary, begins: float, speed := 1.0, place := -1, on_reading := NAN,
			reading_speed := NAN) -> Given:
		acts.append(act)
		i.append(place)
		at.append(begins)
		said.append(begins if is_nan(on_reading) else on_reading)
		sp.append(speed)
		said_sp.append(speed if is_nan(reading_speed) else reading_speed)
		return self

	## Show time [param x] of its act [param n] as the reading has it.
	func as_read(n: int, x: float) -> float:
		return said[n] + (x - at[n]) * sp[n] / said_sp[n]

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
	## Numbers its prop's own parts follow as far as there is power for them: a needle's swing.
	var powered := {}
	## A picture its glass shows in place of a drawn face: what it is (a picture's key, `live` for the world itself), the picture
	## where its play holds it, and how long it has been up (under 0: how long since it went; INF: never).
	var shows := ""
	var picture: Texture2D = null
	var since := INF


## A frame as a play that draws what is heard is told it ([method drawn]): the moment, what the show's own bus heard this frame
## (null for nothing), how much power there is (0-1), how much of its thing's sound is let through, and whether a render waits for
## its worker.
class Frame extends RefCounted:
	var t := 0.0
	var heard: AudioFeatures = null
	var power := 1.0
	var share := 1.0
	var waits := false


## A glass that shows a picture itself: its numbers by name, as they are set, and how much light it throws on the world.
class OnGlass extends RefCounted:
	var numbers := {}
	var glow := 0.0


## The show as a play that stands in the world asks it: a question of the format's parts ([method Format.asked]: what, with what,
## and what where none answers), where what plays a role is, what is before the eye (m, in its frame), the eye's own place and the
## moment. One asked of nobody answers as an empty world does.
class Show extends RefCounted:
	var asked := func(_what: String, _args: Array, otherwise: Variant) -> Variant: return otherwise
	var where := func(_role: String) -> Vector3: return Vector3.ZERO
	var near := func(_at: Vector3) -> Vector3: return Vector3.ZERO
	var eye := func() -> Transform3D: return Transform3D.IDENTITY
	var now := func() -> float: return 0.0


## Its thing's key, what it plays in the set, and the show it is in.
var key := ""
var role := ""
var show := Show.new()
## How much of a picture's light falls on the world off its glass.
var throws := 0.0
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


## The eye's looks are laid: what is timed by where the eye is worked out from it.
func laid() -> void:
	pass


func shown(_t: float) -> Told:
	return Told.new()


## Whether its glass shows a picture itself, in place of a drawn face.
func pictured() -> bool:
	return false


## Its glass at [param _t] with [param _picture] on it (null: none) as [param _now] has it, the grid [param _grid] of the way up
## and [param _rising] or not.
func on_glass(_t: float, _now: Told, _picture: Texture2D, _grid: float, _rising: bool) -> OnGlass:
	return OnGlass.new()


## What a note keeps of its thing's make told it ([param name] as its row's `keeps` calls it).
func kept(_name: String, _value: Variant) -> void:
	pass


## Each thing it is heard doing up to [param until]: `{t, what}` or `{t, t1, kind}`, and whatever its sound's recipe reads;
## `all_round` one heard from nowhere in particular.
func heard(_until: float) -> Array:
	return []


## How long [param act] takes, at speed 1: what the voice rests for.
func secs(_act: Dictionary) -> float:
	return 0.0


## The fields of the act a mark makes of [param said], what the mark was told or asked for.
func act_of(_said: String) -> Dictionary:
	return {}


## What [param table] says is heard as [param doing] laid on [param out] with what the plan knows of it ([param told]: `t`, `at`,
## ...); nothing where the table has no such row.
static func heard_as(out: Array, table: Dictionary, doing: String, told: Dictionary) -> void:
	if table.has(doing):
		told.merge(table[doing])
		out.append(told)


## What the definition being walked says of its first thing whose play is [param play], by the thing's key (`{}` for none): for a
## play's own statics.
static func thing_in(c: ScriptWalk, play: String) -> Dictionary:
	return c.part_settings.get(key_in(c, play), {})


## That thing's key, "" for none: what its state is kept under as the script is walked ([method ScriptWalk.of]).
static func key_in(c: ScriptWalk, play: String) -> String:
	var keys := keys_in(c, play)
	return keys[0] if not keys.is_empty() else ""


## Every thing's key whose play is [param play].
static func keys_in(c: ScriptWalk, play: String) -> PackedStringArray:
	var out := PackedStringArray()
	for on: String in c.part_settings:
		var told: Dictionary = c.part_settings[on]
		if told.has("plays") and String(Data.read("plays", String(told["plays"])).get("play", "")) == play:
			out.append(on)
	return out

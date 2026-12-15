extends RefCounted
class_name CalledOn

## CalledOn - how a thing somebody is reached on is worked, as a row ([constant SCHEMA], data/plays/): how long a hand takes to
## bring it to the ear, dial it, lay it down and hang it up; how it rings, and how the far end does; how long a message on it is
## read and answered; what each of those is heard as; and the screens it shows ([SmallScreen]) and the pad it is keyed on
## ([Typist]). A flip phone, a radio's handset, a telephone on a wall. Whoever has the calls lays them by it ([Called]).
##
## Pure. Test: tests/world/called_on_unit.gd.

const SOUNDS := {"type": "list", "of": {"type": "record", "fields": {
	"what": {"type": "key", "required": true, "blurb": "The sound, as a format's plan names one."},
	"share": {"type": "fraction", "default": 0.0, "blurb": "How far through the move it is heard."}}}}
const SCHEMA := {"type": "record", "fields": {
	"play": {"type": "key", "default": "", "blurb": "Which play it is."},
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What handset it is, in a sentence."},
	"screen": {"type": "data", "default": {}, "blurb": "What its screens say ([constant SmallScreen.SCHEMA]); none where empty."},
	"pad": {"type": "ref", "to": "typists", "required": true, "blurb": "The pad an answer is keyed on."},
	"lift": {"type": "seconds", "default": 1.9, "blurb": "Out of its place, opened and to the ear or before the eye."},
	"dial": {"type": "seconds", "default": 1.3, "blurb": "Dialed, from being up to ringing."},
	"press": {"type": "seconds", "default": 0.15, "blurb": "Its contact's one key pressed, this long into the dialing..."},
	"press_hold": {"type": "seconds", "default": 0.45, "blurb": "...held this long..."},
	"digit": {"type": "whole", "default": 1, "blurb": "...the key it is."},
	"send": {"type": "seconds", "default": 0.72, "blurb": "The call sent, this long into the dialing."},
	"to_ear": {"type": "seconds", "default": 0.5, "blurb": "From before the eye to the ear, the last of the dialing."},
	"far_cycle": {"type": "seconds", "default": 2.6, "blurb": "The far end's ring: one begins this long after the last..."},
	"far_on": {"type": "seconds", "default": 1.0, "blurb": "...and sounds this long."},
	"far_rings": {"type": "whole", "default": 2, "blurb": "How many it rings before it is answered."},
	"far_most": {"type": "whole", "default": 4, "blurb": "The most that are heard, its first word late."},
	"answer": {"type": "seconds", "default": 0.35, "blurb": "From the last ring, or the lift of one that rang, to the voice."},
	"pick_up": {"type": "seconds", "default": 1.6, "blurb": "Back to the ear off the table."},
	"lay_down": {"type": "seconds", "default": 1.6, "blurb": "Laid down open on the table."},
	"hang_up": {"type": "seconds", "default": 1.9, "blurb": "Shut and home."},
	"hang_up_rest": {"type": "seconds", "default": 0.7, "blurb": "How much of that the voice waits for."},
	"ring_on": {"type": "seconds", "default": 0.8, "blurb": "Its own ring sounds this long..."},
	"ring_off": {"type": "seconds", "default": 0.6, "blurb": "...and rests this long."},
	"rings": {"type": "whole", "default": 2, "blurb": "How many the voice waits for..."},
	"rings_out": {"type": "whole", "default": 4, "blurb": "...and how many it rings when nobody answers."},
	"chime": {"type": "seconds", "default": 0.6, "blurb": "A message: from its chime to the hand taking it up..."},
	"chime_buzz": {"type": "seconds", "default": 0.5, "blurb": "...which shakes it this long."},
	"read_lift": {"type": "seconds", "default": 1.8, "blurb": "Up before the eye to be read..."},
	"read_word": {"type": "seconds", "default": 0.32, "blurb": "...for this long a word..."},
	"read_beat": {"type": "seconds", "default": 0.9, "blurb": "...and a beat..."},
	"read_down": {"type": "seconds", "default": 1.8, "blurb": "...and home again..."},
	"again": {"type": "seconds", "default": 9.0, "blurb": "...unless another comes within this long, when it stays up."},
	"reply_lead": {"type": "seconds", "default": 0.4, "blurb": "A beat before an answer's first key."},
	"reply_send": {"type": "seconds", "default": 0.7, "blurb": "From its last key to its being sent."},
	"reply_click": {"type": "seconds", "default": 0.15, "blurb": "The sound of its going comes this much before."},
	"think": {"type": "seconds", "default": 2.5,
		"blurb": "An answer to one comes back no sooner than the far end could have read it, thought this long and keyed it..."},
	"think_most": {"type": "seconds", "default": 16.0, "blurb": "...at most this long after."},
	"thread": {"type": "whole", "default": 4, "blurb": "The most messages it keeps on its screen."},
	"arc": {"type": "meters", "default": 0.08, "blurb": "How high a hand lifts it out of its place and back..."},
	"arc_held": {"type": "meters", "default": 0.04, "blurb": "...and between the ear and the eye."},
	"shake_rate": {"type": "number", "min": 0.0, "max": 400.0, "default": 37.0, "blurb": "How fast a ring shakes it (a second)."},
	"chime_rate": {"type": "number", "min": 0.0, "max": 400.0, "default": 41.0, "blurb": "How fast a message does..."},
	"chime_shake": {"type": "fraction", "default": 0.6, "blurb": "...and how far, of a ring's."},
	"rattle": {"type": "meters", "default": 0.0025,
		"blurb": "How far a ringing one shakes in its place; a texted one, a little less."},
	"rattle_turn": {"type": "degrees", "default": 3.0,
		"blurb": "How far a ringing one twists as it shakes."},
	"desk_rise": {"type": "meters", "default": 0.07,
		"blurb": "How high it is lifted onto the desk or off it, clear of those lying open beside it."},
	"held": {"type": "vec3", "default": [0.0, -0.12, -0.25],
		"blurb": "Where one in the hand is heard, in the eye's frame (meters)."},
	"ear": {"type": "vec3", "default": [0.165, -0.105, -0.36],
		"blurb": "Where one at the ear floats in the eye's frame (meters)."},
	"ear_turn": {"type": "vec3", "default": [58.0, -28.0, -18.0],
		"blurb": "...and how it is turned there (degrees: tipped, turned, rolled)."},
	"read": {"type": "vec3", "default": [0.0, -0.118, -0.27],
		"blurb": "Where one held up to be read or dialed is in the eye's frame (meters): low in the middle of the picture, open."},
	"read_lean": {"type": "degrees", "default": 74.0,
		"blurb": "...its screen to the eye, leaning back a little (degrees about its width: 90 holds it straight up at the eye)."},
	"nearest": {"type": "fraction", "default": 0.45,
		"blurb": "One held before the eye is drawn in along its line from it, to keep clear of the set, to this share of its reach at the nearest."},
	"gap": {"type": "meters", "default": 0.01,
		"blurb": "...and keeps this far clear of everything."},
	"moved": {"type": "record", "default": {}, "blurb": "What a hand moving it is heard as; silent in what it does not name.",
		"fields": {
		"opened": {"type": "list", "of": SOUNDS["of"], "default": [], "blurb": "Taken out of its place."},
		"laid": {"type": "list", "of": SOUNDS["of"], "default": [], "blurb": "Laid on the table."},
		"taken": {"type": "list", "of": SOUNDS["of"], "default": [], "blurb": "Taken up off it."},
		"shut": {"type": "list", "of": SOUNDS["of"], "default": [], "blurb": "Hung up."}}},
	"heard": {"type": "map", "of": {"type": "map"}, "default": {},
		"blurb": "What it is heard doing, a sound of the format's plan each, `{what: ...}` or `{kind: ...}`: `dialed`, `sends`, `far`, `rings`, `chimes`, `shakes`, `key`, `sent`. One it does not name is silent."}}}

var screen := {}
var pad: Typist
var digit := 1
var far_rings := 0
var far_most := 0
var rings := 0
var rings_out := 0
var thread := 0
var lift := 0.0
var dial := 0.0
var press := 0.0
var press_hold := 0.0
var send := 0.0
var to_ear := 0.0
var far_cycle := 0.0
var far_on := 0.0
var answer := 0.0
var pick_up := 0.0
var lay_down := 0.0
var hang_up := 0.0
var hang_up_rest := 0.0
var ring_on := 0.0
var ring_off := 0.0
var chime := 0.0
var chime_buzz := 0.0
var read_lift := 0.0
var read_word := 0.0
var read_beat := 0.0
var read_down := 0.0
var again := 0.0
var reply_lead := 0.0
var reply_send := 0.0
var reply_click := 0.0
var think := 0.0
var think_most := 0.0
var arc := 0.0
var arc_held := 0.0
var shake_rate := 0.0
var chime_rate := 0.0
var chime_shake := 0.0
var rattle := 0.0
var rattle_turn := 0.0
var desk_rise := 0.0
var read_lean := 0.0
var nearest := 0.0
var gap := 0.0
var held := Vector3.ZERO
var ear := Vector3.ZERO
var ear_turn := Vector3.ZERO
var read := Vector3.ZERO
var moved := {}
var heard := {}

static var _made := {}
static var _guard := Mutex.new()


func _init(of_row: Dictionary) -> void:
	var fields: Dictionary = SCHEMA["fields"]
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	for k: String in fields:
		match String((fields[k] as Dictionary)["type"]):
			"seconds", "meters", "number", "fraction", "degrees":
				set(k, float(row[k]))
			"vec3":
				set(k, FormatPart.as_vec3(row[k]))
			"whole":
				set(k, int(row[k]))
	screen = row["screen"]
	pad = Typist.of(String(row["pad"]))
	moved = Schema.filled(row["moved"], fields["moved"])
	heard = row["heard"]


## CalledOn [param named] (data/plays/), read once.
static func of(named: String) -> CalledOn:
	_guard.lock()
	var out: CalledOn = _made.get(named)
	if out == null:
		out = CalledOn.new(Data.read("plays", named))
		_made[named] = out
	_guard.unlock()
	return out


## How long a dialed one rings in the ear before the voice answers, as the last ring ends.
func rung() -> float:
	return far_cycle * float(far_rings - 1) + far_on + answer


## How long a hand has it from its place to the voice, [param how] it comes there: `dial`, `answer` (it rang) or `pick_up` (open
## on the table).
func reached(how: String) -> float:
	match how:
		"pick_up":
			return pick_up
		"answer":
			return lift + answer
	return lift + dial + rung()


## How long a message of [param words] is read for, from its chime.
func read_secs(words: String) -> float:
	return chime + read_lift + read_word * float(words.split(" ", false).size()) + read_beat


## How long after an answer is sent [param words] come back to it: read, thought over and keyed at the same pace.
func answer_wait(words: String) -> float:
	return minf(think + float(words.length()) * pad.key, think_most)


## How high a hand lifts it on its way from [param from] to [param to] (m), [param home] its own place.
func rise(from: String, to: String, home: String) -> float:
	return arc if from == home or to == home else arc_held

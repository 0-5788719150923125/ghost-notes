extends RefCounted
class_name Typist

## Typist - a hand at a keyboard, as numbers (data/typists/, [constant SCHEMA]): how long a key takes and how unevenly, and how
## far ahead of a voice it types what the voice reads. Typed ahead as a letter is written ahead of its reading: its first `ahead`
## words in the rest before the voice, at its own pace; then the keys at least `least` and at most `most` words ahead of the word
## being said, at the evenest pace that band allows ([method PenPace.taut]), so the voice reads what is already there and the keys
## neither rush a short word nor crawl through a pause.
##
## Test: tests/world/menu_program_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "Who types."},
	"blurb": {"type": "text", "required": true, "blurb": "How, in a sentence."},
	"key": {"type": "number", "min": 0.005, "max": 5.0, "required": true, "blurb": "How long a key takes (s)..."},
	"give": {"type": "fraction", "default": 0.0, "blurb": "...give or take this share of it..."},
	"space": {"type": "number", "min": 0.1, "max": 10.0, "default": 1.0, "blurb": "...a space this many times as long."},
	"lead": {"type": "number", "min": 0.0, "max": 60.0, "default": 1.0,
		"blurb": "How long the cursor waits before a line that is said (s), the eye there."},
	"ahead": {"type": "count", "min": 1, "max": 50, "default": 2, "blurb": "How many words are typed before the voice begins."},
	"least": {"type": "count", "max": 50, "default": 1, "blurb": "The fewest words the keys are ahead of the word being said..."},
	"most": {"type": "count", "min": 1, "max": 50, "default": 3, "blurb": "...and the most."},
	"quickest": {"type": "number", "min": 0.005, "max": 5.0, "default": 0.04,
		"blurb": "What is typed on past the words said is typed no quicker than this a key (s)."}}}

var key := 0.1
var give := 0.0
var space := 1.0
var lead := 1.0
var ahead := 2
var least := 1
var most := 3
var quickest := 0.04

static var _made := {}
static var _guard := Mutex.new()


func _init(of_row: Dictionary) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	key = float(row["key"])
	give = float(row["give"])
	space = float(row["space"])
	lead = float(row["lead"])
	ahead = int(row["ahead"])
	least = int(row["least"])
	most = int(row["most"])
	quickest = float(row["quickest"])


## Typist [param named] (data/typists/), read once.
static func of(named: String) -> Typist:
	_guard.lock()
	var out: Typist = _made.get(named)
	if out == null:
		out = Typist.new(Data.read("typists", named))
		_made[named] = out
	_guard.unlock()
	return out


## How long key [param n] of a line numbered [param salt] takes, struck on [param ch]: [param each] (its `key`, for seconds),
## given its hand's give and a space's length.
func stroke(salt: int, n: int, ch: String, each := 1.0) -> float:
	return each * (1.0 + give * (TextGrid.unit(salt, n) * 2.0 - 1.0)) * (space if ch == " " or ch == "\n" else 1.0)


## Where each key of [param text]'s characters [param c0] to [param c1] (a said word) is struck in
## the word's time, 0 to 1 of the way through (the middle of its key): each with a hand's give (its
## `give`), a space or line break its `space` longer - drawn from the
## text, so the same line is typed the same way.
func times(text: String, c0: int, c1: int) -> PackedFloat32Array:
	var n := maxi(c1 - c0, 0)
	var w := PackedFloat32Array()
	w.resize(n)
	var total := 0.0
	var seed := hash(text)
	for k in n:
		var ch := text[c0 + k]
		w[k] = stroke(seed, c0 + k, ch)
		total += w[k]
	var out := PackedFloat32Array()
	out.resize(n)
	var run := 0.0
	for k in n:
		out[k] = (run + w[k] * 0.5) / maxf(total, 1e-6)
		run += w[k]
	return out

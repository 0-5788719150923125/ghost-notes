extends RefCounted
class_name Keypad

## Keypad - how text is keyed in on a pad whose keys hold more than one letter: when each character lands, as a practiced hand's -
## a letter takes as many presses as its place on its key, anything on no key one, each with an unevenness of its own drawn from
## the text, so the same words are keyed the same way. A pad is a row ([constant SCHEMA], `data/keypads/`): a phone's, or with a
## key to a letter a keyboard's.
##
## Pure. Test: tests/world/keypad_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is."},
	"blurb": {"type": "text", "required": true, "blurb": "How it is keyed, in a sentence."},
	"keys": {"type": "list", "of": {"type": "text"}, "default": [],
		"blurb": "The letters of each key that holds several, in the order it is pressed through them."},
	"rate": {"type": "number", "min": 0.1, "max": 60.0, "default": 3.5, "blurb": "How many characters a second, on the whole."},
	"most": {"type": "seconds", "default": 18.0, "blurb": "The longest any text takes: past it, keyed faster."},
	"reach": {"type": "fraction", "default": 0.55,
		"blurb": "What a character takes beside its presses, a share of a one-press character's time."},
	"uneven": {"type": "vec2", "default": [0.65, 1.45], "blurb": "How much quicker or slower than its time a character may be."}}}

var rate := 1.0
var most := INF
var _reach := 0.0
var _uneven := Vector2.ONE
var _presses := {}               # a letter -> how many presses it takes


func _init(of_row: Dictionary) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	rate = float(row["rate"])
	most = float(row["most"])
	_reach = float(row["reach"])
	_uneven = Vector2(float(row["uneven"][0]), float(row["uneven"][1]))
	for key: String in row["keys"]:
		for i in key.length():
			_presses[key[i]] = i + 1


## How many presses [param letter] takes.
func presses(letter: String) -> int:
	return int(_presses.get(letter.to_lower(), 1))


## How long [param text] takes (s): its characters at the pad's rate, at most [member most].
func secs(text: String) -> float:
	return minf(float(text.length()) / rate, most)


## Where each character of [param text] lands, 0 to 1 of the way through its keying (the middle of its presses).
func times(text: String) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	w.resize(text.length())
	var total := 0.0
	for c in text.length():
		var r := hash([text, c]) % 1000
		w[c] = (_reach + (1.0 - _reach) * float(presses(text[c]))) * lerpf(_uneven.x, _uneven.y, float(r) / 999.0)
		total += w[c]
	var out := PackedFloat32Array()
	out.resize(text.length())
	var run := 0.0
	for c in text.length():
		out[c] = (run + w[c] * 0.5) / maxf(total, 1e-6)
		run += w[c]
	return out

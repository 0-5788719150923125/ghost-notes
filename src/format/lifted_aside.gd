extends RefCounted
class_name LiftedAside

## LiftedAside - things lying over words, each moved aside while what it hides is read and put back after: a photo clipped over
## the writing, a bookmark, a note stuck to a page. One goes up well ahead of the voice, as a reader moves it while still a few
## lines above what it hides - so many seconds before the first word under it is said, where that is known, else so many words
## before - stays up until the last is read, and never goes straight down again. How soon and how long are a row ([constant
## SCHEMA]).
##
## Each frame: [method begin] with the moment, [method see] for each thing with the words it hides, then [method up] says how far
## aside it is.
##
## Test: tests/format/lifted_aside_unit.gd, tests/format/notebook_check.gd.

const SCHEMA := {"type": "record", "fields": {
	"secs": {"type": "number", "min": 0.01, "max": 30.0, "default": 0.9,
		"blurb": "How long it takes to go up, or down (seconds)."},
	"early": {"type": "number", "min": 0.0, "max": 120.0, "default": 6.0,
		"blurb": "All the way up this long before the first word it hides is said (seconds)..."},
	"words": {"type": "whole", "min": 0, "max": 1000, "default": 20,
		"blurb": "...or, where that is not known, begun this many words before it is read."},
	"least": {"type": "number", "min": 0.0, "max": 120.0, "default": 4.0,
		"blurb": "Once up, up this long at the least (seconds): two ways of telling where the voice is may disagree for a moment."}}}

## How long one takes to go up or down (seconds).
var secs := 0.9
var _early := 6.0
var _words := 20
var _least := 4.0
var _since := {}                 # a thing -> when it was lifted, while it is
var _far := {}                   # a thing -> how far aside it is, 0 to 1
var _now := 0.0
var _step := 0.0
var _at := -1


func _init(row: Dictionary = {}) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	secs = float(r["secs"])
	_early = float(r["early"])
	_words = int(r["words"])
	_least = float(r["least"])


func forget() -> void:
	_since = {}
	_far = {}


## A frame begun at [param now], [param delta] seconds on from the last, the reading at word [param word] (-1 nowhere).
func begin(now: float, delta: float, word: int) -> void:
	_now = now
	_step = delta / secs
	_at = word


## [param thing], which hides words [param first] to [param last], moved on a frame: the first is said at [param said] (under 0
## for not known); [param down], it is sent down whatever it hides.
func see(thing: int, first: int, last: int, said: float, down: bool) -> void:
	var soon := _now >= said - secs - _early if said >= 0.0 else _at >= first - _words
	var since := NAN if down else latch(float(_since.get(thing, NAN)), _now, _at, first, last, soon)
	if is_nan(since):
		_since.erase(thing)
	else:
		_since[thing] = since
	_far[thing] = move_toward(float(_far.get(thing, 0.0)), 0.0 if is_nan(since) else 1.0, _step)


## How far aside [param thing] is, 0 to 1, at a steady pace.
func up(thing: int) -> float:
	return float(_far.get(thing, 0.0))


## When a thing hiding words [param first] to [param last] was lifted ([param since], NAN while it is down), after this frame: it
## goes up as the reading is within its words or [param soon] says it is time, and down only once the reading has left them (past
## the last, or well back before the first, a restart) and it has been up as long as it must.
func latch(since: float, now: float, word: int, first: int, last: int, soon: bool) -> float:
	if is_nan(since):
		return now if word >= 0 and word <= last and (word >= first or soon) else NAN
	var left := word > last or word < first - _words * 3
	return NAN if left and absf(now - since) >= _least else since

extends RefCounted
class_name CloseSpell

## CloseSpell - when a camera comes in close on something read and when it leaves it again, in the reading's own clock: in once
## the thing lies still and has been seen whole, out well before it goes ([method close_at]), and not at all where that would
## leave only a moment close. A leaf of a book, a slide, a sheet laid down and taken up. How long each takes is a row ([constant
## SCHEMA]); a time not known yet is INF.
##
## Pure. Test: tests/motion/close_spell_unit.gd, tests/format/popup_check.gd (a book's spread).

const SCHEMA := {"type": "record", "fields": {
	"in_ease": {"type": "number", "min": 0.01, "max": 60.0, "default": 3.0,
		"blurb": "How long it takes to close in, eased (seconds)."},
	"out_share": {"type": "number", "min": 0.01, "max": 1.0, "default": 0.3,
		"blurb": "How much of its time before the thing goes it takes to ease out: wide well before, a lazy camera on its way out with it."},
	"least": {"type": "number", "min": 0.0, "max": 60.0, "default": 4.0,
		"blurb": "The least time close worth coming in for (seconds): less, and the thing is seen whole throughout."}}}

var _in := 3.0
var _out := 0.3
var _least := 4.0


func _init(row: Dictionary = {}) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	_in = float(r["in_ease"])
	_out = float(r["out_share"])
	_least = float(r["least"])


## Whether a spell is worth it: from [param first] (its first word), [param lead] early, no sooner than [param in_at] (seen
## whole), until [param out] (it leaves).
func _worth(first: float, in_at: float, lead: float, out: float) -> bool:
	return out - maxf(in_at, first - lead) >= _least


## How close the look is at [param now]: 0 the whole of it, 1 close. In from [param in_at], when it has lain still and been seen
## whole; out from [param before] ahead of [param goes], when it goes, and held wide from there. Each a smoothstep, its speed none
## at either end, so pulling out and closing in again join without a corner for a camera's springs to round.
func close_at(now: float, first: float, goes: float, in_at: float, lead: float, before: float) -> float:
	var out := goes - before
	if not _worth(first, in_at, lead, out):
		return 0.0
	var k_in := smoothstep(in_at, in_at + _in, now) if in_at > -INF else 1.0
	var k_out := smoothstep(out, out + before * _out, now) if goes < INF else 0.0
	return k_in * (1.0 - k_out)


## Which half of something read in two is looked at close at [param now]: 0 the left, 1 the right from [param lead] before its
## first word ([param right]), -1 the whole of it - from [param before] ahead of when it goes ([param goes]), until it has been
## seen whole ([param in_at]), and all the while where a spell is not worth it.
func half_at(now: float, left: float, right: float, goes: float, in_at: float, lead: float, before: float) -> int:
	var out := goes - before
	if now >= out or now < in_at or not _worth(minf(left, right), in_at, lead, out):
		return -1
	if right < INF and now >= right - lead:
		return 1
	if left < INF:
		return 0
	return 1 if right < INF else -1

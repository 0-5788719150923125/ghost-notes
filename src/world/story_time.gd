extends RefCounted
class_name StoryTime

## StoryTime - the time in a story, at any moment of the show that tells it: set to an hour where the show says one (a fade up on
## a clock) and running on from there as the show does, so a cut jumps it the hours the story does. Seconds since the midnight
## before its first hour; an hour earlier in the day than the one before it is the next day's. Before the first it is counted back
## from it, and with none it is the show's own time.
##
## What was going on before a cut has been going on for as long as the story says ([method between]): a call held through a night.
##
## Pure. Test: tests/world/story_time_unit.gd.

const DAY := 86400.0

var _from := PackedFloat64Array()    # when each hour begins to be told, when it stands, and what it is
var _at := PackedFloat64Array()
var _is := PackedFloat64Array()


func clear() -> void:
	_from.clear()
	_at.clear()
	_is.clear()


## The story is [param secs] into a day (0 to [constant DAY]) at show time [param at], said from [param from] on. In order.
func set_at(from: float, at: float, secs: float) -> void:
	var now := secs
	while not _is.is_empty() and now < _is[_is.size() - 1]:
		now += DAY
	_from.append(from)
	_at.append(at)
	_is.append(now)


## The story's time at [param t].
func at(t: float) -> float:
	if _is.is_empty():
		return t
	var k := -1
	while k + 1 < _from.size() and _from[k + 1] <= t:
		k += 1
	k = maxi(k, 0)
	return _is[k] + (t - _at[k])


## How long the story takes from show time [param a] to [param b], in whole seconds, none where it goes back.
func between(a: float, b: float) -> float:
	return snappedf(maxf(at(b) - at(a), 0.0), 1.0)

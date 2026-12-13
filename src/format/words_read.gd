extends RefCounted
class_name WordsRead

## WordsRead - where a reading is in what is shown, and what it has just lit: the words heard matched onto the words shown (a map:
## each word heard -> the word shown, -1 for none), read at the voice's eased cursor ([method at]) and walked back over the words
## not yet ink again ([method trail]). A page, a screen, a scroll: whatever shows its words and follows a voice across them.
##
## Pure. Test: tests/format/words_read_unit.gd, tests/legacy/bespoke/book_trail_unit.gd (a book's page),
## tests/format/browsing_unit.gd.

## Where the reading is: the word heard, the word shown it is and how far into it the cursor has come (0 to 1).
class Place extends RefCounted:
	var heard := 0
	var word := 0
	var frac := 0.0


## The words lit: each word shown already said and not yet ink again, with when it was said (`{word: Vector2(from, to)}`); the
## word being said now (-1 where what is said is not shown) and when it is.
class Trail extends RefCounted:
	var said := {}
	var front := -1
	var front_span := Vector2.ZERO


## Where a reading whose words heard are [param map] is at [param cursor], null before any of them is shown. A word heard that is
## shown nowhere leaves the last one that is read to its end: handing its progress on would read that word again from its first
## letter.
static func at(map: PackedInt32Array, cursor: float) -> Place:
	if map.is_empty():
		return null
	var i := clampi(int(floor(cursor)), 0, map.size() - 1)
	var k := i
	while k > 0 and map[k] < 0:
		k -= 1
	if map[k] < 0:
		return null
	var out := Place.new()
	out.heard = i
	out.word = map[k]
	out.frac = clampf(cursor - float(i), 0.0, 1.0) if k == i else 1.0
	return out


## The words lit at [param now] with the voice at the [param heard]th of [param map], walked back from it as far as a letter takes
## to be ink again ([param over] seconds); [param t0] and [param t1] when each was said, one not heard yet ([constant
## ReadingFollower.NO_TIME]) left out. EACH READING OF A WORD HAS ITS OWN TIMES: a word read again is lit by the last reading the
## voice has reached, never by one still to come (a reading arrives ahead of the voice).
static func trail(map: PackedInt32Array, t0: PackedFloat32Array, t1: PackedFloat32Array, heard: int, now: float,
	over: float) -> Trail:
	var out := Trail.new()
	var last := mini(heard, mini(map.size(), t1.size()) - 1)
	if last < 0:
		return out
	if t0[last] != ReadingFollower.NO_TIME:
		out.front = map[last]
		out.front_span = Vector2(t0[last], t1[last])
	for k in range(last - 1, -1, -1):
		if t1[k] != ReadingFollower.NO_TIME and now - t1[k] > over:
			break
		if map[k] >= 0 and t0[k] != ReadingFollower.NO_TIME and not out.said.has(map[k]):
			out.said[map[k]] = Vector2(t0[k], t1[k])
	return out

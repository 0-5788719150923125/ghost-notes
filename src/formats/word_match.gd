extends RefCounted
class_name WordMatch

## WordMatch - the voice's words matched to a script's, one at a time as they arrive: both are the same text in the same order, so
## a heard word is normally the next script word, and a window ahead absorbs what voice and script spell differently (a numeral
## said as three words, a dash-joined word said in pieces). [ReadingFollower], [BookPagesPart] and [TabletReadingPart] all match
## through this, each keeping its own index of script words and what it does with a match.
##
## The rule: a heard word is the script word it equals; or, at the cursor only, a script word it begins with (the voice said two
## in one); or a script word it is the start of - at least [constant PREFIX] letters, or one at the cursor - whose rest is then
## looked for in the words that follow. An empty word and the rest of a split word belong to the word before.
##
## Test: tests/formats/word_match_unit.gd.

## How many script words past the cursor a heard word is looked for in.
const WINDOW := 12
## The fewest letters a heard word must have to match the start of a script word past the cursor.
const PREFIX := 2

## The next script word looked for.
var j := 0
## What is left of a script word the voice has said only part of.
var rem := ""


## Matching begins again at script word [param from].
func reset(from := 0) -> void:
	j = maxi(from, 0)
	rem = ""


## Heard word [param n] (normalized as the script's words are) against [param norms], the script's words: the index it is, or the
## one before the cursor (an empty word, the rest of a split word), or -1 for none nearby. [method fresh] says whether it moved
## the cursor.
func step(n: String, norms: PackedStringArray) -> int:
	_moved = false
	if n.is_empty():
		return j - 1
	if not rem.is_empty() and rem.begins_with(n):
		rem = rem.substr(n.length())
		return j - 1
	for k in range(j, mini(j + WINDOW, norms.size())):
		var ln := norms[k]
		if ln == n or (n.begins_with(ln) and ln.length() >= PREFIX and k == j):
			rem = ""
			return _at(k)
		if ln.begins_with(n) and (n.length() >= PREFIX or k == j):
			rem = ln.substr(n.length())
			return _at(k)
	return -1


## Whether the last [method step] found a script word of its own (the cursor moved), not the word before.
func fresh() -> bool:
	return _moved


var _moved := false


func _at(k: int) -> int:
	j = k + 1
	_moved = true
	return k

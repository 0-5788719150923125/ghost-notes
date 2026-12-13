extends RefCounted
class_name ReadingClock

## ReadingClock - a chapter's own clock: when each of its spoken words falls, estimated as a voice reads it - an intro, [constant
## WORD] a word, each run of acts its own rest. The same from the top or from a mid-way start, so what is read off it (a status
## bar's time, how far a battery has run down) says where the reading is, never how it got there; and it spaces the past a
## mid-way start replays ([method SpineState.follow_words]).
##
## Pure. Test: tests/format/browsing_unit.gd.

## How long a word is reckoned to take.
const WORD := 0.4

## When each spoken word falls (seconds).
var at := PackedFloat32Array()


## The clock of [param words] spoken words, [param intro] before the first; [param acts] ([WebScript]'s, each `after` a word and
## `dur` long) rested for together where they come, [param gap] round each run of them.
static func of(words: int, acts: Array, intro: float, gap: float) -> ReadingClock:
	var out := ReadingClock.new()
	var rests := {}
	for a: Dictionary in acts:
		var k := int(a["after"])
		rests[k] = float(rests.get(k, 0.0)) + float(a["dur"])
	out.at.resize(words)
	var t := intro
	for j in words:
		if rests.has(j):
			t += float(rests[j]) + gap
		out.at[j] = t
		t += WORD
	return out


## What it says [param frac] through word [param si].
func reads(si: int, frac: float) -> float:
	return at[si] + WORD * frac

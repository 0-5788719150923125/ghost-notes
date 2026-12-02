extends RefCounted
class_name LineBreak

## LineBreak - where a run of measured words breaks into lines: the one line breaker every typesetting calls ([BookLayout] and the
## layouts in its kin, [WebPage]'s blocks and its live chat). It knows no font: the caller measures each word in its own face and
## size, says what comes before each word when it follows another on its line, and how wide each line may run.
##
## Greedy: a line takes words while they fit, and always at least one (a word wider than the line stands alone and overhangs). A
## word that fits once the line's gaps tighten by [param squeeze] (a share of each gap) goes on the line too; justifying it is
## the caller's. A forced break is the caller's too: it hands each run between breaks on its own.
##
## Test: tests/format/line_break_unit.gd.


## The end (exclusive) of the line that starts at word [param from] of the run [param from] to [param to]: as many words as fit
## [param avail], at least one. [param widths] is each word's width; [param gaps] the room before each word when it follows
## another on its line (0 where it is written hard against the one before).
static func fit(widths: PackedFloat64Array, gaps: PackedFloat64Array, from: int, to: int, avail: float,
		squeeze := 0.0) -> int:
	var j := from
	var used := 0.0
	var room := 0.0
	while j < to:
		var gap := gaps[j] if j > from else 0.0
		var add := widths[j] + gap
		if j > from and used + add - (room + gap) * squeeze > avail:
			break
		used += add
		room += gap
		j += 1
	return j


## How wide words [param from] to [param to] stand set on one line at their natural gaps.
static func span(widths: PackedFloat64Array, gaps: PackedFloat64Array, from: int, to: int) -> float:
	var used := 0.0
	for j in range(from, to):
		used += widths[j] + (gaps[j] if j > from else 0.0)
	return used


## Where each line of the run [param from] to [param to] ends, every line [param avail] wide: the ends, in order.
static func ends(widths: PackedFloat64Array, gaps: PackedFloat64Array, from: int, to: int, avail: float,
		squeeze := 0.0) -> PackedInt32Array:
	var out := PackedInt32Array()
	var i := from
	while i < to:
		i = fit(widths, gaps, i, to, avail, squeeze)
		out.append(i)
	return out

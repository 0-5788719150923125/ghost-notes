extends "res://tests/unit_ok_case.gd"

## opens_shuts_unit - a thing shown shut, opened before the words and shut after them ([OpensShuts]): a book's cover, and a
## lid unlike it, quick to open and quicker to shut.
##
## Held, for both: shut before it starts and whole open at the first word, having lain so its `ready`; open as the words are said;
## shut before the picture fades, never before its `after` past the last word (an outro too short: sooner where the words allow,
## else quicker, never under its least); a show of no known length never shuts (control: with one it does). The picture is lit
## until the last seconds.

const LID := {"opening": 0.8, "ready": 0.2, "after": 0.1, "closing": 0.5, "closing_least": 0.3, "shut_hold": 1.0}


func _init() -> void:
	for row: Dictionary in [{}, LID]:
		var it := OpensShuts.new(row)
		var first := 12.0
		var from := it.opens_at(first)
		_ok(is_equal_approx(first - from, it.rest()), "the voice does not rest as long as it takes to open")
		_ok(it.open_at(from, from, 100.0, 80.0, 9.0) == 0.0
			and is_equal_approx(it.open_at(first - it.ready, from, 100.0, 80.0, 9.0), 1.0)
			and is_equal_approx(it.open_at(80.0, from, 100.0, 80.0, 9.0), 1.0),
				"it is not shut before, and open through, the words")
		_ok(is_equal_approx(it.shuts_at(100.0, 70.0, 9.0), 91.0) and is_equal_approx(it.shuts_in(100.0, 91.0), it.closing),
			"a long outro does not begin with it shutting over its whole time")
		var fades := 100.0 - ShowFeed.END_FADE
		_ok(is_equal_approx(it.shuts_at(100.0, 70.0, 1.0) + it.closing + it.shut_hold, fades),
			"a short outro does not shut it whole before the fade")
		var late := it.shuts_at(100.0, fades - 2.2, 1.0)
		_ok(late >= fades - 2.2 + it.after - 1e-4 and it.shuts_in(100.0, late) >= it.closing_least,
			"it shuts before the last word is done, or quicker than it may")
		_ok(it.open_at(99.9, from, 100.0, 70.0, 9.0) == 0.0 and is_equal_approx(it.open_at(99.9, from, 0.0, 70.0, 9.0), 1.0),
			"it is open at the show's end, or a show of no known length shuts it")
	_ok(OpensShuts.new(LID).rest() < OpensShuts.new().rest() * 0.5, "the lid rests the voice as long as the cover does")
	_ok(OpensShuts.light(50.0, 100.0, 0.3) == 1.0
		and is_equal_approx(OpensShuts.light(100.0 - ShowFeed.END_FADE * 0.5, 100.0, 0.3), 0.5)
		and OpensShuts.light(50.0, 0.0, 0.3) == 0.3, "the picture is not lit until the last seconds")
	quit(0 if _fails == 0 else 1)

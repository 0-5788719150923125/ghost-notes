extends "res://tests/unit_ok_case.gd"

## words_read_unit - where a voice is in the words shown, and what it has just lit ([WordsRead]): a song's refrain on a lyric
## sheet, sung twice with words no sheet has between. No renderer.
##
## - The voice is in the word shown that is being sung; through words the sheet has not, at the end of the last one it has
##   (control: before any word shown, nowhere).
## - A word sung again is lit by the singing the voice has reached (control: by the first end to end with the second it would be
##   lit all along); what was sung longer ago than the trail is ink; a word not heard yet lights nothing.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=words_read_unit`)

const OVER := 2.0


func _init() -> void:
	# oh | la la land | (hey hey) | la la land
	var map := PackedInt32Array([-1, 0, 1, 2, -1, -1, 0, 1, 2])
	var t0 := PackedFloat32Array([0.0, 1.0, 1.5, 2.0, 6.0, 6.5, 7.0, 7.5, ReadingFollower.NO_TIME])
	var t1 := PackedFloat32Array([0.5, 1.5, 2.0, 2.5, 6.5, 7.0, 7.5, 8.0, ReadingFollower.NO_TIME])
	var sung := WordsRead.at(map, 2.25)
	var between := WordsRead.at(map, 5.5)
	var past := WordsRead.at(map, 99.0)
	_ok(sung.heard == 2 and sung.word == 1 and is_equal_approx(sung.frac, 0.25) and between.heard == 5 and between.word == 2
		and between.frac == 1.0 and past.word == 2,
			"it is in the word sung, and at the last one's end while none of the sheet's is")
	_ok(WordsRead.at(map, 0.5) == null and WordsRead.at(PackedInt32Array(), 1.0) == null, "control: before any of them, nowhere")
	var first := WordsRead.trail(map, t0, t1, 3, 2.25, OVER)
	_ok(first.front == 2 and first.front_span == Vector2(2.0, 2.5) and first.said.size() == 2 and first.said[0]
		== Vector2(1.0, 1.5),
		"what was just sung is lit, each with when it was (%s)" % first.said)
	var gap := WordsRead.trail(map, t0, t1, 5, 6.75, OVER)
	_ok(gap.front == -1 and gap.said.is_empty(), "through a long aside all is ink again")
	var again := WordsRead.trail(map, t0, t1, 7, 7.75, OVER)
	_ok(again.front == 1 and again.said == {0: Vector2(7.0, 7.5)}, "sung again, by the singing reached (%s)" % again.said)
	_ok(WordsRead.trail(map, t0, t1, 8, 8.1, OVER).front == -1, "a word not heard yet is not lit")
	print("words_read_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)

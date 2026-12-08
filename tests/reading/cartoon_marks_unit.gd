extends "res://tests/unit_ok_case.gd"

## cartoon_marks_unit - a script's act marks ([CartoonMarks]): the kept actions its 3D figures play, timed on a take's words and
## laid over a voiced cartoon's keys ([CartoonKeys]).
##
##   a unit of tests/reading/reading_units_check.gd (`-- --only=cartoon_marks_unit`)
##
## - READ AT THE WORD AFTER IT: a mark counts the spoken words before it, and its own words are not spoken.
## - PLAYED BY WHOEVER SAYS THAT WORD, or by the one it names (`Bo, nod`).
## - AN UNKNOWN NAME IS SAID: an action there is none of, a name not in the cast - each left out and named (CONTROL: a mark whose
##   word is not heard yet is left out and says nothing).
## - SHOTS: close on the one a shot mark names, or wide, a name not in the cast said (CONTROL: acts and shots are read apart).
## - AS KEYS: the action is up from its word for as long as a take of it can last, its time running from 0 with the show's, and
##   nothing after; one's next act cuts the last short; the same marks give the same takes, two marks two.

const TEXT := "<!-- speaker: Ann -->\nWell <!-- act: wave --> hello there.\n\n<!-- speaker: Bo -->\nOh, <!-- act: Ann, nod --> hi."


func _init() -> void:
	var d := CartoonMarks.read(TEXT)
	var marks: Array = d["marks"]
	_ok(marks.size() == 2 and int(marks[0]["after"]) == 1 and int(marks[1]["after"]) == 4
		and not (d["spoken"] as PackedStringArray).has("wave"), "a mark is read at the word after it, its words unspoken (%s)"
			% [marks])

	var take := _take(["Well", "hello", "there.", "Oh,", "hi."], ["Ann", "Ann", "Ann", "Bo", "Bo"])
	var cast := PackedStringArray(["ann", "bo"])
	var got := CartoonMarks.timed(TEXT, take, cast)
	var acts: Array = got["acts"]
	_ok(acts.size() == 2 and String(acts[0]["who"]) == "ann" and is_equal_approx(float(acts[0]["at"]), 1.5)
		and String(acts[1]["who"]) == "ann" and String(acts[1]["action"]) == "nod"
			and (got["errors"] as PackedStringArray).is_empty(),
		"played by whoever says the word after it, or by the one it names (%s)" % [acts])

	var bad := CartoonMarks.timed("<!-- speaker: Ann -->\nWell <!-- act: juggle --> hello <!-- act: Cy, wave --> there.", take,
		cast)
	var errors: PackedStringArray = bad["errors"]
	_ok((bad["acts"] as Array).is_empty() and errors.size() == 2 and errors[0].contains("juggle") and errors[1].contains("cy"),
		"an action there is none of and a name not in the cast are each named (%s)" % errors)
	var early := CartoonMarks.timed(TEXT, _take(["Well"], ["Ann"]), cast)
	_ok((early["acts"] as Array).is_empty() and (early["errors"] as PackedStringArray).is_empty(),
		"CONTROL: a mark whose word is not heard yet is left out and says nothing")

	var wave_span := FigureTake.span_of(FigureActions.row_of("wave"))
	var keys := CartoonKeys.from(CartoonMarks.channels([{"at": 2.0, "who": "ann", "action": "wave", "k": 0}], 7))
	var during := keys.up(2.5).cast.get("ann") as CartoonKeys.Pose
	var after := keys.up(2.0 + wave_span + 0.2).cast.get("ann") as CartoonKeys.Pose
	var before := keys.up(1.5).cast.get("ann") as CartoonKeys.Pose
	_ok(keys.errors.is_empty() and during.act == "wave" and absf(during.act_t - 0.5) < 0.1 and after.act.is_empty()
		and before.act.is_empty(),
			"the action is up from its word for as long as a take lasts, its time running (%.2f), then nothing"
		% during.act_t)
	var cut := CartoonKeys.from(CartoonMarks.channels([{"at": 2.0, "who": "ann", "action": "wave", "k": 0},
		{"at": 2.6, "who": "ann", "action": "nod", "k": 1}], 7))
	var next := cut.up(2.75).cast.get("ann") as CartoonKeys.Pose
	_ok(next.act == "nod" and next.act_t < 0.25, "one's next act cuts the last short (%s at %.2f)" % [next.act, next.act_t])
	var again := CartoonKeys.from(CartoonMarks.channels([{"at": 2.0, "who": "ann", "action": "wave", "k": 0}], 7))
	_ok((again.up(2.5).cast.get("ann") as CartoonKeys.Pose).act_seed == during.act_seed
		and (next.act_seed != (cut.up(2.25).cast.get("ann") as CartoonKeys.Pose).act_seed),
		"the same marks give the same take, two marks two")

	var shot_text := "<!-- speaker: Ann -->\nWell <!-- shot: Bo --> hello <!-- shot: wide --> there <!-- shot: Cy --> now."
	var shot_take := _take(["Well", "hello", "there", "now."], ["Ann", "Ann", "Ann", "Ann"])
	var shot := CartoonMarks.shots(shot_text, shot_take, cast)
	var ss: Array = shot["shots"]
	_ok(ss.size() == 2 and String(ss[0]["on"]) == "bo" and is_equal_approx(float(ss[0]["at"]), 1.5) and String(ss[1]["on"]) == ""
		and (shot["errors"] as PackedStringArray).size() == 1 and (shot["errors"] as PackedStringArray)[0].contains("cy"),
		"a shot is close on the one it names or wide, a name not in the cast said (%s)" % [shot])
	_ok((CartoonMarks.timed(shot_text, shot_take, cast)["acts"] as Array).is_empty() and (CartoonMarks.shots(TEXT, take, cast)
		["shots"] as Array).is_empty(), "CONTROL: acts and shots are read apart")
	quit(1 if _fails > 0 else 0)


func _take(texts: Array, who: Array) -> Array:
	var out: Array = []
	for i in texts.size():
		out.append({"text": texts[i], "t0": 1.0 + 0.5 * i, "t1": 1.4 + 0.5 * i, "speaker": who[i]})
	return out

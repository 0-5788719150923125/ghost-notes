extends "res://tests/unit_ok_case.gd"

## delivery_curves_unit - a delivery's curves on places of its words ([DeliveryCurves]) and a delivery said unmarked. It holds:
##
## - each piece and place finds its words: the last syllable of every clause, the first word of every sentence, every word - and
##   no other word carries a curve (the control);
## - a curve over a whole clause is cut into a slice a word that meet end to end, wherever its takes are cut;
## - a degree and a strength scale its semitones and its hold, its shape how much of each piece is heard;
## - a spec keeps its curves there and back, what no curve takes left out and named, and a spec with none says none;
## - one that draws a quality of the voice says which to its word, stands beside a mark's own pitch where a pitch gives way, is
##   held to its axis's range, and one of an axis no place takes is left out and named;
## - said unmarked, it lies on every word of the voice that says it and on no other voice's, a mark's own pitch stands in its
##   place, and one the script marks is not said twice;
## - an agent is told it needs no mark, and not told to say it.
##
##   a unit of tests/voice/voice_units_check.gd (`-- --only=delivery_curves_unit`)

const UP := [[0.0, 0.0], [0.4, 4.0], [1.0, 4.0]]
const TEXT := "Hello there everyone, welcome back. We missed you."


func _init() -> void:
	var last := {"of": "clause", "at": "last syllable", "points": UP, "flatten": 1.0, "hold": 0.2}
	var got := _curved(TEXT, [last])
	_ok(got.keys() == ["everyone", "back", "you"], "every clause's last word, and no other (%s)" % [got.keys()])
	var c: Dictionary = got["everyone"][0]
	_ok(c == {"at": "last", "points": UP, "flatten": 1.0, "hold": 0.2}, "it rides as it is drawn (%s)" % c)
	_ok(_curved(TEXT, [{"of": "sentence", "at": "first word", "points": UP}]).keys() == ["hello", "we"],
		"every sentence's first word")
	_ok(_curved(TEXT, [{"of": "stretch", "at": "last word", "points": UP}]).keys() == ["you"], "the stretch's last word")
	_ok(_curved(TEXT, [{"of": "word", "at": "stressed syllable", "points": UP}]).size() == 8, "every word")
	_ok(_curved(TEXT, []).is_empty(), "CONTROL: no curves, none on any word")

	var wide := _curved(TEXT, [{"of": "clause", "at": "whole", "points": [[0.0, 0.0], [1.0, 6.0]]}])
	_ok(wide.size() == 8 and bool(wide["hello"][0]["wide"]), "a whole clause is on every word of it")
	_ok(_end(wide["hello"]) == _start(wide["there"]) and _start(wide["hello"]) == 0.0 and _end(wide["everyone"]) == 6.0
			and _start(wide["welcome"]) == 0.0, "its slices meet, and each clause starts it again")

	_ok(absf(_end(_curved(TEXT, [last], "slightly mine")["everyone"]) - 2.0) < 0.01, "half of it at half a degree")
	var weak := _tokens(TEXT, {"tuned": {"mine": {"curves": [last]}}, "strength": {"mine": 0.5}}, "mine")
	_ok(absf(float((weak["everyone"]["curves"] as Array)[0]["hold"]) - 0.1) < 0.001, "a strength scales the hold")
	var built := _tokens(TEXT, {"tuned": {"mine": {"curves": [last], "shape": "building"}}}, "mine")
	_ok(_end(built["everyone"]["curves"]) < _end(built["you"]["curves"]) and _end(built["you"]["curves"]) > 3.0,
		"a shape grows it along the stretch")

	var spec := {"curves": [last, {"of": "toe", "at": "whole", "points": UP}, {"of": "clause", "at": "whole"}]}
	var back := DeliveryBank.spec_from(DeliveryBank.from_spec(spec))
	_ok(back["curves"] == [last], "a spec keeps what it can say (%s)" % [back["curves"]])
	_ok(not DeliveryBank.spec_of("excited").has("curves"), "CONTROL: one with none says none")
	var landed := DeliveryDesign.landed(DeliveryDesign.text_of(spec))
	_ok(landed["unknown"] == ["a curve of toe"], "what no curve takes is named (%s)" % [landed["unknown"]])
	_ok(DeliveryBank.line_of(back).contains("last syllable of every clause 0 → +4 st, held 0.2 s"), DeliveryBank.line_of(back))

	_qualities(last)
	_unmarked(last)
	print("delivery_curves_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(0 if _fails == 0 else 1)


func _qualities(last: Dictionary) -> void:
	var fry := {"axis": "fry", "of": "sentence", "at": "last syllable", "points": [[0.0, 0.0], [0.4, 1.0], [1.0, 1.0]],
		"flatten": 0.0, "hold": 0.1}
	var got := _curved(TEXT, [fry])
	_ok(got.keys() == ["back", "you"] and String(got["back"][0]["axis"]) == "fry"
		and not (got["back"][0] as Dictionary).has("flatten"),
		"a quality rides on its place, named (%s)" % got)
	_ok(not (_curved(TEXT, [last])["you"][0] as Dictionary).has("axis"), "CONTROL: a pitch names no axis")
	_ok(DeliveryCurves.clean([{"axis": "fry", "points": [[0.0, -3.0], [1.0, 9.0]]}])[0]["points"] == [[0.0, 0.0], [1.0, 1.0]],
		"held to its axis's range")
	var landed := DeliveryDesign.landed(JSON.stringify({"curves": [fry, {"axis": "rate", "points": [[0.0, 2.0]]}]}))
	_ok(landed["spec"]["curves"] == [fry] and (landed["unknown"] as Array).size() == 1
		and String(landed["unknown"][0]).contains("axis rate"), "an axis no place takes is left out and named (%s)" % [landed])
	_ok(DeliveryCurves.line_of(fry) == "fry on the last syllable of every sentence 0 → 1, held 0.1 s",
		DeliveryCurves.line_of(fry))
	var both := _tokens("Hello everyone. Welcome [back]{fall}.",
		{"tuned": {"mine": {"curves": [last, fry]}}, "always": {"": ["mine"]}})
	var on: Array = (both["back"] as Dictionary).get("curves", [])
	_ok(on.size() == 1 and String((on[0] as Dictionary).get("axis", "")) == "fry",
		"under a mark's own pitch it stays, where a pitch gives way (%s)" % [on])
	_ok((both["everyone"]["curves"] as Array).size() == 2, "CONTROL: both where no mark is")
	_ok(float((_tokens("[Hello]{creaky} there.", {})["hello"]["x"] as Dictionary)["fry"]) == 0.8, "a script says it by name")


func _unmarked(last: Dictionary) -> void:
	var tuning := {"tuned": {"mine": {"curves": [last]}}, "always": {"Ann": ["mine"]}, "locked": ["mine", "excited"]}
	var two := "<!-- speaker: Ann -->\nHello everyone, welcome.\n\n<!-- speaker: Bob -->\nGoodbye friends."
	var t := _tokens(two, tuning)
	_ok((t["everyone"] as Dictionary).has("curves") and (t["welcome"] as Dictionary).has("curves"),
		"said on every clause of its voice")
	_ok(not (t["friends"] as Dictionary).has("curves"), "CONTROL: and none of another's")
	tuning["always"] = {"": ["mine"]}
	_ok((_tokens(two, tuning)["friends"] as Dictionary).has("curves"), "every voice says one every voice says")
	var own := _tokens("Hello [everyone]{fall}, welcome.", tuning)
	_ok(not (own["everyone"] as Dictionary).has("curves") and (own["everyone"] as Dictionary).has("acts")
		and (own["welcome"] as Dictionary).has("curves"), "a mark's own pitch stands in its place, on its word alone")
	var marked := _tokens("[Hello everyone,]{slightly mine} welcome.", tuning)
	_ok((marked["everyone"]["curves"] as Array).size() == 1 and absf(_end(marked["everyone"]["curves"]) - 2.0) < 0.01,
		"one the script marks is said as it is marked, once")
	var told := DeliveryBank.listed(tuning)
	_ok(told.contains("- mine, by every voice") and not told.contains("episode to episode: mine"),
		"an agent is told it needs no mark")
	_ok(told.contains("episode to episode: excited"), "CONTROL: one said where it is marked is still the speaker's own")
	_ok(not DeliveryBank.listed().contains("never mark these"), "CONTROL: nothing of it where none is")


## {word: its token} of [param text] said whole as [param terms], the note saying [param tuning] of its deliveries.
func _tokens(text: String, tuning: Dictionary, terms := "") -> Dictionary:
	var out := {}
	var body := text if terms.is_empty() else "<!-- delivery: %s -->%s<!-- /delivery -->" % [terms, text]
	for c: Dictionary in ReadingPlan.make(body, "", {"reader": "Ann", "deliveries": tuning})["chunks"]:
		for t: Dictionary in c["tokens"]:
			out[String(t["text"])] = t
	return out


## {word: its curves} of the words of [param text] that have any, said as a delivery of [param curves].
func _curved(text: String, curves: Array, terms := "mine") -> Dictionary:
	var out := {}
	var t := _tokens(text, {"tuned": {"mine": {"curves": curves}}}, terms)
	for w: Variant in t:
		if (t[w] as Dictionary).has("curves"):
			out[w] = t[w]["curves"]
	return out


func _start(curves: Array) -> float:
	return float(curves[0]["points"][0][1])


func _end(curves: Array) -> float:
	var points: Array = curves[0]["points"]
	return float(points[points.size() - 1][1])

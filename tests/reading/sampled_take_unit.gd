extends "res://tests/unit_ok_case.gd"

## A script's line said by an actor's own recording (src/reading/sampled_take.gd): a unit of tests/reading/reading_units_check.gd
## (`-- --only=sampled_take_unit`)
##
## - a line finds the bank's line with its own words, case and marks aside, before one that shares most of them; one that
##   shares under half finds none (control: a bank with only other words gives nothing).
## - a sound is set at another rate by its length's ratio, its ends kept.
## - a chunk's words are its text, else its tokens' words.

func _init() -> void:
	_found()
	_rated()
	_worded()
	print("sampled_take_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _bank(lines: Array) -> Dictionary:
	return {"name": "A", "sources": {"https://a.example/v": {"title": "v", "lines": lines}}}


func _found() -> void:
	var bank := _bank([{"t0": 0.0, "t1": 1.0, "text": "Do you possess any unusual skills today"},
		{"t0": 2.0, "t1": 3.0, "text": "Do you possess any unusual skills?"}, {"t0": 4.0, "t1": 5.0, "text": "Take care."}])
	_ok(float(SampledTake.line_for(bank, "do you POSSESS any unusual skills").get("t0", -1.0)) == 2.0,
		"its own words found, case and marks aside, before one sharing most")
	_ok(float(SampledTake.line_for(bank, "Take care, now").get("t0", -1.0)) == 4.0, "else the one sharing most")
	_ok(SampledTake.line_for(bank, "Lights are changing.").is_empty(), "under half shared, none")
	_ok(SampledTake.line_for(_bank([{"t0": 0.0, "t1": 1.0, "text": "Other words entirely."}]), "Take care.").is_empty(),
		"control: a bank with only other words gives nothing")


func _rated() -> void:
	var pcm := PackedFloat32Array([0.0, 1.0, 2.0, 3.0])
	var up := SampledTake.resampled(pcm, 24000, 48000)
	_ok(up.size() == 8 and is_equal_approx(up[1], 0.5) and up[0] == 0.0, "twice the rate, twice as long, between neighbors")
	_ok(SampledTake.resampled(pcm, 48000, 24000).size() == 2, "half the rate, half as long")


func _worded() -> void:
	_ok(SampledTake.text_of({"text": "Hi there."}) == "Hi there.", "a chunk's text")
	_ok(SampledTake.text_of({"tokens": [{"text": "Hi"}, {"text": "there"}]}) == "Hi there", "else its tokens' words")

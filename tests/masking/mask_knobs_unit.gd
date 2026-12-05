extends "res://tests/unit_case.gd"

## The Masking panel's knobs as rows ([constant MaskSession.KNOBS], [method MaskSession.knobs_for]) and the Energy sort's fill.
##   a unit of tests/masking/masking_units_check.gd (`-- --only=mask_knobs_unit`)
##
## - Each knob is a marker field (`region` the box), its rows each drawn by the form: a slider with bounds low to high, a
##   choice, a toggle or a color, with a label and words.
## - An effect shows only the knobs it reads, each named as it means it: clown's own thirteen and its three pattern knobs,
##   umbra's Eye color a color, snow's Contrast as Sensitivity, oracle's Lag as Lead, arealight one dial. The control: the
##   effects beside them that do not read a knob show none of it (restore's Reach is clear's nothing, crystal shows no keying).
## - Rows come back as copies: writing one leaves KNOBS as it was.
## - A slider's fill is how full it reads as drawn: a log row's middle is its geometric middle (the control: the same row read
##   linearly would not be); a knob with no slider is -1.

var _fails: PackedStringArray = []


func _init() -> void:
	_rows()
	_shown()
	_fill()
	print("")
	if _fails.is_empty():
		print("mask_knobs_unit: ALL OK")
		quit(0)
	else:
		for f in _fails:
			print("mask_knobs_unit: FAIL - ", f)
		quit(1)


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails.append(what)


## Each row of every effect, as the form will read it.
func _rows() -> void:
	var wrong: Array = []
	for key: String in MaskSession.KNOBS:
		if key != "region" and not MaskSession.VECTOR_FIELDS.has(key):
			wrong.append("%s is no marker field" % key)
	for id in MaskSession.MASK_EFFECTS.size():
		var rows := MaskSession.knobs_for(id)
		for key: String in rows:
			var r := Types.resolve(SchemaForm.normalize(rows[key] as Dictionary))
			var at := "%s.%s" % [MaskSession.MASK_EFFECTS[id], key]
			if String(r.get("label", "")).is_empty() or String(r.get("blurb", "")).is_empty():
				wrong.append(at + " has no label or words")
			match String(r.get("control", "")):
				"number":
					if not (float(r.get("min", 0.0)) < float(r.get("max", 0.0))):
						wrong.append(at + " has no bounds low to high")
				"choice", "toggle", "color":
					pass
				var c:
					wrong.append("%s is drawn as `%s`" % [at, c])
	_ok(wrong.is_empty(), "every knob is a field and every row a control the form draws %s" % str(wrong))
	var copy := MaskSession.knobs_for(MaskSession.EFFECT_CLOWN)
	(copy["threshold"] as Dictionary)["label"] = "changed"
	var again := MaskSession.knobs_for(MaskSession.EFFECT_CLOWN)
	_ok(String((again["threshold"] as Dictionary)["label"]) == "Eye size", "rows come back as copies: KNOBS is left as it was")


## What each effect shows, by label.
func _shown() -> void:
	var clown := _labels(MaskSession.EFFECT_CLOWN)
	var own := ["Bleed", "Settle", "Hollow", "Eye size", "Drip", "Smudge", "Drip width", "Drip curve", "Smile width",
		"Steadiness", "Smile curve", "Edge feather", "Evidence", "Scale", "Wear", "Smear", "Morph", "Strength"]
	_ok(own.all(func(l: String) -> bool: return clown.has(l)) and not clown.has("Pan X") and not clown.has("Velocity")
		and not clown.has("Threshold"), "clown shows its own and three pattern knobs, never Pan or Velocity: %s" % str(clown))
	var umbra := MaskSession.knobs_for(MaskSession.EFFECT_UMBRA)
	var eyes: Dictionary = umbra["hue_b"]
	var lead: Dictionary = umbra["feather"]
	_ok(String(eyes["type"]) == "color" and String(eyes["label"]) == "Eye color" and not eyes.has("max"),
		"umbra's hue_b is its Eye color, a color with no slider's bounds")
	_ok(String(lead["type"]) == "seconds" and is_equal_approx(float(lead["max"]), 0.5),
		"umbra's Lead is seconds, up to half of one")
	_ok(_labels(MaskSession.EFFECT_SNOW).has("Sensitivity") and _labels(MaskSession.EFFECT_SNOW).has("Gust")
		and not _labels(MaskSession.EFFECT_SNOW).has("Contrast"), "snow's Contrast reads Sensitivity, beside its Gust")
	_ok(_labels(MaskSession.EFFECT_ORACLE).has("Lead") and _labels(7).has("Lag"), "oracle's Lag reads Lead, echo's Lag")
	var area := MaskSession.knobs_for(MaskSession.EFFECT_AREALIGHT)
	_ok(area.has("fx_contrast") and not area.has("fx_scale") and not area.has("fx_x"), "arealight shows one dial of the pattern")
	_ok(_labels(MaskSession.EFFECT_RESTORE).has("Reach") and not MaskSession.knobs_for(MaskSession.EFFECT_CLEAR).has("threshold"),
		"restore's threshold is its Reach; clear, beside it, shows none (the control)")
	_ok(not MaskSession.knobs_for(MaskSession.EFFECT_CRYSTAL).has("feather") and MaskSession.knobs_for(1).has("feather"),
		"crystal shows no keying, fire does")
	var audio := _labels(MaskSession.EFFECT_AUDIO)
	_ok(audio.has("Room") and audio.has("Bass punch") and not audio.has("Morph") and not audio.has("Scale"),
		"audio shows its own six, never the pattern's: %s" % str(audio))
	_ok(not MaskSession.knobs_for(MaskSession.EFFECT_RESTORE).has("region")
		and MaskSession.knobs_for(0).has("region"), "the region is every effect's but restore's and clear's")


func _labels(id: int) -> Array:
	var out: Array = []
	for row: Dictionary in MaskSession.knobs_for(id).values():
		out.append(row["label"])
	return out


func _fill() -> void:
	var scale: Dictionary = MaskSession.knobs_for(1)["fx_scale"]
	var middle := sqrt(0.1 * 8.0)
	_ok(is_equal_approx(MaskEditor._fill(scale, middle), 0.5), "a log row's fill is half at its geometric middle")
	var linear := scale.duplicate()
	linear.erase("log")
	_ok(not is_equal_approx(MaskEditor._fill(linear, middle), 0.5), "the control: read linearly, the same value is not half")
	_ok(is_equal_approx(MaskEditor._fill(MaskSession.knobs_for(1)["threshold"], 0.25), 0.25)
		and MaskEditor._fill(MaskSession.knobs_for(1)["region"], true) < 0.0, "a fraction fills as it reads; a toggle is -1")

extends "res://tests/unit_ok_case.gd"

## cutout_stills_unit - pages laid out of cut-out drawings ([CutoutStills]):
##
## - a set and who is in it say how they look the first time and never again; who stands somewhere already is drawn as they were
##   described;
## - what is not a word of [CutoutWords] is left off, never shown: an angle, an effect, a way of facing;
## - a crowd, a name twice, a nameless one and a close on nobody there are each refused, and nothing is drawn (the control: the
##   same page put right is shown);
## - its pages read again have drawn the same.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=cutout_stills_unit`)


func _init() -> void:
	var book := CutoutStills.new("table/ledger")
	var pier := {"set": "Pier", "looks": "wet planks", "air": "WINDY",
		"cast": [{"who": "Ann", "looks": "tall", "facing": "Left"}, {"thing": "Lamp", "looks": "brass"}],
		"angle": "from above", "fx": ["flash", "confetti"]}
	_ok(not bool(book.page({"set": "Pier"})["ok"]) and not bool(book.page({"looks": "wet"})["ok"]),
		"a set is named, and says how it looks the first time")
	var shown := book.page(pier)
	var e: Dictionary = shown["event"]
	var ann: Dictionary = e["cast"][0]
	_ok(bool(shown["ok"]) and not e.has("angle") and e["fx"] == ["flash"] and e["set_air"] == "windy",
		"what is no word of a page's is left off")
	_ok(ann["facing"] == "left" and ann["pose"] == "stand" and float(ann["height"]) == 170.0 and float(e["cast"][1]["height"])
		== 40.0,
		"a person and a thing at their usual heights")
	_ok(book.drawn.is_empty() and String(shown["words"]).contains("drawn for the first time: Ann, Lamp"),
		"asked for, not yet drawn")
	book.apply(e)
	var again := book.page({"set": "pier", "cast": [{"who": "ann", "pose": "sit"}], "close": "ANN", "shot": "close"})
	var e2: Dictionary = again["event"]
	_ok(bool(again["ok"]) and not e2.has("set_looks") and not (e2["cast"][0] as Dictionary).has("looks") and e2["close"] == "ann"
		and e2["shot"] == "close",
		"named again, drawn as they were")
	var bo := book.page({"set": "pier", "cast": [{"who": "Bo"}]}, {"bo": {"looks": "a small man", "height": 120.0}})
	_ok(bool(bo["ok"]) and not bool(book.page({"set": "pier", "cast": [{"who": "Bo"}]})["ok"]),
		"one who stands somewhere is drawn as they were described; control: one nobody described is not")

	var crowd: Array = []
	for i in 9:
		crowd.append({"who": "ann%d" % i, "looks": "x"})
	for wrong: Dictionary in [{"cast": crowd}, {"cast": [{"who": "Ann"}, {"who": "ANN"}]}, {"cast": [{"pose": "sit"}]},
		{"cast": ["Ann"]}, {"cast": [{"who": "Ann"}], "close": "Bo"}]:
		wrong["set"] = "Pier"
		var got := book.page(wrong)
		_ok(not bool(got["ok"]) and String(got["words"]).ends_with("Nothing was shown."), "refused: %s" % got["words"])
	_ok(bool(book.page({"set": "Pier", "cast": [{"who": "Ann"}], "close": "Ann"})["ok"]), "control: put right, it is shown")

	var twin := CutoutStills.new("table/ledger")
	twin.apply(e)
	_ok(twin.drawn == book.drawn and twin.sets == book.sets and CutoutStills.names(twin.drawn) == "Ann, Lamp",
		"its pages read again have drawn the same")
	print("cutout_stills_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)

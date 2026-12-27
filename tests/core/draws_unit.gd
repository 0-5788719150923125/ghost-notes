extends "res://tests/unit_ok_case.gd"

## draws_unit - what a number draws, written as rows ([Draws]). No renderer. On a glazed bowl
## (tests/fixtures/draws/glazed_bowl.json):
##
## - Every form gives what it says, over many seeds: a roll inside its bounds, a whole one whole with both ends met, a formula
##   over what was handed and what was drawn before it, one of several about as often as its weight, the value under a name, a
##   color, and nothing left out of its map (control: the same rows with the weight of nothing taken away always have a band).
## - The same seed draws the same, another seed another, and one thing's draws never move another's (control: salted otherwise,
##   the same seed draws another).
## - A value that cannot be drawn is refused by where it is and why ([method Draws.why_not]): a formula naming what is not known,
##   a name not drawn yet, a roll of one number, a form with a key not its own (control: the fixture, as it is, is not).
## - So many of a thing are drawn, each anew; a made-up word has its syllables, and words are set a space apart, one that is
##   nothing left out (control: never nothing, every name has two words).
## - Every file of data/draws/ can be drawn with the names it says it is handed.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=draws_unit`)

const BOWL := "res://tests/fixtures/draws/glazed_bowl.json"
const SEEDS := 400


func _initialize() -> void:
	print("draws_unit")
	var row: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BOWL))
	var bowl: Variant = row["gives"]["bowl"]
	var inside := true
	var red := 0
	var banded := 0
	var feet := {}
	for seed in SEEDS:
		var b := _bowl(bowl, seed)
		var high := float(b["high"])
		feet[b["feet"]] = true
		red += int(String(b["clay"]) == "red")
		banded += int(b.has("band"))
		var hue := Color(String(b["glaze"])).h
		inside = inside and high >= 5.0 - 1e-4 and high <= 7.0 + 1e-4 and float(b["wide"]) >= high * 1.8 - 1e-4 \
			and b["body"] == (Color(0.55, 0.27, 0.18) if String(b["clay"]) == "red" else Color(0.9, 0.88, 0.82)) \
			and hue > 0.43 and hue < 0.62 and (not b.has("band") or float(b["band"]["hue"]) >= 0.45)
	var whole := feet.keys()
	whole.sort()
	_ok(inside, "every bowl is inside its rows' bounds, its formulas over what was handed and drawn")
	_ok(whole == [3, 4], "a whole roll is whole, both ends met (%s)" % [whole])
	_ok(absf(float(red) / SEEDS - 2.0 / 3.0) < 0.08 and absf(float(banded) / SEEDS - 0.5) < 0.08,
		"one of several is drawn as often as its weight (red %d, banded %d of %d)" % [red, banded, SEEDS])
	var always: Dictionary = (bowl as Dictionary).duplicate(true)
	always["give"]["band"]["one_of"][1][1] = 0.0
	var without := 0
	for seed in 60:
		without += int(not _bowl(always, seed).has("band"))
	_ok(without == 0 and banded < SEEDS, "nothing drawn is left out of its map (control: never drawn, every bowl has a band)")

	_ok(_bowl(bowl, 7) == _bowl(bowl, 7) and _bowl(bowl, 7) != _bowl(bowl, 8), "a seed draws the same again, another another")
	_ok(Draws.drawn(bowl, Draws.rng("another salt", 7, "bowl"), {"shelf": 8.0}) != _bowl(bowl, 7),
		"control: salted otherwise, the same seed draws another")

	var two := {"words": [{"word": [2, 2]}, {"one_of": [[{"word": [3, 3]}, 1.0], [null, 1.0]]}]}
	var sure := {"words": [{"word": [2, 2]}, {"word": [3, 3]}]}
	var counts := {}
	var spans := {}
	var sized := true
	for seed in 60:
		var some: Array = Draws.drawn({"many": [1, 3], "of": two}, Draws.rng("names", seed, "names"))
		counts[some.size()] = true
		sized = sized and (some.size() < 2 or some[0] != some[1])
		for said: String in some:
			var bits := said.split(" ")
			spans[bits.size()] = true
			sized = sized and bits[0].length() == 4 and (bits.size() == 1 or bits[1].length() == 6)
		sized = sized and String(Draws.drawn(sure, Draws.rng("names", seed, "names"))).split(" ").size() == 2
	_ok(counts.size() == 3 and counts.has(1) and counts.has(3) and spans.size() == 2 and spans.has(1) and spans.has(2) and sized,
		"one to three names, each its own, of one word or two (control: never nothing, always two)")

	var shift := {"shifted": ["#c08040", "#406080"], "by": [{"roll": [-0.03, 0.03]}, {"roll": [0.8, 1.2]}, {"roll": [0.9, 1.1]}]}
	var near := true
	var shades := {}
	for seed in 60:
		var got: Array = Draws.drawn(shift, Draws.rng("shades", seed, "shades"))
		shades[got[0]] = true
		for i in 2:
			var was := Color.html(String(shift["shifted"][i]))
			var now := Color.html(String(got[i]))
			near = near and absf(now.ok_hsl_h - was.ok_hsl_h) < 0.05 and absf(now.ok_hsl_l / was.ok_hsl_l - 1.0) < 0.12
	_ok(near and shades.size() > 50, "a color shifted is another each time, near the one written (%d of 60)" % shades.size())
	_ok(Draws.drawn({"shifted": "#c08040", "by": [0, 1, 1]}, null) == "#c08040",
		"control: shifted by nothing, it is the one written")

	var names := PackedStringArray(["shelf"])
	_ok(Draws.why_not(bowl, names).is_empty(), "control: the bowl as it is can be drawn (%s)" % Draws.why_not(bowl, names))
	for bad: Array in [[{"a": {"formula": "nobody * 2"}}, "nobody"], [{"a": {"drawn": "later"}}, "later"],
		[{"a": {"roll": [1.0]}}, "roll"],
			[{"a": {"roll": [1.0, 2.0], "weight": 3.0}}, "weight"],
				[{"let": {"x": {"formula": "y"}, "y": 1.0}, "give": 1.0}, "y"],
			[{"one_of": [["a"]]}, "weight"], [{"many": [2], "of": 1.0}, "how many"], [{"word": 2}, "syllables"],
				[{"shifted": "#ffffff", "by": [1, 2]}, "three numbers"],
			[{"words": [{"drawn": "nobody"}]}, "nobody"]]:
		var why := Draws.why_not(bad[0], names)
		_ok(why.contains(String(bad[1])), "%s is refused, saying why (%s)" % [JSON.stringify(bad[0]), why])

	for key: String in Data.keys("draws"):
		var file := Data.read("draws", key)
		var handed := PackedStringArray(file.get("hands", []))
		for what: String in file["gives"]:
			var why := Draws.why_not(file["gives"][what], handed, what)
			_ok(why.is_empty(), "data/draws/%s.json can be drawn: %s %s" % [key, what, why])
	print("draws_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _bowl(rows: Variant, seed: int) -> Dictionary:
	return Draws.drawn(rows, Draws.rng("glazed-bowl", seed, "bowl"), {"shelf": 8.0})

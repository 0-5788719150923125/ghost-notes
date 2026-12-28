extends "res://tests/unit_ok_case.gd"

## What a drawn world may be (src/core/safe_ranges.gd, data/safe/): a unit of tests/core/core_units_check.gd
## (`-- --only=safe_ranges_unit`)
##
## - Every range can be drawn, and says what goes wrong outside it.
## - A value that names one is drawn inside it, and inside the part of it asked for (control: the whole of it goes outside that
##   part).
## - A range there is none of, and a part that is no part, are refused by where they are.
## - Handed on undrawn, the name is the range it names.

const NAMED := "plants.tree_h"


func _init() -> void:
	var wrong := PackedStringArray()
	for area in Data.keys("safe"):
		var ranges: Dictionary = Data.read("safe", area, SafeRanges.SCHEMA)["ranges"]
		for name: String in ranges:
			var why := Draws.why_not({"safe": "%s.%s" % [area, name]}, PackedStringArray())
			if not why.is_empty() or String(ranges[name]["why"]).length() < 8:
				wrong.append("%s.%s %s" % [area, name, why])
	_ok(wrong.is_empty(), "every range can be drawn and says why (%s)" % "; ".join(wrong))
	var span: Array = SafeRanges.value(NAMED)["roll"]
	var least := lerpf(span[0], span[1], 0.8)
	var r := RandomNumberGenerator.new()
	var inside := true
	var upper := true
	var whole_below := false
	for seed in 200:
		r.seed = seed
		var all := float(Draws.drawn({"safe": NAMED}, r, {}))
		var part := float(Draws.drawn({"safe": NAMED, "part": [0.8, 1.0]}, r, {}))
		inside = inside and all >= span[0] and all <= span[1]
		upper = upper and part >= least - 1e-4 and part <= span[1] + 1e-4
		whole_below = whole_below or all < least
	_ok(inside and upper, "drawn inside its range, and inside the part asked for")
	_ok(whole_below, "control: the whole range goes outside that part")
	var none := PackedStringArray()
	_ok(Draws.why_not({"safe": "plants.nothing"}, none, "a.b").begins_with("a.b")
		and not Draws.why_not({"safe": "plants"}, none).is_empty()
		and not Draws.why_not({"safe": NAMED, "part": [0.5, 3.0]}, none).is_empty()
			and Draws.why_not({"safe": NAMED, "part": [0.0, 0.5]}, none).is_empty(),
		"one there is none of, and a part past its ends, are refused (control: a part within is not)")
	_ok(SafeRanges.plain([{"by": {"safe": NAMED}, "use": "x"}]) == [{"by": SafeRanges.value(NAMED), "use": "x"}],
		"handed on, it is its range")
	_ok(SafeRanges.named_in({"a": [{"safe": NAMED}, {"b": {"safe": NAMED, "part": [0, 1]}}]}) == PackedStringArray([NAMED]),
		"what a value names is told once")
	quit(0 if _fails == 0 else 1)

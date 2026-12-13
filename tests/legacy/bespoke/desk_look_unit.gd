extends "res://tests/unit_ok_case.gd"

## desk_look_unit - a desk's look from its seed and what was picked for it ([method DressedTop.of]), with no desk mounted:
##
## - a look is its seed's: the same seed gives the same look (control: another seed gives another);
## - what was picked is what lies on it, each once, the mat under the pad (control: nothing picked, the seed draws its own);
## - a desk lit by candles and given none has a taper set down, since its page would have no light of its own (control: the same
##   picks by daylight have none);
## - dressed, things lie round the rect the set's `clear` names, none in it and none lost (control: dressed without it, the same
##   desk has things standing there);
## - its numbers are what its definition tells it ([method DressedTop.told_of], what its layout `takes`): told five things, a
##   drawn desk has more than told none; told every chosen thing leans right, they stand to the pad's right, and told none does,
##   to its left (control: told nothing, the desk is the one its number draws); told its `layout`, it is placed by that recipe of
##   data/layouts/ (control: told none, or a number, its own).
##
##   a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=desk_look_unit`)

const PICKED := ["mug", "pencil", "mat"]


func _init() -> void:
	_ok(var_to_str(DressedTop.of("desk", 5)) == var_to_str(DressedTop.of("desk", 5))
		and var_to_str(DressedTop.of("desk", 5)) != var_to_str(DressedTop.of("desk", 6)),
		"a look is its seed's (control: another seed gives another)")
	var day := DressedTop.of("desk", 5, {"things": PICKED, "mood": "daylight"})
	_ok(DressedTop.kinds(day) == PICKED and DressedTop.kinds(DressedTop.of("desk", 5)) != PICKED,
		"what was picked lies on it, each once (%s; control: nothing picked, %s)"
			% [DressedTop.kinds(day), DressedTop.kinds(DressedTop.of("desk", 5))])
	var candles := DressedTop.of("desk", 5, {"things": PICKED, "mood": "candlelight"})
	_ok(DressedTop.kinds(candles).has("taper") and not DressedTop.kinds(day).has("taper"),
		"lit by candles and given none, a taper is set down (control: by daylight, none)")
	var whole := DressedTop.generate({"look": day, "seed": 5}, {})
	var near := _near(whole["things"], Vector2(0.3, 0.3))
	var cleared := DressedTop.generate({"look": day, "seed": 5}, {"clear": [0.3, 0.3]})
	_ok(near > 0 and _near(cleared["things"], Vector2(0.3, 0.3)) == 0
		and (cleared["things"] as Array).size() == (whole["things"] as Array).size(),
		"round the set's clear nothing stands in its rect and nothing is lost (%d of %d; control: dressed without it, %d stand there)"
			% [(cleared["things"] as Array).size(), (whole["things"] as Array).size(), near])
	(whole["root"] as Node).free()
	(cleared["root"] as Node).free()
	var many := DressedTop.of("desk", 5, {}, {"fills": [[5, 1.0]]})
	var none := DressedTop.of("desk", 5, {}, {"fills": [[0, 1.0]]})
	_ok((many["things"] as Array).size() > (none["things"] as Array).size()
		and var_to_str(DressedTop.of("desk", 5, {}, {})) == var_to_str(DressedTop.of("desk", 5)),
		"told five things a desk has more than told none (%d, %d; control: told nothing, its number's own)"
			% [(many["things"] as Array).size(), (none["things"] as Array).size()])
	var right := _mean_x(DressedTop.generate({"look": day, "seed": 5}, {"pack_right": 1.0, "pack_side": 0.5}))
	var left := _mean_x(DressedTop.generate({"look": day, "seed": 5}, {"pack_right": 0.0, "pack_side": 0.5}))
	_ok(right > 0.0 and left < 0.0,
		"told to lean right the chosen things stand right of the pad (%.2f m), told not, left (%.2f m)"
		% [right, left])
	# its layout recipe is its definition's to name, the desk's own where it names none or names it wrong
	var named := String(DressedTop.told_of("desk", {"layout": "desk"})["layout"])
	var own := String(DressedTop.told_of("desk", {})["layout"])
	var wrong := String(DressedTop.told_of("desk", {"layout": 3})["layout"])
	_ok(named == "desk" and own == String(DressedTop.row("desk")["layout"]) and wrong
		== String(DressedTop.row("desk")["layout"])
		and _mean_x(DressedTop.generate({"look": day, "seed": 5}, {"layout": "desk"}))
			== _mean_x(DressedTop.generate({"look": day, "seed": 5}, {})),
		"told its layout the desk is placed by that recipe (%s; told none or a number, its own: %s, %s)" % [named, own, wrong])
	print("desk_look_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## How many of [param things] (as the desk dressed them) stand within [param half] of the pad's middle, either way.
func _near(things: Array, half: Vector2) -> int:
	var n := 0
	for t: Variant in things:
		var p: Vector3 = ((t as Dictionary)["made"]["node"] as Node3D).position
		if absf(p.x) < half.x and absf(p.z) < half.y:
			n += 1
	return n


## Where the things of a dressed desk ([param dressed], freed here) stand across, on average (meters, the pad's middle 0).
func _mean_x(dressed: Dictionary) -> float:
	var x := 0.0
	for t: Variant in dressed["things"]:
		x += ((t as Dictionary)["made"]["node"] as Node3D).position.x
	var n := maxi((dressed["things"] as Array).size(), 1)
	(dressed["root"] as Node).free()
	return x / float(n)

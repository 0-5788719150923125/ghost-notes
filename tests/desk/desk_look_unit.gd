extends "res://tests/unit_case.gd"

## desk_look_unit - a desk's look from its seed and what was picked for it ([method DeskLook.of]), with no desk mounted:
##
## - a look is its seed's: the same seed gives the same look (control: another seed gives another);
## - what was picked is what lies on it, each once, the mat under the pad (control: nothing picked, the seed draws its own);
## - a desk lit by candles and given none has a taper set down, since its page would have no light of its own (control: the same
##   picks by daylight have none);
## - dressed, the set's `clear` takes away what stands in the rect it names (control: dressed without it, the same desk keeps
##   what stands there).
##
##   a unit of tests/desk/desk_units_check.gd (`-- --only=desk_look_unit`)

const PICKED := ["mug", "pencil", "mat"]

var _fails := 0


func _init() -> void:
	_ok(var_to_str(DeskLook.of(5)) == var_to_str(DeskLook.of(5)) and var_to_str(DeskLook.of(5)) != var_to_str(DeskLook.of(6)),
		"a look is its seed's (control: another seed gives another)")
	var day := DeskLook.of(5, {"things": PICKED, "mood": "daylight"})
	_ok(DeskLook.kinds(day) == PICKED and DeskLook.kinds(DeskLook.of(5)) != PICKED,
		"what was picked lies on it, each once (%s; control: nothing picked, %s)"
			% [DeskLook.kinds(day), DeskLook.kinds(DeskLook.of(5))])
	var candles := DeskLook.of(5, {"things": PICKED, "mood": "candlelight"})
	_ok(DeskLook.kinds(candles).has("taper") and not DeskLook.kinds(day).has("taper"),
		"lit by candles and given none, a taper is set down (control: by daylight, none)")
	var whole := DeskLook.generate({"look": day, "seed": 5}, {})
	var near := _near(whole["things"], Vector2(0.3, 0.3))
	var cleared := DeskLook.generate({"look": day, "seed": 5}, {"clear": [0.3, 0.3]})
	_ok(near > 0 and _near(cleared["things"], Vector2(0.3, 0.3)) == 0
		and (cleared["things"] as Array).size() == (whole["things"] as Array).size() - near,
		"the set's clear takes away the %d standing in its rect, the rest kept (control: dressed without it, they stand)" % near)
	(whole["root"] as Node).free()
	(cleared["root"] as Node).free()
	print("desk_look_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## How many of [param things] (as the desk dressed them) stand within [param half] of the pad's middle, either way.
func _near(things: Array, half: Vector2) -> int:
	var n := 0
	for t in things:
		var p: Vector3 = ((t as Dictionary)["made"]["node"] as Node3D).position
		if absf(p.x) < half.x and absf(p.z) < half.y:
			n += 1
	return n


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1

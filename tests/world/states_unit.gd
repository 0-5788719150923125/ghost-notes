extends "res://tests/unit_ok_case.gd"

## states_unit - a world's things switched between states by acts ([StatesPart]), on a made plan:
##
## - A STATE EASES FROM WHERE IT WAS TO ITS WORD'S VALUE: at rest before its first act's moment, halfway through its fade
##   halfway there (linear) or past halfway (`out`), at its word's value once the fade is done (CONTROL: before its moment, rest).
## - ANY OTHER WORD IS `*`'S: a switch said BAD stands at `*`'s value; a word with no value and no `*` is not a change.
## - A FALLING STATE THAT FLICKERS STROBES while it falls and never while it rises (CONTROL: told not to flicker, it falls
##   smooth).
## - ITS MARKS ARE ITS SETTINGS': each state's key is a mark ([method StatesPart.marks_named]); a mark keeps the role it acts on
##   where its row `keeps` ([method StatesPart.works]); a row with no values is none, and said (`## script errors: 1`); a
##   misspelled field is still taken (the definition's check says it, [method Format.problems]).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=states_unit`)
## script errors: 1


func _plan(acts: Array, t0: Array) -> Format.ActPlan:
	var plan := Format.ActPlan.new()
	plan.acts = acts
	plan.t0 = PackedFloat32Array(t0)
	plan.sp = PackedFloat32Array()
	for _i in t0.size():
		plan.sp.append(1.0)
	return plan


func _init() -> void:
	print("-- easing")
	var lamp := StatesPart.compile("lamp", {"values": {"on": 1, "off": 0}, "at": 0.5, "fade": 1.0, "ease": "out"})
	var switch := StatesPart.compile("switch", {"values": {"GOOD": -1, "*": 1}, "fade": 2.0})
	var acts := [{"kind": "lamp", "said": "off"}, {"kind": "switch", "said": "BAD"}, {"kind": "switch", "said": "good"}]
	var plan := _plan(acts, [10.0, 20.0, 30.0])
	StatesPart.index_acts({"lamp": lamp, "switch": switch}, acts)
	_ok(is_equal_approx(StatesPart.value_in(lamp, 10.4, plan), 1.0), "CONTROL: before its moment the lamp stands at rest")
	var mid := StatesPart.value_in(lamp, 11.0, plan)
	_ok(mid < 0.5 and mid > 0.0, "halfway through an `out` fade it is past halfway down (%.3f)" % mid)
	_ok(is_equal_approx(StatesPart.value_in(lamp, 11.6, plan), 0.0), "once faded it is its word's value")
	_ok(is_equal_approx(StatesPart.value_in(switch, 21.0, plan), 0.0), "a linear state is halfway at half its fade")
	_ok(is_equal_approx(StatesPart.value_in(switch, 25.0, plan), 1.0), "BAD, not one of its words, stands at `*`'s value")
	_ok(is_equal_approx(StatesPart.value_in(switch, 33.0, plan), -1.0), "a word is matched whatever its case (good)")

	print("-- words")
	var strict := StatesPart.compile("lamp", {"values": {"on": 1, "off": 0}})
	var dim := [{"kind": "lamp", "said": "dim"}]
	StatesPart.index_acts({"lamp": strict}, dim)
	_ok(strict.acts.is_empty(), "a word with no value and no `*` is not a change")

	print("-- flicker")
	var grid := StatesPart.compile("power", {"values": {"on": 1, "off": 0}, "fade": 1.0, "flicker": 23.0})
	var both := [{"kind": "power", "said": "off"}, {"kind": "power", "said": "on"}]
	var gp := _plan(both, [0.0, 5.0])
	StatesPart.index_acts({"power": grid}, both)
	var strobed := 0
	var smooth_strobed := 0
	var rising_strobed := 0
	for k in 40:
		var t := 0.02 + k * 0.024
		var v := StatesPart.value_in(grid, t, gp)
		var steady := StatesPart.value_in(grid, t, gp, false)
		strobed += 1 if v < steady - 0.01 else 0
		smooth_strobed += 1 if k > 0 and steady > StatesPart.value_in(grid, t - 0.024, gp, false) + 1e-4 else 0
		rising_strobed += 1 if StatesPart.value_in(grid, 5.0 + t, gp) < StatesPart.value_in(grid, 5.0 + t, gp, false) - 0.01 \
			else 0
	_ok(strobed > 5 and rising_strobed == 0, "falling it strobes (%d of 40), rising never (%d)" % [strobed, rising_strobed])
	_ok(smooth_strobed == 0, "CONTROL: told not to flicker, it falls smooth")

	print("-- marks")
	var marks := StatesPart.marks_named({"states": {"lamp": {}, "switch": {}}})
	_ok(marks == {"lamp": "mark_state", "switch": "mark_state"}, "each state's key is a mark (%s)" % str(marks))
	var kept := StatesPart.works({"actions": [{"kind": "switch", "role": "switch", "keeps": true},
		{"kind": "lamp", "role": "lamp", "keeps": false}]})
	_ok(kept == {"switch": true}, "a state that keeps keeps its role, one that does not is free (%s)" % str(kept))
	_ok(StatesPart.compile("lamp", {"values": {"on": 1}, "colour": "red"}) != null,
		"a row with a misspelled field is still taken")
	_ok(StatesPart.compile("lamp", {}) == null, "a row with no values is none")
	quit(0 if _fails == 0 else 1)

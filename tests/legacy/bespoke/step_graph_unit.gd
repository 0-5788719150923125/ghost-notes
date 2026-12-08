extends "res://tests/unit_case.gd"

## step_graph_unit - the step rows ([constant StepGraph.STEPS]) read against what answers their names: every predicate, list and
## maker a row names is a method of [TableEpisode] or [TableProducer] taking what the row hands it, every `K` has what it is made
## once each of, and every row has its label and blurb. The control: planted rows - a maker nobody has, a predicate handed K that
## takes none, a K with no list, a `with` before its row - are each reported, and their clean twin is not.
##
##     a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=step_graph_unit`)

var fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	var ep := TableEpisode.new()
	var prod := TableProducer.new(ep, {})
	var found := StepGraph.problems(StepGraph.STEPS, ep, prod)
	_check(found.is_empty(), "the step rows have problems:\n  " + "\n  ".join(found))
	var clean := {
		"plan": {"label": "Plan", "blurb": "b", "needs": ["direction if has_direction"], "maker": "_make_plan"},
		"design:K": {"label": "Design", "blurb": "b", "each": "card_numbers", "needs": ["draw", "design:K-1", "@back_of"],
			"maker": "_make_design", "takes": "k"},
		"check:K": {"label": "Check", "blurb": "b", "with": "design:K", "keep": ["checks"], "maker": "_make_check", "takes": "k"}}
	var none := StepGraph.problems(clean, ep, prod)
	_check(none.is_empty(), "clean planted rows were reported: %s" % [none])
	var wrong := {
		"check:K": {"label": "Check", "blurb": "b", "with": "design:K", "maker": "_make_check", "takes": "k"},
		"plan": {"label": "Plan", "blurb": "b", "needs": ["direction if works_at"], "maker": "_make_nothing"},
		"design:K": {"label": "Design", "blurb": "b", "needs": ["draw"], "maker": "_make_design", "takes": "k"}}
	var got := StepGraph.problems(wrong, ep, prod)
	_check(got.size() == 4, "planted wrong rows: expected 4 problems, got %d: %s" % [got.size(), got])
	print("step_graph_unit: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)

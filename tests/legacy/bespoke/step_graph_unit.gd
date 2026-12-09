extends "res://tests/unit_case.gd"

## step_graph_unit - the table's step rows ([constant StepGraph.STEPS]) and its episode's steps ([method TableEpisode.steps]):
## every row has its label and blurb and only the fields a reader knows, each kind of step is made by one maker, a local row names
## no agent's rules or tools, every rules file and tools script is there; every step an episode lists stands under a row, and is
## made from steps of the same names its rows have. The control: planted rows - one with no blurb, a field no reader knows, a
## local row with rules, two makers of one kind - are each reported, and their clean twin is not.
##
##     a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=step_graph_unit`)

var fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	var found := StepGraph.problems(StepGraph.STEPS)
	_check(found.is_empty(), "the step rows have problems:\n  " + "\n  ".join(found))
	var ep := TableEpisode.new()
	var stray := PackedStringArray()
	for step: Variant in ep.steps():
		for s: Variant in [step] + ep.needs(String(step)):
			if StepGraph.row_of(String(s)).is_empty():
				stray.append(String(s))
	_check(stray.is_empty(), "steps no row names: %s" % [stray])
	_check(ep.needs("design:3") == ["draw", "design:2"] and ep.needs("design:1") == ["draw"]
		and ep.needs("check:set:2") == ["image:set:2"] and ep.needs("nothing:1") == [],
		"a step's needs read wrong: %s" % [ep.needs("design:3")])
	var clean := {
		"plan": {"label": "Plan", "blurb": "b", "by": "producer", "rules": "table/producer"},
		"design:K": {"label": "Design", "blurb": "b", "by": "designer"},
		"draw": {"label": "Draw", "blurb": "b", "local": true}}
	var none := StepGraph.problems(clean)
	_check(none.is_empty(), "clean planted rows were reported: %s" % [none])
	var wrong := {
		"plan": {"label": "Plan", "by": "producer"},
		"design:K": {"label": "Design", "blurb": "b", "by": "designer", "needs": ["draw"]},
		"design:back": {"label": "Back", "blurb": "b", "by": "painter"},
		"draw": {"label": "Draw", "blurb": "b", "local": true, "rules": "table/producer"}}
	var got := StepGraph.problems(wrong)
	_check(got.size() == 4, "planted wrong rows: expected 4 problems, got %d: %s" % [got.size(), got])
	print("step_graph_unit: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)

extends "res://tests/unit_case.gd"

## actor_steps_unit - the Actor's step rows ([constant ActorSteps.REGISTRY]) read by the walk every show made in steps reads
## ([StepRows]): every `each` and list a row names is a method of [ActorFolder] taking what the row hands it, every `X:K` and
## `X:*` names a row made once each of a video or a set, every field is the walk's or the Actor's own, and each row has its label
## and blurb. A row's needs by name are what the walk reads, of the same video or set or of every video.
## The control: planted rows - an `X:*` naming a row made once for the actor, an `each` nobody has, a field no reader knows, a
## `K` with no `each` - are each reported, and their clean twin is not.
##
##     a unit of tests/likeness/likeness_units_check.gd (`-- --only=actor_steps_unit`)

var fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	var folder := ActorFolder.new()
	var builder := ActorBuilder.new(folder)
	var found := ActorSteps.walk().problems(folder, builder)
	_check(found.is_empty(), "the actor's step rows have problems:\n  " + "\n  ".join(found))
	_check(ActorSteps.ORDER.size() == ActorSteps.STEPS.size() and ActorSteps.STEPS.has("survey:K")
		and ActorSteps.STEPS.has("sets") and ActorSteps.STEPS.has("stills:K"),
		"the walk's rows are not every row, keyed by what each is made once for: %s" % [ActorSteps.STEPS.keys()])
	_check(ActorSteps.needs("words") == ["probe", "captions", "transcribe"] and ActorSteps.per("words") == "video"
		and ActorSteps.per("library") == "set" and ActorSteps.per("visemes") == "actor",
		"a row's needs or what it covers read wrong: %s" % [ActorSteps.needs("words")])
	_check(ActorFolder.split(ActorFolder.step_of("survey", "v:f-1")) == ["survey", "v:f-1"]
		and ActorFolder.split(ActorFolder.step_of("rig", "s:set-2")) == ["rig", "s:set-2"]
		and ActorFolder.split(ActorFolder.step_of("sets", "")) == ["sets", ""],
		"a step's name does not come back to its step and scope")
	var clean := {
		"probe:K": {"label": "Probe", "blurb": "b", "each": "ticked", "needs": []},
		"sets": {"label": "Sets", "blurb": "b", "needs": ["probe:*"], "runs": "python"},
		"stills:K": {"label": "Stills", "blurb": "b", "each": "chosen_sets", "needs": ["sets"]}}
	var none := StepRows.new(clean, {}, ActorSteps.OWN_FIELDS, false).problems(folder, builder)
	_check(none.is_empty(), "clean planted rows were reported: %s" % [none])
	var wrong := {
		"probe:K": {"label": "Probe", "blurb": "b", "each": "nobody_lists_these", "needs": []},
		"sets": {"label": "Sets", "blurb": "b", "needs": ["audit:*"], "per": "actor"},
		"audit": {"label": "Audit", "blurb": "b", "needs": []},
		"stills:K": {"label": "Stills", "blurb": "b", "needs": ["sets"]}}
	var got := StepRows.new(wrong, {}, ActorSteps.OWN_FIELDS, false).problems(folder, builder)
	_check(got.size() == 4, "planted wrong rows: expected 4 problems, got %d: %s" % [got.size(), got])
	print("actor_steps_unit: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)

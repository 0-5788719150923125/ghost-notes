extends "res://tests/unit_case.gd"

## actor_steps_unit - the Actor's step rows ([constant ActorSteps.REGISTRY]) and the steps a folder lists from them ([method
## ActorFolder.steps], [method ActorFolder.needs]): every row has its label and blurb, every need names a row and every `each` is
## one the folder lists by; a folder lists each row in order, once for the actor or once each of its ticked videos or chosen set,
## and a step needs the same video's or set's step of a row made once each of the same, every one of a row made once each of what
## it is not, and the actor's own of the rest. The control: a folder with no ticked video lists no video's step, and a row made
## from every video then needs none.
##
##     a unit of tests/likeness/likeness_units_check.gd (`-- --only=actor_steps_unit`)

var fails := 0


## A folder whose ticked videos and chosen set are [member ticks] and [member chosen].
class Fixture extends ActorFolder:
	var ticks: Array = []
	var chosen: Array = []

	func ticked() -> Array:
		return ticks

	func chosen_sets() -> Array:
		return chosen


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	var wrong := PackedStringArray()
	for key: Variant in ActorSteps.REGISTRY:
		var row: Dictionary = ActorSteps.REGISTRY[key]
		if String(row.get("label", "")).is_empty() or String(row.get("blurb", "")).is_empty():
			wrong.append("%s has no label or blurb" % key)
		if row.has("each") and not ActorSteps.EACH.has(String(row["each"])):
			wrong.append("%s is made once each of %s, which no folder lists" % [key, row["each"]])
		for n: Variant in row.get("needs", []):
			if not ActorSteps.REGISTRY.has(n):
				wrong.append("%s needs %s, which is no row" % [key, n])
	_check(wrong.is_empty(), "the actor's step rows have problems:\n  " + "\n  ".join(wrong))
	_check(ActorSteps.needs("words") == ["probe", "captions", "transcribe"] and ActorSteps.per("words") == "video"
		and ActorSteps.per("library") == "set" and ActorSteps.per("visemes") == "actor",
		"a row's needs or what it covers read wrong: %s" % [ActorSteps.needs("words")])
	_check(ActorFolder.split(ActorFolder.step_of("survey", "v:f-1")) == ["survey", "v:f-1"]
		and ActorFolder.split(ActorFolder.step_of("rig", "s:set-2")) == ["rig", "s:set-2"]
		and ActorFolder.split(ActorFolder.step_of("sets", "")) == ["sets", ""],
		"a step's name does not come back to its step and scope")
	var f := Fixture.new()
	f.ticks = ["v1", "v2"]
	f.chosen = ["s1"]
	var steps := f.steps()
	_check(steps.slice(0, 4) == ["fetch:v1", "fetch:v2", "captions:v1", "captions:v2"] and steps.has("sets")
		and steps.has("library:s1"),
		"a folder's steps read wrong: %s" % [steps.slice(0, 6)])
	_check(f.needs("probe:v2") == ["fetch:v2"] and f.needs("sets") == ["shots:v1", "shots:v2"]
		and f.needs("transcribe:v1") == ["probe:v1", "audit"] and f.needs("library:s1") == ["rig:s1", "visemes"],
		"a step's needs read wrong: %s %s" % [f.needs("sets"), f.needs("library:s1")])
	var none := Fixture.new()
	none.chosen = ["s1"]
	_check(not none.steps().has("fetch:v1") and none.needs("sets").is_empty() and none.steps().has("sets"),
		"control: with no ticked video, a video's steps are listed, or a row made from every video needs some")
	print("actor_steps_unit: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)

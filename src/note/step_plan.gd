extends RefCounted
class_name StepPlan

## StepPlan - how a show made in steps names them ([Episode], [ShowProducer], [MadeSteps]). Each show lists its own steps in
## code, in the order they are made, and says what each is made from: an `if` for a step only some episodes have, a `for` for
## one made once each of something (a card, a beat, a video, a set), a list built in code for what it needs ([method
## TableEpisode.steps] and [method TableEpisode.needs], [method ActorFolder.steps], a card's `made_steps` and `made_needs`).
##
## A step made once each of something is named by its row's key with its last word `K` filled ([method filled]): `design:3`,
## `image:back:p1`. Its row is found back by [method row_of], its K by [method k_of].
##
## Test: tests/note/made_steps_unit.gd.


## The key of [param step]'s row in [param rows]: its own name, else its name with its last word `K`; "" for none.
static func row_of(step: String, rows: Dictionary) -> String:
	if rows.has(step):
		return step
	var at := step.rfind(":")
	var key := step.left(at) + ":K" if at > 0 else ""
	return key if rows.has(key) else ""


## The step's K: a number where it is one, else its word (a printing's key, a video's id).
static func k_of(step: String) -> Variant:
	var last := step.get_slice(":", step.get_slice_count(":") - 1)
	return int(last) if last.is_valid_int() else last


## Row [param key]'s step for [param k]: its last word `K` filled with it.
static func filled(key: String, k: Variant) -> String:
	return key.trim_suffix("K") + str(k)


## Row [param key]'s step for each of [param ks], in order.
static func each(key: String, ks: Array) -> Array:
	var out: Array = []
	for k: Variant in ks:
		out.append(filled(key, k))
	return out

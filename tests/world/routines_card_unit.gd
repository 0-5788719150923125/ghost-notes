extends "res://tests/unit_ok_case.gd"

## The Routines card's plain half ([RoutinesCard]): a number set is kept beside the episode's own and let go when it is put back,
## a run turned off does not run, another routine runs with its own numbers, and "+ Add" offers what each row can do and no more.

const FILE := {"distributions": [
	{"key": "streets", "label": "The streets", "layout": {"use": "lanes"}},
	{"key": "carts", "label": "Carts", "layout": {"use": "along", "of": "streets"}},
	{"key": "houses", "label": "Houses", "layout": {"use": "scatter"}}],
	"routines": [{"use": "street_traffic", "of": "carts"}, {"use": "great_bells"}]}


static func _run(tuned: Dictionary, use_of: String) -> Routines.Run:
	for r in Routines.runs_of(FILE, tuned):
		if r.key == use_of:
			return r
	return null


func _init() -> void:
	var carts := _run({}, "carts.street_traffic")
	_ok(carts != null and carts.on and RoutinesCard.fields_for(carts).has("speed"),
		"a run has its routine's numbers for its form")
	var tuned := RoutinesCard.tuned_with({}, carts, "speed", [3.0, 4.0])
	_ok(str(_run(tuned, carts.key).numbers["speed"]) == str([3.0, 4.0]), "a number set is the one it runs by")
	_ok(RoutinesCard.tuned_with(tuned, carts, "speed", carts.laid["speed"]).is_empty(),
		"put back as the episode has it, nothing is kept")
	tuned = RoutinesCard.tuned_with({}, carts, "on", false)
	_ok(not _run(tuned, carts.key).on and RoutinesCard.line_of(_run(tuned, carts.key), FILE).ends_with("off"),
		"turned off, it is off and says so")
	_ok(RoutinesCard.tuned_with(tuned, carts, "on", true).is_empty(), "turned on again, nothing is kept")
	tuned = RoutinesCard.tuned_with(RoutinesCard.tuned_with({}, carts, "speed", [3.0, 4.0]), carts, "use", "people_about")
	_ok(_run(tuned, carts.key).use == "people_about" and str(_run(tuned, carts.key).numbers["speed"]) != str([3.0, 4.0]),
		"another routine runs with its own numbers")
	var keys := RoutinesCard.offered(FILE, {}).map(func(o: Dictionary) -> String: return String(o["key"]))
	_ok(keys.has("chapel_bell.1"), "a bell may be added to any place")
	_ok(not keys.has("houses.street_traffic"), "a row of standing houses is not offered traffic")
	_ok(not keys.has("carts.people_about"), "a row that travels already is not offered it again")
	var still := FILE.duplicate(true)
	(still["routines"] as Array).clear()
	var free := RoutinesCard.offered(still, {}).map(func(o: Dictionary) -> String: return String(o["key"]))
	_ok(free.has("carts.people_about"), "THE CONTROL: one that does not is")
	quit(0 if _fails == 0 else 1)

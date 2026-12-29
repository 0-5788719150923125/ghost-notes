extends "res://tests/unit_ok_case.gd"
## An episode's creatures (src/world/creatures.gd), a unit of tests/world/world_units_check.gd:
##
## - the plan's creatures are counted and told by their own keys, never its things of the place (control: a plan of things alone
##   has none);
## - a reply kept: each a creature agent wearing its thing, held to its bounds, names kept apart (control: one naming no creature
##   of the plan, and one of the plan left out, are each said);
## - what its writer is told of the values leaves out its body, and has the routines;
## - the creature role is offered by City, drawn by its small agents.


func _init() -> void:
	_told()
	_landed()
	_values()
	_offered()
	quit(0 if _fails == 0 else 1)


const ADDS := [{"thing": "member", "words": "A pod."}, {"thing": "creature", "words": "A school of silver fish."},
	{"thing": "member", "words": "A tower."}, {"thing": "creature", "words": "A ray gliding."}]


func _told() -> void:
	var said := Creatures.told(ADDS)
	_ok(Creatures.count(ADDS) == 2 and said.contains("`creature`: A school") and said.contains("`creature_2`: A ray")
		and not said.contains("pod"), "the plan's creatures counted and told by their keys:\n%s" % said)
	_ok(Creatures.count([ADDS[0], ADDS[2]]) == 0, "control: a plan of things alone has none")


func _landed() -> void:
	var kept := Creatures.landed(JSON.stringify({"agents": [
		{"thing": "creature", "name": "Fish", "many": 500, "length": 0.08, "visit": 4.0},
		{"thing": "creature_2", "name": "Fish", "speed": 0.5}]}), ADDS)
	var agents: Array = kept.get("agents", [])
	_ok(agents.size() == 2 and String(agents[0]["maker"]) == Creatures.KIND and String(agents[0]["body"]) == "creature"
		and int(agents[0]["many"]) == 200 and String(agents[0]["name"]) != String(agents[1]["name"]),
		"a reply kept as creature agents, held to their bounds, named apart: %s" % str(kept))
	_ok(String(DataPath.at(agents, [0, "thing"], "")) == "creature" and String(DataPath.at(agents, [1, "thing"], ""))
		== "creature_2",
		"each keeps which of the plan's it is, for a way it leads")
	var stray := Creatures.landed(JSON.stringify({"agents": [{"thing": "member", "name": "Pod"},
		{"thing": "creature", "name": "Fish"}]}), ADDS)
	_ok(String(stray.get("error", "")).contains("`member` is none of the creatures")
		and String(stray.get("error", "")).contains("`creature_2` is not flown"),
		"control: one naming no creature and one left out are said: %s" % str(stray))


func _values() -> void:
	var said := Creatures.told_values()
	_ok(not said.contains("`maker`") and not said.contains("`body`") and said.contains("`many`") and said.contains("`visit`"),
		"its writer is told the values, its body left out:\n%s" % said)


func _offered() -> void:
	var things: Array = DataPath.at(Format.part_settings("city", "set"), ["things"], [])
	_ok(things.any(func(t: Dictionary) -> bool:
		return String(t["key"]) == Creatures.ROLE and String(t.get("drawn_by", "")) == "small_agents")
		and PropMakes.ROLES.has(Creatures.ROLE), "City offers creatures, drawn by its small agents")

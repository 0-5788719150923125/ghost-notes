extends "res://tests/unit_ok_case.gd"
## A small agent designed from words (src/agent/agent_design.gd), a unit of tests/agent/agent_units_check.gd, on fixed templates:
##
## - the designer is told every template with its values, and each kind's values once;
## - an answer clones its template, takes only the values it gives (held to their bounds) and the body it names or describes
##   (control: a template that is none, a value no kind has and a body-wearing kind given no body are each said wrong).

const AMONG := [{"name": "Raptor", "line": "a bird of prey", "agent": {"maker": "raptor"}},
	{"name": "Creature", "line": "a living thing that wears a prop", "agent": {"maker": "creature"}},
	{"name": "Silver school", "line": "small silver fish", "agent": {"maker": "creature", "body": "silver fish", "many": 40}}]


func _init() -> void:
	_told()
	_answered()
	quit(0 if _fails == 0 else 1)


func _told() -> void:
	var p := AgentDesign.prompt("a giant squid", "Falling", AMONG)
	var said := String(p["prompt"])
	_ok(said.contains("WHAT IS ASKED FOR: a giant squid") and said.contains("Silver school - small silver fish")
		and said.contains("many: 40") and said.count("\nraptor:") == 1 and said.count("\ncreature:") == 1
		and said.contains("- once ("), "every template told with its values, each kind's values once:\n%s" % said)


func _answered() -> void:
	var got := AgentDesign.answer(JSON.stringify({"from": "Silver school", "name": "Giant squid", "line": "rises once",
		"values": {"many": 1, "length": 9.0, "once": 0.7, "beats": 99.0}, "new_body": "a giant squid, arms trailing"}), AMONG, 5)
	var spec: Dictionary = got.get("spec", {})
	var v := SmallAgent.values_of(spec)
	_ok(not got.has("faults") and String(spec.get("name", "")) == "Giant squid" and int(spec["seed"]) == 5
		and String(spec.get("from", "")) == "Silver school" and int(v["many"]) == 1 and is_equal_approx(float(v["once"]), 0.7)
		and float(v["beats"]) <= 12.0 and String(got.get("new_body", "")).contains("giant squid")
		and String(got.get("line", "")) == "rises once",
		"an answer clones its template, takes its values held to bounds and the body it describes: %s" % str(got))
	var kept := AgentDesign.answer(JSON.stringify({"from": "Silver school", "values": {"many": 12}}), AMONG, 5)
	_ok(not kept.has("faults") and String(SmallAgent.values_of(kept["spec"])["body"]) == "silver fish",
		"a clone keeps its template's body where it gives none: %s" % str(kept))
	var wrong := AgentDesign.answer(JSON.stringify({"from": "Kraken"}), AMONG, 5)
	_ok(String(wrong.get("faults", "")).contains("none of the templates"), "control: a template that is none is said wrong")
	var stray := AgentDesign.answer(JSON.stringify({"from": "Creature", "values": {"wingspan": 3}}), AMONG, 5)
	_ok(String(stray.get("faults", "")).contains("wingspan") and String(stray.get("faults", "")).contains("give `body`"),
		"control: a value no kind has, and a body-wearing kind given none, are said wrong: %s" % str(stray))

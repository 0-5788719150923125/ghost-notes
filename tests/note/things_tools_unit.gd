extends "res://tests/unit_ok_case.gd"

## things_tools_unit - the one toolset over a note's things ([ThingsTools]), on a store and a list of things made here, served
## beside a stand-in text's tools. No server, no agent.
##
##   a unit of tests/note/note_units_check.gd (`-- --only=things_tools_unit`)
##
## Its tools are listed after the text's, each with its words from rules/agents/things.yaml, and its instructions follow the
## text's. `things` lists each thing shown with the facets it carries, a thing the store sets among them; `describe` says each
## property of a thing's facets with its bounds and value - a flame's flicker for a candle, none for a lamp (the control) - and
## `set` sets values through the store's own operation, each a step of its history, a number past its bounds held to them and null
## as made. The controls: a thing not shown, a facet it does not carry, a property of none and a word for a number are refused and
## change nothing; a call to a tool neither has is answered as no tool; with no store every call is refused.


class Words:
	extends AgentToolset
	const RULES := "agents/tools"
	const TOOLS := {"read": {"writes": "nothing", "by": "_read"}}

	func instructions() -> String:
		return "TEXT."

	func call_tool(name: String, args: Dictionary) -> Dictionary:
		return answer(name, args)

	func _read() -> Dictionary:
		return {"text": "the words"}


func _init() -> void:
	_run()


func _run() -> void:
	var store := Things.new()
	store.set_value("radio", "heard", "loudness", 0.5)
	store.settle()
	var shown := [{"key": Things.NOTE, "name": Things.NOTE, "facets": {"bookends": {}}},
		{"key": "lamp", "name": "Desk lamp", "facets": {"light": {"key": "lamp"}}},
		{"key": "candle", "name": "Candle", "facets": {"light": {"key": "candle", "burns": true}}}]
	var tools := ThingsTools.beside(Words.new(), store, func() -> Array: return shown)
	Rules.missing.clear()
	var names := (tools.list_tools() as Array).map(func(t: Dictionary) -> String: return String(t["name"]))
	_ok(names == ["read", "things", "describe", "set"], "its tools are listed after the text's: %s" % str(names))
	var described := (tools.list_tools() as Array).filter(func(t: Dictionary) -> bool: return t["name"] == "set")
	_ok(not String(described[0]["description"]).is_empty() and Rules.missing.is_empty(),
		"each with its words from its rules file (%s)" % str(Rules.missing))
	_ok(tools.instructions().begins_with("TEXT. ") and tools.instructions().length() > 10, "its instructions follow the text's")
	_ok(String(tools.call_tool("read", {})["text"]) == "the words", "a call the text's tools answer reaches them")

	var listed := String(tools.call_tool("things", {})["text"])
	_ok(listed.contains("note: bookends") and listed.contains("lamp (Desk lamp): light") and listed.contains("radio: heard"),
		"things lists each thing shown with its facets, a thing the store sets among them:\n%s" % listed)
	var candle := String(tools.call_tool("describe", {"thing": "candle"})["text"])
	var lamp := String(tools.call_tool("describe", {"thing": "lamp"})["text"])
	_ok(candle.contains("light.strength") and candle.contains("light.flicker") and candle.contains("from 0")
		and candle.contains("as made"),
		"describe says each property with its bounds and value:\n%s" % candle)
	_ok(lamp.contains("light.strength") and not lamp.contains("light.flicker"), "the control: a lamp has no flicker")

	var got := tools.call_tool("set", {"thing": "lamp", "values": {"light.strength": 9.0}})
	_ok(not bool(got.get("error", false)) and is_equal_approx(float(store.value("lamp", "light", "strength")), 3.0)
		and store.steps().size() == 2, "set sets through the store, a step of its history, held to its bounds: %s" % got["text"])
	got = tools.call_tool("set", {"thing": "lamp", "values": {"light.strength": null}})
	_ok(store.value("lamp", "light", "strength") == null and String(got["text"]).contains("as made"), "null is as made")
	got = tools.call_tool("set", {"thing": Things.NOTE, "values": {"bookends.intro": 6.0}})
	_ok(float(store.value(Things.NOTE, "bookends", "intro")) == 6.0, "the note's own facet the same: %s" % got["text"])

	var before := store.capture()
	var steps := store.steps().size()
	var refused := [tools.call_tool("set", {"thing": "chair", "values": {"light.strength": 0.5}}),
		tools.call_tool("set", {"thing": "lamp", "values": {"heard.loudness": 0.5}}),
		tools.call_tool("set", {"thing": "lamp", "values": {"light.glow": 0.5}}),
		tools.call_tool("set", {"thing": "lamp", "values": {"light.flicker": 0.5}}),
		tools.call_tool("set", {"thing": "lamp", "values": {"light.strength": "bright"}}),
		tools.call_tool("describe", {"thing": "chair"})]
	_ok(refused.all(func(r: Dictionary) -> bool: return r.has("error") and not (r["error"] is bool and not bool(r["error"])))
		and store.capture() == before and store.steps().size() == steps,
		"the controls: a thing not shown, a facet it does not carry, a property of none, one its facet leaves out and a word for "
		+ "a number are refused and change nothing")
	_ok(bool(tools.call_tool("look", {}).get("error", false)), "the control: a tool neither has is answered as no tool")
	var closed := ThingsTools.beside(Words.new(), null, func() -> Array: return shown)
	_ok(closed.call_tool("things", {}).has("error"), "the control: with no store every call is refused")
	print("things_tools_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)

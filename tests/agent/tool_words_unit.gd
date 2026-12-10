extends "res://tests/unit_case.gd"

## tool_words_unit - a toolset's words read from its role's rules file ([AgentToolset], [Rules]), over a fixture toolset and
## fixture rules made in memory. No server, no agent.
##
##   a unit of tests/agent/agent_units_check.gd (`-- --only=tool_words_unit`)
##
## - A tool's description is its `tools` entry's blurb, and each argument's words land on the argument at their path, in a list's
##   items too, all filled from the toolset's words; a value in code takes a word whole as before; nothing is said missing.
## - A reply is its `replies` entry filled in, and the toolset's instructions its part.
## - A toolset given another role's rules file reads that one's words.
## - Controls: a row with no words there, and words for an argument the tool does not take, are each said in [member
##   Rules.missing]; a toolset naming no rules file takes no blurb from its rows, and its tool is said missing.

## Rules files made for the test, as they are written.
const BENCH := """# tools.look.label

Look

# tools.look.blurb

Look at one thing, up to {{most}} times.

# tools.look.args.name

its name

# tools.look.args.spots.at

where, {{most}} at most

# instructions

A bench for the test.

# replies.seen

Seen: {{name}}.

# replies.listed

Kept:
{{#each found}}
- {{name}}
{{/each}}
"""
const OTHER := "# tools.look.label\n\nLook\n\n# tools.look.blurb\n\nLook again.\n"
const STRAY := "# tools.look.label\n\nLook\n\n# tools.look.blurb\n\nb\n\n# tools.look.args.spots.nowhere\n\nx\n"

var _fails := 0


class Bench:
	extends AgentToolset
	const RULES := "fixture/bench"
	const TOOLS := {
		"look": {"args": {"name": {"type": "string"}, "spots": {"type": "array", "items": {"type": "object",
			"properties": {"at": {"type": "number", "maximum": "{most}"}}}}}, "required": ["name"], "writes": "nothing",
			"by": "_look"},
	}

	func _words() -> Dictionary:
		return {"most": 9}

	func _look(args: Dictionary) -> Dictionary:
		return {"text": reply("seen", {"name": String(args.get("name", ""))})}


## A toolset naming no rules file, whose row writes a blurb of its own.
class Written:
	extends AgentToolset
	const TOOLS := {
		"look": {"label": "Look", "blurb": "Look, up to {most} times.",
			"args": {"name": {"type": "string", "description": "its name"}}, "writes": "nothing", "by": "_look"},
	}

	func _words() -> Dictionary:
		return {"most": 3}

	func _look() -> Dictionary:
		return {}


func _init() -> void:
	for check: Callable in [_read, _replies, _another_role, _controls]:
		Rules.clear()
		Rules.hold("fixture/bench", BENCH)
		Rules.hold("fixture/other", OTHER)
		if not bool(check.call()):
			_ok(false, "%s stopped part way (a script error - see above)" % check.get_method())
	Rules.clear()
	print("tool_words_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _read() -> bool:
	var listed: Array = Bench.new().list_tools()
	_ok(listed.size() == 1, "one tool listed: %s" % str(listed))
	var d: Dictionary = listed[0]
	_ok(String(d["name"]) == "look" and String(d["description"]) == "Look at one thing, up to 9 times.",
		"the description is the rules' blurb, filled: %s" % str(d))
	var props: Dictionary = (d["inputSchema"] as Dictionary)["properties"]
	_ok(String((props["name"] as Dictionary).get("description", "")) == "its name",
		"an argument's words: %s" % str(props["name"]))
	var at: Dictionary = ((props["spots"] as Dictionary)["items"] as Dictionary)["properties"]["at"]
	_ok(String(at.get("description", "")) == "where, 9 at most" and at.get("maximum") is int and int(at["maximum"]) == 9,
		"words at a path through a list's items, and a value in code taken whole: %s" % str(at))
	_ok((d["inputSchema"] as Dictionary)["required"] == ["name"], "what it requires is the row's")
	_ok(not (Bench.TOOLS["look"]["args"]["spots"]["items"]["properties"]["at"] as Dictionary).has("description"),
		"the row itself is left as it is written")
	_ok(Rules.missing.is_empty(), "nothing missing, yet said: %s" % str(Rules.missing))
	return true


func _replies() -> bool:
	var b := Bench.new()
	_ok(String(b.answer("look", {"name": "a cup"}).get("text", "")) == "Seen: a cup.", "a reply is its entry, filled")
	_ok(b.reply("listed", {"found": [{"name": "a"}, {"name": "b"}]}) == "Kept:\n- a\n- b", "a reply of items, a list walked")
	_ok(b.say("instructions") == "A bench for the test.", "its instructions are its part")
	_ok(Rules.missing.is_empty(), "nothing missing, yet said: %s" % str(Rules.missing))
	b.reply("nobody")
	_ok(Rules.missing.size() == 1 and Rules.missing[0].contains("replies.nobody"), "a reply not written is said: %s"
		% str(Rules.missing))
	return true


func _another_role() -> bool:
	var b := Bench.new()
	b.rules = "fixture/other"
	var d: Dictionary = b.list_tools()[0]
	_ok(String(d["description"]) == "Look again.", "a toolset given another role's file reads its words: %s" % str(d))
	_ok(Rules.missing.is_empty(), "nothing missing, yet said: %s" % str(Rules.missing))
	return true


func _controls() -> bool:
	Rules.hold("fixture/bare", "")
	var b := Bench.new()
	b.rules = "fixture/bare"
	b.list_tools()
	_ok(Rules.missing.size() == 1 and Rules.missing[0].contains("tools.look"), "the control: a row with no words is said: %s"
		% str(Rules.missing))
	Rules.missing.clear()
	Rules.hold("fixture/stray", STRAY)
	b.rules = "fixture/stray"
	b.list_tools()
	_ok(Rules.missing.size() == 1 and Rules.missing[0].contains("spots.nowhere"),
		"the control: words for an argument it does not take are said: %s" % str(Rules.missing))
	Rules.missing.clear()
	var d: Dictionary = Written.new().list_tools()[0]
	_ok(String(d["description"]).is_empty() and Array(Rules.missing).any(func(m: String) -> bool: return m.contains("tools.look")),
		"the control: a toolset naming no rules file takes no blurb from its rows, and is said missing: %s %s"
		% [str(d), str(Rules.missing)])
	return true

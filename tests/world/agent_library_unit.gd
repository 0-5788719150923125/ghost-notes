extends "res://tests/unit_ok_case.gd"
## The Dex's small agents (src/world/agent_library.gd), a unit of tests/world/cities_units_check.gd, on a library of its own
## ([member Library.root]):
##
## - every shipped kind is a template, and an agent kept is one more, read back as it was kept with what it was cloned from
##   (control: one never kept is none);
## - kept again under its name it is the newest of it, one entry;
## - a clone is the template's values and body with a number of its own, saying what it came from (control: a name no template
##   has clones nothing).
##
## Group: cities


func _init() -> void:
	var was := Library.root
	Library.root = "user://agent_library_unit"
	Files.remove_tree(Library.root)
	_templates()
	_clone()
	Files.remove_tree(Library.root)
	Library.root = was
	quit(0 if _fails == 0 else 1)


func _templates() -> void:
	var shipped := AgentLibrary.baselines()
	_ok(shipped.size() == SmallAgent.kinds().size(), "every shipped kind is a template (%d)" % shipped.size())
	var squid := SmallAgent.clean({"name": "Giant squid", "maker": "creature", "seed": 4, "body": "giant squid", "once": 0.6,
		"from": "Creature"})
	_ok(AgentLibrary.keep(squid, "a giant squid that rises once").is_empty(), "an agent kept")
	var all := AgentLibrary.baselines()
	var kept: Array = all.filter(func(b: Dictionary) -> bool: return String(b["name"]) == "Giant squid")
	_ok(all.size() == shipped.size() + 1 and kept.size() == 1
		and String((kept[0] as Dictionary)["line"]) == "a giant squid that rises once"
		and String(AgentLibrary.shelf.find("Giant squid").get("from", "")) == "Creature"
		and String(((kept[0] as Dictionary)["agent"] as Dictionary).get("body", "")) == "giant squid"
		and not ((kept[0] as Dictionary)["agent"] as Dictionary).has("seed"),
		"kept, it is a template too, as it was kept and what it came from, never its number: %s" % str(kept))
	_ok(AgentLibrary.shelf.find("Kraken").is_empty(), "control: one never kept is none")
	AgentLibrary.keep(SmallAgent.with_value(squid, "once", 0.2))
	_ok(AgentLibrary.baselines().size() == shipped.size() + 1
		and is_equal_approx(float((AgentLibrary.shelf.find("Giant squid")["agent"] as Dictionary)["once"]), 0.2),
		"kept again under its name, it is the newest of it")


func _clone() -> void:
	var c := AgentLibrary.clone("giant squid", 77)
	_ok(int(c.get("seed", 0)) == 77 and String(c.get("from", "")) == "Giant squid"
		and String(SmallAgent.values_of(c)["body"]) == "giant squid" and SmallAgent.kind_key(c) == "creature"
		and String(c["name"]) == "Giant squid",
		"a clone is the template's values and body with a number of its own, saying what it came from: %s" % str(c))
	_ok(AgentLibrary.clone("Kraken", 1).is_empty(), "control: a name no template has clones nothing")

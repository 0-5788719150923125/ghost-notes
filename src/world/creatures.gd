extends RefCounted
class_name Creatures

## Creatures - what lives and moves about an episode's place: the plan's `adds` in the role `creature` ([PropMakes], each designed
## as any thing is) flown as the note's small agents are ([SmallAgent], the kind `creature`, [PropBody]): alone or many
## together, through the routines, never laid out with the place. Their step writes `creatures.json` (`{agents: [...]}`, each
## an agent's spec naming its `thing`) after the plan ([method landed], rules/table/creatures.md); [SmallAgentsPart] flies them
## beside the note's own, and the Agents card lists them among the note's small agents while the episode is open, each changed
## by a hand kept back here ([method of], [method keep]; [constant SmallAgent.KEPT_EPISODE]).
##
## Test: tests/world/creatures_unit.gd.

## The role a creature plays among the plan's things.
const ROLE := "creature"
## The kind of small agent each is.
const KIND := "creature"
## The episode's file.
const FILE := "creatures.json"


## How many creatures the plan's [param adds] list.
static func count(adds: Variant) -> int:
	return PropMakes.members_of(adds if adds is Array else [], ROLE).size()


## The creatures of the plan's [param adds] as their writer is told them, a line each: its key and the plan's words.
static func told(adds: Variant) -> String:
	return DistributedPart.members_told(adds, ROLE)


## The values a creature may set, as its writer is told them: a line each, its key, what it is and its bounds.
static func told_values() -> String:
	var lines := PackedStringArray()
	for row: Dictionary in SmallAgent.told_rows({"maker": KIND}):
		if String(row["key"]) in ["maker", "body"]:
			continue
		lines.append("- `%s` %s: %s%s" % [row["key"], row["label"], row["blurb"],
			(" (%s)" % row["bounds"]) if not String(row.get("bounds", "")).is_empty() else ""])
	return "\n".join(lines)


## The creatures a writer's [param reply] gives for the plan's [param adds] (`{agents: [{thing, name, <values>}]}`): kept as
## `{agents}`, each an agent of [constant KIND] made safe ([method SmallAgent.clean]) - or `{error}` (rules/table/creatures.md
## `wrong`) naming a creature the plan has none of, or one of the plan's left out.
static func landed(reply: String, adds: Variant) -> Dictionary:
	var got: Variant = WrittenJson.read(reply)
	if not got is Dictionary or not (got as Dictionary).get("agents") is Array:
		return {"error": Rules.say("table/creatures.wrong", {"problems": "- the reply is no JSON object with `agents`"})}
	var keys := PackedStringArray()
	for m: Dictionary in PropMakes.members_of(adds if adds is Array else [], ROLE):
		keys.append(String(m["key"]))
	var wrong := PackedStringArray()
	var out: Array = []
	var named := {}
	for a: Variant in (got as Dictionary)["agents"]:
		if not a is Dictionary:
			continue
		var d: Dictionary = (a as Dictionary).duplicate()
		var thing := String(d.get("thing", ""))
		if not keys.has(thing):
			wrong.append("- `%s` is none of the creatures (one of %s)" % [thing, ", ".join(keys)])
			continue
		d["maker"] = KIND
		# (it wears the make playing that creature: by its key until it is designed, by its name in the Dex after, [method of])
		d["body"] = thing
		var spec := SmallAgent.clean(d)
		spec["name"] = SmallAgent.free_name(out, String(spec["name"]))
		out.append(spec)
		named[thing] = true
	for k in keys:
		if not named.has(k):
			wrong.append("- `%s` is not flown: write it" % k)
	if out.size() > SmallAgent.MOST:
		wrong.append("- %d creatures; write at most %d" % [out.size(), SmallAgent.MOST])
	if not wrong.is_empty():
		return {"error": Rules.say("table/creatures.wrong", {"problems": "\n".join(wrong)})}
	return {"agents": out}


## The agents kept in episode folder [param dir], each made safe, whatever a hand has made of it since; one that wears a thing
## of the plan by its key wears the prop in the Dex playing it, by name, once it is designed. None where it keeps none.
static func of(dir: String) -> Array:
	if dir.is_empty():
		return []
	var got: Variant = Files.json(dir.path_join(FILE))
	var own: Variant = Files.json(dir.path_join(EpisodeOwn.FILE))
	var makes: Variant = DataPath.record(DataPath.record(own).get("rows")).get("set.makes")
	var out: Array = []
	for a: Variant in (got as Dictionary).get("agents", []) if got is Dictionary \
			and (got as Dictionary).get("agents") is Array else []:
		var spec := SmallAgent.clean(a)
		var choice := make_of(String(spec.get("body", "")), dir, makes if makes is Dictionary else {})
		if not String(choice.get("kept", "")).is_empty():
			spec["body"] = String(choice["kept"])
		out.append(spec)
	return out


## The make playing [param body] where it is the key of a thing the plan in [param dir] has (a creature's, `creature_2`, or a
## thing of the place's, `member_5`), among the set's [param makes]; {} where it is none (a Dex prop's name).
static func make_of(body: String, dir: String, makes: Dictionary) -> Dictionary:
	var role := ROLE if body.begins_with(ROLE) else "member" if body.begins_with("member") else ""
	if role.is_empty() or dir.is_empty():
		return {}
	var got: Variant = Files.json(dir.path_join("plan.json"))
	var adds: Array = (got as Dictionary).get("adds", []) if got is Dictionary and (got as Dictionary).get("adds") is Array \
		else []
	if not PropMakes.members_of(adds, role).any(func(m: Dictionary) -> bool: return String(m["key"]) == body):
		return {}
	return PropMakes.make_for(body, makes, adds, role)


## [param list] kept as the creatures of episode folder [param dir]: what a hand changed on the Agents card. "" where it is
## written, else why not.
static func keep(dir: String, list: Array) -> String:
	if dir.is_empty():
		return "no episode is open"
	var out: Array = []
	for a: Dictionary in SmallAgent.clean_list(list):
		a.erase("kept")
		a.erase("only")
		out.append(a)
	return Files.write_json(dir.path_join(FILE), {"agents": out})

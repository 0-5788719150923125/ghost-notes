extends AgentToolset
class_name ThingsTools

## ThingsTools - the one toolset over a note's things ([Things]; next/small_core.md, "Agent tools: the card's operations"): the
## things the note shows and the facets each carries ([member shown]), a thing described - each property of its facets with its
## type, its bounds and its value now ([Facets], [Types]) - and its values set through the operation a card's control sets them
## by ([method Things.set_field]), each a step of the store's history that Ctrl+Z takes back. An agent and a person change a thing
## through the same code. Served beside the tools of the text an agent works on ([member text]); what it reads of them and their
## answers is rules/agents/things.yaml's.
##
## Test: tests/note/things_tools_unit.gd.

const RULES := "agents/things"
const TOOLS := {
	"things": {"writes": "nothing", "by": "_things"},
	"describe": {"args": {"thing": {"type": "string"}}, "required": ["thing"], "writes": "nothing", "by": "_describe"},
	"set": {"args": {"thing": {"type": "string"}, "values": {"type": "object"}}, "required": ["thing", "values"],
		"writes": "things", "by": "_set_values"},
}

## The store a thing's values are kept in.
var store: Things = null
## The things the note shows: `() -> Array` of `{key, name, facets: {facet: has}}` - `key` the name the store keeps it by, `name`
## what a person reads it as, and for each facet it carries what it says it has (a flame's `burns`, [method Facets.fields]).
var shown: Callable = Callable()
## The tools listed before these, answering every call these do not (the text's own, [TextTools]); null for none.
var text: Object = null


## The one toolset over [param things] and the things [param listed] (as [member shown]), beside [param tools].
static func beside(tools: Object, things: Things, listed: Callable) -> ThingsTools:
	var t := ThingsTools.new()
	t.text = tools
	t.store = things
	t.shown = listed
	return t


func instructions() -> String:
	var own := say("instructions")
	return own if text == null or not text.has_method("instructions") else String(text.call("instructions")) + " " + own


## Every operation answers at once: a caller need not await it.
func call_tool(name: String, args: Dictionary) -> Dictionary:
	return answer(name, args)


func _beside_tools() -> Object:
	return text


func _refuse(_name: String) -> Dictionary:
	return {"error": reply("closed")} if store == null else {}


## The things the note shows, by key: `{name, facets: {facet: has}}` - the store's own (the note's, a thing it sets) among them.
func _listed() -> Dictionary:
	var out := {}
	for t: Variant in (shown.call() if shown.is_valid() else []):
		var d: Dictionary = t
		var e: Dictionary = out.get_or_add(String(d["key"]), {"name": String(d.get("name", d["key"])), "facets": {}})
		(e["facets"] as Dictionary).merge(d.get("facets", {}) as Dictionary)
	var kept := store.capture()
	for k: String in kept:
		var e: Dictionary = out.get_or_add(k, {"name": k, "facets": {}})
		for f: String in kept[k]:
			if not (e["facets"] as Dictionary).has(f):
				e["facets"][f] = {}
	return out


func _things() -> Dictionary:
	var lines := PackedStringArray()
	var all := _listed()
	for k: String in all:
		lines.append(reply("thing", {"key": k, "name": all[k]["name"], "named": all[k]["name"] != k,
			"facets": ", ".join(PackedStringArray((all[k]["facets"] as Dictionary).keys()))}))
	return {"text": reply("things", {"list": "\n".join(lines)}) if not lines.is_empty() else reply("no_things")}


func _describe(args: Dictionary) -> Dictionary:
	var k := String(args.get("thing", ""))
	var all := _listed()
	if not all.has(k):
		return {"error": reply("no_thing", {"thing": k, "things": ", ".join(PackedStringArray(all.keys()))})}
	var lines := PackedStringArray()
	for f: String in all[k]["facets"]:
		var fields := Facets.fields(f, all[k]["facets"][f] as Dictionary)
		for key: String in fields:
			var r := Types.resolve(fields[key])
			var p := key.get_slice(".", 1)
			var options := PackedStringArray((r.get("options", []) as Array).map(func(o: Variant) -> String: return str(o)))
			lines.append(reply("property", {"key": key, "label": String(r.get("label", key)),
				"value": JSON.stringify(store.value_or_made(k, f, p)), "set": store.value(k, f, p) != null,
				"control": String(r.get("control", "")), "bounded": r.has("min") and r.has("max"), "min": r.get("min"),
				"max": r.get("max"), "options": ", ".join(options), "blurb": String(r.get("blurb", ""))}))
	return {"text": reply("described", {"name": all[k]["name"], "properties": "\n".join(lines)})}


func _set_values(args: Dictionary) -> Dictionary:
	var k := String(args.get("thing", ""))
	var all := _listed()
	if not all.has(k):
		return {"error": reply("no_thing", {"thing": k, "things": ", ".join(PackedStringArray(all.keys()))})}
	var values: Dictionary = args.get("values", {}) if args.get("values") is Dictionary else {}
	var lines := PackedStringArray()
	var refused := 0
	for key: Variant in values:
		var f := String(key).get_slice(".", 0)
		var why := "" if (all[k]["facets"] as Dictionary).has(f) else reply("not_carried", {"facet": f})
		if why.is_empty() and not Facets.fields(f, all[k]["facets"][f] as Dictionary).has(String(key)):
			why = reply("no_property", {"key": key})
		if why.is_empty():
			why = store.set_field(k, String(key), values[key])
		var p := String(key).get_slice(".", 1)
		if why.is_empty():
			lines.append(reply("was_set", {"key": key, "value": JSON.stringify(store.value_or_made(k, f, p)),
				"made": store.value(k, f, p) == null}))
		else:
			refused += 1
			lines.append(reply("refused", {"key": key, "why": why}))
	if lines.is_empty():
		return {"error": reply("nothing_set")}
	return {"text": "\n".join(lines), "error": refused == values.size()}

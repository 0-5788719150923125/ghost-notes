extends RefCounted
class_name AgentLibrary

## AgentLibrary - every small agent made, kept in the Dex for every note ([Library] shelf [constant SHELF], shown by
## [AgentsShelf]): a file each, `{name, line, from, agent}` - what it is called, a line saying what it is, the agent it was cloned
## from and the agent itself (its values and its body, [SmallAgent], none of where it flies or for which episode). ONE NAME, ONE
## AGENT: one kept again under its name is the newest of it.
##
## A NEW AGENT STARTS FROM ONE THERE IS ([method baselines], [method clone]): the shipped kinds of data/small_agents/ - a serpent,
## a raptor, a flock, a creature - and every agent kept since, so whoever makes one deviates from the nearest rather than
## starting from nothing.
##
## Test: tests/world/agent_library_unit.gd.

const SHELF := "agents"

static var shelf := Library.new(SHELF, _read)


static func _read(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary) or String((d as Dictionary).get("name", "")).strip_edges().is_empty() \
			or not (d as Dictionary).get("agent") is Dictionary:
		return {}
	return {"name": String(d["name"]), "line": String((d as Dictionary).get("line", "")),
		"from": String((d as Dictionary).get("from", "")), "agent": d["agent"]}


## Agent [param spec] kept under its name, what it was cloned from with it ([member SmallAgent] `from`) and [param line] saying
## what it is (its own line where none): "" kept (or kept already as it is), else why not.
static func keep(spec: Dictionary, line := "") -> String:
	if not Library.writable():
		return "this session cannot write the library"
	var safe := SmallAgent.clean(spec)
	var agent := SmallAgent.set_of(safe)
	agent["maker"] = SmallAgent.kind_key(safe)
	var name := String(safe["name"])
	if shelf.find(name, false).get("agent") == agent:
		return ""
	return shelf.write(name, {"name": name, "line": line if not line.is_empty() else SmallAgent.line_of(safe),
		"from": String(spec.get("from", "")),
		"agent": agent})


## What a new agent may be cloned from, `{name, line, agent}` each: the shipped kinds, named as their kind is, then every agent
## kept.
static func baselines() -> Array:
	var out: Array = []
	for k: String in SmallAgent.kinds():
		var row := SmallAgent.kind(k)
		out.append({"name": String(row["label"]), "line": String(row["blurb"]), "agent": {"maker": k}})
	for e: Dictionary in shelf.entries():
		out.append({"name": String(e["name"]), "line": String(e["line"]), "agent": e["agent"]})
	return out


## A new agent cloned from the one [param name] names among [param among] ([method baselines]): its name, its values and its
## body, a number of its own ([param seed]) and a `from` saying which; {} where none is so named.
static func clone(name: String, seed: int, among: Array = []) -> Dictionary:
	for b: Dictionary in among if not among.is_empty() else baselines():
		if String(b["name"]).to_lower() == name.strip_edges().to_lower():
			var spec := SmallAgent.clean((b["agent"] as Dictionary).merged({"seed": seed, "name": b["name"]}, true))
			spec["from"] = String(b["name"])
			return spec
	return {}

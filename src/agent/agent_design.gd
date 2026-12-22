extends RefCounted
class_name AgentDesign

## AgentDesign - a new small agent made from a person's words by a designer (rules/agents/agent_design.md; the Dex's "New
## agent…", [AgentsShelf]). The designer is shown every template it may clone ([method AgentLibrary.baselines]: the shipped
## kinds and every agent the Dex keeps, each with its values) and answers the one it clones with only the values that differ,
## so no agent starts from nothing. A kind that wears a prop (`body`) is given a Dex prop by name, or one described and designed
## for it as a creature ([RoleDesign], role `creature`). An answer read wrong is told what and asked once more ([constant
## TRIES]); what it makes is kept in the Dex ([method AgentLibrary.keep]).
##
## Test: tests/agent/agent_design_unit.gd.

## How many times the designer is asked before what it got wrong is the answer.
const TRIES := 2
## The most Dex props it is shown for a body.
const PROPS_MOST := 10
const RULES := "agents/agent_design"


## What the designer is told for [param asked] in [param show], cloning one of [param among] ([method AgentLibrary.baselines]),
## its last answer having got [param faults] wrong: `{system, prompt}`.
static func prompt(asked: String, show: String, among: Array, faults := "") -> Dictionary:
	var templates: Array = []
	var kinds := {}
	for b: Dictionary in among:
		var spec := SmallAgent.clean((b["agent"] as Dictionary).merged({"name": b["name"]}, true))
		templates.append({"name": String(b["name"]), "line": String(b["line"]), "text": SmallAgent.text_of(spec)})
		var k := SmallAgent.kind_key(spec)
		if not kinds.has(k):
			kinds[k] = "\n".join(PackedStringArray(SmallAgent.told_rows(spec).map(func(r: Dictionary) -> String:
				return "- %s (%s, %s): %s" % [r["key"], r["label"], r["bounds"], r["blurb"]])))
	var props: Array = ThingLibrary.search(asked, PROPS_MOST).map(func(e: Dictionary) -> Dictionary:
		return {"name": String(e["name"]), "line": String(e.get("line", ""))})
	var vars := {"asked": asked.strip_edges(), "show": show, "templates": templates,
		"kinds": kinds.keys().map(func(k: String) -> Dictionary: return {"key": k, "text": kinds[k]}),
		"props": props, "has_props": not props.is_empty(), "wrong": not faults.is_empty(), "faults": faults}
	return {"system": Rules.say(RULES + ".system", vars), "prompt": Rules.say(RULES + ".prompt", vars)}


## The designer's answer [param text] read as an agent cloned from one of [param among], numbered [param seed]: `{spec, line}` -
## with `new_body` where a body is to be designed from those words - or `{faults}`, what it got wrong a line each. Pure.
static func answer(text: String, among: Array, seed: int) -> Dictionary:
	var got: Variant = WrittenJson.read(text)
	if not (got is Dictionary):
		return {"faults": "- the answer is not one JSON object"}
	var d: Dictionary = got
	var from := String(d.get("from", "")) if d.get("from") is String else ""
	var spec := AgentLibrary.clone(from, seed, among)
	if spec.is_empty():
		return {"faults": "- \"%s\" is none of the templates" % from}
	var faults := PackedStringArray()
	var lines := PackedStringArray()
	if d.get("name") is String and not String(d["name"]).strip_edges().is_empty():
		lines.append("name: " + String(d["name"]).strip_edges())
	var values: Dictionary = d["values"] if d.get("values") is Dictionary else {}
	for k: Variant in values:
		if String(k) in ["body", "maker", "name"]:
			continue
		lines.append("%s: %s" % [String(k), str(values[k])])
	var read := SmallAgent.read_text(spec, "\n".join(lines))
	spec = SmallAgent.clean(read["spec"])
	spec["from"] = from
	for f: String in String(read["faults"]).split("\n", false):
		if not f.contains("held to its bounds"):
			faults.append("- " + f)
	var out := {"spec": spec, "line": String(d.get("line", "")).strip_edges() if d.get("line") is String else ""}
	if SmallAgent.fields(SmallAgent.kind_key(spec)).has("body"):
		var body := String(d.get("body", "")).strip_edges() if d.get("body") is String else ""
		var new_body := String(d.get("new_body", "")).strip_edges() if d.get("new_body") is String else ""
		if not body.is_empty():
			var e := ThingLibrary.read(body)
			if e.is_empty():
				faults.append("- no prop called \"%s\" is in the Dex" % body)
			else:
				out["spec"] = SmallAgent.with_value(spec, "body", String(e["name"]))
		elif not new_body.is_empty():
			out["new_body"] = new_body
		elif String(SmallAgent.values_of(spec).get("body", "")).is_empty():
			faults.append("- it wears a prop: give `body` (a Dex prop's name) or `new_body` (one to design)")
	if not faults.is_empty():
		return {"faults": "\n".join(faults)}
	return out


## An agent designed from [param asked] for [param show] by [param pick] (`{agent, model, effort}`) and kept in the Dex: `{name,
## spec}` or `{error}`. [param key] names it in [member Designing.running]; [param told] hears what it is doing.
static func design(key: String, asked: String, show: String, pick: Dictionary, told := Callable()) -> Dictionary:
	if Designing.running.has(key):
		return {"error": "it is being designed already"}
	if not Library.writable():
		return {"error": "this session is read-only"}
	Designing.running[key] = {"line": "designing it", "job": ""}
	var say := func(line: String) -> void:
		if Designing.running.has(key):
			(Designing.running[key] as Dictionary)["line"] = line
		if told.is_valid():
			told.call(line)
	var among := AgentLibrary.baselines()
	var seed := Roll.fresh()
	var faults := ""
	var got := {}
	for attempt in TRIES:
		var dir := ProjectSettings.globalize_path(Library.root.path_join("jobs").path_join("agent_%d_%d"
			% [int(Time.get_unix_time_from_system()), randi() % 100000]))
		var res := await AgentJobs.run("agent design|" + key, {"kind": "text", "backend": String(pick.get("agent", "claude")),
			"tier": "best", "role": "designer", "dir": dir, "label": "agent design", "model": String(pick.get("model", "")),
			"effort": String(pick.get("effort", ""))}.merged(prompt(asked, show, among, faults), true), null,
			func(line: String, id: String) -> void:
				Designing.running[key] = {"line": line, "job": id}
				if told.is_valid():
					told.call(line))
		if not Designing.running.has(key):
			return {"error": "stopped"}
		if not bool(res.get("ok", false)):
			Designing.running.erase(key)
			return {"error": String(res.get("error", "the designer did not answer"))}
		got = answer(String(res.get("text", "")), among, seed)
		if not got.has("faults"):
			break
		faults = String(got["faults"])
		say.call("asked again: it got something wrong")
	if got.has("faults"):
		Designing.running.erase(key)
		return {"error": "the designer's answer was wrong:\n" + String(got["faults"])}
	var spec: Dictionary = got["spec"]
	if got.has("new_body"):
		say.call("designing its body")
		Designing.running.erase(key)
		var made := await RoleDesign.design(key + " body", Creatures.ROLE, show, pick, [], {},
			Designing.role_row(Creatures.ROLE, String(got["new_body"])))
		if not made.has("name"):
			return {"error": String(made.get("error", "its body could not be designed"))}
		spec = SmallAgent.with_value(spec, "body", String(made["name"]))
	Designing.running.erase(key)
	var err := AgentLibrary.keep(spec, String(got["line"]))
	return {"error": err} if not err.is_empty() else {"name": String(spec["name"]), "spec": spec}


## The design running under [param key] given up.
static func stop(key: String) -> void:
	RoleDesign.stop(key)
	RoleDesign.stop(key + " body")

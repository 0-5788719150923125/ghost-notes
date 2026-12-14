extends RefCounted
class_name AgentToolset

## AgentToolset - the tools an agent calls while it works, declared as rows and served from them ([AgentTools]): a toolset extends
## it with a `const TOOLS` and the methods its rows name, and this answers the agent's list and its calls. What an operation does
## stays in its method; only the declaration and the dispatch are here.
##
## A row is keyed by the tool's name and holds only code: `args` (its input schema's properties: types, never words) and
## `required` where any are, `writes` (what it changes, a [constant WRITES] key; one a card sets too `binds` the operation the
## card's control calls, which the row's method calls too - docs.py's tool-and-card parity) and `by` (the
## method that answers it, given the call's arguments where it takes any, returning `{text, images, error}` and awaited where it
## waits). A row may add `when` (a method saying whether it is offered now: one not offered is not listed, and a call to it is
## answered as no tool) and `tool` (the name the agent sees, where two rows offer one name under two conditions).
##
## EVERY WORD AN AGENT READS OF IT IS IN ITS ROLE'S RULES FILE, named by `const RULES` ("table/diorama": rules/table/diorama.md,
## [Rules]), or by [member rules] for a toolset serving another role: under `tools`, each row's `label`, `blurb` (the
## description the agent reads) and `args` (each argument's words, by its path: `places.thing`); under `replies`, what its methods
## answer ([method reply]), and any other part it is told ([method say]: `instructions`). A row with no words there, or words for
## an argument it does not take, is said in [member Rules.missing]. What every toolset says alike (a call to a tool it does not
## offer) is the shared words' ([method shared]).
##
## Values a constant cannot hold are filled from [method _words]: `{key}` in a row's string is the word, and a value that is only
## `{key}` takes the word whole (a number, a list); the rules file's words take them as `{{key}}`. A toolset beside it ([method
## _beside_tools]: the text's own tools under a designer's) is listed first and answers every call no row of this one does.
##
## A call waits for the one in hand where [method _one_at_a_time] says so, may be turned away whole by [method _refuse], and is
## answered by [method _call] (the row's method, unless a toolset runs it elsewhere). A toolset whose every operation answers
## at once serves `call_tool` with [method answer], so a caller need not await it.
##
## WHAT EVERY ROLE'S RUN DOES ALIKE IS HERE, its rules file's words where it writes them: what the agent is told of its tools (its
## `instructions`), the tools closed ([method release], a call after answered with its `closed` reply), a tool it does not offer
## (its `no_tool` reply, else the shared words), the job's folder begun clean ([method begin_run]), the pictures it has looked at
## against the most it may ([method looks_spent], [method look_taken]) and its work handed in ([method hand_in], after which a
## toolset that says [member closes_on_hand_in] is closed). A toolset keeps only what its role does.

## The rules file of the words every toolset shares ([method shared]): the text's own tools' ([TextTools]), what a toolset answers
## a tool it does not offer ([method _no_tool]), and what the tool server answers in a toolset's place ([AgentTools]).
const SHARED := "agents/tools"
## What a run submits, and the log of its calls, in its folder ([method clear_run]).
const SUBMISSION := "submitted.json"
const CALLS := "tools.jsonl"
## What an operation may change, the `writes` of every row.
const WRITES := {
	"nothing": {"label": "Nothing",
		"blurb": "It reads or looks: nothing is kept but what the agent is told (a look counted, its picture beside the job)."},
	"draft": {"label": "The draft",
		"blurb": "The work in hand, held by the toolset (or kept as a draft beside what it works on) until it is handed in."},
	"job": {"label": "The job's folder",
		"blurb": "What is handed in, written beside the job's prompt and reply for its step to land."},
	"episode": {"label": "The episode", "blurb": "One of the episode's own files, written as the call is answered."},
	"scene": {"label": "The scene", "blurb": "What happens at the table, in the order it is called: the scene's script and its sheets, which nothing takes back."},
	"text": {"label": "The text", "blurb": "The text the author and the agent work on, changed where the author sees it."},
	"note": {"label": "The note", "blurb": "What the note keeps in its folder, handed to a playing show at once."},
	"things": {"label": "The note's things",
		"blurb": "A value of one of the note's things, set as a card's control sets it: a step Ctrl+Z takes back.",
		"binds": "set_field"},
	"library": {"label": "The library", "blurb": "A thing kept on one of the library's shelves, where every show finds it."},
}

## The rules file its words are read from, for a toolset serving a role other than its script's `RULES` names ([method
## rules_file]).
var rules := ""
## What is being designed, just before it is rendered for the agent to look at: `func(draft: Dictionary)`, so the view showing
## it shows the agent's draft as it works ([method DesignChat.show_draft]); unset, nothing is told.
var drafted: Callable
## A call is in hand: a toolset served one call at a time waits for it.
var _busy := false
## The tools are closed: a call after is turned away ([method _refuse]).
var _released := false
## How many pictures it has looked at ([method looks_used]).
var _looks := 0
var _rows_held: Variant = null
## The folder its job is kept in: its prompt, its reply, its log of calls, what it hands in.
var dir := ""
## Its work is handed in ([method hand_in]).
var submitted := false
## Whether handing in closes the tools.
var closes_on_hand_in := false


## Every tool offered now, as MCP descriptors: name, description, inputSchema.
func list_tools() -> Array:
	var out: Array = []
	var beside := _beside_tools()
	if beside != null:
		out.append_array(beside.call("list_tools"))
	var words := _words()
	var rows := rows_of()
	for key: Variant in rows:
		if _offered(rows[key]):
			out.append(AgentToolset.descriptor(String(key), rows[key], words, rules_file()))
	return out


## The call answered: waited for, turned away, or the row's method's answer.
func call_tool(name: String, args: Dictionary) -> Dictionary:
	if _one_at_a_time():
		while _busy and not _released:
			await (Engine.get_main_loop() as SceneTree).process_frame
	var no := _refuse(name)
	if not no.is_empty():
		return no
	_busy = true
	var got: Dictionary = await _call(name, args)
	_busy = false
	_answered()
	return got


## The call answered at once - `call_tool` for a toolset none of whose operations waits.
func answer(name: String, args: Dictionary) -> Dictionary:
	var no := _refuse(name)
	if not no.is_empty():
		return no
	var got: Variant = run(name, args)
	return got if got is Dictionary else {}


## The row offering [param name] now answers: its method's result (awaitable where it waits), the toolset beside's answer, or
## [method _no_tool].
func run(name: String, args: Dictionary) -> Variant:
	var rows := rows_of()
	for key: Variant in rows:
		var row: Dictionary = rows[key]
		if String(row.get("tool", key)) == name and _offered(row):
			# (through `call`: an answer that waits may only be handed on so)
			return call(&"_by_row", String(key), row, args)
	var beside := _beside_tools()
	return beside.call("call_tool", name, args) if beside != null else _no_tool(name)


## The answer of row [param row] (keyed [param _key]) to [param args]: its method's, [param args] handed where it takes any.
func _by_row(_key: String, row: Dictionary, args: Dictionary) -> Variant:
	var by := String(row["by"])
	return call(by) if get_method_argument_count(by) == 0 else call(by, args)


## This toolset's rows: the `TOOLS` of its script, or of the nearest script it extends that has them.
func rows_of() -> Dictionary:
	if _rows_held == null:
		_rows_held = {}
		var s := get_script() as Script
		while s != null and not s.get_script_constant_map().has("TOOLS"):
			s = s.get_base_script()
		if s != null:
			_rows_held = s.get_script_constant_map()["TOOLS"]
	return _rows_held


## The rules file its words are read from: [member rules], else the `RULES` of its script (or of the nearest script it extends
## that has one); "" for none.
func rules_file() -> String:
	if rules.is_empty():
		var s := get_script() as Script
		while s != null and not s.get_script_constant_map().has("RULES"):
			s = s.get_base_script()
		if s != null:
			rules = String(s.get_script_constant_map()["RULES"])
	return rules


## The part [param path] of its rules file (`instructions`), [param vars] filled in.
func say(path: String, vars: Dictionary = {}) -> String:
	return Rules.say("%s.%s" % [rules_file(), path], vars)


## Whether its rules file writes the part [param path] (`replies.no_tool`), said missing nowhere.
func writes_words(path: String) -> bool:
	return Rules.has("%s.%s" % [rules_file(), path])


## Its reply [param name] (an entry of its rules file's `replies`), [param vars] filled in.
func reply(name: String, vars: Dictionary = {}) -> String:
	return say("replies." + name, vars)


## The part [param part] of the words every toolset shares ([constant SHARED]), [param vars] filled in.
static func shared(part: String, vars: Dictionary = {}) -> String:
	return Rules.say("%s.%s" % [SHARED, part], vars)


## Row [param row] (keyed [param key]) as the agent is shown it: its values filled from [param words], and its words read from
## the rules file [param from] (`tools.<key>`, filled from [param words] too).
static func descriptor(key: String, row: Dictionary, words: Dictionary, from: String) -> Dictionary:
	var schema := {"type": "object", "properties": (row.get("args", {}) as Dictionary).duplicate(true)}
	if row.has("required"):
		schema["required"] = (row["required"] as Array).duplicate()
	if not words.is_empty():
		schema = AgentToolset.filled(schema, words)
	var at := "%s.tools.%s" % [from, key]
	for path in Rules.names(at + ".args"):
		var prop: Variant = AgentToolset._argument(schema, path)
		if prop is Dictionary:
			(prop as Dictionary)["description"] = Rules.say("%s.args.%s" % [at, path], words)
		else:
			Rules.missing.append("%s.args: \"%s\" is none of its arguments" % [at, path])
	var blurb := Rules.say(at + ".blurb", words)
	return {"name": String(row.get("tool", key)), "description": blurb, "inputSchema": schema}


## The property at [param path] ("places.thing": `thing` in each item of `places`) of input schema [param schema]; null for
## none.
static func _argument(schema: Dictionary, path: String) -> Variant:
	var node: Variant = schema
	for name in path.split("."):
		while node is Dictionary and (node as Dictionary).get("items") is Dictionary:
			node = (node as Dictionary)["items"]
		var props: Variant = (node as Dictionary).get("properties") if node is Dictionary else null
		if not (props is Dictionary and (props as Dictionary).has(name)):
			return null
		node = (props as Dictionary)[name]
	return node


## [param v] with every `{key}` of [param words] filled in, however deep; a string that is only `{key}` becomes the word itself,
## as an `enum` that is `{"name": key}` does.
static func filled(v: Variant, words: Dictionary) -> Variant:
	if v is String:
		var s := String(v)
		if not s.contains("{"):
			return s
		if s.begins_with("{") and s.ends_with("}") and words.has(s.substr(1, s.length() - 2)):
			var w: Variant = words[s.substr(1, s.length() - 2)]
			return (w as Array).duplicate(true) if w is Array else ((w as Dictionary).duplicate(true) if w is Dictionary else w)
		for k: Variant in words:
			s = s.replace("{%s}" % k, str(words[k]))
		return s
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = AgentToolset.filled("{%s}" % v[k]["name"] if k is String and k == "enum" and v[k] is Dictionary else v[k],
				words)
		return out
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(AgentToolset.filled(x, words))
		return out
	return v


func _offered(row: Dictionary) -> bool:
	var when := String(row.get("when", ""))
	return when.is_empty() or bool(call(when))


## What a run leaves in its folder [param folder] taken away before another begins: its submission ([constant SUBMISSION]), its
## call log ([constant CALLS]) and, where [param looks], the pictures it looked at (`look_*.jpg`).
static func clear_run(folder: String, looks := false) -> void:
	for f: String in DirAccess.get_files_at(folder):
		if f == SUBMISSION or f == CALLS or (looks and f.begins_with("look_") and f.ends_with(".jpg")):
			Files.remove(folder.path_join(f))


## A run begins in [param job_dir], clean of the run before it unless it is taken up again ([param keep]); [param looks] as
## [method clear_run] has it.
func begin_run(job_dir: String, keep := false, looks := false) -> void:
	dir = job_dir
	DirAccess.make_dir_recursive_absolute(dir)
	if not keep:
		AgentToolset.clear_run(dir, looks)


## Why it may look no more, as an answer, once it has looked at [param most] pictures (its `no_looks` reply); {} before.
func looks_spent(most: int) -> Dictionary:
	return {"text": reply("no_looks", {"most": most}), "error": true} if _looks >= most else {}


## A picture looked at, of [param most]: counted, and its reply [param said] with [param vars] and how many are `left`.
func look_taken(most: int, said := "looked", vars := {}) -> String:
	_looks += 1
	return reply(said, (vars as Dictionary).merged({"left": most - _looks}))


## [param work] handed in as the run's submission ([constant SUBMISSION], [param indent] as JSON takes it): its `handed_in` reply
## with [param vars], or its `unwritten` one with the `error`.
func hand_in(work: Dictionary, vars := {}, indent := "") -> Dictionary:
	var err := Files.write_text(dir.path_join(SUBMISSION), JSON.stringify(work, indent))
	if not err.is_empty():
		return {"text": reply("unwritten", {"error": err}), "error": true}
	submitted = true
	return {"text": reply("handed_in", vars)}


## The tools closed: a call after is turned away, with its `closed` reply ([method _refuse]). A toolset holding a studio lets go
## of it too.
func release() -> void:
	_released = true


## Its draft taken up again, squared with what its run left behind.
func resumed() -> void:
	pass


## More words for whoever goes on with its draft; "" for none.
func resume_note() -> String:
	return ""


## What it has come to so far, after what its agent is doing now as a row says it; "" for nothing to say.
func so_far() -> String:
	return ""


## How many pictures it has looked at.
func looks_used() -> int:
	return _looks


## The most pictures it may look at (its script's `LOOKS`); 0 for one that says nothing of it.
func looks_most() -> int:
	return int((get_script() as Script).get_script_constant_map().get("LOOKS", 0))


## The most pictures [param toolset] may look at, 0 for none at all: what its agent is told it has.
static func looks_of(toolset: Variant) -> int:
	return (toolset as AgentToolset).looks_most() if toolset is AgentToolset else 0


## What the agent is told of its tools: its rules file's `instructions`, "" where it writes none.
func instructions() -> String:
	return say("instructions", _words()) if writes_words("instructions") else ""


# --- what a toolset may answer differently ----------------------------------------------------------------------------------

## The words its rows' `{key}`s take now.
func _words() -> Dictionary:
	return {}


## A toolset listed before this one, which answers what no row here does; null for none.
func _beside_tools() -> Object:
	return null


## Whether one call is answered at a time, each waiting for the one before (one studio, one canvas).
func _one_at_a_time() -> bool:
	return false


## Why every call is turned away now, as an answer (`{text, error}`): its `closed` reply once it is released or, where that
## closes it ([member closes_on_hand_in]), handed in; {} while the tools are open.
func _refuse(_name: String) -> Dictionary:
	return {"text": reply("closed"), "error": true} if _released or (closes_on_hand_in and submitted) else {}


## The call's answer, by the row's method ([method run]); a toolset may run it elsewhere (on a worker).
func _call(name: String, args: Dictionary) -> Dictionary:
	var got: Variant = await run(name, args)
	return got if got is Dictionary else {}


## A call has been answered (a toolset closed during it gives back what it held).
func _answered() -> void:
	pass


## The answer to a tool no row offers now: its rules file's `no_tool` reply where it writes one, else the shared words, which
## name the tools it offers.
func _no_tool(name: String) -> Dictionary:
	if writes_words("replies.no_tool"):
		return {"text": reply("no_tool", {"name": name}), "error": true}
	var names := PackedStringArray()
	var rows := rows_of()
	for key: Variant in rows:
		if _offered(rows[key]):
			names.append(String((rows[key] as Dictionary).get("tool", key)))
	var said := "" if names.is_empty() else names[0] if names.size() == 1 \
		else "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]
	return {"text": AgentToolset.shared("unknown_tool", {"name": name, "tools": said}), "error": true}

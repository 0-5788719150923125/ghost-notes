extends RefCounted
class_name AgentToolset

## AgentToolset - the tools an agent calls while it works, declared as rows and served from them ([AgentTools]): a toolset extends
## it with a `const TOOLS` and the methods its rows name, and this answers the agent's list and its calls. What an operation does
## stays in its method; only the declaration and the dispatch are here.
##
## A row is keyed by the tool's name: its `label`, its `blurb` (the description the agent reads), `args` (its input schema's
## properties) and `required` where any are, `writes` (what it changes, a [constant WRITES] key: what a card's binding reads) and
## `by` (the method that answers it, given the call's arguments where it takes any, returning `{text, images, error}` and
## awaited where it waits). A row may add `when` (a method saying whether it is offered now: one not offered is not listed, and a
## call to it is answered as no tool) and `tool` (the name the agent sees, where two rows offer one name under two conditions).
##
## Words a constant cannot hold are filled from [method _words]: `{key}` in a string is the word, and a value that is only
## `{key}` takes the word whole (a number, a list). A toolset beside it ([method _beside_tools]: the text's own tools under a
## designer's) is listed first and answers every call no row of this one does.
##
## A call waits for the one in hand where [method _one_at_a_time] says so, may be turned away whole by [method _refuse], and is
## answered by [method _call] (the row's method, unless a toolset runs it elsewhere). A toolset whose every operation answers
## at once serves `call_tool` with [method answer], so a caller need not await it.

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
	"library": {"label": "The library", "blurb": "A thing kept on one of the library's shelves, where every show finds it."},
}

## A call is in hand: a toolset served one call at a time waits for it.
var _busy := false
## The tools are closed: a call after is turned away ([method _refuse]).
var _released := false
var _rows_held: Variant = null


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
			out.append(AgentToolset.descriptor(String(key), rows[key], words))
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
			var by := String(row["by"])
			return call(by) if get_method_argument_count(by) == 0 else call(by, args)
	var beside := _beside_tools()
	return beside.call("call_tool", name, args) if beside != null else _no_tool(name)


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


## Row [param row] (keyed [param key]) as the agent is shown it, its words filled from [param words].
static func descriptor(key: String, row: Dictionary, words: Dictionary = {}) -> Dictionary:
	var schema := {"type": "object", "properties": (row.get("args", {}) as Dictionary).duplicate(true)}
	if row.has("required"):
		schema["required"] = (row["required"] as Array).duplicate()
	var d := {"name": String(row.get("tool", key)), "description": String(row.get("blurb", "")), "inputSchema": schema}
	return d if words.is_empty() else AgentToolset.filled(d, words)


## [param v] with every `{key}` of [param words] filled in, however deep; a string that is only `{key}` becomes the word itself.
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
			out[k] = AgentToolset.filled(v[k], words)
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


## Why every call is turned away now, as an answer (`{text, error}`); {} while the tools are open.
func _refuse(_name: String) -> Dictionary:
	return {}


## The call's answer, by the row's method ([method run]); a toolset may run it elsewhere (on a worker).
func _call(name: String, args: Dictionary) -> Dictionary:
	var got: Variant = await run(name, args)
	return got if got is Dictionary else {}


## A call has been answered (a toolset closed during it gives back what it held).
func _answered() -> void:
	pass


## The answer to a tool no row offers now.
func _no_tool(name: String) -> Dictionary:
	var names := PackedStringArray()
	var rows := rows_of()
	for key: Variant in rows:
		if _offered(rows[key]):
			names.append(String((rows[key] as Dictionary).get("tool", key)))
	if names.is_empty():
		return {"text": "There is no tool called \"%s\": there are none now." % name, "error": true}
	var said := names[0] if names.size() == 1 else "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]
	return {"text": "There is no tool called \"%s\": %s are the tools." % [name, said], "error": true}

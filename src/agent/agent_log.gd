extends RefCounted
class_name AgentLog

## AgentLog - what an agent said and did over its runs, as the steps a person reads ([AgentLogView]), in the order they came: each
## message it wrote, whole, and each thing it did in words ("Edited props.gd", "Searched the web for “tides”"). The same thing
## done again and again is one step ("Read props.gd, rocks.gd and 4 more"). A command is never shown: it is said by the
## description it was given, else by what its first program does, the command itself being [member raw].
##
## Read from a CLI's event stream, a line at a time ([method read]; what an event holds is [method AssistantBackends.steps]), and
## kept beside the conversation ([method told], [method of]). A handed-off agent's acts are steps, its words left out.
##
## Test: tests/agent/agent_log_unit.gd.

const SAID := "said"
## The kinds of thing done: one, many where they are not named, and the word before their names where they are.
const KINDS := {
	"change": {"one": "Edited a file", "named": "Edited"},
	"test": {"one": "Ran a test", "named": "Ran"},
	"run": {"one": "Ran a command", "many": "Ran %d commands"},
	"look": {"one": "Looked at a picture", "many": "Looked at %d pictures"},
	"read": {"one": "Read a file", "many": "Read %d files", "named": "Read"},
	"search": {"one": "Searched the files", "many": "Searched the files %d times"},
	"web": {"one": "Searched the web", "many": "Searched the web %d times"},
	"page": {"one": "Read a web page", "many": "Read %d web pages", "named": "Read"},
	"hand": {"one": "Handed off a job", "many": "Handed off %d jobs"},
	"tool": {"one": "Used a tool", "many": "Used %d tools"},
}
## How many names a step says before it counts the rest.
const NAMED := 2
const PICTURES := ["png", "jpg", "jpeg", "webp", "gif", "bmp"]
## What a command's first program does, for one with no description.
const PROGRAMS := {
	"search": ["grep", "rg", "find", "ls", "fd"],
	"read": ["cat", "sed", "head", "tail", "wc", "git", "stat", "jq", "diff"],
	"look": ["ffmpeg", "ffprobe", "magick", "convert"],
}
const YOU := "you"


## One thing said or done.
class Step:
	var at := 0                      # seconds into its run, -1 where nobody knows
	var who := ""                    # YOU for the person's own, "" for the agent
	var kind := SAID                 # ...or a key of KINDS
	var text := ""                   # a message, or what one thing done is called; "" for its kind's own words
	var n := 1
	var names: Array[String] = []
	var own := false                 # its text is its own alone: nothing done after it is more of it

	func words() -> String:
		if kind == SAID or (n == 1 and not text.is_empty()):
			return text
		var row: Dictionary = KINDS[kind]
		if row.has("named") and not names.is_empty():
			var more := names.size() - NAMED
			return "%s %s%s" % [row["named"], ", ".join(PackedStringArray(names.slice(0, NAMED))),
				" and %d more" % more if more > 0 else ""]
		return String(row["many"]) % n if n > 1 and row.has("many") else String(row["one"])


var steps: Array[Step] = []
## What it is doing now, in words, and since when (Unix seconds); the command or file itself.
var doing := "Starting"
var since := 0
var raw := ""
## What it has changed so far, counted where it lands ([AgentTally]).
var tally := AgentTally.new()
var _began := 0                      # when this run began (Unix seconds), 0 before its first event
var _open := 0                       # what it called and has not been answered
var _from := 0                       # the first step of this run


## A run begins: what it says next is timed from here.
func begin() -> void:
	_began = 0
	_open = 0
	_from = steps.size()
	raw = ""
	doing = "Starting"
	since = int(Time.get_unix_time_from_system())


## Whether its last step is still under way.
func live() -> bool:
	return _open > 0 and not steps.is_empty()


## What an agent of [AgentJobs]' queue has said, [param words] first to last, and what it is [param now] doing: a log to look at,
## of which no time is known.
static func of_words(words: Array, now: String) -> AgentLog:
	var out := AgentLog.new()
	out.doing = now
	out.since = int(Time.get_unix_time_from_system())
	for w: Variant in words:
		if not String(w).strip_edges().is_empty():
			out._add(String(w).strip_edges(), -1)
	if not now.is_empty():
		out._add(now.left(1).to_upper() + now.substr(1), -1)
		out._open = 1
	return out


## What the person said to it.
func ask(text: String) -> void:
	if not text.strip_edges().is_empty():
		_add(text.strip_edges(), 0).who = YOU


## Event [param evt] of backend [param key]'s stream. True where it said something new.
func read(key: String, evt: Dictionary) -> bool:
	var at := _when(evt)
	if _began == 0:
		_began = at
	var said := false
	tally.read(key, evt)
	for s: Dictionary in AssistantBackends.steps(key, evt):
		var aside := bool(s.get("aside", false))
		match String(s["kind"]):
			"said":
				if not aside:
					_add(String(s["text"]), at - _began)
					said = true
			"answered":
				answered(at)
			_:
				_did(s, at - _began)
				if not aside:
					_open += 1
					doing = String(s["text"])
					raw = String(s.get("raw", ""))
					since = at
	return said


## What it called has answered: its own turn again, once nothing else it called is under way.
func answered(at := 0) -> void:
	_open = maxi(_open - 1, 0)
	if _open == 0:
		doing = "Thinking"
		raw = ""
		since = at if at > 0 else int(Time.get_unix_time_from_system())


## Where it is, in a line: its last step, else what it is doing.
func latest() -> String:
	return steps[-1].words() if not steps.is_empty() and steps[-1].who != YOU else doing


## The steps as plain data, and a log made from it.
func told() -> Array:
	return steps.map(func(s: Step) -> Dictionary:
		return {"at": s.at, "who": s.who, "kind": s.kind, "text": s.text, "n": s.n, "names": s.names})


static func of(data: Variant) -> AgentLog:
	var out := AgentLog.new()
	for v: Variant in data if data is Array else []:
		var d: Dictionary = v if v is Dictionary else {}
		var kind := String(d.get("kind", SAID))
		if d.is_empty() or not (kind == SAID or KINDS.has(kind)) or (kind == SAID and String(d.get("text", "")).is_empty()):
			continue
		var s := out._add(String(d.get("text", "")), int(d.get("at", 0)))
		s.who = String(d.get("who", ""))
		s.kind = kind
		s.n = int(d.get("n", 1))
		for name: Variant in d.get("names", []):
			s.names.append(String(name))
	return out


func _add(text: String, at: int) -> Step:
	var s := Step.new()
	s.text = text
	s.at = maxi(at, -1)
	steps.append(s)
	return s


# One thing done: more of the last step where that is the same kind of thing, but for one described in its own words.
func _did(s: Dictionary, at: int) -> void:
	var kind := String(s["kind"])
	var name := String(s.get("name", ""))
	var last: Step = steps[-1] if steps.size() > _from else null
	if last != null and last.kind == kind and not last.own and not bool(s.get("own", false)):
		last.n += 1
	else:
		last = _add(String(s.get("past", "")), at)
		last.kind = kind
		last.own = bool(s.get("own", false))
	if not name.is_empty() and not last.names.has(name):
		last.names.append(name)


# When an event was written: by its own word, else now.
static func _when(evt: Dictionary) -> int:
	var t := String(evt.get("timestamp", evt.get("written_at", "")))
	return int(Time.get_unix_time_from_datetime_string(t.left(19))) if t.length() >= 19 else int(Time.get_unix_time_from_system())


# --- a tool call in words ------------------------------------------------------------------------

## Tool [param tool] called with [param input]: `{kind, text, past, own, name, raw}` - a key of [constant KINDS], what it is doing
## in words and what it has done (none: its kind's), whether those words are its own alone, the thing it does it to, and the call
## itself.
static func act(tool: String, input: Dictionary) -> Dictionary:
	var path := String(input.get("file_path", input.get("path", input.get("notebook_path", ""))))
	var file := path.get_file()
	match tool:
		"Read", "read_file":
			var pic := PICTURES.has(file.get_extension().to_lower())
			return {"kind": "look" if pic else "read", "text": ("Looking at " if pic else "Reading ") + file, "name": file,
				"raw": path}
		"Edit", "Write", "MultiEdit", "NotebookEdit":
			return {"kind": "change", "text": "Changing " + file, "name": file, "raw": path}
		"Grep", "Glob":
			return {"kind": "search", "text": "Searching for “%s”" % String(input.get("pattern", "")),
				"past": "Searched for “%s”" % String(input.get("pattern", "")), "name": "", "raw": path}
		"WebSearch":
			return {"kind": "web", "text": "Searching the web for “%s”" % String(input.get("query", "")),
				"past": "Searched the web for “%s”" % String(input.get("query", "")), "name": "", "raw": ""}
		"WebFetch":
			var url := String(input.get("url", ""))
			var site := url.get_slice("://", 1).get_slice("/", 0)
			return {"kind": "page", "text": "Reading " + site, "name": site, "raw": url}
		"Task", "Agent":
			var job := "Handed off: " + String(input.get("description", "a job"))
			return {"kind": "hand", "text": job, "past": job, "own": true, "name": "", "raw": ""}
		"Bash":
			return command(String(input.get("command", "")), String(input.get("description", "")))
	var said := String(input.get("description", "")).strip_edges()
	var called := TextGen.tool_name(tool).capitalize()
	return {"kind": "tool", "text": said if not said.is_empty() else "Using " + called,
		"past": said if not said.is_empty() else "Used " + called, "own": true, "name": "", "raw": ""}


## Shell command [param line] in words: [param described] where it was given, else what its first program does.
static func command(line: String, described := "") -> Dictionary:
	var out := _command(line)
	out["raw"] = line
	if not described.strip_edges().is_empty():
		out["text"] = described.strip_edges()
		out["past"] = out["text"]
		out["own"] = true
	return out


static func _command(line: String) -> Dictionary:
	var run := RegEx.create_from_string("(?:run_boot_probe\\.sh|run_quiet\\.sh|--script)\\s+(\\S*?)([\\w-]+)\\.gd").search(line)
	if run != null:
		var name := run.get_string(2)
		return {"kind": "test" if run.get_string(1).contains("tests/") else "run", "text": "Running " + name, "name": name}
	if line.contains("scripts/check.sh"):
		return {"kind": "test", "text": "Running the tests", "name": "the tests"}
	var bare := RegEx.create_from_string("^\\S*sh -l?c ['\"]").sub(line.strip_edges(), "")
	#what is fed to a program or quoted to it is no command of its own
	bare = RegEx.create_from_string("(?s)<<-?\\s*['\"]?(\\w+)['\"]?.*?(\\n\\1\\b|$)").sub(bare, "", true)
	bare = RegEx.create_from_string("(?s)\"(\\\\.|[^\"\\\\])*\"|'[^']*'").sub(bare, "_", true)
	for part in bare.replace("&&", ";").replace("||", ";").replace("\n", ";").split(";", false):
		var words := part.strip_edges().split(" ", false)
		while not words.is_empty() \
			and (words[0] in ["nice", "timeout", "sudo", "time", "env", "-n"] or words[0].is_valid_float()):
			words.remove_at(0)
		if words.is_empty() or words[0].contains("=") \
			or words[0] in ["cd", "export", "echo", "sleep", "mkdir", "set", "for", "do"]:
			continue
		var prog := words[0].get_file().trim_suffix("'").trim_suffix("\"")
		if prog == "sed" and words.has("-i"):
			return {"kind": "change", "text": "Changing " + words[-1].get_file(), "name": words[-1].get_file()}
		if prog == "git":
			return {"kind": "read", "text": "Looking at what changed", "past": "Looked at what changed", "own": true, "name": ""}
		if PROGRAMS["search"].has(prog):
			return {"kind": "search", "text": "Searching the files", "name": ""}
		if PROGRAMS["read"].has(prog):
			var at := RegEx.create_from_string("[\\w./~-]*/([\\w.-]+\\.\\w+)").search(part)
			var file := at.get_string(1) if at != null else ""
			return {"kind": "read", "text": "Reading " + (file if not file.is_empty() else "files"), "name": file}
		if PROGRAMS["look"].has(prog):
			return {"kind": "run", "text": "Working on a picture", "name": ""}
		if prog.begins_with("python"):
			return {"kind": "run", "text": "Running a script", "name": ""}
		return {"kind": "run", "text": "Running " + prog, "name": ""}
	return {"kind": "run", "text": "Running a command", "name": ""}

extends RefCounted
class_name AgentLog

## AgentLog - what an agent said and did over its runs, as a list a person reads ([AgentLogView]): each message it wrote, whole,
## with what it did after it counted in words ("read 4 files, changed props.gd"), and what it is doing now. Commands are never
## shown: one is said by the description it was given, else by what its first program does, the command itself being [member raw].
##
## Read from a CLI's event stream, a line at a time ([method read]; what an event holds is [method AssistantBackends.steps]), and
## kept beside the conversation ([method told], [method of]). A handed-off agent's acts are counted, its words left out.
##
## Test: tests/agent/agent_log_unit.gd.

## The kinds of thing done, in the order they are told: one, many, and whether the things are named.
const KINDS := {
	"change": {"one": "changed", "many": "changed", "named": true},
	"test": {"one": "ran", "many": "ran", "named": true},
	"run": {"one": "ran a command", "many": "ran %d commands"},
	"look": {"one": "looked at a picture", "many": "looked at %d pictures"},
	"read": {"one": "read a file", "many": "read %d files"},
	"search": {"one": "searched once", "many": "searched %d times"},
	"web": {"one": "read a web page", "many": "read %d web pages"},
	"hand": {"one": "handed off one job", "many": "handed off %d jobs"},
	"tool": {"one": "used a tool", "many": "used %d tools"},
}
const PICTURES := ["png", "jpg", "jpeg", "webp", "gif", "bmp"]
## What a command's first program does, for one with no description.
const PROGRAMS := {
	"search": ["grep", "rg", "find", "ls", "fd"],
	"read": ["cat", "sed", "head", "tail", "wc", "git", "stat", "jq", "diff"],
	"look": ["ffmpeg", "ffprobe", "magick", "convert"],
}
const YOU := "you"


## One message and what was done after it.
class Line:
	var at := 0                      # seconds into its run, -1 where nobody knows
	var who := ""                    # YOU for the person's own, "" for the agent
	var text := ""
	var did := {}                    # kind -> {n, names}

	## What was done, in words; "" for nothing.
	func tally() -> String:
		var out := PackedStringArray()
		for kind: String in KINDS:
			if not did.has(kind):
				continue
			var row: Dictionary = KINDS[kind]
			var n := int((did[kind] as Dictionary)["n"])
			var names := PackedStringArray((did[kind] as Dictionary)["names"])
			if bool(row.get("named", false)):
				out.append("%s %s" % [row["one"], ", ".join(names)])
			else:
				out.append(String(row["one"]) if n == 1 else String(row["many"]) % n)
		return ", ".join(out)


var lines: Array[Line] = []
## What it is doing now, in words, and since when (Unix seconds); the command or file itself.
var doing := "Starting"
var since := 0
var raw := ""
var _began := 0                      # when this run began (Unix seconds), 0 before its first event
var _open := 0                       # what it called and has not been answered


## A run begins: what it says next is timed from here.
func begin() -> void:
	_began = 0
	_open = 0
	raw = ""
	doing = "Starting"
	since = int(Time.get_unix_time_from_system())


## What an agent of [AgentJobs]' queue has said, [param words] first to last, and what it is [param now] doing: a log to look at,
## of which no time is known.
static func of_words(words: Array, now: String) -> AgentLog:
	var out := AgentLog.new()
	out.doing = now
	out.since = int(Time.get_unix_time_from_system())
	for w: Variant in words:
		var l := Line.new()
		l.at = -1
		l.text = String(w).strip_edges()
		if not l.text.is_empty():
			out.lines.append(l)
	return out


## What the person said to it.
func ask(text: String) -> void:
	if not text.strip_edges().is_empty():
		var l := _add(text.strip_edges(), 0)
		l.who = YOU


## Event [param evt] of backend [param key]'s stream. True where it said something new.
func read(key: String, evt: Dictionary) -> bool:
	var at := _when(evt)
	if _began == 0:
		_began = at
	var said := false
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


## Where it is, in a line: what it said last, else what it is doing.
func latest() -> String:
	for i in range(lines.size() - 1, -1, -1):
		if lines[i].who != YOU and not lines[i].text.is_empty():
			return lines[i].text
		if lines[i].who == YOU:
			break
	return doing


## The list as plain data, and a list made from it.
func told() -> Array:
	return lines.map(func(l: Line) -> Dictionary: return {"at": l.at, "who": l.who, "text": l.text, "did": l.did})


static func of(data: Variant) -> AgentLog:
	var out := AgentLog.new()
	for d: Variant in data if data is Array else []:
		if not d is Dictionary:
			continue
		var l := Line.new()
		l.at = int((d as Dictionary).get("at", 0))
		l.who = String((d as Dictionary).get("who", ""))
		l.text = String((d as Dictionary).get("text", ""))
		var did: Variant = (d as Dictionary).get("did")
		for kind: Variant in did if did is Dictionary else {}:
			var row: Variant = (did as Dictionary)[kind]
			if KINDS.has(kind) and row is Dictionary:
				l.did[kind] = {"n": int((row as Dictionary).get("n", 1)), "names": Array((row as Dictionary).get("names", []))}
		out.lines.append(l)
	return out


func _add(text: String, at: int) -> Line:
	var l := Line.new()
	l.text = text
	l.at = maxi(at, 0)
	lines.append(l)
	return l


func _did(s: Dictionary, at: int) -> void:
	var l: Line = lines[-1] if not lines.is_empty() and lines[-1].who != YOU else _add("", at)
	var kind := String(s["kind"])
	var row: Dictionary = l.did.get_or_add(kind, {"n": 0, "names": []})
	row["n"] = int(row["n"]) + 1
	var name := String(s.get("name", ""))
	if not name.is_empty() and not (row["names"] as Array).has(name):
		(row["names"] as Array).append(name)


# When an event was written: by its own word, else now.
static func _when(evt: Dictionary) -> int:
	var t := String(evt.get("timestamp", evt.get("written_at", "")))
	return int(Time.get_unix_time_from_datetime_string(t.left(19))) if t.length() >= 19 else int(Time.get_unix_time_from_system())


# --- a tool call in words ------------------------------------------------------------------------

## Tool [param tool] called with [param input]: `{kind, text, name, raw}` - a key of [constant KINDS], what it is doing in words,
## the thing it does it to, and the call itself.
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
			return {"kind": "search", "text": "Searching for “%s”" % String(input.get("pattern", "")), "name": "", "raw": path}
		"WebSearch":
			return {"kind": "web", "text": "Searching the web for “%s”" % String(input.get("query", "")), "name": "", "raw": ""}
		"WebFetch":
			var url := String(input.get("url", ""))
			return {"kind": "web", "text": "Reading " + url.get_slice("://", 1).get_slice("/", 0), "name": "", "raw": url}
		"Task", "Agent":
			return {"kind": "hand", "text": "Handed off: " + String(input.get("description", "a job")), "name": "", "raw": ""}
		"Bash":
			return command(String(input.get("command", "")), String(input.get("description", "")))
	var said := String(input.get("description", "")).strip_edges()
	return {"kind": "tool", "text": said if not said.is_empty() else "Using " + TextGen.tool_name(tool).capitalize(), "name": "",
		"raw": ""}


## Shell command [param line] in words: [param described] where it was given, else what its first program does.
static func command(line: String, described := "") -> Dictionary:
	var out := _command(line)
	out["raw"] = line
	if not described.strip_edges().is_empty():
		out["text"] = described.strip_edges()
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
			return {"kind": "read", "text": "Looking at what changed", "name": ""}
		if PROGRAMS["search"].has(prog):
			return {"kind": "search", "text": "Searching the files", "name": ""}
		if PROGRAMS["read"].has(prog):
			var at := RegEx.create_from_string("[\\w./~-]*/([\\w.-]+\\.\\w+)").search(part)
			return {"kind": "read", "text": "Reading " + (at.get_string(1) if at != null else "files"), "name": ""}
		if PROGRAMS["look"].has(prog):
			return {"kind": "run", "text": "Working on a picture", "name": ""}
		if prog.begins_with("python"):
			return {"kind": "run", "text": "Running a script", "name": ""}
		return {"kind": "run", "text": "Running " + prog, "name": ""}
	return {"kind": "run", "text": "Running a command", "name": ""}

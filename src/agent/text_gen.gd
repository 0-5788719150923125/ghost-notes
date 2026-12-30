extends RefCounted
class_name TextGen

## TextGen - who writes the words. The text counterpart of [ImageGen].
##
## A backend turns one system prompt plus one prompt into one reply on disk. What is asked, what the
## reply is for and where it is kept belong to the caller ([AgentJobs] queues the work, [ShowProducer]
## asks for it), so a second writer is a registry entry and a class here, never a branch at a call site.
##
## The contract is [ImageGen]'s, all on the main thread (spawns go through [Subprocess], whose death
## pact is per-thread):
##
##   start(job)    - launch the work; return a pid (<= 0 is a failure, with job.error set)
##   resolve(job)  - after the pid exits: the reply text, or ""
##   failure(job)  - after an empty resolve: one line saying why
##
## `job` is a Dictionary the queue owns: {prompt, system, dir, tier, images}. `dir` is the job's own
## directory; the prompt, system prompt, reply and log are written there and kept.
##
## Pictures: `images` is `[{path, label, flip, edge}]`, each sent ahead of the prompt under its label
## (turned over when `flip`, no larger than `edge` on its long side, else [constant PICTURE_EDGE]) and
## listed at the top of `prompt.txt`.
##
## A writer, not an agent, unless ghost hands it tools. A run works from its prompt alone and is
## stateless (no session kept or resumed) unless its job names a `session` (`{id, resume}`): a backend
## that [method Backend.sessions] then keeps the CLI's conversation, starting it under that id (Codex
## names its own) or resuming it, so a conversation's earlier turns are read from the provider's prompt
## cache rather than sent again ([WriterChat]). A session is found by the folder a run starts in, so a
## conversation's runs share one `cwd` while each keeps its own `dir`. Claude is run with
## none of its own tools; Codex, whose `exec` keeps a read-only shell, is told to work only from the
## message ([constant Codex.ONLY_THIS]); Grok keeps `read_file` only when it has pictures to look at. A job that says `web` may
## search the web too, where the backend [method AgentBackend.searches]: to search, never to open a page.
##
## Ghost's tools: a job with `tools_url` (an [AgentTools] endpoint) runs as an agent whose only tools
## are the ones ghost serves there; every call is kept beside its prompt (`tools.jsonl`). A backend
## that can take them says so ([method Backend.takes_tools]); one that cannot is asked one-shot.
##
## The prompt is never in argv (see [AssistantBackends]): it reaches the CLI on stdin from a file, and
## the system prompt from a file the CLI reads itself.

## A picture is sent no larger than this on its long edge: enough to see what is painted, at a fraction
## of the tokens.
const PICTURE_EDGE := 768
## ...and one an agent looks at for its faults (an art director's look), large enough that a hand, a mouth or a ragged outline a
## few pixels across in the painting is still there to see.
const LOOK_EDGE := Asking.LOOK_EDGE

## Keys are what `ghost: table: writer` (and anything else that asks for words) stores. One row a
## backend, the one shape every registry here has: `label` (its name in a picker),
## `backend` (the inner class that runs it), `blurb` (one line for the tooltip and docs/agents.md - one
## string literal, not a `+` continuation, so docs.py reads it whole).
const REGISTRY := {
	"claude": {"label": "Claude (Claude Code CLI)", "backend": Claude,
		"blurb": "Anthropic's models through the Claude Code CLI, run with no project context and none of its own tools, but web search where a job asks for it. Uses the Claude Code login."},
	"codex": {"label": "OpenAI (Codex CLI)", "backend": Codex,
		"blurb": "OpenAI's models through the Codex CLI, run read-only in the job's own folder and told to work only from the message it is given - and Ghost Notes' tools where a job serves them, as the card table's set dresser does. Uses the Codex login."},
	"grok": {"label": "xAI (Grok Build CLI)", "backend": Grok,
		"blurb": "xAI's Grok models through the Grok Build CLI, with ghost's own system prompt, none of its own tools but reading the pictures it is sent - and Ghost Notes' tools where a job serves them, as the card table's set dresser does - no memory, and none of the setup it would borrow from Claude, Cursor or Codex. Uses the Grok login."},
	"muse": {"label": "Meta (Muse CLI)", "backend": Muse,
		"blurb": "Meta's Muse models through the Muse CLI, run from the message alone with none of its own setup, and Ghost Notes' tools where a job serves them, as the card table's set dresser does. Uses the Muse login."},
	"bedrock": {"label": "Amazon Bedrock (AWS CLI)", "backend": Bedrock,
		"blurb": "Models on Amazon Bedrock - Amazon's own Nova by default, and the open models Bedrock hosts - through the AWS CLI with your AWS credentials and region (aws configure), and Ghost Notes' tools where a job serves them, answered inside the app. Billed per token to your AWS account; a model from another provider may subscribe the account to it through AWS Marketplace on first use."},
}

## What a caller asks for instead of a model name: `best` for words somebody will hear or read, `fast`
## for structured bookkeeping nobody sees verbatim. Each backend maps it to its own models.
const TIERS := ["best", "fast"]


## Build the backend for [param key], falling back to the first entry for an unknown one: a stale
## document must not leave a caller without a writer.
static func make(key: String) -> Backend:
	var cls: Variant = Registry.field(REGISTRY, key, "backend", REGISTRY[REGISTRY.keys()[0]]["backend"])
	return (cls as GDScript).new()


static func has(key: String) -> bool:
	return REGISTRY.has(key)


## A picture as a writer is sent it: no larger than [param edge] on its long side, turned over when
## [param flip]; null when it cannot be read.
static func picture(path: String, flip := false, edge := PICTURE_EDGE) -> Image:
	var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	var longest := maxi(img.get_width(), img.get_height())
	if longest > edge:
		var k := float(edge) / float(longest)
		img.resize(maxi(1, roundi(img.get_width() * k)), maxi(1, roundi(img.get_height() * k)),
			Image.INTERPOLATE_LANCZOS)
	if flip:
		img.rotate_180()
	return img


## [method picture] as a message content block (a JPEG, base64); empty when it cannot be read.
static func image_block(path: String, flip := false, edge := PICTURE_EDGE) -> Dictionary:
	var img := picture(path, flip, edge)
	if img == null:
		return {}
	return {"type": "image", "source": {"type": "base64", "media_type": "image/jpeg",
		"data": Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.9))}}


## The record of which pictures went with a prompt: one line each, ahead of the prompt.
static func picture_line(d: Dictionary) -> String:
	return "[picture: %s%s - %s]" % [String(d.get("label", "")).trim_suffix(":"),
		" (turned over, as it lies)" if bool(d.get("flip", false)) else "", String(d.get("path", "")).get_file()]


## The base every backend extends. It does nothing; a backend that forgets a method fails visibly (no
## pid, no reply). A picker's efforts: [param dflt] (key "") first, then each of [param levels].
static func effort_list(levels: Array, dflt := "Default") -> Array:
	var out: Array = [{"key": "", "label": dflt}]
	for e: Variant in levels:
		out.append({"key": String(e), "label": TextGen.effort_label(String(e))})
	return out


## An effort level as a person reads it.
static func effort_label(key: String) -> String:
	return String({"minimal": "Minimal", "low": "Low", "medium": "Medium", "high": "High",
		"xhigh": "Extra high", "max": "Max", "ultra": "Ultra"}.get(key, key.capitalize()))


# --- what an agent is doing now ---------------------------------------------------------------
#
# Every backend that writes a stream reads it here as it grows, into `job["_now"]`: {doing, tokens
# (thought, estimated), chars (written), heard (when the stream last grew)}; [method
# AgentJobs.activity] makes the line a status shows.

## The events [param path] has gained since this was last asked for [param job], as objects: the lines
## finished since, read from a byte offset kept in the job (see [method AssistantBackends.lines_since]).
static func new_events(job: Dictionary, path: String) -> Array:
	var seen: Dictionary = job.get("_seen", {})
	var got := AssistantBackends.lines_since(path, int(seen.get(path, 0)))
	seen[path] = int(got["offset"])
	job["_seen"] = seen
	var out: Array = []
	for line: Variant in got["lines"]:
		var e: Variant = AssistantBackends.json_object(String(line).strip_edges())
		if e is Dictionary:
			out.append(e)
	return out


## The job's state as last read, made if it has none: what it is doing, and how much it has thought and
## written. [param idle] is what it is doing before its stream says.
static func now_of(job: Dictionary, idle := "starting") -> Dictionary:
	if not (job.get("_now") is Dictionary):
		job["_now"] = {"doing": idle, "tokens": 0, "chars": 0, "heard": 0}
	return job["_now"]


## [param path]'s new events read into the job's state by [param read] (`func(now, event)`), and when
## the stream last grew. Returns the state.
static func follow(job: Dictionary, path: String, read: Callable, idle := "starting") -> Dictionary:
	var now := TextGen.now_of(job, idle)
	for e: Variant in TextGen.new_events(job, path):
		read.call(now, e)
	if FileAccess.file_exists(path):
		now["heard"] = int(FileAccess.get_modified_time(path))
	return now


## The folder a job's CLI starts in: its `cwd` where it names one (a conversation's runs share one, since a CLI finds
## a session by it), else its own `dir`.
static func cwd_of(job: Dictionary) -> String:
	var c := String(job.get("cwd", ""))
	return c if not c.is_empty() else String(job["dir"])


## The session a job keeps (`{id, resume}`), {} for a stateless run.
static func session_in(job: Dictionary) -> Dictionary:
	return job["session"] if job.get("session") is Dictionary else {}


## [param text] said by the writer between its tool calls, kept in [param now]'s `said` for a conversation to show as it
## comes ([method AgentJobs.said]).
static func note_said(now: Dictionary, text: String) -> void:
	var t := text.strip_edges()
	if t.is_empty():
		return
	if not (now.get("said") is Array):
		now["said"] = []
	(now["said"] as Array).append(t)


## A tool as a person reads it: `mcp__ghost__look` and `ghost__look` are "look".
static func tool_name(name: String) -> String:
	return name.get_slice("__", name.get_slice_count("__") - 1) if name.contains("__") else name


## The status line: what the agent is doing, how much it has thought or written (whatever it is doing),
## for how long, and - past [param quiet_after] seconds with nothing new on a stream that should be
## growing - how long it has said nothing. "calling act · ~74K tokens thought · 18:00".
static func activity_line(now: Dictionary, elapsed: int, quiet := 0, quiet_after := 180) -> String:
	var doing := String(now.get("doing", "working"))
	var line := doing
	if doing == "thinking" and int(now.get("tokens", 0)) > 0:
		line += " (~%s tokens)" % TextGen.count(int(now["tokens"]))
	elif doing == "writing" and int(now.get("chars", 0)) > 0:
		line += " (%s characters)" % TextGen.count(int(now["chars"]))
	if doing != "thinking" and int(now.get("tokens", 0)) > 0:
		line += " · ~%s tokens thought" % TextGen.count(int(now["tokens"]))
	line += " · " + TextGen.clock(elapsed)
	if quiet >= quiet_after:
		line += " · nothing new for %s" % TextGen.clock(quiet)
	return line


## A running job's status line ([method activity_line]) from its backend's `activity`, read at most once
## a second.
static func status_of(job: Dictionary) -> String:
	var t := int(Time.get_unix_time_from_system())
	if int(job.get("_status_at", -1)) != t or not job.has("_status"):
		job["_status_at"] = t
		var gen := job.get("gen") as AgentBackend
		var now: Dictionary = gen.activity(job) if gen != null \
			else TextGen.now_of(job, "working")
		var heard := int(now.get("heard", 0))
		var quiet := t - heard if heard > 0 and String(now.get("doing", "")) != "finishing" else 0
		job["_status"] = TextGen.activity_line(now, t - int(job.get("started", t)), quiet)
	return String(job["_status"])


## 950, 1.2K, 11K.
static func count(n: int) -> String:
	if n < 1000:
		return str(n)
	return ("%.1fK" % (n / 1000.0)) if n < 10000 else "%dK" % int(round(n / 1000.0))


## 0:42, 6:30, 1:02:05.
static func clock(seconds: int) -> String:
	return Clock.text(float(seconds))


class Backend:
	extends AgentBackend

	func failure(job: Dictionary) -> String:
		return String(job.get("error", "the writer produced nothing"))

	## The files every backend writes into the job's directory. `prompt` is the record a person reads;
	## `input` is exactly what the CLI was sent; `reply` is its output stream and `last` its final
	## message, where a backend writes one separately.
	static func paths(job: Dictionary) -> Dictionary:
		var dir := String(job["dir"])
		return {"prompt": dir.path_join("prompt.txt"), "system": dir.path_join("system.txt"),
			"input": dir.path_join("input.jsonl"), "reply": dir.path_join("reply.jsonl"),
			"last": dir.path_join("reply.txt"), "log": dir.path_join("stderr.log")}


## Claude through the Claude Code CLI, as a bare writer.
##
## `--safe-mode` leaves out the author's CLAUDE.md, memory, skills, hooks, MCP servers, plugins and output styles, and
## `--system-prompt-file` replaces Claude Code's own agent prompt, so the model sees the two files and nothing else. `--tools ""`
## removes every tool, and a job that asks for the web has its search alone. `--no-session-persistence`: nothing is resumed -
## unless the job keeps a `session`, started under its id (`--session-id`) and resumed by it (`--resume`); the CLI then holds the
## system prompt as first sent for every later turn. The message goes in as stream-json (one user message on stdin), the only
## input that carries pictures; the reply is the stream's `result` event (`--verbose` is required with stream-json output).
## `--bare` is not used: it reads only ANTHROPIC_API_KEY, never the subscription login.
class Claude:
	extends Backend

	const MODELS := {"best": "opus", "fast": "sonnet"}
	## `--effort`'s levels, as the CLI names them. Unset, a run takes the author's own Claude Code default
	## for its model (see [method saved_effort]).
	const EFFORTS := ["low", "medium", "high", "xhigh", "max"]
	## The longest one of ghost's tools may take, in milliseconds: the server's `timeout` in `mcp.json`.
	## Unset it is a minute, and `set` stands a whole table up and photographs it; as [constant
	## Codex.TOOL_TIMEOUT].
	const TOOL_TIMEOUT_MS := 600000

	static func efforts(model := "") -> Array:
		var mine := Claude.saved_effort(model if not model.is_empty() else String(MODELS["best"]))
		return TextGen.effort_list(EFFORTS, "Default" + ((" (%s)" % TextGen.effort_label(mine)) if not mine.is_empty() else ""))

	## The effort the author's Claude Code keeps for a model ([param alias]: "opus", "sonnet"...):
	## `modelSettings.<model id>.effortLevel` in ~/.claude/settings.json, "" when it keeps none.
	static func saved_effort(alias: String) -> String:
		var ms: Variant = Provision.read_json(Deps.home().path_join(".claude/settings.json")).get("modelSettings", {})
		if ms is Dictionary:
			for id: Variant in ms as Dictionary:
				var d: Variant = (ms as Dictionary)[id]
				if String(id).contains(alias) and d is Dictionary and (d as Dictionary).has("effortLevel"):
					return str((d as Dictionary)["effortLevel"])
		return ""

	## Claude Code's own aliases - each the newest model of its family, so the list never goes stale.
	## "Default" is the tiers above: Opus for what is heard, Sonnet for the bookkeeping.
	static func models() -> Array:
		return [{"key": "", "label": "Default (Opus)"}, {"key": "fable", "label": "Fable"},
			{"key": "opus", "label": "Opus"}, {"key": "sonnet", "label": "Sonnet"}]

	## The model a job runs on: the one chosen for it, else its tier's.
	static func model_of(job: Dictionary) -> String:
		var chosen := String(job.get("model", ""))
		return chosen if not chosen.is_empty() else String(MODELS.get(String(job.get("tier", "best")), MODELS["best"]))

	func binary() -> String:
		var p := Deps.resolve("claude")
		return p if not p.is_empty() else "claude"

	func available() -> bool:
		return Deps.has("claude")

	func takes_tools(_model := "") -> bool:
		return true

	func searches() -> bool:
		return true

	func start(job: Dictionary) -> int:
		var p := Backend.paths(job)
		var m := Claude.compose(job)
		if not String(m["error"]).is_empty():
			job["error"] = m["error"]
			return -1
		for pair: Variant in [["prompt", m["shown"]], ["system", String(job.get("system", ""))], ["input", m["input"]]]:
			var err := Files.write_text(String(p[pair[0]]), String(pair[1]))
			if not err.is_empty():
				job["error"] = err
				return -1
		var tools := Claude.tool_args(job)
		if tools.is_empty() and not String(job.get("tools_url", "")).is_empty():
			job["error"] = "could not write the tools' config into " + String(job["dir"])
			return -1
		var pid := Subprocess.start_redirected(binary(), Claude.argv(job, String(p["system"]), tools),
			{"cwd": TextGen.cwd_of(job),
			"stdin": String(p["input"]), "out": String(p["reply"]), "err": String(p["log"])},
			"claude writer")
		if pid <= 0:
			job["error"] = "could not start claude (is the Claude Code CLI installed and logged in?)"
		return pid

	## Flags and paths only; the prompt is on stdin. [param tools]: [method tool_args]'s. Normally
	## `--safe-mode`, which also drops every MCP server, so a writer given ghost's tools loads no settings
	## instead (`--setting-sources ""`: no plugin, hook, memory or CLAUDE.md); the system prompt replaces
	## Claude Code's either way.
	static func argv(job: Dictionary, system_path: String, tools: PackedStringArray) -> PackedStringArray:
		var args := PackedStringArray(["-p", "--model", Claude.model_of(job)])
		if not String(job.get("effort", "")).is_empty():
			args.append_array(["--effort", String(job["effort"])])
		args.append_array(PackedStringArray(["--setting-sources", ""]) if not tools.is_empty()
			else PackedStringArray(["--safe-mode"]))
		args.append_array(["--tools", "WebSearch" if bool(job.get("web", false)) else "",
			"--system-prompt-file", system_path,
			"--input-format", "stream-json", "--output-format", "stream-json", "--verbose",
			"--include-partial-messages"])
		if bool(job.get("web", false)) and tools.is_empty():
			args.append_array(["--allowedTools", "WebSearch"])
		var session := TextGen.session_in(job)
		if String(session.get("id", "")).is_empty():
			args.append("--no-session-persistence")
		else:
			args.append_array(["--resume" if bool(session.get("resume", false)) else "--session-id", String(session["id"])])
		args.append_array(tools)
		return args

	func sessions() -> bool:
		return true

	func session_of(job: Dictionary) -> String:
		var d: Variant = _reply(job)
		var said := String((d as Dictionary).get("session_id", "")) if d is Dictionary else ""
		return said if not said.is_empty() else String(TextGen.session_in(job).get("id", ""))

	func usage_of(job: Dictionary) -> Dictionary:
		var d: Variant = _reply(job)
		if not (d is Dictionary):
			return {}
		var u: Dictionary = (d as Dictionary)["usage"] if (d as Dictionary).get("usage") is Dictionary else {}
		return {"fresh": int(u.get("input_tokens", 0)), "cached": int(u.get("cache_read_input_tokens", 0)),
			"made": int(u.get("cache_creation_input_tokens", 0)), "out": int(u.get("output_tokens", 0)),
			"usd": float((d as Dictionary).get("total_cost_usd", 0.0))}

	## Ghost's tools for a job with a `tools_url`: the server named in a config file beside the prompt
	## (`mcp.json` - a path in argv, never the URL's token), no other server (`--strict-mcp-config`), its
	## tools allowed without asking (a print run has nobody to ask) and as long as [constant
	## TOOL_TIMEOUT_MS] to answer. Claude's own tools stay off (`--tools ""`) but its web search, for a
	## job that asks for it. Empty for a job without
	## tools, or when the config cannot be written.
	static func tool_args(job: Dictionary) -> PackedStringArray:
		var url := String(job.get("tools_url", ""))
		if url.is_empty():
			return PackedStringArray()
		var cfg := String(job["dir"]).path_join("mcp.json")
		var err := Files.write_text(cfg, JSON.stringify({"mcpServers": {"ghost": {"type": "http", "url": url,
			"timeout": TOOL_TIMEOUT_MS}}}, "\t"))
		if not err.is_empty():
			return PackedStringArray()
		return PackedStringArray(["--mcp-config", cfg, "--strict-mcp-config",
			"--allowedTools", "mcp__ghost,WebSearch" if bool(job.get("web", false)) else "mcp__ghost"])

	## The message: each picture under its label, then the prompt - as the stream-json line the CLI reads
	## (`input`) and as the record a person reads (`shown`). `error` names a picture that could not be
	## read: a writer told to talk about a card it was never sent would make it up.
	static func compose(job: Dictionary) -> Dictionary:
		var content: Array = []
		var record := PackedStringArray()
		for d: Dictionary in job.get("images", []):
			var path := String(d.get("path", ""))
			var block := TextGen.image_block(path, bool(d.get("flip", false)), int(d.get("edge", PICTURE_EDGE)))
			if block.is_empty():
				return {"error": "could not read the picture %s" % path.get_file(), "input": "", "shown": ""}
			var label := String(d.get("label", ""))
			if not label.is_empty():
				content.append({"type": "text", "text": label})
			content.append(block)
			record.append(TextGen.picture_line(d))
		var prompt := String(job.get("prompt", ""))
		content.append({"type": "text", "text": prompt})
		return {"error": "",
			"shown": ("\n".join(record) + "\n\n" + prompt) if not record.is_empty() else prompt,
			"input": JSON.stringify({"type": "user", "message": {"role": "user", "content": content}}) + "\n"}

	func resolve(job: Dictionary) -> String:
		var d: Variant = _reply(job)
		if not (d is Dictionary) or bool((d as Dictionary).get("is_error", false)):
			return ""
		return String((d as Dictionary).get("result", "")).strip_edges()

	func failure(job: Dictionary) -> String:
		var d: Variant = _reply(job)
		if d is Dictionary:
			var r := String((d as Dictionary).get("result", "")).strip_edges()
			if not r.is_empty():
				return r.substr(0, 240)
			return "claude ended %s" % String((d as Dictionary).get("subtype", "without a reply"))
		var err := FileAccess.get_file_as_string(String(Backend.paths(job)["log"])).strip_edges()
		if not err.is_empty():
			var lines := err.split("\n")
			return String(lines[lines.size() - 1]).substr(0, 240)
		return String(job.get("error", "claude finished without a reply"))

	## What Claude is doing, off its stream as it grows. Its text arrives as it is written only with
	## `--include-partial-messages`; its thinking is counted by the CLI's own estimates.
	func activity(job: Dictionary) -> Dictionary:
		return TextGen.follow(job, String(Backend.paths(job)["reply"]), Claude.read)

	## One event of Claude Code's stream-json into [param now] (see [method TextGen.follow]).
	static func read(now: Dictionary, e: Dictionary) -> void:
		match String(e.get("type", "")):
			"system":
				if String(e.get("subtype", "")) == "thinking_tokens":
					now["doing"] = "thinking"
					now["tokens"] = int(now["tokens"]) + int(e.get("estimated_tokens_delta", 0))
			"stream_event":
				var ev: Dictionary = e["event"] if e.get("event") is Dictionary else {}
				var block: Dictionary = ev["content_block"] if ev.get("content_block") is Dictionary else {}
				var delta: Dictionary = ev["delta"] if ev.get("delta") is Dictionary else {}
				match String(block.get("type", delta.get("type", ""))):
					"thinking", "thinking_delta":
						now["doing"] = "thinking"
					"text", "text_delta":
						now["doing"] = "writing"
						now["chars"] = int(now["chars"]) + String(delta.get("text", "")).length()
					"tool_use":
						now["doing"] = "calling " + TextGen.tool_name(String(block.get("name", "a tool")))
			"assistant":
				var msg: Dictionary = e["message"] if e.get("message") is Dictionary else {}
				for b: Variant in msg.get("content", []):
					if b is Dictionary and String((b as Dictionary).get("type", "")) == "text":
						TextGen.note_said(now, String((b as Dictionary).get("text", "")))
			"user":
				now["doing"] = "thinking"          # a tool has answered: the model's turn again
			"result":
				now["doing"] = "finishing"

	## The stream's `result` event - the run's outcome - or null when it never came.
	static func _reply(job: Dictionary) -> Variant:
		var out: Variant = null
		for line in FileAccess.get_file_as_string(String(Backend.paths(job)["reply"])).split("\n"):
			var t := String(line).strip_edges()
			if not t.begins_with("{"):
				continue
			var j := JSON.new()
			if j.parse(t) == OK and j.data is Dictionary and String((j.data as Dictionary).get("type", "")) == "result":
				out = j.data
		return out


## OpenAI through the Codex CLI.
##
## `codex exec` has no system prompt to replace, so the system prompt leads the message, after [constant ONLY_THIS]. Read-only, in
## the job's own folder, `--ephemeral` so no session is kept, and `-o` names the file the final message is written to. A job
## keeping a `session` is not ephemeral: its first run names the thread (`thread.started`), and each later one is `exec resume
## <thread>`, told only the new message (the thread already holds what leads it), read-only by a config override since `resume`
## takes no `-s`. Pictures go as `--image` files, prepared as Claude is sent them ([method TextGen.picture]) and saved beside the
## prompt; the message says which is which. The tier is the reasoning effort; the model is the CLI's.
##
## Ghost's tools ([AgentTools]) are its server `ghost`, named in `-c mcp_servers.ghost.*` overrides: the
## bare endpoint in argv and the job's token in an environment variable set for this run alone
## (`bearer_token_env_var`), so no argv holds it; calls approved (`default_tools_approval_mode =
## "approve"`, since `codex exec` never asks); and room for a slow one (`tool_timeout_sec`).
class Codex:
	extends Backend

	const EFFORT := {"best": "medium", "fast": "low"}
	## The environment variable a run with ghost's tools reads their token from.
	const TOKEN_ENV := "GHOST_TOOLS_TOKEN"
	## The longest one of ghost's tools may take, in seconds: `set` stands a whole table up and
	## photographs it, and Codex's own limit is a minute.
	const TOOL_TIMEOUT := 600

	## The models Codex offers this installation (see [method ImageGen.Codex.models]).
	static func models() -> Array:
		return ImageGen.Codex.models()

	## The levels Codex offers [param model]; unset, the tier's ([constant EFFORT]).
	static func efforts(model := "") -> Array:
		return TextGen.effort_list(ImageGen.Codex.levels(model), "Default (medium, low for designs)")

	## What an agent with tools is told before anything else.
	const ONLY_THIS := ("You are writing, not working: everything you need is in this message and the "
		+ "pictures attached to it. Do not run commands, and do not open, list or read any file - "
		+ "in this folder or anywhere else. Reply with the text asked for and nothing else.")

	func binary() -> String:
		var p := Deps.resolve("codex")
		return p if not p.is_empty() else "codex"

	func available() -> bool:
		return Deps.has("codex")

	func takes_tools(_model := "") -> bool:
		return true

	func searches() -> bool:
		return true

	func start(job: Dictionary) -> int:
		var p := Backend.paths(job)
		var m := Codex.compose(job)
		if not String(m["error"]).is_empty():
			job["error"] = m["error"]
			return -1
		for d: Dictionary in m["pictures"]:
			var img := TextGen.picture(String(d["from"]), bool(d["flip"]), int(d.get("edge", PICTURE_EDGE)))
			if img == null or not Files.save_image(img, String(d["to"])).is_empty():
				job["error"] = "could not prepare the picture %s" % String(d["from"]).get_file()
				return -1
		var err := Files.write_text(String(p["prompt"]), String(m["prompt"]))
		if not err.is_empty():
			job["error"] = err
			return -1
		var url := String(job.get("tools_url", ""))
		ImageGen.Codex.run_offered(job)
		var pid := Subprocess.start_redirected(binary(), Codex.argv(job, m["pictures"]),
			{"cwd": TextGen.cwd_of(job), "stdin": String(p["prompt"]), "out": String(p["reply"]),
			"err": String(p["log"]), "env": {TOKEN_ENV: AgentTools.token_of(url)} if not url.is_empty() else {}},
			"codex writer")
		if pid <= 0:
			job["error"] = "could not start codex (is the Codex CLI installed and logged in?)"
		return pid

	## The message: what an agent with tools is told first, the system prompt, which picture is which,
	## then the prompt - and the pictures to attach, `{from, flip, to}`, in that order.
	static func compose(job: Dictionary) -> Dictionary:
		var head := PackedStringArray([ONLY_THIS])
		if not String(job.get("tools_url", "")).is_empty():
			head.append(Rules.say("agents/codex.with_tools"))
		var sys := String(job.get("system", "")).strip_edges()
		if not sys.is_empty():
			head.append(sys)
		if bool(TextGen.session_in(job).get("resume", false)):
			head.clear()                   # the thread holds them from its first message
		var pictures: Array = []
		var lines := PackedStringArray()
		for d: Dictionary in job.get("images", []):
			var from := String(d.get("path", ""))
			if not FileAccess.file_exists(from):
				return {"error": "could not read the picture %s" % from.get_file(), "prompt": "", "pictures": []}
			pictures.append({"from": from, "flip": bool(d.get("flip", false)), "edge": int(d.get("edge", PICTURE_EDGE)),
				"to": String(job["dir"]).path_join("picture_%d.jpg" % (pictures.size() + 1))})
			lines.append("Attached picture %d - %s" % [pictures.size(), String(d.get("label", "")).trim_suffix(":")])
		var body := ("\n\n".join(head) + "\n\n---\n\n") if not head.is_empty() else ""
		if not lines.is_empty():
			body += "\n".join(lines) + "\n\n"
		return {"error": "", "prompt": body + String(job.get("prompt", "")), "pictures": pictures}

	static func argv(job: Dictionary, pictures: Array) -> PackedStringArray:
		var session := TextGen.session_in(job)
		var resume := String(session.get("id", "")) if bool(session.get("resume", false)) else ""
		var args := PackedStringArray(["exec"])
		if not resume.is_empty():
			args.append_array(["resume", "-c", "sandbox_mode=\"read-only\""])
		args.append_array(["--skip-git-repo-check", "--json"])
		if session.is_empty():
			args.append("--ephemeral")
		if resume.is_empty():
			args.append_array(["-s", "read-only", "-C", TextGen.cwd_of(job)])
		args.append_array(["-c", "model_reasoning_effort="
			+ (String(job["effort"]) if not String(job.get("effort", "")).is_empty()
				else String(EFFORT.get(String(job.get("tier", "best")), "medium"))),
			"-o", String(Backend.paths(job)["last"])])
		if not String(job.get("model", "")).is_empty():
			args.append_array(["-m", String(job["model"])])
		if bool(job.get("web", false)):
			args.append_array(["-c", "web_search=\"live\""])
		var url := String(job.get("tools_url", ""))
		if not url.is_empty():
			#ghost's server - its token in the environment, never here (see the class note)
			for kv: Variant in [["url", JSON.stringify(AgentTools.endpoint(url))],
				["bearer_token_env_var", JSON.stringify(TOKEN_ENV)],
					["default_tools_approval_mode", "\"approve\""], ["tool_timeout_sec", str(TOOL_TIMEOUT)]]:
				args.append_array(["-c", "mcp_servers.ghost.%s=%s" % kv])
		# `--image=` per file, then `--`: the flag takes many values (see ImageGen.Codex)
		for pic: Variant in pictures:
			args.append("--image=" + String((pic as Dictionary)["to"]))
		args.append("--")
		if not resume.is_empty():
			args.append(resume)
		args.append("-")
		return args

	func resolve(job: Dictionary) -> String:
		return FileAccess.get_file_as_string(String(Backend.paths(job)["last"])).strip_edges()

	func sessions() -> bool:
		return true

	func session_of(job: Dictionary) -> String:
		for e: Variant in Grok.events(String(Backend.paths(job)["reply"])):
			if String((e as Dictionary).get("type", "")) == "thread.started":
				return str((e as Dictionary).get("thread_id", ""))
		return String(TextGen.session_in(job).get("id", ""))

	func usage_of(job: Dictionary) -> Dictionary:
		var out := {}
		for e: Variant in Grok.events(String(Backend.paths(job)["reply"])):
			if String((e as Dictionary).get("type", "")) == "turn.completed" and (e as Dictionary).get("usage") is Dictionary:
				var u: Dictionary = (e as Dictionary)["usage"]
				var cached := int(u.get("cached_input_tokens", 0))
				out = {"fresh": maxi(0, int(u.get("input_tokens", 0)) - cached), "cached": cached, "made": 0,
					"out": int(u.get("output_tokens", 0)), "usd": 0.0}
		return out

	func failure(job: Dictionary) -> String:
		var last := ImageGen.Codex.last_message(String(Backend.paths(job)["reply"]))
		if not last.is_empty():
			return last
		var err := FileAccess.get_file_as_string(String(Backend.paths(job)["log"])).strip_edges()
		if not err.is_empty():
			var lines := err.split("\n")
			return String(lines[lines.size() - 1]).substr(0, 240)
		return String(job.get("error", "codex finished without a reply"))

	## What Codex is doing, off its `--json` events. It says nothing while it reasons or paints (an item
	## is told when it starts or ends), so between items it is "working".
	func activity(job: Dictionary) -> Dictionary:
		return TextGen.follow(job, String(Backend.paths(job)["reply"]), Codex.read)

	## One `codex exec --json` event into [param now] (the painter's too: [method ImageGen.Codex.activity]).
	static func read(now: Dictionary, e: Dictionary) -> void:
		var item: Dictionary = e["item"] if e.get("item") is Dictionary else {}
		match String(e.get("type", "")):
			"turn.started":
				now["doing"] = "working"
			"item.started":
				match String(item.get("type", "")):
					"command_execution":
						now["doing"] = "running a command"
					"mcp_tool_call":
						now["doing"] = "calling " + TextGen.tool_name(String(item.get("tool", "a tool")))
					"web_search":
						now["doing"] = "searching the web"
					"reasoning":
						now["doing"] = "thinking"
			"item.completed":
				if String(item.get("type", "")) == "agent_message":
					now["chars"] = int(now["chars"]) + String(item.get("text", "")).length()
					TextGen.note_said(now, String(item.get("text", "")))
				now["doing"] = "working"
			"turn.completed", "turn.failed":
				now["doing"] = "finishing"


## xAI's Grok through the Grok Build CLI (`grok`), as a bare writer.
##
## Its system prompt is ghost's: an agent file beside the prompt (`agent.md`, `promptMode: full`) whose
## body is the system prompt. The message is a file the CLI reads itself (`--prompt-file`; `--verbatim`,
## so it is never parsed as a slash command). It has none of its own tools ([method argv]), and none of
## the author's setup comes along ([constant ISOLATION] and `skills: []`): Grok otherwise reads Claude
## Code's, Cursor's and Codex's instruction files, skills, hooks and MCP servers, and keeps a memory.
##
## The reply is the words after the run's last tool call, read off its event stream.
##
## Pictures are files it reads: headless Grok attaches nothing (`@path` arrives as text), so a job with
## pictures gets `read_file` and is told which files they are (Rules `agents/grok.writer_pictures`).
##
## Ghost's tools ([AgentTools]): the server is named in the agent file (`mcpServers`, a list); Grok
## reaches them as MCP tools (`search_tool` finds them, `use_tool` calls them). A returned picture
## reaches the model outside the 20 KB cap on a tool's text, which is raised for these runs ([constant
## TOOLS_ENV]). Calls are allowed by rule (`--allow MCPTool(ghost__*)`), since Grok's headless
## classifier refuses some.
##
## An agent file's body is a template (`${{ ... }}` is filled in), so a system prompt holding one leads
## the message instead, as Codex is sent its.
##
## No session is kept: Grok keeps every run and has no switch against it, so a finished run's sessions
## are deleted with `sessions delete` as the job's last steps ([method forget]) - unless the job keeps a
## `session`, started under its id (`-s`) and resumed by it (`--resume`), and left for the next turn. The
## painter ([ImageGen.Grok]) shares all of this.
class Grok:
	extends Backend

	## The tier is the reasoning effort, as Codex's: what is heard runs at the model's own default (Grok
	## recommends "high"), the bookkeeping at the lightest.
	const EFFORT := {"best": "", "fast": "low"}
	## The switches that leave the author's setup out of a run, set for that run alone: every source Grok
	## borrows from another agent (instructions, rules, skills, MCP servers, hooks, sessions), its memory,
	## workflows and helpers, and the update check.
	const ISOLATION := {
		"GROK_CLAUDE_AGENTS_ENABLED": "0", "GROK_CLAUDE_RULES_ENABLED": "0", "GROK_CLAUDE_SKILLS_ENABLED": "0",
		"GROK_CLAUDE_MCPS_ENABLED": "0", "GROK_CLAUDE_HOOKS_ENABLED": "0", "GROK_CLAUDE_SESSIONS_ENABLED": "0",
		"GROK_CURSOR_AGENTS_ENABLED": "0", "GROK_CURSOR_RULES_ENABLED": "0", "GROK_CURSOR_SKILLS_ENABLED": "0",
		"GROK_CURSOR_MCPS_ENABLED": "0", "GROK_CURSOR_HOOKS_ENABLED": "0", "GROK_CURSOR_SESSIONS_ENABLED": "0",
		"GROK_CODEX_AGENTS_ENABLED": "0", "GROK_CODEX_RULES_ENABLED": "0", "GROK_CODEX_SKILLS_ENABLED": "0",
		"GROK_CODEX_MCPS_ENABLED": "0", "GROK_CODEX_HOOKS_ENABLED": "0", "GROK_CODEX_SESSIONS_ENABLED": "0",
		"GROK_MEMORY": "0", "GROK_WORKFLOWS": "0", "GROK_SUBAGENTS": "0", "GROK_DISABLE_AUTOUPDATER": "1",
	}
	## What a run with ghost's tools adds to [constant ISOLATION]: room for a long tool answer's text
	## (Grok cuts one past 20 KB); pictures are not counted in it.
	const TOOLS_ENV := {"GROK_MAX_MCP_OUTPUT_BYTES": "200000"}
	## The name ghost's tool server has in an agent file, and the calls the rule allows.
	const SERVER := "ghost"
	## Grok's effort levels, lightest first: the order a picker lists a model's in.
	const LEVELS := ["none", "minimal", "low", "medium", "high", "xhigh", "max"]

	func binary() -> String:
		var p := Deps.resolve("grok")
		return p if not p.is_empty() else "grok"

	func available() -> bool:
		return Deps.has("grok")

	func takes_tools(_model := "") -> bool:
		return true

	func searches() -> bool:
		return true

	## `$GROK_HOME`, defaulting to ~/.grok like the CLI does.
	static func home() -> String:
		var h := OS.get_environment("GROK_HOME")
		return h if not h.is_empty() else Deps.home().path_join(".grok")

	## The models this installation has: the catalog the CLI keeps (`models_cache.json`, what `grok
	## models` prints), `{id: info}` in its own order; {} before the CLI has fetched one.
	static func catalog() -> Dictionary:
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(Grok.home().path_join("models_cache.json"))) != OK or not (j.data is Dictionary):
			return {}
		var out := {}
		var listed: Variant = (j.data as Dictionary).get("models", {})
		if listed is Dictionary:
			for id: Variant in listed:
				var m: Variant = (listed as Dictionary)[id]
				if m is Dictionary and (m as Dictionary).get("info") is Dictionary:
					out[String(id)] = (m as Dictionary)["info"]
		return out

	## The model a new session runs on: the author's (GROK_DEFAULT_MODEL, else `[models] default` in
	## config.toml), else the catalog's first; "" when there is none.
	static func default_model() -> String:
		var env := OS.get_environment("GROK_DEFAULT_MODEL")
		if not env.is_empty():
			return env
		var section := ""
		for line in FileAccess.get_file_as_string(Grok.home().path_join("config.toml")).split("\n"):
			var t := String(line).strip_edges()
			if t.begins_with("["):
				section = t
			elif section == "[models]" and (t.begins_with("default ") or t.begins_with("default=")):
				return t.get_slice("=", 1).get_slice("#", 0).strip_edges().trim_prefix("\"").trim_suffix("\"")
		var cat := Grok.catalog()
		return String(cat.keys()[0]) if not cat.is_empty() else ""

	## The picker's models: the default first (key "", labeled with the one it is), then the catalog's.
	## Hidden entries stay hidden.
	static func models() -> Array:
		var cat := Grok.catalog()
		var dflt := Grok.default_model()
		var name := (Grok.field(cat.get(dflt, {}), "name") if cat.has(dflt) else dflt)
		var out: Array = [{"key": "", "label": "Default" + ((" (%s)" % name) if not name.is_empty() else "")}]
		for id: Variant in cat:
			var info: Dictionary = cat[id]
			if not bool(info.get("hidden", false)):
				out.append({"key": String(id), "label": Grok.field(info, "name") if not Grok.field(info, "name").is_empty()
					else String(id)})
		return out

	## The efforts Grok offers [param model] (the default model's for ""), lightest first: the catalog's
	## `reasoning_efforts`, so a picker never offers a level the model would refuse. A model the catalog
	## does not list gets every level any listed model takes.
	static func levels(model := "") -> PackedStringArray:
		var cat := Grok.catalog()
		var want := model if not model.is_empty() else Grok.default_model()
		var every := {}
		var mine := {}
		for id: Variant in cat:
			for e: Variant in (cat[id] as Dictionary).get("reasoning_efforts", []):
				var k := str((e as Dictionary).get("id", "")) if e is Dictionary else str(e)
				if not k.is_empty():
					every[k] = true
					if String(id) == want:
						mine[k] = true
		var have := mine if not mine.is_empty() else every
		if have.is_empty():
			return PackedStringArray(["low", "medium", "high"])
		var out := PackedStringArray()
		for k: Variant in LEVELS:
			if have.has(k):
				out.append(k)
		for k: Variant in have:
			if not LEVELS.has(k):
				out.append(String(k))          # a model's own menu id ("deep"), after the levels
		return out

	## The effort [param model] runs at when none is asked for (the default model's for ""), "" when
	## the catalog does not say.
	static func own_effort(model := "") -> String:
		var want := model if not model.is_empty() else Grok.default_model()
		var v: Variant = (Grok.catalog().get(want, {}) as Dictionary).get("reasoning_effort")
		return "" if v == null else str(v)

	static func efforts(model := "") -> Array:
		var own := Grok.own_effort(model)
		return TextGen.effort_list(Grok.levels(model), "Default (%slow for designs)"
			% ((own + ", ") if not own.is_empty() else ""))

	## The agent file a run is started with: the frontmatter Grok reads it by, then [param body] - the
	## system prompt. [param bare] takes away the tools Grok adds to every agent (the image tools among
	## them, which a painter keeps). No skill is found, inherited or listed either way. [param tools_url]
	## names ghost's tool server, the run's only one ([constant SERVER]).
	static func agent_file(role: String, body: String, bare: bool, tools_url := "") -> String:
		var lines := PackedStringArray(["---", "name: ghost-" + role,
			"description: The %s for Ghost Notes." % role, "promptMode: full"])
		if bare:
			lines.append("injectDefaultTools: false")
		lines.append_array(["discoverSkills: false", "inheritSkills: false", "skills: []"])
		if not tools_url.is_empty():
			lines.append_array(["mcpServers:", "  - name: " + SERVER, "    type: http", "    url: " + JSON.stringify(tools_url)])
		lines.append_array(["---", "", body.strip_edges()])
		return "\n".join(lines) + "\n"

	static func agent_path(job: Dictionary) -> String:
		return String(job["dir"]).path_join("agent.md")

	## What every run shares, after its own flags: no memory, no helpers, no web but for a job that asks for it, the job's folder
	## as its workspace, and the model and effort chosen - else [param effort], else the model's own.
	static func common(job: Dictionary, effort: String) -> PackedStringArray:
		var args := PackedStringArray(["--no-memory", "--no-subagents", "--cwd", TextGen.cwd_of(job)])
		if not bool(job.get("web", false)):
			args.append("--disable-web-search")
		var session := TextGen.session_in(job)
		if not String(session.get("id", "")).is_empty():
			args.append_array(["--resume" if bool(session.get("resume", false)) else "-s", String(session["id"])])
		if not String(job.get("model", "")).is_empty():
			args.append_array(["-m", String(job["model"])])
		var e := String(job.get("effort", ""))
		if e.is_empty():
			e = effort
		if not e.is_empty():
			args.append_array(["--effort", e])
		return args

	func start(job: Dictionary) -> int:
		var p := Backend.paths(job)
		var m := Grok.compose(job)
		if not String(m["error"]).is_empty():
			job["error"] = m["error"]
			return -1
		for d: Dictionary in m["pictures"]:
			var img := TextGen.picture(String(d["from"]), bool(d["flip"]), int(d.get("edge", PICTURE_EDGE)))
			if img == null or not Files.save_image(img, String(d["to"])).is_empty():
				job["error"] = "could not prepare the picture %s" % String(d["from"]).get_file()
				return -1
		var url := String(job.get("tools_url", ""))
		for pair: Variant in [[p["prompt"], m["message"]], [p["system"], String(job.get("system", ""))],
				[Grok.agent_path(job), Grok.agent_file("writer", String(m["body"]), true, url)]]:
			var err := Files.write_text(String(pair[0]), String(pair[1]))
			if not err.is_empty():
				job["error"] = err
				return -1
		var env: Dictionary = ISOLATION.duplicate()
		if not url.is_empty():
			env.merge(TOOLS_ENV, true)
		job["step"] = "write"
		var pid := Subprocess.start_redirected(binary(), Grok.argv(job, not (m["pictures"] as Array).is_empty()),
			{"cwd": TextGen.cwd_of(job), "out": String(p["reply"]), "err": String(p["log"]), "env": env},
			"grok writer")
		if pid <= 0:
			job["error"] = "could not start grok (is the Grok Build CLI installed and logged in?)"
		return pid

	## The message (`message`, written to prompt.txt - exactly what the CLI reads): a system prompt that
	## cannot be the agent file's body ahead of everything, then which picture is which file, then the
	## prompt; the agent file's `body`; and the pictures to prepare, `{from, flip, to}`, in that order.
	## `error` names a picture that cannot be read.
	static func compose(job: Dictionary) -> Dictionary:
		var sys := String(job.get("system", "")).strip_edges()
		var fold := sys.contains("${{")
		var pictures: Array = []
		var listed: Array = []
		for d: Dictionary in job.get("images", []):
			var from := String(d.get("path", ""))
			if not FileAccess.file_exists(from):
				return {"error": "could not read the picture %s" % from.get_file(), "message": "", "body": "", "pictures": []}
			var to := String(job["dir"]).path_join("picture_%d.jpg" % (pictures.size() + 1))
			pictures.append({"from": from, "flip": bool(d.get("flip", false)), "edge": int(d.get("edge", PICTURE_EDGE)),
				"to": to})
			listed.append({"n": pictures.size(), "label": String(d.get("label", "")).trim_suffix(":"), "path": to})
		var head := PackedStringArray()
		if fold:
			head.append(sys)
		if not listed.is_empty():
			head.append(Rules.say("agents/grok.writer_pictures", {"pictures": listed}))
		var prompt := String(job.get("prompt", ""))
		return {"error": "", "pictures": pictures,
			"body": sys if not (fold or sys.is_empty()) else Rules.say("agents/grok.writer"),
			"message": ("\n\n".join(head) + "\n\n---\n\n" + prompt) if not head.is_empty() else prompt}

	## Flags and paths only; the message is in its file. A writer's own tools: `read_file` for its
	## pictures, or none (the allowlist names it, then the denylist takes it back: an empty `--tools` is no
	## allowlist at all). The two MCP tools every allowlist keeps stay only for a job with ghost's tools,
	## whose calls are then allowed by rule.
	static func argv(job: Dictionary, pictures: bool) -> PackedStringArray:
		var tools := not String(job.get("tools_url", "")).is_empty()
		var deny := PackedStringArray([] if pictures else ["read_file"])
		if not tools:
			deny.append_array(["search_tool", "use_tool"])
		var args := PackedStringArray(["--agent", Grok.agent_path(job),
			"--prompt-file", String(Backend.paths(job)["prompt"]), "--verbatim",
			"--tools", "read_file,web_search" if bool(job.get("web", false)) else "read_file"])
		if not deny.is_empty():
			args.append_array(["--disallowed-tools", ",".join(deny)])
		if tools:
			args.append_array(["--allow", "MCPTool(%s__*)" % SERVER])
		args.append_array(Grok.common(job, String(EFFORT.get(String(job.get("tier", "best")), ""))))
		args.append_array(["--output-format", "streaming-json"])
		return args

	## A field of what the CLI wrote, as text: "" for a missing or null one (its streams carry
	## `"status": null` while a tool runs, and `String(null)` is a script error).
	static func field(d: Variant, key: String) -> String:
		var v: Variant = (d as Dictionary).get(key) if d is Dictionary else null
		return "" if v == null else str(v)

	## What Grok is doing, off its stream: it streams its thinking and words as they come.
	func activity(job: Dictionary) -> Dictionary:
		var now := TextGen.follow(job, String(Backend.paths(job)["reply"]), Grok.read)
		if String(job.get("step", "")) == "forget":
			now["doing"] = "finishing"
		return now

	## One `--output-format streaming-json` event into [param now] (the painter's too).
	static func read(now: Dictionary, e: Dictionary) -> void:
		match Grok.field(e, "type"):
			"thought":
				now["doing"] = "thinking"
				now["tokens"] = int(now["tokens"]) + Grok.field(e, "data").length() / 4    # ~4 characters a token
			"text":
				now["doing"] = "writing"
				now["chars"] = int(now["chars"]) + Grok.field(e, "data").length()
				now["_words"] = String(now.get("_words", "")) + Grok.field(e, "data")
			"tool_call":
				TextGen.note_said(now, String(now.get("_words", "")))
				now["_words"] = ""
				var tool := Grok.field(e, "toolName")
				match tool:
					"use_tool":
						now["doing"] = "calling " + TextGen.tool_name(Grok.field(e.get("rawInput"), "tool_name"))
					"search_tool":
						now["doing"] = "finding its tools"
					"read_file":
						now["doing"] = "looking at a picture"
					"image_gen", "image_edit":
						now["doing"] = "painting"
					_:
						now["doing"] = "using " + tool
			"tool_call_update":
				if Grok.field(e, "status") in ["completed", "failed"]:
					now["doing"] = "thinking"
			"end":
				TextGen.note_said(now, String(now.get("_words", "")))
				now["_words"] = ""
				now["doing"] = "finishing"

	## A JSON-lines file's objects, quietly.
	static func events(path: String) -> Array:
		var out: Array = []
		if path.is_empty() or not FileAccess.file_exists(path):
			return out
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var t := String(line).strip_edges()
			if not t.begins_with("{"):
				continue
			var j := JSON.new()
			if j.parse(t) == OK and j.data is Dictionary:
				out.append(j.data)
		return out

	## What a run said, off its `--output-format streaming-json` stream: `said`, the words after its last
	## tool call; `stop` and `session`, from its `end` event; `error`, from an `error` event.
	static func outcome(path: String) -> Dictionary:
		var said := ""
		var out := {"said": "", "stop": "", "session": "", "error": ""}
		for ev: Variant in Grok.events(path):
			match Grok.field(ev, "type"):
				"text":
					said += Grok.field(ev, "data")
				"tool_call":
					said = ""
				"end":
					out["stop"] = Grok.field(ev, "stopReason")
					out["session"] = Grok.field(ev, "sessionId")
				"error":
					out["error"] = Grok.field(ev, "message")
		out["said"] = said.strip_edges()
		return out

	func advance(job: Dictionary) -> int:
		if not TextGen.session_in(job).is_empty():
			return 0                       # kept for the conversation's next turn
		if String(job.get("step", "")) == "write":
			job["sessions"] = Grok.sessions_of(String(job["dir"]),
				String(Grok.outcome(String(Backend.paths(job)["reply"]))["session"]))
		return Grok.forget(job, binary())

	func sessions() -> bool:
		return true

	func session_of(job: Dictionary) -> String:
		var said := String(Grok.outcome(String(Backend.paths(job)["reply"]))["session"])
		return said if not said.is_empty() else String(TextGen.session_in(job).get("id", ""))

	func resolve(job: Dictionary) -> String:
		var o := Grok.outcome(String(Backend.paths(job)["reply"]))
		return String(o["said"]) if String(o["stop"]) == "end_turn" else ""

	func failure(job: Dictionary) -> String:
		if job.has("error"):
			return String(job["error"])
		var o := Grok.outcome(String(Backend.paths(job)["reply"]))
		if not String(o["error"]).is_empty():
			return String(o["error"]).strip_edges().substr(0, 240)
		var stop := String(o["stop"])
		if not stop.is_empty() and stop != "end_turn":
			return "grok stopped: %s" % stop.replace("_", " ")
		var err := FileAccess.get_file_as_string(String(Backend.paths(job)["log"])).strip_edges()
		if not err.is_empty():
			var lines := err.split("\n")
			return String(lines[lines.size() - 1]).substr(0, 240)
		return "grok finished without a reply"

	## The folder Grok keeps a working directory's sessions in (`sessions/<the path, URL-encoded>`); "" for
	## no directory.
	static func group_of(dir: String) -> String:
		return "" if dir.is_empty() else Grok.home().path_join("sessions").path_join(dir.uri_encode())

	## A session id as Grok names one - nothing else is handed to `sessions delete`.
	static func is_session_id(s: String) -> bool:
		return s.length() >= 8 and RegEx.create_from_string("^[0-9A-Za-z-]+$").search(s) != null

	## The sessions a run left: the one its reply names, and any other in the folder Grok keeps for the
	## job's directory (a run that failed before replying names none).
	static func sessions_of(dir: String, named: String) -> Array:
		var out: Array = []
		if Grok.is_session_id(named):
			out.append(named)
		var g := Grok.group_of(dir)
		if not g.is_empty() and DirAccess.dir_exists_absolute(g):
			for s in DirAccess.get_directories_at(g):
				if Grok.is_session_id(s) and not out.has(s):
					out.append(s)
		return out

	## The job's last steps, one per session in `job.sessions`: `grok sessions delete`, which also takes the
	## session out of Grok's search index. Once none is left, the job directory's own folder goes too.
	## Returns the next step's pid, or 0 when there is none. Best effort: a session that stays costs disk,
	## never the job.
	static func forget(job: Dictionary, bin: String) -> int:
		var left: Array = job.get("sessions", [])
		while not left.is_empty():
			var id := String(left.pop_front())
			job["step"] = "forget"
			var dir := String(job["dir"])
			var pid := Subprocess.start_redirected(bin, PackedStringArray(["sessions", "delete", id]),
				{"cwd": dir, "out": dir.path_join("forget.log"), "err": dir.path_join("forget_err.log")}, "grok forget")
			if pid > 0:
				return pid
		Grok.clear_group(String(job.get("dir", "")))
		return 0

	## The folder Grok keeps for [param dir], removed once no session is left in it.
	static func clear_group(dir: String) -> void:
		var g := Grok.group_of(dir)
		if g.is_empty() or not DirAccess.dir_exists_absolute(g) or not DirAccess.get_directories_at(g).is_empty():
			return
		Files.remove_tree(g)


## Meta's Muse through the Muse CLI (`muse exec`), as a bare writer.
##
## The prompt reaches the CLI from a file it reads itself (`--prompt-file`), never argv or stdin, and
## the reply is the run's last event off its JSON-lines stream (`--json`, the MSP wire schema). A job
## keeping a `session` starts under its id (`--session-id`) and is continued under the same id, since a
## session created in another workspace is refused there - so a conversation's runs share one `cwd`,
## while each keeps its own `dir`. A stateless run logs no session (`--no-session-log`).
##
## The system prompt leads the message, after [constant ONLY_THIS]. Pictures go as `--image` files,
## prepared as Codex is sent them ([method TextGen.picture]) and named in order ahead of the prompt.
## Ghost's tools ([AgentTools]) are one server named in a per-run override (`-c mcpServers.ghost.url=...`),
## the token in an environment variable set for this run alone ([constant TOOLS_ENV]), so no argv holds
## it. A run nobody can answer asks nothing and waits on nobody (`--yolo`, `--disable-request-user-input`),
## and brings none of the author's setup (`--no-foreign-personal-context`, `--disable-reminders`).
class Muse:
	extends Backend

	## What an agent with tools is told before anything else.
	const ONLY_THIS := ("You are writing, not working: everything you need is in this message and the "
		+ "pictures attached to it. Do not run commands, and do not open, list or read any file - "
		+ "in this folder or anywhere else. Reply with the text asked for and nothing else.")
	## The environment variable a run with ghost's tools reads their URL from.
	const TOOLS_ENV := "GHOST_TOOLS_URL"
	## The model a tier runs on: Spark for what is heard, Ember for the bookkeeping.
	const MODELS := {"best": "muse-spark-1.3", "fast": "muse-ember-1.1"}
	## The tier when nothing is chosen: the CLI's own default (high), the lightest for designs.
	const EFFORT := {"best": "", "fast": "low"}
	## The effort levels the CLI takes, lightest first: the order a picker lists them in.
	const EFFORTS := ["minimal", "low", "medium", "high", "xhigh", "max", "ultra"]

	func binary() -> String:
		var p := Deps.resolve("muse")
		return p if not p.is_empty() else "muse"

	func available() -> bool:
		return Deps.has("muse")

	func takes_tools(_model := "") -> bool:
		return true

	func searches() -> bool:
		return true

	func sessions() -> bool:
		return true

	## The models Muse offers, as a picker shows them: `[{key, label}]`, the default first (key "",
	## labelled with the tier it runs - Spark for what is heard, Ember for the bookkeeping).
	static func models() -> Array:
		return [{"key": "", "label": "Default (Spark)"},
			{"key": "muse-spark-1.3", "label": "Muse Spark 1.3"},
			{"key": "muse-spark-1.2", "label": "Muse Spark 1.2"},
			{"key": "muse-ember-1.1", "label": "Muse Ember 1.1"},
			{"key": "muse-ember-1.0", "label": "Muse Ember 1.0"},
			{"key": "muse-wonder-1.0", "label": "Muse Wonder 1.0"}]

	static func efforts(_model := "") -> Array:
		return TextGen.effort_list(EFFORTS, "Default (high, low for designs)")

	## The model a job runs on: the one chosen for it, else its tier's.
	static func model_of(job: Dictionary) -> String:
		var chosen := String(job.get("model", ""))
		return chosen if not chosen.is_empty() else String(MODELS.get(String(job.get("tier", "best")), MODELS["best"]))

	## The effort a job runs at: the one chosen for it, else its tier's - the CLI's own where that is
	## empty too, so "Default" is never named twice.
	static func effort_of(job: Dictionary) -> String:
		var chosen := String(job.get("effort", ""))
		return chosen if not chosen.is_empty() else String(EFFORT.get(String(job.get("tier", "best")), ""))

	func start(job: Dictionary) -> int:
		var p := Backend.paths(job)
		var m := Muse.compose(job)
		if not String(m["error"]).is_empty():
			job["error"] = m["error"]
			return -1
		for d: Dictionary in m["pictures"]:
			var img := TextGen.picture(String(d["from"]), bool(d["flip"]), int(d.get("edge", PICTURE_EDGE)))
			if img == null or not Files.save_image(img, String(d["to"])).is_empty():
				job["error"] = "could not prepare the picture %s" % String(d["from"]).get_file()
				return -1
		for pair: Variant in [[p["prompt"], m["prompt"]], [p["system"], String(job.get("system", ""))]]:
			var err := Files.write_text(String(pair[0]), String(pair[1]))
			if not err.is_empty():
				job["error"] = err
				return -1
		var url := String(job.get("tools_url", ""))
		#No stdin: the CLI reads the prompt from its file, and an unread stdin left open would sit
		#there for a run that never asks for it.
		var pid := Subprocess.start_redirected(binary(), Muse.argv(job, m["pictures"]),
			{"cwd": TextGen.cwd_of(job), "out": String(p["reply"]), "err": String(p["log"]),
			"env": {TOOLS_ENV: url} if not url.is_empty() else {}},
			"muse writer")
		if pid <= 0:
			job["error"] = "could not start muse (is the Muse CLI installed and logged in?)"
		return pid

	## The message: what an agent with tools is told first, the system prompt, which picture is which,
	## then the prompt - and the pictures to attach, `{from, flip, to}`, in that order. `error` names a
	## picture that could not be read: a writer told to talk about a card it was never sent would make it up.
	static func compose(job: Dictionary) -> Dictionary:
		var head := PackedStringArray([ONLY_THIS])
		var sys := String(job.get("system", "")).strip_edges()
		if not sys.is_empty():
			head.append(sys)
		if bool(TextGen.session_in(job).get("resume", false)):
			head.clear()                   # the session holds them from its first message
		var pictures: Array = []
		var lines := PackedStringArray()
		for d: Dictionary in job.get("images", []):
			var from := String(d.get("path", ""))
			if not FileAccess.file_exists(from):
				return {"error": "could not read the picture %s" % from.get_file(), "prompt": "", "pictures": []}
			pictures.append({"from": from, "flip": bool(d.get("flip", false)), "edge": int(d.get("edge", PICTURE_EDGE)),
				"to": String(job["dir"]).path_join("picture_%d.jpg" % (pictures.size() + 1))})
			lines.append("Attached picture %d - %s" % [pictures.size(), String(d.get("label", "")).trim_suffix(":")])
		var body := ("\n\n".join(head) + "\n\n---\n\n") if not head.is_empty() else ""
		if not lines.is_empty():
			body += "\n".join(lines) + "\n\n"
		return {"error": "", "prompt": body + String(job.get("prompt", "")), "pictures": pictures}

	## Flags and paths only: the prompt is in its file, the tools' token in the environment, never argv.
	static func argv(job: Dictionary, pictures: Array) -> PackedStringArray:
		var args := PackedStringArray(["exec", "--json", "--prompt-file", String(Backend.paths(job)["prompt"]),
			"--yolo", "--disable-request-user-input",
			"--no-foreign-personal-context", "--disable-reminders"])
		var session := TextGen.session_in(job)
		if session.is_empty():
			args.append("--no-session-log")
		else:
			args.append_array(["--session-id", String(session.get("id", ""))])
		args.append_array(["-m", Muse.model_of(job)])
		var effort := Muse.effort_of(job)
		if not effort.is_empty():
			args.append_array(["--reasoning-effort", effort])
		if not bool(job.get("web", false)):
			args.append("--disable-web-tools")
		if not String(job.get("tools_url", "")).is_empty():
			args.append_array(["-c", "mcpServers.ghost.url=${%s}" % TOOLS_ENV])
		for pic: Variant in pictures:
			args.append("--image=" + String((pic as Dictionary)["to"]))
		return args

	func session_of(job: Dictionary) -> String:
		for e: Variant in Muse.events(String(Backend.paths(job)["reply"])):
			var stream: Dictionary = (e as Dictionary).get("stream", {}) \
				if (e as Dictionary).get("stream") is Dictionary else {}
			if String(stream.get("kind", "")) == "session" and not String(stream.get("id", "")).is_empty():
				return str(stream["id"])
		return String(TextGen.session_in(job).get("id", ""))

	func usage_of(job: Dictionary) -> Dictionary:
		var out := {}
		for e: Variant in Muse.events(String(Backend.paths(job)["reply"])):
			if String((e as Dictionary).get("payload_type", "")) == "run.usage":
				var body: Dictionary = (e as Dictionary).get("payload", {}) \
					if (e as Dictionary).get("payload") is Dictionary else {}
				for m: Variant in body.get("models", []):
					if m is Dictionary:
						var cached := int((m as Dictionary).get("cached_tokens", 0))
						out = {"fresh": int(out.get("fresh", 0)) + int((m as Dictionary).get("input_tokens", 0)) - cached,
							"cached": int(out.get("cached", 0)) + cached, "made": 0,
							"out": int(out.get("out", 0)) + int((m as Dictionary).get("output_tokens", 0)),
							"usd": 0.0}
		return out

	func resolve(job: Dictionary) -> String:
		return Muse.reply_text(String(Backend.paths(job)["reply"]))

	## The words of the run's last event, when it ended done; "" for anything else.
	static func reply_text(path: String) -> String:
		var said := ""
		for e: Variant in Muse.events(path):
			if String((e as Dictionary).get("payload_type", "")) in ["run.terminal.completed", "run.terminal.failed"]:
				var body: Dictionary = (e as Dictionary).get("payload", {}) \
					if (e as Dictionary).get("payload") is Dictionary else {}
				said = String(body.get("text", "")).strip_edges() \
					if String((e as Dictionary).get("payload_type", "")) == "run.terminal.completed" else ""
		return said

	func failure(job: Dictionary) -> String:
		if job.has("error"):
			return String(job["error"])
		for e: Variant in Muse.events(String(Backend.paths(job)["reply"])):
			if String((e as Dictionary).get("payload_type", "")) == "run.terminal.failed":
				var body: Dictionary = (e as Dictionary).get("payload", {}) \
					if (e as Dictionary).get("payload") is Dictionary else {}
				var why := String(body.get("reason", "")).strip_edges()
				if not why.is_empty():
					return why.substr(0, 240)
		var err := FileAccess.get_file_as_string(String(Backend.paths(job)["log"])).strip_edges()
		if not err.is_empty():
			var lines := err.split("\n")
			return String(lines[lines.size() - 1]).substr(0, 240)
		return "muse finished without a reply"

	## What Muse is doing, off its stream as it grows. Its words arrive in deltas; what it calls
	## beside them arrives as lifecycle events.
	func activity(job: Dictionary) -> Dictionary:
		return TextGen.follow(job, String(Backend.paths(job)["reply"]), Muse.read)

	## One MSP wire event into [param now] (see [method TextGen.follow]).
	static func read(now: Dictionary, e: Dictionary) -> void:
		var body: Dictionary = e.get("payload", {}) if e.get("payload") is Dictionary else {}
		match String(e.get("payload_type", "")):
			"turn.input.user", "run.lifecycle.started":
				now["doing"] = "working"
			"run.output.delta":
				now["doing"] = "writing"
				now["chars"] = int(now["chars"]) + String(body.get("text", "")).length()
				TextGen.note_said(now, String(body.get("text", "")))
			"task.lifecycle.side_effect_intent":
				var op := String(body.get("operation", ""))
				if op.begins_with("model.") or op.begins_with("reminder."):
					now["doing"] = "thinking"
				else:
					now["doing"] = "calling " + TextGen.tool_name(op)
			"run.terminal.completed", "run.terminal.failed":
				now["doing"] = "finishing"

	## A JSON-lines file's objects, quietly ([method Grok.events]).
	static func events(path: String) -> Array:
		return TextGen.Grok.events(path)


## Models on Amazon Bedrock, through the AWS CLI: Amazon's own Nova (the default) and the open models
## Bedrock hosts, run on the machine's AWS credentials and region (`aws configure`), billed per token to
## that account.
##
## One `bedrock-runtime converse` call per job. Its whole request - system prompt, pictures (JPEG,
## base64) and prompt - is a JSON file the CLI reads itself (`--cli-input-json file://...`), so nothing
## the author wrote is in argv. `--cli-binary-format base64` is explicit because a `cli_binary_format =
## raw-in-base64-out` in the user's config would send the base64 as the bytes themselves.
##
## Which models, and where to call them, is the account's own answer: [BedrockCatalog]. A model is kept
## by its base id and called on its route, in the region that serves it; a job finding no fresh catalog
## looks it up first, as steps of its own ([method advance]).
##
## Converse evens out most differences between providers; the two that remain are retried as steps: a
## model that takes no system prompt is sent it at the head of the message, and one whose output limit
## is under [constant MAX_TOKENS] is asked again inside it.
class Bedrock:
	extends Backend

	const Catalog := preload("res://src/agent/bedrock_catalog.gd")
	## The model per tier: Amazon's newest for what is heard, its cheaper one for bookkeeping. Both see
	## pictures.
	const MODELS := {"best": "amazon.nova-2-lite-v1:0", "fast": "amazon.nova-lite-v1:0"}
	## Nova 1 models stop at 10K output tokens (Nova 2 Lite at 64K); a card show's plan runs to ~6K.
	const MAX_TOKENS := 10000
	## Where a request's prefix may be read from the provider's cache on the next call.
	const CACHE := {"cachePoint": {"type": "default"}}
	## Nova 2's extended thinking (`reasoningConfig.maxReasoningEffort`), off unless asked for; no
	## other Amazon model takes it. Its tokens bill as output.
	const EFFORTS := ["low", "medium", "high"]
	## What the model picker offers before the account has been asked; the catalog replaces it.
	const SEED := [
		{"id": "amazon.nova-2-lite-v1:0", "name": "Nova 2 Lite", "provider": "Amazon", "images": true},
		{"id": "amazon.nova-pro-v1:0", "name": "Nova Pro", "provider": "Amazon", "images": true},
		{"id": "amazon.nova-lite-v1:0", "name": "Nova Lite", "provider": "Amazon", "images": true},
		{"id": "amazon.nova-micro-v1:0", "name": "Nova Micro", "provider": "Amazon", "images": false},
	]

	func binary() -> String:
		var p := Deps.resolve("aws")
		return p if not p.is_empty() else "aws"

	func available() -> bool:
		return Deps.has("aws")

	## Converse calls tools itself: a job's tools are answered inside the app, a turn a step ([method tool_turn]). A model known
	## to take none (one that refused them is marked so, and the picker says it) is asked in one reply.
	func takes_tools(model := "") -> bool:
		return Bedrock.known(Bedrock.model_of({"model": model}), "tools")

	## The account's text models when it has been asked, else [constant SEED].
	static func listed() -> Array:
		var list := Catalog.models("TEXT")
		return list if not list.is_empty() else SEED

	static func models() -> Array:
		var out: Array = [{"key": "", "label": "Default (%s)" % Bedrock.name_of(MODELS["best"])}]
		for d: Dictionary in Bedrock.listed():
			out.append({"key": String(d["id"]), "label": Catalog.label(d)
				+ ("" if bool(d.get("images", true)) else " (text only)")
					+ ("" if bool(d.get("tools", true)) else " (no tools)")})
		return out

	## Whether a model (a base id or a route) thinks when asked: Nova 2's.
	static func thinks(id: String) -> bool:
		return id.contains("nova-2")

	static func efforts(model := "") -> Array:
		var id := model if not model.is_empty() else String(MODELS["best"])
		return TextGen.effort_list(EFFORTS if Bedrock.thinks(id) else [], "Default (off)")

	static func name_of(id: String) -> String:
		for m: Variant in Bedrock.listed() + SEED:
			if String((m as Dictionary)["id"]) == id:
				return Catalog.label(m)
		return id

	## The base model a job runs on: the one chosen for it, else its tier's.
	static func model_of(job: Dictionary) -> String:
		var chosen := String(job.get("model", ""))
		return chosen if not chosen.is_empty() else String(MODELS.get(String(job.get("tier", "best")), MODELS["best"]))

	## False only for a model known to read text alone.
	static func sees_pictures(id: String) -> bool:
		return Bedrock.known(id, "images")

	## Whether model [param id] takes [param what] (`images`, `tools`): true unless its catalog entry says it does not.
	static func known(id: String, what: String) -> bool:
		for m: Variant in Bedrock.listed() + SEED:
			if String((m as Dictionary)["id"]) == id:
				return bool((m as Dictionary).get(what, true))
		return true

	func start(job: Dictionary) -> int:
		var model := Bedrock.model_of(job)
		if not (job.get("images", []) as Array).is_empty() and not Bedrock.sees_pictures(model):
			job["error"] = "%s reads text only, and this job sends pictures - choose another model" % Bedrock.name_of(model)
			return -1
		var m := Bedrock.compose(job)
		if not String(m["error"]).is_empty():
			job["error"] = m["error"]
			return -1
		var url := String(job.get("tools_url", ""))
		if not url.is_empty():
			job["tools"] = Bedrock.tool_specs(AgentTools.listed(url))
			if (job["tools"] as Array).is_empty():
				job["error"] = "this job's tools were closed before it started"
				return -1
			job["system"] = (String(job.get("system", "")) + "\n\n" + AgentTools.told(url)).strip_edges()
		var p := Backend.paths(job)
		for pair: Variant in [["prompt", m["shown"]], ["system", String(job.get("system", ""))]]:
			var err := Files.write_text(String(p[pair[0]]), String(pair[1]))
			if not err.is_empty():
				job["error"] = err
				return -1
		job["content"] = m["content"]
		job["max_tokens"] = MAX_TOKENS
		job["catalog"] = Catalog.fresh()
		if (job["catalog"] as Dictionary).is_empty():
			return Catalog.start_lookup(job, binary())
		return _converse(job)

	## After a step: the next lookup, the call itself, or the call again where a retry applies.
	func advance(job: Dictionary) -> int:
		match String(job.get("step", "")):
			"lookup":
				var next := Catalog.after_lookup(job, binary())
				return _converse(job) if next == 0 else maxi(next, 0)
			"converse":
				var reply := Provision.read_json(String(Backend.paths(job)["reply"]))
				if not reply.is_empty():
					return tool_turn(job, reply) if String(reply.get("stopReason", "")) == "tool_use" else 0
				match Bedrock.retry_of(job, Catalog.cli_error(String(Backend.paths(job)["log"]))):
					"fold":
						job["fold"] = true
						return _converse(job)
					"cap":
						job["max_tokens"] = Bedrock.output_cap(Catalog.cli_error(String(Backend.paths(job)["log"])),
							int(job["max_tokens"]))
						return _converse(job)
			"tools":
				return _converse(job)
		return 0

	## A reply asking for tools: its turn and the tools' answers join the conversation (`turns`), and the next call goes out once
	## every tool has answered - frames later where a tool takes them, the job `away` meanwhile. 0 with `error` set where the loop
	## cannot go on: tools closed, a reply naming none, or calls asked past the most a job may make.
	func tool_turn(job: Dictionary, reply: Dictionary) -> int:
		var url := String(job.get("tools_url", ""))
		var msg: Dictionary = (reply.get("output", {}) as Dictionary).get("message", {})
		var name := Bedrock.name_of(Bedrock.model_of(job))
		if AgentTools.calls(url) < 0 or not (msg.get("content", []) as Array).any(
				func(c: Variant) -> bool: return c is Dictionary and (c as Dictionary).has("toolUse")):
			job["error"] = "%s asked for a tool this job no longer offers" % name
			return 0
		if AgentTools.calls(url) > AgentTools.MAX_CALLS:
			job["error"] = "%s went on calling tools past the %d a job may make" % [name, AgentTools.MAX_CALLS]
			return 0
		Bedrock.said_usage(job, reply)
		Files.remove(String(Backend.paths(job)["reply"]))
		job["step"] = "tools"
		job["away"] = true
		Bedrock._use_tools(job, msg)
		return 0 if bool(job["away"]) else _converse(job)

	## Each tool the turn [param msg] calls, in order, answered inside the app; the turn and the answers then join `turns` and the
	## job is no longer `away`. Nothing goes on for a job ended meanwhile.
	static func _use_tools(job: Dictionary, msg: Dictionary) -> void:
		var url := String(job["tools_url"])
		var inside := Bedrock.nova_or_claude(Bedrock.model_of(job))
		var answers: Array = []
		var after: Array = []
		for c: Variant in msg.get("content", []):
			var use: Dictionary = (c as Dictionary).get("toolUse", {}) if c is Dictionary else {}
			if use.is_empty():
				continue
			TextGen.now_of(job)["doing"] = "using " + String(use.get("name", ""))
			var out: Dictionary = await AgentTools.answer(url, String(use.get("name", "")),
				use.get("input", {}) if use.get("input") is Dictionary else {})
			if bool(job.get("ended", false)):
				return
			answers.append(Bedrock.tool_result(String(use.get("toolUseId", "")), out, inside, after))
		job["turns"] = (job.get("turns", []) as Array) + [msg, {"role": "user", "content": answers + after}]
		job["away"] = false

	## A tool's answer ([method AgentTools.answer]'s MCP content) as a Converse `toolResult`: its words, and its pictures inside
	## it where [param inside] (Nova and Claude take one there), else added to [param after] (the blocks that follow the turn's
	## answers, as any model that sees pictures takes them) and named in its words.
	static func tool_result(id: String, out: Dictionary, inside: bool, after: Array) -> Dictionary:
		var blocks: Array = []
		var later := 0
		for c: Variant in out.get("content", []):
			var d: Dictionary = c if c is Dictionary else {}
			if String(d.get("type", "")) == "image":
				var pic := {"image": {"format": "jpeg", "source": {"bytes": String(d.get("data", ""))}}}
				if inside:
					blocks.append(pic)
				else:
					after.append(pic)
					later += 1
			elif not String(d.get("text", "")).strip_edges().is_empty():
				blocks.append({"text": String(d["text"])})
		if later > 0:
			blocks.append({"text": AgentToolset.shared("pictures_after", {"count": later, "one": later == 1})})
		if blocks.is_empty():
			blocks.append({"text": AgentToolset.shared("said_nothing")})
		return {"toolResult": {"toolUseId": id, "content": blocks}}

	## MCP tool descriptors ([method AgentTools.listed]) as Converse `toolSpec`s.
	static func tool_specs(listed: Array) -> Array:
		var out: Array = []
		for d: Dictionary in listed:
			var schema: Dictionary = d.get("inputSchema", {}) if d.get("inputSchema") is Dictionary else {}
			var said := String(d.get("description", "")).strip_edges()
			out.append({"toolSpec": {"name": String(d.get("name", "")), "description": said if not said.is_empty()
				else String(d.get("name", "")), "inputSchema": {"json": schema if not schema.is_empty()
				else {"type": "object", "properties": {}}}}})
		return out

	## Whether a model takes a cache point and a picture inside a tool's answer: Amazon's Nova and Anthropic's Claude.
	static func nova_or_claude(id: String) -> bool:
		return id.contains("amazon.nova") or id.contains("anthropic.claude")

	## A call's cost in the log: tokens in (those read from the cache and written to it among them) and out.
	static func said_usage(job: Dictionary, reply: Dictionary) -> void:
		var u: Dictionary = reply.get("usage", {})
		print("ghost: %s wrote %d tokens from %d, %d of them from the cache and %d into it (%s)" % [
			Bedrock.name_of(Bedrock.model_of(job)), int(u.get("outputTokens", 0)), int(u.get("inputTokens", 0))
			+ int(u.get("cacheReadInputTokens", 0)) + int(u.get("cacheWriteInputTokens", 0)),
				int(u.get("cacheReadInputTokens", 0)),
			int(u.get("cacheWriteInputTokens", 0)), String(job.get("route", ""))])

	## What to do about a failed call, from the CLI's complaint: "fold" (the model takes no system prompt -
	## send it in the message), "cap" (ask inside the model's own output limit) or "". Each is tried once.
	static func retry_of(job: Dictionary, why: String) -> String:
		var t := why.to_lower()
		if t.contains("system message") and not bool(job.get("fold", false)) \
				and not String(job.get("system", "")).strip_edges().is_empty():
			return "fold"
		if Bedrock.output_cap(why, int(job.get("max_tokens", MAX_TOKENS))) > 0:
			return "cap"
		return ""

	## The output limit a refusal names ("... is not less or equal to 4096"): the largest number in
	## it under [param asked], when the complaint is about the token limit at all; else 0.
	static func output_cap(why: String, asked: int) -> int:
		var t := why.to_lower()
		if not (t.contains("max_tokens") or t.contains("maxtokens") or t.contains("max tokens") or t.contains("maximum tokens")):
			return 0
		var best := 0
		for m in RegEx.create_from_string("\\d+").search_all(t):
			var n := int(m.get_string())
			if n >= 256 and n < asked and n > best:
				best = n
		return best

	## What it is doing: Converse answers all at once, so its step is all there is to say.
	func activity(job: Dictionary) -> Dictionary:
		var now := TextGen.now_of(job, "working")
		match String(job.get("step", "")):
			"lookup":
				now["doing"] = "looking up its models"
			"converse":
				now["doing"] = "waiting for " + Bedrock.bare_name(Bedrock.model_of(job))
		return now

	## A model's own name, with no provider before it ("Nova Pro").
	static func bare_name(id: String) -> String:
		for m: Variant in Bedrock.listed() + SEED:
			if String((m as Dictionary)["id"]) == id:
				return String((m as Dictionary).get("name", id))
		return id

	func _converse(job: Dictionary) -> int:
		job["step"] = "converse"
		var p := Backend.paths(job)
		var model := Bedrock.model_of(job)
		var e := Catalog.entry(job.get("catalog", {}), model)
		if e.is_empty():
			job["error"] = "%s is not offered to this AWS account in any region it reaches" % Bedrock.name_of(model)
			return -1
		job["route"] = "%s in %s" % [String(e["route"]), String(e["region"])]
		var req := Bedrock.request(String(e["route"]), String(job.get("system", "")), job.get("content", []),
			int(job.get("max_tokens", MAX_TOKENS)), bool(job.get("fold", false)), String(job.get("effort", "")),
			job.get("turns", []), job.get("tools", []))
		var err := Files.write_text(String(p["input"]), JSON.stringify(req))
		if not err.is_empty():
			job["error"] = err
			return -1
		return Catalog.run(job, binary(), Bedrock.argv(String(p["input"]), String(e["region"])),
			String(p["reply"]), String(p["log"]), "bedrock writer")

	## The message: each picture under its label, then the prompt, as Converse content blocks (`content`),
	## and the record a person reads (`shown`). `error` names a picture that could not be read.
	static func compose(job: Dictionary) -> Dictionary:
		var content: Array = []
		var record := PackedStringArray()
		for d: Dictionary in job.get("images", []):
			var block := Bedrock.picture_block(String(d.get("path", "")), bool(d.get("flip", false)),
				int(d.get("edge", PICTURE_EDGE)))
			if block.is_empty():
				return {"error": "could not read the picture %s" % String(d.get("path", "")).get_file(),
					"content": [], "shown": ""}
			var label := String(d.get("label", ""))
			if not label.is_empty():
				content.append({"text": label})
			content.append(block)
			record.append(TextGen.picture_line(d))
		var prompt := String(job.get("prompt", ""))
		content.append({"text": prompt})
		return {"error": "", "content": content,
			"shown": ("\n".join(record) + "\n\n" + prompt) if not record.is_empty() else prompt}

	## A picture as a Converse image block (JPEG, base64); {} when it cannot be read.
	static func picture_block(path: String, flip := false, edge := PICTURE_EDGE) -> Dictionary:
		var img := TextGen.picture(path, flip, edge)
		if img == null:
			return {}
		return {"image": {"format": "jpeg", "source": {"bytes": Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.9))}}}

	## The Converse request, as the CLI reads it from its input file. [param fold] sends the system prompt
	## at the head of the message, for a model that takes none. [param effort] turns on a thinking model's
	## extended thinking; at "high", Nova 2 wants no output cap at all. [param turns] are the conversation after
	## the first message, and [param tools] the `toolSpec`s it may call; with tools, a model that takes a cache
	## point ([method nova_or_claude]) is sent one after the system prompt, after the tools (Claude) and at the end
	## of the conversation, since each tool turn sends it all again - for Nova, which takes one only after words (none
	## after a tool's call or answer), at the end of the first message.
	static func request(model_id: String, system: String, content: Array, max_tokens := MAX_TOKENS,
			fold := false, effort := "", turns: Array = [], tools: Array = []) -> Dictionary:
		var blocks := content.duplicate()
		var has_system := not system.strip_edges().is_empty()
		if fold and has_system:
			blocks.push_front({"text": system})
		var messages: Array = [{"role": "user", "content": blocks}] + turns
		var req := {"modelId": model_id, "messages": messages, "inferenceConfig": {"maxTokens": max_tokens}}
		if has_system and not fold:
			req["system"] = [{"text": system}]
		if not tools.is_empty():
			var specs := tools.duplicate()
			if Bedrock.nova_or_claude(model_id):
				if req.has("system"):
					(req["system"] as Array).append(CACHE)
				if model_id.contains("anthropic.claude"):
					specs.append(CACHE)
				var at := messages.size() - 1 if model_id.contains("anthropic.claude") else 0
				var last := (messages[at] as Dictionary).duplicate()
				last["content"] = (last["content"] as Array) + [CACHE]
				messages[at] = last
			req["toolConfig"] = {"tools": specs}
		if not effort.is_empty() and Bedrock.thinks(model_id):
			req["additionalModelRequestFields"] = {"reasoningConfig": {"type": "enabled", "maxReasoningEffort": effort}}
			if effort == "high":
				req.erase("inferenceConfig")
		return req

	## Flags and a path only - the request is in the file.
	static func argv(request_path: String, region := "") -> PackedStringArray:
		var args := PackedStringArray(["bedrock-runtime", "converse",
			"--cli-input-json", "file://" + request_path,
			"--cli-binary-format", "base64", "--cli-read-timeout", "300"])
		if not region.is_empty():
			args.append_array(["--region", region])
		args.append_array(["--output", "json", "--no-cli-pager"])
		return args

	func resolve(job: Dictionary) -> String:
		return Bedrock.reply_text(job, String(Backend.paths(job)["reply"]))

	## A Converse reply's words: its text blocks, joined (a reasoning model's thinking is left out); ""
	## for a reply cut off at the token limit, which is a failure and not a short answer, or one still asking for tools.
	static func reply_text(job: Dictionary, path: String) -> String:
		if String(job.get("step", "")) != "converse":
			return ""
		var d := Provision.read_json(path)
		if d.is_empty() or String(d.get("stopReason", "")) in ["max_tokens", "tool_use"]:
			return ""
		var parts := PackedStringArray()
		for c: Variant in ((d.get("output", {}) as Dictionary).get("message", {}) as Dictionary).get("content", []):
			if c is Dictionary and (c as Dictionary).has("text"):
				parts.append(String((c as Dictionary)["text"]))
		Bedrock.said_usage(job, d)
		return "".join(parts).strip_edges()

	func failure(job: Dictionary) -> String:
		if job.has("error"):
			return String(job["error"])
		var d := Provision.read_json(String(Backend.paths(job)["reply"]))
		if String(d.get("stopReason", "")) == "max_tokens":
			return "%s ran past %d tokens and was cut off" % [Bedrock.name_of(Bedrock.model_of(job)),
				int(job.get("max_tokens", MAX_TOKENS))]
		var err := Catalog.cli_error(String(Backend.paths(job)["log"]))
		if err.to_lower().contains("support tool use"):
			Catalog.mark(Bedrock.model_of(job), "tools", false)
			return "%s takes no tools: it is asked in one reply from the next run on" % Bedrock.name_of(Bedrock.model_of(job))
		return err if not err.is_empty() else "aws finished without a reply"

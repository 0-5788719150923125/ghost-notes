extends RefCounted
class_name AgentTools

## AgentTools - the tools an agent can call while it works, served by ghost itself.
##
## A job given a toolset works in a loop - it calls a tool, reads (or looks at) what comes back, and
## calls again - and ghost answers every call from inside the running app, so a tool can do anything
## ghost can: build a thing, stand it on the table, photograph it.
##
## The wire is MCP over HTTP (the "streamable HTTP" transport, answered with plain JSON): a server on
## 127.0.0.1 at a port the system picks, started the first time a job asks for tools, polled from
## [method AgentJobs.pump]. Every agent CLI that speaks MCP can be pointed at it with a URL. The bytes are read and written by
## [HttpWire], which the upload sites' sign-in listener answers through too.
##
## Each job gets its own URL with a random token in its path ([method open]): the token says which
## toolset answers, so a job reaches only its own tools, and what they let it see is the toolset's
## decision (a reader's could stop at the cards drawn so far). The token may instead come as
## `Authorization: Bearer <token>` to the bare endpoint ([method endpoint], [method token_of]), so a
## client reading it from an environment variable (Codex) keeps it out of every argv. Requests carrying
## a browser's Origin are refused, as the protocol asks of a local server.
##
## Every call is kept in the job's folder beside its prompt and reply: `tools.jsonl` (one line per
## call: the tool, what it was given, what it said) and each picture returned as `look_NN.jpg`.
##
## A writer whose loop runs in this process (Bedrock's Converse steps) takes the same tools through a second door, with no wire
## and no token in a header: [method listed] and [method answer], given the job's URL.
##
## A toolset is any object with `list_tools() -> Array` (MCP tool descriptors: name, description,
## inputSchema), `call_tool(name, args) -> Dictionary` (`{text, images: [Image], error}`; it may await,
## since a picture can take frames) and, optionally, `instructions() -> String`.
##
## A call's arguments are held to the types its tool declares before the toolset sees them ([method typed]): a list or a map where
## text or a number is declared is refused in words (nothing done), and a number or a flag where text is declared is its text - so
## no toolset raises over what an agent wrote in the wrong shape, however deep in a list of objects. What it answers in a
## toolset's place is the words every toolset shares ([constant AgentToolset.SHARED]).

## Where the endpoint lives; a job's token follows it.
const PATH := "/mcp/"
## The protocol version answered when a client names none (otherwise its own is echoed; nothing here
## differs between versions).
const PROTOCOL := "2025-06-18"
## How long a half-sent request is waited for (ms).
const STALL_MS := 30000
## The most calls one job may make: a runaway loop ends here, not in the author's quota.
const MAX_CALLS := 200
## A picture goes over the wire as a JPEG of this quality: a fraction of a PNG's size, and the model
## sees it the same.
const JPEG := 0.88

static var _the: AgentTools = null

var _tcp: TCPServer = null
var _port := 0
var _conns: Array = []          # [{peer, buf, busy, t}]
var _jobs := {}                 # token -> {toolset, dir, calls, images}
var _active := {}               # dir -> calls still returning, even after their endpoint was closed


## A URL for [param toolset], whose calls are logged into [param dir] (the job's folder); "" when
## no server can run here (a read-only process, or no port).
static func open(dir: String, toolset: Object, checkpoint: Dictionary = {}) -> String:
	if AgentJobs.read_only() or toolset == null:
		return ""
	var s := _server()
	if s == null:
		return ""
	var token := Crypto.new().generate_random_bytes(16).hex_encode()
	s._jobs[token] = {"toolset": toolset, "dir": dir, "calls": int(checkpoint.get("calls", 0)),
		"images": int(checkpoint.get("images", 0))}
	DirAccess.make_dir_recursive_absolute(dir)
	if checkpoint.is_empty():
		AgentResume.finish(dir)
	return "http://127.0.0.1:%d%s%s" % [s._port, PATH, token]


## [param url] without its token - `http://127.0.0.1:<port>/mcp/` - for a client that sends the token
## as a bearer ([method token_of]).
static func endpoint(url: String) -> String:
	return url.get_base_dir() + "/"


## The token in [param url], which says whose tools answer.
static func token_of(url: String) -> String:
	return url.get_file()


## Stop answering for the job behind [param url] (its token alone works too).
static func close(url: String) -> void:
	if _the != null:
		if _the._jobs.has(url.get_file()):
			(_the._jobs[url.get_file()] as Dictionary)["closed"] = true
		_the._jobs.erase(url.get_file())


## Calls made so far through [param url], or -1 for one this server does not know.
static func calls(url: String) -> int:
	if _the == null or not _the._jobs.has(url.get_file()):
		return -1
	return int((_the._jobs[url.get_file()] as Dictionary)["calls"])


## A stopped tool may still be giving a worker or subprocess back. Do not open a continuation in
## its folder until it has returned, or its late file writes could overlap the continuation's.
static func working(dir: String) -> bool:
	return _the != null and int(_the._active.get(dir, 0)) > 0


## Take what has arrived and answer what is complete. Called every frame.
static func poll() -> void:
	if _the != null:
		_the._poll()


## The port the server listens on, 0 before it has started.
static func port() -> int:
	return _the._port if _the != null else 0


static func _server() -> AgentTools:
	if _the != null:
		return _the
	var s := AgentTools.new()
	s._tcp = TCPServer.new()
	if s._tcp.listen(0, "127.0.0.1") != OK:
		push_warning("ghost: the agent tool server could not listen on 127.0.0.1")
		return null
	s._port = s._tcp.get_local_port()
	_the = s
	print("ghost: agent tools served on 127.0.0.1:%d" % s._port)
	return s


func _poll() -> void:
	while _tcp.is_connection_available():
		var peer := _tcp.take_connection()
		if peer != null:
			_conns.append({"peer": peer, "buf": PackedByteArray(), "busy": false, "t": Time.get_ticks_msec()})
	for c: Variant in _conns.duplicate():
		var conn: Dictionary = c
		var peer: StreamPeerTCP = conn["peer"]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_conns.erase(conn)
			continue
		if bool(conn["busy"]):
			continue
		var n := peer.get_available_bytes()
		if n > 0:
			var got: Array = peer.get_partial_data(n)
			if int(got[0]) == OK:
				var buf: PackedByteArray = conn["buf"]
				buf.append_array(got[1] as PackedByteArray)
				conn["buf"] = buf
				conn["t"] = Time.get_ticks_msec()
		var req := HttpWire.parse_request(conn["buf"])
		if req.is_empty():
			if Time.get_ticks_msec() - int(conn["t"]) > STALL_MS:
				peer.disconnect_from_host()
				_conns.erase(conn)
			continue
		conn["busy"] = true
		_handle(conn, req)


## One request, answered when its tool is done - which may be frames later: the connection waits.
func _handle(conn: Dictionary, req: Dictionary) -> void:
	var out: Dictionary = await _respond(req)
	var peer: StreamPeerTCP = conn["peer"]
	if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		peer.put_data(HttpWire.http_response(int(out["status"]), out.get("body", ""), out.get("headers", {})))
		peer.disconnect_from_host()
	_conns.erase(conn)


func _respond(req: Dictionary) -> Dictionary:
	if req.has("error"):
		return {"status": int(req["error"]), "body": ""}
	var method := String(req["method"])
	if method != "POST":
		# no stream of the server's own messages, and no sessions to end: POST is the protocol here
		return {"status": 405, "body": "", "headers": {"Allow": "POST"}}
	var origin := String((req["headers"] as Dictionary).get("origin", ""))
	if not origin.is_empty() and origin != "null" and not HttpWire.local_origin(origin):
		return {"status": 403, "body": ""}
	var path := String(req["path"]).get_slice("?", 0)
	var token := path.trim_prefix(PATH) if path.begins_with(PATH) else ""
	if token.is_empty() and path.begins_with(PATH.trim_suffix("/")):
		var auth := String((req["headers"] as Dictionary).get("authorization", ""))
		if auth.to_lower().begins_with("bearer "):
			token = auth.substr(7).strip_edges()
	if token.is_empty() or not _jobs.has(token):
		return {"status": 404, "body": ""}
	var job: Dictionary = _jobs[token]
	var j := JSON.new()
	if j.parse((req["body"] as PackedByteArray).get_string_from_utf8()) != OK:
		return {"status": 400, "body": JSON.stringify(HttpWire.rpc_fault(null, -32700))}
	var batch: bool = j.data is Array
	var messages: Array = j.data if batch else [j.data]
	var replies: Array = []
	for m: Variant in messages:
		if not (m is Dictionary):
			replies.append(HttpWire.rpc_fault(null, -32600))
			continue
		var msg: Dictionary = m
		if not msg.has("method") or not msg.has("id"):
			continue                  # a notification, or the client answering: nothing to say
		replies.append(await _rpc(job, msg))
	if replies.is_empty():
		return {"status": 202, "body": ""}
	return {"status": 200, "body": JSON.stringify(replies if batch else replies[0]),
		"headers": {"Content-Type": "application/json"}}


func _rpc(job: Dictionary, msg: Dictionary) -> Dictionary:
	var id: Variant = msg["id"]
	var params: Dictionary = msg.get("params", {}) if msg.get("params") is Dictionary else {}
	var toolset: Object = job["toolset"]
	match String(msg["method"]):
		"initialize":
			var asked := String(params.get("protocolVersion", "")) if params.get("protocolVersion") is String else ""
			var result := {"protocolVersion": asked if not asked.is_empty() else PROTOCOL,
				"capabilities": {"tools": {"listChanged": false}},
				"serverInfo": {"name": "ghost", "version": "1.0"}}
			var instructions := String(toolset.call("instructions")) if toolset.has_method("instructions") else ""
			if not instructions.is_empty():
				result["instructions"] = instructions
			return HttpWire.rpc_result(id, result)
		"ping":
			return HttpWire.rpc_result(id, {})
		"tools/list":
			return HttpWire.rpc_result(id, {"tools": toolset.call("list_tools")})
		"tools/call":
			var out: Dictionary = await _call(job, String(params.get("name", "")),
				params.get("arguments", {}) if params.get("arguments") is Dictionary else {})
			if out.is_empty():
				return HttpWire.rpc_error(id, -32000, AgentToolset.shared("job_closed"))
			return HttpWire.rpc_result(id, out)
	return HttpWire.rpc_fault(id, -32601, String(msg["method"]))


## The tools behind [param url] for a writer whose loop runs in this process ([TextGen]'s Bedrock), as `tools/list` gives them;
## [] for a job closed or unknown.
static func listed(url: String) -> Array:
	var job: Dictionary = _the._jobs.get(url.get_file(), {}) if _the != null else {}
	return (job["toolset"] as Object).call("list_tools") if not job.is_empty() else []


## What the toolset behind [param url] says of itself (`initialize`'s instructions), "" for none.
static func told(url: String) -> String:
	var job: Dictionary = _the._jobs.get(url.get_file(), {}) if _the != null else {}
	var toolset: Object = job.get("toolset")
	return String(toolset.call("instructions")) if toolset != null and toolset.has_method("instructions") else ""


## One call through [param url] from inside this process: what `tools/call` answers over the wire (`{content, isError}`), typed,
## counted and kept in the job's folder the same; a job closed or unknown answers so.
static func answer(url: String, name: String, args: Dictionary) -> Dictionary:
	var job: Dictionary = _the._jobs.get(url.get_file(), {}) if _the != null else {}
	var out := {}
	if not job.is_empty():
		out = await _the._call(job, name, args)
	return out if not out.is_empty() else {"content": [{"type": "text", "text": AgentToolset.shared("job_closed")}],
		"isError": true}


## A call of [param job]'s tool [param name] as MCP content; {} when the job was closed while it ran.
func _call(job: Dictionary, name: String, args: Dictionary) -> Dictionary:
	var toolset: Object = job["toolset"]
	job["calls"] = int(job["calls"]) + 1
	var res: Dictionary
	var checked := typed(args, _schema_of(job, toolset, name))
	if int(job["calls"]) > MAX_CALLS:
		res = {"text": AgentToolset.shared("calls_spent", {"most": MAX_CALLS}), "error": true}
	elif not String(checked["error"]).is_empty():
		res = {"text": AgentToolset.shared("undone", {"why": String(checked["error"])}), "error": true}
	else:
		args = checked["args"]
		var dir := String(job["dir"])
		_active[dir] = int(_active.get(dir, 0)) + 1
		var got: Variant = await toolset.call("call_tool", name, args)
		_active[dir] = int(_active.get(dir, 1)) - 1
		res = got if got is Dictionary else {"text": AgentToolset.shared("answered_nothing"), "error": true}
	if bool(job.get("closed", false)):
		return {}
	return _content(job, name, args, res)


## The input schema tool [param name] of [param toolset] declares, read once a job ({} for none).
func _schema_of(job: Dictionary, toolset: Object, name: String) -> Dictionary:
	if not job.has("schemas"):
		var all := {}
		for t: Variant in toolset.call("list_tools"):
			if t is Dictionary and (t as Dictionary).get("inputSchema") is Dictionary:
				all[String((t as Dictionary).get("name", ""))] = t["inputSchema"]
		job["schemas"] = all
	return (job["schemas"] as Dictionary).get(name, {})


## [param args] held to [param schema] (a JSON schema's `properties`, `items` and `type`, as a tool declares them): `{args,
## error}` - the arguments with a number or a flag where text is declared made its text, and a number written as text where a
## number is declared made the number; `error` says the first list or map (or non-number) where text, a number or a flag is
## declared, by where it is. What declares no type is passed as it is.
static func typed(args: Dictionary, schema: Dictionary) -> Dictionary:
	var box := {"error": ""}
	var out: Variant = _typed(args, schema, "", box)
	return {"args": out if out is Dictionary else args, "error": String(box["error"])}


static func _typed(v: Variant, schema: Dictionary, at: String, box: Dictionary) -> Variant:
	if not String(box["error"]).is_empty():
		return v
	var kind := String(schema.get("type", "")) if schema.get("type") is String else ""
	var whole := v is Array or v is Dictionary
	match kind:
		"string":
			if v is String or v == null:
				return v
			if v is float or v is int or v is bool:
				return str(v)
			box["error"] = AgentToolset.shared("not_text", {"at": at, "list": v is Array, "map": v is Dictionary,
				"given": "" if whole else type_string(typeof(v))})
			return v
		"number", "integer":
			if v is float or v is int or v == null:
				return v
			if v is String and (v as String).strip_edges().is_valid_float():
				return float(v)
			box["error"] = AgentToolset.shared("not_number", {"at": at, "list": v is Array, "map": v is Dictionary,
				"word": not whole, "given": "" if whole else str(v).left(40)})
			return v
		"boolean":
			if v is bool or v == null:
				return v
			if whole:
				box["error"] = AgentToolset.shared("not_flag", {"at": at, "list": v is Array})
			return v
	if v is Dictionary and schema.get("properties") is Dictionary:
		var props: Dictionary = schema["properties"]
		var d := (v as Dictionary).duplicate()
		for k: Variant in d:
			if props.get(k) is Dictionary:
				d[k] = _typed(d[k], props[k], ("%s.%s" % [at, k]) if not at.is_empty() else String(k), box)
		return d
	if v is Array and schema.get("items") is Dictionary:
		var a := (v as Array).duplicate()
		for i in a.size():
			a[i] = _typed(a[i], schema["items"], "%s[%d]" % [at, i], box)
		return a
	return v


## A tool's outcome as MCP content - its words, then its pictures (as JPEGs) - logged as it goes.
func _content(job: Dictionary, name: String, args: Dictionary, res: Dictionary) -> Dictionary:
	var text := String(res.get("text", ""))
	#An error is its words or a flag: a toolset says why a call failed (`{"error": "no tool 'x'"}`) or only
	#that it did (`true`), and "" is none. `bool()` of a String is no constructor in GDScript, so the words
	#reach the agent when there is no text to say instead.
	var said: Variant = res.get("error", false)
	var error := (said is bool and bool(said)) or (said is String and not String(said).is_empty())
	if error and said is String and text.is_empty():
		text = String(said)
	var content: Array = [{"type": "text", "text": text}]
	var saved := PackedStringArray()
	for im: Variant in res.get("images", []):
		if not (im is Image) or (im as Image).is_empty():
			continue
		var img := (im as Image).duplicate() as Image
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGB8)
		var jpg := img.save_jpg_to_buffer(JPEG)
		job["images"] = int(job["images"]) + 1
		var file := "look_%02d.jpg" % int(job["images"])
		if Files.write_bytes(String(job["dir"]).path_join(file), jpg).is_empty():
			saved.append(file)
		content.append({"type": "image", "data": Marshalls.raw_to_base64(jpg), "mimeType": "image/jpeg"})
	AgentTools.log_call(String(job["dir"]), {"at": int(Time.get_unix_time_from_system()), "tool": name,
		"args": args, "text": text, "images": Array(saved), "error": error})
	var err := AgentResume.save(String(job["dir"]), job["toolset"], int(job["calls"]), int(job["images"]))
	if not err.is_empty():
		push_warning("ghost: %s - %s" % [String(job["dir"]).get_file(), err])
		content.append({"type": "text", "text": AgentToolset.shared("unsaved", {"why": err})})
	return {"content": content, "isError": error}


## One line in the job's `tools.jsonl`.
static func log_call(dir: String, entry: Dictionary) -> void:
	var path := dir.path_join("tools.jsonl")
	var f := Files.stream(path, true)
	if f == null:
		return
	f.store_line(JSON.stringify(entry))
	f.close()

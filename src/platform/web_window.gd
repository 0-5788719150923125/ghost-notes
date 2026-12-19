extends Node

## WebWindow - a web page in a browser window of ghost's own, which ghost can read and fill: the machine's Chromium (or Chrome,
## Brave, Edge - `browser` in [Deps]) started on a profile kept in `user://`, apart from the person's own browser. What the
## person signs in to there stays signed in from one launch to the next, until the site ends it.
##
##   var w := WebWindow.new(); add_child(w)
##   var err: String = await w.open("https://...")          # "" once the window is up
##   var got: Variant = await w.run("document.title")       # null where the page gave nothing
##   w.close()
##   err = await w.by_hand("https://...")                   # the person's alone, till they close it: no program at the other end
##
## It speaks the browser's own DevTools protocol over a socket on 127.0.0.1, at a port the browser picks and writes in its profile
## (`DevToolsActivePort`). The window is an ordinary one, in sight, its address bar shown: the person signs in, answers what the
## site asks and presses what only a person should. Nothing hides from a site that a program is at the other end, and some refuse
## a sign-in there (Google's "this browser or app may not be secure"): a sign-in is made [method by_hand], in the same browser on
## the same profile started with no socket, and is there when it is opened again.
##
## THE PROFILE IS THE SIGN-IN: its folder is the owner's alone (0700) and its cookies are read for one thing, when they lapse
## ([method cookie_until]); no value leaves the browser. They are kept with no system keyring (`--password-store=basic`), or a
## keyring that is locked or missing at one launch would lose them.
##
## [method close] asks the browser to close, so it writes what it holds; a browser killed with ghost has written its cookies up
## to half a minute before. Loaded by path (no class_name).

## The window is gone, by [method close] or by the person's hand.
signal gone

const BROWSER := "browser"
const NO_BROWSER := "this needs Chromium, Chrome, Brave or Edge on this machine (⚙ Setup says how to install one)"
## How long the browser may take to start, and an answer to come, in seconds.
const START_WAIT := 30.0
const ANSWER_WAIT := 20.0
const CLOSE_WAIT := 5.0

## Arguments put before the address, for a test's window nobody sees.
static var extra_args := PackedStringArray()

var _profile := ""
var _pid := 0
var _ws: WebSocketPeer
var _page := ""                 # the page's target, and the session attached to it
var _session := ""
var _seq := 0
var _answers := {}              # id -> the reply, for who waits for it
var _closing := false
var _hand := 0                   # the browser open [method by_hand], 0 for none


## The browser's program on this machine, "" where there is none.
static func program() -> String:
	for b: Variant in Deps.entry(BROWSER).get("bins", []):
		var at := Deps.resolve(String(b))
		if not at.is_empty():
			return at
	return ""


func _init(profile := "") -> void:
	_profile = profile


func _process(_delta: float) -> void:
	_poll()


func _exit_tree() -> void:
	let_go()
	_drop()


func is_open() -> bool:
	return _ws != null and not _session.is_empty()


## Is a window open that only the person works ([method by_hand])?
func in_hand() -> bool:
	return _hand > 0


## Open [param url] for the person alone and wait until they close the window: "" then, else why not. Ghost can neither read nor
## fill it. [method let_go] closes it for them.
func by_hand(url: String) -> String:
	await close()
	var prog := program()
	if prog.is_empty():
		return NO_BROWSER
	_hand = Subprocess.start_logged(prog, _args(_folder(), url, false), "user://logs/browser.log", BROWSER)
	if _hand <= 0:
		_hand = 0
		return "the browser did not start"
	while _hand > 0 and Subprocess.alive(_hand):
		await get_tree().process_frame
	_hand = 0
	return ""


## Close the window open [method by_hand].
func let_go() -> void:
	if _hand > 0 and Subprocess.alive(_hand):
		Subprocess.stop(_hand)
	_hand = 0


## What the browser is started with on the profile at [param dir], at [param url]; [param spoken]: with the socket ghost speaks
## by.
static func _args(dir: String, url: String, spoken: bool) -> PackedStringArray:
	var args := PackedStringArray(["--user-data-dir=" + dir, "--password-store=basic", "--no-first-run",
		"--no-default-browser-check", "--hide-crash-restore-bubble"])
	if spoken:
		args.append("--remote-debugging-port=0")
	args.append_array(extra_args)
	args.append(url)
	return args


## The profile's folder, made where there is none and the owner's alone.
func _folder() -> String:
	var dir := ProjectSettings.globalize_path(_profile)
	DirAccess.make_dir_recursive_absolute(dir)
	if OS.get_name() != "Windows":
		FileAccess.set_unix_permissions(dir, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER
			| FileAccess.UNIX_EXECUTE_OWNER)
	return dir


## Open [param url]: "" once the page is ghost's to read, else why not. A window already open goes to it.
func open(url: String) -> String:
	if is_open():
		return await go(url)
	var prog := program()
	if prog.is_empty():
		return NO_BROWSER
	var dir := _folder()
	var port_file := dir.path_join("DevToolsActivePort")
	Files.remove(port_file)
	_closing = false
	_pid = Subprocess.start_logged(prog, _args(dir, url, true), "user://logs/browser.log", BROWSER)
	if _pid <= 0:
		return "the browser did not start"
	var t0 := Time.get_ticks_msec()
	var lines := PackedStringArray()
	while lines.size() < 2:
		if not Subprocess.alive(_pid):
			_drop()
			return "the browser closed as it started - close any other window it left open, and try again"
		if Time.get_ticks_msec() - t0 > START_WAIT * 1000.0:
			_drop()
			return "the browser did not answer"
		await get_tree().process_frame
		if FileAccess.file_exists(port_file):
			lines = FileAccess.get_file_as_string(port_file).strip_edges().split("\n", false)
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 22
	_ws.outbound_buffer_size = 1 << 20
	if _ws.connect_to_url("ws://127.0.0.1:%s%s" % [lines[0].strip_edges(), lines[1].strip_edges()]) != OK:
		_drop()
		return "the browser could not be reached"
	while _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_CONNECTING:
		await get_tree().process_frame
	while is_instance_valid(_ws) and Time.get_ticks_msec() - t0 < START_WAIT * 1000.0:
		if await _attach():
			return ""
		await get_tree().process_frame
	_drop()
	return "the browser opened no page"


## Send the page to [param url]: "" once it is on its way, else why not.
func go(url: String) -> String:
	var r: Dictionary = await ask("Page.navigate", {"url": url})
	return str(r.get("error", r.get("errorText", "")))


## Attach to the first page the browser shows.
func _attach() -> bool:
	var all: Dictionary = await _send("Target.getTargets", {}, "")
	for t: Variant in all.get("targetInfos", []):
		var info: Dictionary = t
		if str(info.get("type", "")) != "page" or str(info.get("url", "")).begins_with("devtools://"):
			continue
		_page = str(info["targetId"])
		var got: Dictionary = await _send("Target.attachToTarget", {"targetId": _page, "flatten": true}, "")
		_session = str(got.get("sessionId", ""))
		if _session.is_empty():
			return false
		await _send("Target.setDiscoverTargets", {"discover": true}, "")
		await ask("Page.enable")
		return true
	return false


## Ask the page [param method] of the DevTools protocol: its result, or `{error}`.
func ask(method: String, params := {}) -> Dictionary:
	if not is_open():
		return {"error": "the window is closed"}
	return await _send(method, params, _session)


## What [param js] comes to in the page, a promise waited for; null where it threw or the window is gone.
func run(js: String) -> Variant:
	var r: Dictionary = await ask("Runtime.evaluate", {"expression": js, "returnByValue": true, "awaitPromise": true,
		"userGesture": true})
	var res: Variant = r.get("result")
	return (res as Dictionary).get("value") if res is Dictionary and not r.has("exceptionDetails") else null


## Give the file input [param js] comes to the file at [param path], as picking it in the browser would: "" once given.
func give_file(js: String, path: String) -> String:
	var r: Dictionary = await ask("Runtime.evaluate", {"expression": js})
	var res: Variant = r.get("result")
	var id := str((res as Dictionary).get("objectId", "")) if res is Dictionary else ""
	if id.is_empty():
		return str(r.get("error", "the page has nowhere to put a file"))
	var got: Dictionary = await ask("DOM.setFileInputFiles", {"files": [ProjectSettings.globalize_path(path)], "objectId": id})
	return str(got.get("error", ""))


## Type [param text] where the page's cursor is, as a paste would.
func type(text: String) -> void:
	await ask("Input.insertText", {"text": text})


## Press and let go of [param key] (`Backspace`, 8), which writes [param text] where it writes any (`Enter`, 13, "\r").
func press(key: String, code: int, text := "") -> void:
	for kind: Variant in ["keyDown", "keyUp"]:
		var e := {"type": kind, "key": key, "code": key, "windowsVirtualKeyCode": code}
		if kind == "keyDown" and not text.is_empty():
			e["text"] = text
		await ask("Input.dispatchKeyEvent", e)


## The page's address, "" where there is none.
func address() -> String:
	var got: Variant = await run("location.href")
	return str(got) if got != null else ""


## Until when the cookie [param cookie_name] is kept for [param url], as unix seconds: 0 where the browser has none, and -1 for
## one it forgets as it closes. Its value is not read.
func cookie_until(cookie_name: String, url: String) -> float:
	var r: Dictionary = await ask("Network.getCookies", {"urls": [url]})
	for c: Variant in r.get("cookies", []):
		var d: Dictionary = c
		if str(d.get("name", "")) == cookie_name and not str(d.get("value", "")).is_empty():
			return -1.0 if bool(d.get("session", false)) else float(d.get("expires", 0.0))
	return 0.0


## Bring the window in front.
func show_page() -> void:
	await ask("Page.bringToFront")


## Close the window, the browser writing what it holds first.
func close() -> void:
	if _ws == null or _closing:
		return
	_closing = true
	_session = ""
	_post("Browser.close", {}, "")
	var pid := _pid
	var t0 := Time.get_ticks_msec()
	while pid > 0 and Subprocess.alive(pid) and Time.get_ticks_msec() - t0 < CLOSE_WAIT * 1000.0:
		await get_tree().process_frame
	_drop()


# --- the wire --------------------------------------------------------------------------------------

func _post(method: String, params: Dictionary, session: String) -> int:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return 0
	_seq += 1
	var msg := {"id": _seq, "method": method, "params": params}
	if not session.is_empty():
		msg["sessionId"] = session
	return _seq if _ws.send_text(JSON.stringify(msg)) == OK else 0


func _send(method: String, params: Dictionary, session: String) -> Dictionary:
	var id := _post(method, params, session)
	if id == 0:
		return {"error": "the window is closed"}
	var t0 := Time.get_ticks_msec()
	while not _answers.has(id):
		if _ws == null or not is_inside_tree():
			return {"error": "the window is closed"}
		if Time.get_ticks_msec() - t0 > ANSWER_WAIT * 1000.0:
			return {"error": "the browser did not answer"}
		await get_tree().process_frame
	var r: Dictionary = _answers[id]
	_answers.erase(id)
	if r.has("error"):
		var e: Variant = r["error"]
		return {"error": str((e as Dictionary).get("message", "")) if e is Dictionary else str(e)}
	var res: Variant = r.get("result", {})
	return res if res is Dictionary else {}


func _poll() -> void:
	if _ws == null:
		return
	_ws.poll()
	while _ws != null and _ws.get_available_packet_count() > 0:
		_took(_ws.get_packet().get_string_from_utf8())
	if _ws == null:
		return
	if not _closing and _ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		close()                     # closed by hand: the browser writes what it holds as it goes


## What the browser sent: the answer to something asked, or word that its page is closed, whatever else it still shows.
func _took(packet: String) -> void:
	var msg: Variant = JSON.parse_string(packet)
	if not msg is Dictionary:
		return
	var d: Dictionary = msg
	if d.has("id"):
		_answers[int(d["id"])] = d
	elif str(d.get("method", "")) == "Target.targetDestroyed" \
		and str((d.get("params", {}) as Dictionary).get("targetId", "")) == _page:
		close()


## Let the window go, the browser with it.
func _drop() -> void:
	var was := _ws != null or _pid > 0
	_ws = null
	_session = ""
	_page = ""
	_answers.clear()
	if _pid > 0 and Subprocess.alive(_pid):
		Subprocess.stop(_pid)
	_pid = 0
	if was:
		gone.emit()

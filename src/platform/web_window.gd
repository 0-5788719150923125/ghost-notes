extends Node

## WebWindow - a web page in ghost's browser ([Browsing]) which ghost can read and fill, in a window or in none and shown inside
## the app ([WebView]), on the profile it is made with: [member Browsing.profile], where what the person signed in to in any of
## its windows is signed in here too.
##
##   var w := WebWindow.new(); add_child(w)
##   var err: String = await w.open("https://...")          # "" once the window is up
##   var got: Variant = await w.run("document.title")       # null where the page gave nothing
##   w.close()
##   err = await w.by_hand("https://...")                   # the person's alone, till they close it: no program at the other end
##   var t: float = await w.held_until("sessionid", "https://...")     # is the profile signed in? no window shown
##
## A PROFILE IS ONE BROWSER'S AT A TIME: where the person has theirs open, each of these waits until they close it
## ([member held_up]), and [method let_go] ends the wait. Closing ghost's page leaves the tabs the person opened beside it.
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
## What the browser says unasked of the page shown, or of its pages, and a picture of it as it was sent ([WebView] reads both).
signal heard(method: String, params: Dictionary)
signal pictured(packet: PackedByteArray)
## Another of its pages is the one ghost has ([member follows]).
signal turned

## How large a window shown nowhere is (px): the most of a page a picture of it shows.
const UNSEEN_SIZE := Vector2i(3840, 2400)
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
var _raw := {}                  # id -> true: a reply kept as its bytes, read on a worker by who waits ([method ask_raw])
var _closing := false
var _hand := false               # waiting for the person to close the window open [method by_hand]
var _left := false               # [method let_go] was asked for since the last wait began

## Waiting for the person to close their own window on this profile.
var held_up := false
## A page opened from the one ghost has takes its place, which is had again once that closes.
var follows := false
var _before: Array[Array] = []    # the pages it was turned from, [target, session]
var _unseen := false


## The browser's program on this machine, "" where there is none.
static func program() -> String:
	return Browsing.program()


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
	return _hand


## Open [param url] for the person alone and wait until they close the browser: "" then, else why not. Ghost can neither read
## nor fill it. [method let_go] ends the wait, and the window stays theirs.
func by_hand(url: String) -> String:
	await close()
	var prog := program()
	if prog.is_empty():
		return NO_BROWSER
	var dir := _folder()
	# (theirs, as [method Browsing.open]'s is: it outlives ghost, and one already up takes the page as a tab)
	if Subprocess.start_detached(prog, _args(dir, url, false)) <= 0:
		return "the browser did not start"
	_hand = true
	var t0 := Time.get_ticks_msec()
	while _hand and Browsing.holder(dir) == 0:
		if Time.get_ticks_msec() - t0 > START_WAIT * 1000.0:
			_hand = false
			return "the browser did not start"
		await _wait()
	while _hand and Browsing.holder(dir) != 0:
		await _wait()
	_hand = false
	return ""


## Wait for the person no longer, whether for the window open [method by_hand] or for their own to close.
func let_go() -> void:
	_hand = false
	_left = true


# Until no browser runs on the profile at [param dir]: false where the wait was given up.
func _free(dir: String) -> bool:
	_left = false
	while Browsing.holder(dir) != 0:
		held_up = true
		if Browsing.gives_way.is_valid():
			Browsing.gives_way.call()
		await _wait()
		if _left:
			break
	held_up = false
	return not _left


func _wait() -> void:
	await get_tree().create_timer(0.2).timeout


## What the browser is started with on the profile at [param dir], at [param url]; [param spoken]: with the socket ghost speaks
## by.
static func _args(dir: String, url: String, spoken: bool) -> PackedStringArray:
	var args := PackedStringArray(["--hide-crash-restore-bubble"])
	if spoken:
		args.append("--remote-debugging-port=0")
	args.append_array(extra_args)
	args.append_array(Browsing.args(dir, url))
	return args


## The profile's folder, made where there is none and the owner's alone.
func _folder() -> String:
	var dir := ProjectSettings.globalize_path(_profile)
	Browsing.own_folder(dir)
	return dir


## Open [param url]: "" once the page is ghost's to read, else why not. A window already open goes to it. [param unseen]: with
## no window.
func open(url: String, unseen := false) -> String:
	if is_open():
		return await go(url)
	var prog := program()
	if prog.is_empty():
		return NO_BROWSER
	var dir := _folder()
	if not await _free(dir):
		return "stopped"
	var port_file := dir.path_join("DevToolsActivePort")
	Files.remove(port_file)
	_closing = false
	_unseen = unseen
	var args := _args(dir, url, true)
	if unseen:
		# (a window shown nowhere is as large as a picture of it may be: its page's picture is never cut to a default window's)
		# (and on a screen as large: a headless browser holds its window to its screen, by default a small one)
		args.insert(0, "--screen-info={0,0 %dx%d}" % [UNSEEN_SIZE.x, UNSEEN_SIZE.y])
		args.insert(0, "--window-size=%d,%d" % [UNSEEN_SIZE.x, UNSEEN_SIZE.y])
		args.insert(0, "--headless=new")
	_pid = Subprocess.start_logged(prog, args, "user://logs/browser.log", BROWSER)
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
	_ws.inbound_buffer_size = 1 << 24
	_ws.outbound_buffer_size = 1 << 20
	if _ws.connect_to_url("ws://127.0.0.1:%s%s" % [lines[0].strip_edges(), lines[1].strip_edges()]) != OK:
		_drop()
		return "the browser could not be reached"
	while _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_CONNECTING:
		await get_tree().process_frame
	while is_instance_valid(_ws) and Time.get_ticks_msec() - t0 < START_WAIT * 1000.0:
		if await _attach(url):
			return ""
		await get_tree().process_frame
	_drop()
	return "the browser opened no page"


## Send the page to [param url]: "" once it is on its way, else why not.
func go(url: String) -> String:
	var r: Dictionary = await ask("Page.navigate", {"url": url})
	return str(r.get("error", r.get("errorText", "")))


## The pages the browser shows, by what it says of each.
func _pages() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all: Dictionary = await _send("Target.getTargets", {}, "")
	for t: Variant in all.get("targetInfos", []):
		var info: Dictionary = t
		if str(info.get("type", "")) == "page" and not str(info.get("url", "")).begins_with("devtools://"):
			out.append(info)
	return out


## Attach to the page opened at [param url], else to the first the browser shows (a browser may bring back tabs of its own).
func _attach(url: String) -> bool:
	var site := url.get_slice("/", 2)
	var all := await _pages()
	var same := all.filter(func(d: Dictionary) -> bool: return str(d.get("url", "")).get_slice("/", 2) == site)
	for info: Dictionary in same + all:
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


## [method ask], its answer handed back as the bytes it came in, never read on the app's thread: for an answer as large as a
## picture of the page. Empty where none came.
func ask_raw(method: String, params := {}) -> PackedByteArray:
	if not is_open():
		return PackedByteArray()
	var id := _post(method, params, _session)
	if id == 0:
		return PackedByteArray()
	_raw[id] = true
	var t0 := Time.get_ticks_msec()
	while not _answers.has(id):
		if _ws == null or not is_inside_tree() or _ws.get_ready_state() == WebSocketPeer.STATE_CLOSED \
				or Time.get_ticks_msec() - t0 > ANSWER_WAIT * 1000.0:
			_raw.erase(id)
			return PackedByteArray()
		await get_tree().process_frame
	var got: Variant = _answers[id]
	_answers.erase(id)
	return got if got is PackedByteArray else PackedByteArray()


## [method ask], of the browser itself.
func ask_browser(method: String, params := {}) -> Dictionary:
	return await _send(method, params, "") if is_open() else {"error": "the window is closed"}


## The page ghost has, by the browser's name for it, which is its frame's too.
func page() -> String:
	return _page


## Back to the page this one was opened from, this one closed: whether there was one.
func turn_back() -> bool:
	if _before.is_empty():
		return false
	_post("Target.closeTarget", {"targetId": _page}, "")
	_turn_back()
	return true


func _turn_back() -> void:
	var was: Array = _before.pop_back()
	_page = was[0]
	_session = was[1]
	_post("Page.bringToFront", {}, _session)
	turned.emit()


func _turn_to(target: String) -> void:
	var got: Dictionary = await _send("Target.attachToTarget", {"targetId": target, "flatten": true}, "")
	if not is_open() or str(got.get("sessionId", "")).is_empty():
		return
	_post("Page.stopScreencast", {}, _session)
	_before.append([_page, _session])
	_page = target
	_session = str(got["sessionId"])
	await ask("Page.enable")
	turned.emit()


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


## [method cookie_until], asked of the profile with no window shown and no site visited.
func held_until(cookie_name: String, url: String) -> float:
	if not (await open("about:blank", true)).is_empty():
		return 0.0
	var until := await cookie_until(cookie_name, url)
	await close()
	return until


## Sign the profile out of the site at [param url], no window shown: its cookies and what it stored go, every other site's stay.
func forget(url: String) -> String:
	await close()
	var err := await open("about:blank", true)
	if not err.is_empty():
		return err
	var r: Dictionary = await ask("Network.getCookies", {"urls": [url]})
	for c: Variant in r.get("cookies", []):
		var d: Dictionary = c
		await ask("Network.deleteCookies", {"name": d["name"], "domain": d["domain"], "path": d["path"]})
	await ask("Storage.clearDataForOrigin", {"origin": "/".join(url.split("/").slice(0, 3)), "storageTypes": "all"})
	await close()
	return ""


## Bring the window in front.
func show_page() -> void:
	await ask("Page.bringToFront")


## Close the window, the browser writing what it holds first. Where the person has tabs of their own in it, only ghost's closes
## and the browser is theirs.
func close() -> void:
	if _ws == null or _closing:
		return
	_closing = true
	_session = ""
	var others := (await _pages()).filter(func(d: Dictionary) -> bool: return str(d["targetId"]) != _page)
	if _ws == null:
		return
	if not others.is_empty() and not _unseen:
		await _send("Target.closeTarget", {"targetId": _page}, "")
		Subprocess.forget(_pid)
		_pid = 0
		_drop(true)
		return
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
		if _ws == null or not is_inside_tree() or _ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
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
		var packet := _ws.get_packet()
		var head := packet.slice(0, 40).get_string_from_ascii()
		if head.contains("Page.screencastFrame"):
			pictured.emit(packet)
		elif not _raw.is_empty() and head.begins_with("{\"id\":") and _raw.has(head.substr(6).get_slice(",", 0).to_int()):
			var id := head.substr(6).get_slice(",", 0).to_int()
			_raw.erase(id)
			_answers[id] = packet
		else:
			_took(packet.get_string_from_utf8())
	if _ws == null:
		return
	if not _closing and _ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		close.call_deferred()       # closed by hand: the browser writes what it holds as it goes


## What the browser sent: the answer to something asked, or word that its page is closed, whatever else it still shows.
func _took(packet: String) -> void:
	var msg: Variant = JSON.parse_string(packet)
	if not msg is Dictionary:
		return
	var d: Dictionary = msg
	if d.has("id"):
		_answers[int(d["id"])] = d
		return
	var method := str(d.get("method", ""))
	var p: Dictionary = d.get("params", {})
	if method == "Target.targetDestroyed":
		var id := str(p.get("targetId", ""))
		if id == _page and _before.is_empty():
			close.call_deferred()
		elif id == _page:
			_turn_back()
		else:
			_before.assign(_before.filter(func(b: Array) -> bool: return b[0] != id))
	elif method == "Target.targetCreated" and follows:
		var t: Dictionary = p.get("targetInfo", {})
		if str(t.get("type", "")) == "page" and t.has("openerId") and str(t["targetId"]) != _page:
			_turn_to(str(t["targetId"]))
	if str(d.get("sessionId", _session)) == _session:
		heard.emit(method, p)


## Let the window go, the browser with it unless it is [param theirs].
func _drop(theirs := false) -> void:
	var was := _ws != null or _pid > 0
	if theirs and _ws != null:
		_ws.close()
	_ws = null
	_session = ""
	_page = ""
	_before.clear()
	_answers.clear()
	_raw.clear()
	if _pid > 0 and Subprocess.alive(_pid):
		Subprocess.stop(_pid)
	_pid = 0
	if was:
		gone.emit()

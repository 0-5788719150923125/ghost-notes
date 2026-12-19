extends "res://tests/check_case.gd"

## tiktok_page_check - TikTok's own upload page filled for the author ([TikTokPage], [WebWindow]): the machine's real browser,
## with no window in sight, on a stand-in for the page served from 127.0.0.1 (no network or account).
##
##   godot --headless --path . --script res://tests/export/tiktok_page_check.gd
##
## - pieces: a caption's hashtags are typed one by one, a # inside a word left in it.
## - by hand: the author signs in in a browser started with no socket (control: the one that fills has it), and ghost waits for
##   them to close it; closed with nobody signed in, that is said, and nothing is kept.
## - the sign-in: kept once the stand-in has given its cookie, its end noted and no value with it, its folder the owner's alone; A
##   SECOND BROWSER ON THE SAME PROFILE IS SIGNED IN ALREADY; signed out, the profile is gone (control: the page asks again).
## - the fill: the page holds the file, the caption in place of the name it wrote there itself, its lines and hashtags whole, and
##   the AI-generated switch behind "Show more"; NOTHING PRESSED POST. A switch the page lacks is said to be missed, the rest
##   filled.
## - the post: going to another page is not posting (control), the author's press of Post is, once.
## - through TikTok.resume: the upload waits until it is posted, a window closed before that leaves it waiting, and it is
##   recorded.
## A machine with no browser holds the pieces alone, and says so.

const TikTok := preload("res://src/export/tiktok.gd")
const Page := preload("res://src/export/tiktok_page.gd")
const WebWindow := preload("res://src/platform/web_window.gd")
const ROOT := "user://tiktok_page_check"
const CAPTION := "Dystopia #RisingHigh\n\nTwo friends, \"cold\" dumplings & C#minor.\n\n#RisingHigh #neon"

var _site: Site


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(100.0).timeout.connect(func() -> void:
		print("tiktok_page_check: TIMED OUT")
		quit(1))
	_ok(Array(Page.pieces("a C#minor #one #two b")) == ["a C#minor ", "#one", "#two", "b"],
		"hashtags are typed one by one (%s)" % Page.pieces("a C#minor #one #two b"))
	_ok(Page.same_words("a  b\n\nc", "a b c") and not Page.same_words("a b", "a b c"), "words are compared whatever their spaces")
	if not Page.has_browser():
		print("  (no browser on this machine: the page itself is not held)")
		_end()
		return
	Files.remove_tree(ROOT)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	var video := ProjectSettings.globalize_path(ROOT + "/Dystopia.mp4")
	Files.write_bytes(video, "not really a video".to_utf8_buffer())
	_site = Site.new()
	root.add_child(_site)
	var keep := {"root": TikTok.root, "address": Page.address}
	TikTok.root = ROOT
	Page.address = "http://127.0.0.1:%d/tiktokstudio/upload" % _site.start()
	Page.look_every = 0.2
	Page.settle = 0.5
	# (a machine that keeps its programs from making namespaces, as CI's does, gives a browser no sandbox, and it would not start:
	# it is shown nothing here but the stand-in)
	WebWindow.extra_args = PackedStringArray(["--headless=new", "--no-sandbox"])
	await _pages(video)
	WebWindow.extra_args = PackedStringArray()
	TikTok.root = keep["root"]
	Page.address = keep["address"]
	_site.free()
	Files.remove_tree(ROOT)
	_end()


func _pages(video: String) -> void:
	var tt: TikTok = TikTok.new()
	root.add_child(tt)
	_ok(TikTok.page_until() == 0.0, "nobody is signed in at first")
	_site.lets_in = false
	_leaves(tt)
	var err := await tt.page_sign_in()
	_ok(err.contains("nobody signed in") and TikTok.page_until() == 0.0, "a window closed with nobody signed in is said (%s)"
		% err)
	_site.lets_in = true
	var spoken := func(a: String) -> bool: return a.begins_with("--remote-debugging")
	var bare := WebWindow.extra_args
	WebWindow.extra_args = PackedStringArray()
	_ok(not WebWindow._args("d", "u", true).has("--no-sandbox"), "the author's own browser keeps its sandbox")
	WebWindow.extra_args = bare
	_ok(not Array(WebWindow._args("d", "u", false)).any(spoken) and Array(WebWindow._args("d", "u", true)).any(spoken),
		"signed in by hand, no program speaks to the browser (control: the one that fills is spoken to)")
	_leaves(tt)
	err = await tt.page_sign_in()
	_ok(err.is_empty() and TikTok.page_until() > Time.get_unix_time_from_system() + 86400.0 and _site.logins == 1,
		"signed in, its end is kept (%s, %d logins)" % [err, _site.logins])
	_ok(not FileAccess.get_file_as_string(ROOT + "/page.json").contains("s3cret"), "the cookie's value is not")
	if OS.get_name() != "Windows":
		var mode := FileAccess.get_unix_permissions(ProjectSettings.globalize_path(ROOT + "/browser"))
		_ok(mode & 0x3f == 0, "its folder is the owner's alone (%o)" % mode)
	tt.free()

	tt = TikTok.new()
	root.add_child(tt)
	var rec := ProjectSettings.globalize_path(ROOT + "/tiktok.json")
	TikTok.queue(video, {"mode": "page", "caption": CAPTION, "is_aigc": true}, rec)
	var got: Dictionary = await tt.resume()
	_ok(_site.logins == 1 and got.get("status") == "ON_PAGE", "a second browser is signed in already (%d logins, %s)"
		% [_site.logins, str(got)])
	_ok((got.get("missed", ["?"]) as PackedStringArray).is_empty(), "nothing is missed (%s)" % str(got))
	var held: Dictionary = await _held(tt)
	_ok(held.get("file") == "Dystopia.mp4" and int(held.get("size", 0)) == 18, "the page holds the file (%s)" % str(held))
	_ok(Page.same_words(str(held.get("caption")), CAPTION) and str(held.get("caption")).count("\n") >= 4,
		"...the caption, its lines kept (%s)" % str(held.get("caption")).c_escape())
	_ok(held.get("aigc") == true, "...and the AI-generated label on")
	_ok(int(held.get("posts", -1)) == 0 and tt.page_waiting() and not TikTok.pending().is_empty(),
		"NOTHING PRESSED POST, and the upload waits")
	await _window(tt).call("run", "history.pushState({}, '', '/tiktokstudio/content')")
	await create_timer(1.0).timeout
	_ok(tt.page_waiting() and not TikTok.pending().is_empty(), "control: another page is not a post")
	await _window(tt).call("close")
	await create_timer(0.5).timeout
	_ok(not tt.page_waiting() and not TikTok.pending().is_empty() and not FileAccess.file_exists(rec),
		"a window closed before the post leaves the upload waiting")

	_site.labeled = false
	got = await tt.resume()
	held = await _held(tt)
	_ok(Array(got.get("missed", [])) == ["the AI-generated switch"] and Page.same_words(str(held.get("caption")), CAPTION),
		"a switch the page lacks is said, the rest filled (%s)" % str(got))
	await _window(tt).call("run", "document.getElementById('post').click()")
	await create_timer(1.2).timeout
	var kept: Variant = Files.json(rec)
	_ok(not tt.page_waiting() and TikTok.pending().is_empty() and kept is Dictionary
		and ((kept as Dictionary).get("uploads", []) as Array).size() == 1, "the author's Post is recorded, once (%s)"
			% str(kept))
	await tt.page_sign_out()
	_ok(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(ROOT + "/browser")) and TikTok.page_until() == 0.0,
		"signed out, the profile is gone")
	_leaves(tt)
	err = await tt.page_sign_in()
	_ok(err.is_empty() and _site.logins == 2, "control: the page asks again then (%s, %d logins)" % [err, _site.logins])
	tt.free()


## The author closing the window they sign in by: once they are in, or after a moment where nobody is let in.
func _leaves(tt: TikTok) -> void:
	var was := _site.logins
	while not tt.page_signing():
		await process_frame
	var t0 := Time.get_ticks_msec()
	while _site.logins == was and (_site.lets_in or Time.get_ticks_msec() - t0 < 2500):
		await process_frame
	await create_timer(1.0).timeout
	# (INT: the browser writes its cookies as it goes, as it does when its window is closed; TERM would lose them)
	OS.execute("kill", ["-INT", str(_window(tt).get("_hand"))])


func _window(tt: TikTok) -> Node:
	return tt.page().get("_window")


func _end() -> void:
	print("tiktok_page_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _held(tt: TikTok) -> Dictionary:
	var d: Variant = await _window(tt).call("run", "window.held ? held() : null")
	return d if d is Dictionary else {}


## The stand-in: an upload page in an iframe's reach, behind a login that gives a cookie of 60 days a moment after it opens.
class Site extends Node:
	const PAGE := """<!doctype html><title>Upload</title><body><script>
	const b = document.body; window.posts = 0;
	const add = (t, a, text) => { const e = document.createElement(t); Object.assign(e, a); if (text) e.textContent = text;
		b.append(e); return e; };
	const f = add('input', {type: 'file', accept: 'video/*'}); f.style.display = 'none';
	f.onchange = () => setTimeout(() => {
		const e = add('div', {id: 'cap', contentEditable: 'true'}); e.textContent = f.files[0].name.replace('.mp4', '');
		add('button', {id: 'more', onclick: () => { if (!LABELED) return; const r = add('div', {});
			r.innerHTML = '<div><span>AI-generated content</span></div><div><input type=checkbox id=ai></div>'; }}, 'Show more');
		add('button', {id: 'post', onclick: () => { posts++; setTimeout(() => history.pushState({}, '', '/tiktokstudio/content'), 200);
			}}, 'Post');
	}, 300);
	window.held = () => ({file: f.files[0] && f.files[0].name, size: f.files[0] && f.files[0].size, posts,
		caption: document.getElementById('cap') && document.getElementById('cap').innerText,
		aigc: !!document.getElementById('ai') && document.getElementById('ai').checked});
	</script>"""
	const LOGIN := """<!doctype html><title>Log in</title><script>setTimeout(() => { location.href = '/in'; }, 500);</script>"""
	var logins := 0
	var labeled := true
	var lets_in := true
	var _server := TCPServer.new()
	var _conns: Array[Dictionary] = []

	func start() -> int:
		_server.listen(0, "127.0.0.1")
		return _server.get_local_port()

	func _process(_dt: float) -> void:
		while _server.is_connection_available():
			_conns.append({"peer": _server.take_connection(), "buf": PackedByteArray()})
		for conn: Dictionary in _conns.duplicate():
			var peer: StreamPeerTCP = conn["peer"]
			peer.poll()
			if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				_conns.erase(conn)
				continue
			if peer.get_available_bytes() > 0:
				var buf: PackedByteArray = conn["buf"]
				buf.append_array(peer.get_partial_data(peer.get_available_bytes())[1] as PackedByteArray)
				conn["buf"] = buf
			var req := HttpWire.parse_request(conn["buf"])
			if req.is_empty():
				continue
			_conns.erase(conn)
			var status := 200
			var body := ""
			var headers := {"Content-Type": "text/html"}
			var signed := str(req.get("headers", {})).contains("s3cret")
			if str(req["path"]).begins_with("/in"):
				logins += 1
				status = 302
				headers = {"Location": "/foryou", "Set-Cookie": "sessionid=s3cret; Max-Age=5184000; Path=/; HttpOnly"}
			elif str(req["path"]).begins_with("/foryou"):
				status = 302
				headers = {"Location": "/tiktokstudio/upload"}
			elif str(req["path"]).begins_with("/tiktokstudio/upload"):
				body = PAGE.replace("LABELED", str(labeled)) if signed else LOGIN if lets_in else "<title>Log in</title>"
			peer.put_data(HttpWire.http_response(status, body, headers))
			peer.disconnect_from_host()

extends "res://tests/check_case.gd"

## youtube_flow_check - the YouTube sign-in and upload end to end, against a stand-in for Google on 127.0.0.1 (no network,
## quota or account). It speaks the protocol as Google documents it: the installed-app sign-in with PKCE, the token endpoint,
## and resumable uploads (308 with `Range`, the `bytes */N` status check, 404 for a lapsed session).
##
##   godot --headless --path . --script res://tests/export/youtube_flow_check.gd
##
## - sign-in: the "browser" (YouTube.open_url) reads the consent URL and answers at its redirect: first a favicon and a stale tab
##   with the wrong state (turned away, the wait goes on), then the code. The stand-in trades the code only for the right client,
##   the same redirect and a verifier whose S256 is the challenge; the channel is kept under its handle, owner-only.
## - upload: six chunks against a stand-in that drops one (503), keeps half of another and refuses a stale token (401): YouTube
##   ends up with exactly the file's bytes (a chunk not starting where the last stopped is rejected), the metadata is private /
##   not for kids / synthetic / no paid promotion / People & Blogs, the session names exactly the parts it sets, the result is
##   recorded and nothing is left pending.
## - resume: an upload stopped after two chunks waits in pending.json and a fresh node finishes it from where the stand-in says it
##   stopped; a session YouTube has forgotten (404) starts over in a new one.
## - a lapsed sign-in: a revoked refresh token is forgotten and read as signed out; its channel stays. Declined: `access_denied`
##   ends the sign-in, saying so. Sign-out: the token is revoked at Google and the channel forgotten here; the client file stays.
## - two channels: a second signs in beside the first, each upload goes up as its own channel, each sign-in renews through the
##   client it was made with; control: a channel whose client Google does not know is signed out, kept on the list, and that
##   client forgotten, unless what is kept under its id has another secret.
## - two clients, two projects: each project has its own test users and a refresh token is its client's alone. Channels signed in
##   through each stay signed in, renew and upload side by side; a lapsed one signs in again through its own client; control: sent
##   through the last imported, it meets Google's dead end. On the card: the sign-in goes through the client shown, another pick
##   moves a signed-in channel only on Sign in again (a cancel leaves it), "+" goes through the pick, and an export's check never
##   opens a browser for a channel still signed in.
## - the thumbnail: ffmpeg takes a 1280x720 frame of a real video at the moment asked; queued with an upload it is set once the
##   video is up; a channel that may not set one (403) still has its video, and is told why.
## - playlists: a sign-in that may only upload is not asked for them; one granted the scope lists every page; an upload queued for
##   a playlist joins it once up, and one whose playlist is refused is still up, and says why.
## - playlist management: None sends no policy requests; every page is read and every distinct owned older public video
##   unlisted as a Public upload lands (control: a Private or Unlisted one, or one YouTube kept private, runs none), while
##   private/scheduled videos, other status settings and each new upload's chosen visibility survive.
##   Missing/foreign/non-public videos are skipped; a 401 renews; listing, insertion and update failures are reported.
## - the live link ([YouTubeLive]): an update sends only what differs (control: words YouTube already has send no write) and keeps
##   the video's chapters; a video's owner is found among the channels signed in (control: another channel's is refused); a link
##   in any of its forms names its id. On a card: an upload recorded after the card looked is followed at once, Visibility shows
##   its visibility and goes up as it is picked, words changed by no key on the card go up, another episode's video recorded
##   without its channel is found, kept and given its words with its own tags kept, and a pasted link is followed (control: a
##   video of a channel not signed in is not). A video that keeps its words is sent none, shown or not (control: unticked, it is).
## - the YouTube card's sign-in: nothing opens a browser or a file dialog but a press - ticking "Upload after export" ticks and
##   says what is missing (a client, a sign-in), and an export's own check fails saying to press Sign in; Import client… asks for
##   the file; + opens the browser and a dialog at once, and the note takes the channel it lands on; Google's dead-end block
##   leaves the dialog waiting and naming it; "Open the page again" finishes the same sign-in; closing the dialog cancels; a
##   refusal shows the hint and "Try again"; a newer sign-in replaces one still waiting. The one sign-in sees the playlists,
##   which load with no second; another channel clears the playlist; a toggle switches back; a sign-in meant for one channel
##   that lands on another fails, saying so. A note opened on a renamed playlist shows and keeps YouTube's title by itself
##   (control: a sign-in that may only upload keeps the block's).

const YouTube := preload("res://src/export/youtube.gd")
const ROOT := "user://youtube_flow_check"
const CHUNK := 256 * 1024

var _fake: FakeGoogle
var _yt: YouTube
var _mode := "accept"           # how the browser answers: accept | deny | block (Google's dead end)
var _opens := 0                 # times the consent page was opened
var _saw := {}                  # the consent URL's query, as the browser read it
var _turned_away: Array = []    # statuses of the knocks that were not the answer
var _page := 0                  # status of the page the answer got
var _client_path := ""          # the stand-in's client file, to import again
var _second_path := ""          # a second project's


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	# a backstop: a hung exchange fails the test rather than holding it forever
	create_timer(120.0).timeout.connect(func() -> void:
		print("youtube_flow_check: TIMED OUT")
		quit(1))
	var keep := {"root": YouTube.root, "upload": YouTube.upload_url, "revoke": YouTube.revoke_url,
		"thumbnail": YouTube.thumbnail_url, "playlists": YouTube.playlists_url, "items": YouTube.playlist_items_url,
		"videos": YouTube.videos_url,
		"channels": YouTube.channels_url, "chunk": YouTube.chunk, "backoff": YouTube.backoff_unit, "open": YouTube.open_url}
	YouTube.root = ROOT
	Files.remove_tree(ROOT)
	Files.remove_tree(ROOT + "_files")
	_fake = FakeGoogle.new()
	root.add_child(_fake)
	var base := "http://127.0.0.1:%d" % _fake.start()
	YouTube.upload_url = base + "/upload/youtube/v3/videos"
	YouTube.revoke_url = base + "/revoke"
	YouTube.thumbnail_url = base + "/thumbnails/set"
	YouTube.playlists_url = base + "/youtube/v3/playlists"
	YouTube.playlist_items_url = base + "/youtube/v3/playlistItems"
	YouTube.videos_url = base + "/youtube/v3/videos"
	YouTube.channels_url = base + "/youtube/v3/channels"
	YouTube.chunk = CHUNK
	YouTube.backoff_unit = 0.01
	YouTube.open_url = _browser
	var client := _file("client.json", JSON.stringify({"installed": {"client_id": _fake.client_id,
		"project_id": "flow-check", "auth_uri": base + "/auth", "token_uri": base + "/token",
		"client_secret": _fake.client_secret, "redirect_uris": ["http://localhost"]}}))
	_ok(YouTube.import_client(client) == "", "the stand-in's client imports")
	_client_path = client
	_yt = YouTube.new()
	root.add_child(_yt)
	for check: Variant in [_sign_in, _upload, _resume, _lapsed_session, _thumbnail, _frame, _lapsed_sign_in, _declined,
			_sign_out, _playlists, _management, _export_management, _live, _two_channels, _two_clients, _card_clients,
			_card_sign_in]:
		if not bool(await (check as Callable).call()):
			_ok(false, "a check stopped part way (script error?)")
	Files.remove_tree(ROOT)
	Files.remove_tree(ROOT + "_files")
	YouTube.root = keep["root"]
	YouTube.upload_url = keep["upload"]
	YouTube.revoke_url = keep["revoke"]
	YouTube.thumbnail_url = keep["thumbnail"]
	YouTube.playlists_url = keep["playlists"]
	YouTube.playlist_items_url = keep["items"]
	YouTube.videos_url = keep["videos"]
	YouTube.channels_url = keep["channels"]
	YouTube.chunk = keep["chunk"]
	YouTube.backoff_unit = keep["backoff"]
	YouTube.open_url = keep["open"]
	print("youtube_flow_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## No client kept, wherever it lies: what a fresh machine has.
func _no_clients() -> void:
	for c: Variant in YouTube.clients():
		YouTube.forget_client(String((c as Dictionary)["key"]))


func _file(name: String, text: String) -> String:
	var path := ProjectSettings.globalize_path(ROOT + "_files").path_join(name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	return path


## A "video" of [param size] random bytes: chunks that went to the wrong place could not still match.
func _video(name: String, size: int) -> String:
	var path := ProjectSettings.globalize_path(ROOT + "_files").path_join(name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(Crypto.new().generate_random_bytes(size))
	f.close()
	return path


# --- the browser ---------------------------------------------------------------------------------

## What the browser does with the consent URL: Google's page would sign in and send it back to the redirect. A coroutine: it
## goes on knocking while the sign-in waits.
func _browser(url: String) -> void:
	_opens += 1
	_saw = YouTube.query_of(url)
	_fake.challenge = str(_saw.get("code_challenge", ""))
	_fake.asked = str(_saw.get("scope", ""))
	_fake.redirect = str(_saw.get("redirect_uri", ""))
	_turned_away = []
	_page = 0
	var back := str(_saw.get("redirect_uri", ""))
	var state := str(_saw.get("state", ""))
	await process_frame
	var r: Dictionary
	var testers: Variant = _fake.testers.get(str(_saw.get("client_id", "")))
	if _mode == "block" or (testers is Array and not (testers as Array).has(_fake.account)):
		return                       # "Access blocked": Google's page never sends the browser back
	if _mode == "deny":
		r = await _fetch(back + "/?state=%s&error=access_denied" % state)
		_page = int(r["status"])
		return
	r = await _fetch(back + "/favicon.ico")
	_turned_away.append(int(r["status"]))
	r = await _fetch(back + "/?state=stale&code=old-code")
	_turned_away.append(int(r["status"]))
	r = await _fetch(back + "/?state=%s&code=%s&scope=%s" % [state, _fake.code.uri_encode(), YouTube.SCOPE.uri_encode()])
	_page = int(r["status"])


## The browser's last page, once it has read it: the sign-in can return a frame before that.
func _page_read() -> int:
	var t0 := Time.get_ticks_msec()
	while _page == 0 and Time.get_ticks_msec() - t0 < 3000:
		await process_frame
	return _page


## A plain GET, read to the end: `{status, body}`.
func _fetch(url: String) -> Dictionary:
	var hostport := url.get_slice("://", 1).get_slice("/", 0)
	var path := url.get_slice("://", 1).substr(hostport.length())
	var c := StreamPeerTCP.new()
	c.connect_to_host("127.0.0.1", int(hostport.get_slice(":", 1)))
	var t0 := Time.get_ticks_msec()
	while c.get_status() == StreamPeerTCP.STATUS_CONNECTING and Time.get_ticks_msec() - t0 < 3000:
		c.poll()
		await process_frame
	c.put_data(("GET %s HTTP/1.1\r\nHost: %s\r\nConnection: close\r\n\r\n" % [path, hostport]).to_utf8_buffer())
	var got := PackedByteArray()
	while Time.get_ticks_msec() - t0 < 5000:
		c.poll()
		if c.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
		var n := c.get_available_bytes()
		if n > 0:
			got.append_array(c.get_partial_data(n)[1] as PackedByteArray)
		await process_frame
	var text := got.get_string_from_utf8()
	return {"status": int(text.get_slice(" ", 1)) if text.begins_with("HTTP/") else 0,
		"body": text.get_slice("\r\n\r\n", 1)}


# --- the checks ----------------------------------------------------------------------------------

func _sign_in() -> bool:
	_mode = "accept"
	_fake.account = "UC-arc"
	var got: Dictionary = await _yt.sign_in()
	var ch: Dictionary = got.get("channel", {})
	_ok(not got.has("error") and ch.get("id") == "UC-arc", "the sign-in completes through the browser, on the channel chosen (%s)"
		% got.get("error", ""))
	_ok(_turned_away == [404, 400], "a favicon and a stale tab are turned away while the wait goes on (%s)" % str(_turned_away))
	_ok(await _page_read() == 200, "the browser is told the sign-in worked")
	_ok(_saw.get("scope") == " ".join(YouTube.ALL) and _saw.get("code_challenge_method") == "S256"
		and _saw.get("access_type") == "offline" and _saw.get("prompt") == "select_account consent"
		and str(_saw.get("redirect_uri", "")).begins_with("http://127.0.0.1:"),
		"the consent URL asks for uploads, playlists and the channel's name at once, with PKCE, offline, the account chooser shown, at a loopback redirect")
	_ok(_fake.exchanged == 1 and _fake.named == 1,
		"the code was traded once - for the right client, redirect and verifier - and the channel asked")
	_ok(YouTube.signed_in("UC-arc") and YouTube.channels().map(func(c: Dictionary) -> String: return c["name"]) == ["@the-arc"]
		and YouTube.channel("UC-arc").get("title") == "The Arc", "the sign-in is kept under its channel, named by its handle")
	var kept := YouTube._channel_path("UC-arc")
	_ok(OS.get_name() == "Windows" or FileAccess.get_unix_permissions(kept) == Files.OWNER_FILE,
		"the channel's sign-in is owner read/write only")
	var before := _fake.refreshes
	var tok: Dictionary = await _yt.access_token("UC-arc")
	_ok(not str(tok.get("token", "")).is_empty() and _fake.refreshes == before,
		"a live access token is handed out without asking Google again")
	return true


func _upload() -> bool:
	var file := _video("one.mp4", CHUNK * 5 + 12345)
	_fake.faults = {1: "503", 2: "half", 4: "401"}
	_fake.chunks = 0
	var refreshes := _fake.refreshes
	var body: Dictionary = YouTube.video_body({"title": "A <title>", "description": "Hello.\n\n0:00 Intro",
		"tags": ["tarot", "Tarot", "pick a card"]})
	var rec := ProjectSettings.globalize_path(ROOT + "_files/episode/youtube.json")
	var res: Dictionary = await _yt.upload(file, body, "UC-arc", rec)
	_ok(not res.has("error"), "the upload finishes through a dropped chunk, a half-kept one and a stale token (%s)"
		% res.get("error", ""))
	var s: Dictionary = _fake.last()
	_ok(s.get("data", PackedByteArray()) == FileAccess.get_file_as_bytes(file), "YouTube holds exactly the file's bytes")
	_ok(_fake.status_checks >= 1, "after the dropped chunk it asked YouTube where the upload stood")
	_ok(_fake.refreshes > refreshes, "the stale token was renewed part way")
	var meta: Dictionary = s.get("meta", {})
	_ok(meta.get("status") == {"privacyStatus": "private", "selfDeclaredMadeForKids": false, "containsSyntheticMedia": true}
		and meta["snippet"]["categoryId"] == "22" and meta.get("paidProductPlacementDetails")
			== {"hasPaidProductPlacement": false},
		"it went up private, not for kids, synthetic, no paid promotion, People & Blogs")
	var named := Array(str(s.get("parts", "")).split(","))
	named.sort()
	_ok(named == ["paidProductPlacementDetails", "snippet", "status"],
		"the session names exactly the parts the body sets, in any order (%s)" % s.get("parts"))
	_ok(meta["snippet"]["title"] == "A ‹title›" and meta["snippet"]["tags"] == ["tarot", "pick a card"]
		and meta["snippet"]["description"] == "Hello.\n\n0:00 Intro", "with the title, description and tags fitted")
	_ok(int(s.get("declared", 0)) == FileAccess.get_file_as_bytes(file).size() and s.get("type") == "video/mp4",
		"the session was opened for the file's size and type")
	_ok(res.get("url") == "https://youtu.be/%s" % s.get("id") and res.get("privacy") == "private"
		and res.get("channel") == "The Arc" and res.get("channel_id") == "UC-arc" and s.get("account") == "UC-arc",
		"it went up as the channel asked, and the result names the video, its privacy and the channel")
	var ups: Array = YouTube.uploads_in(rec)
	_ok(ups.size() == 1 and ups[0]["url"] == res.get("url") and ups[0]["file"] == file, "the upload is recorded for the mode")
	_ok(YouTube.pending().is_empty(), "nothing is left pending")
	_ok(is_equal_approx(_yt.progress, 1.0), "progress ends at 100%")
	return true


func _resume() -> bool:
	var file := _video("two.mp4", CHUNK * 4 + 777)
	_fake.faults = {}
	_fake.chunks = 0
	_fake.on_chunk = func(n: int) -> void:
		if n == 2:
			_yt.stop()               # as a quit would, part way through
	var first: Dictionary = await _yt.upload(file, YouTube.video_body({"title": "Resumed"}), "UC-arc", "")
	_fake.on_chunk = Callable()
	_ok(first.has("error"), "a stopped upload says it stopped (%s)" % first.get("error", ""))
	var p: Dictionary = YouTube.pending()
	_ok(not str(p.get("session", "")).is_empty() and p.get("file") == file, "it waits in pending.json, its session kept")
	_ok((_fake.last()["data"] as PackedByteArray).size() == CHUNK * 2, "two chunks had gone up")
	var fresh := YouTube.new()
	root.add_child(fresh)
	var checks := _fake.status_checks
	var res: Dictionary = await fresh.resume()
	_ok(not res.has("error"), "a fresh node resumes it to the end (%s)" % res.get("error", ""))
	_ok(_fake.status_checks == checks + 1, "it asked YouTube where it stood before sending anything")
	_ok(_fake.chunks == 5, "and sent only the three chunks left (%d in all)" % _fake.chunks)
	_ok(_fake.last()["data"] == FileAccess.get_file_as_bytes(file), "YouTube holds exactly the file's bytes")
	_ok(YouTube.pending().is_empty(), "nothing is left pending")
	fresh.queue_free()
	return true


func _lapsed_session() -> bool:
	var file := _video("three.mp4", CHUNK + 5)
	var q: Dictionary = YouTube.queue(file, YouTube.video_body({"title": "Lapsed"}), "UC-arc")
	q["session"] = "http://127.0.0.1:%d/session/forgotten" % _fake.port
	YouTube._write(YouTube._path("pending.json"), JSON.stringify(q), true)
	var opened := _fake.sessions.size()
	var res: Dictionary = await _yt.resume()
	_ok(not res.has("error"), "a session YouTube has forgotten starts over (%s)" % res.get("error", ""))
	_ok(_fake.sessions.size() == opened + 1 and _fake.last()["data"] == FileAccess.get_file_as_bytes(file),
		"in a new session, with the whole file")
	return true


func _lapsed_sign_in() -> bool:
	YouTube._expire("UC-arc")
	_fake.refresh_ok = false
	var tok: Dictionary = await _yt.access_token("UC-arc")
	_fake.refresh_ok = true
	_ok(tok.has("signed_out") and str(tok.get("error", "")).contains("sign in again"),
		"a revoked refresh token reads as signed out (%s)" % tok.get("error", ""))
	_ok(not YouTube.signed_in("UC-arc") and YouTube.channel("UC-arc").get("name") == "@the-arc",
		"and is forgotten, its channel kept to sign in again")
	return true


func _declined() -> bool:
	_mode = "deny"
	var err := str((await _yt.sign_in()).get("error", ""))
	_ok(err.contains("declined"), "a declined consent screen ends the sign-in, saying so (%s)" % err)
	_ok(await _page_read() == 200 and not YouTube.signed_in("UC-arc"), "the browser hears it too, and nothing is kept")
	return true


func _sign_out() -> bool:
	_mode = "accept"
	var got: Dictionary = await _yt.sign_in()
	_ok(not got.has("error") and YouTube.signed_in("UC-arc") and YouTube.channels().size() == 1,
		"signed in again, to the channel kept (%s)" % got.get("error", ""))
	await _yt.sign_out("UC-arc")
	_ok(not YouTube.signed_in("UC-arc") and YouTube.channels().is_empty(), "signing out forgets the sign-in, and the channel")
	_ok(_fake.revoked.has("rt-UC-arc"), "and revokes it at Google")
	_ok(YouTube.has_client(), "the client file stays imported")
	return true


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _until(cond: Callable, ms := 5000) -> bool:
	var t0 := Time.get_ticks_msec()
	while not bool(cond.call()) and Time.get_ticks_msec() - t0 < ms:
		await process_frame
	return bool(cond.call())


## The channel's playlists, and an upload that joins one.
func _playlists() -> bool:
	_mode = "accept"
	_fake.account = "UC-arc"
	# the control: a person who granted only uploads and the channel's name on the consent page
	_fake.grant_only = " ".join([YouTube.SCOPE, YouTube.READ_SCOPE])
	var signed: Dictionary = await _yt.sign_in()
	_ok(not signed.has("error") and YouTube.granted(YouTube.SCOPE, "UC-arc")
		and not YouTube.granted(YouTube.PLAYLIST_SCOPE, "UC-arc"),
		"a sign-in keeps what Google granted, though it asked for all (%s)" % signed.get("error", ""))
	var asked := _fake.listed
	var got: Dictionary = await _yt.playlists("UC-arc")
	_ok(got.has("scope") and _fake.listed == asked, "it is not asked for playlists - nothing is sent (%s)" % got.get("error", ""))
	_fake.grant_only = ""
	signed = await _yt.sign_in()
	_ok(not signed.has("error") and _saw.get("scope") == " ".join(YouTube.ALL)
		and YouTube.granted(YouTube.PLAYLIST_SCOPE, "UC-arc") and YouTube.granted(YouTube.READ_SCOPE, "UC-arc"),
		"one sign-in granted all keeps all of it (%s)" % _saw.get("scope"))
	got = await _yt.playlists("UC-arc")
	var titles: Array = (got.get("playlists", []) as Array).map(func(p: Dictionary) -> String: return p["title"])
	_ok(titles == ["Readings", "Shorts", "Drafts"] and _fake.listed - asked == 2,
		"every page of the channel's playlists is listed (%s, %d pages)" % [str(titles), _fake.listed - asked])
	var file := _video("six.mp4", CHUNK + 5)
	YouTube.queue(file, YouTube.video_body({"title": "Into A Playlist", "privacy": "unlisted"}), "UC-arc", "", "", "PL-2")
	var res: Dictionary = await _yt.resume()
	_ok(not res.has("error") and res.get("playlist") == "PL-2" and str(res.get("playlist_error", "x")).is_empty()
		and _fake.items.get("PL-2", []) == [res.get("id")] and res.get("privacy") == "unlisted",
		"an upload queued for a playlist joins it once it is up, as unlisted as asked (%s)"
			% res.get("playlist_error", res.get("error", "")))
	var file2 := _video("seven.mp4", CHUNK + 6)
	YouTube.queue(file2, YouTube.video_body({"title": "Lost Playlist"}), "UC-arc", "", "", "PL-gone")
	var res2: Dictionary = await _yt.resume()
	_ok(not res2.has("error") and str(res2.get("url", "")).begins_with("https://youtu.be/") and res2.get("playlist") == ""
		and str(res2.get("playlist_error", "")).contains("playlist"),
		"a playlist YouTube refuses leaves the video up, and says why (%s)" % res2.get("playlist_error", ""))
	return true


func _management() -> bool:
	var file := _video("policy.mp4", 20)
	var original := {"privacyStatus": "public", "embeddable": false, "license": "creativeCommon",
		"publicStatsViewable": false, "selfDeclaredMadeForKids": true, "containsSyntheticMedia": true,
		"uploadStatus": "processed", "madeForKids": true}
	for privacy: Variant in ["private", "unlisted", "public"]:
		_fake.videos["old-public"] = {"id": "old-public", "snippet": {"channelId": "UC-arc"}, "status": original.duplicate()}
		var scheduled := original.merged({"privacyStatus": "private", "publishAt": "2099-01-01T00:00:00Z"}, true)
		var private_status := original.merged({"privacyStatus": "private"}, true)
		_fake.videos["old-private"] = {"id": "old-private", "snippet": {"channelId": "UC-arc"}, "status": private_status}
		_fake.videos["old-scheduled"] = {"id": "old-scheduled", "snippet": {"channelId": "UC-arc"}, "status": scheduled}
		_fake.videos["already"] = {"id": "already", "snippet": {"channelId": "UC-arc"}, "status": {"privacyStatus": "unlisted"}}
		_fake.videos["foreign"] = {"id": "foreign", "snippet": {"channelId": "UC-ink"}, "status": {"privacyStatus": "public"}}
		_fake.items["PL-1"] = ["old-public", "old-private", "old-scheduled", "already", "foreign", "missing", "old-public"]
		_fake.items["PL-3"] = ["old-public"]
		var before := _fake.managed.size()
		var queued := YouTube.queue(file, YouTube.video_body({"privacy": privacy}), "UC-arc", "", "", "PL-1", "unlist_others")
		_ok(queued.get("management_policy") == "unlist_others" and YouTube.pending().get("management_policy") == "unlist_others",
			"the pending upload keeps its management policy for resume")
		_fake.management_401 = true
		# A fresh uploader reads the policy from disk, as a restart does.
		var resumed := YouTube.new()
		root.add_child(resumed)
		var res: Dictionary = await resumed.resume()
		resumed.queue_free()
		var progress: Dictionary = res.get("management", {})
		if privacy != "public":
			_ok(not res.has("error") and not res.has("management") and _fake.managed.size() == before
				and _fake.videos["old-public"]["status"]["privacyStatus"] == "public",
				"control: a %s upload runs no policy - every older video stays as it is" % privacy)
			continue
		_ok(not res.has("error") and not progress.has("error") and progress.get("unlisted") == 1
			and progress.get("skipped") == 5 and _fake.managed.size() == before + 1,
			"all playlist pages are managed once per public video, skipping missing, foreign and non-public (%s)" % str(res))
		_ok(res.get("privacy") == privacy and _fake.videos[res["id"]]["status"]["privacyStatus"] == privacy,
			"the latest upload keeps its chosen %s visibility" % privacy)
		var expected := original.duplicate()
		expected.erase("uploadStatus")
		expected.erase("madeForKids")
		expected["privacyStatus"] = "unlisted"
		_ok(_fake.videos["old-public"]["status"] == expected and _fake.videos["old-private"]["status"] == private_status
			and _fake.videos["old-scheduled"]["status"] == scheduled
			and _fake.videos["foreign"]["status"]["privacyStatus"] == "public" and _fake.items["PL-3"] == ["old-public"],
			"private videos and schedules stay untouched; other status settings and playlist memberships survive")
	var requests := _fake.management_requests
	for policy: Variant in ["none", "unknown"]:
		YouTube.queue(file, YouTube.video_body({}), "UC-arc", "", "", "PL-1", policy)
		var res: Dictionary = await _yt.resume()
		_ok(not res.has("management") and _fake.management_requests == requests, "%s sends no policy requests" % policy)
	YouTube.queue(file, YouTube.video_body({}), "UC-arc", "", "", "", "unlist_others")
	var no_list: Dictionary = await _yt.resume()
	_ok(not no_list.has("management") and _fake.management_requests == requests, "without a playlist no older videos change")
	YouTube.queue(file, YouTube.video_body({}), "UC-arc", "", "", "PL-gone", "unlist_others")
	var refused: Dictionary = await _yt.resume()
	_ok(not refused.has("management") and _fake.management_requests == requests
		and not str(refused.get("playlist_error", "")).is_empty(),
		"a refused playlist insertion prevents all management requests")
	_fake.items["PL-1"] = ["old-public", "old-private"]
	for id: Variant in ["old-public", "old-private"]:
		_fake.videos[id]["status"]["privacyStatus"] = "public"
	_fake.management_forbidden = "old-private"
	var record := _file("policy-record.json", "{\"uploads\": []}")
	YouTube.queue(file, YouTube.video_body({"privacy": "public"}), "UC-arc", record, "", "PL-1", "unlist_others")
	var partial: Dictionary = await _yt.resume()
	var recorded: Dictionary = YouTube.uploads_in(record)[0]["management"]
	_ok(not partial.has("error") and partial.get("playlist") == "PL-1" and partial["management"]["unlisted"] == 1
		and str((partial["management"] as Dictionary).get("error", "")).contains("old-private") and YouTube.pending().is_empty()
		and int(recorded["unlisted"]) == 1 and recorded["error"] == partial["management"]["error"],
		"a policy failure records partial progress and the successful upload without queueing a duplicate (%s)" % str(partial))
	_fake.management_forbidden = ""
	_fake.management_list_error = true
	var before := _fake.managed.size()
	YouTube.queue(file, YouTube.video_body({"privacy": "public"}), "UC-arc", "", "", "PL-1", "unlist_others")
	var failed_list: Dictionary = await _yt.resume()
	_ok(not failed_list.has("error") and (failed_list["management"] as Dictionary).has("error") and _fake.managed.size()
		== before,
		"a playlist read failure leaves all older videos alone and reports the successful upload")
	_fake.management_list_error = false
	# More than one videos.list batch, with only one video needing a write.
	_fake.items["PL-1"] = []
	for i in 51:
		var id := "batch-%d" % i
		(_fake.items["PL-1"] as Array).append(id)
		_fake.videos[id] = {"id": id, "snippet": {"channelId": "UC-arc"},
			"status": {"privacyStatus": "public" if i == 50 else "unlisted"}}
	YouTube.queue(file, YouTube.video_body({"privacy": "public"}), "UC-arc", "", "", "PL-1", "unlist_others")
	var batched: Dictionary = await _yt.resume()
	_ok(not (batched["management"] as Dictionary).has("error") and batched["management"]["unlisted"] == 1
		and batched["management"]["skipped"] == 50, "more than fifty videos are read in batches, including the last page")
	return true


## The export queues the policy and shows its result even when YouTube overrides the new upload's visibility.
func _export_management() -> bool:
	var ex: CanvasLayer = (load("res://src/export/exporter.gd") as GDScript).new()
	ex.call("_build_ui")
	ex.set("_yt", _yt)
	ex.set("_out", _video("export-policy.mp4", 10))
	ex.set("_upload_meta", {"channel": "UC-arc", "playlist": "PL-1", "privacy": "public", "management_policy": "unlist_others"})
	_fake.items["PL-1"] = ["old-public"]
	_fake.videos["old-public"]["status"]["privacyStatus"] = "public"
	await ex.call("_queue_upload")
	_ok(YouTube.pending().get("management_policy") == "unlist_others", "the exporter queues the card's management policy")
	await ex.call("_run_upload")
	_ok((ex.get("_status") as Label).text.contains("On YouTube (public)")
		and (ex.get("_status") as Label).text.contains("Older videos unlisted: 1"),
		"the exporter reports the successful upload and playlist management (%s)" % (ex.get("_status") as Label).text)
	_fake.videos["old-public"]["status"]["privacyStatus"] = "public"
	_fake.management_forbidden = "old-public"
	_fake.upload_privacy = "private"
	await ex.call("_queue_upload")
	await ex.call("_run_upload")
	_ok((ex.get("_status") as Label).text.contains("YouTube kept it private")
		and not (ex.get("_status") as Label).text.contains("Older videos unlisted")
		and _fake.videos["old-public"]["status"]["privacyStatus"] == "public",
		"a visibility YouTube overrode to private runs no policy: the older public video stays (%s)"
			% (ex.get("_status") as Label).text)
	_fake.upload_privacy = ""
	_fake.management_forbidden = ""
	ex.set("_yt", null)
	ex.free()
	return true


## The Upload card's live link: changes to videos already up, without uploading again.
func _live() -> bool:
	var chapters := "0:00 Intro\n1:16 The middle"
	_fake.videos["live-1"] = {"id": "live-1", "snippet": {"channelId": "UC-arc", "title": "Show: One",
		"description": "Old words\n\n" + chapters, "tags": ["a"], "categoryId": "22"}, "status": {"privacyStatus": "unlisted"}}
	var puts := _fake.snippet_puts
	var same: Dictionary = await _yt.update_video("live-1", "UC-arc", "", {"title": "Show: One",
		"description": "Old words\n\n" + chapters, "tags": ["a"], "categoryId": "22"})
	_ok(same == {"changed": false} and _fake.snippet_puts == puts, "words YouTube already has send no write (%s)" % same)
	var moved: Dictionary = await _yt.update_video("live-1", "UC-arc", "", {"title": "Show: One", "description": "New words",
		"tags": ["a"], "categoryId": "22"})
	_ok(moved == {"changed": true} and _fake.snippet_puts == puts + 1
		and _fake.videos["live-1"]["snippet"]["description"] == "New words\n\n" + chapters,
		"changed words are written once, the video's chapters kept (%s)" % _fake.videos["live-1"]["snippet"]["description"])
	_fake.videos["ink-1"] = {"id": "ink-1", "snippet": {"channelId": "UC-ink", "title": "Ink"},
		"status": {"privacyStatus": "public"}}
	var own: Dictionary = await _yt.owner_of("live-1")
	var foreign: Dictionary = await _yt.owner_of("ink-1")
	_ok(own.get("channel_id") == "UC-arc" and own.get("privacy") == "unlisted" and foreign.has("error"),
		"a video's owner is found among the channels signed in; another channel's is refused (%s / %s)" % [own, foreign])
	var ids := ["https://youtu.be/2ixNo_XFL9I", "https://www.youtube.com/watch?v=2ixNo_XFL9I&t=4",
		"https://youtube.com/shorts/2ixNo_XFL9I", "2ixNo_XFL9I"].map(func(t: String) -> String: return YouTube.video_id_of(t))
	_ok(ids == ["2ixNo_XFL9I", "2ixNo_XFL9I", "2ixNo_XFL9I", "2ixNo_XFL9I"] and YouTube.video_id_of("not a link").is_empty(),
		"a link in any of its forms names its video (%s)" % [ids])
	# on a card: the episode shown, and one other that went up
	var rec := ROOT + "_files/ep1/youtube.json"
	var rec2 := ROOT + "_files/ep2/youtube.json"
	var words := {"description": "First words"}
	var ex: CanvasLayer = (load("res://src/export/exporter.gd") as GDScript).new()
	ex.call("_build_ui")
	ex.set("_yt", _yt)
	var holder := Node.new()
	root.add_child(holder)
	for c: Variant in ex.get_children():
		ex.remove_child(c)
		holder.add_child(c)
	var card: VBoxContainer = (load("res://src/export/youtube_card.gd") as GDScript).new()
	card.set("exporter", ex)
	card.set("live_base", func() -> Dictionary:
		return {"values": {"title": "Show", "episode": "One"}, "description": words["description"], "tags": ["a"],
			"record": rec, "folder": ROOT + "_files/ep1", "shared_tags": true})
	card.set("base_at", func(at: String) -> Dictionary:
		return {"values": {"title": "Show", "episode": at.get_file()}, "description": words["description"], "tags": ["z"],
			"record": at.path_join("youtube.json"), "folder": at, "shared_tags": true})
	holder.add_child(card)
	card.call("apply", {"channel": "UC-arc", "channel_name": "@the-arc", "write_tags": true})
	var live: Node = card.get("_live")
	(live.get("_settle") as Timer).wait_time = 0.05
	var pick: OptionButton = card.get("_privacy")
	var line: Label = live.get("line")
	var shown := func() -> Dictionary: return live.call("video")
	card.call("refresh")
	_ok((shown.call() as Dictionary).is_empty(), "with nothing recorded no video is followed")
	_fake.videos["live-1"]["snippet"]["description"] = "First words"
	_fake.videos["live-1"]["snippet"]["title"] = "Show: One"
	YouTube.record_upload(rec, {"id": "live-1", "url": "https://youtu.be/live-1", "privacy": "unlisted", "channel_id": "UC-arc"})
	card.call("refresh")
	_ok(str((shown.call() as Dictionary).get("id", "")) == "live-1",
		"an upload recorded after the card looked is followed at once (%s)" % shown.call())
	_ok(await _until(func() -> bool: return String(pick.get_item_metadata(pick.selected)) == "unlisted"),
		"Visibility shows the video's as YouTube has it")
	pick.select(2)
	pick.item_selected.emit(2)
	_ok(await _until(func() -> bool: return _fake.videos["live-1"]["status"]["privacyStatus"] == "public"),
		"the card's one Visibility goes up to the video as it is picked")
	_ok(await _until(func() -> bool: return str((YouTube.uploads_in(rec)[0] as Dictionary).get("privacy", "")) == "public"),
		"and the record says so")
	_file("ep1/youtube_tags.json", JSON.stringify({"from": "words-hash", "tags": ["mine", "own"]}))
	puts = _fake.snippet_puts
	words["description"] = "Second words"
	card.call("refresh")
	_ok(await _until(func() -> bool: return str(_fake.videos["live-1"]["snippet"]["description"]).begins_with("Second words")),
		"words changed with no key on the card go up by themselves (%s)" % _fake.videos["live-1"]["snippet"]["description"])
	card.call("refresh")
	await _frames(10)
	_ok(_fake.snippet_puts == puts + 1, "and only once (%d writes)" % (_fake.snippet_puts - puts))
	_ok(_fake.videos["live-1"]["snippet"]["tags"] == ["mine", "own"],
		"an episode that wrote its own tags goes up with them, not the note's line (%s)"
			% [_fake.videos["live-1"]["snippet"]["tags"]])
	card.call("keep_tags", ROOT + "_files/ep1", PackedStringArray(["edited"]))
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "_files/ep1/youtube_tags.json"))
	_ok(kept is Dictionary and (kept as Dictionary)["tags"] == ["edited"] and (kept as Dictionary)["from"] == "words-hash",
		"tags edited by hand are kept as the episode's own, what they were written from kept (%s)" % [kept])
	_fake.videos["live-2"] = {"id": "live-2", "snippet": {"channelId": "UC-arc", "title": "Show: Two", "description": "Old",
		"tags": ["own", "tags"], "categoryId": "22"}, "status": {"privacyStatus": "unlisted"}}
	YouTube.record_upload(rec2, {"id": "live-2", "url": "https://youtu.be/live-2", "privacy": "unlisted"})
	await live.call("_sync_others")
	_ok(str(_fake.videos["live-2"]["snippet"]["description"]).begins_with("Second words")
		and _fake.videos["live-2"]["snippet"]["tags"] == ["own", "tags"]
		and str((YouTube.uploads_in(rec2)[0] as Dictionary).get("channel_id", "")) == "UC-arc",
		"another episode's video, recorded without its channel, is found, kept and given its words, its own tags kept (%s)"
			% _fake.videos["live-2"]["snippet"])
	# videos that keep the words they have: the one shown by its tick, another by its record
	var keeps: CheckBox = live.get("keeps")
	_ok(keeps.visible and not keeps.button_pressed, "a video followed offers to keep its words, and does not unasked")
	_ok(await _until(func() -> bool: return _fake.videos["live-1"]["snippet"]["tags"] == ["edited"]),
		"its edited tags have gone up")
	keeps.button_pressed = true
	YouTube.record_change(rec2, "live-2", {"keeps_words": true})
	var had := [_fake.videos["live-1"]["snippet"], _fake.videos["live-2"]["snippet"]].duplicate(true)
	words["description"] = "Third words"
	card.call("refresh")
	await _frames(40)
	await live.call("_sync_others")
	_ok([_fake.videos["live-1"]["snippet"], _fake.videos["live-2"]["snippet"]] == had
		and (YouTube.uploads_in(rec)[0] as Dictionary).get("keeps_words") == true
		and not (live.get("_all") as Timer).is_stopped(),
		"words changed go to no video that keeps its own, and the rest are still due (%s)" % [had])
	keeps.button_pressed = false
	_ok(await _until(func() -> bool: return str(_fake.videos["live-1"]["snippet"]["description"]).begins_with("Third words"))
		and str(_fake.videos["live-2"]["snippet"]["description"]).begins_with("Second words"),
		"control: unticked, the video takes what the note says now, and the other still keeps its own")
	_fake.videos["linkedvid01"] = {"id": "linkedvid01", "snippet": {"channelId": "UC-arc", "title": "Made elsewhere"},
		"status": {"privacyStatus": "private"}}
	await live.call("_link", "https://www.youtube.com/watch?v=linkedvid01")
	_ok(str((shown.call() as Dictionary).get("id", "")) == "linkedvid01" and live.call("shown_privacy") == "private",
		"a pasted link is the video followed (%s)" % shown.call())
	_fake.videos["inkvideo001"] = {"id": "inkvideo001", "snippet": {"channelId": "UC-ink", "title": "Not ours"},
		"status": {"privacyStatus": "public"}}
	var n := YouTube.uploads_in(rec).size()
	await live.call("_link", "https://youtu.be/inkvideo001")
	_ok(YouTube.uploads_in(rec).size() == n and line.text.contains("Not followed"),
		"a video of a channel not signed in here is not followed (%s)" % line.text)
	holder.queue_free()
	ex.set("_yt", null)
	ex.free()
	return true


## A second channel beside the first: each upload goes up as its own channel, and each sign-in is
## renewed through the client it signed in with.
func _two_channels() -> bool:
	_mode = "accept"
	_fake.account = "UC-ink"
	var got: Dictionary = await _yt.sign_in()
	_ok(not got.has("error") and (got.get("channel", {}) as Dictionary).get("id") == "UC-ink"
		and YouTube.channels().map(func(c: Dictionary) -> String: return c["name"]) == ["@the-arc", "@the-ink"],
		"a second channel signs in beside the first, listed after it (%s)" % got.get("error", ""))
	var res: Dictionary = await _yt.upload(_video("ink.mp4", CHUNK + 3), YouTube.video_body({"title": "To The Ink"}), "UC-ink",
		"")
	_ok(not res.has("error") and res.get("channel_id") == "UC-ink" and res.get("channel") == "The Ink"
		and _fake.last().get("account") == "UC-ink", "an upload to the second channel goes up as that channel (%s)"
			% res.get("error", ""))
	res = await _yt.upload(_video("arc.mp4", CHUNK + 4), YouTube.video_body({"title": "To The Arc"}), "UC-arc", "")
	_ok(not res.has("error") and res.get("channel") == "The Arc" and _fake.last().get("account") == "UC-arc",
		"and one to the first as the first: the two sign-ins kept apart")
	# another client imported since (one the stand-in does not know) costs neither channel its sign-in
	var base := "http://127.0.0.1:%d" % _fake.port
	var stranger := _file("stranger.json", JSON.stringify({"installed": {"client_id": "stranger.apps.googleusercontent.com",
		"project_id": "other-project", "auth_uri": base + "/auth", "token_uri": base + "/token", "client_secret": "other"}}))
	_ok(YouTube.import_client(stranger) == "" and YouTube.signed_in("UC-arc") and YouTube.signed_in("UC-ink"),
		"another client imports, and both channels stay signed in")
	YouTube._expire("UC-ink")
	var refreshes := _fake.refreshes
	var tok: Dictionary = await _yt.access_token("UC-ink")
	_ok(tok.has("token") and _fake.refreshes == refreshes + 1,
		"a channel's sign-in is renewed through the client it signed in with, not the one imported since (%s)"
			% tok.get("error", ""))
	# the control: a channel whose client Google does not know
	var t: Dictionary = YouTube._token("UC-ink")
	(t["client"] as Dictionary)["client_id"] = "stranger.apps.googleusercontent.com"
	(t["client"] as Dictionary)["client_secret"] = "other"
	t["expires_at"] = 0.0
	YouTube._write(YouTube._channel_path("UC-ink"), JSON.stringify(t), true)
	tok = await _yt.access_token("UC-ink")
	_ok(tok.has("bad_client") and tok.has("signed_out") and not YouTube.signed_in("UC-ink")
		and YouTube.channel("UC-ink").get("name") == "@the-ink" and YouTube.signed_in("UC-arc"),
		"control: a client Google does not know signs that channel out and keeps it listed (%s)" % tok.get("error", ""))
	_ok(YouTube.client(YouTube.client_key("stranger.apps.googleusercontent.com")).has("error")
		and YouTube.channel_client("UC-ink") == ""
		and YouTube.client_for("", "UC-ink").get("client_id") == _fake.client_id,
		"that client comes off the list, and the channel's next sign-in goes through another")
	# a secret changed: what is kept under the id is not what Google refused
	var kept_key := YouTube.client_key(_fake.client_id)
	t = YouTube._token("UC-arc")
	(t["client"] as Dictionary)["client_secret"] = "the-old-secret"
	t["expires_at"] = 0.0
	YouTube._write(YouTube._channel_path("UC-arc"), JSON.stringify(t), true)
	tok = await _yt.access_token("UC-arc")
	_ok(tok.has("bad_client") and YouTube.client(kept_key).get("client_secret") == _fake.client_secret,
		"control: refused on an old secret, the client imported since with the new one stays")
	_ok(YouTube.import_client(_client_path) == "", "the stand-in's client imports again")
	return true


## Two clients, two projects, signed in at once: see the header.
func _two_clients() -> bool:
	for ch: Variant in YouTube.channels():
		YouTube.forget_channel(String(ch["id"]))
	_no_clients()
	var first: String = _fake.client_id
	var second := "second.apps.googleusercontent.com"
	var base := "http://127.0.0.1:%d" % _fake.port
	_fake.others = {second: "second-secret"}
	_fake.testers = {first: ["UC-ink"], second: ["UC-arc"]}
	_second_path = _file("second.json", JSON.stringify({"installed": {"client_id": second, "project_id": "second-project",
		"auth_uri": base + "/auth", "token_uri": base + "/token", "client_secret": "second-secret"}}))
	_mode = "accept"
	YouTube.import_client(_client_path)
	_fake.account = "UC-ink"
	var got: Dictionary = await _yt.sign_in()
	_ok((got.get("channel", {}) as Dictionary).get("id") == "UC-ink" and _saw.get("client_id") == first,
		"@the-ink signs in through the first project (%s)" % got.get("error", ""))
	YouTube.import_client(_second_path)
	_fake.account = "UC-arc"
	got = await _yt.sign_in()
	_ok((got.get("channel", {}) as Dictionary).get("id") == "UC-arc" and _saw.get("client_id") == second,
		"@the-arc through the second, imported since (%s)" % got.get("error", ""))
	_ok(YouTube.signed_in("UC-ink") and YouTube.signed_in("UC-arc") and YouTube.channel_client("UC-ink")
		== YouTube.client_key(first)
		and YouTube.channel_client("UC-arc") == YouTube.client_key(second), "signed in at once, each through its own client")
	YouTube._expire("UC-ink")
	YouTube._expire("UC-arc")
	var refreshes := _fake.refreshes
	var ink: Dictionary = await _yt.access_token("UC-ink")
	var arc: Dictionary = await _yt.access_token("UC-arc")
	_ok(ink.has("token") and arc.has("token") and _fake.refreshes == refreshes + 2,
		"each renews through its own, where a token is its client's alone")
	var res: Dictionary = await _yt.upload(_video("ink2.mp4", CHUNK + 3), YouTube.video_body({"title": "To The Ink"}), "UC-ink",
		"")
	_ok(not res.has("error") and _fake.last().get("account") == "UC-ink", "an upload goes up as @the-ink (%s)"
		% res.get("error", ""))
	res = await _yt.upload(_video("arc2.mp4", CHUNK + 4), YouTube.video_body({"title": "To The Arc"}), "UC-arc", "")
	_ok(not res.has("error") and _fake.last().get("account") == "UC-arc", "and one as @the-arc, with no sign-in between (%s)"
		% res.get("error", ""))
	# the report
	YouTube._drop_sign_in("UC-ink")
	_fake.account = "UC-ink"
	got = await _yt.sign_in([YouTube.SCOPE], "", "UC-ink")
	_ok((got.get("channel", {}) as Dictionary).get("id") == "UC-ink" and _saw.get("client_id") == first
		and YouTube.channel_client("UC-ink") == YouTube.client_key(first),
		"THE REPORT: a lapsed channel signs in again through its own project, whatever was imported since (%s)"
			% got.get("error", ""))
	_page = 0
	_yt.sign_in()
	await _frames(5)
	_ok(_saw.get("client_id") == second and _page == 0 and _yt.phase == "signing_in",
		"the control: sent through the last imported, as it had been, its account meets Google's dead end")
	_yt.stop_sign_in()
	await _frames(5)
	return true


## The card's list, through the exporter's dialog: built by hand, as [method _card_sign_in] says why.
func _card_clients() -> bool:
	var first: String = _fake.client_id
	var second := "second.apps.googleusercontent.com"
	var ex: CanvasLayer = (load("res://src/export/exporter.gd") as GDScript).new()
	ex.call("_build_ui")
	var holder := Node.new()
	root.add_child(holder)
	for c: Variant in ex.get_children():
		ex.remove_child(c)
		holder.add_child(c)
	var card: VBoxContainer = (load("res://src/export/youtube_card.gd") as GDScript).new()
	card.set("exporter", ex)
	holder.add_child(card)
	var pick := func(key: String) -> void:
		for i: Variant in (card.get("_clients") as OptionButton).item_count:
			if String((card.get("_clients") as OptionButton).get_item_metadata(i)) == key:
				(card.get("_clients") as OptionButton).select(i)
				card.call("_on_client_picked", i)
	_mode = "accept"
	YouTube._drop_sign_in("UC-ink")
	card.call("apply", {"channel": "UC-ink", "channel_name": "@the-ink"})
	card.set("_seen", [])
	card.call("_refresh_account")
	_ok(String((card.get("_clients") as OptionButton).get_item_metadata((card.get("_clients") as OptionButton).selected))
		== YouTube.client_key(first)
		and (card.get("_account") as Label).text.contains("flow-check"),
		"a lapsed channel's card shows the client it signed in with (%s)" % (card.get("_account") as Label).text)
	_fake.account = "UC-ink"
	card.call("_on_sign")
	_ok(await _until(func() -> bool: return ex.get("_sign") == "ok") and _saw.get("client_id") == first and YouTube.signed_in("UC-ink"),
		"its Sign in goes through it, not the one imported since (%s)" % ex.get("_sign_why"))
	# another picked moves it only on the person's press, and only once it lands
	pick.call(YouTube.client_key(second))
	var opens := _opens
	await _frames(5)
	_ok(_opens == opens and YouTube.channel_client("UC-ink") == YouTube.client_key(first) and (card.get("_sign") as Button).text
		== "Sign in again",
		"picked, nothing opens and nothing changes")
	card.call("_on_sign")
	await _frames(5)
	_ok(ex.get("_sign") == "signing_in" and _saw.get("client_id") == second and _opens == opens + 1,
		"Sign in again goes through the pick, though the channel is signed in")
	_ok((ex.get("_sign_dialog") as AcceptDialog).dialog_text.contains("@the-ink through second-project")
		and (ex.get("_sign_dialog") as AcceptDialog).dialog_text.contains("project second-project")
		and (ex.get("_sign_dialog") as AcceptDialog).dialog_text.contains("test user"),
		"at Google's dead end the dialog names the project whose test users are asked after (%s)"
			% (ex.get("_sign_dialog") as AcceptDialog).dialog_text.left(60))
	(ex.get("_sign_dialog") as AcceptDialog).hide()
	ex.call("_on_sign_close")
	await _frames(5)
	_ok(YouTube.signed_in("UC-ink") and YouTube.channel_client("UC-ink") == YouTube.client_key(first),
		"cancelled, its sign-in stands as it was")
	(_fake.testers[second] as Array).append("UC-ink")
	card.call("_on_sign")
	_ok(await _until(func() -> bool: return ex.get("_sign") == "ok") and YouTube.channel_client("UC-ink") == YouTube.client_key(second),
		"a test user there, it lands, and the channel is that client's (%s)" % ex.get("_sign_why"))
	card.set("_seen", [])
	card.call("_refresh_account")
	_ok(card.call("capture")["client"] == "" and not (card.get("_sign") as Button).visible,
		"the pick is spent: the channel's own is the one shown")
	# "+" goes through the pick
	YouTube.forget_channel("UC-arc")
	(_fake.testers[first] as Array).append("UC-arc")
	pick.call(YouTube.client_key(first))
	_fake.account = "UC-arc"
	card.call("_on_add")
	_ok(await _until(func() -> bool: return card.call("capture")["channel"] == "UC-arc") and _saw.get("client_id") == first
		and YouTube.channel_client("UC-arc") == YouTube.client_key(first) and card.call("capture")["client"] == "",
		"+ signs in through the client picked, with no file asked for (%s)" % ex.get("_sign_why"))
	# an export's check never opens a browser for a channel still signed in
	opens = _opens
	ex.call("_check_sign_in", Callable(), [YouTube.SCOPE], "UC-arc", "@the-arc", YouTube.client_key(second))
	_ok(await _until(func() -> bool: return ex.get("_sign") == "ok") and _opens == opens and YouTube.channel_client("UC-arc") == YouTube.client_key(first),
		"an export whose note picked another uploads as the channel stands, with no browser")
	holder.queue_free()
	ex.free()
	_fake.others = {}
	_fake.testers = {}
	return true


## The YouTube card's sign-in, through the exporter's dialog. The exporter is built by hand and its
## children moved into the tree: its _ready would clear a live render's override.cfg.
func _card_sign_in() -> bool:
	for ch: Variant in YouTube.channels():
		YouTube.forget_channel(String(ch["id"]))
	_fake.account = "UC-arc"
	var ex: CanvasLayer = (load("res://src/export/exporter.gd") as GDScript).new()
	ex.call("_build_ui")
	var holder := Node.new()
	root.add_child(holder)
	for c: Variant in ex.get_children():
		ex.remove_child(c)
		holder.add_child(c)
	var card: VBoxContainer = (load("res://src/export/youtube_card.gd") as GDScript).new()
	card.set("exporter", ex)
	holder.add_child(card)
	# bound to a Episodes card, as every panel binds its own (YouTubeCard.name_from), kept in no file
	var names: VBoxContainer = (load("res://src/ui/script_writer.gd") as GDScript).new()
	names.call("setup", "youtube_flow_check", PackedStringArray(), "note")
	(names.get("doc") as VBoxContainer).set("_sync", false)
	(names.get("doc") as VBoxContainer).set("_fields", {"title": "A Note"})
	card.call("name_from", names)

	# no client yet: ticking asks for nothing, and says what is missing; Set up… asks for the file
	_no_clients()
	_opens = 0
	(card.get("_upload") as CheckBox).button_pressed = true
	await _frames(3)
	_ok(card.call("ticked") and ex.get("_sign") != "client" and not (ex.get("_setup") as Window).visible
		and _opens == 0 and str(card.call("why_not_signed")).contains("Set up"),
		"ticking with no client ticks the box, opens nothing and says the client is missing")
	card.call("_on_client")
	ex.call("_on_client_file", _client_path)
	await _frames(3)
	(ex.get("_setup") as Window).hide()
	await _frames(2)
	_ok(YouTube.has_client() and _opens == 0 and str(card.call("why_not_signed")).contains("Sign in to a channel"),
		"Set up… takes the file, and still no browser opens until a press asks for one")

	_mode = "block"
	card.call("_on_add")
	await _frames(10)
	_ok(ex.get("_sign") == "signing_in" and (ex.get("_sign_dialog") as AcceptDialog).visible and _opens == 1,
		"+ opens the browser and a dialog")
	_ok((ex.get("_sign_dialog") as AcceptDialog).dialog_text.contains("Access blocked")
		and (ex.get("_sign_dialog") as AcceptDialog).dialog_text.contains("test user"),
		"while Google's page is a dead end, the dialog names the test-user block")
	_mode = "accept"
	ex.call("_on_sign_action", "again")
	_ok(await _until(func() -> bool: return ex.get("_sign") == "ok"), "the account allowed, the page opened again finishes the SAME sign-in")
	_ok(_opens == 2 and YouTube.signed_in("UC-arc") and not (ex.get("_sign_dialog") as AcceptDialog).visible
		and str(card.call("why_not_signed")).is_empty(),
		"signed in: the dialog closes and nothing stands in the upload's way")
	_ok(card.call("capture")["channel"] == "UC-arc" and card.call("capture")["channel_name"] == "@the-arc",
		"a note with no channel takes the one + signed in to")

	YouTube._drop_sign_in("UC-arc")
	var opened := _opens
	(card.get("_upload") as CheckBox).button_pressed = false
	(card.get("_upload") as CheckBox).button_pressed = true
	await _frames(5)
	_ok(_opens == opened and card.call("ticked") and str(card.call("why_not_signed")).contains("Sign in below"),
		"its sign-in lapsed, ticking opens nothing: Sign in below is asked for")
	_mode = "block"
	card.call("_on_sign")
	await _frames(5)
	(ex.get("_sign_dialog") as AcceptDialog).hide()
	ex.call("_on_sign_close")
	await _frames(5)
	_ok(ex.get("_sign") == "failed" and (ex.get("_sign_why") as String).contains("cancelled") and (ex.get("_yt") as YouTube).phase
		== "", "closing the dialog cancels the sign-in")

	_mode = "deny"
	card.call("_on_sign")
	_ok(await _until(func() -> bool: return ex.get("_sign") == "failed"), "a refused consent fails the sign-in")
	_ok((ex.get("_sign_dialog") as AcceptDialog).visible
		and (ex.get("_sign_dialog") as AcceptDialog).dialog_text.contains("access_denied")
		and (ex.get("_sign_dialog") as AcceptDialog).dialog_text.contains("test user") and (ex.get("_sign_again") as Button).text
			== "Try again",
		"the dialog says so, with the test-user hint, and offers to try again")
	_mode = "accept"
	ex.call("_on_sign_action", "again")
	_ok(await _until(func() -> bool: return ex.get("_sign") == "ok") and YouTube.signed_in("UC-arc"),
		"trying again signs in")
	# the export's own check never opens a browser: a channel not signed in fails the sign-in, saying where to sign in
	YouTube._drop_sign_in("UC-arc")
	opened = _opens
	ex.call("_check_sign_in", Callable(), [YouTube.SCOPE], "UC-arc", "", "", false, false)
	await _frames(3)
	_ok(ex.get("_sign") == "failed" and (ex.get("_sign_why") as String).contains("Sign in on the Upload card") and _opens
		== opened,
		"an export's sign-in check opens nothing, and says to press Sign in")
	ex.call("_on_sign_action", "again")
	_ok(await _until(func() -> bool: return ex.get("_sign") == "ok") and YouTube.signed_in("UC-arc"), "signed in again")

	# the playlists: the one sign-in asked to see them, and they load with no second one
	_ok(YouTube.granted(YouTube.PLAYLIST_SCOPE, "UC-arc") and str(_saw.get("scope", "")).contains(YouTube.PLAYLIST_SCOPE),
		"the one sign-in asked for the playlists too")
	var swapped := _fake.exchanged
	card.call("load_playlists")
	_ok(await _until(func() -> bool: return (card.get("_playlist") as OptionButton).item_count == 4) and _fake.exchanged == swapped,
		"the playlists load with no second sign-in")
	(card.get("_playlist") as OptionButton).select(2)
	card.call("_on_playlist", 2)
	_ok(card.call("capture")["playlist"] == "PL-2" and card.call("capture")["playlist_title"] == "Shorts",
		"a playlist picked is the block's")
	var m: Dictionary = card.call("meta", {"tags": []})
	_ok(m.get("playlist") == "PL-2" and m.get("channel") == "UC-arc" and ex.call("scopes_for", m)
		== [YouTube.SCOPE, YouTube.PLAYLIST_SCOPE],
		"and the upload asks for it, with the scope it needs, on the note's channel")

	# "+": another channel, which becomes the note's - its person granting uploads and its name alone, for the control below
	_fake.account = "UC-ink"
	_fake.grant_only = " ".join([YouTube.SCOPE, YouTube.READ_SCOPE])
	card.call("_on_add")
	_ok(await _until(func() -> bool: return card.call("capture")["channel"] == "UC-ink"), "+ signs in to another channel, and it becomes the note's")
	_fake.grant_only = ""
	_ok(card.call("capture")["channel_name"] == "@the-ink" and card.call("capture")["playlist"] == ""
		and (card.call("meta", {"tags": []}) as Dictionary).get("channel") == "UC-ink",
		"named by its handle; the playlist, the other channel's, is cleared, and uploads go to it")
	card.set("_seen", [])
	card.call("_refresh_account")
	var chips: Array = (card.get("_chips") as HFlowContainer).get_children().filter(func(c: Node) -> bool: return c != card.get("_add"))
	_ok(chips.map(func(b: Button) -> String: return Card.toggle_words(b)) == ["@the-arc", "@the-ink"] and (chips[1] as Button).button_pressed,
		"a toggle each, the new one pressed")
	(chips[0] as Button).pressed.emit()
	_ok(card.call("capture")["channel"] == "UC-arc" and ex.get("_sign") == "ok",
		"a toggle switches back, with nothing to sign in to")
	# a note opened on a playlist renamed since it was picked: the card loads the list itself, asking and saying nothing, and
	# the block takes YouTube's title; control: a channel whose sign-in may only upload is asked for nothing and keeps the
	# block's title
	var said: Array = []
	var listed0: int = _fake.listed
	var opens0 := _opens
	var reopened: VBoxContainer = (load("res://src/export/youtube_card.gd") as GDScript).new()
	reopened.set("exporter", ex)
	(reopened.get("noted") as Signal).connect(func(m: String) -> void: said.append(m))
	reopened.call("apply", {"channel": "UC-arc", "channel_name": "@the-arc", "playlist": "PL-2", "playlist_title": "Old Shorts"})
	holder.add_child(reopened)
	_ok(await _until(func() -> bool: return reopened.call("capture")["playlist_title"] == "Shorts"),
		"a note opened on a playlist renamed since takes YouTube's title by itself")
	_ok((reopened.get("_playlist") as OptionButton).get_item_text((reopened.get("_playlist") as OptionButton).selected)
		== "Shorts" and _fake.listed > listed0
		and _opens == opens0 and said.is_empty() and ex.get("_sign") == "ok",
		"it shows it, the list loaded with no sign-in and nothing said (%s)" % str(said))
	var ink: VBoxContainer = (load("res://src/export/youtube_card.gd") as GDScript).new()
	ink.set("exporter", ex)
	(ink.get("noted") as Signal).connect(func(m: String) -> void: said.append(m))
	ink.call("apply", {"channel": "UC-ink", "channel_name": "@the-ink", "playlist": "PL-9", "playlist_title": "Old Ink"})
	holder.add_child(ink)
	var listed1: int = _fake.listed
	await _frames(10)
	_ok(not YouTube.granted(YouTube.PLAYLIST_SCOPE, "UC-ink") and not ink.get("_loading") and _fake.listed == listed1
		and _opens == opens0 and said.is_empty() and ink.call("capture")["playlist_title"] == "Old Ink"
		and (ink.get("_playlist") as OptionButton).get_item_text((ink.get("_playlist") as OptionButton).selected) == "Old Ink",
		"the control: a sign-in that may only upload is asked for nothing, and the block's title stays")
	reopened.queue_free()
	ink.queue_free()
	# A sign-in meant for one channel that lands on another
	YouTube._drop_sign_in("UC-arc")
	_fake.account = "UC-ink"
	card.call("_on_sign")
	_ok(await _until(func() -> bool: return ex.get("_sign") == "failed"), "a sign-in meant for @the-arc that lands on @the-ink fails")
	_ok((ex.get("_sign_why") as String).contains("@the-ink") and (ex.get("_sign_why") as String).contains("@the-arc")
		and (ex.get("_sign_dialog") as AcceptDialog).visible
		and (ex.get("_sign_dialog") as AcceptDialog).dialog_text.contains("@the-arc") and card.call("capture")["channel"]
			== "UC-arc"
			and not YouTube.signed_in("UC-arc"),
		"saying where it landed and which to choose; the note's channel stays (%s)" % ex.get("_sign_why"))
	_fake.account = "UC-arc"
	ex.call("_on_sign_action", "again")
	_ok(await _until(func() -> bool: return ex.get("_sign") == "ok") and YouTube.signed_in("UC-arc"), "trying again on that channel signs it in")

	_mode = "block"
	ex.call("_check_sign_in")
	await _frames(5)
	var first: String = (ex.get("_yt") as YouTube).sign_in_url
	_mode = "accept"
	ex.call("_check_sign_in")
	_ok(await _until(func() -> bool: return ex.get("_sign") == "ok"), "a newer sign-in replaces one still waiting, and finishes")
	await _frames(5)
	_ok(ex.get("_sign") == "ok" and not first.is_empty() and (ex.get("_yt") as YouTube).sign_in_url.is_empty()
		and (ex.get("_yt") as YouTube).phase == "",
		"the replaced one reports nothing over it")
	holder.queue_free()
	names.queue_free()          # with the card, which reads it until it goes
	ex.free()
	return true


func _thumbnail() -> bool:
	var file := _video("four.mp4", CHUNK + 99)
	var jpg := _video("four.thumbnail.jpg", 4096)
	_fake.thumb_forbidden = false
	YouTube.queue(file, YouTube.video_body({"title": "With A Thumbnail"}), "UC-arc", "", jpg)
	var res: Dictionary = await _yt.resume()
	var id := str(res.get("id", ""))
	_ok(not res.has("error") and res.get("thumbnail") == true and str(res.get("thumbnail_error", "x")).is_empty(),
		"a queued thumbnail is set once the video is up (%s)" % res.get("thumbnail_error", res.get("error", "")))
	_ok(_fake.thumbs.get(id, PackedByteArray()) == FileAccess.get_file_as_bytes(jpg),
		"YouTube got exactly the image, for that video")
	var file2 := _video("five.mp4", CHUNK + 7)
	_fake.thumb_forbidden = true
	YouTube.queue(file2, YouTube.video_body({"title": "No Thumbnail Allowed"}), "UC-arc", "", jpg)
	var res2: Dictionary = await _yt.resume()
	_fake.thumb_forbidden = false
	_ok(not res2.has("error") and str(res2.get("url", "")).begins_with("https://youtu.be/") and res2.get("thumbnail") == false
		and str(res2.get("thumbnail_error", "")).contains("verified channel"),
		"a channel that may not set thumbnails still has its video, and is told why (%s)" % res2.get("thumbnail_error", ""))
	return true


## A real frame of a real video, taken by the exporter's own code - where ffmpeg is installed.
func _frame() -> bool:
	if not Deps.has("ffmpeg"):
		print("  skip  no ffmpeg here: the frame is not taken")
		return true
	var mp4 := ProjectSettings.globalize_path(ROOT + "_files/clip.mp4")
	var out: Array = []
	OS.execute(Deps.resolve("ffmpeg"),
		["-y", "-loglevel", "error", "-f", "lavfi", "-i", "testsrc=duration=4:size=640x360:rate=25",
		"-pix_fmt", "yuv420p", mp4], out)
	var ex: CanvasLayer = (load("res://src/export/exporter.gd") as GDScript).new()
	ex.call("_build_ui")
	var jpg: String = await ex.call("_take_thumbnail", mp4, 1.5)
	var img := Image.load_from_file(jpg) if not jpg.is_empty() else null
	_ok(img != null and img.get_width() == 1280 and img.get_height() == 720 and jpg.ends_with("clip.thumbnail.jpg"),
		"the exporter takes a 1280x720 frame of the saved video, beside it (%s)" % jpg)
	_ok(await ex.call("_take_thumbnail", mp4 + ".missing.mp4", 1.0) == "", "no video, no thumbnail - and no hang")
	ex.free()
	return true

# --- the stand-in for Google ---------------------------------------------------------------------

class FakeGoogle extends Node:
	var client_id := "flow-check.apps.googleusercontent.com"
	var client_secret := "flow-check-secret"
	var code := "4/0AQ-flow+check"
	var challenge := ""        # from the consent URL the browser opened
	var redirect := ""
	var refresh_ok := true
	var exchanged := 0
	var refreshes := 0
	var status_checks := 0
	var revoked: Array = []
	var thumbs := {}           # video id -> the image bytes set as its thumbnail
	var thumb_forbidden := false
	var asked := ""            # the scopes the last consent URL asked for: what a sign-in is granted
	var grant_only := ""       # what the person grants instead, "" for all they were asked (an unticked box on the consent page)
	var account := "UC-arc"    # the channel the person picks on the next consent page
	var others := {}           # another project's clients: id -> secret
	var testers := {}          # client id -> the accounts its project lets in: anyone, when it is not named
	const CHANNELS := {"UC-arc": {"handle": "@the-arc", "title": "The Arc"}, "UC-ink": {"handle": "@the-ink", "title": "The Ink"}}
	var named := 0             # times a sign-in's channel was asked
	var listed := 0            # pages of playlists asked for
	var playlists := {"UC-arc": [{"id": "PL-1", "title": "Readings"}, {"id": "PL-2", "title": "Shorts"},
		{"id": "PL-3", "title": "Drafts"}],
		"UC-ink": [{"id": "PL-9", "title": "Ink Drafts"}]}
	var items := {}            # playlist id -> the video ids added to it
	var videos := {}           # video resources, including those not uploaded by this app
	var managed: Array = []
	var management_requests := 0
	var snippet_puts := 0      # snippet updates written
	var management_401 := false
	var management_forbidden := ""
	var management_list_error := false
	var upload_privacy := ""    # YouTube may restrict an unaudited project's new upload to private
	var sessions := {}         # id -> {meta, declared, type, data, id}
	var order: Array = []      # session ids, oldest first
	var faults := {}           # chunk number -> "503" | "half" | "401"
	var chunks := 0            # chunks received
	var on_chunk := Callable()
	var port := 0
	var _tcp := TCPServer.new()
	var _conns: Array = []
	var _live := {}            # access tokens it honors -> {account, scope}
	var _refresh := {}         # refresh tokens it honors -> {account, scope}
	var _issued := 0

	func start() -> int:
		_tcp.listen(0, "127.0.0.1")
		port = _tcp.get_local_port()
		return port

	func last() -> Dictionary:
		return sessions[order[order.size() - 1]] if not order.is_empty() else {}

	func _process(_dt: float) -> void:
		while _tcp.is_connection_available():
			_conns.append({"peer": _tcp.take_connection(), "buf": PackedByteArray()})
		for c: Variant in _conns.duplicate():
			var conn: Dictionary = c
			var peer: StreamPeerTCP = conn["peer"]
			peer.poll()
			if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				_conns.erase(conn)
				continue
			var n := peer.get_available_bytes()
			if n > 0:
				var buf: PackedByteArray = conn["buf"]
				buf.append_array(peer.get_partial_data(n)[1] as PackedByteArray)
				conn["buf"] = buf
			var req := HttpWire.parse_request(conn["buf"])
			if req.is_empty():
				continue
			_conns.erase(conn)
			var out := _route(req)
			peer.put_data(HttpWire.http_response(int(out["status"]), str(out.get("body", "")), out.get("headers", {})))
			peer.disconnect_from_host()

	func _route(req: Dictionary) -> Dictionary:
		var path := str(req.get("path", ""))
		var method := str(req.get("method", ""))
		var headers: Dictionary = req.get("headers", {})
		var body: PackedByteArray = req.get("body", PackedByteArray())
		if method == "POST" and path == "/token":
			return _token(YouTube.query_of("/?" + body.get_string_from_utf8()))
		if method == "POST" and path == "/revoke":
			revoked.append(str(YouTube.query_of("/?" + body.get_string_from_utf8()).get("token", "")))
			return {"status": 200}
		var who: Dictionary = _live.get(str(headers.get("authorization", "")).trim_prefix("Bearer "), {})
		if who.is_empty():
			return _json(401, {"error": {"code": 401, "message": "Invalid Credentials", "errors": [{"reason": "authError"}]}})
		var scopes := str(who["scope"]).split(" ")
		if method == "POST" and path.begins_with("/upload/youtube/v3/videos?"):
			var q := YouTube.query_of(path)
			if q.get("uploadType") != "resumable":
				return _json(400, {"error": {"code": 400, "message": "bad query"}})
			var j := JSON.new()
			if j.parse(body.get_string_from_utf8()) != OK:
				return _json(400, {"error": {"code": 400, "message": "bad metadata"}})
			var id := "vid-%d" % (sessions.size() + 1)
			sessions[id] = {"id": id, "meta": j.data, "parts": str(q.get("part", "")),
				"declared": int(str(headers.get("x-upload-content-length", "0"))),
				"type": str(headers.get("x-upload-content-type", "")), "data": PackedByteArray(), "account": who["account"]}
			order.append(id)
			return {"status": 200, "headers": {"Location": "http://127.0.0.1:%d/session/%s" % [port, id]}}
		if method == "POST" and path.begins_with("/thumbnails/set?"):
			var tq := YouTube.query_of(path)
			if thumb_forbidden:
				return _json(403,
					{"error": {"code": 403,
					"message": "The authenticated user doesn't have permissions to upload and set custom video thumbnails.",
					"errors": [{"reason": "forbidden"}]}})
			if tq.get("uploadType") != "media" or not str(headers.get("content-type", "")).begins_with("image/") \
				or body.is_empty():
				return _json(400, {"error": {"code": 400, "message": "bad thumbnail request"}})
			thumbs[str(tq.get("videoId", ""))] = body
			return _json(200, {"kind": "youtube#thumbnailSetResponse", "items": [{"default": {"url": "x"}}]})
		if method == "GET" and path.begins_with("/youtube/v3/channels?"):
			named += 1
			var cq := YouTube.query_of(path)
			if cq.get("mine") != "true" or not (scopes.has(YouTube.READ_SCOPE) or scopes.has(YouTube.PLAYLIST_SCOPE)):
				return _json(403, {"error": {"code": 403, "message": "Request had insufficient authentication scopes.",
					"errors": [{"reason": "insufficientPermissions"}]}})
			var c: Dictionary = CHANNELS[who["account"]]
			return _json(200, {"kind": "youtube#channelListResponse", "items": [{"id": who["account"],
				"snippet": {"title": c["title"], "customUrl": c["handle"]}}]})
		if method == "GET" and path.begins_with("/youtube/v3/playlists?"):
			return _playlists(YouTube.query_of(path), who)
		if (method == "GET" and path.begins_with("/youtube/v3/playlistItems?")) or path.begins_with("/youtube/v3/videos?"):
			return _manage(method, path, body, who)
		if method == "POST" and path.begins_with("/youtube/v3/playlistItems?"):
			var j := JSON.new()
			if not scopes.has(YouTube.PLAYLIST_SCOPE) or j.parse(body.get_string_from_utf8()) != OK:
				return _json(403, {"error": {"code": 403, "message": "Request had insufficient authentication scopes.",
					"errors": [{"reason": "insufficientPermissions"}]}})
			var snip: Dictionary = (j.data as Dictionary).get("snippet", {})
			var list := str(snip.get("playlistId", ""))
			if not (playlists[who["account"]] as Array).any(func(p: Dictionary) -> bool: return p["id"] == list):
				return _json(404,
					{"error": {"code": 404, "message": "Playlist not found.", "errors": [{"reason": "playlistNotFound"}]}})
			var vids: Array = items.get(list, [])
			vids.append(str((snip.get("resourceId", {}) as Dictionary).get("videoId", "")))
			items[list] = vids
			return _json(200, {"kind": "youtube#playlistItem", "id": "item-%d" % vids.size()})
		if method == "PUT" and path.begins_with("/session/"):
			return _chunk(path.trim_prefix("/session/"), str(headers.get("content-range", "")), body)
		return _json(404, {"error": {"code": 404, "message": "no such thing"}})

	func _token(f: Dictionary) -> Dictionary:
		var known: bool = (f.get("client_id") == client_id and f.get("client_secret") == client_secret) \
			or (others.has(f.get("client_id")) and others[f.get("client_id")] == f.get("client_secret"))
		if not known:
			return _json(401, {"error": "invalid_client", "error_description": "The OAuth client was not found."})
		match str(f.get("grant_type", "")):
			"authorization_code":
				if f.get("code") != code or f.get("redirect_uri") != redirect \
						or YouTube.challenge(str(f.get("code_verifier", ""))) != challenge:
					return _json(400, {"error": "invalid_grant", "error_description": "Bad Request"})
				exchanged += 1
				var granted := grant_only if not grant_only.is_empty() else (asked if not asked.is_empty() else YouTube.SCOPE)
				var rt := "rt-" + account
				_refresh[rt] = {"account": account, "scope": granted, "client": f.get("client_id")}
				return _json(200, {"access_token": _issue(_refresh[rt]), "expires_in": 3599, "refresh_token": rt,
					"scope": granted, "token_type": "Bearer"})
			"refresh_token":
				var held: Dictionary = _refresh.get(str(f.get("refresh_token", "")), {})
				if held.is_empty() or not refresh_ok or held.get("client") != f.get("client_id"):
					return _json(400, {"error": "invalid_grant", "error_description": "Token has been expired or revoked."})
				refreshes += 1
				return _json(200,
					{"access_token": _issue(held), "expires_in": 3599, "scope": held["scope"], "token_type": "Bearer"})
		return _json(400, {"error": "unsupported_grant_type"})

	func _chunk(id: String, range_text: String, body: PackedByteArray) -> Dictionary:
		if not sessions.has(id):
			return _json(404, {"error": {"code": 404, "message": "session not found"}})
		var s: Dictionary = sessions[id]
		var data: PackedByteArray = s["data"]
		var total := int(range_text.get_slice("/", 1))
		if range_text.begins_with("bytes */"):
			status_checks += 1
			return _done(s) if data.size() == total else _incomplete(data.size())
		chunks += 1
		var n := chunks
		if on_chunk.is_valid():
			on_chunk.call(n)
		match str(faults.get(n, "")):
			"503":
				return _json(503, {"error": {"code": 503, "message": "Backend Error", "errors": [{"reason": "backendError"}]}})
			"401":
				_live.clear()
				return _json(401, {"error": {"code": 401, "message": "Invalid Credentials", "errors": [{"reason": "authError"}]}})
		var start := int(range_text.trim_prefix("bytes ").get_slice("-", 0))
		if start != data.size():
			return _json(400, {"error": {"code": 400, "message": "chunk at %d, but %d bytes are held" % [start, data.size()]}})
		var keep := body.slice(0, body.size() >> 1) if str(faults.get(n, "")) == "half" else body
		data.append_array(keep)
		s["data"] = data
		return _done(s) if data.size() == total else _incomplete(data.size())

	func _done(s: Dictionary) -> Dictionary:
		var meta: Dictionary = s["meta"]
		if not upload_privacy.is_empty():
			meta["status"]["privacyStatus"] = upload_privacy
		videos[s["id"]] = {"id": s["id"], "snippet": {"channelId": s["account"]},
			"status": (meta["status"] as Dictionary).duplicate()}
		return _json(201, {"kind": "youtube#video", "id": s["id"],
			"snippet": {"title": meta["snippet"]["title"], "channelId": s["account"],
				"channelTitle": (CHANNELS[s["account"]] as Dictionary)["title"]},
			"status": {"privacyStatus": meta["status"]["privacyStatus"], "uploadStatus": "uploaded"}})

	func _manage(method: String, path: String, body: PackedByteArray, who: Dictionary) -> Dictionary:
		management_requests += 1
		if management_401:
			management_401 = false
			_live.clear()
			return _json(401, {"error": {"message": "Invalid Credentials"}})
		if not str(who["scope"]).split(" ").has(YouTube.PLAYLIST_SCOPE):
			return _json(403, {"error": {"message": "insufficientPermissions"}})
		var q := YouTube.query_of(path)
		if path.begins_with("/youtube/v3/playlistItems?"):
			if management_list_error:
				return _json(503, {"error": {"message": "Backend Error"}})
			var all: Array = items.get(q.get("playlistId"), [])
			var at := int(str(q.get("pageToken", "0")))
			var page: Array = all.slice(at, at + 2).map(func(id: String) -> Dictionary: return {"contentDetails": {"videoId": id}})
			var out := {"items": page}
			if at + 2 < all.size():
				out["nextPageToken"] = str(at + 2)
			return _json(200, out)
		if method == "GET":
			var ids := str(q.get("id", "")).split(",")
			if ids.size() > 50 or q.get("part") != "snippet,status":
				return _json(400, {"error": {"message": "bad video list request"}})
			var out: Array = []
			for id in ids:
				if videos.has(id):
					out.append(videos[id])
			return _json(200, {"items": out})
		var data: Dictionary = JSON.parse_string(body.get_string_from_utf8())
		var id := str(data.get("id", ""))
		if q.get("part") == "snippet":
			if data.keys().size() != 2 or not videos.has(id) or videos[id]["snippet"]["channelId"] != who["account"] \
					or str((data["snippet"] as Dictionary).get("title", "")).is_empty():
				return _json(400, {"error": {"message": "bad snippet update request"}})
			var sn: Dictionary = (data["snippet"] as Dictionary).duplicate()
			sn["channelId"] = who["account"]
			videos[id]["snippet"] = sn
			snippet_puts += 1
			return _json(200, videos[id])
		if id == management_forbidden:
			return _json(403, {"error": {"message": "forbiddenPrivacySetting"}})
		if q.get("part") != "status" or data.keys().size() != 2 or not videos.has(id) \
				or videos[id]["snippet"]["channelId"] != who["account"]:
			return _json(400, {"error": {"message": "bad video update request"}})
		var status: Dictionary = data["status"]
		for key: Variant in status:
			if key not in ["privacyStatus", "embeddable", "license", "publicStatsViewable", "selfDeclaredMadeForKids",
				"containsSyntheticMedia"]:
				return _json(400, {"error": {"message": "invalid status field"}})
		videos[id]["status"] = status
		managed.append(id)
		return _json(200, videos[id])

	## Two playlists a page, so a channel's three take two pages: those of the channel [param who]
	## signs in to.
	func _playlists(q: Dictionary, who: Dictionary) -> Dictionary:
		listed += 1
		if q.get("mine") != "true" or not str(who["scope"]).split(" ").has(YouTube.PLAYLIST_SCOPE):
			return _json(403, {"error": {"code": 403, "message": "Request had insufficient authentication scopes.",
				"errors": [{"reason": "insufficientPermissions"}]}})
		var from := int(str(q.get("pageToken", "0")))
		var page: Array = []
		var all: Array = playlists[who["account"]]
		for p: Variant in all.slice(from, from + 2):
			page.append({"id": p["id"], "snippet": {"title": p["title"]}, "status": {"privacyStatus": "public"},
				"contentDetails": {"itemCount": 1}})
		var out := {"kind": "youtube#playlistListResponse", "items": page}
		if from + 2 < all.size():
			out["nextPageToken"] = str(from + 2)
		return _json(200, out)

	func _incomplete(held: int) -> Dictionary:
		return {"status": 308, "headers": {"Range": "bytes=0-%d" % (held - 1)} if held > 0 else {}}

	## An access token for [param held]'s channel, with its scopes.
	func _issue(held: Dictionary) -> String:
		_issued += 1
		var t := "at-%d" % _issued
		_live[t] = held
		return t

	func _json(status: int, value: Variant) -> Dictionary:
		return {"status": status, "body": JSON.stringify(value), "headers": {"Content-Type": "application/json"}}

extends Node

## YouTube - sign in to the author's YouTube channel and upload a finished export to it.
##
## The Google client is the author's own: a Cloud project's "Desktop app" OAuth client, imported once from the JSON file
## Google hands out ([method import_client]) and kept in `user://youtube/clients/`, never in the repository. Every client is
## kept ([method clients]); [method client_for] says which a sign-in goes through: a note's pick, else the client the channel
## signed in with, else the one imported last. A channel goes back through its own client (a test-user list is one Cloud
## project's).
##
## Signing in is Google's installed-app flow ([method sign_in]): ghost's browser ([Browsing]) opens the consent page, Google
## redirects to a one-shot listener on 127.0.0.1 with a code, and the code is traded for tokens with its PKCE verifier. Every
## sign-in asks for all it may need at once ([constant ALL]: uploads, playlists, the channel's name), so no later step signs in
## again; one whose person granted less is asked again for what it lacks ([method granted]). The refresh token is kept owner
## read/write only with the scopes granted; it lapses after 7 days while the Cloud project is in "Testing".
##
## A sign-in is a channel, kept under the channel it landed on (`channels/<id>.json`), named by its handle else its title,
## with a copy of the client it signed in with. A lapsed sign-in keeps its channel and client, to sign in again.
##
## An upload is resumable ([method resume]): a session opened with the video's metadata, the file in chunks, a failed chunk
## asks YouTube how much arrived, an expired access token is renewed. It waits in `pending.json` from [method queue] until
## the video is up.
##
## It knows nothing of any mode: a note's YouTube card ([YouTubeCard]) says what the video is called, says, who may see it and
## its playlist (see [member Exporter.upload_provider]); [method video_body] turns that into the request. Loaded by path (no
## class_name), so a launch from a terminal never waits on the editor's class cache.

const SCOPE := "https://www.googleapis.com/auth/youtube.upload"
## What a playlist needs on top: `playlists.list` (mine) and `playlistItems.insert` take nothing narrower than managing the
## account.
const PLAYLIST_SCOPE := "https://www.googleapis.com/auth/youtube"
## What naming a sign-in's channel takes (`channels.list`, mine): the upload scope may not read it.
const READ_SCOPE := "https://www.googleapis.com/auth/youtube.readonly"
## What every sign-in asks for: an upload, its playlist and the channel's name, all at once.
const ALL := [SCOPE, PLAYLIST_SCOPE, READ_SCOPE]
const ROOT := "user://youtube"
## The folder under [constant ROOT] each channel's sign-in is kept in.
const CHANNELS := "channels"
## The folder under [constant ROOT] each imported client is kept in, named by its [method client_key].
const CLIENTS := "clients"
## The one slot under [constant ROOT] a client was kept in before clients were listed: read, never written.
const OLD_CLIENT := "client.json"
## Where a client that does not say goes for the consent page, and for tokens.
const AUTH_URI := "https://accounts.google.com/o/oauth2/auth"
const TOKEN_URI := "https://oauth2.googleapis.com/token"
## Every upload goes up private unless the note's card says otherwise, says it is not made for kids, declares itself altered
## or synthetic content (the voice is synthesized, and a mode's pictures may be painted by a model), and declares no paid
## promotion. The category is People & Blogs unless the card says another.
const PRIVACY := "private"
## Who may see an upload, in the order the card offers them: YouTube's own words, and ours.
const PRIVACIES := {"private": "Private", "unlisted": "Unlisted", "public": "Public"}
## Applied as a video goes Public in its playlist - uploaded Public, or turned Public on the Upload card later - never to one
## that stays Unlisted or Private; the video's own visibility stays as chosen.
const MANAGEMENT_POLICIES := {
	"none": {"label": "None", "blurb": "Leave every other video's visibility as it is."},
	"unlist_others": {"label": "Unlist older videos",
		"blurb": ("When a video goes Public in the selected playlist - uploaded Public, or turned Public here later - make every other Public video owned by this channel "
		+ "in that playlist Unlisted. Private videos and scheduled publication stay unchanged. "
		+ "The new upload keeps the Visibility chosen above. Unlisted videos remain accessible by link and in a playlist viewers can access. "
		+ "Visibility changes apply everywhere a video appears, including other playlists. Videos owned by other channels cannot be changed. "
		+ "Only a Public visibility uses it: an Unlisted or Private upload leaves every other video alone.")},
}
## The categories an upload may go up in, by YouTube's id, in YouTube Studio's words and order: the ones `videoCategories.list`
## marks assignable (the rest - Shorts, Trailers, Movies - an upload cannot take). The note's card picks one.
const CATEGORIES := {"2": "Autos & Vehicles", "23": "Comedy", "27": "Education", "24": "Entertainment",
	"1": "Film & Animation", "20": "Gaming", "26": "Howto & Style", "10": "Music", "25": "News & Politics",
	"29": "Nonprofits & Activism", "22": "People & Blogs", "15": "Pets & Animals",
	"28": "Science & Technology", "17": "Sports", "19": "Travel & Events"}
## A note's names, filled in its title and description ([method title_shape], [YouTubeCard]).
const Macros := preload("res://src/core/macros.gd")
## The browser's redirect caught, and one HTTP exchange: what every upload site's sign-in shares.
const OAuth := preload("res://src/export/oauth.gd")
## The title a new YouTube card starts with: macros every note fills ([constant Macros.ROWS]).
const TITLE_TEMPLATE := "%title%: %episode%"
const CATEGORY := "22"
## What a video's thumbnail is, the note's YouTube card's choice, never a mode's: YouTube's own (the default), a frame of the
## video's title screen (only a take that opened on its title has one, [method Openings.of_take]), or a picture painted for
## the episode ([YouTubeThumbnail]).
const THUMBNAILS := {
	"youtube": {"label": "YouTube's choice", "blurb": "No thumbnail is set: YouTube offers frames of the video and shows one until another is picked in YouTube Studio."},
	"title": {"label": "Title screen", "blurb": "A frame of the video's opening with the show's name fully up over the picture out of focus - only when the video opens on its title (Opening, on the Intro & outro card)."},
	"painted": {"label": "Painted", "blurb": "Painted for each episode from what it says: a writer reads the episode and describes a thumbnail that is true of it and makes a viewer want to watch, and a painter paints it. The Pipeline card lists it, and ⟳ on its row paints it again."},
}
const THUMBNAIL := "youtube"
## A thumbnail's size, as YouTube recommends it (a portrait video's, turned).
const THUMBNAIL_SIZE := Vector2i(1280, 720)
## A playlist's page, as the description links it: the playlist's id follows.
const PLAYLIST_LINK := "https://www.youtube.com/playlist?list="
const PAID_PROMOTION := false
## YouTube's limits: the title in characters, the description in bytes of UTF-8, and the tags in
## characters counted as YouTube counts them (see [method tags_length]).
const TITLE_MAX := 100
const DESCRIPTION_MAX := 5000
const TAGS_MAX := 500
## A chapter is at least this many seconds, or YouTube shows none of them; the last one counts to the video's end ([method
## fit_chapters]).
const CHAPTER_LEAST := 10.0
## The fewest chapters YouTube draws: a video with fewer has none listed at all.
const CHAPTERS_LEAST := 3
## A chunk: a multiple of 256 KiB, as the protocol requires of every chunk but the last.
const CHUNK := 8 * 1024 * 1024
## Seconds the browser's answer is waited for, and one chunk may take.
const SIGN_IN_TIMEOUT := OAuth.SIGN_IN_TIMEOUT
const CHUNK_TIMEOUT := 600.0
## Failures in a row before an upload stops (and waits to be resumed); the waits between them
## double, to a minute.
const MAX_TRIES := 8
const RETRY := [500, 502, 503, 504]

## Moved aside under test, so a test never touches the author's client, sign-in or uploads.
static var root := ROOT
## Where uploads and revocations go: Google's, unless a test stands in for it.
static var upload_url := "https://www.googleapis.com/upload/youtube/v3/videos"
static var revoke_url := "https://oauth2.googleapis.com/revoke"
static var thumbnail_url := "https://www.googleapis.com/upload/youtube/v3/thumbnails/set"
static var playlists_url := "https://www.googleapis.com/youtube/v3/playlists"
static var playlist_items_url := "https://www.googleapis.com/youtube/v3/playlistItems"
static var videos_url := "https://www.googleapis.com/youtube/v3/videos"
static var channels_url := "https://www.googleapis.com/youtube/v3/channels"
static var chunk := CHUNK
## Seconds per step of the wait between failures; a test shortens it.
static var backoff_unit := 1.0
## How the consent page is opened: ghost's browser ([Browsing]), unless a test plays the browser.
static var open_url: Callable = Callable()

## "" | "signing_in" | "uploading": a change is work begun or ended ([WorkWatch]).
var phase := "":
	set(v):
		if v != phase:
			phase = v
			WorkWatch.moved()
## How much of the upload YouTube has confirmed, 0..1.
var progress := 0.0
## The consent page of the sign-in waiting now, "" when none: to open again, or to copy.
var sign_in_url: String:
	get:
		return _waiting.url
var _stop := false
## Which sign-in may still finish: a newer one, or a cancel, moves it on.
var _waiting := OAuth.Waiting.new()


# --- the client ----------------------------------------------------------------------------------

## The Google client file's fields: `{client_id, client_secret, project_id, auth_uri, token_uri}`,
## or `{error}` saying what is wrong with it. Only a "Desktop app" client works here: the flow
## needs the loopback redirect Google gives installed apps.
static func parse_client(text: String) -> Dictionary:
	var j := JSON.new()
	if text.strip_edges().is_empty() or j.parse(text) != OK or not (j.data is Dictionary):
		return {"error": "that file is not a Google OAuth client (it is not JSON)"}
	var d: Dictionary = j.data
	if not (d.get("installed") is Dictionary):
		if d.get("web") is Dictionary:
			return {"error": "that is a \"Web application\" client - in Google Cloud, create an OAuth "
				+ "client of type \"Desktop app\" and import its file"}
		return {"error": "that file is not a Google OAuth client (it has no \"installed\" section)"}
	return _client_fields(d["installed"])


## Client [param c]'s fields, from a client file's `installed` section or a channel's copy of it: as
## [method parse_client] says, or `{error}`.
static func _client_fields(c: Dictionary) -> Dictionary:
	var out := {"client_id": str(c.get("client_id", "")).strip_edges(),
		"client_secret": str(c.get("client_secret", "")).strip_edges(),
		"project_id": str(c.get("project_id", "")).strip_edges(),
		"auth_uri": str(c.get("auth_uri", AUTH_URI)).strip_edges(),
		"token_uri": str(c.get("token_uri", TOKEN_URI)).strip_edges()}
	if String(out["client_id"]).is_empty() or String(out["client_secret"]).is_empty():
		return {"error": "the client file has no client_id or client_secret"}
	for k: Variant in ["auth_uri", "token_uri"]:
		if not _google_endpoint(String(out[k])):
			return {"error": "the client file's %s is not a Google address" % k}
	return out


## Whether [param url] may receive the client's secret and a sign-in code: Google's own hosts over
## https, or this machine over http (a test standing in for Google).
static func _google_endpoint(url: String) -> bool:
	if not url.contains("://"):
		return false
	var host := url.get_slice("://", 1).get_slice("/", 0).get_slice("?", 0).get_slice(":", 0).to_lower()
	if url.begins_with("https://"):
		return host in ["google.com", "googleapis.com"] or host.ends_with(".google.com") \
			or host.ends_with(".googleapis.com")
	return url.begins_with("http://") and host in ["127.0.0.1", "localhost"]


## What a client's file and a note's block name it by: never its id, which a note that may be shared need not carry. "" for no id.
static func client_key(client_id: String) -> String:
	return "" if client_id.is_empty() else client_id.md5_text().left(12)


## What client [param c] is called: its Cloud project's id, as Google's console shows it, else its project's number (the head
## of its id, which is all an older channel copy says of it). "" for no client.
static func client_name(c: Dictionary) -> String:
	var project := str(c.get("project_id", "")).strip_edges()
	if not project.is_empty():
		return project
	var id := str(c.get("client_id", "")).strip_edges()
	return "" if id.is_empty() else "project " + id.get_slice("-", 0)


## The clients kept here, the one imported last at the end: `[{key, name, channels, added}]` - `name` is what the card calls
## one ([method client_name], told apart when two are one project's), `channels` the names of those that signed in with it.
## Only reads.
static func clients() -> Array:
	var kept := _kept_clients()
	var called := {}
	for key: String in kept:
		var named := client_name(kept[key]["client"])
		called[named] = int(called.get(named, 0)) + 1
	var out: Array = []
	for key: String in kept:
		var c: Dictionary = kept[key]["client"]
		var named := client_name(c)
		if int(called[named]) > 1:
			named += " (%s)" % String(c["client_id"]).get_slice("-", 1).left(6)
		out.append({"key": key, "name": named, "channels": kept[key]["channels"], "added": kept[key]["added"]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _sooner(float(a["added"]), String(a["key"]), float(b["added"]), String(b["key"])))
	return out


## Does what was added at [param t0], key [param k0], come before what was added at [param t1], key
## [param k1]?
static func _sooner(t0: float, k0: String, t1: float, k1: String) -> bool:
	return t0 < t1 if t0 != t1 else k0 < k1


## Every client kept here by its key, `{client, added, channels}`: imported, in the old slot, or known only from a channel's
## copy. The first place one is found says what it is.
static func _kept_clients() -> Dictionary:
	var out := {}
	var dir := _path(CLIENTS)
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() == "json":
				var path := dir.path_join(f)
				_found_client(out, parse_client(_read(path)), float(_read_json(path).get("added", 0.0)))
	var old := _path(OLD_CLIENT)
	if FileAccess.file_exists(old):
		_found_client(out, parse_client(_read(old)), float(FileAccess.get_modified_time(old)))
	for t: Dictionary in _channel_files():
		if not (t.get("client") is Dictionary):
			continue
		var c := _client_fields(t["client"])
		_found_client(out, c, float(t.get("added", 0.0)))
		var named := String(_channel_of(t).get("name", ""))
		if not c.has("error") and not named.is_empty():
			(out[client_key(String(c["client_id"]))]["channels"] as Array).append(named)
	for key: String in out:
		(out[key]["channels"] as Array).sort()
	return out


static func _found_client(out: Dictionary, c: Dictionary, added: float) -> void:
	if c.has("error"):
		return
	var key := client_key(String(c["client_id"]))
	if not out.has(key):
		out[key] = {"client": c, "added": added, "channels": []}


## The client [param key] names, as [method parse_client] reads it; "" for the one imported last.
static func client(key := "") -> Dictionary:
	var kept := _kept_clients()
	if kept.is_empty():
		return {"error": "no Google client file has been imported"}
	if not key.is_empty():
		return kept[key]["client"] if kept.has(key) else {"error": "that Google client is not kept here"}
	var last := ""
	for k: String in kept:
		if last.is_empty() or _sooner(float(kept[last]["added"]), last, float(kept[k]["added"]), k):
			last = k
	return kept[last]["client"]


static func has_client() -> bool:
	return not client().has("error")


## The client a sign-in goes through (see the header): the one [param key] names (a note's pick), else the one channel
## [param id] signed in with, else the one imported last. `{error}` when none is kept. A key or a channel's client not kept
## here is passed over: a note may come from another machine.
static func client_for(key: String, id := "") -> Dictionary:
	for k: Variant in [key, channel_client(id)]:
		if not String(k).is_empty():
			var c := client(k)
			if not c.has("error"):
				return c
	return client()


## The key of the client channel [param id] signed in with: "" when it keeps none.
static func channel_client(id: String) -> String:
	var c: Variant = _token(id).get("client")
	return client_key(str((c as Dictionary).get("client_id", "")).strip_edges()) if c is Dictionary else ""


## Import the client file at [param path]: checked, then kept (owner read/write only) beside the others, the one imported
## last. "" on success, else why not. A file imported again replaces its own. No channel changes the client it signed in with.
static func import_client(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "that file does not exist"
	var c := parse_client(FileAccess.get_file_as_string(path))
	if c.has("error"):
		return String(c["error"])
	var err := _keep_client(c, _now())
	if not err.is_empty():
		return err
	print("ghost: YouTube - imported the Google client of project %s" % c["project_id"])
	return ""


static func _client_path(key: String) -> String:
	return _path(CLIENTS.path_join(key + ".json"))


static func _keep_client(c: Dictionary, added: float) -> String:
	return _write(_client_path(client_key(String(c["client_id"]))), JSON.stringify({"added": added,
		"installed": {"client_id": c["client_id"], "client_secret": c["client_secret"],
			"project_id": c["project_id"], "auth_uri": c["auth_uri"], "token_uri": c["token_uri"]}}, "\t"), true)


## Forget client [param key], wherever it was imported to. A channel that signed in with it keeps its copy and its sign-in,
## so the client stays listed: the card offers this only for one no channel holds.
static func forget_client(key: String) -> void:
	if key.is_empty():
		return
	Files.remove(_client_path(key))
	var old := _path(OLD_CLIENT)
	if client_key(str(parse_client(_read(old)).get("client_id", ""))) == key:
		Files.remove(old)


# --- the channels --------------------------------------------------------------------------------

## The channels kept here, in the order they were first signed in to: `[{id, handle, title, name, signed_in}]` - `name` is
## what the card calls one ([method name_of]), and `signed_in` is false once its sign-in has lapsed or been refused (the
## channel stays, to sign in again).
static func channels() -> Array:
	var out: Array = []
	for t: Dictionary in _channel_files():
		var ch := _channel_of(t)
		if not ch.is_empty():
			out.append(ch)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["added"]) < float(b["added"]) if float(a["added"]) != float(b["added"]) \
			else String(a["id"]) < String(b["id"]))
	return out


## Each channel's file, as it is kept.
static func _channel_files() -> Array:
	var out: Array = []
	var dir := _path(CHANNELS)
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == "json":
			out.append(_read_json(dir.path_join(f)))
	return out


## The channel [param id] as kept here (see [method channels]), {} when it is not.
static func channel(id: String) -> Dictionary:
	return _channel_of(_token(id)) if not id.is_empty() else {}


static func _channel_of(t: Dictionary) -> Dictionary:
	var ch: Dictionary = t.get("channel", {}) if t.get("channel") is Dictionary else {}
	if str(ch.get("id", "")).is_empty():
		return {}
	return {"id": str(ch["id"]), "handle": str(ch.get("handle", "")), "title": str(ch.get("title", "")),
		"name": name_of(ch), "signed_in": not str(t.get("refresh_token", "")).is_empty(),
		"added": float(t.get("added", 0.0))}


## What a channel is called: its handle (`@...`), else its title, else its id.
static func name_of(ch: Dictionary) -> String:
	for k: Variant in ["handle", "title", "id"]:
		var s := str(ch.get(k, "")).strip_edges()
		if not s.is_empty():
			return s
	return ""


# --- the sign-in ---------------------------------------------------------------------------------

## Whether channel [param id]'s sign-in is kept. It may still have lapsed: [method access_token] finds out.
static func signed_in(id: String) -> bool:
	return not str(_token(id).get("refresh_token", "")).is_empty()


## Forget channel [param id] altogether: its sign-in and its place on the list. Not its client, whose only copy this may be.
static func forget_channel(id: String) -> void:
	if id.is_empty():
		return
	var t := _token(id)
	if t.get("client") is Dictionary:
		var c := _client_fields(t["client"])
		if not c.has("error") and not FileAccess.file_exists(_client_path(client_key(String(c["client_id"])))):
			_keep_client(c, float(t.get("added", _now())))
	Files.remove(_channel_path(id))


## Forget channel [param id]'s sign-in, keeping the channel: it lapsed, or Google refused it.
static func _drop_sign_in(id: String) -> void:
	var t := _token(id)
	if t.is_empty():
		return
	for k: Variant in ["refresh_token", "access_token", "scope", "expires_at"]:
		t.erase(k)
	_write(_channel_path(id), JSON.stringify(t, "\t"), true)


## Whether channel [param id]'s sign-in may do [param scope]: Google says which scopes it granted with every token, and they
## are kept with it.
static func granted(scope: String, id: String) -> bool:
	if not signed_in(id):
		return false
	return str(_token(id).get("scope", "")).split(" ", false).has(scope)


## [param scopes] that channel [param id]'s sign-in lacks.
static func missing_scopes(scopes: Array, id: String) -> Array:
	return scopes.filter(func(s: String) -> bool: return not granted(s, id))


static func _token(id: String) -> Dictionary:
	return _read_json(_channel_path(id)) if not id.is_empty() else {}


static func _channel_path(id: String) -> String:
	return _path(CHANNELS.path_join(id.validate_filename() + ".json"))


## Keep a sign-in to channel [param ch] (`{id, handle, title}`), made with client [param c] and given [param tok] (Google's
## token reply, [param scope] what it granted): where it was on the list, it stays.
static func _keep(ch: Dictionary, c: Dictionary, tok: Dictionary, scope: String) -> String:
	var id := str(ch.get("id", ""))
	var was := _token(id)
	return _write(_channel_path(id), JSON.stringify({
		"channel": {"id": id, "handle": str(ch.get("handle", "")), "title": str(ch.get("title", ""))},
		"client": {"client_id": c["client_id"], "client_secret": c["client_secret"], "project_id": str(c.get("project_id", "")),
			"auth_uri": str(c.get("auth_uri", AUTH_URI)), "token_uri": c["token_uri"]},
		"refresh_token": str(tok.get("refresh_token", "")), "access_token": str(tok.get("access_token", "")),
		"scope": scope, "expires_at": _now() + float(tok.get("expires_in", 0)) - 60.0,
		"added": float(was.get("added", _now()))}, "\t"), true)


## A PKCE code verifier: 64 characters of base64url from the system's cryptographic randomness
## (RFC 7636 asks for 43 to 128 from that alphabet).
static func verifier() -> String:
	return base64url(Crypto.new().generate_random_bytes(48))


## The S256 challenge for [param v]: base64url of its SHA-256.
static func challenge(v: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(v.to_utf8_buffer())
	return base64url(ctx.finish())


static func base64url(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").replace("=", "")


## Google's consent page for client [param c], answered at [param redirect], asking for [param scopes]. Offline access with
## the consent screen always shown (only that returns a refresh token every time), and the account chooser always shown before
## it, so a browser signed in to one Google account can add another's channel.
static func auth_url(c: Dictionary, redirect: String, code_challenge: String, state: String,
		scopes: Array = [SCOPE]) -> String:
	return String(c["auth_uri"]) + "?" + form({"client_id": c["client_id"], "redirect_uri": redirect,
		"response_type": "code", "scope": " ".join(PackedStringArray(scopes)), "code_challenge": code_challenge,
		"code_challenge_method": "S256", "state": state, "access_type": "offline", "prompt": "select_account consent"})


## [param fields] as `application/x-www-form-urlencoded` - also a URL's query - in their order.
static func form(fields: Dictionary) -> String:
	return OAuth.form(fields)


## The query of a request path (`/?a=1&b=two+words`), decoded.
static func query_of(path: String) -> Dictionary:
	return OAuth.query_of(path)


## Sign in through the browser, asking for everything a sign-in may need ([constant ALL]) and any [param scopes] beyond it,
## and keep the sign-in under the channel it landed on, whichever the person chose: `{channel: {id, handle, title}}`
## once signed in, else `{error}`. The client is [method client_for]'s, for the pick [param key] and the channel [param id]
## meant. The browser is waited for up to [constant SIGN_IN_TIMEOUT]; [method stop_sign_in] ends the wait.
##
## A newer sign-in replaces one still waiting: Google's "Access blocked" page (an account that is not a Testing project's
## test user) never comes back here, and a page can open behind another window.
func sign_in(scopes: Array = [SCOPE], key := "", id := "") -> Dictionary:
	var c := client_for(key, id)
	if c.has("error"):
		return {"error": String(c["error"])}
	var ask: Array = ALL.duplicate()
	for sc: Variant in scopes:
		if not ask.has(sc):
			ask.append(sc)
	var mine := _waiting.begin()
	var tcp := TCPServer.new()
	if tcp.listen(0, "127.0.0.1") != OK:
		phase = ""
		_waiting.url = ""
		return {"error": "Ghost Notes could not listen on 127.0.0.1 for Google's answer"}
	var redirect := "http://127.0.0.1:%d" % tcp.get_local_port()
	var v := verifier()
	var state := Crypto.new().generate_random_bytes(16).hex_encode()
	_waiting.url = auth_url(c, redirect, challenge(v), state, ask)
	phase = "signing_in"
	reopen_sign_in()
	print("ghost: YouTube - signing in through the browser, the client of %s (Google answers on %s)" % [client_name(c), redirect])
	var got: Dictionary = await _await_answer(tcp, state, mine)
	tcp.stop()
	if not _waiting.newest(mine):
		return {"error": String(got.get("error", "the sign-in was replaced by a newer one"))}
	_waiting.url = ""
	if got.has("error"):
		phase = ""
		return {"error": String(got["error"])}
	var out: Dictionary = await _trade(c, str(got["code"]), redirect, v, ask)
	if _waiting.newest(mine):
		phase = ""
	return out


## The browser's [param code] traded for tokens, the channel they sign in to asked, and the sign-in
## kept under it: `{channel}`, or `{error}`.
func _trade(c: Dictionary, code: String, redirect: String, v: String, ask: Array) -> Dictionary:
	var res: Dictionary = await _send(String(c["token_uri"]), _form_headers(), HTTPClient.METHOD_POST,
		form({"code": code, "client_id": c["client_id"], "client_secret": c["client_secret"],
			"redirect_uri": redirect, "grant_type": "authorization_code", "code_verifier": v}).to_utf8_buffer(), 30.0)
	if res.has("error"):
		return {"error": "Google could not be reached to finish the sign-in (%s)" % res["error"]}
	var j: Variant = res.get("json")
	if int(res["code"]) != 200 or not (j is Dictionary):
		return {"error": error_text(int(res["code"]), res["body"])}
	var tok: Dictionary = j
	if str(tok.get("refresh_token", "")).is_empty():
		return {"error": "Google signed in without a refresh token - sign in again"}
	var ch: Dictionary = await _whose(str(tok.get("access_token", "")))
	if ch.has("error"):
		return ch
	# what Google granted, which may be less than was asked: the consent page lets a scope be unticked
	var err := _keep(ch, c, tok, str(tok.get("scope", " ".join(PackedStringArray(ask)))))
	if not err.is_empty():
		return {"error": err}
	print("ghost: YouTube - signed in to %s (%s)" % [name_of(ch), ch["id"]])
	return {"channel": ch}


## Whose sign-in this is: the channel access token [param access] belongs to, `{id, handle, title}` (the handle as YouTube
## gives it), or `{error}`.
func _whose(access: String) -> Dictionary:
	var r: Dictionary = await _send(channels_url + "?" + form({"part": "snippet", "mine": "true"}),
		PackedStringArray(["Authorization: Bearer " + access]), HTTPClient.METHOD_GET, PackedByteArray(), 30.0)
	if r.has("error"):
		return {"error": "YouTube could not be reached to name the channel (%s)" % r["error"]}
	var code := int(r["code"])
	if code == 403 and error_text(code, r["body"]).contains("insufficient"):
		return {"error": "Google signed in without letting Ghost Notes see which channel it is - sign in again and allow it"}
	var j: Variant = r.get("json")
	if code != 200 or not (j is Dictionary):
		return {"error": error_text(code, r["body"])}
	var items: Variant = (j as Dictionary).get("items", [])
	if not (items is Array) or (items as Array).is_empty() or not ((items as Array)[0] is Dictionary):
		return {"error": "this Google account has no YouTube channel yet"}
	var it: Dictionary = (items as Array)[0]
	var snip: Dictionary = it.get("snippet", {}) if it.get("snippet") is Dictionary else {}
	if str(it.get("id", "")).is_empty():
		return {"error": "YouTube named no channel for this sign-in"}
	return {"id": str(it["id"]), "handle": str(snip.get("customUrl", "")).strip_edges(),
		"title": str(snip.get("title", "")).strip_edges()}


## Open the waiting sign-in's page again (it may have opened behind a window, or Google may have blocked it until the account
## was made a test user). False when no sign-in is waiting.
func reopen_sign_in() -> bool:
	return _waiting.reopen(open_url, "YouTube")


## Stop waiting for the browser.
func stop_sign_in() -> void:
	phase = _waiting.stopped(phase)


## The browser's answer at the listener: `{code}`, or `{error}`. Anything else that knocks (a favicon, a stale tab) is turned
## away and the wait goes on, until the sign-in [param mine] is replaced or stopped.
func _await_answer(tcp: TCPServer, state: String, mine: int) -> Dictionary:
	var got: Dictionary = await OAuth.await_code(tcp, state, _waiting.ended.bind(mine), "Google",
		"Google refused access (access_denied): "
		+ "the consent screen was declined, or this Google account is not one of the Cloud project's test users")
	if got.has("code"):
		return {"code": got["code"]}
	return got


## A live access token for channel [param id]: `{token}`, renewed from its refresh token (through the client it signed in
## with) when it has run out. Else `{error}`, with `signed_out` when only signing in again can help: the refresh token has
## lapsed or was revoked, or Google no longer knows the client (`bad_client` too). Either way the channel stays, its sign-in
## forgotten; a client Google no longer knows is forgotten as well when it is the one kept for new sign-ins.
func access_token(id: String) -> Dictionary:
	var t := _token(id)
	var refresh := str(t.get("refresh_token", ""))
	if refresh.is_empty():
		return {"error": "not signed in to that YouTube channel", "signed_out": true}
	if not str(t.get("access_token", "")).is_empty() and _now() < float(t.get("expires_at", 0.0)):
		return {"token": str(t["access_token"])}
	var c: Dictionary = t.get("client", {}) if t.get("client") is Dictionary else {}
	if str(c.get("client_id", "")).is_empty() or not _google_endpoint(str(c.get("token_uri", ""))):
		_drop_sign_in(id)
		return {"error": "the sign-in keeps no Google client - sign in again", "signed_out": true}
	var res: Dictionary = await _send(String(c["token_uri"]), _form_headers(), HTTPClient.METHOD_POST,
		form({"client_id": c["client_id"], "client_secret": c.get("client_secret", ""), "refresh_token": refresh,
			"grant_type": "refresh_token"}).to_utf8_buffer(), 30.0)
	if res.has("error"):
		return {"error": "Google could not be reached (%s)" % res["error"]}
	var j: Variant = res.get("json")
	if int(res["code"]) != 200 or not (j is Dictionary) or str((j as Dictionary).get("access_token", "")).is_empty():
		match oauth_error(res["body"]):
			"invalid_grant":
				_drop_sign_in(id)
				return {"error": "the YouTube sign-in has lapsed or was revoked - sign in again", "signed_out": true}
			"invalid_client", "unauthorized_client":
				_drop_sign_in(id)
				_forget_refused(id, c)
				return {"error": "Google no longer accepts the client this channel signed in with - sign in again",
					"signed_out": true, "bad_client": true}
		return {"error": error_text(int(res["code"]), res["body"])}
	t["access_token"] = str(j["access_token"])
	t["expires_at"] = _now() + float((j as Dictionary).get("expires_in", 3600)) - 60.0
	if not str((j as Dictionary).get("refresh_token", "")).is_empty():
		t["refresh_token"] = str(j["refresh_token"])
	if not str((j as Dictionary).get("scope", "")).is_empty():
		t["scope"] = str(j["scope"])
	_write(_channel_path(id), JSON.stringify(t, "\t"), true)
	return {"token": str(t["access_token"])}


## Google no longer accepts client [param c], which channel [param id] signed in with: the channel lets go of it, so its next
## sign-in goes through another, and it comes off the list, unless what is kept under its id has another secret.
static func _forget_refused(id: String, c: Dictionary) -> void:
	var key := client_key(str(c["client_id"]))
	if str(client(key).get("client_secret", "")) == str(c.get("client_secret", "")):
		forget_client(key)
	var t := _token(id)
	t.erase("client")
	_write(_channel_path(id), JSON.stringify(t, "\t"), true)


## Channel [param id]'s access token, marked spent: the next [method access_token] renews it.
static func _expire(id: String) -> void:
	var t := _token(id)
	if t.is_empty():
		return
	t["expires_at"] = 0.0
	_write(_channel_path(id), JSON.stringify(t, "\t"), true)


## Forget channel [param id] (its sign-in and its place on the list) and ask Google to revoke the sign-in: best effort.
func sign_out(id: String) -> void:
	var t := _token(id)
	var refresh := str(t.get("refresh_token", ""))
	forget_channel(id)
	if refresh.is_empty():
		return
	await _send(revoke_url, _form_headers(), HTTPClient.METHOD_POST, form({"token": refresh}).to_utf8_buffer(), 15.0)
	print("ghost: YouTube - signed out of %s" % name_of(_channel_of(t)))


## End a sign-in's wait, or an upload after its current chunk (it stays resumable).
func stop() -> void:
	_stop = true
	stop_sign_in()


# --- the upload ----------------------------------------------------------------------------------

## The upload waiting to be made or finished: `{file, size, body, channel, record, session, at}`, or {}.
static func pending() -> Dictionary:
	return _read_json(_path("pending.json"))


static func forget_pending() -> void:
	Files.remove(_path("pending.json"))


## Queue [param file] to go up to channel [param channel] as [param body] (see [method video_body]), its result recorded in
## [param record], [param thumbnail] (an image) set as its thumbnail and the video added to the playlist [param playlist],
## when those are given, then [param management_policy] applied to its playlist: the pending upload, or `{error}`.
## Queued before anything is sent, so an upload stopped at any point
## waits to be resumed. One queued with no channel goes to the channel its sign-in lands on ([method aim_pending]).
static func queue(file: String, body: Dictionary, channel: String, record := "", thumbnail := "",
		playlist := "", management_policy := "none") -> Dictionary:
	var size := Files.size_of(file)
	if size <= 0:
		return {"error": "the video file is missing or empty"}
	var p := {"file": file, "size": size, "body": body, "channel": channel, "record": record,
		"thumbnail": thumbnail, "playlist": playlist, "management_policy": management_policy, "session": "", "at": _now()}
	var err := _write(_path("pending.json"), JSON.stringify(p, "\t"), true)
	return {"error": err} if not err.is_empty() else p


## The waiting upload that names no channel, sent to channel [param id]. One that names a channel keeps it.
static func aim_pending(id: String) -> void:
	var p := pending()
	if p.is_empty() or not str(p.get("channel", "")).is_empty() or id.is_empty():
		return
	p["channel"] = id
	_write(_path("pending.json"), JSON.stringify(p, "\t"), true)


## Queue and upload (see [method queue] and [method resume]).
func upload(file: String, body: Dictionary, channel: String, record := "") -> Dictionary:
	var p := queue(file, body, channel, record)
	if p.has("error"):
		return p
	return await resume()


## Send the pending upload to its channel: from where YouTube says it stopped, or from the start in a new session when the
## old one has lapsed (about a week). The finished video's `{id, url, privacy, title, channel, channel_id, file, at}`, or
## `{error}`, and then it still waits.
func resume() -> Dictionary:
	if phase == "uploading":
		return {"error": "an upload is already running"}
	var p := pending()
	if p.is_empty():
		return {"error": "there is no upload to resume"}
	if str(p.get("channel", "")).is_empty():
		return {"error": "the upload has no channel to go to yet - sign in to one"}
	if Files.size_of(str(p.get("file", ""))) != int(p.get("size", -1)):
		forget_pending()
		return {"error": "the video file has changed or gone since - export it again"}
	phase = "uploading"
	_stop = false
	progress = 0.0
	var out: Dictionary = await _send_chunks(p)
	phase = ""
	if out.has("error"):
		print("ghost: YouTube - the upload stopped: %s (it can be resumed)" % out["error"])
	return out


func _send_chunks(p: Dictionary) -> Dictionary:
	var size := int(p["size"])
	var ch := str(p["channel"])
	var f := FileAccess.open(str(p["file"]), FileAccess.READ)
	if f == null:
		return {"error": "the video file could not be read"}
	var session := str(p.get("session", ""))
	var offset := 0
	var ask := not session.is_empty()       # where YouTube stands, before anything is sent
	var tries := 0
	var why := ""
	while true:
		if _stop:
			return {"error": "the upload was stopped"}
		if tries > MAX_TRIES:
			return {"error": "the upload kept failing (%s)" % why}
		if tries > 0:
			await get_tree().create_timer(minf(60.0, pow(2.0, tries)) * backoff_unit).timeout
		if session.is_empty():
			var s: Dictionary = await _open_session(p)
			if s.has("retry"):
				tries += 1
				why = str(s["error"])
				continue
			if s.has("error"):
				return s
			session = str(s["session"])
			p["session"] = session
			_write(_path("pending.json"), JSON.stringify(p, "\t"), true)
			offset = 0
			ask = false
		if ask:
			var st: Dictionary = await _status(session, size, ch)
			if st.has("done"):
				return await _finish(p, st["done"])
			if st.has("gone"):
				session = ""
				continue
			if st.has("retry"):
				tries += 1
				why = str(st["error"])
				continue
			if st.has("error"):
				return st
			offset = int(st["offset"])
			progress = float(offset) / float(size)
			ask = false
		if offset >= size:
			# every byte is there and the video is not finished: ask again rather than send nothing
			ask = true
			tries += 1
			why = "YouTube holds the whole file but has not finished the video"
			continue
		var tok: Dictionary = await access_token(ch)
		if tok.has("error"):
			if tok.has("signed_out") or tok.has("bad_client"):
				return tok
			tries += 1
			why = str(tok["error"])
			continue
		var n := mini(chunk, size - offset)
		f.seek(offset)
		var data := f.get_buffer(n)
		var r: Dictionary = await _send(session, PackedStringArray(["Authorization: Bearer " + str(tok["token"]),
			"Content-Type: video/mp4", "Content-Range: bytes %d-%d/%d" % [offset, offset + n - 1, size]]),
			HTTPClient.METHOD_PUT, data, CHUNK_TIMEOUT)
		var code := int(r.get("code", 0))
		if r.has("error") or code in RETRY:
			tries += 1
			why = str(r["error"]) if r.has("error") else "YouTube answered HTTP %d" % code
			ask = true
			continue
		match code:
			308:
				var next := next_offset(r["headers"])
				if next > offset:
					tries = 0
				else:
					tries += 1
					why = "YouTube kept none of a chunk"
				offset = next
				progress = float(offset) / float(size)
			200, 201:
				progress = 1.0
				return await _finish(p, r.get("json"))
			401:
				_expire(ch)
				tries += 1
				why = "YouTube refused the sign-in"
			404, 410:
				session = ""
			_:
				return {"error": error_text(code, r["body"])}
	return {}


## Open an upload session for [param p] with its metadata: `{session}` (its address), or `{error}`
## - with `retry` when trying again may help.
func _open_session(p: Dictionary) -> Dictionary:
	var tok: Dictionary = await access_token(str(p["channel"]))
	if tok.has("error"):
		return tok if tok.has("signed_out") or tok.has("bad_client") else {"retry": true, "error": tok["error"]}
	# the parts named are exactly the body's, so a part added to video_body is written, never dropped
	var parts := ",".join(PackedStringArray((p["body"] as Dictionary).keys()))
	var r: Dictionary = await _send(upload_url + "?uploadType=resumable&part=" + parts, PackedStringArray([
		"Authorization: Bearer " + str(tok["token"]), "Content-Type: application/json; charset=UTF-8",
		"X-Upload-Content-Length: %d" % int(p["size"]), "X-Upload-Content-Type: video/mp4"]),
		HTTPClient.METHOD_POST, JSON.stringify(p["body"]).to_utf8_buffer(), 60.0)
	if r.has("error"):
		return {"retry": true, "error": r["error"]}
	var code := int(r["code"])
	if code == 401:
		_expire(str(p["channel"]))
		return {"retry": true, "error": "YouTube refused the sign-in"}
	if code in RETRY:
		return {"retry": true, "error": "YouTube answered HTTP %d" % code}
	if code != 200:
		return {"error": error_text(code, r["body"])}
	var at := header(r["headers"], "location")
	if at.is_empty():
		return {"error": "YouTube opened no upload session"}
	return {"session": at}


## Where an upload to channel [param ch] stands: `{offset}` (YouTube holds that many bytes),
## `{done: video}`, `{gone}` (the session has lapsed), or `{error}` - with `retry` when asking again
## may help.
func _status(session: String, size: int, ch: String) -> Dictionary:
	var tok: Dictionary = await access_token(ch)
	if tok.has("error"):
		return tok if tok.has("signed_out") or tok.has("bad_client") else {"retry": true, "error": tok["error"]}
	var r: Dictionary = await _send(session, PackedStringArray(["Authorization: Bearer " + str(tok["token"]),
		"Content-Length: 0", "Content-Range: bytes */%d" % size]), HTTPClient.METHOD_PUT, PackedByteArray(), 60.0)
	if r.has("error"):
		return {"retry": true, "error": r["error"]}
	var code := int(r["code"])
	match code:
		308:
			return {"offset": next_offset(r["headers"])}
		200, 201:
			return {"done": r.get("json")}
		404, 410:
			return {"gone": true}
		401:
			_expire(ch)
			return {"retry": true, "error": "YouTube refused the sign-in"}
	if code in RETRY:
		return {"retry": true, "error": "YouTube answered HTTP %d" % code}
	return {"error": error_text(code, r["body"])}


## The upload is done: forget it, set its thumbnail, add it to its playlist, record it, and say what YouTube made of it
## (`thumbnail_error`, `playlist_error` and `management.error` describe follow-up failures; the video is up either way).
func _finish(p: Dictionary, video: Variant) -> Dictionary:
	forget_pending()
	var v: Dictionary = video if video is Dictionary else {}
	var id := str(v.get("id", ""))
	if id.is_empty():
		return {"error": "YouTube finished the upload but named no video - look in YouTube Studio"}
	var snip: Dictionary = v.get("snippet", {}) if v.get("snippet") is Dictionary else {}
	var stat: Dictionary = v.get("status", {}) if v.get("status") is Dictionary else {}
	var ch := str(p.get("channel", ""))
	var out := {"id": id, "url": "https://youtu.be/" + id, "privacy": str(stat.get("privacyStatus", "")),
		"title": str(snip.get("title", "")), "channel": str(snip.get("channelTitle", "")), "channel_id": ch,
		"file": str(p.get("file", "")), "at": Time.get_datetime_string_from_system(true)}
	var thumb := str(p.get("thumbnail", ""))
	if not thumb.is_empty():
		out["thumbnail_error"] = await set_thumbnail(id, thumb, ch)
		out["thumbnail"] = String(out["thumbnail_error"]).is_empty()
	var list := str(p.get("playlist", ""))
	if not list.is_empty():
		out["playlist_error"] = await add_to_playlist(id, list, ch)
		out["playlist"] = list if String(out["playlist_error"]).is_empty() else ""
		# the policy is for a video going public: one uploaded Unlisted or Private has it when the Upload card turns it Public
		if String(out["playlist_error"]).is_empty() and str(p.get("management_policy", "none")) == "unlist_others" \
				and out["privacy"] == "public":
			out["management"] = await unlist_others(id, list, ch)
	var rec := str(p.get("record", ""))
	if not rec.is_empty():
		var err := record_upload(rec, out)
		if not err.is_empty():
			push_warning("ghost: YouTube - the upload could not be recorded: " + err)
	print("ghost: YouTube - uploaded %s (%s, %s)" % [out["url"], out["privacy"], out["channel"]])
	return out


## Set the image at [param path] (JPEG or PNG) as the thumbnail of video [param video_id], on channel [param ch]: "" when it
## is set, else why not. A channel YouTube has not verified (youtube.com/verify) may not set custom thumbnails.
func set_thumbnail(video_id: String, path: String, ch: String) -> String:
	var bytes := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
	if bytes.is_empty():
		return "the thumbnail image is missing"
	for attempt in 2:
		var tok: Dictionary = await access_token(ch)
		if tok.has("error"):
			return str(tok["error"])
		var r: Dictionary = await _send(thumbnail_url + "?uploadType=media&videoId=" + video_id.uri_encode(),
			PackedStringArray(["Authorization: Bearer " + str(tok["token"]),
				"Content-Type: " + ("image/png" if path.get_extension().to_lower() == "png" else "image/jpeg")]),
			HTTPClient.METHOD_POST, bytes, 120.0)
		if r.has("error"):
			return "YouTube could not be reached (%s)" % r["error"]
		var code := int(r["code"])
		if code == 401 and attempt == 0:
			_expire(ch)
			continue
		if code == 200:
			print("ghost: YouTube - thumbnail set for %s" % video_id)
			return ""
		var said := error_text(code, r["body"])
		if code == 403 and not said.contains("quota"):
			print("ghost: YouTube - the thumbnail was refused: " + said)
			return "custom thumbnails need a verified channel (youtube.com/verify)"
		return said
	return "YouTube refused the sign-in"


## Channel [param ch]'s playlists, every page of them: `{playlists: [{id, title, privacy, count}]}` in YouTube's order, or
## `{error}` - with `scope` when its sign-in may not list them (sign in again with [constant PLAYLIST_SCOPE]) and
## `signed_out` when it has no sign-in at all.
func playlists(ch: String) -> Dictionary:
	if not granted(PLAYLIST_SCOPE, ch):
		return {"error": "the YouTube sign-in may upload but not see playlists", "scope": true,
			"signed_out": not signed_in(ch)}
	var out: Array = []
	var page := ""
	for attempt in 40:              # 50 a page: two thousand playlists is past any channel's
		var tok: Dictionary = await access_token(ch)
		if tok.has("error"):
			return tok
		var url := playlists_url + "?" + form({"part": "snippet,status,contentDetails", "mine": "true",
			"maxResults": 50}) + (("&pageToken=" + page.uri_encode()) if not page.is_empty() else "")
		var r: Dictionary = await _send(url, PackedStringArray(["Authorization: Bearer " + str(tok["token"])]),
			HTTPClient.METHOD_GET, PackedByteArray(), 30.0)
		if r.has("error"):
			return {"error": "YouTube could not be reached (%s)" % r["error"]}
		var code := int(r["code"])
		if code == 401:
			_expire(ch)
			continue
		if code == 403 and error_text(code, r["body"]).contains("insufficient"):
			return {"error": "the YouTube sign-in may upload but not see playlists", "scope": true}
		var j: Variant = r.get("json")
		if code != 200 or not (j is Dictionary):
			return {"error": error_text(code, r["body"])}
		for item: Variant in (j as Dictionary).get("items", []):
			if not (item is Dictionary):
				continue
			var it: Dictionary = item
			var snip: Dictionary = it.get("snippet", {}) if it.get("snippet") is Dictionary else {}
			var stat: Dictionary = it.get("status", {}) if it.get("status") is Dictionary else {}
			var det: Dictionary = it.get("contentDetails", {}) if it.get("contentDetails") is Dictionary else {}
			out.append({"id": str(it.get("id", "")), "title": str(snip.get("title", "")),
				"privacy": str(stat.get("privacyStatus", "")), "count": int(det.get("itemCount", 0))})
		page = str((j as Dictionary).get("nextPageToken", ""))
		if page.is_empty():
			return {"playlists": out}
	return {"playlists": out}


## Add video [param video_id] to the end of playlist [param playlist_id], on channel [param ch]: ""
## when it is there, else why not.
func add_to_playlist(video_id: String, playlist_id: String, ch: String) -> String:
	if not granted(PLAYLIST_SCOPE, ch):
		return "the YouTube sign-in may upload but not add to playlists - sign in again from the Upload card"
	var body := JSON.stringify({"snippet": {"playlistId": playlist_id,
		"resourceId": {"kind": "youtube#video", "videoId": video_id}}}).to_utf8_buffer()
	for attempt in 2:
		var tok: Dictionary = await access_token(ch)
		if tok.has("error"):
			return str(tok["error"])
		var r: Dictionary = await _send(playlist_items_url + "?part=snippet", PackedStringArray([
			"Authorization: Bearer " + str(tok["token"]), "Content-Type: application/json; charset=UTF-8"]),
			HTTPClient.METHOD_POST, body, 60.0)
		if r.has("error"):
			return "YouTube could not be reached (%s)" % r["error"]
		var code := int(r["code"])
		if code == 401 and attempt == 0:
			_expire(ch)
			continue
		if code == 200:
			print("ghost: YouTube - %s added to playlist %s" % [video_id, playlist_id])
			return ""
		return error_text(code, r["body"])
	return "YouTube refused the sign-in"


## Unlist every other public video owned by [param ch] in [param playlist_id], preserving its other writable status fields.
## Lists all pages before editing, deduplicates videos, skips missing/foreign/non-public videos, and stops on a failure.
## `{unlisted, skipped, error?}` records partial progress. The new upload is never edited. PLAYLIST_SCOPE covers these calls.
func unlist_others(video_id: String, playlist_id: String, ch: String) -> Dictionary:
	var out := {"unlisted": 0, "skipped": 0}
	if not granted(PLAYLIST_SCOPE, ch):
		out["error"] = "sign in again from the Upload card to manage playlist videos"
		return out
	var ids := PackedStringArray()
	var seen := {video_id: true}
	var pages := {}
	var page := ""
	while true:
		pages[page] = true
		var got := await _management_request(playlist_items_url + "?" + form({"part": "contentDetails",
			"playlistId": playlist_id, "maxResults": 50, "pageToken": page}), ch)
		if got.has("error"):
			out["error"] = str(got["error"])
			return out
		for item: Dictionary in got.get("items", []):
			var id := str((item.get("contentDetails", {}) as Dictionary).get("videoId", ""))
			if not id.is_empty() and not seen.has(id):
				ids.append(id)
				seen[id] = true
		page = str(got.get("nextPageToken", ""))
		if page.is_empty():
			break
		if pages.has(page):
			out["error"] = "YouTube repeated a playlist page; no videos were changed"
			return out
	for at in range(0, ids.size(), 50):
		var batch := ids.slice(at, at + 50)
		var got := await _management_request(videos_url + "?" + form({"part": "snippet,status",
			"id": ",".join(batch)}), ch)
		if got.has("error"):
			out["error"] = str(got["error"])
			return out
		out["skipped"] += batch.size() - (got.get("items", []) as Array).size()
		for video: Dictionary in got.get("items", []):
			var id := str(video.get("id", ""))
			var status: Dictionary = video.get("status", {})
			if id == video_id or not batch.has(id) or str((video.get("snippet", {}) as Dictionary).get("channelId", "")) != ch \
					or str(status.get("privacyStatus", "")) != "public":
				out["skipped"] += 1
				continue
			# A status update replaces omitted mutable fields; preserve the public video's other settings.
			var keep := {"privacyStatus": "unlisted"}
			for key: Variant in ["embeddable", "license", "publicStatsViewable", "selfDeclaredMadeForKids",
				"containsSyntheticMedia"]:
				if status.has(key):
					keep[key] = status[key]
			var changed := await _management_request(videos_url + "?part=status", ch, HTTPClient.METHOD_PUT,
				{"id": id, "status": keep})
			if changed.has("error"):
				out["error"] = "%s: %s (%d videos already unlisted)" % [id, str(changed["error"]), out["unlisted"]]
				return out
			out["unlisted"] += 1
	return out


## Video [param video_id] on channel [param ch] as YouTube has it now: `{privacy, title}`, or `{error}`.
func video_state(video_id: String, ch: String) -> Dictionary:
	var got := await _management_request(videos_url + "?" + form({"part": "snippet,status", "id": video_id}), ch)
	if got.has("error"):
		return got
	var items: Array = got.get("items", []) if got.get("items") is Array else []
	if items.is_empty():
		return {"error": "YouTube has no such video on this channel any more"}
	var v: Dictionary = items[0]
	return {"privacy": str((v.get("status", {}) as Dictionary).get("privacyStatus", "")),
		"title": str((v.get("snippet", {}) as Dictionary).get("title", "")), "video": v}


## The signed-in channel that owns video [param video_id] and may change it: `{channel_id, privacy, title}`, or `{error}`.
## Each channel signed in with [constant PLAYLIST_SCOPE] is asked in turn; a video is its channel's when its snippet names it.
func owner_of(video_id: String) -> Dictionary:
	var why := "sign in from the Upload card to change videos from here"
	for ch: Dictionary in channels():
		var id := str(ch["id"])
		if not granted(PLAYLIST_SCOPE, id):
			continue
		var got := await video_state(video_id, id)
		if got.has("error"):
			why = str(got["error"])
			continue
		var sn: Variant = (got["video"] as Dictionary).get("snippet", {})
		if sn is Dictionary and str((sn as Dictionary).get("channelId", "")) == id:
			return {"channel_id": id, "privacy": got["privacy"], "title": got["title"]}
		why = "no channel signed in here owns that video"
	return {"error": why}


static var _rx_video_id: RegEx

## The video id in [param text]: a watch, youtu.be, shorts or live link, or an id alone. "" for none.
static func video_id_of(text: String) -> String:
	if _rx_video_id == null:
		_rx_video_id = RegEx.create_from_string(
			"(?:youtu\\.be/|[?&]v=|/shorts/|/live/|/embed/|^)([A-Za-z0-9_-]{11})(?:[?&#/]|$)")
	var m := _rx_video_id.search(text.strip_edges())
	return m.get_string(1) if m != null else ""


## Video [param video_id] on channel [param ch] changed live, as the Upload card says: its visibility to [param privacy] ("" left
## as it is), and its title, description, tags and category to [param snippet]'s ({} left as they are; a key it leaves out is
## left too). What YouTube replaces on an update and the card does not say is kept as the video has it; a description with no
## chapters keeps the chapters the video's has ([method chapters_of]). Only what differs is sent: the read costs one unit of
## the day's quota, a change fifty. `{changed: bool}` done, else `{error}`. PLAYLIST_SCOPE covers it.
func update_video(video_id: String, ch: String, privacy := "", snippet := {}) -> Dictionary:
	if not granted(PLAYLIST_SCOPE, ch):
		return {"error": "sign in again from the Upload card to change the video"}
	var now := await video_state(video_id, ch)
	if now.has("error"):
		return now
	var v: Dictionary = now["video"]
	var changed := false
	if not privacy.is_empty() and privacy != str(now["privacy"]):
		var status: Dictionary = (v.get("status", {}) as Dictionary).duplicate()
		var keep := {"privacyStatus": privacy}
		for key: Variant in ["embeddable", "license", "publicStatsViewable", "selfDeclaredMadeForKids",
			"containsSyntheticMedia"]:
			if status.has(key):
				keep[key] = status[key]
		var put := await _management_request(videos_url + "?part=status", ch, HTTPClient.METHOD_PUT,
			{"id": video_id, "status": keep})
		if put.has("error"):
			return put
		changed = true
	if not snippet.is_empty():
		var had: Dictionary = v.get("snippet", {})
		var desc := str(snippet.get("description", had.get("description", "")))
		var chapters := chapters_of(str(had.get("description", "")))
		if chapters_of(desc).is_empty() and not chapters.is_empty():
			desc = (desc.strip_edges() + "\n\n" + chapters).strip_edges()
		var out := {"title": str(snippet.get("title", had.get("title", ""))), "description": desc,
			"tags": snippet.get("tags", had.get("tags", [])),
				"categoryId": str(snippet.get("categoryId", had.get("categoryId", CATEGORY)))}
		for key: Variant in ["defaultLanguage", "defaultAudioLanguage"]:
			if had.has(key):
				out[key] = had[key]
		if not same_words(out, had):
			var put := await _management_request(videos_url + "?part=snippet", ch, HTTPClient.METHOD_PUT,
				{"id": video_id, "snippet": out})
			if put.has("error"):
				return put
			changed = true
	return {"changed": changed}


## Whether snippets [param a] and [param b] say the same title, description, tags and category.
static func same_words(a: Dictionary, b: Dictionary) -> bool:
	return str(a.get("title", "")) == str(b.get("title", "")) \
		and str(a.get("description", "")).strip_edges() == str(b.get("description", "")).strip_edges() \
		and str(a.get("categoryId", "")) == str(b.get("categoryId", "")) \
		and PackedStringArray(Array(a.get("tags", [])) if a.get("tags") is Array else []) \
			== PackedStringArray(Array(b.get("tags", [])) if b.get("tags") is Array else [])


## The chapters a description ends with: its last paragraph when every line of it begins with a time (0:00) and there are
## [constant CHAPTERS_LEAST] or more, else "".
static func chapters_of(description: String) -> String:
	var paras := description.strip_edges().split("\n\n")
	if paras.is_empty():
		return ""
	var last := paras[paras.size() - 1].strip_edges()
	var timed := RegEx.create_from_string("^\\(?\\d{1,2}:\\d{2}(:\\d{2})?")
	if last.split("\n").size() < CHAPTERS_LEAST:
		return ""
	for line in last.split("\n"):
		if timed.search(line.strip_edges()) == null:
			return ""
	return last if not last.is_empty() else ""


## An authenticated playlist-policy read or status update, renewing an expired token once.
func _management_request(url: String, ch: String, method := HTTPClient.METHOD_GET, body := {}) -> Dictionary:
	for attempt in 2:
		if _stop:
			return {"error": "playlist management stopped"}
		var tok := await access_token(ch)
		if tok.has("error"):
			return tok
		var r := await _send(url, PackedStringArray(["Authorization: Bearer " + str(tok["token"]),
			"Content-Type: application/json; charset=UTF-8"]), method,
			JSON.stringify(body).to_utf8_buffer() if method == HTTPClient.METHOD_PUT else PackedByteArray(), 60.0)
		if r.has("error"):
			return r
		if int(r["code"]) == 401 and attempt == 0:
			_expire(ch)
			continue
		if int(r["code"]) != 200:
			return {"error": error_text(int(r["code"]), r["body"])}
		if not (r.get("json") is Dictionary):
			return {"error": "YouTube returned an unreadable playlist management response"}
		return r["json"]
	return {"error": "YouTube refused the sign-in"}


## The folders right under [param dir] holding a record of uploads (`youtube.json`, an episode's), but [param except]: absolute.
static func recorded_under(dir: String, except := "") -> Array:
	var at := ProjectSettings.globalize_path(dir)
	var skip := ProjectSettings.globalize_path(except).trim_suffix("/") if not except.is_empty() else ""
	var out: Array = []
	if DirAccess.dir_exists_absolute(at):
		for d in DirAccess.get_directories_at(at):
			var f := at.path_join(d)
			if f != skip and FileAccess.file_exists(f.path_join("youtube.json")):
				out.append(f)
	return out


## The uploads recorded in [param path] - a mode's record file - oldest first:
## `[{id, url, privacy, title, channel, channel_id, file, at}]`.
static func uploads_in(path: String) -> Array:
	var d := _read_json(path)
	return d["uploads"] if d.get("uploads") is Array else []


## What an upload of episode [param ep] says: the title, the description and the tags its pipeline's `upload` gives - and, given
## the take at [param take], its chapters timed from its sidecar's words, as YouTube takes them ([method fit_chapters]), each a
## line. `{title, description, chapters, tags}`; no chapters without a readable take, or where too few are left.
static func notes_of(ep: Episode, take := "") -> Dictionary:
	var side: Dictionary = DataPath.record(Episode.json_at(take.get_basename() + ".json")) if not take.is_empty() else {}
	var words: Array = side["words"] if side.get("words") is Array else []
	var up: Dictionary = ep.fact_handed("upload", {"take_words": words if not side.is_empty() else null})
	var end := -1.0
	if not words.is_empty() and words.back() is Dictionary:
		end = float((words.back() as Dictionary).get("t1", -1.0)) + float(DataPath.record(side.get("bookend")).get("out", 0.0))
	return {"title": up["title"], "description": up["description"], "chapters": chapter_lines(up["chapters"], end),
		"tags": PackedStringArray(up["tags"] if up["tags"] is Array else [])}


## `upload.md` of episode [param ep] - what an upload of it says ([method notes_of]), its chapters timed from the take at [param
## take], the [param title] and the show's [param description] it goes up with in place of the episode's when given, and the
## show's [param tags], fitted to the limit. "" on success, else why not.
static func write_notes(ep: Episode, take: String, tags := PackedStringArray(), description := "", title := "") -> String:
	if not (Episode.json_at(take.get_basename() + ".json") is Dictionary):
		return "the take's sidecar is unreadable"
	var n := notes_of(ep, take)
	var desc := description.strip_edges() if not description.strip_edges().is_empty() else String(n["description"])
	var head := title.strip_edges() if not title.strip_edges().is_empty() else String(n["title"])
	var lines := PackedStringArray(["# " + head, "", desc])
	var chapters: PackedStringArray = n["chapters"]
	if not chapters.is_empty():
		lines.append_array(PackedStringArray(["", "Chapters"]) + chapters)
	var going: PackedStringArray = fit_tags(Array(tags))
	if not going.is_empty():
		lines.append("")
		lines.append("Tags: " + ", ".join(going))
	return ep.write_text("upload", "\n".join(lines) + "\n")


static func record_upload(path: String, entry: Dictionary) -> String:
	var all := uploads_in(path)
	all.append(entry)
	return _write(path, JSON.stringify({"uploads": all}, "\t"))


## The upload of video [param id] recorded in [param path] given [param fields] (its privacy or title changed live). "" done,
## else why not.
static func record_change(path: String, id: String, fields: Dictionary) -> String:
	var all := uploads_in(path)
	for e: Variant in all:
		if e is Dictionary and str((e as Dictionary).get("id", "")) == id:
			(e as Dictionary).merge(fields, true)
			return _write(path, JSON.stringify({"uploads": all}, "\t"))
	return "no upload of %s is recorded" % id


# --- what the video says -------------------------------------------------------------------------

## The upload's `video` resource from a mode's `{title, description, chapters, tags, privacy,
## playlist, playlist_title}`, its words whole (what is too long was refused before, [method title_problem]), with the constants
## above (a privacy YouTube does not know is [constant PRIVACY]). [param fallback] is the title when the mode gives none.
static func video_body(meta: Dictionary, fallback := "") -> Dictionary:
	var title := title_line(str(meta.get("title", "")))
	if title.is_empty():
		title = title_line(fallback)
	var raw: Variant = meta.get("tags", [])
	var tags: Array = Array(raw) if raw is Array or raw is PackedStringArray else []
	var privacy := str(meta.get("privacy", PRIVACY))
	var category := str(meta.get("category", CATEGORY))
	return {
		"snippet": {"title": title if not title.is_empty() else "Untitled",
			"description": clean(description_of(meta)).strip_edges(),
			"tags": Array(fit_tags(tags)), "categoryId": category if CATEGORIES.has(category) else CATEGORY},
		"status": {"privacyStatus": privacy if PRIVACIES.has(privacy) else PRIVACY,
			"selfDeclaredMadeForKids": false, "containsSyntheticMedia": true},
		"paidProductPlacementDetails": {"hasPaidProductPlacement": PAID_PROMOTION},
	}


## The description as it goes up: the mode's own, then the playlist the video joins (its title and a link, standing in for
## the end screen the API cannot write), then the chapters, a paragraph each; a part that is empty is left out.
static func description_of(meta: Dictionary) -> String:
	var parts := PackedStringArray()
	var own := str(meta.get("description", "")).strip_edges()
	if not own.is_empty():
		parts.append(own)
	var list := str(meta.get("playlist", "")).strip_edges()
	if not list.is_empty():
		var named := str(meta.get("playlist_title", "")).strip_edges()
		var url := PLAYLIST_LINK + list.uri_encode()
		parts.append(("Playlist: %s\n%s" % [named, url]) if not named.is_empty() else "Playlist: " + url)
	var raw: Variant = meta.get("chapters", [])
	var chapters: Array = Array(raw) if raw is Array or raw is PackedStringArray else []
	if not chapters.is_empty():
		parts.append("\n".join(PackedStringArray(chapters)))
	return "\n\n".join(parts)


## What stands for the episode's title in the line an episode's namer is shown it goes up in ([method title_shape]): the
## reply's own key, in the Table producer's and the framer's alike (rules/agents/episode.md).
const EPISODE_MARK := "[episode_title]"


## The line an episode's title goes up in, for whoever names the episode before it exists: [param template] with [param
## values] filled in and [param mark] standing where the episode's title will ("Truthful Tarot: [episode_title]"), and
## "[date]" for a date not yet known. "" when the line is the episode's title alone, or leaves it out.
static func title_shape(template: String, values: Dictionary, mark := EPISODE_MARK) -> String:
	if not template.contains("%episode%"):
		return ""
	var v := {"date": "[date]"}
	v.merge(values, true)
	v["episode"] = mark
	var out := Macros.line(template, v)
	return "" if out == mark else out


## [param text] as YouTube takes it: `<` and `>` (which it refuses) become `‹` and `›`, and control
## characters other than line breaks and tabs go.
static func clean(text: String) -> String:
	var out := ""
	for ch in text.replace("<", "‹").replace(">", "›"):
		if ch.unicode_at(0) >= 32 or ch == "\n" or ch == "\t":
			out += ch
	return out


## [param title] as one clean line ([method clean]), whole: a title too long is refused ([method title_problem]), never cut.
static func title_line(title: String) -> String:
	return " ".join(clean(title).replace("\t", " ").replace("\n", " ").split(" ", false)).strip_edges()


## Why [param title] cannot go up, "" when it can: longer, as one line, than [constant TITLE_MAX].
static func title_problem(title: String) -> String:
	var n := title_line(title).length()
	if n <= TITLE_MAX:
		return ""
	return "The title is %d characters, and YouTube takes %d: shorten it by %d, or nothing goes up." \
		% [n, TITLE_MAX, n - TITLE_MAX]


## Why the description [param text] (as it goes up, [method description_of]) cannot, "" when it can: more than [constant
## DESCRIPTION_MAX] bytes of UTF-8 once cleaned.
static func description_problem(text: String) -> String:
	var n := clean(text).strip_edges().to_utf8_buffer().size()
	if n <= DESCRIPTION_MAX:
		return ""
	return ("The description comes to %d bytes with its playlist and chapters, and YouTube takes %d: shorten it by %d, or "
		+ "nothing goes up.") % [n, DESCRIPTION_MAX, n - DESCRIPTION_MAX]


## Tags written as one line - `a, b, "c d"`, optionally in YAML brackets, the way a document's
## `tags:` field holds them - as a list.
static func split_tags(text: String) -> PackedStringArray:
	var s := _unquote(text.strip_edges())
	if s.begins_with("[") and s.ends_with("]"):
		s = s.substr(1, s.length() - 2)
	var out := PackedStringArray()
	for part in s.split(","):
		var t := _unquote(String(part).strip_edges()).strip_edges()
		if not t.is_empty():
			out.append(t)
	return out


static func _unquote(s: String) -> String:
	if s.length() >= 2 and (s[0] == "\"" or s[0] == "'") and s[s.length() - 1] == s[0]:
		return s.substr(1, s.length() - 2)
	return s


## [param chapters] (`[{t, label}]`, seconds from the video's start) as YouTube takes them: in time order, the first at 0, and
## each at least [constant CHAPTER_LEAST] long, running to the next one kept (the last to [param end], the video's length;
## unknown, below 0). One shorter is dropped and the chapter before it runs on, so what begins next keeps its start. The first
## is never dropped or moved. A label is one line. Fewer than [constant CHAPTERS_LEAST] left are none (a show with no words has
## its intro alone).
static func fit_chapters(chapters: Array, end := -1.0) -> Array:
	var sorted: Array = []
	for c: Variant in chapters:
		var label := " ".join(String((c as Dictionary).get("label", "")).split("\n", false)).strip_edges()
		if not label.is_empty():
			sorted.append({"t": maxf(0.0, float((c as Dictionary)["t"])), "label": label, "i": sorted.size()})
	if sorted.is_empty():
		return []
	# (in the order given where two start together: a sort is not stable)
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["t"]) < float(b["t"]) or (float(a["t"]) == float(b["t"]) and int(a["i"]) < int(b["i"])))
	var kept: Array = []
	var next := end if end >= 0.0 else INF
	for i in range(sorted.size() - 1, 0, -1):
		var t := float((sorted[i] as Dictionary)["t"])
		if next - t >= CHAPTER_LEAST:
			kept.push_front({"t": t, "label": (sorted[i] as Dictionary)["label"]})
			next = t
	while not kept.is_empty() and float((kept[0] as Dictionary)["t"]) < CHAPTER_LEAST:
		kept.pop_front()
	kept.push_front({"t": 0.0, "label": (sorted[0] as Dictionary)["label"]})
	return kept if kept.size() >= CHAPTERS_LEAST else []


## [param chapters] as the lines a description lists them in, fitted to a video [param end] seconds long ([method fit_chapters]).
static func chapter_lines(chapters: Array, end := -1.0) -> PackedStringArray:
	var lines := PackedStringArray()
	for c: Dictionary in fit_chapters(chapters, end):
		lines.append("%s %s" % [Clock.text(float(int(c["t"]))), String(c["label"])])
	return lines


## Chapter lines [param lines] of a show as they stand for its opening [param end] seconds alone.
static func lines_within(lines: Array, end: float) -> PackedStringArray:
	var inside: Array = []
	for line: Variant in lines:
		var at := String(line).get_slice(" ", 0)
		var t := Clock.parse(at)
		if t >= 0.0 and t < end:
			inside.append({"t": t, "label": String(line).substr(at.length() + 1)})
	return chapter_lines(inside, end)


## [param tags] as YouTube takes them: cleaned (no commas or quotes inside a tag), each once whatever its case, in order, and
## as many as fit in [constant TAGS_MAX]; one too long for the room left is skipped, and a shorter one after it may still fit.
static func fit_tags(tags: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var seen := {}
	for raw: Variant in tags:
		var t := clean_tag(str(raw))
		if t.is_empty() or seen.has(t.to_lower()):
			continue
		var trial := out.duplicate()
		trial.append(t)
		if tags_length(trial) > TAGS_MAX:
			continue
		seen[t.to_lower()] = true
		out = trial
	return out


## One tag as it goes up: cleaned (see [method clean]), no commas or quotes inside, single spaces.
static func clean_tag(raw: String) -> String:
	return " ".join(clean(raw).replace(",", " ").replace("\"", "").replace("\n", " ").replace("\t", " ")
		.split(" ", false))


## The length YouTube counts for [param tags]: each tag, the commas between them, and the quotes it
## puts round a tag with a space in it.
static func tags_length(tags: PackedStringArray) -> int:
	var n := maxi(0, tags.size() - 1)
	for t in tags:
		n += String(t).length() + (2 if String(t).contains(" ") else 0)
	return n


## What a card says of [param tags] under them: how many go up and how many of YouTube's characters they take, and how many are
## left out (an upload never sends more than fit, [method fit_tags]).
static func count_of(tags: PackedStringArray) -> String:
	var going := fit_tags(Array(tags))
	var said := "None of these tags can go up." if going.is_empty() else "%d tag%s go%s up, %d of YouTube's %d characters." % [
		going.size(), "" if going.size() == 1 else "s", "es" if going.size() == 1 else "", tags_length(going), TAGS_MAX]
	var out := left_out(tags).size()
	if out > 0 and not going.is_empty():
		said += " %d more left out (dimmed)." % out
	return said


## Which of [param tags] do not go up ([method fit_tags]), and why: `{tag: reason}` - what a tag field
## dims, saying so.
static func left_out(tags: PackedStringArray) -> Dictionary:
	var going := {}
	for t in fit_tags(Array(tags)):
		going[t.to_lower()] = true
	var out := {}
	for t in tags:
		var c := clean_tag(t).to_lower()
		if c.is_empty():
			out[t] = "nothing is left of it once cleaned"
		elif not going.has(c):
			out[t] = "YouTube takes %d characters of tags, and they are used up" % TAGS_MAX
	return out


# --- the wire ------------------------------------------------------------------------------------

## The value of header [param name] in [param headers] (`Name: value` lines, any case), "" if absent.
static func header(headers: PackedStringArray, name: String) -> String:
	var want := name.to_lower() + ":"
	for h in headers:
		if String(h).to_lower().begins_with(want):
			return String(h).substr(want.length()).strip_edges()
	return ""


## Where an upload carries on: one past the last byte YouTube's `Range` says it holds
## (`Range: bytes=0-N`), 0 when it holds nothing.
static func next_offset(headers: PackedStringArray) -> int:
	var r := header(headers, "range")
	if not r.contains("-"):
		return 0
	var last := r.get_slice("-", 1).strip_edges()
	return int(last) + 1 if last.is_valid_int() else 0


## What went wrong, in words, from a Google reply ([param code], [param body]): the YouTube API's
## error shape or the token endpoint's.
static func error_text(code: int, body: PackedByteArray) -> String:
	var j := JSON.new()
	if j.parse(body.get_string_from_utf8()) == OK and j.data is Dictionary:
		var d: Dictionary = j.data
		var e: Variant = d.get("error")
		if e is Dictionary:
			var reason := ""
			var errs: Variant = (e as Dictionary).get("errors")
			if errs is Array and not (errs as Array).is_empty() and (errs as Array)[0] is Dictionary:
				reason = str(((errs as Array)[0] as Dictionary).get("reason", ""))
			match reason:
				"quotaExceeded":
					return "the Google Cloud project's YouTube quota is used up for today"
				"uploadLimitExceeded":
					return "the channel has reached YouTube's upload limit for now"
				"youtubeSignupRequired":
					return "this Google account has no YouTube channel yet"
				"invalidTitle", "invalidDescription", "invalidTags":
					return "YouTube refused the video's %s" % reason.trim_prefix("invalid").to_lower()
			return "YouTube said: %s (HTTP %d%s)" % [str((e as Dictionary).get("message", "")), code,
				(", " + reason) if not reason.is_empty() else ""]
		if e is String:
			var said := str(d.get("error_description", ""))
			return "Google said: %s%s" % [e, (" - " + said) if not said.is_empty() else ""]
	return "YouTube answered HTTP %d" % code


## The OAuth error code in a token endpoint's reply (`invalid_grant`, ...), "" when there is none.
static func oauth_error(body: PackedByteArray) -> String:
	var j := JSON.new()
	if j.parse(body.get_string_from_utf8()) == OK and j.data is Dictionary and (j.data as Dictionary).get("error") is String:
		return str((j.data as Dictionary)["error"])
	return ""


static func _form_headers() -> PackedStringArray:
	return PackedStringArray(["Content-Type: application/x-www-form-urlencoded"])


## One HTTP exchange: `{code, headers, body, json}` (`json` when the body parses), or `{error}` when
## no answer came at all.
func _send(url: String, headers: PackedStringArray, method: HTTPClient.Method, body: PackedByteArray,
		timeout: float) -> Dictionary:
	return await WebAsk.send(self, url, headers, method, body, timeout)


# --- files ---------------------------------------------------------------------------------------

static func _path(name: String) -> String:
	return ProjectSettings.globalize_path(root.path_join(name))


## The text of the file at [param path], "" where there is none - read once and held until the file changes ([method
## Files.held]): the Upload card asks of these files twice a second.
static func _read(path: String) -> String:
	return String(Files.held(path, _text_of)) if not path.is_empty() else ""


## ...and what it holds as JSON, {} where that is no object: the caller's own copy of what is held.
static func _read_json(path: String) -> Dictionary:
	var d: Variant = Files.held(path, _json_of) if not path.is_empty() else {}
	return (d as Dictionary).duplicate(true) if d is Dictionary else {}


static func _text_of(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


static func _json_of(path: String) -> Dictionary:
	var raw := _text_of(path)
	var j := JSON.new()
	return j.data if not raw.is_empty() and j.parse(raw) == OK and j.data is Dictionary else {}


## [param text] kept at [param path] whole ([Files]), and with [param private] the owner's alone (its folder too, and [member
## root] above a channel's) before a byte of it is written ([method Files.write_private]).
static func _write(path: String, text: String, private := false) -> String:
	if not private:
		return Files.write_text(path, text)
	var dir := path.get_base_dir()
	var top := ProjectSettings.globalize_path(root)
	if dir != top and dir.begins_with(top + "/"):
		DirAccess.make_dir_recursive_absolute(top)
		FileAccess.set_unix_permissions(top, Files.OWNER_DIR)
	return Files.write_private(path, text)


static func _now() -> float:
	return Time.get_unix_time_from_system()

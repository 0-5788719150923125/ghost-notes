extends RefCounted
class_name GitHub

## GitHub - one private repository of a person's, read and written through GitHub's web interface, for a platform that runs no git
## (a phone: [LinkedNotes]): what its branch holds ([method head], [method folder]), a text by its name ([method text]) and one
## file put there ([method put]). Where git runs, [HistoryBackup] speaks to the same repository.
##
## NOTHING IS EVER FORCED: a file is put there over the one it was made from, by name, and refused where that is no longer what
## stands (`moved`). Each answer is a Dictionary, `error` in it where there is none, in words for a person.
##
## The token is the person's own, for that one repository ([constant NEW_TOKEN] opens the page that makes one); it goes in the
## request's header and nowhere else.
##
## Test: tests/note/linked_notes_check.gd, over [member answer].

const SITE := "https://api.github.com"
const BRANCH := "main"
## Where a person makes a token, its name and what it may do filled in.
const NEW_TOKEN := "https://github.com/settings/personal-access-tokens/new?name=Ghost%20Notes&contents=write"
const TIMEOUT := 30.0

## A test's GitHub: `(method: String, path: String, body: Variant) -> Dictionary`, as [method WebAsk.send] answers.
static var answer := Callable()

## "owner/name".
var repo := ""
var _token := ""


func _init(where: String, token: String) -> void:
	repo = named(where)
	_token = token.strip_edges()


## [param where] as "owner/name": an address of the repository's or that itself; "" for neither.
static func named(where: String) -> String:
	var w := where.strip_edges().trim_suffix("/").trim_suffix(".git")
	for lead: String in ["https://", "http://", "www.", "github.com/"]:
		w = w.trim_prefix(lead)
	return w if RegEx.create_from_string("^[A-Za-z0-9-]+/[A-Za-z0-9._-]+$").search(w) != null else ""


## Why notes cannot be kept there, "" where they can: it is there, it is private and the token may read it.
func refused() -> String:
	var r := await _ask(HTTPClient.METHOD_GET, "")
	if r.has("error"):
		return String(r["error"])
	var about := DataPath.record(r.get("json"))
	if not bool(about.get("private", false)):
		return "anybody can read that repository, and every draft would be in it: make it private first"
	return ""


## The commit the branch is at: `{id}`, "" for a repository with nothing in it yet.
func head() -> Dictionary:
	var r := await _ask(HTTPClient.METHOD_GET, "/git/ref/heads/" + BRANCH)
	if int(r.get("code", 0)) in [404, 409]:
		# (no branch yet, or no repository: which, [method refused] says)
		var why := await refused()
		return {"id": ""} if why.is_empty() else {"error": why}
	if r.has("error"):
		return r
	return {"id": String(DataPath.record(DataPath.record(r.get("json")).get("object")).get("sha", ""))}


## What is in the folder named [param id] (a commit for the whole, or a folder's own name): `{files: {path: name}, folders: {path:
## name}}`, its folders' own files with them where [param deep].
func folder(id: String, deep := false) -> Dictionary:
	var r := await _ask(HTTPClient.METHOD_GET, "/git/trees/" + id + ("?recursive=1" if deep else ""))
	if r.has("error"):
		return r
	var got := DataPath.record(r.get("json"))
	if bool(got.get("truncated", false)):
		return {"error": "there is more in that repository than GitHub lists at once"}
	var out := {"files": {}, "folders": {}}
	for e: Variant in got.get("tree", []):
		var one := DataPath.record(e)
		out["files" if one.get("type") == "blob" else "folders"][String(one.get("path", ""))] = String(one.get("sha", ""))
	return out


## The text named [param id]: `{text}`.
func text(id: String) -> Dictionary:
	var r := await _ask(HTTPClient.METHOD_GET, "/git/blobs/" + id, null, "application/vnd.github.raw+json")
	return r if r.has("error") else {"text": (r["body"] as PackedByteArray).get_string_from_utf8()}


## [param bytes] put at [param place] as a commit saying [param said], over the text named [param was] ("" for a new file): `{id:
## its name now, commit, onto: the commit it was put on}`. `moved` in an answer with an `error`: something else stands there now.
func put(place: String, bytes: PackedByteArray, was: String, said: String) -> Dictionary:
	var who := {"name": "You", "email": Git.ADDRESS}
	var body := {"message": said, "content": Marshalls.raw_to_base64(bytes), "branch": BRANCH, "author": who, "committer": who}
	if not was.is_empty():
		body["sha"] = was
	var at := "/".join(Array(place.split("/")).map(func(p: String) -> String: return p.uri_encode()))
	var r := await _ask(HTTPClient.METHOD_PUT, "/contents/" + at, body)
	if r.has("error"):
		if int(r.get("code", 0)) in [409, 422]:
			r["moved"] = true
		return r
	var got := DataPath.record(r.get("json"))
	var commit := DataPath.record(got.get("commit"))
	var parents: Variant = commit.get("parents")
	return {"id": String(DataPath.record(got.get("content")).get("sha", "")), "commit": String(commit.get("sha", "")),
		"onto": String(DataPath.record((parents as Array)[0]).get("sha", "")) if parents is Array
			and not (parents as Array).is_empty()
		else ""}


func _ask(method: HTTPClient.Method, path: String, body: Variant = null, accept := "application/vnd.github+json") -> Dictionary:
	var r := {}
	if answer.is_valid():
		r = await answer.call("PUT" if method == HTTPClient.METHOD_PUT else "GET", path, body)
	else:
		var headers := PackedStringArray(["Accept: " + accept, "X-GitHub-Api-Version: 2022-11-28"])
		if not _token.is_empty():
			headers.append("Authorization: Bearer " + _token)
		var sent := PackedByteArray()
		if body != null:
			headers.append("Content-Type: application/json")
			sent = JSON.stringify(body).to_utf8_buffer()
		r = await WebAsk.send((Engine.get_main_loop() as SceneTree).root, SITE + "/repos/" + repo + path, headers, method, sent,
			TIMEOUT)
	var code := int(r.get("code", 0))
	if not r.has("error") and (code < 200 or code >= 300):
		r["error"] = _said(code, r)
	return r


static func _said(code: int, r: Dictionary) -> String:
	match code:
		401:
			return "GitHub does not know that token: it may have run out, or be half copied"
		404:
			return "that repository is not there, or the token was not made for it"
	var said := String(DataPath.record(r.get("json")).get("message", ""))
	if code == 403 and said.contains("not accessible"):
		return "the token may read the notes but not write them: it needs Contents, read and write"
	return "GitHub answered %d%s" % [code, ": " + said if not said.is_empty() else ""]

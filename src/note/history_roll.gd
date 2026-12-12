extends RefCounted
class_name HistoryRoll

## HistoryRoll - saves made readable: the list git answers with as saves ([method saves_in]), the saves rolled up into the entries
## a person is shown ([method roll]), a save said in a line ([method said_of]), and a change as hunks of words ([method
## hunks_in]).
##
## THE ROLL-UP IS HOW HISTORY IS SHOWN, never what is kept: an entry is a run of saves, and a better way to run them regroups
## everything there is. One ends where who was at work changes - a hand, an agent's turn, Generate, another program - or after a
## pause ([constant PAUSE_S]).
##
## Pure: no tree, no files. Test: tests/note/history_roll_unit.gd.

## A pause this long between saves (s) ends an entry.
const PAUSE_S := 900.0
## Files whose changes are never said of a save: what is kept about the others.
const UNSAID := ["chat.json", "steps.json", "about.json", "moved.json"]
## What each who is called on a list.
const WHO := {"hand": "You", "outside": "Another program", "generate": "Generate", "before": "Kept before"}


## The saves `git log` listed ([method History.saves]'s form), newest first.
static func saves_in(text: String) -> Array:
	var out: Array = []
	for rec in text.split("\u001e", false):
		var f := rec.split("\u001f")
		if f.size() < 4:
			continue
		var facts := facts_of(f[2])
		var files: Array = []
		for l in f[3].split("\n", false):
			# :100644 100644 <was> <now> M<tab><place>
			if not l.begins_with(":"):
				continue
			var tab := l.find("\t")
			var p := l.left(tab).split(" ")
			if tab < 0 or p.size() < 5:
				continue
			files.append({"place": l.substr(tab + 1), "was": _named(p[2]), "now": _named(p[3])})
		out.append({"id": f[0].strip_edges(), "by": String(facts.get("By", "hand")),
			"at": float(String(facts.get("At", "0"))) / 1000.0 if facts.has("At") else float(f[1]),
			"said": f[2].get_slice("\n", 0), "kept": String(facts.get("Kept", "made")), "files": files})
	return out


## [param saves] (newest first) of notes that had other names, as one history: each file of a folder in [param before] (the folder
## then -> the folder now) under the folder it is in now, the note's own by the name it has now ([param files], folder -> name),
## and only what [param places] names. A file that came under a new name goes on from where it was.
static func joined(saves: Array, places: PackedStringArray, before: Dictionary, files: Dictionary) -> Array:
	var last := {}
	var out: Array = []
	for i in range(saves.size() - 1, -1, -1):
		var s: Dictionary = saves[i]
		var mine: Array = []
		for f: Dictionary in s["files"]:
			var place := String(f["place"])
			var dir := "/".join(place.split("/").slice(0, 2))
			if before.has(dir):
				var rest := place.trim_prefix(dir + "/")
				dir = String(before[dir])
				if dir.begins_with("notes/") and not rest.contains("/") and rest != "about.json" \
					and not String(files[dir]).is_empty():
					rest = String(files[dir])
				place = dir + "/" + rest
			if not Array(places).any(func(p: String) -> bool: return place == p or place.begins_with(p + "/")):
				continue
			var was := String(last.get(place, f["was"]))
			last[place] = f["now"]
			if was != String(f["now"]):
				mine.append({"place": place, "was": was, "now": f["now"]})
		if not mine.is_empty():
			var one := s.duplicate()
			one["files"] = mine
			out.append(one)
	out.reverse()
	return out


static func _named(name: String) -> String:
	return "" if name.count("0") == name.length() else name


## The facts a commit's message [param body] ends with: `{Kept, By, At}`.
static func facts_of(body: String) -> Dictionary:
	var out := {}
	for l in body.split("\n", false).slice(1):
		for k: String in ["Kept", "By", "At"]:
			if l.begins_with(k + ": "):
				out[k] = l.substr(k.length() + 2).strip_edges()
	return out


## [param saves] without what is never said of one ([constant UNSAID]), and without those with nothing else.
static func shown(saves: Array) -> Array:
	var out: Array = []
	for s: Dictionary in saves:
		var files: Array = (s["files"] as Array).filter(func(f: Dictionary) -> bool:
			return not UNSAID.has(String(f["place"]).get_file()))
		# (a script is its passages put together: one of the two is shown)
		if files.any(func(f: Dictionary) -> bool: return String(f["place"]).get_file() == "script.md"):
			files = files.filter(func(f: Dictionary) -> bool: return not String(f["place"]).get_file().begins_with("say_"))
		if not files.is_empty():
			var one := s.duplicate()
			one["files"] = files
			out.append(one)
	return out


## [param saves] (newest first, [method History.saves]) rolled up, newest first: `[{at, from, by, said, kept, saves, files:
## {place: {was, now}}}]` - `at` its newest save's moment and `from` its oldest's, each file as it stood before the first and
## after the last. [param words] leaves out the saves no words changed in.
static func roll(saves: Array, words := false, pause := PAUSE_S) -> Array:
	var out: Array = []
	for s: Dictionary in saves:
		if words and not String(s["kept"]) in ["words", "both"]:
			continue
		var e: Dictionary = out.back() if not out.is_empty() else {}
		if e.is_empty() or String(e["by"]) != String(s["by"]) or float(e["from"]) - float(s["at"]) > pause:
			e = {"at": s["at"], "from": s["at"], "by": s["by"], "said": s["said"], "kept": s["kept"], "saves": [], "files": {}}
			out.append(e)
		(e["saves"] as Array).append(s)
		e["from"] = minf(float(e["from"]), float(s["at"]))
		if String(e["kept"]) != String(s["kept"]):
			e["kept"] = "both"
		for f: Dictionary in s["files"]:
			var files: Dictionary = e["files"]
			if files.has(f["place"]):
				files[f["place"]]["was"] = f["was"]
			else:
				files[f["place"]] = {"was": f["was"], "now": f["now"]}
	return out


## A text's versions before [param now], newest first, from every state it has had ([param states], newest first, each `{at, by,
## text}`): each as one hand left it, a run of saves with no pause ([param pause]) being one. A text that went back to a version
## ends the run it left, so what was left is a version too; and a text is listed once, where it last stood.
static func versions(states: Array, now: String, pause := PAUSE_S) -> Array:
	var runs: Array = []
	var ended := {}
	var run := {}
	for i in range(states.size() - 1, -1, -1):
		var s: Dictionary = states[i]
		if not run.is_empty() and s["text"] != run["text"] \
			and (s["by"] != run["by"] or float(s["at"]) - float(run["last"]) > pause
				or ended.has(s["text"])):
			ended[run["text"]] = true
			runs.append(run)
		elif not run.is_empty() and s["text"] == run["text"]:
			continue                # (a save of something else beside it, which goes on with no run)
		run = {"text": s["text"], "at": s["at"], "by": s["by"], "last": s["at"]}
	if not run.is_empty():
		runs.append(run)
	runs.reverse()
	var seen := {now: true}
	return runs.filter(func(r: Dictionary) -> bool:
		var first := not seen.has(r["text"])
		seen[r["text"]] = true
		return first)


## Who [param by] is, as a list names them: an agent by its role.
static func who(by: String) -> String:
	return String(WHO.get(by, "The " + by.get_slice(" ", 1).get_slice("-", 0)))


## What changed in the file kept at [param place] from [param was] to [param now], in a line (`said`, "" for one never said), and
## whether it was its `words` or its `settings`; [param had], there was one before.
static func said_of(place: String, was: String, now: String, had: bool) -> Dictionary:
	var name := place.get_file()
	if UNSAID.has(name):
		return {"said": "", "words": false, "settings": false}
	var ext := name.get_extension().to_lower()
	if ext == "json":
		var said := "%s made" % name.get_basename() if not had else "%s: %s" % [name.get_basename(), _values(was, now)]
		return {"said": said, "words": false, "settings": true}
	if not had:
		return {"said": "%s first kept" % name.get_basename(), "words": true, "settings": false}
	if place.begins_with("notes/") and place.count("/") == 2:
		var a := FrontMatter.split(was)
		var b := FrontMatter.split(now)
		return {"said": NoteHistory.summary(was, now), "words": String(a.body).strip_edges() != String(b.body).strip_edges(),
			"settings": String(a.head) != String(b.head)}
	var more := _count(now) - _count(was)
	return {"said": "%s: %s" % [name.get_basename(), "%d more words" % more if more > 0 else ("%d fewer words" % -more if more < 0
		else "words changed")], "words": true, "settings": false}


static func _values(was: String, now: String) -> String:
	# (a large tree is said to have changed, its every value unread)
	return NoteHistory.data_summary(was, now) if now.length() + was.length() < 200000 else "changed"


static func _count(text: String) -> int:
	return text.replace("\n", " ").replace("\t", " ").split(" ", false).size()


## The hunks of a word diff ([param text], git's `--word-diff=porcelain`): `[{was_at, was_n, now_at, now_n, lines}]` - the lines
## each covers of the text before and after, from 1 - each of `lines` its runs of words, `[kind, text]`, the kind `same`, `gone`
## or `put`.
static func hunks_in(text: String) -> Array:
	var out: Array = []
	var rx := RegEx.create_from_string("^@@ -(\\d+)(?:,(\\d+))? \\+(\\d+)(?:,(\\d+))? @@")
	var line: Array = []
	for l in text.split("\n"):
		var m := rx.search(l)
		if m != null:
			out.append({"was_at": int(m.get_string(1)), "was_n": int(m.get_string(2)) if not m.get_string(2).is_empty() else 1,
				"now_at": int(m.get_string(3)), "now_n": int(m.get_string(4)) if not m.get_string(4).is_empty() else 1,
					"lines": []})
			line = []
			continue
		if out.is_empty() or l.is_empty():
			continue
		match l[0]:
			" ":
				line.append(["same", l.substr(1)])
			"-":
				line.append(["gone", l.substr(1)])
			"+":
				line.append(["put", l.substr(1)])
			"~":
				((out.back() as Dictionary)["lines"] as Array).append(line)
				line = []
	return out


## A whole text as one hunk, all of it put, or [param gone].
static func whole(text: String, gone: bool) -> Array:
	var lines := text.trim_suffix("\n").split("\n")
	var runs: Array = []
	for l in lines:
		runs.append([["gone" if gone else "put", l]] if not l.is_empty() else [])
	return [{"was_at": 1 if gone else 0, "was_n": lines.size() if gone else 0, "now_at": 0 if gone else 1,
		"now_n": 0 if gone else lines.size(), "lines": runs}]


## [param now] with the lines hunk [param h] covers put back as they were in [param was]: a passage put back, the rest as it
## stands. The hunk is of the two ([method hunks_in]).
static func put_back(was: String, now: String, h: Dictionary) -> String:
	var a := was.split("\n")
	var b := now.split("\n")
	# (a hunk of no lines names the line it comes after)
	var a_at := int(h["was_at"]) - (1 if int(h["was_n"]) > 0 else 0)
	var b_at := int(h["now_at"]) - (1 if int(h["now_n"]) > 0 else 0)
	var out := b.slice(0, b_at)
	out.append_array(a.slice(a_at, a_at + int(h["was_n"])))
	out.append_array(b.slice(b_at + int(h["now_n"])))
	return "\n".join(out)

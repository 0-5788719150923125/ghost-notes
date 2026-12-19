extends RefCounted
class_name HistoryImport

## HistoryImport - what was kept before there was a history, moved into it once ([method run], by [History] the first time it
## opens): every state [NoteHistory] kept of a note, its storyboard and an episode's own things; every version an episode kept of
## a text step ([KeptSteps]); what the repository a person keeps an outside note in says of it, READ AND NEVER WRITTEN, through
## the names the file has had; and every source as it stands. Each is a commit at the moment it was, oldest first.
##
## NOTHING MOVED IN IS TAKEN AWAY FROM WHERE IT WAS. The history is made beside its place and checked whole - every text put in is
## read back by name, and every file stands in it as it stands on the disk - before it is used; where anything is missing it is
## thrown away, and the next start tries again.
##
## Test: tests/note/history_check.gd.

## How far up from a note its repository is looked for.
const UP := 8


## The history made at [param repo] (absolute) from [param world] ([method History._world]). "" once it is there and whole, else
## why not.
static func run(repo: String, world: Dictionary) -> String:
	var fresh := repo + ".new"
	Files.remove_tree(fresh)
	var why := await Git.make(fresh)
	if not why.is_empty():
		return why
	var hash := await Git.hash_of(fresh)
	var got: Variant = await Workers.away(func() -> Array: return kept_before(world), "what was kept before", [])
	var states: Array = got
	states.append_array(await _pasts(world))
	var stream := fresh.get_base_dir().path_join("import-%d.in" % OS.get_process_id())
	var made: Variant = await Workers.away(func() -> Dictionary: return _write(stream, states, world, hash), "the history's first commits",
		{"why": "it stopped"})
	why = String((made as Dictionary)["why"])
	if why.is_empty() and int(made["count"]) > 0:
		var r: Dictionary = await Git.run(fresh, PackedStringArray(["fast-import", "--quiet"]), stream)
		why = "" if int(r["code"]) == 0 else "what was kept before could not be moved in: " + Git.why(r)
		if why.is_empty():
			why = await _missing(fresh, made["names"], made["tip"])
	Files.remove(stream)
	if why.is_empty():
		await Git.run(fresh, PackedStringArray(["gc", "--quiet", "--no-prune"]))
		why = Files.move(fresh, repo)
	if why.is_empty():
		print("ghost history: begun with %d states of %d files kept before"
			% [int(made["count"]), (made["tip"] as Dictionary).size()])
	else:
		Files.remove_tree(fresh)
	return why


## What the history at [param repo] lacks of [param names] (every text put in) and [param tip] (place -> the name it ends on), in
## a line; "" where it has it all.
static func _missing(repo: String, names: Dictionary, tip: Dictionary) -> String:
	var whole: Dictionary = await Git.run(repo, PackedStringArray(["fsck", "--full", "--no-dangling", "--no-progress"]))
	if int(whole["code"]) != 0:
		return "the new history is not whole: " + Git.why(whole)
	var tree: Dictionary = await Git.run(repo, PackedStringArray(["ls-tree", "-r", "-z", "main"]))
	if History.tree_of(tree["out"]) != tip:
		return "the new history does not end as the files stand"
	var list := repo.get_base_dir().path_join("check-%d.in" % OS.get_process_id())
	Files.write_text(list, "\n".join(PackedStringArray(names.keys())) + "\n")
	var there: Dictionary = await Git.run(repo, PackedStringArray(["cat-file", "--batch-check=%(objectname) %(objecttype)"]),
		list)
	Files.remove(list)
	var said := (there["out"] as PackedByteArray).get_string_from_ascii()
	return "" if int(there["code"]) == 0 and not said.contains(" missing") and said.count(" blob") == names.size() \
		else "the new history lacks a text that was put in"


## On a worker: every state kept beside the notes and in the episodes of [param world], `{at, place, file, said?}`.
static func kept_before(world: Dictionary) -> Array:
	var out: Array = []
	var files := {}                      # a note's folder's name -> its file's
	for note: String in world["notes"]:
		files[world["notes"][note]] = note.get_file()
	for dir: String in world["dirs"]:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		match String(world["dirs"][dir]):
			"readings":
				for key in DirAccess.get_directories_at(dir):
					# (a note that has moved or gone left its folder: kept under the name it had)
					var name := String(files.get(key, key.left(key.rfind("-")) + ".md"))
					_kept_in(dir.path_join(key).path_join("history"), "notes/%s/%s" % [key, name], out)
					_kept_in(dir.path_join(key).path_join("history/storyboard"), "readings/%s/storyboard.json" % key, out)
			"table":
				for show in DirAccess.get_directories_at(dir):
					for seed in DirAccess.get_directories_at(dir.path_join(show)):
						var ep := "%s/%s" % [show, seed]
						_kept_in(dir.path_join(ep).path_join(EpisodeOwn.HISTORY), "table/%s/%s" % [ep, EpisodeOwn.FILE], out)
						_versions_in(dir.path_join(ep), "table/" + ep, out)
	return out


static func _kept_in(dir: String, place: String, out: Array) -> void:
	for e: Dictionary in NoteHistory.entries(dir):
		out.append({"at": float(e["at"]), "place": place, "file": dir.path_join(String(e["file"])), "said": String(e["said"])})


## An episode's text steps' versions: each came to be when the one before it was put aside, which its file's time says.
static func _versions_in(ep: String, place: String, out: Array) -> void:
	var top := ep.path_join(KeptSteps.VERSIONS_DIR)
	if not DirAccess.dir_exists_absolute(top):
		return
	for step in DirAccess.get_directories_at(top):
		var began := {}
		for v in DirAccess.get_directories_at(top.path_join(step)):
			for f in DirAccess.get_files_at(top.path_join(step).path_join(v)):
				var at := place.path_join(f)
				if not HistorySources.matches(at):
					continue
				var file := top.path_join(step).path_join(v).path_join(f)
				var aside := float(FileAccess.get_modified_time(file))
				out.append({"at": float(began.get(f, aside - 1.0)), "place": at, "file": file})
				began[f] = aside


## What the repositories the outside notes of [param world] stand in say of each and of its briefs, `{at, place, bytes}`.
static func _pasts(world: Dictionary) -> Array:
	var out: Array = []
	var notes: Dictionary = world["notes"]
	var found := HistorySources.of_notes(notes)
	for file: String in found:
		var top := repo_of(file)
		if top.is_empty():
			continue
		var r: Dictionary = await Git.run(top.path_join(".git"),
			PackedStringArray(["log", "--follow", "--format=%x1e%H%x1f%at%x1f%B%x1f",
			"--raw", "--no-abbrev", "HEAD", "--", file.trim_prefix(top + "/")]))
		if int(r["code"]) != 0:
			continue
		var names := PackedStringArray()
		var saves := HistoryRoll.saves_in((r["out"] as PackedByteArray).get_string_from_utf8())
		for s: Dictionary in saves:
			for f: Dictionary in s["files"]:
				if not String(f["now"]).is_empty():
					names.append(String(f["now"]))
		var texts: Dictionary = await _texts_of(top.path_join(".git"), names)
		for s: Dictionary in saves:
			for f: Dictionary in s["files"]:
				if texts.has(f["now"]):
					out.append({"at": float(s["at"]), "place": found[file], "bytes": String(texts[f["now"]]).to_utf8_buffer()})
	return out


static func _texts_of(repo: String, names: PackedStringArray) -> Dictionary:
	if names.is_empty():
		return {}
	var list := ProjectSettings.globalize_path(History.root).path_join("past-%d.in" % OS.get_process_id())
	Files.write_text(list, "\n".join(names) + "\n")
	var r: Dictionary = await Git.run(repo, PackedStringArray(["cat-file", "--batch"]), list)
	Files.remove(list)
	return HistoryStream.read_batch(r["out"])


## The folder of the repository the file at [param path] stands in, "" for none (or one that is a part of another's).
static func repo_of(path: String) -> String:
	var dir := path.get_base_dir()
	for i in UP:
		if DirAccess.dir_exists_absolute(dir.path_join(".git")):
			return dir
		if dir.get_base_dir() == dir:
			return ""
		dir = dir.get_base_dir()
	return ""


## On a worker: [param states] and every source as it stands, oldest first, written to [param path] as commits: `{why, count,
## names: {name: true}, tip: {place: name}}`.
static func _write(path: String, states: Array, world: Dictionary, hash: String) -> Dictionary:
	var last := {}
	for s: Dictionary in states:
		last[s["place"]] = maxf(float(last.get(s["place"], 0.0)), float(s["at"]))
	var found := HistorySources.found(world["dirs"], world["notes"])
	for file: String in found:
		var place := String(found[file])
		var at := maxf(float(FileAccess.get_modified_time(file)), float(last.get(place, 0.0)) + 0.001)
		states.append({"at": at, "place": place, "file": file, "now": true})
		if (world["notes"] as Dictionary).has(file):
			states.append({"at": at, "place": place.get_base_dir().path_join(HistorySources.ABOUT),
				"bytes": History.about_of(file, String(world["base"])), "now": true})
	# (a sort that keeps two of one moment in the order they were found)
	for i in states.size():
		(states[i] as Dictionary)["n"] = i
	states.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["at"]) < float(b["at"]) if float(a["at"]) != float(b["at"]) else int(a["n"]) < int(b["n"]))
	var names := {}
	var tip := {}
	var were := {}                       # place -> its text last
	var count := [0]
	var why := Files.write_with(path, func(f: FileAccess) -> String:
		for s: Dictionary in states:
			var raw: PackedByteArray = s["bytes"] if s.has("bytes") else FileAccess.get_file_as_bytes(String(s["file"]))
			var bytes := HistorySources.kept_as(raw)
			if not HistorySources.refused(bytes).is_empty():
				continue
			var place := String(s["place"])
			var name := Git.name_of(bytes, hash)
			if String(tip.get(place, "")) == name:
				continue
			var text := bytes.get_string_from_utf8()
			HistoryStream.put(f, _commit(s, place, bytes, name, String(were.get(place, "")), text, tip.has(place)), false)
			tip[place] = name
			names[name] = true
			were[place] = text
			count[0] += 1
		f.store_string("done\n")
		return "" if f.get_error() == OK else "the disk refused it")
	return {"why": why, "count": count[0], "names": names, "tip": tip}


static func _commit(s: Dictionary, place: String, bytes: PackedByteArray, name: String, was: String, now: String,
	had: bool) -> Dictionary:
	var one := {}
	if s.has("said") and had:
		var words := String(FrontMatter.split(was).body).strip_edges() != String(FrontMatter.split(now).body).strip_edges() \
			if not place.ends_with(".json") else false
		one = {"said": String(s["said"]), "words": words, "settings": not words}
	else:
		one = HistoryRoll.said_of(place, was, now, had)
	return {"at": float(s["at"]), "by": "before", "said": String(one["said"]) if not String(one["said"]).is_empty()
		else place.get_file(),
		"kept": "words" if bool(one["words"]) else ("settings" if bool(one["settings"]) else "made"),
		"files": [{"place": place, "bytes": bytes, "name": name}]}

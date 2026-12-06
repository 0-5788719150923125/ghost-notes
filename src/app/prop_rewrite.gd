extends RefCounted
class_name PropRewrite

## PropRewrite - the prop library written once as it keeps props now (next/small_core.md, "One Shelf and one designer"): each
## prop a folder of its versions as every kind keeps them ([KeptVersions], [method ThingLibrary._kept]), where it was a file of
## its own, `<slug>.json`, its versions inside it. Each is read back before the file it was is moved aside, into the library's
## `rewritten/things/`: a prop that would not read back as it was (its name, line, former names, draft, the version used, and
## every version's thing, note, maker, time, name and line) is left as it was.
##
## `--rewrite-props` (main.gd): every prop file on the library's `things` shelf. A prop kept as a folder already is left.
##
## Test: tests/app/prop_rewrite_check.gd.

## Where a file rewritten is moved, under the library's root.
const ASIDE := "rewritten"


## `--rewrite-props`: every prop file rewritten ([method rewrite]), each said. 0 when none failed.
static func run(_args: PackedStringArray) -> int:
	var dir := ThingLibrary.dir()
	if not DirAccess.dir_exists_absolute(dir):
		print("ghost/rewrite: %s holds no props" % dir)
		return 0
	var failed := 0
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() != "json":
			continue
		var said := rewrite(dir.path_join(f))
		if said.begins_with("!"):
			failed += 1
		print("ghost/rewrite: %s - %s" % [f, said.trim_prefix("!")])
	return 1 if failed > 0 else 0


## The prop file at [param path] written as its folder and moved aside: what was done, or why it was left; a failure begins with
## "!" and leaves the file as it was.
static func rewrite(path: String) -> String:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not (d is Dictionary) or not ((d as Dictionary).get("thing") is Dictionary):
		return "!it holds no prop"
	var was := as_read(d)
	if was.is_empty():
		return "!it holds no prop with a name"
	var folder := path.get_basename()
	if DirAccess.dir_exists_absolute(folder):
		return "!a folder of its name is there already"
	var err := Files.write_text(folder.path_join(KeptVersions.FILE), JSON.stringify(ThingLibrary._kept(was), "\t", true, true))
	if not err.is_empty():
		return "!" + err
	var unlike := _unlike(was, ThingLibrary.read_file(folder))
	if not unlike.is_empty():
		Files.remove_tree(folder)
		return "!it would not read back as it was (%s)" % unlike
	var aside := ProjectSettings.globalize_path(Library.root.path_join(ASIDE).path_join(ThingLibrary.SHELF))
	err = Files.move(path, aside.path_join(path.get_file()))
	if not err.is_empty():
		Files.remove_tree(folder)
		return "!it could not be moved aside (%s)" % err
	var n := (was["versions"] as Array).size()
	return "rewritten: %d version%s, version %d used" % [n, "" if n == 1 else "s", int(was["at"]) + 1]


## A prop file's contents [param d] as a prop was read from one: `{name, line, thing, materials, hash, aka, draft, versions,
## at}`, each version as [method ThingLibrary.versions_of] gives it; {} where it has no name.
static func as_read(d: Dictionary) -> Dictionary:
	var e := d.duplicate(true)
	var thing: Dictionary = e["thing"]
	var name := String(e.get("name", "")).strip_edges() if e.get("name") is String else ""
	if name.is_empty():
		name = String(thing.get("name", "")).strip_edges()
	if name.is_empty():
		return {}
	e["name"] = name
	thing["name"] = name
	if not (e.get("materials") is Dictionary):
		e["materials"] = {}
	e["line"] = String(e["line"]) if e.get("line") is String else ""
	e["draft"] = e.get("draft") == true
	e["aka"] = (e["aka"] as Array).filter(func(a: Variant) -> bool: return a is String and not String(a).strip_edges().is_empty()) \
		if e.get("aka") is Array else []
	# every hash worked out again, never trusted, as a prop file was read: one kept under another way of hashing is stale
	e["hash"] = ThingLibrary.hash_of(thing, e["materials"])
	for v: Variant in (e["versions"] as Array if e.get("versions") is Array else []):
		if v is Dictionary and (v as Dictionary).get("thing") is Dictionary:
			var vm: Dictionary = (v as Dictionary)["materials"] if (v as Dictionary).get("materials") is Dictionary else {}
			(v as Dictionary)["hash"] = ThingLibrary.hash_of((v as Dictionary)["thing"], vm)
	var at := ThingLibrary.used_of(e)
	e["versions"] = ThingLibrary.versions_of(e)
	e["at"] = at
	return e


## What differs between prop [param was] and [param now] (both as read), in a few words; "" for nothing.
static func _unlike(was: Dictionary, now: Dictionary) -> String:
	if now.is_empty():
		return "it reads as no prop"
	for k: String in ["name", "line", "aka", "draft", "at", "hash"]:
		if str(was[k]) != str(now[k]):
			return "its %s" % k
	var a: Array = was["versions"]
	var b: Array = now["versions"]
	if a.size() != b.size():
		return "its versions: %d, then %d" % [a.size(), b.size()]
	for i in a.size():
		for k: String in ["hash", "note", "by", "made", "name", "line"]:
			if str((a[i] as Dictionary)[k]) != str((b[i] as Dictionary)[k]):
				return "version %d's %s" % [i + 1, k]
		if JSON.stringify((a[i] as Dictionary)["thing"], "", true) != JSON.stringify((b[i] as Dictionary)["thing"], "", true):
			return "version %d's thing" % (i + 1)
	return ""

extends RefCounted
class_name NoteRewrite

## NoteRewrite - a note written once as a note keeps it now (next/small_core.md, "What a note stores"): each thing's values in
## the store, out of the maps a show reads them by ([constant Things.MAPS]), handed over as the cards hand them as a note opens;
## its own facets only what differs, as their cards write them ([FacetCard]); written by [FrontMatter], which drops each value
## the defaults hold ([Defaults]). What it was is kept in its history first ([NoteHistory]), to be put back from there.
##
## `--rewrite-notes [path ...]` (main.gd): the notes named, else every note the notes list shows. A note kept so already, or
## with no `ghost:` block, is left as it is.
##
## Test: tests/app/note_rewrite_check.gd.

## The blocks the store hands its maps from, in order.
const ENVIRONMENT := "environment"
const DESK := "parts/desk_look"
const SET := "parts/set"


## Each note named after `--rewrite-notes` in [param args] (else every note listed) rewritten ([method rewrite]), each said.
## 0 when none failed.
static func run(args: PackedStringArray) -> int:
	var paths := PackedStringArray()
	var at := args.find("--rewrite-notes")
	for i in range(at + 1, args.size()):
		if args[i].begins_with("--"):
			break
		paths.append(args[i])
	if paths.is_empty():
		for n: Variant in NoteStore.list():
			paths.append(String((n as Dictionary)["path"]))
	var failed := 0
	for p in paths:
		var said := rewrite(p)
		if said.begins_with("!"):
			failed += 1
		print("ghost/rewrite: %s - %s" % [p, said.trim_prefix("!")])
	return 1 if failed > 0 else 0


## The note at [param path] rewritten: what was done, or why it was left; a failure begins with "!" and writes nothing.
static func rewrite(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "!there is no file there"
	var before := FileAccess.get_file_as_string(path)
	var res := FrontMatter.read_block(before)
	if not bool(res.ok):
		return "!its ghost: block cannot be read (%s)" % String(res.error)
	var ghost: Dictionary = res.data
	if ghost.is_empty():
		return "left: it has no ghost: block"
	var now := rewritten(ghost)
	if FrontMatter.put_block(before, now) == before:
		return "left: it is kept so already"
	var unlike := _plays_unlike(ghost, now)
	if not unlike.is_empty():
		return "!it would not play as it did (%s)" % unlike
	var dir := NoteUpload.folder_of(path).path_join("history")
	var kept := NoteHistory.record(dir, before)
	if not kept.is_empty():
		return "!what it was could not be kept in its history (%s)" % kept
	var time := NoteStore.placed_at(path)
	var err := FrontMatter.write_block(path, now)
	if not err.is_empty():
		return "!" + err
	var after := FileAccess.get_file_as_string(path)
	var back := FrontMatter.read_block(after)
	if not bool(back.ok) or not Defaults.same(back.data, Defaults.filled(now)):
		var put := Files.write_text(path, before, true)
		return "!it did not read back as written (%s); %s" % [String(back.error),
			"it is as it was" if put.is_empty() else "put it back from its history (%s)" % put]
	NoteHistory.record(dir, after)
	NoteStore.rewritten(path, time)        # (rewritten by the tool, never worked on: it keeps its place in the notes list)
	return "kept: %d lines of ghost: to %d" % [_lines(before), _lines(after)]


## [param ghost] (a note's `ghost:` block, read as written) as a note keeps it now: the store's maps handed to its things, its own
## facets cleaned. A copy.
static func rewritten(ghost: Dictionary) -> Dictionary:
	var out := ghost.duplicate(true)
	var store := Things.new()
	store.apply(out[Things.KEY] if out.get(Things.KEY) is Dictionary else {})
	# the Environment's, each thing's ([method EnvironmentCard._hand_shares])
	var env: Variant = out.get(ENVIRONMENT)
	if env is Dictionary:
		store.take_maps(ENVIRONMENT, env)
		for k: String in Things.MAPS[ENVIRONMENT]:
			(env as Dictionary).erase(k)
	var fmt: Variant = out.get("format")
	if fmt is Dictionary:
		_hand_parts(fmt as Dictionary, store)
	var things := store.capture()
	if things.is_empty():
		out.erase(Things.KEY)
	else:
		out[Things.KEY] = things
	for key: String in ["bookends", "camera", "look"]:
		if out.get(key) is Dictionary:
			out[key] = _facet_block(key, out[key])
	return out


## The format block's maps handed over as its rows hand them: the desk's to the things on it ([method TopRows._hand_places]),
## the set's to its roles, from where an older note kept them, the block itself ([method SetMoves.hand_places]).
static func _hand_parts(fmt: Dictionary, store: Things) -> void:
	var parts: Dictionary = fmt["parts"] if fmt.get("parts") is Dictionary else {}
	var desk: Variant = parts.get(DESK.get_file())
	if desk is Dictionary:
		var maps := {}
		for k: String in Things.MAPS[DESK]:
			if (desk as Dictionary).has(k):
				maps[k] = (desk as Dictionary)[k]
				(desk as Dictionary).erase(k)
		var on: Variant = (desk as Dictionary).get("things")
		for k: Variant in maps:
			for t: Variant in (maps[k] as Dictionary).keys() if maps[k] is Dictionary and on is Array else []:
				if not (on as Array).has(t):
					(maps[k] as Dictionary).erase(t)
		store.take_maps(DESK, maps)
	var roles := SetPart.roles_of(String(fmt.get("use", "")))
	if not roles.is_empty():
		var set_part: Variant = parts.get(SET.get_file())
		var old: Variant = null
		if set_part is Dictionary and (set_part as Dictionary).has("places"):
			old = (set_part as Dictionary)["places"]
			(set_part as Dictionary).erase("places")
			fmt.erase("places")
		elif fmt.has("places"):
			old = fmt["places"]
			fmt.erase("places")
		if old is Dictionary:
			store.take_maps(SET, {"places": SetPlaces.places_of({"places": old}, roles)})
		if set_part is Dictionary and (set_part as Dictionary).is_empty():
			parts.erase(SET.get_file())
	if desk is Dictionary and (desk as Dictionary).is_empty():
		parts.erase(DESK.get_file())
	if fmt.has("parts") and parts.is_empty():
		fmt.erase("parts")


## Block [param key] of a note's own facet as its card writes it ([method FacetCard.capture]): only what differs from as made,
## an older shape read as it is now, and its panel's key, its list's and the options listed as they were.
static func _facet_block(key: String, block: Dictionary) -> Dictionary:
	var decl := FacetCard.declaration(key)
	var facet := String(decl.get("facet", ""))
	var cleaned := Facets.clean({Things.NOTE: {facet: Facets.migrated(facet, block)}})
	var out: Dictionary = (cleaned.get(Things.NOTE, {}) as Dictionary).get(facet, {})
	if decl.has("entries") and block.has(FacetList.LISTED):
		out[FacetList.LISTED] = block[FacetList.LISTED]
	var panel := String(Facets.PANELS.get(String(decl.get("panel", "")), ""))
	if not panel.is_empty():
		var pk := String((load(panel) as Script).get_script_constant_map().get("KEY", ""))
		if block.has(pk):
			out[pk] = block[pk]
	var listed := String(decl.get("list", ""))
	if not listed.is_empty() and block.get(listed) is Dictionary:
		var own := _facet_block(listed, block[listed] as Dictionary)
		if not own.is_empty():
			out[listed] = own
	return out


## What of the blocks [param now] fills back other than [param was] did ("" none): every block the store and the facet cards do
## not reshape, read whole, is as it was read whole.
static func _plays_unlike(was: Dictionary, now: Dictionary) -> String:
	var a := Defaults.filled(was)
	var b := Defaults.filled(_as_kept(now))
	for k: Variant in a:
		if k in [Things.KEY, ENVIRONMENT, "format", "bookends", "camera", "look"]:
			continue
		if not Defaults.same(a[k], b.get(k)):
			return "its %s block" % k
	if a.get(ENVIRONMENT) is Dictionary:
		var env := (a[ENVIRONMENT] as Dictionary).duplicate(true)
		for k: String in Things.MAPS[ENVIRONMENT]:
			env.erase(k)
		if not Defaults.same(env, b.get(ENVIRONMENT)):
			return "its environment block"
	return ""


## [param ghost] as the file will keep it ([method FrontMatter.kept_value]), every value the defaults hold dropped.
static func _as_kept(ghost: Dictionary) -> Dictionary:
	var v: Variant = FrontMatter.kept_value(ghost)
	return v if v is Dictionary else {}


static func _lines(raw: String) -> int:
	var parts := FrontMatter.split(raw)
	var head := String(parts.head)
	var at := head.find("\nghost:")
	return head.substr(at + 1).count("\n") + 1 if at >= 0 else (head.count("\n") + 1 if head.begins_with("ghost:") else 0)

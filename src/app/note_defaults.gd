extends RefCounted
class_name NoteDefaults

## NoteDefaults - the values the code falls back on where a note says nothing, as a defaults snapshot holds them ([Defaults]):
## each block's from the card that writes it (its `note_defaults`), each facet's properties as made ([method Facets.made]).
## `--defaults-snapshot`, run by every development launch ([AutoDocs]), writes them as a new snapshot once they change, names it
## the current one, moves every note onto it and takes away every other snapshot no note names ([method write_snapshot]), so one
## is kept; tests/app/note_defaults_check.gd fails while [method Defaults.current] is not theirs.

## What heads a snapshot's file.
const HEAD := "# A defaults snapshot (src/core/defaults.gd): what a note naming it holds where it says nothing. Never edited.\n"


## The snapshot the code makes now: `{blocks, facets}`.
static func current() -> Dictionary:
	var facets := {}
	for f: String in Facets.all():
		var props := {}
		for p: String in Facets.properties(f):
			var v: Variant = Facets.made(f, p)
			if v != null:
				props[p] = v
		facets[f] = props
	var blocks := {VoiceCard.KEY: ReadingCast.note_defaults(), EpisodeCard.KEY: EpisodeCard.note_defaults(),
		YouTubeCard.KEY: YouTubeCard.note_defaults(), IllustrationPanel.KEY: Illustrations.note_defaults(),
		EnvironmentCard.KEY: EnvironmentCard.note_defaults(), NoteAgents.KEY: NoteAgents.note_defaults()}
	return {"blocks": blocks, "facets": facets}


## `--defaults-snapshot` (main.gd; every development launch, [AutoDocs]): the defaults now written as a new snapshot where none
## holds them (`data/defaults/<hash>.yaml`, never written again once there) and named the current one
## ([constant Defaults.CURRENT_FILE]); then every note listed moved onto it ([method onto]) and every other snapshot that no note
## still names taken away. Quiet when nothing changed. 0 done.
static func write_snapshot() -> int:
	var data := current()
	var hash := Defaults.hash_of(data)
	var path := Defaults.FOLDER.path_join(hash + ".yaml")
	if not FileAccess.file_exists(path):
		var err := Files.write_text(path, HEAD + Defaults.text_of(data), true)
		if not err.is_empty():
			printerr("ghost/defaults: ", err)
			return 1
		print("ghost/defaults: %s written to %s" % [hash, path])
	var was := Defaults.current()
	if was != hash:
		var err := Files.write_text(Defaults.CURRENT_FILE, hash + "\n", true)
		if not err.is_empty():
			printerr("ghost/defaults: ", err)
			return 1
		print("ghost/defaults: %s is the current defaults (was %s)" % [hash, was])
	var named := {}
	var failed := 0
	for n: Variant in NoteStore.list():
		var note := String((n as Dictionary)["path"])
		var left := onto(note)
		if not left.is_empty():
			named[left.get_slice(" ", 0)] = true
			failed += 1
			printerr("ghost/defaults: %s left on %s" % [note, left])
	for f in DirAccess.get_files_at(Defaults.FOLDER):
		if f.get_extension() == "yaml" and f.get_basename() != hash and not named.has(f.get_basename()):
			var err := Files.remove(Defaults.FOLDER.path_join(f))
			print("ghost/defaults: %s %s" % [f, "taken away, no note names it" if err.is_empty() else "kept: " + err])
	return 1 if failed > 0 else 0


## The note at [param path] moved onto the current defaults where it names others: read whole by those it names and written by
## [FrontMatter], which keeps what differs from the current ones, so it plays as it did - what the current ones hold that its own
## never did (a block's new rows) read as the current ones say, the fallback the code had for them anyway. The move is worked out
## first and the file written only where it reads back the same, kept in its history before; a note moved keeps its place in the
## notes list ([method NoteStore.rewritten]), and one left where it is stays untouched. "" moved or nothing to move, else the
## snapshot it is left on and why.
static func onto(path: String) -> String:
	var before := FileAccess.get_file_as_string(path)
	var res := FrontMatter.read_block(before)
	if not bool(res.ok):
		# ...a block that cannot be read keeps the snapshot it names, to be read once it can
		var m := RegEx.create_from_string("(?m)^\\s+" + Defaults.KEY + ": (\\w+)").search(before)
		var named := m.get_string(1) if m != null else ""
		return "" if named.is_empty() or named == Defaults.current() else "%s (%s)" % [named, String(res.error)]
	if not (res.data as Dictionary).has(Defaults.KEY):
		return ""
	var ghost: Dictionary = res.data
	var was := String(ghost[Defaults.KEY])
	if was == Defaults.current():
		return ""
	if not reads_back(before, ghost):
		return "%s (it would not read back as it was)" % was
	var dir := NoteUpload.folder_of(path).path_join("history")
	var kept := NoteHistory.record(dir, before)
	if not kept.is_empty():
		return "%s (its history could not keep it: %s)" % [was, kept]
	var time := NoteStore.placed_at(path)
	var err := FrontMatter.write_block(path, ghost)
	if not err.is_empty():
		return "%s (%s)" % [was, err]             # (refused, it left the file as it was)
	if reads_back(before, ghost, FileAccess.get_file_as_string(path)):
		# (moved by the app, never worked on: the notes list keeps it where it was)
		var placed := NoteStore.rewritten(path, time)
		if not placed.is_empty():
			printerr("ghost/defaults: %s keeps no place in the list: %s" % [path, placed])
		return ""
	Files.write_text(path, before, true)
	return "%s (it would not read back as it was)" % was


## Whether note text [param before], its block [param ghost] read whole by the defaults it names, reads back the same moved onto
## the current ones - as [param after] has it, else as [FrontMatter] would write it: every value it read before, and the current
## defaults' where those it named held none.
static func reads_back(before: String, ghost: Dictionary, after := "") -> bool:
	var text := after if not after.is_empty() else FrontMatter.put_block(before, ghost)
	var back := FrontMatter.read_block(text)
	var now: Dictionary = back.data if bool(back.ok) and back.data is Dictionary else {}
	var was := ghost.duplicate(true)
	was[Defaults.KEY] = Defaults.current()
	var a := Defaults.filled(was)
	a.erase(Defaults.KEY)
	var b := now.duplicate()
	b.erase(Defaults.KEY)
	return Defaults.same(a, b) and String(now.get(Defaults.KEY, "")) == Defaults.current()

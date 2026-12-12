extends "res://tests/probe_case.gd"

## history_check - the history ([History]) in a user's folder of the test's own: what was kept before moved in, each save after it
## kept, what another program changed found, and a person's own repository only ever read.
##
##   tests/run_boot_probe.sh tests/note/history_check.gd 240
##
## A note in a person's repository, its past there under another name and its states kept by [NoteHistory], an episode with
## versions of a passage: all are in the new history in order, and the newest is the file as it stands. A write through [Files] is
## kept, by a hand; one around it is found and said to be from outside; an artifact is not kept (THE CONTROL). Each state reads
## back as it was, its diff says the words changed, a file taken away stays kept, and the person's repository is byte for byte
## what it was.

const SEAM := "res://dist/history_check"
var _at := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_at = ProjectSettings.globalize_path(SEAM)
	Files.remove_tree(_at)
	Files.write_text(_at.path_join(".gdignore"), "")
	if not Git.ready():
		_ok(false, "there is a git to run")
		get_tree().quit(1)
		return
	History.root = _at.path_join("history")
	History.base = _at.path_join("user")
	NoteStore.root = _at.path_join("user/notes")
	NoteStore.folder()
	print("-- a person's repository, with a note that had another name")
	var mine := _at.path_join("mine")
	var note := NoteStore.folder().path_join("Own.md")
	Files.write_text(note, "---\ntitle: Own\n---\n\nFirst words.\n")
	await Git.run("", PackedStringArray(["init", "--quiet", "--initial-branch=main", mine]))
	Files.write_text(mine.path_join("old.md"), "---\ntitle: Show\n---\n\nAn old line.\nA second.\nA third.\n")
	await _commit(mine, "one")
	DirAccess.rename_absolute(mine.path_join("old.md"), mine.path_join("show.md"))
	await _commit(mine, "two")
	Files.write_text(mine.path_join("show.md"), "---\ntitle: Show\n---\n\nA new line.\nA second.\nA third.\n")
	Files.write_text(mine.path_join("show/PLAN.md"), "The plan.\n")
	await _commit(mine, "three")
	var show := mine.path_join("show.md")
	_listed(show)
	var before := _print_of(mine.path_join(".git"))
	var key := HistorySources.names_of(PackedStringArray([show]))[show] as String
	var dir := History.base.path_join("readings").path_join(key).path_join("history")
	var here := FileAccess.get_file_as_string(show)
	NoteHistory.record(dir, here.replace("A second.", "A state between."))
	var ep := History.base.path_join("table/s/1")
	for i in 3:
		Files.write_text(ep.path_join("versions/say_1/v00%d/say_1.txt" % (i + 1)), "Version %d.\n" % i)
	Files.write_text(ep.path_join("say_1.txt"), "As it stands.\n")
	Files.write_text(ep.path_join("take.json"), "{}")

	print("-- moved in")
	History.begin()
	for i in 3000:
		if History.is_open() or not History.fault.is_empty():
			break
		await get_tree().process_frame
	_ok(History.is_open(), "the history opens (%s)" % History.fault)
	await History.settle()
	var place := "notes/%s/show.md" % key
	var saves: Array = await History.saves(PackedStringArray([place]))
	var said: Dictionary = await History.texts(PackedStringArray(saves.map(func(s: Dictionary) -> String: return s["files"][0]["now"])))
	var all := saves.map(func(s: Dictionary) -> String: return String(said[s["files"][0]["now"]]))
	_ok(all.size() == 4 and all[0] == here and String(all[1]).contains("A state between.")
		and String(all[3]).contains("An old line."),
		"its past under its old name, its states and the file as it stands, in order (%d)" % all.size())
	_ok((await History.saves(PackedStringArray(["notes/%s/beside/PLAN.md" % key]))).size() == 1, "the brief beside it is kept")
	_ok((await History.saves(PackedStringArray(["table/s/1/say_1.txt"]))).size() == 4,
		"an episode's versions of a passage are kept")
	_ok((await History.saves(PackedStringArray(["table/s/1/take.json"]))).is_empty(),
		"THE CONTROL: what was made from them is not")
	_ok((await History.saves(PackedStringArray(["notes/%s/about.json" % key]))).size() == 1, "where the note stood is kept")
	_ok(NoteHistory.entries(dir).size() == 1 and FileAccess.file_exists(ep.path_join("versions/say_1/v001/say_1.txt")),
		"nothing moved in is taken from where it was")

	print("-- kept from now on")
	Files.write_text(ep.path_join("say_1.txt"), "As it now stands.\r\nA line more.\r\n")
	await History.settle()
	var now: Array = await History.saves(PackedStringArray(["table/s/1/say_1.txt"]), 1)
	_ok(now.size() == 1 and now[0]["by"] == "hand" and now[0]["kept"] == "words", "a write is kept, by a hand (%s)"
		% str(now[0]["said"]))
	var back: Dictionary = await History.texts(PackedStringArray([now[0]["files"][0]["now"]]))
	_ok(back.values()[0] == "As it now stands.\nA line more.\n", "...its lines ended by LF alone")
	var hunks: Array = await History.diff(now[0]["files"][0]["was"], now[0]["files"][0]["now"])
	_ok(hunks.size() == 1 and ["put", "now"] in (hunks[0]["lines"] as Array)[0], "...and its diff says the word put in (%s)"
		% str(hunks))
	var f := FileAccess.open(show, FileAccess.WRITE)
	f.store_string(here.replace("A third.", "From another program."))
	f.close()
	await History.sweep()
	var out: Array = await History.saves(PackedStringArray([place]), 1)
	_ok(out[0]["by"] == "outside" and (await History.saves(PackedStringArray([place]))).size() == 5,
		"what another program wrote is found, and said to be")
	Files.write_text(show, here)
	await History.settle()
	await History.sweep()
	_ok((await History.saves(PackedStringArray([place]))).size() == 6,
		"a text put back is a save of its own, and looked at again is none")
	Files.remove(note)
	await History.sweep()
	var own := HistorySources.names_of(PackedStringArray([note]))[note] as String
	_ok((await History.saves(PackedStringArray(["notes/%s/Own.md" % own]))).size() == 1
		and (await _tree()).has("notes/%s/Own.md" % own),
		"a note gone from the disk stays kept")
	_ok(_print_of(mine.path_join(".git")) == before, "the person's repository is byte for byte what it was")

	print("-- opened again")
	await History.end()
	var old := History.repo().get_base_dir().path_join("import-1.in")
	var fresh := History.repo().get_base_dir().path_join("keep-1.in")
	Files.write_text(old, "cut short")
	Files.write_text(fresh, "at work")
	OS.execute("touch", ["-d", "1 hour ago", old])
	History.begin()
	while not History.is_open() and History.fault.is_empty():
		await get_tree().process_frame
	await History.settle()
	_ok((await History.saves(PackedStringArray([place]))).size() == 6, "opened again, it goes on from where it was")
	_ok(not FileAccess.file_exists(old) and FileAccess.file_exists(fresh),
		"what an import cut short left is taken away, and another ghost's file at work is not")
	var whole: Dictionary = await Git.run(History.repo(), PackedStringArray(["fsck", "--full", "--strict"]))
	_ok(int(whole["code"]) == 0, "git finds it whole (%s)" % whole["err"])
	await History.end()
	Files.remove_tree(_at)
	print("history_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


## The note at [param path] listed, as one a person pointed ghost at.
func _listed(path: String) -> void:
	NoteStore.listed = PackedStringArray([path])


func _tree() -> Dictionary:
	var r: Dictionary = await Git.run(History.repo(), PackedStringArray(["ls-tree", "-r", "-z", "main"]))
	return History.tree_of(r["out"])


func _commit(repo: String, said: String) -> void:
	var io := PackedStringArray(["-C", repo, "-c", "user.name=A", "-c", "user.email=a@a.invalid"])
	await Git.run("", io + PackedStringArray(["add", "-A"]))
	await Git.run("", io + PackedStringArray(["commit", "--quiet", "-m", said]))
	OS.delay_msec(1100)       # (git's times are whole seconds)


## Every file under [param dir] by its path, its time and its sum.
func _print_of(dir: String) -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	d.include_hidden = true
	for f in d.get_files():
		out[f] = "%d %s" % [FileAccess.get_modified_time(dir.path_join(f)), FileAccess.get_sha256(dir.path_join(f))]
	for s in d.get_directories():
		out[s] = _print_of(dir.path_join(s))
	return out

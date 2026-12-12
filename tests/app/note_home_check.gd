extends "res://tests/probe_case.gd"

## note_home_check - a note kept elsewhere brought into the notes folder ([NoteHome]), folders and history of the test's own.
##
##   tests/run_boot_probe.sh tests/app/note_home_check.gd 120
##
## The note and its briefs are there under their names, byte for byte, with its steps' work and its sketches; it is listed once,
## at home; its history goes on from before; and the files there were are as they were. THE CONTROL: a note whose name is taken at
## home is left where it is, the one there untouched.

const SEAM := "res://dist/note_home_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var at := ProjectSettings.globalize_path(SEAM)
	Files.remove_tree(at)
	Files.write_text(at.path_join(".gdignore"), "")
	var away := at.path_join("away")
	History.root = at.path_join("history")
	History.base = at.path_join("user")
	NoteStore.root = at.path_join("user/notes")
	NoteUpload.root = at.path_join("user/readings")
	Sketches.root = at.path_join("user/letters")
	NoteStore.folder()
	var show := away.path_join("show.md")
	var taken := away.path_join("taken.md")
	Files.write_text(show, "One line.\n")
	Files.write_bytes(away.path_join("show/shot.bin"), PackedByteArray([1, 13, 10, 0, 255]))
	Files.write_text(away.path_join("show/deep/PLAN.md"), "The plan.\n")
	Files.write_text(taken, "From away.\n")
	Files.write_text(NoteStore.folder().path_join("taken.md"), "At home.\n")
	Files.write_text(NoteUpload.folder_of(show).path_join("storyboard.json"), "{}\n")
	Files.write_text(Sketches.folder_of(show).path_join("sketches/a.json"), "{}\n")
	NoteStore.listed = PackedStringArray([show, taken])
	History.begin()
	while not History.is_open() and History.fault.is_empty():
		await get_tree().process_frame
	await History.settle()
	Files.write_text(show, "One line.\nTwo.\n")
	await History.settle()

	var said := NoteHome.bring(away)
	var home := NoteStore.folder().path_join("show.md")
	_ok(FileAccess.get_file_as_string(home) == "One line.\nTwo.\n"
		and FileAccess.get_file_as_string(home.get_basename().path_join("deep/PLAN.md")) == "The plan.\n"
		and FileAccess.get_sha256(home.get_basename().path_join("shot.bin"))
			== FileAccess.get_sha256(away.path_join("show/shot.bin")),
		"the note and its briefs are home, byte for byte (%s)" % ", ".join(said))
	_ok(FileAccess.file_exists(show) and FileAccess.file_exists(away.path_join("show/deep/PLAN.md")),
		"the files there were are left")
	_ok(FileAccess.file_exists(NoteUpload.folder_of(home).path_join("storyboard.json"))
		and FileAccess.file_exists(Sketches.folder_of(home).path_join("sketches/a.json")),
			"its steps' work and its sketches went with it")
	_ok(FileAccess.get_file_as_string(NoteStore.folder().path_join("taken.md")) == "At home.\n" and said[1].contains("already"),
		"THE CONTROL: one whose name is taken is left where it is (%s)" % said[1])
	NoteStore.listed = PackedStringArray([taken])
	await History.sweep()
	var key := String(HistorySources.names_of(PackedStringArray([home]))[home])
	var saves: Array = await History.saves(PackedStringArray(["notes/%s/show.md" % key]))
	_ok(saves.size() == 2, "its history goes on from before (%d saves)" % saves.size())
	await History.end()
	Files.remove_tree(at)
	print("note_home_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)

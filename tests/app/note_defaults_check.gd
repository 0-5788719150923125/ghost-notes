extends "res://tests/probe_case.gd"

## note_defaults_check - `data/defaults.yaml` holds what the cards fall back on now ([NoteDefaults], [Defaults]), and a note a
## tool rewrites keeps its place in the notes list ([method NoteStore.rewritten]).
##
##   tests/run_boot_probe.sh tests/app/note_defaults_check.gd 90
##
## - A default changed in code fails here until a development launch (or `godot --headless --path . -- --write-defaults`) writes
##   the file again. Control: a value changed is not the same defaults.
## - A note rewritten by a tool is placed by the time before it; changed again, by its own (control: its file's time is newer).
##
## A boot probe: the cards' defaults are read off the cards, which name the app's autoloads.

const ROOT := "user://note_defaults_check"


func _ready() -> void:
	var now := NoteDefaults.current()
	_ok(Defaults.same(Defaults.held(), now),
		"data/defaults.yaml holds what the cards fall back on now (a development launch writes it)")
	var changed := now.duplicate(true)
	(changed["blocks"]["voice"] as Dictionary)["turn"] = 1.5
	_ok(not Defaults.same(changed, now), "CONTROL: a default changed is told apart")
	await _placed()
	print("note_defaults_check: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	get_tree().quit(1 if _fails > 0 else 0)


func _placed() -> void:
	NoteStore.root = ROOT.path_join("store")
	var note := ROOT.path_join("placed.md")
	Files.write_text(note, "Words.\n")
	var at := FileAccess.get_modified_time(note)
	# (a file's time is kept to the second: a write within it would not show)
	await get_tree().create_timer(1.2).timeout
	Files.write_text(note, "Words, by a tool.\n")
	NoteStore.rewritten(note, at)
	_ok(NoteStore.placed_at(note) == at and FileAccess.get_modified_time(note) > at,
		"rewritten by a tool, it keeps its place in the notes list (%d; control: its file's time, %d)"
			% [NoteStore.placed_at(note), FileAccess.get_modified_time(note)])
	await get_tree().create_timer(1.2).timeout
	Files.write_text(note, "Words, by a tool.\nMore words.\n")
	_ok(NoteStore.placed_at(note) == FileAccess.get_modified_time(note) and NoteStore.placed_at(note) > at,
		"changed again (the author's change), its own time is its place")
	NoteStore.root = NoteStore.DEFAULT
	Files.remove_tree(ROOT)

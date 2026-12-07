extends "res://tests/probe_case.gd"

## note_defaults_check - the defaults a new note takes are what the cards fall back on now ([NoteDefaults], [Defaults]).
##
##   tests/run_boot_probe.sh tests/app/note_defaults_check.gd 90
##
## - [method Defaults.current] names the snapshot of what the cards fall back on now, and this build has it: a default changed
##   in code fails here until a development launch (or `godot --headless --path . -- --defaults-snapshot`) adds its snapshot and
##   names it, as `docs.py --check` fails docs a launch has not yet written.
## - Every snapshot in data/defaults/ is named by its own text: none was edited after it was added.
## - Control: a default changed in what the cards fall back on is another snapshot.
## - A note moved onto the current defaults ([method NoteDefaults.onto]) plays as it did: what its own held and the current do
##   not is written out, its stamp the current one; one on them already is left as it is. Control: its stamp changed alone, it
##   plays the current value. On fixture snapshots, in its own folder.
##
## A boot probe: the cards' defaults are read off the cards, which name the app's autoloads.


func _ready() -> void:
	var now := NoteDefaults.current()
	var hash := Defaults.hash_of(now)
	_ok(hash == Defaults.current(), "the current defaults are what the cards fall back on now (%s, the code's %s - a development"
		% [Defaults.current(), hash] + " launch writes them)")
	_ok(Defaults.same(Defaults.snapshot(Defaults.current()), now), "...and its snapshot holds them")
	var named := 0
	for f in DirAccess.get_files_at(Defaults.FOLDER):
		if f.get_extension() != "yaml":
			continue
		var data := Defaults.snapshot(f.get_basename())
		named += 1
		_ok(not data.is_empty() and Defaults.hash_of(data) == f.get_basename(), "%s is named by its own text" % f)
	_ok(named > 0, "data/defaults/ holds snapshots (%d)" % named)
	var changed := now.duplicate(true)
	(changed["blocks"]["voice"] as Dictionary)["turn"] = 1.5
	_ok(Defaults.hash_of(changed) != hash, "CONTROL: a default changed is another snapshot")
	_moved()
	print("note_defaults_check: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	get_tree().quit(1 if _fails > 0 else 0)


const ROOT := "user://note_defaults_check"


func _moved() -> void:
	NoteUpload.root = ROOT.path_join("readings")
	Defaults._held["old-fixture"] = {"blocks": {"voice": {"turn": 1.0, "hesitate": 2.0}}}
	Defaults._held["new-fixture"] = {"blocks": {"voice": {"turn": 1.5, "hesitate": 2.0}}}
	Defaults.pinned = "new-fixture"
	var note := ROOT.path_join("moved.md")
	Files.write_text(note, "---\nghost:\n  defaults: old-fixture\n  voice:\n    speaker: 4\n---\nWords.\n")
	var left := NoteDefaults.onto(note)
	var text := FileAccess.get_file_as_string(note)
	var back := FrontMatter.read_block(text)
	var voice: Dictionary = (back.data as Dictionary).get("voice", {}) if bool(back.ok) else {}
	_ok(left.is_empty() and text.contains("defaults: new-fixture") and text.contains("turn: 1") and not text.contains("hesitate"),
		"moved onto the current defaults, what only its own held is written out (%s)\n%s" % [left, text])
	_ok(float(voice.get("turn", 0.0)) == 1.0 and int(voice.get("speaker", 0)) == 4,
		"...and it plays as it did (%s)" % str(voice))
	var bare := FrontMatter.read_block("---\nghost:\n  defaults: new-fixture\n  voice:\n    speaker: 4\n---\n")
	_ok(float(((bare.data as Dictionary).get("voice", {}) as Dictionary).get("turn", 0.0)) == 1.5,
		"CONTROL: its stamp changed alone, it plays the current turn")
	_ok(NoteDefaults.onto(note).is_empty() and FileAccess.get_file_as_string(note) == text,
		"a note on the current defaults is left as it is")
	Defaults.pinned = ""
	Files.remove_tree(ROOT)

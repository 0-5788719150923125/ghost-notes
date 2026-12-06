extends "res://tests/probe_case.gd"

## note_defaults_check - the defaults a new note takes are what the cards fall back on now ([NoteDefaults], [Defaults]).
##
##   tests/run_boot_probe.sh tests/app/note_defaults_check.gd 90
##
## - [constant Defaults.CURRENT] names the snapshot of what the cards fall back on now, and this build has it: a default
##   changed in code fails here until `godot --headless --path . -- --defaults-snapshot` adds its snapshot and CURRENT names it.
## - Every snapshot in data/defaults/ is named by its own text: none was edited after it was added.
## - The first defaults, every note made before them stamped with ([constant NoteRewrite.FIRST]), are in this build.
## - Control: a default changed in what the cards fall back on is another snapshot.
##
## A boot probe: the cards' defaults are read off the cards, which name the app's autoloads.


func _ready() -> void:
	var now := NoteDefaults.current()
	var hash := Defaults.hash_of(now)
	_ok(hash == Defaults.CURRENT, "Defaults.CURRENT names what the cards fall back on now (%s, the code's %s)"
		% [Defaults.CURRENT, hash])
	_ok(Defaults.same(Defaults.snapshot(Defaults.CURRENT), now), "...and its snapshot holds them")
	var named := 0
	for f in DirAccess.get_files_at(Defaults.FOLDER):
		if f.get_extension() != "yaml":
			continue
		var data := Defaults.snapshot(f.get_basename())
		named += 1
		_ok(not data.is_empty() and Defaults.hash_of(data) == f.get_basename(), "%s is named by its own text" % f)
	_ok(named > 0, "data/defaults/ holds snapshots (%d)" % named)
	_ok(not Defaults.snapshot(NoteRewrite.FIRST).is_empty(), "the first defaults are in this build (%s)" % NoteRewrite.FIRST)
	var changed := now.duplicate(true)
	(changed["blocks"]["voice"] as Dictionary)["turn"] = 1.5
	_ok(Defaults.hash_of(changed) != hash, "CONTROL: a default changed is another snapshot")
	print("note_defaults_check: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	get_tree().quit(1 if _fails > 0 else 0)

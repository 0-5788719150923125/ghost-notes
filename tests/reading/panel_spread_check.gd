extends "res://tests/probe_case.gd"

## panel_spread_check - a note's panel put up over several frames, as the window puts it up while the show plays in a process of
## its own ([Spread]), against the same note's put up at once: a reading's ([ReadingPanel]) and a note's own ([NotePanel]). Of
## each it holds:
##
## - it takes more than one frame (control: the one put up at once stands as it enters the tree);
## - until it stands whole nothing of it reaches the note, asked to write at every frame, and no component is taken off (control:
##   once it stands, a dial moved is written);
## - it keeps every block as the one put up at once keeps it.
##
##   tests/run_boot_probe.sh tests/reading/panel_spread_check.gd 90

const PATH := "user://panel_spread_check/note.md"
const NOTE := """---
title: 'Two readers'
ghost:
  voice:
    turn: 2.5
    tab: Narrator
    voices:
      Narrator:
        voice: af_heart
        pace: 0.8
      Emily White:
        voice: bf_emma
        pace: 1.3
  format:
    use: book
  look:
    grain: 0.4
  bookends:
    intro: 2.5
    outro: 1.5
  camera: {}
  environment: {}
---

The rain had not stopped.

<!-- speaker: Emily White -->

Nor had I.
"""


const SONG := """---
title: 'A song'
ghost:
  sound:
    source: file
    path: ''
  format:
    use: full
  bookends:
    intro: 2.5
    outro: 1.5
---

Words of a song.
"""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(PATH.get_base_dir())
	FileAccess.open(PATH, FileAccess.WRITE).store_string(NOTE)
	var path := ProjectSettings.globalize_path(PATH)
	var whole := _panel(path)
	add_child(whole)
	_ok(whole.up, "CONTROL: put up at once, it stands as it enters the tree")
	var kept := JSON.stringify(whole._doc_capture())
	_ok(kept.contains("Emily White") and kept.contains("2.5"), "...holding what the note says")
	whole.queue_free()
	await get_tree().process_frame

	Spread.in_tests = true
	var panel := _panel(path)
	var reopened := [0]
	panel.reopen = func(_p: String) -> void: reopened[0] += 1
	add_child(panel)
	var frames := 0
	while not panel.up and frames < 2000:
		if panel._doc != null:
			panel._doc.allow_autosave_for_test()
			panel._doc.write_now()
			panel._detach("bookends")
		await get_tree().process_frame
		frames += 1
	_ok(panel.up and frames > 1, "put up over frames, it stands after more than one (%d)" % frames)
	_ok(FileAccess.get_file_as_string(PATH) == NOTE, "nothing of it reached the note meanwhile")
	_ok(reopened[0] == 0, "...and no component was taken off")
	_ok(JSON.stringify(panel._doc_capture()) == kept, "every block is kept as the one put up at once keeps it")
	(panel._block_cards["bookends"] as Object).call(&"apply", {"intro": 4.25, "outro": 1.5})
	panel._doc.write_now()
	_ok(FileAccess.get_file_as_string(PATH).contains("4.25"), "CONTROL: standing, a dial moved is written")
	panel.queue_free()
	await get_tree().process_frame
	await _song()
	print("panel_spread_check: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _song() -> void:
	var path := ProjectSettings.globalize_path(PATH.get_base_dir().path_join("song.md"))
	Files.write_text(path, SONG)
	Spread.in_tests = false
	var whole := _note_panel(path)
	add_child(whole)
	_ok(whole.up, "CONTROL: a note's own panel put up at once stands as it enters the tree")
	var kept := JSON.stringify(whole._doc_capture())
	_ok(kept.contains("2.5") and kept.contains("full"), "...holding what the note says")
	whole.queue_free()
	await get_tree().process_frame
	Spread.in_tests = true
	var panel := _note_panel(path)
	var reopened := [0]
	panel.reopen = func(_p: String) -> void: reopened[0] += 1
	add_child(panel)
	var frames := 0
	while not panel.up and frames < 2000:
		panel.doc_source().allow_autosave_for_test()
		panel.doc_source().write_now()
		panel._detach("bookends")
		await get_tree().process_frame
		frames += 1
	_ok(panel.up and frames > 1, "put up over frames, it stands after more than one (%d)" % frames)
	_ok(FileAccess.get_file_as_string(path) == SONG, "nothing of it reached the note meanwhile")
	_ok(reopened[0] == 0, "...and no component was taken off")
	_ok(JSON.stringify(panel._doc_capture()) == kept, "every block is kept as the one put up at once keeps it")
	(panel._cards["bookends"] as Object).call(&"apply", {"intro": 4.25, "outro": 1.5})
	panel.doc_source().write_now()
	_ok(FileAccess.get_file_as_string(path).contains("4.25"), "CONTROL: standing, a dial moved is written")
	panel.queue_free()
	await get_tree().process_frame


func _note_panel(path: String) -> NotePanel:
	Director.reset_show()
	var p := NotePanel.new()
	p.path = path
	p.away = true
	return p


func _panel(path: String) -> ReadingPanel:
	Settings.write("generative", "doc_path", path)
	Settings.write("generative", "sync", true)
	Director.reset_show()
	var p := ReadingPanel.new()
	p.workspace = "reading"
	p.note_path = path
	p.away = func(_word: StringName, _what: Dictionary) -> int: return 0
	return p

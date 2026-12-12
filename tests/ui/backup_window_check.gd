extends "res://tests/probe_case.gd"

## backup_window_check - the Backup window ([BackupWindow]) on a history of the test's own.
##
##   tests/run_boot_probe.sh tests/ui/backup_window_check.gd 120
##
## An address with a token in it is said to be refused and not taken; a folder is taken, and the line says how many saves wait,
## then that all went. A note deleted from the disk is listed, and comes back once ticked - THE CONTROL: with nothing ticked,
## nothing is written. A token typed is kept beside the history for its owner alone and not left in its field.

const SEAM := "res://dist/backup_window_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var at := ProjectSettings.globalize_path(SEAM)
	Files.remove_tree(at)
	Files.write_text(at.path_join(".gdignore"), "")
	DirAccess.make_dir_recursive_absolute(at.path_join("shelf"))
	History.root = at.path_join("history")
	History.base = at.path_join("user")
	NoteStore.root = at.path_join("user/notes")
	NoteStore.listed = PackedStringArray([NoteStore.folder()])
	var note := NoteStore.folder().path_join("Show.md")
	Files.write_text(note, "One line.\n")
	History.begin()
	while not History.is_open() and History.fault.is_empty():
		await get_tree().process_frame
	await History.settle()
	var panel := DepsPanel.new()
	add_child(panel)
	_ok(_row_of(panel) == ["not set up", DepsPanel.COL_BAD], "Setup's Backup is red with nowhere set (%s)" % str(_row_of(panel)))
	(panel._kept["button"] as Button).pressed.emit()
	var w: BackupWindow = null
	for c in panel.get_children():
		if c is BackupWindow:
			w = c
	_ok(w != null and w.visible, "...and a press on it opens this window")
	await _until(func() -> bool: return w._state.text.begins_with("Every save"))
	_ok(w._now.disabled and not w._token_row.visible, "with nowhere to send it, nothing can be sent")
	w._to.text = "https://me:secret@example.com/a/b"
	w._to.text_submitted.emit(w._to.text)
	await _until(func() -> bool: return w._state.text.begins_with("Not taken"))
	_ok(HistoryBackup.destination().is_empty() and w._state.text.contains("token"),
		"an address with a token in it is refused (%s)" % w._state.text)
	w._to.text = at.path_join("shelf")
	w._to.text_submitted.emit(w._to.text)
	await _until(func() -> bool: return w._state.text.ends_with("to send."))
	_ok(not w._now.disabled, "a folder is taken (%s)" % w._state.text)
	w._now.pressed.emit()
	await _until(func() -> bool: return w._state.text == "Everything is backed up.")
	_ok(w._state.text == "Everything is backed up.", "and everything sent (%s)" % w._state.text)
	await _until(func() -> bool: return _row_of(panel)[0] == "backed up")
	_ok(_row_of(panel) == ["backed up", DepsPanel.COL_OK], "...and Setup's Backup is green (%s)" % str(_row_of(panel)))

	Files.remove(note)
	w.refresh()
	await _until(func() -> bool: return not w._ticks.is_empty())
	_ok(w._ticks.size() == 1, "a note gone from the disk is listed")
	w._back.pressed.emit()
	_ok(not FileAccess.file_exists(note), "THE CONTROL: with nothing ticked, nothing is written (%s)" % w._state.text)
	for id: String in w._ticks:
		(w._ticks[id]["box"] as CheckBox).button_pressed = true
	w._back.pressed.emit()
	await _until(func() -> bool: return FileAccess.file_exists(note))
	_ok(FileAccess.get_file_as_string(note) == "One line.\n", "ticked, it comes back")
	await _until(func() -> bool: return w._ticks.is_empty())

	HistoryBackup.to = "https://example.com/a/b"
	w._token.text_submitted.emit("a-token/+")
	var kept := FileAccess.get_file_as_string(History.root.path_join(HistoryBackup.TOKEN))
	_ok(kept == "https://x-access-token:a-token%2F%2B@example.com\n" and w._token.text.is_empty(),
		"a token is kept beside the history, its field emptied")
	_ok(OS.get_name() == "Windows" or FileAccess.get_unix_permissions(History.root.path_join(HistoryBackup.TOKEN))
		== Files.OWNER_FILE,
		"...for its owner alone")
	HistoryBackup.to = ""
	await History.end()
	Files.remove_tree(at)
	print("backup_window_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


## What [param panel]'s Backup says, and its dot's color.
func _row_of(panel: DepsPanel) -> Array:
	return [(panel._kept["value"] as Label).text, (panel._kept["glyph"] as Label).get_theme_color("font_color")]


func _until(cond: Callable) -> void:
	for i in 900:
		if bool(cond.call()):
			return
		await get_tree().process_frame

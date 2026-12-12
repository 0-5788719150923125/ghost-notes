extends "res://tests/probe_case.gd"

## history_window_check - the history of a note seen and put back ([HistoryWindow], the Body card's [NoteKept]), in a user's
## folder of the test's own.
##
##   tests/run_boot_probe.sh tests/ui/history_window_check.gd 120
##
## Three saves of a note, one of them its settings alone, are listed under one entry, that opens into them; the words alone leave
## the settings' save out. The entry's change is drawn word by word. Against now, one passage put back leaves the other as it
## stands; the whole put back is the first text again, read back into the note - THE CONTROL - and the saves before are all still
## there. A passage told apart from a text that has changed since is refused.

const SEAM := "res://dist/history_window_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var at := ProjectSettings.globalize_path(SEAM)
	Files.remove_tree(at)
	Files.write_text(at.path_join(".gdignore"), "")
	History.root = at.path_join("history")
	History.base = at.path_join("user")
	NoteStore.root = at.path_join("user/notes")
	NoteStore.listed = PackedStringArray([NoteStore.folder()])
	var head := "---\ntitle: Show\nghost:\n  look:\n    vignette: %s\n---\n\n"
	var lines := ["Morning comes.", "", "The kettle sings.", "", "Nobody answers.", "", "A door closes.", "", "Evening."]
	var path := NoteStore.folder().path_join("Show.md")
	var first := head % "0.1" + "\n".join(lines) + "\n"
	Files.write_text(path, first)
	History.begin()
	while not History.is_open() and History.fault.is_empty():
		await get_tree().process_frame
	await History.settle()
	lines[0] = "Morning comes late."
	Files.write_text(path, head % "0.1" + "\n".join(lines) + "\n")
	await History.settle()
	Files.write_text(path, head % "0.2" + "\n".join(lines) + "\n")
	await History.settle()
	lines[8] = "Evening [again]."
	Files.write_text(path, head % "0.2" + "\n".join(lines) + "\n")
	await History.settle()

	var key := String(HistorySources.names_of(PackedStringArray([path]))[path])
	var put := func(_place: String, text: String) -> String: return Files.write_text(path, text)
	var w := HistoryWindow.open_on(self, "Show", PackedStringArray(["notes/" + key]), put)
	await _until(func() -> bool: return w._side.get_child_count() > 0)
	var root := w._tree.get_root()
	_ok(root.get_child_count() == 2 and root.get_first_child().get_child_count() == 3,
		"three saves are one entry, opening into them, over what was there before (%s)" % root.get_first_child().get_text(1))
	_ok(_text(w).contains("late") and _text(w).contains("[color=#" + TextRefine.COL_PUT.to_html(false))
		and _text(w).contains("[lb]again]"),
		"what it changed is drawn word by word, a bracket of the note's as it is")
	w._words.button_pressed = true
	_ok(w._tree.get_root().get_first_child().get_child_count() == 2, "the words alone leave out the save of a setting")
	w._words.button_pressed = false

	print("-- put back")
	w._tree.get_root().get_child(1).select(0)
	w._against.button_pressed = true
	await _until(func() -> bool: return _buttons(w, "Put this passage back").size() >= 2)
	var passages := _buttons(w, "Put this passage back")
	_ok(passages.size() >= 2, "against now, each passage changed can be put back alone (%d)" % passages.size())
	(passages[-1] as Button).pressed.emit()
	await _until(func() -> bool: return FileAccess.get_file_as_string(path).contains("Evening."))
	var now := FileAccess.get_file_as_string(path)
	_ok(now.contains("Evening.") and now.contains("Morning comes late.") and now.contains("0.2"),
		"one put back leaves the others as they stand")
	(passages[0] as Button).pressed.emit()
	await _until(func() -> bool: return w._said.text.begins_with("Not"))
	_ok(FileAccess.get_file_as_string(path) == now, "a passage told apart from a text changed since is refused (%s)"
		% w._said.text)
	await History.settle()
	w._tree.get_root().get_child(w._tree.get_root().get_child_count() - 1).select(0)
	await _until(func() -> bool: return not _buttons(w, "Put back").is_empty())
	(_buttons(w, "Put back")[0] as Button).pressed.emit()
	await _until(func() -> bool: return FileAccess.get_file_as_string(path) == first)
	_ok(FileAccess.get_file_as_string(path) == first, "THE CONTROL: the whole put back is the first text again")
	await History.settle()
	_ok((await History.saves(PackedStringArray(["notes/%s/Show.md" % key]))).size() == 6,
		"every save before is still there, and each put back is one more")
	await History.end()
	Files.remove_tree(at)
	print("history_window_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


func _until(cond: Callable) -> void:
	for i in 600:
		if bool(cond.call()):
			return
		await get_tree().process_frame


func _text(w: HistoryWindow) -> String:
	return "\n".join(w._side.find_children("*", "RichTextLabel", true, false).map(func(l: Node) -> String: return (l as RichTextLabel).text))


func _buttons(w: HistoryWindow, named: String) -> Array:
	return w._side.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).text == named)

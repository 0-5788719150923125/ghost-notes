extends "res://tests/probe_case.gd"

## copies_list_check - a note's copies on its panel ([CopiesList], [CopyEditor], [ScriptWriter]), on a note made in a folder of
## the test's own with copies beside it.
##
##   tests/run_boot_probe.sh tests/ui/copies_list_check.gd 120
##
## - The list has the note's own words first, then each copy beside it, a folder's too; each line says how it is read, and a
##   corpus how many lines it holds. A copy made outside is listed as the folder changes ([FileWatch]).
## - A note that never had a `copies:` block is given none (control: a setting changed gives it one, with that setting).
## - "+ Copy" makes a file and opens it; a rename moves the file and its settings, a folder in the name made; a name going
##   out of the folder is refused (control: the file stays where it was).
## - A copy's editor writes its file once the typing rests (control: not before it), takes in a change made outside while
##   nothing waits (control: a change waiting keeps what was typed).
## - On a note's panel, the Copies card lists them, a click on a copy opens a tab of the editor for it, the panel's save carries
##   the block; a copy renamed away closes its tab.

const ROOT := "user://copies_list_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	get_tree().root.size = Vector2i(1280, 720)
	Files.remove_tree(ROOT)
	var keep := NoteStore.root
	NoteStore.root = ROOT
	var note := NoteStore.create("World", "Hello there.\n")
	var dir := NoteCopies.folder_of(note)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir.path_join("people")))
	Files.write_text(dir.path_join("vendor.md"), "- Fresh fish!\n- Two for one!\n\n# Notes to me\n")
	Files.write_text(dir.path_join("people/guard.md"), "Halt.\n")
	await _list(note, dir)
	await _editor(note, dir)
	await _panel(note, dir)
	NoteStore.root = keep
	Files.remove_tree(ROOT)
	print("copies_list_check: " + ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _entries(list: CopiesList) -> Array:
	var out: Array = []
	for c in list._box.get_children():
		if c is EntryCard and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _list(note: String, dir: String) -> void:
	print("-- the list")
	var list := CopiesList.new()
	list.note_path = func() -> String: return note
	var opened: Array = []
	list.edit = func(key: String) -> void: opened.append(key)
	var said: Array = []
	list.say = func(line: String) -> void: said.append(line)
	add_child(list)
	await _frames()
	var names: Array = _entries(list).map(func(e: EntryCard) -> String: return e.name_label.text)
	_ok(names.size() == 3 and names[1] == "people/guard" and names[2] == "vendor",
		"the note's own words, then each copy beside it, a folder's too (%s)" % str(names))
	_ok(list.capture() == null, "a note that never had a copies block is given none")
	list.apply({"vendor.md": {"read": "corpus"}})
	await _frames()
	var vendor: EntryCard = _entries(list)[2]
	_ok(vendor.line_label.text.begins_with("Corpus") and vendor.line_label.text.contains("2 lines")
		and vendor.line_label.text.contains("8 words"),
		"a corpus says so, and how many lines it holds (%s)" % vendor.line_label.text)
	list._setting("vendor.md", "every", 4.0)
	_ok(list.capture() is Dictionary and float(((list.capture() as Dictionary)["vendor.md"] as Dictionary)["every"]) == 4.0,
		"THE CONTROL: a setting changed is in the block")
	Files.write_text(dir.path_join("cook.md"), "Soup.\n")
	await get_tree().create_timer(FileWatch.EVERY + 0.2).timeout
	FileWatch.look()
	await _frames()
	_ok(list.copies().any(func(c: NoteCopies.Copy) -> bool: return c.key == "cook.md"),
		"a copy made outside is listed as the folder changes")
	list._add()
	_ok(FileAccess.file_exists(dir.path_join("copy.md")) and opened == ["copy.md"], "+ Copy makes a file and opens it %s"
		% str(opened))
	list._setting("copy.md", "read", "brief")
	list._rename("copy.md", "people/cook")
	_ok(FileAccess.file_exists(dir.path_join("people/cook.md")) and not FileAccess.file_exists(dir.path_join("copy.md"))
		and String(((list.capture() as Dictionary).get("people/cook.md", {}) as Dictionary).get("read", "")) == "brief",
		"a rename moves the file and its settings, into a folder")
	list._rename("people/cook.md", "../away")
	_ok(FileAccess.file_exists(dir.path_join("people/cook.md")) and said.size() == 1,
		"THE CONTROL: a name going out of the folder is refused, the file where it was (%s)" % str(said))
	list.queue_free()
	await _frames(2)


func _editor(note: String, dir: String) -> void:
	print("-- a copy's editor")
	var copy: NoteCopies.Copy = null
	for c in NoteCopies.read(note, {}):
		if c.key == "people/guard.md":
			copy = c
	var ed := CopyEditor.new(note, copy)
	add_child(ed)
	await _frames()
	_ok(ed.text_edit.text == "Halt.\n", "it holds its file")
	ed.text_edit.text = "Halt! Who goes there?\n"
	ed.text_edit.text_changed.emit()
	_ok(FileAccess.get_file_as_string(copy.path) == "Halt.\n", "THE CONTROL: typing is not written while it goes on")
	await get_tree().create_timer(CopyEditor.QUIET_MS / 1000.0 + 0.3).timeout
	_ok(FileAccess.get_file_as_string(copy.path) == "Halt! Who goes there?\n", "written once the typing rests")
	await get_tree().create_timer(1.1).timeout
	Files.write_text(copy.path, "Move along.\n")
	await get_tree().create_timer(FileWatch.EVERY + 0.2).timeout
	FileWatch.look()
	await _frames()
	_ok(ed.text_edit.text == "Move along.\n", "a change made outside is taken in while nothing waits")
	ed.text_edit.text = "Mine.\n"
	ed.text_edit.text_changed.emit()
	await get_tree().create_timer(1.1).timeout
	ed._outside()
	_ok(ed.text_edit.text == "Mine.\n", "THE CONTROL: what is typed is kept while it waits")
	_ok(ed.left().is_empty() and FileAccess.get_file_as_string(copy.path) == "Mine.\n", "left, what waits is written")
	ed.queue_free()
	await _frames(2)


func _panel(note: String, dir: String) -> void:
	print("-- on a note's panel")
	var np := NotePanel.new()
	np.path = note
	add_child(np)
	await _frames(8)
	var writer: ScriptWriter = np._writer
	_ok(writer.copies != null and writer.copies.copies().size() == 5,
		"the Copies card lists the note's copies (%d)" % (writer.copies.copies().size() if writer.copies != null else -1))
	var entry: EntryCard = null
	for c in writer.copies.find_children("*", "EntryCard", true, false):
		if (c as EntryCard).name_label.text == "vendor":
			entry = c
	_ok(entry != null and writer._tabs.get_tab_count() == 1, "THE CONTROL: before a click the editor has the note's own alone")
	if entry != null:
		_click(entry)
	await _frames()
	_ok(entry != null and entry.selected and entry.open and writer._tabs.get_tab_count() == 1,
		"a click selects a copy and shows how it is read below, opening no editor")
	if entry != null:
		_click(entry)
	await _frames()
	var tab := writer._tabs.get_tab_control(writer._tabs.current_tab) as CopyEditor
	_ok(writer._tabs.get_tab_count() == 2 and tab != null and tab.key == "vendor.md" and writer._tabs.tabs_visible,
		"the next opens a tab of the editor for it")
	_ok(not writer._own_find.visible, "...the note's own find stands on its own tab alone")
	writer.copies._setting("vendor.md", "level", -6.0)
	_ok(float(((np._doc_capture().get(NoteCopies.BLOCK, {}) as Dictionary).get("vendor.md", {}) as Dictionary).get("level", 0.0))
		== -6.0, "the panel's save carries the copies block")
	writer.copies._rename("vendor.md", "crowd")
	await _frames()
	_ok(writer._tabs.get_tab_count() == 1, "a copy renamed away closes its tab")
	writer._leave()
	np.queue_free()
	await _frames(4)


func _click(e: EntryCard) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	e._pressed(ev)

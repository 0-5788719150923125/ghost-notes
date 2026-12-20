extends Node

## handheld_check - the phone shell, run on the desktop, through the real main scene with
## `Boot.handheld_for_test` and a notes folder of the test's own (`NoteStore.root`).
##
##   tests/run_boot_probe.sh tests/app/handheld_check.gd 120
##
## - A notes app and nothing more: the shell is up, and no Chrome furniture, stage, transport or desktop
##   notes list; the Provisioner did not start and no program is running.
## - Makes, edits and keeps a note across restarts: New makes a note and opens it in its card ([NoteEditor]);
##   title and body, typed, are written on the quiet period (frontmatter kept byte for byte) and the file is
##   renamed after its title; the shell torn down and built again lists it and opens it with its words.
##   Import… and Export… copy a note in and out, and Delete… (once asked) sends the open note away.
## - A note with parts a phone cannot run is listed, gray, and opens; its words are written and its blocks stay byte for byte.
##   Controls: a note of words alone is not gray, and neither is the same note once the desktop answers for itself.
## - Back is the shell's: Godot quits on every back press by default (control, read before the shell is up)
##   and the shell turns that off; back in a note shows the list, back on the list leaves (its seam).
## - The settings a phone depends on are there (Godot drops a value equal to its default when it rewrites
##   project.godot): portrait orientation, a portrait canvas for mobile; and the Android preset leaves out
##   the hosts, masks, feedback, build, tests, next and docs.

const ROOT := "user://handheld_check"
var _fails: Array = []


const App := preload("res://tests/app_reach.gd")

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Files.remove_tree(ROOT)
	NoteStore.root = ROOT
	Boot.handheld_for_test = true
	var godot_quits := get_tree().quit_on_go_back
	var main := await _boot()
	var shell: PhoneShell = _shell(main)
	_ok(shell != null, "the phone shell is up")
	if shell == null:
		return _report()
	_ok(get_tree().get_first_node_in_group("ghost_chrome") == null, "no Chrome furniture")
	_ok(main._stage == null and main._list == null, "no stage and no desktop notes list")
	_ok(not Provisioner._enabled and Provisioner._jobs.is_empty(), "the Provisioner did not start")
	_ok(Subprocess.tracked() == 0, "no program is running")
	# make, edit
	shell.new_note()
	var path: String = shell._note
	_ok(not path.is_empty() and FileAccess.file_exists(path), "New makes a note in the folder")
	_ok(shell._editor.visible and not shell._list_view.visible and shell._title.text.is_empty(),
		"it opens in its card, filling the screen, its title box empty for a new note")
	shell._title.text = "Groceries"
	shell._title.text_changed.emit("Groceries")
	shell._body.text = "Milk, eggs, and the good bread.\n"
	shell._body.text_changed.emit()
	await _wait(NoteEditor.SAVE_MS + 400)
	var was := path
	path = shell._note
	var raw := FileAccess.get_file_as_string(path)
	_ok(raw.contains("Milk, eggs, and the good bread.") and raw.contains("title: Groceries"),
		"the title and the words are written as they are typed:\n%s" % raw)
	_ok(raw.begins_with("---\n"), "the frontmatter stays at the top")
	_ok(path.get_file() == "Groceries.md" and not FileAccess.file_exists(was),
		"its file is renamed after its title (%s, from %s)" % [path.get_file(), was.get_file()])
	# export and import
	var out := ProjectSettings.globalize_path(ROOT).path_join("exported.md")
	_ok(shell.export_to(out) and FileAccess.get_file_as_string(out) == raw, "Export… writes the note out as it is")
	# restart
	main.queue_free()
	await _frames(4)
	main = await _boot()
	shell = _shell(main)
	_ok(shell != null and not shell._list_view.get_children().is_empty(), "after a restart the shell is up again")
	var listed := NoteStore.list().map(func(n: Dictionary) -> String: return String(n["title"]))
	_ok(listed.has("Groceries"), "the note is listed under its new title (%s)" % str(listed))
	shell.open_note(path)
	_ok(shell._body.text == "Milk, eggs, and the good bread.\n" and shell._title.text == "Groceries",
		"and opens with its words")
	var copy := shell.import_from(out)
	_ok(not copy.is_empty() and copy != path and FileAccess.get_file_as_string(copy) == raw,
		"Import… copies a note into the folder and opens it")
	# a note made of more than a phone can run
	var show := ProjectSettings.globalize_path(ROOT).path_join("Show.md")
	var blocks := "---\ntitle: Show\nghost:\n  voice:\n    speed: 1.1   # as it was\n  format:\n    use: letter\n---\n"
	Files.write_text(show, blocks + "\nDear you.\n")
	shell.show_list()
	await _frames(2)
	var listed_show := shell._list_view.visible_paths().filter(func(p: String) -> bool: return p.get_file() == "Show.md")
	_ok(listed_show.size() == 1, "a note with parts a phone cannot run is listed")
	if listed_show.size() == 1:
		var tile := shell._list_view.tile_of(listed_show[0])
		_ok(tile.grayed and tile.color == NoteTile.COL_AWAY, "...gray")
		_ok(not shell._list_view.tile_of(path).grayed, "CONTROL: a note of words alone is not")
		shell.open_note(listed_show[0])
		_ok(shell._editor._away.visible and shell._editor._away.get_child_count() >= 3 and shell._body.editable,
			"it opens, its parts named, its words open to writing")
		shell._body.text = "Dear me.\n"
		shell._body.text_changed.emit()
		shell.save()
		_ok(FileAccess.get_file_as_string(show) == blocks + "\nDear me.\n", "what is written leaves its blocks byte for byte")
		shell.open_note(path)
		_ok(not shell._editor._away.visible, "a note of words alone names none")
	shell.open_note(copy)
	# Delete…, once asked: the open note goes (to the trash - here the test's seam, a plain delete)
	NoteStore.discard = Files.remove
	shell.delete_note("trash")
	NoteStore.discard = Callable()
	_ok(not FileAccess.file_exists(copy) and shell._note.is_empty() and shell._list_view.visible,
		"Delete… sends the open note away and shows the list")
	# Back
	_ok(godot_quits, "CONTROL: Godot quits on back by default - else the shell's taking it proves nothing")
	_ok(not get_tree().quit_on_go_back, "the shell takes back from Godot, which would quit on every one")
	shell.open_note(path)
	var left := [false]
	shell.leave_for_test = func() -> void: left[0] = true
	shell.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_ok(shell._note.is_empty() and shell._list_view.visible and not left[0], "back in a note shows the list")
	shell.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_ok(left[0], "back on the list leaves the app")
	main.queue_free()
	await _frames(4)
	_ok(Components.out_of_reach(["copies", "voice"]).is_empty(), "CONTROL: the shell gone, a desktop answers for itself")
	Boot.handheld_for_test = false
	_settings()
	Files.remove_tree(ROOT)
	_report()


func _settings() -> void:
	_ok(int(ProjectSettings.get_setting("display/window/handheld/orientation", 0)) == 1, "the phone holds portrait")
	var proj := FileAccess.get_file_as_string("res://project.godot")
	_ok(proj.contains("window/size/viewport_width.mobile=1080") and proj.contains("window/size/viewport_height.mobile=1920"),
		"a phone's canvas is portrait")
	var cfg := ConfigFile.new()
	_ok(cfg.load("res://export_presets.cfg") == OK, "the export presets read")
	var trimmed := false
	for sec in cfg.get_sections():
		if String(cfg.get_value(sec, "platform", "")) == "Android":
			var ex := String(cfg.get_value(sec, "exclude_filter", ""))
			trimmed = ["hosts/*", "masks/*", "feedback/*", "build/*", "tests/*", "next/*", "docs/*"].all(
				func(f: String) -> bool: return ex.contains(f))
	_ok(trimmed, "the Android preset leaves out the hosts, masks, feedback, build, tests, next and docs")
	var asks := false
	for section in cfg.get_sections():
		asks = asks or bool(cfg.get_value(section, "permissions/internet", false))
	_ok(asks, "the Android preset asks for the internet, which joining the desktop's notes needs")


func _boot() -> App.Main:
	var main := App.made()
	add_child(main)
	await _frames(8)
	return main


func _shell(main: Node) -> PhoneShell:
	for c in main.get_children():
		if c is PhoneShell:
			return c
	return null


func _wait(ms: int) -> void:
	var until := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails.append(msg)


func _report() -> void:
	if _fails.is_empty():
		print("handheld_check: ALL OK")
		get_tree().quit(0)
		return
	print("handheld_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	get_tree().quit(1)

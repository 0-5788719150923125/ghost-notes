extends CanvasLayer
class_name PhoneShell

## PhoneShell - Ghost Notes on a phone: a notes app and
## nothing more. A list of the notes in `user://notes/` ([NoteStore]) and the editor, full screen in
## portrait, with no stage, transport, Chrome furniture or agent: on a phone a note has one component, its
## text. Nothing is downloaded; the Provisioner stays off.
##
## A file comes in or goes out through the system's picker: Import… copies a note from anywhere the phone
## can reach into `user://notes/`, and Export… writes one back out (on Android the picker hands back a
## `content://` address, which [FileAccess] reads and writes since Godot 4.6). No permission is asked for.
## On the desktop (`--handheld`) the picker is the in-window dialog, and what a phone cannot do is answered as on one
## ([member Deps.platform_override]).
##
## Every note is listed, whatever it is made of: one with parts a phone cannot run is gray and opens for its words.
##
## A DESKTOP'S NOTES STAND AMONG THEM once it is joined to one ([PhoneLink], [LinkedNotes]): looked for as the app opens or is
## come back to, as a note is closed and every [constant LOOK_S]. One with episodes or copies opens on what it holds
## ([PhoneInside]). On a desktop answering as a phone there is none of it: its notes folder is the author's own.
##
## The list is the desktop's: the same [NoteGrid] of square notes at [constant SCALE] - two columns on a
## phone's width, the search above them, and icons for New and Import…. A tap opens a note; a drag scrolls.
##
## A note can be deleted from its editor (Delete…), asked first ([DeleteDialog]), to the trash.
##
## The note is written in its card, the desktop's [NoteEditor] filling the screen: title and words in place,
## written as they are typed on a quiet period - the frontmatter kept byte for byte, the file renamed with
## its title ([method NoteStore.retitle]).
##
## The little ghost comes by now and then, behind the cards ([PhoneGhost]).
##
## The keyboard types as a notes app's does, sentences capitalized ([method SystemKeyboard.type_like_notes]),
## asked again after every focus change and every tap, either of which may show the keyboard anew.

## Everything on the list is this much bigger than on a desktop: a phone's canvas is 1080 wide and held
## closer, and a finger is wider than a pointer.
const SCALE := 1.8
const LOOK_S := 120.0

## Whether a desktop may be joined, whatever this runs on: a test's seam.
static var links_for_test := false

var _list_view: NoteGrid
var _editor: NoteEditor
var _title: LineEdit
var _body: TextEdit
var _link: PhoneLink
var _inside: PhoneInside
var _link_button: Button
var _ghost: PhoneGhost
## The note open in the card, "" on the list.
var _note: String:
	get:
		return _editor.path if _editor != null else ""
var _own: Array = []            # the editor's buttons that are for a note alone
var _posing := false            # a desktop answering as a phone
var _picker_mode := ""          # "import" or "export" while a picker is up
## What back does on the list ([method leave]); a test's seam, so a back there does not end the test.
var leave_for_test := Callable()


func _enter_tree() -> void:
	if Capabilities.desktop() and Deps.platform_override.is_empty():
		Deps.platform_override = "android"
		_posing = true


func _exit_tree() -> void:
	if _posing:
		Deps.platform_override = ""
		_posing = false


func _ready() -> void:
	layer = 100
	#Back is ours: Godot quits on every back press unless `quit_on_go_back` is off, whatever a script does
	#with it.
	get_tree().quit_on_go_back = false
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_ghost = PhoneGhost.new(SCALE)
	_ghost.sight = _sight
	_ghost.soon = OS.get_cmdline_user_args().has("--ghost-visit")
	add_child(_ghost.under)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: Variant in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var stack := VBoxContainer.new()
	margin.add_child(stack)
	_build_list(stack)
	_build_editor(stack)
	_build_linked(stack)
	add_child(_ghost)
	show_list()
	get_viewport().gui_focus_changed.connect(func(c: Control) -> void:
		if c is LineEdit or c is TextEdit:
			SystemKeyboard.type_like_notes.call_deferred())


# What is in front for the ghost to be behind ([PhoneGhost]): the notes, what one holds, or one open and only read. Nothing is
# while words are typed or a desktop is being joined.
func _sight() -> PhoneGhost.Sight:
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit or f is TextEdit or _editor.visible and _editor.writing():
		return null
	var out := PhoneGhost.Sight.new()
	if _editor.visible:
		out.on = _editor
		out.cards = [_editor.card()]
	elif _inside.visible:
		out.on = _inside
		out.cards = _inside.shown()
		out.within = _inside.within()
	elif _list_view.visible:
		out.on = _list_view
		out.cards = _list_view.cards()
		out.within = _list_view.within()
	return out if out.on != null else null


## A tap in a field that has focus may show the keyboard again, its type reset: asked again once it has.
func _input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit or f is TextEdit:
		SystemKeyboard.type_like_notes.call_deferred()


## Android's back goes from a note to the list; on the list it leaves the app ([method leave]).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _editor.visible:
			_editor.close()
		elif _inside.visible:
			_inside.back()
		elif _link.visible:
			show_list()
		else:
			leave()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()           # a phone may stop the app at any moment: what was typed is kept
		look()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		look()


## Leave as Android's own apps do: the app goes behind the others, still running, so coming back is not a
## launch (`Activity.moveTaskToBack`, through Godot's AndroidRuntime). Where that cannot be asked, it quits.
func leave() -> void:
	save()
	if leave_for_test.is_valid():
		leave_for_test.call()
		return
	if not Engine.has_singleton("AndroidRuntime"):
		get_tree().quit()
		return
	var android: Object = Engine.get_singleton("AndroidRuntime")
	var activity: Object = android.call("getActivity")
	if activity == null:
		get_tree().quit()
		return
	var back := func() -> void: activity.call("moveTaskToBack", true)
	activity.call("runOnUiThread", android.call("createRunnableFromGodotCallable", back))


func _build_list(stack: VBoxContainer) -> void:
	_list_view = NoteGrid.new(SCALE, false)
	_list_view.opened.connect(open_note)
	stack.add_child(_list_view)
	var make := Icons.button("new", roundi(24 * SCALE), "New note")
	make.pressed.connect(new_note)
	_list_view.actions.add_child(make)
	var bring := Icons.button("existing", roundi(24 * SCALE), "Import a note from anywhere the phone can reach")
	bring.pressed.connect(func() -> void: _pick("import"))
	_list_view.actions.add_child(bring)


func _build_editor(stack: VBoxContainer) -> void:
	_editor = NoteEditor.new(SCALE, true)
	_editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_editor.closed.connect(_on_closed)
	_editor.moved.connect(LinkedNotes.moved)
	stack.add_child(_editor)
	_title = _editor.title_edit
	_body = _editor.body
	var out := Icons.button("export", roundi(24 * SCALE), "Export this note to a file")
	out.pressed.connect(func() -> void: _pick("export"))
	_editor.actions.add_child(out)
	var bin := Icons.button("delete", roundi(24 * SCALE), "Delete this note")
	bin.pressed.connect(func() -> void:
		if not _note.is_empty():
			DeleteDialog.ask(self, _note, delete_note))
	_editor.actions.add_child(bin)
	_own = [out, bin]


## The list, read again: every note in the folder, newest first ([NoteGrid]) - the note in the card closed first.
func show_list() -> void:
	if _editor.visible:
		_editor.close()          # closing it comes back here
		return
	_inside.visible = false
	_link.visible = false
	_list_view.visible = true
	_list_view.refresh(true)


## A new, empty note, open in its card.
func new_note() -> void:
	var path := NoteStore.create()
	if not path.is_empty():
		_write(path, true)


func open_note(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	if PhoneInside.has_more(path):
		_list_view.visible = false
		_inside.open_note(path)
		return
	_write(path)


## The note at [param path] open in the card, a desktop's own project with no way to delete it.
func _write(path: String, fresh := false) -> void:
	_list_view.visible = false
	_inside.visible = false
	_editor.open(path, fresh)
	LinkedNotes.open_path = path
	for b: Button in _own:
		b.visible = true
	(_own[1] as Button).visible = LinkedNotes.place_of(path).is_empty() \
		or Components.out_of_reach(Components.attached_of(NoteStore.blocks_of(path))).is_empty()


## The card is closed: back to what it was opened from.
func _on_closed(_path: String) -> void:
	LinkedNotes.open_path = ""
	if _inside.note.is_empty():
		show_list()
	else:
		_inside.visible = true
		_inside.refresh()
	look()


# --- the desktop's -------------------------------------------------------------------------------

func _build_linked(stack: VBoxContainer) -> void:
	_inside = PhoneInside.new(SCALE)
	_inside.closed.connect(func() -> void:
		_inside.note = ""
		show_list())
	_inside.words.connect(func(note: String) -> void: _write(note))
	_inside.write.connect(func(named: String, text: String, keep: Callable) -> void:
		_inside.visible = false
		for b: Button in _own:
			b.visible = false
		_editor.open_words(named, text, NoteTile.color_of(_inside.note,
			Components.attached_of(NoteStore.blocks_of(_inside.note))), keep, _inside.title()))
	stack.add_child(_inside)
	_link = PhoneLink.new(SCALE)
	_link.closed.connect(show_list)
	_link.joined.connect(look)
	stack.add_child(_link)
	if not _links():
		return
	_link_button = Icons.button("link", roundi(24 * SCALE), "Your desktop's notes")
	_link_button.pressed.connect(func() -> void:
		_list_view.visible = false
		_link.open())
	_list_view.actions.add_child(_link_button)
	LinkedNotes.told = _on_told
	var again := Timer.new()
	again.wait_time = LOOK_S
	again.autostart = true
	again.timeout.connect(look)
	add_child(again)
	look.call_deferred()


static func _links() -> bool:
	return links_for_test or not Capabilities.desktop() and Deps.platform_override.is_empty()


## The desktop's notes and these made one ([method LinkedNotes.look]).
func look() -> void:
	if not _links() or LinkedNotes.linked().is_empty():
		return
	await LinkedNotes.look()
	if is_inside_tree() and _inside.visible:
		_inside.refresh()


func _on_told() -> void:
	if not is_inside_tree():
		return
	_link.refresh()
	_link_button.modulate = Color(1.0, 0.75, 0.5) if not LinkedNotes.fault.is_empty() else Color.WHITE
	_link_button.tooltip_text = PhoneLink.stands()


## Write what is waiting in the card.
func save() -> void:
	_editor.save()


## Delete the open note (once asked): it is trashed and the list comes back without it. [param answer] is
## the dialog's ("trash"; "forget" cannot arise here - every note on a phone is in its own folder).
func delete_note(answer: String) -> void:
	if _note.is_empty() or answer != "trash":
		return
	var path := _note
	_editor.drop()
	LinkedNotes.open_path = ""
	var err := NoteStore.trash(path)
	if not err.is_empty():
		push_warning("ghost: " + err)
	show_list()


# --- the system's picker ------------------------------------------------------------------------

func _pick(mode: String) -> void:
	save()
	_picker_mode = mode
	var save_mode := mode == "export"
	var filters := PackedStringArray(["*.md, *.markdown, *.txt ; Notes"])
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show("Export the note" if save_mode else "Import a note", "",
			_note.get_file() if save_mode else "", false,
			DisplayServer.FILE_DIALOG_MODE_SAVE_FILE if save_mode else DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
			filters, _on_picked)
		return
	var d := FileDialog.new()
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = false
	d.file_mode = FileDialog.FILE_MODE_SAVE_FILE if save_mode else FileDialog.FILE_MODE_OPEN_FILE
	d.filters = filters
	d.size = Vector2i(560, 760)
	if save_mode:
		d.current_file = _note.get_file()
	d.file_selected.connect(func(p: String) -> void:
		_on_picked(true, PackedStringArray([p]), 0)
		d.queue_free())
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()


func _on_picked(ok: bool, paths: PackedStringArray, _filter: int) -> void:
	if not ok or paths.is_empty():
		return
	var where := String(paths[0])
	if _picker_mode == "export":
		export_to(where)
	else:
		import_from(where)


## A note from [param where] (a path or a `content://` address) copied into the notes folder, and
## opened.
func import_from(where: String) -> String:
	var text := FileAccess.get_file_as_string(where)
	if text.is_empty() and not FileAccess.file_exists(where):
		return ""
	var name := where.get_file().get_basename() if not where.begins_with("content://") else "Imported note"
	var path := NoteStore.unique(NoteStore.folder().path_join(name + ".md"))
	if not Files.write_text(path, text).is_empty():
		return ""
	open_note(path)
	return path


## The open note written out to [param where], as it is.
func export_to(where: String) -> bool:
	if _note.is_empty():
		return false
	if not Files.write_text(where, FileAccess.get_file_as_string(_note)).is_empty():
		return false
	return true

extends CanvasLayer
class_name NotesList

## NotesList - where Ghost Notes opens: the user's notes - the default
## folder and every folder or file added ([NoteStore]), newest first.
##
## A [NoteGrid] fills the window: the name, a search, and each note a square [NoteTile] bearing its title,
## first words and components, in a color its components make. Beside the search, three [Icons]: "+" is New,
## the number sign a note from a world's code ([CodeDialog]; only where this machine can draw one),
## the folder "Existing note…" for a markdown file brought into the list. Each tile has an × that deletes
## its note, asked first ([DeleteDialog]). The phone's [PhoneShell] shows the same grid.
##
## A note of words alone is written in its card: New, or a click on a note with nothing attached, opens it
## in a [NoteEditor] over the grid (title and words, in place), and its "open" icon takes it to its own
## panel, where "+" attaches what it becomes. A note with something attached opens on its panel at once.
##
## New makes one kind of note: its words and nothing else. What it becomes is what "+" attaches inside
## ([Components]) - a song, a Format, a Voice, a show of cards - so the list never asks what a note is
## going to be.
##
## It makes notes and nothing else: a song or a video is a component of a note (the Song card's Choose…,
## the Clip card's file or link), never a button here. Its one field is the search, which finds notes only; a code
## is pasted in a dialog of its own, and what it makes is a note.
##
## The ⤓ export button is suppressed here (nothing is playing) on the way in and released on the way out,
## keyed: main opens the note first and frees this list second, so the note's own claims are already made.

## Set by main: open_note.call(path).
var open_note: Callable
## Set by main: the scripts opening a note takes, scripts_of.call(path) -> Array[String].
var scripts_of: Callable
## A test's: a note opened waits for its scripts there too, where one otherwise opens at once.
static var waits_in_tests := false

var _grid: NoteGrid
var _editor: NoteEditor
var _new: Button
var _code: Button
var _existing: Button
var _dialog: FileDialog
var _opening := false


func _ready() -> void:
	layer = 200
	_build()
	var ch := Chrome.of(self)
	if ch != null:
		ch.suppress_export(&"notes")


func _exit_tree() -> void:
	var ch := Chrome.of(self)
	if ch != null:
		ch.release_export(&"notes")


func _build() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.03, 0.05, 1.0)
	add_child(bg)
	# (under the notes: he passes behind them)
	var ghost := HomeGhost.new()
	ghost.keep_clear = func() -> Rect2: return _grid.filled()
	add_child(ghost)
	var top := MarginContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.add_theme_constant_override("margin_top", 36)
	add_child(top)
	_grid = NoteGrid.new()
	_grid.opened.connect(_pick)
	_grid.delete_asked.connect(_ask_delete)
	top.add_child(_grid)
	_new = Icons.button("new", 22, ("New note: its words, and nothing else yet. Inside it, + attaches what "
		+ "it should become - a song, a picture, a voice, a show of cards."))
	_new.pressed.connect(new_note)
	_grid.actions.add_child(_new)
	# (its dialog names whole worlds: compiled when it is asked for, never before the list is drawn)
	if LinkedProcess.possible():
		_code = Icons.button("code", 22, ("New note from a code: paste a world's code and its place, how it was made and its "
			+ "settings are a note of yours; with no code, a world nobody has seen. No agent is asked."))
		_code.pressed.connect(func() -> void: (load("res://src/app/code_dialog.gd") as GDScript).call(&"ask", self, _open))
		_grid.actions.add_child(_code)
	_existing = Icons.button("existing", 22, ("Existing note: keep a markdown note from anywhere in this "
		+ "list - a chapter in another project, a git repository. The file stays where it is."))
	_existing.pressed.connect(_open_dialog)
	_grid.actions.add_child(_existing)
	_editor = NoteEditor.new()
	_editor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_editor.closed.connect(func(_p: String) -> void: _grid.refresh(true))
	add_child(_editor)
	var whole := Icons.button("open", 20, ("Open the whole note: its own panel, where + attaches what it "
		+ "should become - a voice, a picture, a show - and Edit lists every mark it understands."))
	whole.pressed.connect(open_whole)
	_editor.actions.add_child(whole)
	var bin := Icons.button("delete", 20, "Delete this note")
	bin.pressed.connect(func() -> void: _ask_delete(_editor.path))
	_editor.actions.add_child(bin)


## Whether somebody is writing here: a note open in its card, or a search.
func in_use() -> bool:
	return _editor.visible or not _grid.search.text.is_empty()


## NEW: a note with nothing attached, made in the default folder and opened in its card, its title and words
## written there ([NoteEditor]).
func new_note() -> void:
	var path := NoteStore.create()
	if not path.is_empty():
		_editor.open(path, true)


## A note clicked: one of words alone opens in its card; one with something attached, on its own panel.
func _pick(path: String) -> void:
	if Components.attached_of(NoteStore.blocks_of(path)).size() > 1:
		_open(path)
	else:
		_editor.open(path)


## The card's "open": the note in it, what waits written, on its own panel.
func open_whole() -> void:
	var path := _editor.path
	if path.is_empty():
		return
	_editor.save()
	_editor.drop()
	_open(path)


## Read the notes again now, rather than at the grid's next look ([NoteGrid]).
func refresh() -> void:
	_grid.refresh()


## The ×: asked first, then gone ([DeleteDialog]) - to the trash, or out of the list with its file kept.
func _ask_delete(path: String) -> void:
	(load("res://src/app/delete_dialog.gd") as GDScript).call(&"ask", self, path, func(answer: String) -> void:
		var err := ""
		if answer in ["trash", "forget"] and _editor.path == path:
			_editor.drop()
		if answer == "trash":
			err = NoteStore.trash(path)
		elif answer == "forget":
			NoteStore.remove(path)
		if not err.is_empty():
			push_warning("ghost: " + err)
		refresh())


## The note opens on the app's thread and holds the window while its panel is built: the list darkens and takes every
## click ([method _veil]), drawn first (two frames, since a headless run never posts a draw). What it is made of that is not
## compiled yet is waited for behind the veil, the frames going on ([ScriptsAhead]).
func _open(path: String) -> void:
	if _opening:
		return
	_opening = true
	_veil()
	await get_tree().process_frame
	await get_tree().process_frame
	if scripts_of.is_valid() and (waits_in_tests or not ShowFeed.render_waits()):
		var wanted: Array[String] = scripts_of.call(path)
		ScriptsAhead.first(wanted)
		while not ScriptsAhead.are_done(wanted):
			await get_tree().process_frame
	if open_note.is_valid():
		open_note.call(path)
	queue_free()


## A dark veil over the whole list that stops the mouse.
func _veil() -> void:
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.0, 0.0, 0.0, 0.6)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)
	var said := Label.new()
	said.text = "Opening..."
	said.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(said)


## Existing note…: a markdown file from anywhere, kept in the list where it is ([method
## NoteStore.add]) and opened.
func _open_dialog() -> void:
	if _dialog != null and is_instance_valid(_dialog):
		return
	_dialog = FileDialog.new()
	_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	#In-window, never native: the portal dialog shows nothing on a Linux box without xdg-desktop-portal.
	_dialog.use_native_dialog = false
	_dialog.title = "Bring a markdown note into the list"
	_dialog.filters = PackedStringArray(["*.md, *.markdown ; Notes"])
	_dialog.size = Vector2i(820, 560)
	_dialog.file_selected.connect(func(p: String) -> void:
		_close_dialog()
		if NoteStore.add(p):
			_open(p))
	_dialog.canceled.connect(_close_dialog)
	add_child(_dialog)
	_dialog.popup_centered()


func _close_dialog() -> void:
	if _dialog != null and is_instance_valid(_dialog):
		_dialog.queue_free()
	_dialog = null

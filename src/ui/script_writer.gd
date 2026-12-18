extends VBoxContainer
class_name ScriptWriter

## ScriptWriter - where a note's words are written: the Copies card on its panel, and an editor window it
## opens. A show's Brief keeps its own words ([constant WORDING]). Its fields name the note: a Title
## edited here renames a file named after its title ([method NoteStore.follows]).
##
## The panel holds a card (where the words come from, how many there are, how many voices and pictures
## they ask for) and the writing happens in a centered window: the text on the left, highlighted by what
## the panel will make of it ([ScriptHighlighter]), and on the right a palette of every mark this panel
## honors ([MarkPalette]), each one click from being inserted at the caret.
##
## The frontmatter is not in the editor. It is metadata the panel owns, each field a control on the
## panel already, so the editor shows the body and [DocSource] keeps the frontmatter on disk as it was.
##
## The window's [CodeEdit] is the panel's text box: the panel reads `text_edit.text` and listens to its
## `text_changed`, and [member doc] drives it.
##
## Where it is saved is on the card: the file's name, a [SaveMark] that turns while a change waits and
## ticks when it is in the file, and Save..., which always asks for a file. Open... is the other
## direction (a note has it too): Save... puts what is here into a file, Open... takes what is in a
## file and writes nothing.
##
## Refine… in the editor's foot talks the words over with a writer ([TextRefine], [TalkedOver]): it is told what they are for,
## what the note is made of and every mark the palette offers, and changes them in the editor as the author asks, each change a
## step Ctrl+Z takes back. The conversation is kept in the note's folder ([member refine_folder]) and goes on with the window
## closed; the panel says what the note is made of ([member refine_parts]).
##
## Ctrl+F, or the magnifier in the foot, finds and replaces in the words ([FindBar]). Under them, the versions they have had
## ([TextVersions]): each as what has changed since, the one stopped on kept as the window is left.
##
## A note's words are its copies ([NoteCopies]): bound to a note, the card lists them ([member copies], [CopiesList]) and the
## window gives each copy opened a tab of its own beside the note's words ([CopyEditor], [method open_copy]). Refine… and the
## foot's find are the note's own words', shown on its tab alone.

const Macros := preload("res://src/core/macros.gd")
## The document's own metadata - top-level frontmatter keys, not ghost's block - edited on the card,
## never in the editor. Each is read by something: the label, its tooltip, the panels that use it. A row
## stands in its `modes`, and in any other once what reads it shows it ([method show_field]: a YouTube
## card shows every field a macro names, [method Macros.fields]). Title and Episode are
## what this video is called: a note read as it is written keeps its own (`episode:`); a show that
## names its episodes hands the row its picked one's ([method hand_field]), so Episode is edited here,
## never on a card of its own.
const FIELDS := {
	"title": {"label": "Title", "modes": ["generative", "table", "note", "song"],
		"tip": "The chapter's title. Read aloud first, by the voice that opens the chapter, and set at the head of the chapter in the Novel and Notebook. For a card show or a Proof note, the channel's name: on the title screen while the intro holds."},
	"byline": {"label": "Byline", "takes": true, "modes": ["generative", "table"],
		"tip": "A line under the title on the title screen while the intro holds (a show's, under the channel's name) - \"with Pen & Ink\", or \"%episode%\". Empty, a note's Author stands there, else the title alone."},
	"episode": {"label": "Episode", "modes": ["table"],
		"wait": "named with the episode",
		"tip": "What this video is called. A card show's or a Proof note's is the picked episode's - its writer names it as it plans the episode, an edit here is written into the episode, and it names the export; an episode needs one. A note read as it is written names its own here."},
	"hook": {"label": "Hook", "modes": ["table"],
		"wait": "written with the episode",
		"tip": "What this video says of itself on a short-video feed, in a line. A show's is the picked episode's - its writer writes it as it plans the episode, and an edit here is written into the episode. With none, the Episode stands for it."},
	"author": {"label": "Author", "modes": ["generative"],
		"tip": "Who wrote it. Printed on the cover in the Novel and Notebook."},
	"book": {"label": "Book", "modes": ["generative"],
		"tip": "The book this chapter belongs to. Printed on the cover in the Novel and Notebook."},
}

## What the document is called, where it is not a script: a card show's body is the brief its agents
## work from, written by hand, never read aloud. Its marks are its own ([ScriptMarks], "table"): what
## each does in a brief is the registry's `blurbs`.
const WORDING := {
	"table": {"window": "Brief",
		"edit_tip": "Open the show's brief in an editor, with every mark a brief understands listed beside it - the deck, other voices, notes to yourself - ready to insert at the cursor. The brief is what the show is, who reads it and by what rules, and every agent behind every episode is handed it.",
		"placeholder": "What is this show? Who reads it, how, and by what rules?",
		"speakers": "Voices in this brief"},
	"song": {"window": "Lyrics",
		"edit_tip": "Open the song's words in an editor, with every mark a song understands listed beside it - where a verse, a chorus or a bridge begins, a section sung again, how a word is sung, notes to yourself - ready to insert at the cursor.",
		"placeholder": "The song's words: a verse, a chorus, a verse...",
		"speakers": "Voices in these words"},
}

## How long typing must pause before the card's summary is recounted.
const SUMMARY_MS := 0.4

## Where the words come from (the file they are saved in, or none), built into the window's top bar.
var doc: DocSource
## The editor. The owning panel treats this as its text box.
var text_edit: CodeEdit

var _mode := "generative"
var _window: Window
var _name: Label
var _summary: Label
var _preview: Label
var _note: Label
var _palette: MarkPalette = null    # the Insert list beside the words
var _timer: Timer
var _field_edits := {}          # key -> LineEdit
var _field_rows := {}           # key -> [Label, LineEdit]: a row hidden outside its modes until shown
var _fields_grid: GridContainer
## Fields another part keeps, not the document: key -> {read: Callable, write: Callable} ([method hand_field]).
var _handed := {}
var _open_btn: Button
var _clear_btn: Button
var _save_btn: Button
var _in_note := false
## The card's own save mark (the editor window has another, on the same source).
var save_mark: SaveMark
var _mark_slot: Control
## The note's folder, where the words' conversation is kept: `func() -> String`, set by the panel ("" or unset: no note).
var refine_folder: Callable
## What the note is made of, its components' keys: `func() -> Array`, set by the panel.
var refine_parts: Callable
## The writer's tools beside the words' own: `func(text: TextTools) -> Object` (the note's things', [ThingsTools]), set by the
## panel; unset, the words' own alone.
var refine_tools: Callable
var _chat: TalkedOver = null
var _refine: TextRefine = null
## Find and replace over the editor (Ctrl+F, or its button in the foot).
var _find: FindBar
## The versions the words have had, under them.
var _versions: TextVersions
## The note's copies, on the card once it is bound to a note ([method bind_note]); null before.
var copies: CopiesList = null
## The note's own words, then a tab for each copy opened.
var _tabs: TabContainer
## The foot's find and Refine…, the note's own words', hidden on a copy's tab.
var _own_find: Button
var _own_refine: Button


func _wording(key: String, dflt: String) -> String:
	return String((WORDING.get(_mode, {}) as Dictionary).get(key, dflt))


## Build the card, the window and the [DocSource] inside it. [param section] and [param blocks]
## are DocSource's (the Settings section, the blocks under `ghost:` its panel owns); [param mode] picks which
## marks the palette offers and the highlighter colors ("generative", "table").
func setup(section: String, blocks: PackedStringArray, mode: String) -> void:
	_mode = mode
	add_theme_constant_override("separation", 4)

	var row := Controls.row(6)
	add_child(row)
	_name = Label.new()
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.add_theme_font_size_override("font_size", 14)
	row.add_child(_name)
	# the mark needs the source, which the window builds: its place is kept here
	_mark_slot = Control.new()
	_mark_slot.custom_minimum_size = Vector2(SaveMark.SIZE, SaveMark.SIZE)
	_mark_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_mark_slot)
	var save := Button.new()
	_save_btn = save
	save.text = "Save…"
	save.pressed.connect(func() -> void: doc.save_dialog())
	row.add_child(save)
	var open := Button.new()
	_open_btn = open
	open.text = "Open…"
	open.pressed.connect(func() -> void:
		if _in_note:
			doc.ask_open(open_as_note)
		else:
			doc.open())
	row.add_child(open)
	row.move_child(open, save.get_index())      # Open…, then Save…: the order every editor has
	var clear := Button.new()
	_clear_btn = clear
	clear.text = "Clear"
	clear.pressed.connect(func() -> void: doc.clear())
	row.add_child(clear)
	_summary = Label.new()
	_summary.add_theme_font_size_override("font_size", 12)
	_summary.modulate = Color(1, 1, 1, 0.65)
	add_child(_summary)
	_build_fields()
	_build_preview()
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_font_size_override("font_size", 11)
	_note.modulate = Color(1, 1, 1, 0.65)
	_note.visible = false
	add_child(_note)

	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = SUMMARY_MS
	_timer.timeout.connect(_refresh)
	add_child(_timer)

	_build_window(section, blocks)
	open.tooltip_text = DocSource.OPEN_TIP
	clear.tooltip_text = DocSource.CLEAR_TIP
	save.tooltip_text = DocSource.SAVE_TIP
	save_mark = doc.mark()
	_mark_slot.add_child(save_mark)
	doc.dialog_host = self
	doc.noted.connect(func(msg: String) -> void:
		_note.text = msg
		_note.visible = not msg.is_empty())
	doc.mode_changed.connect(func(_sync: bool) -> void: _refresh())
	doc.opened.connect(func(_path: String) -> void: _refresh())
	text_edit.text_changed.connect(_recount_soon)
	text_edit.text_set.connect(_recount_soon)
	_refresh()


## The card is a note's: the note is the file, so Clear (let go of this one) is not offered. A panel
## started without a note (`--table`, `--synth`) keeps it. Save... moves the note to the file chosen
## ([signal DocSource.moved]); Open... opens the file chosen as the note ([method open_as_note]).
func bind_note() -> void:
	_in_note = true
	_clear_btn.visible = false
	_open_btn.tooltip_text = DocSource.OPEN_NOTE_TIP
	_save_btn.tooltip_text = DocSource.SAVE_NOTE_TIP
	copies = CopiesList.new()
	copies.note_path = func() -> String: return doc.doc_path() if doc.is_sync() else ""
	copies.brief_own = func() -> bool: return _mode == "table"
	copies.edit = open_copy
	copies.say = func(line: String) -> void: doc.tell(line)
	copies.listed.connect(_copies_listed)
	doc.opened.connect(func(_path: String) -> void: copies.refresh())
	add_child(copies)


## The editor opened at copy [param key] of the note's ("" its own words), a tab made for it the first time.
func open_copy(key: String) -> void:
	if not _window.visible:
		open_editor()
	if key.is_empty():
		_tabs.current_tab = 0
		return
	var at := _tab_of(key)
	if at < 0:
		for c in copies.copies():
			if c.key == key:
				var ed := CopyEditor.new(doc.doc_path(), c)
				ed.name = key.get_file().get_basename()
				_tabs.add_child(ed)
				_tabs.set_tab_title(_tabs.get_tab_count() - 1, key.get_basename())
				_tabs.set_tab_tooltip(_tabs.get_tab_count() - 1, c.path)
				at = _tabs.get_tab_count() - 1
		if at < 0:
			return
	_tabs.tabs_visible = _tabs.get_tab_count() > 1
	_tabs.current_tab = at


func _tab_of(key: String) -> int:
	for i in range(1, _tabs.get_tab_count()):
		var ed := _tabs.get_tab_control(i) as CopyEditor
		if ed != null and ed.key == key:
			return i
	return -1


## The list read again: a tab whose copy is gone, renamed or now read otherwise is closed (its words are in its file).
func _copies_listed() -> void:
	var reads := {}
	for c in copies.copies():
		reads[c.key] = c.read
	for i in range(_tabs.get_tab_count() - 1, 0, -1):
		var ed := _tabs.get_tab_control(i) as CopyEditor
		if ed != null and String(reads.get(ed.key, "")) != ed.read:
			if _tabs.current_tab == i:
				_tabs.current_tab = 0
			ed.left()
			_tabs.remove_child(ed)
			ed.queue_free()
	_tabs.tabs_visible = _tabs.get_tab_count() > 1


func _tab_changed(at: int) -> void:
	_own_find.visible = at == 0
	_own_refine.visible = at == 0 and TalkedOver.offered()
	var ed := _tabs.get_tab_control(at) as CopyEditor
	if ed != null:
		ed.shown()
	else:
		text_edit.grab_focus()


## A note's Open...: [param path] becomes the note in this window, through the one way every note opens
## ([method main.open_file], reached through [Chrome]), so what it is follows from its own blocks and a
## file with none is a plain note. Nothing is written into it. What is waiting here is written into this
## note's own file first; the file already open is simply read again.
func open_as_note(path: String) -> void:
	if not doc.settle():
		return
	if path.simplify_path() == doc.doc_path().simplify_path():
		if doc.reload():
			doc.tell("Read %s again." % path.get_file())
		return
	var ch := Shell.of(self)
	var why := ch.open_file(path) if ch != null else "Nothing here can open another note."
	if not why.is_empty():
		doc.tell("⚠  " + why)


## The fields, as a two-column form under the summary: those of this panel's mode shown, the rest until
## something shows them ([method show_field]). An edit is committed on Enter or on leaving the box (each
## commit is a write to the file), and the box then shows what the source holds, so a refused write
## shows as a revert.
func _build_fields() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 2)
	add_child(grid)
	_fields_grid = grid
	grid.visible = false
	for k: Variant in FIELDS:
		var f: Dictionary = FIELDS[k]
		var l := Controls.label(String(f["label"]), 12)
		l.tooltip_text = tip_of(String(k))
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		grid.add_child(l)
		var e := LineEdit.new()
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.add_theme_font_size_override("font_size", 12)
		e.tooltip_text = l.tooltip_text
		e.placeholder_text = "none"
		var key := String(k)
		e.text_submitted.connect(func(_t: String) -> void:
			_commit_field(key)
			e.release_focus())
		e.focus_exited.connect(_commit_field.bind(key))
		grid.add_child(e)
		_field_edits[key] = e
		_field_rows[key] = [l, e]
		l.visible = (f["modes"] as Array).has(_mode)
		e.visible = l.visible
		grid.visible = grid.visible or l.visible


## Field [param key]'s tooltip: its `tip`, the macro it fills ([method Macros.fields]), and those it takes where it `takes` them.
static func tip_of(key: String) -> String:
	var f: Dictionary = FIELDS[key]
	var out := String(f["tip"])
	if Macros.fields().has(key):
		out += " It is %s in the Byline and in the Upload card's title and description." % Registry.label(Macros.ROWS, key)
	if bool(f.get("takes", false)):
		out += " It may carry %s, filled for each video." % Macros.listed()
	return out


## The words' first lines, a click from the editor: the body as it reads, its marks left out
## ([method Manuscript.preview_of]), a few lines of it; clicked, the editor opens. A
## note of words alone is written in its own card on the notes list ([NoteEditor]), the phone's every
## note too - this is the card of a note that is more than that.
func _build_preview() -> void:
	_preview = TextField.preview_label(open_editor)
	_preview.tooltip_text = String(_wording("edit_tip",
		"Open the text in an editor, with every mark this panel understands listed "
		+ "beside it - speakers, hesitations, pictures, pronunciations - ready to insert at the cursor."))
	add_child(_preview)


## The field [param key] is shown from now on, whatever the mode: something reads it (a YouTube card).
func show_field(key: String) -> void:
	for c: Variant in _field_rows.get(key, []):
		(c as Control).visible = true
	_fields_grid.visible = _fields_grid.visible or _field_rows.has(key)


## Is the field [param key] shown?
func shows_field(key: String) -> bool:
	return _field_rows.has(key) and ((_field_rows[key] as Array)[1] as Control).visible


## A field another part keeps, not the document (a show's Episode is its picked episode's): the box
## shows what [param read] returns (a String; null while there is nothing to name - the box empty, not
## editable, saying what it waits for), an edit goes to [param write] (the text; it returns "" once
## written, else why not, said on the card), and the row is shown. Looked at again whenever [param told] is raised.
func hand_field(key: String, read: Callable, write: Callable, told: Signal) -> void:
	_handed[key] = {"read": read, "write": write}
	show_field(key)
	_refresh_handed()
	if not told.is_connected(_refresh_handed):
		told.connect(_refresh_handed)


## What the field [param key] holds now: the part's that keeps it ([method hand_field]), else the
## document's line; "" for none.
func field_value(key: String) -> String:
	if _kept(key):
		var v: Variant = (_handed[key]["read"] as Callable).call()
		return str(v).strip_edges() if v != null else ""
	return doc.field(key).strip_edges() if doc != null else ""


## The note's name: its Title, else the name of the file it is kept in (as the notes list names it); ""
## for words kept in no file.
func title_or_name() -> String:
	var t := field_value("title")
	if t.is_empty() and doc != null and doc.is_sync():
		t = doc.doc_path().get_file().get_basename()
	return t


func _commit_field(key: String) -> void:
	var e: LineEdit = _field_edits[key]
	if _kept(key):
		var read: Variant = (_handed[key]["read"] as Callable).call()
		if read != null and e.text.strip_edges() != str(read).strip_edges():
			var why := str((_handed[key]["write"] as Callable).call(e.text))
			if not why.is_empty():
				doc.tell("⚠  " + why)
		var now: Variant = (_handed[key]["read"] as Callable).call()
		e.text = str(now) if now != null else ""
		return
	# A note named after its title is renamed with it ([method NoteStore.follows]): its name read before the
	# title changes, and the move told as Save...'s is ([method DocSource.rename_to])
	var follow := key == "title" and _in_note and doc.is_sync() and NoteStore.follows(doc.doc_path(), title_or_name())
	doc.set_field(key, e.text)
	e.text = doc.field(key)
	if follow and not e.text.strip_edges().is_empty():
		doc.rename_to(NoteStore.path_for(doc.doc_path(), e.text))


## Whether a part still keeps the field [param key]: one freed before this card (a panel taken down)
## keeps it no more, and the field is the document's again.
func _kept(key: String) -> bool:
	if not _handed.has(key):
		return false
	if (_handed[key]["read"] as Callable).is_valid() and (_handed[key]["write"] as Callable).is_valid():
		return true
	_handed.erase(key)
	return false


## The handed fields' boxes from what keeps them, unless one is being typed in.
func _refresh_handed() -> void:
	for k: Variant in _handed.keys():
		var e: LineEdit = _field_edits.get(k)
		if not _kept(k) or e == null or e.has_focus():
			continue
		var v: Variant = (_handed[k]["read"] as Callable).call()
		e.editable = v != null
		e.placeholder_text = "none" if v != null else String((FIELDS[k] as Dictionary).get("wait", "none"))
		var t := str(v) if v != null else ""
		if e.text != t:
			e.text = t


func _process(_dt: float) -> void:
	if _chat != null:
		_chat.poll()


func _recount_soon() -> void:
	if _timer.is_inside_tree():
		_timer.start()
	else:
		_refresh()


## The conversation about the words, bound to this card's editor: the one live in the note's folder, or read from it.
func chat() -> TalkedOver:
	if _chat == null:
		var folder := String(refine_folder.call()) if refine_folder.is_valid() else ""
		_chat = TalkedOver.at(TextRefine.folder_for(folder, "body"))
	_chat.read_text = _words
	_chat.apply = _splice_words
	_chat.about = about
	_chat.toolset = refine_tools
	return _chat


func _words() -> String:
	return text_edit.text


func _splice_words(at: int, gone: int, put: String) -> void:
	TextRefine.splice(text_edit, at, gone, put)


## What the writer is told it works on ([method TalkedOver.system_of]): what the words are for, the note's title, what it is
## made of, and the marks this card's palette offers.
func about() -> Dictionary:
	var brief := _mode == "table"
	return {"what": "the show's brief" if brief else "the note's words", "title": field_value("title"), "brief": brief,
		"script": not brief, "parts": TextRefine.parts_of(refine_parts.call() if refine_parts.is_valid() else []),
		"marks": TextRefine.marks_of(_mode)}


## Refine…: the conversation, docked into the editor's window ([RefineDock]).
func open_refine() -> void:
	_made_refine().open_beside(_window)


## The Refine button's toggle: the conversation opened in the editor's window, or folded away ([param button] pressed while open).
func toggle_refine(button: BaseButton = null) -> void:
	_made_refine().toggle(_window, button)


func _made_refine() -> TextRefine:
	if _refine == null or not is_instance_valid(_refine):
		_refine = TextRefine.new(chat(), _wording("window", "Copies"))
		add_child(_refine)
	return _refine


## A conversation already live for these words (the panel built again mid-turn) is taken up at once, so its turn goes on.
func _ready() -> void:
	if refine_folder.is_valid() and TalkedOver.live(TextRefine.folder_for(String(refine_folder.call()), "body")) != null:
		chat()


func _exit_tree() -> void:
	if _chat != null:
		_chat.let_go()


## Show the editor, centered and sized to the window it opens over.
func open_editor() -> void:
	_refresh()
	TextField.pop_up(_window, self, Vector2(0.82, 0.82))
	text_edit.grab_focus()
	_versions.look()


## The window's close, Done and Escape: the version stopped on is the note's words from now on, and each copy's its own.
func _leave() -> void:
	if not _versions.stop().is_empty():
		return
	for i in range(1, _tabs.get_tab_count()):
		var ed := _tabs.get_tab_control(i) as CopyEditor
		if ed != null:
			var why := ed.left()
			if not why.is_empty():
				_tabs.current_tab = i
				doc.tell("⚠  %s: %s" % [ed.key, why])
				return
	_window.hide()


## The words' versions from the history: the note's file without its frontmatter.
func _past() -> Array:
	if not doc.is_sync():
		return []
	var path := doc.doc_path()
	return await History.versions("notes/" + String(HistorySources.names_of(PackedStringArray([path]))[path]), _words(),
		func(raw: String) -> String: return FrontMatter.lf(String(FrontMatter.split(raw)["body"])))


func _build_window(section: String, blocks: PackedStringArray) -> void:
	_window = Window.new()
	_window.title = _wording("window", "Copies")
	_window.visible = false
	_window.transient = true
	_window.min_size = Vector2i(760, 440)
	_window.close_requested.connect(_leave)
	_window.focus_exited.connect(func() -> void: _versions.stop())
	_window.window_input.connect(func(e: InputEvent) -> void:
		if e is InputEventKey and (e as InputEventKey).pressed and (e as InputEventKey).keycode == KEY_ESCAPE \
			and not _find.visible and not _find.stand_in.visible:
			_leave())
	add_child(_window)

	var bg := PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window.add_child(bg)
	var margin := MarginContainer.new()
	for side: Variant in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	bg.add_child(margin)
	var col := Controls.column(8)
	margin.add_child(col)

	doc = preload("res://src/note/doc_source.gd").new()
	doc.setup(section, blocks)
	col.add_child(doc)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tabs_visible = false
	col.add_child(_tabs)
	var split := HSplitContainer.new()
	split.name = "Own"
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_child(split)
	_tabs.tab_changed.connect(_tab_changed)

	text_edit = CodeEdit.new()
	text_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_edit.custom_minimum_size = Vector2(420, 240)
	text_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text_edit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_edit.placeholder_text = String(_wording("placeholder", "Once upon a time..."))
	text_edit.highlight_current_line = true
	text_edit.caret_blink = true
	# Prose, not code: nothing may type a character the author did not.
	text_edit.auto_brace_completion_enabled = false
	text_edit.indent_automatic = false
	text_edit.code_completion_enabled = false
	text_edit.gutters_draw_line_numbers = false
	text_edit.add_theme_font_size_override("font_size", 16)
	text_edit.add_theme_constant_override("line_spacing", 6)
	text_edit.syntax_highlighter = ScriptHighlighter.new(_mode)
	_find = FindBar.new(text_edit)
	var stack := _find.stack()
	_versions = TextVersions.new(text_edit, stack, _find, _mode)
	_versions.list = _past
	_versions.keep = func() -> String: return "" if doc.settle() else "the note's file did not take the words"
	_versions.refused = func(why: String) -> void: doc.tell("⚠  " + why)
	_palette = MarkPalette.made(text_edit, _mode, _wording("speakers", "Speakers"))
	split.add_child(_versions.column())
	split.add_child(_palette)

	var foot := HBoxContainer.new()
	col.add_child(foot)
	var hint := Label.new()
	hint.text = ("Frontmatter is not shown here: the panel's settings are written into it on "
		+ "their own. The file takes your edits a moment after you stop typing - the mark "
		+ "beside its name turns while one waits and ticks when it is in.")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_theme_font_size_override("font_size", 11)
	hint.modulate = Color(1, 1, 1, 0.55)
	foot.add_child(hint)
	var refine := Button.new()
	refine.text = "Refine…"
	refine.visible = TalkedOver.offered()
	refine.tooltip_text = ("Talk the words over with a writer: say what to change, and it changes them here as you watch, knowing "
		+ "what they are for, what the note is made of and every mark listed beside them. Each change is a step Ctrl+Z takes back, "
		+ "and the conversation is kept with the note.")
	refine.toggle_mode = true
	refine.pressed.connect(func() -> void: toggle_refine(refine))
	_own_find = _find.button()
	foot.add_child(_own_find)
	foot.add_child(refine)
	_own_refine = refine
	var close := Button.new()
	close.text = "Done"
	close.pressed.connect(_leave)
	foot.add_child(close)


## Recount the card and refresh what depends on the text: the summary, the window title and
## the speakers already in the script (each a one-click cue).
func _refresh() -> void:
	if text_edit == null:
		return
	var text := text_edit.text
	var source := doc.doc_path().get_file() if doc.is_sync() \
		else "Unsaved %s" % _wording("window", "Copies").to_lower()
	_name.text = source
	_name.tooltip_text = ("Saved in " + doc.doc_path()) if doc.is_sync() else \
		"Kept by Ghost Notes alone, in no file. Save… writes it into one."
	_window.title = "%s - %s" % [_wording("window", "Copies"), source]
	_tabs.set_tab_title(0, source.get_basename() if doc.is_sync() else _wording("window", "Copies"))
	for k: Variant in _field_edits:
		var e: LineEdit = _field_edits[k]
		if not e.has_focus() and not _handed.has(k):
			e.text = doc.field(k)
	_refresh_handed()
	var spoken := Manuscript.unspoken(text)
	var parts := PackedStringArray([_count(Manuscript._rx("\\S+").search_all(spoken).size(), "word")])
	if _mode in ["generative", "table"]:
		var names := Manuscript.speakers(text)
		parts.append(_count(names.size(), "voice"))
		var pics := Manuscript.images(text).size()
		if pics > 0:
			parts.append(_count(pics, "picture"))
		if _palette != null:
			_palette.take_text(text)
	_summary.text = " · ".join(parts)
	TextField.show_words(_preview, NoteStore.plain_of(text), _wording("placeholder", "Take a note…"))


static func _count(n: int, noun: String) -> String:
	var digits := str(n)
	var out := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	return "%s %s%s" % [out, noun, "" if n == 1 else "s"]

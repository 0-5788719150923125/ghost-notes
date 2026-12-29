extends VBoxContainer
class_name DocSource

## DocSource - where a reading's words come from: the editor alone, or the file they are saved in.
##
## A script can be saved in a file, a standing state: Open reads a document and stays with it, Save… writes the script
## into a file the author chooses and stays with that, Clear detaches and empties the editor. Both end up as text in
## the same [TextEdit] (the [ScriptWriter]'s editor); text saved nowhere is the panel's own, persisted in Settings.
## (The code calls the standing state "sync".)
##
## Save… always asks where, and [signal moved] says the script left one file for another; the panel hands that to
## main, which makes the new file the note ([method main.note_moved]). A [SaveMark] beside the button shows
## [method save_state].
##
## The editor shows the body only. An edit is saved on the same quiet period as a dial, through [method
## FrontMatter.write_body], which refuses if the file changed on disk since ghost last read it; that conflict is the
## author's to resolve (keep ghost's text, or take the file's), never a silent winner.
##
## The file is read at every speak and export ([method pull]), never per keystroke or on a timer (a re-read
## mid-reading is when the file is most likely half-written), so the author can keep working in their own editor. A
## Play first writes any change still waiting, so what it reads back already holds it.
##
## Frontmatter is never spoken ([FrontMatter] cuts it off before the synthesizer); ghost keeps its own key in there.
## One block per component, not per panel: `voice:`, `picture:`, `illustrations:`, `look:`,
## `bookends:`, `cards:`, `youtube:` are siblings under `ghost:`, a panel reads and writes the ones it has cards for
## ([method setup]'s [code]blocks[/code]), and a block no open panel owns is carried through untouched.
##
## Saving is automatic and checked: [method FrontMatter.write_block] re-reads from disk, replaces one key textually,
## refuses if the body or any other key would change, and renames a verified temp file over the original. It is
## refused wherever [Settings] is read-only (a render, the offline analyzer, a test probe), which boot the app against
## the author's settings; flushing on Play is not, because pressing Play is a person.
##
## The panel supplies [member capture] (the settings to store) and [member apply] (takes the ones a document carried).

const FrontMatter_ := preload("res://src/core/front_matter.gd")

## How long the settings must stop moving before the document is written, in ms. Longer than [constant
## Settings.DEBOUNCE_MS]: the author's manuscript may be open in their editor.
const AUTOSAVE_MS := QuietSave.QUIET_MS
## How long after a file was written its time alone is taken to say it has not changed (seconds, [method _field_source]).
const FIELD_SETTLED := 2
## How often the snapshot is taken (comparing it is cheap, but not per-frame cheap).
const POLL_MS := 250
## ...and how often once nothing has changed for [constant CALM_MS], where a look takes [constant LONG_LOOK_MS] or more: a note of
## many things is written out whole at each, on the thread that shows the picture.
const CALM_POLL_MS := 1000
const CALM_MS := 3000
const LONG_LOOK_MS := 3
## Clear's tooltip; the button is on the [ScriptWriter] card.
const CLEAR_TIP := ("Start an empty body that is saved nowhere, and forget the file it was "
	+ "saved in. The file itself is left exactly as it is. Text that was saved nowhere "
	+ "can be brought back with Ctrl+Z in the editor.")
## Open…'s tooltip; the button is on the [ScriptWriter] card.
const OPEN_TIP := ("Open a Markdown file and stay with it: it is read fresh at every Play, "
	+ "and edits made here are saved into it. Edit it in your own editor too if you like. "
	+ "Its YAML frontmatter is never shown or spoken - the panel keeps the voice there.")
## Open…'s tooltip in a note, where the file opened is a note of its own.
const OPEN_NOTE_TIP := ("Open a Markdown file from disk as the note: its text and its settings, "
	+ "read from the file and saved back into it as you change them. Nothing is written into "
	+ "it by opening it. The note open now is saved first and stays in the list as it is.")
## Save…'s tooltip; the button is on the [ScriptWriter] card.
const SAVE_TIP := ("Choose the file this is saved in. It is written there now - the text, and "
	+ "this panel's settings in its frontmatter - and from then on every change made here is "
	+ "saved into that file a moment after you stop. The mark beside the name turns while a "
	+ "change is waiting and ticks once it is in the file.")
## Save…'s tooltip in a note, where the note itself goes to the file chosen.
const SAVE_NOTE_TIP := ("Choose the file this note is saved in. The whole note is written there "
	+ "now and that file is the note from then on: it is what the list opens, what every Play "
	+ "reads and where every change made here is saved. A note Ghost Notes was keeping in its "
	+ "own folder goes to the trash once the new file is written; a file of yours is left as it "
	+ "is. The mark beside the name turns while a change is waiting and ticks once it is in the "
	+ "file.")

## A document was opened and its voice (if it had one) applied.
signal opened(path: String)
## A status line was shown (or cleared, with ""). The panel's script card mirrors it, so a failed save is visible with
## the editor window closed.
signal noted(msg: String)
## The script was saved in a file, or detached from one.
signal mode_changed(sync: bool)
## Save… put the script in another file: [param from] is the file it was in until now ("" when none), left as it
## was. A panel showing a note hands this on, so the note is the new file.
signal moved(from: String, to: String)
## A change made here reached the file - the text, the panel's settings or a field. Raised only
## after the write was verified, so a [SaveMark] ticking is the file holding what is on screen.
signal written
## [method save_state] changed: the [SaveMark] follows it.
signal save_changed

## The panel's settings, as they are right now -> `{block: Dictionary}`, one entry per block
## this source owns ([member _blocks]), stored under `ghost:` as siblings. Set by the owner; a
## source without it simply cannot save a voice.
var capture: Callable
## The other direction: the document's blocks this source owns, `{block: Dictionary}` - only
## those it carries, so a block missing from the file is missing here - to the panel. Called on
## open, on Reload and at every Play.
var apply: Callable

var _section := "generative"     # the [Settings] section this source's draft and path live in
## The blocks under the document's `ghost:` key this source reads and writes - its panel's cards.
var _blocks := PackedStringArray(["voice"])
## Where the file dialogs are added (a dialog parented inside the editor's Window cannot show with that window
## closed).
var dialog_host: Node = null

## An unsynced editor's first draft, used only before this section has stored any text.
## A stored empty string means the author deliberately cleared it and stays empty.
var default_text := ""

var _text: TextEdit              # the panel's box, driven by this widget in sync mode
var _sync := false               # synced to _path
var _fields := {}                # top-level frontmatter fields (title...) of an UNSYNCED script
var _name: Label
var _status: Label
var _conflict_row: HBoxContainer
var _path := ""
var _body := ""                  # the body as last read from or written to _path (LF)
var _dialog: Window = null       # the one dialog open at a time (file or confirmation)
var _syncing := false            # a programmatic write to the box must not mark it edited
var _imported := ""              # the document whose settings the panel took last ([method _import])
var _took := false               # the document's own settings were taken in: NO SETTING IS WRITTEN BEFORE THEY ARE
# The file as last read for its fields ([method _field_source]): what it was (its path, when it was written), its bytes
# and text, and each field found in it.
var _field_at: Array = []
var _field_sure := false         # ...read, or compared, since the file's time could no longer hide a second write
var _field_bytes := PackedByteArray()
var _field_text := ""
var _field_memo := {}
# Autosave: `_seen` is the last settings snapshot observed, `_saved` the last one written to the document, and
# `_settled_ms` when `_seen` stopped changing. A quiet period is "unchanged since", which a dirty bit cannot express.
var _seen := ""
var _saved := ""
# ...and our blocks as the file itself had them when last read or written, read whole as the file is ([method Defaults.fill]):
# what tells a key the file lost (taken out by a hand, a voice renamed) from one it never had (a default, a newer key), which
# [method merge3] keeps.
var _filed := ""
var _settled_ms := 0
var _look_ms := 0      # how long the last look at the settings took (ms)
var _polled_ms := 0
var _autosave_note := "":        # last failure said, so a retry does not repeat it
	set(v):
		_autosave_note = v
		_state_moved()
# The body's autosave: the same quiet period keyed on the editor's version counter.
var _body_seen_v := -1
var _body_settled_ms := 0
var _body_failed_v := -1         # a write refused at this version is not retried until an edit
var _conflict := false:          # the file moved under an unsaved edit; the author decides
	set(v):
		_conflict = v
		_state_moved()
var _body_fault := "":           # why the text's last write was refused, "" once one lands
	set(v):
		_body_fault = v
		_state_moved()
var _waiting := false:           # a change made here is not in the file yet (the poll's finding)
	set(v):
		_waiting = v
		_state_moved()
var _said_state := ""            # the save state last announced ([signal save_changed])
var _written_clock := ""         # when the last write landed, as the wall clock says it
## Lets a test that tests the autosave run it in a probe. Separate from [method Settings.allow_writes_for_test],
## which would also let the test write the author's real config.
var _autosave_for_test := false


## Build the widget and restore the last source. Call before [method bind_text].
##
## [param section] is the [Settings] section the owner already uses (its draft and the remembered document path go
## there); [param blocks] are the keys under the document's `ghost:` it reads and writes, one per component its panel
## has a card for. Two panels that share a block share it in the document.
func setup(section: String, blocks: PackedStringArray) -> void:
	_section = section
	_blocks = blocks
	add_theme_constant_override("separation", 4)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	add_child(row)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 13)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_name)
	# the mark first, beside the name it speaks for (the label takes the rest of the row)
	var sm := mark()
	row.add_child(sm)
	row.move_child(sm, 0)

	_conflict_row = HBoxContainer.new()
	_conflict_row.add_theme_constant_override("separation", 4)
	_conflict_row.visible = false
	add_child(_conflict_row)
	var cl := Label.new()
	cl.text = "Changed on disk and here:"
	cl.add_theme_font_size_override("font_size", 12)
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_conflict_row.add_child(cl)
	_conflict_row.add_child(_tool("Keep mine", "Write the text in the editor over the file.",
		func() -> void: _write_body(true)))
	_conflict_row.add_child(_tool("Take the file's", "Throw away the edits made here and show "
		+ "the file as it is on disk.", func() -> void: reload()))

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 11)
	_status.modulate = Color(1, 1, 1, 0.65)
	_status.visible = false
	add_child(_status)

	_path = str(Settings.read(_section, "doc_path", ""))
	_sync = bool(Settings.read(_section, "sync", false)) and not _path.is_empty()
	var f: Variant = Settings.read(_section, "fields", {})
	_fields = (f as Dictionary).duplicate() if f is Dictionary else {}
	_refresh_row()


## Hand the widget the panel's text box. It owns what is in it from here on: a synced body is shown in it, and
## unsynced text is the panel's persisted draft. Separate from [method setup] so the widget can be built above the
## box it drives.
##
## In sync mode the document is the source of truth from the first frame, body and voice both: otherwise the panel
## would come up holding the last document's voice and write it over this one's. For a file the author owns, the
## file wins.
func bind_text(te: TextEdit) -> void:
	_text = te
	_body_seen_v = te.get_version()
	if is_sync():
		# The body and the voice - `reload` seeds the autosave's snapshot, so opening a document is not followed by
		# writing it. A file that has gone shows nothing and says so; Clear or Open moves on from it.
		reload()
	else:
		_show(str(Settings.read(_section, "text", "")) if Settings.has(_section, "text") else default_text)
	_apply_editable()


## True while this widget is writing the text box, so the panel's `text_changed` handler can tell a document being
## shown from the author typing.
func is_quiet() -> bool:
	return _syncing


## True when the reading comes from a file.
func is_sync() -> bool:
	return _sync and not _path.is_empty()


## A top-level frontmatter field (`title:`, `author:`, `book:`): the document's own metadata rather than ghost's
## block. Synced, it is read from the file as it is now (textually, one line, so a head MiniYaml refuses still yields
## it); unsynced, it is what the panel set, else the script's own frontmatter.
func field(key: String) -> String:
	if is_sync():
		if not FileAccess.file_exists(_path):
			return ""
		var text := _field_source()
		if not _field_memo.has(key):
			_field_memo[key] = FrontMatter.field_of(text, key)
		return _field_memo[key]
	var v := str(_fields.get(key, ""))
	if v.is_empty() and _text != null:
		v = FrontMatter.field_of(_text.text, key)
	return v


## The file's text for its fields, read again only where the file has changed: a card asks for every name on it
## twice a second ([method field]), and reading a long note and finding a line in it is a millisecond an ask. The
## file's time says it has changed; a time is whole seconds, so what was read of a file written in the last few is
## compared byte for byte until it has been once more after they passed, which two writes in one second cannot get past.
func _field_source() -> String:
	var written := FileAccess.get_modified_time(_path)
	var at := [_path, written]
	if at == _field_at and _field_sure:
		return _field_text
	var bytes := FileAccess.get_file_as_bytes(_path)
	if at != _field_at or bytes != _field_bytes:
		_field_at = at
		_field_bytes = bytes
		_field_text = FileAccess.get_file_as_string(_path)
		_field_memo = {}
	_field_sure = int(Time.get_unix_time_from_system()) - written > FIELD_SETTLED
	return _field_text


## Set a field. Synced, it is written into the file at once by the same checked line surgery as the voice, and
## removed when emptied; unsynced, it is kept with the script and goes into the file at Save…. Not refused in a
## read-only process (a person's edit).
func set_field(key: String, value: String) -> bool:
	value = value.strip_edges()
	if field(key) == value:
		return true
	if not is_sync():
		if value.is_empty():
			_fields.erase(key)
		else:
			_fields[key] = value
		Settings.write(_section, "fields", _fields.duplicate())
		return true
	var err := FrontMatter_.write_block(_path, value if not value.is_empty() else null, key)
	if not err.is_empty():
		_note("⚠  " + err)
		return false
	_wrote()
	return true


## The document's frontmatter as written, without its fences ("" for none): the file's as it is now when synced (the
## words read for the voice have none of it), else the box's own.
func head() -> String:
	if is_sync():
		if not FileAccess.file_exists(_path):
			return ""
		return String(FrontMatter_.split(FileAccess.get_file_as_string(_path)).head)
	return String(FrontMatter_.split(_text.text).head) if _text != null else ""


## The document's path, or "" when the script is synced to nothing.
func doc_path() -> String:
	return _path if is_sync() else ""


## What to persist as the panel's text: the script when synced to nothing, and nothing when synced (the file is where
## it lives).
func draft() -> String:
	if is_sync() or _text == null:
		return ""
	return _text.text


## The words in the box as they stand - nothing read, flushed or applied - for a question asked often, as a row's
## state is.
func shown() -> String:
	return _text.text if _text != null else ""


## The body as last read from the file or written to it (the box's words when synced to nothing) - nothing read, flushed or
## applied: what a card asks of the words, never [method pull].
func held_body() -> String:
	return _body if is_sync() else shown()


## The real-time read: the document as it is on disk at this instant, words and voice. Every Play and every export
## starts here. A setting not yet written is written first (otherwise the older file value would overwrite a dial
## just moved), and so is an edit made in ghost; if that cannot be (the file changed outside ghost as well), the
## reading is the text on screen and the file is left for the author to reconcile.
##
## Synced to nothing, it is just the box. A read that fails keeps the last body rather than falling silent.
func pull() -> String:
	if not is_sync():
		return _text.text if _text != null else ""
	_flush()
	_flush_body()
	var raw: Variant = _read_raw()
	if raw == null:
		return _text.text if _unsaved() else _body
	if _unsaved():
		_take(String(raw))
		return _text.text
	_body = FrontMatter_.lf(String(FrontMatter_.split(String(raw)).body))
	_show(_body)
	_take(String(raw))
	return _body


## The document's settings taken ([method _import]), unless it is the document taken last and the panel stands as that
## left it: a reading started again part way reads the same file, and handing every card its block again is an eighth
## of a second of the app's thread.
func _take(raw: String) -> void:
	if raw == _imported and (not capture.is_valid() or _snapshot() == _saved):
		return
	_import(raw, true)


## The editor holds words the file does not.
func _unsaved() -> bool:
	return is_sync() and _text != null and _text.text != _body


## Write the editor's body now if it is ahead of the file. Refused where the autosave is.
func _flush_body() -> void:
	if not _unsaved() or (Settings.is_read_only() and not _autosave_for_test):
		return
	_write_body(false)


## The body write. [param force] is "Keep mine": the file's current body becomes the expected one, so the editor's
## text replaces it - asked for by a person, never automatic.
func _write_body(force: bool) -> bool:
	if _text == null or _path.is_empty():
		return false
	var expected := _body
	if force:
		var raw: Variant = _read_raw()
		if raw == null:
			return false
		expected = FrontMatter_.lf(String(FrontMatter_.split(String(raw)).body))
	var mine := _text.text
	var err := FrontMatter_.write_body(_path, mine, expected)
	if err.is_empty():
		_body = mine
		_body_failed_v = -1
		if _conflict or not _body_fault.is_empty():
			_conflict = false
			_conflict_row.visible = false
			_note("✓  %s saved." % _path.get_file())
		_body_fault = ""
		_wrote()
		return true
	_body_failed_v = _text.get_version()
	_body_fault = err
	if err.begins_with(FrontMatter_.CONFLICT):
		_conflict = true
		_conflict_row.visible = true
		_note("⚠  %s was changed outside Ghost Notes while you were editing it here. Nothing is "
			% _path.get_file() + "saved until you choose which to keep.")
	else:
		_note("⚠  " + err)
	return false


## Write the panel's settings now if they differ from what was last written - the autosave's
## own write, without its quiet period. Refused where the autosave is (a render, a probe), and until the document's own
## settings were taken in ([method _import]): a panel asked for its words while its note is still opening holds its cards'
## defaults, and a document that would not parse is left as its author wrote it.
func _flush() -> void:
	if not capture.is_valid() or not _took or (Settings.is_read_only() and not _autosave_for_test):
		return
	var snap := _snapshot()
	if snap.is_empty() or snap == _saved:
		return
	var err := _write_reconciled()
	_autosave_note = err
	if not err.is_empty():
		_note("⚠  " + err)


## What waits here, written now: before another process reads the file.
func write_now() -> void:
	if is_sync():
		_flush()
		_flush_body()


## The same document under the name another process gave it.
func follow_to(path: String) -> void:
	_path = path
	Settings.write(_section, "doc_path", path)
	_refresh_row()


## Re-read the document and take its voice: what picking a document does, and what boot does in sync mode. Returns
## false when the file could not be read.
func reload() -> bool:
	if not is_sync():
		_note("Nothing to re-read - the reading is coming from the box.")
		return false
	var raw: Variant = _read_raw()
	if raw == null:
		return false
	_show_body(String(raw))
	_import(String(raw))
	return true


# The words of the document as read ([param raw]), in the editor.
func _show_body(raw: String) -> void:
	_body = FrontMatter_.lf(String(FrontMatter_.split(raw).body))
	_conflict = false
	_conflict_row.visible = false
	_body_failed_v = -1
	_body_fault = ""
	_show(_body)


## [method bind_text] in two halves, for a panel that takes its blocks over several frames: the document's words in [param te],
## and `(raw)` to hand [method take_in] once its blocks are taken ([method blocks_in]). "" where there is no document to read:
## that panel binds its box the one way. No setting is written between the halves.
func show_words(te: TextEdit) -> String:
	var raw: Variant = _read_raw() if is_sync() else null
	if raw == null:
		return ""
	_text = te
	_show_body(String(raw))
	_body_seen_v = te.get_version()
	_apply_editable()
	return String(raw)


## The blocks of document [param raw] that its panel keeps, as [member apply] is handed them; {} where it cannot be parsed.
func blocks_in(raw: String) -> Dictionary:
	var res := FrontMatter_.read_block(raw)
	return _dict_blocks(_own(res.data as Dictionary)) if res.ok else {}


## ...the second half: [param raw]'s settings taken in, written from here on.
func take_in(raw: String) -> void:
	_import(raw)


## Write the panel's settings into the document's frontmatter, now. For gates; the panel relies on the autosave and on
## the flush in [method pull]. A refusal is reported rather than swallowed (see [method FrontMatter.write_block]).
func save() -> bool:
	if not is_sync():
		_note("Open a document first - there is nowhere to save a voice to.")
		return false
	if not capture.is_valid():
		_note("This panel cannot save a voice.")
		return false
	if not (capture.call() is Dictionary):
		_note("This panel cannot save a voice.")
		return false
	# Read-modify-write of our blocks: whatever else the document keeps under `ghost:` is carried through untouched.
	var merged := _merged_ghost()
	var err := FrontMatter_.write_block(_path, merged)
	if not err.is_empty():
		_autosave_note = err
		_note("⚠  " + err)
		return false
	# The autosave must not now write the same thing again a moment later.
	_seen = _snapshot()
	_saved = _seen
	_filed = JSON.stringify(_own(Defaults.filled(merged)))
	_autosave_note = ""
	_wrote()
	_note("✓  Voice saved into %s" % _path.get_file())
	return true


## The autosave, polled rather than wired to each control: wired would need a call site per control, and the panel's
## value dials (pace, pause, dynamics, arc, effort, echo, room, resonance, presence, ambience) do not mark it dirty.
## Polling a snapshot cannot be forgotten by a control added later (the argument [method Settings.bind] is built on).
## It is a quiet period, not a debounce from the first change: a slider dragged for ten seconds is one write.
func _process(_delta: float) -> void:
	if not is_sync():
		return
	var now := Time.get_ticks_msec()
	var calm := _look_ms >= LONG_LOOK_MS and now - _settled_ms >= CALM_MS
	if now - _polled_ms < (CALM_POLL_MS if calm else POLL_MS):
		return
	_polled_ms = now
	# An export render, the offline analyzer and a test probe boot the whole app against the author's settings and
	# would find their own document open. (Its mark still says a change is waiting.)
	if Settings.is_read_only() and not _autosave_for_test:
		_take_stock(_snapshot())
		return
	_poll_body(now)
	var from := Time.get_ticks_usec()
	var snap := _snapshot()
	_look_ms = (Time.get_ticks_usec() - from) / 1000
	_take_stock(snap)
	if not capture.is_valid() or not _took:
		return
	if snap != _seen:
		_seen = snap
		_settled_ms = now
		return
	if snap == _saved or now - _settled_ms < AUTOSAVE_MS:
		return
	var err := _write_reconciled()
	if err.is_empty():
		_autosave_note = ""
		return
	# A failure is loud: the value of the verify is knowing when it refused.
	if err != _autosave_note:
		_autosave_note = err
		_note("⚠  " + err)


## What the [SaveMark] turns on: the text, or the settings ([param snap]), are ahead of the file.
func _take_stock(snap: String) -> void:
	_waiting = (_unsaved() and not _conflict and _body_fault.is_empty()) \
		or (capture.is_valid() and snap != _saved)


## The body's half of the autosave: written once the editor's version has held still for
## [constant AUTOSAVE_MS]. A conflict or a refused write waits for the next edit (or a choice).
func _poll_body(now: int) -> void:
	if _text == null:
		return
	var v := _text.get_version()
	if v != _body_seen_v:
		_body_seen_v = v
		_body_settled_ms = now
		return
	if _conflict or v == _body_failed_v or now - _body_settled_ms < AUTOSAVE_MS:
		return
	if _unsaved():
		_write_body(false)


## See [member _autosave_for_test]. Nothing but a test may call this.
func allow_autosave_for_test() -> void:
	_autosave_for_test = true


## Write the panel into the document without undoing an edit made outside ghost. The panel writes its whole block on
## any change while the document is only re-read at Play, so a value the author reverted in their own editor would be
## written back from the panel's memory. When the block on disk is no longer what ghost last read or wrote ([member _filed]),
## this is a three-way merge: the file's version plus only what changed in the panel since; the panel is then shown
## the result. A file as ghost left it is no outside edit, whatever the cards made of it since (a block a card reshaped as it
## took it): the panel is written.
##
## Marked saved before the write, not after: a write that fails for a standing reason (read-only file, missing
## directory) must not be retried four times a second. The next real change moves the snapshot and tries again.
##
## The merge runs over our blocks as one dictionary, `{voice: ..., look: ...}`: a block the file lost is not an edit
## (it is written back), and a block another panel owns never enters it.
func _write_reconciled() -> String:
	var raw: Variant = _read_raw()
	var ghost := {}
	if raw != null:
		var res := FrontMatter_.read_block(String(raw))
		if res.data is Dictionary:
			ghost = (res.data as Dictionary).duplicate(true)
	var mine: Variant = capture.call()
	var theirs := _own(ghost)
	var base: Variant = JSON.parse_string(_saved) if not _saved.is_empty() else null
	var filed: Variant = JSON.parse_string(_filed) if not _filed.is_empty() else null
	var edited := not same_value(theirs, filed) if filed is Dictionary else not same_value(theirs, base)
	if mine is Dictionary and base is Dictionary and edited:
		var merged: Variant = merge3(base, mine, theirs, filed)
		if apply.is_valid() and not same_value(merged, mine):
			apply.call(_dict_blocks(merged as Dictionary))
			mine = capture.call()
			_note("%s was edited outside Ghost Notes - kept those edits." % _path.get_file())
	_seen = _snapshot()
	_saved = _seen
	_lay_over(ghost, mine)
	var err := FrontMatter_.write_block(_path, ghost)
	if err.is_empty():
		_filed = JSON.stringify(_own(Defaults.filled(ghost)))
		_wrote()
	return err


## A change made here is in the file, verified ([signal written]).
func _wrote() -> void:
	_written_clock = Time.get_time_string_from_system()
	written.emit()


## A [SaveMark] for this source, following its writes, its state, its mode and the file it opens.
func mark() -> SaveMark:
	var m: SaveMark = preload("res://src/note/save_mark.gd").new(save_state, save_tip, written, save_changed)
	mode_changed.connect(func(_sync: bool) -> void: m.refresh())
	opened.connect(func(_path: String) -> void: m.refresh())
	return m


## Where the script stands with its file, for the [SaveMark]: "none" (saved nowhere), "pending" (a change is waiting
## for its quiet period), "failed" (a write was refused, or the file changed under an edit and the author has not
## chosen) or "saved" (the file holds what is on screen). The waiting is the autosave poll's finding, a quarter second
## old at most.
func save_state() -> String:
	if not is_sync():
		return "none"
	if _conflict or not _body_fault.is_empty() or not _autosave_note.is_empty():
		return "failed"
	return "pending" if _waiting else "saved"


func _state_moved() -> void:
	var now := save_state()
	if now != _said_state:
		_said_state = now
		save_changed.emit()


## [method save_state] in a sentence, with the file's whole path: the [SaveMark]'s tooltip.
func save_tip() -> String:
	match save_state():
		"none":
			return "Saved nowhere yet: Ghost Notes keeps this itself, in no file. Save… writes it into one."
		"pending":
			return "Saving into %s a moment after you stop." % _path
		"failed":
			if _conflict:
				return ("%s was changed outside Ghost Notes while it was being edited here. Nothing "
					% _path + "is saved until you choose which to keep (Edit).")
			return "Not saved into %s: %s" % [_path, _body_fault if not _body_fault.is_empty() else _autosave_note]
	if _written_clock.is_empty():
		return "Saved in %s. Nothing has been changed here since it was read." % _path
	return "Saved in %s - last written at %s." % [_path, _written_clock]


## The blocks of [param ghost] this source owns, whatever their shape, by key.
func _own(ghost: Dictionary) -> Dictionary:
	var out := {}
	for k in _blocks:
		if ghost.has(k):
			out[k] = ghost[k]
	return out


## Only the blocks that are dictionaries - what [member apply] is handed. A block written by hand as something else is
## the author's to fix.
func _dict_blocks(blocks: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in blocks:
		if blocks[k] is Dictionary:
			out[k] = blocks[k]
	return out


## Our captured blocks into [param ghost], in place: each block we own replaced, every other
## key left where and as it was. A new block goes at the end.
func _lay_over(ghost: Dictionary, mine: Variant) -> void:
	if not (mine is Dictionary):
		return
	for k: Variant in mine:
		if k in _blocks:
			ghost[k] = mine[k]


## `theirs` with every value `mine` changed from `base` laid over it, key by key down through nested blocks. A value
## only one side changed survives; where both changed the same value, the panel (the more recent hand) wins. A key the
## panel did not touch that is gone from the file was taken out of it where [param filed] (the file as last read or
## written) had it - a voice renamed or removed by hand - and stays out; one the file never had (a default the panel
## fills in, a newer key) is kept.
static func merge3(base: Variant, mine: Variant, theirs: Variant, filed: Variant = null) -> Variant:
	if not (mine is Dictionary and theirs is Dictionary):
		return mine if not same_value(mine, base) else theirs
	var out := (theirs as Dictionary).duplicate(true)
	var b: Dictionary = base if base is Dictionary else {}
	var f: Dictionary = filed if filed is Dictionary else {}
	for k: Variant in mine:
		if not b.has(k):
			if not out.has(k):
				out[k] = mine[k]           # new in the panel, unknown to the file
			continue
		if same_value(mine[k], b[k]):
			if not out.has(k) and not f.has(k):
				out[k] = mine[k]           # absent from a file that never had it is not an edit (a newer key)
			continue                       # the panel did not touch it: the file's stands, or its taking out
		out[k] = merge3(b[k], mine[k], out.get(k, null), f.get(k, null))
	return out


## Equal as settings: numbers by value whatever their type (YAML reads 3, JSON gives 3.0), and to the precision a dial
## is shown at.
static func same_value(a: Variant, b: Variant) -> bool:
	var num := [TYPE_INT, TYPE_FLOAT]
	if typeof(a) in num and typeof(b) in num:
		return absf(float(a) - float(b)) < 0.0005
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for k: Variant in a:
			if not (b as Dictionary).has(k) or not same_value(a[k], b[k]):
				return false
		return true
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for i in (a as Array).size():
			if not same_value(a[i], b[i]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b


## The panel's settings as a stable string, for comparing one frame to the next.
func _snapshot() -> String:
	if not capture.is_valid():
		return ""          # a source with no settings to keep (a plain note): only its words sync
	var block: Variant = capture.call()
	return JSON.stringify(block) if block is Dictionary else ""


## Our blocks merged onto whatever the document already says, so a block another panel owns and any key a later build
## adds is carried through a save.
func _merged_ghost() -> Dictionary:
	var raw: Variant = _read_raw()
	var ghost := {}
	if raw != null:
		var res := FrontMatter_.read_block(String(raw))
		if res.data is Dictionary:
			ghost = (res.data as Dictionary).duplicate(true)
	_lay_over(ghost, capture.call())
	return ghost


# --- internals ----------------------------------------------------------------


func _tool(label: String, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.tooltip_text = tip
	b.pressed.connect(action)
	return b


## Before the editor stops showing the document: write what it holds, and refuse to move if that cannot be done (the
## edits would be replaced by the draft and lost).
func _leave_document() -> bool:
	if _text == null or _path.is_empty() or _text.text == _body:
		return true
	if _write_body(false):
		return true
	_note("⚠  Edits to %s could not be written - settle that first."
		% _path.get_file())
	return false


func _apply_editable() -> void:
	if _text == null:
		return
	# Editable in both: in sync mode an edit is written back into the file's body (see
	# [method _write_body]), so it no longer has to be made in another editor.
	_text.editable = true
	_text.placeholder_text = "Once upon a time..." if not is_sync() \
		else "This document has no text yet."


func _refresh_row() -> void:
	if is_sync():
		_name.text = "Saved in %s" % _path.get_file()
		_name.tooltip_text = _path
	else:
		_name.text = "Saved nowhere yet"
		_name.tooltip_text = ("Ghost Notes keeps this itself, in no file. Save…, on the panel's "
			+ "card, writes it into one.")


func _show(body: String) -> void:
	if _text == null:
		return
	if _text.text == body:
		return
	_syncing = true
	# The caret and the scroll, kept: a re-read at every Play would otherwise throw the reader back to the top.
	body = FrontMatter_.lf(body)
	var col := _text.get_caret_column()
	var line := _text.get_caret_line()
	var scroll := _text.scroll_vertical
	_text.text = body
	_text.set_caret_line(mini(line, maxi(0, _text.get_line_count() - 1)))
	_text.set_caret_column(col)
	_text.scroll_vertical = scroll
	# A body shown is not an edit: the autosave starts counting from here.
	_body_seen_v = _text.get_version()
	_syncing = false


## The whole file, or null with the reason on screen.
func _read_raw() -> Variant:
	if _path.is_empty():
		_note("No document is open.")
		return null
	if not FileAccess.file_exists(_path):
		_note("⚠  %s is not there any more." % _path.get_file())
		return null
	var fh := FileAccess.open(_path, FileAccess.READ)
	if fh == null:
		_note("⚠  Could not read %s (error %d)." % [_path.get_file(), FileAccess.get_open_error()])
		return null
	var raw := fh.get_as_text()
	fh.close()
	return raw


## Take the voice out of a document and hand it to the panel.
func _import(raw: String, quiet := false) -> void:
	_imported = raw
	var res := FrontMatter_.read_block(raw)
	if not res.ok:
		_note("Read %s. Its frontmatter could not be parsed (%s), so the voice is unchanged."
			% [_path.get_file(), String(res.error)])
		return
	var ghost := res.data as Dictionary
	_filed = JSON.stringify(_own(ghost))
	var mine := _dict_blocks(_own(ghost))
	if not mine.is_empty() and apply.is_valid():
		apply.call(mine)
		if not quiet:
			_note("Read %s and restored its settings." % _path.get_file())
	elif not quiet and _blocks.is_empty():
		_note("")          # a plain note keeps no settings: there is nothing to say about them
	elif not quiet:
		# Say what it does carry: a block this panel has no card for is kept, and is the likeliest reason a voice "went
		# missing".
		var other := PackedStringArray()
		for k: Variant in ghost:
			other.append("`%s`" % k)
		_note("Read %s. It carries no settings this panel reads yet - adjust anything and they "
			% _path.get_file() + "will be written in."
			+ ("" if other.is_empty() else " (It keeps %s, which this panel leaves as it is.)"
				% ", ".join(other)))
	# The snapshot is seeded here, after the panel has taken the document's voice: otherwise the autosave sees a
	# mismatch the instant a document is opened and writes it straight back.
	_seen = _snapshot()
	_saved = _seen
	_took = true
	_settled_ms = Time.get_ticks_msec()


## Open a document and stay with it. Text saved nowhere would be replaced by the file's, so that is asked about first;
## a saved script is in its file already.
func open() -> void:
	if _dialog != null and is_instance_valid(_dialog):
		return
	if not is_sync() and _text != null and not _text.text.strip_edges().is_empty():
		var ask := ConfirmationDialog.new()
		ask.title = "Open a document"
		ask.dialog_text = ("These words are saved nowhere, and opening a file replaces them.\n"
			+ "Use Save… first to keep it.")
		ask.ok_button_text = "Open anyway"
		ask.confirmed.connect(func() -> void:
			_close_dialog()
			_open_dialog())
		ask.canceled.connect(_close_dialog)
		_popup(ask)
		return
	_open_dialog()


## Ask for a file to open and hand its path to [param then], opening nothing here: a note's Open…, where the file is a
## note of its own and main opens it ([method ScriptWriter.bind_note]).
func ask_open(then: Callable) -> void:
	if _dialog != null and is_instance_valid(_dialog):
		return
	var d := _file_dialog(FileDialog.FILE_MODE_OPEN_FILE, "Open a note from disk")
	d.filters = PackedStringArray(["*.md, *.markdown ; Notes"])
	d.file_selected.connect(func(path: String) -> void:
		_close_dialog()
		then.call(path))
	_popup(d)


## Write whatever is waiting here - the settings, then the text - before the script leaves this
## file. False, with the reason on the status line, when the text cannot be written.
func settle() -> bool:
	if not is_sync():
		return true
	_flush()
	return _leave_document()


func _open_dialog() -> void:
	var d := _file_dialog(FileDialog.FILE_MODE_OPEN_FILE, "Open a document")
	d.filters = PackedStringArray(["*.md, *.markdown, *.txt ; Text", "* ; Every file"])
	d.file_selected.connect(_on_picked)
	_popup(d)


## Save…: ask where, always. The dialog asks before an existing file is replaced.
func save_dialog() -> void:
	if _dialog != null and is_instance_valid(_dialog):
		return
	var d := _file_dialog(FileDialog.FILE_MODE_SAVE_FILE, "Save into a file")
	d.filters = PackedStringArray(["*.md ; Markdown"])
	d.current_file = _path.get_file() if not _path.is_empty() else "chapter.md"
	d.file_selected.connect(save_to)
	_popup(d)


func _file_dialog(mode: FileDialog.FileMode, title: String) -> FileDialog:
	var d := FileDialog.new()
	d.file_mode = mode
	d.access = FileDialog.ACCESS_FILESYSTEM
	# In-window, never native: the portal dialog shows nothing on a Linux box without xdg-desktop-portal.
	d.use_native_dialog = false
	d.title = title
	if not _path.is_empty():
		d.current_dir = _path.get_base_dir()
	elif not OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).is_empty():
		d.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	d.size = Vector2i(820, 560)
	d.canceled.connect(_close_dialog)
	return d


func _popup(d: Window) -> void:
	_dialog = d
	(dialog_host if dialog_host != null else self).add_child(d)
	d.popup_centered()


func _on_picked(path: String) -> void:
	_close_dialog()
	if is_sync() and not _leave_document():
		return
	if not is_sync():
		_fields = {}             # they belonged to the unsynced script this replaces
		Settings.write(_section, "fields", {})
	_path = path
	_sync = true
	Settings.write(_section, "doc_path", _path)
	Settings.write(_section, "sync", true)
	_refresh_row()
	_apply_editable()
	if reload():
		opened.emit(_path)
	mode_changed.emit(true)


## Save the script into a file: write it there now - the panel's voice in the frontmatter - and keep it there from
## then on. Saved somewhere already, the new file takes the old one's frontmatter too and the old file is left as it
## was ([signal moved] says so, for a note to follow). A script already in that file is simply brought up to date.
func save_to(path: String) -> bool:
	_close_dialog()
	if _text == null:
		return false
	if not path.get_extension().to_lower() in ["md", "markdown", "txt"]:
		path += ".md"
	var was := doc_path()
	if not was.is_empty() and path.simplify_path() == was.simplify_path():
		_flush()
		_flush_body()
		if save_state() == "failed":
			return false
		_wrote()
		_note("✓  Saved in %s." % _path.get_file())
		return true
	var template := ""
	var ghost := {}
	if is_sync():
		var raw: Variant = _read_raw()
		if raw != null:
			template = String(raw)
			var res := FrontMatter_.read_block(template)
			if res.data is Dictionary:
				ghost = (res.data as Dictionary).duplicate(true)
	if capture.is_valid():
		_lay_over(ghost, capture.call())
	var fields := {}
	for k: Variant in _fields:
		fields[k] = _fields[k]
	var err := FrontMatter_.create(path, ghost, _text.text, template, FrontMatter_.KEY,
		{} if is_sync() else fields)
	if not err.is_empty():
		_note("⚠  " + err)
		return false
	_fields = {}                 # in the file now
	Settings.write(_section, "fields", {})
	_path = path
	_sync = true
	Settings.write(_section, "doc_path", _path)
	Settings.write(_section, "sync", true)
	_refresh_row()
	_apply_editable()
	reload()
	_autosave_note = ""
	_wrote()
	_note("✓  Saved in %s - every change is saved there from now on." % _path.get_file())
	opened.emit(_path)
	mode_changed.emit(true)
	moved.emit(was, _path)
	return true


## The file renamed to [param to] - its words and frontmatter as they are, nothing copied ([method NoteStore.rename]):
## what waits here is written first, and [signal moved] says so, for a note to follow as it follows Save…. A note
## retitled is renamed this way when its name follows its title ([method NoteStore.follows]). False when it did not
## move.
func rename_to(to: String) -> bool:
	if not is_sync() or to.simplify_path() == _path.simplify_path():
		return false
	if not settle():
		return false
	var was := _path
	var now := NoteStore.rename(was, to)
	if now == was:
		return false
	_path = now
	Settings.write(_section, "doc_path", _path)
	_refresh_row()
	opened.emit(_path)
	moved.emit(was, _path)
	return true


## A script saved nowhere, and no file remembered, and no title, author or book. Synced, the file is left as it is
## (edits still waiting are written first, and a clash must be settled before the link is dropped); not synced, the
## text is deleted as an edit, so Ctrl+Z brings it back.
func clear() -> void:
	if _text == null:
		return
	if is_sync():
		if not _leave_document():
			return
		var was := _path.get_file()
		_sync = false
		Settings.write(_section, "text", "")
		_show("")
		_note("No longer saved in %s, which is unchanged. These words are saved nowhere until "
			% was + "you Save… it into a file.")
	else:
		_text.begin_complex_operation()
		_text.select_all()
		_text.delete_selection()
		_text.end_complex_operation()
		_note("")
	_path = ""
	_fields = {}
	Settings.write(_section, "sync", false)
	Settings.write(_section, "doc_path", "")
	Settings.write(_section, "fields", {})
	_conflict = false
	_conflict_row.visible = false
	_body_fault = ""
	_autosave_note = ""
	_waiting = false
	_refresh_row()
	_apply_editable()
	mode_changed.emit(false)


## Say [param msg] on the source's own status line (and the card's, which mirrors it): the panel's word on something
## the source started.
func tell(msg: String) -> void:
	_note(msg)


func _close_dialog() -> void:
	if _dialog != null and is_instance_valid(_dialog):
		_dialog.queue_free()
	_dialog = null


func _note(msg: String) -> void:
	_status.text = msg
	_status.visible = not msg.is_empty()
	noted.emit(msg)

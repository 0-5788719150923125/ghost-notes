extends Node

## note_undo_check - Ctrl+Z and Ctrl+Y on a note open in the app ([NoteKept], its [UndoCursor], the keys the [Shell]'s): through
## the real main scene, with notes and note folders of the test's own (`NoteStore.root`, `NoteUpload.root`), each key a key event
## pushed through the window as a hand's is.
##
##   tests/run_boot_probe.sh tests/ui/note_undo_check.gd 300
##
## Holds: two settings changed on the note's Intro & outro card, each a step of the note's things' store and written by the
## autosave, its save kept as a state but no step of its own; Ctrl+Z brings back the first change's value in the store at once -
## no file written and read back, the file following by the autosave - and says what it undid, Ctrl+Z again the note as it opened,
## and once more says there is nothing to undo; Ctrl+Y and Ctrl+Shift+Z redo both; a change made after an undo drops the redo
## (Ctrl+Y says there is nothing to redo) and Restore still lists every state; the Body's editor, typed in, takes Ctrl+Z for its
## own typing and the note stays as it was.
## What takes Ctrl+Z before the shell keeps it: a workspace's own undo in the tree after it, in `_unhandled_input` as Masking's or
## `_unhandled_key_input` as the storyboard's dock. Controls: with the note's keeper let go of the shell, Ctrl+Z leaves the
## value changed; in a read-only session it does nothing and says why. Leaving the note lets go of its keeper.

const ROOT := "user://note_undo_check"
const FixtureAudio := preload("res://tests/fixture_audio.gd")
const App := preload("res://tests/app_reach.gd")
const PROBE_WAIT_MS := 120000     # a backstop for the Setup panel's first probe
const WRITE_WAIT_MS := 8000       # a backstop for the autosave's quiet period and its write

var _fails: Array = []
var _main: App.Main
var _note := ""


## A workspace with an undo of its own, put in the tree as Masking's editor is (a child of main, after the shell): it takes
## Ctrl+Z in `_unhandled_input`, or in `_unhandled_key_input` as the storyboard's dock does.
class Taker extends Node:
	var by_key := false
	var took := 0

	func _unhandled_input(e: InputEvent) -> void:
		if not by_key:
			_take(e)

	func _unhandled_key_input(e: InputEvent) -> void:
		if by_key:
			_take(e)

	func _take(e: InputEvent) -> void:
		if Shell.undo_key(e as InputEventKey) != 0:
			took += 1
			get_viewport().set_input_as_handled()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Files.remove_tree(ROOT)
	NoteStore.root = ROOT
	NoteUpload.root = ROOT.path_join("readings")
	NoteStore.discard = Files.remove
	_main = preload("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _frames(20)
	await _settle_probe()
	await _undo()
	NoteStore.discard = Callable()
	NoteUpload.root = NoteUpload.ROOT
	Files.remove_tree(ROOT)
	_report()


func _undo() -> void:
	var song: String = FixtureAudio.silence(8.0)
	_note = NoteStore.create("undo", "Words to undo.\n",
		{"sound": {"songs": [{"kind": "file", "path": song}]}, "bookends": {"intro": 2.0, "outro": 4.0}})
	App.open(_main, _note)
	await _frames(24)
	var panel: NotePanel = _main._note_panel
	var found: Array = panel.find_children("*", "NoteKept", true, false) if panel != null else []
	_ok(not found.is_empty(), "the note's Body card keeps its states")
	if found.is_empty():
		return
	var kept: NoteKept = found[0]
	var ch: Chrome = _main._chrome
	var things: Things = panel._things
	# what the note writes as it opens is written before its history starts, so the history begins with the note as it stands
	panel._writer.doc.allow_autosave_for_test()
	await _wait(2.6)
	kept.allow_saves_for_test()
	var opened := kept.entries().size()
	_ok(opened == 1, "the history begins with the note as it opened (%d)" % opened)

	print("-- two settings changed on a card")
	things.set_value(Things.NOTE, "bookends", "intro", 3.0)
	_ok(await _lands("intro", 3.0), "the first change is written: intro %s" % str(_value("intro")))
	things.set_value(Things.NOTE, "bookends", "outro", 7.0)
	_ok(await _lands("outro", 7.0), "the second is written: outro %s" % str(_value("outro")))
	var listed := kept.entries()
	var steps := listed.filter(func(e: Dictionary) -> bool: return e.has("step")).size()
	var quiet := listed.filter(func(e: Dictionary) -> bool: return bool(e.get("quiet", false))).size()
	_ok(listed.size() == opened + 4 and steps == 2 and quiet == 2,
		"each is a step of the store, and each save a state kept but no step of its own (%d states, %d steps, %d quiet)"
		% [listed.size(), steps, quiet])

	print("-- Ctrl+Z")
	_key(KEY_Z)
	_ok(_now(things, 4.0, 3.0) and is_equal_approx(float(_value("outro")), 7.0),
		"Ctrl+Z brings back the first change's value in the store at once, no file written and read back (store outro %s, "
		% str(things.value_or_made(Things.NOTE, "bookends", "outro")) + "file outro %s)" % str(_value("outro")))
	_ok(panel._status.text.begins_with("Undid: ") and panel._status.text.contains("outro"),
		"...and says what it undid: %s" % panel._status.text)
	_ok(await _lands("outro", 4.0), "...the file following by the autosave (outro %s)" % str(_value("outro")))
	_key(KEY_Z)
	_ok(_now(things, 4.0, 2.0) and await _lands("intro", 2.0), "Ctrl+Z again: the note as it opened (intro %s, outro %s)"
		% [str(_value("intro")), str(_value("outro"))])
	_key(KEY_Z)
	_ok(_now(things, 4.0, 2.0) and panel._status.text == "Nothing to undo.",
		"once more: nothing to undo, said (%s)" % panel._status.text)

	print("-- Ctrl+Y and Ctrl+Shift+Z")
	_key(KEY_Y)
	_ok(_now(things, 4.0, 3.0) and panel._status.text.begins_with("Redid: "), "Ctrl+Y redoes the first change (intro %s): %s"
		% [str(things.value(Things.NOTE, "bookends", "intro")), panel._status.text])
	_key(KEY_Z, true)
	_ok(_now(things, 7.0, 3.0) and await _lands("outro", 7.0), "Ctrl+Shift+Z the second (outro %s)" % str(_value("outro")))

	print("-- the controls")
	ch.release_undo(kept)
	_key(KEY_Z)
	_ok(_now(things, 7.0, 3.0), "the control: with the note's keeper let go of the shell, Ctrl+Z leaves the value changed")
	kept._claim()
	kept._saves_for_test = false
	_key(KEY_Z)
	_ok(_now(things, 7.0, 3.0) and panel._status.text.contains("read-only"),
		"in a read-only session Ctrl+Z does nothing and says why: %s" % panel._status.text)
	kept._saves_for_test = true
	for by_key: bool in [false, true]:
		var taker := Taker.new()
		taker.by_key = by_key
		_main.add_child(taker)
		_key(KEY_Z)
		_ok(_now(things, 7.0, 3.0) and taker.took == 1,
			"what takes Ctrl+Z first keeps it: a workspace's own undo added after the shell, %s, takes it"
			% ["in _unhandled_key_input as the storyboard's dock" if by_key else "in _unhandled_input as Masking's"])
		taker.queue_free()
	await _frames(2)

	print("-- a change after an undo")
	_key(KEY_Z)
	_ok(_now(things, 4.0, 3.0) and await _lands("outro", 4.0), "Ctrl+Z (outro %s)" % str(_value("outro")))
	var states := kept.entries().size()
	things.set_value(Things.NOTE, "bookends", "intro", 9.0)
	_ok(await _lands("intro", 9.0), "a change made after it is written: intro %s" % str(_value("intro")))
	_key(KEY_Y)
	_ok(_now(things, 4.0, 9.0) and panel._status.text == "Nothing to redo.", "...and drops the redo: %s" % panel._status.text)
	_ok(kept.entries().size() == states + 2, "Restore still lists every state, the redone and undone among them (%d)"
		% kept.entries().size())

	print("-- a box being typed in")
	var te: TextEdit = panel._writer.text_edit
	panel._writer.open_editor()
	await _frames(3)
	var words := te.text
	te.insert_text_at_caret(" More words.")
	_ok(te.has_focus() and te.text != words, "the Body's editor has the keys and is typed in")
	_key(KEY_Z)
	_ok(te.text == words and _is(4.0, 9.0) and _now(things, 4.0, 9.0),
		"Ctrl+Z there undoes its own typing, and the note stays as it was (intro %s, outro %s)"
		% [str(_value("intro")), str(_value("outro"))])
	panel._writer._window.hide()
	await _frames(3)

	ch._home_button.pressed.emit()
	await _frames(12)
	_ok(ch.undo_keepers().is_empty(), "leaving the note lets go of its keeper")


## A key pressed and let go through the window, Ctrl held, with nothing focused but what has the keys now.
func _key(code: Key, shift := false) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.ctrl_pressed = true
	k.shift_pressed = shift
	k.pressed = true
	get_tree().root.push_input(k)
	var up := k.duplicate() as InputEventKey
	up.pressed = false
	get_tree().root.push_input(up)


## The note's file holds [param outro] and [param intro].
func _is(outro: float, intro: float) -> bool:
	return is_equal_approx(float(_value("outro")), outro) and is_equal_approx(float(_value("intro")), intro)


## The card shows it: the panel's store holds [param outro] and [param intro].
func _now(things: Things, outro: float, intro: float) -> bool:
	return is_equal_approx(float(things.value_or_made(Things.NOTE, "bookends", "outro")), outro) \
		and is_equal_approx(float(things.value_or_made(Things.NOTE, "bookends", "intro")), intro)


func _value(property: String) -> Variant:
	var b: Variant = NoteStore.blocks_of(_note).get("bookends", {})
	return (b as Dictionary).get(property, -1.0) if b is Dictionary else -1.0


## Whether the file comes to hold [param v] for [param property] within the autosave's time.
func _lands(property: String, v: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WRITE_WAIT_MS:
		if is_equal_approx(float(_value(property)), v):
			await _frames(3)
			return true
		await get_tree().process_frame
	return false


## The Setup panel's first probe lands from a thread, its rows built as it does: waited on by the clock.
func _settle_probe() -> void:
	var env: DepsPanel = App.chrome(_main).environment
	var t0 := Time.get_ticks_msec()
	while (env._rows.is_empty() or env._thread != null) and Time.get_ticks_msec() - t0 < PROBE_WAIT_MS:
		await get_tree().process_frame
	await _frames(10)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await _frames(2)


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails.append(msg)


func _report() -> void:
	if _fails.is_empty():
		print("note_undo_check: ALL OK")
		get_tree().quit(0)
		return
	print("note_undo_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	get_tree().quit(1)

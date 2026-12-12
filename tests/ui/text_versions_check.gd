extends "res://tests/probe_case.gd"

## text_versions_check - the versions a text has had, stepped through under the Body card's editor ([TextVersions], [DiffView]),
## on a note and a history of the test's own.
##
##   tests/run_boot_probe.sh tests/ui/text_versions_check.gd 120
##
## A step back shows the version before as what has changed since, the editor hidden and nothing written; stepped forward again
## the editor is as it was. The version stopped on is the note's words once the window is left, its frontmatter as it stands, and
## the one left is the first a step back finds. A change from elsewhere ends the look. THE CONTROLS: stepping alone writes
## nothing, and a version its keeper refuses leaves the words as they were. The Direction card's window steps through the
## directions the note has had, whatever else was saved between, and a save of anything else is none of them. `--shot=FILE` draws
## it (with GHOST_PROBE_GPU=1).

const SEAM := "res://dist/text_versions_check"
const HEAD := "---\ntitle: Show\n---\n"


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
	var note := NoteStore.folder().path_join("Show.md")
	var same := ""
	for i in 12:
		same += "A line that stands as it was, number %d.\n" % i
	var first := "The first line of the note, as it was written.\n\n%s\nThe end of it.\n" % same
	var second := first.replace("as it was written", "as another program had it").replace("The end of it.",
		"The end.\nAnd one more.")
	var third := second.replace("The first line", "The opening line")
	Files.write_text(note, HEAD + first)
	History.begin()
	while not History.is_open() and History.fault.is_empty():
		await get_tree().process_frame
	await History.settle()
	var f := FileAccess.open(note, FileAccess.WRITE)
	f.store_string(HEAD + second)
	f.close()
	await History.sweep()
	Files.write_text(note, HEAD + third)
	await History.settle()

	var w := ScriptWriter.new()
	w.setup("text_versions_check", PackedStringArray(), "generative")
	add_child(w)
	w.doc.bind_text(w.text_edit)
	w.doc._path = note
	w.doc._sync = true
	w.doc._autosave_for_test = true
	w.doc.reload()
	w.open_editor()
	var v := w._versions
	await _until(func() -> bool: return v._listed)
	_ok(v._list.size() == 2 and v._on.disabled and not v._back.disabled and w.text_edit.visible,
		"the words as they stand are shown first, two versions before them (%d)" % v._list.size())
	var mid := func(c: Control) -> float: return c.get_global_rect().get_center().x
	_ok(absf(mid.call(v._label) - mid.call(w.text_edit)) < 2.0, "the row stands centered under the words (%.0f, %.0f)"
		% [mid.call(v._label), mid.call(w.text_edit)])
	await v.step(1)
	_ok(not w.text_edit.visible and v._view.is_visible_in_tree() and v._view.counts() == "−1 +1"
		and v._label.text.begins_with("Version 2 of 3"),
		"a step back shows what has changed since (%s)" % v._label.text)
	await v.step(1)
	_ok(v._view.counts() == "−2 +3" and v._back.disabled, "...and another, against the words as they stand (%s)"
		% v._view.counts())
	_ok(v._view.was.text.contains("⋯") and v._view.was.get_line_background_color(0) == DiffView.GONE
		and v._view.now.get_line_background_color(0) == DiffView.PUT and v._view.was.get_line(0).contains("The first line")
		and v._view.now.get_line(0).contains("The opening line"),
		"what went is red on the left, what came green on the right, and a long same stretch is folded")
	await _level(v._view)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			for i in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var from: Viewport = w._window if not w._window.is_embedded() else get_tree().root
			from.get_texture().get_image().save_png(a.trim_prefix("--shot="))
	await v.step(-1)
	await v.step(-1)
	_ok(w.text_edit.visible and w.text_edit.text == third and FileAccess.get_file_as_string(note) == HEAD + third,
		"THE CONTROL: stepped forward again all is as it was, nothing written")

	await v.step(1)
	await v.step(1)
	w._leave()
	_ok(not w._window.visible and FileAccess.get_file_as_string(note) == HEAD + first,
		"the version stopped on is the note's words")
	await History.settle()
	w.open_editor()
	await _until(func() -> bool: return v._listed)
	_ok(w.text_edit.visible and v._list.size() == 2 and String(v._list[0]["text"]) == third,
		"opened again it is the current one, and the one left is the version before it")
	await v.step(1)
	w.text_edit.text = first + "Written elsewhere.\n"
	_ok(w.text_edit.visible and not v.back(), "a change from elsewhere ends the look")
	var kept := v.keep
	await v.step(1)
	var words := w.text_edit.text
	v.keep = func() -> String: return "no" if w.text_edit.text != words else ""
	_ok(v.stop() == "no" and w.text_edit.text == words and not v.back(),
		"THE CONTROL: a version refused leaves the words as they were")
	v.keep = kept
	w._leave()
	w.queue_free()
	await _direction(NoteStore.folder().path_join("Directed.md"))
	await History.end()
	Files.remove_tree(at)
	print("text_versions_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


## Both sides of [param d] level, whatever wraps, and scrolled as one.
func _level(d: DiffView) -> void:
	var long := "a word and another ".repeat(30)
	var a := PackedStringArray()
	var b := PackedStringArray()
	for i in 60:
		a.append("line %d %s" % [i, long if i % 7 == 0 else ""])
		b.append("line %d %s" % [i, long + long if i % 7 == 0 else ("more" if i % 5 == 0 else "")])
	b.insert(20, "one only the second has")
	a.remove_at(40)
	var shown := d._rows
	d.show_rows(TextDiff.rows("\n".join(a), "\n".join(b)))
	for i in 4:
		await get_tree().process_frame
	var off := 0
	var wraps := 0
	for k in d._pairs.size():
		var l := d.was.line_of(k)
		var r := d.now.line_of(k)
		wraps = maxi(wraps, absi(d.was.get_line_wrap_count(l) - d.now.get_line_wrap_count(r)))
		if d.was.get_scroll_pos_for_line(l) != d.now.get_scroll_pos_for_line(r):
			off += 1
	_ok(off == 0 and wraps > 0, "every line stands level with its counterpart (%d off; one wraps to %d more)" % [off, wraps])
	d.was.scroll_vertical = 31
	_ok(d.now.scroll_vertical == d.was.scroll_vertical and d.now.scroll_vertical > 20,
		"the two scroll as one (%s)" % d.now.scroll_vertical)
	d.show_rows(shown)
	for i in 4:
		await get_tree().process_frame


func _direction(note: String) -> void:
	var raw := func(said: String, rate: int, body: String) -> String:
		return FrontMatter.put_block(body, {"camera": {"direction": {"text": "a camera's"}}, "direction": {"text": said},
			"voice": {"rate": rate}})
	var one := "Explain it \"simply\":\n\n- one tape\n- one head"
	var two := "Explain it slowly."
	Files.write_text(note, raw.call(one, 1, "Words.\n"))
	await History.settle()
	_ok(Direction.in_note(FileAccess.get_file_as_string(note)) == one and Direction.in_note("Words.") == "",
		"a note's direction is read from its own lines (%s)" % Direction.in_note(FileAccess.get_file_as_string(note)))
	var f := FileAccess.open(note, FileAccess.WRITE)
	f.store_string(raw.call(two, 1, "Words.\n"))
	f.close()
	await History.sweep()
	for i in 2:
		Files.write_text(note, raw.call(two, 2 + i, "Words.\n"))
		await History.settle()
	Files.write_text(note, raw.call(two, 3, "Other words.\n"))
	await History.settle()
	var card := DirectionCard.for_note({"path": note})
	add_child(card)
	card.apply({"text": two})
	card._field.open()
	var v := card._field._versions as TextVersions
	await _until(func() -> bool: return v._listed)
	_ok(v._list.size() == 1 and String(v._list[0]["text"]) == one,
		"a direction's versions are the directions it has had (%d)" % v._list.size())
	await v.step(1)
	_ok(v._view.is_visible_in_tree() and card.text() == two, "one is shown as what has changed since, the direction as it was")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			for i in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_png(a.trim_prefix("--shot=").replace(".png", "_direction.png"))
	card._field._leave()
	_ok(not card._field.editing() and card.text() == one, "the one stopped on is the direction")
	card.queue_free()


func _until(cond: Callable) -> void:
	for i in 900:
		if bool(cond.call()):
			return
		await get_tree().process_frame

extends "res://tests/probe_case.gd"

## book_look_probe - a book's note, or a paper's, as a person sees it: a copy of it opened on its panel in a folder of the probe's own, its card
## and its chapter's editor photographed, and with `--make` every file of it made and left to look at. For looking; nothing is
## held.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/book/book_look_probe.gd 60 --note=<file.md> --out=<folder> [--make]

## (a folder a run: two at once share nothing)
var _root := "user://book_look_probe_%d" % OS.get_process_id()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	var from := ""
	var out := ""
	var make := false
	for a in OS.get_cmdline_user_args():
		from = a.trim_prefix("--note=") if a.begins_with("--note=") else from
		out = a.trim_prefix("--out=") if a.begins_with("--out=") else out
		make = make or a == "--make"
	get_tree().root.size = Vector2i(1280, 1000)
	Files.remove_tree(_root)
	NoteStore.root = _root
	var note := _root.path_join(from.get_file())
	Files.write_text(note, FileAccess.get_file_as_string(from))
	for k in NoteCopies.found(from):
		Files.write_text(NoteCopies.folder_of(note).path_join(k),
			FileAccess.get_file_as_string(NoteCopies.folder_of(from).path_join(k)))
	var t := Time.get_ticks_msec()
	var np := NotePanel.new()
	np.path = note
	add_child(np)
	await _until(func() -> bool: return np.up)
	print("up in %d ms" % (Time.get_ticks_msec() - t))
	if np._cards.has("paper"):
		await _paper(np, out, make)
		return
	var card := np._cards["book"] as BookCard
	card.bake.folder = out
	await _until(func() -> bool: return card._picture.texture != null)
	await _shot(out, "panel_words")
	_show(np, "book")
	card._select("paperback")
	await _until(func() -> bool: return card._drawn == "paperback" + card.bake.cover_stamp("paperback"))
	await _shot(out, "panel_book")
	for e in card._entries.get_children():
		if String(e.get_meta("key")) in ["text", "cover"]:
			(e as EntryCard).open = true
	await _frames(20)
	np._panel._deck._scroll.ensure_control_visible(card._entries.get_child(2))
	await _shot(out, "panel_book_open")
	if make:
		var section := card.pipeline()
		var begun := Time.get_ticks_msec()
		for _i in 8:
			await _frames(3)
			section.make()
			await _until(func() -> bool: return not card.bake.busy())
		for step in card.bake.steps():
			print("%s: %s, %s - %s" % [step, card.bake.state(step), card.bake.said(step), card.bake.file_of(step).get_file()])
		print("made in %.1f s; %s" % [(Time.get_ticks_msec() - begun) / 1000.0, card.line_of("paperback")])
		await _shot(out, "panel_made")
	var began := Time.get_ticks_usec()
	np._writer.copies.refresh()
	print("the list read again: %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	for c in np._writer.copies.copies():
		if c.read == "chapter":
			np._writer.open_copy(c.key)
			break
	await _frames(20)
	np._writer.toggle_refine(np._writer._refine_btn)
	await _frames(20)
	await _shot(out, "editor")
	Files.remove_tree(_root)
	get_tree().quit(0)


func _show(np: NotePanel, key: String) -> void:
	for c: Card in np._panel.cards():
		if c.key.ends_with("." + key):
			np._panel._deck.reveal(c)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _until(done: Callable) -> void:
	var end := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < end and not bool(done.call()):
		await get_tree().process_frame


func _shot(out: String, named: String) -> void:
	await _frames(8)
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(out.path_join(named + ".png"))


func _paper(np: NotePanel, out: String, make: bool) -> void:
	var card := np._cards["paper"] as PaperCard
	card.bake.folder = out
	await _until(func() -> bool: return card.bake.paper != null and not card.bake.looking())
	await _shot(out, "paper_words")
	_show(np, "paper")
	if make:
		for _i in 3:
			await _frames(3)
			card.pipeline().make()
			await _until(func() -> bool: return not card.bake.busy())
		for step in card.bake.steps():
			print("%s: %s, %s" % [step, card.bake.state(step), card.bake.said(step)])
	await _frames(20)
	await _shot(out, "paper_card")
	for e: EntryCard in card._entries.get_children():
		e.open = true
	await _frames(20)
	await _shot(out, "paper_open")
	np._writer.toggle_refine(np._writer._refine_btn)
	await _frames(20)
	await _shot(out, "paper_editor")
	Files.remove_tree(_root)
	get_tree().quit()

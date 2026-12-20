extends "res://tests/probe_case.gd"

## Not a test. The ghost on the phone's screens ([PhoneGhost]), photographed: over a card, drifting behind the notes, behind a
## note that is open, and drifting where there are few notes.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/ui/phone_ghost_look_probe.gd 100 --out=dist/phone_ghost

const ROOT := "user://phone_ghost_look_probe"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "dist/phone_ghost"
	for a in OS.get_cmdline_user_args():
		out = a.trim_prefix("--out=") if a.begins_with("--out=") else out
	DirAccess.make_dir_recursive_absolute(out)
	Files.remove_tree(ROOT)
	NoteStore.root = ROOT
	Boot.handheld_for_test = true
	get_window().size = Vector2i(720, 1440)
	get_window().content_scale_size = Vector2i(1080, 2160)
	var words := "The kettle goes on before the light does. Somebody has left the gate open again, and the path is wet. "
	for i in 3:
		Files.write_text(NoteStore.folder().path_join("Note %d.md" % i), "---\ntitle: Morning %d\n---\n%s\n"
			% [i, words.repeat(3)])
	var shell := PhoneShell.new()
	add_child(shell)
	for i in 20:
		await get_tree().process_frame
	await _shot(shell, false, out + "/few.png")
	for i in range(3, 10):
		Files.write_text(NoteStore.folder().path_join("Note %d.md" % i), "---\ntitle: Evening %d\n---\n%s\n"
			% [i, words.repeat(3)])
	shell.show_list()
	for i in 20:
		await get_tree().process_frame
	await _shot(shell, true, out + "/over.png")
	await _shot(shell, false, out + "/behind.png")
	shell.open_note(NoteStore.folder().path_join("Note 4.md"))
	for i in 20:
		await get_tree().process_frame
	await _shot(shell, false, out + "/open.png")
	Files.remove_tree(ROOT)
	get_tree().quit()


func _shot(shell: PhoneShell, out_over: bool, at: String) -> void:
	var g := shell._ghost
	g._dice.seed = 3
	if g._sight() == null:
		print("phone_ghost_look_probe: %s: he may not be here" % at)
		return
	for i in 60:
		g.come()
		if (g._out_of != null) == out_over:
			break
		g.leave()
	while not g.him.ready_to_go():
		await get_tree().process_frame
	g.set_process(false)
	for i in 130 if out_over else 210:
		if g.him != null:
			g.go(0.05)
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(at)
	print("phone_ghost_look_probe: %s" % at)
	g.leave()
	g.set_process(true)

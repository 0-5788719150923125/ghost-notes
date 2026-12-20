extends "res://tests/probe_case.gd"

## feedback_look_probe - the feedback window photographed over a stand-in show, landscape and portrait, with its Refine… folded
## and open: whether the show is seen clear between the dark at the edges and the dark round the window. For looking.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/app/feedback_look_probe.gd 60 --out=dist/feedback_look


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "dist/feedback_look"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	get_window().size = Vector2i(1600, 900)
	await get_tree().process_frame
	var host := get_viewport().get_visible_rect().size
	var show := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.9, 0.55, 0.3), Color(0.25, 0.5, 0.8)])
	g.fill_to = Vector2(1, 1)
	show.texture = g
	add_child(show)
	var fc: FeedbackConsole = preload("res://src/app/feedback.gd").new()
	fc.dir = "user://feedback_look"
	fc.describe = func() -> Dictionary: return {"scene": "probe", "behavior": "a stand-in"}
	fc.freeze = func(_on: bool) -> void: pass
	add_child(fc)
	for tall: bool in [false, true]:
		var size := Vector2(host.y * 9.0 / 16.0, host.y) if tall else host
		var at := Rect2((host - size) * 0.5, size)
		show.position = at.position
		show.size = at.size
		fc.frame = func() -> Rect2: return at
		await get_tree().process_frame
		fc._open_console()
		fc._edit.text = "There are too many windmills.\n\nThe ones on the hill should stand on level ground."
		for refined: bool in [false, true]:
			if refined:
				fc._toggle_refine()
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://%s/%s%s.png" % [out, "portrait" if tall else "landscape",
				"_refined" if refined else ""])
		fc._toggle_refine()
		fc._close()
	print("feedback_look_probe: wrote 4 pictures in ", out)
	get_tree().quit(0)

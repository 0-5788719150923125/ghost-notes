extends "res://tests/probe_case.gd"

## card_share_probe - a heavy picture drawn on the graphics card for some seconds, saying how it was held: run one, or several at
## once, and look at the card meanwhile (`nvidia-smi dmon`).
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/platform/card_share_probe.gd 60 [--for=10] [--role=used] [--free]
##
## `--free` is the control: nothing holds it.


func _ready() -> void:
	var secs := 10.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--for="):
			secs = float(a.trim_prefix("--for="))
		elif a.begins_with("--role="):
			CardShare.become(a.trim_prefix("--role="))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if OS.get_cmdline_user_args().has("--free"):
		for n in get_tree().root.find_children("*", "CardShare", true, false) + Boot.get_children():
			if n is CardShare:
				n.queue_free()
	else:
		CardShare.most = 60
	# (views enough that the card is what it waits for, each short enough for the others to have a turn between)
	for k in 6:
		_view()
	await get_tree().create_timer(2.0).timeout
	var f0 := Engine.get_frames_drawn()
	var t0 := Time.get_ticks_msec()
	var seen: Array = [""]
	var look := WorkerThreadPool.add_task(func() -> void:
		var out: Array = []
		OS.execute("timeout", PackedStringArray([str(secs - 0.5), "nvidia-smi", "--query-gpu=utilization.gpu",
			"--format=csv,noheader,nounits", "-lms", "250"]), out)
		seen[0] = " ".join(String(out[0]).split("\n", false)))
	if OS.get_cmdline_user_args().has("--stamps"):
		await get_tree().create_timer(1.0).timeout
		var card := RenderingServer.get_rendering_device()
		for i in card.get_captured_timestamps_count():
			print("  stamp ", card.get_captured_timestamp_name(i), " ", (card.get_captured_timestamp_gpu_time(i)
				- card.get_captured_timestamp_gpu_time(0)) / 1000000.0, " ms, frame ", card.get_captured_timestamps_frame())
	await get_tree().create_timer(secs).timeout
	WorkerThreadPool.wait_for_task_completion(look)
	var fps := (Engine.get_frames_drawn() - f0) * 1000.0 / (Time.get_ticks_msec() - t0)
	print("card_share_probe: %s, %.1f frames a second at %.1f ms each, %d%% of the card busy with it, %d%% its share"
		% [CardShare.role, fps,
		CardShare.cost, roundi(fps * CardShare.cost / 10.0), roundi(CardShare.part * 100.0)])
	print("card_share_probe:   the card, all told (%): ", seen[0])
	get_tree().quit(0)


func _view() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(3840, 2160)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var rect := ColorRect.new()
	rect.size = view.size
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type canvas_item;
void fragment() { vec2 p = UV * 4.0; float s = 0.0; for (int i = 0; i < 700; i++) { p = vec2(sin(p.y * 1.7 + float(i)), cos(p.x * 1.3)); s += p.x * p.y; } COLOR = vec4(vec3(fract(s)), 1.0); }"""
	rect.material = m
	view.add_child(rect)

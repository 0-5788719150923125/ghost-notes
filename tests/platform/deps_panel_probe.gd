extends Node

## A probe, not a test: it writes PNGs of the home screen's Setup panel and asserts nothing. After the
## first shot it fakes the states a settled machine never shows: FFmpeg mid-download, the voice environment
## mid-install with no fraction, the download environment failed with its detail pane open, and the badge every
## mode shows at the top of the frame while anything installs.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/platform/deps_panel_probe.gd 60 found.png busy.png
##
## A boot probe: the panel reads its collapsed state through the [Settings] autoload and its live state from the
## Provisioner. The probe is read-only, so the Provisioner never starts a real job; the jobs drawn are written
## into it by hand. GHOST_PROBE_GPU=1 because it renders (`--headless` readbacks return nothing).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("usage: ... deps_panel_probe.gd <found.png> <busy.png>")
		get_tree().quit(2)
		return
	# The panel is Chrome's (next/notes.md step 4), behind the row's ⚙: a Chrome, with it open.
	var chrome: Chrome = preload("res://src/app/chrome.gd").new()
	get_tree().root.add_child(chrome)
	var panel: DepsPanel = chrome.environment
	chrome.set_environment_open(true, false)
	# The probe runs on a thread; wait for it rather than guessing a frame count.
	for i in 600:
		await get_tree().process_frame
		if not panel._rows.is_empty():
			break
	# ...and, the panel being open, the xvfb-run row checked by starting a render on it (Exporter.display_check, a few
	# seconds): the launch probe never checks it, so its answer lands with the probe after
	for i in 1800:
		var x: Dictionary = panel._row("xvfb")
		if not bool(x.get("found", false)) or str(x.get("version", "")).begins_with("renders on it"):
			break
		await get_tree().process_frame
	for i in 10:   # the rows landed this frame; let them draw before the shutter
		await get_tree().process_frame
	get_tree().root.get_texture().get_image().save_png(args[0])

	var agent := Provisioner
	var now := Time.get_ticks_msec()
	agent._jobs["ffmpeg"] = {"action": "install", "phase": "downloading 9.0.2 (1 of 2)",
		"fraction": 0.42, "done": 14 * 1048576, "total": 33 * 1048576, "started": now - 9000,
		"beat": now}
	agent._jobs["voice_venv"] = {"action": "install", "phase": "downloading 19 packages (numpy done)",
		"fraction": -1.0, "done": 0, "total": 0, "started": now - 41000, "beat": now}
	agent._fail["ytdlp_venv"] = {"message": "pypi.org could not be reached (no connection)", "at": now}
	var rows := panel._rows.duplicate(true)
	for r: Dictionary in rows:
		if String(r.get("key", "")) in ["ffmpeg", "voice_venv", "ytdlp_venv"]:
			r["found"] = false
			r["version"] = ""
		# xvfb-run installed but no use to a render: this laptop's before 2026-11-23 (Exporter.mark_display)
		if String(r.get("key", "")) == "xvfb":
			r["found"] = false
			r["broken"] = true
			r["version"] = ""
			r["note"] = "a render can't draw on it"
			r["why"] = "None of the devices supports both graphics and present queues."
	panel._apply(rows)
	panel._toggle_detail("ytdlp_venv")
	agent.emit_signal("changed", "ffmpeg")
	for i in 30:
		await get_tree().process_frame
	get_tree().root.get_texture().get_image().save_png(args[1])
	agent._jobs.clear()
	agent._fail.clear()
	print("deps_panel_probe: wrote %s and %s" % [args[0], args[1]])
	get_tree().quit(0)

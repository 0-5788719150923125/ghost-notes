extends SceneTree

## Not a test (asserts nothing): a stand-in carrying a kit ([CarriedKit]) drawn as the turnaround a painter paints a character's
## model sheet over ([StandInGuide]), so the shapes, their sides and the framing can be judged by looking. Nothing is written but
## into `--out`.
##
##   env -u WAYLAND_SOCKET WAYLAND_DISPLAY=none xvfb-run -a -s "-screen 0 1280x1024x24" nice -n 19 godot --path . \
##       --log-file /scratch/guide.log --audio-driver Dummy --script tests/world/stand_in_guide_probe.gd -- --out DIR \
##       [--kit thing:side:head,thing:side,...] [--girth 0.4] [--heads 4.5] [--legs 0.4] [--wide 1.3]
##
## The kit is every thing on its left where none is named; `--girth` fits it to a build that wide for its height (measured), and
## `--heads`, `--legs` and `--wide` to a build as words give it ([method FigureFit.written]); it says what it was fitted at.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var kit: Array = []
	var build := {}
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		elif args[i] == "--kit" and i + 1 < args.size():
			for one: String in args[i + 1].split(",", false):
				var bits := one.split(":")
				var e := {"thing": bits[0]}
				if bits.size() > 1:
					e["side"] = bits[1]
				if bits.size() > 2:
					e["head"] = bits[2]
				kit.append(e)
		elif args[i] in ["--girth", "--heads", "--legs", "--wide"] and i + 1 < args.size():
			build[args[i].trim_prefix("--")] = float(args[i + 1])
	if out.is_empty():
		print("stand_in_guide_probe: --out DIR")
		quit(2)
		return
	if kit.is_empty():
		for k: String in CarriedKit.rows():
			kit.append({"thing": k, "side": "left"})
	var why := CarriedKit.why_not(kit)
	if not why.is_empty():
		print("stand_in_guide_probe: %s" % why)
	DirAccess.make_dir_recursive_absolute(out)
	var b := StandInGuide.built(kit, build)
	print("stand_in_guide_probe: carrying %s, fitted at %s" % [CarriedKit.label(kit), (b.get("spec", {}) as Dictionary)
		.get("fitted", {})])
	var img := await StandInGuide.turnaround(b)
	if img == null:
		print("stand_in_guide_probe: not built - %s" % String(b.get("error", "")))
		quit(1)
		return
	(b["fig"]["node"] as Node).free()
	img.save_png(out.path_join("turnaround.png"))
	print("stand_in_guide_probe: wrote %s" % out.path_join("turnaround.png"))
	quit(0)

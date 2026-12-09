extends SceneTree

## Not a test (asserts nothing): a kept 3D figure measured against a painted turnaround ([FigureCompare]), as its designer's
## `compare` tool says it - each view's overlap, its worst bands and colors - and the overlay picture written into `--out`.
## Reads the library; writes nothing else.
##
##   env -u WAYLAND_SOCKET WAYLAND_DISPLAY=none xvfb-run -a -s "-screen 0 1280x1024x24" nice -n 19 godot --path . \
##       --log-file /scratch/compare.log --audio-driver Dummy --script tests/world/figure_compare_probe.gd -- \
##       --figure "Juno Ashvane" --sheet PATH.png --out DIR [--views front,three_quarter,...] [--pose stand]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			args[a.substr(2).get_slice("=", 0)] = a.get_slice("=", 1)
	var user := OS.get_cmdline_user_args()
	for i in user.size() - 1:
		if user[i].begins_with("--") and not user[i].contains("="):
			args[user[i].substr(2)] = user[i + 1]
	var spec := FigureLibrary.spec_of(String(args.get("figure", "")))
	if spec.is_empty():
		print("figure_compare_probe: no figure %s" % args.get("figure", ""))
		quit(1)
		return
	var t0 := Time.get_ticks_msec()
	var sheet := FigureCompare.sheet_of([String(args.get("sheet", ""))])
	print("sheet: %d views %s (%d ms)" % [(sheet.get("views", []) as Array).size(), str(sheet.get("views", [])),
		Time.get_ticks_msec() - t0])
	if sheet.is_empty():
		quit(1)
		return
	var names: Array[String] = []
	for n: String in String(args.get("views", "")).split(",", false):
		names.append(n)
	t0 = Time.get_ticks_msec()
	var out: Dictionary = await FigureCompare.compare(spec, FigureLibrary.folder_of(String(args["figure"])), sheet, names,
		{"pose": String(args.get("pose", "stand")), "look": String(spec.get("look", FigureLook.FIRST))})
	print("compared in %d ms: %s" % [Time.get_ticks_msec() - t0, str(out.get("error", ""))])
	print("overlap %.3f" % FigureCompare.score_of(out))
	for v: Variant in out.get("views", []):
		var d: Dictionary = v
		print("%s%s: %.3f" % [d["name"], " (other side)" if d["flipped"] else "", float(d["score"])])
		for b: Variant in d["worst"]:
			var e: Dictionary = b
			print("   %3d-%3d cm %-12s %s %+.1f  %s %+.1f  lone %.2f" % [roundi(float(e["lo"])), roundi(float(e["hi"])),
				e["joint"], e["left_side"], float(e["left"]), e["right_side"], float(e["right"]), float(e["missing"])])
		for b: Variant in d["colors"]:
			var e: Dictionary = b
			print("   color %3d-%3d cm %-12s model #%s sheet #%s" % [roundi(float(e["lo"])), roundi(float(e["hi"])), e["joint"],
				(e["model_color"] as Color).to_html(false), (e["sheet_color"] as Color).to_html(false)])
	var dir := String(args.get("out", ""))
	if not dir.is_empty() and out.get("picture") is Image:
		DirAccess.make_dir_recursive_absolute(dir)
		(out["picture"] as Image).save_png(dir.path_join("compare.png"))
	FigureStudio.release()
	quit(0)

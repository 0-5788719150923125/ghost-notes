extends Node

## Not a test: what the paper engineer is shown ([method SpreadLayersPart.seen_spread]) - a note's spreads photographed from the
## views it may ask for.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/format/popup_studio_probe.gd 200 --doc <note.md> --out <dir>/s \
##       --scenes 0,1 [--design <popup.json>] [--cover <png>]
##
## Writes `<out>_<scene>_<view>.png`, and the closed book's cover as the engineer's `look_cover` takes it, `<out>_cover.png`
## (`--cover` a picture standing in for the cover's). Asserts only that a picture came back for each view and the cover.

var _doc := ""
var _out := "user://popup_studio"
var _scenes: Array = [0]
var _design := ""
var _cover := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size() - 1:
		match args[i]:
			"--doc": _doc = args[i + 1]
			"--out": _out = args[i + 1]
			"--design": _design = args[i + 1]
			"--cover": _cover = args[i + 1]
			"--scenes":
				_scenes = []
				for s in String(args[i + 1]).split(","):
					_scenes.append(int(s))
	var body := FileAccess.get_file_as_string(_doc)
	if not _cover.is_empty():
		var idx := {}
		for im: Dictionary in Manuscript.images(body):
			if String(im.get("placement", "")) == Illustrations.COVER:
				idx[String(im["key"])] = {"versions": [{"file": _cover, "sig": ""}], "current": 0}
		Illustrations.use_for_test({"index": idx}, true)
	var design: Variant = JSON.parse_string(FileAccess.get_file_as_string(_design)) if not _design.is_empty() else {}
	var doc := {"source": body, "title": FrontMatter.field_of(body, "title"), "popup": design if design is Dictionary else {}}
	var fails := 0
	for sc: Variant in _scenes:
		var seen: Dictionary = await StoodAside.seen_once("popup", doc, "spread",
			{"scene": int(sc), "views": SpreadLayersPart.VIEWS}, 1000.0)
		var shots: Array = seen.get("images", [])
		for i in shots.size():
			var path := "%s_%d_%s.png" % [_out, int(sc), String(SpreadLayersPart.VIEWS[i])]
			(shots[i] as Image).save_png(path)
			print("popup_studio_probe: %s" % path)
		if shots.size() != SpreadLayersPart.VIEWS.size():
			fails += 1
			print("popup_studio_probe: scene %d gave %d pictures" % [int(sc), shots.size()])
	# ...and as the engineer asks for it, through its tools
	var tools := DraftTools.of("popup", "", {"body": func() -> String: return body, "live": func() -> Dictionary: return {}, "painter": Illustrations,
		"begun": doc["popup"]})
	var res: Dictionary = await tools.call_tool("look", {"scene": int(_scenes[0]), "views": ["front"]})
	if (res.get("images", []) as Array).size() != 1:
		fails += 1
		print("popup_studio_probe: the engineer's look gave %s" % str(res))
	else:
		(res["images"][0] as Image).save_png("%s_tools.png" % _out)
	var cov: Dictionary = await tools.call_tool("look_cover", {})
	if (cov.get("images", []) as Array).size() != 1:
		fails += 1
		print("popup_studio_probe: the engineer's look at the cover gave %s" % str(cov))
	else:
		(cov["images"][0] as Image).save_png("%s_cover.png" % _out)
		print("popup_studio_probe: %s_cover.png" % _out)
	print("popup_studio_probe: %s" % ("ALL OK" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit(1 if fails > 0 else 0)

extends Node

## PoseTool - a character's key poses made from the command line ([PoseMaker]): each one asked for made, said as it goes, then
## the app quits. It writes what the maker would (the poses in the character's puppet folder), so it is a tool, never a test. Its
## guides are drawn on the graphics card: run it with a display, never headless.
##
##   xvfb-run -a godot --path . -- --poses NAME [--poses NAME...] [--poses-again NAME] [--guides-only] [--python PY]
##     [--front PNG] [--painter AGENT] [--painter-model MODEL] [--painter-effort EFFORT] [--mouths]
##     [--writer AGENT] [--writer-model MODEL] [--writer-effort EFFORT] [--where DIR] [--wanted POSE,POSE...]
##
## `--poses-again` paints every sheet anew; `--guides-only` draws the guides and stops; `--python` runs the puppet host on that
## interpreter. `--front` paints from that drawing (a show's model as painted, the drawing its bank was painted from) in place of
## the puppet's own; `--painter` and its model and effort choose who paints, else the painter the settings name. It paints the
## character's kit ([method PoseMaker.kit_of]); `--mouths` wants only the poses its bank has, so all it paints is the faces its
## views lack ([method PoseMaker.faces_lack]). `--writer` and its
## model and effort choose who looks at each sheet before it is cut ([member PoseMaker.looker]), else Claude. `--where` keeps the
## bank in that folder in place of the puppet's (a copy, to draw guides without touching the kept bank); `--wanted` names the
## poses to have (keys, a view after an `@`) in place of the starter.

var _makers: Array[PoseMaker] = []
var _t0 := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var only := args.has("--guides-only")
	var front := ""
	var where := ""
	var wanted := PackedStringArray()
	var painter := Illustrations.painter_choice()
	var looker := {"agent": "claude", "model": "", "effort": ""}
	for i in args.size():
		var v := String(args[i + 1]) if i + 1 < args.size() else ""
		match String(args[i]):
			"--python": RiggerTools.python = v
			"--front": front = v
			"--where": where = v
			"--wanted": wanted = v.split(",", false)
			"--painter": painter["agent"] = v
			"--painter-model": painter["model"] = v
			"--painter-effort": painter["effort"] = v
			"--writer": looker["agent"] = v
			"--writer-model": looker["model"] = v
			"--writer-effort": looker["effort"] = v
	for i in args.size():
		var v := String(args[i + 1]) if i + 1 < args.size() else ""
		if String(args[i]) in ["--poses", "--poses-again"]:
			var m := PoseMaker.new(v, painter, String(args[i]) == "--poses-again")
			m.guides_only = only
			m.looker = looker
			if not front.is_empty():
				m.front = front
				m.cut = front
			if not where.is_empty():
				m.where = where
			if not wanted.is_empty():
				m.wanted = wanted
			if args.has("--mouths"):
				var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(PoseMaker.folder_of(v).path_join(PoseBank.FILE)))
				if got is Dictionary and (got as Dictionary).get("cels") is Dictionary:
					m.wanted = PackedStringArray(((got as Dictionary)["cels"] as Dictionary).keys())
			_makers.append(m)
	for m: PoseMaker in _makers:
		var why := m.start()
		if not why.is_empty():
			print("pose_tool: %s - %s" % [m.name, why])
	_t0 = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	var working := false
	for m: PoseMaker in _makers:
		m.pump()
		working = working or m.busy()
		if Engine.get_process_frames() % 600 == 0 and m.busy():
			print("pose_tool: %d s, %s %s" % [(Time.get_ticks_msec() - _t0) / 1000, m.name, m.activity()])
	if working:
		return
	var failed := false
	for m: PoseMaker in _makers:
		var said := "made: " + PoseMaker.folder_of(m.name) if m.error.is_empty() else "failed - " + m.error
		print("pose_tool: %s %s" % [m.name, said])
		failed = failed or not m.error.is_empty()
	set_process(false)
	get_tree().quit(1 if failed or _makers.is_empty() else 0)

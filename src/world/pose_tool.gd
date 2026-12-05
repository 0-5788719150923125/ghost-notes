extends Node

## PoseTool - a character's key poses made from the command line ([PoseMaker]): each one asked for made, said as it goes, then
## the app quits. It writes what the maker would (the poses in the character's puppet folder), so it is a tool, never a test. Its
## guides are drawn on the graphics card: run it with a display, never headless.
##
##   xvfb-run -a godot --path . -- --poses NAME [--poses NAME...] [--poses-again NAME] [--guides-only] [--python PY]
##
## `--poses-again` paints every sheet anew; `--guides-only` draws the guides and stops; `--python` runs the puppet host on that
## interpreter.

var _makers: Array[PoseMaker] = []
var _t0 := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var only := args.has("--guides-only")
	for i in args.size():
		var v := String(args[i + 1]) if i + 1 < args.size() else ""
		match String(args[i]):
			"--python": RiggerTools.python = v
			"--poses", "--poses-again":
				var m := PoseMaker.new(v, Illustrations.painter_choice(), String(args[i]) == "--poses-again")
				m.guides_only = only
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

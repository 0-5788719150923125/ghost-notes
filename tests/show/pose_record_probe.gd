extends "res://tests/check_case.gd"

## pose_record_probe - where every thing and the eye stand through a fixture show, written down to be held against another run
## ([code]scripts/pose_diff.py[/code]): the format mounted with no app, its script read at a steady voice and a pinned seed,
## driven headless a sample at a time. It reads nodes only, and holds nothing.
##
## A line a fact, tab apart: `P t key x y z qx qy qz qw` a thing ([method RigSamples.frame]) or the `eye`; `F t key hash` what a
## role is fed ([method Format.part_feeds]) and what each drawn face is told ([Faces.Shown]); `S t what hash` each thing heard.
##
##   godot --headless --path . --log-file <scratch> --script tests/show/pose_record_probe.gd -- --out=dist/pose_records/a.txt
##       [--every=0.2] [--until=T] [--note=tests/fixtures/dispatch_note.md] [--seed=3]
##
## Dispatch only (its kit); another format is added by what first needs it.

const Desk := preload("res://tests/legacy/bespoke/dispatch_kit.gd")


## A feed whose clock the probe drives.
class DrivenFeed extends ShowFeed:
	var at := 0.0

	func show_time() -> float:
		return at

	func wait_for(_who: String, _on: bool) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var told := {"out": "dist/pose_records/record.txt", "every": "0.2", "until": "INF", "seed": "3",
		"note": "tests/fixtures/dispatch_note.md"}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			told[a.get_slice("=", 0).trim_prefix("--")] = a.substr(a.find("=") + 1)
	var body := FileAccess.get_file_as_string(String(told["note"]))
	var st := SubViewport.new()
	st.size = Vector2i(320, 180)
	st.own_world_3d = true
	root.add_child(st)
	var md: Desk = Desk.made()
	var feed := DrivenFeed.new()
	md.feed = feed
	md.format.mount(st)
	var script := md.script() as ScriptPart
	script.load_note(body, {"seed": int(told["seed"])})
	script.now = 0.0
	var words := SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32)
	md.format.take_words(words)
	for i in 600:
		md.format.advance(null, 0.0, 1.0)
		if md.top != null:
			break
		await process_frame
	if md.top == null:
		print("pose_record_probe: FAILED (the desk never stood)")
		quit(1)
		return
	var out := PackedStringArray()
	var every := maxf(float(told["every"]), 0.01)
	var end := float((words.back() as Dictionary)["t1"]) + (md.spine() as SpinePart).state.after_last() + 2.0
	if String(told["until"]) != "INF":
		end = minf(end, float(told["until"]))
	var samples := RigSamples.new()
	for i in int(ceil(end / every)) + 1:
		var t := float(i) * every
		feed.at = t
		md.format.advance(null, every, 1.0)
		var f := samples.frame(md.format, t)
		for k: String in f.get("things", {}):
			out.append(_place(t, k, f["things"][k]["xf"]))
		if f.has("eye"):
			out.append(_place(t, "eye", f["eye"]["xf"]))
		var fed := md.format.part_feeds(t)
		for k: String in fed:
			out.append("F\t%.3f\t%s\t%d" % [t, k, _said(fed[k]).hash()])
		_faces(md.format, t, out)
	for s: Dictionary in md.format.part_sounds():
		if float(s["t"]) < INF:
			out.append("S\t%.3f\t%s\t%d" % [float(s["t"]), String(s.get("what", s.get("kind", ""))), _said(s).hash()])
	var path := String(told["out"])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(out) + "\n")
	file.close()
	print("pose_record_probe: %d lines over %.1f s to %s" % [out.size(), end, path])
	st.queue_free()
	quit(0)


static func _place(t: float, key: String, xf: Transform3D) -> String:
	var q := xf.basis.get_rotation_quaternion()
	return "P\t%.3f\t%s\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f" \
		% [t, key, xf.origin.x, xf.origin.y, xf.origin.z, q.x, q.y, q.z, q.w]


## [param v] written down: its keys in order, its numbers to four places, an object by its class.
static func _said(v: Variant) -> String:
	if v is Dictionary:
		var keys: Array = (v as Dictionary).keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		var out := PackedStringArray()
		for k: Variant in keys:
			out.append("%s:%s" % [k, _said((v as Dictionary)[k])])
		return "{%s}" % ",".join(out)
	if v is float:
		return "%.4f" % v
	if v is Array or v is PackedFloat32Array or v is PackedFloat64Array or v is PackedVector2Array or v is PackedStringArray:
		var out := PackedStringArray()
		for x: Variant in v:
			out.append(_said(x))
		return "[%s]" % ",".join(out)
	if v is Vector3:
		return "(%.4f %.4f %.4f)" % [v.x, v.y, v.z]
	if v is Object:
		return (v as Object).get_class()
	return str(v)


## Every face a part under [param format] draws on, as it is told now: by the names it takes, so a face keeps its key whichever
## part holds it.
static func _faces(format: Format, t: float, out: PackedStringArray) -> void:
	for n in format.find_children("*", "Control", true, false):
		var layer := n as Faces._Layer
		if layer != null and layer.shapes != null:
			out.append("F\t%.3f\tface %s\t%d" % [t, ",".join(PackedStringArray(layer.shapes._held.keys())),
				_said(layer.shapes._held).hash()])
		var rect := n as ColorRect
		var m := rect.material as ShaderMaterial if rect != null else null
		if m != null and m.get_shader_parameter("st") != null:
			out.append("F\t%.3f\tstates %s\t%d" % [t, rect.size, _said(m.get_shader_parameter("st")).hash()])

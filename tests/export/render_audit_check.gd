extends "res://tests/check_case.gd"

## render_audit_check - an audit run's show audit ([RenderAudit]). It holds:
##
## - a format that answers the audit, a thing of it in front of the eye, sampled frame by frame: a steady show leaves `{audited:
##   true}` and no findings;
## - the same thing whipped across the frame: the file holds the finding before the run ends and whole after, and its line names
##   the rule, the thing, when and how much (control: the steady show has none);
## - findings ranked by how far past what each rule allows: the worst named first;
## - a format that answers no audit leaves `{audited: false}` and nothing found (the control);
## - an audit run, where nothing is drawn, is sampled after each frame's processing (its sampler, last of every node), writes how
##   far it is as it goes (`to`, steady) and its `length`, and says `done` only once it is finished whole (control: the file read
##   while it goes says not done);
## - a fur's strands (a one-instance multimesh) are measured in their mesh's box where they stand, with no graphics card as with
##   one (control: the renderer's own box, all a headless run had, is empty).
##
## The shows are handed in a frame at a time, but for the one its own sampler reads.
##
##   godot --headless --path . --script tests/export/render_audit_check.gd

const DIR := "user://render_audit_check"


## A format's stand-in: one box it works, its stage's camera the eye.
class Boxed extends Node3D:
	var box: MeshInstance3D

	func _init() -> void:
		box = MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(0.1, 0.1, 0.1)
		box.mesh = m
		add_child(box)

	func audit_things() -> Dictionary:
		return {"brush": {"node": box, "kind": "brush", "held": false}}


var _t := 0.0                    # the render's show time (a lambda reads a member as it is now, a local as it was)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	vp.own_world_3d = true
	root.add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	var fmt := Boxed.new()
	vp.add_child(fmt)
	# steady: the box drifts a little a meter in front of the eye
	var steady := _render(fmt, DIR.path_join("steady.json"), func(t: float) -> Vector3: return Vector3(0.02 * sin(t), 0.0, -1.0), false)
	_ok(bool((steady["after"] as Dictionary).get("audited", false)) and (steady["after"]["findings"] as Array).is_empty()
		and int(steady["after"]["frames"]) > 100,
		"a steady show: audited, nothing found over %d frames" % int(steady["after"]["frames"]))
	# whipped: across the frame at 4 m/s, a second in
	var whipped := _render(fmt, DIR.path_join("whipped.json"),
		func(t: float) -> Vector3: return Vector3(-0.6 + clampf(t - 1.0, 0.0, 0.3) * 4.0, 0.0, -1.5), true)
	var lines := _lines(whipped["after"])
	var line := " | ".join(lines)
	_ok(not ((whipped["during"] as Dictionary).get("findings", []) as Array).is_empty(),
		"the finding is in the file while the run goes on (%d)"
			% ((whipped["during"] as Dictionary).get("findings", []) as Array).size())
	_ok(line.contains("Too fast") and line.contains("brush") and line.contains("0:01") and line.contains("m/s")
		and _lines(steady["after"]).is_empty(),
		"its line names the rule, the thing, when and how much: %s (control: the steady show has none)" % line)
	# ranked: a finding far past its rule named before one just past its own
	var ranked := _lines({"audited": true, "frames": 10, "findings": [
		{"rule": "speed", "things": ["a"], "at": 1.0, "worst": 1.6},
		{"rule": "through", "things": ["b", "c"], "at": 2.0, "worst": 3.0}]})
	_ok(ranked.size() == 2 and ranked[0].begins_with("Through") and ranked[1].begins_with("Too fast"),
		"the worst past its rule is named first: %s" % " | ".join(ranked))
	# a format that answers no audit
	var plain := Node3D.new()
	vp.add_child(plain)
	var none_path := DIR.path_join("none.json")
	var none := RenderAudit.new(plain, none_path, func() -> float: return 0.0)
	none.watch(root)
	none.finish()
	var said := RenderAudit.read(none_path)
	_ok(not said.is_empty() and not bool(said.get("audited", true)) and RenderAudit.ranked(said).is_empty(),
		"the control: a format that answers no audit leaves {audited: false} and nothing found")
	# an audit run: sampled as frames are processed, its progress written as it goes
	var run_path := DIR.path_join("run.json")
	var run := RenderAudit.new(fmt, run_path, func() -> float: return _t)
	run.length = 12.0
	run.watch(root)
	var sampler: Node = null
	for c: Node in root.get_children():
		if c.get("audit") == run:
			sampler = c
	var last := sampler != null and sampler.process_priority > 1000000
	for i in 90:
		_t = float(i) / 30.0
		fmt.box.position = Vector3(0.0, 0.0, -1.0)
		await process_frame
		if i == 70:
			run._wrote_at = -1000000
	var going := RenderAudit.read(run_path)
	run.finish()
	await process_frame
	var ran := RenderAudit.read(run_path)
	_ok(last and int(ran.get("frames", 0)) >= 80
		and float(going.get("to", 0.0)) > 2.0 and not bool(going.get("done", true)),
		"an audit run is sampled as its frames are processed (%d frames), its progress written as it goes (to %.1f s, not done)"
			% [int(ran.get("frames", 0)), float(going.get("to", 0.0))])
	_ok(bool(ran.get("done", false)) and is_equal_approx(float(ran.get("length", 0.0)), 12.0)
		and (sampler == null or not is_instance_valid(sampler) or sampler.is_queued_for_deletion()),
		"...and finished whole it says done, with the show's length, its sampler gone")
	# a fur's strands, measured with no graphics card
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var strip := BoxMesh.new()
	strip.size = Vector3(0.2, 0.1, 0.1)
	mm.mesh = strip
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var hair := MultiMeshInstance3D.new()
	hair.multimesh = mm
	vp.add_child(hair)
	var box: AABB = RigSamples._drawn_box(hair)
	_ok(box.size.is_equal_approx(Vector3(0.2, 0.1, 0.1)) and hair.get_aabb().size == Vector3.ZERO,
		"a fur's strands are measured in their mesh's box (%s; control: the renderer's own, headless, %s)"
			% [box, hair.get_aabb()])
	Files.remove_tree(DIR)
	print("render_audit_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


static func _lines(found: Dictionary) -> PackedStringArray:
	return PackedStringArray(RenderAudit.ranked(found).map(func(f: Dictionary) -> String: return RenderAudit.line_of(f)))


## Four seconds of [param fmt] rendered at 30 frames a second, its box where [param at] says at each moment, audited into [param
## path]: `{during, after}` - the file read at 3.3 s, once a finding a second in has closed (when [param mid] asks) and after the
## render ends.
func _render(fmt: Boxed, path: String, at: Callable, mid: bool) -> Dictionary:
	var audit := RenderAudit.new(fmt, path, func() -> float: return _t)
	var during := {}
	for i in 121:
		_t = float(i) / 30.0
		fmt.box.position = at.call(_t)
		# (four seconds of show pass in less than the time between two writes)
		if i == 100:
			audit._wrote_at = -1000000
		audit._frame()
		if mid and i == 100:
			during = RenderAudit.read(path)
	audit.finish()
	return {"during": during, "after": RenderAudit.read(path)}

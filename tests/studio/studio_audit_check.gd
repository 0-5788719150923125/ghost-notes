extends Node

## studio_audit_check - the studio's show audited ([ShowAudit], sampled by [RigSamples]): the fixture show
## (studio_audit_probe.gd's [constant FIXTURE], the fixture props) driven over its whole time headless, 30 frames a second. It
## holds:
##
## - the studio answers the audit: every thing of its set sampled, the eye its camera, the blocks and the brush held while an act
##   has them and nothing held before the first act (control: a node that answers no audit gives no frame);
## - the fixture show breaks none of `through`, `eye`, `speed`, `accel`, `reverse`, `pop`, `still` and `unison`: the blocks rest,
##   stack, are carried and meet by the make's measured box, and the brush goes round the windscreen to the lens and back;
## - controls that must fail, each laid over the same show as it plays: a block driven through the eye is found (`eye`), the two
##   blocks given one motion are found (`unison`), and the top block set into the other as they are knocked is found (`through`).
##
##   tests/run_boot_probe.sh tests/studio/studio_audit_check.gd 300

const PROBE := preload("res://tests/studio/studio_audit_probe.gd")
## Where the fixture props are kept for the run: a folder of the test's own on the project's real disk.
const HOME := "res://dist/studio_audit_check"
## The rules the fixture show holds.
const HELD := ["through", "eye", "speed", "accel", "reverse", "pop", "still", "unison"]
## How far behind the first block, as the eye looks, the second is set while the two are given one motion (m): where the eye sees
## both.
const BEHIND := 0.12

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	var was_root := Library.root
	var home := ProjectSettings.globalize_path(HOME)
	DirAccess.make_dir_recursive_absolute(home)
	if not FileAccess.file_exists(home.path_join(".gdignore")):
		FileAccess.open(home.path_join(".gdignore"), FileAccess.WRITE).close()
	var show := PROBE.fixture_show(home.path_join("library"))
	var st := PROBE.mount(self, show)
	var studio: Format = st["studio"]
	var stood: bool = await PROBE.stand(st, get_tree())
	_ok(stood, "the studio stands and its acts are made")
	if not stood:
		await _end(st, was_root)
		return
	var plain := Node.new()
	_ok(RigSamples.new().frame(plain, 0.0).is_empty() and RigSamples.answers(studio),
		"the studio answers the audit (control: a plain node does not)")
	plain.free()
	var knock := -1
	for i in (studio.part(HandsPart) as HandsPart)._acts.size():
		if String(((studio.part(HandsPart) as HandsPart)._acts[i] as Dictionary)["verb"]) == "knock":
			knock = i
	_ok(knock >= 0 and (studio.part(HandsPart) as HandsPart)._t0[knock] < INF, "the fixture's knock is placed (at %.1f s)"
		% ((studio.part(HandsPart) as HandsPart)._t0[knock] if knock >= 0 else -1.0))
	if knock < 0:
		await _end(st, was_root)
		return
	# the stretches the controls are laid over: the blocks up in front of the microphone, knocked and then scraped
	var at_eye := Vector2((studio.part(HandsPart) as HandsPart)._t0[knock] + 3.5, (studio.part(HandsPart) as HandsPart)._t0[knock]
		+ 4.5)
	var as_one := Vector2((studio.part(HandsPart) as HandsPart)._t0[knock] + 3.0, (studio.part(HandsPart) as HandsPart)._t0[knock]
		+ 8.0)
	var samples := RigSamples.new()
	var clean := ShowAudit.new()
	var eye_control := ShowAudit.new()
	var one_control := ShowAudit.new()
	var into_control := ShowAudit.new()
	var seen := {"frames": 0, "things": 0, "eyes": 0, "held_block": 0, "held_brush": 0, "held_early": 0}
	var moved := {"block_a": 0.0, "block_b": 0.0}
	var last := {}
	var leader := [""]
	var first_act := (studio.part(HandsPart) as HandsPart)._t0[0] if not (studio.part(HandsPart) as HandsPart)._t0.is_empty() \
		else INF
	var rigs: Dictionary = studio.world_set["rigs"]
	var ok: bool = await PROBE.drive(st, 0.0, PROBE.end_of(st), 30.0, get_tree(), func(t: float) -> void:
		var f := samples.frame(studio, t)
		clean.add(f)
		var things: Dictionary = f["things"]
		seen["frames"] = int(seen["frames"]) + 1
		seen["things"] = maxi(int(seen["things"]), things.size())
		seen["eyes"] = int(seen["eyes"]) + (1 if f.has("eye") else 0)
		for k in ["block_a", "block_b", "brush"]:
			if things.has(k) and bool((things[k] as Dictionary)["held"]):
				seen["held_brush" if k == "brush" else "held_block"] = int(seen["held_brush" if k == "brush" else "held_block"]) \
					+ 1
				if t < first_act:
					seen["held_early"] = int(seen["held_early"]) + 1
		# the block that moves more in the second before the blocks are given one motion leads it
		if t >= as_one.x - 1.0 and t < as_one.x:
			for k in moved:
				var p := (rigs[k] as PropRig).node.global_position
				if last.has(k):
					moved[k] = float(moved[k]) + p.distance_to(last[k])
				last[k] = p
		# a block driven through the eye
		if t >= at_eye.x and t <= at_eye.y and f.has("eye"):
			var eye: Transform3D = (f["eye"] as Dictionary)["xf"]
			eye_control.add(_moved_to(studio, samples, t, "block_a", Transform3D(eye.basis, eye * Vector3(0.0, -0.01, -0.03))))
		else:
			eye_control.add(f)
		# the top block set into the other, as far as half the block is tall
		if t >= at_eye.x and t <= at_eye.y:
			var under: Node3D = (rigs["block_b"] as PropRig).node
			var into: Transform3D = under.global_transform.translated(under.global_transform.basis.y.normalized()
				* HandsPart.pair_box("studio").size.y * 0.5)
			into_control.add(_moved_to(studio, samples, t, "block_a", into))
		else:
			into_control.add(f)
		# the two blocks moving as one
		if t >= as_one.x and t <= as_one.y:
			if leader[0] == "":
				leader[0] = "block_a" if float(moved["block_a"]) >= float(moved["block_b"]) else "block_b"
			var lead: Node3D = (rigs[leader[0]] as PropRig).node
			var other := "block_b" if leader[0] == "block_a" else "block_a"
			var look: Vector3 = -((f["eye"] as Dictionary)["xf"] as Transform3D).basis.z if f.has("eye") else Vector3.FORWARD
			one_control.add(_moved_to(studio, samples, t, other, lead.global_transform.translated(look.normalized() * BEHIND)))
		else:
			one_control.add(f))
	_ok(ok, "the fixture show plays to its end, every act's motion made in time")
	_ok(int(seen["eyes"]) == int(seen["frames"]) and int(seen["things"]) == rigs.size(),
		"every frame sees through the studio's camera and samples every thing of its set (%d of %d)"
			% [int(seen["things"]), rigs.size()])
	_ok(int(seen["held_block"]) > 0 and int(seen["held_brush"]) > 0 and int(seen["held_early"]) == 0,
		"the blocks and the brush are held while an act has them (%d and %d frames), nothing before the first act"
			% [int(seen["held_block"]), int(seen["held_brush"])])
	for rule in HELD:
		_ok(clean.of(rule).is_empty(), "the fixture show breaks no `%s`" % rule)
	print(clean.report())
	var eyed := eye_control.of("eye").filter(func(x: Dictionary) -> bool: return (x["things"] as Array).has("block_a"))
	_ok(not eyed.is_empty(), "control: a block driven through the eye is found%s"
		% (" (%s)" % String((eyed[0] as Dictionary)["say"]) if not eyed.is_empty() else ""))
	var sunk := into_control.of("through").filter(func(x: Dictionary) -> bool: return (x["things"] as Array).has("block_a") and (x["things"] as Array).has("block_b"))
	_ok(not sunk.is_empty(), "control: the top block set into the other is found%s"
		% (" (%s)" % String((sunk[0] as Dictionary)["say"]) if not sunk.is_empty() else ""))
	var paired := one_control.of("unison")
	_ok(not paired.is_empty(), "control: the two blocks given one motion are found (%s leading%s)" % [leader[0],
		", %.3f alike" % float((paired[0] as Dictionary)["worst"]) if not paired.is_empty() else ""])
	await _end(st, was_root)


## A frame of the studio at [param t] with thing [param key] stood at [param xf] (the world) for it alone, then put back where the
## studio stood it.
static func _moved_to(studio: Format, samples: RigSamples, t: float, key: String, xf: Transform3D) -> Dictionary:
	var n: Node3D = ((studio.world_set["rigs"] as Dictionary)[key] as PropRig).node
	var keep := n.transform
	n.global_transform = xf
	var f := samples.frame(studio, t)
	n.transform = keep
	return f


func _end(st: Dictionary, was_root: String) -> void:
	PROBE.release(st)
	var things := ThingLibrary.dir()
	for f in DirAccess.get_files_at(things):
		DirAccess.remove_absolute(things.path_join(f))
	Library.root = was_root
	for _i in 3:
		await get_tree().process_frame
	print("studio_audit_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(1 if _fails > 0 else 0)

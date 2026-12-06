extends Node

## What the eye sees in the comic format, measured on the output (points nailed to the open book, seen by its eye frame to frame)
## rather than on the shots planned.
##
##   tests/run_boot_probe.sh tests/format/comic_motion_check.gd 400 --seed 2491232026
##
## The seed is pinned (check.sh passes it from the line above): with no audio every run would roll a different show and the
## numbers could not be compared across builds. The show's clock runs as the frames are driven ([method _clock]).
##
## comic_camera_check measures the shots and comic_look_probe single frames; what lives between frames shows up as screen
## displacement of the points:
##   TELEPORTS  a single frame displacing far more than the frames either side: a jump. None may happen - every channel of the
##              book's camera is followed ([CameraFollow]); the count's control is a made-up run with one jump in it.
##   HELD       the share of frames whose displacement is under a stillness threshold.
##   ARRIVED    how long after a cut the picture comes to rest on the panel; most shots must arrive before the next cut.
##   REVERSALS  changes of direction of the book's size on screen, with whether a hold separated them (printed).
##
## It also asserts, each with a control that must fail: a second attach on the same seed plays the same camera, frame for frame
## ([method _check_reattach]), and a session's end makes nothing - no scene cast, no viewport left running, no pick made through
## a Director already detached ([method _check_release]).

var _fails: Array = []
var v: Format = null
var cam: BookFramingPart = null
var frames: FramedScenesPart = null
## Seconds of camera driven per setting, at FPS: long enough to contain several Director holds at the default
## pacing, short enough to share a machine.
const SECONDS := 45.0
const FPS := 30.0
## The Camera slider settings compared.
const LEVELS := [0.0, 1.0, 2.0]
## A teleport is a spike: one frame displacing at least this much of the frame, with quiet frames either side.
const TELEPORT := 0.04
const TELEPORT_QUIET := 0.01
## Held when it moves less than this share of the frame's short side per frame; arrived once held this many frames running.
const STILL := 0.0015
const SETTLED := 6
## Frames the camera must be held for before a change of zoom direction counts as separated, and how far the book's size on
## screen must travel one way before a change of direction is one.
const HOLD_FRAMES := 15
const ZOOM_DEADBAND := 0.02
## The reattach check: frames driven after each attach, and a Director cut every so many of them (enough to reach a page turn).
const REATTACH_FRAMES := 360
const REATTACH_CUT := 40


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(320, 180)
	stage.own_world_3d = true
	add_child(stage)
	# The book's life, on no footage: an imported clip is warmed a window at a time, so the author's library would make two
	# attaches differ.
	Films.use_for_test([], 0.0)
	Director.detach()
	v = Format.make("comic")
	v.mount(stage)
	Director.attach(stage, v)
	_take_parts()
	_check_count()
	var was := Director.camera
	for sev: float in LEVELS:
		Director.set_camera(sev)
		Director.detach()
		Director.attach(stage, v)
		_drive(sev)
	Director.set_camera(2.0)
	_check_reattach(stage)
	_check_release(stage)
	Director.set_camera(was)
	Director.detach()
	stage.queue_free()
	for _i in 3:
		await get_tree().process_frame
	if _fails.is_empty():
		print("comic_motion_check: ALL OK")
	else:
		for f: Variant in _fails:
			print("comic_motion_check: FAIL - %s" % f)
	# End here, once the verdict is printed: the engine's own shutdown after freeing real scenes dies or hangs
	# (tests/run_scene_smoke.sh). A SIGKILL on ourselves, as main._shutdown does, skips it. check.sh reads the
	# verdict from the log, never the exit code.
	OS.kill(OS.get_process_id())


func _take_parts() -> void:
	cam = v.part_by("book_framing") as BookFramingPart
	frames = v.part_by("framed_scenes") as FramedScenesPart


## The teleport count's control: a run of quiet frames with one jump in it counts one; the same run smoothed counts none.
func _check_count() -> void:
	var jumped: Array = []
	var smooth: Array = []
	for i in 60:
		jumped.append(0.2 if i == 30 else 0.002)
		smooth.append(0.002)
	if _teleports(jumped) != 1 or _teleports(smooth) != 0:
		_fails.append("control: the teleport count missed a jump (%d) or saw one in a quiet run (%d)"
			% [_teleports(jumped), _teleports(smooth)])


## A second attach on the same seed plays the same camera; the control, a camera that keeps what the last session left
## ([StuckCamera]), plays another.
func _check_reattach(stage: SubViewport) -> void:
	var a := _attached_run(stage)
	var b := _attached_run(stage)
	var at := _first_difference(a, b)
	print("  attached twice on seed %d, %d frames, a cut every %d -> %s"
		% [Director.session_seed(), REATTACH_FRAMES, REATTACH_CUT,
			"the same camera" if at < 0 else "a different camera from frame %d" % at])
	if at >= 0:
		_fails.append("a second attach on the same seed played another camera (from frame %d)" % at)
	_use_camera(stage, StuckCamera.new())
	var c := _attached_run(stage)
	var d := _attached_run(stage)
	_use_camera(stage, BookFramingPart.new())
	var ctl := _first_difference(c, d)
	print("  ...and with the camera's reset skipped -> %s"
		% ("the same camera" if ctl < 0 else "a different camera from frame %d" % ctl))
	if ctl < 0:
		_fails.append("control: a camera never reset played the same show twice - the reattach check sees nothing")


func _use_camera(stage: SubViewport, made: BookFramingPart) -> void:
	v.use_part("book_framing", made)
	made.mount(stage)
	cam = made


## Attach afresh and drive REATTACH_FRAMES frames, the Director cutting every REATTACH_CUT: a line a frame of the reading and
## what the eye sees.
func _attached_run(stage: SubViewport) -> Array:
	Director.detach()
	Director.attach(stage, v)
	var dt := 1.0 / FPS
	var out: Array = []
	var lay: PanelsLayout = frames.book_layout()
	for i in REATTACH_FRAMES:
		Director._elapsed += dt
		if i > 0 and i % REATTACH_CUT == 0:
			Director._begin_transition()
		_clock(float(i + 1) * dt)
		v.advance(Spectrum.current, dt, 0.0)
		out.append(_line(lay))
	return out


## One frame of a run: the reading, where the eye stands and what it sees.
func _line(lay: PanelsLayout) -> PackedFloat64Array:
	var xf := v.world_camera.global_transform
	var out := PackedFloat64Array([lay.spread_i, lay.read])
	for x: Variant in [xf.origin, xf.basis.x, xf.basis.y, xf.basis.z]:
		out.append_array([x.x, x.y, x.z])
	for q in _grid():
		out.append_array([q.x, q.y])
	return out


## The first frame two runs disagree on by more than SAME (the eye's look is worked out again each frame from the last, so
## its last bits differ), or -1.
const SAME := 1e-3

func _first_difference(a: Array, b: Array) -> int:
	for i in mini(a.size(), b.size()):
		var x: PackedFloat64Array = a[i]
		var y: PackedFloat64Array = b[i]
		if x.size() != y.size():
			return i
		for k in x.size():
			if absf(x[k] - y[k]) > SAME:
				return i
	return -1 if a.size() == b.size() else mini(a.size(), b.size())


## A session's end makes nothing, released twice as main releases it; the control, frames whose release opens the next
## spread ([LeakyFrames]), is caught.
func _check_release(stage: SubViewport) -> void:
	var found := _teardown(stage, v, frames)
	print("  a session torn down as main tears one down -> %s" % ("nothing made" if found.is_empty() else "; ".join(found)))
	for f: Variant in found:
		_fails.append(f)
	var lf := Format.make("comic")
	var leaky := LeakyFrames.new()
	lf.use_part("framed_scenes", leaky)
	lf.mount(stage)
	var ctl := _teardown(stage, lf, leaky)
	print("  ...and a format whose release opens a spread -> %s" % ("nothing made" if ctl.is_empty() else "; ".join(ctl)))
	if ctl.is_empty():
		_fails.append("control: a release that casts a spread passed the teardown check")
	lf.queue_free()


func _teardown(stage: SubViewport, f: Format, fr: FramedScenesPart) -> Array:
	Director.detach()
	Director.attach(stage, f)
	for _i in 30:
		f.advance(Spectrum.current, 1.0 / FPS, 0.0)
	Director.detach()               # the first release, through the Director
	var out: Array = []
	var held := 0
	for sc: Variant in fr._cast:
		if sc != null and is_instance_valid(sc) and not (sc as Node).is_queued_for_deletion():
			held += 1
	if held > 0:
		out.append("the format still holds %d cast scene(s) after its session ended" % held)
	var running := 0
	for c in fr.get_children():
		if c is SubViewport and (c as SubViewport).render_target_update_mode != SubViewport.UPDATE_DISABLED:
			running += 1
	if running > 0:
		out.append("%d panel viewport(s) still running after release" % running)
	f.release()                     # ...and again, as main._clear_stage does
	if Director._index != -1 or not Director._kind_last.is_empty():
		out.append("a second release minted a scene through the detached Director")
	return out


## Drive the format for SECONDS, the Director cutting when its hold is up, and report what the picture did.
func _drive(sev: float) -> void:
	var dt := 1.0 / FPS
	var prev := PackedVector2Array()
	var moves: Array = []
	var areas: Array = []
	var cuts := 0
	Director._elapsed = 0.0
	var due := Director.hold_remaining()
	var shot_at := 0.0
	var arrivals: Array = []
	var shots := 0
	var never := 0
	var arrived := true
	var still := 0
	for i in int(SECONDS / dt):
		Director._elapsed += dt
		if Director._elapsed >= due:
			Director._begin_transition()
			if Director._transitioning:
				_fails.append("camera %.2f: the comic declined a handover and the Director built a scene" % sev)
				return
			due = Director.hold_remaining()
			cuts += 1
			shots += 1
			if not arrived:
				never += 1
			arrived = false
			still = 0
			shot_at = float(i) * dt
		_clock(float(i + 1) * dt)
		v.advance(Spectrum.current, dt, 0.0)
		var q := _grid()
		if q.size() == prev.size() and q.size() > 0:
			var ds: Array = []
			for k in q.size():
				ds.append(q[k].distance_to(prev[k]))
			ds.sort()
			var m := float(ds[ds.size() / 2])
			moves.append(m)
			areas.append(_spread_px(q))
			still = still + 1 if m < STILL else 0
			if not arrived and still >= SETTLED and float(i) * dt - shot_at > 0.2:
				arrived = true
				arrivals.append(float(i) * dt - shot_at - float(SETTLED) * dt)
		prev = q
	if moves.size() < 10:
		_fails.append("camera %.2f produced no measurable picture" % sev)
		return
	if cuts < 2:
		_fails.append("camera %.2f: only %d Director cuts in %.0fs - the run is not exercising them" % [sev, cuts, SECONDS])
	var mean := 0.0
	var lo := INF
	var hi := 0.0
	for a: Variant in arrivals:
		mean += float(a)
		lo = minf(lo, float(a))
		hi = maxf(hi, float(a))
	mean /= maxf(1.0, float(arrivals.size()))
	print("  camera %.2f over %.0fs, %d cuts: arrived in %.1fs mean (%.1f-%.1f), %d of %d never arrived"
		% [sev, SECONDS, cuts, mean, 0.0 if lo == INF else lo, hi, never, shots])
	if shots > 0 and float(never) / float(shots) > 0.5:
		_fails.append("camera %.2f: %d of %d shots never came to rest" % [sev, never, shots])
	_report(sev, moves, areas)


func _report(sev: float, moves: Array, areas: Array) -> void:
	var sorted := moves.duplicate()
	sorted.sort()
	var med: float = float(sorted[sorted.size() / 2])
	var p99: float = float(sorted[int(float(sorted.size()) * 0.99)])
	var worst: float = float(sorted[sorted.size() - 1])
	var jumps := _teleports(moves)
	var held := 0
	for m: Variant in moves:
		if float(m) < STILL:
			held += 1
	var dir := 0
	var since_hold := 0
	var flips := 0
	var unheld := 0
	var anchor: float = float(areas[0])
	for i in range(1, areas.size()):
		if float(moves[i]) < STILL:
			since_hold += 1
		var travel: float = (float(areas[i]) - anchor) / maxf(float(areas[i]), 1e-4)
		if absf(travel) < ZOOM_DEADBAND:
			continue
		var nd := 1 if travel > 0.0 else -1
		anchor = float(areas[i])
		if dir != 0 and nd != dir:
			flips += 1
			if since_hold < HOLD_FRAMES:
				unheld += 1
			since_hold = 0
		dir = nd
	print("      median %.5f  p99 %.5f  worst %.5f of frame" % [med, p99, worst])
	print("      teleports %d   held %.0f%%   zoom reversals %d (%d without a hold between)"
		% [jumps, 100.0 * float(held) / float(moves.size()), flips, unheld])
	if jumps > 0:
		_fails.append("camera %.2f: the picture jumped %d time(s) - a channel of the camera is not followed (at %s s)"
			% [sev, jumps, ", ".join(_teleport_frames(moves).map(func(i: int) -> String: return "%.2f" % (float(i) / FPS)))])


## The show's clock at [param t]: a show that plays has a clock that runs, and the book's camera holds on its look while it
## stands at 0 ([PageCameraPart]).
func _clock(t: float) -> void:
	Spectrum.current.time = t


## Single loud frames between quiet ones in [param moves].
func _teleports(moves: Array) -> int:
	return _teleport_frames(moves).size()


## The frames of [param moves] that are single loud ones between quiet ones.
func _teleport_frames(moves: Array) -> Array:
	var out: Array = []
	for i in range(1, moves.size() - 1):
		if float(moves[i]) >= TELEPORT and float(moves[i - 1]) <= TELEPORT_QUIET and float(moves[i + 1]) <= TELEPORT_QUIET:
			out.append(i)
	return out


## Points nailed to the open book (both pages, the book's own units), seen by its eye, in shares of the frame's short side;
## none where one is behind the eye.
func _grid() -> PackedVector2Array:
	var eye: Camera3D = v.world_camera
	var size := Vector2(eye.get_viewport().get_visible_rect().size)
	var short := minf(size.x, size.y)
	var book := (v.asked("the_bound_book") as OpenBook).node
	var out := PackedVector2Array()
	for iz in 3:
		for ix in 5:
			var w := book.global_transform * Vector3(-0.8 + 1.6 * float(ix) / 4.0, 0.0, -0.5 + 0.5 * float(iz))
			if eye.is_position_behind(w):
				return PackedVector2Array()
			out.append(eye.unproject_position(w) / short)
	return out


func _spread_px(q: PackedVector2Array) -> float:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in q:
		lo = lo.min(p)
		hi = hi.max(p)
	return (hi - lo).length()


## The control for [method _check_reattach]: a camera that keeps what the last session left (its pose, its shots' walk).
class StuckCamera extends BookFramingPart:
	func begin_session() -> void:
		pass


## The control for [method _check_release]: a release that opens the next spread at once.
class LeakyFrames extends FramedScenesPart:
	func release() -> void:
		super()
		(book_layout() as PanelsLayout).open(String(setting("layout")), feed.session_seed())
		_turn(0)

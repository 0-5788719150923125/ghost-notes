extends Node

## Does the Camera knob move the comic's shots along one axis, is the angle's walk bounded, is footage seen whole, and is the
## panel being read always running?
##
##   tests/run_boot_probe.sh tests/format/comic_camera_check.gd 120
##
## Needs a real boot (it reaches Director and Settings) but not a real renderer: it reads the shots the book's framing draws
## ([BookFramingPart] framing a book of frames by its `panels` row of [Cameras]) and where its eye puts a panel, before anything
## draws. How the camera moves on screen is tests/format/comic_motion_check.gd's.
##
## Holds, each two-sided:
## - the shot-to-shot swing and the spread of framings grow with Camera, and at Camera 0 the angle never walks and every shot is
##   framed alike;
## - the walk stays within twice the row's `swing` at every setting;
## - footage being read is seen whole (its frame inside the picture), where the same frame as a scene is framed on its height
##   and may overflow;
## - every frame of a freshly cast spread, read in turn while every one is cold, is running as it is read.

var _fails: Array = []
var cam: BookFramingPart = null
var frames: FramedScenesPart = null
## How many shots to draw per setting (arithmetic, so cheap).
const SHOTS := 600
## The Camera settings compared: the ends of Director's range and the tuned middle.
const LEVELS := [0.0, 1.0, 2.0]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(320, 180)
	stage.own_world_3d = true
	add_child(stage)
	Films.use_for_test([], 0.0)  # no footage: the author's library is not this check's
	Director.detach()
	var v: Format = Format.make("comic")
	v.mount(stage)
	Director.attach(stage, v)
	Director.hold(true)          # nothing but this probe advances the reading
	cam = v.part_by("book_framing") as BookFramingPart
	frames = v.part_by("framed_scenes") as FramedScenesPart
	cam._take_row()
	var row := cam._row
	var was := Director.camera
	var swing: Array = []
	var spread: Array = []
	for sev: Variant in LEVELS:
		Director.set_camera(float(sev))
		var r := _measure(row, float(sev))
		swing.append(r["swing"])
		spread.append(r["spread"])
		print("  camera %.1f -> mean shot-to-shot swing %.2f deg, framings %.2f-%.2f of the frame's height, walk stayed within %.1f deg"
			% [sev, float(r["swing"]), float(r["lo"]), float(r["hi"]), float(r["worst"])])
		var bound := 2.0 * Cameras.value(row, "swing") * float(sev)
		if float(r["worst"]) > bound + 1e-4:
			_fails.append("camera %.1f: the walk reached %.2f deg, past its %.2f" % [sev, float(r["worst"]), bound])
	for i in LEVELS.size() - 1:
		if float(swing[i + 1]) <= float(swing[i]):
			_fails.append("swing did not grow from camera %.1f to %.1f (%.3f -> %.3f deg)"
				% [LEVELS[i], LEVELS[i + 1], swing[i], swing[i + 1]])
		if float(spread[i + 1]) <= float(spread[i]):
			_fails.append("the framings' spread did not grow from camera %.1f to %.1f (%.3f -> %.3f)"
				% [LEVELS[i], LEVELS[i + 1], spread[i], spread[i + 1]])
	if float(swing[0]) > 1e-6 or float(spread[0]) > 1e-6:
		_fails.append("camera 0 still walked %.4f deg a shot and framed %.4f apart" % [swing[0], spread[0]])
	Director.set_camera(1.0)
	_check_film_fit(v, row)
	_check_focal_live()
	Director.set_camera(was)
	Director.hold(false)
	Director.detach()
	stage.queue_free()
	for _i in 3:
		await get_tree().process_frame
	if _fails.is_empty():
		print("comic_camera_check: ALL OK")
	else:
		for f: Variant in _fails:
			print("comic_camera_check: FAIL - %s" % f)
	# End here, once the verdict is printed: the engine's own shutdown after freeing real scenes dies or hangs
	# (tests/run_scene_smoke.sh). A SIGKILL on ourselves, as main._shutdown does, skips it. check.sh reads the
	# verdict from the log, never the exit code.
	OS.kill(OS.get_process_id())


## Draw SHOTS shots at Camera [param sev]: the mean change of the angle's walk, its farthest, and the framings' range.
func _measure(row: Dictionary, sev: float) -> Dictionary:
	cam.shots.walk = 0.0
	var swing := 0.0
	var worst := 0.0
	var lo := INF
	var hi := -INF
	for n in SHOTS:
		var before := cam.shots.walk
		cam.shots.draw(10000 + n, row, sev)
		swing += absf(cam.shots.walk - before)
		worst = maxf(worst, absf(cam.shots.walk))
		lo = minf(lo, cam.shots.fill)
		hi = maxf(hi, cam.shots.fill)
	return {"swing": swing / float(SHOTS), "worst": worst, "lo": lo, "hi": hi, "spread": hi - lo}


## The widest frame of a spread fitted as footage and as a scene, its corners seen by the book's own eye from where the fit puts
## it: as footage all four inside the picture.
func _check_film_fit(v: Format, row: Dictionary) -> void:
	var lay: PanelsLayout = frames.book_layout()
	lay.turn(7)
	var wide := 0
	for i in lay.frames.size():
		if lay.aspect_of(i) > lay.aspect_of(wide):
			wide = i
	var rect: Rect2 = lay.frames[wide]["rect"]
	var page := lay.page_of(wide)
	var eye: Camera3D = v.world_camera
	eye.fov = Cameras.value(row, "lens")
	var out := {}
	for whole: Variant in [false, true]:
		cam.shots.fill = Cameras.value(row, "close")
		var pitch := 62.0
		var d := cam.shots.far(rect.size / BookLayout.PAGE.x, pitch, whole, eye.fov, cam._frame_aspect())
		var mid := FramedScenesPart.page_point(page, rect.get_center())
		var dir := Vector3(0.0, sin(deg_to_rad(pitch)), cos(deg_to_rad(pitch)))
		eye.global_position = mid + dir * d
		eye.look_at(mid, Vector3.UP)
		var view := Vector2(eye.get_viewport().get_visible_rect().size)
		var worst := 0.0
		for q: Variant in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
			var s := eye.unproject_position(FramedScenesPart.page_point(page, q))
			worst = maxf(worst, maxf(absf(s.x - view.x * 0.5) / (view.x * 0.5), absf(s.y - view.y * 0.5) / (view.y * 0.5)))
		out[whole] = worst
	print("  widest panel (aspect %.2f): as a scene it reaches %.2f of the half-frame, as footage %.2f"
		% [lay.aspect_of(wide), out[false], out[true]])
	if float(out[true]) > 1.0:
		_fails.append("footage being read is cropped by the frame (it reaches %.2f of the half-frame)" % float(out[true]))
	if float(out[false]) <= float(out[true]):
		_fails.append("control: the frame as a scene is framed no closer than as footage (%.2f, %.2f) - the fit saw nothing"
			% [out[false], out[true]])


## Every frame of a fresh spread cast, none drawn yet, read in turn: the one read runs.
func _check_focal_live() -> void:
	frames._turn(11)
	var lay: PanelsLayout = frames.book_layout()
	for i in lay.frames.size():
		frames._cast_frame(i)
	var shown: Array = [lay.spread_i * 2, lay.spread_i * 2 + 1]
	var missed := 0
	for i in lay.frames.size():
		lay.read = i
		frames._run(shown)
		if not frames._live.has(i):
			missed += 1
	print("  every panel of a freshly cast %d-panel spread read in turn -> focal frozen %d time(s)"
		% [lay.frames.size(), missed])
	if missed > 0:
		_fails.append("the panel being READ was frozen on %d of %d panels - its scene stops" % [missed, lay.frames.size()])
	# the control: a frame on a page the book does not show, warm and not read, is held
	var vp: SubViewport = frames._vp_of[0]
	frames._warm[vp] = FramedScenesPart.WARM
	lay.read = lay.frames.size() - 1
	frames._run([])
	if frames._live.has(0) and lay.frames.size() > 1:
		_fails.append("control: a warm frame on no page shown, not read, still runs - the check sees nothing")

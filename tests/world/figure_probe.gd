extends SceneTree

## Not a test (asserts nothing): a 3D figure ([FigureBuild]) posed ([FigureBody]) and drawn in flat color and ink, each shot a
## picture with nothing behind it (alpha), so a figure, a pose or the look can be judged by looking; with `--clip`, a run of poses
## played on twos (every picture held two frames at 24) as numbered pictures. Nothing is written but into `--out`.
##
##   env -u WAYLAND_SOCKET WAYLAND_DISPLAY=none xvfb-run -a -s "-screen 0 1280x1024x24" nice -n 19 godot --path . \
##       --log-file /scratch/figure.log --audio-driver Dummy --script tests/world/figure_probe.gd -- --figure DIR --out DIR \
##       [--shots a,b,c | --poses a,b [--yaw 28]] [--clip] [--size 1080] [--plain]
##
## `--poses` draws rows of data/figures/poses.json whole, standing on the lowest of its knees and feet ([method
## FigureBody.grounded]). `--plain` draws it uncut, its shade a light gray: a stand-in for a painter to paint over
## (rules/cartoon/poses.yaml).

## Each shot: its pose (gesture on its left unless `side`), where the camera stands round the figure (degrees, 0 in front of
## it, more toward its own left) and how much of it the picture holds (FRAMES).
const SHOTS := {
	"crossed": {"pose": "crossed", "yaw": 14.0, "frame": "full"},
	"cloak": {"pose": "explain_both", "yaw": -16.0, "frame": "full"},
	"behind": {"pose": "behind", "yaw": 35.0, "frame": "full"},
	"behind_back": {"pose": "behind", "yaw": 150.0, "frame": "full"},
	"explain": {"pose": "explain", "yaw": 38.0, "frame": "close"},
	"crossed_m": {"pose": "crossed", "yaw": 10.0, "frame": "medium"},
	"cloak_m": {"pose": "explain_both", "yaw": -12.0, "frame": "medium"},
	"behind_m": {"pose": "behind", "yaw": 32.0, "frame": "medium"},
	"g_crossed": {"pose": "crossed", "yaw": 28.0, "frame": "full"},
	"g_cloak": {"pose": "explain_both", "yaw": 28.0, "frame": "full"},
	"g_behind": {"pose": "behind", "yaw": 28.0, "frame": "full"},
	"g_explain": {"pose": "explain", "yaw": 28.0, "frame": "full"},
	"hips": {"pose": "hips", "yaw": -25.0, "frame": "full"},
	"chin": {"pose": "chin", "yaw": 20.0, "frame": "close"},
	"turn_0": {"pose": "stand", "yaw": 0.0, "frame": "full"},
	"turn_45": {"pose": "stand", "yaw": 45.0, "frame": "full"},
	"turn_90": {"pose": "stand", "yaw": 90.0, "frame": "full"},
	"turn_180": {"pose": "stand", "yaw": 180.0, "frame": "full"},
}
## How much of the figure a picture holds: the point looked at and the height held (meters), the camera's height.
const FRAMES := {
	"full": {"look": 0.86, "held": 1.9, "eye": 1.0},
	"medium": {"look": 1.12, "held": 1.15, "eye": 1.25},
	"close": {"look": 1.24, "held": 0.92, "eye": 1.36},
}
const FOV := 30.0
## The clip: each pose, how long it holds and how long the move into it takes (s).
const CLIP := [["stand", 0.6, 0.0], ["crossed", 1.2, 0.55], ["explain", 1.1, 0.6], ["explain_both", 1.0, 0.5],
	["behind", 1.2, 0.7], ["chin", 1.0, 0.6], ["stand", 0.6, 0.6]]
const CLIP_FPS := 24.0
## How far past its place a move goes before it settles (a share of the move).
const OVERSHOOT := 1.2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := _args()
	var folder := String(args.get("figure", ""))
	var out := String(args.get("out", ""))
	if folder.is_empty() or out.is_empty():
		print("figure_probe: --figure DIR --out DIR")
		quit(1)
		return
	var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("figure.json")))
	if not (spec is Dictionary):
		print("figure_probe: no figure.json in ", folder)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var t0 := Time.get_ticks_msec()
	var fig := FigureBuild.build(spec as Dictionary, folder)
	print("figure_probe: built in %d ms" % (Time.get_ticks_msec() - t0))
	if args.has("plain"):
		FigureBuild.plain(fig)
	var size := int(args.get("size", "1080"))
	var vp := SubViewport.new()
	vp.size = Vector2i(size, size)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	vp.add_child(fig["node"] as Node)
	var cam := Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	cam.current = true
	var rest: Dictionary = fig["rest"]
	if args.has("clip"):
		await _clip(fig, rest, vp, cam, out.path_join("clip"))
	else:
		var shots := SHOTS.duplicate()
		var names: Array = String(args.get("shots", "")).split(",", false) if args.has("shots") else SHOTS.keys()
		if args.has("poses"):
			names = []
			for q: String in String(args["poses"]).split(",", false):
				shots[q] = {"pose": q, "yaw": float(args.get("yaw", "28")), "frame": "full"}
				names.append(q)
		for n: Variant in names:
			var shot: Dictionary = shots[String(n)]
			var side := String(shot.get("side", "l"))
			var turns := FigureBody.pose(String(shot["pose"]), side, rest)
			FigureBuild.pose(fig, turns, FigureBody.hands(String(shot["pose"]), side))
			(fig["node"] as Node3D).position.y = FigureBody.grounded(rest, turns) / 100.0
			_aim(cam, float(shot["yaw"]), String(shot["frame"]))
			var img := await _shot(vp)
			img.save_png(out.path_join("%s.png" % n))
			print("figure_probe: ", out.path_join("%s.png" % n))
	quit(0)


# The clip's poses played on twos, each picture written twice (frame_NNNN.png).
func _clip(fig: Dictionary, rest: Dictionary, vp: SubViewport, cam: Camera3D, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	_aim(cam, 24.0, "medium")
	var frame := 0
	var from := FigureBody.pose("stand", "l", rest)
	var from_hands := FigureBody.hands("stand", "l")
	for step: Variant in CLIP:
		var name := String((step as Array)[0])
		var hold := float((step as Array)[1])
		var move := float((step as Array)[2])
		var to := FigureBody.pose(name, "l", rest)
		var to_hands := FigureBody.hands(name, "l")
		var span := move + hold
		var t := 0.0
		while t < span - 0.0001:
			var turns := {}
			for j: String in FigureBody.ORDER:
				var lag := float(FigureBody.joint(j, "lag", 0.0))
				var u := clampf((t - lag) / maxf(move, 0.001), 0.0, 1.0) if move > 0.0 else 1.0
				var a: Quaternion = from.get(j, Quaternion.IDENTITY)
				var b: Quaternion = to.get(j, Quaternion.IDENTITY)
				turns[j] = a.slerp(b, _ease(u))
			FigureBuild.pose(fig, turns, to_hands if t >= move * 0.5 else from_hands)
			var img := await _shot(vp)
			for k in 2:
				img.save_png(dir.path_join("frame_%04d.png" % frame))
				frame += 1
			t += 2.0 / CLIP_FPS
		from = to
		from_hands = to_hands
	print("figure_probe: %d frames in %s" % [frame, dir])


# A move's way at [param u] of its time: slow out, slow in, a little past its place before it settles.
func _ease(u: float) -> float:
	var s := u * u * (3.0 - 2.0 * u)
	var c := OVERSHOOT
	var v := s - 1.0
	return 1.0 + (c + 1.0) * v * v * v + c * v * v


func _aim(cam: Camera3D, yaw: float, frame: String) -> void:
	var f: Dictionary = FRAMES[frame]
	var dist := float(f["held"]) * 0.5 / tan(deg_to_rad(FOV * 0.5))
	var look := Vector3(0, float(f["look"]), 0)
	var y := deg_to_rad(yaw)
	cam.position = Vector3(sin(y) * dist, float(f["eye"]), cos(y) * dist)
	cam.look_at_from_position(cam.position, look, Vector3.UP)


func _shot(vp: SubViewport) -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()


func _args() -> Dictionary:
	var out := {}
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		var k := a[i].trim_prefix("--")
		if i + 1 < a.size() and not a[i + 1].begins_with("--"):
			out[k] = a[i + 1]
			i += 2
		else:
			out[k] = true
			i += 1
	return out

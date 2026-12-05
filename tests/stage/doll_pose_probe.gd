extends SceneTree

## Not a test (asserts nothing): a paper doll in every pose of data/dolls/poses.json, its gesture on its left and on its right,
## each named, written as one picture, so a pose or a doll can be judged by looking. The doll is the made one of
## tests/stage/doll_fixture.gd, or a cut one by name (read where it lies; nothing is written but the picture).
##
##   env -u WAYLAND_SOCKET WAYLAND_DISPLAY=none xvfb-run -a -s "-screen 0 1280x1024x24" nice -n 19 godot --path . \
##       --log-file /scratch/pose.log --audio-driver Dummy --script tests/stage/doll_pose_probe.gd -- --out /scratch/poses.png \
##       [--doll NAME] [--poses a,b,c] [--face left]

const DollFixture := preload("res://tests/stage/doll_fixture.gd")
const CELL := Vector2(250, 430)
const COLS := 8
const TALL := 340.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := _args()
	var doll: Doll
	var scratch := DirAccess.create_temp("ghost-doll-pose-probe")
	if args.has("doll"):
		doll = Doll.read_now(String(args["doll"]))
	else:
		doll = Doll.read_now(DollFixture.make(scratch.get_current_dir()))
	if not doll.ok():
		print("doll_pose_probe: ", doll.error)
		quit(1)
		return
	var names: Array = String(args.get("poses", "")).split(",", false) if args.has("poses") else DollBody.POSES.keys()
	var cells: Array = []
	for n: Variant in names:
		cells.append([String(n), "l"])
		cells.append([String(n), "r"])
	var rows := ceili(cells.size() / float(COLS))
	var vp := SubViewport.new()
	vp.size = Vector2i(int(CELL.x * COLS), int(CELL.y * rows))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.9, 0.86, 0.78)
	bg.size = Vector2(vp.size)
	vp.add_child(bg)
	for i in cells.size():
		var pose := String(cells[i][0])
		var side := String(cells[i][1])
		var corner := Vector2(i % COLS, i / COLS) * CELL
		var p := CartoonKeys.Pose.new()
		p.bones = DollBody.angles(pose, side, doll.shape)
		p.nears = DollBody.nears(pose, side)
		p.draws = DollBody.hands(pose, side)
		p.ats = DollBody.intents(pose, side)
		p.facing = String(args.get("face", "right"))
		var puppet := DollPuppet.new(doll)
		vp.add_child(puppet.build())
		puppet.pose(p, corner + Vector2(CELL.x * 0.5, CELL.y - 30.0), TALL)
		var label := Label.new()
		label.text = "%s (%s)" % [pose, "its left" if side == "l" else "its right"]
		label.position = corner + Vector2(10, 6)
		label.add_theme_color_override("font_color", Color(0.15, 0.12, 0.1))
		vp.add_child(label)
	for k in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := String(args.get("out", OS.get_cache_dir().path_join("doll_poses.png")))
	vp.get_texture().get_image().save_png(out)
	print("doll_pose_probe: wrote ", out)
	quit(0)


func _args() -> Dictionary:
	var out := {}
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		if a[i].begins_with("--") and i + 1 < a.size():
			out[a[i].trim_prefix("--")] = a[i + 1]
			i += 2
		else:
			i += 1
	return out

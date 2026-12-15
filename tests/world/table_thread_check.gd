extends "res://tests/probe_case.gd"

## The set dresser's table is built off the main thread ([method StoodAside.stand]). On a fixture of its own (an episode under
## its own root, a small table of two things):
##
##   - the same table: built on a worker, out of the tree, it stands every thing where a main-thread build
##     stands it, leaves off what that leaves off, names the same light, and photographs the same, pixel for
##     pixel - with the table's own light and without it (the lamp is aimed as look_at aims it).
##   - the app keeps drawing while it is built: several frames, none as long as the build - the control,
##     the same table built on the main thread, is one frame at least as long as the whole build. (Not
##     tighter: on a table this small the fixed costs are most of the build, and a GPU busy elsewhere
##     stretches a frame.)
##   - given back mid-build, the stage being built is dropped, never swapped in; and the preview stands a
##     table again afterward.
##   - a table played is built on a worker too: on a stage in the tree it leaves the tree to be built and comes back to its stage,
##     the app drawing all the while (several frames, none as long as the build), its table stood, its bake on a thread of its
##     own, its camera filming the stage.
##   - a table played and let go while it is still being built comes back to its stage: the wait for its build returns
##     ([method Workers.wait]). No control: a wait that leaves the rendering server's queue unflushed never returns, and the
##     run's timeout is its failure.
##   - a hidden window draws nothing: with the render loop off, as a minimized window leaves it, a picture still comes, the same
##     pixel for pixel as one taken while the app draws ([method PropStudio.render]) - the control, in that state not one frame is
##     drawn of itself.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/world/table_thread_check.gd 300
##
##   - a shelf that is no episode is stood and looked at through the same procedure, from its file alone.
##
## A boot probe (the format reaches the Director) on the GPU (a picture needs a real renderer).

const ROOT := "user://table_thread_check"

## A small set table: a lit candle and a stone, at the back, on a round top under one cloth.
const TABLE := {"materials": {"wax": {"kind": "wax", "color": "#e8dcc0"}, "slate": {"kind": "stone", "color": "#4a4a50"}},
	"top": {"shape": "round", "size": [120, 120], "material": "oak"},
	"layers": [{"name": "a cloth", "outline": "rect", "size": [90, 70], "fabric": "linen"}],
	"things": [
		{"name": "a pillar", "place": "back left",
			"parts": [{"shape": "lathe", "profile": [[0, 0], [2.4, 0], [2.4, 8], [0, 8]], "material": "wax", "wick": true}]},
		{"name": "a stone", "place": "back right", "parts": [{"shape": "ball", "size": [5, 3, 4], "material": "slate"}]}]}

## ...and a light of its own: a sun from the back left, and a lamp.
const LIGHT := {"sky": {"color": "#b8c8d8", "strength": 0.5},
	"sun": {"look": "sun", "from": "back left", "height": 35, "strength": 0.8},
	"lamps": [{"name": "a lantern", "look": "lantern", "from": "right"}]}

## A reading's document as the table reads one: its words (none here) and its clock.
class LiveDoc:
	extends RefCounted
	var document := {}
	var words: Array = []

	func now() -> float:
		return 0.0


var _longest := 0
var _last := 0
var _timing := false
var _frames := 0


func _ready() -> void:
	_run.call_deferred()


func _process(_d: float) -> void:
	if not _timing:
		return
	var now := Time.get_ticks_msec()
	if _last > 0:
		_longest = maxi(_longest, now - _last)
	_last = now
	_frames += 1


func _run() -> void:
	if not StoodAside.can_stand():
		_ok(false, "this run cannot stand a table (GHOST_PROBE_GPU=1, under a ghost boot)")
		_done()
		return
	var ep := _fixture()
	var plan: Dictionary = ep.read_json("plan")
	var prev := EpisodePlan.tried(ep, plan, ProjectSettings.globalize_path(ROOT.path_join("preview")), "Check Tarot", "")
	var lit := TABLE.duplicate(true)
	lit["light"] = LIGHT
	for pair: Variant in [["with no light of its own", TABLE], ["with its own light", lit]]:
		var raw: Dictionary = pair[1]
		var tag := String(pair[0])
		# Built on a worker: the main thread's longest frame while it is built
		_time(true)
		var t0 := Time.get_ticks_msec()
		var err: String = await prev.try({"table.json": raw})
		var worker_ms := Time.get_ticks_msec() - t0
		var worker_frames := _frames
		var worker_frame := _time(false)
		_ok(err.is_empty(), "the table %s stands on a worker: %s" % [tag, err])
		if not err.is_empty():
			continue
		var a: Dictionary = await _picture(prev)
		if tag.contains("no light"):
			var ref := SpotLight3D.new()
			add_child(ref)
			ref.position = ((prev.format.part_by("episode_set") as EpisodeSetPart)._lamp as SpotLight3D).position
			ref.look_at(Vector3(0.0, 0.0, -0.1), Vector3.UP)
			_ok((((prev.format.part_by("episode_set") as EpisodeSetPart)._lamp as SpotLight3D).transform as Transform3D).is_equal_approx(ref.transform),
				"the lamp is not aimed as look_at aims it: %s against %s"
					% [((prev.format.part_by("episode_set") as EpisodeSetPart)._lamp as SpotLight3D).transform, ref.transform])
			ref.free()
			# The control: the same table built where the app draws - the frame it is built in timed from the frame before to the
			# frame after
		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.size = StoodAside.SIZE
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		get_tree().root.add_child(vp)
		var mf := Format.make("table")
		var m: EpisodeSetPart = mf.part_by("episode_set")
		# a preview's table, as the worker's is: nothing out of the shot hidden ([member SetPart.hides])
		(m.format.part_by("set") as SetPart).hides = false
		mf.mount(vp)
		mf.bind_captions(prev._told)
		m._key = ""
		await get_tree().process_frame
		var frame_at := Time.get_ticks_msec()
		t0 = Time.get_ticks_msec()
		m._ensure_doc()
		var main_ms := Time.get_ticks_msec() - t0
		await get_tree().process_frame
		var main_frame := Time.get_ticks_msec() - frame_at
		prev._stage.queue_free()
		prev._stage = vp
		prev.format = mf
		var b: Dictionary = await _picture(prev)
		print("  %s: built on a worker in %d ms (%d frames, the longest %d ms); on the main thread in %d ms (a frame of %d ms)" %
			[tag, worker_ms, worker_frames, worker_frame, main_ms, main_frame])
		_ok(main_frame >= main_ms,
			"the control: the main-thread build was not one frame as long as the build (%d ms, built in %d)"
			% [main_frame, main_ms])
		_ok(worker_frames >= 3 and worker_frame < main_ms,
			"the app stopped drawing while the table %s was built on a worker: %d frames, the longest %d ms, the build %d ms"
				% [tag, worker_frames, worker_frame, main_ms])
		for k: Variant in ["stood", "left_off", "key", "held_down", "cards", "deck"]:
			_ok(str(a[k]) == str(b[k]), "the table %s built on a worker differs in %s: %s against %s"
				% [tag, k, str(a[k]), str(b[k])])
		_ok(not (a["stood"] as Array).is_empty(), "nothing stood on the table %s (the comparison proves nothing)" % tag)
		var diff := _differ(a["image"], b["image"])
		_ok(diff == 0, "the table %s built on a worker photographs differently: %d sampled pixels (-1: no picture)" % [tag, diff])
		# A table played is built on a worker too: on a stage in the tree, as the show's is, it leaves the tree to be built and
		# comes back
		# - the app drawing all the while, its bake on a thread of its own, its camera the stage's
	EpisodeSetPart.away_in_tests = true
	WorkPhysics.threaded = true
	var stage := SubViewport.new()
	stage.own_world_3d = true
	stage.size = StoodAside.SIZE
	get_tree().root.add_child(stage)
	var lf := Format.make("table")
	var lm: EpisodeSetPart = lf.part_by("episode_set")
	lf.mount(stage)
	var live := LiveDoc.new()
	live.document = prev._told.document
	lf.bind_captions(live)
	await get_tree().process_frame
	_time(true)
	var l0 := Time.get_ticks_msec()
	lm.advance(null, 1.0 / 60.0, 1.0)
	_ok(lf.building() and not lm.is_inside_tree(),
		"a table played is not built on a worker, out of the tree: building %s, in the tree %s"
		% [lf.building(), lm.is_inside_tree()])
	while lf.building() and Time.get_ticks_msec() - l0 < 120000:
		await get_tree().process_frame
		lm.advance(null, 1.0 / 60.0, 1.0)
	var live_ms := Time.get_ticks_msec() - l0
	var live_frames := _frames
	var live_frame := _time(false)
	print("  a table played: built on a worker in %d ms (%d frames, the longest %d ms)" % [live_ms, live_frames, live_frame])
	# (its whole format leaves the tree to be built and comes back: the part inside it, the format on the stage)
	_ok(lm.is_inside_tree() and lf.get_parent() == stage and lm.get_parent() == lf,
		"the table built on a worker is not back on its stage")
	_ok(lm._work != null and not lm.placer.on_table.is_empty(), "nothing stood on the table played, built on a worker")
	_ok(lm._work != null and lm._tw.physics != null and not lm._tw.physics._sync,
		"the table played bakes on the app's thread")
	_ok(stage.get_camera_3d() == lm._cam, "the table played, back on its stage, does not film it: %s" % stage.get_camera_3d())
	_ok(live_frames >= 3 and live_frame < live_ms,
		"the app stopped drawing while a table played was built: %d frames, the longest %d ms, the build %d ms"
		% [live_frames, live_frame, live_ms])
	lm.release()
	stage.queue_free()
	await get_tree().process_frame
	# ...and one let go while it is still being built
	var stage2 := SubViewport.new()
	stage2.own_world_3d = true
	stage2.size = StoodAside.SIZE
	get_tree().root.add_child(stage2)
	var lf2 := Format.make("table")
	var lm2: EpisodeSetPart = lf2.part_by("episode_set")
	lf2.mount(stage2)
	lf2.bind_captions(live)
	await get_tree().process_frame
	lm2.advance(null, 1.0 / 60.0, 1.0)
	_ok(lf2.building() and not lf2.built(),
		"the second table played is not still being built (letting it go proves nothing)")
	lm2.release()
	_ok(not lf2.building() and lm2.is_inside_tree() and lf2.get_parent() == stage2,
		"a table let go while it was being built is not back on its stage")
	EpisodeSetPart.away_in_tests = false
	WorkPhysics.threaded = false
	stage2.queue_free()
	await get_tree().process_frame
	# A hidden window: the render loop off, as a minimized window leaves it
	var shown: Dictionary = await _picture(prev)
	RenderingServer.render_loop_enabled = false
	var posts := [0]
	var count := func() -> void: posts[0] += 1
	RenderingServer.frame_post_draw.connect(count)
	for i in 10:
		await get_tree().process_frame
	RenderingServer.frame_post_draw.disconnect(count)
	_ok(int(posts[0]) == 0, "the control: with the render loop off, %d frames were drawn all the same" % int(posts[0]))
	var box := [null]
	var take := func() -> void: box[0] = await _picture(prev)
	take.call()
	var hid_at := Time.get_ticks_msec()
	while box[0] == null and Time.get_ticks_msec() - hid_at < 30000:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	var hidden: Dictionary = box[0] if box[0] is Dictionary else {}
	_ok(hidden.get("image") != null, "no picture came in 30 s while nothing was drawn")
	var unseen := _differ(shown.get("image"), hidden.get("image"))
	_ok(unseen == 0,
		"a picture taken while nothing is drawn differs from one taken while the app draws: %d sampled pixels (-1: no picture)"
		% unseen)
	# Given back mid-build
	var gone := func() -> void:
		await get_tree().process_frame
		await get_tree().process_frame
		prev.release()
	gone.call_deferred()
	var late: Dictionary = await prev.seen("whole", {"table.json": TABLE})
	_ok(String(late.get("error", "")).contains("given back") and prev._stage == null,
		"a stage given back while it was built was swapped in: %s, %s" % [late.get("error", "-"), prev._stage])
	var again: Dictionary = await prev.seen("whole", {"table.json": TABLE})
	_ok(not again.has("error") and again.get("image") != null, "the preview does not stand a table after it was given back: %s"
		% again.get("error", "-"))
	prev.release()
	await _shelf()
	_done()


## A format with no episode, stood from its file and looked at by rows alone ([TriedAside],
## tests/fixtures/formats/shelf_tried.json).
func _shelf() -> void:
	var of: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/formats/shelf_tried.json"))
	var tried := TriedAside.new(of["format"], func(_dir: String) -> Dictionary: return {}, ProjectSettings.globalize_path(ROOT.path_join("shelf")))
	var pictures: Array = []
	for row: Dictionary in of["looks"]:
		var got: Dictionary = await tried.seen(String(row["look"]), of["files"], row.get("args", {}))
		_ok(got.get("image") is Image and not (got["image"] as Image).is_empty(), "a shelf looked at: %s %s"
			% [row, got.get("error", "")])
		pictures.append(got.get("image"))
	_ok(_differ(pictures[0], pictures[1]) > 100, "its two looks are one picture")
	var none: Dictionary = await tried.seen("opening", of["files"])
	_ok(none.has("error"), "control: a look none of its parts has is refused")
	tried.release()


## The main thread's longest frame since timing began ([param on] true), returned when it stops.
func _time(on: bool) -> int:
	if on:
		_longest = 0
		_last = 0
		_frames = 0
	_timing = on
	return _longest


## The table as [method StoodAside.look] photographs it, on the stage the preview holds now.
func _picture(prev: TriedAside) -> Dictionary:
	prev.hold()
	var out := prev.told()
	out["image"] = await prev.shot()
	return out


## How many of every other pixel differ by more than a fiftieth between [param a] and [param b], -1 without both.
static func _differ(a: Image, b: Image) -> int:
	if a == null or b == null or a.get_size() != b.get_size():
		return -1
	var n := 0
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			var d := a.get_pixel(x, y) - b.get_pixel(x, y)
			if (absf(d.r) + absf(d.g) + absf(d.b)) / 3.0 > 0.02:
				n += 1
	return n


func _fixture() -> Episode:
	Episode.root = ROOT
	var ep := Episode.open("check-show", 4242)
	DirAccess.make_dir_recursive_absolute(ep.dir)
	for f in DirAccess.get_files_at(ep.dir):
		Files.remove(ep.dir.path_join(f))
	ep.write_json("plan", {"episode_title": "A Table Built Aside", "spread": {"name": "Three", "positions": [{"name": "One"},
		{"name": "Two"}, {"name": "Three"}]}, "look": PrintedFace.look_safe({"deck_name": "The Test Deck", "candles": 1})})
	ep.write_json("draw",
		{"seed": ep.seed,
			"cards": Dealt.listed(EpisodePlan.DEALT).shuffled(preload("res://tests/fixture_deck.gd").cards(), ep.seed,
			true).slice(0, 3)})
	var surf := Image.create(192, 128, false, Image.FORMAT_RGB8)
	surf.fill(Color(0.2, 0.12, 0.1))
	surf.save_png(ep.file_of("image:surface"))
	return ep


func _done() -> void:
	print("table_thread_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(1 if _fails > 0 else 0)

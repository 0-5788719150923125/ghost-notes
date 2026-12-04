extends Node

## Not a test: drives a real comic-format session and writes PNGs. It asserts only that a frame is not uniform.
## (city_look_probe.gd and clown_look_probe.gd are the same kind of probe.)
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/format/comic_look_probe.gd 240 \
##       --out /tmp/comic --cuts 9 --seed 404
##
## GHOST_PROBE_GPU is required: it reaches Director and Spectrum (a real boot) and reads pixels back (a real
## renderer; --headless returns nothing). It drives the format directly, one cut being `host_for` plus a scene as
## the Director does, rather than waiting for musical cues. Each picture's line says how much of the frame the
## open book covers, how far the eye moved over the last second, how much of the frame the panel read fills and how
## hard its picture is magnified.

const W := 1280
const H := 720
const DT := 1.0 / 30.0

var _out := "user://comic"
## Which format to drive: `comic`, or `full` to compare against the plain ghost look.
var _format_key := "comic"
var _cuts := 9
var _shots: Array = []          # cut indices to photograph; default = every third
var _wrote := 0
var _flat := 0
var _thin := 0                    # frames where the book did not cover the frame
var _static := 0                  # shots where the camera had stopped moving
var _cropped := 0                 # shots where a FILM panel was cropped by the frame
## Frames to let the camera travel before photographing. The default covers the slowest pan; a long settle shows
## what the camera does after its move has run out (see _static).
var _settle := 90
## The eye's travel per second (the book's units: a page is 1 wide) under which the camera counts as stopped.
const STILL := 0.004
var _format: Format = null
var _live: GhostScene = null      # the scene in the open panel; this probe drives it


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_parse_args()
	await _shoot()
	print("comic_look_probe: wrote %d frame(s) under %s" % [_wrote, _out])
	if _flat > 0:
		print("comic_look_probe: %d frame(s) were UNIFORM - the page did not draw." % _flat)
	if _thin > 0:
		print("comic_look_probe: %d frame(s) showed DESK - the page did not cover." % _thin)
	if _static > 0:
		print("comic_look_probe: %d shot(s) had a STOPPED camera - the move ran out and nothing replaced it." % _static)
	if _cropped > 0:
		print("comic_look_probe: %d shot(s) CROPPED THE FILM - the whole video was not on screen." % _cropped)
	for _i in 6:
		await get_tree().process_frame
	get_tree().quit(1 if _flat > 0 else 0)


func _parse_args() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if i + 1 >= args.size():
			break
		match args[i]:
			"--out": _out = args[i + 1]
			"--format": _format_key = args[i + 1]
			"--cuts": _cuts = int(args[i + 1])
			"--settle": _settle = int(args[i + 1])
			"--shots":
				_shots = []
				for s in String(args[i + 1]).split(","):
					_shots.append(int(s))
			# Footage on the page: pass a prepared .ogv and every page gives a panel to it. It goes through Films'
			# probe seam, since a probe may not write the library in Settings.
			"--film":
				var path := String(args[i + 1])
				var dur := Films._probe_duration(path)
				Films.use_for_test([{"source": path, "slug": Films._slug(path),
					"name": path.get_file().get_basename(), "duration": maxf(dur, 1.0)}], 1.0)
				print("comic_look_probe: film %s (%.1fs) on every page" % [path, dur])


## Shoots one session. The seed is the Director's: pass `--seed N`, resolved as every songless boot does.
func _shoot() -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(W, H)
	stage.own_world_3d = true
	stage.transparent_bg = false
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)

	# A real session, so the format samples its paper and its pages off a real seed. The Director's own scheduling
	# is not driven here (no audio); the cuts below are.
	Director.detach()
	var format: Format = Format.make(_format_key)
	_format = format
	format.mount(stage)
	Director.attach(stage, format)
	# Pin the seed attach() resolved at random (no audio, so no fingerprint), so file names match the seed and runs
	# compare; re-rolling begin_session makes it take (the format samples paper, ink and first page there).
	# Freeze the Director's own cutting (hold(), as the feedback console does) so only this probe advances the
	# reading; the probe ticks the focal scene itself.
	Director.hold(true)
	# Adopt what attach() set up rather than replacing it: under a cast-owning format Director._current is one of
	# the page's panels.
	_live = Director._current
	print("--- %s seed %d: %s ---" % [
		_format_key, Director.session_seed(), _page_line(format)])

	var t := 0.0
	for cut in _cuts:
		var comic := format.part_by("framed_scenes") != null
		var was_spread: int = _pages(format).spread_i if comic else 0
		# Stand in for main._process, which a probe scene replaces: it promotes a finished window cut, else the probe
		# waits forever on `.part` files.
		Films.pump()
		_cut(format)
		if comic:
			var turned: bool = _pages(format).spread_i != was_spread
			# Which panel holds footage, on every line.
			var film := ""
			if _pages(format).film_at >= 0:
				film = "[film p%d] " % (_pages(format).film_at + 1)
			print("    cut %d -> spread %d, reading panel %d of %d, plan %s, live %s %s%s" % [
				cut, _pages(format).spread_i, _pages(format).read + 1,
					_pages(format).frames.size(),
				_pages(format).plan, (format.part_by("framed_scenes") as FramedScenesPart)._live, film,
				("(leaf turned) " + _page_line(format)) if turned else ""])

		else:
			print("    cut %d" % cut)
		# Let the panel's scene build and the camera ease toward the new framing.
		#
		# The scene must be ticked here: a GhostScene has no _process of its own (the Director calls update() on it,
		# see Director._tick_animation), so without it a scene that builds over time freezes black.
		# Long enough for the move to land: three seconds covers the slowest pan.
		# Camera travel is measured over the last second of the settle: whether the camera is still going anywhere
		# when it arrives.
		var was_eye := Vector3.ZERO
		var travel := 0.0
		for i in _settle:
			# The focal scene only; a cast-owning format drives its other live panels in advance().
			if _live != null and is_instance_valid(_live):
				_live.update(Spectrum.current, DT)
				_live.view.commit(DT)
			format.advance(Spectrum.current, DT, 1.0)
			if comic:
				var eye: Vector3 = format.world_camera.global_position
				if i >= _settle - 30:
					if i > _settle - 30:
						travel += was_eye.distance_to(eye)
					was_eye = eye
			t += DT
			await get_tree().process_frame
		if _shots.is_empty() or _shots.has(cut):
			await _capture(stage, cut, travel)
	_live = null
	Director.hold(false)
	Director.detach()
	# The stage owns the format (Format.mount parents itself), so freeing the stage frees it.
	stage.queue_free()
	for _i in 3:
		await get_tree().process_frame


## One cut, as the Director performs one.
##
## For a cast-owning format that is a handover and nothing else (see Director._handover): ask it to take over,
## adopt what it hands back, and build/free nothing - the panels were cast when the page turned.
func _cut(format: Format) -> void:
	if format.owns_cast():
		var handed := format.take_over(_live)
		if handed != null:
			_live = handed
		return
	var entry: Dictionary = SceneRoster.SCENES[randi() % SceneRoster.SCENES.size()]
	var sc := SceneRoster.make(String(entry["path"]).get_file().get_basename())
	# The Director's order: init_with_seed first, add_child second (see Director._make_scene); reversed, Node2D
	# draws the node once uninitialized.
	sc.init_with_seed(randi(), String(entry["behavior"]))
	var prev: GhostScene = _live
	format.host_for(sc).add_child(sc)
	_live = sc
	if prev != null and is_instance_valid(prev):
		prev.queue_free()


## [param travel] is how far the eye moved over the last second of the settle, in the book's units - see the loop in
## _shoot.
func _capture(stage: SubViewport, cut: int, travel := -1.0) -> void:
	var img := stage.get_texture().get_image()
	var path := "%s_cut%02d.png" % [_out, cut]
	img.save_png(path)
	_wrote += 1
	var spread := _spread(img)
	if spread < 0.02:
		_flat += 1
	var cov := 1.0
	var still := false
	var fit := -1.0
	var mag := -1.0
	if _format_key == "comic":
		var fr := _format.part_by("framed_scenes") as FramedScenesPart
		var lay := _pages(_format)
		# How much of the frame the open book covers (a share of samples whose ray meets the page block).
		cov = _coverage(stage)
		if cov < 0.995:
			_thin += 1
		still = travel >= 0.0 and travel < STILL
		if still:
			_static += 1
		# The read panel's share of the frame, on its worst axis: over 1 it overflows the picture, wanted for an abstract
		# field and wrong for footage.
		var r := fr._on_screen(lay.read)
		fit = maxf(r.size.x / float(W), r.size.y / float(H))
		# How hard the read panel's picture is magnified: its height on screen over its viewport's (1 is 1:1).
		var vp: SubViewport = fr._vp_of[lay.read]
		mag = r.size.y / maxf(float(vp.size.y), 1.0)
		if lay.read == lay.film_at and fit > 1.02:
			_cropped += 1
		print("      panels: %s" % _panel_line(_format))
	print("    %s  (luma %.3f, spread %.3f, book covers %.2f, eye moved %.4f/s, read panel %.2f of frame, texture x%.2f)%s%s%s"
		% [
		path, _luma(img), spread, cov, maxf(travel, 0.0), maxf(fit, 0.0), maxf(mag, 0.0),
		"  <-- UNIFORM" if spread < 0.02 else "",
		"  <-- DESK IN SHOT" if cov < 0.995 else "",
		"  <-- CAMERA STOPPED" if still else ""])


## The share of the frame where a ray from the eye meets the open book's pages (their rect on the desk, the book's units).
func _coverage(stage: SubViewport) -> float:
	var eye: Camera3D = _format.world_camera
	var book: Node3D = (_format.answerer("the_bound_book") as Object).get("_book")
	var inv := book.global_transform.affine_inverse()
	var hit := 0
	var n := 0
	for y in 9:
		for x in 16:
			var px := Vector2((float(x) + 0.5) / 16.0 * float(stage.size.x), (float(y) + 0.5) / 9.0 * float(stage.size.y))
			var o := inv * eye.project_ray_origin(px)
			var d := inv.basis * eye.project_ray_normal(px)
			n += 1
			if absf(d.y) < 1e-5:
				continue
			var t := -o.y / d.y
			var q := o + d * t
			if t > 0.0 and absf(q.x) <= 1.0 and absf(q.z) <= BookKit.PAGE_H * 0.5:
				hit += 1
	return float(hit) / float(maxi(n, 1))


func _page_line(format: Format) -> String:
	if format.part_by("framed_scenes") == null:
		return "(no spread - %s draws the scene straight onto the stage)" % format.key
	var lay := _pages(format)
	if lay.spread_i < 0:
		return "(no spread yet)"
	var aspects := ""
	var left := 0
	for i in lay.frames.size():
		var side := lay.page_of(i) % 2
		if side == 0:
			left += 1
		aspects += "%.2f%s " % [lay.aspect_of(i), "|" if side == 0 else ""]
	return "%d+%d panels, panel aspects [ %s]" % [left, lay.frames.size() - left, aspects]


## Every panel's state, per cut: `c` a live scene is in it, `L` its viewport runs this frame, `w` it has drawn enough to hold,
## then its viewport's height.
func _panel_line(format: Object) -> String:
	var fr := format.part_by("framed_scenes") as FramedScenesPart
	var out := ""
	for i in _pages(format).frames.size():
		var vp: SubViewport = fr._vp_of[i]
		var cast_ok: bool = i < fr._cast.size() and fr._cast[i] != null and is_instance_valid(fr._cast[i])
		var warm := int(fr._warm.get(vp, 0))
		out += "%d[%s%s%s %d] " % [i + 1, "c" if cast_ok else "-", "L" if fr._live.has(i) else " ",
			"w" if warm >= FramedScenesPart.WARM else "-", vp.size.y]
	return out


## The comic's pages: the spread, its plan and the panel read.
func _pages(format: Object) -> PanelsLayout:
	return (format.part_by("framed_scenes") as FramedScenesPart).book_layout()


func _luma(img: Image) -> float:
	var acc := 0.0
	var n := 0
	for y in range(0, img.get_height(), 7):
		for x in range(0, img.get_width(), 7):
			var c := img.get_pixel(x, y)
			acc += c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
			n += 1
	return acc / float(maxi(1, n))


## Standard deviation of luma. A page that drew has paper, ink and pictures on it; a page
## that did not is one flat color, and that is what this separates.
func _spread(img: Image) -> float:
	var mean := _luma(img)
	var acc := 0.0
	var n := 0
	for y in range(0, img.get_height(), 7):
		for x in range(0, img.get_width(), 7):
			var c := img.get_pixel(x, y)
			var l := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
			acc += (l - mean) * (l - mean)
			n += 1
	return sqrt(acc / float(maxi(1, n)))

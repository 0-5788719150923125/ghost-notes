extends Node

## Not a test. The City format ([DistributedPart], [CirclingPart]) mounted over an episode's folder and photographed at moments of
## the show, to look at. A moment before the one photographed last is gone to at once, as a scrub goes.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/world/city_look_probe.gd 300 [--dir=<an episode's folder>] \
##       [--out=dist/city_look/c] [--times=0,40,90] [--size=540x960] [--seed=N] [--mini=M] [--frames=N] [--graphics=1]
##       [--nodes (lists what large things stand in the stage)] [--near=M (lists what copies reach within M m of the eye)] [--length=S] [--past=S (played on to there past its length)] [--cameras=<the Camera card's list, as JSON>] [--take=1] [--profile=<a CameraProfile, as JSON>] [--profiles=<several, each on the same moment>] [--environment=<the Environment's block, as JSON>]
##       [--eased=N (drawn N levels lighter, as a machine that cannot draw it all live would)]
##       [--over=ROW:X:Z,... (how high the heaps of a `poured` row stand there, true m)]
##       [--moving (each moment as it is drawn while playing, not once it has settled)] [--glass (what each mirror shows, beside it)]
##       [--drawn=ROW,... (how many copies of a row stand, by member)]
##       [--lens=3 (how finely a blur is drawn, 0 to 3: an export's is 3)]
##       [--path=<a file under the project the eye's way is written to, 30 places a second>]
##       [--agents=<the small agents, a list as the Agents card keeps it, as JSON>]
##       [--kept=<a folder under the project its stages are kept in, each as it is made, so the next look builds only what is left or changed>]
##       [--code=<a name its stages are kept under in place of the code's own, so that editing scripts beside a look makes none of
##       them again; another name where what they are made by has changed>]
##
## With no `--dir`, a fixture of its own: stand-in members written as a designer writes them (a tower of named parts, a glass
## light, a slab) and a night city's distributions over them, written to `dist/city_look/episode/`. An episode's own folder is
## read for its `distributions.json` and `plan.json`, and its members' makes for `makes.json` beside them (`{key: choice}`, as the
## note's set keeps them) or else the episode's own (`own.json`, as Generate keeps them), else stood in by the fixture's. Nothing
## is written there. `--mini` sets the camera's Miniature (the Camera card's), 0 sharp
## throughout. `--length=S` makes the show S seconds long (a silent song of that length), so the cameras take their turns where
## they would in an episode that long (the episode's own take: `ffprobe` its `take.wav`).
##
## `--take=1` has the episode's own take heard (its `take.json`'s words and script, its `plan.json`), so what follows the story
## does.
##
## `--frames=N` times N frames at each moment on the graphics card and the app's thread (the engine's own measure of the stage's
## render), with its draws and triangles, its shadows' apart: as the show stands, with the copies casting no shadows, with no
## miniature sheet, and with neither - what each costs - and the show's own work on the app's thread each frame (its advance).
## With `--weigh=A,B` too, what each of the stage's nodes of those names costs by itself over a stage with none of them, the
## moment held. `--heaviest` says what has the most triangles in view ([method _heaviest]). `--burnt=N` says which shader makes
## pixels that are no number ([method _burnt]; `--burnt-of=A.gdshader,...` asks of those alone; the first four frames without each
## are kept beside the others). Timing needs a graphics card to itself (`nvidia-smi` first). `--graphics` draws the stage as the
## live viewer does ([method Graphics.bind_stage]: the author's settings, read).

const DT := 1.0 / 30.0
const STUFF := {"pale": {"kind": "painted", "color": "#e9edf5"}, "dark": {"kind": "painted", "color": "#30343e"},
	"lamp": {"kind": "glass", "color": "#ffffff", "clarity": 0.25}}
const TOWER := {"name": "tower", "parts": [
	{"name": "shaft", "shape": "box", "size": [8, 86, 8], "material": "pale"},
	{"name": "crown", "shape": "box", "size": [6, 10, 6], "at": [0, 86, 0], "material": "pale"},
	{"name": "mast", "shape": "box", "size": [1, 6, 1], "at": [0, 96, 0], "material": "pale"}]}
const LIGHT := {"name": "light", "parts": [{"name": "bulb", "shape": "ball", "size": [2, 2, 2], "material": "lamp"}]}
const SLAB := {"name": "slab", "parts": [{"shape": "box", "size": [100, 6, 100], "material": "dark"}]}
const ADDS := [{"thing": "member", "words": "a slim tower"}, {"thing": "member", "words": "a dot of light"},
	{"thing": "member", "words": "the slab the city stands on"}]
const LIGHTS := ["#ff2fa0", "#ff4fd8", "#3dff8f", "#2fe6ff", "#ff9a2f"]
const CITY := {"distributions": [
	{"key": "ground", "label": "The slab", "members": [{"thing": "member_3"}], "layout": {"use": "one"},
		"law": [{"name": "w", "formula": "270"}, {"name": "d", "formula": "270"}, {"name": "h", "formula": "4"}],
		"palette": ["#23262f"]},
	{"key": "towers", "label": "The towers", "members": [{"thing": "member", "variants": 4,
		"warps": [{"use": "taper", "by": {"roll": [0.0, 0.35]}}]}],
		"layout": {"use": "blocks", "size": [250, 250], "block": [9, 15], "street": 1.1, "lots": [2, 3], "avenues": 1},
		"law": [{"name": "dense", "formula": "1 - smoothstep(0.45, 1, mid)"},
			{"name": "keep", "formula": "step(r1, 0.2 + dense)"},
			{"name": "tall", "formula": "lerp(2, 30, dense * dense) * lerp(0.35, 1, r2)"},
			{"name": "h", "formula": "tall * (1 + 0.3 * noise2(x * 0.03 + seed, z * 0.03))"},
			{"name": "w", "formula": "lot_w * lerp(0.5, 0.85, r3)"}, {"name": "d", "formula": "lot_d * lerp(0.5, 0.85, r4)"},
			{"name": "lift", "formula": "4"}, {"name": "paint", "formula": "r3"}],
		"palette": ["#7d8db8", "#93a0c4", "#6a7aa6", "#a6b0cf"]},
	{"key": "roofs", "label": "Lights on the roofs", "members": [{"thing": "member_2"}],
		"layout": {"use": "on", "of": "towers", "where": "top", "count": [1, 1]},
		"law": [{"name": "keep", "formula": "step(r1, 0.75)"}, {"name": "size", "formula": "lerp(0.35, 0.8, r2)"},
			{"name": "glow", "formula": "lerp(2, 5, r3)"}, {"name": "paint", "formula": "r4"}],
		"palette": LIGHTS, "shadows": false},
	{"key": "ledges", "label": "Lights up the sides", "members": [{"thing": "member_2"}],
		"layout": {"use": "on", "of": "towers", "where": "side", "count": [0, 3]},
		"law": [{"name": "size", "formula": "lerp(0.2, 0.45, r2)"}, {"name": "glow", "formula": "lerp(2, 4, r3)"},
			{"name": "paint", "formula": "r4"}],
		"palette": LIGHTS, "shadows": false},
	{"key": "streets", "label": "Lights down the streets", "members": [{"thing": "member_2"}],
		"layout": {"use": "along", "of": "towers", "spacing": 2.2},
		"law": [{"name": "keep", "formula": "step(r1, 0.5)"}, {"name": "lift", "formula": "4"},
			{"name": "size", "formula": "0.3"}, {"name": "glow", "formula": "lerp(1.5, 3.5, r2)"},
				{"name": "paint", "formula": "r3"}],
		"palette": LIGHTS, "shadows": false}]}

var _out := "res://dist/city_look/c"
var _dir := ""
var _times: Array = [0.0, 40.0, 90.0]
var _size := Vector2i(540, 960)
var _seed := 671212


func _ready() -> void:
	_run.call_deferred()


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return fallback


## [param n] frames of [param stage] timed at moment [param at], as it stands and with its costs taken away one by one.
func _timed(stage: SubViewport, format: Format, n: int, at: float) -> void:
	var rid := stage.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var casters: Array[GeometryInstance3D] = []
	# (what only casts stays so: switched on as the rest are it would be drawn over them)
	var cast := {}
	for g in stage.find_children("*", "MultiMeshInstance3D", true, false):
		if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			casters.append(g as GeometryInstance3D)
			cast[g] = (g as GeometryInstance3D).cast_shadow
			if (g as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				cast[g] = -1
	var sheets: Array[Node] = []
	for g in stage.find_children("*", "MeshInstance3D", true, false):
		if g is MiniatureSheet:
			sheets.append(g)
	var sheet_shown: Array[bool] = []
	for sh in sheets:
		sheet_shown.append((sh as Node3D).visible if sh is Node3D else true)
	for way: String in ["as it stands", "no copy shadows", "no miniature sheet", "neither"]:
		for g in casters:
			var none := way in ["no copy shadows", "neither"]
			if int(cast[g]) < 0:
				g.visible = not none
			else:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if none else cast[g]
		for i in sheets.size():
			if sheets[i] is Node3D:
				(sheets[i] as Node3D).visible = sheet_shown[i] and not way in ["no miniature sheet", "neither"]
		for _i in 4:
			format.advance(Spectrum.current, 0.0, 1.0)
			await get_tree().process_frame
		var gpu := PackedFloat64Array()
		var cpu := PackedFloat64Array()
		var show := PackedFloat64Array()
		for _i in n:
			var t0 := Time.get_ticks_usec()
			Spectrum.current.time += DT
			format.advance(Spectrum.current, DT, 1.0)
			show.append((Time.get_ticks_usec() - t0) / 1000.0)
			await get_tree().process_frame
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
		gpu.sort()
		cpu.sort()
		show.sort()
		var info := func(kind: int, what: int) -> int: return RenderingServer.viewport_get_render_info(rid, kind, what)
		print("city_look_probe: t %.1f %-18s gpu %.2f ms (median, %.2f worst) cpu %.2f ms  show's advance %.2f ms (%.2f worst)  draws %d (shadows %d)  triangles %d (shadows %d)  [%d sheet(s), %d casters]"
			% [at, way, gpu[gpu.size() / 2], gpu[-1], cpu[cpu.size() / 2], show[show.size() / 2], show[-1],
			info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
				RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
				RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
			info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
			sheets.size(), casters.size()])
	for g in casters:
		g.visible = true
		if int(cast[g]) >= 0:
			g.cast_shadow = cast[g]
	for i in sheets.size():
		if sheets[i] is Node3D:
			(sheets[i] as Node3D).visible = sheet_shown[i]


## What each of the stage's nodes named in [param names] (its drawn children with it, "*" in a name any) costs the graphics card
## at moment [param at], held: the median of [param n] frames with every one of them taken off, then with each back alone, in
## turns.
func _weighed(stage: SubViewport, format: Format, names: PackedStringArray, n: int, at: float) -> void:
	const TURNS := 5
	var rid := stage.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var drawn := {}
	var layers := {}
	for named in names:
		var all: Array[GeometryInstance3D] = []
		for top in stage.find_children(named, "Node3D", true, false):
			for g in [top] + top.find_children("*", "GeometryInstance3D", true, false):
				if g is GeometryInstance3D:
					all.append(g as GeometryInstance3D)
					layers[g] = (g as GeometryInstance3D).layers
		drawn[named] = all
	var took := {}
	var shapes := {}
	for turn in TURNS:
		for on: String in PackedStringArray(["none of them"]) + names:
			for g: GeometryInstance3D in layers:
				g.layers = int(layers[g]) if on in drawn and (drawn[on] as Array).has(g) else 0
			for i in 6 + n / TURNS:
				format.advance(Spectrum.current, 0.0, 1.0)
				await get_tree().process_frame
				if i >= 6:
					var into: PackedFloat64Array = took.get(on, PackedFloat64Array())
					into.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
					took[on] = into
			shapes[on] = RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
				RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	for g: GeometryInstance3D in layers:
		g.layers = int(layers[g])
	var bare := 0.0
	for on: String in took:
		var sorted: PackedFloat64Array = took[on]
		sorted.sort()
		var mid := sorted[sorted.size() / 2]
		bare = mid if on == "none of them" else bare
		print("city_look_probe: t %.1f %-18s gpu %.2f ms (%+.2f; a quarter under %.2f, over %.2f)  triangles %d (%+d)%s"
			% [at, on, mid,
			mid - bare, sorted[sorted.size() / 4], sorted[sorted.size() * 3 / 4], shapes[on],
			int(shapes[on]) - int(shapes["none of them"]), "" if on == "none of them" else "  [%d drawn, %d shown]" % [
			(drawn[on] as Array).size(), (drawn[on] as Array).filter(func(g: GeometryInstance3D) -> bool:
				return g.is_visible_in_tree()).size()]])


## Which shader burns: pixels that are no number come out black in the middle of a glare. How many there are over [param n]
## frames from moment [param at], as the stage stands and with each shader's things taken off it in turn.
func _burnt(stage: SubViewport, format: Format, n: int, at: float) -> void:
	var by := {}
	var only := _arg("burnt-of", "").split(",", false)
	for node in stage.find_children("*", "GeometryInstance3D", true, false):
		var g := node as GeometryInstance3D
		var mats: Array[Material] = [g.material_override, g.material_overlay]
		var mesh := (g as MeshInstance3D).mesh if g is MeshInstance3D else (g as MultiMeshInstance3D).multimesh.mesh \
			if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null else null
		if mesh != null:
			for i in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(i))
		for m in mats:
			if m != null and g.is_visible_in_tree():
				var sh := (m as ShaderMaterial).shader if m is ShaderMaterial else null
				var of := sh.resource_path.get_file() if sh != null else m.get_class()
				if of.is_empty():
					of = "one written as it runs"
				if not only.is_empty() and not only.has(of):
					continue
				(by.get_or_add(of, {}) as Dictionary)[g] = g.layers
	for off: String in PackedStringArray(["nothing"]) + PackedStringArray(by.keys()):
		for g: GeometryInstance3D in by.get(off, {}):
			g.layers = 0
		var count := 0
		for i in n:
			Spectrum.virtual_clock = at + i * DT
			Spectrum.current.time = at + i * DT
			format.advance(Spectrum.current, DT if i > 0 else 0.0, 1.0)
			for _k in 2:
				await get_tree().process_frame
			var img := stage.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			if i < 4:
				img.save_png(ProjectSettings.globalize_path("res://%s.without_%s_%d.png" % [_arg("out", "dist/city_look/c"),
					off.get_basename(), i]))
			var b := img.get_data()
			var wide := img.get_width() * 3
			for k in range(wide * 3 + 9, b.size() - wide * 3 - 12, 3):
				if b[k] == 0 and b[k + 1] == 0 and b[k + 2] == 0 and b[k + 9] > 150 and b[k - 9] > 150 \
					and b[k + wide * 3] > 150 and b[k - wide * 3] > 150:
					count += 1
		for g: GeometryInstance3D in by.get(off, {}):
			g.layers = int(by[off][g])
		print("city_look_probe: t %.1f without %-28s %d burnt over %d frames" % [at, off, count, n])


static func _make(thing: Dictionary, words: String) -> Dictionary:
	return {"kept": String(thing["name"]), "asked": words, "draft": {"thing": thing, "materials": STUFF}}


func _run() -> void:
	_out = _arg("out", _out)
	_dir = _arg("dir", "")
	if not _arg("kept", "").is_empty():
		KeptStages.moved = ProjectSettings.globalize_path("res://".path_join(_arg("kept", "")))
		CityStages.code_said = _arg("code", "")
		KeptStages.at_once = true
	_seed = int(_arg("seed", str(_seed)))
	var sz := _arg("size", "%dx%d" % [_size.x, _size.y]).split("x")
	_size = Vector2i(int(sz[0]), int(sz[1]))
	_times = []
	for t in _arg("times", "0,40,90").split(","):
		_times.append(float(t))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out.get_base_dir()))
	var makes := {"member": _make(TOWER, "a slim tower"), "member_2": _make(LIGHT, "a dot of light"),
		"member_3": _make(SLAB, "the slab the city stands on")}
	if _dir.is_empty():
		_dir = ProjectSettings.globalize_path("res://dist/city_look/episode")
		DirAccess.make_dir_recursive_absolute(_dir)
		FileAccess.open(_dir.path_join("distributions.json"), FileAccess.WRITE).store_string(JSON.stringify(CITY, "\t"))
		FileAccess.open(_dir.path_join("plan.json"), FileAccess.WRITE).store_string(JSON.stringify({"adds": ADDS}))
	elif FileAccess.file_exists(_dir.path_join("makes.json")):
		var own: Variant = JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join("makes.json")))
		if own is Dictionary:
			makes = own
	elif FileAccess.file_exists(_dir.path_join("own.json")):
		var own: Variant = JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join("own.json")))
		if own is Dictionary and (own as Dictionary).get("rows") is Dictionary \
			and ((own as Dictionary)["rows"] as Dictionary).get("set.makes") is Dictionary:
			makes = ((own as Dictionary)["rows"] as Dictionary)["set.makes"]
	var stage := SubViewport.new()
	stage.size = _size
	stage.own_world_3d = true
	stage.transparent_bg = false
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	WorldTiers.eased = int(_arg("eased", "0"))
	if not _arg("lens", "").is_empty():
		CameraProfile.fineness = int(_arg("lens", "0")) as RenderingServer.DOFBlurQuality
	if not _arg("graphics", "").is_empty():
		Graphics.bind_stage(stage)
	Director.detach()
	var format: Format = Format.make("city")
	format.mount(stage)
	Director.attach(stage, format)
	Director.hold(true)
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	# (words said steadily from the second second on: the name holds till the first, and the city comes into focus after it)
	var words: Array = []
	var w := 2.0
	while w < 400.0:
		words.append({"text": "word", "t0": w, "t1": w + 0.3, "sentence": int(w / 4.0)})
		w += 0.4
	subs.words = words
	subs.document = {"source": "", "title": "Rising High", "table": {"dir": _dir, "seed": _seed},
		"parts": {"set": {"makes": makes}}}
	if not _arg("take", "").is_empty():
		var take: Variant = JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join("take.json")))
		subs.words = (take as Dictionary)["words"]
		subs.document["source"] = ((take as Dictionary)["book"] as Dictionary)["source"]
		(subs.document["table"] as Dictionary)["plan"] = JSON.parse_string(
			FileAccess.get_file_as_string(_dir.path_join("plan.json")))
	var env_told: Variant = JSON.parse_string(_arg("environment", "")) if not _arg("environment", "").is_empty() else null
	# (the episode's own Environment, as Generate keeps it)
	var kept_own: Variant = JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join("own.json"))) \
		if FileAccess.file_exists(_dir.path_join("own.json")) else null
	if env_told == null and kept_own is Dictionary:
		var els: Variant = ((kept_own as Dictionary).get("rows", {}) as Dictionary).get("environment.elements")
		if els is Array:
			env_told = {"elements": els}
	if env_told is Dictionary:
		subs.document["environment"] = env_told
	var small_told: Variant = JSON.parse_string(_arg("agents", "")) if not _arg("agents", "").is_empty() else null
	if small_told is Array:
		subs.document["agents"] = {"small": small_told}
	add_child(subs)
	if format.bind_captions(subs):
		subs.overlay_hidden = true
	format.on_stage_resized(Vector2(_size))
	if not _arg("mini", "").is_empty():
		format.feed.cameras = [{"sort": "circle", "miniature": float(_arg("mini", "0"))}]
	if not _arg("profile", "").is_empty():
		CameraProfile.choose(JSON.parse_string(_arg("profile", "")) as Dictionary)
	if not _arg("cameras", "").is_empty():
		var listed: Variant = JSON.parse_string(_arg("cameras", ""))
		if listed is Array:
			format.feed.cameras = listed
	if not _arg("length", "").is_empty():
		var quiet := AudioStreamWAV.new()
		quiet.mix_rate = 1000
		quiet.format = AudioStreamWAV.FORMAT_8_BITS
		var bytes := PackedByteArray()
		bytes.resize(int(maxf(float(_arg("length", "0")), float(_arg("past", "0"))) * 1000.0))
		quiet.data = bytes
		Spectrum._has_audio = true
		Spectrum._player.stream = quiet
		Spectrum.bookend_baked = true
		Director.set_video_length(float(_arg("length", "0")))
		Director.played_past = float(_arg("past", "0"))
		print("city_look_probe: the show is %.1f s long" % Director.show_length())
	var t := 0.0
	Spectrum.virtual_clock = 0.0
	var t0 := Time.get_ticks_msec()
	for _i in 4:
		format.advance(Spectrum.current, DT, 1.0)
		await get_tree().process_frame
	var dist := format.part_by("distributed")
	var stood: Dictionary = dist.get("stood")
	print("city_look_probe: built in %d ms: %d copies, box %s, framed %s, problems %s" % [Time.get_ticks_msec() - t0,
		int(stood.get("count", 0)), str(stood.get("box", AABB())), str(stood.get("framed", AABB())),
		str(stood.get("problems", []))])
	var env_part := format.part_by("environment")
	var rig: EnvironmentRig = env_part.call(&"rig") if env_part != null else null
	print("city_look_probe: seen through %s; its air %s" % [str((stood.get("air", []) as Array).map(
		func(e: Dictionary) -> String: return String(e["kind"]))), "built with %d layers" % (rig.air.layers.get("runs", []) as Array).size()
		if rig != null and rig.air != null else "not built"])
	for row in _arg("drawn", "").split(",", false):
		for n in (stood["root"] as Node3D).find_children("%s *" % row, "Node3D", true, false):
			var many := 0
			for g in n.find_children("*", "MultiMeshInstance3D", true, false):
				many += (g as MultiMeshInstance3D).multimesh.instance_count
			if n.has_meta("copies"):
				print("city_look_probe: %s stands %d copies in %d nodes, %d drawn all told" % [n.name, n.get_meta("copies"),
					n.get_child_count(), many])
	for o in _arg("over", "").split(",", false):
		_over(stood["root"] as Node3D, o.split(":"))
	if not _arg("path", "").is_empty():
		_path(format, _arg("path", ""))
	var shot := 0
	var moving := OS.get_cmdline_user_args().has("--moving")
	for want: Variant in _times:
		# a moment before the last is gone to at once, as a scrub goes
		if float(want) < t:
			t = float(want) - DT
		while t < float(want):
			t += DT
			Spectrum.virtual_clock = t
			Spectrum.current.time = t
			format.advance(Spectrum.current, DT, 1.0)
			if float(want) - t < 0.5 and (t < float(want) or not moving):
				await get_tree().process_frame
		if moving:
			# (the first picture of this moment that is shown: one more frame, and what comes a frame late would be there)
			await RenderingServer.frame_post_draw
			while Graphics.unseen:
				await RenderingServer.frame_post_draw
		else:
			for _i in 3:
				format.advance(Spectrum.current, 0.0, 1.0)
				await get_tree().process_frame
		var img := stage.get_texture().get_image()
		var path := ProjectSettings.globalize_path("%s_t%05.1f.png" % [_out, float(want)])
		if FileAccess.file_exists(path):
			path = ProjectSettings.globalize_path("%s_t%05.1f_%d.png" % [_out, float(want), shot])
		shot += 1
		img.save_png(path)
		if OS.get_cmdline_user_args().has("--glass"):
			for n in stage.find_children("*", "SubViewport", true, false):
				if n.get_parent() is MirrorGlass:
					var seen := (n as SubViewport).get_texture().get_image()
					seen.convert(Image.FORMAT_RGB8)
					seen.linear_to_srgb()
					seen.save_png(path.replace(".png", ".glass.png"))
		# (the world seen through a ribbon's back, as it is handed to it)
		var through := stage.get_node_or_null("Through") as SubViewport
		if through != null:
			var other := through.get_texture().get_image()
			other.convert(Image.FORMAT_RGB8)
			other.linear_to_srgb()
			other.linear_to_srgb()
			other.save_png(path.replace(".png", ".through.png"))
		var from := stage.get_camera_3d()
		print("city_look_probe: wrote %s, from %s cm, looking %s"
			% [path, (from.global_position * 100.0).snappedf(0.1) if from != null else Vector3.ZERO,
			(-from.global_basis.z).snappedf(0.001) if from != null else Vector3.ZERO])
		if rig != null and rig.air != null and rig.air.finer().x > 0:
			print("city_look_probe: t %s %d of %d finer airs of motes shown" % [want, rig.air.finer().y, rig.air.finer().x])
		if shot == 1:
			for part: Variant in format.parts:
				if part is SmallAgentsPart:
					print("city_look_probe: t flies %s" % str((part as SmallAgentsPart).comings()))
		if not _arg("profiles", "").is_empty():
			await _profiled(stage, format, path)
		if not _arg("try", "").is_empty():
			await _tried(stage, format, path)
		if OS.get_cmdline_user_args().has("--lights"):
			var eye := stage.get_camera_3d()
			for n in stage.find_children("*", "Light3D", true, false):
				var l := n as Light3D
				var off := l.global_position.distance_to(eye.global_position)
				if l.is_visible_in_tree() and (l is DirectionalLight3D or off < 12.0):
					print("city_look_probe: t lit by %s %s energy %.2f casts %s, %.1f m off, shines %s, seen along %s"
						% [l.get_class(), l.name,
						l.light_energy, l.shadow_enabled, off, -l.global_basis.z, -eye.global_basis.z])
		if OS.get_cmdline_user_args().has("--nodes"):
			for n in stage.find_children("*", "MeshInstance3D", true, false):
				var mi := n as MeshInstance3D
				var fills := mi.global_transform * mi.get_aabb()
				if mi.is_visible_in_tree() and fills.size.length() > 4.0:
					print("city_look_probe: t stands %s %s" % [stage.get_path_to(mi), fills])
		if float(_arg("near", "0")) > 0.0:
			_near(stage, float(_arg("near", "0")))
		if OS.get_cmdline_user_args().has("--heaviest"):
			_heaviest(stage, float(want))
		if int(_arg("burnt", "0")) > 0:
			await _burnt(stage, format, int(_arg("burnt", "0")), float(want))
		if int(_arg("frames", "0")) > 0:
			if _arg("weigh", "").is_empty():
				await _timed(stage, format, int(_arg("frames", "0")), float(want))
			else:
				await _weighed(stage, format, _arg("weigh", "").split(","), int(_arg("frames", "0")), float(want))
	Director.detach()
	# (left at once: the engine's own teardown may wait for good after a world this size, as the app's own close never does)
	OS.kill(OS.get_process_id())


# The drawn copies that reach within `far` (m) of the eye: whose they are, how many, and the size and place of the largest.
func _near(stage: SubViewport, far: float) -> void:
	var eye := stage.get_camera_3d().global_position
	for n in stage.find_children("*", "MultiMeshInstance3D", true, false):
		var mi := n as MultiMeshInstance3D
		if not mi.is_visible_in_tree() or mi.multimesh == null or mi.multimesh.mesh == null:
			continue
		var of := mi.multimesh.mesh.get_aabb()
		var many := 0
		var largest := AABB()
		var how := Transform3D()
		for i in mi.multimesh.instance_count:
			var fills := mi.global_transform * mi.multimesh.get_instance_transform(i) * of
			if fills.grow(far).has_point(eye):
				many += 1
				if fills.size.length() > largest.size.length():
					largest = fills
					how = mi.multimesh.get_instance_transform(i)
		if many > 0:
			print("city_look_probe: t near %s: %d of %d, the largest %s, its mesh %s at %s times %s"
				% [stage.get_path_to(mi), many,
				mi.multimesh.instance_count, largest, of, how.origin, how.basis.get_scale()])


# The eye's way over the whole show, 30 places a second, into the file `to`: when, where it is and where it looks (m). How even it
# is is read off that.
func _path(format: Format, to: String) -> void:
	var shots: ShownShots = null
	for part: Variant in format.parts:
		if part is CirclingPart:
			shots = (part as CirclingPart).shown_shots()
	if shots == null:
		return
	var out := PackedStringArray()
	for i in int(Director.show_length() * 30.0):
		var s := shots.eye.call(i / 30.0) as EyeShot
		out.append("%.4f %.9f %.9f %.9f %.9f %.9f %.9f" % [i / 30.0, s.eye.x, s.eye.y, s.eye.z, s.at.x, s.at.y, s.at.z])
	Files.write_text(ProjectSettings.globalize_path("res://".path_join(to)), "\n".join(out))
	print("city_look_probe: the way of the eye written to %s" % to)


# What has the most triangles in the camera's view at moment [param at], by the name of what they belong to (a row's key), and
# how many of those are only for their shadows: by each thing's box, so a little over what is drawn.
func _heaviest(stage: SubViewport, at: float) -> void:
	var camera := stage.get_camera_3d()
	var planes := camera.get_frustum()
	var sums := {}
	for n in stage.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var many := 1
		var mesh: Mesh = null
		if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			var mm := (g as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			many = mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		elif g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		if mesh == null or many == 0 or not g.is_visible_in_tree():
			continue
		var box := g.global_transform * g.get_aabb()
		var off := camera.global_position.distance_to(box.get_center())
		if off < g.visibility_range_begin or g.visibility_range_end > 0.0 and off > g.visibility_range_end:
			continue
		var shade := g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		if not shade and planes.any(func(p: Plane) -> bool: return p.distance_to(box.get_support(-p.normal)) > 0.0):
			continue
		var tris := 0
		for s in mesh.get_surface_count():
			if mesh is ArrayMesh:
				var index := (mesh as ArrayMesh).surface_get_array_index_len(s)
				tris += (index if index > 0 else (mesh as ArrayMesh).surface_get_array_len(s)) / 3
		var named := String(stage.get_path_to(g)).get_slice("Distributed/", 1).get_slice(" ", 0).get_slice("/", 0)
		var sum: Vector3i = sums.get(named, Vector3i.ZERO)
		sums[named] = sum + Vector3i(tris * many, tris * many if shade else 0, many)
	var order := sums.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return (sums[a] as Vector3i).x > (sums[b] as Vector3i).x)
	for named: String in order.slice(0, 24):
		var sum: Vector3i = sums[named]
		print("city_look_probe: t %.1f %-24s %9d triangles, %9d for shadows alone, %d copies" % [at, named, sum.x, sum.y, sum.z])


# The same moment as [param path] again through each lens of `--profiles=<a list of CameraProfiles, as JSON>` ({} as made;
# `fineness` its quality, 0 to 3), held still: what each does to one picture.
func _profiled(stage: SubViewport, format: Format, path: String) -> void:
	var lenses: Array = JSON.parse_string(_arg("profiles", "[]"))
	for n in lenses.size():
		CameraProfile.fineness = int((lenses[n] as Dictionary).get("fineness", RenderingServer.DOF_BLUR_QUALITY_HIGH)) \
			as RenderingServer.DOFBlurQuality
		CameraProfile.choose(lenses[n] as Dictionary)
		if int(_arg("frames", "0")) > 0:
			print("city_look_probe: lens %d" % n)
			await _timed(stage, format, int(_arg("frames", "0")), Spectrum.current.time)
		for _i in 3:
			format.advance(Spectrum.current, 0.0, 1.0)
			await get_tree().process_frame
		stage.get_texture().get_image().save_png(path.replace(".png", ".lens%d.png" % n))
	CameraProfile.choose({})


# The picture at [param path] again with the set's lights told other things (`--try=Key.shadow_bias:0.02,Key.light_energy:2/...`,
# a picture for each between slashes): what each does to it.
func _tried(stage: SubViewport, format: Format, path: String) -> void:
	var ways := _arg("try", "").split("/")
	for n in ways.size():
		var were: Array = []
		for said in ways[n].split(","):
			var to := said.get_slice(":", 1)
			for l in stage.find_children(said.get_slice(".", 0), "Light3D", true, false):
				var what := said.get_slice(":", 0).get_slice(".", 1)
				were.append([l, what, l.get(what)])
				l.set(what, str_to_var(to))
		for _i in 3:
			await get_tree().process_frame
		stage.get_texture().get_image().save_png(path.replace(".png", ".try%d.png" % n))
		for was: Array in were:
			(was[0] as Light3D).set(String(was[1]), was[2])


## How high the ground of row [param said][0]'s heaps is under a place ([1] and [2], x and z in true m): its point nearest that.
func _over(root: Node3D, said: PackedStringArray) -> void:
	var scale := float(DataPath.at(JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join("distributions.json"))),
		["world", "scale"], 1.0))
	var at := Vector2(float(said[1]), float(said[2])) / scale
	var best := INF
	var up := NAN
	for n in root.find_children("%s ground" % said[0], "Node3D", true, false):
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var mesh := (m as MeshInstance3D).mesh
			if not mesh.get_aabb().grow(0.02).has_point(Vector3(at.x, mesh.get_aabb().get_center().y, at.y)):
				continue
			for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if Vector2(v.x, v.z).distance_to(at) < best:
					best = Vector2(v.x, v.z).distance_to(at)
					up = v.y
	print("city_look_probe: over %s: %.1f" % [":".join(said), up * scale])

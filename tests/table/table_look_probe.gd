extends Node

## Not a test. Drives the table over an episode on disk with a synthetic voice - every spoken word at a steady pace, and the rest
## each action asks the voice for - and writes PNGs to look at.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/table/table_look_probe.gd 300 \
##       --out /tmp/tarot/t --show truthful-tarot --seed 1 --times 2,9,30 [--every S] [--camera 1]
##
## `--marks 1` photographs each action instead: the moment it starts, a beat in, and the card held up after it. `--things 1`
## prints what stands on the table and every flame's light; `--dark 0,2` puts out those lights (a lit thing's one light; -1 the
## lamp); `--dark-lamps 0,2` the set dresser's lamps out of the shot (`light.lamps`, in order; the sun is -1). `--name N --byline
## B` set the title screen's name and byline; `--ink #rrggbb` prints the name in that color. `--root user://somewhere` reads the
## episode from another root than the author's (a copy restaged to look at). `--looks 1` prints when each held card looks at its
## back, and which looks are pirouettes - to aim a `--clip` at one. `--fill 0` gives a held card no light from behind the lens
## ([method TableLight.held_fill]), to see it without; each photograph says the fill each card near the lens was given. `--size
## 2880x1600` renders at that resolution. To try a shadow without rebuilding the table: `--candle light_size=0,shadow_blur=1.5`
## sets those properties on every candle's light (`--sun shadow_normal_bias=1.0` on every sun's), `--atlas 8192` the stage's
## shadow atlas, `--quality 4` the soft shadow filter's quality (RenderingServer.ShadowQuality). Each photograph's line says what
## the stage's last frame took on the GPU; `--timing N` plays N frames on past the last one and prints their median. `--graphics
## export` draws at the Export column's defaults ([Graphics]; `live` the viewer's), and `--graphics supersample=2,anisotropy=4`
## tells rows outright (laid over either); without it the stage is as Godot leaves it. `--env tonemap_mode=4,ssil_enabled=true`
## sets those properties on the table's Environment (4 is AgX). `--tonemap agx` shows the table through that tonemapper at its
## preset ([Tonemaps], as the Look card would). `--wash W` makes the shuffle one wash (seed W, its longest) and `--clip A,B`
## writes every frame from A to B seconds into it (`<out>_c0000.png`...) - motion is judged in motion:
##   ffmpeg -framerate 30 -i <out>_c%04d.png -pix_fmt yuv420p wash.mp4
## Asserts only that a frame is not uniform.

var W := 1280
var H := 720
const DT := 1.0 / 30.0

var _out := "user://table_look"
var _show := "truthful-tarot"
var _seed := 1
var _times: Array = [2.0, 9.0]
var _word := 0.33
var _every := 0.0
var _marks := false
var _flat := 0
var _glow := -1.0       # --glow T: the bloom's HDR threshold, to see whether it fires at all
var _from := -1         # --from N: start the reading at spoken word N, as a scrub does
var _foil := -1.0       # --foil F: force the deck's foil amount
var _things := false    # --things 1: print what stands on the table and every flame's light
var _dark: Array = []   # --dark 0,2: put out those flames' lights (the flames still burn), to find a light
var _dark_lamps: Array = []   # --dark-lamps 0,2: put out those of the set dresser's lamps (-1 its sun)
var _wash := -1         # --wash W: the shuffle is one wash, of seed W
var _clip := Vector2(-1.0, -1.0)   # --clip A,B: every frame from A to B seconds (into the wash, with --wash)
var _looks := false     # --looks 1: print each held card's looks at its back
var _events := false    # --events 1: print the card timeline and landing slots
var _name := "Truthful Tarot"
var _byline := ""
var _ink := ""          # --ink #rrggbb: the name's color, as a set dresser's choice
var _candle := {}       # --candle k=v,...: properties set on every candle's light
var _sun := {}          # --sun k=v,...: properties set on every sun's light
var _atlas := 0         # --atlas N: the stage's positional shadow atlas
var _quality := -1      # --quality Q: the positional soft shadow filter's quality
var _timing := 0        # --timing N: N frames played on past the last photograph, their median GPU time
var _graphics := ""     # --graphics live|export|k=v,...: the stage drawn as Graphics has it
var _env := {}          # --env k=v,...: properties set on the table's Environment
var _fill := true       # --fill 0: no light from behind the lens on a held card


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if i + 1 >= args.size():
			break
		match args[i]:
			"--out": _out = args[i + 1]
			"--show": _show = args[i + 1]
			"--root": TableEpisode.root = args[i + 1]
			"--seed": _seed = int(args[i + 1])
			"--word": _word = float(args[i + 1])
			"--every": _every = float(args[i + 1])
			"--marks": _marks = args[i + 1] == "1"
			"--camera": Director.camera = float(args[i + 1])
			"--glow": _glow = float(args[i + 1])
			"--from": _from = int(args[i + 1])
			"--foil": _foil = float(args[i + 1])
			"--things": _things = args[i + 1] == "1"
			"--dark-lamps":
				for x in String(args[i + 1]).split(","):
					_dark_lamps.append(int(x))
			"--dark":
				for x in String(args[i + 1]).split(","):
					_dark.append(int(x))
			"--wash": _wash = int(args[i + 1])
			"--looks": _looks = args[i + 1] == "1"
			"--fill": _fill = args[i + 1] != "0"
			"--events": _events = args[i + 1] == "1"
			"--name": _name = args[i + 1]
			"--byline": _byline = args[i + 1]
			"--ink": _ink = args[i + 1]
			"--size":
				var wh := String(args[i + 1]).split("x")
				W = int(wh[0])
				H = int(wh[1])
			"--candle":
				for kv in String(args[i + 1]).split(","):
					var pair := kv.split("=")
					_candle[pair[0]] = float(pair[1])
			"--sun":
				for kv in String(args[i + 1]).split(","):
					var pair := kv.split("=")
					_sun[pair[0]] = float(pair[1])
			"--atlas": _atlas = int(args[i + 1])
			"--quality": _quality = int(args[i + 1])
			"--timing": _timing = int(args[i + 1])
			"--graphics": _graphics = args[i + 1]
			"--tonemap": Tonemaps.choose(args[i + 1], {})
			"--env":
				for kv in String(args[i + 1]).split(","):
					var pair := kv.split("=")
					_env[pair[0]] = str_to_var(pair[1])
			"--clip":
				var ab := String(args[i + 1]).split(",")
				_clip = Vector2(float(ab[0]), float(ab[1]))
			"--times":
				_times = []
				for s in String(args[i + 1]).split(","):
					_times.append(float(s))
	var ep := TableEpisode.open(_show, _seed)
	var script := ep.script()
	if script.is_empty():
		print("table_look_probe: episode %s #%d has no script yet (%s)" % [_show, _seed, ep.dir])
		get_tree().quit(2)
		return
	var stage := SubViewport.new()
	stage.size = Vector2i(W, H)
	stage.own_world_3d = true
	stage.transparent_bg = false
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	if not _graphics.is_empty():
		for part in _graphics.split(","):
			if part.contains("="):
				var kv := part.split("=")
				Graphics.overrides[kv[0]] = str_to_var(kv[1])
			else:
				Graphics.tier_override = part
		# before the format is mounted: a light takes its shadow's width from the filter's quality as it is made
		Graphics.bind_stage(stage)
		print("table_look_probe: graphics %s - supersampling %.2f (%dx%d), filtering level %d" % [Graphics.tier(),
			stage.scaling_3d_scale, W, H, stage.anisotropic_filtering_level])
	RenderingServer.viewport_set_measure_render_time(stage.get_viewport_rid(), true)
	Director.detach()
	var format: Format = Format.make("table")
	format.mount(stage)
	if _atlas > 0:
		stage.positional_shadow_atlas_size = _atlas
	if _quality >= 0:
		RenderingServer.positional_soft_shadow_filter_set_quality(_quality as RenderingServer.ShadowQuality)
	Director.attach(stage, format)
	Director.hold(true)
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	var parse := CardReading.parse(script)
	subs.words = timeline(parse, _word, Director.intro_hold)
	subs.document = {"source": script, "title": _name, "byline": _byline, "table": ep.document()}
	if _from > 0:
		# A scrub: the voice starts at word N with no intro, and the format is handed its first words
		var later: Array = []
		var t0 := float((subs.words[_from] as Dictionary)["t0"]) - 0.5
		for i in range(_from, subs.words.size()):
			var w: Dictionary = (subs.words[i] as Dictionary).duplicate()
			w["t0"] = float(w["t0"]) - t0
			w["t1"] = float(w["t1"]) - t0
			later.append(w)
		subs.words = later
		var sw := PackedStringArray()
		for i in range(_from, mini(_from + 6, (parse["spoken"] as PackedStringArray).size())):
			sw.append((parse["spoken"] as PackedStringArray)[i])
		subs.document["start_words"] = sw
		subs.document["start_index"] = _from
		print("table_look_probe: a scrub to word %d, '%s'" % [_from, " ".join(sw)])
	add_child(subs)
	format.bind_captions(subs)
	if _glow >= 0.0:
		(format.part_by("table") as TablePart)._env.glow_hdr_threshold = _glow
	for key in _env:
		(format.part_by("table") as TablePart)._env.set(key, _env[key])
	if _foil >= 0.0:
		(format.part_by("table") as TablePart)._plan.foil = _foil
	var end := float((subs.words.back() as Dictionary)["t1"]) + 4.0
	print("table_look_probe: %d synthetic words, %.0fs, %d actions" % [subs.words.size(), end,
		(parse["actions"] as Array).size()])
	if _every > 0.0:
		_times = []
		var tt := _every
		while tt < end:
			_times.append(tt)
			tt += _every
	if _marks:
		_times = [1.5]
		var at := _action_times(parse, subs.words, Director.intro_hold)
		for a in at:
			for d in [0.2, 1.4, 2.4, 4.5]:
				_times.append(float(a) + d)
		_times.append(end - 2.0)
	var t := 0.0
	Spectrum.virtual_clock = 0.0
	if _wash >= 0:
		# one step so the table is built, then the shuffle is nothing but the wash
		Spectrum.current.time = t
		subs._process(DT)
		format.advance(Spectrum.current, DT, 1.0)
		var tmed := format.part_by("table") as TablePart
		var dur := float(TableShuffle.RUNS["wash"]["dur"][1])
		tmed._shuffles.moves = [{"kind": "wash", "t0": 0.15, "dur": dur, "pause": 1000.0, "seed": _wash,
			"plan": tmed._shuffles._wash_plan(_wash, dur)}]
		var at := float(tmed._times()["shuffle"]) + 0.15
		print("table_look_probe: the wash runs %.1f-%.1f s, mixing %s s into it" % [at, at + dur,
			str((tmed._shuffles.moves[0]["plan"] as Dictionary)["mix"])])
		if _clip.y > _clip.x:
			_clip += Vector2(at, at)
	if _clip.y > _clip.x:
		_times = []
		var tc := _clip.x
		while tc <= _clip.y:
			_times.append(tc)
			tc += DT
	_times.sort()
	var step := 0
	var frame := 0
	for want in _times:
		while t < float(want):
			t += DT
			Spectrum.virtual_clock = t
			Spectrum.current.time = t
			subs._process(DT)
			if not _fill:
				(format.part_by("table") as TablePart)._light_part._card_lights = []
			format.advance(Spectrum.current, DT, 1.0)
			if not _ink.is_empty():
				(format.part_by("table") as TablePart)._title.ink = Color.html(_ink)
			for f in (format.part_by("table") as TablePart)._lights:
				for key in _candle:
					((f as Dictionary)["light"] as OmniLight3D).set(key, _candle[key])
			for k in _dark:
				if int(k) >= 0 and int(k) < (format.part_by("table") as TablePart)._lights.size():
					(((format.part_by("table") as TablePart)._lights[int(k)] as Dictionary)["light"] as OmniLight3D).light_energy = 0.0
				elif int(k) == -1:
					(format.part_by("table") as TablePart)._lamp.light_energy = 0.0
			var rig = (format.part_by("table") as TablePart)._light_part._rig
			for sn in (rig.suns if rig != null else []):
				for key in _sun:
					(sn as Light3D).set(key, _sun[key])
			for k in _dark_lamps:
				if rig != null and int(k) >= 0 and int(k) < (rig.lamps as Array).size():
					(((rig.lamps as Array)[int(k)] as Dictionary)["light"] as Light3D).light_energy = 0.0
				elif rig != null and int(k) == -1:
					for sn in rig.suns:
						(sn as Light3D).light_energy = 0.0
			# a real frame only now and then, and for the last few before a photograph - the
			# cards' faces are drawn by viewports that need frames of their own to draw in
			step += 1
			if step % 20 == 0 or float(want) - t < 0.2:
				await get_tree().process_frame
		for _i in (1 if _clip.y > _clip.x else 3):
			await get_tree().process_frame
		var img := stage.get_texture().get_image()
		if want == _times[0] and _things:
			var tm := format.part_by("table") as TablePart
			for th in tm._things_part.on_table:
				var n3: Node3D = (th as Dictionary)["node"]
				print("table_look_probe: thing %-44s group %-6s at (%.3f, %.3f) x%.2f, %d lit"
					% [String((th as Dictionary)["name"]).substr(0, 44),
					String((th as Dictionary)["group"]), n3.position.x, n3.position.z, n3.scale.x,
						int((th as Dictionary)["lit"])])
			for f in tm._lights:
				var l: OmniLight3D = (f as Dictionary)["light"]
				print("table_look_probe: light of %d flame%s at (%.3f, %.3f, %.3f) energy %.3f (base %.3f) shadows %s" % [
					((f as Dictionary)["flames"] as Array).size(), "" if ((f as Dictionary)["flames"] as Array).size() == 1
						else "s",
					l.position.x, l.position.y, l.position.z, l.light_energy, float((f as Dictionary)["energy"]),
						str(l.shadow_enabled)])
			print("table_look_probe: lamp energy %.2f shadows %s" % [tm._lamp.light_energy, str(tm._lamp.shadow_enabled)])
			var rig = tm._light_part._rig
			if rig != null:
				for li in (rig.lamps as Array).size():
					var lm: Dictionary = (rig.lamps as Array)[li]
					var ll: Light3D = lm["light"]
					print("table_look_probe: set dresser's lamp %d \"%s\" at (%.3f, %.3f, %.3f) energy %.3f%s" % [li,
						String((lm["spec"] as Dictionary).get("name", "")), ll.global_position.x, ll.global_position.y,
							ll.global_position.z,
						ll.light_energy, " (moved out of the shot)" if bool(lm.get("moved", false)) else ""])
		if want == _times[0] and _looks:
			_print_looks(format.part_by("table") as TablePart)
		if want == _times[0] and _events:
			var table := format.part_by("table") as TablePart
			print("table_look_probe: schedule ", table._sched)
			print("table_look_probe: events ", table._times()["events"])
			if "_slots" in table:
				print("table_look_probe: slots ", table.get("_slots"))
			for r in table._work.runs:
				print("table_look_probe: act %s %.1f - %.1f"
					% [String((table._work.acts[int((r as Dictionary)["i"])] as Dictionary)["name"]), float(r["t0"]),
					float(r["t1"])])
		if want == _times[0]:
			var tmed := format.part_by("table") as TablePart
			var cur := stage.get_camera_3d()
			print("table_look_probe: camera is the table's: %s; env glow %s threshold %.2f; foil %.2f" % [
				str(cur == tmed._cam), str(tmed._cam.environment.glow_enabled if tmed._cam.environment else false),
				tmed._env.glow_hdr_threshold, tmed._plan.foil])
		for ci in (format.part_by("table") as TablePart)._cards.size():
			var cm: MeshInstance3D = (format.part_by("table") as TablePart)._cards[ci]
			if cm.visible and float(cm.get_meta("fill", 0.0)) > 0.0:
				print("table_look_probe: t=%.1f card %d near the lens, fill %.3f" % [want, ci, float(cm.get_meta("fill", 0.0))])
		var path := "%s_t%05.1f.png" % [_out, float(want)]
		if _clip.y > _clip.x:
			path = "%s_c%04d.png" % [_out, frame]
			frame += 1
		img.save_png(path)
		var st := _spread(img)
		if st < 0.02:
			_flat += 1
		if _clip.y <= _clip.x or frame == 1:
			print("table_look_probe: t=%.1f -> %s (spread %.3f, the stage's last frame %.2f ms on the GPU)" % [want, path, st,
				RenderingServer.viewport_get_measured_render_time_gpu(stage.get_viewport_rid())])
	if _timing > 0:
		# the show plays on, so every flame flickers and every candle's shadow is drawn again each frame
		var ms: Array = []
		for _i in _timing:
			t += DT
			Spectrum.virtual_clock = t
			Spectrum.current.time = t
			subs._process(DT)
			format.advance(Spectrum.current, DT, 1.0)
			for f in (format.part_by("table") as TablePart)._lights:
				for key in _candle:
					((f as Dictionary)["light"] as OmniLight3D).set(key, _candle[key])
			await get_tree().process_frame
			ms.append(RenderingServer.viewport_get_measured_render_time_gpu(stage.get_viewport_rid()))
		ms.sort()
		print("table_look_probe: %d frames from %.1f s, the stage's GPU time: median %.2f ms, fastest %.2f ms" % [
			_timing, float(_times.back()), float(ms[ms.size() / 2]), float(ms[0])])
	print("table_look_probe: done, %d flat" % _flat)
	Spectrum.virtual_clock = -1.0
	Director.hold(false)
	Director.detach()
	stage.queue_free()
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit(1 if _flat > 0 else 0)


## Words at a steady pace from the intro on, a rest at each sentence end, and each action's own
## rest (plus a beat either side) where the voice would take it.
static func timeline(parse: Dictionary, word: float, intro: float) -> Array:
	var out: Array = []
	var rests := {}
	for a in parse["actions"]:
		var k := int((a as Dictionary)["after"])
		rests[k] = float(rests.get(k, 0.0)) + float((a as Dictionary)["dur"]) + 0.5
	# (the intro, and the settle the voice rests after it - [method CardReading.parse])
	var t := intro + float(parse.get("settle", 0.0))
	var sentence := 0
	var spoken: PackedStringArray = parse["spoken"]
	for i in spoken.size():
		if rests.has(i):
			t += float(rests[i])
			sentence += 1
		out.append({"text": spoken[i], "t0": t, "t1": t + word * 0.85, "sentence": sentence})
		t += word
	return out


## When each action begins in that timeline (roughly - the format places them itself).
static func _action_times(parse: Dictionary, words: Array, intro: float) -> Array:
	var out: Array = []
	for a in parse["actions"]:
		var k := int((a as Dictionary)["after"])
		var at := intro if k <= 0 else float((words[k - 1] as Dictionary)["t1"])
		out.append(at + 0.2)
	return out


func _spread(img: Image) -> float:
	var lo := 1.0
	var hi := 0.0
	for y in range(0, img.get_height(), 24):
		for x in range(0, img.get_width(), 24):
			var l := img.get_pixel(x, y).get_luminance()
			lo = minf(lo, l)
			hi = maxf(hi, l)
	return hi - lo


## Each held card's looks at its back, as the table will pose them: from when the card is fully up
## until it is laid, every stretch it is turned, and whether it went round (a pirouette).
func _print_looks(tm: TablePart) -> void:
	var tt := tm._times()
	var draws: Array = tt["draw"]
	var lays: Array = tt["lay"]
	for k in draws.size():
		var d: Array = draws[k]
		if float(d[0]) == INF:
			continue
		var s := maxf(float(d[1]), 0.05)
		var up_at := float(d[0]) + (float(d[3]) + (TablePart.JUMP_RISE if String(d[2]) == "jumper" else TablePart.RISE_END)) \
			* s
		var until := float((lays[k] as Array)[0])
		var from := -1.0
		var most := 0.0
		var t := up_at
		while t < minf(until, up_at + 600.0):
			var a := absf(tm._turn_of(k, t, up_at, until))
			if a > 1e-4 and from < 0.0:
				from = t
				most = 0.0
			most = maxf(most, a)
			if a <= 1e-4 and from >= 0.0:
				print("table_look_probe: card %d looks at its back %.1f-%.1f s%s"
					% [k + 1, from, t, " - a PIROUETTE" if most > TAU else ""])
				from = -1.0
			t += 1.0 / 30.0

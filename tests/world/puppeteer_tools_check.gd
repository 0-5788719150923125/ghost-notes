extends "res://tests/probe_case.gd"

## The puppeteer's tools (data/toolsets/acts.json) on a table stood as the set dresser's is -
## built on a worker thread by [TriedAside], over an episode under a root of its own:
##
##   - `parts` names every working part of the set table, where its points are on it, and which thing holds
##     a flame;
##   - `act` keeps a grinding act and answers that nothing in it passes through anything - and says it of an
##     act driving the pestle through the bowl's wall (the control), and says what could not be kept (an act
##     naming a thing the table does not have);
##   - `watch` hands back a sheet of six frames of an act, each a picture of the table (not one flat color),
##     and the frames differ as the pestle goes round (the control: two pictures of one moment do not);
##   - `submit` asks once for what was never watched, then hands the acts in - `submitted.json`, which the
##     producer lands as `acts.json` ([method ShowProducer._lands]);
##   - a bake goes on to the next call ([method WorkPhysics.carry]): the grinding put again, its table takes up
##     what the last call baked, and answers as before. The control: the first call's table, with nothing baked
##     before it, takes nothing up;
##   - the app draws while the work bakes ([method StoodAside.worked_out]): a long act put, the app's own thread
##     sees its bake part way through and closes the tools, and the call answers that it was given up (baked on
##     the app's thread, no frame could ever see it part way).
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/world/puppeteer_tools_check.gd 400
##
## A boot probe (the format reaches the Director) on the GPU (a picture needs a real renderer).

const Live := preload("res://tests/world/table_work_live_check.gd")
const ROOT := "user://puppeteer_tools_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	if not StoodAside.can_stand() or not PropStudio.can_see():
		_ok(false, "this run cannot stand a table or take a picture (GHOST_PROBE_GPU=1, under a ghost boot)")
		_done()
		return
	Episode.root = ROOT
	var ep := Episode.open("puppeteer-check", 5151)
	DirAccess.make_dir_recursive_absolute(ep.dir)
	for f in DirAccess.get_files_at(ep.dir):
		Files.remove(ep.dir.path_join(f))
	var positions := [{"name": "the base", "work": "the ink is poured in"}, {"name": "the heart", "work": "the herbs are ground"}]
	ep.write_json("plan", {"episode_title": "A Brew", "spread": {"name": "Two", "positions": positions},
		"look": PrintedFace.look_safe({"deck_name": "The Test Deck", "candles": 1})})
	ep.write_json("draw",
		{"seed": ep.seed,
			"cards": Dealt.listed(EpisodePlan.DEALT).shuffled(preload("res://tests/fixture_deck.gd").cards(), ep.seed,
			false).slice(0, 2)})
	var table := Live._table()
	ep.write_json("table", table)
	var tools := PaperEpisode.tools_of(ep, "acts")
	# Parts
	var parts: Dictionary = await tools.call_tool("parts", {})
	var said := String(parts.get("text", ""))
	_ok(said.contains("\"cauldron\"") and said.contains("part \"brew\"") and said.contains("mouth")
		and said.contains("free joint"),
		"parts does not name the bench's working parts and points:\n%s" % said)
	# ACT: kept, nothing through anything; the control through the bowl's wall; a thing not there
	var acts: Array = (Live._acts()["acts"] as Array).duplicate(true)
	acts.append({"name": "smash", "beat": 2, "about": "x", "length": 3,
		"tracks": [{"thing": "pestle", "part": "pestle", "law": "aim",
		"tip": {"point": "tip", "around": "mortar.floor", "lift": -4.0, "radius": 5.0, "period": 3.0},
		"grip": {"point": "grip", "around": "mortar.floor", "lift": 9, "radius": 6, "period": 3.0}}]})
	acts.append({"name": "ghost-jar", "beat": 1, "about": "x", "length": 2,
		"tracks": [{"thing": "a jar nobody built", "law": "carry", "to": [0, 0, 0]}]})
	var put: Dictionary = await tools.call_tool("act", {"acts": acts})
	var answer := String(put.get("text", ""))
	var grind_line := _block(answer, "grind")
	var smash_line := _block(answer, "smash")
	_ok(grind_line.contains("Nothing passes through anything"), "act says the grinding passes through something: %s\n%s"
		% [grind_line, answer])
	_ok(smash_line.contains("PASSES THROUGH"), "the control: act does not catch the pestle driven through the bowl: %s"
		% smash_line)
	_ok(answer.contains("a jar nobody built"), "act does not say an act naming a thing the table lacks was left out:\n%s"
		% answer)
	await tools.call_tool("remove", {"names": ["smash", "ghost-jar"]})
	# One table for the session, its bake going on: the grinding put again as it was is bound to the table
	# the first call stood, and baked again only from where the draft changed - never from the start
	var first_ph: WorkPhysics = ((tools.given["stage"] as TriedAside).format.part_by("episode_set") as EpisodeSetPart)._tw.physics
	_ok(first_ph != null and first_ph._clear_at == 0.0,
		"the control: the first act call's table took up a bake, none made before it (at %s s)"
		% (str(first_ph._clear_at) if first_ph != null else "-"))
	var again: Dictionary = await tools.call_tool("act", {"acts": [acts[2]]})
	var next_ph: WorkPhysics = ((tools.given["stage"] as TriedAside).format.part_by("episode_set") as EpisodeSetPart)._tw.physics
	_ok(next_ph != null and next_ph == first_ph, "the second act call stood the table again")
	_ok(next_ph != null and float(next_ph.resumed_at) > 0.0,
		"the second act call baked its table from the start (taken up at %s s)"
		% (str(next_ph.resumed_at) if next_ph != null else "-"))
	_ok(_block(String(again.get("text", "")), "grind").contains("Nothing passes through anything"),
		"put again as it was, the grinding's answer changed:\n%s" % String(again.get("text", "")))
	# Watch: six frames of the grinding, each a picture, and they differ
	var watched: Dictionary = await tools.call_tool("watch", {"name": "grind"})
	var sheet: Image = (watched.get("images", []) as Array)[0] if not (watched.get("images", []) as Array).is_empty() else null
	_ok(sheet != null, "watch handed back no picture: %s" % String(watched.get("text", "")))
	if sheet != null:
		var tiles: Array = []
		for i in 6:
			var tw := sheet.get_width() / 3
			var th := sheet.get_height() / 2
			tiles.append(sheet.get_region(Rect2i((i % 3) * tw + 2, (i / 3) * th + 2, tw - 4, th - 4)))
		var spread := _spread(tiles[0])
		_ok(spread > 0.02, "a watched frame is one flat color (spread %s)" % spread)
		var moved := _diff(tiles[1], tiles[2])
		_ok(moved > 0.0005, "the grinding's frames do not differ as the pestle goes round (%s)" % moved)
		var same := _diff(tiles[1], tiles[1])
		_ok(same == 0.0, "the control: a frame differs from itself")
	# Submit: asks once for what was never watched, then hands the work in
	var first: Dictionary = await tools.call_tool("submit", {})
	_ok(bool(first.get("error", false)) and String(first["text"]).contains("Not watched"),
		"submit does not ask for the acts never watched: %s" % String(first.get("text", "")))
	var second: Dictionary = await tools.call_tool("submit", {})
	_ok(not bool(second.get("error", false)) and tools.submitted, "submit did not hand the work in: %s"
		% String(second.get("text", "")))
	var prod := ShowProducer.new(ep, {"title": "Brews", "brief": "A brief."})
	var err := prod._lands("acts", FileAccess.get_file_as_string(ep.job_dir("acts").path_join(AgentToolset.SUBMISSION)))
	_ok(err.is_empty() and ep.has("acts"), "the handed-in acts did not land: %s" % err)
	# The app draws while the work bakes: a long act put, the tools closed from a frame that sees its bake part way
	var long: Dictionary = (acts[2] as Dictionary).duplicate(true)
	long["name"] = "grind-long"
	long["beat"] = "close"
	long["length"] = 120
	var was: WorkPhysics = ((tools.given["stage"] as TriedAside).format.part_by("episode_set") as EpisodeSetPart)._tw.physics
	var was_at: float = float(was.resumed_at) if was != null else -1.0
	var box := {}
	var go := func() -> void:
		box["got"] = await tools.call_tool("act", {"acts": [long]})
	go.call()
	var seen := -1
	var full := -1
	while not box.has("got"):
		await get_tree().process_frame
		# (let go of as the call ends, a frame before its answer is in hand)
		var stood := (tools.given["stage"] as TriedAside).format
		var m: Variant = stood.part_by("episode_set") if stood != null else null
		var ph: WorkPhysics = m._tw.physics if m != null and is_instance_valid(m) and m._work != null else null
		if seen < 0 and ph != null and ph == was and int(ph._k) > int(float(ph.resumed_at) * WorkPhysics.FPS) \
			+ WorkPhysics.FPS \
				and float(ph.resumed_at) > float(was_at):
			# ...how far the call bakes: through the end of the long act, the last of the rehearsal
			var end := 0.0
			for r: Variant in m._work.runs:
				end = maxf(end, float((r as Dictionary)["t1"]))
			full = int(ceil((end + WorkPhysics.REPORT_AFTER) * WorkPhysics.FPS))
			seen = int(ph._k)
			tools.release()
	_ok(seen > 0 and seen < full - WorkPhysics.FPS, "the app's thread never saw the long act's bake part way through (at frame %d of %d) - it was baked on the app's own thread" % [seen, full])
	_ok(String((box["got"] as Dictionary).get("text", "")).contains("closed while it was baked"),
		"closed part way through its bake, the call did not say it was given up:\n%s"
		% String((box["got"] as Dictionary).get("text", "")))
	tools.release()
	_done()


## What `act` answered of act [param name]: its lines, from its own to the next act's.
static func _block(answer: String, name: String) -> String:
	var out := PackedStringArray()
	var mine := false
	for line in answer.split("\n"):
		if line.begins_with("\""):
			mine = line.begins_with("\"%s\"" % name)
		if mine:
			out.append(line)
	return "\n".join(out)


## How much a picture's colors spread (the standard deviation of its gray, 0-1, over a coarse grid).
static func _spread(img: Image) -> float:
	var vals: Array = []
	for y in range(0, img.get_height(), 8):
		for x in range(0, img.get_width(), 8):
			vals.append(img.get_pixel(x, y).get_luminance())
	var mean := 0.0
	for v: Variant in vals:
		mean += float(v)
	mean /= maxf(float(vals.size()), 1.0)
	var s := 0.0
	for v: Variant in vals:
		s += (float(v) - mean) * (float(v) - mean)
	return sqrt(s / maxf(float(vals.size()), 1.0))


## The mean difference of two pictures' gray, over a coarse grid.
static func _diff(a: Image, b: Image) -> float:
	var s := 0.0
	var n := 0
	for y in range(0, mini(a.get_height(), b.get_height()), 4):
		for x in range(0, mini(a.get_width(), b.get_width()), 4):
			s += absf(a.get_pixel(x, y).get_luminance() - b.get_pixel(x, y).get_luminance())
			n += 1
	return s / maxf(float(n), 1.0)


func _done() -> void:
	Episode.root = Episode.ROOT
	print("puppeteer_tools_check: %s (%d failure%s)"
		% ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(1 if _fails > 0 else 0)

extends Node

## Not a test. A real studio (the studio (data/formats/studio.json)) driven over show time headless, no GPU, and what it moves
## audited ([ShowAudit], sampled by [RigSamples]): each wrong said once for every stretch it goes on for, with when and its worst.
## At every moment sampled the acts' motions that reach it are waited for first; their sounds are never made or read, and the
## show's holds for them are passed by (the probe drives the clock).
##
##   tests/run_boot_probe.sh tests/studio/studio_audit_probe.gd 1800 [--rate 30] [--from 0] [--to S] [--acts]
##   tests/run_boot_probe.sh tests/studio/studio_audit_probe.gd 3600 --note <note .md> --episode <a copy of its episode folder> \
##       [--rate 30] [--from 0] [--to S] [--acts] [--at T,T] [--out <dir>]
##
## With no note, the fixture show: [constant FIXTURE] read at a steady voice ([method ActMarks.rehearsal]), its things the fixture
## props (tests/fixtures/studio/), the head the fixture bank. With `--note` and `--episode`, a real episode as its last take
## played it: the take's document and word times (the copy's `take.json`: `book`, `words`, `bookend`), its table read from the
## copy, the note's Format block (makes, places, marks, takes, levels) and its Camera card's cameras.
##
## Read-only: the note and the copy are only read. The makes the note keeps are copied out of the library into the probe's own
## (`--out`, by default the project's dist/show_audit/, which carries a .gdignore) and read from there, as the fixture props are
## kept there: nothing is written but under it. `--acts` says where each act runs; `--at` each thing at those moments - its
## middle, its box in the world, whether it is held and in view - how deep each two are in each other, where the eye is and which
## way it faces, and the head's mouth and the spans of its plan holding then ([method spans_at]).

## The fixture show's words: the blocks brought up, knocked and scraped, the brush over the windscreen and the lens, the fur
## rubbed and a tap on the camera on its own.
const FIXTURE := """Hello there. A quiet one tonight, just the sounds and me.

<!-- rub: fur, left, 8 -->
Soft and slow on the left side, while I talk to you for a little while.

<!-- knock: blocks, 7 -->
Now the wooden blocks, knocked together a few times, close to the microphone.

<!-- scrape: blocks, 7, slow -->
And one along the other, slowly, so the grain catches and creaks.

<!-- brush: fur, right, 8 -->
The big soft brush over the top of the microphone now, side to side.

<!-- tap: camera, 4, alone -->

<!-- brush: lens, 6 -->
A little dust off the lens, so you can see me clearly.

Goodbye now, and sleep well.
"""
## The fixture props, each the make of its role.
const FIXTURE_PROPS := {"camera": "vlog_camera", "tripod": "tripod", "ring_light": "ring_light", "microphone": "microphone",
	"block": "wood_block", "brush": "powder_brush", "room": "room"}
## How long the show is held for an act's motion before the probe gives up on it (ms).
const MOTION_WAIT := 120000


## A feed whose clock the probe drives.
class DrivenFeed extends ShowFeed:
	var at := 0.0

	func show_time() -> float:
		return at


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var opt := {"rate": "30", "from": "0", "to": "", "note": "", "episode": "", "at": "",
		"out": ProjectSettings.globalize_path("res://dist/show_audit")}
	var acts := false
	for i in args.size():
		var a := String(args[i]).trim_prefix("--")
		if a == "acts":
			acts = true
		elif opt.has(a) and i + 1 < args.size():
			opt[a] = String(args[i + 1])
	var out := String(opt["out"])
	DirAccess.make_dir_recursive_absolute(out)
	if not FileAccess.file_exists(out.path_join(".gdignore")):
		FileAccess.open(out.path_join(".gdignore"), FileAccess.WRITE).close()
	var show: Dictionary
	if String(opt["note"]).is_empty():
		show = fixture_show(out.path_join("fixture_library"))
	else:
		show = episode_show(String(opt["note"]), String(opt["episode"]), out.path_join("library"))
	if show.has("error"):
		print("studio_audit_probe: " + String(show["error"]))
		get_tree().quit(2)
		return
	var st := mount(self, show)
	var studio: Format = st["studio"]
	print("studio_audit_probe: %d words, the last ending at %.1f s" % [(show["words"] as Array).size(), last_word(show["words"])])
	var began := Time.get_ticks_msec()
	if not await stand(st, get_tree()):
		print("studio_audit_probe: the set never stood, or the acts were never made")
		get_tree().quit(1)
		return
	print("studio_audit_probe: set and first motions in %.1f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	if acts:
		for i in (studio.part(HandsPart) as HandsPart)._acts.size():
			var a: Dictionary = (studio.part(HandsPart) as HandsPart)._acts[i]
			print("studio_audit_probe: act %2d %-8s %-7s %-12s %8.2f - %8.2f%s"
				% [i, String(a["verb"]), String(a["thing"]), String(a["side"]),
				(studio.part(HandsPart) as HandsPart)._t0[i], (studio.part(HandsPart) as HandsPart)._t1[i], "  alone"
					if bool(a["alone"]) else ""])
	var rate := float(opt["rate"])
	var t_from := float(opt["from"])
	var t_to := float(opt["to"]) if not String(opt["to"]).is_empty() else end_of(st)
	var samples := RigSamples.new()
	var audit := ShowAudit.new()
	began = Time.get_ticks_msec()
	var looks: Array = Array(String(opt["at"]).split_floats(",", false))
	var ok: bool = await drive(st, t_from, t_to, rate, get_tree(), func(t: float) -> void:
		var f := samples.frame(studio, t)
		audit.add(f)
		if not looks.is_empty() and t + 0.5 / rate >= float(looks[0]):
			looks.pop_front()
			print(said(f))
			print(spans_at(studio.eye_plan(), t)))
	print("studio_audit_probe: %.1f s to %.1f s at %d a second, in %.0f s%s"
		% [t_from, t_to, int(rate), (Time.get_ticks_msec() - began) / 1000.0,
		"" if ok else " (gave up waiting for a motion)"])
	print(audit.report())
	release(st)
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit(0 if ok else 1)


# --- the shows ---------------------------------------------------------------------------------------------------------

## The fixture show: [constant FIXTURE] at a steady voice, the fixture props kept in a library at [param library] (a folder of its
## own, on a real disk) and the fixture head bank. `{doc, words, cameras, intro, outro}`.
static func fixture_show(library: String) -> Dictionary:
	Library.root = library
	var makes := {}
	for role: Variant in FIXTURE_PROPS:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/studio/%s.prop.json"
			% FIXTURE_PROPS[role]))
		if not (d is Dictionary):
			continue
		var thing: Dictionary = (d as Dictionary)["thing"]
		if ThingLibrary.keep(thing, (d as Dictionary)["materials"], String((d as Dictionary).get("line", "")), true).is_empty():
			makes[role] = {"kept": String(thing["name"])}
	var words := ActMarks.rehearsal(ActMarks.new(HandsPart.of("studio")).parse(FIXTURE))
	var doc := {"source": FIXTURE, "title": "Audit", "format": {"makes": makes},
		"head": HeadBank.phrases_of(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/studio/head_bank.json")))}
	return {"doc": doc, "words": words, "cameras": [], "intro": ShowFeed.INTRO_DEFAULT, "outro": ShowFeed.OUTRO_DEFAULT}


## A real episode as its last take played it: the take's document and words from the copy [param episode] (its `take.json`), its
## table read from the copy, note [param note]'s Format block and cameras - the makes it keeps copied into a library at [param
## library] and read from there. `{doc, words, cameras, intro, outro}`, or `{error}`.
static func episode_show(note: String, episode: String, library: String) -> Dictionary:
	if not episode.is_absolute_path():
		episode = ProjectSettings.globalize_path("res://" + episode)
	var take: Variant = JSON.parse_string(FileAccess.get_file_as_string(episode.path_join("take.json")))
	if not (take is Dictionary) or not ((take as Dictionary).get("book") is Dictionary):
		return {"error": "no take in %s (its take.json)" % episode}
	if not episode.begins_with(ProjectSettings.globalize_path("res://dist")):
		return {"error": "the episode must be a copy under the project's dist/, never the author's own: %s" % episode}
	var block := FrontMatter.read_block(FileAccess.get_file_as_string(note))
	var ghost: Dictionary = block["data"] if block.get("ok") == true and block.get("data") is Dictionary else {}
	var doc: Dictionary = ((take as Dictionary)["book"] as Dictionary).duplicate(true)
	if ghost.get("format") is Dictionary:
		doc["format"] = (ghost["format"] as Dictionary).duplicate(true)
	if doc.get("table") is Dictionary:
		(doc["table"] as Dictionary)["dir"] = episode
	# the document's `parts` as the reading hands them now ([method PartRows.shown]), never as the take kept them: the note's
	# block, then what the episode keeps of its own - its rows, its things' places laid in by name ([Things])
	if not (doc.get("format") is Dictionary):
		doc["format"] = {}
	var fmt: Dictionary = doc["format"]
	var parts: Dictionary = (fmt.get("parts", {}) as Dictionary).duplicate(true) if fmt.get("parts") is Dictionary else {}
	var own := EpisodeOwn.read(episode)
	var rows: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
	for k: String in rows:
		var mine: Dictionary = parts.get(k.get_slice(".", 0), {}) if parts.get(k.get_slice(".", 0)) is Dictionary else {}
		mine[k.get_slice(".", 1)] = rows[k]
		parts[k.get_slice(".", 0)] = mine
	var store := Things.new()
	store.apply(EpisodeOwn.things_of(own))
	doc["parts"] = (store.laid({"parts": parts}).get("parts", {}) as Dictionary).duplicate(true)
	# the makes it plays, copied out of the library into the probe's own, then read only from there
	var from := ThingLibrary.dir()
	Library.root = library
	DirAccess.make_dir_recursive_absolute(ThingLibrary.dir())
	var set_part: Dictionary = (doc["parts"] as Dictionary).get("set", {}) \
		if (doc["parts"] as Dictionary).get("set") is Dictionary \
		else {}
	var makes: Dictionary = set_part.get("makes", {}) if set_part.get("makes") is Dictionary \
		else fmt.get("makes", {}) if fmt.get("makes") is Dictionary else {}
	for role: Variant in makes:
		var name := String((makes[role] as Dictionary).get("kept", "")) if makes[role] is Dictionary else ""
		var file := Manuscript.slug(name).path_join(KeptVersions.FILE)
		if not name.is_empty() and FileAccess.file_exists(from.path_join(file)):
			Files.write_text(ThingLibrary.dir().path_join(file), FileAccess.get_file_as_string(from.path_join(file)))
		elif not name.is_empty():
			print("studio_audit_probe: the library keeps no %s (%s): its role stands with its own make" % [name, role])
	var cams: Array = (ghost.get("camera", {}) as Dictionary).get("cameras", []) if ghost.get("camera") is Dictionary else []
	var ends: Dictionary = (take as Dictionary).get("bookend", {}) if (take as Dictionary).get("bookend") is Dictionary else {}
	return {"doc": doc, "words": (take as Dictionary).get("words", []), "cameras": cams,
		"intro": float(ends.get("in", ShowFeed.INTRO_DEFAULT)), "outro": float(ends.get("out", ShowFeed.OUTRO_DEFAULT))}


# --- driving it --------------------------------------------------------------------------------------------------------

## Show [param show] played by a studio on a stage of its own under [param host] (small: nothing is drawn), its clock the probe's
## ([param own_feed] where one is handed), its sounds never made or read unless [param heard]. `{studio, subs, feed, stage}`.
static func mount(host: Node, show: Dictionary, own_feed: DrivenFeed = null, heard := false) -> Dictionary:
	var stage := SubViewport.new()
	stage.size = Vector2i(320, 180)
	stage.own_world_3d = true
	host.add_child(stage)
	var feed := own_feed if own_feed != null else DrivenFeed.new()
	feed.intro_hold = float(show.get("intro", ShowFeed.INTRO_DEFAULT))
	feed.outro_hold = float(show.get("outro", ShowFeed.OUTRO_DEFAULT))
	feed.cameras = show.get("cameras", [])
	var studio := Format.make("studio") as Format
	(studio.part(HandsPart) as HandsPart)._sounds.auto = heard
	(studio.part(HandsPart) as HandsPart)._sounds.reads = heard
	studio.mount(stage)
	# (after mounting, which hands it the show's own)
	studio.feed = feed
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	subs.clock = func() -> float: return feed.at
	subs.words = show["words"]
	subs.document = show["doc"]
	host.add_child(subs)
	studio.bind_captions(subs)
	return {"studio": studio, "subs": subs, "feed": feed, "stage": stage}


## The studio stood: advanced at the show's start until its set stands and every act is placed and its first motion made. False
## where that never comes.
static func stand(st: Dictionary, tree: SceneTree) -> bool:
	var studio: Format = st["studio"]
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < MOTION_WAIT:
		studio.advance(null, 0.0, 1.0)
		if not studio.world_set.is_empty() \
			and ((studio.part(HandsPart) as HandsPart)._acts.is_empty()
			or (not (studio.part(HandsPart) as HandsPart)._made.is_empty() and motion_ready(studio))):
			return true
		await tree.process_frame
	return false


## Every moment from [param t0] to [param t1], [param rate] a second: the studio advanced to it and held there until the acts'
## motions that reach it are made, then [param each] called with its time. False where a motion never came.
static func drive(st: Dictionary, t0: float, t1: float, rate: float, tree: SceneTree, each: Callable) -> bool:
	var studio: Format = st["studio"]
	var feed: DrivenFeed = st["feed"]
	var dt := 1.0 / rate
	var n := 0
	var t := t0
	while t <= t1 + 1e-6:
		feed.at = t
		studio.advance(null, dt, 1.0)
		var began := Time.get_ticks_msec()
		while not motion_ready(studio):
			if Time.get_ticks_msec() - began > MOTION_WAIT:
				return false
			await tree.process_frame
			studio.advance(null, 0.0, 1.0)
		each.call(t)
		n += 1
		# (the engine let breathe now and then: what was freed goes)
		if n % 200 == 0:
			await tree.process_frame
		t = t0 + float(n) * dt
	return true


## Whether every act going on at the studio's moment has its motion made that far, no motion is being made and what keeps the
## blocks clear is worked out for it ([method HandsPart.clear_ready]): what the show would otherwise hold for ([method
## HandsPart.hold_for_sounds]'s motion half).
static func motion_ready(studio: Format) -> bool:
	if studio.world_set.is_empty() or (studio.part(HandsPart) as HandsPart)._make_task >= 0 \
		or not (studio.part(HandsPart) as HandsPart).clear_ready():
		return false
	for i in (studio.part(HandsPart) as HandsPart)._t0.size():
		if (studio.part(HandsPart) as HandsPart)._t0[i] == INF or (studio.part(HandsPart) as HandsPart)._now \
			< (studio.part(HandsPart) as HandsPart)._t0[i] - HandsPart.WAIT_AHEAD or (studio.part(HandsPart) as HandsPart)._now \
			> (studio.part(HandsPart) as HandsPart)._t1[i]:
			continue
		if i >= (studio.part(HandsPart) as HandsPart)._made.size() or (studio.part(HandsPart) as HandsPart)._made[i] == null:
			return false
		if not bool(((studio.part(HandsPart) as HandsPart)._acts[i] as Dictionary)["timed"]) \
			and (studio.part(HandsPart) as HandsPart)._now \
			- (studio.part(HandsPart) as HandsPart)._t0[i] \
			> float(((studio.part(HandsPart) as HandsPart)._made[i] as Dictionary)["secs"]) - 1.0:
			return false
	return true


## What of head plan [param plan] holds at [param t] (s), in words: the mouth (listener frame), the spans of its feel holding then
## (`near`, `shows`, `looks`) and the reach they allow.
static func spans_at(plan: Dictionary, t: float) -> String:
	if plan.is_empty():
		return "  (no head plan)"
	var feel: Dictionary = plan.get("feel", {})
	var held := PackedStringArray()
	for k: String in ["near", "shows", "looks"]:
		for sp: Variant in feel.get(k, []):
			if sp is Array and t >= float((sp as Array)[0]) - 2.0 and t <= float((sp as Array)[1]) + 2.0:
				held.append("%s %s" % [k, str((sp as Array).slice(0, 3))])
	return "  head: the mouth at %s, reach %.2f; %s" % [str(HeadPlan.posed(plan, t).mouth.snappedf(0.001)),
		HeadPlan.reach_at(plan, t), ", ".join(held) if not held.is_empty() else "no span"]


## Frame [param f] ([RigSamples]) in words: each thing's middle, its box in the world, whether it is held and in view, and how
## deep each two are in each other where they are (cm).
static func said(f: Dictionary) -> String:
	var eye: Transform3D = (f.get("eye", {}) as Dictionary).get("xf", Transform3D())
	var ahead := -eye.basis.z
	# (which way it faces: degrees round from facing the camera's side of the set, -z, positive to the set's +x, and over level)
	var lines := PackedStringArray(["studio_audit_probe: at %.2f s, the eye at %s facing %.0f deg round, %.0f deg up"
		% [float(f["t"]), str(eye.origin.snappedf(0.001)), rad_to_deg(atan2(ahead.x, -ahead.z)),
		rad_to_deg(asin(clampf(ahead.y, -1.0, 1.0)))]])
	var one := ShowAudit.new()
	one.add(f)
	var things: Dictionary = f["things"]
	for k: Variant in things:
		var d: Dictionary = things[k]
		var w: AABB = (d["xf"] as Transform3D) * (d["box"] as AABB)
		lines.append("  %-11s middle %s  box %s .. %s%s%s"
			% [k, str(((d["xf"] as Transform3D) * (d["box"] as AABB).get_center()).snappedf(0.001)),
			str(w.position.snappedf(0.001)), str(w.end.snappedf(0.001)), "  held" if bool(d["held"]) else "", ""
				if bool(d["shown"]) else "  hidden"])
	for key: Variant in one._depth:
		if float(one._depth[key]) > 0.0:
			lines.append("  %s %.1f cm into each other" % [String(key).replace("|", " and "), float(one._depth[key]) * 100.0])
	return "\n".join(lines)


## Where the show ends: its last word and its outro, and a moment more.
static func end_of(st: Dictionary) -> float:
	return last_word((st["subs"] as Subtitles).words) + (st["feed"] as DrivenFeed).outro_hold + 1.0


## When the last of [param words] ends (s).
static func last_word(words: Array) -> float:
	return float((words.back() as Dictionary)["t1"]) if not words.is_empty() else 0.0


## The studio let go and its stage freed.
static func release(st: Dictionary) -> void:
	(st["studio"] as Format).release()
	(st["subs"] as Node).queue_free()
	(st["stage"] as Node).queue_free()

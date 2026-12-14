extends "res://tests/probe_case.gd"

## episode_record_probe - where every thing and the eye stand through an episode's show, written down as
## tests/show/pose_record_probe.gd writes a fixture's, to be held against another run ([code]scripts/pose_diff.py[/code]): any
## format that needs an episode, mounted in a real boot and driven headless a sample at a time on the words it was voiced with. It
## reads nodes only, and holds nothing but that the show stood.
##
## What the show's audit does not name (a flat thing dealt, what is in a box) is written as `mesh <its size, mm> <which of that
## size>`, a name no script gives it: each mesh that ever moves or is ever hidden at every sample, one that never does once.
##
##   tests/run_boot_probe.sh tests/show/episode_record_probe.gd 1800 --episode=dist/records_work/table/true-tarot/974043 \
##       --out=dist/pose_records/cards.txt [--every=0.5] [--until=T]
##
## The episode is a folder's: its `take.json` says the book and the words, its paths read as this folder's; with no take, its
## script at a steady voice. Handed a copy under `dist/`, as tests/note/made_record_probe.gd is.

const Record := preload("res://tests/show/pose_record_probe.gd")
const STEADY := 0.33


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var told := {"episode": "", "out": "dist/pose_records/episode.txt", "every": "0.5", "until": "INF"}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			told[a.get_slice("=", 0).trim_prefix("--")] = a.substr(a.find("=") + 1)
	var dir := ProjectSettings.globalize_path("res://").path_join(String(told["episode"]))
	var ep := Episode.at_dir(dir)
	if not "dist/" in dir or not ep.has("plan"):
		print("episode_record_probe: FAILED (no copy of an episode: '%s')" % told["episode"])
		get_tree().quit(1)
		return
	Episode.root = dir.get_base_dir().get_base_dir()
	var take := _take(ep)
	var book: Dictionary = take["book"]
	var stage := SubViewport.new()
	stage.size = Vector2i(320, 180)
	stage.own_world_3d = true
	add_child(stage)
	Director.detach()
	var use := String(ep.fact("format"))
	var format := Format.make(use)
	format.mount(stage)
	Director.attach(stage, format)
	Director.hold(true)
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	add_child(subs)
	format.bind_captions(subs)
	if take.get("bookend") is Dictionary:
		Director.intro_hold = float((take["bookend"] as Dictionary).get("in", Director.intro_hold))
	subs.words = take["words"]
	subs.phones = take.get("phones", []) if take.get("phones") is Array else []
	subs.document = book
	var every := maxf(float(told["every"]), 0.01)
	var end := float((subs.words.back() as Dictionary)["t1"]) + 8.0 if not subs.words.is_empty() else 0.0
	if String(told["until"]) != "INF":
		end = minf(end, float(told["until"]))
	var samples := RigSamples.new()
	var out := PackedStringArray()
	var seen := {}
	var meshes := {}
	for i in int(ceil(end / every)) + 1:
		var t := float(i) * every
		Spectrum.virtual_clock = t
		Spectrum.current.time = t
		format.advance(Spectrum.current, every, 1.0)
		var f := samples.frame(format, t)
		for k: String in f.get("things", {}):
			out.append(Record._place(t, k, f["things"][k]["xf"]))
			seen[k] = true
		if f.has("eye"):
			out.append(Record._place(t, "eye", f["eye"]["xf"]))
		var fed := format.part_feeds(t)
		for k: String in fed:
			out.append("F\t%.3f\t%s\t%d" % [t, k, Record._said(fed[k]).hash()])
		Record._faces(format, t, out)
		_meshes(stage, t, format, meshes)
		if i % 20 == 0:
			await get_tree().process_frame
	var moving := 0
	for key: String in meshes:
		var lines: Array = meshes[key]
		var places := {}
		for line: String in lines:
			places[line.substr(line.find(key))] = true
		moving += 1 if places.size() > 1 else 0
		out.append_array(PackedStringArray(lines if places.size() > 1 else lines.slice(0, 1)))
	for s: Dictionary in format.part_sounds():
		if float(s["t"]) < INF:
			out.append("S\t%.3f\t%s\t%d" % [float(s["t"]), String(s.get("what", s.get("kind", ""))), Record._said(s).hash()])
	var err := Files.write_text(ProjectSettings.globalize_path("res://").path_join(String(told["out"])), "\n".join(out) + "\n")
	_ok(err.is_empty() and not seen.is_empty(),
		"%s: %s, %d things and %d of %d other meshes moving over %.1f s, %d lines to %s %s"
		% [told["episode"], use, seen.size(), moving, meshes.size(), end, out.size(), told["out"], err])
	print("episode_record_probe: %s" % ("ALL OK" if _fails == 0 else "FAILED"))
	get_tree().quit(0 if _fails == 0 else 1)


# Every mesh under [param stage] the audit's own things do not hold, where it stands at [param t]: a hidden one far below.
static func _meshes(stage: Node, t: float, format: Format, into: Dictionary) -> void:
	var named := {}
	var asked: Variant = RigSamples._asked(format)
	for key: Variant in asked if asked is Dictionary else {}:
		var d: Dictionary = asked[key]
		if d.get("node") is Node and is_instance_valid(d["node"]):
			named[d["node"]] = true
	var counts := {}
	var left: Array[Node] = [stage]
	while not left.is_empty():
		var n: Node = left.pop_back()
		if named.has(n):
			continue
		var kids := n.get_children()
		kids.reverse()
		left.append_array(kids)
		var m := n as MeshInstance3D
		if m == null or m.mesh == null:
			continue
		var box := m.mesh.get_aabb().size * 1000.0
		var size := "mesh %.1fx%.1fx%.1f" % [box.x, box.y, box.z]
		counts[size] = int(counts.get(size, 0)) + 1
		var key := "%s %d" % [size, counts[size]]
		var xf := m.global_transform if m.is_visible_in_tree() else Transform3D(Basis.IDENTITY, Vector3(0.0, -99.0, 0.0))
		if not into.has(key):
			into[key] = []
		(into[key] as Array).append(Record._place(t, key, xf))


# The episode's take, its paths this folder's; or a book and a steady voice of its script.
func _take(ep: Episode) -> Dictionary:
	var path := ep.dir.path_join("take.json")
	if FileAccess.file_exists(path):
		var text := FileAccess.get_file_as_string(path)
		var got: Dictionary = JSON.parse_string(text)
		var was := String(((got["book"] as Dictionary)["table"] as Dictionary)["dir"])
		var take: Dictionary = JSON.parse_string(text.replace(was, ep.dir))
		var book: Dictionary = take["book"]
		for key: String in ["start_words", "start_index", "start_time"]:
			book.erase(key)
		return take
	var source := ep.read_text("script")
	var spoken: PackedStringArray = MarkedScript.of("table").parse(source)["spoken"]
	var words: Array = []
	for i in spoken.size():
		words.append({"text": spoken[i], "t0": float(i) * STEADY, "t1": (float(i) + 0.9) * STEADY, "sentence": i / 12,
			"speaker": "Narrator", "emph": 0})
	var draw: Variant = ep.read_json("draw")
	var d: Dictionary = draw if draw is Dictionary else {}
	return {"words": words,
		"book": {"title": ep.show.capitalize(), "source": source, "format": {"use": String(ep.fact("format"))},
		"table": {"show": ep.show, "seed": ep.seed, "dir": ep.dir, "plan": ep.read_json("plan"), "cards": d.get("cards", []),
			"deck_n": d.get("deck_n", 0), "left": d.get("left", []), "images": {}}}}

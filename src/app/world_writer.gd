extends Node
class_name WorldWriter

## WorldWriter - a world from a number written to a folder, ready to be played or rendered, with no agent and no graphics card
## ([SeededWorld]): the tool behind `--world`. It says what it drew, then plays it; with `--headless` the app quits instead: 0
## where the world holds, 1 where nothing the number draws does.
##
##   ghost-notes -- --world 7KQ2-M9XD-4TVA                       # a world by its code, drawn and played
##   ghost-notes -- --world any                                  # one nobody has seen (or of a kind: `--world village`)
##   godot --headless --path . -- --world CODE|KIND|any [--seed WORDS] [--out DIR] [--seconds S] [--frame portrait|landscape] [--place]
##
## `--seed` is what a world with no code is drawn from: a number, or any words, the same world from the same ([method
## SeededWorld.seed_of]).
##
## `--place` leaves out its sound: the place and what was drawn, all a note made of it needs ([WorldNote]).
##
## In DIR (`user://worlds/CODE` where none is given): `distributions.json`, the place; `plan.json`, empty, for its things are
## the ones that ship; `take.wav`, S seconds of the place heard ([SoundField]), and `take.json`, the take's sidecar with no word
## in it and the show it is of; `show.cfg`, the show's settings, every one of them the app's default but these; and `world.json`,
## what was drawn and refused, the place's bill and what its building said.
##
## THE PLACE IS STOOD AS THE SHOW STANDS IT, the city's format mounted and never drawn, so its bill is of the camera's own way
## ([WorldBill], against the kind's `triangles`), by the show's own settings and never the person's: what is refused must be the
## same on every machine, or one code would be two worlds. One that costs too much is drawn again as one that breaks a law is.
##
## Test: tests/world/seeded_world_unit.gd (what is written); CI writes and films one every run (scripts/film_world.py).

const FORMAT := "city"
## A world of whatever kind its number draws.
const ANY := "any"
const SECONDS := 33.0
## (the name takes 1.4 s to come up whole, and stands till the focus pulls: [ShowOpening])
const INTRO := 4.0
const OUTRO := 2.0
const RATE := 48000
## How much the place is brought up in its take (dB), with no voice to leave room for: as far as its own limiter
## ([constant Soundscape.CEILING]) lets it go and never clip. How loud a film of it is, the film says (scripts/film_world.py).
const LIFT := 4.5
## How long a place may take to stand and be counted (s).
const PATIENCE := 240.0
const CITY := {"format": FORMAT, "opening": "title", "intro": INTRO, "outro": OUTRO}
const FRAMES := {"portrait": Vector2i(270, 480), "landscape": Vector2i(480, 270)}

var kind := ""
var seed := 0
var out := ""
var seconds := SECONDS
var frame := "landscape"
## Whether the place alone is asked for, not heard in its take.
var place_alone := false

## What was drawn and would not hold, a line each.
var refused := PackedStringArray()

var _said := {}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var asked := ""
	var words := ""
	for i in args.size() - 1:
		match args[i]:
			"--world": asked = args[i + 1]
			"--seed": words = args[i + 1]
			"--out": out = args[i + 1]
			"--seconds": seconds = clampf(float(args[i + 1]), 5.0, 600.0)
			"--frame": frame = args[i + 1] if FRAMES.has(args[i + 1]) else frame
	place_alone = args.has("--place")
	if asked == ANY or asked in Data.keys("worlds"):
		seed = SeededWorld.seed_of(words)
		kind = asked if asked != ANY else SeededWorld.kind_of(seed)
	else:
		var why := SeededWorld.code_fault(asked)
		if not why.is_empty():
			printerr("ghost: %s Or ask for a kind of world: %s, or %s." % [why, ", ".join(Data.keys("worlds")), ANY])
			get_tree().quit(2)
			return
		var said := SeededWorld.read_code(asked)
		kind = said["kind"]
		seed = said["seed"]
	var step := String(Data.read("worlds", kind, SeededWorld.SCHEMA)["step"])
	if step != SeededWorld.STEP:
		printerr("ghost: %s is no place to fly over: paste its code on the notes list, and it is a note."
			% SeededWorld.code(kind, seed))
		get_tree().quit(2)
		return
	if out.is_empty():
		out = "user://worlds/" + SeededWorld.code(kind, seed)
	out = ProjectSettings.globalize_path(out)
	_write.call_deferred()


func _write() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var held := false
	var world: SeededWorld.World = null
	var from := 0
	while from < SeededWorld.TRIES and not held:
		world = SeededWorld.made(kind, seed, from)
		for w in world.refused:
			_refuse(w)
		if world.file.is_empty():
			break
		_keep_place(world)
		var why := await _stood(world)
		held = why.is_empty()
		for w in why:
			_refuse("draw %d: %s" % [world.draw, w])
		from = world.draw + 1
	if held and not place_alone:
		var why := await _heard()
		held = why.is_empty()
		if not held:
			_refuse(why)
	_said.merge(SeededWorld.record(world), true)
	_said.merge({"holds": held, "environment": _airs(world), "seconds": seconds, "frame": frame, "refused": Array(refused)}, true)
	Files.write_json(out.path_join("world.json"), _said)
	print("ghost: world - %s is \"%s\": %s; %s" % [_said["code"], _said["title"], ("%d things, %s" % [_said.get("things", 0),
		WorldBill.line(_said.get("bill", {}))]) if held else "nothing it draws holds", out])
	if held and not place_alone and DisplayServer.get_name() != "headless":
		OS.set_restart_on_exit(true, _playing())
	get_tree().quit(0 if held else 1)


func _refuse(why: String) -> void:
	refused.append(why)
	print("ghost: world - refused, " + why)


## How the app is started to play what is written.
func _playing() -> PackedStringArray:
	var args := PackedStringArray()
	if OS.has_feature("editor"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--", "--audio", _take(), "--show-settings", out.path_join("show.cfg"), "--seed", str(seed), "--format",
		FORMAT, "--frame", frame])
	return args


## The files of [param world]: the place, its plan, its silent take and the show it is of.
func _keep_place(world: SeededWorld.World) -> void:
	Files.write_json(out.path_join("distributions.json"), world.file)
	Files.write_json(out.path_join("plan.json"), {"adds": []})
	var still := PackedVector2Array()
	still.resize(int(seconds * RATE))
	Splice.write_wav(_take(), still, 2, RATE)
	Files.write_json(_take().get_basename() + ".json", {"words": [], "bookend": {"in": INTRO, "out": OUTRO},
		"opening": CITY["opening"], "book": document(world, out, frame)})
	var settings := CITY.duplicate()
	settings.merge({"frame": frame, "length": seconds})
	Settings.save_apart(out.path_join("show.cfg"), "director", settings)
	Director.take_show(out.path_join("show.cfg"))


## The document the take of [param world], written at [param dir], is of: what a reading hands the city's format.
static func document(world: SeededWorld.World, dir: String, frame_key: String) -> Dictionary:
	return {"title": String(world.show.get("title", "")), "source": "", "format": {"use": FORMAT, "frame": frame_key},
		"table": {"dir": dir, "seed": world.seed, "plan": {"adds": []}}, "parts": {"set": {"makes": {}}},
		"environment": _airs(world)}


# What is in its light and its air, as the Environment card keeps it.
static func _airs(world: SeededWorld.World) -> Dictionary:
	return world.show.get("environment", {"elements": [], "placed": true})


func _take() -> String:
	return out.path_join("take.wav")


## The place stood by its format, off the screen and never drawn, and its bill counted: what is wrong with it, a line each.
func _stood(world: SeededWorld.World) -> PackedStringArray:
	var stage := SubViewport.new()
	stage.size = FRAMES[frame]
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)
	Director.detach()
	WorldTiers.bill = {}
	Spectrum.begin(_take())
	var format := Format.make(FORMAT)
	format.mount(stage)
	Director.attach(stage, format)
	Director.hold(true)
	var subs := Subtitles.new()
	subs.document = document(world, out, frame)
	add_child(subs)
	format.bind_captions(subs)
	format.on_stage_resized(Vector2(stage.size))
	var since := Time.get_ticks_msec()
	while String(WorldTiers.bill.get("dir", "")) != out and Time.get_ticks_msec() - since < PATIENCE * 1000.0:
		format.advance(Spectrum.current, 0.03, 1.0)
		await get_tree().process_frame
	var bill := WorldTiers.bill.duplicate(true)
	var part := format.part(DistributedPart) as DistributedPart
	var stood: Dictionary = part.stood if part != null else {}
	var why := PackedStringArray(stood.get("problems", PackedStringArray()))
	var most := int(Data.read("worlds", kind)["triangles"])
	var cost := int(bill.get("triangles", 0)) + int(bill.get("shadows", 0))
	if bill.is_empty():
		why.append("it did not stand in %d s" % int(PATIENCE))
	elif cost > most:
		why.append("it costs %s, over the %.1fM of its kind" % [WorldBill.line(bill), most / 1e6])
	bill["budget"] = most
	bill.erase("dir")
	var rows := {}
	for row: String in stood.get("placed", {}):
		rows[row] = (((stood["placed"] as Dictionary)[row] as Dictionary)["at"] as PackedVector2Array).size()
	var least := world.stands
	for row: String in least:
		if int(rows.get(row, 0)) < int(least[row]):
			why.append("%s: %d stand, fewer than the %d of its kind" % [row, rows.get(row, 0), least[row]])
	_said.merge({"bill": bill, "rows": rows, "things": int(stood.get("count", 0)),
		"stood_in": snappedf((Time.get_ticks_msec() - since) / 1000.0,
		0.1)}, true)
	Spectrum.stop()
	Director.detach()
	subs.queue_free()
	stage.queue_free()
	await get_tree().process_frame
	return why


## The place's sound laid in its take: "" done, else why not.
func _heard() -> String:
	var file: Variant = TrueLengths.read(out.path_join("distributions.json"))
	var place := SoundField.place_of(file, seed, {}, seconds)
	var bed := place.bed(RATE, 0.0)
	if bed == null:
		return "nothing is heard of it"
	bed.set_level(1.0)
	bed.gain_db = LIFT
	var box := [""]
	var path := _take()
	var length := seconds
	var task := WorkerThreadPool.add_task(func() -> void: box[0] = UnderTake.lay(path, bed, 1.0, length), false, "a world heard")
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	return String(box[0])

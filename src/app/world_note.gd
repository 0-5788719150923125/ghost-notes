extends Node
class_name WorldNote

## WorldNote - a note made from a world's code ([SeededWorld]), with no agent and no voice: the world is drawn, stood and counted
## by a second Ghost Notes with no window ([WorldWriter], `--place`), so the app goes on meanwhile, and kept as a show of the
## city's format with one episode of the world's own number ([method keep]).
##
## THE EPISODE IS ONE LIKE ANY OTHER: its place, a plan nobody speaks in, and the steps [ShowProducer] works out by itself, so its
## cards tune it, a hand writes words over it, and an agent may be asked for more. How it was drawn is kept beside them ([constant
## FILE]) and shown grayed on its entry ([method EpisodeUsed.world]). The file it was drawn as is the note's from then on: another
## version of Ghost Notes, whose kinds may be written otherwise, never draws it anew.
##
## Use: added to the tree, [method draw] with a code; one of [signal made] and [signal failed] follows. Freed, it stops.
## Test: tests/app/world_note_unit.gd.

signal made(path: String)
signal failed(why: String)

## What was drawn, refused and counted, in the episode's folder.
const FILE := EpisodeUsed.WORLD
const SHOW := "table"
## The moves of an episode with nothing on its table: it opens, and closes ([MarkedScript]).
const MOVES: Array[Dictionary] = [{"kind": "begin", "card": 0}, {"kind": "spread", "card": 0}]
const FRAME := "landscape"

## Where a world is drawn before it is a note's, a folder for each Ghost Notes open. Moved aside under test.
static var root := "user://worlds"

var code := ""
var _drawn := root.path_join("_note_%d" % OS.get_process_id())
var _pid := -1


## Whether this machine can draw one: another process is started for it.
static func possible() -> bool:
	return LinkedProcess.possible()


## The world [param text] says, on its way: "" begun, else why not.
func draw(text: String) -> String:
	var why := SeededWorld.code_fault(text)
	if not why.is_empty():
		return why
	stop()
	var said := SeededWorld.read_code(text)
	code = SeededWorld.code(said["kind"], said["seed"])
	Files.remove_tree(_drawn)
	var args := Subprocess.own_log("world")
	if OS.has_feature("editor"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--headless", "--audio-driver", "Dummy", "--", "--world", code, "--place", "--frame", FRAME, "--out",
		ProjectSettings.globalize_path(_drawn)])
	_pid = Subprocess.start(OS.get_executable_path(), args, "world")
	return "" if _pid > 0 else "The world could not be drawn: no second Ghost Notes started."


func drawing() -> bool:
	return _pid > 0


func stop() -> void:
	if _pid > 0:
		Subprocess.stop(_pid)
		Files.remove_tree(_drawn)
	_pid = -1


func _exit_tree() -> void:
	stop()


func _process(_delta: float) -> void:
	if _pid <= 0 or Subprocess.alive(_pid):
		return
	_pid = -1
	var world: Variant = Files.json(_drawn.path_join(FILE))
	if not world is Dictionary:
		failed.emit("%s could not be drawn: it stopped before it was done (logs/world.log says how far it came)." % code)
		return
	if not bool((world as Dictionary).get("holds", false)):
		failed.emit("Nothing %s draws can stand: %s." % [code, "; ".join(PackedStringArray((world as Dictionary).get("refused", [])))])
		return
	var path := keep(_drawn)
	Files.remove_tree(_drawn)
	if path.is_empty():
		failed.emit("The note for %s could not be written." % code)
	else:
		made.emit(path)


## The world written in folder [param dir] ([WorldWriter]) as a note of its own: its path, "" where it could not be written.
static func keep(dir: String) -> String:
	var world: Dictionary = Files.json(dir.path_join(FILE))
	var seed := int(world["seed"])
	var show := _free_show(String(world["code"]))
	var ep := Episode.open(show, seed, SHOW)
	var place: Variant = Files.json(dir.path_join("distributions.json"))
	world["at"] = int(Time.get_unix_time_from_system())
	for err: String in [ep.write_json("plan", plan_of(world)), ep.note_made("plan", "code"),
			ep.write_json("distribution", place), ep.note_made("distribution", "code"),
			Files.write_json(ep.dir.path_join(FILE), world)]:
		if not err.is_empty():
			push_warning("ghost: world - " + err)
			return ""
	# (its other steps ask nobody: the script, a silence as long as the plan)
	var by := ShowProducer.of(ep)
	by.begin()
	by.stop()
	return NoteStore.create(String(world["title"]), "", blocks_of(world, show))


## What an episode of [param world] is planned as: a city's, nobody speaking in it, as long as the world was drawn to be seen -
## the rests its moves take of themselves counted in.
static func plan_of(world: Dictionary) -> Dictionary:
	var rests := 0.0
	var bare := MarkedScript.of(SHOW).speakable(ScriptEdit.joined(SHOW, MOVES, Episode.new(), false, [], [0.0, 0.0]))
	for c: Dictionary in ReadingPlan.stilled(bare, ""):
		rests += float(c["still"])
	var minutes := maxf(float(world["seconds"]) - WorldWriter.INTRO - WorldWriter.OUTRO - rests, 1.0) / 60.0
	return {"episode_title": String(world["title"]), "description": String(world["says"]), "format": WorldWriter.FORMAT,
		"wordless": true, "minutes": [minutes, minutes], "adds": [], "seed": int(world["seed"]), "spread": {"positions": []},
		"staging": {"source": "none"}}


## The blocks of the note of [param world], its episodes kept under [param show].
static func blocks_of(world: Dictionary, show: String) -> Dictionary:
	var out := {SHOW: {"show": show, "seed": int(world["seed"])},
		"format": {"use": WorldWriter.FORMAT, "frame": String(world["frame"])},
		"bookends": {"intro": WorldWriter.INTRO, "outro": WorldWriter.OUTRO, "opening": String(WorldWriter.CITY["opening"])},
		# (the cards its rows, its colors and what goes on in it are tuned on)
		"distributions": {}, "routines": {}}
	if world.get("environment") is Dictionary:
		out["environment"] = world["environment"]
	return out


# A folder for the episodes of the world of [param code] no other note has: the same code pasted twice is two notes.
static func _free_show(code_said: String) -> String:
	var n := 1
	while true:
		var named := code_said if n == 1 else "%s-%d" % [code_said, n]
		if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(Episode.root.path_join(named))):
			return named
		n += 1
	return ""

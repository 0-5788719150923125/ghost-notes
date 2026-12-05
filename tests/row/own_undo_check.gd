extends Node

## own_undo_check - Ctrl+Z and Ctrl+Y on what a table show's episode keeps of its own ([EpisodeOwn]: its things moved, locked,
## swapped), the fourth store [NoteKept] walks: a studio note's Format card on a panel of its own, its episode up in a folder of
## the test's (`TableEpisode.root`), the keys pushed through the window to a [Shell] as a hand's are.
##
##   tests/run_boot_probe.sh tests/row/own_undo_check.gd 120
##
## - Each state of an episode's own written is kept in its history, and Restore lists them as the episode's things.
## - A thing moved by hand on the studio's set: Ctrl+Z puts it back where it stood - in the episode's own, on the card and in the
##   playing show's document - and says so; Ctrl+Y moves it again.
## - A hand's writes coming quicker than [constant EpisodeOwn.SETTLE_MS] apart are one state (a slider dragged).
## - The control: an own.json written with no history kept (by no hand of this session's) is not undone; a thing moved after it
##   is, back to what that file held.
## - An episode begun and left with nothing made but its own and their history is taken away as it was before (the control: one
##   with a step made stays).
##
## The library is the test's own, of tests/fixtures/studio's props.

const ROOT := "user://own_undo_check"
const PAIRS := [["camera", "vlog_camera"], ["tripod", "tripod"], ["microphone", "microphone"], ["ring_light", "ring_light"],
	["block", "wood_block"], ["brush", "powder_brush"], ["room", "room"]]

var _fails := 0
var _made: Array = []            # what the test built off the tree, freed as it ends
var _makes := {}                 # each role's make, of the test's library
var _said := ""                  # what the last undo or redo said


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	var was_library := Library.root
	var was_root := TableEpisode.root
	Files.remove_tree(ROOT)
	Library.root = ROOT.path_join("library")
	TableEpisode.root = ROOT.path_join("table")
	EpisodeOwn.allow_writes_for_test(TableEpisode.root)
	for pair: Array in PAIRS:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/studio/%s.prop.json" % pair[1]))
		ThingLibrary.keep(d["thing"], d["materials"], String(d.get("line", "")), true)
		_makes[pair[0]] = {"kept": String((d["thing"] as Dictionary)["name"])}
	var shell := Shell.new()
	add_child(shell)
	await _undo()
	_unmade()
	shell.queue_free()
	for n: Node in _made:
		n.free()
	get_node("/root/Director").call("reset_show")
	EpisodeOwn.allow_writes_for_test("")
	Library.root = was_library
	TableEpisode.root = was_root
	Files.remove_tree(ROOT)
	print("own_undo_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## An episode's folder of the test's, with a step made in it (so leaving it never takes it away).
func _episode(seed: int) -> String:
	var dir := ProjectSettings.globalize_path(TableEpisode.root.path_join("studio/%d" % seed))
	DirAccess.make_dir_recursive_absolute(dir)
	Files.write_text(dir.path_join("plan.json"), "{}")
	return dir


func _undo() -> void:
	var e1 := _episode(1)
	var at := _studio(e1)
	await get_tree().process_frame
	var hist := e1.path_join(EpisodeOwn.HISTORY)
	_ok(NoteHistory.entries(hist).size() == 1, "the episode's own, first kept as the episode is looked at, is in its history (%d)"
		% NoteHistory.entries(hist).size())
	var kept := NoteKept.new()
	kept.feed = func() -> EpisodeFeed: return at.up
	kept.own_taken = func() -> void:
		var taken: Callable = at.panel.get("own_retaken")
		taken.call()
	kept.say = func(t: String) -> void: _said = t
	add_child(kept)
	kept.allow_saves_for_test()

	print("-- a thing moved by hand")
	_ok(at.world.set_place("camera", {"x": 2.0}).is_empty(), "the camera moved by hand")
	await get_tree().process_frame
	_ok(_camera(e1) == {"x": 2.0} and at.world.place_of("camera") == {"x": 2.0} and _shown(at).get("camera") == {"x": 2.0},
		"it is the episode's own, on the card and in the show (%s)" % str(_camera(e1)))
	at.world.set_place("camera", {"x": 3.0})
	await get_tree().process_frame
	at.world.set_place("camera", {"x": 4.0})
	await get_tree().process_frame
	_ok(_camera(e1) == {"x": 4.0} and NoteHistory.entries(hist).size() == 1,
		"moved on quicker than a hand stops, it is one state, kept once the hand stops (%d kept)"
		% NoteHistory.entries(hist).size())

	print("-- Ctrl+Z and Ctrl+Y")
	_key(KEY_Z)
	await get_tree().process_frame
	_ok(_camera(e1).is_empty() and at.world.place_of("camera").is_empty() and not _shown(at).has("camera"),
		"Ctrl+Z puts it back where the set stands it: the episode's own, the card and the show (%s, %s)"
		% [str(_camera(e1)), str(_shown(at))])
	_ok(_said.begins_with("Undid: the episode's things"), "...and says so: %s" % _said)
	var listed := kept.entries().filter(func(e: Dictionary) -> bool: return String(e["where"]) == "The episode's things")
	_ok(listed.size() == NoteHistory.entries(hist).size() and listed.size() == 3,
		"Restore lists each state of them, the one put back among them (%d)" % listed.size())
	_key(KEY_Y)
	await get_tree().process_frame
	_ok(_camera(e1) == {"x": 4.0} and at.world.place_of("camera") == {"x": 4.0} and _shown(at).get("camera") == {"x": 4.0},
		"Ctrl+Y moves it again (%s): %s" % [str(_camera(e1)), _said])

	print("-- an own.json written with no history")
	var e2 := _episode(2)
	Files.write_json(e2.path_join(EpisodeOwn.FILE), {"rows": {}, "things": {"camera": {"moved": {"x": 5.0}}}})
	at.up.dir = e2
	at.up.number = 2
	at.rows.shown()
	await get_tree().process_frame
	_ok(at.world.place_of("camera") == {"x": 5.0},
		"the episode up shows what its file holds (%s)" % str(at.world.place_of("camera")))
	_key(KEY_Z)
	await get_tree().process_frame
	_ok(_camera(e2) == {"x": 5.0} and _said == "Nothing to undo.",
		"the control: a file written by no hand of this session's, its history empty, is not undone (%s): %s"
		% [str(_camera(e2)), _said])
	at.world.set_place("camera", {"x": 7.0})
	await get_tree().process_frame
	_key(KEY_Z)
	await get_tree().process_frame
	_ok(_camera(e2) == {"x": 5.0} and at.world.place_of("camera") == {"x": 5.0},
		"a thing moved after it is: back to what the file held (%s)" % str(_camera(e2)))
	_key(KEY_Z)
	_ok(_camera(e2) == {"x": 5.0} and _said == "Nothing to undo.", "...and no further (%s): %s" % [str(_camera(e2)), _said])
	kept.queue_free()
	await get_tree().process_frame


func _unmade() -> void:
	var e3 := ProjectSettings.globalize_path(TableEpisode.root.path_join("studio/3"))
	EpisodeOwn.write(e3, {"rows": {}, "from": "2"})
	EpisodeOwn.write(e3, {"rows": {}, "from": "2", "unlocked": ["camera"]}, true)
	_ok(DirAccess.dir_exists_absolute(e3.path_join(EpisodeOwn.HISTORY)) and EpisodeOwn.unmade(e3),
		"an episode holding its own and their history alone is begun and left with nothing made")
	EpisodeOwn.drop(e3)
	_ok(not DirAccess.dir_exists_absolute(e3), "...and is taken away")
	var e1 := _episode(1)
	_ok(not EpisodeOwn.unmade(e1), "the control: one with a step made is not")


## The camera's place as the episode in [param dir] keeps it ({} for where the set stands it).
func _camera(dir: String) -> Dictionary:
	var own := EpisodeOwn.things_of(EpisodeOwn.read(dir))
	return ((own.get("camera", {}) as Dictionary).get("moved", {}) as Dictionary).duplicate()


## The set's places as the playing show was last handed them.
func _shown(at: AtStudio) -> Dictionary:
	var parts: Dictionary = at.live.document.get("parts", {}) if at.live.document.get("parts") is Dictionary else {}
	var set_block: Dictionary = parts.get("set", {}) if parts.get("set") is Dictionary else {}
	return set_block.get("places", {}) if set_block.get("places") is Dictionary else {}


## A key pressed and let go through the window, Ctrl held.
func _key(code: Key) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.ctrl_pressed = true
	k.pressed = true
	get_tree().root.push_input(k)
	var up := k.duplicate() as InputEventKey
	up.pressed = false
	get_tree().root.push_input(up)


## What a playing show reads its document from ([LiveDocument]'s holder).
class Words extends Node:
	var document := {}
	var doc_version := 0


## A studio note opened on a panel of its own, as a panel opens a note (the things first), the episode up in [param folder].
func _studio(folder: String) -> AtStudio:
	var at := AtStudio.new()
	at.panel = (load("res://src/reading/reading_panel.gd") as GDScript).new()
	at.live = Words.new()
	at.panel.set("subtitles", at.live)
	at.up.dir = folder
	at.up.number = 1
	# (a table show's way out, its episode the one up)
	var shows := GDScript.new()
	shows.source_code = "extends \"res://src/reading/reading_publish.gd\"\nvar up: EpisodeFeed\n" \
		+ "func feed() -> EpisodeFeed:\n\treturn up\n"
	shows.reload()
	var publish: RefCounted = shows.new()
	publish.set("up", at.up)
	at.panel.set("publish", publish)
	var fmt := {"use": "studio", "parts": {"set": {"makes": _makes.duplicate(true)}}}
	var blocks := {"format": fmt, "things": {}}
	var ctx := {"reading": true, "blocks": blocks, "provides": ["episode"], "workspace": at.panel}
	at.card = (load("res://src/show/format_card.gd") as GDScript).new(ctx)
	at.card.call("apply", fmt.duplicate(true))
	at.rows = at.card.get("_parts")
	at.world = at.card.call("own")
	_made.append_array([at.card, at.panel, at.live])
	return at


## A studio note opened on a panel of its own: the panel, the episode up, its Format card, its rows and the studio's own.
class AtStudio extends RefCounted:
	var panel: Node
	var live: Words
	var up := Up.new()
	var card: Control
	var rows: PartRows
	var world: WorldRows


## The episode up, as a table show's card says it: its folder and its number.
class Up extends EpisodeFeed:
	var dir := ""
	var number := 0

	func folder() -> String:
		return dir

	func seed() -> int:
		return number

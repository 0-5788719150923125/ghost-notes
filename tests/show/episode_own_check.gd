extends Node

## episode_own_check - what each episode keeps of its own, on the Format card's rows ([PartRows], [EpisodeOwn]): the settings a
## format names each episode's (the studio's `episode_own`: its things' makes; the desk's things and number), on episodes made
## before (tests/fixtures/episode_own/shows/1 and 4, each with a plan) and new ones (nothing made); each thing's own facets an
## episode keeps are tests/world/desk_placed_check.gd's and set_moved_check.gd's. It holds:
##
## - the first episode up takes what the note's block held, and the note is written again without it: the playing show's
##   document still has it, the block saved does not. Control: the same block with no episode up keeps it in the note;
## - a thing is unlocked until a hand locks it; a new episode begins as the one before stood, carrying its locks: a thing
##   unlocked there is to be replaced here, one locked
##   is kept (the control), and one made anew is the episode's own;
## - a new episode left with nothing made is taken away as another is looked at, and the next new one is begun from the episode
##   it was begun from; an episode made before that keeps nothing yet shows the things of the one before, begun from none (the
##   control: nothing of it is to be replaced);
## - an episode that keeps its own (tests/fixtures/episode_own/7) shows its own, whatever was shown before it;
## - a table, whose parts name no setting each episode's, carries too; the desk's number left at 0 is carried as the number it
##   stood for, and one set by hand as it is (the control); a thing a role plays on the desk has its padlock, and one carried
##   unlocked is the desk's Pipeline section's to design again (the control: the desk itself has none);
## - a format that makes no episodes (Dispatch, the control) keeps its rows in the note with an episode up;
## - a test session writes nothing into an episode's folder.
##
##   tests/run_boot_probe.sh tests/show/episode_own_check.gd 60

const KEEPS := "res://tests/fixtures/episode_own/7"
const SHOWS := "res://tests/fixtures/episode_own/shows"

var _fails: Array = []


## An episode up, as a table's card says it: its folder and its number.
class Feed extends EpisodeFeed:
	var dir := ""
	var number := 0

	func folder() -> String:
		return dir

	func seed() -> int:
		return number


## The reading's panel as the rows ask it: the episode up, the note written, the playing show handed what changed.
class Workspace extends RefCounted:
	var feed := Feed.new()
	var document_parts := {}
	var touched := 0
	var published := 0

	func episode_feed() -> EpisodeFeed:
		return feed

	func touch() -> void:
		touched += 1

	func publish_live_block(_key: String, _value: Variant) -> void:
		published += 1

	func up(n: int) -> void:
		feed.dir = SHOWS.path_join(str(n))
		feed.number = n * 111


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var block := {"use": "studio", "parts": {"set": {"makes": {"camera": {"kept": "mirrorless camera"},
		"tripod": {"kept": "aluminum tripod"}}}}}

	# the first episode up takes what the note held
	var panel := Workspace.new()
	panel.up(1)
	var card := PartRows.for_note({"format": "studio", "workspace": panel})
	card.apply(block)
	await get_tree().process_frame
	var doc: Dictionary = (panel.document_parts["parts"] as Callable).call()
	_ok(_makes(doc).has("camera") and card.keeps_own(), "the first episode up shows the note's things (%s)" % [_makes(doc)])
	_ok(not (card.capture().get("parts", {}) as Dictionary).has("set") and panel.touched > 0,
		"...and the note is written again without them: they are the episode's (%s)" % [card.capture()])
	var none := Workspace.new()
	var plain := PartRows.for_note({"format": "studio", "workspace": none})
	plain.apply(block)
	_ok(_makes(plain.capture()).has("camera") and not plain.keeps_own(),
		"control: with no episode up the note keeps them (%s)" % [plain.capture()])
	plain.free()

	# a new episode begins as the one before stood, with its locks
	_ok(not card.locked("camera") and not card.locked("tripod") and card.set_locked("tripod", true).is_empty()
		and card.locked("tripod"), "a thing is unlocked until a hand locks it")
	panel.up(2)
	doc = card.shown()
	_ok(_makes(doc).get("camera") == {"kept": "mirrorless camera"} and card.carried_from() == "episode #1",
		"a new episode begins with the things of the one before (%s, from %s)" % [_makes(doc), card.carried_from()])
	_ok(card.to_replace("camera") and not card.locked("camera"), "an unlocked thing carried is to be replaced")
	_ok(not card.to_replace("tripod") and card.locked("tripod"), "control: a locked thing carried is kept")
	card.put("set", "makes", {"camera": {"kept": "box camera"}, "tripod": {"kept": "aluminum tripod"}})
	card.made_anew("camera")
	_ok(not card.to_replace("camera") and _makes(card.shown()).get("camera") == {"kept": "box camera"},
		"one made anew is the episode's own")

	# left with nothing made, it is taken away, and the next new one is begun from the episode it was begun from
	panel.up(3)
	doc = card.shown()
	_ok(EpisodeOwn.read(SHOWS.path_join("2")).is_empty() and card.carried_from() == "episode #1"
		and _makes(doc).get("camera") == {"kept": "box camera"} and card.to_replace("camera"),
		"a new episode left with nothing made is taken away, the next begun from the one it was begun from (%s, %s)"
			% [card.carried_from(), _makes(doc)])
	panel.up(4)
	doc = card.shown()
	_ok(card.carried_from().is_empty() and not card.to_replace("camera") and _makes(doc).get("camera") == {"kept": "box camera"},
		"control: an episode made before that keeps nothing yet shows the things of the one before, begun from none (%s)"
			% [_makes(doc)])

	# an episode that keeps its own shows it
	panel.feed.dir = KEEPS
	doc = card.shown()
	_ok(_makes(doc) == {"camera": {"kept": "box camera"}} and not card.locked("camera") and card.carried_from().is_empty(),
		"an episode that keeps its own shows its own (%s)" % [_makes(doc)])
	card.free()

	# a table carries, naming no setting; the desk's number is carried as the number it stood for
	var tpanel := Workspace.new()
	tpanel.up(4)
	var table := PartRows.for_note({"format": "table", "workspace": tpanel})
	table.apply({"use": "table"})
	tpanel.up(5)
	table.shown()
	_ok(table.keeps_own() and String(EpisodeOwn.read(SHOWS.path_join("5")).get("from", "")) == "4",
		"a table, naming no setting each episode's, carries too (%s)" % [EpisodeOwn.read(SHOWS.path_join("5"))])
	table.free()
	var dpanel := Workspace.new()
	dpanel.up(4)
	var desk := PartRows.for_note({"format": "desk", "workspace": dpanel})
	desk.apply({"use": "desk"})
	dpanel.up(6)
	desk.shown()
	_ok(int(desk.value("desk_look", "seed")) == 444,
		"the desk's number left at 0 is carried as the number it stood for (%s)" % [desk.value("desk_look", "seed")])
	desk.put("desk_look", "seed", 42)
	dpanel.up(7)
	desk.shown()
	_ok(int(desk.value("desk_look", "seed")) == 42 and desk.carried_from() == "episode #4",
		"control: one set by hand is carried as it is (%s, from %s)" % [desk.value("desk_look", "seed"), desk.carried_from()])
	# ...each thing a role plays on the desk has its padlock; one carried unlocked is designed again on Generate
	var rows := EpisodeTopRows.for_note({"format": "desk", "parts_rows": desk})
	var props: TopProps = rows._top.props()
	var kind := ""
	var open := true
	for r: Dictionary in props.rows():
		if PropMakes.ROLES.has(String(r["key"])) and r.has("locked"):
			open = open and r["locked"] == false
			if kind.is_empty():
				kind = String(r["key"])
			else:
				props.set_locked(String(r["key"]), true)
	_ok(not kind.is_empty() and open and not desk.locked(kind),
		"each thing a role plays on the desk has its padlock, open until a hand locks it (%s)" % kind)
	dpanel.up(8)
	desk.shown()
	var line := ""
	for r: Variant in props.rows():
		if String(r["key"]) == kind:
			line = String(r["line"])
	_ok(rows.to_replace() == [kind] and rows.pipeline().missing() and rows.pipeline().shown() and "unlocked from episode" in line,
		"one carried unlocked is the desk's to design again on Generate (%s: %s)" % [rows.to_replace(), line])
	_ok(not rows.to_replace().has("desk") and props.set_locked("desk", false) != "",
		"control: the desk itself carries, with no padlock")
	rows.free()
	desk.free()

	# a format that makes no episodes keeps its rows in the note
	var disp_panel := Workspace.new()
	disp_panel.up(1)
	var disp := PartRows.for_note({"format": "dispatch", "workspace": disp_panel})
	disp.apply({"use": "dispatch", "parts": {"attention": {"look_least": 6.0}}})
	_ok(disp.capture() == {"parts": {"attention": {"look_least": 6.0}}} and not disp.keeps_own(),
		"control: a format that makes no episodes keeps its rows in the note (%s)" % [disp.capture()])
	disp.free()

	_ok(not FileAccess.file_exists(SHOWS.path_join("1").path_join(EpisodeOwn.FILE))
		and not FileAccess.file_exists(SHOWS.path_join("4").path_join(EpisodeOwn.FILE)),
		"a test session writes nothing into an episode's folder")

	print("")
	if _fails.is_empty():
		print("episode_own_check: ALL OK")
		get_tree().quit(0)
		return
	for f: Variant in _fails:
		print("FAIL: ", f)
	print("episode_own_check: %d FAILED" % _fails.size())
	get_tree().quit(1)


## The set's makes in [param shown] (a `{parts}` block).
func _makes(shown: Dictionary) -> Dictionary:
	var parts: Dictionary = shown.get("parts", {})
	var s: Dictionary = parts.get("set", {})
	return s.get("makes", {})


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)
	print(("  ok   " if cond else "  FAIL ") + msg)

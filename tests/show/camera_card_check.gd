extends Node

## camera_card_check - the Camera card's Cameras list the format in use's cameras alone ([CameraCard], [Cameras]):
##
##   tests/run_boot_probe.sh tests/show/camera_card_check.gd 90
##
## Holds: the Dispatch desk lists its chair and the camera behind it, neither taken off, offers nothing to add, and shows the
## follow's rows. On a table show's note (a panel of its own, its episodes under a root of the test's), the cameras listed are
## what the note's episode registers as the card opens it ([method EpisodeCard._open_episode] - the test never registers any
## itself): an episode with nothing made, or a reading, lists the table's own alone, with no follow rows and nothing to add, and
## its Sway set there keeps the game's cameras as they stood; an episode whose plan plays a game lists the game's four cuts too,
## dimmed while the note has none of its own, with "+ Add", its own never taken off; a plan made for a game after the episode
## opened lists them as soon as the card reads it; a camera moved at the desk is kept beside the note's table cameras, which stay
## as they were. Controls: the game's plan written but its episode not yet opened lists the table's own alone (nothing registered,
## nothing listed); opening a reading's episode after it takes the game's cameras off again; a format with no cameras shows no
## list at all.

const ROOT := "user://camera_card_check"
const GAME := ["At the table", "Dice", "Marching", "Their seat", "Drifting"]

var _fails: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Director.reset_show()
	var card := CameraCard.new()
	add_child(card)

	Director.set_format("dispatch")
	card.refresh()
	var shown := _shown(card)
	_ok(shown == ["From the chair", "Behind the chair"], "the Dispatch desk lists %s, not its chair and the camera behind it"
		% [shown])
	_ok(_entries(card).all(func(e: EntryCard) -> bool: return e._x.disabled),
		"a camera the Dispatch desk always sees through could be taken off")
	_ok(not card._add.visible, "the Dispatch desk offers a camera to add")
	_ok(card._form.visible, "control: the Dispatch desk, which flies its camera, shows the follow's rows")
	card.queue_free()

	# a table show's note: its panel, its Camera card and its episode card, its episodes the test's own
	var was_root := TableEpisode.root
	TableEpisode.root = ROOT.path_join("table")
	_clean(ProjectSettings.globalize_path(ROOT))
	Director.reset_show()
	var ed := ReadingPanel.new()
	ed.workspace = "table"
	ed._build_panel()
	ed._doc._sync = false
	ed._doc._fields = {"title": "Cameras"}
	var show: EpisodeCard = ed._block_cards["table"]
	show.set_process(false)
	var cams: CameraCard = ed._block_cards.get("camera")
	_ok(cams != null, "a table show brings the Camera card")
	if cams == null:
		_finish(ed, was_root)
		return
	# a table is a mode's own format: its card pins it as the note opens (a panel out of the tree pins nothing, so the test does)
	Director.pin_format("table", self)
	show._knobs["show"] = "cameras"

	# nothing made: the table's own camera alone, and no rows of a follow it never uses
	_open(show, cams, 1)
	shown = _shown(cams)
	_ok(shown == ["At the table"], "an episode with nothing made lists %s, not the table's own alone" % [shown])
	_ok(not cams._form.visible and not cams._add.visible,
		"a table shows rows of a follow it never uses, or offers cameras to add")

	# a reading: the same, and its Sway set there keeps the game's cameras as they stood
	_plan(show, 2, false)
	_open(show, cams, 2)
	shown = _shown(cams)
	_ok(shown == ["At the table"], "a reading lists %s, not the table's own alone" % [shown])
	var reading := cams._cameras()
	(reading[0] as Dictionary)["sway"] = 1.0
	cams._set_list(reading)
	_ok(is_equal_approx(float(Cameras.entry_of(Director.cameras, "table").get("sway", 0.0)), 1.0)
		and Cameras.rank(Director.cameras, "dice") >= 0 and Cameras.rank(Director.cameras, "drift") >= 0,
		"a Sway set on a reading's table camera lost the game's cameras as they stood (%s)" % [Director.cameras])
	Director.set_cameras([])

	# control: a game's plan written, its episode not yet opened - nothing registered, so nothing listed
	_plan(show, 3, true)
	cams.refresh()
	shown = _shown(cams)
	_ok(shown == ["At the table"], "control: a game's cameras are listed before its episode registered them (%s)" % [shown])
	# opened, the card registers the game's cuts and the Camera card lists them
	_open(show, cams, 3)
	shown = _shown(cams)
	_ok(shown == GAME, "an episode that plays a game lists %s, not its own and the four of its cuts" % [shown])
	_ok(_entries(cams).all(func(e: EntryCard) -> bool: return e.modulate.a < 1.0), "a table's cameras unset are not dimmed")
	var ents := _entries(cams)
	_ok(cams._add.visible and ents.size() == 5 and (ents[0] as EntryCard)._x.disabled
		and ents.slice(1).all(func(e: EntryCard) -> bool: return not e._x.disabled),
		"a game's camera cannot be taken off, the table's own can, or there is no + Add")

	# control: a reading's episode opened after it takes them off again
	_open(show, cams, 2)
	shown = _shown(cams)
	_ok(shown == ["At the table"], "control: a reading opened after a game still lists %s" % [shown])

	# a plan made for a game once the episode is open: listed as soon as the card reads it
	_open(show, cams, 4)
	_ok(_shown(cams) == ["At the table"], "an episode with no plan yet lists %s" % [_shown(cams)])
	_plan(show, 4, true)
	ed.pipeline().refresh()
	cams.refresh()
	shown = _shown(cams)
	_ok(shown == GAME, "a game's plan made after its episode opened lists %s, not its own and the four of its cuts" % [shown])

	# a table camera set, then the desk's camera behind the chair moved: both kept
	_open(show, cams, 2)
	Director.set_cameras([{"sort": "seat", "height": 60.0}])
	Director.unpin_format(self)
	Director.set_format("dispatch")
	cams.refresh()
	var l := cams._cameras()
	(l[Cameras.rank(l, "behind")] as Dictionary)["height"] = 120.0
	cams._set_list(l)
	var seat := Cameras.entry_of(Director.cameras, "seat")
	var behind := Cameras.entry_of(Director.cameras, "behind")
	_ok(is_equal_approx(float(seat.get("height", 0.0)), 60.0), "a camera moved at the desk lost the note's table cameras (%s)"
		% [Director.cameras])
	_ok(is_equal_approx(float(behind.get("height", 0.0)), 120.0), "the camera behind the chair was not moved (%s)"
		% [Director.cameras])

	Director.set_format("full")
	cams.refresh()
	_ok(not cams._head.visible and not cams._list.visible and not cams._add.visible,
		"control: a format with no cameras shows a Cameras list")
	_finish(ed, was_root)


## Episode [param seed] of the note's show opened, as the card opens it when the note's seed is set, and the Camera card [param
## cams] drawn again (it is drawn again by itself only when what is registered changes).
func _open(show: EpisodeCard, cams: CameraCard, seed: int) -> void:
	show._knobs["seed"] = seed
	show._open_episode()
	cams.refresh()


## Episode [param seed]'s plan written: one that plays a game where [param game], else a reading.
func _plan(show: EpisodeCard, seed: int, game: bool) -> void:
	var ep := TableEpisode.open(show._show_key(), seed)
	var plan := {"episode_title": "Cameras %d" % seed, "staging": {"source": "none"}, "spread": {"positions": [{"name": "One"}]}}
	if game:
		plan["game"] = true
	ep.write_json("plan", plan)


func _finish(ed: ReadingPanel, was_root: String) -> void:
	Director.unpin_format(self)
	Director.reset_show()
	ed.free()
	TableEpisode.root = was_root
	_clean(ProjectSettings.globalize_path(ROOT))
	await get_tree().process_frame
	print("")
	if _fails.is_empty():
		print("camera_card_check: ALL OK")
		get_tree().quit(0)
		return
	for f in _fails:
		print("camera_card_check: FAIL - ", f)
	print("camera_card_check: %d FAILED" % _fails.size())
	get_tree().quit(1)


## The entries the card draws now (those freed by the last draw left out).
func _entries(card: CameraCard) -> Array:
	return card._list.get_children().filter(func(c: Node) -> bool: return c is EntryCard and not c.is_queued_for_deletion())


func _shown(card: CameraCard) -> Array:
	return _entries(card).map(func(e: EntryCard) -> String: return e.name_label.text)


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)


func _clean(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_clean(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)

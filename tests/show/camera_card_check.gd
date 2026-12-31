extends Node

## camera_card_check - the Camera card's Cameras list the format in use's cameras alone ([FacetCard] declared in
## `data/cards/camera.json`, its panel [CameraList], [Cameras]):
##
##   tests/run_boot_probe.sh tests/show/camera_card_check.gd 90
##
## Holds: the Dispatch desk lists its chair and the camera behind it, neither taken off, offers nothing to add, and shows the
## follow's rows. On a table show's note (a panel of its own, its episodes under a root of the test's), the cameras listed are
## what the note's episode registers as the card opens it ([method EpisodesCard._open_episode] - the test never registers any
## itself): an episode with nothing made, or a reading, lists the table's own alone, with no follow rows and nothing to add, and
## its Sway set there keeps the game's cameras as they stood; an episode whose plan plays a game lists the game's four cuts too,
## drawn as any setting is while the note has none of its own, with "+ Add", its own never taken off; a plan made for a game
## after the episode opened lists them as soon as the card reads it; a camera moved at the desk is kept beside the note's table
## cameras, which stay as they were. Controls: the game's plan written but its episode not yet opened lists the table's own
## alone (nothing registered, nothing listed); opening a reading's episode after it takes the game's cameras off again; a format
## with no cameras shows no list at all. A city's episode filmed by its own shots lists every one of them, the time each begins
## first, and a fade set there is that shot's alone, kept with the episode, its entry standing as it was; control: shots among
## the note's cameras keep those on the list.

const ROOT := "user://camera_card_check"
const GAME := ["At the table", "Dice", "Marching", "Their seat", "Drifting"]

var _fails: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Director.reset_show()
	var card := NoteCards.make("camera", {"things": Things.new()}) as FacetCard
	add_child(card)

	Director.set_format("dispatch")
	card.refresh()
	var shown := _shown(card)
	_ok(shown == ["From the chair", "Behind the chair"], "the Dispatch desk lists %s, not its chair and the camera behind it"
		% [shown])
	_ok(_entries(card).all(func(e: EntryCard) -> bool: return e._x.disabled),
		"a camera the Dispatch desk always sees through could be taken off")
	_ok(not _list(card)._add.visible, "the Dispatch desk offers a camera to add")
	_ok(_rows_shown(card), "control: the Dispatch desk, which flies its camera, shows the follow's rows")
	card.queue_free()

	# a table show's note: its panel, its Camera card and its episode card, its episodes the test's own
	var was_root := Episode.root
	Episode.root = ROOT.path_join("table")
	Files.remove_tree(ROOT)
	Director.reset_show()
	var ed := ReadingPanel.new()
	ed.workspace = "table"
	ed._build_panel()
	ed._doc._sync = false
	ed._doc._fields = {"title": "Cameras"}
	var show: EpisodesCard = ed._block_cards["table"]
	show.set_process(false)
	var cams := ed._block_cards.get("camera") as FacetCard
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
	_ok(not _rows_shown(cams) and not _list(cams)._add.visible,
		"a table shows rows of a follow it never uses, or offers cameras to add")

	# a reading: the same, and its Sway set there keeps the game's cameras as they stood
	_plan(show, 2, false)
	_open(show, cams, 2)
	shown = _shown(cams)
	_ok(shown == ["At the table"], "a reading lists %s, not the table's own alone" % [shown])
	var reading := _list(cams)._cameras()
	(reading[0] as Dictionary)["sway"] = 1.0
	_list(cams)._set_list(reading)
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
	_ok(_entries(cams).all(func(e: EntryCard) -> bool: return e.modulate.a == 1.0), "a table's cameras unset are not dimmed")
	var ents := _entries(cams)
	_ok(_list(cams)._add.visible and ents.size() == 5 and (ents[0] as EntryCard)._x.disabled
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
	FileWatch.look()
	await get_tree().process_frame
	cams.refresh()
	shown = _shown(cams)
	_ok(shown == GAME, "a game's plan made after its episode opened lists %s, not its own and the four of its cuts" % [shown])

	# a table camera set, then the desk's camera behind the chair moved: both kept
	_open(show, cams, 2)
	Director.set_cameras([{"sort": "seat", "height": 60.0}])
	Director.unpin_format(self)
	Director.set_format("dispatch")
	cams.refresh()
	var l := _list(cams)._cameras()
	(l[Cameras.rank(l, "behind")] as Dictionary)["height"] = 120.0
	_list(cams)._set_list(l)
	var seat := Cameras.entry_of(Director.cameras, "seat")
	var behind := Cameras.entry_of(Director.cameras, "behind")
	_ok(is_equal_approx(float(seat.get("height", 0.0)), 60.0), "a camera moved at the desk lost the note's table cameras (%s)"
		% [Director.cameras])
	_ok(is_equal_approx(float(behind.get("height", 0.0)), 120.0), "the camera behind the chair was not moved (%s)"
		% [Director.cameras])

	_filmed(cams)
	Director.set_format("full")
	cams.refresh()
	_ok(not _list(cams)._head.visible and not _list(cams)._list.visible and not _list(cams)._add.visible,
		"control: a format with no cameras shows a Cameras list")
	_finish(ed, was_root)


## Episode [param seed] of the note's show opened, as the card opens it when the note's seed is set, and the Camera card [param
## cams] drawn again (it is drawn again by itself only when what is registered changes).
func _open(show: EpisodesCard, cams: FacetCard, seed: int) -> void:
	show._knobs["seed"] = seed
	show._open_episode()
	cams.refresh()


## Episode [param seed]'s plan written: one that plays a game where [param game], else a reading.
func _plan(show: EpisodesCard, seed: int, game: bool) -> void:
	var ep := Episode.open(show._show_key(), seed)
	var plan := {"episode_title": "Cameras %d" % seed, "staging": {"source": "none"}, "spread": {"positions": [{"name": "One"}]}}
	if game:
		plan["game"] = true
	ep.write_json("plan", plan)


func _finish(ed: ReadingPanel, was_root: String) -> void:
	Director.unpin_format(self)
	Director.reset_show()
	ed.free()
	Episode.root = was_root
	Files.remove_tree(ROOT)
	await get_tree().process_frame
	print("")
	if _fails.is_empty():
		print("camera_card_check: ALL OK")
		get_tree().quit(0)
		return
	for f: Variant in _fails:
		print("camera_card_check: FAIL - ", f)
	print("camera_card_check: %d FAILED" % _fails.size())
	get_tree().quit(1)


## A city's episode filmed by its own shots, on the Camera card [param cams]: every one listed, its time first, its fade set.
func _filmed(cams: FacetCard) -> void:
	Director.pin_format("city", self)
	var was := Director.video_length
	Director.video_length = 100.0
	Director.set_cameras([])
	Director.see_shots({})
	cams.refresh()
	var note := _entries(cams).size()
	_ok(note > 1 and _entries(cams).all(func(e: EntryCard) -> bool: return not e.when().is_empty()),
		"a city's cameras do not each begin with their time")
	var ways := [{"key": "near", "transition": "dissolve", "glide": 2.4, "lens": 58.0},
		{"key": "far", "from": 0.06, "glide": 0.0},
		{"key": "down", "from": 0.335, "glide": 0.0}]
	var folder := ROOT.path_join("filmed")
	Director.see_shots(Cuts.filmed({"passes": {"only": false, "ways": ways}}, 3, folder))
	cams.refresh()
	_ok(_entries(cams).size() > ways.size(), "control: shots among the note's cameras put those off the list")
	Director.see_shots(Cuts.filmed({"passes": {"only": true, "ways": ways}}, 3, folder))
	cams.refresh()
	var said := func() -> Array: return _entries(cams).map(func(e: EntryCard) -> Array: return [e.when(), e.name_label.text,
		e.line_label.text])
	_ok(said.call() == [["0:00.0", "Near", ""], ["0:06.0", "Far", "Dissolves in over 2.4 s"], ["0:33.5", "Down", "Cuts in"]],
		"an episode filmed by its own shots lists %s" % [said.call()])
	_ok(not _list(cams)._add.visible, "a camera may be added to an episode seen through its shots alone")
	# its fade made longer: that shot's alone, kept with the episode, and the very entry it was
	var far := _entries(cams)[1] as EntryCard
	(far.options.get_child(0) as SchemaForm).edited.emit("over", 5.0)
	_ok(_entries(cams)[1] == far and far.line_label.text == "Dissolves in over 5.0 s", "a fade made longer reads %s"
		% [far.line_label.text])
	_ok(EpisodeOwn.held(folder).get("rows") == {Cuts.TUNED: {"far": {"over": 5.0}}}, "the episode keeps %s"
		% [EpisodeOwn.held(folder).get("rows")])
	# a cut made a fade, a shot moved, both put back
	var down := (_entries(cams)[2] as EntryCard).options.get_child(0) as SchemaForm
	down.edited.emit("comes", "black")
	down.edited.emit("starts", 40.0)
	_ok((said.call() as Array)[2] == ["0:40.0", "Down", "Through black, over 1.5 s"], "a cut faded and moved reads %s"
		% [(said.call() as Array)[2]])
	down.edited.emit("comes", null)
	down.edited.emit("starts", null)
	(far.options.get_child(0) as SchemaForm).edited.emit("over", null)
	_ok((said.call() as Array)[2] == ["0:33.5", "Down", "Cuts in"]
		and not DataPath.record(EpisodeOwn.held(folder).get("rows")).has(Cuts.TUNED), "put back, it reads %s" % [said.call()])
	# the note's own cameras: how one comes in is kept by the one before it
	Director.see_shots({})
	cams.refresh()
	_ok(_entries(cams).size() == note, "with no episode open the note's cameras are not listed again")
	var second := _entries(cams)[1] as EntryCard
	(second.options.get_child(0) as SchemaForm).edited.emit("comes", "cut")
	_ok((_entries(cams)[1] as EntryCard).line_label.text.begins_with("Cuts in"), "a camera made to cut in reads %s"
		% [(_entries(cams)[1] as EntryCard).line_label.text])
	Director.set_cameras([])
	Director.video_length = was
	Director.unpin_format(self)


## The card's list of cameras (its panel).
func _list(card: FacetCard) -> CameraList:
	return card._panel as CameraList


## Whether the card shows any of the follow's rows.
func _rows_shown(card: FacetCard) -> bool:
	return CameraFollow.FIELDS.keys().any(func(k: String) -> bool: return (card._form._row_of[k] as Control).visible)


## The entries the card draws now (those freed by the last draw left out).
func _entries(card: FacetCard) -> Array:
	return _list(card)._list.get_children().filter(func(c: Node) -> bool:
		return c is EntryCard and not c.is_queued_for_deletion())


func _shown(card: FacetCard) -> Array:
	return _entries(card).map(func(e: EntryCard) -> String: return e.name_label.text)


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)

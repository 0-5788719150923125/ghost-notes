extends Node

## episode_environment_check - a table show's environment on the Environment card ([SetEnvironment], [EnvironmentCard]): what
## the open episode's table is heard with and what lasts in its air, listed, tuned, set aside, kept and added to, on an episode
## and a library of its own.
##
##   tests/run_boot_probe.sh tests/world/episode_environment_check.gd 90
##
## - A table show brings the Environment card. While its episode is at its table the card lists the episode's (the control: an
##   episode at the desk lists the note's own).
## - A row each for the sound's parts and the lasting air, never a burst; a sound has Test, no row Keep or Roll.
## - A property changed is the table's, as a hand's version, kept; the burst stays (the control: before, the level is the set
##   dresser's).
## - Unticked, an element is set aside and the table plays it no more; ticked, it plays again. Its × takes it off for good.
## - Every element in use is kept in the library by its name, one each, the newest of it (changed again, still one). Added from
##   the Dex, rain is heard on the table and fireflies drift over it; a light is refused (the table's light is its set dresser's).
##   The Dex's shelves for a table hold no light.
## - Test plays a sound alone and stops when pressed again (the control: the haze has none).
## - At the desk, where the episode has no table, the reading hears the Environment card's sound; at the table, the episode's.
## - What its place has in its air by itself has a row, its own place's or one it is set in: how many is told the show and kept
##   with the episode, unticked it is put out, and no other episode takes it (controls: no place, no row; nothing set, nothing
##   told).
## - Its Level stands while anything is heard round the scene, following the episode as it moves (its files watched, [signal
##   ReadingPanel.episode_changed]) with no look of its own (the control: told nothing, it stays as it was). So do the Episode
##   card's Pacing rows as its acts are written, and its episode's frame follows the Director's as it is said.

const ROOT := "user://episode_environment_check"
const WorkClock := preload("res://tests/work_clock.gd")

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	var was_root := Episode.root
	var was_library := Library.root
	Episode.root = ROOT.path_join("table")
	Library.root = ROOT.path_join("library")
	Library.discard = Files.remove_tree
	Files.remove_tree(ROOT)
	var ed := ReadingPanel.new()
	ed.workspace = "table"
	ed._build_panel()
	ed._doc._sync = false
	var show: EpisodesCard = ed._block_cards["table"]
	show.set_process(false)
	var env_card: EnvironmentCard = ed._block_cards.get("environment")
	_ok(env_card != null, "a table show brings the Environment card")
	if env_card == null:
		_finish(ed, was_root, was_library)
		return
	show._knobs["show"] = "weather"
	show._knobs["seed"] = 3
	show._open_episode()
	var ep := show._episode
	ep.write_json("plan", {"episode_title": "Weather", "staging": {"source": "deck"}, "spread": {"positions": [{"name": "One"}]},
		"look": PrintedFace.look_safe({})})
	ep.write_json("table", {"things": [], "materials": {},
		"sound": {"why": "a porch in a storm", "wind": {"through": "trees", "level": 0.5},
			"insects": {"kind": "crickets", "strength": 0.4}},
		"effects": [{"name": "mist", "kind": "fog", "where": "beyond the table", "density": 0.3},
			{"name": "pop", "kind": "burst", "look": "sparks", "on": "close"}]})
	_ok(not env_card._level.visible and not (env_card.get_script() as Script).get_script_method_list().any(
		func(m: Dictionary) -> bool: return String(m["name"]) == "_process"),
		"the control: told nothing, the Level stays put away as the episode's table is written - the card looks at nothing")
	FileWatch.look()
	await get_tree().process_frame
	_ok(env_card._level.visible, "...and stands once the episode moves: its table is heard round the scene")
	ep.write_json("acts", {"acts": [{"name": "Paint", "tracks": [{"law": "paint"}]}]})
	_ok(not show._pacing.visible, "the control: the acts written and nothing said, the Pacing rows stay put away")
	FileWatch.look()
	await get_tree().process_frame
	_ok(show._pacing.visible and show._pacing.row_count() == 3, "...and stand as the episode moves, the brush's numbers offered")
	ep.frame = "none"
	await get_tree().process_frame
	_ok(ep.frame == "none", "the control: told nothing, the episode keeps the frame it was given")
	Director.frame_changed.emit()
	_ok(ep.frame == Director.resolved_frame(), "...and follows the frame as the Director says it (%s)" % ep.frame)
	var sec: SetEnvironment = show.air
	_ok(sec != null and ed.environment.call() == sec, "at its table, the episode hands the panel its environment")
	_ok(env_card.sections() == [sec], "and the Environment card lists it")

	# The rows
	var rows := sec.rows()
	var kinds := rows.map(func(r: Dictionary) -> String: return String(r["name"]))
	_ok(rows.size() == 3, "a row each for the wind, the insects and the haze, never the burst (%s)" % str(kinds))
	var verbs_of := func(name: String) -> Array:
		var r: Array = sec.rows().filter(func(x: Dictionary) -> bool: return String(x["name"]) == name)
		return (r[0]["verbs"] as Array).map(func(v: Dictionary) -> String: return String(v["key"])) if not r.is_empty() else []
	_ok((verbs_of.call("Wind") as Array).has("test") and not (verbs_of.call("Wind") as Array).has("keep")
		and not (verbs_of.call("Wind") as Array).has("roll"),
		"a sound has Test, and no Keep or Roll (%s)" % str(verbs_of.call("Wind")))
	_ok(not (verbs_of.call("Haze") as Array).has("test"), "the haze has no Test")

	# A property changed
	var key_of := func(name: String) -> String:
		var r: Array = sec.rows().filter(func(x: Dictionary) -> bool: return String(x["name"]) == name)
		return String(r[0]["key"]) if not r.is_empty() else ""
	_ok(is_equal_approx(_wind_level(ep), 0.5) and not (_sound(ep)["wind"] as Dictionary).has("volume"),
		"the control: before, the wind is as loud as the set dresser wrote it")
	_ok(sec.set_field(key_of.call("Wind"), "volume", 6.0).is_empty(), "the wind's Level is set")
	_ok(is_equal_approx(float((_sound(ep)["wind"] as Dictionary).get("volume", 0.0)), 6.0)
		and is_equal_approx(_wind_level(ep), 0.5),
		"the table hears it, the set dresser's own word for it kept (%s)" % str(_sound(ep)["wind"]))
	_ok(ep.kept("table"), "the table is a hand's version, kept")
	_ok(_effects(ep).any(func(f: Dictionary) -> bool: return String(f["kind"]) == "burst"), "the burst stays")

	# Set aside, used again, taken off
	_ok(sec.set_on(key_of.call("Insects"), false).is_empty() and not _sound(ep).has("insects"),
		"unticked, the table plays the insects no more")
	var aside: Array = sec.rows().filter(func(x: Dictionary) -> bool: return String(x["group"]) == "aside")
	_ok(aside.size() == 1 and aside[0]["on"] == false, "its row is under Set aside, unticked")
	_ok(sec.set_on(String(aside[0]["key"]), true).is_empty() and _sound(ep).has("insects"), "ticked again, it plays again")
	_ok(sec.remove(key_of.call("Haze")).is_empty() and not _effects(ep).any(func(f: Dictionary) -> bool: return String(f["kind"]) == "fog"),
		"its × takes the haze off the table")

	# kept by name, and from the Dex
	var named := func() -> Array:
		return EnvironmentLibrary.shelf.entries().map(func(e: Dictionary) -> String: return String(e["name"]))
	var wind_volume := func() -> float:
		return float((EnvironmentLibrary.shelf.find("Wind").get("element", {}) as Dictionary).get("volume", 0.0))
	_ok((named.call() as Array).count("Wind") == 1 and is_equal_approx(wind_volume.call(), 6.0),
		"every element used is kept in the library by its name, the newest of it (%s)" % str(named.call()))
	var n_kept := (named.call() as Array).size()
	sec.set_field(key_of.call("Wind"), "volume", 3.0)
	_ok((named.call() as Array).size() == n_kept and is_equal_approx(wind_volume.call(), 3.0),
		"changed again, it is still one wind, as it is now")
	_ok(sec.add("kind:rain").is_empty() and _sound(ep).has("rain"), "rain from the Dex is heard on the table")
	_ok(sec.add("kind:fireflies").is_empty() and _effects(ep).any(func(f: Dictionary) -> bool: return String(f.get("look", "")) == "firefly"),
		"fireflies from the Dex drift over it")
	_ok(not sec.add("preset:daylight").is_empty(), "a light is refused: the table's light is its set dresser's")
	_ok(sec.shelves().all(func(s: Dictionary) -> bool: return String(s["key"]) != "light"), "the Dex's shelves for a table hold no light")

	# Test
	var wi := int(String(key_of.call("Wind")).substr(3))
	_ok(sec.test(wi).is_empty() and sec.testing(wi), "Test plays the wind alone")
	_ok(sec.test(wi).is_empty() and not sec.testing(wi), "pressed again, it stops")

	# The bed: the episode's at its table
	var at_table := ed.bed.of()
	_ok(at_table.make.is_valid(), "at its table the reading hears the episode's sound")
	env_card.apply({"elements": [{"kind": "rain", "seed": 5}]})
	var plan: Dictionary = ep.read_json("plan")
	plan["format"] = "desk"
	plan["staging"] = {"source": "none"}
	ep.write_json("plan", plan)
	Files.remove(ep.file_of("table"))
	_ok(ed.environment.call() == null and env_card.sections() == [env_card.section],
		"the control: at the desk the card lists the note's own")
	var at_desk := ed.bed.of()
	_ok(at_desk.make.is_valid() and at_desk.key.contains("rain"),
		"at the desk the reading hears the Environment card's (%s)" % at_desk.key)
	_ok(is_equal_approx(ed.bed.level(), EnvironmentCard.Bed.new(env_card).level()), "at its level")

	# What its place has in its air by itself
	_ok(env_card.air_here().is_empty(), "the control: an episode with no place brings no air")
	var air := {"spores": {"dust": {"count": 130, "size": 1.6}}}
	Files.write_json(ep.dir.path_join(PlacedRows.FILE), {"set_in": {"drawn": true}, "distributions": []})
	Files.write_json(ep.dir.path_join(SharedPlace.DRAWN), {"distributions": [], "seen": {"air": air}})
	(ed._block_cards["format"] as Object).call("apply", {"use": "city"})
	env_card.apply({"elements": []})
	FileWatch.look()
	await get_tree().process_frame
	var motes := func() -> Dictionary:
		for r: Dictionary in env_card.section.rows():
			if r["key"] == EnvironmentSection.AIR + "dust:0":
				return r
		return {}
	var row: Dictionary = motes.call()
	_ok(row.get("group", "") == "air" and (row.get("fields", {}) as Dictionary).has("count"), "its motes have a row: %s"
		% str(row.keys()))
	var panel: ReadingPanel = env_card._panel
	env_card._panel = null
	_ok(env_card.air_here().is_empty(), "asked as the card is put together, before an episode is up: nothing, and no error")
	env_card._panel = panel
	# (asked about once a second for as long as the card stands: read from what is held)
	await get_tree().create_timer(2.5).timeout
	env_card.section.rows()
	var cost := WorkClock.cost_ms(func() -> void: env_card.section.rows())
	_ok(cost < PropsCard.ROWS_MS and Files.is_held(ep.dir.path_join(SharedPlace.DRAWN), Files._parsed),
		"asked again, its rows are read from what is held (%.1f ms)" % cost)
	_ok(not env_card.scene_block().has(AirField.HERE), "the control: nothing set, nothing is said of them")
	_ok(env_card.section.set_field(EnvironmentSection.AIR + "dust:0", "count", 20) == "", "how many is set")
	_ok(env_card.scene_block().get(AirField.HERE) == {"dust:0": {"count": 20}}
		and (motes.call() as Dictionary).get("values", {}).get("count") == 20,
		"...told to the show, and kept (%s)" % str(env_card.scene_block().get(AirField.HERE)))
	env_card.section.set_on(EnvironmentSection.AIR + "dust:0", false)
	_ok((motes.call() as Dictionary).get("on") == false, "unticked, they are put out")
	# (a great place is read on a worker where the app draws: the card is answered at once, with what it had, then with the place)
	var elsewhere := ep.dir.path_join("other")
	DirAccess.make_dir_recursive_absolute(elsewhere)
	Files.write_json(elsewhere.path_join(PlacedRows.FILE), {"world": {"scale": 1}, "distributions": [], "seen": {"sky": "dawn"}})
	PlacedRows.reads_aside_in_tests = true
	_ok(PlacedRows.file_in(elsewhere).is_empty(), "a place not read yet is not waited for")
	await get_tree().create_timer(0.5).timeout
	_ok(DataPath.record(PlacedRows.file_in(elsewhere).get("seen")).get("sky") == "dawn",
		"...and is there once a worker has read it")
	PlacedRows.reads_aside_in_tests = false
	_ok(not EpisodeOwn.rows_for_another(EpisodeOwn.read(ep.dir)).has(AirField.TUNED), "another episode is not begun with it")
	_finish(ed, was_root, was_library)


func _sound(ep: Episode) -> Dictionary:
	var t: Variant = ep.read_json("table")
	return Soundscape.sanitize((t as Dictionary).get("sound")) if t is Dictionary else {}


func _wind_level(ep: Episode) -> float:
	return float((_sound(ep).get("wind", {}) as Dictionary).get("level", -1.0))


func _effects(ep: Episode) -> Array:
	var t: Variant = ep.read_json("table")
	return ((t as Dictionary).get("effects", []) as Array) if t is Dictionary else []


func _finish(ed: ReadingPanel, was_root: String, was_library: String) -> void:
	ed.free()
	Episode.root = was_root
	Library.root = was_library
	Library.discard = Callable()
	Files.remove_tree(ROOT)
	print("episode_environment_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)

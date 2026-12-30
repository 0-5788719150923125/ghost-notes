extends "res://tests/unit_ok_case.gd"

## episode_own_unit - what an episode keeps of its own and what a new one carries from it ([EpisodeOwn]).
##
##   a unit of tests/note/note_units_check.gd (`-- --only=episode_own_unit`)
##
## A thing is locked until it is unlocked, and locking it again keeps it; a kind unlocked by default (a table's props) only by a
## hand. Taken off a new episode it is unlocked and listed off; a prop put on is kept as its entry. A new episode begun from
## another carries its settings and its locks, says which it was begun from, and has made nothing anew; carrying changes nothing
## of the episode before. A carried thing that is unlocked is to be replaced; the controls: a locked one, the same thing in an
## episode begun from none, and one made anew since are not. The entries of its things are carried too, and one made anew lets its
## own go (the control: the others keep theirs).
##
## A session that may not write the author's things (this one) keeps an episode's own in memory, read back as written, and a lock
## set by folder is read there; nothing reaches the folder. An episode is unmade while its folder is missing or holds its own
## alone (tests/fixtures/episode_own/7), and made once anything else is there (shows/1, the control); taken away, an unmade one's
## own is gone. What it keeps in memory stands over the file as it was, and only until another program writes that file: the
## stage plays what the window kept since (the control: the file unchanged, its own is read).


func _init() -> void:
	_run()


func _run() -> void:
	var first := {"rows": {"set.makes": {"camera": {"kept": "mirrorless camera"}, "block": {"kept": "hardwood block"}}},
		"things": {"camera": {"placed": {"turn": 30.0}}, "block": {"placed": {"size": 1.5}}}}
	_ok(EpisodeOwn.locked(first, "camera") and EpisodeOwn.locked({}, "camera"), "a thing is locked until it is unlocked")
	_ok(not EpisodeOwn.locked({}, "cup", false) and EpisodeOwn.locked(EpisodeOwn.with_lock({}, "cup", true), "cup", false)
		and not EpisodeOwn.locked(EpisodeOwn.with_lock(EpisodeOwn.with_lock({}, "cup", true), "cup", false), "cup", false),
		"a kind unlocked by default (a table's props) is locked only by a hand, and unlocked again")
	var off := EpisodeOwn.with_off(EpisodeOwn.with_lock({}, "cup", true), "cup")
	_ok(not EpisodeOwn.locked(off, "cup") and off["off"] == ["cup"],
		"taken off a new episode, a thing is unlocked and listed off")
	var put := EpisodeOwn.with_added({}, {"name": "bell", "thing": {"name": "bell"}, "materials": {}, "hash": "x"})
	_ok((put["added"] as Array).size() == 1 and not ((put["added"] as Array)[0] as Dictionary).has("hash")
		and (EpisodeOwn.without_added(put, "bell")["added"] as Array).is_empty(),
			"a prop put on is kept as its entry, and taken off")
	var opened := EpisodeOwn.with_lock(first, "block", false)
	_ok(not EpisodeOwn.locked(opened, "block") and EpisodeOwn.locked(opened, "camera") and EpisodeOwn.locked(first, "block"),
		"unlocking one thing leaves the others locked, and the episode it was read from as it was")
	_ok(EpisodeOwn.locked(EpisodeOwn.with_lock(opened, "block", true), "block")
		and (EpisodeOwn.with_lock(EpisodeOwn.with_lock(opened, "block", false), "block", false)["unlocked"] as Array).size() == 1,
		"locked again it is kept, and unlocked twice it is listed once")
	var next := EpisodeOwn.carry(opened, "396498")
	_ok(next["rows"] == opened["rows"] and EpisodeOwn.things_of(next) == first["things"] and not EpisodeOwn.locked(next, "block")
		and EpisodeOwn.locked(next, "camera") and String(next["from"]) == "396498" and (next["anew"] as Array).is_empty(),
		"a new episode carries the settings, the entries and the locks of the one it was begun from (%s)" % [next])
	(next["rows"] as Dictionary)["set.makes"]["camera"] = {"kept": "other camera"}
	_ok(String(opened["rows"]["set.makes"]["camera"]["kept"]) == "mirrorless camera",
		"what the new episode changes is its own: the episode before stands as it was")
	_ok(EpisodeOwn.to_replace(next, "block"), "a carried thing that is unlocked is to be replaced")
	_ok(not EpisodeOwn.to_replace(next, "camera"), "control: a carried thing that is locked is kept")
	_ok(not EpisodeOwn.to_replace(opened, "block"), "control: an unlocked thing of an episode begun from none is its own")
	var made := EpisodeOwn.made_anew(next, "block")
	_ok(not EpisodeOwn.to_replace(made, "block") and EpisodeOwn.to_replace(next, "block")
		and (EpisodeOwn.made_anew(made, "block")["anew"] as Array).size() == 1,
		"control: one made anew since is the episode's own (and made anew twice it is listed once)")
	_ok(EpisodeOwn.things_of(made) == {"camera": {"placed": {"turn": 30.0}}} and EpisodeOwn.things_of(next) == first["things"],
		"one made anew lets its entries go with its make; the control: the others keep theirs (%s)" % [made])
	var at := "res://tests/fixtures/episode_own/shows/2"
	EpisodeOwn.write(at, next)
	_ok(EpisodeOwn.read(at) == next and EpisodeOwn.set_lock(at, "camera", false).is_empty()
		and not EpisodeOwn.locked(EpisodeOwn.read(at), "camera") and not FileAccess.file_exists(at.path_join(EpisodeOwn.FILE)),
		"a session that may not write keeps an episode's own in memory, a lock set by folder read there, nothing written")
	_ok(EpisodeOwn.unmade(at) and EpisodeOwn.unmade("res://tests/fixtures/episode_own/7")
		and not EpisodeOwn.unmade("res://tests/fixtures/episode_own/shows/1"),
		"an episode is unmade while its folder is missing or holds its own alone; control: one with anything else is made")
	EpisodeOwn.drop(at)
	EpisodeOwn.drop("res://tests/fixtures/episode_own/shows/1")
	_ok(EpisodeOwn.read(at).is_empty() and FileAccess.file_exists("res://tests/fixtures/episode_own/shows/1/plan.json"),
		"an unmade episode taken away has no own; control: a made one is never taken away")
	var ours := "user://episode_own_unit"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ours))
	var file := ours.path_join(EpisodeOwn.FILE)
	Files.write_json(file, {"from": "1", "rows": {"a": 1.0}})
	EpisodeOwn.write(ours, {"from": "1", "rows": {"a": 2.0}})
	_ok(float(EpisodeOwn.read(ours)["rows"]["a"]) == 2.0 and float(EpisodeOwn.held(ours)["rows"]["a"]) == 2.0,
		"control: the file as it was, what the session keeps in memory is read")
	Files.write_json(file, {"from": "1", "rows": {"a": 3.0, "b": "written by another program"}})
	_ok(float(EpisodeOwn.read(ours)["rows"]["a"]) == 3.0 and float(EpisodeOwn.held(ours)["rows"]["a"]) == 3.0,
		"the file written by another program is read over what the session kept in memory")
	Files.remove_tree(ours)
	print("episode_own_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)

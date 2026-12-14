extends "res://tests/unit_ok_case.gd"

## episode_part_unit - a show that is an episode ([EpisodePart]): which one a document hands a format, and what a report says of
## it.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=episode_part_unit`)
##
## Every format whose definition needs an episode has the part, and says which is playing. Controls: a document with no episode in
## it, one in a block the part does not read, and a format that needs none say nothing.

func _init() -> void:
	for key: String in Format.REGISTRY:
		_ok(Format.names_part(key, "episode") == Format.makes_episodes(key), "%s has the part where it needs an episode" % key)
	for key: String in ["desk", "studio", "study"]:
		var f := Format.make(key)
		f.document = {"table": {"dir": "/tmp/a-show/7", "show": "a-show", "seed": 7}}
		var said: Dictionary = f.asked("episode_report")
		_ok(said.get("dir") == "/tmp/a-show/7" and said.get("show") == "a-show" and said.get("seed") == 7 and said.has("at"),
			"%s says which episode is playing (%s)" % [key, str(said)])
		f.document = {"table": {}}
		_ok((f.asked("episode_report") as Dictionary).is_empty(), "control: none handed, none said")
		f.free()
	var other := Format.make("desk")
	(other.part_by("episode") as EpisodePart).settings = {"block": "lantern"}
	other.document = {"lantern": {"dir": "/tmp/b/1"}, "table": {"dir": "/tmp/a/1"}}
	_ok((other.asked("episode_report") as Dictionary).get("dir") == "/tmp/b/1", "read from the block its row names, and no other")
	other.free()
	_ok(EpisodePlan.told_of("table").keys().size() == 5 and EpisodePlan.told_of("table")["block"] == "table",
		"what a set's episodes are planned by, filled where the definition is silent (%s)" % str(EpisodePlan.told_of("table")))
	print("episode_part_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(1 if _fails > 0 else 0)

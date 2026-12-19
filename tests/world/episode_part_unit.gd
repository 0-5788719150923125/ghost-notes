extends "res://tests/unit_ok_case.gd"

## episode_part_unit - a show that is an episode ([EpisodePart]): which one a document hands a format, and what a report says of
## it.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=episode_part_unit`)
##
## Every format whose definition needs an episode has the part, and says which is playing. Controls: a document with no episode in
## it, one in a block the part does not read, and a format that needs none say nothing.
##
## Where its beats are other people's it tells the feed when the story moves, as the words are heard (control: a plan whose beats
## say nobody tells none, and takes back what was told).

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
	_story()
	print("episode_part_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(1 if _fails > 0 else 0)


func _story() -> void:
	var f := Format.make("city")
	var feed := ShowFeed.new()
	f.feed = feed
	var part := f.part_by("episode") as EpisodePart
	var doc := {"source": "<!-- table: begin -->\n\nup\n\n<!-- table: work 1 -->\n\none two\n\n<!-- table: work 2 -->\n\nthree four",
		"table": {"dir": "/tmp/a",
			"plan": {"spread": {"positions": [{"name": "a", "cast": "Ada"}, {"name": "b", "cast": "Bo"}]}}}}
	var words: Array = []
	for w: String in ["up", "one", "two", "three", "four"]:
		words.append({"text": w, "t0": float(words.size()) * 2.0, "t1": float(words.size()) * 2.0 + 0.5})
	part.take_words(words.slice(0, 3), false)
	part.took_document(doc, PackedStringArray(["source", "table"]))
	_ok(feed.story == PackedVector3Array([Vector3.ZERO]) and feed.story_places == 2, "what is heard so far is told")
	part.take_words(words, false)
	_ok(feed.story == PackedVector3Array([Vector3.ZERO, Vector3(4.5, 1.0, 6.0)]), "...and the move once it is heard (%s)"
		% feed.story)
	((doc["table"] as Dictionary)["plan"] as Dictionary)["spread"] = {"positions": [{"name": "a"}, {"name": "b"}]}
	part.took_document(doc, PackedStringArray(["table"]))
	_ok(feed.story.is_empty() and feed.story_places == 0, "control: beats that say nobody tell nothing")
	f.free()
	feed.free()

extends "res://tests/unit_ok_case.gd"

## world_note_unit - a world written by its code is a note of its own ([WorldNote.keep]), with no agent and no voice, in folders
## of the test's own:
##
##   a unit of tests/app/app_units_check.gd (`-- --only=world_note_unit`)
##
## - The note is called as the world is, shows its episode in the city's format, in the world's frame and its opening, and has no
##   words nobody wrote.
## - Its episode is whole and nothing is wrong with it: its place is the one drawn, and its script a silence as long as the world
##   was drawn to be heard (control: the same episode before its last steps is not whole).
## - How it was drawn is with it, and shown: its code, and every value drawn (control: an episode drawn from no code shows none).
## - The same code again is another note with episodes of its own.
## - A kind that is no place is a note in the format its kind names.

var _code := SeededWorld.code("village", 335)


func _init() -> void:
	var at := OS.get_temp_dir().path_join("world_note_unit_%d" % OS.get_process_id())
	var episodes := Episode.root
	var notes := NoteStore.root
	Episode.root = at.path_join("table")
	NoteStore.root = at.path_join("notes")
	_kept(at)
	Episode.root = episodes
	NoteStore.root = notes
	Files.remove_tree(at)
	quit(1 if _fails > 0 else 0)


func _kept(at: String) -> void:
	var drawn := SeededWorld.made("village", 335)
	var world := {"code": _code, "kind": "village", "seed": 335, "title": drawn.show["title"],
		"says": drawn.show["says"], "seconds": 33.0, "frame": "landscape", "drawn": drawn.names, "refused": [], "holds": true,
		"environment": {"elements": [], "placed": true}}
	var path := WorldNote.keep(world, drawn.file)
	_ok(FileAccess.file_exists(path) and NoteStore.title_of(path) == String(drawn.show["title"]), "a note called \"%s\" (%s)"
		% [drawn.show["title"], path.get_file()])
	var blocks := NoteStore.blocks_of(path)
	_ok(DataPath.at(blocks, ["table", "seed"]) == 335 and DataPath.at(blocks, ["format", "use"]) == "city"
		and DataPath.at(blocks, ["format", "frame"]) == "landscape" and DataPath.at(blocks, ["bookends", "opening"]) == "title",
		"its blocks open its episode as the world was drawn (%s)" % [blocks])
	_ok(blocks.has("distributions") and blocks.has("routines"), "...with the cards it is tuned on")
	_ok(String(FrontMatter.split(FileAccess.get_file_as_string(path))["body"]).strip_edges().is_empty(), "no words nobody wrote")

	var show := String(DataPath.at(blocks, ["table", "show"]))
	var ep := Episode.open(show, 335, "table")
	_ok(ep.complete() and ep.problems().is_empty(), "its episode is whole, and nothing wrong (%s)" % ", ".join(ep.problems()))
	var half := Episode.open("half", 335, "table")
	half.write_json("plan", ep.read_json("plan"))
	_ok(not half.complete(), "control: with its plan alone it is not")
	_ok(JSON.stringify(ep.read_json("distribution")) == JSON.stringify(drawn.file), "its place is the one drawn")
	var long := 0.0
	for c: Dictionary in ReadingPlan.make(MarkedScript.of("table").speakable(ep.script()), "", {"reader": "Ana"})["chunks"]:
		long += float(c.get("still", 0.0))
	_ok(ReadingPlan.unspoken(ep.script()) and absf(long - 27.0) < 0.2, "nobody speaks, for %.1f s" % long)
	_ok(not ReadingPlan.unspoken(ep.script() + "\nHello."), "control: with a word, somebody does")

	var used := EpisodeUsed.world(ep.dir)
	_ok(used.size() == 1 and used[0].values.get("code") == _code and used[0].under[0].rows.size() == drawn.names.size(),
		"how it was drawn is shown: its code, and all %d values" % drawn.names.size())
	_ok(EpisodeUsed.world(half.dir).is_empty(), "control: an episode of no code shows none")

	var again := WorldNote.keep(world, drawn.file)
	_ok(again != path and not again.is_empty() and String(DataPath.at(NoteStore.blocks_of(again), ["table", "show"])) != show,
		"the same code again is another note, its episodes its own")

	# (a kind that is no place: a set, in the format its kind names)
	var set := SeededWorld.made("table", 21)
	path = WorldNote.keep(SeededWorld.record(set), set.file)
	blocks = NoteStore.blocks_of(path)
	ep = Episode.open(String(DataPath.at(blocks, ["table", "show"])), 21, "table")
	_ok(DataPath.at(blocks, ["format", "use"]) == "table" and not blocks.has("distributions"),
		"a set is a note in its own format")
	_ok(ep.complete() and ep.problems().is_empty() and JSON.stringify(ep.read_json("table")) == JSON.stringify(set.file),
		"...its episode whole, its set the one drawn (%s; missing %s)" % [", ".join(ep.problems()),
		ep.steps().filter(func(s: String) -> bool: return not ep.has(s))])

extends "res://tests/check_case.gd"

## vignettes_check - who is overheard in an episode seen from far above, from its number to its writer's words:
##
##   godot --headless --path . --script tests/note/vignettes_check.gd
##
## - Episodes differ: some hold one story, some two, some three (data/draws/vignettes.json).
## - The producer of a City's episode is told this episode's draw and the show's voices, and asked who is heard in each beat;
##   the table's is told none of it (control).
## - A beat's `cast` lands in the plan, and the beat's writer is told it; a beat planned without one says nothing of it (control).

const DIR := "user://vignettes_check"
const VOICES := ["Bright", "Dry", "Warm", "Crisp"]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var plots := {}
	for s in 60:
		plots[int((Draws.of("vignettes", "vignettes", s) as Dictionary)["plots"])] = true
	_ok(plots.size() == 3, "one story, two and three are all drawn (%s)" % str(plots.keys()))
	var several := -1
	for s in 60:
		if int((Draws.of("vignettes", "vignettes", s) as Dictionary)["plots"]) == 2 and several < 0:
			several = s
	var city := _episode("city", several)
	var said := city.pipeline.prompt(city, "plan")
	_ok(said.contains("2 SMALL STORIES, 2 people"), "the producer is told how many stories, in whole numbers")
	_ok(said.contains("Bright, Dry, Warm, Crisp"), "...and the show's voices")
	_ok(said.contains("\"cast\""), "...and asked who is heard in each beat")
	var table := _episode("letter", several).pipeline.prompt(_episode("letter", several), "plan")
	_ok(not table.contains("OVERHEARD") and not table.contains("\"cast\""), "CONTROL: another format's is told none of it")
	var reply := JSON.stringify({"episode_title": "Here", "minutes": [2, 3], "beats": [
		{"name": "One", "asks": "a seat is asked for", "cast": "Dry (Edda) and Warm (Jory), on a roof"},
		{"name": "Two", "asks": "it is given"}], "look": {"surface": "stone", "palette": ["#101010"]}})
	city.given["reply"] = reply
	var landed := city.pipeline.told(city, "plan",
		{"what": (city.pipeline.row(city, "plan") as Dictionary)["lands"]})["what"] as Dictionary
	var spots: Array = DataPath.record(landed.get("spread")).get("positions", [])
	_ok(spots.size() == 2 and String((spots[0] as Dictionary).get("cast", "")).contains("Edda"), "the cast lands in the plan (%s)"
		% str(landed.get("error", spots)))
	_ok(spots.size() == 2 and not (spots[1] as Dictionary).has("cast"), "CONTROL: a beat with none says none")
	city.write_json("plan", landed)
	var one := city.pipeline.prompt(city, "say:1")
	_ok(one.contains("HEARD IN THIS BEAT, and nobody else: Dry (Edda)"), "the beat's writer is told who is heard")
	_ok(not city.pipeline.prompt(city, "say:2").contains("HEARD IN THIS BEAT"), "CONTROL: ...and nothing where none is said")
	_ok(city.pipeline.prompt(city, "say:intro").contains("the people of the first beat - Dry (Edda)"),
		"the intro is its first people's")
	_ok(not city.pipeline.prompt(city, "say:close").contains("HEARD HERE"),
		"CONTROL: a last beat with no cast gives the close none")
	Files.remove_tree(ProjectSettings.globalize_path(DIR))
	quit(0 if _fails == 0 else 1)


func _episode(format: String, seed: int) -> Episode:
	var ep := Episode.open("vignettes_check", seed)
	ep.dir = ProjectSettings.globalize_path(DIR).path_join(format)
	DirAccess.make_dir_recursive_absolute(ep.dir)
	ep.given = {"format": format, "voices": VOICES, "brief": "A show.", "direction": "", "said_word": 0.4}
	return ep

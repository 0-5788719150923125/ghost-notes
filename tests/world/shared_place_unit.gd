extends "res://tests/unit_ok_case.gd"

## shared_place_unit - an episode set in another episode's place ([SharedPlace]), by two episodes of the test's own:
##
## - the other's rows stand under this one's, its things played by its own props under names of their own, grown from its number;
## - a row under a key of the other's replaces it where it stood, one in `without` is gone with what stood and ran on it, a new
##   one comes after;
## - of its world and what it is seen in, what is said here replaces the other's and the rest stays; its colors' sets are both's;
## - the producer and the distributor are asked with that place in their words, nothing left unfilled;
## - a distributor is told the place only where the direction says it is set in it (control: one that only names it is not);
## - what it is seen through is answered alone, the same as the whole place has it, for one set in another's, one drawn and one of
##   its own, and asked again it is the very same reading (control: a place with no file has none);
## - one set in an episode with no place says so, and one set nowhere is as it was written (control).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=shared_place_unit`)

const HOME := "user://shared_place_unit"


func _seen_alone(home: String, there: String, here: String, file: Dictionary) -> void:
	_write(here.path_join("distributions.json"), file)
	var drawn := home.path_join("56")
	DirAccess.make_dir_recursive_absolute(drawn)
	_write(drawn.path_join("distributions.json"), {"set_in": {"drawn": true}, "distributions": [], "seen": {"sky": "night"}})
	_write(drawn.path_join(SharedPlace.DRAWN),
		{"distributions": [_row("towers", "barrel")], "seen": {"air": "air_clear", "sky": "dawn"}})
	for dir: String in [there, here, drawn]:
		var said: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("distributions.json")))
		var all := SharedPlace.whole(said, [], {}, 7, dir)
		var alone := SharedPlace.seen_in(dir, 7)
		_ok(alone["file"]["seen"] == (all["file"] as Dictionary)["seen"] and alone["seed"] == all["seed"],
			"what %s is seen through, alone: %s" % [dir.get_file(), alone])
	_ok(SharedPlace.seen_in(home.path_join("99"), 7).is_empty(), "CONTROL: no place, nothing seen")


func _init() -> void:
	var home := ProjectSettings.globalize_path(HOME)
	var there := home.path_join("12")
	var here := home.path_join("34")
	for d: String in [there, here]:
		DirAccess.make_dir_recursive_absolute(d)
	var base := {"distributions": [_row("towers", "member"), _row("trees", "member_2"), _row("benches", "bench")],
		"colors": {"sets": {"stone": {"colors": ["#888888"]}}}, "courses": [{"key": "river", "wide": 9}],
		"world": {"tiles": 3, "look": {"size": 200}}, "seen": {"land": {"shape": "plain"}, "sky": "dawn"}}
	var choice := {"shipped": "barrel", "asked": "a tower"}
	(base["distributions"] as Array).append(_row("cushions", "barrel").merged({"layout": {"use": "on", "of": "benches"}}, true))
	base["routines"] = [{"use": "hang", "of": "cushions"}, {"use": "hang", "of": "towers"}]
	_write(there.path_join("distributions.json"), base)
	_write(there.path_join("plan.json"), {"episode_title": "Old Town #Show", "adds": [{"thing": "member", "words": "a tower"},
		{"thing": "member", "words": "a tree"}]})
	_write(there.path_join("own.json"), {"rows": {"set.makes": {"member_7": choice, "member_2": {"shipped": "crate"}}}})
	var file := {"set_in": {"episode": 12, "without": ["benches"]},
		"distributions": [_row("trees", "member"), _row("lamps", "member")],
		"colors": {"sets": {"brass": {"colors": ["#aa8844"]}}}, "world": {"tiles": 0}, "seen": {"sky": "night"}}
	var mine := {"member": {"shipped": "vase"}}
	var got := SharedPlace.whole(file, [], mine, 34, here)
	_seen_alone(home, there, here, file)
	var rows: Array = (got["file"] as Dictionary)["distributions"]
	_ok(rows.map(func(r: Dictionary) -> String: return r["key"]) == ["towers", "trees", "lamps"], "its rows are under this one's")
	_ok((got["file"]["routines"] as Array).size() == 1 and String(got["file"]["routines"][0]["of"]) == "towers",
		"what ran on a row left out is left out, what runs on one that stays stays")
	_ok(_thing(rows[0]) == "there_member" and _thing(rows[1]) == "member", "the other's things go by names of their own")
	_ok((got["makes"] as Dictionary)["there_member"] == choice and (got["makes"] as Dictionary)["member"] == mine["member"],
		"...and are played by its props as they stand there")
	_ok(int(got["seed"]) == 12, "it is grown from the other's number")
	var whole: Dictionary = got["file"]
	_ok(whole["world"] == {"tiles": 0, "look": {"size": 200.0}} and whole["seen"] == {"land": {"shape": "plain"}, "sky": "night"},
		"what is said of its world and its sky replaces the other's, the rest stays")
	_ok(((whole["colors"] as Dictionary)["sets"] as Dictionary).size() == 2 and (whole["courses"] as Array).size() == 1
		and not whole.has("set_in"), "both's colors, the other's courses")
	_ok(mine.size() == 1 and (file["distributions"] as Array).size() == 2, "what it was handed is left as it was")
	var told := SharedPlace.told(here, "This one is set in Old Town, at night.")[0]
	_ok(String(told.get("named", "")) == "{\"episode\": 12" and String(told.get("rows", "")).contains("`benches`"),
		"the place is told where it is set there")
	_ok(SharedPlace.told(here, "Nothing like Old Town.").is_empty() and SharedPlace.told(there, "set in Old Town").is_empty(),
		"CONTROL: never where it is only named, nor to itself")
	_ok(SharedPlace.whole({"set_in": {"episode": 99}, "distributions": []}, [], {}, 34, here).has("lacks"),
		"a place not there is said")
	_write(here.path_join("place.json"), {"set_in": {"episode": 12}, "distributions": [_row("moss", "vase")]})
	var drawn := SharedPlace.whole({"set_in": {"drawn": true, "without": ["trees"]}, "distributions": [_row("moss", "member")]},
		[], mine, 34, here)
	_ok((DataPath.record(drawn["file"])["distributions"] as Array).map(func(r: Dictionary) -> String: return r["key"])
		== ["towers", "benches", "cushions", "moss"] and int(drawn["seed"]) == 12,
			"a place drawn for it, itself set in another's, is under it")
	_ok(String(SharedPlace.told(here, "x")[0].get("rows", "")).contains("`moss`"), "...and is told before any other")
	# what the producer and the distributor are in fact asked
	for step: String in ["plan", "distribution"]:
		var at_home := PaperEpisode.of("table", {"plan": {"adds": []}, "direction": "x"}, {"dir": here, "seed": 34}).asked(step)
		_ok(at_home.contains("`moss`") and at_home.contains("DRAWN ALREADY") and not at_home.contains("{{"),
			"%s: asked with the place drawn for it" % step)
		var bare := PaperEpisode.of("table", {"plan": {"adds": []}, "direction": "x"}, {"dir": there, "seed": 12}).asked(step)
		_ok(not bare.contains("DRAWN ALREADY") and not bare.contains("IN ANOTHER EPISODE'S") and not bare.contains("{{"),
			"CONTROL: %s: with none it is not told of one" % step)
	Files.remove(here.path_join("place.json"))
	var other := PaperEpisode.of("table", {"plan": {"adds": []}, "direction": "It is set in Old Town."},
		{"dir": here, "seed": 34})
	for step: String in ["plan", "distribution"]:
		var said := other.asked(step)
		_ok(said.contains("Old Town, which") or said.contains("PLACE, Old Town"), "%s: ...and with another's, by its title"
			% step)
		_ok(said.contains("`benches`") and not said.contains("{{"), "...and what stands there")
	_facing(home)
	var plain := {"distributions": [_row("trees", "member")]}
	_ok(is_same(SharedPlace.whole(plain, [], mine, 34, here)["file"], plain), "CONTROL: one set nowhere is as it is")
	Files.remove_tree(home)
	quit(0 if _fails == 0 else 1)


# What faces a camera of the other's is turned as it is there under an episode with cameras of its own.
func _facing(home: String) -> void:
	var there := {"distributions": [_row("gate", "barrel").merged({"faces": {"camera": "vista", "at": 1.0}})],
		"world": {"passes": {"ways": [{"key": "vista", "path": [[-100, 20, 0], [100, 20, 0]]}]}}}
	_write(home.path_join("56/distributions.json"), there)
	_write(home.path_join("56/plan.json"), {"adds": []})
	var own := {"passes": {"ways": [{"key": "floor", "path": [[0, 20, 50], [0, 20, 90]]}]}}
	var got: Dictionary = SharedPlace.whole({"set_in": {"episode": 56}, "distributions": [_row("lamps", "barrel")],
		"world": own}, [], {}, 34, home.path_join("34"))["file"]
	_ok(Distribution.problems(got).is_empty(), "cameras of its own leave the other's place sound (%s)"
		% ", ".join(Distribution.problems(got)))
	var here := Passes.faced(got["distributions"], got["world"])
	_ok(here[0] == Passes.faced(there["distributions"], there["world"])[0], "...and what faced one of the other's faces it still")
	var bare: Dictionary = got.duplicate(true)
	(bare["distributions"][0]["faces"] as Dictionary).erase("path")
	_ok(not Distribution.problems(bare).is_empty(), "CONTROL: by the name alone it is refused")


static func _row(key: String, thing: String) -> Dictionary:
	return {"key": key, "label": key, "members": [{"thing": thing}], "layout": {"use": "one"}}


static func _thing(row: Dictionary) -> String:
	return ((row["members"] as Array)[0] as Dictionary)["thing"]


static func _write(path: String, what: Variant) -> void:
	Files.write_text(path, JSON.stringify(what))

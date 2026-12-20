extends "res://tests/unit_ok_case.gd"

## episode_used_unit - how an episode was made, read off what its steps kept ([EpisodeUsed], [Used]), on an episode of the test's
## own:
##
## - the plan's parts show what was planned and not what was left empty (control: an empty Built has no row), nor its title and
##   hook, edited on the entry itself; its cards only where it deals any (control: a plan that deals none);
## - A CROWD SHOWS EVERY FIELD A VOICE OF IT IS DRAWN BY, a tier at a time, as its file says it - a range, weighted choices - with
##   the card's dials as they stand, and how many voices each tier came to where they were said;
## - a crowd picked by hand stands over the one the episode wrote (control: a name that is no crowd does not);
## - EVERY SETTING OF A LAYOUT IS SHOWN, one left out at its default, its lengths in meters where the place is in true ones
##   (control: a model's, in its centimeters), its law a formula a row, and what goes on in it;
## - each element of its air has every setting its kind has;
## - steps that kept nothing show nothing.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=episode_used_unit`)

const HOME := "user://episode_used_unit"


func _init() -> void:
	_plan()
	_crowd()
	_place()
	_air()
	_ok(EpisodeUsed.planned(null).is_empty() and EpisodeUsed.crowd(null, HOME, {}).is_empty()
		and EpisodeUsed.place(null).is_empty()
		and EpisodeUsed.air({}).is_empty(), "steps that kept nothing show nothing")
	quit(1 if _fails > 0 else 0)


func _plan() -> void:
	var plan := {"episode_title": "Pier", "hook": "A hook", "topic": "Waiting", "build": "", "tags": ["a", "b"],
		"minutes": [2.0, 3.0],
		"quiet": 0.4, "format": "city", "staging": {"source": "none"}, "dice": {"year": -2060.0, "hue": 112.0}}
	var parts := EpisodeUsed.planned(plan)
	var one := parts[0]
	_ok(parts.map(func(p: Used) -> String: return p.key) == ["plan", "dice"], "its plan and the numbers it began from, no cards")
	_ok(one.values.get("topic") == "Waiting" and one.values.get("tags") == "a, b" and one.values.get("minutes") == "2, 3"
		and one.values.get("format") == "City", "what was planned, in words (%s)" % str(one.values))
	_ok(not one.rows.has("build") and not one.rows.has("episode_title") and not one.rows.has("hook"),
		"nothing left empty, nor what the entry edits itself")
	_ok(Used.plain(parts[1].values.get("year")) == "-2060", "the year it was handed")
	plan["staging"] = {"source": "deck"}
	_ok(EpisodeUsed.planned(plan).any(func(p: Used) -> bool: return p.key == "staging"), "a plan that deals cards says how")


func _crowd() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(HOME))
	Files.write_text(HOME.path_join(ChorusBank.FILE), JSON.stringify({"copies": [{"key": ChorusBank.OWN,
		"voices": [{"tier": "far"}, {"tier": "far"}, {"tier": "close"}]}]}))
	var kept := {"crowd": "crowd_village", "lines": ["One.", "Two."]}
	var one := EpisodeUsed.crowd(kept, HOME, {"duck": 3.0})[0]
	_ok(one.values.get("crowd") == "crowd_village" and one.values.get("duck") == 3.0 and one.values.has("spread"),
		"which crowd, and its dials as they stand")
	var gives: Dictionary = Data.read("draws", "crowd_village", Draws.SCHEMA)["gives"]
	var tiers := one.parts()
	var far: Array = tiers.filter(func(t: Used) -> bool: return t.key == "far")
	_ok(tiers.size() == gives.keys().filter(func(k: String) -> bool: return not k.begins_with("//")).size() and far.size() == 1,
		"a part a tier")
	var t := far[0] as Used
	var level: Array = gives["far"]["of"]["level"]["roll"]
	_ok(Crowd.FIELDS.keys().all(func(f: String) -> bool: return t.rows.has(f)) and t.rows.has("tone") and t.rows.has("act"),
		"every field a voice is drawn by")
	_ok(t.values["level"] == "%s..%s" % [Used.plain(level[0]), Used.plain(level[1])] and String(t.values["tone"]).contains("("),
		"a range as a range, choices with their weights (%s, %s)" % [t.values["level"], t.values["tone"]])
	_ok(t.line.begins_with("2 voices drawn"), "how many it came to (%s)" % t.line)
	_ok(Crowd.heard(kept, {"use": "crowd_park"}) == "crowd_park" and Crowd.heard(kept, {"use": "nobody"}) == "crowd_village",
		"one picked by hand stands over it, a name that is no crowd does not")
	Files.remove_tree(HOME)


func _place() -> void:
	var row := {"key": "trees", "label": "The wood", "members": [{"thing": "member"}], "most": 90.0,
		"layout": {"use": "scatter", "size": [400.0, 300.0], "spacing": 8.0},
		"law": [{"name": "size", "formula": "0.8 + 0.4 * r1"}]}
	var file := {"distributions": [row], "world": {"scale": 1000.0}, "routines": [{"use": "wind_sways", "of": "trees"}]}
	var parts := EpisodeUsed.place(file)
	var wood := parts[0].parts()[0]
	var fields: Dictionary = Layouts.REGISTRY["scatter"]["fields"]
	_ok(fields.keys().all(func(f: String) -> bool: return wood.rows.has(f)) and wood.values["shape"] == "rect",
		"every setting of its layout, one left out at its default")
	_ok(wood.values["spacing"] == Measure.said(8.0) and wood.values["size"] == "%s, %s"
		% [Measure.said(400.0), Measure.said(300.0)],
		"its lengths in meters (%s)" % wood.values["spacing"])
	_ok(EpisodeUsed.row_used(row, false).values["spacing"] == Measure.said(0.08), "control: a model's, in its centimeters")
	_ok(wood.values["law size"] == "0.8 + 0.4 * r1" and wood.values["routines"] == "wind sways", "its law and what goes on in it")
	_ok(wood.line == String(Layouts.REGISTRY["scatter"]["label"]), "named by its layout")


func _air() -> void:
	var parts := EpisodeUsed.air({"environment.elements": [{"kind": "cumulus", "seed": 3, "density": 0.1}, {"kind": "wind"}]})
	var clouds := parts[0].parts()[0]
	_ok(parts[0].parts().size() == 2 and clouds.values.get("density") == 0.1, "each element, as the episode set it")
	var lacking := Surroundings.fields_of("cumulus").keys().filter(func(f: String) -> bool:
		return not clouds.rows.has(f) \
			and not Used.says_nothing((Surroundings.fields_of("cumulus")[f] as Dictionary).get("default")))
	_ok(lacking.is_empty(), "every setting its kind has (%s)" % str(lacking))

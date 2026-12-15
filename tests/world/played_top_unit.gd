extends "res://tests/unit_ok_case.gd"

## played_top_unit - a session played on a top ([PlayedTop], [PlayedKind]): a game's at its table (data/played/board.json), and a
## street game of one throw on a small round mat, its own words for what each throws with (the row below):
##
## - a session is gathered by its kind: who sits where, whose are whose (the control: no two people's alike), what stands in each
##   throw's way;
## - each event brings what it should, hidden until it is reached, and none before its time;
## - marks that are events alone keep the opening there was; one the voice has not reached holds the pages;
## - an event the eye is wanted for calls it back from the pages, one behind the screen does not.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=played_top_unit`)

const STREET := {"label": "On a mat", "blurb": "A throw on a mat in the street.", "ledger": "game", "round": "board",
	"land": "board", "moves": "table",
	"lists": {"map": {"into": "maps", "fields": {"name": {"else": ""}, "size": {}, "grid": {"else": true}, "unit": {}}},
		"place": {"into": "figures", "once": true, "fields": {"name": {"from": "figure", "else": ""}, "looks": {"else": ""},
			"owner": {"else": ""}}},
		"reveal": {"into": "reveals", "fields": {"name": {"else": ""}, "looks": {"else": ""}}},
		"picture": {"into": "pages", "fields": {"name": {"else": ""}, "looks": {"else": ""}}}},
	"film": "board", "staging": "front_row", "theirs": {"material": "stone", "hue": 0.1, "size": [2.0, 2.0]},
	"throws": {"solid": "die_%d", "kept": []}, "pieces": {}, "shown": {}, "pages": {"least": 0.0}}


class Told extends WorkMember:
	func work_event_of(a: Dictionary) -> Variant:
		return a.get("event")

	func work_beat_of(a: Dictionary) -> Variant:
		return "intro" if a.has("opens") else ""


func _init() -> void:
	_play(PlayedKind.of("board"))
	var street := PlayedKind.new(STREET)
	_play(street)
	var d := street.theirs(PackedStringArray(["Al", "Bo"]),
		{"people": {"al": {"dice": {"material": "gibberish", "color": "#102030", "size": 9}}}})
	_ok(String(d["Al"]["material"]) == "stone" and String(d["Al"]["color"]) == "#102030" and float(d["Al"]["size"]) == 2.0,
		"what one throws with is made safe by its kind")
	print("played_top_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _play(kind: PlayedKind) -> void:
	var people := PackedStringArray(["Al", "Bo"])
	var thrown := [{"shape": 6, "face": 2}]
	var events := [{"id": 1, "kind": "map", "name": "Lane", "size": [10, 10]},
		{"id": 2, "kind": "place", "figure": "Cat", "at": [2, 2], "owner": "Bo"},
		{"id": 3, "kind": "move", "figure": "Cat", "to": [5, 2]}, {"id": 4, "kind": "picture", "name": "P"},
			{"id": 5, "kind": "roll", "who": "Bo", "thrown": thrown, "hidden": true},
		{"id": 6, "kind": "roll", "who": "Bo", "thrown": thrown}, {"id": 7, "kind": "reveal", "name": "Cat"},
			{"id": 8, "kind": "remove", "figure": "Cat"}]
	var game := kind.gather(events, people, {}, {"Bo": -100.0})
	_ok(is_equal_approx(float(game["seats"]["Bo"]), -100.0) and game["dice"]["Al"]["color"] != game["dice"]["Bo"]["color"],
		"who sits where, and whose are whose")
	_ok((kind.in_the_way(game)[6] as Array).size() == 1 and (game["maps"] as Array).size() == 1, "what stands in a throw's way")
	var w := Work.new()
	w.join(Told.new())
	w.set_root = Node3D.new()
	w.eye = Cameras.transform_at(Vector3(0.0, 1.9, 1.5), Vector3(0.0, 0.0, 0.1))
	w.eye_fov = 42.0
	var top := PlayedTop.new(w, kind, game, "", 3, null)
	top.stand()
	_ok(top.shown.laid.size() == 1 and top.pieces.lives.size() == 1 and top.pages.pages.size() == 1 and top.throws.throws.size()
		== 2 and top.shown.held.size() == 1,
		"each event brings what it should: %s" % top.report())
	_ok(top.throws.homes.size() == (kind.row["throws"]["kept"] as Array).size() * 2, "each person keeps their own")
	var sched: Array = [{"a": {"opens": true}, "t0": 1.0}]
	for e: Dictionary in events:
		sched.append({"a": {"event": e["id"]}, "t0": float(e["id"]) * 10.0})
	top.schedule(sched)
	var cat := top.pieces.lives[0].node
	for t: float in [9.0, 21.0, 35.0, 81.0]:
		top.tick(t)
		_ok(top.shown.laid[0].node.visible == (t > 10.0) and cat.visible == (t > 20.0 and t < 80.5), "at %d s" % int(t))
	_ok(top.pages.pages[0].at == 40.0 and top.pages.pages[0].going == 60.0,
		"the throw seen calls the eye back, the one behind the screen does not")
	var end := top.film.opening_end()
	top.schedule([{"a": {"event": 4}, "t0": 2.0}])
	_ok(end == top.film.opening_end() and top.pages.pages[0].at == end, "events alone keep the opening, which holds the pages")
	top.schedule([{"a": {"other": true}, "t0": 0.0}, {"a": {"event": 4}, "t0": 2.0}])
	_ok(top.pages.pages[0].at == 2.0, "control: a show with no opening holds nothing")
	w.set_root.free()

extends "res://tests/unit_ok_case.gd"

## scene_look_unit - a set measured for an agent placing its things ([method SceneLook.measured], [SceneTools]), on boxes made
## here in the study's set and a scene of the unit's own. No renderer, no agent. It holds:
##
## - two boxes passing into each other are told as a pair with how far (control: the same two moved apart are not), and one
##   resting on another's top is not in it;
## - a thing in the stretch the study keeps clear, and one hanging off the desk's top, are each named (control: one standing on
##   the top beside the book is neither);
## - the thing asked about is measured against what is near it, and the report says every thing by its name and every number it
##   was given, with nothing left unfilled;
## - through the show's own eye a thing is told wholly in the frame, cut by its edge or out of it, with the stretch of the top
##   the frame takes in (control: an eye beside the desk sees none of it), and the report says each moment looked through and
##   one that could not be, with why (control: handed no eye, it says the camera is not known);
## - the scene's tools are listed with their words, `add` and `remove` only where the scene takes things (control: a scene that
##   takes none); a place for a thing the scene has not is refused by name while the others are placed; things asked for come
##   back by the names they will stand under, no more than a call may add; the designer is told `to` and never the moves it
##   stands for.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=scene_look_unit`)

var DESK := [{"name": "the desk", "y": 0.0, "thick": 0.04,
	"outline": PackedVector2Array([Vector2(-0.9, -0.6), Vector2(0.9, -0.6), Vector2(0.9, 0.6), Vector2(-0.9, 0.6)])},
	Resting.floor_at(-0.75)]

var _placed := {}
var _asked: Array = []
var _gone: Array = []


func _initialize() -> void:
	print("scene_look_unit")
	var makes := {"desk_thing": {"kept": "a cup", "asked": "a small cup"}, "desk_thing_2": {"kept": "a stone"},
		"desk_thing_3": {"kept": "a coaster"}, "desk_thing_4": {"kept": "a pen"}, "desk_thing_5": {"kept": "a frame"}}
	var boxes := {"desk_thing": AABB(Vector3(0.4, 0.0, -0.3), Vector3(0.1, 0.1, 0.1)),
		"desk_thing_2": AABB(Vector3(0.46, 0.0, -0.3), Vector3(0.1, 0.05, 0.1)),
		"desk_thing_3": AABB(Vector3(0.4, 0.1, -0.3), Vector3(0.08, 0.01, 0.08)),
		"desk_thing_4": AABB(Vector3(-0.1, 0.0, 0.0), Vector3(0.14, 0.01, 0.01)),
		"desk_thing_5": AABB(Vector3(0.85, 0.0, 0.2), Vector3(0.12, 0.15, 0.02))}
	var m := SceneLook.measured("study", boxes, DESK, makes, {"desk_thing_2": {"x": 6.0}}, "desk_thing")
	var into: Array = m["into"]
	_ok(into.size() == 1 and into[0]["a"] == "desk_thing" and into[0]["b"] == "desk_thing_2" and into[0]["by"] == "4.0",
		"two things passing into each other are told as a pair with how far, and one resting on another's top is not (%s)"
			% [into])
	var apart := boxes.duplicate()
	apart["desk_thing_2"] = AABB(Vector3(0.6, 0.0, -0.3), Vector3(0.1, 0.05, 0.1))
	_ok((SceneLook.measured("study", apart, DESK, makes, {}, "")["into"] as Array).is_empty(),
		"...control: moved apart, they are not")
	_ok(m["kept"] == "desk_thing_4" and m["off"] == "desk_thing_5",
		"a thing where the study keeps clear and one hanging off the desk are each named (kept: %s; off: %s)"
			% [m["kept"], m["off"]])
	var near: Array = m["near"]
	_ok(near.size() == 2 and bool(near[0]["into"]) and bool(near[1]["touching"]),
		"the thing asked about is measured against what is near it (%s)" % [near])
	var before := Rules.missing.size()
	var said := Rules.say("table/scene.report", m)
	_ok(said.contains("desk_thing_2 - a stone") and said.contains("THE ONE ASKED ABOUT")
		and said.contains("desk_thing and desk_thing_2: 4.0 cm")
		and said.contains("{\"x\":6.0}") and said.contains("the desk: its top at y 0.0") and not said.contains("{{")
		and Rules.missing.size() == before,
			"the report says every thing by its name and the numbers it was given, nothing unfilled")

	# THROUGH THE SHOW'S EYE: one a meter over the desk's middle looking straight down, the far side at the top of its frame
	var eye := {"name": "now", "moment": "1:05", "length": "9:00", "fov": 30.0, "aspect": 16.0 / 9.0,
		"xf": Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(0.0, 1.0, 0.0))}
	var seen := SceneLook.sight(eye, m["things"], m["surfaces"])
	var top: Dictionary = (seen["tops"] as Array)[0]
	var cut: Array = seen["cut"]
	var unseen: Array = seen["unseen"]
	_ok(String(seen["whole"]).contains("desk_thing_4") and not String(seen["whole"]).contains("desk_thing_5")
		and cut.any(func(c: Dictionary) -> bool: return c["name"] == "desk_thing" and String(c["edges"]).contains("right"))
		and unseen.size() == 1 and unseen[0]["name"] == "desk_thing_5" and unseen[0]["off"] == "right of the frame",
		"through the show's eye a thing is wholly in the frame, cut by its edge or out of it (whole: %s; cut: %s; unseen: %s)"
			% [seen["whole"], cut, unseen])
	_ok(top["x0"] == "-47.5" and top["x1"] == "47.5" and top["z0"] == "-27.0" and top["z1"] == "27.0",
		"...and the stretch of the desk in its frame is the frame cast onto the top (%s)" % [top])
	var away := eye.merged({"xf": Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(5.0, 1.0, 0.0))}, true)
	var none := SceneLook.sight(away, m["things"], m["surfaces"])
	_ok(bool(((none["tops"] as Array)[0] as Dictionary)["none"]) and (none["unseen"] as Array).size() == boxes.size(),
		"...control: an eye over the floor beside the desk sees none of its top and none of its things")
	var through := SceneLook.measured("study", boxes, DESK, makes, {}, "",
		[eye, {"name": "at", "moment": "3:00", "why": "playing"}])
	var told := Rules.say("table/scene.report", through)
	_ok(told.contains("THROUGH THE SHOW'S CAMERA AS THE VIDEO STANDS NOW, 1:05") and told.contains("NOT IN THE FRAME AT ALL")
		and told.contains("3:00 INTO THE VIDEO could not be looked through: the video is playing")
		and (through["eyes"] as Array).size() == 1 and not told.contains("{{") and Rules.missing.size() == before,
		"the report says what the camera frames at each moment, and a moment it could not look through with why")
	_ok(said.contains("THE SHOW'S CAMERA IS NOT KNOWN HERE") and not said.contains("THROUGH THE SHOW'S CAMERA"),
		"...control: handed no eye, the report says the camera is not known and names no frame")

	var tools := SceneTools.new()
	tools.scene = func() -> Dictionary: return _scene("a thing on the desk")
	var names: Array = tools.list_tools().map(func(t: Dictionary) -> String: return String(t["name"]))
	_ok(names == ["scene", "place", "add", "remove"] and tools.list_tools().all(func(t: Dictionary) -> bool:
		return not String(t["description"]).is_empty()) and Rules.missing.size() == before,
		"the scene's tools are listed with their words (%s)" % [names])
	var fixed := SceneTools.new()
	fixed.scene = func() -> Dictionary: return _scene("")
	_ok(fixed.list_tools().map(func(t: Dictionary) -> String: return String(t["name"])) == ["scene", "place"],
		"...control: a scene that takes no things offers neither `add` nor `remove`")
	var got: Dictionary = await tools._place({"places": {"desk_thing": {"to": [10, -20]}, "a_ghost": {"turn": 5}}})
	_ok(_placed.has("desk_thing") and not _placed.has("a_ghost") and String(got["text"]).contains("a_ghost")
		and String(got["text"]).contains("Placed: desk_thing"),
			"a place for a thing the scene has not is refused by name, the others placed")
	var many: Array = []
	for i in SceneTools.ADD_MOST + 3:
		many.append({"words": "thing %d" % i, "place": {"to": [i, 0]}})
	got = tools._add({"things": many})
	_ok(_asked.size() == SceneTools.ADD_MOST and String(got["text"]).contains("desk_thing_new_0: thing 0")
		and String(got["text"]).contains("Only the first %d" % SceneTools.ADD_MOST),
			"things asked for come back by name, no more than a call may add")
	got = tools._remove({"things": ["desk_thing_2"]})
	_ok(_gone == ["desk_thing_2"] and String(got["text"]).contains("Taken off: desk_thing_2"), "a thing is taken off by its name")
	var system := WriterChat.system_of(SceneTools.about(_scene("a thing on the desk"), "A note"), true, SceneTools.RULES)
	_ok(system.contains("\"to\": [x, z]") and system.contains("\"turn\"") and not system.contains("\"x\":")
		and not system.contains("{{")
		and Rules.missing.size() == before, "the designer is told `to`, never the moves it stands for")
	var text := SceneTools.listing(_scene(""))
	_ok(text.split("\n").size() == 2 and text.contains("\"designing\":\"a lamp\""),
		"the conversation's text is the scene a line a thing, what is being designed after")

	print("scene_look_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)


## A scene of the unit's own ([SceneTools]'s `scene`), taking [param takes] (""; nothing).
func _scene(takes: String) -> Dictionary:
	return {"place": "the study", "fields": SetPlaces.fields(), "takes": takes,
		"things": func() -> Array: return [{"name": "desk_thing", "what": "a cup", "asked": "", "now": {}}],
		"making": func() -> Array: return [{"name": "desk_thing_2", "words": "a lamp"}],
		"place_all": func(places: Dictionary) -> Dictionary:
			_placed.merge(places, true)
			return {"placed": places.keys(), "failed": []},
		"add": func(words: String, at: Dictionary) -> Dictionary:
			_asked.append([words, at])
			return {"name": "desk_thing_new_%d" % (_asked.size() - 1)},
		"remove": func(name: String) -> String:
			_gone.append(name)
			return ""}

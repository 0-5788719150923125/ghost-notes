extends SceneTree

## format_parts_check - a format made from its definition ([method Format.assemble], [FormatPart]): one [Format] with the parts
## the definition names, never a subclass. It holds:
##
## - the parts stand in the order named, each told its settings over its rows' defaults;
## - the format hands every part the show (mount, every frame, the end) and asks them the Director's questions: the first host a
##   part gives, the style each part vetoes in turn, the fade or the words owned where any part owns them;
## - a definition names a part by its key ([constant FormatPart.PARTS]; a test's own fixtures by [method
##   FormatPart.use_for_test]), and a part is found by its script ([method Format.part]);
## - controls, each reported and left out, never a silent default: a setting no row of its part has, a key no part has, a key
##   whose script is no part, a part named by its path instead of its key, and a file that is no definition;
## - a format made of nothing is the plain Format (Full frame); one whose definition still names a script is built from it;
## - A FORMAT MADE OF PARTS ALONE (tests/fixtures/formats/room.json: a world, a set, an environment - no script) stands its world,
##   stands its set in it on a worker, sees it with its eye and dresses its air; the control, the same definition without its set,
##   stands nothing for the eye to see.
## - THE READING FORMATS SEE THROUGH THEIR DEFINITION'S WORLD (Novel, Notebook, Pop-up book, Tablet: [WorldPart]): mounted, each
##   format's eye is its world part's, current, at the lens and nearest its definition names, and its stage is set as every 3D
##   world's ([constant WorldPart.STAGE]); the control, the comic, names no world part and has no such eye.
##
##   godot --headless --path . --script tests/formats/format_parts_check.gd

const DEF := "res://tests/fixtures/formats/probe.json"
const COUNTING := preload("res://tests/fixtures/formats/counting_part.gd")
const HOSTING := preload("res://tests/fixtures/formats/hosting_part.gd")

var _fails := 0


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	FormatPart.use_for_test("counting", "res://tests/fixtures/formats/counting_part.gd")
	FormatPart.use_for_test("hosting", "res://tests/fixtures/formats/hosting_part.gd")
	FormatPart.use_for_test("book", "res://src/formats/book.gd")
	var f := Format.assemble(Format.read_definition(DEF))
	var counting := f.part(COUNTING)
	var hosting := f.part(HOSTING)
	_ok(f.get_script() == Format and f.parts.size() == 2 and f.parts[0] == counting and f.parts[1] == hosting,
		"one Format with the two parts named, in order (%d parts)" % f.parts.size())
	_ok(counting.setting("tone") == "high" and counting.setting("count") == 3 and not counting.settings.has("nope"),
		"each part is told its settings over its rows' defaults: %s" % counting.settings)
	var stage := SubViewport.new()
	root.add_child(stage)
	f.mount(stage)
	f.advance(null, 0.1, 1.0)
	f.advance(null, 0.1, 1.0)
	_ok(counting.mounted and counting.advanced == 2 and hosting.advanced == 2 and f.get_parent() == stage,
		"every part is mounted and handed every frame")
	_ok(f.host_for(null) == hosting.host and f.style_for(1) == 8 and f.owns_bookend() and not f.owns_cast()
		and f.bind_captions(null) and not f.hold_outgoing(),
		"the Director's questions: the host a part gives, the style vetoed, the fade and the words owned where a part owns them")
	_ok(Format.told("setting", "counting.nope") and Format.told("part", "missing") and Format.told("part", "book")
		and Format.told("part", "res://tests/fixtures/formats/counting_part.gd"),
		"controls: a setting no row has, a key no part has, a key whose script is no part and a part named by its path are each reported and left out")
	_ok(Format.read_definition("res://tests/fixtures/formats/counting_part.gd").is_empty()
		and Format.told("definition", "res://tests/fixtures/formats/counting_part.gd"),
			"control: a file that is no definition is reported")
	f.release()
	_ok(counting.released, "the end of the session reaches every part")
	var full := Format.make("full")
	var book := Format.make("book")
	_ok(full.get_script() == Format and full.parts.is_empty() and book is BookFormat,
		"Full frame is the plain Format, made of nothing (its definition names no script); one whose definition names a script is built from it")
	full.free()
	book.free()
	f.queue_free()
	stage.queue_free()
	await _books()
	await _room()
	_print_end()


func _print_end() -> void:
	print("format_parts_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## The book base mounted: each one's eye its definition's world part's ([WorldPart]); the comic, the control, has none.
func _books() -> void:
	for k in ["book", "notebook", "popup", "tablet", "comic"]:
		var vp := SubViewport.new()
		vp.size = Vector2i(320, 180)
		vp.own_world_3d = true
		root.add_child(vp)
		var made := Format.make(k)
		made.mount(vp)
		await process_frame
		var w := Format.part_settings(k, "world")
		var cam := made.world_camera
		if k == "comic":
			_ok(w.is_empty() and made.part(WorldPart) == null and cam == null,
				"control: the comic names no world part and sees through no eye of one")
		else:
			_ok(cam != null and cam.current and cam == made.get("_cam") and is_equal_approx(cam.fov, float(w["fov"]))
				and is_equal_approx(cam.near, float(w["near"])) and made.get("_root3") == made.world_root,
				"%s sees through its definition's world: its eye current at lens %s and nearest %s"
					% [k, w.get("fov"), w.get("near")])
			_ok(vp.msaa_3d == WorldPart.STAGE["msaa_3d"] and vp.positional_shadow_atlas_size
				== WorldPart.STAGE["positional_shadow_atlas_size"],
				"%s's stage is set as every 3D world's" % k)
		made.release()
		vp.queue_free()
	await process_frame


## The room: a format made of parts alone, stood and seen; and the control without its set.
func _room() -> void:
	var def := Format.read_definition("res://tests/fixtures/formats/room.json")
	var got := await _stand(def)
	var seen := 0
	for k in got["rigs"]:
		if (got["cam"] as Camera3D).is_position_in_frustum((got["rigs"][k] as PropRig).node.global_position):
			seen += 1
	_ok(got["script"] == Format and got["root"] and got["cam"] != null and (got["cam"] as Camera3D).current
		and is_equal_approx((got["cam"] as Camera3D).fov, 40.0),
		"a format made of parts alone is the plain Format with its world stood: its root, and its eye current at the lens it names")
	_ok((got["rigs"] as Dictionary).has("keyboard") and (got["rigs"] as Dictionary).has("mug") and seen == 2 and got["lit"],
		"its set stood in its world by role, both things in its eye's view, its light standing (%d seen)" % seen)
	_ok(got["air"], "its air is dressed by its environment part, laid out for the world's eye")
	var bare := def.duplicate(true)
	bare["parts"] = (bare["parts"] as Array).filter(func(p: Dictionary) -> bool: return String(p["part"]) != "set")
	var none := await _stand(bare)
	_ok((none["rigs"] as Dictionary).is_empty() and none["root"], "control: without its set, the world stands with nothing in it")
	(got["vp"] as Node).queue_free()
	(none["vp"] as Node).queue_free()


## Definition [param def] made, mounted in a viewport of its own and run until its set has stood (or a few seconds): what stood.
func _stand(def: Dictionary) -> Dictionary:
	var room := Format.assemble(def)
	room.key = "room"
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	vp.own_world_3d = true
	root.add_child(vp)
	room.mount(vp)
	for i in 300:
		room.advance(null, 1.0 / 60.0, 1.0)
		if not room.world_set.is_empty():
			break
		await process_frame
	room.advance(null, 1.0 / 60.0, 1.0)
	var lit := room.world_set.has("root") \
		and not (room.world_set["root"] as Node).find_children("*", "Light3D", true, false).is_empty()
	var env := room.part(EnvironmentPart) as EnvironmentPart
	return {"script": room.get_script(), "root": room.world_root != null and room.world_root.is_inside_tree(),
		"cam": room.world_camera,
		"rigs": room.world_rigs, "lit": lit, "vp": vp,
		"air": env != null and env.rig() != null and room.world_camera != null
			and env.rig().camera.is_equal_approx(room.world_camera.transform)}

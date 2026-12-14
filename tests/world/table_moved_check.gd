extends "res://tests/probe_case.gd"

## A table's things moved on the Props card ([constant SetPlaces.FACET], [method SetPlaces.of_pay]), on a fixture of its own:
##
##   - handed live (the document's `table.moved`, as [method EpisodesCard.set_moved] publishes it), a moved thing is shown
##     there at once by as far as its place says - the same node, the table not built again - and a candle's flame and light go
##     with it; its record follows (its box) and so does what the cards go round, and a thing not moved stays where it stood
##     (the control);
##   - moved onto where a card lies, it stands there and the spread steps aside from it ([method LaidFlat.stepped_clear]),
##     live and built (the control: as planned, a card meets it), and goes back once it is moved off;
##   - the moment the acts are placed against ([method Format.now]) is the episode's clock, which a scrub keeps going, never the
##     reading's own (the control: that one is elsewhere);
##   - built with its places, the table stands each moved thing there, rested on the top (the control: built without, it stands
##     where the set dresser wrote it).
##
##   tests/run_boot_probe.sh tests/world/table_moved_check.gd 200
##
## A boot probe (the format reaches the Director); no GPU needed - placement is geometry.

const DIR := "user://table_moved_check"
const MATERIALS := {"wood": {"kind": "wood", "color": "#6a4a2a"}, "wax": {"kind": "wax", "color": "#e8dcc0"}}
const MOVED := {"a box": {"x": 10.0, "z": 6.0}, "a pillar": {"x": -8.0}}

var format: EpisodeSetPart
var subs: Subtitles
var _script := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_fixture()
	var stage := SubViewport.new()
	stage.size = Vector2i(640, 360)
	stage.own_world_3d = true
	add_child(stage)
	Director.detach()
	format = EpisodeSetPart.made("table")
	format.format.mount(stage)
	Director.attach(stage, format.format)
	Director.hold(true)
	subs = preload("res://src/show/subtitles.gd").new()
	add_child(subs)
	format.format.bind_captions(subs)
	_script = MarkedScript.of("table").compose([{"kind": "shuffle", "card": 0, "text": "Shuffle the deck."},
		{"kind": "draw", "card": 1, "text": "One."}, {"kind": "spread", "card": 0, "text": "Done."}])

	# the control: built with nothing moved, each stands where it is written
	_build({})
	var box0 := _entry("a box")
	var block0 := _entry("a block")
	var pillar0 := _entry("a pillar")
	_ok(not box0.is_empty() and not block0.is_empty() and not pillar0.is_empty() and not (pillar0["lights"] as Array).is_empty(),
		"the fixture stands its box, block and lit pillar")
	if box0.is_empty() or block0.is_empty() or pillar0.is_empty() or (pillar0["lights"] as Array).is_empty():
		get_tree().quit(1)
		return
	var box_node: Node3D = box0["node"]
	var at0 := box_node.position
	var block_at0 := (block0["node"] as Node3D).position
	var light0: Dictionary = format._lights[int((pillar0["lights"] as Array)[0])]
	var flame0: Vector3 = ((light0["flames"] as Array)[0] as Dictionary)["base"]
	var light_base0: Vector3 = light0["light_base"]
	var box_mid0 := (box0["box"] as AABB).get_center()
	var box0_rect: Rect2 = box0["rect"]
	var stood_at0 := _stands_at(Vector2(at0.x, at0.z))

	# live: shown moved at once, the table left standing
	LiveDocument.publish(subs, "table", {"moved": MOVED}, true)
	format._ensure_doc()
	var box1 := _entry("a box")
	_ok(box1.get("node") == box_node and not format.format.building(), "moved live, the table is not built again: the same node")
	_ok(box_node.position.is_equal_approx(at0 + Vector3(0.10, 0.0, 0.06)),
		"the box is shown as far as its place says (%s from %s)" % [str(box_node.position), str(at0)])
	_ok((box1["box"] as AABB).get_center().is_equal_approx(box_mid0 + Vector3(0.10, 0.0, 0.06)),
		"and its record follows it")
	_ok((block0["node"] as Node3D).position.is_equal_approx(block_at0), "the control: the block, not moved, stays")
	_ok(_stands_at(Vector2(at0.x + 0.10, at0.z + 0.06)) and not _stands_at(Vector2(at0.x, at0.z)) and stood_at0,
		"what the cards go round follows it: its new spot is in it, its old one not (control: before, the old one was)")
	var light1: Dictionary = format._lights[int((pillar0["lights"] as Array)[0])]
	var flame1: Vector3 = ((light1["flames"] as Array)[0] as Dictionary)["base"]
	_ok(flame1.is_equal_approx(flame0 + Vector3(-0.08, 0.0, 0.0))
		and (light1["light_base"] as Vector3).is_equal_approx(light_base0 + Vector3(-0.08, 0.0, 0.0)),
		"the pillar's flame and its light go with it (%s from %s)" % [str(flame1), str(flame0)])
	_ok(box_node.visible and (box1["rect"] as Rect2).size.x > 0.0, "and it is still shown (rect %s, was %s)"
		% [str(box1["rect"]), str(box0_rect)])
	# ...moved out of the frame the table is dressed for, it is still shown: a hand put it where a person looks at it
	LiveDocument.publish(subs, "table", {"moved": {"a box": {"x": 0.0, "z": 60.0, "stays": true}}}, true)
	format._ensure_doc()
	var far: Rect2 = _entry("a box")["rect"]
	_ok(ShotReach.shown(far) < ShotReach.OUT and box_node.visible,
		"moved out of the dressed frame (%.2f of it in), it is still shown" % ShotReach.shown(far))
	var kept_moved := format._moved_shown
	format._moved_shown = {}
	format.hide_idle(format._idle_spec)
	_ok(not box_node.visible, "the control: not moved by a hand, the same thing there is hidden as nobody's")
	format._moved_shown = kept_moved
	format.hide_idle(format._idle_spec)
	# ...and put back, its record is as it stood
	LiveDocument.publish(subs, "table", {"moved": {}}, true)
	format._ensure_doc()
	var box_back := _entry("a box")
	_ok(box_node.position.is_equal_approx(at0) and (box_back["rect"] as Rect2).is_equal_approx(box0_rect),
		"put back, it stands where it stood, its rect as it was (%s, was %s)" % [str(box_back["rect"]), str(box0_rect)])
	# ...and moved onto where a card lies, it stands there and the cards go round it - back once it goes
	var planned: Array = format._plan.dealt.places
	var slot: Vector3 = (planned[0] as Dictionary)["pos"]
	var onto := {"a box": {"x": (slot.x - at0.x) * 100.0, "z": (slot.z - at0.z) * 100.0}}
	LiveDocument.publish(subs, "table", {"moved": onto}, true)
	format._ensure_doc()
	var on: PackedVector2Array = _entry("a box")["outline"]
	_ok(Vector2(box_node.position.x, box_node.position.z).is_equal_approx(Vector2(slot.x, slot.z))
		and _cards_meet(planned, on) and not _cards_meet(format._plan.dealt.places, on)
		and LaidFlat.of("table").troubles(format._plan.dealt.places, NamedPlaces.of("table").seated(format._plan.seed_value),
			format._plan.dealt.keep).is_empty(),
		"moved onto a card's place, it stands there and the spread steps aside (the control: as planned, a card meets it)")
	_build(onto)
	_ok(not _cards_meet(format._plan.dealt.places, _entry("a box")["outline"]), "and built there, the cards lie round it too")
	planned = format._plan.dealt.places
	LiveDocument.publish(subs, "table", {"moved": MOVED}, true)
	format._ensure_doc()
	_ok(not is_same(format._plan.dealt.places, planned)
		and not _cards_meet(format._plan.dealt.places, _entry("a box")["outline"]),
		"moved off again, the cards go back to where they were planned")

	# the moment its acts are placed against is the episode's clock, which a scrub keeps going - never the reading's, which
	# starts again at 0 (weighed against it, the spine took every word as a minute ahead and never planned again)
	var show_t := format.format.feed.show_time() if format.format.feed != null else 0.0
	format._now = show_t + 257.5
	_ok(is_equal_approx(format.format.now(), show_t + 257.5) and not is_equal_approx(format.format.now(), show_t),
		"the format's now is the episode's clock (the control: the reading's own is elsewhere, %.1f against %.1f)"
		% [show_t, format.format.now()])

	# built with its places, it stands there
	_build(MOVED)
	var box2 := _entry("a box")
	_ok(box2.get("node") != box_node and is_instance_valid(box2.get("node")), "built again, a new table")
	var at2 := (box2["node"] as Node3D).position
	_ok(Vector2(at2.x, at2.z).is_equal_approx(Vector2(at0.x + 0.10, at0.z + 0.06)) and absf(at2.y - at0.y) < 0.002,
		"built with its place, the box stands there, rested on the top (%s; written %s)" % [str(at2), str(at0)])
	_ok(not format._acts_moved(), "and what it shows is what it was built with")

	Files.remove_tree(DIR)
	get_tree().quit(0 if _fails == 0 else 1)


## Whether any card of [param slots] lies on outline [param o].
func _cards_meet(slots: Array, o: PackedVector2Array) -> bool:
	for sl: Variant in slots:
		var r := FlatLay.foot((sl as Dictionary)["pos"], float((sl as Dictionary)["yaw"]), Dealt.foot_of("cards"))
		if Geo.within(o, Geo.of_rect(r), 0.0):
			return true
	return false


## Whether point [param p] (the table's space, x by z) is in anything the cards go round ([member LayoutPlacer.standing]).
func _stands_at(p: Vector2) -> bool:
	for poly: Variant in format.placer.standing:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false


## The record of what stood named [param name], {} where nothing did.
func _entry(name: String) -> Dictionary:
	for e: Dictionary in format.placer.on_table:
		if String(e.get("name", "")) == name:
			return e
	return {}


## The table built afresh, its things moved by [param moved].
func _build(moved: Dictionary) -> void:
	var cards: Array = []
	for i in 2:
		cards.append({"key": "c%d" % i, "name": "Card %d" % i, "numeral": str(i), "reversed": false,
			"jumper": false, "position": {}, "booklet": {}, "art": ""})
	var doc := {"show": "moved-check", "seed": 3, "dir": DIR, "images": {"surface": DIR.path_join("surface.png")},
		"plan": {"look": {"candles": 1}}, "cards": cards, "moved": moved}
	subs.document = {"source": _script, "title": "Moved Check", "table": doc}
	format._key = ""
	format._ensure_doc()


func _fixture() -> void:
	Files.remove_tree(DIR)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var surf := Image.create(256, 160, false, Image.FORMAT_RGB8)
	surf.fill(Color(0.3, 0.12, 0.14))
	surf.save_png(DIR.path_join("surface.png"))
	var table := {"materials": MATERIALS, "things": [
		{"name": "a box", "at": [36.0, -24.0], "parts": [{"shape": "box", "size": [6, 4, 6], "material": "wood"}]},
		{"name": "a block", "at": [-44.0, -14.0], "parts": [{"shape": "box", "size": [6, 5, 6], "material": "wood"}]},
		{"name": "a pillar", "at": [-30.0, -28.0],
			"parts": [{"shape": "lathe", "profile": [[0, 0], [2.2, 0], [2.2, 7], [0, 7]], "material": "wax", "wick": true}]}]}
	var f := FileAccess.open(DIR.path_join("table.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(table))
	f.close()

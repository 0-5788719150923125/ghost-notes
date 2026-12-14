extends "res://tests/unit_ok_case.gd"

## hands_set_unit - the hands' engine ([HandLayer] and its layers, [HandsWork], [HandsPart]) on a set nothing like the studio: a
## mason's bench with a smooth leather ball, a slab that sways nothing, a pair of tiles and two tools brought by two verbs (a
## rasp that scratches, a broom that brushes), measured with no make standing.
##
## - What a verb is done with is the set's row: the rasp is brought, swept over the slab and taken back, heard as its verb, on
##   what the slab is made of, by what the rasp's row says it is made of (CONTROL: with no `tools` row the same act is a bare
##   hand's - nothing is brought, and it is heard by the verb's own nail).
## - Two tools are kept apart: each act holds its own role, each read by its own verb, both clear of the same ball.
## - A tool sweeps a ball or a body and nothing else: on a pair the verb is laid by the pair's own layer.
## - Nothing sways where the set says nothing does, and a ball with no fur is heard under a tool.
## - What a tap sways stays where a hand has just moved it, swaying there, until its set stands again (CONTROL: not moved, it
##   sways where it stood).
## - The pair is struck and heard as its own material, coming and going in both hands.
## - A reader is told the set's own words for a verb and a side (CONTROL: with none, the engine's, which name no set's thing).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=hands_set_unit`)

const EYE := Vector3(0.0, 1.4, 0.6)
const LOOK := Vector3(0.0, 0.9, -0.2)


func _init() -> void:
	var geo := HandsPart.measure({}, {}, _spec())

	print("-- a tool the set brings for a verb")
	var act := {"verb": "scratch", "thing": "slab", "seed": 5, "secs": 9.0, "hand": "left", "side": "left"}
	var m := HandsWork.made(act, geo)
	var c: Dictionary = ((m["sound"] as Dictionary)["contacts"] as Array)[0]
	_ok((m["tracks"] as Dictionary).keys() == ["rasp"] and c["kind"] == "scratch" and c["on"] == "glass" and c["by"] == "metal",
		"the rasp is brought and heard as a scratch of metal on the slab (%s by %s on %s)" % [c["kind"], c["by"], c["on"]])
	var mid := Work.track_at((m["tracks"] as Dictionary)["rasp"], 4.5)
	var tip := mid * HandLayer.tip_at(geo, "scratch")
	var slab: Vector3 = geo["slab_top"]
	_ok(tip.distance_to(slab) < 0.06, "its working end is on the slab (%.1f cm from the middle of its strokes)"
		% (tip.distance_to(slab) * 100.0))
	var rest: Transform3D = (geo["rests"] as Dictionary)["rasp"]
	_ok(Work.track_at((m["tracks"] as Dictionary)["rasp"], 0.0).origin.distance_to(rest.origin) < 0.001
		and Work.track_at((m["tracks"] as Dictionary)["rasp"], 9.0).origin.distance_to(rest.origin) < 0.01,
		"it comes from where it rests and goes back there")
	var bare := geo.duplicate(true)
	(bare["hands"] as Dictionary)["tools"] = {}
	var by_hand := HandsWork.made(act, bare)
	var hc: Dictionary = ((by_hand["sound"] as Dictionary)["contacts"] as Array)[0]
	_ok((by_hand["tracks"] as Dictionary).is_empty() and hc["by"] == "nail",
		"CONTROL: with no tool the same act is a bare nail's")
	_ok((m["shake"] as Dictionary).is_empty() and (by_hand["shake"] as Dictionary).is_empty(), "the slab sways nothing")

	print("-- what sways, moved by a hand")
	var body := BodySurface.new()
	var rig := PropRig.new({})
	rig.node = Node3D.new()
	rig.node.position = Vector3(0.2, 1.0, -0.6)
	var stood := {"rigs": {"post": rig}}
	var sways := {"post": {"shakes": "post", "roll": 0.4}}
	body.sway(stood, sways, {"post": 0.1})
	var there := rig.node.transform
	var by := Transform3D(Basis(), Vector3(0.12, 0.0, 0.0))
	rig.node.set_meta(SetPart.NUDGED, by)
	body.sway(stood, sways, {"post": 0.1})
	_ok(rig.node.transform.is_equal_approx(by * there) and there.origin.is_equal_approx(Vector3(0.2, 1.0, -0.6))
		and not there.basis.is_equal_approx(Basis()),
		"it sways where a hand put it, %s (CONTROL: where it stood, %s)" % [rig.node.position, there.origin])
	rig.node.free()

	print("-- two tools, each its own")
	var broom := {"verb": "brush", "thing": "ball", "seed": 6, "secs": 9.0, "hand": "right", "side": "right"}
	var b := HandsWork.made(broom, geo)
	var kept := HandsWork.kept_of(geo)
	_ok(kept.has("rasp") and kept.has("broom") and kept.has("tiles"), "the set keeps the rasp, the broom and the tiles clear")
	var work := HandsWork.new()
	var t0 := PackedFloat32Array([0.0, 0.0])
	var t1 := PackedFloat32Array([9.0, 9.0])
	var acts: Array = []
	for a: Dictionary in [act, broom]:
		var whole := a.duplicate()
		whole["timed"] = true
		acts.append(whole)
	work.took([m, b], t0, t1, acts, {}, [], {"rigs": {}, "geo": geo})
	_ok(work.holding_act("rasp", 4.0) == 0 and work.holding_act("broom", 4.0) == 1 and work.holding_act("rasp", 12.0) == -1,
		"each is held by its own act, and by none once it is back")
	_ok(not HandLayer.tip_at(geo, "scratch").is_equal_approx(HandLayer.tip_at(geo, "brush"))
		and HandLayer.verb_of_tool(geo, "broom") == "brush", "each is as long as its own row says")
	var bc: Dictionary = ((b["sound"] as Dictionary)["contacts"] as Array)[0]
	var most := 0.0
	for f in ((bc["lanes"] as Dictionary)["force"] as PackedFloat32Array):
		most = maxf(most, f)
	_ok(bc["kind"] == "brush" and bc["on"] == "plastic" and most > 0.2,
		"a ball with no fur is heard under the broom (%.2f N at most)" % most)

	print("-- the pair")
	var pair := HandsWork.made({"verb": "scratch", "thing": "tiles", "seed": 7, "secs": 10.0}, geo)
	_ok(not (pair["tracks"] as Dictionary).has("rasp") and (pair["tracks"] as Dictionary).has("tile_a"),
		"a tool sweeps no pair: the top tile is brought up and scratched by hand")
	var knock := HandsWork.made({"verb": "knock", "thing": "", "seed": 8, "secs": 10.0}, geo)
	var hits: Array = (knock["sound"] as Dictionary)["hits"]
	_ok(knock["thing"] == "tiles" and not hits.is_empty() and hits.all(func(h: Dictionary) -> bool:
		return h["on"] == "glass" and h["by"] == "glass"), "the tiles are struck and heard as what they are made of")
	_ok(float(knock["come"]) == HandLayer.PAIR_COME and float(m["come"]) == HandLayer.COME,
		"a pair comes in two hands, a tool in one")

	print("-- what a reader is told")
	var hands: Dictionary = geo["hands"]
	var told := VerbLaws.vocabulary(hands)
	_ok(told.contains("The rasp drawn over stone.") and told.contains("Sides round the anvil:"), "the set's own words are told")
	var plain := hands.duplicate(true)
	plain.erase("says")
	(plain["listener"] as Dictionary).erase("called")
	var own := VerbLaws.vocabulary(plain)
	_ok(not own.contains("The rasp drawn over stone.") and own.contains("Sides round the listener:"),
		"CONTROL: with none, the engine's own are")
	for word: String in ["windscreen", "camera", "microphone", "wooden"]:
		_ok(not _verbs_of(own).contains(word), "the engine's verbs name no %s" % word)
	quit(1 if _fails > 0 else 0)


## The verbs' and sides' lines of [param told], the things' own left out.
func _verbs_of(told: String) -> String:
	return told.get_slice("Things:", 0) + told.get_slice("Sides round", 1).get_slice("Paces:", 0).split("\n")[1]


## What the bench's hands are measured by ([method HandsPart.spec_of]'s shape).
func _spec() -> Dictionary:
	return {"eye": EYE, "look": LOOK, "sights": {},
		"things": [{"key": "anvil", "at": [0.0, 0.9, -0.1]}, {"key": "bench", "at": [0.0, 0.8, -0.3]},
			{"key": "rasp", "lies": [[-0.5, 0.7, 0.0], [0.0, 0.0, 90.0]]},
				{"key": "broom", "lies": [[0.6, 0.7, 0.0], [0.0, 0.0, 90.0]]},
			{"key": "tile_b", "lies": [[0.3, 0.7, 0.2], [0.0, 0.0, 0.0]]},
				{"key": "tile_a", "lies": [[0.3, 0.72, 0.2], [0.0, 0.0, 0.0]]}],
		"hands": {
			"listener": {"of": "anvil", "point": "horn", "else": [0.0, 0.2, 0.0], "called": "the anvil"},
			"things": {
				"ball": {"kind": "ball", "label": "The ball", "blurb": "a leather ball", "material": "plastic", "rig": "ball",
					"radius": 0.12, "fur": 0.0, "also": []},
				"slab": {"kind": "body", "label": "The slab", "blurb": "a stone slab", "material": "glass", "at": "slab_top",
					"of": "bench", "normal": "y", "along": "x", "missing": [0.0, 0.1, 0.0], "also": []},
				"tiles": {"kind": "pair", "label": "The tiles", "blurb": "two tiles", "material": "glass",
					"body": {"shape": "bar", "material": "glass"}, "holds": ["tile_a", "tile_b"],
					"box": [-0.05, 0.0, -0.05, 0.1, 0.01, 0.1], "both": true, "also": []}},
			"takes": {"scratch": ["slab", "tiles"], "brush": ["ball", "slab"], "knock": ["tiles"]},
			"tools": {"scratch": "rasp", "brush": "broom"},
			"tool_tips": {"scratch": {"point": "tip", "length": 0.25, "material": "metal"},
				"brush": {"point": "tip", "length": 0.4}},
			"says": {"scratch": "The rasp drawn over stone."}}}

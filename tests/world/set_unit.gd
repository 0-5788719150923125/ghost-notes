extends "res://tests/unit_ok_case.gd"

## set_unit - a set stood from plain data ([SetPart]), with no format mounted:
##
## - a thing stands at the point it is written at, and one written at another's anchor (`mug.foot`) stands there;
## - a copy is a thing of its own, lying where its `lies` says (control: the first stands where it is written);
## - a note's place moves its own thing alone, to a clear spot it holds as it stood (written in the air, there in the air): what
##   stands at its anchor stays where the set stood it (control: with no place, the thing is where its set wrote it);
## - a place is made safe: each field kept in its range, one at its default left out, a field no row has dropped (control: what is
##   no place is none);
## - the things of many stand in a row from the first, on alternate sides, and a row with a fold turns toward the viewer past it:
##   round three sides of what lies at its middle (control: with no fold it runs straight on).
## - a generated set handed another place for a thing shows it there at once, while the set stood again with it is still to come -
##   whichever says it, the note's places or the generator's own inputs - as far as it was moved (control: a thing nobody moved
##   stands where it stood).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=set_unit`)


func _init() -> void:
	var spec := {"things": [
		{"key": "mug", "salt": "unit mug", "at": [0.2, 0.75, -0.6]},
		{"key": "pencil", "salt": "unit pencil", "at": {"of": "mug", "point": "foot"}},
		{"key": "eraser", "salt": "unit eraser", "at": [-0.3, 0.75, -0.5],
			"copies": [{"key": "eraser 2", "lies": [[0.4, 0.0, 0.1], [0.0, 90.0, 0.0]]}]},
	]}
	var bare := SetPart.stand(spec, 7)
	var rigs: Dictionary = bare["rigs"]
	var mug: Node3D = (rigs["mug"] as PropRig).node
	var foot: Vector3 = (bare["anchors"]["mug"] as Dictionary)["foot"]
	_ok(mug.position.is_equal_approx(Vector3(0.2, 0.75, -0.6))
		and (rigs["pencil"] as PropRig).node.position.is_equal_approx(foot),
		"a thing stands at its point, and one written at another's anchor stands at that anchor")
	var copy: Node3D = (rigs["eraser 2"] as PropRig).node
	_ok(copy.position.is_equal_approx(Vector3(0.4, 0.0, 0.1)) and absf(rad_to_deg(copy.rotation.y) - 90.0) < 0.01
		and (rigs["eraser"] as PropRig).node.position.is_equal_approx(Vector3(-0.3, 0.75, -0.5)),
		"a copy lies where its own `lies` says; the first stands where it is written")
	var moved := SetPart.stand(spec, 7, {}, {"mug": {"z": 10.0, "turn": 30.0}})
	var m2: Node3D = (moved["rigs"]["mug"] as PropRig).node
	_ok(m2.position.is_equal_approx(Vector3(0.2, 0.75, -0.5)) and absf(rad_to_deg(m2.rotation.y) - 30.0) < 0.01
		and (moved["rigs"]["pencil"] as PropRig).node.position.is_equal_approx(foot),
		"a place moves its own thing alone: the pencil at the mug's foot stays where the set stood it")
	_ok(SetPlaces.place_of({"x": 99999.0, "turn": 0.0, "scale": 9.0, "nope": 1}) == {"x": 20000.0, "scale": 4.0}
		and SetPlaces.place_of("not a place").is_empty() and SetPlaces.place_of({}).is_empty(),
		"a place is made safe: in range, defaults and unknown fields left out (control: no place is none)")
	var at := [0.0, 0.0, -0.17]
	_ok(SetPart.many_at(at, 0, 0.12, 0.24) == [0.0, 0.0, -0.17] and SetPart.many_at(at, 1, 0.12, 0.24)[0] > 0.11
		and SetPart.many_at(at, 2, 0.12, 0.24)[0] < -0.11 and is_equal_approx(SetPart.many_at(at, 4, 0.12, 0.24)[0], -0.24),
		"the things of many stand in a row from the first, on alternate sides")
	var turned: Array = SetPart.many_at(at, 7, 0.12, 0.24)
	var straight: Array = SetPart.many_at(at, 7, 0.12, 0.0)
	_ok(is_equal_approx(turned[0], 0.24) and is_equal_approx(turned[2], -0.17 + 0.24) and is_equal_approx(straight[0], 0.48)
		and is_equal_approx(straight[2], -0.17), "past its fold a row turns toward the viewer (control: with none it runs on)")
	(bare["root"] as Node).free()
	(moved["root"] as Node).free()
	_shown_at_once()
	print("set_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


const COUNTER := "res://tests/fixtures/sets/counter.json"


## A generated set standing, its worker busy with another: what moves shows before it is stood again.
func _shown_at_once() -> void:
	var sp := SetPart.new()
	sp.settings = {"generator": "dressed_top", "generated": {}, "seed": 1, "floor": 0.0, "makes": {}, "places": {},
		"things": [{"key": "eraser", "salt": "unit eraser", "at": [0.3, 0.0, 0.3]}]}
	var picks := {"things": ["ruler", "mug"], "mood": "daylight", "places": {"mug": [0.4, 0.2]}}
	var inputs := {"look": DressedTop.of(COUNTER, 5, picks), "seed": 5}
	sp.stood = SetPart.stand(sp.settings, 1, {}, {}, inputs)
	sp._asked = [{}, {}, inputs]
	sp._task = 0               # (a set being stood: what is asked now waits for it)
	var at := func(name: String) -> Vector3: return ((sp.stood["rigs"] as Dictionary)[name] as PropRig).node.position
	var eraser: Vector3 = at.call("eraser")
	var mug: Vector3 = at.call("mug")
	var ruler: Vector3 = at.call("ruler")
	sp.generate(inputs, {"eraser": {"x": 12.0}})
	var by_note: Vector3 = at.call("eraser") - eraser
	var moved := picks.merged({"places": {"mug": [0.5, 0.2]}}, true)
	sp.generate({"look": DressedTop.of(COUNTER, 5, moved), "seed": 5})
	var by_look: Vector3 = at.call("mug") - mug
	_ok(by_note.is_equal_approx(Vector3(0.12, 0.0, 0.0)) and by_look.is_equal_approx(Vector3(0.1, 0.0, 0.0))
		and (at.call("ruler") as Vector3) == ruler,
		"a generated set shows what moved at once, by the note's places %s or its own inputs %s (control: the ruler stays)"
			% [by_note, by_look])
	sp._task = -1
	(sp.stood["root"] as Node).free()
	sp.free()

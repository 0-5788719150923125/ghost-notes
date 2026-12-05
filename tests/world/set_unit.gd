extends "res://tests/unit_case.gd"

## set_unit - a set stood from plain data ([SetPart]), with no format mounted:
##
## - a thing stands at the point it is written at, and one written at another's anchor (`mug.foot`) stands there;
## - a copy is a thing of its own, lying where its `lies` says (control: the first stands where it is written);
## - a note's place moves its own thing alone, to a clear spot it holds as it stood (written in the air, there in the air): what
##   stands at its anchor stays where the set stood it (control: with no place, the thing is where its set wrote it);
## - a place is made safe: each field kept in its range, one at its default left out, a field no row has dropped (control: what is
##   no place is none).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=set_unit`)

var _fails := 0


func _init() -> void:
	var spec := {"things": [
		{"key": "mug", "salt": "unit mug", "at": [0.2, 0.75, -0.6]},
		{"key": "pencil", "salt": "unit pencil", "at": "mug.foot"},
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
	_ok(SetPlaces.place_of({"x": 999.0, "turn": 0.0, "scale": 9.0, "nope": 1}) == {"x": 150.0, "scale": 4.0}
		and SetPlaces.place_of("not a place").is_empty() and SetPlaces.place_of({}).is_empty(),
		"a place is made safe: in range, defaults and unknown fields left out (control: no place is none)")
	(bare["root"] as Node).free()
	(moved["root"] as Node).free()
	print("set_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1

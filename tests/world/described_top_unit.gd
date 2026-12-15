extends "res://tests/unit_ok_case.gd"

## described_top_unit - a desk of properties on any top ([DescribedTop]): two tops of other sizes by one row.
##
## - It is as wide and deep as its top, its face where the top says, its base on the floor.
## - A pad set is laid where its row says (CONTROL: a row with no place for one, or a desk with none, has none).
## - Its line says what holds it up, and its pad only where it has one.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=described_top_unit`)

const TOPS := [{"w": 1.1, "far": -0.3, "near": 0.25, "y": 0.7}, {"w": 2.6, "far": -0.6, "near": 0.4, "y": 0.95}]


func _init() -> void:
	var row := DescribedTop.row_of({"pad": {"rect": [-0.2, -0.1, 0.4, 0.3], "turn": 4.0}})
	var bare := DescribedTop.row_of({})
	var padded := DescribedTop.fields(row)["pad"] as Dictionary
	var pads: Array = (padded["options"] as Array).filter(func(k: String) -> bool: return k != "none")
	var v := DescribedTop.values(row, {"pad": String(pads[0])})
	var none := DescribedTop.values(row, {"pad": "none"})
	for top: Dictionary in TOPS:
		var made := DescribedTop.build(row, top, v, 3)
		var box := StoodOn.new(top, null, Vector3.ZERO).bounds(made)
		_ok(absf(box.size.x - float(top["w"])) < 0.03 and absf(box.position.z - float(top["far"])) < 0.03
			and absf(box.end.y - float(top["y"])) < 0.012 and absf(box.position.y) < 0.005, "a desk %.1f m wide is its top's (%s)"
				% [float(top["w"]), box])
		var with := _meshes(made)
		var off := DescribedTop.build(row, top, none, 3)
		var no_place := DescribedTop.build(bare, top, v, 3)
		_ok(with > _meshes(off) and _meshes(off) == _meshes(no_place),
			"its pad is laid (CONTROL: with none, or no place for one, it has none)")
		for n: Node3D in [made, off, no_place]:
			n.free()
	_ok(DescribedTop.line_of(row, v).length() > DescribedTop.line_of(row, none).length(),
		"its line says its pad only where it has one")
	print("described_top_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _meshes(n: Node3D) -> int:
	return n.find_children("*", "MeshInstance3D", true, false).size()

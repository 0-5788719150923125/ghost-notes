extends "res://tests/unit_ok_case.gd"

## fed_paper_unit - a folded sheet fed out of a slot ([FedPaper]): the printer's make at the end of another top, its paper a
## narrower one (tests/fixtures/layouts/bench.json).
##
## - It starts somewhere along a fold, and comes out by as much as it is fed, its strip another shape (CONTROL: fed no more, the
##   same).
## - Its heap is on the floor past the top's end, and the air it hangs through is told to the top.
## - Its printed side wears what it is handed, its back stays plain.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=fed_paper_unit`)


func _init() -> void:
	var row := (Layout.recipe("res://tests/fixtures/layouts/bench.json")["paper"] as Dictionary).duplicate(true)
	row["from"] = {"thing": "printer", "point": "slot"}
	var root := Node3D.new()
	var on := StoodOn.new({"w": 1.2, "far": -0.4, "near": 0.4, "y": 0.8}, root, Vector3(0, 1.3, 0.9))
	var rig := PropRig.new(PropMakes.made("printer", {}, 1))
	rig.node.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-0.35, 0.8, 0.0))
	root.add_child(rig.node)
	on.stand("printer", rig.node)
	var were := (on.parts["printer"] as Array).size()
	var p := FedPaper.new(row, on, "printer", rig, root, 4, 3.0)
	var first := p.strip.mesh.get_faces()
	_ok(is_equal_approx(p.feed(0.0), p.from) and p.strip.mesh.get_faces() == first
		and is_equal_approx(p.feed(0.11), snappedf(p.from + 0.11, 0.0002))
		and p.strip.mesh.get_faces() != first, "it comes out by what it is fed (CONTROL: fed no more, the same strip)")
	var heap := on.bounds(p.heap)
	_ok(heap.position.y < 0.05 and heap.end.x < -0.6 and (on.parts["printer"] as Array).size() > were and p.fills.size() > 1,
		"its heap is on the floor past the top's end, and the air it hangs through is told")
	var mat := StandardMaterial3D.new()
	p.wear(mat)
	p.feed(0.2)
	_ok(p.strip.mesh.surface_get_material(0) == mat and p.strip.mesh.surface_get_material(1) != mat,
		"its printed side wears its picture")
	root.free()
	print("fed_paper_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)

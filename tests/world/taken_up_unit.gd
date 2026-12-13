extends "res://tests/unit_ok_case.gd"

## taken_up_unit - a card lying on a crowded top taken up to be read ([TakenUp]).
##
## - Lying in the open it is lifted from where it lies, its slide no time at all.
## - Tucked under a lip it is slid out first, toward the hand, and its whole way is clear (CONTROL: lifted from under the lip, it
##   is not), its slide at least as long as its row says.
## - A wall between it and the hand is carried over (CONTROL: by the least height, through it).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=taken_up_unit`)

const CARD := AABB(Vector3(-0.06, 0.0, -0.04), Vector3(0.12, 0.004, 0.08))
const ROW := {"held": [0.0, 0.25, 0.4], "tilt": 40.0, "over": [0.04, 0.5], "gap": 0.01, "slide": 0.5}


func _init() -> void:
	var lies := Transform3D(Basis.IDENTITY, Vector3(0, 0.801, -0.2))
	var open := _taken({}, lies)
	var out := open.drawn()
	_ok(out.is_equal_approx(lies) and open.clear(out, open.route(out)) and open.secs(out, open.route(out)).x == 0.0,
		"lying in the open, it is lifted from where it lies")
	var lip := _taken({"lip": [Vector3(0.4, 0.01, 0.1), Vector3(0, 0.86, -0.27)]}, lies)
	var slid := lip.drawn()
	_ok(slid.origin.z > lies.origin.z + 0.01 and lip.clear(slid, lip.route(slid)) and not lip.rises_clear(lies)
		and lip.secs(slid, lip.route(slid)).x >= 0.5,
		"tucked under a lip it is slid %.0f mm out first (CONTROL: from where it lies it does not rise clear)"
			% ((slid.origin.z - lies.origin.z) * 1000.0))
	var wall := _taken({"wall": [Vector3(2.0, 0.18, 0.02), Vector3(0, 0.89, 0.05)]}, lies)
	var from := wall.drawn()
	_ok(wall.clear(from, wall.route(from)) and not wall.clear(from, open.route(open.drawn())),
		"a wall in its way is carried over (CONTROL: the way that clears an open top goes through it)")
	for t: TakenUp in [open, lip, wall]:
		t._on.root.free()
	print("taken_up_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A card lying at [param lies] on a top with [param boxes] (`{name: [size, middle]}`) standing on it.
static func _taken(boxes: Dictionary, lies: Transform3D) -> TakenUp:
	var root := Node3D.new()
	var on := StoodOn.new({"w": 2.0, "far": -0.5, "near": 0.5, "y": 0.8}, root, Vector3(0, 1.3, 0.9))
	for k: String in boxes:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = boxes[k][0]
		m.mesh = b
		m.position = boxes[k][1]
		root.add_child(m)
		on.stand(k, m)
	return TakenUp.new(on, "card", CARD, lies, ROW)

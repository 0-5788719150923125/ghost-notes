extends "res://tests/unit_ok_case.gd"

## cord_lay_unit - cords laid between things as a row says ([CordLay]): a garland hung on four hooks
## (tests/fixtures/layouts/garland.json, way `span`), cords routed from a panel on a bench and its paper folded off the bench's
## end (tests/fixtures/layouts/bench.json, ways `route` and `fold`) - neither the Dispatch desk's.
##
## - The garland passes within a millimeter of each hook in order, hangs at least 3 cm under the lower hook between each two, and
##   is no longer than its slack makes it (CONTROL: with no slack it hangs less than 3 cm under).
## - The same rows lay the same cords. The garland's row, the bench's and the Dispatch desk's rows have nothing wrong with them.
## - Each routed cord starts at its socket; two plug into the back of the boxes, the rest fall over the far edge out of sight,
##   none ends loose on the top; none goes through a box short of its own port (CONTROL: laid straight from socket to port, one
##   does).
## - The bench's end is told to the paper row's `end_step`, up (CONTROL: a coarser step tells it otherwise); of its `leans` one
##   lays the folds on the heap, the paper reaching down onto the heap, never through the floor (CONTROL: the heap a meter past
##   the end, no lean lays it); the heap is the row's height in layers, its top over them (CONTROL: a row half as high has fewer);
##   it stands on the floor past the end, and what is swept over the top is short of its end by the row's `drape`.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=cord_lay_unit`)

const GARLAND := "res://tests/fixtures/layouts/garland.json"
const BENCH := "res://tests/fixtures/layouts/bench.json"
const HOOKS := {"hook_a": Vector3(-1.5, 2.2, 0.0), "hook_b": Vector3(-0.5, 2.3, 0.05), "hook_c": Vector3(0.5, 2.1, 0.0),
	"hook_d": Vector3(1.5, 2.25, -0.05)}
const SURFACE := {"w": 1.4, "far": -0.35, "near": 0.35, "y": 0.9}
const PANEL := Vector3(0.0, 0.9, -0.05)
const EYE := Vector3(0.0, 1.5, 1.0)
## Each box: its middle (x, z) and its size, standing on the top.
const BOXES := {"left": [Vector2(-0.45, -0.15), Vector3(0.18, 0.14, 0.14)],
	"right": [Vector2(0.4, -0.12), Vector3(0.14, 0.22, 0.12)]}
const DESK_Y := 0.9
const END := 0.3                  # the slot's distance from the surface's end, along the paper (m)


func _init() -> void:
	var garland: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(GARLAND)) as Dictionary)["garland"]
	var bench: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BENCH))
	var said := CordLay.problems(garland) + CordLay.problems(bench["cables"]) + CordLay.problems(bench["paper"]) \
		+ CordLay.problems(Layout.recipe("dispatch")["cables"]) + CordLay.problems(Layout.recipe("dispatch")["paper"])
	_ok(said.is_empty(), "the garland's, the bench's and the Dispatch desk's cord rows have nothing wrong with them %s"
		% str(said))
	_span(garland)
	_route(bench["cables"])
	_fold(bench["paper"])
	quit(1 if _fails > 0 else 0)


func _span(row: Dictionary) -> void:
	var path := _hung(row)
	var hooks: Array = HOOKS.values()
	var at := 0
	var met := true
	for h: Vector3 in hooks:
		var found := -1
		for i in range(at, path.size()):
			if path[i].distance_to(h) < 0.001:
				found = i
				break
		met = met and found >= 0
		at = maxi(found, at)
	_ok(met, "the garland passes within a millimeter of each hook, in order")
	_ok(_least_sag(path, hooks) >= 0.03, "between each two hooks it hangs at least 3 cm under the lower (%.3f m)"
		% _least_sag(path, hooks))
	var taut := row.duplicate()
	taut["slack"] = 0.0
	_ok(_least_sag(_hung(taut), hooks) < 0.03, "CONTROL: with no slack it hangs less than 3 cm under (%.3f m)"
		% _least_sag(_hung(taut), hooks))
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i].distance_to(path[i - 1])
	var way := 0.0
	for i in range(1, hooks.size()):
		way += (hooks[i] as Vector3).distance_to(hooks[i - 1])
	_ok(length <= way * (1.0 + float(row["slack"])) + float(row["link"]),
		"it is no longer than its slack makes it (%.3f of %.3f m)" % [length, way * (1.0 + float(row["slack"]))])
	_ok(_hung(row) == path, "the same row hangs the same garland")


func _hung(row: Dictionary) -> PackedVector3Array:
	return (CordLay.new({"points": HOOKS}).laid(row, RandomNumberGenerator.new()) as Array)[0]


## The least of how far [param path] hangs under the lower of each two [param hooks] between them.
static func _least_sag(path: PackedVector3Array, hooks: Array) -> float:
	var least := INF
	for k in range(1, hooks.size()):
		var a: Vector3 = hooks[k - 1]
		var b: Vector3 = hooks[k]
		var lowest := INF
		for p in path:
			if p.x > a.x + 0.05 and p.x < b.x - 0.05:
				lowest = minf(lowest, p.y)
		least = minf(least, minf(a.y, b.y) - lowest)
	return least


func _route(row: Dictionary) -> void:
	var parts := {}
	for k: String in BOXES:
		var mid: Vector2 = BOXES[k][0]
		var size: Vector3 = BOXES[k][1]
		var b := AABB(Vector3(mid.x - size.x * 0.5, float(SURFACE["y"]), mid.y - size.z * 0.5), size)
		var corners := PackedVector3Array()
		for i in 8:
			corners.append(b.get_endpoint(i))
		parts[k] = [Layout.part_of(corners)]
	var paths := _laid(row, parts)
	var y := float(SURFACE["y"])
	var from: Dictionary = row["from"]
	var starts := paths.size() == int(row["count"])
	var plugged := 0
	var fallen := 0
	for k in paths.size():
		var pp: PackedVector3Array = paths[k]
		var socket := PANEL + Vector3(float(from["at"][0]) + float(k) * float(from["step"]), float(from["at"][1]),
			float(from["at"][2]))
		starts = starts and pp[0].distance_to(socket) < 0.002
		var end := pp[pp.size() - 1]
		var in_box := false
		for key: String in parts:
			in_box = in_box or ((parts[key][0] as Dictionary)["box"] as AABB).grow(0.002).has_point(end)
		plugged += int(in_box)
		fallen += int(not in_box and end.y < y - 0.1 and end.z < float(SURFACE["far"]))
	_ok(starts and plugged == 2 and fallen == paths.size() - 2,
		"each cord from its socket, two plugged into the boxes, the rest over the far edge (%d plugged, %d fallen of %d)"
			% [plugged, fallen, paths.size()])
	_ok(not _in_boxes(paths, parts, float(row["radius"])), "no cord through a box short of its own port")
	var straight: Array = []
	for path: PackedVector3Array in paths:
		var line := PackedVector3Array()
		for i in 23:
			line.append(path[0].lerp(path[path.size() - 1], float(i) / 22.0))
		straight.append(line)
	_ok(_in_boxes(straight, parts, float(row["radius"])), "CONTROL: laid straight from socket to port, one goes through a box")
	_ok(_laid(row, parts) == paths, "the same draws lay the same cords")


static func _laid(row: Dictionary, parts: Dictionary) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var stands := {"panel": {"at": PANEL, "faces": Vector3.BACK}, "left": {"at": Vector3.ZERO, "faces": Vector3.BACK},
		"right": {"at": Vector3.ZERO, "faces": Vector3.BACK}}
	return CordLay.new({"surface": SURFACE, "parts": parts, "stands": stands, "eye": EYE}).laid(row, r)


## Whether a point of [param paths] lying low on the top is inside a box's outline, 3 cm or more short of the path's end.
static func _in_boxes(paths: Array, parts: Dictionary, radius: float) -> bool:
	var y := float(SURFACE["y"])
	for path: PackedVector3Array in paths:
		var end := path[path.size() - 1]
		for i in range(2, path.size()):
			var p := path[i]
			if p.z < float(SURFACE["far"]) or p.y > y + 0.05 or p.y + radius < y or p.distance_to(end) < 0.03:
				continue
			for key: String in parts:
				var pd: Dictionary = parts[key][0]
				if p.y <= float(pd["hi"]) and Geo.has_point(pd["outline"], Vector2(p.x, p.z)):
					return true
	return false


## A box on the bench with its slot on top near its front; the paper leaves it back over the box toward the surface's end.
func _fold(row: Dictionary) -> void:
	_ok(is_equal_approx(CordLay.end_of(row, 0.7, 0.523), 0.18), "the end told to the row's step, up")
	var coarse := row.duplicate()
	coarse["end_step"] = 0.05
	_ok(not is_equal_approx(CordLay.end_of(coarse, 0.7, 0.523), 0.18), "CONTROL: a coarser step tells it otherwise")
	var node := Node3D.new()
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.3, 0.12, 0.24)
	body.mesh = bm
	body.position = Vector3(0.0, 0.06, 0.0)
	node.add_child(body)
	var slot := Vector3(0.0, 0.12, 0.06)
	var high := DESK_Y + slot.y
	var baked := CordLay.folded(row, node, slot, high, END, DESK_Y)
	var top := float(row["heap_h"]) + float(row["heap_layer"]) - high
	var low := INF
	for q in Fanfold.swept(baked):
		low = minf(low, q.y)
	_ok(bool(baked.get("laid", false)), "one of the row's leans lays the folds on the heap")
	_ok(low > -high - 0.005 and low < top + 0.05,
		"the paper reaches down onto the heap, never through the floor (%.3f, heap top %.3f)"
		% [low, top])
	var far := row.duplicate()
	far["heap_gap"] = 1.0
	_ok(not bool(CordLay.folded(far, node, slot, high, END, DESK_Y).get("laid", false)),
		"CONTROL: the heap a meter past the end, no lean lays it")
	var made := CordLay.heap(row, RandomNumberGenerator.new(), StandardMaterial3D.new())
	var heap_node: Node3D = made["node"]
	var layers := int(float(row["heap_h"]) / float(row["heap_layer"]))
	_ok(heap_node.get_child_count() == layers + 1 and is_equal_approx((made["top"] as Node3D).position.y,
		float(row["heap_h"]) + float(row["heap_layer"]) * 0.5), "the heap in the row's layers, its top over them")
	var half := row.duplicate()
	half["heap_h"] = float(row["heap_h"]) * 0.5
	var half_made := CordLay.heap(half, RandomNumberGenerator.new(), StandardMaterial3D.new())
	_ok((half_made["node"] as Node3D).get_child_count() != layers + 1, "CONTROL: a row half as high has fewer layers")
	heap_node.free()
	(half_made["node"] as Node3D).free()
	var at := CordLay.heap_at(row, Transform3D.IDENTITY, slot, END)
	_ok(is_zero_approx(at.y) and at.z < slot.z - END, "the heap stands on the floor past the surface's end")
	var swept := CordLay.swept(row, baked, Transform3D.IDENTITY, slot, END)
	var edge := slot.z - (END - float(row["drape"]))
	var over_ok := not (swept[0] as PackedVector3Array).is_empty()
	for w in swept[0] as PackedVector3Array:
		over_ok = over_ok and w.z > edge - 1.0e-4
	var past_ok := not (swept[1] as PackedVector3Array).is_empty()
	for w in swept[1] as PackedVector3Array:
		past_ok = past_ok and w.z <= edge + 1.0e-4
	_ok(over_ok and past_ok, "what is over the surface is short of its end by the drape, what hangs past it beyond")
	node.free()

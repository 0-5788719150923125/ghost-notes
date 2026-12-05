extends RefCounted
class_name PaperFeed

## PaperFeed - a printer's continuous paper off a desk's end, a primitive a layout recipe sets (its `paper` row, [Layout]): out of
## a make's slot, lying back on whatever of the make is behind it, over the desk's end and folding panel over panel onto a heap on
## the floor ([Fanfold]). The way it leaves the slot is the first of `leans` (degrees back from straight up, toward the desk's
## end) that lays its folds on the heap ([method laid]); a panel is `sheet` (across, along: m) cut in `links`; the heap's near
## edge is `heap_gap` past the desk's end, `heap_h` high in layers `heap_layer` thick ([method heap]); the desk's end is told to
## the nearest `end_step` ([method end_of]), so desks alike share their paper; what is over the desk nearer its end than `drape`
## is the paper that hangs ([method swept]).


## A panel of the paper, across and along (m), by the recipe's `paper` row [param rule].
static func sheet(rule: Dictionary) -> Vector2:
	return Vector2(rule["sheet"][0], rule["sheet"][1])


## How far short of the desk's end ([param half_w] from its middle) a slot at [param x] is, told to the row's `end_step`.
static func end_of(rule: Dictionary, half_w: float, x: float) -> float:
	var step := float(rule["end_step"])
	return ceilf((half_w - absf(x)) / step) * step


## The paper baked ([method Fanfold.baked]) for make [param node] with its slot at [param slot], the slot [param high] over the
## floor and [param end] short of the desk's end, its top at [param desk_y]: the first of the row's `leans` that lays its folds on
## the heap, else the first.
static func laid(rule: Dictionary, node: Node3D, slot: Vector3, high: float, end: float, desk_y: float) -> Dictionary:
	var out := {}
	for lean: Variant in rule["leans"]:
		var baked := Fanfold.baked(scene(rule, node, slot, high, end, float(lean), desk_y))
		if out.is_empty() or bool(baked["laid"]):
			out = baked
		if bool(baked["laid"]):
			break
	return out


## The paper's scene ([method Fanfold.bake]) in its own plane (x out behind the slot, toward the desk's end; y up from it): make
## [param node] with its `slot` at [param slot] (its own space), standing with the slot [param high] over the floor and [param
## end] short of the desk's end (m), the desk's top at [param desk_y], the paper leaving it [param lean] degrees back from
## straight up - what of the make it lies on, the desk, the heap past the desk's end and the floor.
static func scene(rule: Dictionary, node: Node3D, slot: Vector3, high: float, end: float, lean: float,
	desk_y: float) -> Dictionary:
	var solids := []
	_side_outlines(node, Transform3D.IDENTITY, slot, sheet(rule), solids)
	var floor_y := snappedf(-high, 0.001)
	var top_y := snappedf(desk_y - high, 0.001)
	solids.append(PackedVector2Array([Vector2(-2.0, floor_y), Vector2(end, floor_y), Vector2(end, top_y),
		Vector2(-2.0, top_y)]))
	var top := snappedf(float(rule["heap_h"]) + float(rule["heap_layer"]) - high, 0.001)
	var exit := Vector2(sin(deg_to_rad(lean)), cos(deg_to_rad(lean))).snappedf(0.0001)
	return {"exit": exit, "solids": solids, "heap": Vector2(end + float(rule["heap_gap"]), top), "floor": floor_y,
		"panel": sheet(rule).y, "links": int(rule["links"])}


## The heap of printed paper on the floor, under where the paper hangs: its layers of [param mat], each a little off and turned
## ([param r]), and its top; `{node, top}`.
static func heap(rule: Dictionary, r: RandomNumberGenerator, mat: Material) -> Dictionary:
	var size := sheet(rule)
	var high := float(rule["heap_h"])
	var layer := float(rule["heap_layer"])
	var node := Node3D.new()
	node.name = "Heap"
	for k in int(high / layer):
		var y := float(k) * layer
		var m := _box(node, Vector3(size.x, layer, size.y), mat,
			Vector3(r.randf_range(-0.015, 0.015), y + layer * 0.5, r.randf_range(-0.012, 0.012)),
			Vector3(0, 90 + r.randf_range(-4.0, 4.0), 0))
		m.name = "Layer %d" % k
	var top := _box(node, Vector3(size.x, layer, size.y), mat, Vector3(0, high + layer * 0.5, 0), Vector3(0, 90, 0))
	return {"node": node, "top": top}


## Where the heap stands (x, z on the floor) for a printer standing as [param xf] with its slot at [param slot], [param end] short
## of the desk's end.
static func heap_at(rule: Dictionary, xf: Transform3D, slot: Vector3, end: float) -> Vector3:
	var under := xf * (slot + Vector3(0.0, 0.0, -(end + float(rule["heap_gap"]) + sheet(rule).y * 0.5)))
	return Vector3(under.x, 0.0, under.z)


## Everywhere the paper [param baked] goes as it feeds, its edges placed by the printer's [param xf] and [param slot]: `[over,
## past]` - over the desk, and what hangs past the desk's end and drapes over it (the row's `drape` short of [param end]).
static func swept(rule: Dictionary, baked: Dictionary, xf: Transform3D, slot: Vector3, end: float) -> Array:
	var over := PackedVector3Array()
	var past := PackedVector3Array()
	var size := sheet(rule)
	var drape := float(rule["drape"])
	for q in Fanfold.swept(baked):
		for x: Variant in [-size.x * 0.5, size.x * 0.5]:
			var w := xf * (slot + Vector3(float(x), q.y, -q.x))
			if q.x < end - drape:
				over.append(w)
			else:
				past.append(w)
	return [over, past]


static func _box(parent: Node3D, size: Vector3, mat: Material, at: Vector3, rot: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var m := MeshInstance3D.new()
	m.mesh = b
	m.material_override = mat
	m.position = at
	m.rotation_degrees = rot
	parent.add_child(m)
	return m


## What of [param n]'s meshes the paper lies on, in the paper's own plane ([Fanfold]: x out behind [param slot], y up from it):
## each mesh the strip ([param size] across) passes over, its outline from the side, placed by [param xf] in the printer's own
## space.
static func _side_outlines(n: Node3D, xf: Transform3D, slot: Vector3, size: Vector2, out: Array) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and not mi.mesh.has_meta(Layout.THIN) and not Layout.lies_flat(mi):
		var side := PackedVector2Array()
		var lo := INF
		var hi := -INF
		for q in xf * MeshFaces.of(mi.mesh):
			lo = minf(lo, q.x)
			hi = maxf(hi, q.x)
			side.append(Vector2(slot.z - q.z, q.y - slot.y))
		if side.size() >= 3 and lo < size.x * 0.5 - 0.01 and hi > -size.x * 0.5 + 0.01:
			var hull := _thinned(Geometry2D.convex_hull(side))
			if hull.size() >= 3:
				out.append(hull)
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null:
			_side_outlines(c3, xf * c3.transform, slot, size, out)


## Outline [param hull] with the points that turn it less than 2 mm left out, each told to the millimeter.
static func _thinned(hull: PackedVector2Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for q in hull:
		var s := q.snappedf(0.001)
		if pts.is_empty() or not s.is_equal_approx(pts[pts.size() - 1]):
			pts.append(s)
	if pts.size() > 1 and pts[0].is_equal_approx(pts[pts.size() - 1]):
		pts.remove_at(pts.size() - 1)
	var cut := true
	while cut and pts.size() > 3:
		cut = false
		for i in pts.size():
			var a := pts[(i - 1 + pts.size()) % pts.size()]
			var c := pts[(i + 1) % pts.size()]
			if absf((c - a).cross(pts[i] - a)) < 0.002 * maxf((c - a).length(), 1.0e-6):
				pts.remove_at(i)
				cut = true
				break
	return pts

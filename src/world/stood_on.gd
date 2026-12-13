extends RefCounted
class_name StoodOn

## StoodOn - what stands on a top ([method stand]): for each thing the box it fills, its parts by their own outlines, the boxes a
## line of sight may pass through and the faces that must be seen - and, asked of all of them together, where one more thing fits
## ([method pack]), what it would hide ([method sights]), and whether a thing slid, lifted or held over the top keeps clear
## ([method slab_clear], [method way_clear], [method held_clear]). By each thing's own outline, so what is passed beside is not in
## the way.
##
## Its space is the set's: x across, z toward the viewer, y up, in meters; its top `{w, far, near, y}`. Everything is asked of
## things as they stood when they were stood, out of the tree: a thing moved is stood again. Any thread, one at a time.
##
## What is packed is weighed by a recipe's `fit` row ([method Layout.fit_one], [method Layout.misfit]).
##
## Test: tests/world/stood_on_unit.gd.

## The top, the seated eye it is looked at from, and what everything stands under ([method place_of]).
var top := {"w": 1.0, "far": -0.5, "near": 0.5, "y": 0.0}
var eye := Vector3.ZERO
var root: Node3D = null
## How much of a face may be hidden by a nearer thing packed in front of it (a share of it), and of some things their own.
var hide_most := 0.04
var hide_most_of := {}
## Where the eye leans to look at thing `key` (`(key) -> Vector3`, the seated eye where it leans nowhere): asked as a place is
## tried, so it reads where the thing stands at that moment ([member at]).
var close_up := Callable()

var things := {}                  # a thing -> its node
var at := {}                      # ...where it stands (x, z)
var turn := {}                    # ...how it is turned (degrees about up)
var bodies := {}                  # ...the box its meshes fill
var parts := {}                   # ...its parts ([method Layout.part_at])
var blocks := {}                  # ...each of its meshes' boxes ([method Layout.blocks_at])
var faces := {}                   # ...what of it must be seen: Node3Ds
var misfits := {}                 # ...how badly a packed one fits (0: it fits)
var solid: SurfacePoints


func _init(on: Dictionary, under: Node3D, from: Vector3) -> void:
	top = on
	root = under
	eye = from
	solid = SurfacePoints.new(float(on["y"]))


## The top's edges as a layout reads them ([method Layout.on_surface]): half its width, its far edge, its near edge.
func edges() -> Array:
	return [float(top["w"]) * 0.5, float(top["far"]), float(top["near"])]


## Where [param key] stands (x, z), the middle of the top where nothing does.
func at_of(key: String) -> Vector2:
	return at.get(key, Vector2.ZERO)


## The point [param up] over the top at [param p] (x, z).
func over(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, float(top["y"]) + up, p.y)


## [param node]'s transform in the set's space, whether it stands under it yet or not.
func place_of(node: Node3D) -> Transform3D:
	var xf := node.transform
	var p := node.get_parent()
	while p != null and p != root and p is Node3D:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## The box [param node]'s meshes fill in the set's space: every vertex of each, a cord's left out ([constant Layout.THIN]). A node
## with no mesh is a point where it stands.
func bounds(node: Node3D) -> AABB:
	var xf := place_of(node)
	var pts := Layout.gather(node, xf)
	if pts.is_empty():
		return AABB(xf.origin, Vector3.ZERO)
	var b := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		b = b.expand(p)
	return b


## [param node] stands here as thing [param key], where it is: one part where [param whole] (a small thing), else a part a mesh.
## Its meshes are boxed in its own frame and placed where it stands, as [method pack] weighs it, so how it is turned never changes
## what it hides.
func stand(key: String, node: Node3D, whole := false) -> void:
	things[key] = node
	bodies[key] = bounds(node)
	parts[key] = parts_of(node, whole)
	var own: Array = []
	Layout.mesh_boxes(node, Transform3D.IDENTITY, own)
	blocks[key] = Layout.blocks_at({"boxes": own}, place_of(node))


## Several [param nodes] standing close together stand here as the one thing [param key]: one outline round them all, so nothing
## is put between them, each mesh's own box in a line of sight's way.
func stand_together(key: String, nodes: Array[Node3D]) -> void:
	if nodes.is_empty():
		return
	var box := bounds(nodes[0])
	var pts := PackedVector3Array()
	var own: Array = []
	for n in nodes:
		var xf := place_of(n)
		box = box.merge(bounds(n))
		pts.append_array(Layout.gather(n, xf))
		Layout.mesh_boxes(n, xf, own)
	bodies[key] = box
	parts[key] = [Layout.part_of(pts)]
	blocks[key] = own


## More of thing [param key]: the space round [param pts], which nothing stands in, though no mesh of it fills it yet (where its
## paper will hang).
func reach(key: String, pts: PackedVector3Array) -> void:
	var part := Layout.part_of(pts)
	(parts[key] as Array).append(part)
	(blocks[key] as Array).append(Layout.block(part["box"], Transform3D.IDENTITY))
	bodies[key] = (bodies[key] as AABB).merge(part["box"])


## [param node]'s parts as it stands: each mesh's outline from above, how high it reaches and its box, a flat one's and a thin
## one's left out; or the whole of it as one where [param whole].
func parts_of(node: Node3D, whole: bool) -> Array:
	var xf := place_of(node)
	if whole:
		var pts := Layout.gather(node, xf)
		return [] if pts.is_empty() else [Layout.part_of(pts)]
	var out: Array = []
	Layout.mesh_parts(node, xf, out, edges())
	return out


## Every thing's surfaces kept for [method held_clear], once all of them stand.
func harden() -> void:
	for k: String in things:
		var n: Node3D = things[k]
		if n != null:
			solid.add(n, place_of(n))


## What stands on the top from above (Rect2s in x, z): of each thing only what has its underside within [param headroom] of the
## top, as what lies flat may pass under the rest.
func footprints(headroom: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for k: String in bodies:
		var foot := Rect2()
		for part: Dictionary in parts[k]:
			var b: AABB = part["box"]
			if b.position.y < float(top["y"]) + headroom:
				var r := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
				foot = r if not foot.has_area() else foot.merge(r)
		if foot.has_area():
			out.append(foot)
	return out


# --- what must be seen --------------------------------------------------------------------------------------------------

## Where the eye leans to look at [param key] ([member close_up]).
func _leans(key: String) -> Vector3:
	return close_up.call(key) if close_up.is_valid() else eye


## Every face that must be seen ([member faces]) of each thing standing, from the seated eye and from its close-up ([method
## sight]).
func sights() -> Array:
	var out: Array = []
	for k: String in faces:
		if bodies.has(k):
			out.append_array(_sights_of(k, bodies[k]))
	return out


## Thing [param key]'s own faces as they are seen, the whole of it taken to fill [param box].
func _sights_of(key: String, box: AABB) -> Array:
	var out: Array = []
	var eyes: Array[Vector3] = [eye, _leans(key)]
	for f: Node3D in faces[key]:
		var pts := face_points(f, box if f == things.get(key) else null)
		for from in eyes:
			out.append(sight(pts, from, key))
	return out


## A face's [param points], thing [param key]'s, as [param from] sees them ([method Layout.sight]), as much of it hidden as may
## be.
func sight(points: PackedVector3Array, from: Vector3, key: String) -> Dictionary:
	return Layout.sight(points, from, key, float(hide_most_of.get(key, hide_most)))


## Where face [param f] is looked at: a grid over it where it is flat (a screen, a label), else over the top and the viewer's side
## of [param box] (the box it fills where null).
func face_points(f: Node3D, box: Variant = null) -> PackedVector3Array:
	var out := PackedVector3Array()
	var mi := f as MeshInstance3D
	if mi != null and Layout.lies_flat(mi):
		var size: Vector2 = mi.get_meta("size") if mi.has_meta("size") else (mi.mesh as QuadMesh).size
		var xf := place_of(f)
		for i in 5:
			for j in 3:
				out.append(xf * Vector3((0.2 * i - 0.4) * size.x, (0.35 * j - 0.35) * size.y, 0.0))
		return out
	var b: AABB = box if box is AABB else bounds(f)
	for i in 5:
		for j in 3:
			var u := 0.1 + 0.2 * i
			var v := 0.15 + 0.35 * j
			out.append(Vector3(lerpf(b.position.x, b.end.x, u), b.end.y, lerpf(b.position.z, b.end.z, v)))
			out.append(Vector3(lerpf(b.position.x, b.end.x, u), lerpf(b.position.y, b.end.y, v), b.end.z))
	return out


# --- what is packed -----------------------------------------------------------------------------------------------------

## The things of [param made] (each built at the origin, unturned) put where there is room, in the order of the rows of the
## recipe's `fit` row [param rule] ([method Layout.fit_one]), drawn from [param r], the top mirrored by [param flip]: each tried
## at places and turns in its own region until one fits ([method misfit]), else the least bad of them. A `spare` one with no room
## is freed and left off; a `flat` one is laid the rule's `flat_lift` over the top (a make is seated on its lowest point, so a
## sheet would be in the top's own plane, and the two would fight for every pixel as the camera moves). [param names] what the
## rule's numbers and stretches read.
func pack(rule: Dictionary, made: Dictionary, r: RandomNumberGenerator, flip: float, names: Dictionary) -> void:
	var rows: Dictionary = rule["rows"]
	for k: String in rows:
		if not made.has(k):
			continue
		var row: Dictionary = rows[k]
		var node: Node3D = made[k]
		var shape := Layout.shape(node)
		var seen := sights()
		var got := Layout.fit_one(rule, row, r, flip, float(top["y"]), Vector2(eye.x, eye.z), names,
			func(xf: Transform3D) -> float: return misfit(rule, k, node, shape, xf, names, seen))
		var best: Transform3D = got["xf"]
		misfits[k] = float(got["bad"])
		if float(misfits[k]) > 0.0 and bool(row.get("spare", false)):
			at.erase(k)
			turn.erase(k)
			node.free()
			continue
		if bool(row.get("flat", false)):
			best.origin.y += float(rule["flat_lift"])
		node.transform = best
		at[k] = Vector2(best.origin.x, best.origin.z)
		turn[k] = rad_to_deg(best.basis.get_euler().y)
		root.add_child(node)
		stand(k, node, true)


## How badly thing [param key] ([param node], its [param shape]) fits standing as [param xf] by the `fit` row [param rule]
## ([method Layout.misfit]) - 0 where it fits: clear of every part of every thing standing, hiding no more of a face in [param
## seen] ([method sights]) than it allows, nor hidden more itself. Leaves it standing there ([member at]), as its close-up is
## asked of where it is.
func misfit(rule: Dictionary, key: String, node: Node3D, shape: Dictionary, xf: Transform3D, names: Dictionary,
	seen: Array) -> float:
	node.transform = xf
	at[key] = Vector2(xf.origin.x, xf.origin.z)
	turn[key] = rad_to_deg(xf.basis.get_euler().y)
	var own := func(box: AABB) -> Array: return _own_sights(key, node, box)
	return Layout.misfit(rule, rule["rows"][key], shape, xf, names, {"bodies": bodies, "parts": parts, "blocks": blocks}, seen,
		own)


## Thing [param key]'s own faces as they are seen where it is being tried, [param node] filling [param box].
func _own_sights(key: String, node: Node3D, box: AABB) -> Array:
	var out: Array = []
	if not faces.has(key):
		return out
	var eyes: Array[Vector3] = [eye, _leans(key)]
	for f: Node3D in faces[key]:
		var pts := face_points(f, box if f == node else null)
		for from in eyes:
			out.append(sight(pts, from, key))
	return out


# --- what passes over it ------------------------------------------------------------------------------------------------

## Whether a slab ([param body], its box in its own space) carried from where it lies ([param lies]) through [param way] (where it
## is at each step) keeps [param gap] over everything standing under it but what [param skip] names, and never dips into the top.
## A part that reaches over where it lies (it lies tucked under it) is let off, as no height would clear it - unless [param
## let_off] is false: then it is cleared too (a way that slides it out from under first).
func slab_clear(body: AABB, lies: Transform3D, way: Array, gap: float, skip: Array, let_off := true) -> bool:
	var rest: PackedVector2Array = slab_at(body, lies)["outline"]
	var stands := {}
	for k: String in parts:
		if not k in skip:
			stands[k] = (parts[k] as Array).filter(func(part: Dictionary) -> bool:
				return not let_off or not Layout.meets(rest, -INF, INF, [part]))
	for step: Transform3D in way:
		var on := slab_at(body, step)
		var box: AABB = on["box"]
		if box.position.y < float(top["y"]) - 0.001:
			return false
		for k: String in stands:
			if bodies.has(k) and not (bodies[k] as AABB).grow(gap).intersects(box):
				continue
			if Layout.meets(on["outline"], box.position.y - gap, box.end.y, stands[k]):
				return false
	return true


## A slab ([param body], its box in its own space) at [param xf], as a part ([method Layout.part_of]).
static func slab_at(body: AABB, xf: Transform3D) -> Dictionary:
	var pts := PackedVector3Array()
	for c in 8:
		pts.append(xf * body.get_endpoint(c))
	return Layout.part_of(pts)


## Whether a thing [param radius] round and [param tall] high carried along [param way] (its foot at each point) keeps [param gap]
## over everything standing under it but what [param skip] names - never through any part it passes.
func way_clear(way: PackedVector3Array, radius: float, tall: float, gap: float, skip: Array) -> bool:
	for p in way:
		for k: String in parts:
			if k in skip:
				continue
			for part: Dictionary in parts[k]:
				var b: AABB = part["box"]
				if p.y >= b.end.y + gap or p.y + tall <= b.position.y:
					continue
				if Rect2(b.position.x, b.position.z, b.size.x, b.size.z).grow(radius).has_point(Vector2(p.x, p.z)):
					return false
	return true


## Whether a box [param body] (its own space) placed at [param xf] keeps [param gap] from the surface of every thing standing
## ([method harden]) and stays over the top: a thing held wherever the camera has come to.
func held_clear(body: AABB, xf: Transform3D, gap: float) -> bool:
	return solid.clear(body, xf, gap)

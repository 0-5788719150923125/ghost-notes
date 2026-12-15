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
## What is packed is weighed by a recipe's `fit` row ([method fit_one], [method Layout.misfit]).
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
## recipe's `fit` row [param rule] ([method fit_one]), drawn from [param r], the top mirrored by [param flip]: each tried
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
		var got := fit_one(rule, row, r, flip, float(top["y"]), Vector2(eye.x, eye.z), names,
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


# --- the one search for a place ------------------------------------------------------------------------------------------

## The place something is best in: of [param n] places ([param place]: the k-th, null where it is none), the one [param weigh]
## (what is so of it there, its `score` the less the better; {} where it may not stand) scores lowest, the earlier of two alike.
## It stops at the first that scores [param enough]: 0 with a score of what is wrong is the first clear place. [param best]: the
## best of a search before.
static func best_of(n: int, place: Callable, weigh: Callable, enough := -INF, best := {}) -> Dictionary:
	for k in n:
		var p: Variant = place.call(k)
		if p == null:
			continue
		var got: Dictionary = weigh.call(p)
		if not got.is_empty() and (best.is_empty() or float(got["score"]) < float(best["score"])):
			best = got
			if float(got["score"]) <= enough:
				break
	return best


## Places [param step] apart over [param over], row by row from its back.
static func gridded(over: Rect2, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for j in floori(over.size.y / step + 1e-6) + 1:
		for i in floori(over.size.x / step + 1e-6) + 1:
			out.append(over.position + Vector2(i, j) * step)
	return out


## Places in rings round [param about], itself first, [param step] apart as far as [param most].
static func ringed(about: Vector2, most: float, step: float) -> PackedVector2Array:
	var out := PackedVector2Array([about])
	for ring in range(1, floori(most / step + 1e-6) + 1):
		var far := step * float(ring)
		var n := maxi(8, ceili(TAU * far / step))
		for i in n:
			out.append(about + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * far)
	return out


# --- flat things round what is worked ----------------------------------------------------------------------------------

## The step of a search of the whole reach for a place ([method packed], meters).
const SWEEP := 0.015


## Things packed by the recipe's `pack` row [param rule]. [param items]: each `{size, class, face, rng, lean, show}` - `size` the
## box it fills (an AABB about its own origin), `class` a key of the row's `classes` (one that is `rise`'s `from` and as high as
## its `at` is its `to`), `face` what of it must be seen (a Rect2 in its own space; empty: all of it), `rng` its own generator,
## `show` whether it is set where it is seen whatever its class (one that stands round a band is kept in the frame too), `avoid`
## what it alone keeps off (polygons, x z).
## [param placed]: the footprints down already (polygons, x z). [param first_right]: whether the first thing that stands round
## a band (`toward`) takes its right band; each after it takes the other side from the last.
##
## A thing is tried in places drawn by its own generator; where none is clear - or none wholly in the frame, for one that is
## shown - THE WHOLE REACH IS SEARCHED, a step of [constant SWEEP] at a time, lying each way: a thing is left off only where no
## place on the whole top is clear of the rest.
##
## Back in packing order: each `{i, at, turn, foot, bare}` - its index in [param items], its middle (x, z), its turn (radians
## about up), its footprint with half the gap round it and without - or `{i}` where no place was clear.
static func packed(rule: Dictionary, items: Array, ctx: Dictionary, placed: Array, first_right: bool) -> Array:
	var classes: Dictionary = rule["classes"]
	var rise: Dictionary = rule.get("rise", {})
	var rise_at := Layout.value(rise["at"], ctx) if rise.has("at") else INF
	var gap := Layout.value(rule["gap"], ctx)
	var reach_all := Layout.rect(rule["reach"], ctx)
	var back := Layout.value(rule["back"], ctx)
	var seen := Layout.points(rule["seen"], ctx)
	var sets: Dictionary = rule.get("keep_out", {})
	var turning: Dictionary = rule["turn"]
	var sway := Layout.value(turning["sway"], ctx)
	var askew := Layout.value(turning["askew"], ctx)
	var long_by := Layout.value(turning["long"], ctx)
	var square := Layout.value(turning["square"], ctx)
	var lean: Dictionary = rule["lean"]
	var lean_share := Layout.value(lean["share"], ctx)
	var lean_own := Layout.value(lean["own"], ctx)
	var lean_other := Layout.value(lean["other"], ctx)
	var snug_share := Layout.value(lean["snug"], ctx)
	var snug_off := Layout.value(lean["off"], ctx)
	var snug_spread := Layout.value(lean["spread"], ctx)
	var score_row: Dictionary = rule["score"]
	var jitter := Layout.value(score_row["jitter"], ctx)
	var out_cost := Layout.value(score_row["seen"], ctx)
	var rest_share := Layout.value(score_row["rest"], ctx)
	var edge_cost := Layout.value(score_row["edge"], ctx)
	var edge_from := Layout.value(score_row["edge_from"], ctx)
	var side_cost := Layout.value(score_row["side"], ctx)
	var near := Layout.rect(score_row["near"], ctx)
	var tries := int(Layout.value(rule["tries"], ctx))
	var from := maxf(reach_all.position.y, back)
	var swept := gridded(Rect2(reach_all.position.x, from, reach_all.size.x, reach_all.end.y - from), SWEEP)
	var kinds: Array = []
	var rank: Array = []
	for it: Variant in items:
		var size: AABB = (it as Dictionary)["size"]
		var cls := String((it as Dictionary)["class"])
		if cls == String(rise.get("from", "")) and size.size.y >= rise_at:
			cls = String(rise["to"])
		kinds.append(cls)
		rank.append(float((classes[cls] as Dictionary)["rank"]) * 10.0 + size.size.x * size.size.z)
	var order: Array = range(items.size())
	order.sort_custom(func(a: int, b: int) -> bool: return float(rank[a]) < float(rank[b]))
	var taken := placed.duplicate()
	var results: Array = []
	var toward_k := 0
	for i: Variant in order:
		var it: Dictionary = items[i]
		var cls: Dictionary = classes[kinds[i]]
		var size: AABB = it["size"]
		var half := Vector2(size.size.x, size.size.z) * 0.5
		var mid := Vector2(size.position.x, size.position.z) + half
		var long := maxf(half.x, half.y) > long_by * maxf(minf(half.x, half.y), 1e-4)
		var shown: Rect2 = it.get("face", Rect2())
		var r: RandomNumberGenerator = it["rng"]
		var toward: Dictionary = cls.get("toward", {})
		var right := not toward.is_empty() and (first_right != (toward_k % 2 == 1))
		toward_k += int(not toward.is_empty())
		# the side this thing leans to: it lies on the other only when its own has no better place
		var leans_right := r.randf() < lean_share
		var band := Rect2()
		var zones_key := String(cls.get("keep_out", ""))
		if not toward.is_empty():
			var way: Dictionary = toward["right" if right else "left"]
			band = Layout.rect(way["band"], ctx)
			zones_key = String(way["keep_out"])
		var zones := Layout.keep_out(sets, zones_key, ctx)
		var snug: Dictionary = cls.get("snug", {})
		var show := bool(it.get("show", false))
		var avoid: Array = it.get("avoid", [])
		# a place tried: {} where it is not clear, else what it scores and how much of the thing is out of the frame
		var tried := func(at: Vector2, th: float) -> Dictionary:
			var foot := Layout.footprint(at, half + Vector2.ONE * gap * 0.5, th)
			var bare := Layout.footprint(at, half, th)
			for f: Variant in zones:
				if Layout.overlap(bare, f):
					return {}
			for f: Variant in avoid:
				if Layout.overlap(bare, f):
					return {}
			for f: Variant in taken:
				if Layout.overlap(foot, f):
					return {}
			var score := r.randf() * jitter
			var outside := 0.0
			if not toward.is_empty():
				score += at.distance_to(band.get_center())
			if toward.is_empty() or show:
				# out of the frame at all costs a step, and then by how much: wholly in it wherever there is room
				outside = 1.0 - Layout.area(Geometry2D.intersect_polygons(bare, seen)) / maxf(Layout.area([bare]), 1e-8)
				if shown.size.x > 0.0:
					# a face kept in the frame first, the rest of it after
					var seen_face := Layout.footprint(at + Layout.turned(shown.get_center() - mid, th), shown.size * 0.5, th)
					var rest := outside
					outside = 1.0 - Layout.area(Geometry2D.intersect_polygons(seen_face, seen)) \
						/ maxf(Layout.area([seen_face]), 1e-8)
					score += out_cost * rest_share * rest
				if toward.is_empty():
					score += Layout.gap_to(bare, near) + out_cost * outside + (edge_cost if outside > edge_from else 0.0) \
						+ (side_cost if (at.x > 0.0) != leans_right else 0.0)
				else:
					score += out_cost * outside + (edge_cost if outside > edge_from else 0.0)
			return {"score": score, "at": at, "turn": th, "foot": foot, "bare": bare, "outside": outside}
		var drawn := func(_k: int) -> Variant:
			# turned: a long thing mostly along the anchor's side, either end first; any other half the time square to it, and
			# half any way round
			var th := r.randf() * TAU
			if long and r.randf() >= askew:
				th = (PI * 0.5 if half.x > half.y else 0.0) + r.randf_range(-sway, sway) + (PI if r.randf() < 0.5 else 0.0)
			elif not long and r.randf() < square:
				th = PI * 0.5 * float(r.randi_range(0, 3)) + r.randf_range(-sway, sway)
			var reach := Vector2.ZERO
			for corner: Variant in [Vector2(half.x, half.y), Vector2(half.x, -half.y)]:
				var w := Layout.turned(corner, th)
				reach = reach.max(Vector2(absf(w.x), absf(w.y)))
			# mostly snug beside the anchor, on the side it leans to more often than not (round its band where it stands
			# round one), the rest anywhere it reaches
			var at := Vector2(r.randf_range(reach_all.position.x, reach_all.end.x), r.randf_range(reach_all.position.y,
				reach_all.end.y))
			var on_right := r.randf() < (lean_own if leans_right else lean_other)
			if r.randf() < snug_share:
				if not toward.is_empty():
					var around := band.grow(Layout.value(toward["room"], ctx))
					at = Vector2(r.randf_range(around.position.x, around.end.x), r.randf_range(around.position.y, around.end.y))
				elif on_right:
					at.x = Layout.value(snug["right"], ctx) + reach.x + snug_off + pow(r.randf(), 2.0) * snug_spread
				else:
					at.x = Layout.value(snug["left"], ctx) - reach.x - snug_off - pow(r.randf(), 2.0) * snug_spread
			return Vector3(at.x, at.y, th) if at.y >= back and reach_all.has_point(at) else null
		var weigh := func(p: Vector3) -> Dictionary: return tried.call(Vector2(p.x, p.y), p.z)
		var best := best_of(tries, drawn, weigh)
		if best.is_empty() or (show and float(best["outside"]) > 0.0):
			best = best_of(swept.size() * 2, func(k: int) -> Variant:
				return Vector3(swept[k / 2].x, swept[k / 2].y, PI * 0.5 * float(k % 2)), weigh, -INF, best)
		if best.is_empty():
			results.append({"i": i})
			continue
		taken.append(best["foot"])
		results.append({"i": i, "at": best["at"], "turn": best["turn"], "foot": best["foot"], "bare": best["bare"]})
	return results


# --- by a row of their own ---------------------------------------------------------------------------------------------

## Where a thing stands by its row [param row] of the recipe's `fit` row [param rule] (`rows`, each `{side, x, z}` and `turn` or
## `face` with `give`; `anywhere`): tried at places drawn from [param r] - across by `x` on its `side` (1 the side the surface
## is mirrored to by [param flip], -1 the other, 0 either, drawn), back by `z`, and once half the rule's `tries` are spent
## anywhere in its `anywhere` stretch where the row says so - each turned about up between its `turn` (degrees), or its `face`
## (a direction in its own space) turned to [param toward] give or take its `give`; on the surface at [param y]. Each place is
## weighed by [param misfit] (`(xf) -> float`, none where it fits): the first that fits, else the least bad. `{xf, bad}`.
static func fit_one(rule: Dictionary, row: Dictionary, r: RandomNumberGenerator, flip: float, y: float, toward: Vector2,
	ctx: Dictionary, misfit: Callable) -> Dictionary:
	var tries := int(Layout.value(rule["tries"], ctx))
	var anywhere: Array = rule["anywhere"]
	var side := int(row["side"])
	var xs := Vector2(Layout.value(row["x"][0], ctx), Layout.value(row["x"][1], ctx))
	var zs := Vector2(Layout.value(row["z"][0], ctx), Layout.value(row["z"][1], ctx))
	var got := best_of(tries, func(t: int) -> Variant:
		var sgn := flip * float(side) if side != 0 else (1.0 if r.randf() < 0.5 else -1.0)
		var cand := Vector2(sgn * r.randf_range(xs.x, xs.y), r.randf_range(zs.x, zs.y))
		if t >= tries / 2 and bool(row.get("anywhere", false)):
			cand = Vector2(r.randf_range(Layout.value(anywhere[0][0], ctx), Layout.value(anywhere[0][1], ctx)),
				r.randf_range(Layout.value(anywhere[1][0], ctx), Layout.value(anywhere[1][1], ctx)))
		return Transform3D(Basis(Vector3.UP, deg_to_rad(Layout.yaw_at(row, cand, toward, r, ctx))), Vector3(cand.x, y, cand.y)),
		func(xf: Transform3D) -> Dictionary: return {"score": float(misfit.call(xf)), "xf": xf}, 0.0)
	return {"xf": got.get("xf", Transform3D()), "bad": float(got.get("score", INF))}


# --- spread, each by its own number ------------------------------------------------------------------------------------

## THINGS SPREAD OVER A TOP ([SetPart], a thing's `spread`): each takes, of the spots its own number draws, the one farthest from
## what stands there already, so one added after moves none. A rule with a `pull` has each prefer, of spots with room enough, the
## one nearer the first stretch kept clear; a thing taller than the rule's `low` keeps out of the strip between a clear stretch
## and the viewer.

## Spots drawn for a thing, and how far from its nearest neighbor one need be to be as good as any where the rule writes no
## `room` (m).
const TRIES := 240
const FAR := 0.22
## The share of the rule's `room` a pulled thing wants, drawn between these by its number.
const ROOM_LEAST := 0.5
const ROOM_MOST := 1.6
## What a spot in another thing or a stretch kept clear loses against any clear one.
const IN_ANOTHER := 100.0


## A thing's `spread` as it is written ([param told]: `over` and `clear` as `[x0, z0, x1, z1]`, `clear` one or a list, `gap`,
## `low`, `room`: how far from its nearest neighbor a spot need be to be as good as any, `pull`: how much room a thing gives up
## to stand a meter nearer the middle) made a rule: `{over: Rect2, clear: Array[Rect2], gap, low, room, pull, toward: Rect2,
## tops}` - [param ground] the set's surfaces ([Resting]), of which those with an outline are the `tops` a thing must stand
## wholly on.
static func spread_rule(told: Dictionary, ground: Array) -> Dictionary:
	var clear: Array[Rect2] = []
	var c: Variant = told.get("clear", [])
	if c is Array and not (c as Array).is_empty():
		for one: Variant in (c if (c as Array)[0] is Array else [c]):
			clear.append(_stretch(one))
	var over := _stretch(told.get("over", [-0.5, -0.5, 0.5, 0.5]))
	return {"over": over, "clear": clear, "gap": float(told.get("gap", 0.02)),
		"low": float(told.get("low", 0.0)), "room": maxf(float(told.get("room", FAR)), 0.0),
		"pull": maxf(float(told.get("pull", 0.0)), 0.0),
		"toward": clear[0] if not clear.is_empty() else Rect2(over.get_center(), Vector2.ZERO),
		"tops": ground.filter(func(s: Dictionary) -> bool: return not (s.get("outline", PackedVector2Array()) as PackedVector2Array).is_empty())}


static func _stretch(v: Variant) -> Rect2:
	var a: Array = v if v is Array and (v as Array).size() == 4 else [0.0, 0.0, 0.0, 0.0]
	return Rect2(float(a[0]), float(a[1]), float(a[2]) - float(a[0]), float(a[3]) - float(a[1])).abs()


## Where a thing whose footprint is [param foot] (about its own place) and which stands [param high] tall stands by [param rule]
## ([method spread_rule]) among the footprints [param taken], drawn with [param number]: its place across and toward the viewer.
## Where no spot is clear of them all, the one least in them.
static func spread(foot: Rect2, high: float, rule: Dictionary, taken: Array, number: int) -> Vector2:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var over: Rect2 = rule["over"]
	var gap := float(rule["gap"])
	var pull := float(rule.get("pull", 0.0))
	var toward: Rect2 = rule.get("toward", Rect2(over.get_center(), Vector2.ZERO))
	var room := float(rule.get("room", FAR))
	if pull > 0.0:
		room *= rng.randf_range(ROOM_LEAST, ROOM_MOST)
	var kept: Array = (rule["clear"] as Array).duplicate()
	if high > float(rule["low"]) and float(rule["low"]) > 0.0:
		for c: Rect2 in rule["clear"]:
			kept.append(Rect2(c.position.x, c.end.y, c.size.x, maxf(over.end.y - c.end.y, 0.0)))
	var got := best_of(TRIES, func(_k: int) -> Variant:
		return Vector2(rng.randf_range(over.position.x - foot.position.x, over.end.x - foot.end.x),
			rng.randf_range(over.position.y - foot.position.y, over.end.y - foot.end.y)),
		func(p: Vector2) -> Dictionary:
			var here := Rect2(foot.position + p, foot.size)
			if not on_tops(here, rule["tops"]):
				return {}
			var near := INF
			for t: Variant in kept:
				near = minf(near, apart(here, t))
			for t: Variant in taken:
				near = minf(near, apart(here, t))
			# (a spot in another thing is worse than any clear one, however near the middle)
			return {"at": p, "score": pull * maxf(apart(here, toward), 0.0) + (IN_ANOTHER if near < gap else 0.0)
				- minf(near - gap, room)},
		-room if pull <= 0.0 else -INF)
	return got.get("at", over.get_center())


## How far apart rectangles [param a] and [param b] are (m): below 0, how far one is in the other.
static func apart(a: Rect2, b: Rect2) -> float:
	var dx := maxf(a.position.x - b.end.x, b.position.x - a.end.x)
	var dy := maxf(a.position.y - b.end.y, b.position.y - a.end.y)
	if dx > 0.0 and dy > 0.0:
		return Vector2(dx, dy).length()
	return maxf(dx, dy)


## Whether every corner of [param r] is over one of [param tops] (surfaces with outlines; none: anywhere).
static func on_tops(r: Rect2, tops: Array) -> bool:
	if tops.is_empty():
		return true
	for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		if not tops.any(func(s: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(corner, s["outline"])):
			return false
	return true

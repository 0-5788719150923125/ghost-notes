extends RefCounted
class_name LayoutPlacer

## LayoutPlacer - things stood one by one on a surface by a recipe's `place` row ([Layout]): Layout's primitives that remember
## what already stands, so each thing stands clear of the ones before it. Each thing ([Props]: built, its node free) stands by
## the first of these that applies ([method place]):
## - `drape`: a strand laid across the surface where it is written ([method _drape]), moved as its group's written thing moves,
##   the stretches it covers kept out for the rest.
## - `written`: where its `at` says, turned by its `turn` and sized by its `scale` ([method stand_at]); where it may not stand
##   there, at the nearest spot where it may, `step` by `step` out to `most` (meters), or left off.
## - `zones`: room found in the zone its `place` names, a group together ([method stand]): the best spot on a grid over the
##   surface, at full size or a little smaller - aimed where this episode's habit puts its zone, clear of what stands, in the
##   lens, a lit thing behind the flame line and on dark ground.
## - `rest`: on or in another (its `on`, [method rest_on]), on the highest face of that thing under its foot, so on a book's
##   cover, a box's lid or the floor of an open box or dish alike ([method faces_of], [method rest_height]).
##
## What a surface hands is its recipe's names ([method begin]), read through the row's own keys: `surface` (the outline things
## keep in from, [method Tables.top_outline]), `origin` (where a written `at` is measured from, meters), `camera` and `fov` (the
## lens things stand in), `keep_out` (rects where nothing may stand), `aims` (`{zone: [x, z]}`), `layers` (outlines a foot
## should not straddle), `seed` (the habit's), `heat` (`(at) -> float`, how hot the ground is lit at a point) and every name a
## term of the row asks. Nothing here reads a surface's owner: a table, a desk and Dispatch hand theirs alike. Built off the
## tree (a worker builds it): no node it touches is in a tree.
##
## What stood is kept ([member on_table], [member standing]) for the light, a wash and a blueprint to read, and handed to its
## owner to dress in the order it stood ([method take_placed]).
##
## Test: tests/world/table_place_check.gd, tests/world/written_place_check.gd, tests/world/rest_on_check.gd.

## What a thing set on another rests on ([method faces_of]): its faces that lie flatter than this (the share of their normal that
## is up or down - 0.5 is a 60 degree slope), and how far in toward its middle a foot is sampled ([method rest_points]), so the
## rim of an open thing beside the foot is not taken for what is under it.
const REST_FLAT := 0.5
const REST_IN := 0.85
## How far a thing sliding across the surface keeps from a standing thing's foot (meters): each foot is kept grown by it.
const FOOT_MARGIN := 0.004

## The recipe's `place` row and the names its surface hands ([method begin]).
var rule := {}
var names := {}
## The node things stand under, and a breath for a long loop: handed by the owner.
var root: Node3D = null
var breathe := Callable()

var standing: Array = []             # what stands: convex feet (x by z), grown by FOOT_MARGIN, for a wash to go round
var standing_c := PackedVector2Array()   # ...their middles
var standing_r := PackedFloat32Array()   # ...and how far they reach from them
# what stood: [{name, group, place, node, outline, bb, rect, foot, box, lit, lights, meshes, written, moved, why, on, base}]
var on_table: Array = []
var unstood: Array = []              # things written where they stand that found no room near it: [{name, written, why}]
var _habit := {}                     # how this episode's things are set out (_habit_of)
var _layer_os: Array = []
var _group_strands := {}             # each group's draped strands' pieces ({group: [Rect2]}): kept out for every other group
var _placed: Array = []              # what stood since its owner last took it ([method take_placed])


## A new surface by the recipe [param key]'s `place` row, handed [param handed] (its names): nothing stands on it yet.
func begin(key: String, handed: Dictionary) -> void:
	rule = Layout.recipe(key).get("place", {})
	names = handed
	_layer_os = names.get(String(rule.get("layers", "layers")), [])
	standing = []
	standing_c = PackedVector2Array()
	standing_r = PackedFloat32Array()
	on_table = []
	unstood = []
	_placed = []
	_group_strands = {}
	_habit = {}


## What the row names under [param key] ([param fallback] where the row does not say), as its surface handed it.
func _named(key: String, fallback := "") -> Variant:
	return names[String(rule.get(key, fallback if not fallback.is_empty() else key))]


## The surface's outline ([method Tables.top_outline]).
func surface() -> Dictionary:
	return _named("surface")


## Where each thing stands, by the first primitive that applies to it (the header): the draped first, then the written in the
## order written, then the rest in their zones - things that share a group together, the group's tallest first, as near its
## zone's aim as there is room, the rest round it, the shorter toward the viewer; the biggest groups choose first - and last
## what rests on another, each after what it rests on. A thing with no room is left off (its node freed), said in the log.
func place(things: Array, built: Array, rng: RandomNumberGenerator) -> void:
	var keep_out: Array = (_named("keep_out") as Array).duplicate()
	_group_strands = {}
	_habit = _habit_of(int(_named("seed")))
	var said := String(rule.get("said", "ghost: layout"))
	# The draped first: where they lie is written, and the rest stand clear of them - each moved as its group's written thing will
	# be
	var shift := _strand_moves(things, built, keep_out)
	for i in things.size():
		if Props.draped(things[i]):
			_drape(things[i], built[i], keep_out, shift.get(String((things[i] as Dictionary).get("group", "")), Vector2.ZERO))
	# ...then the written, each where it was written
	for i in things.size():
		if Props.draped(things[i]) or not (things[i] as Dictionary).has("at") or (things[i] as Dictionary).has("on"):
			continue
		if not stand_at(things[i], built[i], _group_of(things[i], i), keep_out):
			print("%s - no room for %s near where it was written"
				% [said, String((things[i] as Dictionary).get("name", "a thing"))])
			((built[i] as Dictionary)["node"] as Node).free()
	var groups := {}
	for i in things.size():
		if Props.draped(things[i]) or (things[i] as Dictionary).has("at") or (things[i] as Dictionary).has("on"):
			continue
		var key := _group_of(things[i], i)
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(i)
	var area := func(members: Array) -> float:
		var s := 0.0
		for i: Variant in members:
			var box: AABB = (built[i] as Dictionary)["size"]
			s += box.size.x * box.size.z
		return s
	var order: Array = groups.keys()
	order.sort_custom(func(a: Variant, b: Variant) -> bool: return float(area.call(groups[a])) > float(area.call(groups[b])))
	for key: Variant in order:
		var members: Array = groups[key]
		members.sort_custom(func(a: int, b: int) -> bool:
			return ((built[a] as Dictionary)["size"] as AABB).size.y > ((built[b] as Dictionary)["size"] as AABB).size.y)
		var anchor := {}
		for i: Variant in members:
			var stood := stand(things[i], built[i], String(key), anchor, keep_out, rng)
			if stood.is_empty():
				print("%s - no room for %s" % [said, String((things[i] as Dictionary).get("name", "a thing"))])
				((built[i] as Dictionary)["node"] as Node).free()
			elif anchor.is_empty():
				anchor = stood
	# ...and last what rests on or in another, each after what it rests on
	for i: Variant in resting_order(things, int(Layout.value(_rest_row().get("stack_most", 4), names))):
		var t: Dictionary = things[i]
		var g := _group_of(t, i)
		var sup := _stood(String(t["on"]))
		var ok := false
		if not sup.is_empty():
			ok = rest_on(t, built[i], sup, g, keep_out)
		elif t.has("at"):
			# what it rests on is not standing: it stands where it is written
			ok = stand_at(t, built[i], g, keep_out)
		else:
			ok = not stand(t, built[i], g, {}, keep_out, rng).is_empty()
		if not ok:
			print("%s - no room for %s on %s" % [said, String(t.get("name", "a thing")), String(t["on"])])
			((built[i] as Dictionary)["node"] as Node).free()


## Thing [param t]'s group, or one of its own by its index [param i].
static func _group_of(t: Dictionary, i: int) -> String:
	var g := String(t.get("group", ""))
	return g if not g.is_empty() else "#%d" % i


func _rest_row() -> Dictionary:
	return rule.get("rest", {})


## The things of [param things] that rest on another, by their places in it: each after what it rests on, so a stack is built
## from the bottom - counted at most [param most] high.
static func resting_order(things: Array, most: int) -> Array:
	var by_name := {}
	for t: Variant in things:
		by_name[String((t as Dictionary).get("name", ""))] = t
	var high := func(t: Dictionary) -> int:
		var n := 0
		var cur: Variant = t
		while cur is Dictionary and (cur as Dictionary).has("on") and n <= most:
			n += 1
			cur = by_name.get(String((cur as Dictionary)["on"]))
		return n
	var out: Array = []
	for i in things.size():
		if (things[i] as Dictionary).has("on") and not Props.draped(things[i]):
			out.append(i)
	out.sort_custom(func(a: int, b: int) -> bool:
		var ha: int = high.call(things[a])
		var hb: int = high.call(things[b])
		return ha < hb or (ha == hb and a < b))
	return out


## What stood under the name [param name] ([member on_table]), {} where nothing did.
func _stood(name: String) -> Dictionary:
	for i in range(on_table.size() - 1, -1, -1):
		if String((on_table[i] as Dictionary)["name"]) == name:
			return on_table[i]
	return {}


## This episode's habit (the `zones` row's `habit`), from its own die so no other draw moves: `push` - how far out to the sides
## its things lean (0 keeps the zones' own aims) - and `salt`, each group's own step off its zone's aim by the group's name.
func _habit_of(seed: int) -> Dictionary:
	var h: Dictionary = (rule.get("zones", {}) as Dictionary).get("habit", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, String(h.get("salt", "habit"))])
	return {"push": pow(rng.randf(), Layout.value(h.get("power", 1.0), names)), "salt": rng.randi()}


## Where group [param group] of zone [param zone] aims: the zone's aim (`aims`, the row's `zone_else` where it names none),
## pushed out to its side by the habit and wandered off by the group's own step - a zone aimed at the middle pushed by the
## habit's `middle` share, a zone of `still` not at all.
func _habit_aim(zone: String, group: String) -> Vector2:
	var zr: Dictionary = rule["zones"]
	var aims: Dictionary = _named("aims")
	var aim: Vector2 = aims[zone] if aims.has(zone) else aims[String(zr["zone_else"])]
	if _habit.is_empty():
		return aim
	var h: Dictionary = zr["habit"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(_habit["salt"]), group])
	var wander: Array = h["wander"]
	var step := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) \
		* Vector2(Layout.value(wander[0], names), Layout.value(wander[1], names))
	var within := Layout.value(h["middle_within"], names)
	var side := signf(aim.x) if absf(aim.x) > within else (-1.0 if rng.randf() < 0.5 else 1.0)
	var push := float(_habit["push"]) * Layout.value(h["push"], names) * (0.0 if zone in (h.get("still", []) as Array)
		else (Layout.value(h["middle"], names) if absf(aim.x) < within else 1.0))
	return aim + step + Vector2(side * push, 0.0)


## How much worse a spot is for a foot [param bb] (x by z) that crosses a layer's edge (the `zones` row's `straddle`: its cost,
## a third of it for a thing wider than its `big`).
func _straddle(bb: Rect2, cost: float, big: float) -> float:
	var pts := [bb.position, bb.end, Vector2(bb.position.x, bb.end.y), Vector2(bb.end.x, bb.position.y), bb.get_center()]
	for o: Variant in _layer_os:
		var inside := 0
		for q: Variant in pts:
			inside += 1 if Tables.sdf(o, q) < 0.0 else 0
		if inside > 0 and inside < pts.size():
			return cost * (1.0 / 3.0 if maxf(bb.size.x, bb.size.y) > big else 1.0)
	return 0.0


## THING [param t] (its strand laid `drape`) with the ground it falls over: the surface's edge ([method Tables.sdf]), the origin
## its path is written from, and the floor.
func grounded(t: Dictionary) -> Dictionary:
	var out := t.duplicate(true)
	var o := surface()
	var ground := {"sdf": func(p: Vector2) -> float: return Tables.sdf(o, p),
		"normal": func(p: Vector2) -> Vector2: return Tables.normal(o, p),
		"origin": _named("origin"), "drop": Tables.DROP_MOST}
	for p: Variant in out["parts"]:
		(p as Dictionary)["ground"] = ground
	return out


## A strand draped across the surface ([param t], built as [param b] in the surface's own space): laid where it was written, moved
## by [param by] (as its group's written thing will be moved, [method _strand_moves]) where that runs into no [param keep_out] -
## unless it runs there as written too, when it is left off - and the stretches it covers kept out for the things that stand
## after it.
func _drape(t: Dictionary, b: Dictionary, keep_out: Array, by := Vector2.ZERO) -> void:
	var node: Node3D = b["node"]
	var line := PackedVector2Array()
	for m: Variant in b["meshes"]:
		var arr := ((m as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in range(0, vs.size(), 7):
			if vs[i].y > -0.01:
				line.append(Vector2(vs[i].x, vs[i].z) + by)
	var pieces: Array = []
	var cell := 0.06
	var cells := {}
	for q in line:
		var c := Vector2i(floori(q.x / cell), floori(q.y / cell))
		if not cells.has(c):
			cells[c] = Rect2(q, Vector2.ZERO)
		cells[c] = (cells[c] as Rect2).expand(q)
	for c: Variant in cells:
		pieces.append((cells[c] as Rect2).grow(0.004))
	for r: Variant in pieces:
		for k: Variant in keep_out:
			if (r as Rect2).intersects(k as Rect2):
				if by != Vector2.ZERO:
					_drape(t, b, keep_out)
					return
				print("%s - %s %s; left off" % [String(rule.get("said", "ghost: layout")), String(t.get("name", "a strand")),
					_why("drape_kept_out")])
				node.free()
				return
	var bb := Rect2()
	for r: Variant in pieces:
		bb = (r as Rect2) if bb.size == Vector2.ZERO else bb.merge(r as Rect2)
	var flat := b.duplicate()
	flat["foot"] = PackedVector2Array()
	put(t, flat, {"at": by, "rect": Rect2(), "bb": bb, "outline": PackedVector2Array()}, Basis(), "")
	keep_out.append_array(pieces)
	# (its own group's things may stand on it: the spool the thread comes off)
	var g := String(t.get("group", ""))
	if not g.is_empty():
		(_group_strands.get_or_add(g, []) as Array).append_array(pieces)


## The reason the row's `why` gives under [param key], as a blueprint says it.
func _why(key: String) -> String:
	return String((rule.get("why", {}) as Dictionary).get(key, key))


## One thing stood in its zone (the `zones` row): the best free spot for [param t] (built as [param b]) on a grid over the
## surface, at each of the row's `sizes` in turn. Every spot keeps its foot in from the surface's edge ([constant
## Tables.THING_EDGE]), off [param keep_out], clear of what already stands (by `gap`, or `group_gap` within its own group), in
## front of the zone's `front` line (a low thing's `low` one, a lit thing's no nearer than its `lit_front`), and in the lens: its
## projected box never cut by the frame's top, with at least `seen.least` of it visible. A lit thing first seeks a whole view;
## if none fits, its sides may be cut while every flame stays in view. Between groups, things do not overlap in the picture.
## Scored by the `score` row: aimed where the episode's habit puts its zone ([method _habit_aim]) or beside its group's first
## ([param anchor]), a shorter thing of a group toward the viewer, a lit one by dark ground (`heat`), off a layer's edge
## ([method _straddle]) and out of the `workspace`. The spot chosen ({at, k, height}), or empty when there is none.
func stand(t: Dictionary, b: Dictionary, group: String, anchor: Dictionary, keep_out: Array,
		rng: RandomNumberGenerator, edge_light := false) -> Dictionary:
	var zr: Dictionary = rule["zones"]
	var seen_row: Dictionary = zr["seen"]
	var sc: Dictionary = zr["score"]
	var box: AABB = b["size"]
	var lit := not (b["wicks"] as Array).is_empty()
	var turn_jitter := Layout.value(zr["turn_jitter"], names)
	var yaw := deg_to_rad(float(t.get("turn", 0.0)) + rng.randf_range(-turn_jitter, turn_jitter))
	var zone := String(t.get("place", String(zr["zone_else"])))
	var aim := _habit_aim(zone, group)
	var fronts: Dictionary = zr["front"]
	var front := Layout.value(fronts[zone] if fronts.has(zone) else zr["front_else"], names)
	# a LOW thing may lie nearer the viewer, where it hides nothing behind it
	var low: Dictionary = zr["low"]
	if box.size.y < Layout.value(low["under"], names):
		front = Layout.value(low["front"], names)
	if lit:
		front = minf(front, Layout.value(zr["lit_front"], names))
	var outline: PackedVector2Array = b["outline"]
	var top_o := surface()
	var top_center: Vector2 = top_o["center"]
	var top_half: Vector2 = top_o["half"]
	var shot := Rect2(0.0, 0.0, 1.0, 1.0)
	var workspace := Layout.rect((sc["workspace"] as Dictionary)["rect"], names)
	var workspace_cost := Layout.value((sc["workspace"] as Dictionary)["cost"], names)
	var gap := Layout.value(rule["gap"], names)
	var group_gap := Layout.value(rule["group_gap"], names)
	var grid := Layout.value(zr["grid"], names)
	var jitter := Layout.value(zr["jitter"], names)
	var seen_least := Layout.value(seen_row["least"], names)
	var seen_top := Layout.value(seen_row["top"], names)
	var lit_bottom := Layout.value(seen_row["lit_bottom"], names)
	var lit_x: Array = seen_row["lit_x"]
	var lit_left := Layout.value(lit_x[0], names)
	var lit_right := Layout.value(lit_x[1], names)
	var apart := Layout.value(seen_row["apart"], names)
	var hidden_most := Layout.value(seen_row["hidden_most"], names)
	var hidden_cost := Layout.value(sc["hidden"], names)
	var aim_cost := Layout.value(sc["aim"], names)
	var anchor_cost := Layout.value(sc["anchor"], names)
	var behind := Layout.value(sc["behind"], names)
	var behind_most := Layout.value(sc["behind_most"], names)
	var heat_row: Dictionary = sc["heat"]
	var heat: Callable = names[String(heat_row["at"])]
	var heat_key := Layout.value(heat_row["key"], names)
	var heat_most := Layout.value(heat_row["most"], names)
	var heat_cost := Layout.value(heat_row["cost"], names)
	var straddle_row: Dictionary = sc["straddle"]
	var straddle := Layout.value(straddle_row["cost"], names)
	var straddle_big := Layout.value(straddle_row["big"], names)
	var spread := Layout.value(sc["jitter"], names)
	var cam: Transform3D = _named("camera")
	var fov := float(_named("fov"))
	for kk: Variant in zr["sizes"]:
		var k := Layout.value(kk, names)
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(k, k, k))
		var shape := PackedVector2Array()
		for q in outline:
			var w := basis * Vector3(q.x, 0.0, q.y)
			shape.append(Vector2(w.x, w.z))
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q in shape:
			lo = lo.min(q)
			hi = hi.max(q)
		var corners := PackedVector3Array()
		for cx: Variant in [box.position.x, box.end.x]:
			for cy: Variant in [box.position.y, box.end.y]:
				for cz: Variant in [box.position.z, box.end.z]:
					corners.append(basis * Vector3(cx, cy, cz))
		var best := {}
		var best_score := -INF
		var cam_inv := cam.affine_inverse()
		var lens := Cameras.lens(fov)
		var z := top_center.y - top_half.y
		while z <= front:
			var x := top_center.x - top_half.x
			while x <= top_center.x + top_half.x:
				breathe.call()
				var at := Vector2(x + rng.randf_range(-jitter, jitter), z + rng.randf_range(-jitter, jitter))
				x += grid
				var bb := Rect2(lo + at, hi - lo)
				# The actual top, including its side margins, is available. Its outline below keeps
				# every foot safely in from the rim; the picture test decides what the viewer sees.
				if Tables.sdf(top_o, bb.position) > -Tables.THING_EDGE or Tables.sdf(top_o, bb.end) \
					> -Tables.THING_EDGE \
						or Tables.sdf(top_o, Vector2(bb.position.x, bb.end.y)) > -Tables.THING_EDGE \
						or Tables.sdf(top_o, Vector2(bb.end.x, bb.position.y)) > -Tables.THING_EDGE:
					continue
				# the outline itself only where the boxes meet: most spots are judged by box alone
				var placed := PackedVector2Array()
				var clear := true
				for r: Variant in keep_out:
					if (r as Rect2).intersects(bb):
						if placed.is_empty():
							placed = Geo.moved(shape, at)
						if Geo.within(placed, Geo.of_rect(r as Rect2), 0.0):
							clear = false
							break
				if not clear:
					continue
				for th: Variant in on_table:
					var g := group_gap if String((th as Dictionary)["group"]) == group else gap
					if ((th as Dictionary)["bb"] as Rect2).grow(g).intersects(bb):
						if placed.is_empty():
							placed = Geo.moved(shape, at)
						if Geo.within(placed, (th as Dictionary)["outline"], g):
							clear = false
							break
				if not clear:
					continue
				var rect := Cameras.screen_rect(corners, Vector3(at.x, 0.0, at.y), cam_inv, lens)
				var seen := rect.intersection(shot)
				# Never cut by the frame's TOP: that reads as a thing standing in the room. Lit things
				# seek a whole view first; everything may run off a side if enough of it remains visible.
				if rect.position.y < seen_top:
					continue
				if seen.get_area() < rect.get_area() * seen_least:
					continue
				if lit:
					if rect.end.y > lit_bottom:
						continue
					if not edge_light and (rect.position.x < lit_left or rect.end.x > lit_right):
						continue
					if edge_light:
						var wick_seen := true
						for wick: Variant in b["wicks"]:
							var flame: Variant = Cameras.project(cam, fov, basis * (wick as Vector3) + Vector3(at.x, 0.0, at.y))
							if flame == null or (flame as Vector2).x < lit_left or (flame as Vector2).x > lit_right:
								wick_seen = false
								break
						if not wick_seen:
							continue
				# not in front of another in the picture: apart between groups, and within one only a
				# little in front - a group seen one thing through another reads as a stack
				var hidden := 0.0
				for th: Variant in on_table:
					var other: Rect2 = ((th as Dictionary)["rect"] as Rect2).intersection(shot)
					if String((th as Dictionary)["group"]) != group:
						if other.grow(apart).intersects(seen):
							clear = false
							break
					elif other.intersects(seen):
						hidden = maxf(hidden, other.intersection(seen).get_area()
							/ maxf(minf(other.get_area(), seen.get_area()), 1e-6))
				if not clear or hidden > hidden_most:
					continue
				var score := -hidden * hidden_cost
				if anchor.is_empty():
					score -= at.distance_to(aim) * aim_cost
				else:
					var ap: Vector2 = anchor["at"]
					score -= at.distance_to(ap) * anchor_cost
					# a shorter thing in a group stands toward the viewer, a taller one behind
					if box.size.y * k < float(anchor["height"]):
						score += clampf((at.y - ap.y) * behind, -behind_most, behind_most)
				if lit:
					# by dark ground, where it can burn as the key: by pale, its light is held down
					score -= heat_cost * maxf(0.0, heat.call(Vector3(at.x, 0.0, at.y)) * heat_key / heat_most - 1.0)
				score -= _straddle(bb, straddle, straddle_big)
				if bb.intersects(workspace):
					score -= workspace_cost
				score += rng.randf() * spread
				if score > best_score:
					best_score = score
					best = {"at": at, "rect": rect, "bb": bb, "outline": placed if not placed.is_empty()
						else Geo.moved(shape, at)}
			z += grid
		if not best.is_empty():
			put(t, b, best, basis, group)
			return {"at": best["at"], "height": box.size.y * k, "k": k}
	if lit and not edge_light:
		return stand(t, b, group, anchor, keep_out, rng, true)
	return {}


## The `written` row's number [param key].
func _written(key: String) -> float:
	return Layout.value((rule["written"] as Dictionary)[key], names)


## Written thing [param t]'s `at` (centimeters from the surface's origin) on the surface, meters.
func _written_at(t: Dictionary) -> Vector2:
	var cm: Array = t["at"]
	var origin: Vector2 = _named("origin")
	return origin + Vector2(float(cm[0]), float(cm[1])) * 0.01


## One thing stood where it was written (the `written` row): [param t]'s `at`, turned by its `turn` and sized by its `scale` -
## exactly, with no hand's jitter. A spot where it may not stand ([method _spot_trouble]) moves it to the nearest where it may,
## the move and its reason kept for the blueprint; false, and kept in [member unstood], when none is within reach. Whether the
## camera sees it whole, or sees it in front of another thing, is its writer's to judge.
func stand_at(t: Dictionary, b: Dictionary, group: String, keep_out: Array) -> bool:
	var box: AABB = b["size"]
	var lit := not (b["wicks"] as Array).is_empty()
	var k := float(t.get("scale", 1.0))
	var basis := Basis(Vector3.UP, deg_to_rad(float(t.get("turn", 0.0)))).scaled(Vector3(k, k, k))
	var shape := Geo.turned(b["outline"], basis)
	var found := _nearest_spot(t, shape, lit, keep_out, group)
	var want: Vector2 = found["want"]
	var spot: Vector2 = found["spot"]
	var why := String(found["why"])
	if spot.x == INF:
		unstood.append({"name": String(t.get("name", "")), "written": want, "why": why})
		return false
	var placed := Geo.moved(shape, spot)
	put(t, b,
		{"at": spot, "outline": placed, "bb": Geo.bounds(placed), "rect": _rect_at(box, basis, Vector3(spot.x, 0.0, spot.y)),
		"written": want, "moved": spot.distance_to(want), "why": why}, basis, group)
	return true


## Where box [param box], turned and sized by [param basis] and standing at [param at], is in the picture (0..1 each way).
func _rect_at(box: AABB, basis: Basis, at: Vector3) -> Rect2:
	var corners := PackedVector3Array()
	for cx: Variant in [box.position.x, box.end.x]:
		for cy: Variant in [box.position.y, box.end.y]:
			for cz: Variant in [box.position.z, box.end.z]:
				corners.append(basis * Vector3(cx, cy, cz))
	var cam: Transform3D = _named("camera")
	return Cameras.screen_rect(corners, at, cam.affine_inverse(), Cameras.lens(float(_named("fov"))))


## Where written thing [param t] (its foot [param shape], turned and sized; [param lit] where it burns) may stand nearest where it
## is written: `{want, spot, why}` - `spot` INF where nowhere within reach, `why` what stopped it where it was written ("" for
## nothing).
func _nearest_spot(t: Dictionary, shape: PackedVector2Array, lit: bool, keep_out: Array, group := "") -> Dictionary:
	var want := _written_at(t)
	var why := ""
	var spot := Vector2(INF, INF)
	var most := _written("most")
	var step := _written("step")
	var r := 0.0
	while r <= most + 1e-6 and spot.x == INF:
		var n := 1 if r == 0.0 else maxi(8, ceili(TAU * r / step))
		for i in n:
			breathe.call()
			var at := want + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r
			var trouble := _spot_trouble(Geo.moved(shape, at), lit, at, keep_out, group)
			if trouble.is_empty():
				spot = at
				break
			if r == 0.0:
				why = trouble
		r += step
	return {"want": want, "spot": spot, "why": why}


## How far each group's draped strands are moved before they are laid: as far as the group's first written thing will be moved off
## where it is written - asked while nothing stands yet, so only [param keep_out], the surface's edge and a flame's place move it
## - so a strand written beside a thing of its group (a thread off its spool) stays on it. `{group: Vector2}`, a group whose thing
## stands where written left out.
func _strand_moves(things: Array, built: Array, keep_out: Array) -> Dictionary:
	var want := {}
	for i in things.size():
		if Props.draped(things[i]):
			var g := String((things[i] as Dictionary).get("group", ""))
			if not g.is_empty():
				want[g] = true
	var out := {}
	for i in things.size():
		var t: Dictionary = things[i]
		var g := String(t.get("group", ""))
		if not want.has(g) or out.has(g) or Props.draped(t) or not t.has("at") or t.has("on"):
			continue
		var b: Dictionary = built[i]
		var k := float(t.get("scale", 1.0))
		var basis := Basis(Vector3.UP, deg_to_rad(float(t.get("turn", 0.0)))).scaled(Vector3(k, k, k))
		var found := _nearest_spot(t, Geo.turned(b["outline"], basis), not (b["wicks"] as Array).is_empty(), keep_out)
		var spot: Vector2 = found["spot"]
		if spot.x != INF and spot.distance_to(found["want"]) > 1e-6:
			out[g] = spot - (found["want"] as Vector2)
	return out


## Why a foot [param placed] (convex, on the surface) may not stand where it is, "" when it may: a flame in front of the `written`
## row's `flame_line` ([param lit], its middle at [param at]), off the surface ([constant Tables.THING_EDGE] in from its edge), in
## [param keep_out] (but a strand of its own [param group]'s), or in what already stands (the row's `gap`).
func _spot_trouble(placed: PackedVector2Array, lit: bool, at: Vector2, keep_out: Array, group := "") -> String:
	if lit and at.y > _written("flame_line"):
		return _why("flame")
	var top_o := surface()
	for q in placed:
		if Tables.sdf(top_o, q) > -Tables.THING_EDGE:
			return _why("edge")
	var bb := Geo.bounds(placed)
	var own: Array = _group_strands.get(group, [])
	for r: Variant in keep_out:
		if (r as Rect2).intersects(bb) and Geo.within(placed, Geo.of_rect(r as Rect2), 0.0) and not own.has(r):
			return _why("kept_out")
	var gap := _written("gap")
	for th: Variant in on_table:
		if ((th as Dictionary)["bb"] as Rect2).grow(gap).intersects(bb) \
				and Geo.within(placed, (th as Dictionary)["outline"], gap):
			return _why("in") % String((th as Dictionary)["name"])
	return ""


## Thing [param t] (built as [param b]) set on or in [param sup] (what stood under its `on`, [member on_table]): at its `at` where
## it is written, else over the middle of [param sup], turned by its `turn` and sized by its `scale`, resting on the highest face
## of [param sup] under its foot ([method rest_height]). A spot where it may not rest ([method _rest_trouble]) moves it to the
## nearest where it may, as [method stand_at] moves a thing; false, and kept in [member unstood], when none is within reach.
func rest_on(t: Dictionary, b: Dictionary, sup: Dictionary, group: String, keep_out: Array) -> bool:
	var box: AABB = b["size"]
	var lit := not (b["wicks"] as Array).is_empty()
	var k := float(t.get("scale", 1.0))
	var basis := Basis(Vector3.UP, deg_to_rad(float(t.get("turn", 0.0)))).scaled(Vector3(k, k, k))
	var written := t.get("at") is Array
	var want := Geo.centroid(sup["outline"])
	if written:
		want = _written_at(t)
	var sup_node: Node3D = sup["node"]
	var faces := faces_of(sup_node, sup_node.transform, sup["meshes"])
	var below := {}
	var cur := sup
	while not cur.is_empty() and not below.has(String(cur["name"])):
		below[String(cur["name"])] = true
		cur = _stood(String(cur.get("on", "")))
	var shape := Geo.turned(b["outline"], basis)
	var foot := Geo.turned(b["foot"], basis)
	if foot.size() < 3:
		foot = shape
	var pts := rest_points(foot)
	var why := ""
	var spot := Vector2(INF, INF)
	var base := 0.0
	var most := _written("most")
	var step := _written("step")
	var r := 0.0
	while r <= most + 1e-6 and spot.x == INF:
		var n := 1 if r == 0.0 else maxi(8, ceili(TAU * r / step))
		for i in n:
			breathe.call()
			var at := want + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r
			var got := _rest_trouble(Geo.moved(shape, at), Geo.moved(pts, at), lit, at, sup, below, faces, keep_out)
			if String(got["why"]).is_empty():
				spot = at
				base = float(got["base"])
				break
			if r == 0.0:
				why = String(got["why"])
		r += step
	if spot.x == INF:
		unstood.append({"name": String(t.get("name", "")), "written": want, "why": why})
		return false
	var placed := Geo.moved(shape, spot)
	if not written:
		want = spot
	put(t, b, {"at": spot, "outline": placed, "bb": Geo.bounds(placed), "base": base, "on": String(sup["name"]),
		"rect": _rect_at(box, basis, Vector3(spot.x, base, spot.y)), "written": want, "moved": spot.distance_to(want),
		"why": why}, basis, group)
	return true


## Why a thing may not rest at [param at] on [param sup], `{why, base}` - `why` "" where it may, `base` the height it rests at:
## its foot ([param pts], [method rest_points]) not wholly over [param sup], nothing of [param sup] under it ([param faces]), a
## flame in front of the flame line, over [param keep_out], or in a thing it does not rest on ([param below]: the names under it).
func _rest_trouble(placed: PackedVector2Array, pts: PackedVector2Array, lit: bool, at: Vector2, sup: Dictionary,
	below: Dictionary, faces: PackedVector3Array, keep_out: Array) -> Dictionary:
	var name := String(sup["name"])
	if lit and at.y > _written("flame_line"):
		return {"why": _why("flame"), "base": 0.0}
	var over: PackedVector2Array = sup["outline"]
	for q in pts:
		if not Geo.has_point(over, q):
			return {"why": _why("off") % name, "base": 0.0}
	var bb := Geo.bounds(placed)
	for r: Variant in keep_out:
		if (r as Rect2).intersects(bb) and Geo.within(placed, Geo.of_rect(r as Rect2), 0.0):
			return {"why": _why("over_kept_out"), "base": 0.0}
	var gap := _written("gap")
	for th: Variant in on_table:
		if below.has(String((th as Dictionary)["name"])):
			continue
		if ((th as Dictionary)["bb"] as Rect2).grow(gap).intersects(bb) \
				and Geo.within(placed, (th as Dictionary)["outline"], gap):
			return {"why": _why("in") % String((th as Dictionary)["name"]), "base": 0.0}
	var h := rest_height(faces, pts)
	if is_inf(h):
		return {"why": _why("under") % name, "base": 0.0}
	return {"why": "", "base": maxf(h, 0.0)}


## The faces of [param meshes] (each a MeshInstance3D at or under [param root], which stands at [param xf] in the surface's space)
## that something set on it can rest on: those flatter than [constant REST_FLAT], either way up (a mesh may be built either way
## round, and the highest face over a point is always what is on top), as triangles in the surface's space. A liquid's surface is
## never one.
static func faces_of(root: Node3D, xf: Transform3D, meshes: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for m: Variant in meshes:
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var mat := mi.material_override as ShaderMaterial
		var kd: Variant = mat.get_shader_parameter("kind") if mat != null else null
		if kd != null and int(kd) == 13:
			continue
		var local := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != root:
			if n is Node3D:
				local = (n as Node3D).transform * local
			n = n.get_parent()
		var to := xf * local
		var tri := MeshFaces.of(mi.mesh)
		for i in range(0, tri.size() - 2, 3):
			var a := to * tri[i]
			var b := to * tri[i + 1]
			var c := to * tri[i + 2]
			var nrm := (b - a).cross(c - a)
			var len := nrm.length()
			if len < 1e-12 or absf(nrm.y) / len < REST_FLAT:
				continue
			out.append(a)
			out.append(b)
			out.append(c)
	return out


## Where a foot [param foot] (convex, x by z) is looked under: its corners drawn in toward its middle by [constant REST_IN], and
## its middle.
static func rest_points(foot: PackedVector2Array) -> PackedVector2Array:
	var c := Geo.centroid(foot) if foot.size() >= 3 else Vector2.ZERO
	var out := PackedVector2Array([c])
	for q in foot:
		out.append(c + (q - c) * REST_IN)
	return out


## The height of the highest of [param faces] (triangles in the surface's space, [method faces_of]) over any of [param points] (x,
## z in the surface's space): what a foot over those points rests on. -INF where none is over any of them.
static func rest_height(faces: PackedVector3Array, points: PackedVector2Array) -> float:
	var top := -INF
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in points:
		lo = lo.min(q)
		hi = hi.max(q)
	for i in range(0, faces.size() - 2, 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		if minf(a.x, minf(b.x, c.x)) > hi.x or maxf(a.x, maxf(b.x, c.x)) < lo.x \
				or minf(a.z, minf(b.z, c.z)) > hi.y or maxf(a.z, maxf(b.z, c.z)) < lo.y:
			continue
		var a2 := Vector2(a.x, a.z)
		var e1 := Vector2(b.x, b.z) - a2
		var e2 := Vector2(c.x, c.z) - a2
		var den := e1.cross(e2)
		if absf(den) < 1e-14:
			continue
		for q in points:
			var d := q - a2
			var u := d.cross(e2) / den
			var v := e1.cross(d) / den
			if u < -1e-6 or v < -1e-6 or u + v > 1.0 + 1e-6:
				continue
			top = maxf(top, a.y + (b.y - a.y) * u + (c.y - a.y) * v)
	return top


## Thing [param t] stood at the chosen spot ([param spot]: `{at, outline, bb, rect}`, and where it rests on another its `base` and
## `on`): under [member root], its foot kept for what slides across the surface to go round ([member standing], grown by
## [constant FOOT_MARGIN]) - one resting on another leaves that to its support's foot. What stood is kept ([member on_table]) and
## handed to its owner to dress ([method take_placed]).
func put(t: Dictionary, b: Dictionary, spot: Dictionary, basis: Basis, group: String) -> void:
	var at: Vector2 = spot["at"]
	var base := float(spot.get("base", 0.0))
	var rests := not String(spot.get("on", "")).is_empty()
	var node: Node3D = b["node"]
	node.transform = Transform3D(basis, Vector3(at.x, base, at.y))
	root.add_child(node)
	var foot := Geo.moved(Geo.turned(b["foot"], basis), at)
	if foot.size() >= 3 and not rests:
		var grown := Geo.grown(foot, FOOT_MARGIN)
		standing.append(grown)
		var c := Vector2.ZERO
		for q in grown:
			c += q
		c /= float(grown.size())
		var r := 0.0
		for q in grown:
			r = maxf(r, q.distance_to(c))
		standing_c.append(c)
		standing_r.append(r)
	on_table.append({"name": String(t.get("name", "")), "group": group, "place": String(t.get("place", "back")),
		"node": node, "outline": spot["outline"], "bb": spot["bb"], "rect": spot["rect"], "foot": foot,
		"box": node.transform * (b["size"] as AABB), "lit": (b["wicks"] as Array).size(), "lights": [],
		"meshes": b["meshes"], "written": spot.get("written"), "moved": float(spot.get("moved", 0.0)),
		"why": String(spot.get("why", "")), "on": String(spot.get("on", "")), "base": base})
	_placed.append({"t": t, "b": b, "node": node, "basis": basis, "foot": foot, "rests": rests, "base": base, "group": group,
		"stood": on_table.size() - 1})


## Everything that has stood since the last asked, in the order it stood (`{t, b, node, basis, foot, rests, base, group,
## stood}`: `stood` its index in [member on_table]) - for its owner to light, shade and hand on.
func take_placed() -> Array:
	var out := _placed
	_placed = []
	return out

extends RefCounted
class_name TableThings

## TableThings - the things on the table: where each one stands, and what stands where. A part of
## [TablePart] (next/structure.md, step 24).
##
## It takes what the set dresser described for the episode (`table.json`, made safe by
## [method CardTable.sanitize_table]), or the look's candles alone until it has, each built ([Props]) by
## the format, then stood here: the draped laid where they were written, the written where the set
## dresser put them on the blueprint ([method stand_at]), and the rest found room in the zone they name
## ([method stand]), a group together, and last what rests on or in another thing (its `on`, [method rest_on]) - on the
## highest face of that thing under its foot, so on a book's cover, a box's lid or the floor of an open box or dish alike
## ([method faces_of], [method rest_height]). Where nothing may stand is a function of the plan and the box
## ([method off_limits]); what stood is kept ([member on_table], [member standing]) for the light, the
## wash and the blueprint to read.
##
## It holds its own state (what stood, the episode's habit, the layers' outlines) and reads the rest
## through [member format]: the plan, the camera, the table's top, the box, the light it lights its
## wicks with, and what moves with the ride ([method TablePart._take_movers]).

## The [TablePart] this is a part of: everything read through it is something this part
## is handed, and the list of them is what it depends on.
var format: TablePart

## How far apart things stand on the table (meters): any two, and two of one group.
const THING_GAP := 0.014
const GROUP_GAP := 0.004
## How a reader sets out their things, a habit drawn per episode: props are often placed in a kind of arc
## along the top, with more or less equal spacing, much of it cut by the frame's edge, and pushed to the
## left and right so the middle of the table stays freer. Patterns guided toward, never enforced
## ([method _habit_of]): how far each group's spot wanders off its zone's middle (meters, x and z), how
## far the things are pushed out to the sides at the most, and the least share of a thing's picture the
## frame may keep when it cuts it. Lit things first seek a whole view; when that fails, their body may
## cross a side edge while every flame stays visible.
const AIM_WANDER := Vector2(0.08, 0.05)
const EDGE_PUSH := 0.2
const SEEN_LEAST := 0.55
## A thing across a cloth's edge - half on the cloth, half on the bare top - reads as set down
## carelessly, unless it is large: a book or a tray may lie across a hem. So a spot whose foot crosses a
## layer's edge scores this much worse (as many meters from its aim, over 4), and a thing wider than
## STRADDLE_BIG only a third of it.
const STRADDLE := 0.5
const STRADDLE_BIG := 0.18
## The reader's workspace: the strip of the cloth nearest the reader, in front of where the cards are
## shuffled and laid, is where their hands work. A spot there scores this much worse (as many meters
## from its aim, over 4), a low thing's too - the near ground a low thing may lie on ([method stand]) is
## for a crowded table, not the first choice. Soft: a table with no other room still stands its thing
## there. WORKSPACE_HALF is the strip's half-width from the middle of the reading; it begins where
## [method off_limits]'s middle ends.
const WORKSPACE := 2.0
const WORKSPACE_HALF := 0.25
const WORKSPACE_FROM := 0.14
## A thing written where it stands: the set dresser lays its things out on a blueprint and writes each
## one's `at`, `turn` and `scale` ([method stand_at]). It stands exactly there unless that spot is one
## where nothing may stand - off the top, where the cards go, in another thing, or a flame in front of
## the middle - and then at the nearest spot that is not, NUDGE_STEP by NUDGE_STEP out to NUDGE_MOST
## (meters); with none so near, it is left off. Things written where they stand keep WRITTEN_GAP apart:
## the set dresser spaces them itself.
const NUDGE_MOST := CardTable.NUDGE_MOST
const NUDGE_STEP := 0.005
const WRITTEN_GAP := 0.003
## How far a card sliding across the cloth keeps from a thing's foot (meters).
const FOOT_MARGIN := 0.004
## What a thing set on another rests on ([method faces_of]): its faces that lie flatter than this (the share of their normal that
## is up or down - 0.5 is a 60 degree slope), and how far in toward its middle a foot is sampled ([method rest_points]), so the
## rim of an open thing beside the foot is not taken for what is under it.
const REST_FLAT := 0.5
const REST_IN := 0.85

var standing: Array = []             # what stands on the table: convex feet (x by z), for a wash to go round
var standing_c := PackedVector2Array()   # ...their middles
var standing_r := PackedFloat32Array()   # ...and how far they reach from them
var _habit := {}                     # how this episode's reader sets out their things (_habit_of)
var _layer_os: Array = []             # the layers' outlines (Tables.layer_outline), for a foot across a hem
# what stood: [{name, group, place, node, outline, bb, rect, foot, lit, flames, meshes, written, moved, why, on, base}]
var on_table: Array = []
var unstood: Array = []              # things written where they stand that found no room near it: [{name, written, why}]
# what has stood and is still to be lit, shaded and handed to the work ([method dress_placed])
## What the placing reads of the table it stands on, handed in by its build ([TableBuild]): the plan, the top and its outline, the
## eye's lens, the deck box as it stood, what is built there, the cloth's layers, the node things stand under, how hot the
## cloth is lit at a point (a candle looks for dark cloth) and a breath for a long loop.
var plan: TablePlan = null
var top := {}
var top_o := Tables.top_outline({})
var fov := 42.0
var box_stood := {}
var assembly := {}
var cloth_layers: Array = []
var root: Node3D = null
var heat := Callable()
var breathe := Callable()
var _to_dress: Array = []


# --- the things on the table ------------------------------------------------------------------


## A new table, nothing on it yet: what stood is forgotten, and the outlines of [param layers] (the
## cloths laid on the format's top, [method Tables.layer_outline]) kept for a foot across a hem.
func clear(layers: Variant) -> void:
	_layer_os = []
	for l in (layers if layers is Array else []):
		if l is Dictionary and String((l as Dictionary).get("outline", "rect")) != "top":
			_layer_os.append(Tables.layer_outline(l, top))
	standing = []
	standing_c = PackedVector2Array()
	standing_r = PackedFloat32Array()
	on_table = []
	unstood = []
	_to_dress = []


## Where each thing stands. A thing written where it stands (`at`) stands there ([method stand_at]), in
## the order written. Any other goes in the zone the set dresser named, and things that share a group
## stand together: the group's tallest first, as near its zone's middle as there is room, the rest round
## it - the shorter ones toward the reader. The biggest groups choose first. A thing with no room is
## tried smaller, then left off the table.
func place(things: Array, built: Array, rng: RandomNumberGenerator) -> void:
	var keep_out := off_limits()
	_group_strands = {}
	_habit = _habit_of(plan.seed_value)
	# The draped first: where they lie is written, and the rest stand clear of them - each moved as its group's written thing will
	# be
	var shift := _strand_moves(things, built, keep_out)
	for i in things.size():
		if Props.draped(things[i]):
			_drape(things[i], built[i], keep_out, shift.get(String((things[i] as Dictionary).get("group", "")), Vector2.ZERO))
	# ...then the written, each where the set dresser put it on the blueprint
	for i in things.size():
		if Props.draped(things[i]) or not (things[i] as Dictionary).has("at") or (things[i] as Dictionary).has("on"):
			continue
		var g := String((things[i] as Dictionary).get("group", ""))
		if not stand_at(things[i], built[i], g if not g.is_empty() else "#%d" % i, keep_out):
			print("ghost: card table - no room for %s near where it was written"
				% String((things[i] as Dictionary).get("name", "a thing")))
			((built[i] as Dictionary)["node"] as Node).free()
	var groups := {}
	for i in things.size():
		if Props.draped(things[i]) or (things[i] as Dictionary).has("at") or (things[i] as Dictionary).has("on"):
			continue
		var g := String((things[i] as Dictionary).get("group", ""))
		var key := g if not g.is_empty() else "#%d" % i
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(i)
	var area := func(members: Array) -> float:
		var s := 0.0
		for i in members:
			var box: AABB = (built[i] as Dictionary)["size"]
			s += box.size.x * box.size.z
		return s
	var order: Array = groups.keys()
	order.sort_custom(func(a: Variant, b: Variant) -> bool: return float(area.call(groups[a])) > float(area.call(groups[b])))
	for key in order:
		var members: Array = groups[key]
		members.sort_custom(func(a: int, b: int) -> bool:
			return ((built[a] as Dictionary)["size"] as AABB).size.y > ((built[b] as Dictionary)["size"] as AABB).size.y)
		var anchor := {}
		for i in members:
			var stood := stand(things[i], built[i], String(key), anchor, keep_out, rng)
			if stood.is_empty():
				print("ghost: card table - no room for %s" % String((things[i] as Dictionary).get("name", "a thing")))
				((built[i] as Dictionary)["node"] as Node).free()
			elif anchor.is_empty():
				anchor = stood
	# ...and last what rests on or in another, each after what it rests on
	for i in resting_order(things):
		var t: Dictionary = things[i]
		var g := String(t.get("group", ""))
		var sup := _stood(String(t["on"]))
		var ok := false
		if not sup.is_empty():
			ok = rest_on(t, built[i], sup, g if not g.is_empty() else "#%d" % i, keep_out)
		elif t.has("at"):
			# what it rests on is not on the table: it stands where it is written
			ok = stand_at(t, built[i], g if not g.is_empty() else "#%d" % i, keep_out)
		else:
			ok = not stand(t, built[i], g if not g.is_empty() else "#%d" % i, {}, keep_out, rng).is_empty()
		if not ok:
			print("ghost: card table - no room for %s on %s" % [String(t.get("name", "a thing")), String(t["on"])])
			((built[i] as Dictionary)["node"] as Node).free()


## The things of [param things] that rest on another ([method CardTable.rests] made their `on` safe), by their places in it: each
## after what it rests on, so a stack is built from the bottom.
static func resting_order(things: Array) -> Array:
	var by_name := {}
	for t in things:
		by_name[String((t as Dictionary).get("name", ""))] = t
	var high := func(t: Dictionary) -> int:
		var n := 0
		var cur: Variant = t
		while cur is Dictionary and (cur as Dictionary).has("on") and n <= CardTable.STACK_MOST:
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


## This episode's habit ([constant AIM_WANDER]), from its own die so no other draw moves: `push` - how
## far out to the sides its things lean (0 keeps the zones' own middles), and `wander`, `side` - each
## group's own step off its zone's middle and the side a "back" group leans to, by the group's name.
static func _habit_of(seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "tarot-things-habit"])
	return {"push": pow(rng.randf(), 0.7), "salt": rng.randi()}


## Where group [param group] of zone [param zone] aims, the deck kept at [param deck]: the zone's middle,
## pushed out to its side by the habit and wandered off by the group's own step.
func _habit_aim(zone: String, group: String, deck: Vector3) -> Vector2:
	var aim := CardTable.zone_aim(zone, deck)
	if _habit.is_empty():
		return aim
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(_habit["salt"]), group])
	var step := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * AIM_WANDER
	var side := signf(aim.x) if absf(aim.x) > 0.01 else (-1.0 if rng.randf() < 0.5 else 1.0)
	# a "back" thing leans out less (it stands where the frame is narrowest), by the deck not at all
	var push := float(_habit["push"]) * EDGE_PUSH * (0.0 if zone == "by the deck" else (0.8 if absf(aim.x) < 0.01 else 1.0))
	return aim + step + Vector2(side * push, 0.0)


## How much worse a spot is for a foot [param bb] (x by z) that crosses a layer's edge ([constant STRADDLE]).
func _straddle(bb: Rect2) -> float:
	var pts := [bb.position, bb.end, Vector2(bb.position.x, bb.end.y), Vector2(bb.end.x, bb.position.y), bb.get_center()]
	for o in _layer_os:
		var inside := 0
		for q in pts:
			inside += 1 if Tables.sdf(o, q) < 0.0 else 0
		if inside > 0 and inside < pts.size():
			return STRADDLE * (1.0 / 3.0 if maxf(bb.size.x, bb.size.y) > STRADDLE_BIG else 1.0)
	return 0.0


## THING [param t] (its strand laid `drape`) with the ground it falls over: this top's edge ([method
## Tables.sdf]), the middle of the reading its path is written from, and the floor.
func grounded(t: Dictionary) -> Dictionary:
	var out := t.duplicate(true)
	var o := top_o
	var ground := {"sdf": func(p: Vector2) -> float: return Tables.sdf(o, p),
		"normal": func(p: Vector2) -> Vector2: return Tables.normal(o, p),
		"origin": Tables.ORIGIN, "drop": Tables.DROP_MOST}
	for p in out["parts"]:
		(p as Dictionary)["ground"] = ground
	return out


## A strand draped across the table ([param t], built as [param b] in the table's own space): laid where it was written, moved by
## [param by] (as its group's written thing will be moved, [method _strand_moves]) where that runs nowhere the cards go - unless
## it runs where the cards go ([param keep_out]) as written too, when it is left off - and the stretches of the table it covers
## kept out for the things that stand after it.
func _drape(t: Dictionary, b: Dictionary, keep_out: Array, by := Vector2.ZERO) -> void:
	var node: Node3D = b["node"]
	var line := PackedVector2Array()
	for m in b["meshes"]:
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
	for c in cells:
		pieces.append((cells[c] as Rect2).grow(0.004))
	for r in pieces:
		for k in keep_out:
			if (r as Rect2).intersects(k as Rect2):
				if by != Vector2.ZERO:
					_drape(t, b, keep_out)
					return
				print("ghost: card table - %s runs where the cards go; left off" % String(t.get("name", "a strand")))
				node.free()
				return
	var bb := Rect2()
	for r in pieces:
		bb = (r as Rect2) if bb.size == Vector2.ZERO else bb.merge(r as Rect2)
	var flat := b.duplicate()
	flat["foot"] = PackedVector2Array()
	put(t, flat, {"at": by, "rect": Rect2(), "bb": bb, "outline": PackedVector2Array()}, Basis(), "")
	keep_out.append_array(pieces)
	# (its own group's things may stand on it: the spool the thread comes off)
	var g := String(t.get("group", ""))
	if not g.is_empty():
		(_group_strands.get_or_add(g, []) as Array).append_array(pieces)


## Where the plate of what is built ([WorkAssembly], its spec [param assembly_spec]) has its middle, written or in the middle of
## the picture a little toward the reader (on the table, meters).
static func base_center(assembly_spec: Dictionary, plan: TablePlan) -> Vector2:
	return base_center_under(assembly_spec, plan.cam_base)


## ...for a lens at [param cam].
static func base_center_under(assembly_spec: Dictionary, cam: Transform3D) -> Vector2:
	var b: Dictionary = assembly_spec.get("base", {})
	if b.has("at"):
		return Vector2(float((b["at"] as Array)[0]), float((b["at"] as Array)[1])) * 0.01 + Tables.ORIGIN
	var fwd := -cam.basis.z
	var aim := cam.origin + fwd * (-cam.origin.y / minf(fwd.y, -0.05))
	return Vector2(aim.x, aim.z + TablePlan.WORK_AHEAD)


## How far the top of the model rises past what the lens sees whole, where the plate stands (meters; 0 or less: all of it is
## seen), part by part: a tower at the far end of a plate is cut where the same tower at its near end is not.
static func model_cut_by(assembly_spec: Dictionary, cam: Transform3D, fov: float) -> float:
	var m: Dictionary = assembly_spec.get("model", {}) if assembly_spec.get("model") is Dictionary else {}
	if m.is_empty():
		return 0.0
	var at := base_center_under(assembly_spec, cam)
	var yaw := deg_to_rad(float((assembly_spec["base"] as Dictionary).get("turn", 0.0)))
	var size: Array = m["size"]
	var most := -INF
	for p in m["parts"]:
		var q: Dictionary = p
		var l := Vector3((float(q["x"]) - float(size[0]) * 0.5) * Assembly.STUD, 0.0, (float(q["z"]) - float(size[1]) * 0.5)
			* Assembly.STUD)
		var w := Basis(Vector3.UP, yaw) * l
		var top := float(int(q["l"]) + int((Assembly.KINDS[String(q["kind"])] as Dictionary)["h"])) * Assembly.PLATE
		most = maxf(most, top - CardTable.headroom_at(cam, fov, at + Vector2(w.x, w.z)))
	return most


## Where nothing may stand: everywhere the cards go - the spread, the deck, the middle where the
## deck is shuffled, where a jumper lands - as rectangles on the table (x by z).
func off_limits() -> Array:
	var out: Array = []
	# What is built here ([WorkAssembly]): its plate, and each pile on the table - nothing else stands there
	var built_here: Dictionary = assembly
	if not built_here.is_empty():
		out.append_array(WorkAssembly.keep_out(built_here, base_center(built_here, plan), Tables.ORIGIN))
	# A game's board ([GameBoard]): nothing stands where a map goes down
	if CardTable.game_of(plan.pay.get("plan", {}) if plan.pay.get("plan") is Dictionary else {}):
		out.append_array(GameBoard.keep_out())
	# A show with no cards keeps no room for them: no spread, no deck, no jumper's landing - the middle is the work's
	if plan.cards_from == "none":
		return out
	for sl in plan.slots:
		out.append(CardTable.footprint((sl as Dictionary)["pos"], float((sl as Dictionary)["yaw"]),
			CardTable.card_size(plan.look)).grow(0.03))
	out.append(Rect2(plan.deck_base.x - 0.08, plan.deck_base.z - 0.1, 0.16, 0.2))
	if plan.aside_card >= 0:
		out.append(Rect2(plan.deck_far.x - 0.08, plan.deck_far.z - 0.1, 0.16, 0.2))
	# the middle, where the deck is shuffled - and, whatever the source, where the spread lies ([method shuffle_rect])
	out.append(shuffle_rect())
	if plan.cards_from == "box":
		# nothing stands where the box would, nor where a pulled card rises past it
		out.append(TablePositions.deck_keep(plan.deck_base, plan.box_keep(), plan.box_center()))
		if box_stood.has("lid"):
			var world: AABB = box_stood["world"]
			var side := signf(plan.deck_base.x)
			var x := world.get_center().x + side * (world.size.x + 0.025)
			out.append(Rect2(x - world.size.x * 0.5 - 0.025, world.position.z + 0.08 - 0.025,
				world.size.x + 0.05, world.size.z + 0.05))
		return out
	out.append(Rect2(plan.jump_land.x - 0.07, plan.jump_land.z - 0.09, 0.14, 0.18))
	return out


## The middle of the table, where the deck is shuffled (x by z) - none for a show that draws no cards,
## and for one that draws them from a box, where nothing is shuffled, only where its spread lies: its
## cards and between them.
func shuffle_rect() -> Rect2:
	if plan.cards_from == "none":
		return Rect2()
	if plan.cards_from == "box":
		var r := Rect2()
		for sl in plan.slots:
			var f := CardTable.footprint((sl as Dictionary)["pos"], float((sl as Dictionary)["yaw"]),
				CardTable.card_size(plan.look))
			r = f if r.size == Vector2.ZERO else r.merge(f)
		return r.grow(0.03)
	return Rect2(plan.mid.x - 0.22, plan.mid.z - 0.14, 0.44, 0.28)


## The table's blueprint, as [TableBlueprint] draws it for the set dresser: everything that decides where
## a thing may stand, in the table's own space (meters; x to the reader's right, z toward the reader) -
## the top's outline and its layers' ([method Tables.top_outline]), the spread's cards (`{pos, yaw}`), the
## deck (none in a show that draws no cards), where nothing may stand ([method off_limits]), the shuffle,
## the reader's workspace, the line flames stand behind, the camera - and each thing as it stood: its
## foot, which way its front faces, its height, where it was written and how far it was moved, and why;
## and each written thing that found no room.
func blueprint() -> Dictionary:
	var cards: Array = []
	for sl in plan.slots:
		cards.append({"pos": Vector2(((sl as Dictionary)["pos"] as Vector3).x, ((sl as Dictionary)["pos"] as Vector3).z),
			"yaw": float((sl as Dictionary)["yaw"])})
	var layers: Array = []
	for l in cloth_layers:
		if l is Dictionary:
			layers.append({"name": String((l as Dictionary).get("name", "")), "o": Tables.layer_outline(l, top)})
	var things: Array = []
	for th in on_table:
		var d: Dictionary = th
		var node: Node3D = d["node"]
		var front := node.transform.basis * Vector3(0.0, 0.0, 1.0)
		things.append({"name": String(d["name"]), "foot": d["outline"], "bb": d["bb"],
			"at": Vector2(node.position.x, node.position.z),
			"front": Vector2(front.x, front.z).normalized(), "height": (d["box"] as AABB).end.y, "lit": int(d["lit"]),
			"written": d.get("written"), "moved": float(d.get("moved", 0.0)), "why": String(d.get("why", "")),
			"rect": d["rect"], "box": String(d["group"]) == "#the box", "on": String(d.get("on", ""))})
	var out := {"top": top_o, "layers": layers, "cards": cards, "card": CardTable.card_size(plan.look),
		"keep_out": off_limits(), "shuffle": shuffle_rect(),
		"workspace": Rect2(plan.mid.x - WORKSPACE_HALF, plan.mid.z + WORKSPACE_FROM, WORKSPACE_HALF * 2.0, 1.0),
		"flames_behind": plan.mid.z, "camera": plan.cam_base, "fov": fov, "things": things,
		"unstood": unstood.duplicate(true)}
	# ...and the deck, where there is one
	if plan.cards_from != "none":
		out["deck"] = Vector2(plan.deck_base.x, plan.deck_base.z)
	return out


## One thing stood: the best free spot for [param t] (built as [param b]) on a grid over the table, at
## full size or, failing that, a little smaller. Every spot is on the table, off everywhere the cards go,
## clear of what already stands (by [constant THING_GAP], or [constant GROUP_GAP] within its own group),
## in the shot (its projected box never cut by the frame's top, with at least [constant SEEN_LEAST]
## visible). A lit thing first seeks a whole view; if none fits, its sides may be cut while every flame
## stays in view. Between groups, things do not overlap in the picture. Aimed where the episode's habit
## puts its zone ([method _habit_aim]), and kept off a cloth's edge where it can be ([method _straddle]).
## A lit thing stands only behind the middle (its flame in front of the cards would blow out a card held
## up to the lens) and looks for dark cloth. The spot chosen ({at, k, group, height}), or empty when
## there is none.
func stand(t: Dictionary, b: Dictionary, group: String, anchor: Dictionary, keep_out: Array,
		rng: RandomNumberGenerator, edge_light := false) -> Dictionary:
	var box: AABB = b["size"]
	var lit := not (b["wicks"] as Array).is_empty()
	var yaw := deg_to_rad(float(t.get("turn", 0.0)) + rng.randf_range(-8.0, 8.0))
	var zone := String(t.get("place", "back"))
	var aim := _habit_aim(zone, group, plan.deck_base)
	var front := (plan.deck_base.z + 0.03) if zone in ["by the deck", "left", "right"] else plan.mid.z + 0.03
	# a LOW thing may lie nearer the reader, where it hides no card and nothing behind it
	if box.size.y < 0.04:
		front = 0.2
	if lit:
		front = minf(front, plan.mid.z)
	var outline: PackedVector2Array = b["outline"]
	var top_center: Vector2 = top_o["center"]
	var top_half: Vector2 = top_o["half"]
	var shot := Rect2(0.0, 0.0, 1.0, 1.0)
	var workspace := Rect2(plan.mid.x - WORKSPACE_HALF, plan.mid.z + WORKSPACE_FROM, WORKSPACE_HALF * 2.0, 1.0)
	for k in [1.0, 0.88, 0.76]:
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
		for cx in [box.position.x, box.end.x]:
			for cy in [box.position.y, box.end.y]:
				for cz in [box.position.z, box.end.z]:
					corners.append(basis * Vector3(cx, cy, cz))
		var best := {}
		var best_score := -INF
		var cam_inv := plan.cam_base.affine_inverse()
		var lens := Cameras.lens(fov)
		var z := top_center.y - top_half.y
		while z <= front:
			var x := top_center.x - top_half.x
			while x <= top_center.x + top_half.x:
				breathe.call()
				var at := Vector2(x + rng.randf_range(-0.004, 0.004), z + rng.randf_range(-0.004, 0.004))
				x += 0.02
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
				for r in keep_out:
					if (r as Rect2).intersects(bb):
						if placed.is_empty():
							placed = Geo.moved(shape, at)
						if Geo.within(placed, Geo.of_rect(r as Rect2), 0.0):
							clear = false
							break
				if not clear:
					continue
				for th in on_table:
					var gap := GROUP_GAP if String((th as Dictionary)["group"]) == group else THING_GAP
					if ((th as Dictionary)["bb"] as Rect2).grow(gap).intersects(bb):
						if placed.is_empty():
							placed = Geo.moved(shape, at)
						if Geo.within(placed, (th as Dictionary)["outline"], gap):
							clear = false
							break
				if not clear:
					continue
				var rect := CardTable.screen_rect(corners, Vector3(at.x, 0.0, at.y), cam_inv, lens)
				var seen := rect.intersection(shot)
				# Never cut by the frame's TOP: that reads as a thing standing in the room. Lit things
				# seek a whole view first; everything may run off a side if enough of it remains visible.
				if rect.position.y < 0.02:
					continue
				if seen.get_area() < rect.get_area() * SEEN_LEAST:
					continue
				if lit:
					if rect.end.y > 0.97:
						continue
					if not edge_light and (rect.position.x < 0.02 or rect.end.x > 0.98):
						continue
					if edge_light:
						var wick_seen := true
						for wick in b["wicks"]:
							var flame: Variant = Cameras.project(plan.cam_base, fov,
								basis * (wick as Vector3) + Vector3(at.x, 0.0, at.y))
							if flame == null or (flame as Vector2).x < 0.02 or (flame as Vector2).x > 0.98:
								wick_seen = false
								break
						if not wick_seen:
							continue
				# not in front of another in the picture: apart between groups, and within one only a
				# little in front - a group seen one thing through another reads as a stack
				var hidden := 0.0
				for th in on_table:
					var other: Rect2 = ((th as Dictionary)["rect"] as Rect2).intersection(shot)
					if String((th as Dictionary)["group"]) != group:
						if other.grow(0.008).intersects(seen):
							clear = false
							break
					elif other.intersects(seen):
						hidden = maxf(hidden, other.intersection(seen).get_area()
							/ maxf(minf(other.get_area(), seen.get_area()), 1e-6))
				if not clear or hidden > 0.3:
					continue
				var score := -hidden * 2.0
				if anchor.is_empty():
					score -= at.distance_to(aim) * 4.0
				else:
					var ap: Vector2 = anchor["at"]
					score -= at.distance_to(ap) * 6.0
					# a shorter thing in a group stands toward the reader, a taller one behind
					if box.size.y * k < float(anchor["height"]):
						score += clampf((at.y - ap.y) * 4.0, -0.2, 0.2)
				if lit:
					# by dark cloth, where it can burn as the key: by pale, its light is held down
					score -= 0.8 \
						* maxf(0.0, heat.call(Vector3(at.x, 0.0, at.y)) * TablePart.KEY_ENERGY
						/ TablePart.HEAT - 1.0)
				score -= _straddle(bb)
				if bb.intersects(workspace):
					score -= WORKSPACE
				score += rng.randf() * 0.05
				if score > best_score:
					best_score = score
					best = {"at": at, "rect": rect, "bb": bb, "outline": placed if not placed.is_empty()
						else Geo.moved(shape, at)}
			z += 0.02
		if not best.is_empty():
			put(t, b, best, basis, group)
			return {"at": best["at"], "height": box.size.y * k, "k": k}
	if lit and not edge_light:
		return stand(t, b, group, anchor, keep_out, rng, true)
	return {}


## One thing stood where it was written ([constant NUDGE_MOST]): [param t]'s `at`, turned by its `turn`
## and sized by its `scale` - exactly, with no hand's jitter: the spot is the set dresser's. A spot where
## it may not stand ([method _spot_trouble]) moves it to the nearest where it may, the move and its
## reason kept for the blueprint; false, and kept in [member unstood], when none is within reach. Whether
## the camera sees it whole, or sees it in front of another thing, is the set dresser's to judge.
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
	var corners := PackedVector3Array()
	for cx in [box.position.x, box.end.x]:
		for cy in [box.position.y, box.end.y]:
			for cz in [box.position.z, box.end.z]:
				corners.append(basis * Vector3(cx, cy, cz))
	var lens := Cameras.lens(fov)
	var placed := Geo.moved(shape, spot)
	put(t, b, {"at": spot, "outline": placed, "bb": Geo.bounds(placed),
		"rect": CardTable.screen_rect(corners, Vector3(spot.x, 0.0, spot.y), plan.cam_base.affine_inverse(), lens),
		"written": want, "moved": spot.distance_to(want), "why": why}, basis, group)
	return true


## Where written thing [param t] (its foot [param shape], turned and sized; [param lit] where it burns) may stand nearest where it
## is written: `{want, spot, why}` - `spot` INF where nowhere within reach, `why` what stopped it where it was written ("" for
## nothing).
func _nearest_spot(t: Dictionary, shape: PackedVector2Array, lit: bool, keep_out: Array, group := "") -> Dictionary:
	var cm: Array = t["at"]
	var want := Tables.ORIGIN + Vector2(float(cm[0]), float(cm[1])) * 0.01
	var why := ""
	var spot := Vector2(INF, INF)
	var r := 0.0
	while r <= NUDGE_MOST + 1e-6 and spot.x == INF:
		var n := 1 if r == 0.0 else maxi(8, ceili(TAU * r / NUDGE_STEP))
		for i in n:
			breathe.call()
			var at := want + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r
			var trouble := _spot_trouble(Geo.moved(shape, at), lit, at, keep_out, group)
			if trouble.is_empty():
				spot = at
				break
			if r == 0.0:
				why = trouble
		r += NUDGE_STEP
	return {"want": want, "spot": spot, "why": why}


## Each group's draped strands' pieces ({group: [Rect2]}): where they keep out every other group's things, never their own.
var _group_strands := {}


## How far each group's draped strands are moved before they are laid: as far as the group's first written thing will be moved off
## where it is written - asked while nothing stands yet, so only the cards, the table's edge and a flame's place move it - so a
## strand written beside a thing of its group (a thread off its spool) stays on it. `{group: Vector2}`, a group whose thing stands
## where written left out.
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


## Why a foot [param placed] (convex, on the table) may not stand where it is, "" when it may: a flame
## in front of the middle ([param lit], its middle at [param at]; see [method stand]), off the top
## ([constant Tables.THING_EDGE] in from its edge), where the cards go ([param keep_out]), or in what
## already stands ([constant WRITTEN_GAP]).
func _spot_trouble(placed: PackedVector2Array, lit: bool, at: Vector2, keep_out: Array, group := "") -> String:
	if lit and at.y > plan.mid.z:
		return "a flame in front of the middle of the table blows out the card held up to the lens"
	for q in placed:
		if Tables.sdf(top_o, q) > -Tables.THING_EDGE:
			return "it ran off the table's edge"
	var bb := Geo.bounds(placed)
	var own: Array = _group_strands.get(group, [])
	for r in keep_out:
		if (r as Rect2).intersects(bb) and Geo.within(placed, Geo.of_rect(r as Rect2), 0.0) and not own.has(r):
			return "it stood where the cards go"
	for th in on_table:
		if ((th as Dictionary)["bb"] as Rect2).grow(WRITTEN_GAP).intersects(bb) \
				and Geo.within(placed, (th as Dictionary)["outline"], WRITTEN_GAP):
			return "it stood in %s" % String((th as Dictionary)["name"])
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
		want = Tables.ORIGIN + Vector2(float(t["at"][0]), float(t["at"][1])) * 0.01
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
	var r := 0.0
	while r <= NUDGE_MOST + 1e-6 and spot.x == INF:
		var n := 1 if r == 0.0 else maxi(8, ceili(TAU * r / NUDGE_STEP))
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
		r += NUDGE_STEP
	if spot.x == INF:
		unstood.append({"name": String(t.get("name", "")), "written": want, "why": why})
		return false
	var corners := PackedVector3Array()
	for cx in [box.position.x, box.end.x]:
		for cy in [box.position.y, box.end.y]:
			for cz in [box.position.z, box.end.z]:
				corners.append(basis * Vector3(cx, cy, cz))
	var lens := Cameras.lens(fov)
	var placed := Geo.moved(shape, spot)
	if not written:
		want = spot
	put(t, b, {"at": spot, "outline": placed, "bb": Geo.bounds(placed), "base": base, "on": String(sup["name"]),
		"rect": CardTable.screen_rect(corners, Vector3(spot.x, base, spot.y), plan.cam_base.affine_inverse(), lens),
		"written": want, "moved": spot.distance_to(want), "why": why}, basis, group)
	return true


## Why a thing may not rest at [param at] on [param sup], `{why, base}` - `why` "" where it may, `base` the height it rests at:
## its foot ([param pts], [method rest_points]) not wholly over [param sup], nothing of [param sup] under it ([param faces]), a
## flame in front of the middle, over where the cards go, or in a thing it does not rest on ([param below]: the names under it).
func _rest_trouble(placed: PackedVector2Array, pts: PackedVector2Array, lit: bool, at: Vector2, sup: Dictionary,
	below: Dictionary,
		faces: PackedVector3Array, keep_out: Array) -> Dictionary:
	var name := String(sup["name"])
	if lit and at.y > plan.mid.z:
		return {"why": "a flame in front of the middle of the table blows out the card held up to the lens", "base": 0.0}
	var over: PackedVector2Array = sup["outline"]
	for q in pts:
		if not Geometry2D.is_point_in_polygon(q, over):
			return {"why": "its foot runs off %s" % name, "base": 0.0}
	var bb := Geo.bounds(placed)
	for r in keep_out:
		if (r as Rect2).intersects(bb) and Geo.within(placed, Geo.of_rect(r as Rect2), 0.0):
			return {"why": "it stood over where the cards go", "base": 0.0}
	for th in on_table:
		if below.has(String((th as Dictionary)["name"])):
			continue
		if ((th as Dictionary)["bb"] as Rect2).grow(WRITTEN_GAP).intersects(bb) \
				and Geo.within(placed, (th as Dictionary)["outline"], WRITTEN_GAP):
			return {"why": "it stood in %s" % String((th as Dictionary)["name"]), "base": 0.0}
	var h := rest_height(faces, pts)
	if is_inf(h):
		return {"why": "nothing of %s is under it there" % name, "base": 0.0}
	return {"why": "", "base": maxf(h, 0.0)}


## The faces of [param meshes] (each a MeshInstance3D at or under [param root], which stands at [param xf] in the table's space)
## that something set on it can rest on: those flatter than [constant REST_FLAT], either way up (a mesh may be built either way
## round, and the highest face over a point is always what is on top), as triangles in the table's space. A liquid's surface is
## never one.
static func faces_of(root: Node3D, xf: Transform3D, meshes: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for m in meshes:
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
		var tri := mi.mesh.get_faces()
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


## The height of the highest of [param faces] (triangles in the table's space, [method faces_of]) over any of [param points] (x, z
## in the table's space): what a foot over those points rests on. -INF where none is over any of them.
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


## Thing [param t] stood at the chosen spot: in the scene, its foot kept for the cards to go round (see [method _card_clear]).
## One resting on another (the spot's `base`, the height it rests at, and `on`) stands at that height and leaves the cards' way
## to its support's foot. Where it stands is the whole of what placing the rest reads of it: its wicks are lit, its shade laid
## and it is handed to the work once everything stands ([method dress_placed]), in the order they stood.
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
	_to_dress.append({"t": t, "b": b, "node": node, "basis": basis, "foot": foot, "rests": rests, "base": base, "group": group,
		"stood": on_table.size() - 1})


## Everything that has stood since the last ([method put]), in the order it stood: its wicks lit (the meshes by the flame on the
## candle's own layer, so the wax and holder under it never shadow it), a soft shade where it meets the cloth and its slab, its
## moving parts readied, and handed to the work with its shades ([TableWork]).
func dress_placed() -> void:
	for d in _to_dress:
		var t: Dictionary = d["t"]
		var b: Dictionary = d["b"]
		var node: Node3D = d["node"]
		var basis: Basis = d["basis"]
		var foot: PackedVector2Array = d["foot"]
		var base := float(d["base"])
		var wicks: Array = b["wicks"]
		# The wax and holder immediately under a flame cannot shadow themselves (they print a hard disc at
		# the base). Separate accessories several centimeters away (a dish of dye beside the candle, for
		# example) must still catch and cast that candle's light.
		var own := (Flame.LAYER << format._lights.size()) if not wicks.is_empty() else TablePart.THING_LAYER
		for m in b["meshes"]:
			var mesh := m as MeshInstance3D
			mesh.layers = own if wicks.is_empty() or Flame.near_wick(mesh, wicks) else TablePart.THING_LAYER
		var glows: Array = b.get("glows", [])
		var first := format._lights.size()
		if not wicks.is_empty():
			var flames: Array = []
			for i in wicks.size():
				var wick: Vector3 = node.transform * (wicks[i] as Vector3)
				var f := format._light_part.add_flame(wick, own, glows[i] if i < glows.size() else null)
				f["open"] = Props.open_to_air(wick, node, b["meshes"])
				flames.append(f)
			format._light_part.light_flames(flames, own)
		var shades: Array = []          # its shade on the cloth, for the work to carry with it ([TableWork])
		if foot.size() >= 3:
			# A moving shoebox gets its own moving soft shade. A fixed decal projects onto
			# its walls as it passes, and a fixed shadow slab leaves a ghost at its destination.
			if not (String(d["group"]) == "#the box" and String(format._plan.staging.get("box_style", "open")) == "shoebox"):
				# the soft shade is the cloth's alone (its decal falls on the cloth's layer): nothing resting on a thing presses
				# into it
				if not bool(d["rests"]):
					shades.append(format._light_part.contact_shadow(foot))
				var slab := format._light_part.foot_shadow(foot, own, base)
				if slab != null:
					shades.append(slab)
		format._take_movers(b, node)
		format._work.take(t, b, node, shades)
		(on_table[int(d["stood"])] as Dictionary)["lights"] = range(first, format._lights.size())
	_to_dress = []

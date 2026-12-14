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
##   cover, a box's lid or the floor of an open box or dish alike ([method Resting.faces_of], [method Resting.rest_height]). A
##   thing written over one whose top holds its foot rests on it too, its `on` found ([method stand_at]).
##
## What a surface hands is its recipe's names ([method begin]), read through the row's own keys: `surface` (the outline things
## keep in from, [method Tables.top_outline]), `origin` (where a written `at` is measured from, meters), `camera` and `fov` (the
## lens things stand in), `keep_out` (rects where nothing may stand), `aims` (`{zone: [x, z]}`), `layers` (outlines a foot
## should not straddle), `seed` (the habit's), `heat` (`(at) -> float`, how hot the ground is lit at a point) and every name a
## term of the row asks. Nothing here reads a surface's owner: a table, a desk and Dispatch hand theirs alike. Built off the
## tree (a worker builds it): no node it touches is in a tree.
##
## AS A SET GENERATOR ([constant SetPart.GENERATORS] `written`, [method generate]) it stands the things somebody wrote for a set,
## each built ([method Props.build]) - the one something else of the show is kept in first, the rest round it ([constant FIELDS]).
##
## What stood is kept ([member on_table], [member standing]) for the light, a wash and a blueprint to read, and handed to its
## owner to dress in the order it stood ([method take_placed]).
##
## Test: tests/world/table_place_check.gd, tests/world/written_place_check.gd,
## tests/world/rest_on_check.gd.

## What the generator is told by the set's definition.
const FIELDS := {
	"recipe": {"type": "key", "default": "", "blurb": "The recipe they are placed by (data/layouts/, its `place`)."},
	"places": {"type": "key", "default": "", "blurb": "The zones they may name (data/places/)."},
	"salt": {"type": "text", "default": "things", "blurb": "What the places found for them are drawn by, with the set's number."},
	"apart": {"type": "record", "default": {}, "blurb": "The one stood first, the rest going round it: what something else of the show is kept in, where it has such a thing.",
		"fields": {
			"key": {"type": "key", "default": "", "blurb": "Its name among the set's fixtures."},
			"marked": {"type": "key", "default": "",
				"blurb": "The mark a written thing has that is it: none written, one is made."},
			"salts": {"type": "list", "of": {"type": "text"}, "default": ["", ""],
				"blurb": "What one made, and where it stands, are drawn by."},
			"place": {"type": "key", "default": "", "blurb": "The zone one made is said to stand in."},
			"styles": {"type": "map", "default": {}, "blurb": "What one made is, by its style: `prop` (data/props/), what it is `told`, and its `lid` ([constant SetPart.LID]).",
				"of": {"type": "data"}}}}}
## The group that one stands as, by itself.
const APART := "#apart"

## How far a thing sliding across the surface keeps from a standing thing's foot (meters): each foot is kept grown by it.
const FOOT_MARGIN := 0.004

## The recipe's `place` row and the names its surface hands ([method begin]).
var rule := {}
var names := {}
## The node things stand under, and a breath for a long loop: handed by the owner.
var root: Node3D = null
var breathe := Callable()

var standing: Array = []             # what stands: convex low outlines (x by z, [constant Props.LOW_H]), grown by FOOT_MARGIN,
                                     # for the cards to go round
var standing_c := PackedVector2Array()   # ...their middles
var standing_r := PackedFloat32Array()   # ...and how far they reach from them
# what stood: [{name, group, place, node, outline, bb, rect, foot, box, lit, lights, meshes, written, moved, why, on, base, xf,
# size, low, rests}] - `xf` the node's transform as its record last saw it ([method follow_moved]), `low` its low outline placed
var on_table: Array = []
var unstood: Array = []              # things written where they stand that found no room near it: [{name, written, why}]
var _habit := {}                     # how this episode's things are set out (_habit_of)
var _layer_os: Array = []
var _group_strands := {}             # each group's draped strands' pieces ({group: [Rect2]}): kept out for every other group
var _placed: Array = []              # what stood since its owner last took it ([method take_placed])


## A set's things as [param inputs] has them written, stood by the recipe [param as_told] names ([constant FIELDS]):
##
##   spec         what is written ([method SetPart.described]): its `things`, `materials`, `layers`
##   seed, root   the set's number (each thing is built by it and its place), and the node they stand under
##   top          what they stand on ([method Tables.top_outline] reads it)
##   names        what the recipe asks of the surface beyond that: `camera`, `fov`, `heat`
##   middle, side the middle of what is done there, and what is kept to one side of it: where the zones and the flame line are
##   from apart `{style, room, told}` where something is kept in one of them ([method stand_apart]'s room), {} where nothing is
##   kept_clear `(apart: AABB) -> Array`, the rects (x by z) where nothing may stand, once that one stands breathe a breath for a
##   long loop
##
## `{root, things: [{key, role, made}], placer, ground, floor, fixtures, lids, sides}` ([method SetPart.stand]); handed no `spec`,
## nothing.
static func generate(inputs: Dictionary, as_told: Dictionary) -> Dictionary:
	if not (inputs.get("spec") is Dictionary):
		return {"root": Node3D.new(), "things": [], "placer": null, "ground": []}
	var told: Dictionary = Schema.whole(as_told, {"type": "record", "fields": FIELDS})
	var spec: Dictionary = inputs["spec"]
	var seed := int(inputs["seed"])
	var top: Dictionary = inputs["top"]
	var side: Vector3 = inputs["side"]
	var middle: Vector3 = inputs["middle"]
	var zones := NamedPlaces.of(String(told["places"]))
	var aims := {}
	for z: String in zones.zones:
		aims[z] = zones.aim(z, side)
	var hems: Array = []
	for l: Variant in spec["layers"]:
		if l is Dictionary and String((l as Dictionary).get("outline", "rect")) != "top":
			hems.append(Tables.layer_outline(l, top))
	var out := LayoutPlacer.new()
	out.root = inputs["root"]
	out.breathe = inputs.get("breathe", func() -> void: pass)
	var outline := Tables.top_outline(top)
	out.begin(String(told["recipe"]),
		(inputs["names"] as Dictionary).merged({"top": outline, "origin": Tables.ORIGIN, "keep_out": [], "aims": aims,
		"layers": hems,
		"seed": seed, "heat_key": SetLight.KEY_ENERGY, "heat_most": SetLight.HEAT, "deck_z": side.z, "mid_x": middle.x,
			"mid_z": middle.z,
		"flame_line": middle.z}))
	var things: Array = (spec["things"] as Array).duplicate()
	var built: Array = []
	for i in things.size():
		# (one draped is built in the top's own space, over its edge)
		var draped := Props.draped(things[i])
		if draped:
			things[i] = out.grounded(things[i])
		built.append(Props.build(things[i], spec["materials"], hash([seed, i, "thing"]), draped, true))
	var first: Dictionary = told["apart"]
	var apart := out._stood_first(things, built, first, inputs["apart"], seed) \
		if not (inputs.get("apart", {}) as Dictionary).is_empty() else {}
	out.names["keep_out"] = (inputs["kept_clear"] as Callable).call(out.apart())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, String(told["salt"])])
	out.place(things, built, rng)
	var stood: Array = []
	for i in things.size():
		# (a thing that found no room is let go: only what stood is the set's)
		if is_instance_valid((built[i] as Dictionary).get("node")):
			var name := String((things[i] as Dictionary).get("name", ""))
			stood.append({"key": name, "role": name, "made": built[i]})
	var key := String(first.get("key", ""))
	return {"root": out.root, "things": stood, "placer": out, "ground": Tables.ground_of(top, outline), "floor": -Tables.HIGH,
		"fixtures": {key: PropRig.new(apart["made"])} if not apart.is_empty() else {},
		"lids": {key: apart["lid"]} if apart.has("lid") else {}, "sides": {key: signf(side.x)} if not key.is_empty() else {}}


## The one of [param things] stood before the rest - taken out of them and of [param built], the one so marked, or one made as
## [param of] ([constant FIELDS] `apart`) says - in the room [param handed] keeps for it: `{made, lid}`; {} where it cannot stand.
func _stood_first(things: Array, built: Array, of: Dictionary, handed: Dictionary, seed: int) -> Dictionary:
	var style: Dictionary = (of["styles"] as Dictionary).get(String(handed["style"]), {})
	var takes: Dictionary = handed.get("told", {})
	var t := {}
	var b := {}
	for i in things.size():
		if bool((things[i] as Dictionary).get(String(of["marked"]), false)):
			t = things[i]
			b = built[i]
			things.remove_at(i)
			built.remove_at(i)
			break
	if t.is_empty():
		var made := PropMakes.to_build("res://data/props/%s.prop.json" % style.get("prop", ""),
			(style.get("told", {}) as Dictionary).merged(takes))
		if made.is_empty():
			return {}
		t = (made["thing"] as Dictionary).merged({"place": String(of["place"]), String(of["marked"]): true})
		b = Props.build(t, made["materials"], hash([seed, String(of["salts"][0])]))
	if not stand_apart(t, b, handed["room"], hash([seed, String(of["salts"][1])]), APART):
		return {}
	if not (style.get("lid") is Dictionary):
		return {"made": b}
	var lid := SetPart.lid_on(b, style["lid"], handed.get("lid_told", {}))
	for m in lid.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = SetLight.THINGS
	return {"made": b, "lid": lid}


## What stood first, as it stands ([method stand_apart]): no size where nothing did.
func apart() -> AABB:
	for e: Dictionary in on_table:
		if String(e["group"]) == APART:
			return e["box"]
	return AABB()


## The stretch of the surface whoever works there works over (x by z), where a spot scores worse.
func workspace() -> Rect2:
	return Layout.rect((rule["zones"]["score"]["workspace"] as Dictionary)["rect"], names)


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


## What a surface holds at most, as its recipe says (`place`: its `holds`, its `rest` and its `written` row).
class Limits:
	var things := 60                     # things on it
	var lit := 4                         # ...of them lit, each burning as one light however many flames it has
	var high := 6                        # ...and one on another
	var away := 200.0                    # how far from its origin one may be written (centimeters)
	var scale := Vector2(0.25, 2.0)      # how much smaller and larger than built one may stand
	var moved := 0.15                    # how far one is moved from where it was written, where it may not stand there (meters)


## What recipe [param key]'s surface holds at most.
static func limits(key: String) -> Limits:
	var row: Dictionary = Layout.recipe(key).get("place", {})
	var holds: Dictionary = row.get("holds", {})
	var out := Limits.new()
	out.things = int(holds.get("things", out.things))
	out.lit = int(holds.get("lit", out.lit))
	out.away = float(holds.get("away", out.away))
	if holds.get("scale") is Array:
		out.scale = Vector2(float(holds["scale"][0]), float(holds["scale"][1]))
	out.high = int((row.get("rest", {}) as Dictionary).get("stack_most", out.high))
	out.moved = float((row.get("written", {}) as Dictionary).get("most", out.moved))
	return out


## ...as whoever sets it out is told: how many `things`, how many of them `lit`, and how `high` one on another.
static func holds_told(key: String) -> Dictionary:
	var most := limits(key)
	return {"things": most.things, "lit": most.lit, "high": most.high}


## Things [param written_by] somebody, each already one [Props] can build, made ones recipe [param key]'s surface can stand: in a
## place of [param at_places] (its fallback where it names none), those that share a `group` kept together, where it is written
## and how large held to [method limits], one at most of them holding what is kept (`holds_cards`), resting on what is there
## ([method rests]), and no more lit than it holds: the first written keep their flames, the rest stand unlit.
static func described(written_by: Array, key: String, at_places: NamedPlaces) -> Array:
	var most := limits(key)
	var things: Array = []
	var lit := 0
	for thing: Dictionary in written_by.slice(0, most.things):
		var place := String(thing.get("place", "")).strip_edges().to_lower()
		thing["place"] = place if at_places.zones.has(place) else at_places.fallback
		var g: Variant = thing.get("group", "")
		thing["group"] = str(int(g)) if (g is float or g is int) else String(g if g is String else "").strip_edges()
		thing["turn"] = Props._num(thing.get("turn"), 0.0, -180.0, 180.0)
		# Written where it stands, or not: a thing with no `at` is found a spot in its `place`
		var at: Variant = thing.get("at")
		if at is Array and (at as Array).size() == 2 and Schema.is_number(at[0]) and Schema.is_number(at[1]):
			thing["at"] = [clampf(float(at[0]), -most.away, most.away), clampf(float(at[1]), -most.away, most.away)]
		else:
			thing.erase("at")
		thing["scale"] = Props._num(thing.get("scale"), 1.0, most.scale.x, most.scale.y)
		# The box the cards are kept in: one thing at most, stood where the deck would be
		var holds: bool = thing.get("holds_cards") == true and not things.any(func(o: Variant) -> bool: return bool((o as Dictionary).get("holds_cards", false)))
		thing["holds_cards"] = holds
		var flames := 0
		for p: Variant in thing["parts"]:
			var n := Props.flames_of(p as Dictionary)
			if n == 0:
				continue
			if lit >= most.lit or flames + n > Props.MAX_FLAMES:
				Props.unlit(p as Dictionary)
			else:
				flames += n
		if flames > 0:
			lit += 1
		things.append(thing)
	rests(things, most.high)
	return things


## Each thing's `on` across [param things] (each made safe already) made safe: the name of another thing on this table it rests on
## or in, as that thing is named there (matched in any case) - never itself, a strand laid along its path, the cards' box, or a
## thing in a circle of things resting on each other, and no more than [param most] high. Any other `on` is dropped, and
## the thing stands on the table: a support set aside or taken off lets what was on it stand where it is written.
static func rests(things: Array, most: int) -> void:
	var names := {}
	for t: Variant in things:
		var nm := String((t as Dictionary).get("name", ""))
		if not nm.is_empty() and not names.has(nm.to_lower()):
			names[nm.to_lower()] = nm
	var bases := {}
	for d: Dictionary in things:
		var want := String(d["on"]).strip_edges() if d.get("on") is String else ""
		var nm := String(names.get(want.to_lower(), ""))
		d.erase("on")
		if nm.is_empty() or nm == String(d.get("name", "")) or Props.draped(d) or d.get("holds_cards") == true:
			continue
		for o: Variant in things:
			if String((o as Dictionary).get("name", "")) == nm and not Props.draped(o) and (o as Dictionary).get("holds_cards") \
				!= true:
				d["on"] = nm
				break
		if d.has("on"):
			bases[String(d.get("name", ""))] = nm
	# a circle: the first thing found in it stands on the table
	for d: Dictionary in things:
		var me := String(d.get("name", ""))
		var seen := {}
		var cur := String(d.get("on", ""))
		while not cur.is_empty() and not seen.has(cur):
			if cur == me:
				d.erase("on")
				bases.erase(me)
				break
			seen[cur] = true
			cur = String(bases.get(cur, ""))
	# ...and a stack too high: what would stand past the most stands on the table
	for d: Dictionary in things:
		var high := 1
		var cur := String(d.get("on", ""))
		while not cur.is_empty() and high <= most:
			high += 1
			cur = String(bases.get(cur, ""))
		if high > most:
			d.erase("on")
			bases.erase(String(d.get("name", "")))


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
	var worked := workspace()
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
				if bb.intersects(worked):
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
## exactly, with no hand's jitter. Written over a thing whose top holds its foot, it rests on that thing ([method rest_on]), as
## though written `on` it. A spot where it may not stand ([method _spot_trouble]) moves it to the nearest where it may, the move
## and its reason kept for the blueprint; false, and kept in [member unstood], when none is within reach. Whether the camera sees
## it whole, or sees it in front of another thing, is its writer's to judge.
func stand_at(t: Dictionary, b: Dictionary, group: String, keep_out: Array) -> bool:
	var box: AABB = b["size"]
	var lit := not (b["wicks"] as Array).is_empty()
	var k := float(t.get("scale", 1.0))
	var basis := Basis(Vector3.UP, deg_to_rad(float(t.get("turn", 0.0)))).scaled(Vector3(k, k, k))
	var under := _holding(t, b, basis)
	if not under.is_empty():
		if rest_on(t, b, under, group, keep_out):
			return true
		unstood.pop_back()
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


## What stands where thing [param t] (built as [param b], turned and sized by [param basis]) is written with a top that holds its
## foot - every point it is looked under at ([method Resting.rest_points]) over that thing and on its top - the highest such; {}
## for none.
func _holding(t: Dictionary, b: Dictionary, basis: Basis) -> Dictionary:
	var at := _written_at(t)
	var foot := Geo.turned(b["foot"], basis)
	if foot.size() < 3:
		foot = Geo.turned(b["outline"], basis)
	var pts := Resting.rest_points(Geo.moved(foot, at))
	var placed := Geo.moved(Geo.turned(b["outline"], basis), at)
	var bb := Geo.bounds(placed)
	var best := {}
	var best_top := -INF
	for d: Dictionary in on_table:
		if not (d["bb"] as Rect2).intersects(bb) or not Geo.within(placed, d["outline"], 0.0):
			continue
		var over := true
		for q in pts:
			if not Geo.has_point(d["outline"], q):
				over = false
				break
		if not over:
			continue
		var node: Node3D = d["node"]
		var hs := Resting.heights(Resting.faces_of(node, node.transform, d["meshes"]), pts)
		var top := -INF
		for h in hs:
			top = maxf(top, h)
		var held := not is_inf(top)
		for h in hs:
			held = held and h >= top - Resting.HOLD
		if held and top > best_top:
			best = d
			best_top = top
	return best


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
## of [param sup] under its foot ([method Resting.rest_height]). A spot where it may not rest ([method _rest_trouble]) moves it to
## the nearest where it may, as [method stand_at] moves a thing; false, and kept in [member unstood], when none is within reach.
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
	var faces := Resting.faces_of(sup_node, sup_node.transform, sup["meshes"])
	var below := {}
	var cur := sup
	while not cur.is_empty() and not below.has(String(cur["name"])):
		below[String(cur["name"])] = true
		cur = _stood(String(cur.get("on", "")))
	var shape := Geo.turned(b["outline"], basis)
	var foot := Geo.turned(b["foot"], basis)
	if foot.size() < 3:
		foot = shape
	var pts := Resting.rest_points(foot)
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
## its foot ([param pts], [method Resting.rest_points]) not wholly over [param sup], nothing of [param sup] under it ([param
## faces]), a flame in front of the flame line, over [param keep_out], or in a thing it does not rest on ([param below]: the names
## under it).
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
	var h := Resting.rest_height(faces, pts)
	if is_inf(h):
		return {"why": _why("under") % name, "base": 0.0}
	return {"why": "", "base": maxf(h, 0.0)}


## Thing [param t] stood at the chosen spot ([param spot]: `{at, outline, bb, rect}`, and where it rests on another its `base` and
## `on`): under [member root], its low outline kept for what slides across the surface to go round ([member standing], grown by
## [constant FOOT_MARGIN]) - one resting on another leaves that to its support's. What stood is kept ([member on_table]) and
## handed to its owner to dress ([method take_placed]).
func put(t: Dictionary, b: Dictionary, spot: Dictionary, basis: Basis, group: String) -> void:
	var at: Vector2 = spot["at"]
	var base := float(spot.get("base", 0.0))
	var rests := not String(spot.get("on", "")).is_empty()
	var node: Node3D = b["node"]
	node.transform = Transform3D(basis, Vector3(at.x, base, at.y))
	root.add_child(node)
	var foot := Geo.moved(Geo.turned(b["foot"], basis), at)
	var low: PackedVector2Array = b.get("low", PackedVector2Array())
	low = Geo.moved(Geo.turned(low if low.size() >= 3 else b["foot"], basis), at)
	on_table.append({"name": String(t.get("name", "")), "group": group, "place": String(t.get("place", "back")),
		"node": node, "outline": spot["outline"], "bb": spot["bb"], "rect": spot["rect"], "foot": foot,
		"box": node.transform * (b["size"] as AABB), "lit": (b["wicks"] as Array).size(), "lights": [],
		"meshes": b["meshes"], "written": spot.get("written"), "moved": float(spot.get("moved", 0.0)),
		"why": String(spot.get("why", "")), "on": String(spot.get("on", "")), "base": base, "xf": node.transform,
		"size": b["size"], "low": low, "rests": rests})
	_stand(on_table[-1])
	_placed.append({"t": t, "b": b, "node": node, "basis": basis, "foot": foot, "rests": rests, "base": base, "group": group,
		"stood": on_table.size() - 1})


## Thing [param t] stood by itself before the rest, which go round it, in the room kept for it ([param room]: `center` its middle,
## `most` the room (m), `written` whether it stands at that middle or about it, off by [param number] and `inward` of the middle
## of the top; `long` how its longer side goes, `across` or `deep`; `keeps` how wide what stands in it is (m, 0: nothing), which
## it is never made too small for). False where it is nothing to stand.
func stand_apart(t: Dictionary, b: Dictionary, room: Dictionary, number: int, group: String) -> bool:
	var size: AABB = b["size"]
	if size.size.x <= 0.0 or size.size.z <= 0.0:
		return false
	var goes_deep := size.size.z > size.size.x
	var turn := (PI * 0.5 if goes_deep else 0.0) if String(room["long"]) == "across" \
		else (0.0 if goes_deep or is_equal_approx(size.size.x, size.size.z) else PI * 0.5)
	var w := size.size.z if turn != 0.0 else size.size.x
	var d := size.size.x if turn != 0.0 else size.size.z
	var most: Vector3 = room["most"]
	var k := minf(1.0, minf(most.x / w, minf(most.z / d, most.y / maxf(size.size.y, 0.001))))
	var keeps := float(room["keeps"])
	var own := Filed.room_in(b) if keeps > 0.0 else AABB()
	if own.has_volume():
		k = maxf(k, minf(1.0, keeps / (own.size.z if turn != 0.0 else own.size.x)))
	var basis := Basis(Vector3.UP, turn).scaled(Vector3(k, k, k))
	var want: Vector3 = room["center"]
	if not bool(room["written"]):
		var rng := RandomNumberGenerator.new()
		rng.seed = number
		want = FlatLay.stood_in(want, Vector2(w, d) * k, Vector2(most.x, most.z), -signf(want.x) if bool(room["inward"]) else 0.0,
			rng)
	var mid := basis * size.get_center()
	var at := Vector2(want.x - mid.x, want.z - mid.z)
	var shape := Geo.moved(Geo.turned(b["outline"], basis), at)
	put(t, b, {"at": at, "outline": shape, "bb": Geo.bounds(shape), "rect": _rect_at(size, basis, Vector3(at.x, 0.0, at.y))},
		basis, group)
	return true


## Each record of what stood made to follow its node where something moved it after it was put (a set resting it where a note
## moved it, [method Resting.rest_set]; a thing shown moved on the Props card, [method SetPart.move_to]): its box, its rect in the
## lens, its outline, its foot and its base - and what is still to be dressed likewise. The records whose node moved, as `{at: its
## index in on_table, by: how far it moved (the table's space)}`. What stands ([member standing]) is gathered again where any did.
func follow_moved() -> Array:
	var out: Array = []
	for i in on_table.size():
		var e: Dictionary = on_table[i]
		var node: Node3D = e.get("node")
		if node == null or not is_instance_valid(node) or not (e.get("xf") is Transform3D) \
				or node.transform.is_equal_approx(e["xf"]):
			continue
		var by: Transform3D = node.transform * (e["xf"] as Transform3D).affine_inverse()
		var size: AABB = e["size"]
		if not e.has("outline0"):
			e["outline0"] = e["outline"]
		e["outline"] = _flat_moved(e["outline"], by)
		e["bb"] = Geo.bounds(e["outline"])
		e["box"] = node.transform * size
		e["rect"] = _rect_at(size, node.basis, node.position)
		e["foot"] = _flat_moved(e["foot"], by)
		e["low"] = _flat_moved(e["low"], by)
		e["base"] = float(e.get("base", 0.0)) + by.origin.y
		e["xf"] = node.transform
		for d: Dictionary in _placed:
			if int(d["stood"]) == i:
				d["foot"] = e["foot"]
				d["basis"] = node.basis
				d["base"] = e["base"]
		out.append({"at": i, "by": by})
	if not out.is_empty():
		standing = []
		standing_c = PackedVector2Array()
		standing_r = PackedFloat32Array()
		for e: Dictionary in on_table:
			_stand(e)
	return out


## What stood, [param e] (a record of [member on_table]), kept for what slides across the surface to go round ([member
## standing]): its low outline grown by [constant FOOT_MARGIN], its middle and its reach - none where it rests on another.
func _stand(e: Dictionary) -> void:
	var low: PackedVector2Array = e["low"]
	if low.size() < 3 or bool(e["rests"]):
		return
	var grown := Geo.grown(low, FOOT_MARGIN)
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


## Points across and toward the viewer ([param pts]) carried by [param by], on the flat.
static func _flat_moved(pts: PackedVector2Array, by: Transform3D) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		var v := by * Vector3(q.x, 0.0, q.y)
		out.append(Vector2(v.x, v.z))
	return out


## Everything that has stood since the last asked, in the order it stood (`{t, b, node, basis, foot, rests, base, group,
## stood}`: `stood` its index in [member on_table]) - for its owner to light, shade and hand on.
func take_placed() -> Array:
	var out := _placed
	_placed = []
	return out


## What a ray from [param from] along [param dir] meets first of what stands ([method nearest]).
func met_by(from: Vector3, dir: Vector3) -> Dictionary:
	return nearest(from, dir, on_table)


## The thing a ray from [param from] along [param dir] meets first among [param things] (as [member on_table] holds them: `{name,
## meshes}`): `{thing, part}`, each mesh taken as its box where it is shown now, the part the name its mesh was given ("" for one
## Godot named itself). {} for none.
static func nearest(from: Vector3, dir: Vector3, things: Array) -> Dictionary:
	var best := {}
	var best_d := INF
	for t: Dictionary in things:
		for m: Variant in t.get("meshes", []):
			var mi := m as MeshInstance3D
			if mi == null or not is_instance_valid(mi) or not mi.is_inside_tree() or not mi.is_visible_in_tree():
				continue
			var hit: Variant = (mi.global_transform * mi.get_aabb()).intersects_ray(from, dir)
			if hit is Vector3 and from.distance_to(hit) < best_d:
				best_d = from.distance_to(hit)
				var part := String(mi.name)
				best = {"thing": String(t.get("name", "")),
					"part": "" if part.begins_with("@") or part.begins_with("MeshInstance3D") else part}
	return best


## Where each of [param things] (as described) stood, for whoever set them out, seen through an eye at [param cam] of [param fov]
## in the world under [param room]: `{stood: [{name, place, at, k, tall, ...}], left_off, left_why, by_light}` - where and how
## big, what it rests on, how far one written where it stands had to move and why, what of it is seen; what found no room and why;
## and the thing each light is of.
func told(things: Array, cam: Transform3D, fov: float, room: Node3D) -> Dictionary:
	var stood: Array = []
	var used := {}
	var left_off: Array = []
	var left_why := {}
	var by_light := {}
	for u: Variant in unstood:
		left_why[String((u as Dictionary)["name"])] = String((u as Dictionary)["why"])
	for t: Variant in things:
		var name := String((t as Dictionary).get("name", ""))
		var found := -1
		for i in on_table.size():
			if not used.has(i) and String((on_table[i] as Dictionary)["name"]) == name:
				found = i
				break
		if found < 0:
			left_off.append(name)
			continue
		used[found] = true
		var th: Dictionary = on_table[found]
		var node: Node3D = th["node"]
		var rect: Rect2 = th["rect"]
		var entry := {"name": name, "place": String(th["place"]),
			"at": Vector2((node.position.x - Tables.ORIGIN.x) * 100.0, (node.position.z - Tables.ORIGIN.y) * 100.0),
			"k": node.transform.basis.get_scale().x, "tall": rect.size.y}
		# resting on another: what, and how high its foot is
		if not String(th.get("on", "")).is_empty():
			entry["on"] = String(th["on"])
			entry["base"] = float(th.get("base", 0.0)) * 100.0
		# Written where it stands: where, how far it had to move and why, its foot and height against what
		# its spot shows, and how much of it the frame keeps
		var written: Variant = th.get("written")
		if written != null:
			var bb: Rect2 = th["bb"]
			entry["written"] = ((written as Vector2) - Tables.ORIGIN) * 100.0
			entry["moved"] = float(th.get("moved", 0.0)) * 100.0
			entry["why"] = String(th.get("why", ""))
			entry["foot"] = bb.size * 100.0
			entry["height"] = (th["box"] as AABB).end.y * 100.0
			entry["room"] = TopView.headroom_at(cam, fov, Vector2(node.position.x, node.position.z)) * 100.0
			entry["shown"] = rect.intersection(Rect2(0.0, 0.0, 1.0, 1.0)).get_area() / maxf(rect.get_area(), 1e-9)
			# ...and, out of the shot, what it still gives the picture
			if float(entry["shown"]) < ShotReach.OUT:
				entry["gives"] = ShotReach.gives(t as Dictionary, Transform3D.IDENTITY, th["box"],
					not (th.get("lights", []) as Array).is_empty(), room, cam, fov)
			entry["hands"] = bb.intersects(workspace())
		stood.append(entry)
		for li: Variant in th.get("lights", []):
			by_light[int(li)] = name
	return {"stood": stood, "left_off": left_off, "left_why": left_why, "by_light": by_light}


# --- as they are written, before any stands ------------------------------------------------------------------
#
# What is written is a set's `{things, ...}` as somebody wrote it, and where it would stand is told by `of`: `{key, places, seed,
# camera, fov, palette, carded, apart}` - the recipe and its named places, the set's number, the eye, whether it has cards, and
# whether what is kept in one of them stands by itself.

## The rules file what is said of a set as it is written is in.
const WRITTEN := "table/as_written."


## The things of set [param raw] as they are written, and what is said of them.
class Written extends RefCounted:
	var raw: Dictionary
	var of: Dictionary
	## The set made safe ([method SetPart.described]).
	var safe: Dictionary
	var things: Array

	func _init(written: Dictionary, told_of: Dictionary) -> void:
		raw = written
		of = told_of
		things = raw.get("things", [])

	## The set as it is built, made once.
	func built() -> Dictionary:
		if safe.is_empty():
			safe = SetPart.described(raw, of["palette"], String(of["places"]))
		return safe

	## The thing called [param name] as it is built; {} where it is not.
	func made(name: String) -> Dictionary:
		for t: Dictionary in built()["things"]:
			if String(t.get("name", "")) == name:
				return t
		return {}

	## Where in the list the thing called [param name] is, in any case; -1 for none.
	func index(name: String) -> int:
		var want := name.strip_edges()
		var any := -1
		for i in things.size():
			var is_called := String((things[i] as Dictionary).get("name", ""))
			if is_called == want:
				return i
			if any < 0 and not want.is_empty() and is_called.to_lower() == want.to_lower():
				any = i
		return any

	## Whether thing [param t] can be placed: a strand's path says where it lies, and what is kept in one that stands by itself
	## needs no place.
	func places(t: Dictionary) -> bool:
		return not (t.get("holds_cards") == true and bool(of["apart"])) and not Props.draped(t)

	## What thing [param t] rests on, by name; "" where it stands on the ground.
	func rest(t: Dictionary) -> String:
		var i := index(String(t["on"]) if t.get("on") is String else "")
		return "" if i < 0 or String((things[i] as Dictionary).get("name", "")) == String(t.get("name", "")) \
			else String((things[i] as Dictionary)["name"])

	## Whether thing [param t] is placed: written where it stands, or resting on a thing that is (a circle of things resting on
	## each other is none).
	func placed(t: Dictionary) -> bool:
		var seen := {}
		var cur := t
		while not cur.has("at"):
			var on := rest(cur)
			if on.is_empty() or seen.has(on):
				return false
			seen[String(cur.get("name", ""))] = true
			cur = things[index(on)]
			if not places(cur):
				return true
		return true

	## How tall thing [param t] can stand where it is written and be seen whole, meters; INF where it is not written.
	func room(t: Dictionary) -> float:
		return INF if not t.has("at") \
			else TopView.headroom_at(of["camera"], float(of["fov"]), Tables.ORIGIN + Vector2(float(t["at"][0]), float(t["at"][1]))
			* 0.01)

	## Where thing [param t] (made safe) is written to stand, in words.
	func where(t: Dictionary) -> String:
		if not places(t):
			return Rules.say(WRITTEN + "where", {"box": t.get("holds_cards") == true, "draped": t.get("holds_cards") != true})
		var on := String(t["on"]) if t.get("on") is String else ""
		if not t.has("at"):
			return Rules.say(WRITTEN + "where", {"over": not on.is_empty(), "loose": on.is_empty(), "on": on})
		return Rules.say(WRITTEN + "where", {"at": LayoutPlacer._cm(Vector2(float(t["at"][0]), float(t["at"][1]))), "on": on,
			"turn": roundi(float(t.get("turn", 0.0)))})


static func _cm(p: Vector2) -> String:
	return "[%d, %d]" % [roundi(p.x), roundi(p.y)]


# A height its spot shows, in words (INF where the frame's top never comes down over it).
static func _shows(m: float) -> String:
	return Rules.say(WRITTEN + "any_height") if is_inf(m) else PropStudio.cm(m)


## Where one that is never placed stands: what is kept where the set keeps it, a strand along its path.
static func _stands_by(t: Dictionary) -> String:
	return Rules.say(WRITTEN + "stands_by", {"box": t.get("holds_cards") == true})


## The names of the things of set [param raw] yet to be placed, or with [param all] of every one that can be.
static func unplaced(raw: Dictionary, of: Dictionary, all := false) -> Array:
	var w := Written.new(raw, of)
	return w.things.filter(func(t: Dictionary) -> bool: return w.places(t) and (all or not w.placed(t))).map(func(t: Dictionary) -> String: return String(t.get("name", "")))


## Set [param raw] as a picture shows it: every thing but those not yet placed, for which a place found would pass for one that
## was written.
static func as_placed(raw: Dictionary, of: Dictionary) -> Dictionary:
	var off := unplaced(raw, of)
	return raw.merged({"things": (raw.get("things", []) as Array).filter(func(t: Dictionary) -> bool: return not off.has(String(t.get("name", ""))))}, true)


## Each thing's number on set [param raw], by name: its place in the order written.
static func numbered(raw: Dictionary) -> Dictionary:
	var out := {}
	for t: Dictionary in raw.get("things", []):
		out[String(t.get("name", ""))] = out.size() + 1
	return out


## Set [param raw] with each of [param given] placed on it by name - its `at`, `turn` and `scale`, only those given, and the thing
## it rests `on` ("" for none): `{draft, placed: names, notes: what was not done and why}`. [param held] stand as they are, but
## those of [param free] take a place.
static func placing(raw: Dictionary, of: Dictionary, given: Variant, held: Array, free: Array) -> Dictionary:
	var out := raw.duplicate(true)
	var w := Written.new(out, of)
	var done: Array = []
	var notes: Array = []
	var no := func(reply: String, vars := {}) -> void: notes.append(Rules.say(WRITTEN + reply, vars))
	for e: Variant in given if given is Array else [given]:
		if not (e is Dictionary):
			if e != null:
				no.call("odd_entry")
			continue
		var d: Dictionary = e
		var nm := String(d.get("name", "")).strip_edges()
		var i := w.index(nm)
		var frees := free.has(nm.to_lower())
		if i < 0 or held.has(nm.to_lower()) and not frees:
			no.call("unput" if i < 0 else "fixed_stands", {"name": nm})
			continue
		if frees and d.has("scale"):
			no.call("fixed_size", {"name": nm})
			d = d.duplicate()
			d.erase("scale")
		var thing: Dictionary = w.things[i]
		if not w.places(thing):
			no.call("unplaceable", {"name": nm, "where": _stands_by(thing)})
			continue
		if d.has("at"):
			var at: Variant = d["at"]
			if at is Array and (at as Array).size() == 2 and Schema.is_number(at[0]) and Schema.is_number(at[1]):
				thing["at"] = [float(at[0]), float(at[1])]
			else:
				no.call("bad_at", {"name": nm})
		for k: String in ["turn", "scale"]:
			if d.has(k) and Schema.is_number(d[k]):
				thing[k] = float(d[k])
			elif d.has(k):
				no.call("not_number", {"name": nm, "key": k})
		if d.has("on"):
			var on := String(d["on"]).strip_edges() if d["on"] is String else ""
			var under := w.index(on)
			if on.is_empty():
				thing.erase("on")
			elif under < 0 or under == i:
				no.call("no_rest" if under < 0 else "self_rest", {"name": nm, "on": on})
			else:
				thing["on"] = String((w.things[under] as Dictionary)["name"])
		done.append(nm)
	return {"draft": out, "placed": done, "notes": notes}


## What is wrong with a thing written where it stands, as [method told] has it ([param d]): `lines`, and how
## many of them are `faults` - moved from where it was written, taller than its spot shows, or out of the shot giving the picture
## nothing and not built to be worked (built for nobody). Out of the shot for the work or for what it gives, or partly cut off by
## the frame's side, is said and is no fault: a full table runs off the sides.
static func notes_of(d: Dictionary) -> Dictionary:
	var out := PackedStringArray()
	var faults := 0
	if float(d.get("moved", 0.0)) >= 0.5:
		out.append(Rules.say(WRITTEN + "moved", {"cm": roundi(float(d["moved"])), "written": _cm(d["written"]),
			"why": String(d.get("why", ""))}))
		faults += 1
	if d.has("room") and float(d.get("height", 0.0)) > float(d["room"]) + 0.5:
		out.append(Rules.say(WRITTEN + "cut_top", {"height": PropStudio.cm(float(d["height"]) * 0.01),
			"room": PropStudio.cm(float(d["room"]) * 0.01)}))
		faults += 1
	if d.has("shown") and float(d["shown"]) < ShotReach.OUT:
		var gives: Array = d.get("gives", [])
		if not gives.is_empty():
			out.append(Rules.say(WRITTEN + "out_giving", {"gives": DataPath.listed(gives)}))
		elif bool(d.get("worked", false)):
			out.append(Rules.say(WRITTEN + "out_worked"))
		else:
			out.append(Rules.say(WRITTEN + "out_idle"))
			faults += 1
	elif d.has("shown") and float(d["shown"]) < 0.999:
		out.append(Rules.say(WRITTEN + "part_shown", {"shown": roundi(float(d["shown"]) * 100.0)}))
	return {"lines": out, "faults": faults}


## Where each thing [param got] ([method told], with what was `laid` out of what it was built into) has stands, and what was left
## off: `{lines, faults, idle}` - how many were left off, moved from where they were written or stand taller than their spot
## shows, and the names of those out of the shot for nobody. One made smaller to fit is said at the size it is shown, no fault.
## Set [param raw] is what was written; [param numbers]: each one's number, by name.
static func stood_told(raw: Dictionary, of: Dictionary, got: Dictionary, numbers: Dictionary) -> Dictionary:
	var w := Written.new(raw, of)
	var idle: Array = []
	for d: Dictionary in got.get("stood", []):
		var i := w.index(String(d["name"]))
		d["worked"] = i >= 0 and ShotReach.worked((w.things[i] as Dictionary).get("parts"))
		if ShotReach.idles(d):
			idle.append(String(d["name"]))
	var lines := PackedStringArray()
	var faults := 0
	for d: Dictionary in got["stood"]:
		var at: Vector2 = d["at"]
		if d.get("written") == null:
			var k := float(d["k"])
			lines.append(Rules.say(WRITTEN + "stood_placed", {"name": String(d["name"]), "place": String(d["place"]),
				"x": roundi(absf(at.x)), "right": at.x >= 0.0, "z": roundi(absf(at.y)), "near": at.y >= 0.0,
				"tall": roundi(float(d["tall"]) * 100.0), "shrunk": k < 0.995, "size": roundi(k * 100.0)}))
			continue
		var notes := notes_of(d)
		faults += int(notes["faults"])
		lines.append(Rules.say(WRITTEN + "stood_written",
			{"number": _number(numbers, String(d["name"])), "name": String(d["name"]),
			"rests": d.has("on"), "on": String(d.get("on", "")),
			"up": PropStudio.cm(float(d.get("base", 0.0)) * 0.01) if d.has("on") else "", "at": _cm(at),
			"tall": roundi(float(d["tall"]) * 100.0), "notes": "; ".join(notes["lines"])}))
	var why: Dictionary = got.get("left_why", {})
	for n: Variant in got["left_off"]:
		if why.has(String(n)):
			lines.append(Rules.say(WRITTEN + "left_off_why", {"number": _number(numbers, String(n)), "name": String(n),
				"most": roundi(limits(String(of["key"])).moved * 100.0), "why": String(why[n])}))
		else:
			lines.append(Rules.say(WRITTEN + "left_off", {"name": String(n), "carded": of["carded"]}))
	for l: Dictionary in got.get("laid", []):
		lines.append(Rules.say(WRITTEN + ("laid_out" if bool(l.get("laid", false)) else "laid_through"),
			{"what": String(l["what"]), "mm": Effects._mm(float(l["deep"])), "in": String(l["in"])}))
	return {"lines": Array(lines), "faults": faults + (got["left_off"] as Array).size(), "idle": idle}


static func _number(numbers: Dictionary, name: String) -> String:
	return ("%d. " % int(numbers[name])) if numbers.has(name) else ""


## Every thing of set [param raw] on its plan, in words, numbered in the order written: where it stands, how it is turned, its
## foot and height against what its spot shows - and what moved it, kept it off, or has yet to place it. [param got]: where each
## stood ([method told]); empty, where each was written.
static func plan_told(raw: Dictionary, of: Dictionary, got: Dictionary) -> PackedStringArray:
	var w := Written.new(raw, of)
	var out := PackedStringArray()
	var by_name := {}
	for s: Variant in got.get("stood", []):
		by_name[String((s as Dictionary)["name"])] = s
	var left: Array = got.get("left_off", [])
	var why: Dictionary = got.get("left_why", {})
	for i in w.things.size():
		var t: Dictionary = w.things[i]
		var nm := String(t.get("name", ""))
		var head := "%d. %s" % [i + 1, nm]
		if not w.places(t):
			out.append("%s: %s" % [head, _stands_by(t)])
			continue
		if not w.placed(t):
			out.append(Rules.say(WRITTEN + "plan_unplaced",
				{"head": head, "on": String(t.get("on", "")) if t.get("on") is String else ""}))
			continue
		var built := w.made(nm)
		if built.is_empty():
			out.append(Rules.say(WRITTEN + "plan_unbuilt", {"head": head}))
			continue
		if left.has(nm):
			out.append(Rules.say(WRITTEN + "plan_left_off", {"head": head, "where": w.where(built),
				"most": roundi(limits(String(of["key"])).moved * 100.0), "rests": built.has("on"), "known": why.has(nm),
				"why": String(why.get(nm, ""))}))
			continue
		var k := float(built.get("scale", 1.0))
		var d: Dictionary = by_name.get(nm, {})
		if not d.is_empty():
			d["worked"] = ShotReach.worked(t.get("parts"))
		var said := {"head": head, "where": w.where(built), "scaled": absf(k - 1.0) > 0.005, "scale": roundi(k * 100.0),
			"rests": d.has("on"), "on": String(d.get("on", "")),
			"up": PropStudio.cm(float(d.get("base", 0.0)) * 0.01) if d.has("on") else "",
			"seen": d.has("foot"), "carded": of["carded"]}
		if d.has("foot"):
			var notes := ""
			for n: Variant in notes_of(d)["lines"]:
				notes += "; " + String(n)
			said.merge({"x": PropStudio.cm(float((d["foot"] as Vector2).x) * 0.01),
				"z": PropStudio.cm(float((d["foot"] as Vector2).y) * 0.01), "height": PropStudio.cm(float(d["height"]) * 0.01),
				"room": _shows(float(d["room"]) * 0.01), "notes": notes, "hands": bool(d.get("hands", false))})
		else:
			said["room"] = _shows(w.room(built))
		out.append(Rules.say(WRITTEN + "plan", said))
	return out


## One block per thing of set [param raw] named: its place, its size, its flames - and everything the builder could not make as
## written.
static func things_told(raw: Dictionary, of: Dictionary, names: Array) -> PackedStringArray:
	var w := Written.new(raw, of)
	var seed := int(of["seed"])
	var out := PackedStringArray()
	for nm: Variant in names:
		var at := _exactly(w.things, String(nm))
		if at < 0:
			continue
		var t: Dictionary = w.things[at]
		var troubles := wrong(w, t)
		var built := w.made(String(nm))
		if built.is_empty():
			out.append(Rules.say(WRITTEN + "unbuilt_thing",
				{"number": at + 1, "name": String(nm), "troubles": "; ".join(troubles)}))
			continue
		var b := Props.build(built, w.built()["materials"], hash([seed, at, "describe"]))
		var box: AABB = b["size"]
		var node: Node3D = b["node"]
		var shrunk := node.get_child_count() > 0 and (node.get_child(0) as Node3D).scale.x < 0.999
		var flames := (b["wicks"] as Array).size()
		var moves := Rides.moves_told(b, raw, seed)
		var over := int(b.get("over", 0))
		var top := Resting.top_of(node)
		node.free()
		var group := String(built.get("group", ""))
		var count := Props.parts_in(built.get("parts", []))
		var k0 := float(built.get("scale", 1.0))
		out.append(Rules.say(WRITTEN + "thing", {"number": at + 1, "name": String(nm), "where": w.where(built), "group": group,
			"size": PropStudio.size_text(box), "parts": count, "one": count == 1, "lit": flames > 0, "flames": flames,
			"one_flame": flames == 1, "top": bool(top["holds"]),
			"top_w": PropStudio.cm((top["size"] as Vector2).x * k0), "top_d": PropStudio.cm((top["size"] as Vector2).y * k0),
			"top_up": PropStudio.cm(float(top["up"]) * k0)}))
		if not moves.is_empty():
			out.append(Rules.say(WRITTEN + "moves", {"moves": moves}))
		if shrunk:
			troubles.append(Rules.say(WRITTEN + "shrunk", {"cm": roundi(Props.MAX_SIZE)}))
		if over > 0:
			troubles.append(Rules.say(WRITTEN + "triangles", {"most": Props.MAX_TRIANGLES, "over": over, "one": over == 1}))
		var wrote := 0
		for p: Variant in t.get("parts", []) if t.get("parts") is Array else []:
			if p is Dictionary:
				wrote += Props.flames_written(p as Dictionary)
		if wrote > flames:
			troubles.append(Rules.say(WRITTEN + "unlit", {"unlit": wrote - flames, "things": limits(String(of["key"])).lit,
				"flames": Props.MAX_FLAMES}))
		var k := float(built.get("scale", 1.0))
		var room := w.room(built)
		if box.size.y * k > room + 0.005:
			troubles.append(Rules.say(WRITTEN + "too_tall",
				{"height": PropStudio.cm(box.size.y * k), "room": PropStudio.cm(room)}))
		for tr in troubles:
			out.append("   - " + tr)
	return out


static func _exactly(things: Array, name: String) -> int:
	for i in things.size():
		if String((things[i] as Dictionary).get("name", "")) == name:
			return i
	return -1


## What cannot be made of thing [param t] of [param w] as written ([method Props.wrong]), and what is no place to stand it: a line
## each.
static func wrong(w: Written, t: Dictionary) -> PackedStringArray:
	var out := Props.wrong(t, DataPath.record(w.raw.get("materials")))
	if not (t.get("parts") is Array) or (t["parts"] as Array).is_empty():
		return out
	var place := String(t.get("place", "")).strip_edges().to_lower()
	if not t.has("at") and not place.is_empty() and not NamedPlaces.of(String(w.of["places"])).zones.has(place):
		out.append(Rules.say(WRITTEN + "not_place", {"place": place}))
	if t.has("at") \
		and not (t["at"] is Array and (t["at"] as Array).size() == 2 and Schema.is_number(t["at"][0])
		and Schema.is_number(t["at"][1])):
		out.append(Rules.say(WRITTEN + "at_unplaced"))
	if t.get("on") is String and not String(t["on"]).strip_edges().is_empty() and w.rest(t).is_empty():
		out.append(Rules.say(WRITTEN + "rests_on_nothing", {"on": String(t["on"]).strip_edges()}))
	return out


## ...of the thing of set [param raw] called [param name], in a line.
static func wrong_told(raw: Dictionary, of: Dictionary, name: String) -> String:
	var w := Written.new(raw, of)
	var at := _exactly(w.things, name)
	return "; ".join(wrong(w, w.things[at])) if at >= 0 else ""


## Set [param raw] as a whole against how many lit things its look asked for ([param asked]): those lit, and the others.
static func tally_told(raw: Dictionary, of: Dictionary, asked: int) -> String:
	var things: Array = Written.new(raw, of).built()["things"]
	var most := limits(String(of["key"]))
	var lit := things.filter(func(t: Dictionary) -> bool:
		return (t.get("parts", []) as Array).any(func(p: Dictionary) -> bool: return Props.flames_of(p) > 0)).size()
	var want := clampi(asked, 0, most.lit)
	return Rules.say(WRITTEN + "tally",
		{"lit": lit, "one_lit": lit == 1, "asked": want, "others": things.size() - lit, "one_other": things.size() - lit == 1,
		"most": most.things - want})


## Spot [param at] (x by z, meters) as a thing's `at` is written, whole centimeters; null for none.
static func spot_told(at: Variant) -> Variant:
	return null if not (at is Vector2) \
		else [roundi(((at as Vector2).x - Tables.ORIGIN.x) * 100.0), roundi(((at as Vector2).y - Tables.ORIGIN.y) * 100.0)]

extends RefCounted
class_name LaidTop

## LaidTop - a crowded top built whole from its layout recipe (`data/layouts/`, [Layout]) and a number: the room, the desk itself,
## every thing on it a role's make ([PropMakes]) stood where the recipe lays it, the small things packed where there is room, and
## what runs between them - cords, paper, what grows over it all. No thing, place or count is named here: each is a row of the
## recipe, and a row may be left out.
##
## The recipe's rows, beside those [Layout] reads (`stand`, `fit`, rows and fans):
##   top      `{w, far, near, y}` (m): the top's width, its far and near edges, its height
##   seat     the eye it is all seen from
##   hides    how much of a face that must be seen a thing packed may hide: `{most, of: {thing: share}}`
##   room     the room round it ([RoomShell]); desk: the desk itself ([DescribedTop])
##   things   what stands on it, in the order it is built ([constant THING]): what comes later is kept clear of what came before
##   leans    ways the eye leans to look at a face, by name ([constant SetSpots.EYE]); spots: where the camera goes ([SetSpots])
##   wires cords that run where they always run ([Wires]); cables: cords that find their way ([CordLay]), their `colors` by turns
##   rings the rings wet feet left ([DriedRing]) roots what grows round and over it ([Growth]) faces what its things have printed
##   on them ([TopPart]): `{name: {face, dated}}` keeps what a note keeps of it beside each role's make, by name ([constant
##   KEEP]): `desk` the desk itself, `roots` what grows,
##            any other told in a form and worn by what its rows say ([MakeDress])
##   said     what it is called on its cards ([constant SAID])
##
## A THING'S MAKE IS DRAWN FROM THE NUMBER AND ITS `salt`, and everything else from the number and a name: renaming one redraws
## every top ever laid. A set generator ([constant SetPart.GENERATORS] `laid_top`): [method generate] says what it hands back.
##
## A LOOK IS SET OUT THE SAME WAY ([method dress], [DressedTop]): its top as a card table's is ([BuiltTop], never a painted one),
## or the kept prop's working surface where that was; what holds it up never in the shot; each thing a prop of its set's stock,
## packed round what is worked by its layout. WHAT A HAND PLACED STAYS WHERE IT IS on either ([SetDown]), the rest packed round
## it.
##
## Touches no tree: it is built on a worker.
##
## Test: tests/world/dressed_top_unit.gd (a counter), tests/world/laid_top_unit.gd (a watchmaker's bench, by rows alone),
## tests/world/dispatch_check.gd.

## One thing of a recipe's `things`.
const THING := {"type": "record", "fields": {
	"blurb": {"type": "text"},
	"key": {"type": "key", "required": true, "blurb": "What it is here; its role unless `role` says another."},
	"role": {"type": "ref", "to": "roles"},
	"salt": {"type": "text", "blurb": "What its make is drawn with from the number (none: its role)."},
	"place": {"type": "key", "blurb": "Which place of `stand` is its (none: its key). A thing of `fit`'s rows is packed."},
	"at": {"type": "vec3", "blurb": "Where it stands in the room, off the top: nothing on the top is kept from it."},
	"by": {"type": "key", "blurb": "Its make's point that comes to its place (none: its foot)."},
	"mirrored": {"type": "toggle", "default": false, "blurb": "Its make is turned left for right with the set."},
	"raised": {"type": "ref", "to": "roles", "blurb": "The role of what it stands up on, one thing with it."},
	"on": {"type": "map", "blurb": "It stands on another thing, turned as that is.", "fields": {
		"thing": {"type": "key"}, "over": {"type": "key", "blurb": "Over the middle of this face of it..."},
		"middle": {"type": "key", "blurb": "...by the middle of this face of its own."}}},
	"held": {"type": "key", "blurb": "The recipe's row of what holds it where it is seen best ([SightFit])."},
	"leans": {"type": "key", "blurb": "How the eye leans to it there (`leans`)."},
	"copies": {"type": "record", "blurb": "Many copies of it in the recipe's rows of this key, one a label handed.", "fields": {
		"says": {"type": "key", "blurb": "The face its label is written on."},
		"wears": MakeDress.MANY,
		"opens": {"type": "key", "default": "", "blurb": "What opens it: its box is taken opened out."},
		"looks": {"type": "record", "default": {"up": 0.02, "lid": 0.02, "lean": 0.18, "lean_lid": 0.3}, "fields": {
			"up": {"type": "meters", "default": 0.02}, "lid": {"type": "meters", "default": 0.02},
			"lean": {"type": "meters", "default": 0.18}, "lean_lid": {"type": "meters", "default": 0.3}}}}},
	"reads": {"type": "list", "of": {"type": "key"}, "default": [],
		"blurb": "Its make's faces that must be seen from the seat."},
	"reads_whole": {"type": "toggle", "default": false, "blurb": "The whole of it must be."},
	"inks": {"type": "list", "of": MakeDress.INK, "default": []},
	"prints": {"type": "map", "of": MakeDress.PRINT, "default": {}},
	"unshadowed": {"type": "list", "of": {"type": "key"}, "default": [], "blurb": "Its make's faces that cast no shadow."},
	"paper": {"type": "key", "blurb": "The recipe's row of the paper it feeds ([FedPaper])."},
	"pages": {"type": "ref", "to": "plays", "blurb": "How much paper its picture shows ([PrintedLines])."},
	"fixed": {"type": "toggle", "default": false, "blurb": "Only ever the set's own: never offered to be another make."},
	"spare": {"type": "toggle", "default": false, "blurb": "The set can do without it: a person may take it off."},
	"asked": {"type": "toggle", "default": false, "blurb": "Only where what is shown uses it."},
	"lifted": {"type": "toggle", "default": false, "blurb": "It is lifted to the mouth ([WorkPart] `drinks`)."},
	"taken": {"type": "key", "blurb": "The recipe's row of how it is taken up to be read ([TakenUp])."}}}

## One thing of a recipe's `keeps`.
const KEEP := {"type": "record", "fields": {
	"form": {"type": "ref", "to": "forms", "blurb": "What it is told in (none: what grows, its own row's)."},
	"role": {"type": "key", "default": "",
		"blurb": "The role whose entry on the Props card says it (none: an entry of its own)."},
	"name": {"type": "text", "default": "", "blurb": "An entry of its own's name..."},
	"tip": {"type": "text", "default": "", "blurb": "...and what each of it says on hover: itself..."},
	"choose": {"type": "text", "default": "Pick another from many drawn, each pictured."},
	"roll": {"type": "text", "default": "Every property you have not set drawn again."},
	"own": {"type": "text", "default": "Back to its own."},
	"stays": {"type": "text", "default": "It stays.", "blurb": "...and why it is never taken off."}}}

## What a recipe's `said` calls its top on the note's cards.
const SAID := {"type": "record", "fields": {
	"it": {"type": "text", "default": "the top", "blurb": "Its name in a sentence."},
	"group": {"type": "text", "default": "In the scene", "blurb": "What its things stand under on the Props card..."},
	"group_tip": {"type": "text", "default": "Everything the show works. Choose… another make to play a part, or open its picture to turn it and refine it."},
	"choose": {"type": "text",
		"default": "Pick another to play this part, from your library. Whichever it is, the show works it the same way."},
	"own": {"type": "text", "default": "Its own", "blurb": "The button back to its own make."},
	"own_tip": {"type": "text", "default": "Back to its own."},
	"lacking": {"type": "text", "default": "its own plays it", "blurb": "What follows where a refine lacks what the show works."},
	"counted": {"type": "text", "default": "{count} of them ({labels}); {acts} things done.",
		"blurb": "What the script asks, on the Format card: how many copies, their labels, how many acts."}}}

## How many points round its edge a look's top is drawn with, for what rests on it.
const GROUND_RAYS := 48
## Where whoever works at a look's top sees it from: how high over it and how far before its middle (m).
const SEAT := Vector2(0.5, 0.62)
## How high over the top a part's underside must be for what grows along it to pass under: anything lower would rest on it.
const HEADROOM := 0.12

## The recipe read, its things' rows by key, and the number it is laid by.
var recipe: Dictionary
var rows := {}
var seed := 1
var makes := {}                   # what is chosen in place of its own, by role, and what a note keeps of its forms
var placed := {}                  # where a hand put things of it, by key: `places`, `turns` and `sizes` ([SetDown])

var root: Node3D
var on: StoodOn
var spots: SetSpots
var rigs := {}                    # a thing (and what raises it) -> its make's rig; copies are each their own
var copies: Array = []            # each copy: {label, node, rig, home, and its faces by name}
var copied := ""                  # the thing they are copies of
var flip := 1.0                   # 1 or -1: the set as written, or mirrored
var clear: Array = []             # AABBs of what fills the air, which nothing grows through
var paper: FedPaper = null
var taken: TakenUp = null
var opened := AABB()              # a copy opened out, in its own space
var cable_paths: Array = []
var held := {}                    # what [SightFit] found, and its `row`, `held` and the holder's `rig`

var _labels := PackedStringArray()
var _wants := {}
var _pictures := {}
var _lit: Array = []              # faces lit from behind that go dark with the power, and how strongly they glow
var _lit_glow := 0.0
var _lifted := ""
var _cables: Array[Node] = []


## The recipe [param key]'s top ("": a look's, [method dress]), laid by number [param number] with [param chosen] makes.
func _init(key: String, number: int, chosen := {}) -> void:
	seed = number
	makes = chosen
	if not key.is_empty():
		recipe = Layout.recipe(key)
		rows = things_of(key)


## The rows of recipe [param key]'s things by key, filled, in order.
static func things_of(key: String) -> Dictionary:
	var out := {}
	for th: Dictionary in Layout.recipe(key).get("things", []):
		out[String(th["key"])] = Schema.filled(th, THING)
	return out


## The roles recipe [param key] stands makes of, in order, what raises one after it: `{role: {key, spare, asked, salt}}`.
static func roles_of(key: String) -> Dictionary:
	var out := {}
	var things := things_of(key)
	for k: String in things:
		var row: Dictionary = things[k]
		if bool(row["fixed"]):
			continue
		out[role_of(row)] = {"key": k, "spare": bool(row["spare"]), "asked": bool(row["asked"]), "salt": salt_of(row)}
		if row.has("raised"):
			out[String(row["raised"])] = {"key": k, "spare": false, "asked": false, "salt": String(row["raised"])}
	return out


## What a note may keep of recipe [param key]'s top beside its things' makes, each with what it is told ([Roll]): `{name: rows}`.
static func kept_of(key: String) -> Dictionary:
	var out := {}
	var keeps := keeps_of(key)
	for name: String in keeps:
		var row: Dictionary = keeps[name]
		out[name] = Data.read("forms", String(row["form"])) if row.has("form") \
			else (Layout.recipe(key)["roots"] as Dictionary)["told"]
	return out


## Recipe [param key]'s `keeps` rows ([constant KEEP]) by name, filled.
static func keeps_of(key: String) -> Dictionary:
	var out := {}
	var keeps: Dictionary = Layout.recipe(key).get("keeps", {})
	for name: String in keeps:
		out[name] = Schema.filled(keeps[name], KEEP)
	return out


## Recipe [param key]'s `said` row, filled; every default for "".
static func said_of(key: String) -> Dictionary:
	return Schema.filled(Layout.recipe(key).get("said", {}) if not key.is_empty() else {}, SAID)


## What [param told] (a note's block) chooses for recipe [param key]'s top, made safe: `{role: its make}` from its `things`, and
## each of what it keeps ([method kept_of]), `{seed, <fields set>}` - only what is otherwise than the top's own.
static func makes_of(key: String, told: Dictionary) -> Dictionary:
	var out := {}
	var things: Dictionary = told["things"] if told.get("things") is Dictionary else {}
	var roles := roles_of(key)
	for role: Variant in things:
		if roles.has(role) and PropMakes.valid_for(String(role), things[role]) and not (things[role] as Dictionary).is_empty():
			out[String(role)] = (things[role] as Dictionary).duplicate(true)
	var kept := kept_of(key)
	for name: String in kept:
		var spec := Roll.clean_spec(kept[name], told.get(name))
		if not spec.is_empty():
			out[name] = spec
	return out


static func role_of(row: Dictionary) -> String:
	return String(row.get("role", row["key"]))


static func salt_of(row: Dictionary) -> String:
	return String(row.get("salt", role_of(row)))


## Where the eye sits and what the whole top is seen by (the `home` spot), the same for every number: asked before one is laid.
static func home_of(key: String) -> Dictionary:
	var from := Layout.recipe(key)
	return SetSpots.new(from.get("spots", {}), StoodOn.new(from["top"], null, _vec3(from["seat"])), {}).of("home")


static func _vec3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


# --- built --------------------------------------------------------------------------------------------------------------

## A set as [constant SetPart.GENERATORS] asks for one: the recipe [param told]'s `recipe` names, from [param inputs] `{labels,
## seed, tex, wants, makes}` - the copies' labels, the number, the pictures its faces are printed with by name, the things only
## some sets have, what was chosen. Hands back `{root, things, floor, over_time}` and, for the parts that work it: `desk` this and
## `desk_root` the space its ways are in; `spots`, `phone_spot` ([AttentionPart]); `stands_at`; `phones` its copies, `phone_box`,
## `held_xf`, `held_clear` ([Called]); `feed_paper`, `sheet`, `wear_print` ([FacePlaysPart]); `lit_cards`, `card_glow`
## ([StatesPart]); `tablet_home`, `tablet_held`, `tablet_drawn`, `tablet_route`, `tablet_secs` ([Paged]);
## `way_clear` how a way past it clears ([WorkPart]); `work_nodes`; `roots` what grew.
##
## ...or, where [param inputs] hold a `look` ([method DressedTop.of]; `{look, seed, face}`), that look set out: told [param told]
## over what it was drawn with (`clear`: half the stretch round the work's middle where nothing is laid, though what a hand placed
## stands wherever it was put), `{root, things: [{key, role, made, settle}], ground, floor, fixtures, work, desk}`.
static func generate(inputs: Dictionary, told: Dictionary) -> Dictionary:
	if inputs.get("look") is Dictionary:
		return _dressed_set(inputs, told)
	var s := LaidTop.new(String(told["recipe"]), int(inputs.get("seed", 1)), inputs.get("makes", {}))
	s.placed = inputs.get("placed", {})
	var node := s.build(inputs.get("labels", PackedStringArray()), inputs.get("tex", {}), inputs.get("wants", {}))
	var root := Node3D.new()
	root.add_child(node)
	var out := {"root": root, "desk": s, "desk_root": s.root, "floor": 0.0, "over_time": [], "spots": s.spots.offered(),
		"phone_spot": s.copy_spot, "stands_at": s.stands_at, "phones": s.copies, "phone_box": s.opened, "held_xf": s.laid_open,
		"held_clear": s.on.held_clear, "way_clear": s.on.way_clear, "lit_cards": s._lit, "card_glow": s._lit_glow,
		"work_nodes": {}}
	var r := s.grown()
	if r != null:
		root.add_child(r.node())
		out["roots"] = r
		(out["over_time"] as Array).append(r.show_at)
	s.lay_cables(r.over("top") if r != null else [], r.off_surfaces() if r != null else [])
	var things: Array = []
	for k: String in s.rigs:
		things.append({"key": k, "role": k, "rig": s.rigs[k]})
	out["things"] = things
	if s.paper != null:
		out.merge({"feed_paper": s.paper.feed, "sheet": CordLay.sheet(s.paper.row), "wear_print": s.paper.wear})
	if s._lifted in s.on.things:
		out["work_nodes"][s._lifted] = s.on.things[s._lifted]
	if s.taken != null:
		var way := s.taken.drawn()
		var route := s.taken.route(way)
		out["work_nodes"][s.taken.key] = s.on.things[s.taken.key]
		out.merge({"tablet_home": s.taken.home, "tablet_held": func() -> Transform3D: return s.taken.held, "tablet_drawn": way,
			"tablet_route": route, "tablet_secs": s.taken.secs(way, route)})
	return out


## The top built out of the tree, its copies labeled [param labels], its faces printed with [param pictures] by name, with what of
## its asked-for things [param wants] names: everything but what grows ([method grown]) and the cords that find their way round it
## ([method lay_cables]).
func build(labels: PackedStringArray, pictures: Dictionary, wants := {}) -> Node3D:
	_labels = labels
	_pictures = pictures
	_wants = wants
	root = Node3D.new()
	root.name = "Top"
	on = StoodOn.new(recipe["top"], root, _vec3(recipe["seat"]))
	var hides: Dictionary = recipe.get("hides", {})
	on.hide_most = float(hides.get("most", on.hide_most))
	on.hide_most_of = hides.get("of", {})
	spots = SetSpots.new(recipe.get("spots", {}), on, rigs)
	spots.leaning = recipe.get("leans", {})
	on.close_up = spots.leans
	var r := _drawn("layout")
	var stood := Layout.stand(recipe["stand"], r)
	flip = float(stood["flip"])
	on.at = stood["at"]
	on.turn = stood["turn"]
	spots.flip = flip
	spots.row_place = func(col: int, row: int) -> Vector2: return _row_place(col, row)
	if recipe.has("room"):
		root.add_child(RoomShell.build(RoomShell.row_of(recipe["room"]), seed))
	if recipe.has("desk"):
		var row := DescribedTop.row_of(recipe["desk"])
		var spec: Dictionary = makes.get("desk", {})
		root.add_child(DescribedTop.build(row, on.top, DescribedTop.values(row, spec), own_seed(spec, seed)))
	var packed := {}
	for k: String in rows:
		var row: Dictionary = rows[k]
		if bool(row["asked"]) and not _wants.has(k):
			continue
		if aside(row):
			continue
		if _by_hand(row):
			continue
		if _is_packed(k):
			packed[k] = _made_to_pack(row)
		else:
			_stand(row)
	_pack(packed)
	_dress_round()
	on.harden()
	return root


## The seed a thing kept as [param spec] (`{seed, ...}`) is drawn with: its own, else [param else_seed].
static func own_seed(spec: Dictionary, else_seed: int) -> int:
	return int(spec["seed"]) if typeof(spec.get("seed")) in [TYPE_INT, TYPE_FLOAT] else else_seed


func _drawn(salt: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, salt])
	return r


## Whether thing [param row] is taken off: a spare one a person took off.
func aside(row: Dictionary) -> bool:
	return bool(row["spare"]) and (makes.get(role_of(row), {}) as Dictionary).get("aside") == true


## Thing [param row] stood where a hand put it ([member placed]), kept on the top and turned as the hand left it, what is packed
## later packed round it; false where none did, or where it stands by another thing, in rows or in the air.
func _by_hand(row: Dictionary) -> bool:
	var key := String(row["key"])
	var p: Variant = SetDown.held(placed, key)
	if not (p is Vector2) or row.has("copies") or row.has("held") or row.has("on") or row.has("at"):
		return false
	var place := String(row.get("place", key))
	var half := float(on.top["w"]) * 0.5
	on.at[place] = (p as Vector2).clamp(Vector2(-half, float(on.top["far"])), Vector2(half, float(on.top["near"])))
	on.at[key] = on.at[place]
	var turns: Variant = placed.get("turns")
	var told: Variant = (turns as Dictionary).get(key) if turns is Dictionary else null
	if told is float or told is int:
		on.turn[place] = float(told)
	_stand(row)
	return true


func _is_packed(key: String) -> bool:
	return ((recipe.get("fit", {}) as Dictionary).get("rows", {}) as Dictionary).has(key)


## Role [param role]'s make on this top, built and rigged: the one chosen, else its own, drawn from the number and [param salt],
## [param times] its own size. Its node stands at the origin, its foot on y = 0, its front toward the viewer; its rods are thin
## ([constant Layout.THIN]).
func rig_of(role: String, salt: String, times := 1.0) -> PropRig:
	var choice: Variant = makes.get(role, {})
	var b := PropMakes.made(role, choice if PropMakes.valid(choice) else {}, hash([seed, salt]))
	if not (b.get("node") is Node3D):
		b = {"node": Node3D.new(), "size": AABB()}
	elif not is_equal_approx(times, 1.0):
		b = PropMakes.fitted(b, times, [])
	var rig := PropRig.new(b)
	rig.node.name = role.to_pascal_case()
	for mi: MeshInstance3D in rig.node.find_children("*", "MeshInstance3D", true, false):
		if String(mi.get_meta("shape", "")) == "tube" and mi.mesh != null:
			mi.mesh.set_meta(Layout.THIN, true)
	return rig


## What of [param rig] is put where it goes: its own node, or where it was made larger or smaller to play its part ([method
## PropMakes.fitted]: its node's scale says so) one that holds it, so whatever moves it never undoes its size.
static func held_by(rig: PropRig) -> Node3D:
	if rig.node.scale.is_equal_approx(Vector3.ONE):
		return rig.node
	var by := Node3D.new()
	by.name = rig.node.name
	by.add_child(rig.node)
	return by


func _rig(row: Dictionary) -> PropRig:
	return rig_of(role_of(row), salt_of(row), SetDown.sized(placed, String(row["key"])))


## Thing [param key]'s own size (m).
func size_of(key: String) -> Vector3:
	var rig: PropRig = rigs.get(key)
	return (rig.built["size"] as AABB).size if rig != null and rig.built.get("size") is AABB else Vector3(0.08, 0.1, 0.08)


# --- what stands where it is written ------------------------------------------------------------------------------------

func _stand(row: Dictionary) -> void:
	if row.has("copies"):
		_stand_copies(row)
		return
	if row.has("held"):
		_hold(row)
		return
	var key := String(row["key"])
	if row.has("at"):
		var far_off := _rig(row)
		far_off.node.position = _vec3(row["at"])
		root.add_child(far_off.node)
		rigs[key] = far_off
		return
	if row.has("on"):
		_stand_on(row)
		return
	var place := String(row.get("place", key))
	var yaw := deg_to_rad(float(on.turn.get(place, 0.0)))
	var rig := _rig(row)
	var up := rig_of(String(row["raised"]), String(row["raised"])) if row.has("raised") else null
	var foot := up if up != null else rig
	var basis := Basis(Vector3.UP, yaw)
	if bool(row["mirrored"]):
		basis = basis * Basis.from_scale(Vector3(flip, 1.0, 1.0))
	var by: Variant = foot.point(String(row["by"])) if row.has("by") else null
	var stands := held_by(foot)
	if by is Vector3:
		by = foot.node.basis * (by as Vector3)
	stands.transform = Transform3D(basis, on.over(on.at_of(place)) - (basis * (by as Vector3) if by is Vector3 else Vector3.ZERO))
	root.add_child(stands)
	if up != null:
		rigs[String(row["raised"])] = up
		rig.node.position = Vector3(0.0, (up.built.get("size", AABB()) as AABB).end.y, 0.0)
		stands.add_child(rig.node)
	rigs[key] = rig
	if bool(row["mirrored"]) and flip < 0.0:
		_square_lights(rig)
	_dress(row, rig)
	on.stand(key, stands)
	_seen(row, rig, stands)
	if row.has("paper"):
		var pages := PrintedLines.new(Data.read("plays", String(row["pages"]))).sheets()
		paper = FedPaper.new(recipe[String(row["paper"])], on, key, rig, root, hash([seed, "heap"]), pages)
		clear.append_array(paper.fills)


## The lights of a make turned left for right set square in the set, aimed where it aims them: a light under a mirrored node
## shines the wrong way.
func _square_lights(rig: PropRig) -> void:
	for l: Light3D in rig.lights():
		var w := on.place_of(l)
		var aim := (w.basis * Vector3.FORWARD).normalized()
		l.get_parent().remove_child(l)
		root.add_child(l)
		l.transform = Transform3D(Basis.looking_at(aim, Vector3.UP if absf(aim.dot(Vector3.UP)) < 0.98 else Vector3.BACK),
			w.origin)


## Thing [param row] standing on another ([method atop]), turned as that is, its own face's middle over the other's.
func _stand_on(row: Dictionary) -> void:
	var what: Dictionary = row["on"]
	var under := String(what["thing"])
	if not rigs.has(under):
		return
	var below: PropRig = rigs[under]
	var rig := _rig(row)
	var stands := held_by(rig)
	stands.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(on.turn.get(under, 0.0)))),
		on.place_of(below.node) * (atop(below, String(what.get("over", "")))["at"] as Vector3))
	root.add_child(stands)
	rigs[String(row["key"])] = rig
	if rig.face(String(what.get("middle", ""))) != null:
		stands.position -= on.place_of(rig.node).basis * Vector3(rig.face_xf(String(what["middle"])).origin.x, 0.0, 0.0)
	_dress(row, rig)
	on.stand(String(row["key"]), stands)
	_seen(row, rig, stands)


## Where a thing may stand on [param rig]'s make, in the make's own frame: on the highest of its meshes under the middle of its
## face [param face] (under its own middle where it has none), at that mesh's middle in depth - `{at, box}`, the box stood on.
## Rods and flat faces are passed over.
static func atop(rig: PropRig, face: String) -> Dictionary:
	var x := _within(rig.node, rig.face(face)).origin.x if rig.face(face) != null else 0.0
	var best := {"at": Vector3.ZERO, "box": AABB()}
	var top := -INF
	for m: MeshInstance3D in rig.node.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.mesh.has_meta(Layout.THIN) or Layout.lies_flat(m):
			continue
		var box := _within(rig.node, m) * m.mesh.get_aabb()
		if box.position.x <= x and x <= box.end.x and box.end.y > top:
			top = box.end.y
			best = {"at": Vector3(x, box.end.y, box.get_center().z), "box": box}
	return best


## [param n]'s transform in [param top]'s own frame: what is between them, never [param top]'s own.
static func _within(top: Node3D, n: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != top and p is Node3D:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## Thing [param row] dressed: its hues, what is printed on its faces, those that cast no shadow.
func _dress(row: Dictionary, rig: PropRig) -> void:
	for i: Dictionary in row["inks"]:
		MakeDress.tint(rig, i, makes)
	var prints: Dictionary = row["prints"]
	for f: String in prints:
		var face := rig.face(f)
		var p: Dictionary = prints[f]
		var m := MakeDress.printed(p, _pictures, makes) if face != null else null
		if m == null:
			continue
		face.material_override = m
		if bool(p["powered"]):
			_lit.append(face)
			_lit_glow = float(p["glow"])
	for f: String in row["unshadowed"]:
		if rig.face(f) != null:
			rig.face(f).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What of thing [param row] must be seen ([member StoodOn.faces]): its make's faces it names that it has, or [param whole] of it.
func _seen(row: Dictionary, rig: PropRig, whole: Node3D) -> void:
	var reads: Array = row["reads"]
	if reads.is_empty() and not bool(row["reads_whole"]):
		return
	var out: Array = [whole] if bool(row["reads_whole"]) else []
	for f: String in reads:
		if rig.face(f) != null:
			out.append(rig.face(f))
	on.faces[String(row["key"])] = out


# --- copies in rows -----------------------------------------------------------------------------------------------------

## The copies of thing [param row] in the recipe's rows of its key, one a label handed: one make built, each a copy with its own
## materials ([method PropRig.copy]), in a color of its own, its label on its face. They stand as one thing: nothing is put
## between them.
func _stand_copies(row: Dictionary) -> void:
	var key := String(row["key"])
	var many: Dictionary = row["copies"]
	var rule: Dictionary = recipe[key]
	copied = key
	var r := _drawn(key)
	var n := _labels.size()
	if n == 0:
		return
	var made := _rig(row)
	_dress(row, made)
	var nodes: Array[Node3D] = []
	var seen: Array = []
	for i in n:
		var worn := MakeDress.colored(many["wears"], makes, r)
		var rig := made if i == n - 1 else made.copy()
		var home := Layout.row_home(rule, _row_place(i % int(rule["per_row"]), i / int(rule["per_row"])), float(on.top["y"]), r)
		var stands := held_by(rig)
		stands.name = "%s %s" % [role_of(row).capitalize(), _labels[i]]
		stands.transform = home
		root.add_child(stands)
		rig.say(String(many["says"]), _labels[i])
		if not worn.is_empty():
			for mat in MakeDress.worn(rig, String((many["wears"] as Dictionary)["material"])):
				mat.set_shader_parameter("color", worn["color"])
				mat.set_shader_parameter("polish", worn["polish"])
		var one := {"label": _labels[i], "node": stands, "rig": rig, "home": home}
		for f in rig.face_names():
			one[f] = rig.face(f)
		copies.append(one)
		nodes.append(stands)
		if rig.face(String(many["says"])) != null:
			seen.append(rig.face(String(many["says"])))
	on.stand_together(key, nodes)
	on.faces[key] = seen
	var opens := String(many["opens"])
	if not opens.is_empty():
		made.pose(0.0, {opens: 1.0})
		var pts := Layout.gather(made.node, Transform3D.IDENTITY)
		if not pts.is_empty():
			opened = Layout.part_of(pts)["box"]
		made.pose(0.0, {opens: 0.0})


func _row_place(col: int, row: int) -> Vector2:
	return Layout.row_at(recipe[copied], on.at_of(copied), flip, col, row) if not copied.is_empty() else Vector2.ZERO


## Where copy [param k] laid open on the top lies ([method Layout.fan_at], the recipe's `held`): one after another, each turned to
## face the seat.
func laid_open(k: int) -> Transform3D:
	return Layout.fan_at(recipe["held"], on.at_of("held"), flip, k, Vector2(on.eye.x, on.eye.z), float(on.top["y"]))


## The stretch of the top kept for copies laid open (x, z): the first of `held`'s `slots` as they lie, the box of one and its lid
## opened out past its hinge, and a centimeter round.
func held_rect() -> Rect2:
	var rule: Dictionary = recipe.get("held", {})
	if rule.is_empty():
		return Rect2()
	var size := _vec3(rule["box"])
	var lid := -size.z * 0.5 - size.z * absf(cos(deg_to_rad(180.0 - float(rule["opens"]))))
	var out := Rect2()
	for k in int(rule["slots"]):
		var xf := laid_open(k)
		for c: Vector2 in [Vector2(-size.x * 0.5, size.z * 0.5), Vector2(size.x * 0.5, size.z * 0.5), Vector2(-size.x * 0.5, lid),
				Vector2(size.x * 0.5, lid)]:
			var w := xf * Vector3(c.x, 0.0, c.y)
			out = out.expand(Vector2(w.x, w.z)) if out != Rect2() else Rect2(Vector2(w.x, w.z), Vector2.ZERO)
	return out.grow(0.01)


## A spot close on the copy labeled [param label] in its row, the lens [param fov] wide; on its lid's own little face where [param
## lid]; all of them where none is so labeled.
func copy_spot(label: String, fov: float, lid := false) -> Dictionary:
	var i := _labels.find(label)
	if i < 0 or i >= copies.size():
		var all := spots.of(copied)
		return all if not all.is_empty() else spots.of("home")
	var looks: Dictionary = (rows[copied]["copies"] as Dictionary)["looks"]
	var home: Transform3D = copies[i]["home"]
	var aim := home.origin + Vector3(0, float(looks["up"]), float(looks["lid"]) if lid else 0.0)
	return {"aim": aim, "eye": on.eye + (aim - on.eye).normalized() * float(looks["lean_lid" if lid else "lean"]), "fov": fov}


## Where what plays [param role] stands (where it is heard from, [method Format.where]): a copy by its label (`phone LABEL`) at
## its home in its row, anything else at its place on the top.
func stands_at(role: String) -> Vector3:
	if not copied.is_empty() and role.begins_with(role_of(rows[copied]) + " "):
		var i := _labels.find(role.substr(role.find(" ") + 1))
		return (copies[i]["home"] as Transform3D).origin if i >= 0 and i < copies.size() else Vector3.ZERO
	return on.over(on.at_of(role))


# --- what is held in the air ---------------------------------------------------------------------------------------------

## Thing [param row] held where it is seen best by the recipe's row it names ([SightFit]): the holder's foot on the top's far
## edge, each of its joints fed what [Reach] found, its tip turned to the thing's back.
func _hold(row: Dictionary) -> void:
	var key := String(row["key"])
	var rig := _rig(row)
	var pb: AABB = rig.built.get("size", AABB())
	var face := String((row["reads"] as Array)[0])
	var by := SightFit.row_of(recipe[String(row["held"])])
	var arm := rig_of(String(by["prop"]), String(by["prop"]))
	var names := PackedStringArray(by["chain"])
	var holder := arm.chain(names, String(by["tip"]), String(by["foot"]))
	var wrist := arm.chain(names + PackedStringArray(by["wrist"]["chain"]), String(by["wrist"]["tip"]))
	var r := _drawn(key + " arm")
	var lean: Dictionary = spots.leaning.get(String(row.get("leans", "")), {})
	var what := {"size": pb.size, "face": rig.face_size(face) if rig.face(face) != null else Vector2(pb.size.x, pb.size.y) * 0.9,
		"grip": Vector3(0, 0, -pb.size.z * 0.5 - float(by["grip_back"]))}
	held = SightFit.place(by, what, holder, {"surface": {"w": on.top["w"], "far": on.top["far"], "y": on.top["y"]}, "side": -flip,
		"standing": {"bodies": on.bodies, "parts": on.parts, "blocks": on.blocks}, "eye": on.eye,
		"eyes": func(c: Vector3, normal: Vector3) -> Vector3: return SetSpots.before(lean, on.eye, c, normal),
		"home": spots.of("home"), "sights": on.sights(),
		"ctx": {"jitter_turn": float((recipe["stand"] as Dictionary)["jitter_turn"])}}, r)
	# (its holder is posed here for good, none of the rigs a show feeds at every frame)
	held.merge({"row": by, "held": what, "rig": arm})
	var xf: Transform3D = held["xf"]
	on.at[key] = held["foot"]
	var s := Node3D.new()
	s.name = key.to_pascal_case()
	root.add_child(s)
	var stands := held_by(rig)
	stands.transform = xf * Transform3D(Basis.IDENTITY, -pb.get_center())
	s.add_child(stands)
	rigs[key] = rig
	s.add_child(arm.node)
	var foot := on.over(held["foot"])
	arm.node.position = foot - (arm.point("foot") as Vector3)
	var values: PackedFloat32Array = held["values"]
	if not values.is_empty():
		names += PackedStringArray(by["wrist"]["chain"])
		values = Reach.turned(wrist["joints"], wrist["tip"], xf * Vector3(0, 0, -pb.size.z * 0.5) - foot, values)
		var feeds := {}
		for i in names.size():
			feeds[names[i]] = values[i]
		arm.pose(0.0, feeds)
	_dress(row, rig)
	on.stand(key, s)
	_seen(row, rig, s)


# --- what is packed ------------------------------------------------------------------------------------------------------

func _made_to_pack(row: Dictionary) -> Node3D:
	var rig := _rig(row)
	rigs[String(row["key"])] = rig
	_dress(row, rig)
	var stands := held_by(rig)
	_seen(row, rig, stands)
	return stands


## The small things of the recipe's `fit` rows put where there is room ([method StoodOn.pack]): clear of where a copy laid open
## lies (`held`), of the seat's `reach` and of the desk's `pad`, by those names. A spare one left off plays nothing.
func _pack(made: Dictionary) -> void:
	if made.is_empty():
		return
	var rule: Dictionary = recipe["fit"]
	on.pack(rule, made, _drawn("pack"), flip, names())
	for k: String in made:
		if not on.things.has(k):
			rigs.erase(k)
			on.faces.erase(k)


## What the `fit` row's numbers and stretches read.
func names() -> Dictionary:
	var rule: Dictionary = recipe["fit"]
	var desk := DescribedTop.row_of(recipe["desk"]) if recipe.has("desk") else {}
	return {"half_w": float(on.top["w"]) * 0.5, "far": float(on.top["far"]), "near": float(on.top["near"]), "held": held_rect(),
		"reach": Layout.rect(rule["reach"], {}) if rule.has("reach") else Rect2(), "pad": DescribedTop.pad_rect(desk),
		"pad_turn": float((desk.get("pad", {}) as Dictionary).get("turn", 0.0))}


# --- what lies and runs between them --------------------------------------------------------------------------------------

## What a thing taken up needs, the rings wet feet left and the cords that run where they always run.
func _dress_round() -> void:
	for k: String in rows:
		var row: Dictionary = rows[k]
		if bool(row["lifted"]):
			_lifted = k
		if row.has("taken") and on.things.has(k):
			var node: Node3D = on.things[k]
			var pts := Layout.gather(node, Transform3D.IDENTITY)
			taken = TakenUp.new(on, k, Layout.part_of(pts)["box"] if not pts.is_empty() else AABB(), node.transform,
				recipe[String(row["taken"])])
			spots.held = taken.held
	for ring: Dictionary in recipe.get("rings", []):
		if on.things.has(String(ring["under"])):
			root.add_child(DriedRing.laid(ring, on, size_of(String(ring["under"])).z * 0.5, seed))
	var high := float((recipe.get("room", {}) as Dictionary).get("high", 2.6))
	for w: Dictionary in recipe.get("wires", []):
		var row := Wires.row_of(w)
		var from := String(row["from"]).get_slice("/", 0)
		var box := AABB()
		if rows.has(from) and (rows[from] as Dictionary).has("on") and rigs.has(from):
			var what: Dictionary = rows[from]["on"]
			box = atop(rigs[String(what["thing"])], String(what.get("over", "")))["box"]
		var way := Wires.path(row, on, rigs, high, box)
		if way.size() > 1:
			root.add_child(Wires.cord(way, float(row["radius"]), int(row["sides"]),
				Wires.plain(Color.html(String(row["color"])), float(row["rough"]))))


## What grows round and over this top ([Growth], the recipe's `roots`), kept off what stands on it and out of the air something
## fills; null where the recipe grows nothing.
func grown() -> Growth:
	if not recipe.has("roots"):
		return null
	var r := growth(recipe, feet(), clear)
	r.grow(seed, makes.get("roots", {}))
	return r


## What stands on the top from above, and where a copy is laid open: what grows goes round them.
func feet() -> Array[Rect2]:
	var out := on.footprints(HEADROOM)
	var open := held_rect()
	if open.has_area():
		out.append(open)
	return out


## The growth of recipe [param from]'s `roots` row, kept off [param stood] on the top (Rect2s in x, z) and out of [param air]
## (AABBs), to be grown ([method Growth.grow]). Its `measures` are the top's and the room's, its surfaces `top` and `floor`.
static func growth(from: Dictionary, stood: Array, air: Array) -> Growth:
	var top: Dictionary = from["top"]
	var room := RoomShell.row_of(from.get("room", {}))
	var w := float(top["w"])
	var far := float(top["far"])
	var near := float(top["near"])
	var y := float(top["y"])
	var half := Vector2(float((room["half"] as Array)[0]), float((room["half"] as Array)[1]))
	var on_top: Array[Rect2] = []
	for f: Rect2 in stood:
		on_top.append(Rect2(f.position + Vector2(w * 0.5, -far), f.size))
	return Growth.new(from["roots"], {
		"measures": {"ceiling": float(room["high"]), "half": half.x, "w": w, "d": DescribedTop.deep(top), "y": y, "far": far,
			"near": near},
		"surfaces": {
			"top": {"origin": Vector3(-w * 0.5, y, far), "across": Vector3.RIGHT, "along": Vector3.BACK,
				"size": Vector2(w, DescribedTop.deep(top)), "feet": on_top},
			"floor": {"origin": Vector3(-half.x, 0.0, -half.y), "across": Vector3.RIGHT, "along": Vector3.BACK, "size": half
				* 2.0,
				"feet": []}},
		"clear": air})


## The cords of the recipe's `cables` row ([CordLay]): each from one of its first thing's sockets round everything standing on the
## top, over what lies in its way and beside the top ([param lying], [param hanging]), to a thing of the row's `to` or over the
## far edge. Laid again whenever what grew is known.
func lay_cables(lying: Array = [], hanging: Array = []) -> void:
	for n in _cables:
		if is_instance_valid(n):
			n.free()
	_cables = []
	cable_paths = []
	var row: Dictionary = recipe.get("cables", {})
	if row.is_empty() or not on.things.has(String(row["from"]["thing"])):
		return
	var from := String(row["from"]["thing"])
	var stands := {from: {"at": on.over(on.at_of(from)), "faces": Vector3.BACK}}
	for k: String in row["to"]:
		var rig: PropRig = rigs.get(k)
		stands[k] = {"at": Vector3.ZERO, "faces": rig.node.transform.basis.z if rig != null else Vector3.BACK}
	var lay := CordLay.new({"surface": {"w": on.top["w"], "far": on.top["far"], "near": on.top["near"], "y": on.top["y"]},
		"parts": on.parts, "clear": clear, "over": lying + hanging, "stands": stands, "eye": on.eye})
	cable_paths = lay.laid(row, _drawn(from))
	var colors: Array = row["colors"]
	var mats: Array[Material] = []
	for c: String in colors:
		mats.append(Wires.plain(Color.html(c), 0.45))
	for k in cable_paths.size():
		var cord := Wires.cord(cable_paths[k], float(row["radius"]), 6, mats[k % mats.size()])
		root.add_child(cord)
		_cables.append(cord)


# --- a look set out ------------------------------------------------------------------------------------------------------

## A look's top as a set ([method generate]): its things set down, the pad worked on where `pad` names its role and make (`{role,
## choice}`) stood by its page at the middle ([method Pad.place]).
static func _dressed_set(inputs: Dictionary, told: Dictionary) -> Dictionary:
	var look: Dictionary = inputs["look"]
	var key := String(look["of"])
	var seed := int(inputs.get("seed", 1))
	var cfg := DressedTop.told_of(key, (look["told"] as Dictionary).merged(told, true) if look.get("told") is Dictionary
		else told)
	var dressed := dress(look, seed, float(inputs.get("face", DressedTop.under(key))), cfg)
	var things: Array = dressed["things"]
	var at := {}
	for t: Dictionary in things:
		at[String(t["key"])] = ((t["made"] as Dictionary)["node"] as Node3D).get_meta("at")
	SetDown.keep(DressedTop.stood_key(look, seed), at)
	var pad: Variant = inputs.get("pad")
	if pad is Dictionary and PropMakes.ROLES.has(String((pad as Dictionary).get("role", ""))):
		var role := String(pad["role"])
		var choice: Variant = (pad as Dictionary).get("choice", {})
		var b := PropMakes.made(role, choice if PropMakes.valid(choice) else {}, hash([seed, "pad"]))
		if not b.is_empty():
			b = Pad.place(b, Data.read("pads", String(DressedTop.row(key)["work"])))
			(dressed["node"] as Node3D).add_child(b["node"])
			things.append({"key": role, "role": role, "made": b})
	for t: Dictionary in things:
		if SetDown.held(look, String(t["key"])) != null:
			t["settle"] = true
	return {"root": dressed["node"], "things": things, "ground": dressed["ground"], "floor": dressed["floor"],
		"fixtures": dressed["fixtures"], "desk": dressed["desk"], "way_clear": (dressed["desk"] as LaidTop).on.way_clear,
			"work": {"onto": DressedTop.work(key), "lum": DressedTop.paper_lum(look),
			"leads": bool((Surroundings.LIGHTS[String(look["mood"])] as Dictionary)["leads"])}}


## Thing [param name] of a top standing from inputs [param was] ([method generate]), its [param node] rested at [param rested],
## shown as a hand has it in inputs [param now] before the top is stood again: where its look's `places`, `turns` and `sizes` put
## it ([SetDown]). [param rested] itself where they say nothing of it, or let go of it: the packer says where it goes then.
static func moved_thing(name: String, node: Node3D, rested: Transform3D, was: Dictionary, now: Dictionary) -> Transform3D:
	if not (was.get("look") is Dictionary and now.get("look") is Dictionary):
		return rested
	var a: Dictionary = was["look"]
	var b: Dictionary = now["look"]
	if String(a["of"]) != String(b["of"]) or int(was.get("seed", 1)) != int(now.get("seed", 1)) or not node.has_meta("at"):
		return rested
	var stood: Vector3 = node.get_meta("at")       # its middle (x, z) and its turn, as it was set down
	var at := Vector2(stood.x, stood.y)
	var to := at
	if not bool(DressedTop.stock(String(b["of"])).row_of(name).get("aims", false)):
		var p: Variant = SetDown.held(b, name)
		if p is Vector2:
			var reach := DressedTop.reach_in(b)
			to = (p as Vector2).clamp(reach.position, reach.end)
	var turn := stood.z
	var told: Variant = (b["turns"] as Dictionary).get(name) if b.get("turns") is Dictionary else null
	if told is float or told is int:
		turn = deg_to_rad(float(told))
	var times := SetDown.sized(b, name) / SetDown.sized(a, name)
	if to.is_equal_approx(at) and is_equal_approx(turn, stood.z) and is_equal_approx(times, 1.0):
		return rested
	var high := Vector3(0.0, rested.origin.y, 0.0)
	return Transform3D(Basis(Vector3.UP, turn - stood.z).scaled(Vector3.ONE * times), Vector3(to.x, 0.0, to.y) + high) \
		* Transform3D(Basis.IDENTITY, -Vector3(at.x, 0.0, at.y) - high) * rested


## [param look] built for number [param seed], its top's face at [param face], under one node the caller adds: `{node, things,
## ground, floor, fixtures, desk}` - `things` each `{key, role, made}` as placed, `ground` its top, `floor` how high the floor
## under it is ([Resting]), `fixtures` the kept make playing the top, its [PropRig] by its role, `desk` this, what stands on it
## known ([member on]). [param cfg] is what it is told ([method DressedTop.told_of]); none, what its look was drawn with.
static func dress(look: Dictionary, seed: int, face: float, cfg := {}) -> Dictionary:
	var s := LaidTop.new("", seed)
	return s._dressed(look, face, cfg if not cfg.is_empty() else DressedTop.told_in(look))


func _dressed(look: Dictionary, face: float, c: Dictionary) -> Dictionary:
	var key := String(look["of"])
	root = Node3D.new()
	root.name = "Desk"
	var top: Dictionary = (look["top"] as Dictionary).duplicate()
	top["base"] = "none"
	var spec := BuiltTop.sanitize(top, look["layers"], {}, [])
	var furniture: Node3D = BuiltTop.build(spec, seed)["node"]
	furniture.position = Vector3(-BuiltTop.ORIGIN.x, face, -BuiltTop.ORIGIN.y)
	root.add_child(furniture)
	var surface := Geo.moved(BuiltTop.edge_points(BuiltTop.top_outline(spec["top"]), GROUND_RAYS), -BuiltTop.ORIGIN)
	var fixtures := {}
	if look.get("kept_top") is Dictionary:
		var role := String(DressedTop.row(key)["role"])
		var b := PropMakes.made(role, look["kept_top"], hash([seed, role]))
		var over := stand_under(b, look["top"], face, root, furniture)
		if over.has_area():
			fixtures[role] = PropRig.new(b)
			c = kept_to(c, over)
			surface = Geo.of_rect(over)
	var all := Geo.bounds(surface)
	on = StoodOn.new({"w": all.size.x, "far": all.position.y, "near": all.end.y, "y": face}, root,
		Vector3(0.0, face + SEAT.x, SEAT.y))
	var things: Array = []
	for t in _set_down(look, face, DressedTop.mat_rect(spec), c):
		var node: Node3D = t.made["node"]
		root.add_child(node)
		var name := t.kind if not on.things.has(t.kind) else "%s %d" % [t.kind, things.size()]
		on.at[name] = t.at
		on.turn[name] = rad_to_deg(t.turn)
		on.stand(name, node)
		things.append({"key": t.kind, "role": t.kind, "made": t.made})
	return {"node": root, "things": things, "ground": [{"name": "the desk", "y": face, "outline": surface,
		"thick": float((spec["top"] as Dictionary)["thickness"]) * 0.01}], "floor": face - BuiltTop.HIGH, "fixtures": fixtures,
			"desk": self}


## Make [param b] ([method Props.build]'s answer) stood under [param root] with its working surface ([method
## PropMakes.surface_of]) where drawn top [param top]'s face was, at [param face], and the drawn top taken out of [param
## furniture], the mat laid on it kept. Its surface (x, z), an empty rect where it has none: the drawn top then stays, and the
## make is freed.
static func stand_under(b: Dictionary, top: Dictionary, face: float, root: Node3D, furniture: Node3D) -> Rect2:
	var surf := PropMakes.surface_of(b) if not b.is_empty() else {}
	if surf.is_empty():
		if b.get("node") is Node:
			(b["node"] as Node).free()
		return Rect2()
	var rect: Rect2 = surf["rect"]
	var mid: Vector2 = (BuiltTop.top_outline(top)["center"] as Vector2) - BuiltTop.ORIGIN
	var node: Node3D = b["node"]
	node.name = "KeptTop"
	node.position += Vector3(mid.x - rect.get_center().x, face - float(surf["y"]), mid.y - rect.get_center().y)
	root.add_child(node)
	var drawn := furniture.get_node_or_null("Top")
	if drawn != null:
		drawn.free()
	return Rect2(mid - rect.size * 0.5, rect.size)


## [param c] ([method DressedTop.told_of]) with every stretch things are set in (a rect) kept to [param surface] where they meet:
## past a kept prop's edge nothing stands. One it misses is left as it is.
static func kept_to(c: Dictionary, surface: Rect2) -> Dictionary:
	var out := c.duplicate()
	for k: Variant in c:
		if out[k] is Rect2 and (out[k] as Rect2).intersection(surface).has_area():
			out[k] = (out[k] as Rect2).intersection(surface)
	return out


## The look's things built and set down ([SetDown]) by its layout: packed in to the work, what lies by it in the way, what burns
## set down last (first where the work is read by it alone, a light that `leads`), nothing where the set is kept `clear`, and one
## that `aims` stood back from where the number hangs its light ([method lamp_stand]) and turned to the work. Each draws on its
## own kind's generator. What has no room is said, and left off.
func _set_down(look: Dictionary, face: float, mat: Rect2, c: Dictionary) -> Array[SetDown.Thing]:
	var key := String(look["of"])
	var draws := String(DressedTop.row(key)["draws"])
	var of_set := DressedTop.stock(key)
	var burning := "leads" if bool((Surroundings.LIGHTS[String(look["mood"])] as Dictionary)["leads"]) else "lit"
	var clear: Array = []
	if c.get("clear") is Vector2:
		clear.append(Layout.box(-(c["clear"] as Vector2), c["clear"]))
	var things: Array[SetDown.Thing] = []
	var had := {}
	for entry: Dictionary in look["things"]:
		var t := SetDown.Thing.new()
		t.kind = String(entry["kind"])
		t.row = of_set.row_of(t.kind)
		# (a second of a kind drawn twice, its own by its place among them)
		var salt := t.kind + (" %d" % had[t.kind] if had.has(t.kind) else "")
		had[t.kind] = int(had.get(t.kind, 1)) + 1
		# (built once and copied: a top dressed again with one thing moved builds nothing, [PropBuilds])
		var number := hash([seed, "desk thing", salt])
		t.made = PropBuilds.built(PropBuilds.key_of(["desk thing", entry["thing"], entry["materials"], number]),
			func() -> Dictionary: return Props.build(entry["thing"], entry["materials"], number))
		var kept := bool(t.row.get("kept", false))
		var times := SetDown.sized(look, t.kind)
		if kept or not is_equal_approx(times, 1.0):
			t.made = PropMakes.fitted(t.made, (float((entry["thing"] as Dictionary).get("scale", 1.0)) if kept else 1.0) * times,
				[])
		t.size = t.made["size"]
		var foot := t.size
		if t.row.has("foot"):
			var f := float(t.row["foot"])
			foot = AABB(Vector3(-f, 0.0, -f), Vector3(f * 2.0, t.size.size.y, f * 2.0))
		var burns := bool(t.row.get("lit", false)) or (kept and not (t.made["wicks"] as Array).is_empty())
		var tall := bool(t.row["tall"]) or (kept and foot.size.y >= float(c["tall_h"]))
		if entry.get("writing") is Dictionary:
			t.row = t.row.merged({"writing": entry["writing"]})
		t.size = foot
		t.packed = {"size": foot, "rng": Draws.rng_of(draws, seed, "pack " + salt),
			"class": burning if burns else ("tall" if tall else "flat"), "show": kept, "avoid": clear,
			"face": Layout.face_of(entry["thing"], String(t.row.get("face", "")))}
		things.append(t)
	var way: Array = []
	if DressedTop.row(key).has("lying"):
		for k in maxi(1, int(look.get(String(DressedTop.row(key)["lying"]["many"]), 1))):
			var lies := DressedTop.lying(look, face, k, c)
			var over := float(DressedTop.row(key)["lying"]["round"])
			way.append(SetDown.bar(_flat(lies["nib"]), _flat(lies["top"]), over, over + float(c["pack_gap"]) * 0.5))
	var first_right := Draws.rng_of(draws, seed, "candle side").randf() < 0.5
	var out: Array[SetDown.Thing] = []
	for t in SetDown.lay(Layout.recipe(String(c["layout"]))["pack"], DressedTop.names(key, c), things, look,
		DressedTop.reach_in(look), way,
		first_right):
		var aims := bool(t.row.get("aims", false))
		if not t.lies and not aims:
			print("ghost: %s - no room for %s; left off" % [key, t.row["label"]])
			(t.made["node"] as Node).free()
			continue
		if aims:
			t.at = lamp_stand(look, float(t.row.get("reaches", 0.0)))
		if t.row.has("writing"):
			(t.made["node"] as Node3D).add_child(_written(key, t, look, seed))
		SetDown.put(t, face + (DressedTop.ON_LAYER if mat.has_point(t.at) else 0.0))
		if aims:
			SetFlames.aim(t.made, Vector3(0.0, face, 0.0), DressedTop.work(key), DressedTop.paper_lum(look))
		out.append(t)
	return out


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## What is written on [param t] (its `writing`, `{text, hand}`) in the look's ink, as its row `writes`: as large as on what is
## worked or as it has room for, its first line the nearest way up to whoever works there however it was turned, a hair off
## square.
static func _written(key: String, t: SetDown.Thing, look: Dictionary, seed: int) -> FaceWords:
	var w: Dictionary = t.row["writing"]
	var writes: Dictionary = t.row["writes"]
	var ruled := Pad.page(String(DressedTop.row(key)["work"]))
	var hand := String(w["hand"])
	var font := WritingHands.far(hand)
	var tall := FaceWords.capital(font) * Handwriting.size_px(hand) / float(FaceWords.PX) * ruled.m.y / ruled.px.y * 100.0
	var size: Vector3 = (t.made["size"] as AABB).size
	var tilt := float(writes["tilt"])
	var ink: Color = look["ink"] if look.get("ink") is Color else Color(0.1, 0.1, 0.12)
	var on := FaceWords.over(t.made["size"], {"text": w["text"], "page": true, "tall": tall,
		"fill": 1.0 - float(writes["margin"]) * 2.0 / minf(size.x, size.z),
		"leading": ruled.rule / font.get_height(int(Handwriting.size_px(hand))), "ink": "#" + ink.to_html(false)},
		roundf(-t.turn / (PI * 0.5)) * PI * 0.5
			+ Draws.rng_of(String(DressedTop.row(key)["draws"]), seed, "card writing").randf_range(-tilt, tilt))
	on.name = "writing"
	on.hand_font(font)
	return on


## Where a lamp of look [param look] stands: back from where its light hangs (the look's `lamp` `at`) by as far as its make [param
## reaches] its head out over the work, so its light falls from there.
static func lamp_stand(look: Dictionary, reaches: float) -> Vector2:
	var at: Vector2 = (look.get("lamp", {}) as Dictionary).get("at", Vector2(-0.5, -0.2))
	return at + at.normalized() * reaches if at.length() > 1e-3 else Vector2(-reaches, 0.0)

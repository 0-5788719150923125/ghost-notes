extends RefCounted
class_name CardsThings

## CardsThings - the things on the card table: the table's own inputs to the one layout engine, and each thing dressed as it
## stood. A part of [CardsPart] (next/structure.md, step 24).
##
## Where each thing stands is [LayoutPlacer]'s, by the recipe `data/layouts/table.json` ([constant RECIPE]): the draped laid
## where they were written, the written where the set dresser put them on the blueprint, the rest in the zone they name with
## their group, and last what rests on or in another thing (its `on`). What it is handed is the card table's own ([method
## _names]): where nothing may stand ([method off_limits]: the spread, the deck, the shuffle, the box, what is built, a game's
## board), each zone's aim ([constant CardsLook.ZONES]), the deck's and the middle's lines, the reader's workspace, the top and
## its cloths, the lens, how hot the cloth is lit at a point (a candle looks for dark cloth) and the episode's number. What stood
## is the placer's ([member on_table], [member standing]), for the light, the wash and the blueprint to read.
##
## Then each is dressed ([method dress_placed]): its wicks lit, its shades laid and it handed to the work, in the order it stood
## - through [member format] (the light, [SetLight]; the work; what moves with the ride).

## The [CardsPart] this is a part of: what the dressing reads through it is what this part is handed.
var format: CardsPart

## The recipe the table's things are placed by ([method Layout.recipe]).
const RECIPE := "table"
## The reader's workspace: the strip of the cloth nearest the reader, in front of where the cards are shuffled and laid, is
## where their hands work (the recipe's `workspace` scores a spot there worse). WORKSPACE_HALF is the strip's half-width from the
## middle of the reading; it begins WORKSPACE_FROM in front of the middle (meters).
const WORKSPACE_HALF := 0.25
const WORKSPACE_FROM := 0.14

## What the placing reads of the table it stands on, handed in by its build ([CardsSet]): the plan, the top and its outline, the
## eye's lens, the deck box as it stood, what is built there, the cloth's layers, the node things stand under, how hot the
## cloth is lit at a point (a candle looks for dark cloth) and a breath for a long loop.
var plan: CardsPlan = null
var top := {}
var top_o := Tables.top_outline({})
var fov := 42.0
var box_stood := {}
var assembly := {}
var cloth_layers: Array = []
var root: Node3D = null
var heat := Callable()
var breathe := Callable()

## The one layout engine, placing the table's things.
var placer := LayoutPlacer.new()

## What stood ([member LayoutPlacer.on_table]): `{name, group, place, node, outline, bb, rect, foot, box, lit, lights, meshes,
## written, moved, why, on, base}` each.
var on_table: Array:
	get:
		return placer.on_table
## What stands: convex feet (x by z) for a wash and the cards to go round, their middles and how far they reach.
var standing: Array:
	get:
		return placer.standing
var standing_c: PackedVector2Array:
	get:
		return placer.standing_c
var standing_r: PackedFloat32Array:
	get:
		return placer.standing_r
## Things written where they stand that found no room near it: `[{name, written, why}]`.
var unstood: Array:
	get:
		return placer.unstood


# --- the things on the table ------------------------------------------------------------------


## A new table, nothing on it yet: what stood is forgotten, and the placer begun on the table's own inputs (the outlines of
## [param layers], the cloths laid on the format's top, [method Tables.layer_outline], for a foot across a hem).
func clear(layers: Variant) -> void:
	cloth_layers = layers if layers is Array else []
	placer.root = root
	placer.breathe = breathe
	placer.begin(RECIPE, _names())


## What the recipe's names are on this table: its top and where a written place is measured from, the lens, where nothing may
## stand (filled as the things are placed, [method place]), each zone's aim, the cloths' outlines, the episode's number, how hot
## the cloth is lit and what the key may burn at, the deck's and the middle's lines (a flame stands behind the middle), the
## reader's workspace, and how far a written thing may move and how high things stack ([CardsLook]).
func _names() -> Dictionary:
	var aims := {}
	for z: Variant in CardsLook.ZONES:
		aims[z] = CardsLook.zone_aim(z, plan.deck_base)
	var layer_os: Array = []
	for l: Variant in cloth_layers:
		if l is Dictionary and String((l as Dictionary).get("outline", "rect")) != "top":
			layer_os.append(Tables.layer_outline(l, top))
	return {"top": top_o, "origin": Tables.ORIGIN, "camera": plan.cam_base, "fov": fov, "keep_out": [], "aims": aims,
		"layers": layer_os, "seed": plan.seed_value, "heat": heat, "heat_key": SetLight.KEY_ENERGY, "heat_most": SetLight.HEAT,
		"deck_z": plan.deck_base.z, "mid_z": plan.mid.z, "flame_line": plan.mid.z, "workspace": workspace(),
		"nudge_most": CardsLook.NUDGE_MOST, "stack_most": CardsLook.STACK_MOST}


## Where each thing stands ([method LayoutPlacer.place]), clear of everywhere the cards go as the table stands now - the deck box
## stood first ([method off_limits]).
func place(things: Array, built: Array, rng: RandomNumberGenerator) -> void:
	placer.names["keep_out"] = off_limits()
	placer.place(things, built, rng)


## One thing stood in its zone ([method LayoutPlacer.stand]).
func stand(t: Dictionary, b: Dictionary, group: String, anchor: Dictionary, keep_out: Array,
		rng: RandomNumberGenerator) -> Dictionary:
	return placer.stand(t, b, group, anchor, keep_out, rng)


## Thing [param t] stood at the chosen spot ([method LayoutPlacer.put]): the deck box, which the card table stands itself.
func put(t: Dictionary, b: Dictionary, spot: Dictionary, basis: Basis, group: String) -> void:
	placer.put(t, b, spot, basis, group)


## THING [param t] with the ground it falls over ([method LayoutPlacer.grounded]).
func grounded(t: Dictionary) -> Dictionary:
	return placer.grounded(t)


## The reader's workspace ([constant WORKSPACE_HALF]): x by z, from in front of the middle of the reading toward the reader.
func workspace() -> Rect2:
	return Rect2(plan.mid.x - WORKSPACE_HALF, plan.mid.z + WORKSPACE_FROM, WORKSPACE_HALF * 2.0, 1.0)


## Where the plate of what is built ([WorkAssembly], its spec [param assembly_spec]) has its middle, written or in the middle of
## the picture a little toward the reader (on the table, meters).
static func base_center(assembly_spec: Dictionary, plan: CardsPlan) -> Vector2:
	return base_center_under(assembly_spec, plan.cam_base)


## ...for a lens at [param cam].
static func base_center_under(assembly_spec: Dictionary, cam: Transform3D) -> Vector2:
	var b: Dictionary = assembly_spec.get("base", {})
	if b.has("at"):
		return Vector2(float((b["at"] as Array)[0]), float((b["at"] as Array)[1])) * 0.01 + Tables.ORIGIN
	var fwd := -cam.basis.z
	var aim := cam.origin + fwd * (-cam.origin.y / minf(fwd.y, -0.05))
	return Vector2(aim.x, aim.z + CardsPlan.WORK_AHEAD)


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
	for p: Variant in m["parts"]:
		var q: Dictionary = p
		var l := Vector3((float(q["x"]) - float(size[0]) * 0.5) * Assembly.STUD, 0.0, (float(q["z"]) - float(size[1]) * 0.5)
			* Assembly.STUD)
		var w := Basis(Vector3.UP, yaw) * l
		var top := float(int(q["l"]) + int((Assembly.KINDS[String(q["kind"])] as Dictionary)["h"])) * Assembly.PLATE
		most = maxf(most, top - CardsLook.headroom_at(cam, fov, at + Vector2(w.x, w.z)))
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
	if CardsLook.game_of(plan.pay.get("plan", {}) if plan.pay.get("plan") is Dictionary else {}):
		out.append_array(GameBoard.keep_out())
	# A show with no cards keeps no room for them: no spread, no deck, no jumper's landing - the middle is the work's
	if plan.cards_from == "none":
		return out
	for sl: Variant in plan.slots:
		out.append(CardsLook.footprint((sl as Dictionary)["pos"], float((sl as Dictionary)["yaw"]),
			CardsLook.card_size(plan.look)).grow(0.03))
	out.append(Rect2(plan.deck_base.x - 0.08, plan.deck_base.z - 0.1, 0.16, 0.2))
	if plan.aside_card >= 0:
		out.append(Rect2(plan.deck_far.x - 0.08, plan.deck_far.z - 0.1, 0.16, 0.2))
	# the middle, where the deck is shuffled - and, whatever the source, where the spread lies ([method shuffle_rect])
	out.append(shuffle_rect())
	if plan.cards_from == "box":
		# nothing stands where the box would, nor where a pulled card rises past it
		out.append(CardPositions.deck_keep(plan.deck_base, plan.box_keep(), plan.box_center()))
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
		for sl: Variant in plan.slots:
			var f := CardsLook.footprint((sl as Dictionary)["pos"], float((sl as Dictionary)["yaw"]),
				CardsLook.card_size(plan.look))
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
	for sl: Variant in plan.slots:
		cards.append({"pos": Vector2(((sl as Dictionary)["pos"] as Vector3).x, ((sl as Dictionary)["pos"] as Vector3).z),
			"yaw": float((sl as Dictionary)["yaw"])})
	var layers: Array = []
	for l: Variant in cloth_layers:
		if l is Dictionary:
			layers.append({"name": String((l as Dictionary).get("name", "")), "o": Tables.layer_outline(l, top)})
	var things: Array = []
	for th: Variant in on_table:
		var d: Dictionary = th
		var node: Node3D = d["node"]
		var front := node.transform.basis * Vector3(0.0, 0.0, 1.0)
		things.append({"name": String(d["name"]), "foot": d["outline"], "bb": d["bb"],
			"at": Vector2(node.position.x, node.position.z),
			"front": Vector2(front.x, front.z).normalized(), "height": (d["box"] as AABB).end.y, "lit": int(d["lit"]),
			"written": d.get("written"), "moved": float(d.get("moved", 0.0)), "why": String(d.get("why", "")),
			"rect": d["rect"], "box": String(d["group"]) == "#the box", "on": String(d.get("on", ""))})
	var out := {"top": top_o, "layers": layers, "cards": cards, "card": CardsLook.card_size(plan.look),
		"keep_out": off_limits(), "shuffle": shuffle_rect(),
		"workspace": workspace(),
		"flames_behind": plan.mid.z, "camera": plan.cam_base, "fov": fov, "things": things,
		"unstood": unstood.duplicate(true)}
	# ...and the deck, where there is one
	if plan.cards_from != "none":
		out["deck"] = Vector2(plan.deck_base.x, plan.deck_base.z)
	return out


## Everything that has stood since the last ([method LayoutPlacer.take_placed]), in the order it stood: its wicks lit (the meshes
## by the flame on the candle's own layer, so the wax and holder under it never shadow it), a soft shade where it meets the cloth
## and its slab, its moving parts readied, and handed to the work with its shades ([CardsWork]).
func dress_placed() -> void:
	for d: Variant in placer.take_placed():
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
		var own := (Flame.LAYER << format._lights.size()) if not wicks.is_empty() else CardsPart.THING_LAYER
		for m: Variant in b["meshes"]:
			var mesh := m as MeshInstance3D
			mesh.layers = own if wicks.is_empty() or Flame.near_wick(mesh, wicks) \
				else (Flame.UNDER if Flame.under(mesh, wicks, b.get("flames", [])) else CardsPart.THING_LAYER)
		var glows: Array = b.get("glows", [])
		var first := format._lights.size()
		if not wicks.is_empty():
			var flames: Array = []
			for i in wicks.size():
				var wick: Vector3 = node.transform * (wicks[i] as Vector3)
				var sizes: Array = b.get("flames", [])
				var f := format._light_part.add_flame(wick, own, glows[i] if i < glows.size() else null,
					(float(sizes[i]) if i < sizes.size() else 1.0) * absf(node.scale.y))
				f["open"] = Props.open_to_air(wick, node, b["meshes"])
				flames.append(f)
			format._light_part.light_flames(flames, own)
		var shades: Array = []          # its shade on the cloth, for the work to carry with it ([CardsWork])
		if foot.size() >= 3:
			# A moving shoebox gets its own moving soft shade. A fixed decal projects onto
			# its walls as it passes, and a fixed shadow slab leaves a ghost at its destination.
			if not (String(d["group"]) == "#the box" and String(format._plan.staging.get("box_style", "open")) == "shoebox"):
				# the soft shade is the cloth's alone (its decal falls on the cloth's layer): nothing resting on a thing presses
				# into it
				if not bool(d["rests"]):
					shades.append(format._light_part.contact_shadow(foot))
				var tall := (b["size"] as AABB).size.y * absf(basis.get_scale().y)
				var slab := format._light_part.foot_shadow(foot, own, base, tall)
				if slab != null:
					shades.append(slab)
		format._take_movers(b, node)
		format._work.take(t, b, node, shades)
		(on_table[int(d["stood"])] as Dictionary)["lights"] = range(first, format._lights.size())

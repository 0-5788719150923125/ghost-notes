extends RefCounted
class_name TableSet

## TableSet - a card table's things as a set generator ([constant SetPart.GENERATORS] `table`): each thing of the set dresser's
## table built ([method Props.build]; one draped over the table's edge built in its space) and stood round the cards off the tree
## - the deck box first, where the deck would be, then the rest by the one layout engine ([method TableThings.place]:
##   [LayoutPlacer]
## by the recipe `data/layouts/table.json` - written where it stands, else in its zone with its group, resting on another where
## it says). What placing reads of the table is handed in, never asked of it:
##
##   spec     the table, made safe ([method TableLook.sanitize_table]): its `things`, `materials`, `layers`, `assembly`
##   seed     the episode's number (each thing drawn with it and its place)
##   plan     the episode's plan ([TablePlan]: the cards' slots, the deck, the eye)
##   top, top_o, fov, root, heat, breathe   the table's top and its outline, the eye's lens, the node things stand under, how
##            hot the cloth is lit at a point, a breath for a long loop ([member TableThings.plan] and the rest)
##   stand_first   how the deck box stands (`func(things, built, placer)`, the card table's own, [DeckBox]): none, nothing first
##   placer   the [TableThings] to place with (the table's own, which lights each after, [method TableThings.dress_placed]);
##            none, one made here
##
## `{root, things: [{key, role, made}], placer, ground, floor}`: each thing that stood by its name, `made` its build placed under
## `root`; `ground` the top they stand on and `floor` how high the floor past its edge is ([Resting]); handed no `spec`, nothing.
##
## Test: tests/legacy/bespoke/table_place_check.gd, tests/legacy/bespoke/written_place_check.gd (the table's things, stood by it).

static func generate(inputs: Dictionary, _told: Dictionary) -> Dictionary:
	# (handed no table - a format's set listed or pictured with nothing to stand it from: nothing stands)
	if not (inputs.get("spec") is Dictionary):
		var none := Node3D.new()
		return {"root": none, "things": [], "placer": null, "ground": []}
	var spec: Dictionary = inputs["spec"]
	var seed := int(inputs["seed"])
	var tt: TableThings = inputs.get("placer") if inputs.get("placer") is TableThings else TableThings.new()
	tt.plan = inputs["plan"]
	tt.top = inputs["top"]
	tt.top_o = inputs["top_o"]
	tt.fov = float(inputs["fov"])
	tt.assembly = spec.get("assembly", {}) if spec.get("assembly") is Dictionary else {}
	tt.cloth_layers = spec["layers"]
	tt.root = inputs["root"]
	tt.heat = inputs["heat"]
	tt.breathe = inputs.get("breathe", func() -> void: pass)
	tt.clear(spec["layers"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "tarot-things"])
	var things: Array = (spec["things"] as Array).duplicate()
	var built: Array = []
	for i in things.size():
		if Props.draped(things[i]):
			# Laid across the table itself: built in its space, over the edge of this top
			things[i] = tt.grounded(things[i])
			built.append(Props.build(things[i], spec["materials"], hash([seed, i, "thing"]), true, true))
		else:
			built.append(Props.build(things[i], spec["materials"], hash([seed, i, "thing"]), false, true))
	# The box the cards are kept in stands first, where the deck would be: the rest go round it
	var first: Variant = inputs.get("stand_first")
	if first is Callable and (first as Callable).is_valid():
		(first as Callable).call(things, built, tt)
	tt.place(things, built, rng)
	# (a thing that found no room is let go: only what stood is the set's)
	var out: Array = []
	for i in things.size():
		if not is_instance_valid((built[i] as Dictionary).get("node")):
			continue
		out.append({"key": String((things[i] as Dictionary).get("name", "")),
			"role": String((things[i] as Dictionary).get("name", "")),
			"made": built[i]})
	return {"root": tt.root, "things": out, "placer": tt, "ground": ground_of(tt.top, tt.top_o), "floor": -Tables.HIGH}


## How many points round its edge a table's top is drawn with as ground ([method ground_of]).
const GROUND_RAYS := 48


## The top a card table's things stand on ([Resting]): [param top] (its outline [param top_o]) at the cloth's height, as thick as
## it is built; the floor is [constant Tables.HIGH] under it.
static func ground_of(top: Dictionary, top_o: Dictionary) -> Array:
	return [{"name": "the table", "y": 0.0, "outline": Tables.edge_points(top_o, GROUND_RAYS),
		"thick": float(top.get("thickness", 4.0)) * 0.01}]

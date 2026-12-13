extends RefCounted
class_name DeskLook

## DeskLook - what an episode's desk is made of and how it is lit, drawn from its seed ([DeskPart]): the pad's paper,
## rules and binding, the ink, the pen, the desk's top and a mat on it, the lamp, and a few things lying about.
##
## The top is built as the card table's is ([Tables]: boards with their grain and seams, stone, lacquer, leather or baize,
## the relief raked by the lamp), a mat may lie under the pad ([constant Tables.FABRICS]), and each thing on the desk is its
## role's prop, shipped in data/props ([PropMakes], [method _shipped]) and built as the card table's are ([Props]); a prop kept
## in the library may play it instead (`makes`). Every value is drawn from a range, each kind of choice from its own hash of the
## seed ([method _rng]), so adding a choice never moves the others. The books are a book's make, the open book's too, laid
## closed in a stack ([method stacked], [Folded], [Stacked]): each its own size, thickness, cloth and title, drawn from the seed.
##
## What is on the desk and its light may be chosen: handed `picks` ([method of]: the things, the mat among them, and the
## mood), the seed only places them, so ticking another moves nothing about how the rest look. A desk handed none draws them all.
##
## Nothing here is painted: a top's grain, a stone's veins, a mat's weave and every thing are shapes and shader patterns. The card
## table's one surface an agent paints (a top or a layer that is the episode's painting, and the reading cloth [method
## Tables.sanitize] lays when it is handed no layers) is never chosen, so a desk needs no painter and no agent (proof_check holds
## it).
##
## The desk is lit as a table is: each desk has a mood ([constant Surroundings.LIGHTS], the Environment card's light) - the lamp
## at night, candles, a window's daylight, a low sun at dusk, the moon, none - and the light it writes is the card table's
## ([Lights]: the sky's fill, the sun or the moon through a window, lamps out of the shot), drawn here as the set dresser would
## write it and lit by the format's [EnvironmentRig]; the candles it puts on the desk are things like any other ([Props], a wick
## on the wax), their flames the table's.
##
## What is on the desk stays out of the pen's way and the pages': nothing on the pad or behind it (the turned pages lie
## there, [Pad]), nothing tall beside the pad's right edge, where the pen leans out as it writes and waits ([method
## Pad.Page.park]), nothing tall in front of it, where the camera looks over it ([method _pack]), and nothing where
## the pen lies before a letter's writer picks it up ([method pen_rest]).

## The things a desk may have ([constant Sets.SCHEMA]).
static var THINGS: Dictionary = Data.read("sets", "desk", Sets.SCHEMA)["things"]
## A prop kept in the library standing on the desk as itself: its key among a desk's things, `kept:` and its name there (the
## library's own key for it, [LibraryProps]).
const KEPT := "kept:"


## What the desk knows of thing [param kind]: its [member THINGS] row, or a kept prop's ([constant KEPT]) - which is placed by
## what it is built as, kept back from the pad where it stands tall and lit where it has a wick; {} for neither.
static func row_of(kind: String) -> Dictionary:
	if THINGS.has(kind):
		return THINGS[kind]
	if kind.begins_with(KEPT) and kind.length() > KEPT.length():
		return {"label": kind.substr(KEPT.length()), "blurb": "A prop from your library, standing on the desk as it was kept.",
			"tall": false, "weight": 0.0, "kept": true}
	return {}


## A stack of books ([method stacked]): each book's depth (centimeters, its boards'), how much thicker or thinner its pages are
## than its make's, how far it is turned off the one under it (degrees, either way) and moved across it (centimeters), and its
## cloth: a hue (0-1) with its weight, then the saturation and value it is drawn in.
const BOOK_LONG := Vector2(19.0, 26.0)
const BOOK_PAGES := Vector2(0.7, 2.4)
const BOOK_ASKEW := 6.0
const BOOK_SHIFT := 0.6
## The most a stack stands, a share of a tall thing's height (the desk's `tall_h`): its pages are thinned to keep under it, so it
## lies among the flat things, as one book does.
const BOOK_LOW := 0.9
const BOOK_HUES := [[0.0, 3.0], [0.36, 1.5], [0.62, 2.0], [0.07, 1.5], [0.11, 0.8], [0.8, 0.5]]
const BOOK_SAT := Vector2(0.3, 0.7)
const BOOK_VALUE := Vector2(0.14, 0.42)
## What a desk's number draws of it (data/draws/, [Draws]): the pad's paper, ink and binding, the pen, where the lamp stands, the
## top and its mat, and the room's light.
const DRAWS := "writing_desk"
## The role a kept make plays the desk itself by ([constant PropMakes.ROLES]), and its key among a desk's makes ([method
## makes_of]).
const DESK := "desk"
## How long the page's pen is as it lies ([method pen_rest], meters): as [DeskPart] builds it, nib to top.
const PEN_LONG := 0.155
## A dog tag's name ([method tag_name]): the share of tags engraved, and the salt of the generator that names them (a fixed
## number: tests/legacy/bespoke/letter_check.gd holds the resulting name by its digest, so the name is never written in the code).
const TAG_NAMED := 0.25
const TAG_NAME_SALT := 88283
## What is written on the index cards ([method picks_of]'s `card_text`) lies on the top of the stack ([method FaceWords.over]), in
## the letter's hand and the desk's ink, as large as on the pad or as the card has room for, a hair off square (radians, either
## way).
const CARD_TILT := 0.025
## The desk's layout where its definition names none (its told `layout`), a recipe of data/layouts/ ([Layout]): where its things
## may lie round the pad and how they are packed, by what it takes ([method told_of]) and the pad's size ([method _names]).
const LAYOUT := "desk"


## What the desk is told ([param told]: a definition's `generated`, [constant SetPart.GENERATORS] `desk`) as its layout takes it
## ([method Layout.taken]), and the `layout` itself: the recipe it names, else the desk's own ([constant LAYOUT]).
static func told_of(told: Dictionary) -> Dictionary:
	var own := told.duplicate()
	own.erase("layout")
	var named := String(told["layout"]) if told.get("layout") is String else ""
	var key := named if not named.is_empty() else LAYOUT
	return Layout.taken(key, own).merged({"layout": key})


## What [param f]'s definition tells the desk it dresses: its set part's `generated` ([method told_of]), {} where it says
## nothing.
static func told_by(f: Format) -> Dictionary:
	var sp := f.part(SetPart) as SetPart if f != null else null
	var told: Variant = sp.setting("generated") if sp != null else null
	return told if told is Dictionary else {}


## What format [param key]'s definition tells its desk ([method told_by] without a format standing): what a Props card draws
## the desk with, as the scene does ([member DeskRows.told]).
static func told_for(key: String) -> Dictionary:
	var told: Variant = Format.part_settings(key, "set").get("generated")
	return (told as Dictionary).duplicate(true) if told is Dictionary else {}


## What a desk's look was drawn with ([method of]'s `told`, kept in the look where it says anything), read over the defaults.
static func _told_in(look: Dictionary) -> Dictionary:
	return told_of(look.get("told", {}) if look.get("told") is Dictionary else {})


## The look of the desk with seed [param seed]: `paper`, `rule`, `margin`, `ink`, `binding`, `board` (colors); `pen` ({body, trim,
## rest - its nib and turn, [method pen_rest]}); `lamp` ({at, share - of it on}); `mood` ([constant Surroundings.LIGHTS]) and
## `light` (the room's, [method Lights.sanitize]d); `top` and `layers` ([Tables]' spec, `materials` its materials) and `things`
## ([{kind, thing, materials}], not yet placed - [method dress] places them; the candles first).
##
## [param picks] is what was chosen for it ([method picks_of]): `things` (the [member THINGS] keys on it, the mat among
## them - each once, any order), `mood`, what is written on its index cards (`card_text`, in `hand`), and the props kept that
## play its things (`makes`, [method _played]). What it leaves out is drawn from the seed.
##
## [param told] is what its definition tells the desk ([method told_of]): kept in the look where it says anything, so what is
## placed by it later ([method dress], [method pen_rest]) is placed the same way.
static func of(seed: int, picks := {}, told := {}) -> Dictionary:
	var cfg := told_of(told)
	var out := {}
	if not told.is_empty():
		out["told"] = told.duplicate(true)
	out.merge(Draws.of(DRAWS, "paper", seed))
	out["ink"] = Draws.of(DRAWS, "ink", seed)
	out.merge(Draws.of(DRAWS, "binding", seed))
	out["pen"] = Draws.of(DRAWS, "pen", seed)
	# where it lies ([method pen_rest]), on a generator of its own, so nothing else on the desk moves for it
	var r := _rng(seed, "pen rest")
	out["pen"]["seed"] = seed
	var pen_off: Vector2 = cfg["pen_off"]
	var pen_at: Vector2 = cfg["pen_at"]
	var pen_turn: Vector2 = cfg["pen_turn"]
	out["pen"]["rest"] = {"nib": Vector2(Pad.page("legal").m.x * 0.5 + r.randf_range(pen_off.x, pen_off.y),
		r.randf_range(pen_at.x, pen_at.y)),
		"turn": deg_to_rad(r.randf_range(pen_turn.x, pen_turn.y))}
	var mood := String(picks.get("mood", ""))
	if not Surroundings.LIGHTS.has(mood):
		mood = mood_of(seed)
	out["mood"] = mood
	var lamp: Array = Draws.of(DRAWS, "lamp", seed)
	out["lamp"] = {"at": Vector2(float(lamp[0]), float(lamp[1])),
		"share": float((Surroundings.LIGHTS[mood] as Dictionary)["lamp"])}
	# the room's light: its Environment entries where they are placed ([method room_of]), else as the mood draws it - lit by the
	# format's [EnvironmentRig] either way
	out["light"] = Lights.sanitize(picks["room"] if picks.get("room") is Dictionary else _light(seed, mood, cfg))
	var chosen: Variant = picks.get("things")
	var desk := _desk(seed, ("mat" in (chosen as Array)) if chosen is Array else null,
		picks.get("top", {}) if picks.get("top") is Dictionary else {})
	out["top"] = desk["top"]
	# a kept make playing the desk ([constant DESK]): the top's outline its working surface's, which the mat and the hand keep to
	var desk_choice: Variant = (picks.get("makes", {}) as Dictionary).get(DESK) if picks.get("makes") is Dictionary \
		else null
	if desk_choice is Dictionary and (desk_choice as Dictionary).has("kept"):
		var surf := PropMakes.surface_for(DESK, desk_choice)
		if not surf.is_empty():
			var rect: Rect2 = surf["rect"]
			out["desk_make"] = (desk_choice as Dictionary).duplicate()
			out["top"] = (out["top"] as Dictionary).duplicate()
			(out["top"] as Dictionary)["size"] = [rect.size.x * 100.0, rect.size.y * 100.0]
	for k: Variant in ["turns", "places", "sizes"]:
		if picks.get(k) is Dictionary:
			out[k] = (picks[k] as Dictionary).duplicate(true)
	out["layers"] = desk["layers"]
	if chosen is Array:
		out["things"] = _chosen(seed, mood, chosen, String(picks.get("card_text", "")), String(picks.get("hand", "")))
	else:
		# the lamp where the mood has one on, set down as a desk thing of its own (last: nothing else moves for it), its light the
		# prop's
		out["things"] = _candles(seed, mood) + _things(seed, cfg) \
			+ (_shipped_things(["lamp"]) if float((out["lamp"] as Dictionary)["share"]) > 0.0 else [])
	out["things"] = _played(out["things"], picks.get("makes", {}) if picks.get("makes") is Dictionary else {}, seed)
	return out


## [param things] (a desk's, [method of]) each played by the prop [param makes] keeps for its kind (`{kind: {kept: name}}`, a desk
## thing refined - [method DeskRows.set_make]): its parts and materials the kept one's, its kind and writing its own; a stack's
## books ([method stacked]) the kept make laid closed on the desk of [param seed]. A name the library lacks, or a make that cannot
## play the role ([method PropMakes.fits]), is the desk's own.
static func _played(things: Array, makes: Dictionary, seed: int) -> Array:
	if makes.is_empty():
		return things
	var out: Array = []
	for entry: Dictionary in things:
		var kind := String(entry.get("kind", ""))
		var m: Variant = makes.get(kind)
		var e := ThingLibrary.read(String((m as Dictionary).get("kept", ""))) if m is Dictionary else {}
		if not e.is_empty() and PropMakes.ROLES.has(kind) and not PropMakes.fits(kind, e["thing"]):
			e = {}
		if not e.is_empty():
			var spec := {"things": [e["thing"]], "materials": e["materials"]}
			if (THINGS.get(kind, {}) as Dictionary).has("stack"):
				spec = stacked(kind, e["thing"], e["materials"], seed, true)
			var safe := Props.sanitize(spec, ["#888888"])
			if not (safe["things"] as Array).is_empty():
				entry = entry.duplicate()
				entry["thing"] = (safe["things"] as Array)[0]
				entry["materials"] = safe["materials"]
		out.append(entry)
	return out


## The props kept that play a document's desk things ([param cfg]'s `makes`), each a [member THINGS] kind - or the desk itself
## ([constant DESK]) - played by `{kept: name}` with the version it was chosen at (`v`, [method PropMakes.chosen]); any
## other dropped.
static func makes_of(cfg: Dictionary) -> Dictionary:
	var out := {}
	var m: Dictionary = cfg["makes"] if cfg.get("makes") is Dictionary else {}
	for k: Variant in m:
		var c: Variant = m[k]
		if (THINGS.has(String(k)) or String(k) == DESK) and c is Dictionary and (c as Dictionary).get("kept") is String \
			and not String(c["kept"]).strip_edges().is_empty():
			out[String(k)] = {"kept": String(c["kept"])}
			if (c as Dictionary).get("v") is String:
				out[String(k)]["v"] = String(c["v"])
	return out


## What a document's `letter` chose for its desk ([LetterRows]): `things`, `makes` and the desk itself (`top`) where it carries
## them, what is written on
## its index cards (`card_text`) with the hand it is written in, and its light (`mood`) where the document's [param environment]
## chooses one ([constant Surroundings.LIGHTS], the Environment card's) - [method of]'s `picks`. Given the desk's number
## [param seed] (and what its definition tells it, [param told]) and a placed block, the room is lit by its entries (`room`,
## [method room_of]), the desk's own light set out as them first ([method lights_of]).
static func picks_of(letter: Dictionary, environment: Variant = {}, seed := -1, told := {}) -> Dictionary:
	var out := {}
	# (given the desk's number, its own light set out as the entries the Environment lists, and the room lit by them)
	if seed > 0 and environment is Dictionary and bool((environment as Dictionary).get("placed", false)):
		environment = lights_of(environment, seed, told)
		out["room"] = room_of(environment, seed, told)
	if letter.get("things") is Array:
		out["things"] = (letter["things"] as Array).duplicate()
	var light := Surroundings.preset_of(environment)
	if Surroundings.LIGHTS.has(light):
		out["mood"] = light
	elif environment is Dictionary and bool((environment as Dictionary).get("placed", false)) \
			and Surroundings.light_element(Surroundings.sanitize(environment)).is_empty():
		# (lights placed and none of them the room's: no light, only what burns or shines on the desk)
		out["mood"] = "darkness"
	var card := String(letter.get("card_text", "")).strip_edges()
	if not card.is_empty():
		out["card_text"] = card
		out["hand"] = Handwriting.of(String(letter.get("hand", "")))
	var makes := makes_of(letter)
	if not makes.is_empty():
		out["makes"] = makes
	# what the note set of the desk itself ([method top_rows])
	if letter.get("top") is Dictionary and not (letter["top"] as Dictionary).is_empty():
		out["top"] = (letter["top"] as Dictionary).duplicate(true)
	# how the note turned its things (the part `desk_look`'s `turns`): degrees about the upright, by kind
	# ...and placed and sized them (`places`, meters from the pad's middle; `sizes`, times its own)
	for k: Variant in ["turns", "places", "sizes"]:
		if letter.get(k) is Dictionary and not (letter[k] as Dictionary).is_empty():
			out[k] = (letter[k] as Dictionary).duplicate(true)
	# each prop kept in the library that stands or plays on it, as the library has it now ([method ThingLibrary.stamp]): one
	# refined, or another of its versions used, is another desk
	var as_kept := {}
	for k: Variant in (out.get("things", []) as Array):
		if String(k).begins_with(KEPT):
			as_kept[String(k).substr(KEPT.length())] = ThingLibrary.stamp(String(k).substr(KEPT.length()))
	for k: Variant in makes:
		as_kept[String(makes[k]["kept"])] = ThingLibrary.stamp(String(makes[k]["kept"]))
	if not as_kept.is_empty():
		out["kept_as"] = as_kept
	return out


## What [param look] has on it, by [member THINGS] key in its order - the mat among them when one lies under the pad - then
## its kept props ([constant KEPT]) in theirs:
## what the Letter's rows show ticked for a desk it has chosen nothing for.
static func kinds(look: Dictionary) -> Array:
	var have := {}
	for t: Variant in look.get("things", []):
		have[String((t as Dictionary)["kind"])] = true
	if not (look.get("layers", []) as Array).is_empty():
		have["mat"] = true
	var out: Array = []
	for k: Variant in THINGS:
		if have.has(k):
			out.append(k)
	for k: Variant in have:
		if not THINGS.has(k):
			out.append(k)
	return out


## The room's light for Environment block [param env] on the desk of [param seed], as its entries say ([method
## Surroundings.room_of]: what the Environment lights the room with in every format), its sun through the window this desk's
## number draws ([method window_of]). Pure.
static func room_of(env: Dictionary, seed: int, told := {}) -> Dictionary:
	return Surroundings.room_of(Surroundings.sanitize(env), window_of(seed, told))


## Whether picks [param now] differ from [param was] ([method picks_of]) in the room's light alone (its entries, or who lights
## it), given as entries both times: what relights a desk without standing it again. Pure.
static func room_alone(now: Dictionary, was: Dictionary) -> bool:
	if not (now.get("room") is Dictionary) or not (was.get("room") is Dictionary) \
			or now["room"] == was["room"]:
		return false
	var a := now.duplicate()
	var b := was.duplicate()
	a.erase("room")
	b.erase("room")
	return a == b


## The window the desk of [param seed] has, that its sun or moon falls through: the one its number has always drawn.
static func window_of(seed: int, told := {}) -> Dictionary:
	return _light(seed, "window", told_of(told))


## Environment block [param env] with the desk of [param seed]'s own light set out as entries, once (the block marked `rooms`
## after): where its light is the scene's own (`own`) the mood its number draws takes its place, and the room's light its mood
## draws is placed beside it - its sky's fill, its sun or moon, a lamp out of the shot - each with what the desk always had
## ([method _light]); any already there is kept. A block set out before, or with no light, is only marked. Pure.
static func lights_of(env: Variant, seed: int, told := {}) -> Dictionary:
	var d: Dictionary = (env as Dictionary).duplicate(true) if env is Dictionary else {}
	if bool(d.get("rooms", false)):
		return d
	d["rooms"] = true
	var els: Array = d.get("elements", []) if d.get("elements") is Array else []
	var at := -1
	for i in els.size():
		if els[i] is Dictionary and String((els[i] as Dictionary).get("kind", "")) == "light":
			at = i
	if at < 0:
		return d
	var mood := String((els[at] as Dictionary).get("preset", "own"))
	if not Surroundings.LIGHTS.has(mood):
		mood = mood_of(seed)
		(els[at] as Dictionary)["preset"] = mood
	var have := {}
	for e: Variant in els:
		if e is Dictionary:
			have[String((e as Dictionary).get("kind", ""))] = true
	var light := Lights.sanitize(_light(seed, mood, told_of(told)))
	var add: Array = []
	if not have.has("sky") and not light.is_empty():
		var sky: Dictionary = light["sky"]
		add.append({"kind": "sky", "seed": seed, "color": sky["color"], "strength": sky["strength"], "shadows": sky["shadows"]})
	if not have.has("sun") and not (light.get("sun", {}) as Dictionary).is_empty():
		var sun: Dictionary = light["sun"]
		add.append({"kind": "sun", "seed": seed, "look": sun["look"], "from": sun["from"], "height": sun["height"],
			"strength": sun["strength"], "color": sun["color"], "softness": sun["softness"],
			"clouds": float((light.get("clouds", {}) as Dictionary).get("cover", 0.0)),
			"birds": String((light.get("birds", {}) as Dictionary).get("look", "none"))})
	if not have.has("room_lamp"):
		for l: Variant in light.get("lamps", []):
			add.append({"kind": "room_lamp", "seed": seed, "look": (l as Dictionary)["look"], "from": (l as Dictionary)["from"],
				"strength": (l as Dictionary)["strength"]})
	els.append_array(add)
	d["elements"] = els
	return d


## The light desk number [param seed] draws for itself where nothing chooses one ([constant Surroundings.LIGHTS]' weights).
static func mood_of(seed: int) -> String:
	var weights: Array = []
	for k: Variant in Surroundings.LIGHTS:
		weights.append([k, float((Surroundings.LIGHTS[k] as Dictionary)["weight"])])
	return String(Draws.picked(_rng(seed, "mood"), weights))


## Whether desk look [param look] has no light of the room's (every room light taken away from its Environment): no sky, no
## window, no ambient - only what burns or shines on the desk.
static func unlit(look: Dictionary) -> bool:
	return (look.get("light", {}) as Dictionary).is_empty()


## The room's light for a desk of [param mood], as the set dresser writes a table's ([Lights]): the sky's fill and what
## else lights the room. Night is a dim blue sky and perhaps a lamp out of the shot or the moon in a window; day the sun
## through a window aimed across the pad, clouds passing now and then; dusk a low gold sun through it. Every sun and moon
## comes from the writer's left (the desk's `from_left`).
static func _light(seed: int, mood: String, cfg: Dictionary) -> Dictionary:
	var from_left: Vector2 = cfg["from_left"]
	return Draws.of(DRAWS, "light", seed, {"mood": mood, "from_lo": from_left.x, "from_hi": from_left.y})


## Each of [param kinds] ([member THINGS] keys) as its role's shipped prop: `{kind, thing, materials}`, made safe.
static func _shipped_things(kinds: Array) -> Array:
	var out: Array = []
	for kind: Variant in kinds:
		var safe := Props.sanitize(_shipped(String(kind), -1), ["#888888"])
		if not (safe["things"] as Array).is_empty():
			out.append({"kind": String(kind), "thing": (safe["things"] as Array)[0], "materials": safe["materials"]})
	return out


## The candles a desk of [param mood] burns ([constant Surroundings.LIGHTS]): as many as it says, each a [member THINGS]
## candle ([method _shipped]) - `{kind, thing, materials}`, made safe, as [method _things] gives.
static func _candles(seed: int, mood: String) -> Array:
	var r := _rng(seed, "candles")
	var span: Array = (Surroundings.LIGHTS[mood] as Dictionary)["candles"]
	var out: Array = []
	for i in r.randi_range(int(span[0]), int(span[1])):
		var kind := String(Draws.picked(r, [["taper", 3.0], ["pillar", 2.0], ["tealights", 1.0]]))
		var safe := Props.sanitize(_shipped(kind, -1), ["#888888"])
		if not (safe["things"] as Array).is_empty():
			out.append({"kind": kind, "thing": (safe["things"] as Array)[0], "materials": safe["materials"]})
	return out


## The desk's top and what lies on it, as the set dresser would write them ([Tables]): a mat under the pad when [param mat_chosen]
## says so, or now and then when it is null (nothing chosen) - its look drawn the same either way. The top is the desk's ([method
## top_rows]): drawn here, its material written out in it, and what the note set of it ([param desk], its `top`) laid over what
## was drawn.
static func _desk(seed: int, mat_chosen: Variant = null, desk := {}) -> Dictionary:
	var top: Dictionary = Draws.of(DRAWS, "top", seed)
	var made_of: Dictionary = top["made"]
	var mat: Dictionary = made_of["material"]
	top.erase("made")
	if made_of.has("boards"):
		top["boards"] = made_of["boards"]
	var lay: Dictionary = Draws.of(DRAWS, "mat", seed)
	var layers: Array = [lay["layer"]] if bool(mat_chosen if mat_chosen != null else lay["lies"]) else []
	top["material"] = Props.sanitize_material(mat, String(mat["color"]))
	if not desk.is_empty():
		top = Described.of(Data.read("forms", "desk"), Roll.own_or_drawn(_own_rows(top), desk), top)
	return {"top": top, "layers": layers}


## The mat the desk of [param seed] lays under the pad when it has one (its layer, as [method _desk] draws it), for its picture.
static func mat_layer(seed: int) -> Dictionary:
	var layers: Array = _desk(seed, true)["layers"]
	return layers[0] if not layers.is_empty() else {}


## What the top of the desk of [param seed] can be told (data/forms/desk.json, what holds it up and its pad left out: never in its
## shot), each row standing at what its number drew ([Described]).
static func top_rows(seed: int) -> Dictionary:
	return _own_rows(_desk(seed, false)["top"])


static func _own_rows(top: Dictionary) -> Dictionary:
	var rows := {}
	for k: Variant in Data.read("forms", "desk"):
		var row: Dictionary = Data.read("forms", "desk")[k]
		if row.has("at"):
			rows[k] = row
	var safe: Dictionary = Tables.written(Tables.sanitize(top, [], {}, [])["top"])
	return Described.over(rows, Described.values(rows, safe))


## The desk's top of the desk of [param seed] with what the note set of it ([param desk]), made safe ([Tables]) with [param
## layers] on it, for its picture and its 3D view: standing on four legs, or a piece of it [param cut] centimeters wide and deep.
static func top_alone(seed: int, desk: Dictionary, layers: Array = [], cut := Vector2.ZERO) -> Dictionary:
	var top: Dictionary = (_desk(seed, false, desk)["top"] as Dictionary).duplicate(true)
	top["base"] = "legs"
	if cut != Vector2.ZERO:
		top.merge({"base": "none", "size": [cut.x, cut.y], "thickness": minf(float(top["thickness"]), 2.0)}, true)
	return Tables.sanitize(top, layers, {}, [])


## The things on the desk with seed [param seed], as the set dresser would write them ([Props]): each
## `{kind, thing, materials}`, made safe.
static func _things(seed: int, cfg: Dictionary) -> Array:
	var r := _rng(seed, "things")
	var n := int(Draws.picked(r, cfg["fills"]))
	var weights: Array = []
	for k: Variant in THINGS:
		if float((THINGS[k] as Dictionary)["weight"]) > 0.0:
			weights.append([k, float((THINGS[k] as Dictionary)["weight"])])
	var out: Array = []
	var had := {}
	for i in n:
		var kind := String(Draws.picked(r, weights))
		if had.has(kind) and kind not in ["pencil", "clips"]:
			continue
		had[kind] = true
		# (a stack's books drawn from the desk's number; nothing else here is: a dog tag's name is a chosen desk's)
		var spec := _shipped(kind, seed if (THINGS[kind] as Dictionary).has("stack") else -1)
		var safe := Props.sanitize(spec, ["#888888"])
		if (safe["things"] as Array).is_empty():
			continue
		out.append({"kind": kind, "thing": (safe["things"] as Array)[0], "materials": safe["materials"]})
	return out


## The things chosen for the desk of [param seed] ([param kinds], [member THINGS] keys; the mat is the top's, [method _desk]):
## each once, in [member THINGS]' order, the candles first as [method dress] places them, each its role's prop ([method
## _shipped]), then each kept prop named among them ([constant KEPT]) as the library has it. A desk lit by candles ([constant
## Surroundings.LIGHTS] `leads`) and given none has a taper set down, since its page would have no light of its own. The index
## cards carry [param card] written on them in [param hand] (`writing`, `{text, hand}`).
static func _chosen(seed: int, mood: String, kinds: Array, card := "", hand := "") -> Array:
	var want := {}
	var lit := false
	for k: Variant in kinds:
		var row: Dictionary = THINGS.get(String(k), {})
		if not row.is_empty() and not bool(row.get("layer", false)):
			want[String(k)] = true
			lit = lit or bool(row.get("lit", false))
	if bool((Surroundings.LIGHTS[mood] as Dictionary)["leads"]) and not lit:
		want["taper"] = true
	var out: Array = []
	for burning: Variant in [true, false]:
		for kind: Variant in THINGS:
			if not want.has(kind) or bool((THINGS[kind] as Dictionary).get("lit", false)) != burning:
				continue
			var spec := _shipped(kind, seed)
			var safe := Props.sanitize(spec, ["#888888"])
			if not (safe["things"] as Array).is_empty():
				var entry := {"kind": kind, "thing": (safe["things"] as Array)[0], "materials": safe["materials"]}
				if kind == "cards" and not card.is_empty():
					entry["writing"] = {"text": card, "hand": Handwriting.of(hand)}
				out.append(entry)
	# ...then the props kept in the library that stand on it as themselves ([constant KEPT]), in the order they were set out
	var had := {}
	for k: Variant in kinds:
		var kind := String(k)
		if had.has(kind) or not bool(row_of(kind).get("kept", false)):
			continue
		had[kind] = true
		var e := ThingLibrary.read(kind.substr(KEPT.length()))
		if e.is_empty():
			continue
		var safe := Props.sanitize({"things": [e["thing"]], "materials": e["materials"]}, ["#888888"])
		if not (safe["things"] as Array).is_empty():
			out.append({"kind": kind, "thing": (safe["things"] as Array)[0], "materials": safe["materials"]})
	return out


## What one of the desk's things is written as before it is built: `{things, materials}`, its role's prop with what the desk of
## [param seed] puts on it - what the Props card pictures it as ([DeskProps]).
static func spec_of(kind: String, seed: int) -> Dictionary:
	return _shipped(kind, seed)


## Thing [param kind]'s own make: its role's prop shipped in data/props ([constant PropMakes.ROLES] `own`), `{things, materials}`
## - a dog tag's with its name on it, drawn from the desk's [param seed] ([method tag_name]; never a name kept in the prop). A
## stack's make is laid closed in it ([method stacked]).
static func _shipped(kind: String, seed: int) -> Dictionary:
	var o := PropMakes.own_of(kind)
	if o.is_empty():
		return {"things": [], "materials": {}}
	if (THINGS.get(kind, {}) as Dictionary).has("stack"):
		return stacked(kind, o["thing"], o["materials"], seed, false)
	var name := tag_name(seed) if kind == "dog_tag" and seed >= 0 else ""
	return {"things": [FaceWords.worded(o["thing"], {"name": name}, ["name"])], "materials": o["materials"]}


## Book make [param thing] with its [param materials] (as written) laid closed as thing [param kind]'s stack on the desk of [param
## seed] ([Folded], [Stacked]): `{things, materials}`, the stack one thing. How many lie in it is the kind's `stack`, each book
## drawn on a generator of its own - its depth, its pages' thickness, its cloth, its title and author made up ([method
## BrowserChrome.made_up]) and how askew it lies on the one under it - the biggest at the bottom. A [param kept] make is worn as
## kept on the top book, the books under it in cloths of their own. A make that is no book lies as it is.
static func stacked(kind: String, thing: Dictionary, materials: Dictionary, seed: int, kept: bool) -> Dictionary:
	var most: Array = (THINGS.get(kind, {}) as Dictionary).get("stack", [1, 1])
	var r := _rng(seed, "book stack")
	var books: Array = []
	for i in r.randi_range(int(most[0]), int(most[1])):
		var hue := float(Draws.picked(r, BOOK_HUES)) + r.randf_range(-0.025, 0.025)
		var title := BrowserChrome.made_up(r)
		if r.randf() < 0.35:
			title += " " + BrowserChrome.made_up(r)
		books.append({"long": r.randf_range(BOOK_LONG.x, BOOK_LONG.y), "pages": r.randf_range(BOOK_PAGES.x, BOOK_PAGES.y),
			"cloth": Color.from_hsv(fposmod(hue, 1.0), r.randf_range(BOOK_SAT.x, BOOK_SAT.y),
				r.randf_range(BOOK_VALUE.x, BOOK_VALUE.y)),
			"title": title, "author": BrowserChrome.made_up(r), "turn": r.randf_range(-BOOK_ASKEW, BOOK_ASKEW),
			"shift": Vector2(r.randf_range(-BOOK_SHIFT, BOOK_SHIFT), r.randf_range(-BOOK_SHIFT, BOOK_SHIFT))})
	books.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["long"]) > float(b["long"]))
	# ...its pages thinned where the stack would stand as high as a tall thing ([constant BOOK_LOW]): it lies where flat things do
	var row: Dictionary = (PropMakes.ROLES[kind] as Dictionary)["folds"]
	var hb := Folded.high(thing, row)
	var deep := Folded.depth(thing, row)
	if deep <= 0.0:
		return {"things": [thing], "materials": materials}
	if not books.is_empty():
		var boards := 0.0
		var blocks := 0.0
		for b: Variant in books:
			boards += float(b["long"]) / deep * hb.x
			blocks += float(b["long"]) / deep * hb.y * float(b["pages"])
		var low := float(told_of({})["tall_h"]) * 100.0 * BOOK_LOW
		if boards + blocks > low and blocks > 0.0:
			var f := maxf(0.3, (low - boards) / blocks)
			for b: Variant in books:
				b["pages"] = float(b["pages"]) * f
	if kept and not books.is_empty():
		(books[books.size() - 1] as Dictionary).erase("cloth")
	var pile := books.map(func(b: Dictionary) -> Dictionary:
		return {"thing": Folded.shut(FaceWords.worded(thing, b, PropMakes.ROLES[kind]["faces"] + ["subtitle"]), row,
			float(b["pages"])), "materials": materials,
			"high": hb.x + hb.y * float(b["pages"]), "scale": float(b["long"]) / deep, "turn": b["turn"], "shift": b["shift"],
			"wears": {"fabric": b["cloth"]} if b.has("cloth") else {}})
	var got := Stacked.of(pile, String(thing.get("name", "a book")))
	return {"things": [got["thing"]], "materials": got["materials"]}


## The name on the dog tag of the desk of [param seed], or "" for none (three tags in four): a made-up name of two or three
## syllables, as the tablet names its apps ([method BrowserChrome.made_up]), from a generator of its own salted with
## [constant TAG_NAME_SALT].
static func tag_name(seed: int) -> String:
	var r := _rng(seed, "tag name %d" % TAG_NAME_SALT)
	if r.randf() >= TAG_NAMED:
		return ""
	return BrowserChrome.made_up(r)


## What is written on the index cards [param made] ([param w], `{text, hand}`), in [param ink]: the pad's own size at the most,
## its first line the nearest way up to the writer however the number turned the cards ([param turn], their node's `rotation.y`).
static func _writing(made: Dictionary, w: Dictionary, turn: float, ink: Color, r: RandomNumberGenerator) -> FaceWords:
	var ruled := Pad.page("legal")
	var hand := String(w["hand"])
	var font := PageHands.far(hand)
	var tall := FaceWords.capital(font) * Handwriting.size_px(hand) / float(FaceWords.PX) * ruled.m.y / ruled.px.y * 100.0
	var on := FaceWords.over(made["size"], {"text": w["text"], "page": true, "tall": tall, "ink": "#" + ink.to_html(false)},
		roundf(-turn / (PI * 0.5)) * PI * 0.5 + r.randf_range(-CARD_TILT, CARD_TILT))
	on.name = "writing"
	on.hand_font(font)
	return on


## Where [param look]'s `places` hold thing [param kind] (x, z; meters from the pad's middle), null where they do not: a row
## `[x, z]`, or `[x, z, x0, z0]` with where it was held before a hand moved it ([method DeskRows.set_thing_axis]).
static func placed_by_hand(look: Dictionary, kind: String) -> Variant:
	var places: Variant = look.get("places")
	var p: Variant = (places as Dictionary).get(kind) if places is Dictionary else null
	if p is Array and (p as Array).size() >= 2 and (p[0] is float or p[0] is int) and (p[1] is float or p[1] is int):
		return Vector2(float(p[0]), float(p[1]))
	return null


## The desk as a set generator ([constant SetPart.GENERATORS] `desk`): [param inputs] `{look, seed, face}` dressed ([method
## dress]) round [param told]'s `clear` (`[x, z]`, half the stretch round the pad's middle a book open on it covers: nothing is
## laid there, and what a hand placed stands wherever it was put), and the pad a page is written on where `pad` names its role and
## make (`{role, choice}`, [method PagePart.pad]: the make [PropMakes] chooses, stood by its page at the pad's middle, [method
## Pad.place]): `{root, things: [{key, role, made, settle}], lit, ground, floor}`, each thing its kind's role, one a hand placed
## resting on what is under it where it was put (`settle`, [method Resting.rest_set]) on the top (`ground`) or the floor under it
## (`floor`). Touches no tree.
static func generate(inputs: Dictionary, told: Dictionary) -> Dictionary:
	var face := float(inputs.get("face", Pad.page("legal").under))
	var look: Dictionary = inputs["look"]
	var cfg := told_of((look.get("told", {}) as Dictionary).merged(told, true) if look.get("told") is Dictionary else told)
	var dressed := dress(look, int(inputs.get("seed", 1)), face, cfg)
	# what stood, for what lists the desk ([method stood_of])
	var stood: Array = (dressed["things"] as Array).map(func(t: Dictionary) -> String: return String(t["key"]))
	var at := {}
	for t: Variant in dressed["things"]:
		var n: Variant = ((t as Dictionary)["made"] as Dictionary).get("node")
		if n is Node3D and (n as Node3D).has_meta("at"):
			at[String((t as Dictionary)["key"])] = (n as Node3D).get_meta("at")
	_stood_lock.lock()
	_stood[stood_key(look, int(inputs.get("seed", 1)))] = stood
	_stood_at[stood_key(look, int(inputs.get("seed", 1)))] = at
	_stood_lock.unlock()
	var pad: Variant = inputs.get("pad")
	if pad is Dictionary and PropMakes.ROLES.has(String((pad as Dictionary).get("role", ""))):
		var role := String(pad["role"])
		var choice: Variant = (pad as Dictionary).get("choice", {})
		var b := PropMakes.made(role, choice if PropMakes.valid(choice) else {}, hash([int(inputs.get("seed", 1)), "pad"]))
		if not b.is_empty():
			b = Pad.place(b, Data.read("pads", "legal"))
			(dressed["node"] as Node3D).add_child(b["node"])
			(dressed["things"] as Array).append({"key": role, "role": role, "made": b})
	for t: Variant in dressed["things"]:
		if placed_by_hand(look, String((t as Dictionary)["key"])) != null:
			(t as Dictionary)["settle"] = true
	return {"root": dressed["node"], "things": dressed["things"], "ground": dressed["ground"], "floor": dressed["floor"],
		"fixtures": dressed["fixtures"], "work": {"onto": page(), "lum": paper_lum(look),
			"leads": bool((Surroundings.LIGHTS.get(String(look.get("mood", "lamplight")), {}) as Dictionary).get("leads",
				false))}}


## The page the desk is lit for, at the pad's middle (m).
static func page() -> AABB:
	var m := Pad.page("legal").m
	return AABB(Vector3(-m.x * 0.5, 0.0, -m.y * 0.5), Vector3(m.x, 0.0, m.y))


## How pale the paper of look [param look] is (linear): what its light is fitted to.
static func paper_lum(look: Dictionary) -> float:
	return (look.get("paper", Color(0.97, 0.95, 0.8)) as Color).srgb_to_linear().get_luminance()


static var _stood := {}          # a look's key ([method stood_key]) -> the things its set stood, by kind
static var _stood_at := {}       # ...and where each stood: kind -> its middle and its turn (x, z, radians; the pad's frame)
static var _stood_lock := Mutex.new()
## How large a hand may make a thing on a desk, times its own size (the part `desk_look`'s `sizes`): the bounds of the `placed`
## facet's `size` (data/facets/placed.json), held equal by tests/legacy/bespoke/desk_placed_check.gd.
const SIZED := Vector2(0.4, 2.5)


## Where each thing of [param look]'s desk (drawn for desk [param seed]) stood once its set has stood, by kind: its middle and
## its turn about the upright (x, z, radians; meters, the pad's frame) - what a thing's place on the Props card starts from,
## and what every thing is held at once one is placed by hand ([method DeskRows.set_thing_place]). {} before. [param key] is the
## look's key where its asker holds it ([method stood_key]).
static func placed_of(look: Dictionary, seed: int, key := "") -> Dictionary:
	_stood_lock.lock()
	var got: Variant = _stood_at.get(key if not key.is_empty() else stood_key(look, seed))
	_stood_lock.unlock()
	return (got as Dictionary).duplicate() if got is Dictionary else {}


## Where a thing may be set on [param look]'s desk by hand (x, z; the pad's frame): the whole of its top, its middle kept
## [constant HAND_EDGE] inside the edge - and never less than the stretch its packer sets things in.
static func reach_in(look: Dictionary) -> Rect2:
	var o := Tables.top_outline(look["top"] if look.get("top") is Dictionary else Tables.DEFAULT_TOP)
	var half: Vector2 = (o["half"] as Vector2) - Vector2.ONE * HAND_EDGE
	var mid: Vector2 = (o["center"] as Vector2) - Tables.ORIGIN
	var top := Rect2(mid - half, half * 2.0)
	# (a kept desk's surface is all there is: nothing is set past its edge)
	return top if look.has("desk_make") else top.merge(_told_in(look)["reach"])


## How far inside the top's edge the middle of a thing set by hand is held (m).
const HAND_EDGE := 0.03
## How many points round its edge the top things stand on is drawn with ([method dress]'s `ground`).
const GROUND_RAYS := 48


## What the desk of [param look] (drawn for desk [param seed], [method of]) has on it as the scene builds it, by [constant
## THINGS] key in its order, the mat among them where one lies: once its set has stood ([method generate]) what stood - nothing
## left under an open book (its `clear`), nothing with no room - and before, what the look draws ([method kinds]). What a Props
## card lists of a desk ([DeskRows]). [param key] is the look's key where its asker holds it ([method stood_key]).
static func stood_of(look: Dictionary, seed: int, key := "") -> Array:
	_stood_lock.lock()
	var got: Variant = _stood.get(key if not key.is_empty() else stood_key(look, seed))
	_stood_lock.unlock()
	var all := kinds(look)
	if not (got is Array):
		return all
	return all.filter(func(k: String) -> bool: return k in (got as Array) or bool(row_of(k).get("layer", false)))


## [param look]'s key for what its set stood: its number, what it was told, and each thing by kind and make. It reads every
## thing's whole make: what asks of one look again and again works it out once and hands it back ([method stood_of], [method
## placed_of]).
static func stood_key(look: Dictionary, seed: int) -> String:
	var things: Array = (look.get("things", []) as Array).map(func(t: Dictionary) -> String:
		return "%s:%d" % [String(t["kind"]), hash(str(t.get("thing", {})))])
	return str([seed, look.get("told", {}), things])


## The desk, dressed: the top and what lies on it ([method Tables.build]) and every thing standing where [method _pack] puts it,
## under one node, the top's face at [param face] (the pad's frame, the pad's middle at x = z = 0). Built off the tree; the caller
## adds it. `{node, lit, things, ground, floor, fixtures}`: `lit` the things that burn ([method SetFlames.of]); `things` each
## thing on it, `{key, role, made}` (its kind, and what [method Props.build] made of it, placed); `ground` its top, `floor` how
## high the floor under it is ([Resting]); `fixtures` the kept make playing the desk itself, its [PropRig] by its role ({} for a
## drawn one).
##
## [param cfg] is what it is told ([method told_of]); none, what its look was drawn with ([method of]).
static func dress(look: Dictionary, seed: int, face: float, cfg := {}) -> Dictionary:
	var c := cfg if not cfg.is_empty() else _told_in(look)
	var root := Node3D.new()
	root.name = "Desk"
	# ...a top alone: what holds it up is never in the shot ([constant Tables.BASES] `none`)
	var top: Dictionary = (look["top"] as Dictionary).duplicate() if look.get("top") is Dictionary \
		else Tables.DEFAULT_TOP.duplicate()
	top["base"] = "none"
	var spec := Tables.sanitize(top, look["layers"], {}, [])
	var built := Tables.build(spec, seed)
	var fixtures := {}
	var furniture: Node3D = built["node"]
	furniture.position = Vector3(-Tables.ORIGIN.x, face, -Tables.ORIGIN.y)
	root.add_child(furniture)
	# the top things stand on, in the pad's frame: the drawn top's, or a kept desk's working surface
	var surface := Geo.moved(Tables.edge_points(Tables.top_outline(spec["top"]), GROUND_RAYS), -Tables.ORIGIN)
	if look.get("desk_make") is Dictionary:
		var surf := _stand_desk(look, seed, face, root, furniture, fixtures)
		if surf.has_area():
			c = _on_surface(c, surf)
			surface = Geo.of_rect(surf)
	var ground := [{"name": "the desk", "y": face, "outline": surface,
		"thick": float((spec["top"] as Dictionary).get("thickness", 4.0)) * 0.01}]
	var lit: Array = []
	var things: Array = []
	_pack(look, seed, face, root, _mat_rect(spec), lit, things, c)
	return {"node": root, "lit": lit, "things": things, "ground": ground, "floor": face - Tables.HIGH, "fixtures": fixtures}


## The kept make playing [param look]'s desk ([constant DESK], its `desk_make`) built for [param seed] and stood under
## [param root] with its working surface ([method PropMakes.surface_of]) where the drawn top's face was - at [param face], its
## middle the top's - and the drawn top taken out of [param furniture], the mat laid on it kept. Its surface in the pad's frame
## (x, z), an empty rect where it cannot play the desk (the drawn top then stays); stood, its rig is put in [param fixtures].
static func _stand_desk(look: Dictionary, seed: int, face: float, root: Node3D, furniture: Node3D, fixtures: Dictionary) -> Rect2:
	var b := PropMakes.made(DESK, look["desk_make"], hash([seed, "desk"]))
	var on := _stood_desk(b, look, face, root, furniture)
	if on.has_area():
		fixtures[DESK] = PropRig.new(b)
	return on


## Desk make [param b] ([method Props.build]'s answer) stood as [method _stand_desk] stands it.
static func _stood_desk(b: Dictionary, look: Dictionary, face: float, root: Node3D, furniture: Node3D) -> Rect2:
	var surf := PropMakes.surface_of(b) if not b.is_empty() else {}
	if surf.is_empty():
		if b.get("node") is Node:
			(b["node"] as Node).free()
		return Rect2()
	var rect: Rect2 = surf["rect"]
	var mid: Vector2 = (Tables.top_outline(look["top"])["center"] as Vector2) - Tables.ORIGIN
	var node: Node3D = b["node"]
	node.name = "KeptDesk"
	node.position += Vector3(mid.x - rect.get_center().x, face - float(surf["y"]), mid.y - rect.get_center().y)
	root.add_child(node)
	var drawn := furniture.get_node_or_null("Top")
	if drawn != null:
		drawn.free()
	return Rect2(mid - rect.size * 0.5, rect.size)


## [param c] ([method told_of]) with every stretch things are set in (a rect) kept to [param surface] where they
## meet: a kept desk's working surface ([method _stand_desk]), past whose edge nothing stands. One it misses is left as it is.
static func _on_surface(c: Dictionary, surface: Rect2) -> Dictionary:
	var out := c.duplicate()
	for k: Variant in c:
		if not (out[k] is Rect2):
			continue
		var met := (out[k] as Rect2).intersection(surface)
		if met.has_area():
			out[k] = met
	return out


## The desk's things packed in to the paper, chosen ([method _chosen]) or drawn ([method _things]), by the desk's layout
## ([constant LAYOUT]'s `pack`, [method Layout.pack]). The widest framing sees the stretch `seen`, and while the pen writes the
## camera sees about four centimeters past the pad's sides. Each thing is tried at many places (`pack_tries`), most snug against
## the pad, and set where it is closest to the paper and most in the wide frame, its footprint its own turned rectangle (a long
## thing lying along the pad), never the circle round it. Flat things first, smallest first; then what stands, kept back from the
## pad (`tall_left`, `tall_right`); and the candles last, wherever is left nearest their bands, since their light falls on the
## page from anywhere - first where the page is read by them alone (a light that `leads`). Each thing leans to a side of the pad
## by the seed (`pack_right`); nothing lies on the pad or behind it, in the lane beside its right edge where the pen taps the desk
## (`tap_lane`), or on the pens ([method pen_rest]), and nothing tall where the pen leans out and waits ([method Pad.Page.park]).
## Each thing's tries are its own kind's ([method _rng]). Each is added under [param root], what burns to [param lit] and each
## thing to [param things_out] as [method dress] gives them.
static func _pack(look: Dictionary, seed: int, face: float, root: Node3D, mat: Rect2, lit: Array, things_out: Array,
	c: Dictionary) -> void:
	var pack_gap := float(c["pack_gap"])
	var things: Array = look["things"]
	var sizes: Dictionary = look["sizes"] if look.get("sizes") is Dictionary else {}
	# (the candles a page is read by are set down first, the other things round them)
	var leads := bool((Surroundings.LIGHTS.get(String(look.get("mood", "")), {}) as Dictionary).get("leads", false))
	var made_all: Array = []
	var items: Array = []
	# (nothing is laid under a book open on the desk, where it would be taken off, [method generate]: things lie round it, and
	# one set down never sends another under it)
	var under: Array = []
	if c.get("clear") is Vector2:
		under.append(Layout.box(-(c["clear"] as Vector2), c["clear"]))
	var had := {}
	for i in things.size():
		var t: Dictionary = things[i]
		# (a second of a kind a desk drew twice, its own by its place among them)
		var salt := String(t["kind"]) + (" %d" % had[t["kind"]] if had.has(t["kind"]) else "")
		had[t["kind"]] = int(had.get(t["kind"], 1)) + 1
		var made := Props.build(t["thing"], t["materials"], hash([seed, "desk thing", salt]))
		var row := row_of(String(t["kind"]))
		var kept := bool(row.get("kept", false))
		# (a kept prop at the size it was kept at; any thing as large as a hand made it, the part `desk_look`'s `sizes`)
		var own: Variant = sizes.get(String(t["kind"]))
		var times := clampf(float(own), SIZED.x, SIZED.y) if own is float or own is int else 1.0
		if kept or not is_equal_approx(times, 1.0):
			made = PropMakes.fitted(made, (float((t["thing"] as Dictionary).get("scale", 1.0)) if kept else 1.0) * times, [])
		made_all.append(made)
		var foot: AABB = made["size"]
		if row.has("foot"):
			var f := float(row["foot"])
			foot = AABB(Vector3(-f, 0.0, -f), Vector3(f * 2.0, foot.size.y, f * 2.0))
		var burns := bool(row.get("lit", false)) or (kept and not (made["wicks"] as Array).is_empty())
		var tall := bool(row["tall"]) or (kept and foot.size.y >= float(c["tall_h"]))
		items.append({"size": foot, "rng": _rng(seed, "pack " + salt),
			"class": ("leads" if leads else "lit") if burns else ("tall" if tall else "flat"), "show": kept, "avoid": under,
			"face": Layout.face_of(t["thing"], String(row.get("face", "")))})
	# what is in the way: the pens lying by the pad (corners, with half the gap)
	var placed: Array = []
	for j in maxi(1, int(look.get("pens", 1))):
		var pen := pen_rest(look, face, j, c)
		var nib := Vector2((pen["nib"] as Vector3).x, (pen["nib"] as Vector3).z)
		var top := Vector2((pen["top"] as Vector3).x, (pen["top"] as Vector3).z)
		var side := (top - nib).orthogonal().normalized() * (0.006 + pack_gap * 0.5)
		var along := (top - nib).normalized() * 0.006
		placed.append(PackedVector2Array([nib - along - side, top + along - side, top + along + side, nib - along + side]))
	# what a hand placed (the part `desk_look`'s `places`) lies where it was put, anywhere on the top, and is in the others' way
	var reach := reach_in(look)
	var free: Array = []
	var free_items: Array = []
	var results: Array = []
	for i in things.size():
		var kind := String((things[i] as Dictionary)["kind"])
		var p: Variant = placed_by_hand(look, kind)
		if not (p is Vector2) or bool(row_of(kind).get("aims", false)):
			free.append(i)
			free_items.append(items[i])
			continue
		var at := Vector2(clampf((p as Vector2).x, reach.position.x, reach.end.x),
			clampf((p as Vector2).y, reach.position.y, reach.end.y))
		var th := _turned(look, kind, _read_way(kind, 0.0))
		var size: AABB = (items[i] as Dictionary)["size"]
		var half := Vector2(size.size.x, size.size.z) * 0.5
		var bare := PackedVector2Array()
		var wide := PackedVector2Array()
		for corner: Variant in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			bare.append(at + Layout.turned(half * corner, th))
			wide.append(at + Layout.turned((half + Vector2.ONE * pack_gap * 0.5) * corner, th))
		placed.append(wide)
		results.append({"i": i, "at": at, "turn": th, "bare": bare})
	var first_right := _rng(seed, "candle side").randf() < 0.5
	for got: Variant in Layout.pack(Layout.recipe(String(c["layout"]))["pack"], free_items, _names(c), placed, first_right):
		results.append((got as Dictionary).merged({"i": free[int(got["i"])]}, true))
	for got: Dictionary in results:
		var i := int(got["i"])
		var t: Dictionary = things[i]
		var made: Dictionary = made_all[i]
		var kind := String(t["kind"])
		var aims := bool(row_of(kind).get("aims", false))
		if not got.has("at") and not aims:
			print("ghost: desk - no room for %s; left off" % String(row_of(kind)["label"]))
			(made["node"] as Node).free()
			continue
		var size: AABB = (items[i] as Dictionary)["size"]
		var half := Vector2(size.size.x, size.size.z) * 0.5
		var mid := Vector2(size.position.x, size.position.z) + half
		var at: Vector2 = lamp_stand(look) if aims else got["at"]
		# (its footprint the same rectangle turned half round: what reads may face the writer)
		var th := _turned(look, kind, _read_way(kind, float(got.get("turn", 0.0))))
		var node: Node3D = made["node"]
		node.set_meta("kind", kind)
		node.set_meta("at", Vector3(at.x, at.y, th))
		node.set_meta("foot", got.get("bare", PackedVector2Array()))
		if t.get("writing") is Dictionary:
			node.add_child(_writing(made, t["writing"], th, look.get("ink", Color(0.1, 0.1, 0.12)), _rng(seed, "card writing")))
		node.rotation.y = th
		var off := Layout.turned(mid, th)
		node.position = Vector3(at.x - off.x, face + (Tables.LAYER_FLOOR + 0.0001 if mat.has_point(at) else 0.0), at.y - off.y)
		_aim(made, kind, face, paper_lum(look))
		root.add_child(node)
		things_out.append({"key": kind, "role": kind, "made": made})
		SetFlames.add(lit, kind, made)


## Where on the desk a lamp of look [param look] stands: back from where its light hangs (the look's `lamp` `at`, the place its
## number has always lit the desk from) by as far as its make reaches its head out over the work ([constant LAMP_REACH]), so its
## light falls from where it did.
static func lamp_stand(look: Dictionary) -> Vector2:
	var flat: Vector2 = (look.get("lamp", {}) as Dictionary).get("at", Vector2(-0.5, -0.2))
	return flat + flat.normalized() * LAMP_REACH if flat.length() > 1e-3 else Vector2(-LAMP_REACH, 0.0)


## How far a desk lamp's make reaches its head out from its base (m): the shipped lamp's gooseneck.
const LAMP_REACH := 0.32


## A thing of [param kind] that `aims` ([member THINGS]) as [method Props.build] made it ([param made]), turned where it stands
## so its front (its make's +z: a lamp's head reaching over) faces the work at the pad's middle, on the desk's face [param face];
## each light it throws aimed there from where it is, as strong as paper [param paper] light takes where it falls hardest, as a
## candle at most is ([constant SetFlames.WORK_HEAT]): the page lit as brightly wherever the lamp stands, never burnt out. Off the
## tree: placed by the transforms under it.
static func _aim(made: Dictionary, kind: String, face: float, paper: float) -> void:
	if not bool((THINGS.get(kind, {}) as Dictionary).get("aims", false)):
		return
	var node: Node3D = made["node"]
	node.rotation.y = atan2(-node.position.x, -node.position.z)
	var bases := {}
	for e: Variant in made.get("lights", []):
		bases[(e as Dictionary)["node"]] = e
	var work := Vector3(0.0, face, 0.0)
	for n in node.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		var up := Transform3D.IDENTITY
		var at: Node = l.get_parent()
		while at != null and at != node:
			if at is Node3D:
				up = (at as Node3D).transform * up
			at = at.get_parent()
		var parent := node.transform * up
		var from := parent * l.position
		if (work - from).length() < 1e-3:
			continue
		var want := Basis.looking_at(work - from, Vector3.UP if absf((work - from).normalized().y) < 0.99 else Vector3.FORWARD)
		l.basis = parent.basis.inverse() * want
		var most := SetFlames.WORK_HEAT / maxf(paper * SetFlames.falls_on(from - work, page()).y, 1e-4)
		l.light_energy = most
		if bases.has(l):
			(bases[l] as Dictionary)["energy"] = most


## Thing [param kind]'s turn: as the note set it ([param look]'s `turns`, degrees; 0 its front to the writer), else [param drawn]
## (radians), as the desk's number laid it.
static func _turned(look: Dictionary, kind: String, drawn: float) -> float:
	var t: Variant = (look.get("turns", {}) as Dictionary).get(kind) if look.get("turns") is Dictionary else null
	return deg_to_rad(float(t)) if t is float or t is int else drawn


## Thing [param kind] turned [param th] (radians about the upright), or half a turn more where it `reads` ([member THINGS]) and
## its front would face away from the writer: a stack's titles read from the writer's seat.
static func _read_way(kind: String, th: float) -> float:
	return th + PI if bool((THINGS.get(kind, {}) as Dictionary).get("reads", false)) and cos(th) < 0.0 else th


## The names the desk's layout reads ([constant LAYOUT]): what it is told ([param c], [method told_of]) and the pad's size.
static func _names(c: Dictionary) -> Dictionary:
	var ruled := Pad.page("legal")
	return c.merged({"pad_w": ruled.m.x, "pad_h": ruled.m.y, "pad_half_w": ruled.m.x * 0.5, "pad_half_h": ruled.m.y * 0.5,
		"binding": float(Data.read("pads", "legal")["binding"])})


## Where the pen lies when nobody holds it (a letter's, before its writer picks it up, [LetterPart]): beside the pad's
## right edge, its top toward the writer and turned a little out from the pad - as a right hand sets it down and picks it
## up again ([constant Pen.UP]) - on the desk or on the mat there. `{nib, top}`, the ends of its axis on the
## surface under it (meters, the pad's frame, [param face] the desk's face; the pen's own radius is the format's).
##
## Pen [param k] of a letter's (`look["pens"]` of them, `pen_apart`): beside the first, further out.
static func pen_rest(look: Dictionary, face: float, k := 0, cfg := {}) -> Dictionary:
	var rest: Dictionary = (look["pen"] as Dictionary)["rest"]
	var nib: Vector2 = rest["nib"]
	var turn := float(rest["turn"])
	if k > 0:
		var c := cfg if not cfg.is_empty() else _told_in(look)
		var r := _rng(int((look["pen"] as Dictionary).get("seed", 0)), "pen %d" % k)
		nib += Vector2(float(c["pen_apart"]) * float(k), r.randf_range(-float(c["pen_shift"]), float(c["pen_shift"])))
		turn += deg_to_rad(r.randf_range(-float(c["pen_sway"]), float(c["pen_sway"])))
	var top := nib + Vector2(sin(turn), cos(turn)) * PEN_LONG
	var mat := _mat_rect(Tables.sanitize(look["top"], look["layers"], {}, []))
	var y := face + (Tables.LAYER_FLOOR + 0.0001 if mat.has_point((nib + top) * 0.5) else 0.0)
	return {"nib": Vector3(nib.x, y, nib.y), "top": Vector3(top.x, y, top.y)}


## Where the desk mat lies (meters, the pad's frame), or an empty rect: no mat.
static func _mat_rect(spec: Dictionary) -> Rect2:
	for l: Variant in spec.get("layers", []):
		var at: Array = (l as Dictionary).get("at", [0.0, 0.0]) if (l as Dictionary).get("at") is Array else [0.0, 0.0]
		var size: Array = (l as Dictionary)["size"]
		var c := Vector2(float(at[0]), float(at[1])) * 0.01
		var half := Vector2(float(size[0]), float(size[1])) * 0.005
		return Rect2(c - half, half * 2.0)
	return Rect2()


## The generator the desk of [param seed] draws [param what] with, as [constant DRAWS] salts its own.
static func _rng(seed: int, what: String) -> RandomNumberGenerator:
	return Draws.rng("desk-look", seed, what)

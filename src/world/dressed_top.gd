extends RefCounted
class_name DressedTop

## DressedTop - a top with things set out on it round what is worked there: a desk round its pad, a bench round its vice. What
## kind it is is a set of data/sets/ ([Sets]): its `things` ([SetStock]), and its `top` - what a number draws of it (a file of
## data/draws/: the `top` itself and a `mat` on it, the room's light, and whatever else its look carries), what its top can be
## told (data/forms/), how its things are laid (data/layouts/, its `pack`) and what is worked in the middle (data/pads/, or a
## size).
##
## A LOOK ([method of]) is all of it as data, drawn from a number and what was chosen: `of` the set it is of, `mood` and `light`
## (the room's, [Lights]), `lamp` (`{at, share}`), `top` and `layers` ([Tables]), `things` ([SetStock]'s), `kept_top` where a prop
## kept in the library plays the top, `told` where its format's definition says anything, `turns`, `places` and `sizes` as a hand
## left them ([SetDown]), and each value its rows name (`flat`, `keyed`). Every other function of a look reads the set off it.
##
## AS A SET GENERATOR ([constant SetPart.GENERATORS] `dressed_top`, [method generate]) it is built off the tree: the top as a card
## table's is ([Tables], never a painted one), or the kept prop's working surface where that was; what holds it up never in the
## shot; each thing its role's prop, set down by the layout, what a hand placed resting on what is under it. The pad's frame: the
## work's middle at x = z = 0, whoever works there at +z.
##
## Any thread. Test: tests/world/dressed_top_unit.gd; the writing desk's in tests/legacy/bespoke/ (desk_look_unit, desk_top_unit,
## desk_light_check, letter_check).

## How far inside the top's edge the middle of a thing set by hand is held (m).
const HAND_EDGE := 0.03
## How many points round its edge the top is drawn with, for what rests on it.
const GROUND_RAYS := 48
## How far over the top what lies on a layer stands (m).
const ON_LAYER := Tables.LAYER_FLOOR + 0.0001
## How pale what is worked is taken to be where its look has no paper (linear).
const PALE := 0.8

static var _stocks := {}         # a set -> its SetStock
static var _stocks_lock := Mutex.new()


# --- the set ------------------------------------------------------------------------------------------------------------------

## What set [param key] says of its top ([constant Sets.SCHEMA] `top`).
static func row(key: String) -> Dictionary:
	return Data.read("sets", key, Sets.SCHEMA)["top"]


## What set [param key]'s top is called on a note's cards ([constant Sets.SAID]).
static func said(key: String) -> Dictionary:
	return Schema.filled(row(key).get("said", {}), Sets.SAID)


## What may stand on set [param key]'s top.
static func stock(key: String) -> SetStock:
	_stocks_lock.lock()
	var out: SetStock = _stocks.get(key)
	_stocks_lock.unlock()
	if out == null:
		out = SetStock.new(Data.read("sets", key, Sets.SCHEMA)["things"], String(row(key)["draws"]))
		_stocks_lock.lock()
		_stocks[key] = out
		_stocks_lock.unlock()
	return out


## What set [param key] is told ([param told]: a definition's `generated`) as its layout takes it ([method Layout.taken]), and the
## `layout` itself: the recipe it names, else the set's own.
static func told_of(key: String, told: Dictionary) -> Dictionary:
	var own := told.duplicate()
	own.erase("layout")
	var named := String(told["layout"]) if told.get("layout") is String else ""
	var layout := named if not named.is_empty() else String(row(key)["layout"])
	return Layout.taken(layout, own).merged({"layout": layout})


## What [param f]'s definition tells the top it dresses: its set part's `generated`, {} where it says nothing.
static func told_by(f: Format) -> Dictionary:
	var sp := f.part(SetPart) as SetPart if f != null else null
	var told: Variant = sp.setting("generated") if sp != null else null
	return told if told is Dictionary else {}


## What format [param format]'s definition tells its top ([method told_by] without a format standing): what a card draws it with.
static func told_for(format: String) -> Dictionary:
	var told: Variant = Format.part_settings(format, "set").get("generated")
	return (told as Dictionary).duplicate(true) if told is Dictionary else {}


## The names set [param key]'s layout reads: what it is told ([param c], [method told_of]) and the size of what is worked.
static func names(key: String, c: Dictionary) -> Dictionary:
	var m := work_size(key)
	return c.merged({"work_w": m.x, "work_h": m.y, "work_half_w": m.x * 0.5, "work_half_h": m.y * 0.5,
		"behind": float(Data.read("pads", String(row(key)["work"])).get("binding", 0.0)) if row(key).has("work") else 0.0})


## How large what is worked on set [param key]'s top is (across and down, m).
static func work_size(key: String) -> Vector2:
	var r := row(key)
	return Pad.page(String(r["work"])).m if r.has("work") else Vector2(float(r["work_size"][0]), float(r["work_size"][1]))


## How far under what is worked the top's face is (m).
static func under(key: String) -> float:
	return Pad.page(String(row(key)["work"])).under if row(key).has("work") else 0.0


## What is worked on set [param key]'s top, at its middle (m): what its light is fitted to.
static func work(key: String) -> AABB:
	var m := work_size(key)
	return AABB(Vector3(-m.x * 0.5, 0.0, -m.y * 0.5), Vector3(m.x, 0.0, m.y))


# --- what was chosen ----------------------------------------------------------------------------------------------------------

## What a note's [param rows] chose for set [param key]'s top, [method of]'s `picks`: its `things` and `makes`, the top itself
## (`top`), how its things are turned, placed and sized, the words written on what `writes` (`card_text`, in `hand`), and its
## light (`mood`) where [param environment] chooses one ([constant Surroundings.LIGHTS]). Given its number [param seed] (and
## [param told]) and a placed block, the room is lit by its entries (`room`), the number's own light set out as them first
## ([method lights_of]).
static func picks_of(key: String, rows: Dictionary, environment: Variant = {}, seed := -1, told := {}) -> Dictionary:
	var out := {}
	var placed := environment is Dictionary and bool((environment as Dictionary).get("placed", false))
	if seed > 0 and placed:
		environment = lights_of(key, environment, seed, told)
		out["room"] = Surroundings.room_of(Surroundings.sanitize(environment), window_of(key, seed, told))
	if rows.get("things") is Array:
		out["things"] = (rows["things"] as Array).duplicate()
	var light := Surroundings.preset_of(environment)
	if Surroundings.LIGHTS.has(light):
		out["mood"] = light
	elif placed and Surroundings.light_element(Surroundings.sanitize(environment)).is_empty():
		# (lights placed and none of them the room's: no light, only what burns or shines on the top)
		out["mood"] = "darkness"
	var words := String(rows.get("card_text", "")).strip_edges()
	if not words.is_empty():
		out["card_text"] = words
		out["hand"] = Handwriting.of(String(rows.get("hand", "")))
	var makes := makes_of(key, rows)
	if not makes.is_empty():
		out["makes"] = makes
	for k: String in ["top", "turns", "places", "sizes"]:
		if rows.get(k) is Dictionary and not (rows[k] as Dictionary).is_empty():
			out[k] = (rows[k] as Dictionary).duplicate(true)
	# each prop kept in the library that stands or plays on it, as the library has it now ([method ThingLibrary.stamp]): one
	# refined, or another of its versions used, is another look
	var as_kept := {}
	for k: Variant in (out.get("things", []) as Array):
		if String(k).begins_with(SetStock.KEPT):
			as_kept[String(k).substr(SetStock.KEPT.length())] = ThingLibrary.stamp(String(k).substr(SetStock.KEPT.length()))
	for k: Variant in makes:
		as_kept[String(makes[k]["kept"])] = ThingLibrary.stamp(String(makes[k]["kept"]))
	if not as_kept.is_empty():
		out["kept_as"] = as_kept
	return out


## The kept props that play set [param key]'s things and its top itself in a note's [param rows] (`makes`).
static func makes_of(key: String, rows: Dictionary) -> Dictionary:
	return stock(key).makes_of(rows["makes"] if rows.get("makes") is Dictionary else {}, String(row(key).get("role", "")))


# --- the room's light ([RoomDrawn]) -------------------------------------------------------------------------------------------

## The names the room's light is drawn with: where its sun or moon comes from, as set [param key] is told ([param c]).
static func _light_names(key: String, c: Dictionary) -> Dictionary:
	var from := String(row(key).get("light_from", ""))
	var span: Vector2 = c[from] if c.get(from) is Vector2 else Vector2(0.0, 360.0)
	return {"from_lo": span.x, "from_hi": span.y}


## The window number [param seed] has, that its sun or moon falls through: the one it draws whatever its light.
static func window_of(key: String, seed: int, told := {}) -> Dictionary:
	return RoomDrawn.of(String(row(key)["draws"]), seed, RoomDrawn.WINDOW, _light_names(key, told_of(key, told)))


## Environment block [param env] with number [param seed]'s own light set out as entries ([method RoomDrawn.entries]).
static func lights_of(key: String, env: Variant, seed: int, told := {}) -> Dictionary:
	return RoomDrawn.entries(env, String(row(key)["draws"]), seed, _light_names(key, told_of(key, told)))


## How pale what is worked in look [param look] is (linear): what its light is fitted to.
static func paper_lum(look: Dictionary) -> float:
	return (look["paper"] as Color).srgb_to_linear().get_luminance() if look.get("paper") is Color else PALE


## Whether look [param look] has no light of the room's: no sky, no window, no ambient - only what burns or shines on the top.
static func unlit(look: Dictionary) -> bool:
	return (look.get("light", {}) as Dictionary).is_empty()


# --- the look -----------------------------------------------------------------------------------------------------------------

## The look of set [param key]'s top number [param seed] (the header), with what was chosen for it ([param picks], [method
## picks_of]; what that leaves out is drawn) and what its definition tells it ([param told], kept in the look, so what is placed
## by it later is placed the same way). Each thing drawn has a generator of its own: choosing one never moves another.
static func of(key: String, seed: int, picks := {}, told := {}) -> Dictionary:
	var r := row(key)
	var draws := String(r["draws"])
	var cfg := told_of(key, told)
	var out := {"of": key}
	if not told.is_empty():
		out["told"] = told.duplicate(true)
	for what: String in r["flat"]:
		out.merge(Draws.of(draws, what, seed))
	for what: String in r["keyed"]:
		out[what] = Draws.of(draws, what, seed)
	if r.has("lying"):
		_lay_by(out[String(r["lying"]["what"])], r["lying"], draws, seed, work_size(key), cfg)
	var mood := String(picks.get("mood", ""))
	if not Surroundings.LIGHTS.has(mood):
		mood = RoomDrawn.mood_of(draws, seed)
	out["mood"] = mood
	var share := float((Surroundings.LIGHTS[mood] as Dictionary)["lamp"])
	if Draws.gives(draws, "lamp"):
		var lamp: Array = Draws.of(draws, "lamp", seed)
		out["lamp"] = {"at": Vector2(float(lamp[0]), float(lamp[1])), "share": share}
	out["light"] = Lights.sanitize(picks["room"] if picks.get("room") is Dictionary
		else RoomDrawn.of(draws, seed, mood, _light_names(key, cfg)))
	var things := stock(key)
	var chosen: Variant = picks.get("things")
	var lays: Variant = null
	if chosen is Array:
		lays = (chosen as Array).any(things.is_layer)
	var drawn := _drawn_top(key, seed, lays, picks["top"] if picks.get("top") is Dictionary else {})
	out["top"] = drawn["top"]
	var makes: Dictionary = picks["makes"] if picks.get("makes") is Dictionary else {}
	# a kept make playing the top: the top's outline its working surface's, which the mat and the hand keep to
	var plays: Variant = makes.get(String(r.get("role", "")))
	if plays is Dictionary and (plays as Dictionary).has("kept"):
		var surf := PropMakes.surface_for(String(r["role"]), plays)
		if not surf.is_empty():
			var rect: Rect2 = surf["rect"]
			out["kept_top"] = (plays as Dictionary).duplicate()
			out["top"] = (out["top"] as Dictionary).merged({"size": [rect.size.x * 100.0, rect.size.y * 100.0]}, true)
	for k: String in ["turns", "places", "sizes"]:
		if picks.get(k) is Dictionary:
			out[k] = (picks[k] as Dictionary).duplicate(true)
	out["layers"] = drawn["layers"]
	var on_it: Array = things.chosen(seed, mood, chosen, String(picks.get("card_text", "")), String(picks.get("hand", ""))) \
		if chosen is Array else things.burning(seed, mood) + things.drawn(seed, cfg["fills"])
	if not (chosen is Array) and share > 0.0:
		# (last: nothing else moves for it)
		on_it.append_array(things.shining(seed))
	out["things"] = things.played(on_it, makes, seed)
	return out


## Where what lies by the work rests ([param into], the look's own of it): its `rest`, the end nearest the work's middle (`nib`:
## out from the work's right edge, and along it) and how far it is turned out - on a generator of its own.
static func _lay_by(into: Dictionary, lying: Dictionary, draws: String, seed: int, size: Vector2, cfg: Dictionary) -> void:
	var r := Draws.rng_of(draws, seed, String(lying["what"]) + " rest")
	var off: Vector2 = cfg[String(lying["off"])]
	var at: Vector2 = cfg[String(lying["at"])]
	var turn: Vector2 = cfg[String(lying["turn"])]
	into["seed"] = seed
	into["rest"] = {"nib": Vector2(size.x * 0.5 + r.randf_range(off.x, off.y), r.randf_range(at.x, at.y)),
		"turn": deg_to_rad(r.randf_range(turn.x, turn.y))}


## Set [param key]'s top number [param seed] as the set dresser would write it ([Tables]), its material written out in it and what
## was set of it ([param own]) laid over what was drawn, and what lies on it under the work: a mat where [param lays] says so, or
## now and then when it is null - its look the same either way.
static func _drawn_top(key: String, seed: int, lays: Variant = null, own := {}) -> Dictionary:
	var draws := String(row(key)["draws"])
	var top: Dictionary = Draws.of(draws, "top", seed)
	var made_of: Dictionary = top["made"]
	top.erase("made")
	if made_of.has("boards"):
		top["boards"] = made_of["boards"]
	var mat: Dictionary = made_of["material"]
	top["material"] = Props.sanitize_material(mat, String(mat["color"]))
	if not own.is_empty():
		top = Described.of(_form(key), Roll.own_or_drawn(_rows_of(key, top), own), top)
	var layers: Array = []
	if Draws.gives(draws, "mat"):
		var lay: Dictionary = Draws.of(draws, "mat", seed)
		if bool(lays if lays != null else lay["lies"]):
			layers.append(lay["layer"])
	return {"top": top, "layers": layers}


static func _form(key: String) -> Dictionary:
	return Data.read("forms", String(row(key)["form"]))


## What set [param key]'s top number [param seed] can be told (its form's rows, each standing at what the number drew; what is
## never in its shot left out).
static func top_rows(key: String, seed: int) -> Dictionary:
	return _rows_of(key, _drawn_top(key, seed, false)["top"])


static func _rows_of(key: String, top: Dictionary) -> Dictionary:
	var rows := {}
	var form := _form(key)
	for k: String in form:
		if (form[k] as Dictionary).has("at"):
			rows[k] = form[k]
	return Described.over(rows, Described.values(rows, Tables.written(Tables.sanitize(top, [], {}, [])["top"])))


## The mat number [param seed] lays under the work when it has one, for its picture; {} where the set draws none.
static func mat_layer(key: String, seed: int) -> Dictionary:
	var layers: Array = _drawn_top(key, seed, true)["layers"]
	return layers[0] if not layers.is_empty() else {}


## The top of number [param seed] with what was set of it ([param own]), made safe with [param layers] on it, for its picture and
## its 3D view: standing on four legs, or a piece of it [param cut] centimeters wide and deep.
static func top_alone(key: String, seed: int, own: Dictionary, layers: Array = [], cut := Vector2.ZERO) -> Dictionary:
	var top: Dictionary = (_drawn_top(key, seed, false, own)["top"] as Dictionary).duplicate(true)
	top["base"] = "legs"
	if cut != Vector2.ZERO:
		top.merge({"base": "none", "size": [cut.x, cut.y], "thickness": minf(float(top["thickness"]), 2.0)}, true)
	return Tables.sanitize(top, layers, {}, [])


# --- what is on it ------------------------------------------------------------------------------------------------------------

## What [param look] has on it, by kind in its set's order, what lies under the work among them, then its kept props in theirs.
static func kinds(look: Dictionary) -> Array:
	var things := stock(String(look["of"]))
	var have: Array = (look.get("things", []) as Array).map(func(t: Dictionary) -> String: return String(t["kind"]))
	if not (look.get("layers", []) as Array).is_empty():
		have.append_array(things.things.keys().filter(things.is_layer))
	return things.in_order(have)


## [param look]'s key for what its set stood: its set and number, what it was told, and each thing by kind and make. It reads
## every thing's whole make: what asks of one look again and again works it out once and hands it back ([method stood_of], [method
## placed_of]).
static func stood_key(look: Dictionary, seed: int) -> String:
	var things: Array = (look.get("things", []) as Array).map(func(t: Dictionary) -> String:
		return "%s:%d" % [String(t["kind"]), hash(str(t.get("thing", {})))])
	return str([look["of"], seed, look.get("told", {}), things])


## What the top of [param look] has on it as the scene builds it, by kind: once its set has stood what stood - nothing left where
## the set is kept clear, nothing with no room - and before, what the look draws ([method kinds]). [param key] is the look's key
## where its asker holds it ([method stood_key]).
static func stood_of(look: Dictionary, seed: int, key := "") -> Array:
	var got: Variant = SetDown.kept(key if not key.is_empty() else stood_key(look, seed))
	var all := kinds(look)
	if not (got is Dictionary):
		return all
	var things := stock(String(look["of"]))
	return all.filter(func(k: String) -> bool: return (got as Dictionary).has(k) or things.is_layer(k))


## Where each thing of [param look]'s top stood once its set has, by kind: its middle and its turn about the upright (x, z,
## radians) - what a thing's place on a card starts from; {} before.
static func placed_of(look: Dictionary, seed: int, key := "") -> Dictionary:
	var got: Variant = SetDown.kept(key if not key.is_empty() else stood_key(look, seed))
	return got if got is Dictionary else {}


## Where a thing may be set on [param look]'s top by hand (x, z): the whole of it, its middle kept [constant HAND_EDGE] inside the
## edge - and never less than the stretch its layout sets things in, but on a kept prop's surface, which is all there is.
static func reach_in(look: Dictionary) -> Rect2:
	var o := Tables.top_outline(look["top"] if look.get("top") is Dictionary else Tables.DEFAULT_TOP)
	var half: Vector2 = (o["half"] as Vector2) - Vector2.ONE * HAND_EDGE
	var mid: Vector2 = (o["center"] as Vector2) - Tables.ORIGIN
	var top := Rect2(mid - half, half * 2.0)
	return top if look.has("kept_top") else top.merge(_told_in(look)["reach"])


static func _told_in(look: Dictionary) -> Dictionary:
	return told_of(String(look["of"]), look["told"] if look.get("told") is Dictionary else {})


# --- built --------------------------------------------------------------------------------------------------------------------

## As a set generator (the header): [param inputs] `{look, seed, face}` dressed ([method dress]), told [param told] over what its
## look was drawn with (`clear`: half the stretch round the work's middle where nothing is laid, though what a hand placed stands
## wherever it was put), and the pad worked on where `pad` names its role and make (`{role, choice}`), stood by its page at the
## middle ([method Pad.place]): `{root, things: [{key, role, made, settle}], ground, floor, fixtures, work}`.
static func generate(inputs: Dictionary, told: Dictionary) -> Dictionary:
	var look: Dictionary = inputs["look"]
	var key := String(look["of"])
	var seed := int(inputs.get("seed", 1))
	var cfg := told_of(key, (look["told"] as Dictionary).merged(told, true) if look.get("told") is Dictionary else told)
	var dressed := dress(look, seed, float(inputs.get("face", under(key))), cfg)
	var things: Array = dressed["things"]
	var at := {}
	for t: Dictionary in things:
		at[String(t["key"])] = ((t["made"] as Dictionary)["node"] as Node3D).get_meta("at")
	SetDown.keep(stood_key(look, seed), at)
	var pad: Variant = inputs.get("pad")
	if pad is Dictionary and PropMakes.ROLES.has(String((pad as Dictionary).get("role", ""))):
		var role := String(pad["role"])
		var choice: Variant = (pad as Dictionary).get("choice", {})
		var b := PropMakes.made(role, choice if PropMakes.valid(choice) else {}, hash([seed, "pad"]))
		if not b.is_empty():
			b = Pad.place(b, Data.read("pads", String(row(key)["work"])))
			(dressed["node"] as Node3D).add_child(b["node"])
			things.append({"key": role, "role": role, "made": b})
	for t: Dictionary in things:
		if SetDown.held(look, String(t["key"])) != null:
			t["settle"] = true
	return {"root": dressed["node"], "things": things, "ground": dressed["ground"], "floor": dressed["floor"],
		"fixtures": dressed["fixtures"], "work": {"onto": work(key), "lum": paper_lum(look),
			"leads": bool((Surroundings.LIGHTS[String(look["mood"])] as Dictionary)["leads"])}}


## Thing [param name] of a top standing from inputs [param was] ([method generate]), its [param node] rested at [param rested],
## shown as a hand has it in inputs [param now] before the top is stood again: where its look's `places`, `turns` and `sizes` put
## it ([SetDown]). [param rested] itself where they say nothing of it, or let go of it: the packer says where it goes then.
static func moved_thing(name: String, node: Node3D, rested: Transform3D, was: Dictionary, now: Dictionary) -> Transform3D:
	var a: Dictionary = was["look"]
	var b: Dictionary = now["look"]
	if String(a["of"]) != String(b["of"]) or int(was.get("seed", 1)) != int(now.get("seed", 1)) or not node.has_meta("at"):
		return rested
	var stood: Vector3 = node.get_meta("at")       # its middle (x, z) and its turn, as it was set down
	var at := Vector2(stood.x, stood.y)
	var to := at
	if not bool(stock(String(b["of"])).row_of(name).get("aims", false)):
		var p: Variant = SetDown.held(b, name)
		if p is Vector2:
			var reach := reach_in(b)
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
## ground, floor, fixtures}` - `things` each `{key, role, made}` as placed, `ground` its top, `floor` how high the floor under it
## is ([Resting]), `fixtures` the kept make playing the top, its [PropRig] by its role. [param cfg] is what it is told ([method
## told_of]); none, what its look was drawn with.
static func dress(look: Dictionary, seed: int, face: float, cfg := {}) -> Dictionary:
	var key := String(look["of"])
	var c := cfg if not cfg.is_empty() else _told_in(look)
	var root := Node3D.new()
	root.name = "Desk"
	var top: Dictionary = (look["top"] as Dictionary).duplicate()
	top["base"] = "none"
	var spec := Tables.sanitize(top, look["layers"], {}, [])
	var furniture: Node3D = Tables.build(spec, seed)["node"]
	furniture.position = Vector3(-Tables.ORIGIN.x, face, -Tables.ORIGIN.y)
	root.add_child(furniture)
	var surface := Geo.moved(Tables.edge_points(Tables.top_outline(spec["top"]), GROUND_RAYS), -Tables.ORIGIN)
	var fixtures := {}
	if look.get("kept_top") is Dictionary:
		var role := String(row(key)["role"])
		var b := PropMakes.made(role, look["kept_top"], hash([seed, role]))
		var on := stand_under(b, look["top"], face, root, furniture)
		if on.has_area():
			fixtures[role] = PropRig.new(b)
			c = kept_to(c, on)
			surface = Geo.of_rect(on)
	var things: Array = []
	for t in _set_down(look, seed, face, _mat_rect(spec), c):
		root.add_child(t.made["node"])
		things.append({"key": t.kind, "role": t.kind, "made": t.made})
	return {"node": root, "things": things, "ground": [{"name": "the desk", "y": face, "outline": surface,
		"thick": float((spec["top"] as Dictionary)["thickness"]) * 0.01}], "floor": face - Tables.HIGH, "fixtures": fixtures}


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
	var mid: Vector2 = (Tables.top_outline(top)["center"] as Vector2) - Tables.ORIGIN
	var node: Node3D = b["node"]
	node.name = "KeptTop"
	node.position += Vector3(mid.x - rect.get_center().x, face - float(surf["y"]), mid.y - rect.get_center().y)
	root.add_child(node)
	var drawn := furniture.get_node_or_null("Top")
	if drawn != null:
		drawn.free()
	return Rect2(mid - rect.size * 0.5, rect.size)


## [param c] ([method told_of]) with every stretch things are set in (a rect) kept to [param surface] where they meet: past a kept
## prop's edge nothing stands. One it misses is left as it is.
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
static func _set_down(look: Dictionary, seed: int, face: float, mat: Rect2, c: Dictionary) -> Array[SetDown.Thing]:
	var key := String(look["of"])
	var draws := String(row(key)["draws"])
	var of_set := stock(key)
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
	if row(key).has("lying"):
		for k in maxi(1, int(look.get(String(row(key)["lying"]["many"]), 1))):
			var lies := lying(look, face, k, c)
			var over := float(row(key)["lying"]["round"])
			way.append(SetDown.bar(_flat(lies["nib"]), _flat(lies["top"]), over, over + float(c["pack_gap"]) * 0.5))
	var first_right := Draws.rng_of(draws, seed, "candle side").randf() < 0.5
	var out: Array[SetDown.Thing] = []
	for t in SetDown.lay(Layout.recipe(String(c["layout"]))["pack"], names(key, c), things, look, reach_in(look), way,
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
		SetDown.put(t, face + (ON_LAYER if mat.has_point(t.at) else 0.0))
		if aims:
			SetFlames.aim(t.made, Vector3(0.0, face, 0.0), work(key), paper_lum(look))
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
	var ruled := Pad.page(String(row(key)["work"]))
	var hand := String(w["hand"])
	var font := PageHands.far(hand)
	var tall := FaceWords.capital(font) * Handwriting.size_px(hand) / float(FaceWords.PX) * ruled.m.y / ruled.px.y * 100.0
	var size: Vector3 = (t.made["size"] as AABB).size
	var tilt := float(writes["tilt"])
	var ink: Color = look["ink"] if look.get("ink") is Color else Color(0.1, 0.1, 0.12)
	var on := FaceWords.over(t.made["size"], {"text": w["text"], "page": true, "tall": tall,
		"fill": 1.0 - float(writes["margin"]) * 2.0 / minf(size.x, size.z),
		"leading": ruled.rule / font.get_height(int(Handwriting.size_px(hand))), "ink": "#" + ink.to_html(false)},
		roundf(-t.turn / (PI * 0.5)) * PI * 0.5
			+ Draws.rng_of(String(row(key)["draws"]), seed, "card writing").randf_range(-tilt, tilt))
	on.name = "writing"
	on.hand_font(font)
	return on


## Where a lamp of look [param look] stands: back from where its light hangs (the look's `lamp` `at`) by as far as its make [param
## reaches] its head out over the work, so its light falls from there.
static func lamp_stand(look: Dictionary, reaches: float) -> Vector2:
	var at: Vector2 = (look.get("lamp", {}) as Dictionary).get("at", Vector2(-0.5, -0.2))
	return at + at.normalized() * reaches if at.length() > 1e-3 else Vector2(-reaches, 0.0)


## Where what lies by the work rests when nobody holds it (a pen, before it is picked up): beside the work's right edge, its top
## toward whoever works there and turned a little out, on the top or on the mat there - `{nib, top}`, the ends of its axis on the
## surface under it (its own radius is its owner's). One after the first ([param k]) lies further out, a little along and turned.
static func lying(look: Dictionary, face: float, k := 0, cfg := {}) -> Dictionary:
	var by: Dictionary = row(String(look["of"]))["lying"]
	var own: Dictionary = look[String(by["what"])]
	var rest: Dictionary = own["rest"]
	var nib: Vector2 = rest["nib"]
	var turn := float(rest["turn"])
	if k > 0:
		var c := cfg if not cfg.is_empty() else _told_in(look)
		var shift := float(c[String(by["shift"])])
		var sway := float(c[String(by["sway"])])
		var r := Draws.rng_of(String(row(String(look["of"]))["draws"]), int(own["seed"]), "%s %d" % [by["what"], k])
		nib += Vector2(float(c[String(by["apart"])]) * float(k), r.randf_range(-shift, shift))
		turn += deg_to_rad(r.randf_range(-sway, sway))
	var top := nib + Vector2(sin(turn), cos(turn)) * float(by["long"])
	var mat := _mat_rect(Tables.sanitize(look["top"], look["layers"], {}, []))
	var y := face + (ON_LAYER if mat.has_point((nib + top) * 0.5) else 0.0)
	return {"nib": Vector3(nib.x, y, nib.y), "top": Vector3(top.x, y, top.y)}


## Where what lies on the top under the work is (x, z), or an empty rect: nothing.
static func _mat_rect(spec: Dictionary) -> Rect2:
	for l: Dictionary in spec.get("layers", []):
		var at: Array = l["at"] if l.get("at") is Array else [0.0, 0.0]
		var c := Vector2(float(at[0]), float(at[1])) * 0.01
		var half := Vector2(float(l["size"][0]), float(l["size"][1])) * 0.005
		return Rect2(c - half, half * 2.0)
	return Rect2()

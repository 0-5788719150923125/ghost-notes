extends RoleProps
class_name TopProps

## TopProps - a dressed top on the Props card ([PropsCard]): the top itself ([method DressedTop.top_rows]: its properties set here
## or rolled, kept in the rows' `top`, [method TopRows.set_spec]), then an entry for each thing the scene builds on it ([method
## TopRows.standing] - a mat among them - never a list worked out apart from it), pictured as it is there ([method
## DressedTop.of]), its × taking it off, its entry opened to turn, place and size it by hand. A thing placed stands where it was
## put, Across and Depth each set and unset on its own; a library prop the set leaves off (no room, or under what is worked) keeps
## its entry, which says so. ITS OWN ENTRY HOLDS ITS CODE ([method TopRows.code]: its number and everything set here, reversible)
## and Roll, which draws again only what nothing set; "+ Add a prop" opens the Dex on the things not on it, each pictured as its
## role's own prop ([method SetStock.spec_of]), and on every prop kept in the library ([constant SetStock.KEPT]: it stands there
## as itself, placed by the packer like any thing), Use setting it out; "New prop…" there has an agent design one from a few words
## ([DexWindow], [method LibraryVersions.design]), kept in the library and set out. What is on it is the rows' own ([method
## TopRows.set_thing]): until one changes, its number chooses what is on it, and the first change keeps it.
##
## Each thing is a role ([PropMakes]), and so may the top be (its set's `role`): Choose… opens the Dex on every prop that may play
## it ([MakeShelf]) - a kept one needs a `top` to work on ([method PropMakes.surface_of]). A thing opened in 3D is refined into
## versions: kept in the library on its first refine, and played here by the version used ([method refined], [method
## TopRows.set_make]) - its own puts the role's own prop back. A pile is pictured as it lies here ([method SetStock.stacked]);
## opened in 3D, kept or refined, it is the make its things are. What it is called is its set's `said` ([constant Sets.SAID]).
##
## Test: tests/world/top_rows_check.gd (a kitchen counter), tests/legacy/bespoke/desk_props_check.gd.

## The top itself's row.
const ITSELF := "part:top"
## What each thing on it can be told on its entry: its turn about the upright, kept on the thing's `placed` facet ([method
## TopRows.set_turn]); unset, its number lays it.
const TURN := {"turn": {"label": "Turn", "type": "degrees", "max": 355.0, "step": 5.0, "default": 0.0,
	"blurb": "How it is turned about the upright, in degrees: 0 its front toward the writer. Unset, it lies as its number lays it."}}
## ...and where it lies and how large it is, kept there too ([method TopRows.set_thing_place], [method TopRows.set_thing_size]);
## unset, its packer places it and it is its own size. Their ranges are its ([method _thing_fields]).
const PLACE := {
	"x": {"label": "Across", "type": "number", "step": 0.005, "default": 0.0,
		"blurb": "Where its middle lies across it, in meters from the middle: - left, + right. Set, it stays there and the rest pack round it."},
	"z": {"label": "Depth", "type": "number", "step": 0.005, "default": 0.0,
		"blurb": "Where its middle lies from the middle, in meters: - away from the writer, + toward them."},
	"size": {"label": "Size", "type": "number", "step": 0.05, "default": 1.0, "blurb": "How large it is, times its own size."}}
## What the entry of a thing placed by hand, or of a library prop set out, says while the set leaves it off it.
const AWAY := "Not standing now: it found no room, or would lie under what is worked. Set its place to bring it back."
## Its code on it's own entry ([method TopRows.code]).
const CODE := {"code": {"label": "Code", "type": "text",
	"blurb": "All of this as one code: its number and everything set here - what is on it, each thing's turn, place, size and make, and the top itself. It changes with every change; paste one to bring it back."}}

## The rows it shows, and what its set calls it.
var held: TopRows
var said := {}


func _init(rows: TopRows) -> void:
	held = rows
	said = DressedTop.said(rows.top)
	own_button = [String(said["own"]), String(said["own_tip"])]
	library.seen_root = rows.seen_root


func groups() -> Array:
	return [{"key": "top", "label": said["name"], "tip": said["group_tip"]},
		{"key": "things", "label": said["things"], "tip": said["things_tip"]}]


func rows() -> Array:
	var out: Array = [_top_row()]
	var on := held.standing()
	# A LIBRARY PROP SET OUT KEEPS ITS ENTRY WHERE THE SET LEFT IT OFF (under the open book, its `clear`, or with no room), as
	# would a thing placed by hand: it is placed from here
	var away := {}
	var placed := held.thing_places()
	for k: Variant in held.things_on():
		if (placed.has(k) or _kept(String(k))) and not (k in on):
			on.append(k)
			away[String(k)] = true
	var makes := held.kept_makes()
	var now := held.placed_now()
	var reach := held.reach()
	for k: Variant in held.stock().things:
		if not String(k) in on:
			continue
		var row: Dictionary = held.stock().things[k]
		if held.stock().is_layer(String(k)):
			out.append(_mat_row(String(k)))
			continue
		var p := prop_of(String(k))
		var shown := _shown(String(k), p)
		var h := String(shown[0])
		var line := library.pictures.size_of(h)
		if bool(row.get("lit", false)):
			line = "it burns" if line.is_empty() else line + " - it burns"
		if away.has(String(k)):
			line = AWAY
		# (a thing a role plays is the episode's own, locked to keep it: [EpisodeOwn])
		var own := held.parts() if PropMakes.ROLES.has(k) and held.parts().keeps_own() else null
		if own != null and own.to_replace(String(k)):
			line = ("%s - " % line if not line.is_empty() else "") \
				+ "unlocked from episode #%s: Generate designs another" % own.carried_from()
		var verbs: Array = []
		if PropMakes.ROLES.has(k):
			verbs.append({"key": "choose", "label": "Choose…", "opens": true,
				"tip": String(said["choose"])})
		if makes.has(k):
			verbs.append({"key": "own", "label": own_button[0], "tip": own_button[1]})
		out.append({"key": String(k), "name": String(p.get("name", SetThings.thing_name(String(row["label"])))), "line": line,
			"tip": String(row["blurb"]), "fields": _thing_fields(String(k), now, reach), "values": _thing_values(String(k)),
			"group": "things", "picture": library.pictures.of(h, shown[1], shown[2]) if not h.is_empty() else null,
				"verbs": verbs,
			"remove_tip": "Take it off %s. \"+ Add a prop\" sets it out again." % said["it"]})
		if own != null:
			out[-1]["locked"] = own.locked(String(k))
			out[-1]["lock_tip"] = PropSection.lock_tip(own.locked(String(k)), own.to_replace(String(k)), "designs another")
	for k: Variant in on:
		var key := String(k)
		if not _kept(key):
			continue
		var p := library.prop_of(key)
		var h := String(p.get("hash", ""))
		out.append({"key": key, "name": String(p.get("name", key.substr(SetStock.KEPT.length()))),
			"line": AWAY if away.has(key) else (library.pictures.size_of(h) if not p.is_empty() else "no longer in your library"),
			"tip": "A prop from your library, standing on %s as it was kept. Open its picture to turn it in 3D and refine it."
				% said["it"],
			"fields": _thing_fields(key, now, reach), "values": _thing_values(key), "group": "things",
			"picture": library.pictures.of(h, p["thing"], p["materials"]) if not p.is_empty() else null, "verbs": [],
			"remove_tip": "Take it off %s. It stays in your library." % said["it"]})
	return out


func remove(key: String) -> String:
	if key == ITSELF:
		return String(said["stays"])
	if held.stock().row_of(key).is_empty():
		return "there is no such thing to set out here"
	held.set_thing(key, false)
	return ""



## Its things not on it, each as its number draws it, then every prop kept in the library, one on it
## saying so.
func offers() -> Array:
	var out: Array = []
	var on := held.standing()
	for k: Variant in held.stock().things:
		if String(k) in on:
			continue
		var p := prop_of(String(k))
		var h := String(_shown(String(k), p)[0])
		out.append({"key": String(k),
			"name": String(p.get("name",
				SetThings.thing_name(String((held.stock().things[k] as Dictionary)["label"])))),
			"line": library.pictures.size_of(h), "shelf": "things",
				"tip": String((held.stock().things[k] as Dictionary)["blurb"]),
			"picture": library.pictures.image(h) if not h.is_empty() else null})
	# ...and the whole library, a prop already on it saying so
	var set_out := held.things_on()
	for offer: Dictionary in library.offers():
		if String(offer["shelf"]) != "kept":
			continue
		offer = offer.duplicate()
		offer.erase("verbs")
		offer.erase("named")
		if String(offer["key"]) in set_out:
			offer["line"] = "Set out already. " + String(offer.get("line", ""))
		out.append(offer)
	return out


## Whether [param key] is a prop kept in the library standing on a top as itself ([constant SetStock.KEPT]).
func _kept(key: String) -> bool:
	return bool(held.stock().row_of(key).get("kept", false))


func adds() -> Dictionary:
	return {"label": "+ Add a prop", "verb": "Use", "tip": "Set it out on %s, placed by its number." % said["it"]}


func add(key: String) -> String:
	if held.stock().row_of(key).is_empty():
		return "there is no such thing to set out here"
	if _kept(key) and library.prop_of(key).is_empty():
		return "that prop is gone from your library"
	if _kept(key) and key in held.things_on():
		return "it is there already"
	held.set_thing(key, true)
	return ""


func designs() -> Dictionary:
	return {"label": "New prop…",
		"tip": "Describe a prop: an agent designs it, it is kept in your library and set out on %s." % said["it"],
		"hint": "What it is, what it is made of, how large."}


## A prop designed from [param words] ([method RoleDesign.design], a thing of a person's own words), kept in the library and set
## out on it beside what is on it.
func design(words: String, pick: Dictionary, told: Callable) -> String:
	var key := _design_key()
	if RoleDesign.running.has(key):
		return "one is being designed already"
	var others: Array = []
	for k: Variant in held.standing():
		var row := held.stock().row_of(String(k))
		if not row.is_empty() and not bool(row.get("kept", false)):
			others.append({"name": String(row["label"]), "line": String(row["blurb"])})
	var box := {}
	var run := func() -> void:
		box["got"] = await RoleDesign.design(key, words.strip_edges(), String(said["scene"]), pick, others, {},
			RoleDesign.thing_row(words, String(said["thing"]), said["tall"]))
	run.call()
	while not box.has("got"):
		if told.is_valid() and RoleDesign.running.has(key):
			told.call(String((RoleDesign.running[key] as Dictionary).get("line", "")))
		await PropStudio.tree().process_frame
	var got: Dictionary = box["got"]
	if not got.has("name"):
		return String(got.get("error", "it could not be designed"))
	var name := String(got["name"])
	library.refresh()
	return add(SetStock.KEPT + name)


func stop_design() -> void:
	RoleDesign.stop(_design_key())


## The key this top's design runs under ([member RoleDesign.running]).
func _design_key() -> String:
	return "top thing %d" % get_instance_id()


func lock_of(key: String) -> Dictionary:
	var own := held.parts() if PropMakes.ROLES.has(key) and held.parts().keeps_own() else null
	if own == null:
		return {}
	return {"locked": own.locked(key), "lock_tip": PropSection.lock_tip(own.locked(key), own.to_replace(key), "designs another")}


func set_locked(key: String, on: bool) -> String:
	if not held.stock().things.has(key) or not PropMakes.ROLES.has(key):
		return "nothing here takes that"
	return held.parts().set_locked(key, on)


func set_on(key: String, on: bool) -> String:
	if held.stock().row_of(key).is_empty():
		return "there is no such thing to set out here"
	held.set_thing(key, on)
	return ""


func act(key: String, verb: String) -> String:
	if key == ITSELF:
		match verb:
			"roll":
				held.roll()
				return ""
			"own":
				held.set_spec({})
				held.set_make(held.role, {})
				return ""
		return "nothing here does that"
	if not held.stock().things.has(key):
		return "there is no such thing to set out here"
	if verb == "own":
		held.set_make(key, {})
		return ""
	return "nothing here does that"


func choices(key: String) -> PropSection:
	if key == ITSELF and held.role.is_empty():
		return null
	if key == ITSELF:
		var shelf := MakeShelf.of(held.role, held.top_seed(), library, held,
			func() -> Dictionary: return held.kept_makes().get(held.role, {}) as Dictionary)
		# (a top of a person's words may be designed: the designer told where it stands)
		if shelf != null:
			shelf.show = String(said["scene_top"])
			shelf.own_made = _top_built()
		return shelf
	if not held.stock().things.has(key) or not PropMakes.ROLES.has(key):
		return null
	return MakeShelf.of(key, 0, library, held, func() -> Dictionary: return held.kept_makes().get(key, {}) as Dictionary)


func prop_of(key: String) -> Dictionary:
	if _kept(key):
		return library.prop_of(key)
	if key == ITSELF:
		return _top_kept()
	if not held.stock().things.has(key):
		return {}
	var kept := String((held.kept_makes().get(key, {}) as Dictionary).get("kept", ""))
	if not kept.is_empty():
		var e := ThingLibrary.read(kept)
		# (one that cannot play the role - a book's needs - is not what the top lays: its own is)
		if not e.is_empty() and (not PropMakes.ROLES.has(key) or PropMakes.fits(key, e["thing"])):
			return {"name": kept, "thing": e["thing"], "materials": e["materials"], "hash": String(e["hash"])}
	var sp := _own(key)
	if (sp[1] as Dictionary).is_empty():
		return {}
	return {"name": SetThings.thing_name(String((held.stock().things[key] as Dictionary)["label"])),
		"thing": sp[1],
		"materials": sp[2],
		"hash": String(sp[0])}


## The props of rows or offers [param keys] as they are pictured ([method _shown]).
func pictured(keys: Array) -> Array:
	var out: Array = []
	for k: Variant in keys:
		var shown := _shown(String(k), prop_of(String(k)))
		if not String(shown[0]).is_empty():
			out.append(shown)
	return out


func picture(key: String) -> Variant:
	var h := String(_shown(key, prop_of(key))[0])
	return library.pictures.image(h) if not h.is_empty() else null


## Thing [param key]'s prop [param p] ([method prop_of]) as it is pictured, `[hash, thing, materials]`: a stack's make laid closed
## as this top lays it ([method SetStock.stacked]), worked out once; any other as it is.
func _shown(key: String, p: Dictionary) -> Array:
	if p.is_empty():
		return ["", {}, {}]
	if not (held.stock().things.get(key, {}) as Dictionary).has("stack"):
		return [String(p["hash"]), p["thing"], p["materials"]]
	var kept := String(p["name"]) == String((held.kept_makes().get(key, {}) as Dictionary).get("kept", ""))
	var seed := held.top_seed()
	return made_once("shown|%s|%s|%d|%s" % [key, String(p["hash"]), seed, kept], func() -> Array:
		var st := held.stock().stacked(key, p["thing"], p["materials"], seed, kept)
		return PropMakes.written({"thing": (st["things"] as Array)[0], "materials": st["materials"]}))


func model_of(key: String) -> Dictionary:
	if held.stock().is_layer(key):
		var mat := _mat_spec(DressedTop.mat_layer(held.top, held.top_seed()))
		return PropStudio.model_made(await Tables.alone_away(mat, 1)) if not mat.is_empty() else {}
	if key == ITSELF and _top_kept().is_empty():
		var made: Dictionary = await (_top_built()["maker"] as Callable).call()
		return PropStudio.model_made(made)
	return await super(key)


## The top mat [param layer] lying on a piece of the top a little larger than it, for its picture and its 3D view ([method
## DressedTop.top_alone]); {} where the top has none.
func _mat_spec(layer: Dictionary) -> Dictionary:
	if layer.is_empty():
		return {}
	return DressedTop.top_alone(held.top, held.top_seed(), held.own_spec(),
		[layer.merged({"at": [0.0, 0.0], "turn": 0.0}, true)],
		Vector2(float(layer["size"][0]), float(layer["size"][1])) + Vector2(8.0, 8.0))


## The top mat as its row: no prop of a role but a layer of its top, pictured as it lies on a piece of the top ([method
## _mat_spec]), its × taking it off.
func _mat_row(key: String) -> Dictionary:
	var row: Dictionary = held.stock().things[key]
	var layer := DressedTop.mat_layer(held.top, held.top_seed())
	var mat := _mat_spec(layer)
	var size := "" if layer.is_empty() else "%d x %d cm" % [roundi(float(layer["size"][0])), roundi(float(layer["size"][1]))]
	return {"key": key, "name": SetThings.thing_name(String(row["label"])), "line": size, "tip": String(row["blurb"]),
		"group": "things", "picture": null if layer.is_empty() else library.pictures.of_made(Tables.alone_hash(mat, 1),
			func() -> Dictionary: return await Tables.alone_away(mat, 1)),
		"verbs": [], "remove_tip": "Take it off %s. \"+ Add a prop\" sets it out again." % said["it"]}


## A property of the top itself set ([method DressedTop.top_rows]; null: back to its own for it), kept in the rows' `top`.
func set_field(key: String, field: String, value: Variant) -> String:
	if field == "turn" and not held.stock().row_of(key).is_empty() and not held.stock().is_layer(key):
		held.set_turn(key, value)
		return ""
	if _thing_fields(key, {}, Rect2()).has(field):
		if field == "size":
			held.set_thing_size(key, value)
		else:
			# (each way its own: one unset goes back where the thing was held, the other kept)
			held.set_thing_axis(key, 0 if field == "x" else 1, value)
		return ""
	if key == ITSELF and field == "code":
		return "" if value == null or String(value).strip_edges().is_empty() or String(value).strip_edges() == held.code() \
			else held.set_code(String(value))
	if key != ITSELF or not DressedTop.top_rows(held.top, held.top_seed()).has(field):
		return "nothing here is tuned"
	var spec := held.own_spec()
	if value == null:
		spec.erase(field)
	else:
		spec[field] = value
	held.set_spec(spec)
	return ""


## What a person tunes on thing [param key]'s entry: its turn, and - a thing the packer places (never the lamp, which stands
## where its light hangs, nor the mat) - where it lies and how large, each unset field saying what it is now ([param now]:
## where each thing stands, [method TopRows.placed_now]; [param reach]: where a hand may set one, [method TopRows.reach]).
func _thing_fields(key: String, now: Dictionary, reach: Rect2) -> Dictionary:
	var row := held.stock().row_of(key)
	if row.is_empty() or bool(row.get("layer", false)):
		return {}
	if bool(row.get("aims", false)):
		return TURN
	var out: Dictionary = TURN.merged(PLACE.duplicate(true))
	var at: Vector2 = now.get(key, Vector2.ZERO)
	(out["x"] as Dictionary).merge({"min": snappedf(reach.position.x, 0.005), "max": snappedf(reach.end.x, 0.005),
		"default": snappedf(at.x, 0.005)},
		true)
	(out["z"] as Dictionary).merge({"min": snappedf(reach.position.y, 0.005), "max": snappedf(reach.end.y, 0.005),
		"default": snappedf(at.y, 0.005)},
		true)
	(out["size"] as Dictionary).merge({"min": SetDown.SIZED.x, "max": SetDown.SIZED.y}, true)
	return out


## What the note set of thing [param key]: its turn, its place (`x`, `z`: each where a hand moved it, [method
## TopRows.placed_by_hand]) and its size, each where set.
func _thing_values(key: String) -> Dictionary:
	var out := {}
	var turns := held.thing_turns()
	if turns.has(key):
		out["turn"] = turns[key]
	var place: Variant = held.thing_places().get(key)
	var hand := held.placed_by_hand(key)
	if hand.x == 1:
		out["x"] = float(place[0])
	if hand.y == 1:
		out["z"] = float(place[1])
	var sizes := held.thing_sizes()
	if sizes.has(key):
		out["size"] = sizes[key]
	return out


## The top itself as its row: its top pictured as it is built alone ([method DressedTop.top_alone]), its code ([method
## TopRows.code]: all of it, reversible), its properties ([method DressedTop.top_rows], those that apply to it) each what
## its number drew until set, Roll (another number: everything nothing set drawn again) and the way back to its own.
func _top_row() -> Dictionary:
	var spec := held.own_spec()
	var rows := DressedTop.top_rows(held.top, held.top_seed())
	var built := _top_built()
	var kept := _top_kept()
	var verbs: Array = [{"key": "roll", "label": "Roll", "tip": said["roll"]}]
	if not held.role.is_empty():
		verbs.append({"key": "choose", "label": "Choose…", "opens": true, "tip": said["choose_top"]})
	if not spec.is_empty() or not kept.is_empty():
		verbs.append({"key": "own", "label": own_button[0], "tip": "Back to what its number draws, every property and all."})
	var set := spec.duplicate()
	set.erase("seed")
	set["code"] = held.code()
	if not kept.is_empty():
		# (a kept one is its make: its top is what it was made, and only its code is set here)
		return {"key": ITSELF, "name": said["name"], "line": String(kept["name"]), "group": "top",
			"tip": String(said["kept_tip"]),
			"picture": library.pictures.of(String(kept["hash"]), kept["thing"], kept["materials"]), "verbs": verbs,
			"values": {"code": set["code"]}, "fields": CODE.duplicate(true),
				"remove_off": said["stays_tip"]}
	return {"key": ITSELF, "name": said["name"], "line": built["line"], "group": "top",
		"tip": String(said["tip"]),
		"picture": library.pictures.of_made(String(built["hash"]), built["maker"]),
		"verbs": verbs, "values": set,
		"fields": CODE.merged(Roll.shown_for(Described.applying(rows, Roll.own_or_drawn(rows, spec)), spec)),
		"remove_off": said["stays_tip"]}


## Its own as it is built alone, for its picture and its 3D view ([member MakeShelf.own_made]'s shape): its top as the
## note set it over what its number drew.
func _top_built() -> Dictionary:
	var top := DressedTop.top_alone(held.top, held.top_seed(), held.own_spec())
	return {"hash": Tables.alone_hash(top, 1), "line": Tables.summary(top),
		"maker": func() -> Dictionary: return await Tables.alone_away(top, 1)}


## The prop kept in the library playing the top ([constant held.role]) as [method prop_of] answers one, {} for its
## own (or one that cannot play it: it has no `top`).
func _top_kept() -> Dictionary:
	var name := "" if held.role.is_empty() else String((held.kept_makes().get(held.role, {}) as Dictionary).get("kept", ""))
	if name.is_empty():
		return {}
	# (asked at every refresh of the rows: the entry as held, read only where it is not)
	var e := ThingLibrary.held(name)
	if e.is_empty():
		e = ThingLibrary.read(name)
	if e.is_empty() or not PropMakes.fits(held.role, e["thing"]):
		return {}
	return {"name": name, "thing": e["thing"], "materials": e["materials"], "hash": String(e["hash"])}


## What on it throws light: each thing on it that burns or shines, by its role - what its row says ([member
## SetStock.things] `lit`, `shines`) and what the prop playing it throws ([method Props.lights_of]) - only what stands there - and
## the prop playing the top itself, where one does ([EnvironmentPart] shines each at its share).
func lit() -> Array:
	var out: Array = []
	for k: Variant in held.things_on():
		var key := String(k)
		var row: Dictionary = held.stock().things.get(key, {})
		var thing: Dictionary = prop_of(key).get("thing", {})
		var throws := Props.lights_of(thing)
		var burns := bool(row.get("lit", false)) or bool(throws.get("burns", false))
		if burns or bool(row.get("shines", false)) or not throws.is_empty():
			out.append({"key": key, "row": key, "burns": burns, "name": key.substr(SetStock.KEPT.length()) if _kept(key)
				else SetThings.thing_name(String(row["label"]))})
	var top := Props.lights_of(_top_kept().get("thing", {}))
	if not top.is_empty():
		out.append({"key": held.role, "row": ITSELF, "burns": top["burns"], "name": said["name"]})
	return out


## A thing refined is played on it by the prop kept from it, whichever of its versions is used ([method
## PropMakes.choose_kept]: a top thing's role works no face, so any make plays it).
func refined(key: String, name: String) -> String:
	var role := held.role if key == ITSELF else key
	if not held.stock().things.has(key) and key != ITSELF:
		return ""
	var r := PropMakes.choose_kept(role, name, held.kept_makes().get(role, {}))
	if bool(r["changed"]):
		held.set_make(role, r["choice"])
	return String(r["why"])


## Thing [param kind] as its own: its role's prop as written ([method PropMakes.spec]) - plain data its picture, its 3D
## view and the library take, never the thing as the top built it (made safe once, it is not made safe again): `[hash, thing,
## materials]`, worked out once.
func _own(kind: String) -> Array:
	return made_once(kind, func() -> Array: return PropMakes.written(PropMakes.spec(kind, {}, held.top_seed())))

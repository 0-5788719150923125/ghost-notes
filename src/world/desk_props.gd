extends PropSection
class_name DeskProps

## DeskProps - a desk on the Props card ([PropsCard]): the desk itself ([DeskMake], the Dispatch desk's too: its top's
## properties set here or rolled, kept in the rows' `top`, [method DeskRows.set_desk]), then an entry for each thing the scene
## builds on it ([method DeskRows.on_desk] - the mat among them - never a list worked out apart from it), pictured as it is on
## this desk ([method DeskLook.of]), its × taking it off, its entry opened to turn, place and size it by hand.
## A thing placed stands where it was put, Across and Depth each set and unset on its own; a library prop the set leaves off
## (no room, or under the open book) keeps its entry, which says so. THE DESK'S OWN
## ENTRY HOLDS ITS CODE ([method DeskRows.code]: the desk's number and everything set here, reversible) and Roll, which draws
## again only what nothing set; "+ Add a prop" opens the Dex on the desk's things
## not on it, each pictured as its role's own prop ([method DeskLook.spec_of]), and on every prop kept in the library ([constant
## DeskLook.KEPT]: it stands on the desk as itself, placed by the desk's packer like any thing), Use setting it out; "New prop…"
## there has an agent design one from a few words ([DexWindow], [method LibraryVersions.design]), kept in the library and set
## out. What is on it is the rows' own
## ([method DeskRows.set_thing]): until one changes, the desk's number chooses what is on it, and the first change keeps it.
## Handed to the panel by the format the rows are on ([LetterRows], [EpisodeDeskRows]).
##
## Each thing is a role ([PropMakes]), and so is the desk: Choose… opens the Dex on every prop that may play it ([MakeShelf]) - a
## kept desk needs a `top` to work on ([DeskMake]). A thing opened in 3D is
## refined into versions (next/library.md): kept in the library on its first refine, and played on the desk by the version
## used ([method refined], [method DeskRows.set_make]) - Desk's own puts the role's own prop back. The books are pictured as they
## lie on this desk, closed in their stack ([method DeskLook.stacked]); opened in 3D, kept or refined, they are their book's make,
## the one an open book plays too ([BookMake]).

const GROUPS := [{"key": "the_desk", "label": "The desk",
	"tip": "The desk everything stands on. Open it to change what its top is made of, its color, its boards and edge, a pattern inlaid in it; Roll draws another."},
	{"key": "desk", "label": "On the desk",
	"tip": "What is on this desk. Until one is taken off or added the desk's number chooses them; the first change keeps them. Open one's picture to turn it in 3D and refine it."}]
const SHELVES := [{"key": "desk_things", "label": "A desk's things",
	"tip": "What a desk can hold and this one does not, each as the desk's number draws it."},
	{"key": "kept", "label": "Your library", "tip": "Every prop kept in your library: Use stands it on this desk as it is."}]

## The desk itself's row ([DeskMake]).
const DESK := "part:desk"
## What each thing on the desk can be told on its entry: its turn about the upright, kept in the rows' `turns` ([method
## DeskRows.set_turn]); unset, the desk's number lays it.
const TURN := {"turn": {"label": "Turn", "type": "float", "min": 0.0, "max": 355.0, "step": 5.0, "default": 0.0,
	"blurb": "How it is turned about the upright, in degrees: 0 its front toward the writer. Unset, it lies as the desk's number lays it."}}
## ...and where it lies and how large it is, kept in the rows' `places` and `sizes` ([method DeskRows.set_thing_place], [method
## DeskRows.set_thing_size]); unset, the desk's packer places it and it is its own size. Their ranges are the desk's ([method
## _thing_fields]).
const PLACE := {
	"x": {"label": "Across", "type": "float", "step": 0.005, "default": 0.0,
		"blurb": "Where its middle lies across the desk, in meters from the pad's middle: - left, + right. Set, it stays there and the rest pack round it."},
	"z": {"label": "Depth", "type": "float", "step": 0.005, "default": 0.0,
		"blurb": "Where its middle lies from the pad's middle, in meters: - away from the writer, + toward them."},
	"size": {"label": "Size", "type": "float", "step": 0.05, "default": 1.0, "blurb": "How large it is, times its own size."}}
## What the entry of a thing placed by hand, or of a library prop set out, says while the set leaves it off the desk.
const AWAY := "Not on the desk now: it found no room, or would lie under the open book. Set its place to bring it back."
## The desk's code on the desk's own entry ([method DeskRows.code]).
const CODE := {"code": {"label": "Code", "type": "text",
	"blurb": "This desk as one code: its number and everything set here - what is on it, each thing's turn, place, size and make, and the desk itself. It changes with every change; paste one to bring that desk back."}}

var desk: DeskRows
## Where kept props and their versions are, and every picture.
var library := LibraryProps.new()


func _init(rows: DeskRows) -> void:
	desk = rows
	library.seen_root = rows.seen_root


func groups() -> Array:
	return GROUPS


func rows() -> Array:
	var out: Array = [_desk_row()]
	var on := desk.on_desk()
	# A LIBRARY PROP SET OUT KEEPS ITS ENTRY WHERE THE SET LEFT IT OFF (under the open book, its `clear`, or with no room), as
	# would a thing placed by hand: it is placed from here
	var away := {}
	var placed := desk.thing_places()
	for k: Variant in desk.desk_things():
		if (placed.has(k) or _kept(String(k))) and not (k in on):
			on.append(k)
			away[String(k)] = true
	var makes := desk.desk_makes()
	var now := desk.placed_now()
	var reach := desk.reach()
	for k: Variant in DeskLook.THINGS:
		if not String(k) in on:
			continue
		var row: Dictionary = DeskLook.THINGS[k]
		if String(k) == "mat":
			out.append(_mat_row())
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
		var own := desk.parts() if PropMakes.ROLES.has(k) and desk.parts() != null and desk.parts().keeps_own() else null
		if own != null and own.to_replace(String(k)):
			line = ("%s - " % line if not line.is_empty() else "") \
				+ "unlocked from episode #%s: Generate designs another" % own.carried_from()
		var verbs: Array = []
		if PropMakes.ROLES.has(k):
			verbs.append({"key": "choose", "label": "Choose…", "opens": true,
				"tip": "Pick another to play this thing, from your library or the desk's own."})
		if makes.has(k):
			verbs.append({"key": "own", "label": "Desk's own", "tip": "Back to the desk's own."})
		out.append({"key": String(k), "name": String(p.get("name", DeskRows.thing_name(String(row["label"])))), "line": line,
			"tip": String(row["blurb"]), "fields": _thing_fields(String(k), now, reach), "values": _thing_values(String(k)),
			"group": "desk", "picture": library.pictures.of(h, shown[1], shown[2]) if not h.is_empty() else null,
				"verbs": verbs,
			"remove_tip": "Take it off the desk. \"+ Add a prop\" sets it out again."})
		if own != null:
			out[-1]["locked"] = own.locked(String(k))
			out[-1]["lock_tip"] = PropSection.lock_tip(own.locked(String(k)), own.to_replace(String(k)), "designs another")
	for k: Variant in on:
		var key := String(k)
		if not _kept(key):
			continue
		var p := library.prop_of(key)
		var h := String(p.get("hash", ""))
		out.append({"key": key, "name": String(p.get("name", key.substr(DeskLook.KEPT.length()))),
			"line": AWAY if away.has(key) else (library.pictures.size_of(h) if not p.is_empty() else "no longer in your library"),
			"tip": "A prop from your library, standing on the desk as it was kept. Open its picture to turn it in 3D and refine it.",
			"fields": _thing_fields(key, now, reach), "values": _thing_values(key), "group": "desk",
			"picture": library.pictures.of(h, p["thing"], p["materials"]) if not p.is_empty() else null, "verbs": [],
			"remove_tip": "Take it off the desk. It stays in your library."})
	return out


func remove(key: String) -> String:
	if key == DESK:
		return "the desk stays: everything stands on it"
	if DeskLook.row_of(key).is_empty():
		return "a desk sets out no such thing"
	desk.set_thing(key, false)
	return ""


func shelves() -> Array:
	return SHELVES


## The desk's things not on it, each as the desk's number draws it, then every prop kept in the library, one on the desk
## saying so.
func offers() -> Array:
	var out: Array = []
	var on := desk.on_desk()
	for k: Variant in DeskLook.THINGS:
		if String(k) in on:
			continue
		var p := prop_of(String(k))
		var h := String(_shown(String(k), p)[0])
		out.append({"key": String(k),
			"name": String(p.get("name", DeskRows.thing_name(String((DeskLook.THINGS[k] as Dictionary)["label"])))),
			"line": library.pictures.size_of(h), "shelf": "desk_things",
				"tip": String((DeskLook.THINGS[k] as Dictionary)["blurb"]),
			"picture": library.pictures.image(h) if not h.is_empty() else null})
	# ...and the whole library, a prop already on the desk saying so
	var set_out := desk.desk_things()
	for o: Variant in library.offers():
		var offer: Dictionary = o
		if String(offer["shelf"]) != "kept":
			continue
		offer = offer.duplicate()
		offer.erase("verbs")
		offer.erase("named")
		if String(offer["key"]) in set_out:
			offer["line"] = "On this desk. " + String(offer.get("line", ""))
		out.append(offer)
	return out


## Whether [param key] is a prop kept in the library standing on a desk as itself ([constant DeskLook.KEPT]).
static func _kept(key: String) -> bool:
	return bool(DeskLook.row_of(key).get("kept", false))


func adds() -> Dictionary:
	return {"label": "+ Add a prop", "verb": "Use", "tip": "Set it out on the desk, placed by the desk's number."}


func add(key: String) -> String:
	if DeskLook.row_of(key).is_empty():
		return "a desk sets out no such thing"
	if _kept(key) and library.prop_of(key).is_empty():
		return "that prop is gone from your library"
	if _kept(key) and key in desk.desk_things():
		return "it is on the desk already"
	desk.set_thing(key, true)
	return ""


## What a designer is told of the scene a new prop stands in, what the desk does with it, and how tall it may stand (cm).
const DESIGN_SHOW := "A writing desk seen close, by a lamp's or a candle's light: a pad or a book lies open at its middle, and the things of a desk lie round it."
const DESIGN_BLURB := "a thing standing or lying on the desk beside the work, as its owner describes it; nothing moves it and nothing is shown on it"
const DESIGN_TALL := [1.0, 40.0]
## ...and of the scene a new desk stands in.
const DESIGN_DESK := "A writing desk seen close, by a lamp's or a candle's light: a pad or a book lies open at the middle of its top, the things of a desk round it, and the camera looks down over the writer's shoulder at the work - its top is all that is seen of it most of the time."


func designs() -> Dictionary:
	return {"label": "New prop…",
		"tip": "Describe a prop: an agent designs it, it is kept in your library and set out on this desk.",
		"hint": "What it is, what it is made of, how large."}


## A prop designed from [param words] ([method RoleDesign.design], a thing of a person's own words), kept in the library and set
## out on the desk beside what is on it.
func design(words: String, pick: Dictionary, told: Callable) -> String:
	var key := _design_key()
	if RoleDesign.running.has(key):
		return "one is being designed already"
	var others: Array = []
	for k: Variant in desk.on_desk():
		var row := DeskLook.row_of(String(k))
		if not row.is_empty() and not bool(row.get("kept", false)):
			others.append({"name": String(row["label"]), "line": String(row["blurb"])})
	var box := {}
	var run := func() -> void:
		box["got"] = await RoleDesign.design(key, words.strip_edges(), DESIGN_SHOW, pick, others, {},
			RoleDesign.thing_row(words, DESIGN_BLURB, DESIGN_TALL))
	run.call()
	while not box.has("got"):
		if told.is_valid() and RoleDesign.running.has(key):
			told.call(String((RoleDesign.running[key] as Dictionary).get("line", "")))
		await PropStudio.tree().process_frame
	var got: Dictionary = box["got"]
	if not got.has("name"):
		return String(got.get("error", "it could not be designed"))
	var name := String(got["name"])
	var e := ThingLibrary.read(name)
	if not e.is_empty() and bool(e.get("draft", false)):
		var err := ThingLibrary.mark_kept(name, String(e.get("line", "")))
		if not err.is_empty():
			return err
	library.refresh()
	return add(DeskLook.KEPT + name)


func stop_design() -> void:
	RoleDesign.stop(_design_key())


## The key this desk's design runs under ([member RoleDesign.running]).
func _design_key() -> String:
	return "desk thing %d" % get_instance_id()


func set_locked(key: String, on: bool) -> String:
	if not DeskLook.THINGS.has(key) or not PropMakes.ROLES.has(key) or desk.parts() == null:
		return "nothing here takes that"
	return desk.parts().set_locked(key, on)


func set_on(key: String, on: bool) -> String:
	if DeskLook.row_of(key).is_empty():
		return "a desk sets out no such thing"
	desk.set_thing(key, on)
	return ""


func act(key: String, verb: String) -> String:
	if key == DESK:
		match verb:
			"roll":
				desk.roll()
				return ""
			"own":
				desk.set_desk({})
				desk.set_make(DeskMake.ROLE, {})
				return ""
		return "nothing here does that"
	if not DeskLook.THINGS.has(key):
		return "a desk sets out no such thing"
	if verb == "own":
		desk.set_make(key, {})
		return ""
	return "nothing here does that"


func choices(key: String) -> PropSection:
	if key == DESK:
		var shelf := MakeShelf.of(DeskMake.ROLE, desk.desk_seed(), library, desk,
			func() -> Dictionary: return desk.desk_makes().get(DeskMake.ROLE, {}) as Dictionary)
		# (a desk of a person's words may be designed: the designer told where it stands)
		if shelf != null:
			shelf.show = DESIGN_DESK
			shelf.own_made = _desk_built()
		return shelf
	if not DeskLook.THINGS.has(key) or not PropMakes.ROLES.has(key):
		return null
	return MakeShelf.of(key, 0, library, desk, func() -> Dictionary: return desk.desk_makes().get(key, {}) as Dictionary)


func prop_of(key: String) -> Dictionary:
	if _kept(key):
		return library.prop_of(key)
	if key == DESK:
		return _desk_kept()
	if not DeskLook.THINGS.has(key):
		return {}
	var kept := String((desk.desk_makes().get(key, {}) as Dictionary).get("kept", ""))
	if not kept.is_empty():
		var e := ThingLibrary.read(kept)
		# (one that cannot play the role - a book's needs - is not what the desk lays: its own is)
		if not e.is_empty() and (not PropMakes.ROLES.has(key) or PropMakes.fits(key, e["thing"])):
			return {"name": kept, "thing": e["thing"], "materials": e["materials"], "hash": String(e["hash"])}
	var sp := _own(key)
	if (sp[1] as Dictionary).is_empty():
		return {}
	return {"name": DeskRows.thing_name(String((DeskLook.THINGS[key] as Dictionary)["label"])), "thing": sp[1],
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
## as this desk lays it ([method DeskLook.stacked]), worked out once; any other as it is.
func _shown(key: String, p: Dictionary) -> Array:
	if p.is_empty():
		return ["", {}, {}]
	if not (DeskLook.THINGS.get(key, {}) as Dictionary).has("stack"):
		return [String(p["hash"]), p["thing"], p["materials"]]
	var kept := String(p["name"]) == String((desk.desk_makes().get(key, {}) as Dictionary).get("kept", ""))
	var seed := desk.desk_seed()
	return made_once("shown|%s|%s|%d|%s" % [key, String(p["hash"]), seed, kept], func() -> Array:
		var st := DeskLook.stacked(key, p["thing"], p["materials"], seed, kept)
		return PropMakes.written({"thing": (st["things"] as Array)[0], "materials": st["materials"]}))


func model_of(key: String) -> Dictionary:
	if key == "mat":
		var v := _desk_values()
		var layer := DeskLook.mat_layer(desk.desk_seed())
		if layer.is_empty():
			return {}
		var m: Dictionary = await DeskMake.away(func() -> Dictionary: return DeskMake.mat_made(v, layer))
		return {} if m.is_empty() else {"node": m["node"], "box": m["size"], "size": PropStudio.size_text(m["size"])}
	if key == DESK and not _desk_kept().is_empty():
		var k := _desk_kept()
		return await PropStudio.model(k["thing"], k["materials"], String(k["hash"]))
	if key == DESK:
		var made: Dictionary = await (_desk_built()["maker"] as Callable).call()
		return {} if made.is_empty() else {"node": made["node"], "box": made["size"], "size": PropStudio.size_text(made["size"])}
	var p := prop_of(key)
	if p.is_empty():
		return {}
	return await PropStudio.model(p["thing"], p["materials"], String(p["hash"]))


## The desk mat as its row: no prop of a role but a layer of the desk's top, pictured as it lies on a piece of the desk ([method
## DeskMake.mat_made]), its × taking it off.
func _mat_row() -> Dictionary:
	var row: Dictionary = DeskLook.THINGS["mat"]
	var layer := DeskLook.mat_layer(desk.desk_seed())
	var v := _desk_values()
	var size := "" if layer.is_empty() else "%d x %d cm" % [roundi(float(layer["size"][0])), roundi(float(layer["size"][1]))]
	return {"key": "mat", "name": DeskRows.thing_name(String(row["label"])), "line": size, "tip": String(row["blurb"]),
		"group": "desk", "picture": null if layer.is_empty() else library.pictures.of_made(DeskMake.mat_hash(v, layer),
			func() -> Dictionary: return await DeskMake.away(func() -> Dictionary: return DeskMake.mat_made(v, layer))),
		"verbs": [], "remove_tip": "Take it off the desk. \"+ Add a prop\" sets it out again."}


## A property of the desk itself set ([DeskMake]; null: back to the desk's own for it), kept in the rows' `top`.
func set_field(key: String, field: String, value: Variant) -> String:
	if field == "turn" and not DeskLook.row_of(key).is_empty() and key != "mat":
		desk.set_turn(key, value)
		return ""
	if _thing_fields(key, {}, Rect2()).has(field):
		if field == "size":
			desk.set_thing_size(key, value)
		else:
			# (each way its own: one unset goes back where the thing was held, the other kept)
			desk.set_thing_axis(key, 0 if field == "x" else 1, value)
		return ""
	if key == DESK and field == "code":
		return "" if value == null or String(value).strip_edges().is_empty() or String(value).strip_edges() == desk.code() \
			else desk.set_code(String(value))
	if key != DESK or not DeskMake.TOP.has(field):
		return "nothing here is tuned"
	var spec := desk.desk_spec()
	if value == null:
		spec.erase(field)
	else:
		spec[field] = value
	desk.set_desk(spec)
	return ""


## What a person tunes on thing [param key]'s entry: its turn, and - a thing the packer places (never the lamp, which stands
## where its light hangs, nor the mat) - where it lies and how large, each unset field saying what it is now ([param now]:
## where each thing stands, [method DeskRows.placed_now]; [param reach]: where a hand may set one, [method DeskRows.reach]).
func _thing_fields(key: String, now: Dictionary, reach: Rect2) -> Dictionary:
	var row := DeskLook.row_of(key)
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
	(out["size"] as Dictionary).merge({"min": DeskLook.SIZED.x, "max": DeskLook.SIZED.y}, true)
	return out


## What the note set of thing [param key]: its turn, its place (`x`, `z`: each where a hand moved it, [method
## DeskRows.placed_by_hand]) and its size, each where set.
func _thing_values(key: String) -> Dictionary:
	var out := {}
	var turns := desk.thing_turns()
	if turns.has(key):
		out["turn"] = turns[key]
	var place: Variant = desk.thing_places().get(key)
	var hand := desk.placed_by_hand(key)
	if hand.x == 1:
		out["x"] = float(place[0])
	if hand.y == 1:
		out["z"] = float(place[1])
	var sizes := desk.thing_sizes()
	if sizes.has(key):
		out["size"] = sizes[key]
	return out


## The desk itself as its row: its top pictured as it is built alone ([method DeskMake.made]), its code ([method
## DeskRows.code]: the whole desk, reversible), its properties ([constant DeskMake.TOP]) each what the desk's number drew until
## set, Roll (another number: everything nothing set drawn again) and Desk's own.
func _desk_row() -> Dictionary:
	var spec := desk.desk_spec()
	var v := _desk_values()
	var built := _desk_built()
	var kept := _desk_kept()
	var verbs: Array = [{"key": "roll", "label": "Roll",
		"tip": "Another desk, by a new number: everything you have not set drawn again - the top, where each thing lies and how it looks. What is on the desk stays."},
		{"key": "choose", "label": "Choose…", "opens": true,
			"tip": "Another desk to play this one, from your library: any prop with a top to work on."}]
	if not spec.is_empty() or not kept.is_empty():
		verbs.append({"key": "own", "label": "Desk's own", "tip": "Back to the desk its number draws, every property and all."})
	var set := spec.duplicate()
	set.erase("seed")
	set["code"] = desk.code()
	if not kept.is_empty():
		# (a kept desk is its make: its top is what it was made, and only its code is set here)
		return {"key": DESK, "name": "The desk", "line": String(kept["name"]), "group": "the_desk",
			"tip": "The desk everything stands on: a prop from your library, the pad and the things on its top. Open its picture to turn it in 3D and refine it.",
			"picture": library.pictures.of(String(kept["hash"]), kept["thing"], kept["materials"]), "verbs": verbs,
			"values": {"code": set["code"]}, "fields": CODE.duplicate(true),
				"remove_off": "The desk stays: everything stands on it."}
	return {"key": DESK, "name": "The desk", "line": DeskMake.top_line(v), "group": "the_desk",
		"tip": "The desk everything stands on: what its top is made of, its color, boards and edge, a pattern inlaid in it.",
		"picture": library.pictures.of_made(String(built["hash"]), built["maker"]),
		"verbs": verbs, "values": set,
		"fields": CODE.merged(DeskMake.shown_for(spec, DeskLook.desk_own(desk.desk_seed()), DeskMake.TOP)),
		"remove_off": "The desk stays: everything stands on it."}


## The desk's own as it is built alone, for its picture and its 3D view ([member MakeShelf.own_made]'s shape): its top as the
## note set it over what its number drew.
func _desk_built() -> Dictionary:
	var v := _desk_values()
	var size := DeskLook.desk_size(desk.desk_seed())
	return {"hash": DeskMake.hash_of(v, size), "line": DeskMake.top_line(v),
		"maker": func() -> Dictionary: return await DeskMake.away(func() -> Dictionary: return DeskMake.made(v, size))}


## The prop kept in the library playing the desk ([constant DeskMake.ROLE]) as [method prop_of] answers one, {} for the desk's
## own (or one that cannot play it: it has no `top`).
func _desk_kept() -> Dictionary:
	var name := String((desk.desk_makes().get(DeskMake.ROLE, {}) as Dictionary).get("kept", ""))
	if name.is_empty():
		return {}
	# (asked at every refresh of the rows: the entry as held, read only where it is not)
	var e := ThingLibrary.held(name)
	if e.is_empty():
		e = ThingLibrary.read(name)
	if e.is_empty() or not PropMakes.fits(DeskMake.ROLE, e["thing"]):
		return {}
	return {"name": name, "thing": e["thing"], "materials": e["materials"], "hash": String(e["hash"])}


## The desk itself now: what the note set over what its number drew ([method DeskMake.values_of]).
func _desk_values() -> Dictionary:
	return DeskMake.values_of(desk.desk_spec(), DeskLook.desk_own(desk.desk_seed()))


## What on the desk throws light: each thing on it that burns or shines, by its role - what its row says ([constant
## DeskLook.THINGS] `lit`, `shines`) and what the prop playing it is written with (a flame, [method Props.flames_written]; a
## part's light, [method Props.has_light]) - only what stands there ([EnvironmentPart] shines each at its share).
func lit() -> Array:
	var out: Array = []
	for k: Variant in desk.desk_things():
		var key := String(k)
		var row: Dictionary = DeskLook.THINGS.get(key, {})
		var thing: Dictionary = prop_of(key).get("thing", {})
		var burns := bool(row.get("lit", false)) or Props.flames_written(thing) > 0
		if burns or bool(row.get("shines", false)) or (thing.get("parts") is Array and Props.has_light(thing["parts"])):
			out.append({"key": key, "burns": burns, "name": key.substr(DeskLook.KEPT.length()) if _kept(key)
				else DeskRows.thing_name(String(row["label"]))})
	return out


func versions_of() -> PropVersions:
	return library.versions_of()


## A thing refined is played on the desk by the prop kept from it, whichever of its versions is used ([method
## PropMakes.choose_kept]: a desk thing's role works no face, so any make plays it).
func refined(key: String, name: String) -> String:
	var role := DeskMake.ROLE if key == DESK else key
	if not DeskLook.THINGS.has(key) and key != DESK:
		return ""
	var r := PropMakes.choose_kept(role, name, desk.desk_makes().get(role, {}))
	if bool(r["changed"]):
		desk.set_make(role, r["choice"])
	return String(r["why"])


func pictures_from() -> Object:
	return library.pictures


func settle() -> void:
	if library != null:
		library.settle()


## Thing [param kind] as the desk's own: its role's prop as written ([method PropMakes.spec]) - plain data its picture, its 3D
## view and Keep take, never the thing as the desk built it (made safe once, it is not made safe again): `[hash, thing,
## materials]`, worked out once.
func _own(kind: String) -> Array:
	return made_once(kind, func() -> Array: return PropMakes.written(PropMakes.spec(kind, {}, desk.desk_seed())))

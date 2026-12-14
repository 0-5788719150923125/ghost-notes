extends RefCounted
class_name SetPlaces

## SetPlaces - what any part may ask of where a set's things stand (next/formats_as_data.md): a place as a note writes it
## ([constant FACET], [method place_of]), the places a Format block gives ([method places_of]) by the names its things are
## placed as ([method place_names]), a set's things with their copies ([method each_thing]) and what a node draws as a box
## ([method box_of]). Pure, so a part reads it without naming another part ([SetPart] stands the set by it).
##
## Test: tests/world/set_unit.gd; an episode's places at a table, tests/world/table_moved_check.gd.

## The facet a place is ([Facets], `data/facets/moved.json`): where a thing is moved from where its set stands it, as a note
## places it (a thing's entry on the Props card, a refine that places it) - centimeters, degrees and a size, each its range and
## default, and what the agent placing it is told of each. Each thing's is its own in the note's things ([Things]), laid into
## the set's `places` by name ([constant Things.MAPS]).
const FACET := "moved"


## The fields of a place ([constant FACET]), by key in their order: each a typed row.
static func fields() -> Dictionary:
	return Facets.properties(FACET)


## A place as written made safe ([constant FACET]): each field in its range, those at their default left out.
static func place_of(d: Variant) -> Dictionary:
	var out := {}
	if not (d is Dictionary):
		return out
	var rows := fields()
	for k: Variant in rows:
		var v: Variant = (d as Dictionary).get(k)
		var row := Types.resolve(rows[k] as Dictionary)
		# (a toggle kept only while on)
		if String(row.get("control", "")) == "toggle":
			if v == true:
				out[k] = true
			continue
		if not (v is float or v is int):
			continue
		var x := clampf(float(v), float(row["min"]), float(row["max"]))
		if not is_equal_approx(x, float(row["default"])):
			out[k] = x
	return out


## The places store-shaped entries [param entries] (`{thing: {facet: {property: value}}}`, [Things]) give, `{thing: place}`
## ([method place_of] each), those placing nothing left out.
static func places_in(entries: Dictionary) -> Dictionary:
	var out := {}
	for name: Variant in entries:
		var e: Variant = entries[name]
		var p := place_of((e as Dictionary).get(FACET)) if e is Dictionary else {}
		if not p.is_empty():
			out[String(name)] = p
	return out


## `{thing: place}` [param raw] made safe ([method place_of] each), those placing nothing left out.
static func each_safe(raw: Dictionary) -> Dictionary:
	var out := {}
	for name: Variant in raw:
		var p := place_of(raw[name])
		if not p.is_empty():
			out[String(name)] = p
	return out


## The places the episode kept in folder [param folder] moves its things by ([EpisodeOwn]), `{thing: place}`.
static func of_episode(folder: String) -> Dictionary:
	return places_in(EpisodeOwn.things_of(EpisodeOwn.read(folder)))


## Where episode [param pay] (as a document hands it: `moved`, its `dir`) moves its things: as its document says, else as its folder keeps
## them ([method of_episode]).
static func of_pay(pay: Dictionary) -> Dictionary:
	return each_safe(pay["moved"]) if pay.get("moved") is Dictionary else of_episode(String(pay.get("dir", "")))


## Thing [param thing] of the episode kept in folder [param folder] moved to [param place] ({}: where its set stands it), kept as
## the episode's own ([EpisodeOwn]). "" done (nothing to do where it is moved there already), else why not.
static func keep_in_episode(folder: String, thing: String, place: Dictionary) -> String:
	var own := EpisodeOwn.read(folder)
	var things := EpisodeOwn.things_of(own)
	var e: Dictionary = things.get(thing, {}) if things.get(thing) is Dictionary else {}
	var p := place_of(place)
	if JSON.stringify(p) == JSON.stringify(place_of(e.get(FACET, {}))):
		return ""
	if p.is_empty():
		e.erase(FACET)
	else:
		e[FACET] = p
	if e.is_empty():
		things.erase(thing)
	else:
		things[thing] = e
	return EpisodeOwn.write(folder, EpisodeOwn.with_things(own, things))


## The places a Format block [param block] gives the things named [param names] ([method place_of] each), those placing nothing
## left out.
static func places_of(block: Dictionary, names: Array) -> Dictionary:
	var out := {}
	var src: Dictionary = block.get("places", {}) if block.get("places") is Dictionary else {}
	for name: Variant in src:
		if names.has(String(name)):
			var p := place_of(src[name])
			if not p.is_empty():
				out[String(name)] = p
	return out


## The names a note places the things of [param spec] by (each thing's `placed_as`, else its role), in order - a thing of many
## (`many`) by each key [param makes] plays it under ([method PropMakes.role_of_key]).
static func place_names(spec: Dictionary, makes := {}) -> Array:
	var out: Array = []
	for th: Dictionary in spec.get("things", []):
		var n := String(th.get("placed_as", th.get("role", th.get("key", ""))))
		if bool(th.get("many", false)):
			for k: Variant in makes:
				if PropMakes.role_of_key(String(k)) == n and not out.has(String(k)):
					out.append(String(k))
		elif not out.has(n):
			out.append(n)
	return out


## What [param n] draws, as a box in its own space (its meshes' and multimeshes' boxes, each carried up to it).
static func box_of(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "VisualInstance3D", true, false):
		if not (mi is MeshInstance3D or mi is MultiMeshInstance3D):
			continue
		var xf := Transform3D.IDENTITY
		var at: Node = mi
		while at != null and at is Node3D:
			xf = (at as Node3D).transform * xf
			if at == n:
				break
			at = at.get_parent()
		var b := xf * (mi as VisualInstance3D).get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out


## The set's things and their copies, each as written (a copy over its thing).
static func each_thing(things: Array) -> Array:
	var out: Array = []
	for t: Variant in things:
		if not (t is Dictionary):
			continue
		out.append(t)
		for c: Variant in (t as Dictionary).get("copies", []):
			var own: Dictionary = (t as Dictionary).duplicate()
			own.erase("copies")
			own.merge(c if c is Dictionary else {"key": String(c)}, true)
			out.append(own)
	return out

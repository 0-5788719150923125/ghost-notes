extends RefCounted
class_name Things

## Things - THE ONE OWNER of what a note sets on its things (next/small_core.md, "The store"): one entry a thing, by the name its
## show knows it by (a desk's thing, a studio's role), `{facet: {property: value}}` ([Facets]) - only what differs from the thing
## as it is made. Every card that shows a facet reads and sets it here, so a lamp's light on the Props card and on the Environment
## card is one value, and each change is announced ([signal changed]). Its block in a document is `things:` ([constant KEY]), kept
## by the panel as a card's is ([ReadingPanel]).
##
## THE NOTE IS A THING TOO ([constant NOTE]): its own facets (its intro and outro) are kept here and written each in its own
## block by the card that shows it ([method facet_block], [method take_facet]), never in `things:`.
##
## A SHOW READS SOME FACETS BY NAME, in maps of a block of its document ([constant MAPS]: the Environment's `lights`, the desk's
## `places`, the studio's `places`, ...): the store lays them there as the document is made ([method laid]), and a block keeps
## none of them - one an older note kept is handed to its things once ([method take_maps]).
##
## IT KEEPS ITS OWN HISTORY: each [method set_value] (and a block a hand sets, [method take_facet]) is a step - each value it
## changed, before and after - that Ctrl+Z puts back here, announced as any change is, with no file written and read back
## ([method steps], [method put_step]; [NoteKept] walks them with the note's other changes, by time). What the store is
## handed as a note opens or is read again ([method apply], [method take_maps]) is no step. Changes to one value closer together
## than [constant STEP_QUIET_MS] are one step (a slider dragged), and so are the changes of one frame (a call setting several).
## A save of the note that changes nothing but what the store keeps is no change of its own ([method held_alone]).
##
## Test: tests/note/things_unit.gd.

## A value of [param thing]'s set or unset.
signal changed(thing: String, facet: String, property: String)

## The block it keeps under a document's `ghost:` key.
const KEY := "things"
## Where a show reads a facet's property of each thing by the thing's name ([method laid]): a document's block, by its path (`/`
## between keys: the Format block's parts' `parts/desk_look`) -> each map in it -> `[facet, property]`, one value a name, or
## `[facet]`, the thing's whole block of the facet a name (the studio's `places`: `{role: {x, y, z, turn, ...}}`). Each map is the
## store's alone: no card writes it.
const MAPS := {
	"environment": {"lights": ["light", "strength"], "flicker": ["light", "flicker"], "heard": ["heard", "loudness"]},
	"parts/desk_look": {"turns": ["placed", "turn"], "places": ["placed", "at"], "sizes": ["placed", "size"]},
	"parts/set": {"places": ["moved"]},
}
## The note's own entry.
const NOTE := "note"
## Changes to one value closer together than this (ms) are one step.
const STEP_QUIET_MS := 1200
## The most steps kept, the oldest let go.
const STEPS_KEPT := 300

var _set := {}
## Its steps, oldest first: `{n, at (unix seconds), ms, frame, changes: [{thing, facet, property, before, after}]}`.
var _steps: Array[Dictionary] = []
var _step_n := 0
## Whether the next change may join the newest step (closed by [method settle] and by a step put back).
var _step_open := false


func capture() -> Dictionary:
	var out := _set.duplicate(true)
	out.erase(NOTE)
	return out


func apply(block: Dictionary) -> void:
	var own: Variant = _set.get(NOTE)
	_set = Facets.clean(block)
	_set.erase(NOTE)
	if own != null:
		_set[NOTE] = own


## What [param thing] sets of facet [param facet], as a block keeps it: property -> value, only what differs from as made.
func facet_block(thing: String, facet: String) -> Dictionary:
	return ((_set.get(thing, {}) as Dictionary).get(facet, {}) as Dictionary).duplicate(true)


## [param block] taken as all [param thing] sets of facet [param facet] (kept as [method Facets.clean] keeps it), each property
## that changes announced - and, set [param by_hand] (a hand or an agent placing it, never a block read), a step of its own.
func take_facet(thing: String, facet: String, block: Dictionary, by_hand := false) -> void:
	var kept: Dictionary = (Facets.clean({thing: {facet: block}}).get(thing, {}) as Dictionary).get(facet, {})
	var entry: Dictionary = _set.get(thing, {})
	var was: Dictionary = entry.get(facet, {})
	if kept.is_empty():
		entry.erase(facet)
	else:
		entry[facet] = kept
	if entry.is_empty():
		_set.erase(thing)
	else:
		_set[thing] = entry
	for p: String in Facets.properties(facet):
		if not DataPath.same(was.get(p), kept.get(p)):
			if by_hand:
				_record(thing, facet, p, DataPath.copy(was.get(p)), DataPath.copy(kept.get(p)))
			changed.emit(thing, facet, p)


## What [param thing] has of facet [param facet]'s [param property]: what it set, else as it is made.
func value_or_made(thing: String, facet: String, property: String) -> Variant:
	var v: Variant = value(thing, facet, property)
	return v if v != null else Facets.made(facet, property)


## What [param thing] has set of facet [param facet]'s [param property]: null where it is as made.
func value(thing: String, facet: String, property: String) -> Variant:
	return ((_set.get(thing, {}) as Dictionary).get(facet, {}) as Dictionary).get(property)


## What [param thing] has set of facet [param facet], as a form shows it ([method Facets.fields]): `facet.property` -> value.
func values(thing: String, facet: String) -> Dictionary:
	var out := {}
	var vals: Dictionary = (_set.get(thing, {}) as Dictionary).get(facet, {})
	for p: String in vals:
		out["%s.%s" % [facet, p]] = vals[p]
	return out


## Facet [param facet]'s [param property] on every thing that sets it: name -> value.
func by_name(facet: String, property: String) -> Dictionary:
	var out := {}
	for t: String in _set:
		var v: Variant = value(t, facet, property)
		if v != null:
			out[t] = v
	return out


## Facet [param facet] of every thing that sets any of it: name -> its block ([method facet_block]).
func blocks_by_name(facet: String) -> Dictionary:
	var out := {}
	for t: String in _set:
		if (_set[t] as Dictionary).has(facet):
			out[t] = facet_block(t, facet)
	return out


## Each map a show reads by name in block [param block] ([constant MAPS]): `{map: {name: value}}` (the Environment's `{lights:
## {name: strength}, flicker: {...}, heard: {...}}`), a map of a whole facet `{name: block}`.
func maps_of(block: String) -> Dictionary:
	var out := {}
	var maps: Dictionary = MAPS.get(block, {})
	for k: String in maps:
		var fp: Array = maps[k]
		out[k] = blocks_by_name(fp[0]) if fp.size() == 1 else by_name(fp[0], fp[1]).duplicate(true)
	return out


## [param doc] (a document, or blocks of one) with the maps of each block of [constant MAPS] laid in it by name where the store
## sets anything they map, the block made along its path where the document has none; every other key as it is.
func laid(doc: Dictionary) -> Dictionary:
	var out := doc
	for block: String in MAPS:
		var maps := maps_of(block)
		if maps.values().any(func(m: Dictionary) -> bool: return not m.is_empty()):
			out = _laid_at(out, block.split("/"), maps)
	return out


static func _laid_at(d: Dictionary, path: PackedStringArray, maps: Dictionary) -> Dictionary:
	var out := d.duplicate()
	if path.is_empty():
		out.merge(maps, true)
		return out
	out[path[0]] = _laid_at(out[path[0]] if out.get(path[0]) is Dictionary else {}, path.slice(1), maps)
	return out


## Each map of [param maps] (`{map: {name: value}}`, a map of a whole facet `{name: block}`, as an older note kept block [param
## block], [constant MAPS]) handed to the thing it names, each property where that thing sets none of it itself.
func take_maps(block: String, maps: Dictionary) -> void:
	var named: Dictionary = MAPS.get(block, {})
	for k: String in named:
		var m: Variant = maps.get(k)
		if not (m is Dictionary):
			continue
		var fp: Array = named[k]
		for name: Variant in m:
			var vals: Variant = {fp[1]: m[name]} if fp.size() > 1 else m[name]
			for p: Variant in vals if vals is Dictionary else {}:
				if value(String(name), fp[0], String(p)) == null:
					_put(String(name), fp[0], String(p), vals[p], false)


## [param thing]'s [param facet] [param property] set to [param v], or unset (null, or the value it is made with: [method
## Facets.as_made]), a step of the store's history. "" done, else why not.
func set_value(thing: String, facet: String, property: String, v: Variant) -> String:
	return _put(thing, facet, property, v, true)


func _put(thing: String, facet: String, property: String, v: Variant, record: bool) -> String:
	var why := Facets.wrong(facet, property, v)
	if not why.is_empty():
		return why
	var entry: Dictionary = _set.get(thing, {})
	var vals: Dictionary = entry.get(facet, {})
	var before: Variant = DataPath.copy(vals.get(property))
	if Facets.as_made(facet, property, Facets.held(facet, property, v)):
		vals.erase(property)
	else:
		vals[property] = Facets.held(facet, property, v)
	if vals.is_empty():
		entry.erase(facet)
	else:
		entry[facet] = vals
	if entry.is_empty():
		_set.erase(thing)
	else:
		_set[thing] = entry
	if record and not DataPath.same(before, vals.get(property)):
		_record(thing, facet, property, before, DataPath.copy(vals.get(property)))
	changed.emit(thing, facet, property)
	return ""


## Field [param field] of a form ([method Facets.fields]: `facet.property`) set on [param thing] to [param v]. "" done, else why
## not.
func set_field(thing: String, field: String, v: Variant) -> String:
	var dot := field.find(".")
	if dot < 0:
		return "%s is no facet's property" % field
	return set_value(thing, field.left(dot), field.substr(dot + 1), v)


# --- its history ----------------------------------------------------------------------------------------------------------

func _record(thing: String, facet: String, property: String, before: Variant, after: Variant) -> void:
	var now := Time.get_ticks_msec()
	var frame := Engine.get_process_frames()
	var change := {"thing": thing, "facet": facet, "property": property, "before": before, "after": after}
	if _step_open and not _steps.is_empty():
		var last: Dictionary = _steps.back()
		var changes: Array = last["changes"]
		var same := -1
		for i in changes.size():
			var c: Dictionary = changes[i]
			if c["thing"] == thing and c["facet"] == facet and c["property"] == property:
				same = i
		if int(last["frame"]) == frame or (same >= 0 and changes.size() == 1 and now - int(last["ms"]) < STEP_QUIET_MS):
			if same >= 0:
				(changes[same] as Dictionary)["after"] = after
			else:
				changes.append(change)
			last["ms"] = now
			last["frame"] = frame
			return
	_step_n += 1
	_steps.append({"n": _step_n, "at": Time.get_unix_time_from_system(), "ms": now, "frame": frame, "changes": [change]})
	if _steps.size() > STEPS_KEPT:
		_steps.remove_at(0)
	_step_open = true


## The next change begins a step of its own (before an undo, so the step it takes back is whole).
func settle() -> void:
	_step_open = false


## Its steps, newest first: `[{n, at, changes: [{thing, facet, property, before, after}]}]`, copies.
func steps() -> Array:
	var out: Array = []
	for i in range(_steps.size() - 1, -1, -1):
		var st: Dictionary = _steps[i]
		out.append({"n": st["n"], "at": st["at"], "changes": (st["changes"] as Array).duplicate(true)})
	return out


## Step [param n] ([method steps]) put back: each value it changed to what it was before ([param back]) or after, set as a block
## read sets it (no step of its own) and announced. "" done, else why not.
func put_step(n: int, back: bool) -> String:
	var at := -1
	for i in _steps.size():
		if int(_steps[i]["n"]) == n:
			at = i
	if at < 0:
		return "that change is no longer kept"
	_step_open = false
	var changes: Array = (_steps[at]["changes"] as Array).duplicate(true)
	if back:
		changes.reverse()
	for c: Variant in changes:
		var d: Dictionary = c
		var why := _put(String(d["thing"]), String(d["facet"]), String(d["property"]), d["before"] if back else d["after"], false)
		if not why.is_empty():
			return why
	return ""


## Where change [param c] of a step ([method steps]) is, as a note's history says a place: `facet.property` for the note's own,
## `thing.facet.property` for another thing's.
static func place_of(c: Dictionary) -> String:
	var at := "%s.%s" % [c["facet"], c["property"]]
	return at if String(c["thing"]) == NOTE else "%s.%s" % [c["thing"], at]


## [param blocks] (a note's `ghost:` blocks) without what a store keeps: its own block ([constant KEY]) and, in the block named
## for each facet, the note's values of it (a card that shows the note's facet writes it under the facet's name, [FacetCard]).
static func unheld(blocks: Dictionary) -> Dictionary:
	var out := blocks.duplicate(true)
	out.erase(KEY)
	for facet: String in Facets.all():
		var block: Variant = out.get(facet)
		if block is Dictionary:
			for p: String in Facets.properties(facet):
				(block as Dictionary).erase(p)
	return out


## Whether a note's text went from [param before] to [param after] changing only what a store keeps ([method unheld]): its
## words the same, and its blocks the same without the store's.
static func held_alone(before: String, after: String) -> bool:
	if String(FrontMatter.split(before)["body"]).strip_edges() != String(FrontMatter.split(after)["body"]).strip_edges():
		return false
	var a := FrontMatter.read_block(before)
	var b := FrontMatter.read_block(after)
	if not bool(a["ok"]) or not bool(b["ok"]) or not (a["data"] is Dictionary) or not (b["data"] is Dictionary):
		return false
	return DataPath.same(unheld(a["data"]), unheld(b["data"]))

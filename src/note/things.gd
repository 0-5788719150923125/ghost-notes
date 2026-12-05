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
## Test: tests/note/things_unit.gd.

## A value of [param thing]'s set or unset.
signal changed(thing: String, facet: String, property: String)

## The block it keeps under a document's `ghost:` key.
const KEY := "things"
## Where a scene reads each thing's light and loudness by name ([method scene_maps]): the document's block, and in it each map
## -> `[facet, property]`.
const SCENE_BLOCK := "environment"
const SCENE_MAPS := {"lights": ["light", "strength"], "flicker": ["light", "flicker"], "heard": ["heard", "loudness"]}
## The note's own entry.
const NOTE := "note"

var _set := {}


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
## that changes announced.
func take_facet(thing: String, facet: String, block: Dictionary) -> void:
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
		if was.get(p) != kept.get(p):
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


## Each map a scene reads by name in the document's block [constant SCENE_BLOCK] ([constant SCENE_MAPS]): `{lights: {name:
## strength}, flicker: {...}, heard: {...}}`.
func scene_maps() -> Dictionary:
	var out := {}
	for k: String in SCENE_MAPS:
		out[k] = by_name(SCENE_MAPS[k][0], SCENE_MAPS[k][1])
	return out


## [param thing]'s [param facet] [param property] set to [param v], or unset (null, or the value it is made with: [method
## Facets.as_made]). "" done, else why not.
func set_value(thing: String, facet: String, property: String, v: Variant) -> String:
	var why := Facets.wrong(facet, property, v)
	if not why.is_empty():
		return why
	var entry: Dictionary = _set.get(thing, {})
	var vals: Dictionary = entry.get(facet, {})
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
	changed.emit(thing, facet, property)
	return ""


## Field [param field] of a form ([method Facets.fields]: `facet.property`) set on [param thing] to [param v]. "" done, else why
## not.
func set_field(thing: String, field: String, v: Variant) -> String:
	var dot := field.find(".")
	if dot < 0:
		return "%s is no facet's property" % field
	return set_value(thing, field.left(dot), field.substr(dot + 1), v)

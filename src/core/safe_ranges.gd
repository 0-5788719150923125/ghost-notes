extends RefCounted
class_name SafeRanges

## SafeRanges - what a drawn world may be and still hold together: values by name, a file of `data/safe/` an area (streets,
## buildings, ground, light, air, cameras), each as wide as it was seen to come out well and a word on what goes wrong past it.
## Whatever draws one names it, `{"safe": "streets.width"}` ([Draws]), so a range widened or narrowed there is so in every world.
##
## Narrower than what the engine can do (a schema's `min` and `max`), wider than any one place: a place that wants a part of a
## range says which, `"part": [0.6, 1]` the upper end of it, and is never outside it.
##
## Pure; any thread. Test: tests/core/safe_ranges_unit.gd.

const RANGE := {"type": "record", "fields": {
	"value": {"type": "data", "required": true, "blurb": "What may be drawn: a value as Draws has them, mostly a roll."},
	"why": {"type": "text", "required": true, "blurb": "What goes wrong outside it, in a sentence."}}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What these are the ranges of."},
	"blurb": {"type": "text", "required": true, "blurb": "What they keep a world from, in a sentence."},
	"ranges": {"type": "map", "required": true, "of": RANGE, "blurb": "Each range, by its name."}}}


## Range [param named] ("area.name") as it is written: `{value, why}`, {} for none.
static func row(named: String) -> Dictionary:
	var area := named.get_slice(".", 0)
	if named.get_slice_count(".") != 2 or not Data.has("safe", area):
		return {}
	return (Data.read("safe", area, SCHEMA)["ranges"] as Dictionary).get(named.get_slice(".", 1), {})


## What is drawn for [param named]: its value, or of a roll the part of it from [param part]'s first number to its second (0 its
## least, 1 its most).
static func value(named: String, part: Variant = null) -> Variant:
	var v: Variant = row(named).get("value")
	if part == null or not v is Dictionary or not (v as Dictionary).has("roll"):
		return v
	var out := (v as Dictionary).duplicate()
	var span: Array = v["roll"]
	out["roll"] = [lerpf(float(span[0]), float(span[1]), float(part[0])), lerpf(float(span[0]), float(span[1]), float(part[1]))]
	return out


## [param v], a value of any depth, with what each range it names is written in the name's place: for what is handed on undrawn.
static func plain(v: Variant) -> Variant:
	if v is Array:
		return (v as Array).map(plain)
	if not v is Dictionary:
		return v
	var d: Dictionary = v
	if d.get("safe") is String:
		return value(d["safe"], d.get("part"))
	var out := {}
	for k: Variant in d:
		out[k] = plain(d[k])
	return out


## Every range [param v], a value of any depth, names.
static func named_in(v: Variant, out := PackedStringArray()) -> PackedStringArray:
	if v is Array:
		for e: Variant in v:
			out = named_in(e, out)
	elif v is Dictionary:
		for k: Variant in v:
			if String(k) == "safe" and v[k] is String:
				if not out.has(v[k]):
					out.append(v[k])
			else:
				out = named_in(v[k], out)
	return out

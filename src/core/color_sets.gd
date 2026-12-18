class_name ColorSets

## ColorSets - the colors a place's things are drawn from, by name: a SET is a few colors that belong together (a street's roofs,
## its limewashed walls, its painted doors), how common each is, and how far a thing may stray from them; a PALETTE is the sets of
## one place, a file of `data/palettes/` ([constant SCHEMA]). Whatever is made many times over takes a set for each of its parts -
## the walls of a row of houses from one, their roofs from another - and each of them draws its own color of it ([method drawn]):
## one street, no two houses alike.
##
## WHOSE SETS: an episode's `distributions.json` names a palette and writes sets of its own over it (its `colors`, [method of]);
## the author's, set on the note's Distributions card, stand over both, by name ([param own] of [method of]).
##
## A thing made to be colored is white where a set colors it: a set's color is multiplied into its own.
##
## Pure; any thread.
##
## Test: tests/core/color_sets_unit.gd.

## The most colors a set holds, and the most it strays.
const MOST := 24
const SET := {"type": "record", "fields": {
	"colors": {"label": "Colors", "type": "list", "required": true, "of": {"type": "color"},
		"blurb": "The colors a thing may be, the plainest first."},
	"shares": {"label": "Shares", "type": "list", "default": [], "of": {"type": "number", "min": 0.0},
		"blurb": "How common each is beside the others, in their order (none: all alike)."},
	"vary": {"label": "Strays", "type": "fraction", "default": 0.06,
		"blurb": "How far each thing's own color strays from the one it drew: 0 the same exactly, 0.06 as one batch of paint from the next, 0.2 weathered each its own way."},
	"blurb": {"label": "What for", "type": "told", "default": "", "blurb": "What it colors, in a few words."}}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "told", "required": true, "blurb": "The place it suits, in a sentence."},
	"sets": {"type": "map", "required": true, "of": SET, "blurb": "Its sets, by name."}}}


## A set ready to draw from.
class ColorSet:
	extends RefCounted
	var colors := PackedColorArray()
	var upto := PackedFloat32Array()     # where each color's share ends, 0..1
	var vary := 0.0

	## The color at [param at] (0 the first to 1 the last, each as wide as its share), strayed by [param a], [param b] and [param
	## c] (draws of its own, 0..1): lighter or darker most, its strength and its hue a little.
	func drawn(at: float, a := 0.5, b := 0.5, c := 0.5) -> Color:
		var i := 0
		while i < upto.size() - 1 and at >= upto[i]:
			i += 1
		var out := colors[i]
		if vary <= 0.0:
			return out
		var l := clampf(out.ok_hsl_l * (1.0 + (a * 2.0 - 1.0) * vary * 1.6), 0.0, 1.0)
		var s := clampf(out.ok_hsl_s * (1.0 + (b * 2.0 - 1.0) * vary * 2.0), 0.0, 1.0)
		return Color.from_ok_hsl(fposmod(out.ok_hsl_h + (c * 2.0 - 1.0) * vary * 0.12, 1.0), s, l)


## Every palette there is: its key and its label.
static func files() -> Dictionary:
	var out := {}
	for k in Data.keys("palettes"):
		out[k] = String(Data.read("palettes", k)["label"])
	return out


## Every palette as a writer is told of it: `{key, label, blurb, sets}`, its sets a line.
static func told() -> Array:
	var out: Array = []
	for k in Data.keys("palettes"):
		var row := Data.read("palettes", k)
		var sets := PackedStringArray()
		for s: Variant in row["sets"]:
			sets.append("`%s` (%s)" % [s, String((row["sets"][s] as Dictionary)["blurb"])])
		out.append({"key": k, "label": row["label"], "blurb": row["blurb"], "sets": ", ".join(sets)})
	return out


## The sets in force, by name, for `colors` block [param raw] (`{palette, sets}`): its palette's, its own over them, [param own]
## (the author's, the same shape as `sets`) over both. Sets that do not read are left out.
static func of(raw: Variant, own: Dictionary = {}) -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	var all := {}
	var key := String(d.get("palette", ""))
	if Data.keys("palettes").has(key):
		all.merge(Data.read("palettes", key)["sets"])
	if d.get("sets") is Dictionary:
		all.merge(d["sets"], true)
	all.merge(own, true)
	var out := {}
	for k: Variant in all:
		var s := made(all[k])
		if s != null:
			out[String(k)] = s
	return out


## Set [param raw] ready to draw from; null where it has no color.
static func made(raw: Variant) -> ColorSet:
	if not (raw is Dictionary) or not ((raw as Dictionary).get("colors") is Array):
		return null
	var d: Dictionary = raw
	var out := ColorSet.new()
	var shares: Array = d["shares"] if d.get("shares") is Array else []
	var sum := 0.0
	var each: Array[float] = []
	for i in mini((d["colors"] as Array).size(), MOST):
		var c: Variant = d["colors"][i]
		if not Schema.is_color(c):
			continue
		out.colors.append(Color.html(String(c).strip_edges()))
		var w := maxf(float(shares[i]), 0.0) if i < shares.size() and Schema.is_number(shares[i]) else 1.0
		each.append(w)
		sum += w
	if out.colors.is_empty():
		return null
	var upto := 0.0
	for w in each:
		upto += w / sum if sum > 0.0 else 1.0 / float(each.size())
		out.upto.append(upto)
	out.vary = clampf(float(d["vary"]) if Schema.is_number(d.get("vary")) else 0.06, 0.0, 1.0)
	return out


## What is wrong with a `colors` block [param raw], a line each.
static func problems(raw: Variant, at := "colors") -> PackedStringArray:
	if raw == null:
		return PackedStringArray()
	var out := Schema.problems(raw, BLOCK, at)
	if not out.is_empty():
		return out
	var key := String((raw as Dictionary).get("palette", ""))
	if not key.is_empty() and not Data.keys("palettes").has(key):
		out.append("%s.palette: \"%s\" is no palette (%s)" % [at, key, ", ".join(Data.keys("palettes"))])
	var sets: Dictionary = (raw as Dictionary).get("sets", {})
	for k: Variant in sets:
		var s: Dictionary = sets[k]
		if (s["colors"] as Array).is_empty() or (s["colors"] as Array).size() > MOST:
			out.append("%s.sets.%s.colors: 1 to %d colors" % [at, k, MOST])
		if not (s.get("shares", []) as Array).is_empty() and (s["shares"] as Array).size() != (s["colors"] as Array).size():
			out.append("%s.sets.%s.shares: one for each color, or none" % [at, k])
	return out


## The `colors` block of an episode's file.
const BLOCK := {"type": "record", "blurb": "The colors its things are drawn from ([ColorSets]).", "fields": {
	"palette": {"type": "key", "blurb": "The palette its sets come from (data/palettes/); none: its own alone."},
	"sets": {"type": "map", "default": {}, "of": SET, "blurb": "Sets of its own, by name, over the palette's."}}}


## Which of [param sets]' asked parts ([param asked]: `{part: set name}`) colors a material named [param material]: the part named
## exactly so, else the longest part its name holds, a plural no matter ("walls" colors "wall", "stone wall" and "wall 2"); ""
## for none.
static func part_for(material: String, asked: Dictionary) -> String:
	var name := _plain(material)
	var best := ""
	for k: Variant in asked:
		var p := _plain(String(k))
		if p == name:
			return String(k)
		if not p.is_empty() and (" " + name + " ").contains(" " + p + " ") and p.length() > _plain(best).length():
			best = String(k)
	return best


## A part's or a material's name as they are compared: lower case, its words apart, none of them plural.
static func _plain(s: String) -> String:
	var words := PackedStringArray()
	for w in s.to_lower().replace("_", " ").replace("-", " ").split(" ", false):
		if w.ends_with("ves") and w.length() > 4:
			w = w.trim_suffix("ves") + "f"
		elif w.ends_with("s") and not w.ends_with("ss") and w.length() > 3:
			w = w.trim_suffix("s")
		words.append(w)
	return " ".join(words)

extends RefCounted
class_name Draws

## Draws - what a number draws, written as rows: a file of `data/draws/` (`salt` and `gives`, each a value by its own name), so a
## thing's whole look - its colors, its sizes, what lies on it - is drawn anew from a seed with nothing of it in code. Each of
## `gives` is drawn by a generator of its own ([method rng]: the file's salt, the seed and its name), so one changed moves no
## other (`plain` is one generator for the file).
##
## A VALUE ([method drawn]) is a number, a text or a toggle as written, a list or a map of values drawn in the order they are
## written (one drawn as nothing is left out of its map), or one of these, each a map of the keys named:
## - `{"roll": [lo, hi]}`: a number between, evenly - a whole one, either end too, with `"whole": true`.
## - `{"formula": "..."}`: arithmetic over the numbers named ([Formula]): what the caller hands, and each `let` round it.
## - `{"one_of": [[value, weight], ...]}`: one of them by weight, drawn itself once chosen; `null` for nothing.
## - `{"let": {name: value, ...}, "give": value}`: values drawn first and named, each reading those before it, for the one given.
## - `{"drawn": "name"}`: what was drawn under that name, the same again.
## - `{"by": "name", "of": {text: value, ...}}`: the value for the text under that name; nothing where it has none.
## - `{"hsv": [hue, saturation, value, alpha]}` (the hue wraps, the alpha may be left out), `{"rgb": [...]}` or `{"kelvin":
##   number}` (what glows at that heat): a Color; `{"hex": color}` the same as `#rrggbb`.
## - `{"pick": "name"}`: one of the list under that name, evenly; `{"mix": [color, color, value]}` the first color, that share of
##   the way to the second.
## - `{"shifted": color, "by": [hue, strength, lightness]}`: `#rrggbb`, the color with its hue turned that share of the circle and
##   its strength and lightness made that many times as much; a list of colors, all of them by the one shift.
## - `{"many": [least, most], "of": value}`: a list of that many, each drawn anew.
## - `{"word": [least, most]}`: a made-up word of that many syllables ([method word]); `{"words": [value, ...]}` texts drawn in
##   order and set a space apart, one drawn as nothing left out.
## - `{"safe": "streets.width"}`: what is written for that name in `data/safe/` ([SafeRanges]), the range known to come out well;
##   of a roll, with `"part": [0.6, 1]`, that part of it alone.
##
## A file's words are checked whole, never as they are drawn: [method why_not].
##
## Test: tests/core/draws_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is drawn."},
	"blurb": {"type": "text", "required": true, "blurb": "What a new number changes, in a sentence a person reads."},
	"salt": {"type": "text", "required": true,
		"blurb": "What its generators are salted with: changed, every number draws another."},
	"plain": {"type": "toggle", "default": false,
		"blurb": "One generator of the number and the salt alone, whatever is drawn: for a file that draws one thing."},
	"hands": {"type": "list", "of": {"type": "key"}, "blurb": "The names whoever draws it hands, beside the seed."},
	"gives": {"type": "map", "required": true, "of": {"type": "data"}, "blurb": "Each thing drawn, by its name: a value."}}}
## The forms a value takes beside itself, each with the keys it needs and may have.
const FORMS := {"roll": [["roll"], ["whole"]], "formula": [["formula"], []], "one_of": [["one_of"], []],
	"let": [["let", "give"], []],
	"drawn": [["drawn"], []], "by": [["by", "of"], []], "hsv": [["hsv"], []], "rgb": [["rgb"], []], "kelvin": [["kelvin"], []],
	"hex": [["hex"], []], "pick": [["pick"], []], "mix": [["mix"], []],
	"shifted": [["shifted", "by"], []], "many": [["many", "of"], []], "word": [["word"], []],
		"words": [["words"], []], "safe": [["safe"], ["part"]]}

static var _formulas := {}          # a formula's text -> its steps, compiled once
static var _formulas_lock := Mutex.new()


## What [param seed] draws of [param what], one of file [param key]'s `gives`, with [param names] handed. Any thread.
static func of(key: String, what: String, seed: int, names := {}) -> Variant:
	var row := Data.read("draws", key, SCHEMA)
	return drawn((row["gives"] as Dictionary)[what], rng_of(key, seed, what), names)


## Whether file [param key] draws [param what].
static func gives(key: String, what: String) -> bool:
	return (Data.read("draws", key, SCHEMA)["gives"] as Dictionary).has(what)


## The generator [param seed] draws [param what] with by file [param key]'s salt: what its owner draws itself.
static func rng_of(key: String, seed: int, what: String) -> RandomNumberGenerator:
	var row := Data.read("draws", key, SCHEMA)
	if not bool(row.get("plain", false)):
		return rng(String(row["salt"]), seed, what)
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, String(row["salt"])])
	return r


## The generator [param seed] draws [param what] with, salted [param salt].
static func rng(salt: String, seed: int, what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([salt, seed, what])
	return r


## Value [param v] drawn from [param r], [param names] what it may read by name.
static func drawn(v: Variant, r: RandomNumberGenerator, names := {}) -> Variant:
	if v is Array:
		return (v as Array).map(func(e: Variant) -> Variant: return drawn(e, r, names))
	if not (v is Dictionary):
		return v
	var d: Dictionary = v
	match form_of(d):
		"roll":
			var span: Array = d["roll"]
			if bool(d.get("whole", false)):
				return r.randi_range(int(span[0]), int(span[1]))
			return r.randf_range(float(span[0]), float(span[1]))
		"formula":
			return _worked(String(d["formula"]), names)
		"one_of":
			return drawn(picked(r, d["one_of"]), r, names)
		"let":
			var known := names.duplicate()
			for k: Variant in d["let"]:
				known[k] = drawn(d["let"][k], r, known)
			return drawn(d["give"], r, known)
		"drawn":
			return names[String(d["drawn"])]
		"by":
			return drawn((d["of"] as Dictionary).get(String(names[String(d["by"])])), r, names)
		"hsv":
			var c: Array = drawn(d["hsv"], r, names)
			return Color.from_hsv(fposmod(float(c[0]), 1.0), float(c[1]), float(c[2]), float(c[3]) if c.size() > 3 else 1.0)
		"rgb":
			var c: Array = drawn(d["rgb"], r, names)
			return Color(float(c[0]), float(c[1]), float(c[2]))
		"kelvin":
			return glow(float(drawn(d["kelvin"], r, names)))
		"hex":
			return "#" + (drawn(d["hex"], r, names) as Color).to_html(false)
		"pick":
			var list: Array = names[String(d["pick"])]
			return list[r.randi_range(0, list.size() - 1)]
		"mix":
			var c: Array = drawn(d["mix"], r, names)
			return _colored(c[0]).lerp(_colored(c[1]), float(c[2]))
		"shifted":
			var by: Array = drawn(d["by"], r, names)
			var from: Variant = drawn(d["shifted"], r, names)
			if from is Array:
				return (from as Array).map(func(c: Variant) -> String: return _shifted(c, by))
			return _shifted(from, by)
		"many":
			var out_of: Array = []
			for i in r.randi_range(int(d["many"][0]), int(d["many"][1])):
				out_of.append(drawn(d["of"], r, names))
			return out_of
		"safe":
			return drawn(SafeRanges.value(String(d["safe"]), d.get("part")), r, names)
		"word":
			return word(r, int(d["word"][0]), int(d["word"][1]))
		"words":
			var said := PackedStringArray()
			for w: Variant in d["words"]:
				var one: Variant = drawn(w, r, names)
				if one != null:
					said.append(String(one))
			return " ".join(said)
	var out := {}
	for k: Variant in d:
		var got: Variant = drawn(d[k], r, names)
		if got != null:
			out[k] = got
	return out


## One of [param options] (`[[value, weight], ...]`) by weight, as written.
static func picked(r: RandomNumberGenerator, options: Array) -> Variant:
	var total := 0.0
	for o: Variant in options:
		total += float((o as Array)[1])
	var x := r.randf() * total
	for o: Variant in options:
		x -= float((o as Array)[1])
		if x <= 0.0:
			return (o as Array)[0]
	return (options[options.size() - 1] as Array)[0]


## Value [param v] as a person reads it, for a file's words shown and not drawn: a range `lo..hi`, one of several each with its
## weight, a formula as written.
static func said(v: Variant) -> String:
	if v is Dictionary:
		var d: Dictionary = v
		if d.get("roll") is Array:
			var r: Array = d["roll"]
			return "%s..%s" % [Used.plain(r[0]), Used.plain(r[1])]
		if d.get("one_of") is Array:
			var out := PackedStringArray()
			for o: Variant in d["one_of"]:
				var weighed := o is Array and (o as Array).size() == 2
				out.append("%s (%s)" % [said((o as Array)[0]), Used.plain((o as Array)[1])] if weighed else said(o))
			return ", ".join(out)
		if form_of(d) == "safe":
			return said(SafeRanges.value(String(d["safe"]), d.get("part")))
		if d.has("formula"):
			return str(d["formula"])
		return JSON.stringify(d)
	return Used.plain(v)


## A made-up word of [param least] to [param most] syllables from [param r], each a consonant and a vowel, capitalized: a name
## that is nobody's and says nothing.
static func word(r: RandomNumberGenerator, least: int, most: int) -> String:
	var cons := "bcdfghklmnprstvz"
	var vow := "aeiou"
	var s := ""
	for k in r.randi_range(least, most):
		s += cons[r.randi() % cons.length()] + vow[r.randi() % vow.length()]
	return s.capitalize()


## The color of what glows at [param k] kelvin (Tanner Helland's fit to blackbody colors).
static func glow(k: float) -> Color:
	var t := k / 100.0
	var red := 1.0 if t <= 66.0 else clampf(329.698727446 * pow(t - 60.0, -0.1332047592) / 255.0, 0.0, 1.0)
	var green := clampf((99.4708025861 * log(t) - 161.1195681661) / 255.0, 0.0, 1.0) if t <= 66.0 \
		else clampf(288.1221695283 * pow(t - 60.0, -0.0755148492) / 255.0, 0.0, 1.0)
	var blue := 1.0 if t >= 66.0 \
		else (0.0 if t <= 19.0 else clampf((138.5177312231 * log(t - 10.0) - 305.0447927307) / 255.0, 0.0, 1.0))
	return Color(red, green, blue)


## Which of [constant FORMS] map [param d] is written in, "" for a plain map: one whose keys are a form's and no others.
static func form_of(d: Dictionary) -> String:
	for k: String in FORMS:
		var needs: Array = FORMS[k][0]
		var may: Array = FORMS[k][1]
		if d.has_all(needs) and d.keys().all(func(has: Variant) -> bool: return has in needs or has in may):
			return k
	return ""


## Why value [param v] cannot be drawn with [param names] known, and where in it; "" where it can.
static func why_not(v: Variant, names: PackedStringArray, at := "") -> String:
	if v is Array:
		for i in (v as Array).size():
			var why := why_not(v[i], names, "%s[%d]" % [at, i])
			if not why.is_empty():
				return why
		return ""
	if not (v is Dictionary):
		return ""
	var d: Dictionary = v
	match form_of(d):
		"roll":
			return "" if _is_span(d["roll"]) else "%s: a roll is two numbers, [least, most]" % at
		"many":
			return why_not(d["of"], names, at + ".of") if _is_span(d["many"]) \
				else "%s: how many is two numbers, [least, most]" % at
		"safe":
			if SafeRanges.row(String(d["safe"])).is_empty():
				return "%s: no range of data/safe/ is called \"%s\"" % [at, d["safe"]]
			if d.has("part") and not (_is_span(d["part"]) and float(d["part"][0]) >= 0.0 and float(d["part"][1]) <= 1.0):
				return "%s: a part of a range is two numbers, each 0 to 1" % at
			return why_not(SafeRanges.value(String(d["safe"]), d.get("part")), names, at)
		"word":
			return "" if _is_span(d["word"]) else "%s: a word is two numbers, its least and most syllables" % at
		"words":
			return why_not(d["words"], names, at + ".words") if d["words"] is Array else "%s: words is a list" % at
		"formula":
			var got := Formula.compile(String(d["formula"]), names)
			return "" if bool(got["ok"]) else "%s: %s" % [at, got["error"]]
		"one_of":
			if not (d["one_of"] is Array) or (d["one_of"] as Array).is_empty():
				return "%s: one_of is a list, [[value, weight], ...]" % at
			for o: Variant in d["one_of"]:
				if not (o is Array) or (o as Array).size() != 2 or not _is_number(o[1]):
					return "%s: each of one_of is [value, weight]" % at
				var why := why_not(o[0], names, at + ".one_of")
				if not why.is_empty():
					return why
			return ""
		"let":
			var known := names.duplicate()
			for k: Variant in d["let"]:
				var why := why_not(d["let"][k], known, "%s.%s" % [at, k])
				if not why.is_empty():
					return why
				known.append(String(k))
			return why_not(d["give"], known, at)
		"drawn", "pick":
			var named := String(d.get("drawn", d.get("pick")))
			return "" if named in names else "%s: nothing is drawn under \"%s\"" % [at, named]
		"by":
			if not (String(d["by"]) in names):
				return "%s: nothing is drawn under \"%s\"" % [at, d["by"]]
			return why_not((d["of"] as Dictionary).values(), names, at + ".of")
		"hsv", "rgb", "mix":
			var c: Variant = d.get("hsv", d.get("rgb", d.get("mix")))
			if not (c is Array) or (c as Array).size() < 3:
				return "%s: a color is three numbers, and a mix two colors and a share" % at
			return why_not(c, names, at)
		"shifted":
			var by: Variant = d["by"]
			if not (by is Dictionary) and not (by is Array and (by as Array).size() == 3):
				return "%s: a color is shifted by three numbers, its hue, strength and lightness" % at
			var why := why_not(by, names, at + ".by")
			return why if not why.is_empty() else why_not(d["shifted"], names, at + ".shifted")
	for k: Variant in d:
		if FORMS.has(k) and form_of(d).is_empty():
			return "%s: \"%s\" is written with keys that are not its own (%s)" % [at, k, ", ".join(PackedStringArray(d.keys()))]
		var why := why_not(d[k], names, "%s.%s" % [at, k])
		if not why.is_empty():
			return why
	return ""


static func _colored(v: Variant) -> Color:
	return v if v is Color else Color.html(String(v))


# Color `v` shifted by `by` (hue, strength, lightness), as eyes see all three.
static func _shifted(v: Variant, by: Array) -> String:
	var c := _colored(v)
	return "#" + Color.from_ok_hsl(fposmod(c.ok_hsl_h + float(by[0]), 1.0), clampf(c.ok_hsl_s * float(by[1]), 0.0, 1.0),
		clampf(c.ok_hsl_l * float(by[2]), 0.0, 1.0)).to_html(false)


static func _is_number(v: Variant) -> bool:
	return v is float or v is int


static func _is_span(v: Variant) -> bool:
	return v is Array and (v as Array).size() == 2 and (v as Array).all(_is_number)


static func _worked(text: String, names: Dictionary) -> float:
	_formulas_lock.lock()
	var code: Variant = _formulas.get(text)
	if code == null:
		var got := Formula.compile(text, Formula.names_in(text))
		code = got["code"]
		_formulas[text] = code
	_formulas_lock.unlock()
	return Formula.run(code, names) if not (code as Array).is_empty() else 0.0


# --- of so many ------------------------------------------------------------------------------------------

## What says which of so many a number picks ([method some_of]).
const SOME := {"salt": {"type": "text", "required": true, "blurb": "What picks them, with the show's number."},
	"share": {"type": "pair", "min": 0.0, "max": 1.0, "default": [0.0, 1.0],
		"blurb": "How many of them, between these parts of all there are."},
	"from": {"type": "whole", "default": 0, "min": 0, "blurb": "The first that may be picked, 0 up."},
	"least": {"type": "whole", "default": 0, "min": 0, "blurb": "How many at the least, where there are so many."},
	"most": {"type": "number", "default": 1.0, "min": 0.0, "max": 1.0, "blurb": "The part of them never passed."}}


## Which of [param n] things number [param seed] picks, a yes or a no each, in their order: by [param said], a `share` of them
## ([least, most]) from number `from` (0 up) on, never fewer than `least` nor more than the part `most` of those, drawn by its
## `salt`.
static func some_of(said: Dictionary, seed: int, n: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, String(said["salt"])])
	var order := range(int(said.get("from", 0)), maxi(n, int(said.get("from", 0))))
	var share := r.randf_range(float(said["share"][0]), float(said["share"][1]))
	var count := clampi(roundi(order.size() * share), mini(int(said.get("least", 0)), order.size()),
		ceili(order.size() * float(said.get("most", 1.0))))
	for i in range(order.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var held: Variant = order[i]
		order[i] = order[j]
		order[j] = held
	var picked := order.slice(0, count)
	return range(n).map(func(i: int) -> bool: return picked.has(i))


## Whether number [param seed] lets what is so [param share] of the time be, drawn by [param salt].
static func by_chance(salt: String, seed: int, share: float) -> bool:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, salt])
	return r.randf() < share

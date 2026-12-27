extends RefCounted
class_name SeededWorld

## SeededWorld - a whole world from a number, with no agent and nothing of it in code: a KIND of world is a file of
## `data/worlds/`, what it may be written as rows, and a seed draws one, a place's file (`distributions.json`) as an agent would
## have written it.
##
## A KIND ([constant SCHEMA]) says three things. `draws`: what is drawn first, each under a name of its own, in order, each
## reading those before it - the kind's defaults are the ranges written there, and nothing is ever drawn outside them. `holds`:
## what must be so between them ([constant LAW]), each a formula that is 0 or more where it is. `gives`: the place's file, every
## value of it as [Draws] has them, over those names.
##
## IN `gives`, beside [Draws]' forms: a map with `when` (a formula over the names) is left out unless it comes to more than 0; a
## row's `law` is a map, a term's name to its formula, worked in the order written, `{name}` in it the number drawn; and `warps`
## are handed on as they stand, a variant's own rolls being the place's to draw.
##
## Each name is drawn by a generator of its own, so one range changed moves no other. A world that breaks a law, or that the place
## itself refuses ([method Distribution.problems]), is drawn again from the seed's next number, [constant TRIES] at the most
## ([method made]): what was refused and why is kept, never hidden.
##
## A WORLD HAS A CODE ([method code]), its kind and its number, `village-335`: all there is of it, whoever draws it, by the build
## that said it. (Another build's kind may be written otherwise, and draw another world from the same number.)
##
## Pure, no frame and no card. Written to a folder, billed and heard by [WorldWriter]. Test: tests/world/seeded_world_unit.gd.

## What must be so of what was drawn.
const LAW := {"type": "record", "fields": {
	"what": {"type": "text", "required": true, "blurb": "What must be so, in a sentence a person reads."},
	"formula": {"type": "text", "required": true, "blurb": "Over the names drawn: 0 or more where it is so."}}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What kind of world it is."},
	"blurb": {"type": "text", "required": true, "blurb": "What a number changes in it, in a sentence a person reads."},
	"salt": {"type": "text", "required": true,
		"blurb": "What its generators are salted with: changed, every number draws another."},
	"triangles": {"type": "whole", "required": true, "min": 1000, "max": 10000000,
		"blurb": "The most triangles any moment of it may cost, shadows' too ([WorldBill]): what a machine with no graphics card can draw."},
	"stands": {"type": "map", "of": {"type": "whole", "min": 1}, "default": {},
		"blurb": "How many of a row's copies must have found room, the least, by the row's key: a village with no houses is none."},
	"draws": {"type": "map", "required": true, "of": {"type": "data"},
		"blurb": "What is drawn first, by name, in order: each a value ([Draws]) that may read those before it."},
	"holds": {"type": "list", "of": LAW, "default": [], "blurb": "What must be so between them."},
	"gives": {"type": "map", "required": true, "of": {"type": "data"},
		"blurb": "The place's file, its values over those names; `title`, `says` (what it is, in a sentence) and `environment` are the show's."}}}
## What of `gives` is the show's and not the place's.
const SHOWS := ["title", "says", "environment"]
## How many times one number is drawn before it is given up.
const TRIES := 8
const WHEN := "when"
const LAW_KEY := "law"
const AS_WRITTEN := ["warps"]


## A world drawn: its number, the draw that held (0 the first), what was drawn by name, its file and what is the show's; and
## what was refused before it, a line each. [member file] is empty where every draw was refused.
class World:
	var kind := ""
	var seed := 0
	var draw := 0
	var names := {}
	var file := {}
	var show := {}
	var refused := PackedStringArray()


## The code of world [param seed] of kind [param key].
static func code(key: String, seed: int) -> String:
	return "%s-%d" % [key, seed]


## [param text] as a code: `{kind, seed}`, or {} where it is none (a kind alone is not).
static func read_code(text: String) -> Dictionary:
	var at := text.rfind("-")
	var number := text.substr(at + 1)
	if at <= 0 or number.is_empty() or not number.is_valid_int():
		return {}
	return {"kind": text.left(at), "seed": int(number)}


## World [param seed] of kind [param key], from its draw [param from] on.
static func made(key: String, seed: int, from := 0) -> World:
	return of(Data.read("worlds", key, SCHEMA), key, seed, from)


## ...of the kind as written, [param kind].
static func of(kind: Dictionary, key: String, seed: int, from := 0) -> World:
	var out := World.new()
	out.kind = key
	out.seed = seed
	for n in range(from, TRIES):
		out.draw = n
		out.names = names_of(kind, seed, n)
		var why := broken(kind, out.names)
		if why.is_empty():
			var given := given_of(kind, out.names, seed, n)
			why = Distribution.problems(given["file"])
			if why.is_empty():
				out.file = given["file"]
				out.show = given["show"]
				return out
		for w in why:
			out.refused.append("draw %d: %s" % [n, w])
	return out


## What draw [param n] of number [param seed] draws under each of [param kind]'s names.
static func names_of(kind: Dictionary, seed: int, n := 0) -> Dictionary:
	var out := {}
	var draws: Dictionary = kind["draws"]
	for name: String in draws:
		out[name] = Draws.drawn(draws[name], _rng(kind, seed, n, name), out)
	return out


## Which of [param kind]'s laws [param names] break, a line each.
static func broken(kind: Dictionary, names: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for law: Dictionary in kind.get("holds", []):
		var by := _worked(String(law["formula"]), names)
		if by < 0.0:
			out.append("%s (short by %s)" % [law["what"], Used.plain(snappedf(-by, 0.01))])
	return out


## The place's `file` and what is the show's (`show`) as [param names] have them.
static func given_of(kind: Dictionary, names: Dictionary, seed: int, n := 0) -> Dictionary:
	var gives: Dictionary = kind["gives"]
	var file := {}
	var show := {}
	for k: String in gives:
		var got: Variant = _given(gives[k], _rng(kind, seed, n, "gives " + k), names)
		if got != null:
			(show if k in SHOWS else file)[k] = got
	# (as it is read back from its file: what is checked is what is built)
	return {"file": JSON.parse_string(JSON.stringify(file)), "show": JSON.parse_string(JSON.stringify(show))}


## What is wrong with [param kind] as written, whatever is drawn: a value that cannot be drawn, a name nothing is drawn under.
static func problems(kind: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var names := PackedStringArray()
	for name: String in kind.get("draws", {}):
		var why := Draws.why_not(kind["draws"][name], names, "draws." + name)
		if not why.is_empty():
			out.append(why)
		names.append(name)
	for law: Dictionary in kind.get("holds", []):
		var got := Formula.compile(String(law["formula"]), names)
		if not bool(got["ok"]):
			out.append("holds (%s): %s" % [law["what"], got["error"]])
	_check(kind.get("gives", {}), names, "gives", out)
	return out


static func _rng(kind: Dictionary, seed: int, n: int, what: String) -> RandomNumberGenerator:
	return Draws.rng(String(kind["salt"]), seed if n == 0 else hash([seed, n]), what)


static func _given(v: Variant, r: RandomNumberGenerator, names: Dictionary) -> Variant:
	if v is Array:
		var list := []
		for e: Variant in v:
			var got: Variant = _given(e, r, names)
			if got != null:
				list.append(got)
		return list
	if not (v is Dictionary):
		return v
	var d: Dictionary = v
	if not Draws.form_of(d).is_empty():
		return Draws.drawn(d, r, names)
	if d.has(WHEN) and _worked(String(d[WHEN]), names) <= 0.0:
		return null
	var out := {}
	for k: String in d:
		if k == WHEN:
			continue
		if k == LAW_KEY:
			out[k] = _law(d[k], names)
			continue
		var got: Variant = (d[k] as Array).duplicate(true) if k in AS_WRITTEN else _given(d[k], r, names)
		if got != null:
			out[k] = got
	return out


## A row's terms, each `{name}` in them the number drawn.
static func _law(law: Dictionary, names: Dictionary) -> Array:
	var said := {}
	for k: String in names:
		if names[k] is float or names[k] is int:
			said[k] = "(%s)" % String.num(float(names[k]), 5)
	var out := []
	for name: String in law:
		out.append({"name": name, "formula": String(law[name]).format(said)})
	return out


static func _check(v: Variant, names: PackedStringArray, at: String, out: PackedStringArray) -> void:
	if v is Array:
		for i in (v as Array).size():
			_check(v[i], names, "%s[%d]" % [at, i], out)
		return
	if not (v is Dictionary):
		return
	var d: Dictionary = v
	if not Draws.form_of(d).is_empty():
		var why := Draws.why_not(d, names, at)
		if not why.is_empty():
			out.append(why)
		return
	for k: String in d:
		var here := "%s.%s" % [at, k]
		if k == WHEN:
			var got := Formula.compile(String(d[k]), names)
			if not bool(got["ok"]):
				out.append("%s: %s" % [here, got["error"]])
		elif k == LAW_KEY:
			if not (d[k] is Dictionary):
				out.append("%s: a law is a map here, each term's name to its formula" % here)
				continue
			for term: String in d[k]:
				for m in _braced().search_all(String(d[k][term])):
					if not (m.get_string(1) in names):
						out.append("%s.%s: nothing is drawn under \"%s\"" % [here, term, m.get_string(1)])
		elif Draws.FORMS.has(k) and k not in ["of", "by"]:
			out.append("%s: \"%s\" is written with keys that are not its own" % [at, k])
		elif k not in AS_WRITTEN:
			_check(d[k], names, here, out)


static func _braced() -> RegEx:
	return RegEx.create_from_string("\\{([a-z_0-9]+)\\}")


static func _worked(text: String, names: Dictionary) -> float:
	return float(Draws.drawn({"formula": text}, null, names))

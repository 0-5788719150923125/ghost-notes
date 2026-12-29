extends RefCounted
class_name SeededWorld

## SeededWorld - a whole world from a number, with no agent and nothing of it in code: a KIND of world is a file of
## `data/worlds/`, what it may be written as rows, and a seed draws one, the file of a step of an episode as an agent would have
## written it: a place's (`distributions.json`), a set's (`table.json`).
##
## A KIND ([constant SCHEMA]) says three things. `draws`: what is drawn first, each under a name of its own, in order, each
## reading those before it - the kind's defaults are the ranges written there, and nothing is ever drawn outside them. `holds`:
## what must be so between them ([constant LAW]), each a formula that is 0 or more where it is. `gives`: the file, every value of
## it as [Draws] has them, over those names. Which `format` it is shown in and which `step` of an episode its file is are its own
## to say; and it `brings` props that ship, each put in the file whole ([method ThingLibrary.put_on]), as a person's "+ Add" does.
##
## A KIND MAY BE MADE OF PARTS, so what differs is which pieces came together and not only their numbers: each of its `parts`
## draws one file of `data/world_parts/` ([constant PIECE]) - the plan of its streets, what is built, its country, its light, what
## lives there, how it is seen - and any of one goes with any of another. A part has draws, laws and a share of the file like a
## kind's, laid over what is there ([method joined]): A ROW TWO PARTS WRITE UNDER ONE KEY IS ONE ROW, the streets' plan giving
## where its things go and the buildings what they are. A name drawn already stands, so a kind sets what its parts would else
## draw. What is known to hold up is a range of `data/safe/` by name ([SafeRanges]), and a part draws from those.
##
## IN `gives`, beside [Draws]' forms: a map with `when` (a formula over the names) is left out unless it comes to more than 0; a
## row's `law` is a map, a term's name to its formula, worked in the order written, `{name}` in it the number drawn; and `warps`
## are handed on as they stand, a variant's own rolls being the place's to draw.
##
## Each name is drawn by a generator of its own, so one range changed moves no other. A world that breaks a law, or that the place
## itself refuses ([method Distribution.problems]), is drawn again from the seed's next number, [constant TRIES] at the most
## ([method made]): what was refused and why is kept, never hidden.
##
## A WORLD HAS A CODE ([method code]), twelve letters and digits, `7KQ2-M9XD-4TVA`: its kind, its number, how its kind was written
## and a check, packed and mixed so that no two look alike. It is all there is of the world, whoever draws it. A mistyped one is
## told from one whose kind is now written otherwise ([method version]), which would draw another world and is refused; the
## engine's own code under it is not in it, so only the build that said a code is sure to draw the same place, to the byte.
##
## Pure, no frame and no card. Written to a folder, billed and heard by [WorldWriter]. Test: tests/world/seeded_world_unit.gd.

## What a kind is where it says nothing: a place, shown as a city is. Said in a kind's version only where it is otherwise.
const FORMAT := "city"
const STEP := "distribution"
const PLACE := {"format": FORMAT, "step": STEP, "brings": [], "parts": []}
## What must be so of what was drawn.
const LAW := {"type": "record", "fields": {
	"what": {"type": "text", "required": true, "blurb": "What must be so, in a sentence a person reads."},
	"formula": {"type": "text", "required": true, "blurb": "Over the names drawn: 0 or more where it is so."}}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What kind of world it is."},
	"blurb": {"type": "text", "required": true, "blurb": "What a number changes in it, in a sentence a person reads."},
	"salt": {"type": "text", "required": true,
		"blurb": "What its generators are salted with: changed, every number draws another."},
	"triangles": {"type": "whole", "default": 0, "min": 0, "max": 10000000,
		"blurb": "The most triangles any moment of it may cost, shadows' too ([WorldBill]): what a machine with no graphics card can draw (0: not counted)."},
	"format": {"type": "ref", "to": "formats", "default": FORMAT, "blurb": "The format it is shown in."},
	"step": {"type": "key", "default": STEP, "blurb": "The step of an episode its file is, by its pipeline's key."},
	"brings": {"type": "list", "of": {"type": "data"}, "default": [],
		"blurb": "The things that stand in it, each a value: a map with its `prop` (a name of data/props/) and what is written of it there."},
	"parts": {"type": "list", "of": {"type": "data"}, "default": [],
		"blurb": "What it is made of beside itself, in order: each a value that draws the name of a file of data/world_parts/, or nothing."},
	"same_as": {"type": "list", "of": {"type": "whole"}, "default": [],
		"blurb": "The versions of it before this one that drew the same places: their codes are still read."},
	"stands": {"type": "map", "of": {"type": "whole", "min": 1}, "default": {},
		"blurb": "How many of a row's copies must have found room, the least, by the row's key: a village with no houses is none."},
	"draws": {"type": "map", "required": true, "of": {"type": "data"},
		"blurb": "What is drawn first, by name, in order: each a value ([Draws]) that may read those before it."},
	"holds": {"type": "list", "of": LAW, "default": [], "blurb": "What must be so between them."},
	"gives": {"type": "map", "required": true, "of": {"type": "data"},
		"blurb": "The place's file, its values over those names; `title`, `says` (what it is, in a sentence) and `environment` are the show's."}}}
## A part a kind may be made of (a file of `data/world_parts/`).
const PIECE := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is."},
	"blurb": {"type": "text", "required": true, "blurb": "What it brings to a world, in a sentence a person reads."},
	"draws": {"type": "map", "default": {}, "of": {"type": "data"},
		"blurb": "What it draws, by name, in order, over the names drawn before it: a name drawn already stands."},
	"holds": {"type": "list", "of": LAW, "default": [], "blurb": "What must be so of it."},
	"stands": {"type": "map", "of": {"type": "whole", "min": 1}, "default": {},
		"blurb": "How many of a row's copies must have found room, the least, by the row's key."},
	"gives": {"type": "map", "default": {}, "of": {"type": "data"}, "blurb": "Its share of the world's file."}}}
## What of `gives` is the show's and not the place's.
const SHOWS := ["title", "says", "environment"]
## How many times one number is drawn before it is given up.
const TRIES := 8
## A code's letters and digits (none that is taken for another), how many it has, and how many bits of it are its number, and each
## of its kind, its kind's version and its check.
const ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const LETTERS := 12
const SEED_BITS := 30
const PART := 10
const SEEDS := 1 << SEED_BITS
const WHEN := "when"
const LAW_KEY := "law"
const AS_WRITTEN := ["warps"]


static var _versions := {}           # a kind -> its version: its files are read once, so it is worked out once
static var _lock := Mutex.new()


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
	## The parts it is made of, by their files' names; and how many of each row must have found room.
	var parts := PackedStringArray()
	var stands := {}


## The code of world [param seed] (1 to under [constant SEEDS]) of kind [param key].
static func code(key: String, seed: int) -> String:
	var held := (_sum(key, PART) << (SEED_BITS + PART)) | (seed << PART) | version(key)
	var check := _sum(str(held), PART)
	var left := (check << (SEED_BITS + 2 * PART)) | (held ^ _sum("mixed %d" % check, SEED_BITS + 2 * PART))
	var out := ""
	for i in LETTERS:
		out = ALPHABET[left & 31] + ("-" if i > 0 and i % 4 == 0 else "") + out
		left >>= 5
	return out


## The code in [param text] - alone, its dashes there or not, or the last in a line that says it, as a release's command does:
## `{kind, seed}`, or {} where there is none this build can draw ([method code_fault] says why).
static func read_code(text: String) -> Dictionary:
	var got := _unpacked(text)
	return {"kind": got["kind"], "seed": got["seed"]} if bool(got.get("same", false)) else {}


## Why [param text] says no world this build can draw, in a sentence for the person who pasted it; "" where it does.
static func code_fault(text: String) -> String:
	var got := _unpacked(text)
	if got.is_empty():
		return "That is no world's code: twelve letters and digits, like %s." % code(kinds(FORMAT, STEP)[0], 335)
	if not bool(got["whole"]):
		return "That code is mistyped somewhere: one of its letters or digits is not the one it was given with."
	if String(got["kind"]).is_empty():
		return "That code is of a kind of world this version of %s does not have. Update it, and paste the code again." \
			% Boot.NAME
	if not bool(got["same"]):
		return "That code is from another version of %s, which drew this kind of world otherwise: here it would be another place." \
			% Boot.NAME
	return ""


## The number [param words] stand for, where a world is asked for by them: a number in range is itself, anything else is hashed,
## and nothing is a number nobody has seen.
static func seed_of(words: String) -> int:
	var said := words.strip_edges()
	if said.is_empty():
		said = Crypto.new().generate_random_bytes(16).hex_encode()
	elif said.is_valid_int() and int(said) > 0 and int(said) < SEEDS:
		return int(said)
	return maxi(1, _sum(said, SEED_BITS))


## The kinds whose file is step [param step] of a show in format [param format], in order.
static func kinds(format: String, step: String) -> PackedStringArray:
	var out := PackedStringArray()
	for key in Data.keys("worlds"):
		var kind := Data.read("worlds", key, SCHEMA)
		if String(kind["format"]) == format and String(kind["step"]) == step:
			out.append(key)
	return out


## Step [param step] of an episode in format [param format] as number [param seed] draws it, by the first kind there is of it, and
## `beside` it how it was drawn ([method record]): what a step `keeps` ([Pipeline] `world_drawn`). Null where there is no kind of
## it.
static func drawn(format: Variant, step: Variant, seed: Variant) -> Variant:
	var of_it := kinds(str(format), str(step))
	if of_it.is_empty():
		return null
	var world := made(of_it[0], seed_of(str(seed)))
	return {"keeps": world.file, "beside": {EpisodeUsed.WORLD: record(world)}} if not world.file.is_empty() \
		else null


## How [param world] was drawn, as it is kept beside it and shown on its episode's entry ([method EpisodeUsed.world]).
static func record(world: World) -> Dictionary:
	return {"code": code(world.kind, world.seed), "build": String(AppUpdate.build_info().get("commit", "")), "kind": world.kind,
		"seed": world.seed, "draw": world.draw, "title": world.show.get("title", ""), "says": world.show.get("says", ""),
		"parts": Array(world.parts), "drawn": world.names, "refused": Array(world.refused),
			"at": int(Time.get_unix_time_from_system())}


## Which kind of place world [param seed] is where any will do.
static func kind_of(seed: int) -> String:
	var places := kinds(FORMAT, STEP)
	return places[_sum("kind %d" % seed, SEED_BITS) % places.size()]


## How kind [param key] is written, as a number under 1024: another once anything it draws by is changed, its words aside.
static func version(key: String) -> int:
	_lock.lock()
	var held: Variant = _versions.get(key)
	_lock.unlock()
	if held != null:
		return held
	var kind := Data.read("worlds", key, SCHEMA).duplicate()
	kind.erase("label")
	kind.erase("blurb")
	kind.erase("same_as")
	for k: String in PLACE:
		if kind[k] == PLACE[k]:
			kind.erase(k)
	var said := JSON.stringify(kind)
	var ranges := SafeRanges.named_in(kind)
	for name in parts_in(kind):
		var piece := piece_of(name).duplicate()
		piece.erase("label")
		piece.erase("blurb")
		said += JSON.stringify(piece)
		ranges = SafeRanges.named_in(piece, ranges)
	ranges.sort()
	for name in ranges:
		said += name + JSON.stringify(SafeRanges.row(name).get("value"))
	var out := _sum(said, PART)
	_lock.lock()
	_versions[key] = out
	_lock.unlock()
	return out


# What the code in [param text] holds: `{whole, kind, seed, same}`, its kind "" for one this build has not; {} for no code at all.
static func _unpacked(text: String) -> Dictionary:
	var said := text.strip_edges().to_upper()
	var bare := said.replace("-", "").replace(" ", "")
	if not RegEx.create_from_string("^[0-9A-Z]{%d}$" % LETTERS).search(bare):
		var found := RegEx.create_from_string("(?<![0-9A-Z-])[0-9A-Z]{4}-[0-9A-Z]{4}-[0-9A-Z]{4}(?![0-9A-Z-])").search_all(said)
		if found.is_empty():
			return {}
		bare = found[-1].get_string().replace("-", "")
	# (letters taken for digits, as they are read aloud or copied by hand)
	bare = bare.replace("O", "0").replace("I", "1").replace("L", "1")
	var all := 0
	for c in bare:
		var at := ALPHABET.find(c)
		if at < 0:
			return {"whole": false}
		all = (all << 5) | at
	var check := all >> (SEED_BITS + 2 * PART)
	var held := (all & ((1 << (SEED_BITS + 2 * PART)) - 1)) ^ _sum("mixed %d" % check, SEED_BITS + 2 * PART)
	if _sum(str(held), PART) != check:
		return {"whole": false}
	for key in Data.keys("worlds"):
		if _sum(key, PART) == held >> (SEED_BITS + PART):
			return {"whole": true, "kind": key, "seed": (held >> PART) & (SEEDS - 1),
				"same": _draws_as(key, held & ((1 << PART) - 1))}
	return {"whole": true, "kind": "", "seed": 0, "same": false}


# Whether kind [param key] draws what its version [param was] drew.
static func _draws_as(key: String, was: int) -> bool:
	return version(key) == was or (Data.read("worlds", key, SCHEMA)["same_as"] as Array).any(func(v: Variant) -> bool: return int(v) == was)


static func _sum(text: String, bits: int) -> int:
	return text.sha256_text().left(15).hex_to_int() & ((1 << bits) - 1)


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
		out.parts = PackedStringArray()
		out.names = names_of(kind, seed, n, out.parts)
		out.stands = (kind.get("stands", {}) as Dictionary).duplicate()
		var why := broken(kind, out.names)
		for name in out.parts:
			why.append_array(broken(piece_of(name), out.names))
			out.stands.merge(piece_of(name)["stands"], true)
		if why.is_empty():
			var given := given_of(kind, out.names, seed, n, out.parts)
			# (any other step's reader makes what it is given safe, and refuses nothing)
			why = Distribution.problems(given["file"]) if String(kind.get("step", STEP)) == STEP else PackedStringArray()
			if why.is_empty():
				out.file = given["file"]
				out.show = given["show"]
				return out
		for w in why:
			out.refused.append("draw %d: %s" % [n, w])
	return out


## What draw [param n] of number [param seed] draws under each of [param kind]'s names, and its parts', which are told in
## [param parts], each once.
static func names_of(kind: Dictionary, seed: int, n := 0, parts := PackedStringArray()) -> Dictionary:
	var out := {}
	_draw_names(kind, kind["draws"], seed, n, out)
	var slots: Array = kind.get("parts", [])
	for i in slots.size():
		var name: Variant = Draws.drawn(slots[i], _rng(kind, seed, n, "part %d" % i), out)
		if name is String and not parts.has(name) and Data.has("world_parts", name):
			parts.append(name)
			_draw_names(kind, piece_of(name)["draws"], seed, n, out)
	return out


static func _draw_names(kind: Dictionary, draws: Dictionary, seed: int, n: int, out: Dictionary) -> void:
	for name: String in draws:
		if not out.has(name):
			out[name] = Draws.drawn(draws[name], _rng(kind, seed, n, name), out)


## Part [param name], a file of `data/world_parts/`.
static func piece_of(name: String) -> Dictionary:
	return Data.read("world_parts", name, PIECE)


## Every part [param kind] may draw, each once.
static func parts_in(kind: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for slot: Variant in kind.get("parts", []):
		for name: Variant in _options(slot, kind):
			if name is String and not out.has(name):
				out.append(name)
	return out


# What part a slot's value [param v] may come to: names, and null where it may come to nothing.
static func _options(v: Variant, kind: Dictionary) -> Array:
	if v == null:
		return [null]
	if v is String:
		return [v]
	if not v is Dictionary:
		return []
	var out := []
	match Draws.form_of(v):
		"one_of":
			for o: Array in v["one_of"]:
				out.append_array(_options(o[0], kind))
		"by":
			for o: Variant in (v["of"] as Dictionary).values():
				out.append_array(_options(o, kind))
		"let":
			out = _options(v["give"], kind)
		"drawn":
			out = _options((kind["draws"] as Dictionary).get(v["drawn"]), kind)
	return out


## Which of [param kind]'s laws [param names] break, a line each.
static func broken(kind: Dictionary, names: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for law: Dictionary in kind.get("holds", []):
		var by := _worked(String(law["formula"]), names)
		if by < 0.0:
			out.append("%s (short by %s)" % [law["what"], Used.plain(snappedf(-by, 0.01))])
	return out


## The place's `file` and what is the show's (`show`) as [param names] have them, its parts [param parts] laid over it in order.
static func given_of(kind: Dictionary, names: Dictionary, seed: int, n := 0, parts := PackedStringArray()) -> Dictionary:
	var all := {}
	var gives: Dictionary = kind["gives"]
	for k: String in gives:
		var got: Variant = _given(gives[k], _rng(kind, seed, n, "gives " + k), names)
		if got != null:
			all[k] = got
	for name in parts:
		gives = piece_of(name)["gives"]
		for k: String in gives:
			var got: Variant = _given(gives[k], _rng(kind, seed, n, "gives %s %s" % [name, k]), names)
			if got != null:
				all[k] = joined(all[k], got) if all.has(k) else got
	var file := {}
	var show := {}
	for k: String in all:
		(show if k in SHOWS else file)[k] = all[k]
	file = _brought(kind, file, seed, n, names)
	# (as it is read back from its file: what is checked is what is built)
	return {"file": JSON.parse_string(JSON.stringify(file)), "show": JSON.parse_string(JSON.stringify(show))}


## [param over] laid over [param under]: maps name by name; lists of maps one after the other, those of one `key` (a row, a
## course, a camera's way) or one `name` (a law's term) made one where the first of them stands; anything else is [param over].
static func joined(under: Variant, over: Variant) -> Variant:
	if under is Dictionary and over is Dictionary:
		var out := (under as Dictionary).duplicate()
		for k: Variant in over:
			out[k] = joined(out[k], over[k]) if out.has(k) else over[k]
		return out
	if not (under is Array and over is Array) or not (over as Array).all(func(e: Variant) -> bool: return e is Dictionary) \
			or not (under as Array).all(func(e: Variant) -> bool: return e is Dictionary):
		return over
	var out := (under as Array).duplicate()
	for e: Dictionary in over:
		var by := "key" if e.has("key") else "name"
		var at := -1
		for i in out.size():
			if e.has(by) and (out[i] as Dictionary).get(by) == e[by]:
				at = i
		if at < 0:
			out.append(e)
		else:
			out[at] = joined(out[at], e)
	return out


# [param file] with each of the props [param kind] brings standing in it, what is written of one over the prop's own. Each is
# drawn by a generator of its own.
static func _brought(kind: Dictionary, file: Dictionary, seed: int, n: int, names: Dictionary) -> Dictionary:
	var out := file
	var brings: Array = kind.get("brings", [])
	for i in brings.size():
		var got: Variant = _given(brings[i], _rng(kind, seed, n, "brings %d" % i), names)
		if not got is Dictionary:
			continue
		var said: Dictionary = got
		var prop := PropMakes.shipped("res://data/props/%s.prop.json" % said["prop"])
		if prop.is_empty():
			continue
		out = ThingLibrary.put_on(out, prop, null)
		said.erase("prop")
		((out["things"] as Array)[-1] as Dictionary).merge(said, true)
	return out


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
	_check(kind.get("brings", []), names, "brings", out)
	# (a part may read what the kind draws, and what every part that may stand in a slot before its own does)
	var slots: Array = kind.get("parts", [])
	for i in slots.size():
		var at := "parts[%d]" % i
		var why := Draws.why_not(slots[i], names, at)
		if not why.is_empty():
			out.append(why)
			continue
		var shared: Array = []
		var first := true
		for name: Variant in _options(slots[i], kind):
			if name != null and not Data.has("world_parts", name):
				out.append("%s: no part of data/world_parts/ is called \"%s\"" % [at, name])
				continue
			var own: Array = (piece_of(name)["draws"] as Dictionary).keys() if name != null else []
			shared = own if first else shared.filter(func(k: String) -> bool: return own.has(k))
			first = false
			if name != null:
				for w in _piece_problems(piece_of(name), names):
					out.append("%s: %s" % [name, w])
		for k: String in shared:
			if not names.has(k):
				names.append(k)
	return out


static func _piece_problems(piece: Dictionary, known: PackedStringArray) -> PackedStringArray:
	var alone := piece.duplicate()
	var draws := {}
	for name in known:
		draws[name] = 0
	draws.merge(piece["draws"])
	alone["draws"] = draws
	return problems(alone)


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
		var got: Variant = SafeRanges.plain(d[k]) if k in AS_WRITTEN else _given(d[k], r, names)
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

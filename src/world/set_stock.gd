extends RefCounted
class_name SetStock

## SetStock - what may stand about in a set (the `things` of data/sets/, [Sets]), and which of it does: drawn from a number by
## each kind's weight ([method drawn]), or chosen ([method chosen]). Each is its role's shipped prop ([PropMakes], the kind its
## role) with what its row says of it: its faces worded from the number (`says`), several of it laid closed in a pile (`stack`,
## [method Stacked.shut]), something written on it (`writes`). A prop kept in the library may play it ([method played]), or stand
## there as itself ([constant KEPT]).
##
## A thing is `{kind, thing, materials}`, made safe ([method Props.sanitize]), and `writing` (`{text, hand}`) where it is written
## on; it is placed and built by another ([DressedTop]).
##
## Pure. Test: tests/world/dressed_top_unit.gd, tests/legacy/bespoke/desk_books_unit.gd.

## A prop kept in the library standing there as itself: its key among the things, `kept:` and the library's own key for it
## ([LibraryProps]).
const KEPT := "kept:"
## The color a thing is made safe in where it names none.
const PLAIN: Array = ["#888888"]

## The things it may have, by kind ([constant Sets.SCHEMA]), and the file of data/draws/ what is drawn of them is written in.
var things: Dictionary = {}
var draws := ""


func _init(of_things: Dictionary, of_draws: String) -> void:
	things = of_things
	draws = of_draws


## What is known of thing [param kind]: its row, or a kept prop's ([constant KEPT]) - placed by what it is built as, set back
## where it stands tall and lit where it has a wick; {} for neither.
func row_of(kind: String) -> Dictionary:
	if things.has(kind):
		return things[kind]
	if kind.begins_with(KEPT) and kind.length() > KEPT.length():
		return {"label": kind.substr(KEPT.length()), "blurb": "A prop from your library, standing on the desk as it was kept.",
			"tall": false, "weight": 0.0, "kept": true}
	return {}


## Whether thing [param kind] lies under the work rather than beside it.
func is_layer(kind: String) -> bool:
	return bool(row_of(kind).get("layer", false))


## What thing [param kind] is written as for number [param seed]: `{things, materials}`, its role's prop with its faces worded
## (never a name kept in the prop) or laid closed in its pile; nothing for a role with none of its own.
func spec_of(kind: String, seed: int) -> Dictionary:
	var own := PropMakes.own_of(kind)
	if own.is_empty():
		return {"things": [], "materials": {}}
	var row: Dictionary = things.get(kind, {})
	if row.has("stack"):
		return stacked(kind, own["thing"], own["materials"], seed, false)
	var says: Dictionary = row.get("says", {})
	var words := {}
	for face: String in says:
		words[face] = Draws.of(draws, String(says[face]), seed)
	return {"things": [FaceWords.worded(own["thing"], words, words.keys())], "materials": own["materials"]}


## Make [param thing] with its [param materials] (as written) laid closed as thing [param kind]'s pile for number [param seed]
## ([method Stacked.shut]), worn as [param kept] on the one at the top where it is a kept one: `{things, materials}`.
func stacked(kind: String, thing: Dictionary, materials: Dictionary, seed: int, kept: bool) -> Dictionary:
	var stack: Dictionary = (things.get(kind, {}) as Dictionary)["stack"]
	var role: Dictionary = PropMakes.ROLES[kind]
	return Stacked.shut(thing, materials, role["folds"], role["faces"], Draws.of(draws, String(stack["draws"]), seed),
		float(stack["most"]), kept)


## Those the light [param mood] burns ([constant Surroundings.LIGHTS]' `candles`): as many as it says, each a kind that `burns`,
## as often as that says.
func burning(seed: int, mood: String) -> Array:
	var weights: Array = []
	for k: String in things:
		if float((things[k] as Dictionary).get("burns", 0.0)) > 0.0:
			weights.append([k, float(things[k]["burns"])])
	if weights.is_empty():
		return []
	var r := Draws.rng_of(draws, seed, "candles")
	var span: Array = (Surroundings.LIGHTS[mood] as Dictionary)["candles"]
	var out: Array = []
	for i in r.randi_range(int(span[0]), int(span[1])):
		_add(out, String(Draws.picked(r, weights)), seed)
	return out


## Those that throw a light of their own (`shines`), each once.
func shining(seed: int) -> Array:
	var out: Array = []
	for k: String in things:
		if bool((things[k] as Dictionary).get("shines", false)):
			_add(out, k, seed)
	return out


## Those number [param seed] has lying about: as many as [param fills] draws (`[[count, weight], ...]`), each kind as often as its
## `weight`, once but for one that may lie there `twice`.
func drawn(seed: int, fills: Array) -> Array:
	var r := Draws.rng_of(draws, seed, "things")
	var n := int(Draws.picked(r, fills))
	var weights: Array = []
	for k: String in things:
		if float((things[k] as Dictionary)["weight"]) > 0.0:
			weights.append([k, float((things[k] as Dictionary)["weight"])])
	var out: Array = []
	var had := {}
	for i in n:
		var kind := String(Draws.picked(r, weights))
		if had.has(kind) and not bool((things[kind] as Dictionary).get("twice", false)):
			continue
		had[kind] = true
		_add(out, kind, seed)
	return out


## Those chosen ([param kinds], keys of [member things] but for what lies under the work): each once, in [member things]' order,
## what burns first, then each kept prop named among them as the library has it. In a light that `leads` ([constant
## Surroundings.LIGHTS]) with nothing chosen that burns, the kind burning oftenest is set down, since the work would have no light
## of its own. One that `writes` carries [param words] on it in [param hand].
func chosen(seed: int, mood: String, kinds: Array, words := "", hand := "") -> Array:
	var want := {}
	var lit := false
	for k: Variant in kinds:
		var row: Dictionary = things.get(String(k), {})
		if not row.is_empty() and not bool(row.get("layer", false)):
			want[String(k)] = true
			lit = lit or bool(row.get("lit", false))
	if bool((Surroundings.LIGHTS[mood] as Dictionary)["leads"]) and not lit:
		var most := ""
		for k: String in things:
			if float((things[k] as Dictionary).get("burns", 0.0)) > float((things.get(most, {}) as Dictionary).get("burns", 0.0)):
				most = k
		if not most.is_empty():
			want[most] = true
	var out: Array = []
	for burns: bool in [true, false]:
		for kind: String in things:
			if not want.has(kind) or bool((things[kind] as Dictionary).get("lit", false)) != burns:
				continue
			if _add(out, kind, seed) and not words.is_empty() and (things[kind] as Dictionary).has("writes"):
				(out[-1] as Dictionary)["writing"] = {"text": words, "hand": Handwriting.of(hand)}
	var had := {}
	for k: Variant in kinds:
		var kind := String(k)
		if had.has(kind) or not bool(row_of(kind).get("kept", false)):
			continue
		had[kind] = true
		var e := ThingLibrary.read(kind.substr(KEPT.length()))
		if not e.is_empty():
			_safe(out, kind, {"things": [e["thing"]], "materials": e["materials"]})
	return out


func _add(out: Array, kind: String, seed: int) -> bool:
	return _safe(out, kind, spec_of(kind, seed))


static func _safe(out: Array, kind: String, spec: Dictionary) -> bool:
	var safe := Props.sanitize(spec, PLAIN)
	if (safe["things"] as Array).is_empty():
		return false
	out.append({"kind": kind, "thing": (safe["things"] as Array)[0], "materials": safe["materials"]})
	return true


## [param of_things] each played by the prop [param makes] keeps for its kind (`{kind: {kept: name}}`): its parts and materials
## the kept one's, its kind and writing its own, a pile's the kept make laid closed. A name the library lacks, or a make that
## cannot play the role ([method PropMakes.fits]), is the set's own.
func played(of_things: Array, makes: Dictionary, seed: int) -> Array:
	if makes.is_empty():
		return of_things
	var out: Array = []
	for entry: Dictionary in of_things:
		var kind := String(entry.get("kind", ""))
		var m: Variant = makes.get(kind)
		var e := ThingLibrary.read(String((m as Dictionary).get("kept", ""))) if m is Dictionary else {}
		if not e.is_empty() and PropMakes.ROLES.has(kind) and not PropMakes.fits(kind, e["thing"]):
			e = {}
		if not e.is_empty():
			var spec := {"things": [e["thing"]], "materials": e["materials"]}
			if (things.get(kind, {}) as Dictionary).has("stack"):
				spec = stacked(kind, e["thing"], e["materials"], seed, true)
			var safe := Props.sanitize(spec, PLAIN)
			if not (safe["things"] as Array).is_empty():
				entry = entry.duplicate()
				entry["thing"] = (safe["things"] as Array)[0]
				entry["materials"] = safe["materials"]
		out.append(entry)
	return out


## The kept props that play its things in [param makes] (a note's, `{kind: {kept: name, v: version}}`), and [param also] that play
## what they stand on; any other dropped.
func makes_of(makes: Dictionary, also: String) -> Dictionary:
	var out := {}
	for k: Variant in makes:
		var c: Variant = makes[k]
		if (things.has(String(k)) or String(k) == also) and c is Dictionary and (c as Dictionary).get("kept") is String \
				and not String(c["kept"]).strip_edges().is_empty():
			out[String(k)] = {"kept": String(c["kept"])}
			if (c as Dictionary).get("v") is String:
				out[String(k)]["v"] = String(c["v"])
	return out


## [param kinds] (any order) each once, its own in [member things]' order, then the kept props in theirs.
func in_order(kinds: Array) -> Array:
	var out: Array = []
	for k: String in things:
		if kinds.has(k):
			out.append(k)
	for k: Variant in kinds:
		if not things.has(k) and not out.has(k):
			out.append(k)
	return out

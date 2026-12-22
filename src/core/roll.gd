extends RefCounted
class_name Roll

## Roll - a thing's properties as a person tunes them: each a field row (SchemaForm's shape - `label`, `blurb`, `type`, `default`,
## `min`/`max`/`step` or `options`), and the ones a person never set drawn from the thing's own number inside the field's `roll`,
## so a new number is another variant of the same thing, never a wild one. A field set is pinned and no roll moves it; unset, it
## is the number's again ([SchemaForm] shows it with no ↺). A field with no `roll` is its `default` until set.
##
## `roll` is `[least, most]` for a number, a list of the choices drawn among for a `choice` or a `color`, or a chance for a
## `toggle`. Pure: the same fields, set values and number give the same values on any machine. A draw that must stay put as a list
## of choices grows - a code kept for later, a row added - is [method pick] and [method rng], keyed by name and salt.


## The most characters a value in words keeps ([method clean]).
const TEXT_MOST := 200


## Whether [param v] is a range written in data, `{"roll": [lo, hi]}` (two numbers): what a value draws from once per instance
## ([method Storyboard.sample]).
static func is_range(v: Variant) -> bool:
	if not (v is Dictionary) or (v as Dictionary).size() != 1 or not ((v as Dictionary).get("roll") is Array):
		return false
	var r: Array = v["roll"]
	return r.size() == 2 and (r[0] is float or r[0] is int) and (r[1] is float or r[1] is int)


## A new number for a thing, to draw its unset fields from: under [param most].
static func fresh(most := 1000000) -> int:
	return randi() % most


## A number in [0, 1) for [param seed] and [param salt], the same on any machine and any engine (a SHA-256, not the
## engine's own hash).
static func unit(seed: int, salt: String) -> float:
	return float(("%d|%s" % [seed, salt]).sha256_text().substr(0, 8).hex_to_int()) / 4294967296.0


## A generator for [param seed] and [param salt], as [method unit] keys it: each thing drawn from a salt of its own, so a
## draw added never moves another.
static func rng(seed: int, salt: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = ("%d|%s" % [seed, salt]).sha256_text().substr(0, 15).hex_to_int()
	return r


## THE CHOICE AMONG NAMES THAT A NEW NAME NEVER RESHUFFLES: each of [param names] scored by itself ([method unit] of
## [param seed], [param salt] and the name), the highest taken - so a name added takes only the draws it wins and every
## other keeps its own, as the show picks its scenes. Null for none.
static func pick(names: Array, seed: int, salt: String) -> Variant:
	return pick_weighted(names, {}, seed, salt)


## [method pick] with a weight a name ([param weights]: name -> weight, 1 where it has none, 0 never): a name twice as
## heavy wins about twice as often (Efraimidis-Spirakis: each name's [method unit] raised to one over its weight), and
## still a name added takes only the draws it wins. With no weights it is [method pick]. Null for none.
static func pick_weighted(names: Array, weights: Dictionary, seed: int, salt: String) -> Variant:
	var best: Variant = null
	var top := -INF
	for n: Variant in names:
		var w := float(weights.get(n, 1.0))
		if w <= 0.0:
			continue
		var score := log(maxf(unit(seed, salt + "|" + str(n)), 1e-12)) / w
		if score > top:
			top = score
			best = n
	return best


## Every field of [param fields] for a thing of number [param seed] with [param set] pinned: what is set where it is, the rest
## drawn ([method drawn]).
static func values(fields: Dictionary, set: Dictionary, seed: int) -> Dictionary:
	var out := {}
	for k: Variant in fields:
		out[k] = set[k] if set.has(k) else drawn(fields[k], String(k), seed)
	return out


## Every field of [param fields] for a thing kept as [param spec] - `{seed, <its fields set>}` - that is its own until it is
## rolled: with no `seed`, each field not set its `default`; with one, drawn by it ([method values]). What is set is set either
## way.
static func own_or_drawn(fields: Dictionary, spec: Dictionary) -> Dictionary:
	var set := spec.duplicate()
	set.erase("seed")
	if typeof(spec.get("seed")) in [TYPE_INT, TYPE_FLOAT]:
		return values(fields, set, int(spec["seed"]))
	var out := {}
	for k: Variant in fields:
		out[k] = set[k] if set.has(k) else (fields[k] as Dictionary).get("default")
	return out


## [param fields] as [method own_or_drawn] shows them for [param spec]: each unset field's `default` what it is now - [SchemaForm]
## shows it dimmed.
static func shown_for(fields: Dictionary, spec: Dictionary) -> Dictionary:
	var now := own_or_drawn(fields, spec)
	var out := {}
	for k: Variant in fields:
		var row: Dictionary = (fields[k] as Dictionary).duplicate()
		if not spec.has(k):
			row["default"] = now[k]
		out[k] = row
	return out


## [param raw] made safe as a thing kept by [method own_or_drawn]: its `seed` where it has one, and what it sets of [param fields]
## ([method clean]).
static func clean_spec(fields: Dictionary, raw: Variant) -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	var out := clean(fields, d)
	if typeof(d.get("seed")) in [TYPE_INT, TYPE_FLOAT]:
		out["seed"] = int(d["seed"])
	return out


## Field [param row] (named [param key]) as the number [param seed] draws it inside its `roll`, or its `default` where it has
## none. A number's `roll` is `[least, most]` or `[least, most, grid]`: drawn on its grid, else on the row's own `step` - never a
## step its type gives, so a type's step changed moves how a slider steps and never what a seed draws.
static func drawn(row: Dictionary, key: String, seed: int) -> Variant:
	var roll: Variant = row.get("roll")
	if roll == null:
		return row.get("default")
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, key])
	var f := Types.resolve(row)
	match String(f.get("control", "")):
		"number", "seed":
			if roll is Array and (roll as Array).size() >= 2:
				if bool(f.get("whole", false)):
					return r.randi_range(int(roll[0]), int(roll[1]))
				var v := r.randf_range(float(roll[0]), float(roll[1]))
				return snappedf(v, float(roll[2]) if (roll as Array).size() > 2 else float(row.get("step", 0.01)))
		"choice", "color":
			if roll is Array and not (roll as Array).is_empty():
				return (roll as Array)[r.randi() % (roll as Array).size()]
		"toggle":
			return r.randf() < float(roll)
	return row.get("default")


## [param fields] with each unset field's `default` what the number [param seed] draws it as: what [SchemaForm] shows for a
## field [param set] does not pin.
static func shown(fields: Dictionary, set: Dictionary, seed: int) -> Dictionary:
	var out := {}
	for k: Variant in fields:
		var row: Dictionary = (fields[k] as Dictionary).duplicate()
		if not set.has(k):
			row["default"] = drawn(fields[k], String(k), seed)
		out[k] = row
	return out


## What [param raw] sets of [param fields], made safe: a number held to its field's bounds (a whole one for `whole`), a choice its
## field offers, a color as `#rrggbb`, a switch a bool, words on one line no longer than [constant TEXT_MOST]; anything else, and
## any key with no field, left out.
static func clean(fields: Dictionary, raw: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in raw:
		if not fields.has(k):
			continue
		var row := Types.resolve(fields[k] as Dictionary)
		var v: Variant = raw[k]
		match String(row.get("control", "")):
			"number", "seed":
				if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
					var f := clampf(float(v), float(row.get("min", -INF)), float(row.get("max", INF)))
					out[k] = int(roundf(f)) if bool(row.get("whole", false)) else f
			"choice":
				if v is String and String(v) in (row.get("options", []) as Array):
					out[k] = String(v)
			"color":
				if v is String and Color.html_is_valid(String(v)):
					out[k] = "#" + Color.html(String(v)).to_html(false)
			"toggle":
				if v is bool:
					out[k] = v
			"text":
				if v is String and not String(v).strip_edges().is_empty():
					out[k] = String(v).strip_edges().replace("\n", " ").left(TEXT_MOST)
	return out

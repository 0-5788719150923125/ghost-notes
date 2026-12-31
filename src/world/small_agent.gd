extends RefCounted
class_name SmallAgent

## SmallAgent - a small 3D agent as data (next/small_agents.md): a low-poly body a maker builds from its numbers ([constant
## MAKERS]), how it flies, and how often it flies each kind of routine ([Flights]). Every value is a row with a safe range
## ([method fields]): a value nobody set is drawn from the agent's own number inside its row's `roll` ([Roll]), so a new number
## is another agent of the same kind and never a wild one; a value a person or an agent set is kept over the draw.
##
## WHAT AN AGENT IS MADE OF IS DATA: its kind is a file of data/small_agents/ ([constant SCHEMA], chosen by its value `maker`):
## what an agent of it is called, its maker and the maker's proportions, its values' rows and their safe ranges, the routines it
## flies in the order they are drawn with their weights and how far a new agent's are drawn round them, and how its body
## ripples. "+ Add", Roll and Refine all read those rows.
##
## Kept in the note's `agents:` block under `small` ([constant KEY]), a list, each agent `{name, seed, locked, off, only, <its
## values set>}` ([constant OWN_KEYS] its own): `locked` keeps it as it is when it or the list is rolled, `off` sets it aside,
## `only` names the one episode it flies in (its number; unset, every one), `kept` says one is kept in that episode's folder
## rather than the note (what its Creatures step wrote, [Creatures]), `from` names the agent it was cloned from ([AgentLibrary]).
## [method clean] makes one safe, [method values_of] is
## every value it flies with, [method flier] what the routines fly. The Agents card lists them ([SmallAgentsList]) and the show
## flies them ([SmallAgentsPart]), handed the block in the document.
##
## A KIND THAT FLIES NO ROUTINE LIVES ON THE GROUND ([method flies]): [GroundLife] puts many of it about the land, seen where a
## camera comes near, and the routines know nothing of it. A flock ([FlockBody]) is many that fly as one agent.
##
## A note that kept dragons as an Environment element has them moved here once as it opens ([method moved]): each dragon a
## small agent, the element's own choices kept.
##
## Test: tests/world/small_agent_unit.gd.

## The list's key in the note's `agents:` block, and in the document a show is handed.
const KEY := "small"
const BLOCK := "agents"
## The most small agents an episode has: its own and every episode's.
const MOST := 24
## The most of each that fly ([method flock]).
const MANY_MOST := 8
## The largest an agent is drawn (its model's centimeters): one that flies, and one of the ground.
const STAGE_MOST := {"flies": {"length": 600.0, "speed": 300.0, "height": 300.0, "reach": 4000.0},
	"ground": {"length": 40.0, "speed": 60.0, "shy": 1000.0,
	"seen_to": 1000.0, "flies": 600.0}}
## What an agent keeps of its own beside its values.
const OWN_KEYS := ["name", "seed", "locked", "off", "only", "kept", "from", "thing"]
## What an agent's `kept` says of one an episode keeps in its own folder ([Creatures]), never in the note.
const KEPT_EPISODE := "episode"
## The longest name.
const NAME_MOST := 40
## The kind an agent is where it names none there is (data/small_agents/).
const KIND := "serpent"
## What builds an agent's body from its numbers and its kind's proportions: `script` a class with `mesh(values, proportions)`,
## `material(values, proportions)`, `paint(material, values, proportions)` and `picture(values, proportions, seed, img)` (itself
## drawn small, on any thread), by path - and where it has them `coat` (what is drawn over the body) and `reach(values)` (how long
## what flies is, where its Length is not that); a kind names one as its `maker`, and its proportions are checked against the
## maker's own ([constant SCHEMA]'s `shapes`).
const MAKERS := {
	"serpent": {"label": "Serpent", "script": "res://src/world/serpent_body.gd",
		"blurb": "A tube bent along its spine with a head, an open jaw, eyes, horns, whiskers, a mane, a ridge of fins, four legs and a tail fin ([SerpentBody])."},
	"wyvern": {"label": "Wyvern", "script": "res://src/world/wyvern_body.gd",
		"blurb": "A heavy winged body: a long neck and tail, two legs and two great wings of skin on finger bones that beat and glide ([WyvernBody])."},
	"raptor": {"label": "Raptor", "script": "res://src/world/raptor_body.gd",
		"blurb": "A great bird of prey: a hooked beak, a fanned tail and broad wings laid feather by feather, held wide as it soars ([RaptorBody])."},
	"flock": {"label": "Flock", "script": "res://src/world/flock_body.gd",
		"blurb": "Many small fliers that go as one, each a few faces with beating wings, apart from one another ([FlockBody])."},
	"critter": {"label": "Critter", "script": "res://src/world/critter_body.gd",
		"blurb": "A small creature of the ground on four legs or six, with ears or feelers, a tail or a shell ([CritterBody], put about the land by [GroundLife])."},
	"spark": {"label": "Spark", "script": "res://src/world/spark_body.gd",
		"blurb": "A living spark of electricity on the ground: a bright core, thin arcs feeling about it, and a pool of its light ([SparkBody], put about the land by [GroundLife])."},
	"prop": {"label": "Prop", "script": "res://src/world/prop_body.gd",
		"blurb": "One of the episode's designed things, alone or many together as a school: a fish, a ray, a turtle, a bird ([PropBody])."},	"figure": {"label": "Figure", "script": "res://src/world/standing_body.gd",
		"blurb": "A figure of data/living/ that keeps to one spot of the place and does its acts there ([StandingBody])."},
}
## A kind of small agent (data/small_agents/): what it is and is called, its maker and the maker's proportions, the rows of its
## values with their safe ranges, the routines it flies and how its body ripples.
const SCHEMA := {"type": "one_of", "by": "maker", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What the kind is called: its name on an agent's Body."},
	"blurb": {"type": "text", "required": true, "blurb": "What it is, in a sentence a person and an agent read."},
	"named": {"type": "text", "required": true, "blurb": "What a new agent of it is called, numbered where the name is taken."},
	"maker": {"type": "key", "required": true, "blurb": "What builds its body ([constant MAKERS])."},
	"colors": {"type": "list", "of": {"type": "color"}, "default": [],
		"blurb": "The colors a color row with no roll of its own is drawn among."},
	"values": {"type": "map", "required": true, "of": SchemaForm.ROWS["of"],
		"blurb": "Its values in the order its card shows them, each a row whose `roll` is the safe range a new agent is drawn in; a kind that flies has length, speed, height, often, stay, wander and wave ([method flier], [SmallAgentsPart]), one of the ground many, length, keeps, speed, rest and out, and shy and seen_to where it is for some distances alone, seeks for what it feeds at and flies for how fast it flies ([GroundLife])."},
	"routines": {"type": "list", "required": true, "of": {"type": "record", "fields": {
		"routine": {"type": "ref", "to": "routines", "required": true, "blurb": "A kind of routine (data/routines/)."},
		"weight": {"type": "number", "required": true,
			"blurb": "How often it flies it among the rest, where an agent sets none."}}},
		"blurb": "The routines it flies, each a value of its own, in the order they are drawn among; none for a kind that lives on the ground."},
	"weighs": {"type": "record", "blurb": "How a routine's weight is drawn: a kind's that flies.", "fields": {
		"roll": {"type": "vec2", "required": true,
			"blurb": "The least and the most a new agent's weight is, as shares of the kind's (snapped to a tenth)."},
		"most": {"type": "number", "required": true, "blurb": "The most a weight may be set to."}}},
	"stiff": {"type": "fraction", "default": 0.0,
		"blurb": "How little its body bends: 0 all of it follows its head's path, as a dragon's; 1 held straight the way it goes, as a bird's."},
	"ripple": {"type": "record", "blurb": "How its body's ripple is handed to its shader: a kind's that flies.", "fields": {
		"height": {"type": "number", "required": true, "blurb": "Its height at an Undulation of 1, a share of its length."},
		"rate": {"type": "number", "required": true, "blurb": "How fast it ripples (radians a second)."},
		"waves": {"type": "number", "required": true, "blurb": "How many waves along the body."},
		"side": {"type": "fraction", "required": true, "blurb": "How much of it is sideways."}}}},
	"shapes": {"serpent": {"type": "record", "fields": {"proportions": SerpentBody.PROPORTIONS}},
		"wyvern": {"type": "record", "fields": {"proportions": WyvernBody.PROPORTIONS}},
		"raptor": {"type": "record", "fields": {"proportions": RaptorBody.PROPORTIONS}},
		"flock": {"type": "record", "fields": {"proportions": FlockBody.PROPORTIONS}},
		"critter": {"type": "record", "fields": {"proportions": CritterBody.PROPORTIONS}},
		"spark": {"type": "record", "fields": {"proportions": SparkBody.PROPORTIONS}},
		"prop": {"type": "record", "fields": {"proportions": PropBody.PROPORTIONS}},
		"figure": {"type": "record", "fields": {"proportions": StandingBody.PROPORTIONS}}}}
## An agent's kind, the first of its values: the kinds there are, by their labels.
const KIND_ROW := {"label": "Body", "type": "choice", "default": KIND, "blurb": "What builds its body from the numbers below."}
## How each of the dragons an Environment element kept is moved here ([method moved]): the element's values by their keys there,
## drawn as the element drew them where it set none.
const DRAGONS_WERE := {
	"count": {"type": "whole", "min": 1, "max": 3, "default": 3},
	"often": {"type": "seconds", "min": 10.0, "max": 300.0, "default": 40.0, "roll": [30.0, 55.0, 1.0]},
	"stay": {"type": "seconds", "min": 2.0, "max": 60.0, "default": 12.0, "roll": [9.0, 16.0, 0.5]},
	"size": {"type": "centimeters", "min": 5.0, "max": 150.0, "default": 32.0, "roll": [28.0, 36.0, 0.5]},
	"speed": {"type": "number", "min": 5.0, "max": 300.0, "default": 40.0, "roll": [34.0, 46.0, 0.5]},
	"height": {"type": "centimeters", "min": 5.0, "max": 300.0, "default": 45.0, "roll": [38.0, 55.0, 1.0]},
	"glow": {"type": "number", "min": 0.0, "max": 6.0, "default": 1.0, "roll": [0.8, 1.4, 0.05]},
	"color": {"type": "color", "default": "#f2b631"},
	"color_2": {"type": "color", "default": "#d8322b"},
	"color_3": {"type": "color", "default": "#1fae7c"},
}
## An element's keys there -> an agent's here.
const DRAGON_KEYS := {"often": "often", "stay": "stay", "size": "length", "speed": "speed", "height": "height", "glow": "glow"}

static var _fields := {}            # a kind's name -> its fields
static var _kinds := PackedStringArray()
static var _lock := Mutex.new()


## The kinds of small agent there are (data/small_agents/), by name.
static func kinds() -> PackedStringArray:
	if _kinds.is_empty():
		_kinds = Data.keys("small_agents")
	return _kinds


## Kind [param key] of small agent ([constant SCHEMA]).
static func kind(key: String) -> Dictionary:
	return Data.read("small_agents", key, SCHEMA)


## The name of the kind [param spec] (an agent, or its values) is: the one its `maker` names, [constant KIND] where that is none.
static func kind_key(spec: Dictionary) -> String:
	var k: Variant = spec.get("maker")
	return String(k) if k is String and kinds().has(String(k)) else KIND


## The kind [param spec] is ([method kind_key]).
static func kind_of(spec: Dictionary) -> Dictionary:
	return kind(kind_key(spec))


## Every value an agent of kind [param key] has, in its card's order: its kind ([constant KIND_ROW]), the kind's `values`, then a
## weight for each routine it flies - how often it flies that one among the rest, 0 never - drawn round the kind's own weight.
## Built once a kind.
static func fields(key: String = KIND) -> Dictionary:
	_lock.lock()
	var held: Variant = _fields.get(key)
	_lock.unlock()
	if held != null:
		return held
	var k := kind(key)
	var out := {"maker": KIND_ROW.duplicate(true)}
	var labels := {}
	for name: String in kinds():
		labels[name] = String(kind(name)["label"])
	(out["maker"] as Dictionary)["options"] = Array(kinds())
	(out["maker"] as Dictionary)["labels"] = labels
	var colors: Array = k["colors"]
	for v: String in k["values"]:
		var row: Dictionary = (k["values"][v] as Dictionary).duplicate(true)
		if String(row["type"]) == "color" and not row.has("roll") and not colors.is_empty():
			row["roll"] = colors.duplicate()
		out[v] = row
	var weighs := DataPath.record(k.get("weighs"))
	var roll: Array = weighs.get("roll", [1.0, 1.0])
	for r: Dictionary in k["routines"]:
		var name := String(r["routine"])
		var w := float(r["weight"])
		var routine := Flights.row(name)
		out[name] = {"label": String(routine["label"]), "type": "number", "min": 0.0, "max": float(weighs["most"]),
			"default": w, "roll": [snappedf(w * float(roll[0]), 0.1), snappedf(w * float(roll[1]), 0.1), 0.1],
			"blurb": "How often it flies this routine among its others, 0 never. %s" % String(routine["blurb"])}
	_lock.lock()
	if not _fields.has(key):
		_fields[key] = out
	out = _fields[key]
	_lock.unlock()
	return out


## [param raw] made safe as an agent: its name, number, padlock and whether it is set aside, and what it sets of [method fields]
## held to their bounds ([method Roll.clean]).
static func clean(raw: Variant) -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	var out := Roll.clean(fields(kind_key(d)), d)
	var name := String(d.get("name", "")).strip_edges().left(NAME_MOST) if d.get("name") is String else ""
	out["name"] = name if not name.is_empty() else named_by(kind_key(out))
	out["seed"] = int(d["seed"]) if typeof(d.get("seed")) in [TYPE_INT, TYPE_FLOAT] else absi(hash(out["name"])) % 1000000
	if d.get("locked") == true:
		out["locked"] = true
	if d.get("off") == true:
		out["off"] = true
	if typeof(d.get("only")) in [TYPE_INT, TYPE_FLOAT]:
		out["only"] = int(d["only"])
	if d.get("kept") == KEPT_EPISODE:
		out["kept"] = KEPT_EPISODE
	# (the key of the plan's creature it is, whatever it wears by now)
	if d.get("thing") is String and not String(d["thing"]).is_empty():
		out["thing"] = String(d["thing"]).left(NAME_MOST)
	if d.get("from") is String and not String(d["from"]).strip_edges().is_empty():
		out["from"] = String(d["from"]).strip_edges().left(NAME_MOST)
	return out


## [param raw] made safe as a list of agents ([method clean]), none that [method room] has no place for.
static func clean_list(raw: Variant) -> Array:
	var out: Array = []
	for a: Variant in (raw as Array if raw is Array else []):
		if a is Dictionary:
			var safe := clean(a)
			if room(out, int(safe.get("only", ANY))):
				out.append(safe)
	return out


## Whether [param list] has a place for one more in the episode numbered [param episode] ([constant ANY]: in every one): an
## episode has [constant MOST], its own and those of every episode.
static func room(list: Array, episode := ANY) -> bool:
	var of := {ANY: 0}
	for a: Dictionary in list:
		var only := int(a.get("only", ANY))
		of[only] = int(of.get(only, 0)) + 1
	if episode != ANY:
		return int(of[ANY]) + int(of.get(episode, 0)) < MOST
	var fullest := 0
	for only: int in of:
		fullest = maxi(fullest, int(of[ANY]) + (int(of[only]) if only != ANY else 0))
	return fullest < MOST


## The agents a note's [param blocks] keep ([constant BLOCK] / [constant KEY]), made safe.
static func list_of(blocks: Dictionary) -> Array:
	var b: Variant = blocks.get(BLOCK)
	return clean_list((b as Dictionary).get(KEY, [])) if b is Dictionary else []


## The agents of [param list] that fly in the episode numbered [param episode]: none set aside, nor one kept for another (its
## `only`). With no episode said, those of every one: what a card hands on, which the show narrows to the episode it plays.
static func in_use(list: Array, episode := ANY) -> Array:
	return list.filter(func(a: Variant) -> bool:
		return (a is Dictionary and (a as Dictionary).get("off") != true
			and (episode == ANY or int((a as Dictionary).get("only", episode)) == episode)))


## No episode in particular ([method in_use]).
const ANY := -1


## [param list] with each of them [param many] times over, every one after the first with a number of its own: a flock of each.
static func flock(list: Array, many: int) -> Array:
	var out: Array = []
	for i in clampi(many, 1, MANY_MOST):
		for a: Dictionary in list:
			out.append(a if i == 0 else a.merged({"seed": absi(hash([int(a.get("seed", 0)), i, "flock"])) % 1000000}, true))
	return out


## What a new agent of kind [param key] is called (its `named`): [constant KIND]'s where it is no kind there is.
static func named_by(key: String) -> String:
	return String(kind(key if kinds().has(key) else KIND)["named"])


## A name for one more agent called [param base] in [param list]: the name itself while none has it, else numbered.
static func free_name(list: Array, base: String) -> String:
	var taken := {}
	for a: Variant in list:
		if a is Dictionary:
			taken[String((a as Dictionary).get("name", ""))] = true
	if not taken.has(base):
		return base
	var n := 2
	while taken.has("%s %d" % [base, n]):
		n += 1
	return "%s %d" % [base, n]


## A new agent drawn by [param seed] among [param list]: every value its number's, named freely, kept for the episode numbered
## [param episode] ([constant ANY]: in every one).
static func drawn(seed: int, list: Array = [], episode := ANY) -> Dictionary:
	var out := {"name": free_name(list, named_by(KIND)), "seed": seed}
	if episode != ANY:
		out["only"] = episode
	return out


## What [param spec] sets of its values, its own keys left out.
static func set_of(spec: Dictionary) -> Dictionary:
	var out := spec.duplicate()
	for k: String in OWN_KEYS:
		out.erase(k)
	return out


## Every value [param spec] flies with: what it sets, the rest drawn by its number ([method Roll.values]).
static func values_of(spec: Dictionary) -> Dictionary:
	return Roll.values(fields(kind_key(spec)), set_of(spec), int(spec.get("seed", 0)))


## [method fields] as [param spec]'s card shows them: each value it does not set at what its number draws.
static func shown(spec: Dictionary) -> Dictionary:
	return Roll.shown(fields(kind_key(spec)), set_of(spec), int(spec.get("seed", 0)))


## [param spec] drawn again: a new number, so every value it does not set is drawn anew - none where it is locked. A copy.
static func rolled(spec: Dictionary, seed: int) -> Dictionary:
	var out := spec.duplicate(true)
	if spec.get("locked") == true:
		return out
	out["seed"] = seed if seed != int(spec.get("seed", -1)) else seed + 1
	return out


## [param spec] with value [param key] set to [param value] (held to its bounds), or unset (null): drawn by its number again; its
## name where [param key] is `name`. A copy; the same where the value is not one it can have.
static func with_value(spec: Dictionary, key: String, value: Variant) -> Dictionary:
	var out := spec.duplicate(true)
	if key == "name":
		var n := String(value).strip_edges().left(NAME_MOST) if value is String else ""
		if not n.is_empty():
			out["name"] = n
		return out
	var rows := fields(kind_key(spec))
	if not rows.has(key):
		return out
	if value == null:
		out.erase(key)
		return out
	var safe := Roll.clean(rows, {key: value})
	if safe.has(key):
		out[key] = safe[key]
	return out


## Whether [param spec] (an agent, or its values) flies: one whose kind flies no routine lives on the ground.
static func flies(spec: Dictionary) -> bool:
	return not (kind_of(spec)["routines"] as Array).is_empty()


## The class that builds [param spec]'s body ([constant MAKERS]), null for none.
static func maker_of(spec: Dictionary) -> GDScript:
	return load(String(Registry.field(MAKERS, String(kind_of(spec)["maker"]), "script", ""))) as GDScript


## How often [param values] (an agent's, [method values_of]) flies each routine its kind flies, in its kind's order.
static func weights_of(values: Dictionary) -> Dictionary:
	var out := {}
	for r: Dictionary in kind_of(values)["routines"]:
		var k := String(r["routine"])
		out[k] = float(values.get(k, 0.0))
	return out


## [param values] ([method values_of]), true lengths in meters, as a place at [param scale] (true meters to a meter of its model;
## 0, one that names none, as at 100) draws them: in its model's centimeters, none past [constant STAGE_MOST].
static func staged(values: Dictionary, scale: float) -> Dictionary:
	var by := 100.0 / scale if scale > 0.0 else 1.0
	var most: Dictionary = STAGE_MOST["flies" if flies(values) else "ground"]
	var out := values.duplicate()
	for k: String in most:
		if out.has(k):
			out[k] = minf(float(out[k]) * by, float(most[k]))
	out["gives"] = LedWay.gives(float(values.get("length", 0.0)))
	return out


## What the routines fly of an agent with [param values] as it is drawn ([method staged]).
static func flier(values: Dictionary) -> Flights.Flier:
	var f := Flights.Flier.new()
	var maker := maker_of(values)
	f.length = float(maker.call(&"reach", values)) if maker != null and maker.has_method(&"reach") \
		else float(values["length"]) * 0.01
	f.speed = float(values["speed"]) * 0.01
	f.height = float(values["height"]) * 0.01
	f.often = float(values["often"])
	f.stay = float(values["stay"])
	f.wander = float(values["wander"])
	f.seen = float(values.get("seen", 0.0))
	f.once = float(values.get("once", 0.0))
	f.weights = weights_of(values)
	f.gives = float(values.get("gives", 1.0))
	return f


## The number a show's agents [param list] are planned by in an episode drawn by [param seed]: theirs and the episode's.
static func plan_seed(seed: int, list: Array) -> int:
	var seeds: Array = [seed]
	for a: Variant in list:
		seeds.append(int((a as Dictionary).get("seed", 0)))
	return hash(seeds)


## What [param spec] is, a line: its body, its length and the routines it flies most - of a flock how many, of one that lives on
## the ground how many to a square meter.
static func line_of(spec: Dictionary) -> String:
	var v := values_of(spec)
	var label := String(v.get("body", "")) if not String(v.get("body", "")).is_empty() else String(kind_of(v)["label"])
	# (one that stands is a figure: as tall as its Height, one of it)
	if not v.has("length"):
		return "%s, %s tall" % [label, Measure.said(float(v.get("size", 0.0)))]
	var long := Measure.said(float(v["length"]))
	if not flies(v):
		return "%s, %s, on the ground, about %d to a square meter" % [label, long, roundi(float(v["many"]))]
	if v.has("many"):
		label = "%s of %d" % [label, int(v["many"])]
	var w := weights_of(v)
	var kinds := w.keys().filter(func(k: String) -> bool: return float(w[k]) > 0.0)
	kinds.sort_custom(func(a: String, b: String) -> bool: return float(w[a]) > float(w[b]))
	var flies := PackedStringArray()
	for k: String in kinds.slice(0, 3):
		flies.append(String(Flights.row(k)["label"]).to_lower())
	return "%s, %s, %s" % [label, long,
		(", ".join(flies) if not flies.is_empty() else "flies no routine")]


## [param spec] as a picture [param size] pixels, its own body drawn small on the dark (its maker's `picture`). Any thread may
## draw one, and a feathered one takes part of a second: never on the app's.
static func picture(spec: Dictionary, size := Vector2i(88, 66)) -> Image:
	var v := values_of(spec)
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	img.fill(Color(0.03, 0.035, 0.06))
	maker_of(v).call(&"picture", v, kind_of(v)["proportions"], int(spec.get("seed", 0)), img)
	return img


# --- the words a Refine works on ----------------------------------------------------------------------------

## [param spec] as the text its Refine works on ([SmallAgentsList]): a line a value, `key: value`, its name first.
static func text_of(spec: Dictionary) -> String:
	var v := values_of(spec)
	var lines := PackedStringArray(["name: %s" % String(spec.get("name", ""))])
	for k: String in fields(kind_key(spec)):
		lines.append("%s: %s" % [k, _said(v[k])])
	return "\n".join(lines)


static func _said(v: Variant) -> String:
	if v is float:
		return Measure.number(Measure.rounded(v, 6))
	return str(v)


## [param text] ([method text_of]'s, as an agent changed it) read onto [param spec]: `{spec, faults}` - each value that differs
## from what [param spec] has set (held to its bounds), and what could not be read or was held, a line each ("" for none).
static func read_text(spec: Dictionary, text: String) -> Dictionary:
	var now := values_of(spec)
	var rows := fields(kind_key(spec))
	var out := spec.duplicate(true)
	var faults := PackedStringArray()
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line.is_empty():
			continue
		var at := line.find(":")
		if at <= 0:
			faults.append("\"%s\" is no `key: value`" % line.left(60))
			continue
		var key := line.left(at).strip_edges()
		var said := line.substr(at + 1).strip_edges()
		if key == "name":
			out = with_value(out, "name", said)
			continue
		if not rows.has(key):
			faults.append("%s is no value it has" % key)
			continue
		var length: bool = Types.of(String((rows[key] as Dictionary)["type"])).has("meters")
		var value: Variant = Measure.read(said.trim_suffix("/s")) if length else _read_value(said)
		var safe := Roll.clean(rows, {key: value})
		if not safe.has(key):
			faults.append("%s cannot be %s" % [key, said.left(40)])
			continue
		if typeof(value) in [TYPE_INT, TYPE_FLOAT] and not is_equal_approx(float(safe[key]), float(value)):
			faults.append("%s is held to its bounds: %s" % [key, _said(safe[key])])
		if _said(safe[key]) != _said(now[key]) or out.has(key):
			out[key] = safe[key]
	return {"spec": out, "faults": "\n".join(faults)}


## A value as written: a number, a color or a word.
static func _read_value(said: String) -> Variant:
	var s := said.trim_prefix("\"").trim_suffix("\"").strip_edges()
	if s.is_valid_float():
		return float(s)
	if s.to_lower() in ["true", "false"]:
		return s.to_lower() == "true"
	return s


## What the Refine of agent [param spec] is told of every value it has ([method fields]): `{key, label, blurb, bounds}`, a line
## each.
static func told_rows(spec: Dictionary = {}) -> Array:
	var out: Array = []
	var rows := fields(kind_key(spec))
	for k: String in rows:
		var row := Types.resolve(rows[k] as Dictionary)
		var bounds := ""
		match String(row.get("control", "")):
			"number":
				bounds = "%s to %s" % [_said(row.get("min", 0.0)), _said(row.get("max", 0.0))] if not row.has("meters") \
					else "meters%s, a true one" % (" a second" if row.has("per") else "")
			"choice":
				bounds = "one of " + ", ".join(PackedStringArray((row.get("options", []) as Array).map(func(o: Variant) -> String:
					return str(o))))
			"color":
				bounds = "a color, #rrggbb"
		out.append({"key": k, "label": String(row.get("label", k)), "blurb": String(row.get("blurb", "")), "bounds": bounds})
	return out


## What an agent's Refine is told of the kinds it can be (its Body, `maker`): `{key, label, blurb}` each.
static func told_makers() -> Array:
	var out: Array = []
	for k: String in kinds():
		var row := kind(k)
		out.append({"key": k, "label": String(row["label"]), "blurb": String(row["blurb"])})
	return out


## What the Refine of agent [param spec] is told of the routines it flies ([method Flights.told]), in its kind's order.
static func told_routines(spec: Dictionary = {}) -> Array:
	return Flights.told((kind_of(spec)["routines"] as Array).map(func(r: Dictionary) -> String: return String(r["routine"])))


# --- dragons kept as an Environment element, moved ---------------------------------------------------------

## The small agents the dragons a note's [param blocks] keep as an Environment element are ([constant DRAGONS_WERE]): each of
## its dragons one - named, numbered from the element's number, its color and its mane's the element's (dragon k's color and the
## next one's), and each value the element set kept, as often as one of them came [code]count[/code] times as long. [] for a note
## with none. What the element did not set each agent draws by its own number.
static func moved(blocks: Dictionary) -> Array:
	var env: Variant = blocks.get("environment")
	if not (env is Dictionary) or not ((env as Dictionary).get("elements") is Array):
		return []
	var out: Array = []
	var taken: Array = list_of(blocks)
	for el: Variant in (env as Dictionary)["elements"]:
		if not (el is Dictionary) or String((el as Dictionary).get("kind", "")) != "dragons":
			continue
		var e: Dictionary = el
		var seed := int(e["seed"]) if typeof(e.get("seed")) in [TYPE_INT, TYPE_FLOAT] else 0
		var set := Roll.clean(DRAGONS_WERE, e)
		var v := Roll.values(DRAGONS_WERE, set, seed)
		var count := clampi(int(v["count"]), 1, 3)
		var colors := ["color", "color_2", "color_3"]
		for k in count:
			var a := {"name": free_name(taken + out, named_by(KIND)),
				"seed": int(Roll.unit(seed, "dragon %d" % k) * 1000000.0),
				"color": String(v[colors[k % 3]]), "mane_color": String(v[colors[(k + 1) % 3]])}
			for was: String in DRAGON_KEYS:
				if set.has(was):
					a[DRAGON_KEYS[was]] = float(set[was]) * (float(count) if was == "often" else 1.0)
			if e.get("off") == true:
				a["off"] = true
			out.append(clean(a))
	return out


## [param blocks] with the dragons their Environment keeps moved onto their small agents ([method moved]) and taken out of it:
## a copy, the same where it keeps none. Moved once: what it gives has none to move.
static func adopted(blocks: Dictionary) -> Dictionary:
	var add := moved(blocks)
	if add.is_empty():
		return blocks
	var out := blocks.duplicate(true)
	var env: Dictionary = out["environment"]
	env["elements"] = (env["elements"] as Array).filter(func(el: Variant) -> bool:
		return not (el is Dictionary and String((el as Dictionary).get("kind", "")) == "dragons"))
	var agents: Dictionary = out[BLOCK] if out.get(BLOCK) is Dictionary else {}
	agents[KEY] = clean_list(list_of(out) + add)
	out[BLOCK] = agents
	return out

extends RefCounted
class_name Routines

## Routines - every small thing a place does over and over: carts down a street, boats down a river, smoke off a chimney, lamps
## coming on, a bell in a far tower, the turns an agent flies. One shelf of them (data/routines/), run by name.
##
## THE CONTRACT, what makes one run anywhere again and again (tests/world/routines_unit.gd holds every file to it):
##   - A routine is a file: what it is called, a sentence on it, what it `does` ([constant DOES]) and the numbers of that alone,
##     each with a default and a safe range. It names no episode, no row and no thing.
##   - What it does is an engine's here in code, and one engine is all of it: [Flights], [Movers], the lights' waking
##     ([ShowState]), the bells ([Soundscape]). A new routine is a new file; a new engine is a row of [constant DOES].
##   - It is a pure function of the show's clock and a seed: a render, a scrub and the live show have it at one moment, and it
##     keeps nothing from frame to frame.
##   - However many copies run it, it costs a frame's script nothing that grows with them.
##
## A RUN is one of an episode's `routines` ([constant RUN], in its `distributions.json`): the routine's name, the row it is run
## `of` where it needs one, and the numbers it runs `with` in place of the routine's own. [method runs_of] works them out, a
## hand's changes laid over them ([RoutinesCard]), and [method on_rows] tells each row what is run on it.
##
## ONE RUN MAY BE MANY ROWS': run on a label (`labeled`), it is every row's that has it among its `labels`, whatever it is -
## "driving", "on_foot" - and is one thing to change. A row's own run of the same kind goes before a label's.
##
## Flown routines are on the same shelf and run by an agent's own weights ([SmallAgent]), never by an episode's list.
##
## Test: tests/world/routines_unit.gd.

## What a routine does: what it is run `on` - a `row` of an episode's distributions, the `place` itself, or an `agent` - and how.
const DOES := {
	"travel": {"label": "Travels", "on": "row",
		"blurb": "The row's copies go along the lines their layout is laid on (`along` streets or a course, `rounds`), facing the way they go."},
	"steer": {"label": "Steers", "on": "row",
		"blurb": "How a row that travels is driven, laid over the routine that moves it: from point to point in long arcs, never quite straight, each point where it was going put a little right ([Traffic])."},
	"rise": {"label": "Rises", "on": "row",
		"blurb": "The row's copies go up from where they stand, growing and thinning out, over and over: smoke, steam, spray."},
	"turn": {"label": "Turns", "on": "row",
		"blurb": "The row's copies go round and round about their own middles where they stand: a mill's sails, a wheel."},
	"roost": {"label": "Roosts", "on": "row",
		"blurb": "The row's copies sit where they stand, and now and then all of one patch fly up together, wheel round and settle again, each in its own time: birds on roofs, on wires, in a field."},
	"wake": {"label": "Wakes", "on": "row",
		"blurb": "The row's lights come on one by one (its `glow`, what of its things shines, its windows), each at a moment of its own."},
	"grow": {"label": "Grows", "on": "row",
		"blurb": "The row's copies grow from nothing where they stand, each at a moment of its own, and stay: vines creeping up a wall, flowers opening, frost."},
	"once": {"label": "Comes once", "on": "row",
		"blurb": "The row's copies are nowhere until a moment of the show, then rise from below where they stand, drifting as they go, stay a while, and sink away again, gone for the rest of it: a great creature passing once, late."},
	"surge": {"label": "Surges", "on": "row",
		"blurb": "The row's copies lean with a slow swell where they stand and back again, their feet still, wave after wave of it going over the field, swelling and drawing in as it passes: weed, sea fans, soft coral, a wheat field."},
	"ring": {"label": "Rings", "on": "place",
		"blurb": "Bells heard from somewhere in the place, a few strokes at a time, then quiet a while."},
	"fly": {"label": "Flies", "on": "agent", "blurb": "The way a small agent flies over what stands."},
}
## A light's waking.
const WAKE := {"type": "record", "fields": {
	"during": {"type": "vec2", "label": "During", "default": [0.1, 0.9],
		"blurb": "When the first and the last of them come on, in shares of the show: 0 its start, 1 its end."}}}
## What grows: when, and in what order.
const GROW := {"type": "record", "fields": {
	"during": {"type": "vec2", "label": "During", "default": [0.1, 0.8],
		"blurb": "When the first and the last of them begin, in shares of the show: 0 its start, 1 its end."},
	"takes": {"type": "fraction", "label": "Takes", "default": 0.08,
		"blurb": "How long each takes to grow, a share of the show."},
	"climbs": {"type": "fraction", "label": "Climbs", "default": 0.0,
		"blurb": "How much they go in order from the lowest up: 0 here and there, 1 a creeper climbing from the ground."}}}
## What comes once: when, how long it takes to rise and how long it stays (shares of the show), how far below it starts and how
## far it drifts as it goes (times its own height).
const ONCE := {"type": "record", "fields": {
	"at": {"type": "fraction", "label": "At", "default": 0.75,
		"blurb": "When it begins to rise, a share of the show: 0 its start, 1 its end."},
	"rises": {"type": "fraction", "label": "Rises", "default": 0.06,
		"blurb": "How long it takes to come up, and to sink again, a share of the show."},
	"stays": {"type": "fraction", "label": "Stays", "default": 0.08,
		"blurb": "How long it stays up before it sinks, a share of the show."},
	"depth": {"type": "number", "label": "From below", "min": 0.0, "max": 20.0, "default": 3.0,
		"blurb": "How far below where it stands it starts and ends, times its own height."},
	"drift": {"type": "number", "label": "Drifts", "min": -20.0, "max": 20.0, "default": 1.5,
		"blurb": "How far it goes sideways from rising to gone, times its own height."}}}
## What a swell moves: how far, how slowly, how long from one wave to the next.
const SURGE := {"type": "record", "fields": {
	"far": {"type": "fraction", "label": "Leans", "default": 0.16,
		"blurb": "How far its top goes either way, times its own height: weed 0.3, a sea fan 0.12, hard coral hardly 0.02."},
	"seconds": {"type": "seconds", "label": "Every", "min": 1.0, "default": 8.0,
		"blurb": "How long one swell takes to come and go."},
	"long": {"type": "centimeters", "label": "From wave to wave", "min": 0.1, "max": 4000.0, "default": 90.0,
		"blurb": "How far it is over the ground from one wave of it to the next (m)."},
	"roils": {"type": "fraction", "label": "Roils", "default": 0.04,
		"blurb": "How much each swells and draws in as it passes, as if it breathed."}}}
## Bells heard: how many, and what each is drawn between ([method Soundscape.sanitize]'s `bells`).
const RING := {"type": "record", "fields": {
	"bells": {"type": "whole", "label": "Bells", "min": 1, "max": Soundscape.LAYERS_MOST, "default": 1,
		"blurb": "How many bells, each in a place of its own, ringing in its own time."},
	"size": {"type": "vec2", "label": "Size", "default": [0.6, 0.9],
		"blurb": "How big each is, the least and the most: 0 a handbell, 0.5 a chapel's, 1 the great bell of a cathedral."},
	"distance": {"type": "vec2", "label": "Distance", "default": [0.6, 0.9],
		"blurb": "How far off, the least and the most: 0 overhead, 1 over the hills - quieter, and only its low hum left."},
	"from": {"type": "vec2", "label": "From", "default": [0.0, 360.0],
		"blurb": "Where they are heard from, the least and the most (degrees: 0 ahead, 90 the right, 270 the left)."},
	"first": {"type": "vec2", "label": "First at", "default": [6.0, 20.0],
		"blurb": "When each first rings, the least and the most (seconds into the show)."},
	"every": {"type": "vec2", "label": "Every", "default": [35.0, 60.0],
		"blurb": "How long from one ringing to the next, the least and the most (seconds)."},
	"strokes": {"type": "vec2", "label": "Strokes", "default": [3.0, 6.0],
		"blurb": "How many strokes a ringing has, the least and the most."},
	"gap": {"type": "number", "label": "Between strokes", "min": 0.4, "max": 12.0, "default": 2.6,
		"blurb": "How long from one stroke to the next (seconds): a great bell swings slowly."},
	"uneven": {"type": "fraction", "label": "Uneven", "default": 0.25,
		"blurb": "How unevenly it is rung: 0 a clock's strokes, 1 a rope pulled by hand."},
	"clang": {"type": "fraction", "label": "Clang", "default": 0.5,
		"blurb": "How much of the strike is heard over the hum: 0 a soft toll, 1 iron on bronze."},
	"volume": {"type": "number", "label": "Level", "min": -30.0, "max": 12.0, "default": 0.0,
		"blurb": "How loud it is over how it is made (dB)."}}}
const SCHEMA := {"type": "one_of", "by": "does", "fields": {
	"does": {"type": "key", "required": true, "blurb": "What it does ([constant DOES])."},
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What it is, in a sentence a person and an agent read."}},
	"shapes": {"fly": Flights.SHAPE, "travel": Movers.SHAPES["travel"], "rise": Movers.SHAPES["rise"],
		"turn": Movers.SHAPES["turn"], "roost": Movers.SHAPES["roost"], "steer": Traffic.STEER, "wake": WAKE, "grow": GROW,
			"once": ONCE, "surge": SURGE, "ring": RING}}
## One run of a routine, as an episode writes it.
const RUN := {"type": "record", "fields": {
	"use": {"type": "key", "required": true, "blurb": "The routine's name (data/routines/)."},
	"of": {"type": "key", "default": "", "blurb": "The row whose copies run it, where it is run on a row."},
	"labeled": {"type": "key", "default": "",
		"blurb": "In place of `of`: a label, and every row whose `labels` have it runs this one - all but a row with one of the kind that is its own."},
	"with": {"type": "map", "default": {}, "of": {"type": "data"}, "blurb": "Numbers of its own in place of the routine's."}}}
## How a hand has a run (`distributions.json` left as written): off, another routine that does the same, numbers of its own, or a
## run the episode has not (`added`, with its `use` and `of`).
const TUNED := "routines.rows"
## The block of a document a format reads them in ([RoutinesCard]).
const BLOCK := "routines"


## A run worked out: the routine it is ([member use]), the row it is run on ([member of], "" none), and every number of it.
class Run:
	extends RefCounted
	var key := ""
	var use := ""
	var of := ""
	## The label it is run on, "" none, and every row it is run on ([member of], or those that have the label).
	var labeled := ""
	var rows := PackedStringArray()
	var does := ""
	var label := ""
	var on := true
	var added := false
	## Each of its numbers as the episode has it, and as it runs (a hand's over those).
	var laid := {}
	var numbers := {}


## Routine [param key] ([constant SCHEMA]); {} and an error for one there is none of.
static func row(key: String) -> Dictionary:
	return Data.read("routines", key, SCHEMA)


## Every routine's name, or those that do [param does].
static func keys(does := "") -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in Data.keys("routines"):
		if does.is_empty() or String(row(k)["does"]) == does:
			out.append(k)
	return out


## The fields of what a routine that [param does] says beside its name.
static func fields_of(does: String) -> Dictionary:
	return ((SCHEMA["shapes"] as Dictionary)[does] as Dictionary)["fields"]


## The name a run is told apart by: its routine, and the row it is run on.
static func key_of(run: Dictionary) -> String:
	var of := String(run.get("of", ""))
	if not String(run.get("labeled", "")).is_empty():
		of = "#" + String(run["labeled"])
	return String(run.get("use", "")) if of.is_empty() else "%s.%s" % [of, run.get("use", "")]


## What kind of thing one that [param does] is to a row, which has one of each: how it goes, how that is steered, its lights'
## waking, its growing.
static func kind(does: String) -> String:
	return does if does in ["wake", "grow", "steer", "once", "surge"] else "move"


## The rows of [param file] that have label [param label], by their keys.
static func labeled(file: Dictionary, label: String) -> PackedStringArray:
	var out := PackedStringArray()
	for r: Variant in file.get("distributions", []) if file.get("distributions") is Array else []:
		if r is Dictionary and (r as Dictionary).get("labels") is Array and ((r as Dictionary)["labels"] as Array).has(label):
			out.append(String((r as Dictionary).get("key", "")))
	return out


## What is wrong with the runs of [param file] (a `distributions.json`), a line each: a routine there is none of, one run on no
## row or on a row that cannot run it, a number it has not.
static func problems(file: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var lays := {}
	for r: Variant in file.get("distributions", []):
		lays[String((r as Dictionary).get("key", ""))] = (r as Dictionary).get("layout", {})
	var seen := {}
	var taken := {}
	var runs: Array = file.get("routines", []) if file.get("routines") is Array else []
	# every row that goes along a way, its own run or a label's
	var travels := {}
	for run: Dictionary in runs:
		var use := String(run.get("use", ""))
		if Data.keys("routines").has(use) and String(row(use)["does"]) == "travel":
			travels[String(run.get("of", ""))] = true
			for k in labeled(file, String(run.get("labeled", ""))):
				travels[k] = true
	for i in runs.size():
		var run: Dictionary = runs[i]
		var use := String(run.get("use", ""))
		var at := "routines[%d] (%s)" % [i, use]
		if not Data.keys("routines").has(use) or String(row(use)["does"]) == "fly":
			out.append("%s: there is no such routine (%s)" % [at, ", ".join(Array(keys()).filter(
				func(k: String) -> bool: return String(row(k)["does"]) != "fly"))])
			continue
		var does := String(row(use)["does"])
		var key := key_of(run)
		# (the place may have the same of its own more than once, each with its own numbers: bells, and others answering)
		if seen.has(key) and String((DOES[does] as Dictionary)["on"]) == "row":
			out.append("%s: it is run on \"%s\" twice" % [at, key.get_slice(".", 0)])
		seen[key] = true
		var of := String(run.get("of", ""))
		var label := String(run.get("labeled", ""))
		if not label.is_empty():
			if not of.is_empty() or String((DOES[does] as Dictionary)["on"]) != "row":
				out.append("%s: it is run `of` one row or on every row `labeled`, not both" % at if not of.is_empty()
					else "%s: it is the place's, run on no label" % at)
				continue
			var those := labeled(file, label)
			if those.is_empty():
				out.append("%s: no row has the label \"%s\" among its `labels`" % [at, label])
			for k in those:
				if Movers.HOWS.has(does):
					out.append_array(Movers.problems(does, lays[k] if lays[k] is Dictionary else {}, "%s, on \"%s\"" % [at, k]))
				if does == "steer" and not travels.has(k):
					out.append("%s: \"%s\" goes nowhere to be steered: no routine that travels is run on it" % [at, k])
		elif String((DOES[does] as Dictionary)["on"]) == "row":
			if not lays.has(of):
				out.append("%s: it is run `of` a row, and \"%s\" is none of them (%s)"
					% [at, of, ", ".join(PackedStringArray(lays.keys()))])
				continue
			if Movers.HOWS.has(does):
				out.append_array(Movers.problems(does, lays[of] if lays[of] is Dictionary else {}, at))
			if does == "steer" and not travels.has(of):
				out.append("%s: \"%s\" goes nowhere to be steered: no routine that travels is run on it" % [at, of])
			var one := kind(does)
			if taken.has([of, one]):
				out.append("%s: \"%s\" runs another that %s it already" % [at, of, one + "s"])
			taken[[of, one]] = true
		elif not of.is_empty():
			out.append("%s: it is the place's, run `of` no row" % at)
		out.append_array(Schema.problems(run.get("with", {}), {"type": "record", "fields": fields_of(does)}, at + ".with"))
	return out


## The runs of [param file], each worked out, as a hand has them ([param tuned], [constant TUNED]: run key -> `{on, use, with,
## added, of}`), those a hand added last. What is run of a row the file has not is left out, and so is what there is no routine
## for.
static func runs_of(file: Variant, tuned: Dictionary = {}) -> Array[Run]:
	var out: Array[Run] = []
	if not file is Dictionary:
		return out
	var rows := {}
	var listed: Variant = (file as Dictionary).get("distributions")
	for r: Variant in listed if listed is Array else []:
		if r is Dictionary:
			rows[String((r as Dictionary).get("key", ""))] = (r as Dictionary).get("labels")
	var written: Variant = (file as Dictionary).get("routines")
	var times := {}
	for w: Variant in written if written is Array else []:
		if w is Dictionary:
			var key := key_of(w)
			times[key] = int(times.get(key, 0)) + 1
			if int(times[key]) > 1:
				key += "#%d" % int(times[key])
			_run(w, key, tuned.get(key), rows, out)
	for k: Variant in tuned:
		var t: Variant = tuned[k]
		if t is Dictionary and bool((t as Dictionary).get("added", false)):
			_run({"use": (t as Dictionary).get("use", ""), "of": (t as Dictionary).get("of", ""),
				"labeled": (t as Dictionary).get("labeled", "")}, String(k), t, rows, out)
	return out


static func _run(written: Dictionary, key: String, how: Variant, rows: Dictionary, out: Array[Run]) -> void:
	var t: Dictionary = how if how is Dictionary else {}
	var use := String(written.get("use", ""))
	if not Data.keys("routines").has(use):
		return
	var said := row(use)
	var run := Run.new()
	run.key = key
	run.use = use
	run.of = String(written.get("of", ""))
	run.labeled = String(written.get("labeled", ""))
	run.does = String(said["does"])
	run.on = bool(t.get("on", true))
	run.added = bool(t.get("added", false))
	if not run.labeled.is_empty():
		for k: String in rows:
			if rows[k] is Array and (rows[k] as Array).has(run.labeled):
				run.rows.append(k)
	elif rows.has(run.of):
		run.rows.append(run.of)
	if run.does == "fly" or String((DOES[run.does] as Dictionary)["on"]) == "row" and run.rows.is_empty():
		return
	# (another in its place runs as it is itself, not with what the episode said of the first)
	var other := String(t.get("use", use))
	var own: Dictionary = written.get("with", {}) if written.get("with") is Dictionary else {}
	if other != use and Data.keys("routines").has(other) and String(row(other)["does"]) == run.does:
		run.use = other
		said = row(other)
		own = {}
	run.label = String(said["label"])
	for k: String in fields_of(run.does):
		run.laid[k] = own.get(k, said[k])
	run.numbers = run.laid.duplicate(true)
	if t.get("with") is Dictionary:
		for k: String in t["with"]:
			if run.numbers.has(k):
				run.numbers[k] = t["with"][k]
	out.append(run)


## Rows [param rows] ([method Distribution.rows_of]) told what is run on each of them by [param runs]: `moves`, how its copies go
## ([Movers]: the numbers, what it `does`, and how it `steers` where it is driven), and `wakes`, when its lights come on. A row
## whose going is off is not shown - what travels is nowhere when it does not - and one whose waking or growing is off is lit, or
## grown, throughout; `once`, when it comes once, and one whose coming is off stands throughout.
static func on_rows(rows: Array, runs: Array[Run]) -> Array:
	var moves := {}
	var wakes := {}
	var grows := {}
	var onces := {}
	var surges := {}
	var steers := {}
	# (a label's first, so a row's own takes its place)
	for own: bool in [false, true]:
		for run in runs:
			if run.labeled.is_empty() != own:
				continue
			for k in run.rows:
				if Movers.HOWS.has(run.does):
					moves[k] = run
				elif run.does == "wake" and run.on:
					wakes[k] = run
				elif run.does == "grow" and run.on:
					grows[k] = run
				elif run.does == "once" and run.on:
					onces[k] = run
				elif run.does == "surge" and run.on:
					surges[k] = run
				elif run.does == "steer":
					steers[k] = run
	var out: Array = []
	for r: Dictionary in rows:
		var key := String(r["key"])
		var now := r.duplicate() if moves.has(key) or wakes.has(key) or grows.has(key) or onces.has(key) \
			or surges.has(key) else r
		if surges.has(key):
			now["surges"] = (surges[key] as Run).numbers
		if onces.has(key):
			now["once"] = (onces[key] as Run).numbers
		if wakes.has(key):
			now["wakes"] = (wakes[key] as Run).numbers["during"]
		if grows.has(key):
			now["grows"] = (grows[key] as Run).numbers
		if moves.has(key):
			var run: Run = moves[key]
			now["moves"] = run.numbers.merged({"does": run.does})
			if steers.has(key) and (steers[key] as Run).on and run.does == "travel":
				now["moves"]["steers"] = (steers[key] as Run).numbers
			if not run.on:
				now["tuned"] = (r.get("tuned", {}) as Dictionary).merged({"shown": false}, true)
		out.append(now)
	return out


## Materials [param mats], which draw the copies [param copies] of row [param row], told when each grows ([method on_rows]'s
## `grows`; nothing where it has none).
static func grow(mats: Array, row: Dictionary, copies: InstancedProps.Copies) -> void:
	if not row.get("grows") is Dictionary or copies.count() == 0:
		return
	var n: Dictionary = row["grows"]
	var during := _span(n["during"])
	var rise := Vector2(INF, -INF)
	for xf in copies.xforms:
		rise = Vector2(minf(rise.x, xf.origin.y), maxf(rise.y, xf.origin.y))
	for mat: ShaderMaterial in mats:
		mat.set_shader_parameter("copy_grows", Vector4(during.x, maxf(during.y, 0.0001), float(n["takes"]), float(n["climbs"])))
		mat.set_shader_parameter("copy_rise", rise)


## Materials [param mats], which draw [param mesh] for the copies of row [param row], told when they come once ([method on_rows]'s
## `once`; nothing where it has none).
static func once(mats: Array, row: Dictionary, mesh: AABB) -> void:
	if not row.get("once") is Dictionary:
		return
	var n: Dictionary = row["once"]
	for mat: ShaderMaterial in mats:
		mat.set_shader_parameter("copy_once", Vector4(float(n["at"]), maxf(float(n["rises"]), 0.0001), float(n["stays"]),
			float(n["depth"])))
		mat.set_shader_parameter("copy_once_goes", Vector2(float(n["drift"]), maxf(mesh.size.y, 0.0001)))


## Materials [param mats], which draw the copies of row [param row], [param tall] (m) as made, told of the swell that moves them
## ([method on_rows]'s `surges`; nothing where none does).
static func surge(mats: Array, row: Dictionary, tall: float) -> void:
	if not row.get("surges") is Dictionary:
		return
	var n: Dictionary = row["surges"]
	for mat: ShaderMaterial in mats:
		mat.set_shader_parameter("copy_surge", Vector4(float(n["far"]), TAU / maxf(float(n["seconds"]), 0.1),
			TAU / maxf(float(n["long"]) * 0.01, 1e-5), float(n["roils"])))
		mat.set_shader_parameter("copy_surge_tall", maxf(tall, 1e-4))


## The bells [param runs] ring in the episode numbered [param seed], each as a [Soundscape]'s `bells` has one: its size, place and
## first ringing drawn for it.
static func bells_of(runs: Array[Run], seed: int) -> Array:
	var out: Array = []
	for run in runs:
		if run.does != "ring" or not run.on:
			continue
		var rng := RandomNumberGenerator.new()
		for i in int(run.numbers["bells"]):
			rng.seed = hash([seed, "bells", run.key, i])
			var bell := {}
			for k: String in ["size", "distance", "from", "first"]:
				var span := _span(run.numbers[k])
				bell[k] = snappedf(rng.randf_range(span.x, span.y), 0.01)
			for k: String in ["every", "strokes", "gap", "uneven", "clang", "volume"]:
				bell[k] = run.numbers[k]
			out.append(bell)
	return out


static func _span(v: Variant) -> Vector2:
	return Vector2(float(v[0]), float(v[1])) if v is Array and (v as Array).size() == 2 else Vector2.ZERO


## Every routine an episode may run, as its writer is told them: `{key, what, on, numbers}`, its numbers with what each is here.
static func told() -> Array:
	var out: Array = []
	for k in keys():
		var r := row(k)
		var does := String(r["does"])
		if does == "fly":
			continue
		var numbers := PackedStringArray()
		var fields := fields_of(does)
		for f: String in fields:
			numbers.append("`%s` %s" % [f, JSON.stringify(r[f])])
		out.append({"key": k, "what": String(r["blurb"]), "does": does, "numbers": ", ".join(numbers)})
	return out


## What each kind of routine does and the numbers it takes, as a writer of runs is told: `{key, what, fields}`.
static func does_told() -> Array:
	var out: Array = []
	for d: String in DOES:
		if d == "fly":
			continue
		var fields := PackedStringArray()
		var all := fields_of(d)
		for f: String in all:
			fields.append("`%s` %s" % [f, String((all[f] as Dictionary)["blurb"])])
		out.append({"key": d, "what": String((DOES[d] as Dictionary)["blurb"]), "fields": " ".join(fields)})
	return out

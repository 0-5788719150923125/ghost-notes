extends RefCounted
class_name PlacedRows

## PlacedRows - the rows of the open episode's `distributions.json` ([Distribution]) as a card lists and tunes them: each one's
## entry, and its form - shown or not, how many, how large, how bright, the set of colors each part takes. How they are tuned is
## the open episode's own ([EpisodeOwn], [constant OWN_ROW]), one store whichever card a row is on.
##
## A ROW IS ON ONE CARD: what lives ([method lives]) is the Agents card's ([LivingRows]), the rest the Distributions card's
## ([DistributionsCard]).
##
## Use: give it the [member panel] and what to [member tell] after a change.
##
## Test: tests/world/placed_rows_unit.gd.

## The row of an episode's own that keeps how its rows are tuned ([EpisodeOwn]).
const OWN_ROW := "distributions.rows"
const FILE := "distributions.json"
## How one row is tuned ([method Distribution.tuned]).
const ROW := {
	"shown": {"label": "Shown", "type": "toggle", "default": true, "blurb": "Whether it is there at all."},
	"many": {"label": "How many", "type": "fraction", "default": 1.0,
		"blurb": "How many of its copies stand, of those the episode laid: 1 every one."},
	"size": {"label": "Size", "type": "number", "default": 1.0, "min": 0.3, "max": 3.0, "step": 0.05,
		"blurb": "Times the size the episode gave each copy."},
	"glow": {"label": "Glow", "type": "number", "default": 1.0, "min": 0.0, "max": 4.0, "step": 0.05,
		"blurb": "Times the light of its own each copy shines with, its lit windows too."},
}
## The choice of no set for a part.
const OWN := "own"

var panel: ReadingPanel = null
## Called once a row is tuned, to hand it to the playing show.
var tell := func() -> void: pass
## Whether a row is taken off by its entry's ×, and put back by whoever lists it, rather than by a switch in its form.
var takes_off := false
## Which entries are open, by key ([EntryCard]).
var open := {}


## Whether row [param row] lives: it is played by a figure that acts ([LivingFigures]), or one of [param runs] has it roost or
## beat its wings.
static func lives(row: Dictionary, runs: Array[Routines.Run]) -> bool:
	if not String(DataPath.record(row.get("acts")).get("figure", "")).is_empty():
		return true
	return runs.any(func(run: Routines.Run) -> bool:
		return run.rows.has(String(row["key"])) \
			and (run.does == "roost" or run.does == "travel" and float(run.numbers.get("flap", 0.0)) > 0.0))


## The rows of [param file] that live ([param living]), or those that do not.
static func of(file: Dictionary, living: bool) -> Array[Dictionary]:
	var runs := Routines.runs_of(file)
	var out: Array[Dictionary] = []
	for row: Dictionary in Distribution.rows_of(file):
		if lives(row, runs) == living:
			out.append(row)
	return out


## What row [param row] of [param file] does, a line: its routines, else what its figure does.
static func doing(row: Dictionary, file: Dictionary) -> String:
	var out := PackedStringArray()
	for run in Routines.runs_of(file):
		if run.rows.has(String(row["key"])):
			out.append(run.label)
	if out.is_empty():
		var does: Variant = DataPath.record(row.get("acts")).get("does")
		for act: Variant in does if does is Dictionary else {}:
			out.append(String(act))
	return ", ".join(out)


# --- the open episode -----------------------------------------------------------------------------

func dir() -> String:
	var feed := panel.episode_feed() if panel != null and is_instance_valid(panel) else null
	return feed.folder() if feed != null else ""


## How the open episode's rows are tuned: row key -> its [constant ROW] values, its `colors` and the `figure` redrawn for it
## ([LivingDesign]), what is left out as laid.
func tuning() -> Dictionary:
	return tuning_in(dir())


static func tuning_in(at: String) -> Dictionary:
	var rows: Variant = EpisodeOwn.held(at).get("rows")
	var t: Variant = (rows as Dictionary).get(OWN_ROW) if rows is Dictionary else null
	return (t as Dictionary).duplicate(true) if t is Dictionary else {}


## Whether a hand took row [param row] off the open episode.
func is_off(row: String) -> bool:
	return (tuning().get(row, {}) as Dictionary).get("shown") == false


## Row [param row] taken off the open episode ([param off]) or put back.
func take_off(row: String, off: bool) -> void:
	_tune(row, "shown", not off, true)


func _tune(row: String, k: String, v: Variant, default: Variant) -> void:
	tune(dir(), row, k, v, default)
	tell.call()


## Value [param k] of row [param row] of the episode in folder [param at] set to [param v], let go where it is [param default].
static func tune(at: String, row: String, k: String, v: Variant, default: Variant = null) -> void:
	if at.is_empty():
		return
	var all := tuning_in(at)
	var mine: Dictionary = all.get(row, {}) if all.get(row) is Dictionary else {}
	if v == null or v == default:
		mine.erase(k)
	else:
		mine[k] = v
	if mine.is_empty():
		all.erase(row)
	else:
		all[row] = mine
	var own := EpisodeOwn.read(at)
	var rows: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
	if all.is_empty():
		rows.erase(OWN_ROW)
	else:
		rows[OWN_ROW] = all
	own["rows"] = rows
	var err := EpisodeOwn.write(at, own)
	if not err.is_empty():
		push_warning("ghost: PlacedRows - %s" % err)


func file() -> Dictionary:
	return file_in(dir())


## The `distributions.json` of the episode in folder [param at], {} for none. A CARD'S QUESTION, ON THE APP'S THREAD: a great
## place's laws take a second or two to read, so one not held yet is read on a worker, and until it is there this answers what was
## read of it last ({} at first) - whoever shows it asks again as it looks again. A test and a render wait for it.
static func file_in(at: String) -> Dictionary:
	var path := at.path_join(FILE)
	if at.is_empty() or not FileAccess.file_exists(path):
		return {}
	# (not taken the moment it is parsed: its worker goes on to what its cards list)
	if ShowFeed.render_waits() and not reads_aside_in_tests or not _reading.has(at) and Files.is_held(path, _parsed):
		var d: Variant = Files.held(path, _parsed)
		return _keep(at, d if d is Dictionary else {})
	if not _reading.has(at):
		_reading[at] = true
		_read_aside(at)
	return _last.get(at, {})


static var reads_aside_in_tests := false
static var _reading := {}         # the folders whose place a worker is reading
static var _last := {}            # folder -> what was last read of its place
const LAST_MOST := 8


static func _read_aside(at: String) -> void:
	var d: Variant = await Workers.away(_read_whole.bind(at.path_join(FILE)), "a place read for its cards")
	_reading.erase(at)
	_keep(at, d if d is Dictionary else {})


# A worker's: the place, and the everyday things it copies made ready for the card that lists them.
static func _read_whole(path: String) -> Variant:
	var d: Variant = Files.held(path, _parsed)
	if d is Dictionary:
		var common := PropMakes.common()
		for row: Dictionary in Distribution.rows_of(d):
			for m: Dictionary in row["members"]:
				if common.has(String(m["thing"])):
					PropMakes.shipped_written(String(m["thing"]))
	return d


static func _keep(at: String, d: Dictionary) -> Dictionary:
	if not _last.has(at) and _last.size() >= LAST_MOST:
		_last.clear()
	_last[at] = d
	return d


static func _parsed(path: String) -> Variant:
	return TrueLengths.read(path)


## The entry of row [param row] on a card: its line ([param line], "" how it is laid), and its form as it is opened, under what
## [param over] makes (`() -> Control`), where it is given.
func entry(row: Dictionary, sets: Dictionary, scale: float, line := "", over := Callable()) -> EntryCard:
	var key := String(row["key"])
	var e := EntryCard.of(Entry.new("row:" + key, String(row["label"]) if not String(row["label"]).is_empty() else key,
		row_line(row, scale) if line.is_empty() else line,
			"One of the episode's distributions: copies laid out and each made its own."), open)
	e.fill_on_open(func() -> void:
		if over.is_valid():
			e.options.add_child(over.call())
		e.options.add_child(_row_form(row, sets)))
	return e


func _row_form(row: Dictionary, sets: Dictionary) -> SchemaForm:
	var key := String(row["key"])
	var laid: Dictionary = row.get("colors", {})
	var fields := ROW.duplicate(true)
	if not lights(row):
		fields.erase("glow")
	if takes_off:
		fields.erase("shown")
	var names := PackedStringArray(sets.keys())
	for part in _parts_of(row):
		fields["color:" + part] = {"label": part.capitalize(), "type": "choice", "default": String(laid.get(part, OWN)),
			"options": [OWN] + Array(names), "labels": {OWN: "as made"},
				"blurb": "The set of colors its %s is drawn from, each copy its own." % part}
	return SchemaForm.bound(fields,
		func(k: String) -> Variant:
			var mine: Dictionary = tuning().get(key, {})
			if k.begins_with("color:"):
				return (mine.get("colors", {}) as Dictionary).get(k.trim_prefix("color:"))
			return mine.get(k),
		func(k: String, v: Variant) -> void:
			if not k.begins_with("color:"):
				_tune(key, k, v, (ROW[k] as Dictionary)["default"])
				return
			var part := k.trim_prefix("color:")
			var colors: Dictionary = (tuning().get(key, {}) as Dictionary).get("colors", {})
			if v == null or String(v) == String(laid.get(part, OWN)):
				colors.erase(part)
			else:
				colors[part] = String(v)
			_tune(key, "colors", colors, {}))


## The parts of what [param row] copies that may be colored apart: those its episode colors, then each material of its props.
func _parts_of(row: Dictionary) -> PackedStringArray:
	var out := PackedStringArray((row.get("colors", {}) as Dictionary).keys())
	var got: Variant = (panel.document_parts["parts"] as Callable).call() if panel != null \
		and panel.document_parts.get("parts") is Callable else {}
	var makes: Variant = DataPath.at(got, ["parts", "set", "makes"])
	var plan: Variant = Files.held(dir().path_join("plan.json"), _parsed)
	var adds: Variant = (plan as Dictionary).get("adds", []) if plan is Dictionary else []
	for m: Dictionary in row["members"]:
		var choice := PropMakes.make_for(String(m["thing"]), makes if makes is Dictionary else {}, adds if adds is Array
			else [])
		var mats: Variant = PropMakes.spec("member", choice, 0).get("materials") if not choice.is_empty() else null
		for k: Variant in mats if mats is Dictionary else {}:
			if ColorSets.part_for(String(k), {}.merged(_as_keys(out))).is_empty():
				out.append(String(k))
	return out


static func _as_keys(names: PackedStringArray) -> Dictionary:
	var out := {}
	for n in names:
		out[n] = true
	return out


## Whether row [param row] shines: its law gives a glow, or its things' lit parts a light.
static func lights(row: Dictionary) -> bool:
	return (row.get("law", []) as Array).any(func(t: Variant) -> bool:
		return t is Dictionary and String((t as Dictionary).get("name", "")) in ["glow", "lit"])


## How many times the copies of a row are drawn to tell how tall they come ([method tall_of]).
const TALL_TRIES := 64


## How tall the copies of [param row] stand in a place at [param scale], said ("11 to 15 m tall"); "" where it is their ground's
## to say, or their layout's.
static func tall_of(row: Dictionary, scale: float) -> String:
	for t: Variant in row.get("law", []):
		var term := DataPath.record(t)
		if String(term.get("name", "")) != "h":
			continue
		var names := Formula.names_in(String(term.get("formula", "")))
		for n in names:
			if not n.begins_with("r") or not n.substr(1).is_valid_int():
				return ""
		var made := Formula.compile(String(term["formula"]), names)
		if not bool(made["ok"]):
			return ""
		var r := Roll.rng(1, "tall")
		var lo := INF
		var hi := -INF
		for i in TALL_TRIES:
			var at := {}
			for n in names:
				at[n] = r.randf()
			var h := float(Formula.run(made["code"], at))
			lo = minf(lo, h)
			hi = maxf(hi, h)
		var by := scale / 100.0 if scale > 0.0 else 1.0
		return Measure.span(lo * by, hi * by, 2) + " tall"
	return ""


## Row [param row]'s line: how it is laid, how tall its copies stand in a place at [param scale], and what its parts are colored
## from.
static func row_line(row: Dictionary, scale := 0.0) -> String:
	var out := PackedStringArray([String((row["layout"] as Dictionary).get("use", ""))])
	var tall := tall_of(row, scale)
	if not tall.is_empty():
		out.append(tall)
	var tiles: Array = row.get("tiles", [])
	if tiles.size() == 2:
		out.append("%d tiles out" % int(tiles[1]))
	for part: Variant in row.get("colors", {}):
		out.append("%s: %s" % [part, row["colors"][part]])
	return " · ".join(out)

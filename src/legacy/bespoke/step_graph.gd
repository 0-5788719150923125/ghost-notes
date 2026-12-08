extends RefCounted
class_name StepGraph

## StepGraph - the steps a table show's episode is made in, as rows the one walk reads ([StepRows]: [method
## TableEpisode.steps], [method TableEpisode.needs], [method ShowProducer._make]).
##
## A row is one kind of step, keyed by its name, `K` standing for what it is made once for each of (a card, a beat, a layer, a
## printing); its fields are the walk's ([StepRows]). The predicates, lists and K a row names are methods of [TableEpisode], its
## makers methods of [TableProducer], which answers the generic loop ([ShowProducer]) from here.
##
## What is real logic - which printing's back a card waits for, the passage before a beat, a page's window - stays a small named
## method of the episode the rows name, never an expression in a row.

## Where the rows are kept: `shapes`, the shapes an episode's steps take, the first that fits ([method
## TableEpisode.step_shape]); `steps`, the table's steps, a row each, in the order they are made; `shown`, the rows the Episode
## card shows that are no step of their own (a beat, shown as its passage is made), each `after` the row it follows.
const ROWS := "res://data/steps/table.json"
static var SHAPES: Dictionary = Registry.rows_at(ROWS + "#shapes")
static var STEPS: Dictionary = Registry.rows_at(ROWS + "#steps")
## The fields the table's rows add for the Episode card ([method shown]): `again`, whether the step has a redo of its own;
## `shown`, what the card calls it where that is not its `label`.
const OWN := ["again", "shown"]

## The one walk over [member STEPS], made the first time an episode asks for its steps. What other classes' static fields read
## as they are made ([TableProducer], [EpisodeCard]: who makes a step, whether locally, its tools) is read off [member STEPS]
## itself ([method row_of], [method _field]), since the walk's own script may not be loaded yet then.
static func walk() -> StepRows:
	if _walk == null:
		_walk = StepRows.new(STEPS, SHAPES, OWN)
	return _walk


static var _walk: StepRows = null


## Every step of [param ep], in the order it is made.
static func steps_of(ep: TableEpisode) -> Array:
	return walk().steps_of(ep)


## What [param step] of [param ep] is made from: the steps that must exist before it can be. [] for a step no row names.
static func needs_of(ep: TableEpisode, step: String) -> Array:
	return walk().needs_of(ep, step)


## How the producer makes [param step] of [param ep]: `{method, args, finish}`, {} for a step no row names.
static func maker_of(ep: TableEpisode, step: String) -> Dictionary:
	return walk().maker_of(ep, step)


## Who makes [param step], as its record names them: its row's `by`, "agent" where it names none.
static func by_of(step: String) -> String:
	return String(_field(step, "by", "agent"))


## Whether [param step] is made here with no agent.
static func local_of(step: String) -> bool:
	return bool(_field(step, "local", false))


## The tools script a draft of [param step] resumes with; "" where it does not resume.
static func resumes_of(step: String) -> String:
	return String(_field(step, "resumes", ""))


## The `rules/` file [param step]'s maker is told by in [param ep] ("table/painter"); "" where its row names none.
static func rules_of(ep: TableEpisode, step: String) -> String:
	return walk().rules_of(ep, step)


## Who makes each kind of step (a step's first word -> its rows' `by`), for what names a maker by the kind.
static func makers() -> Dictionary:
	if _makers.is_empty():
		for key: Variant in STEPS:
			var row: Dictionary = STEPS[key]
			if row.has("by"):
				_makers[String(key).get_slice(":", 0)] = String(row["by"])
	return _makers


static var _makers := {}


## The key of [param step]'s row: its own name, else its name with its last word `K`; "" for none.
static func row_of(step: String) -> String:
	if STEPS.has(step):
		return step
	var at := step.rfind(":")
	var key := step.left(at) + ":K" if at > 0 else ""
	return key if STEPS.has(key) else ""


## Field [param field] of [param step]'s row, [param default] where it has none.
static func _field(step: String, field: String, default: Variant) -> Variant:
	return (STEPS.get(row_of(step), {}) as Dictionary).get(field, default)


## What is wrong with [param rows] (rows of [member STEPS]'s shape), read against the episode and producer that answer their
## names ([method StepRows.problems]). [] for none.
static func problems(rows: Dictionary, episode: Object, producer: Object) -> PackedStringArray:
	return StepRows.new(rows, SHAPES, OWN).problems(episode, producer)


## The rows the Episode card shows, in its order: each step's (`{label, again}`, its label what the card calls it) and, after the
## row it follows, each shown row that is no step of its own.
static func shown() -> Dictionary:
	if _shown.is_empty():
		var extra: Dictionary = Registry.rows_at(ROWS + "#shown")
		for key: Variant in STEPS:
			var row: Dictionary = STEPS[key]
			_shown[key] = {"label": String(row.get("shown", row["label"])), "again": bool(row.get("again", false))}
			for x: Variant in extra:
				var more: Dictionary = extra[x]
				if String(more.get("after", "")) == String(key):
					_shown[x] = {"label": String(more["label"]), "again": bool(more.get("again", false))}
		_shown.make_read_only()
	return _shown


static var _shown := {}

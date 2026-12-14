extends "res://tests/unit_ok_case.gd"

## pipeline_unit - a show made in steps, read from its file ([Pipeline]).
##
##   a unit of tests/note/note_units_check.gd (`-- --only=pipeline_unit`)
##
## - Every file of data/pipelines/ is sound: its names, formulas, steps, gatherers, rules and tools are there, nothing is made
##   from what comes after it, and no maker is told of a step it does not need (control: a planted row of each fault is said).
## - Which steps there are follows what is made: a count read from a step's file, a yes where a word is that, a list's members;
##   one `beside` another comes right after it (control: with nothing made, only the first).
## - What a step is made from: its own one of the same `each`, all of another, those a name says, the first there is of several;
##   one the episode has not is passed over, and one only waited for is told apart from one it is made from.
## - Every name a script asks of an episode outright is one some pipeline works out, or one [method Episode.handed] gives
##   (control: one nobody gives).

const ROWS := {"label": "Two", "blurb": "Two voices.",
	"reads": {"turns": {"of": "plan", "field": "turns"}, "sung": {"of": "plan", "field": "how", "is": "sung"},
		"quiet": {"of": "plan", "field": "quiet", "else": []}, "asks": {"of": "ask:K", "field": "silent", "else": false},
		"who": {"handed": "who"}, "cast": {"handed": "cast"},
			"before": {"asks": "index_of", "with": [{"name": "cast"}, "name", {"name": "quiet"}, "after", "k"]}},
	"terms": [{"name": "said", "formula": "turns * (1 - sung)"}],
	"steps": {
		"plan": {"label": "Plan", "blurb": "b", "by": "planner"},
		"note:K": {"label": "Note", "blurb": "b", "each": "who", "needs": ["plan"]},
		"ask:K": {"label": "Ask", "blurb": "b", "by": "first", "each": "said", "needs": ["plan", "note:K",
			{"first": [{"step": "reply:K", "k": "k - 1"}, "plan"]}]},
		"reply:K": {"label": "Reply", "blurb": "b", "by": "second", "beside": "ask:K", "has": "1 - asks",
			"needs": ["ask:K", {"step": "note:K", "k": "k", "order": true}]},
		"song": {"label": "Song", "blurb": "b", "has": "sung", "needs": ["plan"]},
		"all": {"label": "All", "blurb": "b", "local": true, "needs": ["reply:K", {"step": "song", "where": "sung"}]}}}


## An episode in memory: what each step made, and what it is handed.
class Held extends Episode:
	var files := {}

	func has(step: String) -> bool:
		return files.has(step)

	func kept_value(step: String) -> Variant:
		return files.get(step)


func _init() -> void:
	for key in Data.keys("pipelines"):
		var said := Pipeline.of(key).problems()
		_ok(said.is_empty(), "data/pipelines/%s.json is sound: %s" % [key, "\n  ".join(said)])
	var p := Pipeline.new(Schema.filled(ROWS, Pipeline.SCHEMA), "two")
	_ok(p.problems().is_empty(), "the fixture is sound: %s" % [p.problems()])
	var ep := Held.new()
	ep.pipeline = p
	_ok(ep.steps() == ["plan", "all"], "with nothing made, what asks nothing is there: %s" % [ep.steps()])
	ep.files = {"plan": {"turns": 2, "how": "said"}}
	ep.given = {"who": ["ada", "bo"]}
	_ok(ep.steps() == ["plan", "note:ada", "note:bo", "ask:1", "reply:1", "ask:2", "reply:2", "all"],
		"its turns, each reply right after its ask: %s" % [ep.steps()])
	ep.files["ask:1"] = {"silent": true}
	_ok(not ep.steps().has("reply:1") and ep.steps().has("reply:2"), "one of many has none by what its own file says")
	_ok(ep.needs("ask:2") == ["plan", "note:ada", "note:bo"], "all of another each, and the first there is: %s"
		% [ep.needs("ask:2")])
	ep.files.erase("ask:1")
	_ok(ep.needs("ask:2") == ["plan", "note:ada", "note:bo", "reply:1"] and ep.needs("reply:2") == ["ask:2"]
		and ep.needs("all") == ["reply:1", "reply:2"] and ep.needs("nothing:1") == [],
		"the one before, its own, and all of them: %s" % [ep.needs("all")])
	ep.files["plan"] = {"turns": 2, "how": "sung"}
	_ok(ep.steps() == ["plan", "note:ada", "note:bo", "song", "all"] and ep.needs("all") == ["song"],
		"the word read another way is another show: %s" % [ep.steps()])
	_ok(ep.order_only("note:ada", "reply:1") and not ep.order_only("ask:1", "reply:1"), "only waited for, or made from")
	ep.given = {"cast": [{"name": "Ada"}, {"name": "Bo"}]}
	ep.files["plan"] = {"turns": 1, "quiet": [{"after": "bo"}]}
	_ok(int(ep.says("before", 1)) == 2 and int(ep.says("before", 2)) == 0, "which of a list another's name means")
	_table()
	_faults()
	_asked()
	print("pipeline_unit: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)


# The table's own, by what each kind of show has.
func _table() -> void:
	var ep := Held.new()
	ep.pipeline = Pipeline.of("table")
	ep.given = {"format": "table", "dir": ""}
	var cards := func(n: int) -> Dictionary: return {"spread": {"positions": range(n).map(func(_i: int) -> Dictionary: return {"name": "A"})},
		"look": {}, "staging": {"source": "deck"}}
	ep.files = {"plan": cards.call(2)}
	_ok(ep.needs("design:2") == ["draw", "design:1"] and ep.needs("design:1") == ["draw"] and ep.steps().has("check:2")
		and ep.needs("say:1").has("say:intro") and ep.needs("say:close") == ["say:2"], "cards drawn: %s" % [ep.needs("say:1")])
	var plan: Dictionary = cards.call(2)
	plan["staging"] = {"source": "none"}
	ep.files = {"plan": plan}
	_ok(not ep.steps().has("design:1") and ep.steps().has("image:backdrop") and ep.needs("say:2") == ["say:1"], "none drawn: %s"
		% [ep.steps()])
	ep.files = {"plan": plan.merged({"game": true})}
	_ok(ep.steps().slice(0, 4) == ["plan", "draw", "prep", "diorama"] and not ep.steps().has("image:backdrop")
		and ep.needs("say:intro") == ["prep", "diorama", "table"], "a game: %s" % [ep.steps()])


func _faults() -> void:
	var bad := func(change: Callable) -> PackedStringArray:
		var rows: Dictionary = ROWS.duplicate(true)
		change.call(rows["steps"], rows)
		return Pipeline.new(Schema.filled(rows, Pipeline.SCHEMA)).problems()
	var faults := {
		"a name nobody gives": func(s: Dictionary, _d: Dictionary) -> void: s["song"]["has"] = "sang",
		"one of many said of all": func(s: Dictionary, _d: Dictionary) -> void: s["song"]["has"] = "asks",
		"made from one after it": func(s: Dictionary, _d: Dictionary) -> void: s["plan"]["needs"] = ["song"],
		"a step no row is": func(s: Dictionary, _d: Dictionary) -> void: s["song"]["needs"] = ["tune"],
		"told before it is made": func(s: Dictionary, _d: Dictionary) -> void: s["ask:K"]["told"] = {"song": {"of": "song"}},
		"a gatherer nobody is": func(_s: Dictionary, d: Dictionary) -> void: d["reads"]["turns"] = {"asks": "everything"},
		"handed too much": func(_s: Dictionary, d: Dictionary) -> void: d["reads"]["before"] = {"asks": "has_key", "with": [1, 2, 3]},
		"two makers of one kind": func(s: Dictionary, _d: Dictionary) -> void: s["ask:first"] = {"label": "A", "blurb": "b", "by": "third"},
		"an agent's rules made here": func(s: Dictionary, _d: Dictionary) -> void: s["all"]["rules"] = "table/producer",
		"rules that are not there": func(s: Dictionary, _d: Dictionary) -> void: s["plan"]["rules"] = "table/nobody"}
	for name: String in faults:
		var said: PackedStringArray = bad.call(faults[name])
		_ok(said.size() >= 1, "%s is said: %s" % [name, said])
	_ok((bad.call(func(s: Dictionary, _d: Dictionary) -> void: s["ask:K"]["told"] = {"plan": {"of": "plan"}}) as PackedStringArray).is_empty(),
		"control: told what it needs, nothing is")


# Every `fact("x")`, `copied("x")`, `says("x")` and `handed("x")` written out in src/ names something.
func _asked() -> void:
	var facts := {}
	for key in Data.keys("pipelines"):
		var by := Pipeline.of(key)
		facts.merge(by._reads)
		facts.merge(by._terms)
	var given := {}
	for m in RegEx.create_from_string("(?m)^\\t\\t\"(\\w+)\":$").search_all(FileAccess.get_file_as_string("res://src/note/episode.gd")):
		given[m.get_string(1)] = true
	var lost := PackedStringArray()
	for path in _scripts("res://src"):
		lost.append_array(_lost(FileAccess.get_file_as_string(path), path, facts, given))
	_ok(given.has("earlier") and lost.is_empty(), "every name asked of an episode is given: %s" % ", ".join(lost))
	_ok(_lost("ep.fact(\"nobody\")\nep.handed(\"nothing\")\nep.handed(\"seed\")", "x", facts, given).size() == 2,
		"control: one nobody gives is said")


# Every script under [param dir] but the episode's own, which names what it is handed as a step is made.
static func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and f != "episode.gd":
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out


static func _lost(text: String, at: String, facts: Dictionary, given: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for m in RegEx.create_from_string("\\.?\\b(fact|copied|says|handed)\\(\"(\\w+)\"\\)").search_all(text):
		if not (given if m.get_string(1) == "handed" else facts).has(m.get_string(2)):
			out.append("%s: %s" % [at.get_file(), m.get_string()])
	return out

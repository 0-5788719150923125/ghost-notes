extends PipelineSection
class_name MadeSteps

## MadeSteps - THE PIPELINE'S ONE VIEW ([PipelineCard]): what a card makes for a note, as the steps its maker lists and a row of
## the card each ([PipelineRow]). A card hands one ([method of]) made from its rows and itself, the maker: the rows say what each
## kind of step is called and stands under, who makes it and what its ⟳ and ✎ do; the maker lists the steps, says what each is
## made from ([StepPlan]), says where each stands and makes it. GENERATE WALKS THE STEPS: each not made, failed or stale (but
## where its row keeps one stale), whose steps it is made from are made, is made by its maker - and at the Pipeline's next ask the
## rest, so a step made from another is made once that one is. Its heading's button says the same for every section ([method
## make_tip]).
##
## A row is one kind of step, keyed by its name (`K` its last word for one made once each of something: [method StepPlan.row_of]);
## its fields, besides its `label` and `blurb`:
##   group        the group it stands in on the card
##   again        what its ⟳ does: a job of its `rules` file ([method Rules.job]; `true` the file's `again`, else the job's name),
##                filled with its row's [member PipelineRow.vars] and `made`; none: no ⟳
##   asks         what its ⟳ throws away besides what it remakes, a job of the same file, said once something is made
##   edit         what its ✎ does, in words (`{{label}}` its name), offered where its row's vars say `edits`
##   role         who makes it: a role of the note's agents, or the builder ([member PipelineRow.role]); none, its section's
##   keeps_stale  Generate passes it by stale: made under another look, it plays until its ⟳
##   lasts how long it takes, in words, where that is long enough to say on its heading (`about an hour, on the graphics card`) by
##   who makes it; none where code makes it and names nobody local true where it is made here with no agent rules the `rules/`
##   file its maker is told by
##
## The maker answers by name ([method problems] holds it):
##   made_steps() -> Array  the steps listed now, in order  (required)
##   made_needs(step) -> Array  what a step is made from: the steps Generate makes first (default: nothing)
##   step_row(step, row)    where the step stands, on its row: its state, what it says, its vars, any of the rest  (required)
##   step_redo(step)        its ⟳ (required where a row has `again`), and how Generate makes it where there is no step_make
##   step_make(step)        how Generate makes it, where that is not its ⟳
##   step_edit(step)        its ✎ (required where a row has `edit`)
## and, for the section, each where the default is not it:
##   made_row_of(step) -> String  the row a step stands under (default: its own, else its last word K: [method StepPlan.row_of])
##   made_shown() -> bool   listed now (default: while any step is)
##   made_generate()        Generate (default: the walk above)
##   made_busy() -> bool    making anything (default: a row running or queued)
##   made_missing() -> bool Generate has work here (default: a step it would make)
##   made_stop()            ends all that made_busy says is under way  (required)
##   made_tick()  made_line() -> String  made_blocked() -> String
##   made_stops() -> bool   made_stop ends what is being made now (default: yes)
##   made_walked() -> bool  Generate's walk stops at it (default: yes)
##   made_remakes() -> Array  the steps Regenerate makes again (default: none, so it is not offered), by their keys
##   made_remake(steps)     those made again (default: each one's ⟳)
##   made_leave()           the panel going: what must not outlive it stopped (default: nothing - a card's work is its own)
##   made_left(feed)        an episode left: what is being made of it stopped
##   made_group_said(group) -> String  made_group_again(group) -> PipelineRow
## A maker that holds what it lists itself may be its own view ([method take]: [EpisodeSteps], [ActorPipeline]).
##
## Test: tests/note/made_steps_unit.gd.

## The fields of a row the view reads, besides its label and blurb.
const FIELDS := ["group", "again", "asks", "edit", "keeps_stale", "lasts", "by", "local", "rules", "role"]
## The section's own answers a maker may give, each with the default it replaces.
const HOOKS := ["made_needs", "made_shown", "made_generate", "made_busy", "made_missing", "made_stop", "made_tick", "made_leave",
	"made_left", "made_line", "made_blocked", "made_stops", "made_walked",
	"made_remakes", "made_remake", "made_group_said", "made_group_again", "made_row_of", "step_make",
	"step_edit"]
## The states Generate makes a step from.
const WANTING := ["missing", "failed", "stale"]

## The rows its steps stand under: step key -> row.
var step_rows: Dictionary
## Who makes them, and says where each stands: itself where it is its own view (held so, never as a reference to itself).
var maker: Object:
	get:
		return self if _own else _maker

var _maker: Object = null
var _own := false

var _has := {}                   # a hook of [constant HOOKS] -> whether the maker answers it


## A section titled [param named] of [param rows] (step key -> row), made by [param by], of the card
## [param card] (the maker where none is given).
static func of(named: String, rows: Dictionary, by: Object, card: Object = null) -> MadeSteps:
	var s := MadeSteps.new()
	s.take(named, rows, by, card)
	return s


## Titled [param named], of [param rows], made by [param by], of the card [param card] (the maker where none is given): what
## [method of] makes, for a view made otherwise.
func take(named: String, rows: Dictionary, by: Object, card: Object = null) -> void:
	title = named
	step_rows = rows
	_own = by == self
	_maker = null if _own else by
	owner = card if card != null else (null if _own else by)
	for h: String in HOOKS:
		_has[h] = by.has_method(h)


## The steps listed now, in order.
func listed() -> Array:
	if not _alive():
		return []
	return Glance.once([self, "listed"], Callable(maker, &"made_steps")) as Array


## A row at a time: its steps listed here, so each is a piece of its own.
func pieces() -> Array[Callable]:
	var out: Array[Callable] = [shown]
	if shown():
		for step: Variant in listed():
			out.append(row_of.bind(String(step)))
	out.append_array([missing, busy, remakes, line] as Array[Callable])
	return out


func shown() -> bool:
	if not _alive():
		return false
	return bool(Glance.once([self, "shown"], Callable(maker, &"made_shown"))) if _has["made_shown"] else not listed().is_empty()


func rows() -> Array:
	var out: Array = []
	for step: Variant in listed():
		out.append(row_of(String(step)))
	return out


## [param step]'s row: where it stands as its maker says, and the rest as its step's row says.
func row_of(step: String) -> PipelineRow:
	return Glance.once([self, "row", step], _row_of.bind(step)) as PipelineRow


func _row_of(step: String) -> PipelineRow:
	var key := _row_key(step)
	var row: Dictionary = step_rows.get(key, {})
	var r := PipelineRow.new(step, String(row.get("label", step)), String(row.get("group", "")))
	r.role = String(row.get("role", ""))
	r.keeps_stale = bool(row.get("keeps_stale", false))
	r.about = about(String(row.get("blurb", "")), step)
	maker.call(&"step_row", step, r)
	var going := r.state == "running" or r.state == "queued"
	if going:
		r.wraps = true
	var made := r.state == "made" or r.state == "stale"
	var vars := {"made": made}
	vars.merge(r.vars, true)
	var rules := String(row.get("rules", ""))
	var again: Variant = row.get("again")
	if r.again.is_empty() and again != null and not rules.is_empty():
		r.again = Rules.job(rules, "again" if again is bool else String(again), vars)
	if not r.again.is_empty():
		if not r.redo.is_valid():
			r.redo = _redo.bind(step)
		if going:
			r.open = false
	if r.asks.is_empty() and row.has("asks") and bool(vars["made"]):
		r.asks = Rules.job(rules, String(row["asks"]), vars)
	if row.has("edit") and bool(vars.get("edits", false)) and not r.edit.is_valid():
		r.edit_tip = Rules.fill(String(row["edit"]), {"label": r.label})
		r.edit = Callable(maker, &"step_edit").bind(step)
	return r


## What a row says a step is ([param blurb]), the K of a step made once each of something as [param step] has it.
static func about(blurb: String, step: String) -> String:
	if not step.contains(":"):
		return blurb
	return RegEx.create_from_string("\\bK\\b").sub(blurb, step.get_slice(":", step.get_slice_count(":") - 1), true)


## Whether Generate makes the step on [param r] (its step's row [param row]): not made, failed, or stale where its row does not
## keep one stale; never one kept by its padlock.
static func wants(r: PipelineRow, row: Dictionary) -> bool:
	if r.locked or not WANTING.has(r.state):
		return false
	return r.state != "stale" or not bool(row.get("keeps_stale", false))


func make() -> void:
	if not _alive():
		return
	if _has["made_generate"]:
		maker.call(&"made_generate")
		return
	var at := {}
	for r: Variant in rows():
		at[(r as PipelineRow).key] = r
	for step: String in at:
		var r: PipelineRow = at[step]
		if not wants(r, step_rows.get(_row_key(step), {})):
			continue
		var ready := true
		for need: Variant in (maker.call(&"made_needs", step) if _has["made_needs"] else []):
			var n: PipelineRow = at.get(String(need))
			if n != null and n.state != "made" and n.state != "stale":
				ready = false
		if ready:
			maker.call(&"step_make" if _has["step_make"] else &"step_redo", step)


## What its heading's button says of Generate, one way for every section: what it makes, by whom - the makers of the steps listed
## now - and how long the long ones take.
func make_tip() -> String:
	var who := PackedStringArray()
	var long := PackedStringArray()
	var agents := false
	for step: Variant in listed():
		var row: Dictionary = step_rows.get(_row_key(String(step)), {})
		var by := String(row.get("by", ""))
		if not by.is_empty() and not who.has(by):
			who.append(by)
		agents = agents or (row.has("rules") and not bool(row.get("local", false)))
		var lasts := "%s takes %s" % [String(row.get("label", step)), String(row.get("lasts", ""))]
		if row.has("lasts") and not long.has(lasts):
			long.append(lasts)
	var by := ""
	if not who.is_empty():
		var last := who[who.size() - 1]
		who.resize(who.size() - 1)
		by = " - by the %s%s" % [(", the ".join(who) + " and the ") if not who.is_empty() else "", last]
	var tip := "Make what is missing or out of date here, top to bottom, each once what it is made from is made%s%s." % [by,
		", spending their quota" if agents else ""]
	return tip + ((" " + "; ".join(long) + ".") if not long.is_empty() else "")


func busy() -> bool:
	if not _alive():
		return false
	if _has["made_busy"]:
		return bool(Glance.once([self, "busy"], Callable(maker, &"made_busy")))
	for r: Variant in rows():
		if (r as PipelineRow).state == "running" or (r as PipelineRow).state == "queued":
			return true
	return false


func missing() -> bool:
	if not _alive():
		return false
	if _has["made_missing"]:
		return bool(Glance.once([self, "missing"], Callable(maker, &"made_missing")))
	for r: Variant in rows():
		if wants(r as PipelineRow, step_rows.get(_row_key((r as PipelineRow).key), {})):
			return true
	return false


func stop() -> void:
	if _alive() and _has["made_stop"]:
		maker.call(&"made_stop")


func tick() -> void:
	if _alive() and _has["made_tick"]:
		maker.call(&"made_tick")


func line() -> String:
	return String(Glance.once([self, "line"], Callable(maker, &"made_line"))) if _alive() and _has["made_line"] else ""


func export_blocked() -> String:
	return String(maker.call(&"made_blocked")) if _alive() and _has["made_blocked"] else ""


func walked() -> bool:
	return not _has["made_walked"] or _alive() and bool(maker.call(&"made_walked"))


func stops() -> bool:
	return _alive() and (not _has["made_stops"] or bool(maker.call(&"made_stops")))


func remakes() -> PackedStringArray:
	var out := PackedStringArray()
	for step: String in _remade():
		out.append(row_of(step).label)
	return out


func remake() -> void:
	var steps := _remade()
	if steps.is_empty():
		return
	if _has["made_remake"]:
		maker.call(&"made_remake", steps)
		return
	for step: String in steps:
		maker.call(&"step_redo", step)


func _remade() -> Array:
	return Glance.once([self, "remakes"], Callable(maker, &"made_remakes")) as Array if _alive() and _has["made_remakes"] else []


func group_said(group: String) -> String:
	return String(maker.call(&"made_group_said", group)) if _alive() and _has["made_group_said"] else ""


func group_again(group: String) -> PipelineRow:
	return maker.call(&"made_group_again", group) as PipelineRow if _alive() and _has["made_group_again"] else null


func leave() -> void:
	if _alive() and _has["made_leave"]:
		maker.call(&"made_leave")


func episode_left(feed: EpisodeFeed) -> void:
	if _alive() and _has["made_left"]:
		maker.call(&"made_left", feed)


## The row [param step] stands under.
func _row_key(step: String) -> String:
	return String(maker.call(&"made_row_of", step)) if _has["made_row_of"] else StepPlan.row_of(step, step_rows)


func _redo(step: String) -> void:
	if _alive():
		maker.call(&"step_redo", step)


func _alive() -> bool:
	return alive() and is_instance_valid(maker)


## What is wrong with the rows and the maker: a row with no label or blurb or a field no reader knows, a `rules/` file that is
## not there, a maker with no `made_steps` or `step_row`, a row with `again` but no `rules` or
## a maker with no `step_redo`, and a row with `edit` and a maker with no `step_edit`. [] for none.
func problems() -> PackedStringArray:
	var out := PackedStringArray()
	for h: StringName in [&"made_steps", &"step_row"]:
		if not maker.has_method(h):
			out.append("its maker has no %s" % h)
	if not maker.has_method(&"made_stop"):
		out.append("its maker has no made_stop: what it makes could not be ended")
	for key: Variant in step_rows:
		var row: Dictionary = step_rows[key]
		for f: Variant in ["label", "blurb"]:
			if not (row.get(f) is String) or String(row[f]).is_empty():
				out.append("the row '%s' has no %s" % [key, f])
		for f: Variant in row:
			if not ["label", "blurb"].has(String(f)) and not FIELDS.has(String(f)):
				out.append("the row '%s' has the field '%s', which no reader knows" % [key, f])
		if row.has("rules") and not FileAccess.file_exists(Rules.file_path(String(row["rules"]))):
			out.append("the row '%s' is told by rules/%s.md, which is not there" % [key, row["rules"]])
		if row.has("again") and String(row.get("rules", "")).is_empty():
			out.append("the row '%s' has a ⟳ and no rules to say it" % key)
		if row.has("again") and not maker.has_method(&"step_redo"):
			out.append("the row '%s' has a ⟳ and its maker no step_redo" % key)
		if row.has("edit") and not maker.has_method(&"step_edit"):
			out.append("the row '%s' has a ✎ and its maker no step_edit" % key)
	return out

extends RefCounted
class_name EpisodeRows

## EpisodeRows - the steps of the episode that is open, as rows of the note's Pipeline card: the maker [MadeSteps] asks, for any
## [Pipeline]. WHAT IS LISTED IS THE PIPELINE'S `card` (its `lists`, in order): a step's row, or one of each `K`, under a `group`
## and by a name of its own (`named`), where its `where` holds; or a group made once for each of something, its `steps` in it. A
## row says what its step came to (`came_to`), what throws what else away, and how far whoever makes it is.
##
## What is listed is worked out once for each change of the episode's files ([method facts]): the rows refresh four times a
## second.
##
## Use: hand it the episode and its producer ([method show]), and MadeSteps.of(title, rows.step_rows, rows, card). `beside` is
## steps some other maker of the card's keeps with the episode (its take), each by its name: an object of `step_row(step, row)`
## and `step_redo(step)`, `stands()` where its row is not always there, and where it is made by itself `owes()` (Generate has it
## to make) and `allow()` (one that was stopped may be made again). Test: tests/note/episode_rows_unit.gd,
## tests/reading/episode_rows_check.gd.

## How much of what a ⟳ would throw away it names, before "and 12 more".
const NAMED_MOST := 6

var pipeline: Pipeline
## Its rows for [MadeSteps], by the key a step stands under.
var step_rows := {}
var episode: Episode = null
var producer: ShowProducer = null
## A step another maker keeps with the episode -> that maker.
var beside := {}
## Makes steps: `(steps: Array, remake: bool, note: String, follow: bool)`; resumes one: `(step)`; opens one to be changed:
## `(step)`; tells the person something: `(text)`; and what was shown is out of date: `()`.
var run: Callable
var resume: Callable
var edit: Callable
var tell: Callable
var moved: Callable
## More of the whole episode's line, said after it: `() -> String`.
var line_more := Callable()

var _rules := ""                 # the rules/ file its ⟳ words are in
var _of := []                    # what [method facts] was worked out from
var _facts: Pipeline.Facts = null
var _steps: Array = []           # the steps there are
var _came_to := {}               # step -> what it came to, in words
var _listed: Array = []          # the steps listed, as [method made_steps] gave them
var _asks := {}                  # step -> what its ⟳ throws away
var _asks_of := []               # ...and the record of locks that was worked out by
var _listing := {}               # each step listed -> {row, group, named}
var _groups := {}                # a group -> {again: [the steps in it that can be made again], said}
var _busy := false               # whether work was under way as the rows were listed
var _calls := {}                 # step -> {of, said}: its agent's last tool call


func _init(of: Pipeline) -> void:
	pipeline = of
	_rules = String(of.card.get("rules", ""))
	for key: String in of.rows:
		step_rows[key] = _row_for(key, of.rows[key])
	var more: Dictionary = of.card.get("rows", {})
	for key: String in more:
		step_rows[key] = _changed(more[key], (more[key] as Dictionary).duplicate())


## The role whose agent makes a step, by its `makes`: what the app makes is the builder's ([constant PipelineRow.BUILDER]).
const MAKERS := {"agent": "writer", "painter": "painter"}


# Row [param key] of the pipeline ([param row]) as [MadeSteps] reads one.
func _row_for(key: String, row: Dictionary) -> Dictionary:
	var out := {"label": String(row.get("shown", row["label"])), "blurb": row["blurb"], "rules": _rules}
	if bool(row.get("again", false)) and not _rules.is_empty():
		out["again"] = key
	var by := String(row.get("by", ""))
	if by.is_empty():
		out["local"] = true
	else:
		out["by"] = by
	out["role"] = String(MAKERS.get(String(row.get("makes", "")), PipelineRow.BUILDER))
	return _changed(row, out)


# [param out] with what its ✎ says, as [param row] says a person changes it.
static func _changed(row: Dictionary, out: Dictionary) -> Dictionary:
	if row.has("changed"):
		out["edit"] = Rules.say("agents/episode.changed." + String(row["changed"]))
	return out


## Shown: episode [param ep] and what makes it.
func show(ep: Episode, by: ShowProducer) -> void:
	episode = ep
	producer = by
	_of = []


# --- what is so of it, once for each change -------------------------------------------------------------------------------

static func stamp(path: String) -> Array:
	return [FileAccess.get_modified_time(path), FileAccess.get_size(path)] if not path.is_empty() \
		and FileAccess.file_exists(path) else [-1, 0]


## Whether the episode's files changed since it was last asked, with what is worked out from them let go where they did. Each file
## its steps are read from (the pipeline's `card` `read_from`) is told by its time and its size: a file's clock is in seconds.
func fresh() -> bool:
	var dir := episode.dir
	var now: Array = [dir, DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray()]
	for step: String in pipeline.card.get("read_from", [pipeline.listed]):
		now.append(stamp(episode.file_of(step)))
	# (a row kept beside the steps that comes and goes lists them again as it does)
	for key: Variant in beside:
		if (beside[key] as Object).has_method(&"stands"):
			now.append(bool((beside[key] as Object).call(&"stands")))
	if now == _of:
		return false
	_of = now
	_facts = null
	_steps = episode.steps()
	_came_to = {}
	_asks = {}
	_listed = []
	return true


## A word for how the episode's files stood when they were last looked at ([method fresh]).
func seen() -> Array:
	return _of.duplicate()


# What read [param r] gives, for one [param k] of an `each`.
func _read(r: Variant, k: Variant = null) -> Variant:
	if _facts == null:
		_facts = pipeline.facts(episode)
	return _facts.at(k).handed_on(r)


# Whether formula [param text] holds.
func _holds(text: Variant, k: Variant = null) -> bool:
	if text == null:
		return true
	if _facts == null:
		_facts = pipeline.facts(episode)
	return _facts.at(k).number(String(text)) > 0.0


static func _k_of(step: String) -> Variant:
	return StepPlan.k_of(step)


# --- the steps' maker: what [MadeSteps] asks -------------------------------------------------------------------------------

## The steps listed, in the order the pipeline's `card` lists them.
func made_steps() -> Array:
	if episode == null or producer == null:
		return []
	_busy = producer.running or producer.busy()
	if not fresh() and not _listed.is_empty():
		return _listed
	_listing = {}
	_groups = {}
	var out: Array = []
	for entry: Variant in pipeline.card.get("lists", pipeline.rows.keys()):
		var one: Dictionary = entry if entry is Dictionary else {"step": entry}
		if not one.has("each"):
			_list(out, one, String(one.get("group", "")))
			continue
		for k: Variant in _members(String(one["each"])):
			var group := str(_read(one["group"], k))
			(_groups.get_or_add(group, {"again": []}) as Dictionary)["said"] = str(_read(one.get("said", ""), k))
			for step: String in one["steps"]:
				_list(out, {"step": step, "at": k}, group)
	_listed = out
	return out


func _members(each: String) -> Array:
	var v: Variant = pipeline.fact(episode, each)
	return v if v is Array else range(1, int(Pipeline.counted(v)) + 1)


# The steps of entry [param one] there are, listed in [param out] under [param group].
func _list(out: Array, one: Dictionary, group: String) -> void:
	var key := String(one["step"])
	var kind := String(one.get("row", key))
	if beside.has(key):
		var m := beside[key] as Object
		if not m.has_method(&"stands") or bool(m.call(&"stands")):
			_put(out, key, kind, group, "")
		return
	if one.has("at"):
		var step := StepPlan.filled(key, one["at"])
		if _steps.has(step):
			_put(out, step, kind, group, "")
		return
	if not key.ends_with(":K"):
		if _steps.has(key) and _holds(one.get("where")):
			_put(out, key, kind, group, str(_read(one["named"])) if one.has("named") else "")
		return
	for step: String in _steps:
		if StepPlan.row_of(step, pipeline.rows) == key and _holds(one.get("where"), _k_of(step)):
			_put(out, step, kind, group, str(_read(one["named"], _k_of(step))) if one.has("named") else "")


func _put(out: Array, step: String, kind: String, group: String, named: String) -> void:
	out.append(step)
	_listing[step] = {"row": kind, "group": group, "named": named}
	if not group.is_empty() and (step_rows.get(kind, {}) as Dictionary).has("again"):
		((_groups.get_or_add(group, {"again": []}) as Dictionary)["again"] as Array).append(step)


func made_row_of(step: String) -> String:
	return String((_listing.get(step, {}) as Dictionary).get("row", StepPlan.row_of(step, pipeline.rows)))


func made_shown() -> bool:
	return episode != null


## Generate: the steps, then what is kept beside them, one at a time as the Pipeline asks again: the takes share one voice.
func made_generate() -> void:
	for m: Object in beside.values():
		if m.has_method(&"allow"):
			m.call(&"allow")
	var owed := _beside_owed()
	if producer.needs_work() or owed.is_empty():
		run.call([], false, "", false)
	else:
		(beside[owed[0]] as Object).call(&"step_redo", owed[0])


func made_missing() -> bool:
	return producer != null and (producer.needs_work() or not _beside_owed().is_empty())


# What is kept beside the steps and still to be made, by its name.
func _beside_owed() -> Array:
	return beside.keys().filter(func(k: Variant) -> bool:
		return (beside[k] as Object).has_method(&"owes") and bool((beside[k] as Object).call(&"owes")))


## Regenerate: every step that is made and has a ⟳, but those kept by their 🔒.
func made_remakes() -> Array:
	if episode == null or producer == null or Settings.is_read_only():
		return []
	return made_steps().filter(func(s: String) -> bool:
		return not beside.has(s) and episode.has(s) and not episode.kept(s) \
			and (step_rows.get(made_row_of(s), {}) as Dictionary).has("again"))


func made_remake(steps: Array) -> void:
	_again(steps)


func made_busy() -> bool:
	return producer != null and (producer.running or producer.busy()) or beside.values().any(func(m: Object) -> bool:
		return m.has_method(&"busy") and bool(m.call(&"busy")))


func made_stop() -> void:
	if producer != null:
		producer.stop()
	for m: Object in beside.values():
		if m.has_method(&"stop"):
			m.call(&"stop")


## What the episode as a whole says, over the rows.
func made_line() -> String:
	if episode == null:
		return ""
	var whole := episode.complete()
	var out := "Not made yet - Generate makes it."
	if producer.running or producer.busy():
		out = "Making episode #%d…" % episode.seed
	elif whole:
		out = "Out of date - Generate refreshes unlocked steps." if producer.needs_work() \
			else "Ready - press Play to watch it, or export it."
	elif episode.has(pipeline.listed):
		out = "Partly made - Generate finishes it."
	return out + (String(line_more.call()) if line_more.is_valid() else "")


func made_group_said(group: String) -> String:
	return String((_groups.get(group, {}) as Dictionary).get("said", ""))


## A group's own ⟳: every step in it that can be made again, made again - but those kept by their 🔒 - and then everything made
## from them, in order. null for a group with nothing to make again.
func made_group_again(group: String) -> PipelineRow:
	var all: Array = (_groups.get(group, {}) as Dictionary).get("again", [])
	if episode == null or all.is_empty():
		return null
	var going := all.any(func(s: String) -> bool: return producer.state_of(s) in ["running", "queued"])
	var r := PipelineRow.new("group:" + group, group, group)
	r.again = Rules.job("agents/episode", "group", {"group": group})
	r.asks = Rules.job("agents/episode", "group_asks", {"n": _redone(group).size()})
	r.open = not _redone(group).is_empty() and not going
	r.redo = func() -> void: _again(_redone(group))
	return r


# The steps of [param group] its ⟳ makes again.
func _redone(group: String) -> Array:
	return ((_groups.get(group, {}) as Dictionary).get("again", []) as Array).filter(func(s: String) -> bool:
		return episode.has(s) and not episode.kept(s))


# [param steps] made again, and everything made from them after, in order - every one queued at once, each waiting for what it is
# made from, so the whole of it shows from the start. Nothing is thrown away: what stands plays until the new one lands over it.
func _again(steps: Array) -> void:
	if steps.is_empty():
		return
	print("ghost: %s - %s made again, and what is made from it; what stands goes a version back"
		% [pipeline.key, ", ".join(PackedStringArray(steps))])
	var roots := steps.duplicate()
	for s: String in steps:
		roots.append_array((pipeline.said(s, "brings", []) as Array).filter(func(b: String) -> bool: return not roots.has(b)))
	run.call(roots + episode.remade_with(roots), true, "", true)
	moved.call()


## [param step] made again by its ⟳: what a hand kept it as is let go ([method KeptSteps.set_kept]), for a press is the
## person's own asking.
func step_redo(step: String) -> void:
	if episode != null and episode.kept(step):
		episode.set_kept(step, false)
	if beside.has(step):
		(beside[step] as Object).call(&"step_redo", step)
	elif episode != null:
		_again([step])


func step_edit(step: String) -> void:
	edit.call(step)


## Where [param step] stands, under the name and in the group it is listed with.
func step_row(step: String, r: PipelineRow) -> void:
	var at: Dictionary = _listing.get(step, {})
	r.group = String(at.get("group", ""))
	if not String(at.get("named", "")).is_empty():
		r.label = String(at["named"])
	if beside.has(step):
		(beside[step] as Object).call(&"step_row", step, r)
		return
	_stands(step, r)
	_plays_again(step, r)


# Where [param step] stands and what its agent is doing, its ▶ where a draft resumes, its 🔒, and its ⟳ - waiting its turn, or for
# what it is made from, and saying what it throws away.
func _stands(step: String, r: PipelineRow) -> void:
	r.vars = {"edits": episode.has(step)}
	var st := producer.state_of(step)
	r.state = String({"ready": "made", "running": "running", "queued": "queued", "failed": "failed"}.get(st, "missing"))
	if st == "ready" and episode.stale(step):
		r.state = "stale"
	r.said = came_to(step)
	var doing := _doing(step)
	if not doing.is_empty():
		r.said = doing + (" - " + r.said if not r.said.is_empty() else "")
		r.wraps = true
	if st == "failed":
		r.said = producer.error_of(step)
	elif st == "queued" and doing.is_empty():
		var waits := PackedStringArray()
		for need: String in producer.waiting_on(step):
			waits.append(named(need))
		r.said = "Queued" if waits.is_empty() else "Queued - waiting for " + ", ".join(waits)
	var resumable := producer.asker.can_resume(step)
	if resumable:
		r.go_text = "Resume"
		r.go = Rules.job("agents/episode", "resume")
		r.go_open = not _busy and not Settings.is_read_only()
		r.make = resume.bind(step)
		if st == "missing":
			r.said = "interrupted - progress saved"
	# (one the episode can do without holds nothing back)
	if st == "missing" and bool(pipeline.said(step, "optional", false)):
		r.state = "none"
		r.said = String(pipeline.said(step, "comes", ""))
	if st == "ready" and pipeline.said(step, "holds") != null and _kept("holds", step) != null:
		r.tip = str(_kept("holds", step))
	# (asked of somebody, and nobody is here: a person writes its file)
	var by_hand := producer.waits_for_hand(step)
	if by_hand and not episode.has(step) and r.state != "none":
		r.said = Rules.job("agents/episode", "by_hand", {"file": episode.file_of(step)})
		r.wraps = true
	r.lockable = episode.has(step)
	r.locked = episode.kept(step)
	# (older than what it is made from, and left so: why, and what Generate does with it)
	if r.state == "stale" and r.said.is_empty():
		if r.locked:
			r.said = Rules.job("agents/episode", "locked_stale")
		elif episode.changed_by_hand(step):
			r.said = Rules.job("agents/episode", "hand_stale") if bool(pipeline.said(step, "local", false)) \
				else Rules.job("agents/episode", "updates")
		r.wraps = not r.said.is_empty()
	r.lock = func(on: bool) -> void:
		var err := episode.set_kept(step, on)
		if not err.is_empty():
			tell.call("Could not keep the lock: " + err)
		moved.call()
	var row: Dictionary = step_rows.get(made_row_of(step), {})
	if by_hand or not row.has("again"):
		return
	r.again = Rules.job(String(row["rules"]), String(row["again"]), {"made": episode.has(step)})
	# (a hand changed it and what it is made from changed since: its ⟳ brings it up to date, keeping the hand's changes)
	if episode.updates(step):
		r.again = Rules.job("agents/episode", "update")
	# (a step that is made again always says so, its own words or these)
	if r.again.strip_edges().is_empty():
		r.again = Rules.job("agents/episode", "again_any", {"name": named(step)})
	# (a request may wait for what is queued already; an active or queued step takes only one)
	var ready := producer.can_queue(step)
	r.queueable = true
	r.open = ready and not st in ["running", "queued"]
	if _busy and r.open:
		r.again = Rules.job("agents/episode", "queue_after", {"again": r.again})
	if not ready:
		r.again = Rules.job("agents/episode", "once_made", {"again": r.again})
	r.asks = _throws_away(step)
	if resumable:
		r.asks = Rules.job("agents/episode", "restarts", {"asks": r.asks})


# A row's ▶ that makes part of another step again, alone (its pipeline row's `replays`: `{step, where, rules, says}`).
func _plays_again(step: String, r: PipelineRow) -> void:
	var replays: Variant = pipeline.said(step, "replays")
	if not (replays is Dictionary) or not _steps.has(String((replays as Dictionary)["step"])) \
			or not FileAccess.file_exists(episode.dir.path_join(String((replays as Dictionary)["file"]))):
		return
	r.go = Rules.say(String((replays as Dictionary)["says"]))
	r.go_open = not _busy
	r.make = func() -> void:
		if Settings.is_read_only():
			return
		if producer.running:
			producer.stop()
		run.call([String((replays as Dictionary)["step"])], true, "", false, int(StepPlan.k_of(step)))
		tell.call(String((replays as Dictionary)["told"]) % int(StepPlan.k_of(step)))
		moved.call()


# --- what a row says ------------------------------------------------------------------------------------------------------

# What field [param field] of [param step]'s pipeline row reads, kept till the episode changes.
func _kept(field: String, step: String) -> Variant:
	var key := field + " " + step
	if not _came_to.has(key):
		_came_to[key] = _read(pipeline.said(step, field, ""), _k_of(step) if StepPlan.row_of(step, pipeline.rows) != step
			else null)
	return _came_to[key]


## What [param step] came to, in a few words; "" for nothing to say.
func came_to(step: String) -> String:
	var said: Variant = _kept("came_to", step)
	return str(said) if said != null else ""


## What [param step] is called among others, the one of an `each` by its group's name: "Card 3 Reading".
func named(step: String) -> String:
	if StepPlan.row_of(step, pipeline.rows) == step:
		return String((step_rows.get(step, {}) as Dictionary).get("label", step))
	var label := String((step_rows.get(StepPlan.row_of(step, pipeline.rows), {}) as Dictionary).get("label", step))
	var k: Variant = _k_of(step)
	for entry: Dictionary in pipeline.card.get("calls", []) if k is int else []:
		if _holds(entry.get("where"), k):
			return str(episode.read_with({"it": entry["it"]}, {"called": label}, k)["it"])
	return "%s: %s" % [label, k]


# What [param step]'s redo throws away besides what it remakes: "" for nothing, and it starts at once; otherwise the row asks
# first. Said again once the record of what is locked changes: a 🔒 changes what a cascade remakes.
func _throws_away(step: String) -> String:
	var rec := stamp(episode.dir.path_join(KeptSteps.RECORD_FILE))
	if _asks_of != rec:
		_asks_of = rec
		_asks = {}
	if _asks.has(step):
		return String(_asks[step])
	var with_it: Array = pipeline.said(step, "brings", [])
	var lost := PackedStringArray()
	for s: String in episode.remade_with([step] + with_it):
		# (a step only put together here from the others is remade as they are)
		if not bool(pipeline.said(s, "gathers", false)) and not with_it.has(s) and episode.has(s):
			lost.append(named(s))
	_asks[step] = "" if lost.is_empty() else Rules.job("agents/episode", "remakes",
		{"named": ", ".join(lost.slice(0, NAMED_MOST)), "more": maxi(lost.size() - NAMED_MOST, 0)})
	return String(_asks[step])


# What the agents making [param step] are doing, "" while none is: who, what, and for one with tools how many looks it has had and
# its last call.
func _doing(step: String) -> String:
	var a := producer.activity_of(step)
	if a.is_empty():
		return ""
	var by := pipeline.by_of(step)
	var out := "%s %s" % [by if not by.is_empty() else "agent", a]
	var call_said := _last_call(step)
	if call_said.is_empty():
		return out
	var looked: Array = producer.asker.looks_of(step)
	return out + " - %s%s" % ["%d of %d looks - " % looked if looked.size() == 2 else "", call_said]


# The last tool call of the agent making [param step], from its job's `tools.jsonl`, read again only when that file changes; ""
# before its first call, or for an agent with no tools.
func _last_call(step: String) -> String:
	var path := episode.job_dir(step).path_join("tools.jsonl")
	var now: Array = [path, stamp(path)]
	var held: Dictionary = _calls.get(step, {})
	if held.get("of") != now:
		var lines := FileAccess.get_file_as_string(path).strip_edges().split("\n", false) if FileAccess.file_exists(path) \
			else PackedStringArray()
		var last: Variant = JSON.parse_string(lines[lines.size() - 1]) if not lines.is_empty() else null
		held = {"of": now, "said": "" if not (last is Dictionary) else "%s (call %d): %s"
			% [String((last as Dictionary).get("tool", "")),
			lines.size(), String((last as Dictionary).get("text", "")).get_slice("\n", 0).left(90)]}
		_calls[step] = held
	return String(held["said"])

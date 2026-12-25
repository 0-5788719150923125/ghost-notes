extends MadeSteps
class_name EpisodeSteps

## EpisodeSteps - the steps one card makes from the episode another card makes ([EpisodeStep], [EpisodeFeed]), the maker of its
## own section of the note's Pipeline card ([MadeSteps]): a step a row, keyed by the step's key. Each refresh what their jobs
## ended with is landed and the episode shown is said to each, Generate makes them at their turn (after the section that writes
## the words) and Stop stops them.
##
## The card that offers them hands this (the YouTube card's "YouTube" section: its tags and thumbnail), so where they are listed
## is never a question. Which episode they are of is the panel's to say ([member PipelineSection.episode], [method
## ReadingPanel.episode_feed]). Each step says its own ⟳ ([member EpisodeStep.first], [member EpisodeStep.again]).

var _offered: Callable


## A section called [param named], of what [param offered] () -> Array hands - the card's steps.
func _init(named := "", offered := Callable(), by: Object = null) -> void:
	_offered = offered
	take(named, {}, self, by)


## The episode shown, null with none.
func current() -> EpisodeFeed:
	return episode.call() if episode.is_valid() else null


## Every step offered - listed or not, each is landed.
func offered() -> Array:
	return _offered.call() if _offered.is_valid() else []


## The ones listed now for [param feed]'s episode ([method EpisodeStep.wanted]): none without an episode kept anywhere.
func listed_for(feed: EpisodeFeed) -> Array:
	if feed == null or feed.folder().is_empty():
		return []
	return EpisodeStep.listed_of(offered())


## The listed steps' names, lower-cased, for a line - only the ones not made yet with [param unmade].
func names(feed: EpisodeFeed, unmade := false) -> PackedStringArray:
	var out := PackedStringArray()
	for s: Variant in listed_for(feed):
		if not unmade or (s as EpisodeStep).to_make(feed):
			out.append((s as EpisodeStep).label.to_lower())
	return out


## Each listed step not made from [param feed]'s words as they are, made now.
func generate(feed: EpisodeFeed) -> void:
	for s: Variant in listed_for(feed):
		(s as EpisodeStep).generate(feed)


## Is a listed step being made for [param feed]'s episode?
func busy_on(feed: EpisodeFeed) -> bool:
	for s: Variant in listed_for(feed):
		if (s as EpisodeStep).busy(feed):
			return true
	return false


## Is a listed step still to make for [param feed]'s episode ([method EpisodeStep.to_make])?
func missing_on(feed: EpisodeFeed) -> bool:
	for s: Variant in listed_for(feed):
		if (s as EpisodeStep).to_make(feed):
			return true
	return false


## The step offered under [param key], null for none.
func _step(key: String) -> EpisodeStep:
	for s: Variant in offered():
		if (s as EpisodeStep).key == key:
			return s
	return null


# --- the steps' maker: what [MadeSteps] asks -------------------------------------------------------------------------------

## The steps listed for the episode shown, by key: each a row of its own, its label its step's.
func made_steps() -> Array:
	var keys: Array = []
	for s: Variant in listed_for(current()):
		var step: EpisodeStep = s
		keys.append(step.key)
		if not step_rows.has(step.key):
			step_rows[step.key] = {"label": step.label, "blurb": "What this card makes from the note's episode, by an agent.",
				"rules": "agents/episode"}
	return keys


func made_tick() -> void:
	for s: Variant in offered():
		(s as EpisodeStep).tick()
	var feed := current()
	for s: Variant in listed_for(feed):
		(s as EpisodeStep).listed(feed)


func step_row(key: String, r: PipelineRow) -> void:
	var feed := current()
	var step := _step(key)
	var words := feed != null and not feed.about().is_empty()
	var made := not step.made(feed).is_empty()
	var st := step.state(feed)
	r.state = String({"ready": "made", "running": "running", "queued": "queued", "failed": "failed"}.get(st,
		"stale" if made else "missing"))
	r.said = step.said(feed)
	r.again = step.again if made else step.first
	if not words:
		r.again = Rules.job("agents/episode", "wordless", {"again": r.again})
	r.open = words and not step.busy(feed)
	# (made from the words alone, it is asked for while Generate walks: its job waits its turn in the queue)
	r.queueable = true


func step_redo(key: String) -> void:
	_step(key).redo(current())


func made_generate() -> void:
	generate(current())


## Regenerate: what is made from the episode's words (but a choice a person made is kept: [method EpisodeStep.is_choice]).
func made_remakes() -> Array:
	var feed := current()
	if feed == null or feed.about().is_empty() or Settings.is_read_only():
		return []
	return made_steps().filter(func(k: String) -> bool:
		return not _step(k).made(feed).is_empty() and not _step(k).is_choice())


func made_stop() -> void:
	var feed := current()
	if feed == null:
		return
	for s: Variant in offered():
		(s as EpisodeStep).stop(feed)


func made_leave() -> void:
	made_stop()


func made_busy() -> bool:
	return busy_on(current())


func made_missing() -> bool:
	return missing_on(current())


func made_left(feed: EpisodeFeed) -> void:
	if feed == null:
		return
	for s: Variant in offered():
		(s as EpisodeStep).stop(feed)

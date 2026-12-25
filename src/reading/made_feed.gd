extends EpisodeFeed
class_name MadeFeed

## MadeFeed - an episode made in steps by its [Pipeline], as the note's other cards read it ([EpisodeFeed]): its files, what its
## show's document says of every episode (its title, description and tags), its words with the marks taken out, its pictures by
## the rows that make them, and its versions, put back through the hand that edits it ([EpisodeHand]).
##
## The pictures a step paints stand in the group and under the name its row's `pictured` says; those the pipeline's `card` calls
## the episode's own (`pictures`) are what a step made from it is shown.
##
## Test: tests/reading/producer_reopen_check.gd, tests/export/youtube_check.gd.

const YouTube := preload("res://src/export/youtube.gd")

var episode: Episode
var hand: EpisodeHand
## The document its show is: `() -> DocSource`.
var doc: Callable
## What the show's uploads say of every episode, "" for nothing: `() -> String`.
var described: Callable
## The document's tags changed: `()`.
var tagged: Callable


func _init(ep: Episode, by: EpisodeHand, document: Callable, says: Callable, retagged: Callable) -> void:
	episode = ep
	hand = by
	doc = document
	described = says
	tagged = retagged


func _is_open() -> bool:
	return hand.open() == episode


func _line(field: String) -> String:
	var d: DocSource = doc.call()
	return d.field(field).strip_edges() if d != null else ""


func folder() -> String:
	return episode.dir


func versions() -> Array:
	return episode.step_versions(hand.named)


func put_back(key: Variant) -> String:
	var k: Array = key if key is Array else []
	if k.size() != 2:
		return "no such version"
	var err := episode.restore(String(k[0]), int(k[1]))
	hand.land(String(k[0]), err)
	return err


# (the script's words go back to their passages, as its window's do)
func put_text(file: String, text: String) -> String:
	var step := episode.step_in(file)
	var by: ShowProducer = hand.producer.call()
	var err := by.take_back(step, text) if _is_open() and by != null \
		and not (episode.pipeline.said(step, "edits", {}) as Dictionary).is_empty() \
		else episode.put_text(file, text)
	hand.land(step, err)
	return err


func make(steps: Array, again := false) -> String:
	if not _is_open():
		return "another episode is open now"
	if Settings.is_read_only():
		return "this session is read-only (a render or a probe) - nothing is made here"
	hand.run.call(steps, again, "")
	return ""


func doing(step: String) -> String:
	var by: ShowProducer = hand.producer.call()
	return by.activity_of(step) if by != null and _is_open() and by.running else ""


func failed(step: String) -> String:
	var by: ShowProducer = hand.producer.call()
	return by.error_of(step) if by != null and _is_open() else ""


func show_title() -> String:
	return _line("title")


func episode_title() -> String:
	return String(episode.fact("titled"))


func seed() -> int:
	return episode.seed


func description() -> String:
	var own := YouTubeDescription.written_in(folder())
	var shows := premise()
	return own if not own.is_empty() else shows if not shows.is_empty() else draft()


func premise() -> String:
	return String(described.call()).strip_edges()


func draft() -> String:
	return String(YouTube.notes_of(episode)["description"])


func hook() -> String:
	return String(episode.fact("hooked"))


func tags() -> PackedStringArray:
	return YouTube.split_tags(_line("tags"))


func replace_tags(tags: PackedStringArray) -> String:
	var d: DocSource = doc.call()
	if d == null or not d.set_field("tags", ", ".join(tags)):
		return "the tags could not be written into the show's document"
	tagged.call()
	return ""


func words() -> String:
	return Manuscript.unspoken(episode.script()).strip_edges()


# (an episode nobody speaks in is what its plan says it shows, once its script is written)
func about() -> String:
	var said := words()
	if not said.is_empty() or episode.script().strip_edges().is_empty():
		return said
	var plan: Variant = episode.read_json(episode.pipeline.listed)
	return shown_in(plan as Dictionary) if plan is Dictionary else ""


## What an episode planned as [param plan] shows, in order. Static and pure for the test.
static func shown_in(plan: Dictionary) -> String:
	var out := PackedStringArray([String(plan.get("premise", "")).strip_edges()])
	var spread: Variant = plan.get("spread")
	var beats: Variant = (spread as Dictionary).get("positions") if spread is Dictionary else null
	for b: Variant in beats if beats is Array else []:
		if b is Dictionary:
			var d: Dictionary = b
			out.append("- %s: %s" % [String(d.get("name", "")), String(d.get("work", d.get("asks", "")))])
	return "\n".join(out).strip_edges()


func take() -> String:
	return ProjectSettings.globalize_path(episode.take_file()) if episode.take_matches() else ""


func pictures() -> PackedStringArray:
	var out := PackedStringArray()
	for step: String in _steps_of(episode.pipeline.card.get("pictures", [])):
		if episode.has(step):
			out.append(ProjectSettings.globalize_path(episode.file_of(step)))
	return out


func _steps_of(kinds: Array) -> Array:
	return episode.steps().filter(func(s: String) -> bool: return StepPlan.row_of(s, episode.pipeline.rows) in kinds)


# Every picture its painter made, in the order the episode makes them: its references' sheets and panels, then its steps'.
func made_pictures() -> Array:
	var out: Array = []
	var refs: Dictionary = References.of_episode(episode.dir)["block"]
	for e: Dictionary in References.entries(refs):
		for p: Dictionary in References.pictures_of(refs, e):
			var made := Illustrations.path_for(String(p["key"]))
			if not made.is_empty():
				out.append({"path": ProjectSettings.globalize_path(made), "row": "", "group": "References",
					"label": "%s: %s" % [References.title_of(e), String(p["label"])],
						"about": String(e.get("text", "")).strip_edges(),
					"again": "Painted for the episode's references. Paint it again, refine it or delete it on the Reference card."})
	for step: String in episode.steps():
		if not step.begins_with("image:") or not episode.has(step) or episode.file_of(step).get_extension() != "png":
			continue
		var kind := StepPlan.row_of(step, episode.pipeline.rows)
		var row: Dictionary = episode.pipeline.rows.get(kind, {})
		var in_group: Dictionary = row.get("pictured", {})
		var label := String(row.get("shown", row.get("label", step)))
		if in_group.has("named"):
			label = str(episode.pipeline.facts(episode).at(StepPlan.k_of(step)).handed_on(in_group["named"]))
		elif kind != step:
			label += " " + str(StepPlan.k_of(step))
		out.append({"path": ProjectSettings.globalize_path(episode.file_of(step)), "label": label, "row": step,
			"group": String(in_group.get("group", ""))})
	return out


func paints() -> bool:
	return not References.entries(References.of_episode(episode.dir)["block"]).is_empty()

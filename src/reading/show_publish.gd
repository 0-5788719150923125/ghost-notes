extends ReadingPublish
class_name ShowPublish

## ShowPublish - how a show's episodes go out ([ReadingPublish]): each under its own title, its plan's; the one an export is of
## held from the moment it is asked for ([member pin]: a take is minutes of synthesis, and one picked meanwhile must not lend it
## its words or its notes); and `upload.md` beside it once the take is there, its chapters timed from the take itself.
##
## THE DESCRIPTION AND THE TAGS ARE THE SHOW'S, the same for every episode: the description in its block ([member description]),
## the tags its document's `tags:` line. An episode may have a description of its own, written from the show's
## ([YouTubeDescription]): it goes up instead, and is edited beside it. Neither of the show's is written by one episode, but a
## show with none yet takes the picked episode's, once ([method seed_from_plan]). Both are edited on the YouTube card ([member
## YouTubeCard.extra]).
##
## Test: tests/export/youtube_check.gd, tests/reading/episode_rows_check.gd.

const YouTube := preload("res://src/export/youtube.gd")
const Macros := preload("res://src/core/macros.gd")
## How long a description typed waits before it is kept, seconds.
const QUIET := 0.8
## Where an episode's hook will stand in the line it goes up in ([method hook_shape]).
const HOOK_MARK := "[hook]"

var card: EpisodesCard
## What every upload of the show says, "" for what each episode's plan wrote.
var description := ""
## What an export under way is of, {} with none: `{episode, body, doc, title, byline}`.
var pin := {}
## Seconds until the description typed is kept; 0 with nothing waiting.
var waits := 0.0

var _taken := {}                 # the take the last export rendered and its episode: {take, episode}
var _youtube: YouTubeCard
var _desc: TextField
var _own_desc: TextField         # the open episode's own description, shown where it has one
var _tags: TagsRow
var _seen := []                  # the plan and the uploads the fields were last filled for


func _init(of: EpisodesCard) -> void:
	card = of


# --- what the reading asks ------------------------------------------------------------------------------------------------

func name() -> String:
	var ep := card.open_episode()
	if ep == null:
		return ""
	var t := String(ep.fact("titled"))
	return t if not t.is_empty() else "%s %d" % [card.show_title(), ep.seed]


func before_take() -> bool:
	card.doc().pull()          # a change in the show's file lands now, not part way through
	keep_description()
	var ep := card.open_episode()
	if ep == null:
		return false
	pin = {"episode": ep, "body": ep.script().strip_edges(), "doc": card.drawn_from(ep), "title": card.show_title(),
		"byline": byline_of(ep)}
	return true


func after_take(path: String) -> String:
	var ep: Episode = pin.get("episode")
	pin = {}
	if path.is_empty() or ep == null:
		return ""
	_taken = {"take": path, "episode": ep}
	var names := names_of(ep)
	var err := YouTube.write_notes(ep, path, tags(), Macros.fill(_says(ep, description), names), _youtube.title_now(names)
		if _youtube
		!= null
		else title_of(String(names["title"]), String(names["episode"])))
	return "Rendered the take; upload notes are in the episode's folder (upload.md)." if err.is_empty() \
		else "Rendered the take; the upload notes failed: " + err


func upload_base(take: String) -> Dictionary:
	return upload_of(_taken["episode"] if not take.is_empty() and String(_taken.get("take", "")) == take else card.open_episode(),
		take)


## What an upload of episode [param ep] says, its chapters timed from [param take]; {} for none, or one with no title yet.
func upload_of(ep: Episode, take := "") -> Dictionary:
	var said := YouTube.notes_of(ep, take) if ep != null else {}
	if String(said.get("title", "")).is_empty():
		return {}
	return {"values": names_of(ep),
		"description": _says(ep, description if not description.is_empty() else String(said["description"])),
		"chapters": Array(said["chapters"] as PackedStringArray), "tags": Array(tags()), "folder": ep.dir,
		"record": ep.file_of("youtube"), "shared_tags": true}


# What an upload of [param ep] says of it: its own description where it has one, else [param shows].
func _says(ep: Episode, shows: String) -> String:
	return _youtube.description_of(ep.dir, shows) if _youtube != null else shows


func upload_values() -> Dictionary:
	return names_of(card.open_episode())


## Episode [param ep] called [param title] from now on, everywhere it is named: "" once written, else why not.
func name_episode(ep: Episode, title: String) -> String:
	if title.strip_edges().is_empty():
		return "An episode needs a title: it names the export and the video."
	return _write_into_plan(ep, "episode_title", title)


## ...and [param hook] its hook.
func hook_episode(ep: Episode, hook: String) -> String:
	return _write_into_plan(ep, "hook", hook)


# [param text] kept as [param key] of the plan of [param ep]. "" written, else why not.
func _write_into_plan(ep: Episode, key: String, text: String) -> String:
	var plan: Variant = ep.read_json(ep.pipeline.listed)
	var t := text.strip_edges()
	if not (plan is Dictionary):
		return "The episode has no plan yet - Generate writes it."
	if t == String((plan as Dictionary).get(key, "")).strip_edges():
		return ""
	(plan as Dictionary)[key] = t
	# (a name is no making: what was made from the plan stands, [method KeptSteps.carry_over])
	var err := ep.carry_over(func() -> String: return ep.write_json(ep.pipeline.listed, plan))
	if not err.is_empty():
		return "It could not be saved into the episode's plan: " + err
	refresh()
	return ""


func book(d: Dictionary, body: String) -> Dictionary:
	return card.book(d, body)


func note_is_episode() -> bool:
	return false


func feed() -> EpisodeFeed:
	return card.feed()


## Whether an export of [param ep] is under way.
func exporting(ep: Episode) -> bool:
	return not pin.is_empty() and (pin["episode"] as Episode).dir == ep.dir


# --- the show's own lines -------------------------------------------------------------------------------------------------

## What the macros of the show's lines stand for at episode [param ep], null for none: the show's title, author and book, and the
## episode's title and seed.
func names_of(ep: Episode) -> Dictionary:
	var titled := String(ep.fact("titled")) if ep != null else ""
	var hooked := String(ep.fact("hooked")) if ep != null else ""
	return {"title": card.line("title"), "author": card.line("author"), "book": card.line("book"), "episode": titled,
		"hook": hooked, "seed": str(ep.seed) if ep != null else ""}


func byline_of(ep: Episode) -> String:
	return Macros.line(card.line("byline"), names_of(ep))


func tags() -> PackedStringArray:
	return YouTube.split_tags(card.line("tags"))


## An upload's title as the YouTube card's default template makes it: the show's name, then the episode's - unless that begins
## with the name already, or the show has none.
static func title_of(show: String, episode: String) -> String:
	var name := show.strip_edges()
	var t := episode.strip_edges()
	if name.is_empty() or t.to_lower().begins_with(name.to_lower()):
		return t
	return "%s: %s" % [name, t] if not t.is_empty() else name


## The line the next episode's title goes up in, [constant YouTube.EPISODE_MARK] where it will stand: what whoever names it is
## shown.
func uploads_as() -> String:
	var ep := card.open_episode()
	return YouTube.title_shape(_youtube.template() if _youtube != null else YouTube.TITLE_TEMPLATE,
		{"title": card.line("title"), "seed": str(ep.seed) if ep != null else ""}, YouTube.EPISODE_MARK)


## The line the next episode's hook goes up in, [constant HOOK_MARK] where it will stand ([method hook_shape]): what whoever
## writes it is shown, "" where the line names no hook.
func hooks_as() -> String:
	var ep := card.open_episode()
	return hook_shape(_youtube.template() if _youtube != null else YouTube.TITLE_TEMPLATE,
		{"title": card.line("title"), "seed": str(ep.seed) if ep != null else ""})


## The line an episode's hook goes up in, for whoever writes it before it exists: [param template] with [param values] filled in,
## [constant HOOK_MARK] where the hook will stand and [constant YouTube.EPISODE_MARK] where the episode's title will ("[hook]
## #Show"). "" when the line names no hook.
static func hook_shape(template: String, values: Dictionary) -> String:
	if not template.contains("%hook%"):
		return ""
	var v := {"date": "[date]"}
	v.merge(values, true)
	v["episode"] = YouTube.EPISODE_MARK
	v["hook"] = HOOK_MARK
	return Macros.line(template, v)


# --- on the YouTube card --------------------------------------------------------------------------------------------------

func youtube_built(on: YouTubeCard) -> void:
	_youtube = on
	on.base_at = func(at: String) -> Dictionary: return upload_of(Episode.at_dir(at, card.block_key))
	_desc = TextField.new("Description", "No description yet - click to write one",
		"The video's description. The chapters its readers named, timed from the export itself, are added under it as the video goes "
		+ "up. It may carry the title's macros (%s), filled for each episode." % Macros.listed())
	_desc.text_changed.connect(func() -> void:
		waits = QUIET
		card.set_process(true))
	on.extra.add_child(_desc)
	_own_desc = TextField.new("This episode's description", "",
		"What this episode goes up with instead of the show's: written for it from the show's, which stays as it is for the next. "
		+ "Emptied, the show's goes up again. ⟳ on its Description row in the Pipeline writes another.")
	_own_desc.visible = false
	_own_desc.text_changed.connect(_keep_own)
	on.extra.add_child(_own_desc)
	on.words_chosen.connect(refresh)
	_tags = TagsRow.new("The show's tags - its document's `tags:` line - the one list every episode goes up with. With \"Write each "
		+ "episode's tags\" ticked above, the writer replaces it with tags written for each episode. × removes one; type in the box and "
		+ "a comma (or Enter) makes it a tag. YouTube takes 500 characters of tags in all; a dimmed tag is past that. "
		+ "TikTok takes the first few alone.",
		"No tags yet: the ones added here are the show's, and go up with every episode.", _keep_tags)
	_tags.refused.connect(card.tell)
	on.extra.add_child(_tags)
	fill(true)


## The fields as the show and the picked episode now stand, unless the description is being typed in: again only where the
## episode, its plan or its uploads changed, or with [param force].
func fill(force := false) -> void:
	if _desc == null:
		return
	var ep := card.open_episode()
	var now := [EpisodeRows.stamp(ep.file_of(ep.pipeline.listed)), ep.dir, EpisodeRows.stamp(ep.file_of("youtube")),
		EpisodeRows.stamp(ep.dir.path_join(YouTubeDescription.KEY + ".json"))] if ep \
		!= null else []
	if not force and (now == _seen or waits > 0.0 or _desc.editing()):
		return
	_seen = now
	if _desc.text != description:
		_desc.set_block_signals(true)
		_desc.text = description
		_desc.set_block_signals(false)
	refresh()


## The tags as the show's document has them, what stands of the episode on YouTube, and the card's own line, its title.
func refresh() -> void:
	if _youtube != null:
		_youtube.refresh()
	if _tags == null:
		return
	var ep := card.open_episode()
	var own := YouTubeDescription.written_in(ep.dir) if ep != null and _youtube.writes_description() else ""
	if not _own_desc.editing():
		_own_desc.visible = not own.is_empty()
		if _own_desc.text != own:
			_own_desc.set_block_signals(true)
			_own_desc.text = own
			_own_desc.set_block_signals(false)
	_tags.show_tags(_youtube.tags_of(ep.dir if ep != null else "", tags()))
	if ep == null or not ep.has(ep.pipeline.listed):
		_tags.say("", "Generate the plan first: the producer writes the episode's title.")
		return
	var ups := YouTube.uploads_in(ep.file_of("youtube"))
	var last: Dictionary = ups.back() if not ups.is_empty() else {}
	_tags.say(" On YouTube: %s (%s)." % [String(last.get("url", "")), String(last.get("privacy", ""))] if not last.is_empty()
		else "")


## [param delta] seconds on: a description typed is kept once its wait is over.
func wait(delta: float) -> void:
	if waits > 0.0 and waits <= delta:
		keep_description()
	waits = maxf(waits - delta, 0.0)


## The description typed is the show's from now on - with [param force], the one shown whether or not it waits.
func keep_description(force := false) -> void:
	if waits <= 0.0 and not force:
		return
	waits = 0.0
	if _desc != null:
		description = _desc.text.strip_edges()


func _keep_own() -> void:
	var ep := card.open_episode()
	var why := YouTubeDescription.rewrite_in(ep.dir, _own_desc.text) if ep != null else ""
	if not why.is_empty():
		card.tell("The episode's description could not be saved: " + why)


func _keep_tags(now: PackedStringArray) -> String:
	var ep := card.open_episode()
	if card.doc() == null or not card.doc().set_field("tags", ", ".join(now)):
		return "The tags could not be saved into the show's document."
	_youtube.keep_tags(ep.dir if ep != null else "", now)
	_youtube.refresh()
	return ""


## A show with no description or tags yet takes the picked episode's: its plan writes both. Nothing for a note
## with no YouTube card.
func seed_from_plan() -> void:
	var ep := card.open_episode()
	if ep == null or not ep.has(ep.pipeline.listed) or card.doc() == null or _desc == null:
		return
	if description.is_empty() and waits <= 0.0 and not _desc.editing():
		description = String(YouTube.notes_of(ep)["description"]).strip_edges()
		if not description.is_empty():
			fill(true)
	if tags().is_empty() and not _tags.field.typing():
		var own: PackedStringArray = YouTube.notes_of(ep)["tags"]
		if not own.is_empty():
			card.doc().set_field("tags", ", ".join(own))
			refresh()

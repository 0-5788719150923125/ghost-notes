extends TextWalk
class_name EpisodeWalk

## EpisodeWalk - a note whose episodes are made is read by its episode, never itself: the note is the brief agents work from, and
## what the voice says is the script made for the episode up now, the marks of what is done between its words taken out ([member
## marks]). An episode shown in a Format whose parts rest the voice for their own work (a static `voiced(key, text, episode's
## document)`: a pen's) is read with those rests ([method _voiced]), and told what they lean on beyond its words (`leans`). A
## person renamed on the Voice card is renamed in the brief and in every episode ([method rename_read]).
##
## Use: EpisodeWalk.new(func() -> Episode: return episode, parts_now, "table"), handed to [member ReadingPanel.walk].
## Test: tests/reading/text_walk_check.gd, tests/reading/episode_rename_check.gd.

## What a person's name may not hold: a mark's, a file's quoting, or a replacement's.
const NOT_IN_A_NAME := ["\"", "\\", "$", "<", ">", "[", "]", "{", "}", "|", "\n", "\r", "\t"]

## The episode up now, asked each time: `() -> Episode`, null while there is none.
var episode: Callable
## Called once a person is renamed in the episodes, for the card to show them as they now are.
var renamed := Callable()
## What the note sets of the Format's parts ([method FormatWalk._parts_of]): `() -> Dictionary`.
var parts: Callable
## Whose marks its script has ([method MarkedScript.of]), "" for none.
var marks := ""


func _init(current: Callable, parts_now := Callable(), marked := "") -> void:
	episode = current
	parts = parts_now
	marks = marked


func body(_pulled: String) -> String:
	return _script()


func spoken(text: String, _title: String) -> Dictionary:
	var said := _voiced(text)
	return {"body": said if marks.is_empty() else MarkedScript.of(marks).speakable(said), "title": ""}


## [param text] as the Format the episode up now is shown in has its voice read it: the row's script's `voiced` where it has
## one, named by the row's path ([member Format.REGISTRY] `script`), else the text as it is.
func _voiced(text: String) -> String:
	var ep: Episode = episode.call() if episode.is_valid() else null
	if ep == null:
		return text
	var doc := ep.copied("document")
	doc["parts"] = parts.call() if parts.is_valid() else {}
	var said: Variant = Format.answer(String(ep.fact("format")), "voiced", [text, doc])
	return String(said) if said is String else text


## What the episode's Format has the voice lean on that the script does not say: its first part's `leans(key, text, doc) ->
## Array`.
func told_beyond(text: String) -> Array:
	var ep: Episode = episode.call() if episode.is_valid() else null
	if ep == null:
		return []
	var leans: Variant = Format.answer(String(ep.fact("format")), "leans",
		[text, {"parts": parts.call() if parts.is_valid() else {}}])
	return leans if leans is Array else []


func cast_text(_written: String) -> String:
	return _script()


## An edit to the brief changes the next episode, never the reading of this one.
func reads_source() -> bool:
	return false


## ...refused too while an episode is being made, and where the new name is someone already (the brief or an episode names it): a
## rename back would then make two people one.
func rename_refused(old: String, new: String, words: String) -> String:
	var ep: Episode = episode.call() if episode.is_valid() else null
	var name := new.strip_edges()
	if ep == null or name == old:
		return ""
	if NOT_IN_A_NAME.any(func(c: String) -> bool: return name.contains(c)):
		return "a person's name cannot hold quotes, brackets, bars or slashes"
	if Episode.names_in(words, name):
		return "the brief names %s already: a rename back would make them one person" % name
	for one: Episode in _all_of(ep):
		var p := ShowProducer.of(one)
		if p.running or p.busy():
			return "an episode is being made: rename once it is done"
		if one.names(name):
			return "episode %d names %s already: a rename back would make them one person" % [one.seed, name]
	return ""


# Every episode of [param ep]'s show with a plan, [param ep] itself first (its caches are the card's).
static func _all_of(ep: Episode) -> Array:
	return [ep] + (ep.handed("earlier") as Array)


func rename_read(old: String, new: String) -> String:
	var ep: Episode = episode.call() if episode.is_valid() else null
	if ep == null:
		return ""
	var err := ""
	for one: Episode in _all_of(ep):
		err = one.rename_person(old, new)
		if not err.is_empty():
			err = "episode %d: %s" % [one.seed, err]
			break
	if renamed.is_valid():
		renamed.call()
	return err


## The brief describes its people in its prose: the name is rewritten wherever it stands whole.
func renamed_words(words: String, old: String, new: String) -> String:
	return Episode.renamed_in(words, old, new)


func _script() -> String:
	var ep: Episode = episode.call() if episode.is_valid() else null
	return ep.script() if ep != null else ""

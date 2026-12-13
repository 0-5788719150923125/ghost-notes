extends TextWalk
class_name EpisodeWalk

## EpisodeWalk - a show of cards reads its episode, never the note: the note is the brief agents work from, and what the reader
## says is the script written for the episode up now. A [TextWalk] Cards hands its reading. An episode shown in a Format whose
## parts rest the voice for their own work (a static `voiced(key, text, episode's document)`: the desk's pen) is read with
## those rests ([method _voiced]). A person renamed on the Voice card is renamed in the brief and in every episode
## ([method rename_read]).

## The episode up now, asked each time: `() -> TableEpisode`, null while there is none.
var episode: Callable
## Called once a person is renamed in the episodes, for the card to show them as they now are.
var renamed := Callable()
## What the note sets of the Format's parts ([method FormatWalk._parts_of]): `() -> Dictionary`.
var parts: Callable


func _init(current: Callable, parts_now := Callable()) -> void:
	episode = current
	parts = parts_now


func body(_pulled: String) -> String:
	return _script()


func spoken(text: String, _title: String) -> Dictionary:
	return {"body": MarkedScript.of("table").speakable(_voiced(text)), "title": ""}


## [param text] as the Format the episode up now is shown in has its voice read it: the row's script's `voiced` where it has
## one, named by the row's path ([member Format.REGISTRY] `script`), else the text as it is.
func _voiced(text: String) -> String:
	var ep: TableEpisode = episode.call() if episode.is_valid() else null
	if ep == null:
		return text
	var doc := ep.document()
	doc["parts"] = parts.call() if parts.is_valid() else {}
	var said: Variant = Format.answer(ep.format(), "voiced", [text, doc])
	return String(said) if said is String else text


## The words the episode's Format leans on that the script does not (a page's italics, [method PassagesPart.voiced]).
func told_beyond(text: String) -> Array:
	var ep: TableEpisode = episode.call() if episode.is_valid() else null
	if ep == null or not Format.names_part(ep.format(), "passages"):
		return []
	var doc := {"parts": parts.call() if parts.is_valid() else {}}
	var said := PassagesPart.voiced(ep.format(), text, doc)
	return [] if said == text else ["page italics", said.sha256_text().left(16)]


func cast_text(_written: String) -> String:
	return _script()


## An edit to the brief changes the next episode, never the reading of this one.
func reads_source() -> bool:
	return false


## A person is renamed where the show's people come from: the brief's words, every episode made from it ([EpisodeRename]), and
## the voice. Refused while there is no episode to say which show.
func rename_refused(old: String, new: String, words: String) -> String:
	var ep: TableEpisode = episode.call() if episode.is_valid() else null
	return EpisodeRename.refused(EpisodeRename.episodes_of(ep), old, new, words) if ep != null else ""


func rename_read(old: String, new: String) -> String:
	var ep: TableEpisode = episode.call() if episode.is_valid() else null
	if ep == null:
		return ""
	var err := EpisodeRename.rename(EpisodeRename.episodes_of(ep), old, new)
	if renamed.is_valid():
		renamed.call()
	return err


## The brief describes its people in its prose: the name is rewritten wherever it stands whole.
func renamed_words(words: String, old: String, new: String) -> String:
	return EpisodeRename.replaced(words, old, new)


func _script() -> String:
	var ep: TableEpisode = episode.call() if episode.is_valid() else null
	return ep.script() if ep != null else ""

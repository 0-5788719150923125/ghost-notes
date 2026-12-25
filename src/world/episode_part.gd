extends FormatPart
class_name EpisodePart

## EpisodePart - a show that is an episode: the block of the document that says which (`block`: its folder, its show's name, its
## number), and what is said of it as it plays ([method episode_report]: a report from the feedback console may be of the
## episode's data, not of the code). How it is shown is the parts' beside it, which read the same block.
##
## Where its plan's beats say who is heard in them (`cast`) it tells the feed when the story moves to other people ([method
## ShowFeed.tell_story], [StoryPlaces]), from the words as they are heard.
##
## Test: tests/world/episode_part_unit.gd.

const FIELDS := {
	"block": {"label": "Block", "type": "key", "default": "table",
		"blurb": "The block of the document the episode is handed in."},
	"moves": {"label": "Moves", "type": "key", "default": "table",
		"blurb": "Its script's moves (data/moves/), whose beats the story is followed by."},
}

var _places := PackedInt32Array()       # each beat's place ([method StoryPlaces.of]), none where the story stays put
var _parse := {}
var _heard: ReadingFollower = null
var _words: Array = []


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	var block := String(setting("block"))
	if not (changed.has(block) or changed.has("source") or changed.has("start_words") or changed.has("start_index")):
		return
	var spread := DataPath.record(DataPath.record(DataPath.record(doc.get(block)).get("plan")).get("spread"))
	var beats: Variant = spread.get("positions")
	_places = StoryPlaces.of(beats as Array) if beats is Array else PackedInt32Array()
	_heard = null
	if not _places.is_empty():
		_parse = MarkedScript.of(String(setting("moves"))).parse(String(doc.get("source", "")))
		var spoken: PackedStringArray = _parse["spoken"]
		var first: Variant = doc.get("start_words")
		var from := -1
		if first is PackedStringArray and not (first as PackedStringArray).is_empty() and not spoken.is_empty():
			from = WordMatch.find_run(spoken, first, int(doc.get("start_index", -1)))
		_heard = ReadingFollower.new()
		_heard.near_past = true
		_heard.reset(spoken, from)
	_tell_story()


func take_words(words: Array, _again: bool) -> void:
	_words = words
	_tell_story()


func _tell_story() -> void:
	if format == null or format.feed == null:
		return
	if _heard == null:
		format.feed.tell_story(PackedVector3Array(), 0)
		return
	_heard.extend(_words)
	var most := 0
	for p in _places:
		most = maxi(most, p + 1)
	format.feed.tell_story(StoryPlaces.moments(_places, _parse, Moves.of(String(setting("moves"))), _heard), most)


## Which episode is playing, and where: its folder, its show and number, and the show's own moment now - {} where none is.
func episode_report() -> Dictionary:
	var told := DataPath.record(format.document.get(String(setting("block"))))
	if String(told.get("dir", "")).is_empty():
		return {}
	return {"dir": String(told["dir"]), "show": String(told.get("show", "")), "seed": int(told.get("seed", 0)),
		"at": snappedf(format.now(), 0.01)}

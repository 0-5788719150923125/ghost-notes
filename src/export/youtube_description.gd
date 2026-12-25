extends EpisodeStep
class_name YouTubeDescription

## YouTubeDescription - each episode's own description, written from the show's and from what the episode holds.
##
## A step of the episode ([EpisodeStep]), offered by the YouTube card while its "Write each episode's description" box is ticked.
## A show's description is its premise, one for all of its episodes; the writer reads it against this one, keeps it, and says how
## it is true here (rules/youtube/description.md).
##
## It is the episode's alone: kept in its folder (`youtube_description.json`), what its upload says instead of the show's
## ([method written_in]), and edited by hand there ([method rewrite_in]). The show's stands for the next one.
##
## Test: tests/export/youtube_description_unit.gd.

const KEY := "youtube_description"
## The most characters asked for, and past which an answer is sent back: YouTube takes 5000, the chapters and the playlist among
## them.
const ASKED := 900
const MOST := 1800

var _wanted: Callable


## [param wanted_by]: () -> bool, the card's box.
func _init(wanted_by := Callable()) -> void:
	key = KEY
	label = "Description"
	again = Rules.job("youtube/description")
	first = Rules.job("youtube/description", "first")
	waits = "written once the episode is"
	unmade = "not written for this episode yet"
	_wanted = wanted_by


## The description the episode in [param folder] has of its own, "" for none.
static func written_in(folder: String) -> String:
	var d: Variant = Files.held(folder.path_join(KEY + ".json"), _read) if not folder.is_empty() else null
	return String((d as Dictionary).get("description", "")).strip_edges() if d is Dictionary else ""


## [param text], edited by hand, kept as the episode in [param folder]'s own where it has one; "" takes it away, and the show's
## goes up. "" done or nothing to keep, else why not.
static func rewrite_in(folder: String, text: String) -> String:
	var p := folder.path_join(KEY + ".json")
	var d: Variant = _read(p) if not folder.is_empty() else null
	if not (d is Dictionary):
		return ""
	(d as Dictionary)["description"] = text.strip_edges()
	return Files.write_text(p, JSON.stringify(d, "\t"))


static func _read(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null


func wanted() -> bool:
	return _wanted.is_valid() and bool(_wanted.call())


func _prompt(feed: EpisodeFeed) -> Dictionary:
	return prompt(feed)


## What the writer is told of [param feed]'s episode. Static and pure for the test.
static func prompt(feed: EpisodeFeed) -> Dictionary:
	return {"system": Rules.say("youtube/description.system", {}),
		"prompt": Rules.say("youtube/description.prompt", {"show": feed.show_title(), "title": feed.episode_title(),
			"hook": feed.hook(), "premise": feed.premise(), "draft": feed.draft(), "about": feed.about(),
			"wordless": feed.is_wordless(), "most": str(ASKED)})}


func _land(text: String, _feed: EpisodeFeed) -> Variant:
	return land(WrittenJson.read(text))


## The writer's answer [param d] as kept, or why it cannot be. Static and pure for the test.
static func land(d: Variant) -> Variant:
	var said := String((d as Dictionary).get("description", "")).strip_edges() if d is Dictionary else ""
	if said.is_empty():
		return "the answer held no description"
	if said.length() > MOST:
		return "the description is %d characters, %d at the most" % [said.length(), MOST]
	return {"description": said}


func summary(m: Dictionary) -> String:
	return String(m.get("description", "")).replace("\n", " ").strip_edges()

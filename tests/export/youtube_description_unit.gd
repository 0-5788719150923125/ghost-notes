extends "res://tests/unit_ok_case.gd"

## youtube_description_unit - each episode's own description ([YouTubeDescription]): what its writer is told, and what is kept.
##
## - The writer is given the show's description to hold against the episode, and what the episode says.
## - An episode nobody speaks in is told by what its plan says it shows, and the writer is told that nobody is heard; the steps
##   made from an episode can then be made for it (CONTROL: one with nothing written has nothing to be made from).
## - An answer with no description, or one far too long, is sent back.
## - Its own goes up and the show's where it has none; emptied by hand, the show's again.

const AT := "user://youtube_description_unit"


class Feed extends EpisodeFeed:
	var said := ""
	var shows := ""

	func words() -> String:
		return said

	func about() -> String:
		return said if not said.is_empty() else shows

	func episode_title() -> String:
		return "The Low Place"

	func premise() -> String:
		return "Every town has a school."


func _init() -> void:
	var spoken := Feed.new()
	spoken.said = "Good morning, all of you."
	var p := String(YouTubeDescription.prompt(spoken)["prompt"])
	_ok(p.contains("Every town has a school.") and p.contains("Good morning, all of you.") and p.contains("WHAT IT SAYS"),
		"the writer reads the show's description against the episode's words")
	_ok(not p.contains("We do not speak the language") and not p.contains("{{"), "nothing of silence is told of one that speaks")
	var still := Feed.new()
	_ok(not still.is_wordless() and still.stamp().is_empty(), "CONTROL: nothing written, nothing to be made from")
	still.shows = MadeFeed.shown_in({"premise": "A slow look.",
		"spread": {"positions": [{"name": "One", "asks": "a green door"}]}})
	_ok(still.shows == "A slow look.\n- One: a green door", "what an episode shows is its plan's (%s)" % still.shows)
	p = String(YouTubeDescription.prompt(still)["prompt"])
	_ok(still.is_wordless() and not still.stamp().is_empty() and p.contains("a green door")
		and p.contains("We do not speak the language")
		and not p.contains("WHAT IT SAYS"), "one nobody speaks in is told by what it shows")
	for f: Dictionary in [YouTubeTags.prompt("", "", "", PackedStringArray(), "a green door", true),
			YouTubeThumbnail.prompt("", "", "", "a green door", PackedStringArray(), [], true)]:
		_ok(String(f["prompt"]).contains("Nobody speaks in it") and not String(f["prompt"]).contains("as its voice reads it"),
			"...and so for its tags and its thumbnail")
	_ok(YouTubeDescription.land({"description": " Down here. "}) == {"description": "Down here."}, "an answer is kept trimmed")
	_ok(YouTubeDescription.land({}) is String and YouTubeDescription.land({"description": "x".repeat(4000)}) is String,
		"none, or one far too long, is sent back")
	DirAccess.make_dir_recursive_absolute(AT)
	_ok(YouTubeDescription.written_in(AT).is_empty() and YouTubeDescription.rewrite_in(AT, "Mine").is_empty()
		and YouTubeDescription.written_in(AT).is_empty(), "an episode with none of its own is not given one by an edit")
	Files.write_text(AT.path_join("youtube_description.json"), JSON.stringify({"description": "Down here.", "from": "x"}))
	_ok(YouTubeDescription.written_in(AT) == "Down here.", "its own is read")
	Files.remove_tree(AT)
	print("youtube_description_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)



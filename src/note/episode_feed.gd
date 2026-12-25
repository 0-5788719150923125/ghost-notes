extends RefCounted
class_name EpisodeFeed

## EpisodeFeed - one episode a card makes, as the steps the note's other cards add to it read it
## ([EpisodeStep]).
##
## Where the cards on a note meet. A card that makes episodes ([EpisodesCard]) says which it shows and names
## no card that makes a step from it; a card that makes one (the YouTube card's tags, [YouTubeTags]) reads the episode
## through this and names no card that makes it. The panel puts the two together ([method ReadingPanel.episode_feed]).
##
## One episode, not whichever is picked: a step started on one writes into it after another is picked. A maker hands a
## feed of its own ([MadeFeed]); these defaults are an episode with nothing in it.


## The folder the episode is kept in, absolute: a step keeps what it makes here, so deleting the episode takes it
## along.
func folder() -> String:
	return ""


## The show's name: the note's title, "" for none.
func show_title() -> String:
	return ""


## The episode's own title, "" before it has one.
func episode_title() -> String:
	return ""


## The episode's number, what its show is drawn from: 0 for none.
func seed() -> int:
	return 0


## The description it goes up with, "" for none.
func description() -> String:
	return ""


## The tags the note gives every episode (its `tags:` line), and any its maker wrote for this one.
func tags() -> PackedStringArray:
	return PackedStringArray()


## The note's tags are [param tags] from now on: its `tags:` line (the one list its uploads take) replaced whole
## ([YouTubeTags]). "" once written, else why not.
func replace_tags(_tags: PackedStringArray) -> String:
	return "nothing keeps this episode's note's tags"


## The episode's words, as the voice says them, the marks taken out: "" until they are written, which is when a step
## made from them can be made.
func words() -> String:
	return ""


## What the episode holds, for whatever is written of it ([EpisodeStep]): its words, or what it shows where none are heard
## ([method is_wordless]). "" until that is written.
func about() -> String:
	return words()


## Whether it is written and has no words in it.
func is_wordless() -> bool:
	return words().is_empty() and not about().is_empty()


## The line it is offered with, "" for none.
func hook() -> String:
	return ""


## What its show says of every episode, "" for nothing ([method description] is what this one goes up with).
func premise() -> String:
	return ""


## What its plan said of it, "" for nothing.
func draft() -> String:
	return ""


## What makes what is made from its words, as a row and the YouTube card say it ("Generate"; a note read as it is
## written, "Generate, or an export that goes up").
func made_by() -> String:
	return "Generate"


## The episode's voice, kept whole: its take's wav, absolute, where it was said from the
## episode's words as they stand - "" for none, and then the reading is said live. Whether it was said in the voices
## as they stand is the reading's to judge ([method ReadingPanel.kept_take]).
func take() -> String:
	return ""


## The episode's steps as they stood before, to be put back (the Episodes card's Restore, Ctrl+Z): newest first,
## `[{at (unix seconds), said, key, id, text?}]` (`id` the version's own, the same while it is kept; `text` one that is words,
## which the history has too) - none for an episode that keeps
## no versions.
func versions() -> Array:
	return []


## Version [param key] (from [method versions]) put back: what stands now goes a version back in its place. "" done, else why not.
func put_back(_key: Variant) -> String:
	return "nothing here keeps versions"


## The episode's file [param file] (its name in [method folder]) made to say [param text] again, as the history has it
## ([HistoryWindow]). "" done, else why not.
func put_text(_file: String, _text: String) -> String:
	return "nothing here can be put back"

## [param steps] of the episode made by its maker alone, made again where [param again]: a card asking for a step it shows
## ([ReferenceCard]'s Write from the guide). "" once asked, else why not.
func make(_steps: Array, _again := false) -> String:
	return "nothing makes this episode's steps"

## What its maker is doing for [param step] now, "" when nothing.
func doing(_step: String) -> String:
	return ""

## Why [param step] stopped, "" where it did not.
func failed(_step: String) -> String:
	return ""


## The episode's own pictures, absolute paths (a show's paintings), for a step that may be shown them; none for an
## episode painted nothing.
func pictures() -> PackedStringArray:
	return PackedStringArray()


## The pictures the episode's agents made, as a card shows them: `[{path (absolute), label, row (the Pipeline row that makes it
## again, "" none), group}]`, `about` where there are words for what it is of, and `again` where it is made again elsewhere (the
## words that say where), in the order they are made;
## none for an episode that painted nothing. Every maker says its own here - the Pictures card names none.
func made_pictures() -> Array:
	return []


## Whether the episode has pictures its painter is to paint, painted or not (a table episode's references): the Pictures card
## stands for them, its style images ready before the first is painted.
func paints() -> bool:
	return false


## Who writes for the episode, `{agent, model, effort}`: the note's Writer ([NoteAgents]), so a step's words are written by
## whoever the show's are.
func writer() -> Dictionary:
	return Asking.who("writer")


## Who paints for the episode, `{agent, model, effort}`: the note's Painter ([NoteAgents]), so the episode's pictures (its
## references') are painted by whoever paints the show's.
func painter() -> Dictionary:
	return Asking.who("painter")


## The fingerprint of what it holds ([method about]: its words, where it has any), "" while there is none. A step keeps the
## fingerprint of the words it was made from: once they are written again, it is no longer this episode's ([method
## EpisodeStep.fresh]).
func stamp() -> String:
	var w := about()
	return w.md5_text() if not w.is_empty() else ""

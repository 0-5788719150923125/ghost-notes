extends RefCounted
class_name DeskState

## DeskState - a desk's document as the parts beside it read it: the desk owns it ([DeskPart]); a letter or an episode at the
## desk lays its page out from it. The reading it draws from, the key of the document last laid out, what is round the desk and
## what was chosen for it.
##
## Test: tests/world/letter_check.gd, tests/table/episode_desk_check.gd.

var subs: Object = null             # the reading: its `document`, its words heard
var doc_key := ""                   # the document last laid out ("" for none yet)
## What is round the desk, as the document's Environment chooses it ([Surroundings], made safe), and what was chosen for the
## desk as it was last dressed ([method DeskLook.picks_of]).
var environment := Surroundings.sanitize({})
var picks := {}


## The desk's state in format [param f] (the part answering `the_desk`), null where it has none: taken once by a reader, so a part
## put in its owner's place after ([method Format.use_part]) goes unseen.
static func of(f: Format) -> DeskState:
	var d: Object = f.answerer("the_desk") if f != null else null
	return d.get(&"state") if d != null else null

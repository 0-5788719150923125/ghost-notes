extends RefCounted
class_name DeskState

## DeskState - a desk's document as the parts beside it read it: the desk owns it ([DeskPart]); a letter or an episode at the
## desk lays its page out from it. The reading it draws from, the key of the document last laid out, what is round the desk and
## what was chosen for it, and what a letter beside it answers in its place.
##
## Test: tests/legacy/bespoke/letter_check.gd, tests/legacy/bespoke/episode_desk_check.gd.

var subs: Object = null             # the reading: its `document`, its words heard
var doc_key := ""                   # the document last laid out ("" for none yet)
## What is round the desk, as the document's Environment chooses it ([Surroundings], made safe), and what was chosen for the
## desk as it was last dressed ([method DeskLook.picks_of]).
var environment := Surroundings.sanitize({})
var picks := {}
## What a part beside the desk (a letter) answers in its place, set in its [method FormatPart.took_parts]; the desk's own where
## none does: where the settle before the reading begins (INF until it is heard), what its camera frames now, whether the reading
## is over, its close's fade (1 up, 0 black), the moment its camera's wander is read at and the pace its follow keeps (under 1
## quicker, [method CameraFollow.step]).
var opening: Callable                    # () -> float
var framing: Callable                    # () -> PageShot.Framing
var ended: Callable                      # () -> bool
var end_fade: Callable                   # () -> float
var wander_time: Callable                # () -> float
var camera_pace: Callable                # () -> float


## The desk's state in format [param f] (the part answering `the_desk`), null where it has none: taken once by a reader, so a part
## put in its owner's place after ([method Format.use_part]) goes unseen.
static func of(f: Format) -> DeskState:
	var d: Object = f.answerer("the_desk") if f != null else null
	return d.get(&"state") if d != null else null

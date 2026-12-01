extends FormatPart
class_name PenPart

## PenPart - what a desk's pen keeps to as it writes (next/formats_as_data.md, step 3): how long the desk is seen whole before the
## pen's first stroke (`desk_seen`, after the title has gone; none: as soon as its words come) and whether a drawing ends with its
## words (`drawn_with_words`) or runs on through the talk about it at the hand's pace. The desk's plan reads them ([DeskPart]);
## the plan itself is the desk's until its formats' own pacing is hooks of this part.
##
## Test: tests/desk/episode_desk_check.gd (the desk seen first, a drawing done with its words), tests/desk/letter_check.gd.

const FIELDS := {
	"pace": {"label": "Pace", "type": "text", "default": "desk",
		"blurb": "How the pen keeps time with the voice: a key of the desk's paces (DeskKit.PACES)."},
	"desk_seen": {"label": "Desk seen", "type": "num", "default": null,
		"blurb": "How long the desk is seen whole after the title has gone before the pen's first stroke, the camera's lead and the pick-up after it (seconds; none: as soon as its words come)."},
	"drawn_with_words": {"label": "Drawn with its words", "type": "bool", "default": false,
		"blurb": "Whether a drawing is done with its words, as a line is (an episode's talk after them is about what comes next); off, it runs on through the talk about it at the hand's pace."},
}

extends RefCounted
class_name PipelineRow

## PipelineRow - one thing made for a note, as one line of its Pipeline card ([PipelineSection], [PipelineCard]): its name, where
## it stands, what it says, and what its ⟳ does.
##
## One row, one action: a thing with two ways to be made again is two rows, so there is no menu to fill in.
##
## What a ⟳ throws away is said before it is pressed ([member asks]): the row goes amber, its tooltip says so, and it
## asks once, a yes or a no. Empty when it throws away nothing but what it remakes, and then it starts at once.

## Where a row stands, whoever made it: its `glyph`, or for work under way its `icon` ([Icons]), and which number of the card's
## tally it is in (`tally`, a key of [constant TALLY]; none, left out of it).
const STATES := {
	"made": {"label": "Made", "glyph": "✓", "tally": "made", "blurb": "Made, from what it is made from as that stands."},
	"running": {"label": "Being made", "icon": "working", "tally": "working", "blurb": "Its agent or tool is at work."},
	"queued": {"label": "Waiting its turn", "icon": "working", "tally": "working",
		"blurb": "Asked for, behind the work ahead of it."},
	"failed": {"label": "Failed", "glyph": "✗", "tally": "failed",
		"blurb": "Its last run stopped on an error, which the row says."},
	"stale": {"label": "Stale", "glyph": "⚠", "tally": "look", "blurb": "Made, from something that has changed since."},
	"missing": {"label": "Not made", "glyph": "○", "tally": "missing", "blurb": "Nothing made yet."},
	"none": {"label": "Nothing to make", "glyph": "–", "blurb": "This note has nothing here to make: left out of the count."},
	"on_demand": {"label": "On demand", "glyph": "○",
		"blurb": "Made when it is wanted (an export makes it), nothing waiting on it now: left out of the count."},
	"idle": {"label": "Idle", "glyph": "○",
		"blurb": "The app makes it by itself, piece by piece, and has some still to make: not ready yet, and left out of the count."},
	"warm": {"label": "Ready", "glyph": "●",
		"blurb": "Made ahead by the app itself so Play need not wait ([WarmUp]): left out of the count."},
	"found": {"label": "Found", "glyph": "⚠", "tally": "look",
		"blurb": "Something a check found wrong in what was made (the show audit): its ▶ shows it."},
	"unplaced": {"label": "Not in the place", "glyph": "⚠", "tally": "look",
		"blurb": "Made as the plan asks, and the episode's place was laid out with none of it: the step that lays the place out puts it there when it is made again."},
	"left_over": {"label": "Left over", "glyph": "⚠", "tally": "look",
		"blurb": "From the episode before, and nothing this one's plan asks for. Generate takes it off this episode, and a locked one stays."},
}
## The numbers of the card's tally, in the order they are said; each row is in one of them at most.
const TALLY := {
	"made": {"label": "made"},
	"look": {"label": "to look at"},
	"failed": {"label": "failed"},
	"working": {"label": "being made"},
	"missing": {"label": "not made yet"},
}

## Who makes what is on no agent's role: the app itself.
const BUILDER := "builder"

## Its name in its section: what a test and a press find it by, unchanged while it is the same thing.
var key := ""
## What it is called.
var label := ""
## Who makes it: a role of the note's agents ([NoteAgents]), or [constant BUILDER]; "" for its section's.
var role := ""
## The group it stands in (a card's rows, the table's), "" for none. Rows of one group stay together under its name.
var group := ""
## A key of [constant STATES].
var state := "missing":
	set(v):
		# a state none of [constant STATES] names is an error, never a dot drawn for it
		if not STATES.has(v):
			push_error("PipelineRow: no state called '%s' (%s)" % [v, key])
			v = "missing"
		state = v
## At work on and off: at rest it waits with what is made, beside what is at work, whatever is left of it.
var stays := false
## What it says of itself beside its name.
var said := ""
## It says all of that, wrapped, not clipped: what is being done comes first and whole.
var wraps := false
## What this step is, whatever stands on it now: said as its row is opened.
var about := ""
## Where what it made is looked at and worked on, beside the card its section is of: the card's key, and the entry's there (its
## key, or its name).
var on_card := ""
var entry := ""
## What its name's and its words' tooltips say, "" for what it says.
var tip := ""
## What its words are filled with, as its maker says them ([MadeSteps]: its ⟳'s and its ✎'s; `edits`, whether it has a ✎ now).
var vars := {}
## What its ⟳ does, in words: its tooltip. "" for a row with no ⟳ (nothing of it can be made again by itself).
var again := ""
## Whether its ⟳ is offered now.
var open := true
## Generate passes it by stale: made under another look, it plays until its ⟳.
var keeps_stale := false
## Its owner accepts requests while Generate walks, and waits for their dependencies before starting them.
var queueable := false
## What its ⟳ throws away besides what it remakes, a sentence: "" starts at once, otherwise it asks first.
var asks := ""
## Its ⟳.
var redo := Callable()
## Whether it is kept ([member lockable] rows): locked, Generate passes it by, stale or not;
## its ⟳ still makes it again, throwing nothing away (KeptSteps.kept). A part a hand changed is kept until unlocked.
var lockable := false
var locked := false
## ...and how it is locked or unlocked: (on: bool) -> void, true locked.
var lock := Callable()
## What its ✎ does, "" for a row with none: what it made opened to be changed by hand (its
## words, its data, a picture of one's own) and written back as a hand's version, kept.
var edit_tip := ""
## Its ✎.
var edit := Callable()
## WHAT ITS ▶ DOES, "" for a row with none: what is made without throwing anything away (an actor's step and what it needs).
var go := ""
## The action's visible text: normally ▶, or Resume for an interrupted draft.
var go_text := "▶"
## Whether its ▶ is offered now.
var go_open := true
## Its ▶.
var make := Callable()


func _init(p_key := "", p_label := "", p_group := "") -> void:
	key = p_key
	label = p_label
	group = p_group


## A picture's status as the picture library says it (`ready`, `error`, `queued`, `running`, `missing`) as a row's state:
## made (or stale, where [param stale]), failed, or as it is.
static func from_picture(status: String, stale := false) -> String:
	match status:
		"ready":
			return "stale" if stale else "made"
		"error":
			return "failed"
		"queued", "running":
			return status
	return "missing"


## The glyph of [param of_state], "" for one shown by its icon.
static func glyph(of_state: String) -> String:
	return String(Registry.field(STATES, of_state, "glyph", ""))


## Which number of the card's tally a row in [param of_state] is in (a key of [constant TALLY]), "" for none.
static func tally(of_state: String) -> String:
	return String(Registry.field(STATES, of_state, "tally", ""))


## Whether a row in [param of_state] counts towards the card's tally.
static func counted(of_state: String) -> bool:
	return not tally(of_state).is_empty()

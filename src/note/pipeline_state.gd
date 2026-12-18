extends RefCounted
class_name PipelineState

## PipelineState - what a pipeline is doing now, as one of a few states, and the one thing a press does from there. The button on
## the Pipeline card's bar says it of everything listed, and the one on each heading of that section ([PipelineCard],
## [StateButton]): the state at rest, what a press would do under the pointer.
##
## IT IS READ, NEVER KEPT ([method read]): worked out each refresh from what the sections' rows say ([PipelineRow]), so it cannot
## say one thing while the rows say another. THE CONTRACT it needs of a section ([PipelineSection]):
##   - work under way has a row that is running or queued, whoever began it: a press, or the app by itself ([WarmUp]). A section
##     busy with no such row is named by its title ([member unsaid]), so it is seen;
##   - what Generate would make is missing, stale or failed on a row, and `missing()` says so;
##   - `stop()` ends what `busy()` says is under way, or `stops()` says it cannot be ended.
##
## Test: tests/note/pipeline_state_unit.gd.

## Each state, the first that holds: what the button says, what a press does ([constant ACTIONS], "" for nothing).
const STATES := {
	"stopping": {"label": "Stopping", "action": "",
		"blurb": "Stop was pressed, and what was under way is ending."},
	"active": {"label": "Active", "action": "stop",
		"blurb": "Something is being made now, by a press or by the app itself."},
	"failed": {"label": "Failed", "action": "retry",
		"blurb": "Nothing is being made, and a step stopped on an error."},
	"unfinished": {"label": "Unfinished", "action": "generate",
		"blurb": "Nothing is being made, and some of it is not made yet."},
	"stale": {"label": "Stale", "action": "generate",
		"blurb": "Nothing is being made, and some of it was made from something that has changed since."},
	"idle": {"label": "Idle", "action": "regenerate",
		"blurb": "Nothing is being made, and nothing waits to be."},
}
## What a press does, as the button says it under the pointer.
const ACTIONS := {
	"stop": {"label": "Stop", "blurb": "Click to stop it. What is finished is kept."},
	"retry": {"label": "Try again", "blurb": "Click to make what failed again, and whatever else is missing or out of date."},
	"generate": {"label": "Generate", "blurb": "Click to make what is missing or out of date. Locked steps are kept."},
	"regenerate": {"label": "Regenerate", "blurb": "Click to make all of it again. It asks first, and locked steps are kept."},
}
## How many names of what is being made, or what a press would make, it says before "and 3 more".
const NAMED_MOST := 4

## A key of [constant STATES].
var key := "idle"
## A key of [constant ACTIONS], "" where a press does nothing now.
var action := ""
## The names of the steps being made, those at work before those waiting.
var going := PackedStringArray()
## The names of the steps in the state it says (failed, not made, stale).
var named := PackedStringArray()
## The sections at work with no row that says so, by title: the contract broken.
var unsaid := PackedStringArray()


## Where [param parts] stand together, each `[section, its rows]`: [param walking], Generate has further to go; [param stopping],
## Stop was pressed and what it stopped has not ended yet.
static func read(parts: Array, walking := false, stopping := false) -> PipelineState:
	var s := PipelineState.new()
	var waiting := PackedStringArray()
	var by := {"failed": [], "missing": [], "stale": []}
	var can_stop := walking
	var missing := false
	var remakes := false
	for part: Array in parts:
		var section: PipelineSection = part[0]
		var said := false
		var misses := section.missing()
		missing = missing or misses
		for r: PipelineRow in part[1]:
			if r.state == "running":
				s.going.append(r.label)
				said = true
			elif r.state == "queued":
				waiting.append(r.label)
				said = true
			elif misses and not r.locked and by.has(r.state):
				(by[r.state] as Array).append(r.label)
		if not said and section.busy():
			s.unsaid.append(section.title)
			s.going.append(section.title)
			said = true
		can_stop = can_stop or (said and section.stops())
		remakes = remakes or not section.remakes().is_empty()
	s.going.append_array(waiting)
	if walking or not s.going.is_empty():
		s.key = "stopping" if stopping else "active"
		s.action = String(STATES[s.key]["action"]) if can_stop else ""
		return s
	if not missing:
		s.action = "regenerate" if remakes else ""
		return s
	s.key = "unfinished"
	if not (by["failed"] as Array).is_empty():
		s.key = "failed"
	elif (by["missing"] as Array).is_empty() and not (by["stale"] as Array).is_empty():
		s.key = "stale"
	s.named = PackedStringArray(by["missing" if s.key == "unfinished" else s.key])
	s.action = String(STATES[s.key]["action"])
	return s


## What the button says at rest: the state, and how many steps are in it.
func said() -> String:
	var label := String(STATES[key]["label"])
	return label if named.is_empty() else "%s %d" % [label, named.size()]


## What it says under the pointer: what a press does, or where it stands where a press does nothing.
func offered() -> String:
	return String(ACTIONS[action]["label"]) if not action.is_empty() else said()


## All of it in words, for the tooltip.
func told() -> String:
	var out := String(STATES[key]["blurb"])
	if not going.is_empty():
		out = "%s: %s." % ["Ending" if key == "stopping" else "Being made now", some(going)]
	elif not named.is_empty():
		out += " (%s)" % some(named)
	if not action.is_empty():
		out += "\n" + String(ACTIONS[action]["blurb"])
	elif key == "active":
		out += "\nThis part cannot be stopped: it ends by itself."
	elif key == "idle":
		out += "\nA step's ⟳ makes that one thing again."
	return out


## The first [constant NAMED_MOST] of [param names], and how many more.
static func some(names: PackedStringArray) -> String:
	var out := ", ".join(names.slice(0, NAMED_MOST))
	return out if names.size() <= NAMED_MOST else "%s and %d more" % [out, names.size() - NAMED_MOST]

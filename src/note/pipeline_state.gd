extends RefCounted
class_name PipelineState

## PipelineState - what a pipeline is doing now, as one of a few states, and the one thing a press does from there: the button
## over the row ([StateButton]) says it of everything [PipelineCard] lists. A press moves it on - Generate, Generating, Stopping,
## Resume - and so does the work as it ends, so what the button says is the whole of what there is to know: nothing is said on
## hover alone.
##
## IT IS READ, NEVER KEPT ([method read]): worked out each refresh from what the sections' rows say ([PipelineRow]), so it cannot
## say one thing while the rows say another. THE CONTRACT it needs of a section ([PipelineSection]):
##   - work under way has a row that is running or queued, whoever began it: a press, or the app by itself ([WarmUp]). A section
##     busy with no such row is named by its title ([member unsaid]), so it is seen;
##   - what Generate would make is missing, stale or failed on a row, and `missing()` says so;
##   - `stop()` ends what `busy()` says is under way, or `stops()` says it cannot be ended.
##
## Test: tests/note/pipeline_state_unit.gd.

## Each state: what the button says, the mark before it ([Icons]), and what a press does ([constant ACTIONS], "" for nothing).
const STATES := {
	"stopping": {"label": "Stopping", "icon": "", "action": "",
		"blurb": "Stop was pressed, and what was under way is ending."},
	"active": {"label": "Generating", "icon": "stop", "action": "stop",
		"blurb": "Something is being made now. A press stops it, and what is finished is kept."},
	"stopped": {"label": "Resume", "icon": "play", "action": "generate",
		"blurb": "Generate was stopped with some of it still to make. A press goes on from there."},
	"failed": {"label": "Try again", "icon": "again", "action": "retry",
		"blurb": "A step stopped on an error. A press makes it again, and whatever else is missing or out of date."},
	"unfinished": {"label": "Generate", "icon": "play", "action": "generate",
		"blurb": "Some of it is not made yet. A press makes it."},
	"stale": {"label": "Generate", "icon": "play", "action": "generate",
		"blurb": "Some of it was made from something that has changed since. A press makes it anew."},
	"idle": {"label": "Regenerate", "icon": "again", "action": "regenerate",
		"blurb": "All of it is made. A press asks, and makes it all again; where none of it is made again, there is no button."},
}
## What a press may do.
const ACTIONS: Array[String] = ["stop", "retry", "generate", "regenerate"]
## How many names of what is being made it says before "and 3 more".
const NAMED_MOST := 4

## A key of [constant STATES].
var key := "idle"
## A key of [constant ACTIONS], "" where a press does nothing now.
var action := ""
## The names of the steps being made, those at work before those waiting.
var going := PackedStringArray()
## The names of the steps a press would make.
var named := PackedStringArray()
## How many steps it speaks of: those a press would make, or, being made, those not made yet.
var count := 0
## The sections at work with no row that says so, by title: the contract broken.
var unsaid := PackedStringArray()


## Where [param parts] stand together, each `[section, its rows]`: [param walking], Generate has further to go; [param stopping],
## Stop was pressed and what it stopped has not ended yet; [param stopped], Generate was stopped before its end.
##
## WHAT THE APP MAKES BY ITSELF ([method PipelineSection.walked]) IS NO STATE OF THE BUTTON'S: nobody pressed for it. It is in
## [member going].
static func read(parts: Array, walking := false, stopping := false, stopped := false) -> PipelineState:
	var s := PipelineState.new()
	var waiting := PackedStringArray()
	var by := {"failed": [], "missing": [], "stale": []}
	var can_stop := walking
	var missing := false
	var remakes := false
	var asked := walking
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
		asked = asked or (said and section.walked())
		can_stop = can_stop or (said and section.stops())
		remakes = remakes or not section.remakes().is_empty()
	s.going.append_array(waiting)
	if asked:
		s._stand("stopping" if stopping else "active")
		if not can_stop:
			s.action = ""
		s.count = s.going.size()
		if walking:
			s.count += (by["missing"] as Array).size() + (by["stale"] as Array).size()
		return s
	if not missing:
		s._stand("idle")
		if not remakes:
			s.action = ""
		return s
	var failed := not (by["failed"] as Array).is_empty()
	var only_stale := (by["missing"] as Array).is_empty() and not (by["stale"] as Array).is_empty()
	s._stand("stopped" if stopped else "failed" if failed else "stale" if only_stale else "unfinished")
	for of: String in ["failed", "missing", "stale"]:
		s.named.append_array(PackedStringArray(by[of] as Array))
	s.count = s.named.size() if s.key != "failed" else (by["failed"] as Array).size()
	return s


func _stand(at: String) -> void:
	key = at
	action = String(STATES[at]["action"])


## What the button says: the state's word, and how many steps it is about.
func said() -> String:
	var word := String(STATES[key]["label"])
	return word if count == 0 or key == "stopping" else "%s %d" % [word, count]


## The mark before it, a key of [Icons], "" where a press does nothing now.
func icon() -> String:
	return String(STATES[key]["icon"]) if not action.is_empty() else ""


## Whether there is a button at all: something to press, or what a press began still going.
func shown() -> bool:
	return not action.is_empty() or key in ["active", "stopping"]


## The first [constant NAMED_MOST] of [param names], and how many more.
static func some(names: PackedStringArray) -> String:
	var out := ", ".join(names.slice(0, NAMED_MOST))
	return out if names.size() <= NAMED_MOST else "%s and %d more" % [out, names.size() - NAMED_MOST]

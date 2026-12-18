extends "res://tests/unit_ok_case.gd"

## made_steps_unit - the Pipeline's one view ([MadeSteps]): a card's steps listed by its maker under its rows, where each stands
## said by its maker.
##
##   a unit of tests/note/note_units_check.gd (`-- --only=made_steps_unit`)
##
## - A row's name and group are its step row's; where it stands its maker's; its ⟳ says its rules' job, filled with whether it is
##   made, and runs the maker's step_redo; what it throws away is said only once something is made (control: not made, it asks
##   nothing); its ✎ is offered where the maker's vars say so, in the row's words (control: not said, none); a step at work wraps
##   and its ⟳ waits.
## - Generate walks the steps: a step not made is made once what it is made from is (control: its need not made, it waits, and is
##   made at the next ask once the need is); a stale step whose row keeps it stale is passed by (control: one whose row does not
##   is made again); one kept by its padlock is passed by; with nothing to make, Generate has nothing (missing).
## - The ▶ on the heading names the makers of the steps listed (control: a step not listed is not named).
## - Regenerate makes again only what the maker offers (control: one that offers nothing has none), and Stop is the maker's.
## - What is wrong with the rows is said: a maker with no made_steps, step_row or made_stop, a ⟳ whose maker has no step_redo, a
##   field no reader knows (control: the good rows have nothing wrong).


const ROWS := {
	"design": {"label": "The spreads", "blurb": "The spreads made.", "rules": "popup/engineer", "again": true, "asks": "asks",
		"edit": "Change {{label}} by hand.", "by": "paper engineer"},
	"layer:K": {"label": "Layer", "blurb": "A layer painted.", "group": "Layers", "rules": "popup/engineer", "again": "layer",
		"keeps_stale": true, "by": "painter"},
	"extra": {"label": "Extra", "blurb": "Listed only when asked.", "rules": "popup/engineer", "again": true, "by": "decorator"},
	"loose": {"label": "Loose", "blurb": "Made again whenever it is stale.", "rules": "popup/engineer", "again": true,
		"by": "painter"},
}


## A maker of the test's own: where each step stands is set by hand, and what it is asked to make is counted.
class Maker extends RefCounted:
	var states := {"design": "missing", "layer:1": "missing", "layer:2": "stale", "loose": "stale", "extra": "missing"}
	var made: Array = []
	var edited: Array = []
	var extra := false
	var locked := {}
	var edits := false
	var stopped := 0

	func made_steps() -> Array:
		return ["design"] + StepPlan.each("layer:K", [1, 2]) + (["extra"] if extra else []) + ["loose"]

	func made_needs(step: String) -> Array:
		return ["design"] if step.begins_with("layer:") else []

	func step_row(step: String, r: PipelineRow) -> void:
		r.state = String(states.get(step, "missing"))
		r.said = "said of " + step
		r.locked = bool(locked.get(step, false))
		r.vars = {"edits": edits}

	func step_redo(step: String) -> void:
		made.append(step)

	func step_edit(step: String) -> void:
		edited.append(step)

	func made_stop() -> void:
		stopped += 1

	func made_remakes() -> Array:
		return ["design", "loose"]


## A maker that answers nothing.
class Empty extends RefCounted:
	pass


func _init() -> void:
	_run()


func _run() -> void:
	var m := Maker.new()
	var s := MadeSteps.of("Fixture", ROWS, m)
	_rows(s, m)
	_generate(s, m)
	_tip(s, m)
	_again(s, m)
	_problems(s, m)
	print("made_steps_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _row(s: MadeSteps, key: String) -> PipelineRow:
	for r: Variant in s.rows():
		if (r as PipelineRow).key == key:
			return r
	return null


func _rows(s: MadeSteps, m: Maker) -> void:
	var keys: Array = s.rows().map(func(r: PipelineRow) -> String: return r.key)
	_ok(keys == ["design", "layer:1", "layer:2", "loose"], "a row a step listed, in order, each K its own: %s" % str(keys))
	var d := _row(s, "design")
	var l := _row(s, "layer:1")
	_ok(d.label == "The spreads" and l.group == "Layers" and d.said == "said of design" and d.state == "missing",
		"its name and group are its row's, where it stands its maker's")
	_ok(d.again == Rules.job("popup/engineer") and l.again == Rules.job("popup/engineer", "layer") and d.open,
		"its ⟳ says its rules' job: %s / %s" % [d.again, l.again])
	_ok(d.asks.is_empty(), "control: nothing made, its ⟳ throws nothing away")
	m.states["design"] = "made"
	_ok(_row(s, "design").asks == Rules.job("popup/engineer", "asks"), "made, its ⟳ says what it throws away")
	_ok(not _row(s, "design").edit.is_valid() and _row(s, "design").edit_tip.is_empty(),
		"control: its maker says no ✎, none is offered")
	m.edits = true
	var e := _row(s, "design")
	_ok(e.edit.is_valid() and e.edit_tip == "Change The spreads by hand.", "offered, its ✎ says the row's words: %s" % e.edit_tip)
	e.edit.call()
	e.redo.call()
	_ok(m.edited == ["design"] and m.made == ["design"], "its ✎ and its ⟳ are the maker's")
	m.made = []
	m.edits = false
	m.states["layer:1"] = "running"
	var going := _row(s, "layer:1")
	_ok(going.wraps and not going.open and s.busy(), "at work: it says all of it, its ⟳ waits, and the section is busy")
	m.states["layer:1"] = "missing"
	m.states["design"] = "missing"


func _generate(s: MadeSteps, m: Maker) -> void:
	_ok(s.missing(), "steps not made: Generate has work")
	s.make()
	_ok(m.made.has("design") and not m.made.has("layer:1"),
		"Generate makes what is not made, and a step whose need is not made waits: %s" % str(m.made))
	_ok(m.made.has("loose") and not m.made.has("layer:2"),
		"a stale step its row keeps stale is passed by (control: one whose row does not is made): %s" % str(m.made))
	m.made = []
	m.states["design"] = "made"
	m.locked["loose"] = true
	s.make()
	_ok(m.made == ["layer:1"], "its need made, the step is made at the next ask; a locked step is passed by: %s" % str(m.made))
	m.states["layer:1"] = "made"
	_ok(not s.missing(), "nothing left but what is kept: Generate has nothing")


func _tip(s: MadeSteps, m: Maker) -> void:
	var tip := s.make_tip()
	_ok(tip.contains("paper engineer") and tip.contains("painter") and not tip.contains("decorator"),
		"the ▶ names the makers of the steps listed (control: one not listed is not): %s" % tip)
	m.extra = true
	_ok(s.make_tip().contains("decorator"), "listed, its maker is named")
	m.extra = false


func _again(s: MadeSteps, m: Maker) -> void:
	m.made = []
	_ok(s.remakes() == PackedStringArray(["The spreads", "Loose"]), "Regenerate names the steps its maker offers: %s"
		% str(s.remakes()))
	s.remake()
	_ok(m.made == ["design", "loose"], "...and makes those again, each by its ⟳: %s" % str(m.made))
	_ok(MadeSteps.of("None", ROWS, Empty.new()).remakes().is_empty(), "control: a maker that offers none has none")
	s.stop()
	_ok(m.stopped == 1 and s.stops() and s.walked(), "Stop is the maker's, and it can be stopped unless it says otherwise")


func _problems(s: MadeSteps, _m: Maker) -> void:
	_ok(s.problems().is_empty(), "control: the fixture's rows have nothing wrong: %s" % str(s.problems()))
	var bad := ROWS.duplicate(true)
	(bad["extra"] as Dictionary)["when"] = ["has_extra"]
	var wrong := MadeSteps.of("Bad", bad, Empty.new())
	var said := " | ".join(wrong.problems())
	_ok(said.contains("made_steps") and said.contains("step_row") and said.contains("step_redo") and said.contains("'when'")
		and said.contains("made_stop"),
		"what is wrong is said - no made_steps or step_row, a ⟳ with no step_redo, a field no reader knows: %s" % said)

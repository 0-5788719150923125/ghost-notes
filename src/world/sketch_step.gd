extends VBoxContainer
class_name SketchStep

## SketchStep - the step that makes a note's sketches, for any format whose script describes drawings a pen makes: who draws them
## ([AgentPick]) and the note's folder on its rows, and on the note's Pipeline card ([method steps], [MadeSteps]) a step a sketch
## and one for their ink. Generate draws each sketch not drawn yet (or drawn from words since changed, or one the ink step could
## not read, told why) and lays them out once they are in; a sketch's ⟳ draws it again and lays them out after. Nothing runs on
## open. What is made is kept by [Sketches]; the Pipeline card's refresh is when what ended lands ([method made_tick]).
##
## Its format's rows make one ([method make]) with what only they know: the rules the drawer is told, which marks of the script
## are sketches (`sketches_of(body) -> [{key, prompt, said, parts}]`), what the ink step lays out for them (`items_of(body, svgs)
## -> [{id, tex, mode}]`, `tex` a drawing's SVG) and the script as it stands (`body() -> String`). What they keep of it is in
## their block ([method capture], [method apply]).
##
## Test: tests/row/letter_rows_check.gd.

## Its keys in the block of the rows it is on: who draws.
const KNOBS := {"writer": "claude", "writer_model": "", "writer_effort": ""}

## What it says as it goes, for the rows to show.
signal noted(text: String)
## Who draws changed: the rows keep it in their block.
signal changed

## What is drawn and laid out, kept beside the note.
var sketches: Sketches = null
## The sketches the script describes now, as [member _sketches_of] lists them.
var listed: Array = []
var _knobs := KNOBS.duplicate(true)
var _sketches_of: Callable
var _items_of: Callable
var _body: Callable
var _title := ""
var _syncing := false
var _seen := ""                  # the script the list was made for
var _asked := false              # Generate or a ⟳ asked: the ink is laid out once the drawings are in
var _ink_tried := ""             # the drawings the ink step last failed on, not tried again unasked
var _installing := ""            # what the ink step waits to be installed, "" for nothing
var _section: MadeSteps = null
var _writer: AgentPick


## A step for the note at [param note] ("" for a draft with no file): its drawer told by the rules [param told], its Pipeline
## section titled [param title], its sketches [param sketches_of], their ink's items [param items_of] and the script [param body]
## as the rows hand them.
static func make(note: String, told: String, title: String, sketches_of: Callable, items_of: Callable,
		body: Callable) -> SketchStep:
	var step := SketchStep.new()
	step.sketches = Sketches.new(note, told)
	step._title = title
	step._sketches_of = sketches_of
	step._items_of = items_of
	step._body = body
	step._section = MadeSteps.of(title, steps(told), step)
	step._build()
	return step


## Its steps on the note's Pipeline card ([MadeSteps]): a sketch each, drawn by an agent told the rules [param told], and the ink
## they are laid out in, TeX's, with no ⟳ of its own: it follows the drawings.
static func steps(told: String) -> Dictionary:
	return {
		"sketch:K": {"label": "Sketch", "blurb": "A sketch the script describes, drawn as the pen draws it.",
			"each": "sketch_keys",
			"rules": told, "again": true, "by": "sketcher"},
		"ink": {"label": "Ink", "blurb": "The drawings laid out by TeX, as the pen draws them.", "when": ["has_sketches"],
			"needs": ["sketch:*"], "local": true},
	}


func _exit_tree() -> void:
	if sketches != null:
		sketches.stop()




# --- the block ---------------------------------------------------------------------------------

func capture() -> Dictionary:
	return _knobs.duplicate(true)


func apply(cfg: Dictionary) -> void:
	_knobs = KNOBS.duplicate(true)
	for k: Variant in KNOBS:
		if cfg.has(k):
			_knobs[k] = String(cfg[k])
	if not TextGen.has(String(_knobs["writer"])):
		_knobs["writer"] = "claude"
	_show_knobs()


## Each drawing made for the sketches the script describes now, by its key: its SVG, where the ink step laid it out.
func laid_out(body: String, records: Dictionary) -> Dictionary:
	var all := sketches.svgs(_sketches_of.call(body))
	var ids := _ids(body, all)
	var out := {}
	for key: Variant in all:
		if records.has(String(ids.get(String(all[key]), ""))):
			out[key] = all[key]
	return out


## Each drawing's id in the ink, by its SVG ([param all]: key -> SVG): as the ink step's items for [param body] name it.
func _ids(body: String, all: Dictionary) -> Dictionary:
	var out := {}
	for it: Variant in _items_of.call(body, all):
		out[String((it as Dictionary)["tex"])] = String(it["id"])
	return out


# --- the sketches --------------------------------------------------------------------------------

func _redo(sketch: Dictionary) -> void:
	sketches.writer = _writer.choice()
	sketches.redo(sketch)
	_asked = true
	_ink_tried = ""


func _stop() -> void:
	sketches.stop()
	_asked = false
	_say("Stopped - what was drawn is kept.")


# --- on the Pipeline card: the steps' maker, what [MadeSteps] asks ----------------------------------------------------------

## What it hands the note's Pipeline card.
func pipeline() -> PipelineSection:
	return _section


## Each refresh: what the drawer and the ink step ended with, the sketches the script describes now, and the ink laid out once
## they are drawn, where it was asked for.
func made_tick() -> void:
	sketches.tick()
	var body := String(_body.call())
	if body != _seen:
		_seen = body
		listed = _sketches_of.call(_seen)
	_lay_out_when_drawn()


func made_busy() -> bool:
	return sketches.busy() or not _installing.is_empty()


func made_stop() -> void:
	_stop()


func has_sketches() -> bool:
	return not listed.is_empty()


func sketch_keys() -> Array:
	return listed.map(func(sk: Dictionary) -> String: return String(sk["key"]))


func step_row(step: String, r: PipelineRow) -> void:
	var all := sketches.svgs(listed)
	if step == "ink":
		_ink_row(all, r)
		return
	var sketch := _sketch(step)
	var key := String(sketch["key"])
	r.label = String(sketch["prompt"])
	r.tip = r.label
	var st := sketches.state(sketch)
	match st:
		"ready", "stale":
			var why := _refused_of(key, all)
			if not why.is_empty():
				r.state = "failed"
				r.said = "TeX could not lay it out: " + why
			elif st == "ready":
				r.state = "made"
				r.said = "drawn"
			else:
				r.state = "stale"
				r.said = "drawn from words since changed - ⟳ draws it again"
		"running", "queued", "failed":
			r.state = st
			r.said = "waiting its turn" if st == "queued" else sketches.said(sketch)
		_:
			r.state = "missing"


## ⟳: the sketch drawn again, and the drawings laid out once it is in.
func step_redo(step: String) -> void:
	_redo(_sketch(step))


## Generate's: a sketch drawn - again, told why, where the ink step could not read it - and the ink laid out once they are in.
func step_make(step: String) -> void:
	sketches.writer = _writer.choice()
	_asked = true
	_ink_tried = ""
	if step == "ink":
		_lay_out_when_drawn()
		return
	var sketch := _sketch(step)
	var why := _refused_of(String(sketch["key"]), sketches.svgs(listed))
	if not why.is_empty():
		sketches.redo(sketch, why)
	else:
		sketches.generate([sketch])
	_say("Drawing the sketches…")


## The sketch listed for [param step] (`sketch:<key>`).
func _sketch(step: String) -> Dictionary:
	var key := step.trim_prefix("sketch:")
	for sk: Variant in listed:
		if String(sk["key"]) == key:
			return sk
	return {"key": key, "prompt": ""}


## Why the ink step could not read sketch [param key]'s drawing ([param all]: key -> SVG), "" where it could.
func _refused_of(key: String, all: Dictionary) -> String:
	var svg := String(all.get(key, ""))
	return String(sketches.refused().get(String(_ids(_seen, all).get(svg, "")), "")) if not svg.is_empty() else ""


## Once the drawings are in, the ink: laid out by TeX when they are not the ones it was laid out from, after Generate or a ⟳,
## never on open, and not again on drawings it just failed on.
func _lay_out_when_drawn() -> void:
	if not _asked or sketches.busy():
		return
	var body := String(_body.call())
	var items: Array = _items_of.call(body, sketches.svgs(_sketches_of.call(body)))
	var st := sketches.ink_state(items)
	var from := Sketches.ink_from(items)
	if st == "ready":
		_asked = false
		_say("The sketches are drawn and laid out: the pen draws them on the next reading.")
		return
	if from == _ink_tried:
		_asked = false
		return
	# what it runs on is fetched the first time, and the drawings laid out once it is in
	_installing = Sketches.lacks()
	if not _installing.is_empty():
		return
	_ink_tried = from
	var err := sketches.start_ink(items)
	if not err.is_empty():
		_say("⚠  " + err)


func _say(text: String) -> void:
	if _section != null:
		_section.tell(text)
	noted.emit(text)


# --- the rows -----------------------------------------------------------------------------------

func _build() -> void:
	add_theme_constant_override("separation", 8)
	_writer = AgentPick.writer(("Who draws the sketches: each one's words, turned into a drawing the pen makes. Takes effect "
		+ "at the next Generate or ⟳."),
		"The model that draws. Default is the CLI's own choice per job.",
		"How hard the drawer thinks before it draws - the CLI's own reasoning effort.")
	_writer.changed.connect(func() -> void:
		if _syncing:
			return
		var c := _writer.choice()
		_knobs["writer"] = String(c["agent"])
		_knobs["writer_model"] = String(c["model"])
		_knobs["writer_effort"] = String(c["effort"])
		changed.emit())
	add_child(_writer)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 6)
	add_child(brow)
	var folder := Button.new()
	folder.text = "Folder"
	folder.tooltip_text = "Open the note's sketches folder: each sketch's drawing, the ink and the logs."
	folder.pressed.connect(func() -> void:
		DirAccess.make_dir_recursive_absolute(sketches.dir)
		OS.shell_open(sketches.dir))
	brow.add_child(folder)
	_show_knobs()


func _show_knobs() -> void:
	if _writer == null:
		return
	_syncing = true
	_writer.set_choice(String(_knobs["writer"]), String(_knobs["writer_model"]), String(_knobs["writer_effort"]))
	_syncing = false


## The ink's row: laid out, being laid out, failed, laid out for other drawings, or waiting for them - or for what TeX runs on to
## be fetched, the first time.
func _ink_row(all: Dictionary, r: PipelineRow) -> void:
	var items: Array = _items_of.call(_seen, all)
	var ink := sketches.ink_state(items)
	match ink:
		"ready":
			r.state = "made" if not items.is_empty() else "missing"
			r.said = "laid out" if not items.is_empty() else "nothing to lay out yet"
		"running":
			r.state = "running"
			r.said = "TeX is laying the drawings out"
		"failed":
			r.state = "failed"
			r.said = sketches.ink_error()
		"stale":
			r.state = "stale"
			r.said = "laid out for other drawings - Generate lays them out again"
		_:
			r.state = "missing"
			r.said = "laid out once the sketches are drawn"
	if ink in ["missing", "stale"] and not _installing.is_empty():
		r.state = "running"
		r.said = _installing + " (the first time: a few hundred MB), then the drawings are laid out"

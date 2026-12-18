extends VBoxContainer
class_name CastRows

## CastRows - what a voiced cartoon brings the Format card (the `animation` part's `card`; [AnimationPart]): a line of who is in
## it and what is made, and the steps that make them on the Pipeline card, the rows of data/pipelines/animation.json ([Pipeline],
## [MadeSteps]). The cast and places are the Reference card's ([References]), so it holds nothing of its own.
##
## A character's steps are its model sheet, its puppet made from that ([CartoonProducer]: its drawings in [constant DRAWINGS]
## painted from the sheet, cut, and the front and profile rigged, on the library's `puppets` shelf under the character's name),
## and its key poses from the puppet's front ([PoseMaker]), which the cartoon holds it in wherever they are cut; a place's is its
## wide picture. One press of Generate walks them all, each once what it is made from is made, and each tried once: one that fails
## is said.
##
## WITH THE FORMAT CARD'S CAST AT `figures`, a character is its 3D figure instead ([FigurePuppet]), made by its designer from its
## words and whatever sheets of it are painted ([FigureDesign]); its sheet is listed and never asked for.
##
## WHO DOES IT is the note's Agents card's ([NoteAgents]): its Painter paints every picture, and its Rigger rigs each puppet.
##
## Test: tests/world/animation_rows_check.gd.

## The part whose settings say how the cast is drawn ([AnimationPart]), and the steps' file (data/pipelines/).
const PART := "animation"
## The drawings a talking puppet is made of: facing us and in profile, each with its mouth open, and wide facing us.
const DRAWINGS := ["front", "front_open", "front_wide", "side", "side_open"]
## How often its line is drawn again, and a press of Generate goes on (seconds).
const LOOK_EVERY := 0.5
## The seconds held before the first word and after the last unless a Bookends card says: a cartoon opens on its place a
## moment, as a scene's establishing shot does, and holds its last look a moment.
const INTRO := 1.5
const OUTRO := 2.0
## The views of the Reference entries a cartoon needs painted, by kind.
const NEEDS := {"character": "turnaround", "place": "wide"}

var _panel: Object = null
var _path := ""
var _folder := ""
var _blocks := {}
var _producer: CartoonProducer = null
var _posers := {}                # character -> PoseMaker, its key poses being made (or the last that failed)
var _steps := Episode.open("", 0, PART)
var _section: MadeSteps
var _line: Label
var _walking := false
var _tried := {}                 # the steps this press of Generate has started: never started twice in one press
var _look := 0.0
var _at := {}                    # each step as last listed -> its Reference entry ([method made_steps])
var _as_figures := false         # ...and whether the cast was figures then


## The card for a note's Format card. From [param ctx]: `workspace` (whose document hands the Reference card's block), `path`,
## `folder` and `blocks` (the note's, as it opened).
static func for_note(ctx: Dictionary) -> CastRows:
	var c := CastRows.new()
	c._panel = ctx.get("workspace")
	c._path = String(ctx.get("path", ""))
	c._folder = String(ctx.get("folder", ""))
	c._blocks = ctx.get("blocks", {}) if ctx.get("blocks") is Dictionary else {}
	return c


func _init() -> void:
	_section = MadeSteps.of(_steps.pipeline.label, _steps.pipeline.grouped(), self)
	_line = Label.new()
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_font_size_override("font_size", 12)
	_line.modulate = Color(1, 1, 1, 0.75)
	_line.mouse_filter = Control.MOUSE_FILTER_PASS
	_line.tooltip_text = "The cast and places are the Reference card's: each character there stands in the cartoon, on the " \
		+ "first place."
	add_child(_line)


## Nothing of its own to keep: its cast and places are the Reference card's, who does it the Agents card's.
func capture() -> Dictionary:
	return {}


func apply(_cfg: Dictionary) -> void:
	if not _blocks.has("bookends"):
		Director.set_intro_hold(INTRO)
		Director.set_outro_hold(OUTRO)
	_draw_line()


func pipeline() -> PipelineSection:
	return _section


func _process(delta: float) -> void:
	if _producer != null:
		_producer.pump()
	for k: Variant in _posers:
		(_posers[k] as PoseMaker).pump()
	_look += delta
	if _look >= LOOK_EVERY:
		_look = 0.0
		if _walking and not made_busy():
			_walk()
		_draw_line()


## The Reference card's block as it stands now: its own hand-off to the document where it has one, else the note's as it opened.
func references() -> Dictionary:
	var parts: Variant = _panel.get("document_parts") if _panel != null and is_instance_valid(_panel) else null
	if parts is Dictionary and (parts as Dictionary).get(References.KEY) is Callable:
		var got: Variant = ((parts as Dictionary)[References.KEY] as Callable).call()
		if got is Dictionary and (got as Dictionary).get(References.KEY) is Dictionary:
			return (got as Dictionary)[References.KEY]
	return _blocks.get(References.KEY, {}) if _blocks.get(References.KEY) is Dictionary else {}


## The Reference entries the cartoon is made of, in order: its characters and places.
func entries() -> Array:
	return References.entries(references()).filter(func(e: Dictionary) -> bool:
		return NEEDS.has(String(e["kind"])) and not String(e.get("title", "")).strip_edges().is_empty())


## The picture of [param e] the cartoon needs ([constant NEEDS]), as [method References.pictures_of] gives it; {} for none.
func picture_of(e: Dictionary) -> Dictionary:
	var want := String(NEEDS[String(e["kind"])])
	for p: Dictionary in References.pictures_of(references(), e):
		if String(p["view"]) == want:
			return p
	return {}


## Character [param e] as the producer makes a puppet of it: drawn again from its model sheet, as many drawings as it talks in.
func cast_of(e: Dictionary) -> Dictionary:
	return {"name": _title(e), "picture": Illustrations.path_for(String(picture_of(e).get("key", ""))),
		"about": String(e.get("text", "")), "drawings": DRAWINGS.duplicate()}


## The producer of its puppets, kept while the card is, painting with the note's Painter and rigging with its Rigger.
func producer() -> CartoonProducer:
	if _producer == null:
		_producer = CartoonProducer.new(_path, _folder, {"cast": []})
	_producer.painter = Asking.who("painter")
	_producer.rigger = Asking.who("rigger")
	return _producer


## Whether the cartoon's cast is drawn as 3D figures: the Format card's Cast as it stands ([member AnimationPart.FIELDS]).
func figures() -> bool:
	var parts: Variant = _panel.get("document_parts") if _panel != null and is_instance_valid(_panel) else null
	var block: Variant = null
	if parts is Dictionary and (parts as Dictionary).get("parts") is Callable:
		var got: Variant = ((parts as Dictionary)["parts"] as Callable).call()
		block = (got as Dictionary).get("parts") if got is Dictionary else null
	else:
		var fmt: Variant = _blocks.get("format")
		block = (fmt as Dictionary).get("parts") if fmt is Dictionary else null
	var mine: Variant = (block as Dictionary).get(PART) if block is Dictionary else null
	return mine is Dictionary and String((mine as Dictionary).get("cast", "")) == "figures"


## Whether character [param name]'s figure is with its designer.
func designing(name: String) -> bool:
	return FigureDesign.held(name) != null and FigureDesign.held(name).busy()


## Character [param e]'s 3D figure made by its designer ([FigureDesign]) from its words and whatever sheets of it are painted:
## begun from the plain body where it has none ([method FigureLibrary.made_for]), kept as the designer's turn lands. "" once
## started, else why not.
func figure(e: Dictionary) -> String:
	var title := _title(e)
	var d := FigureDesign.of(title)
	if d.busy():
		return ""
	d.words = String(e.get("text", ""))
	d.reference.clear()
	for p: Dictionary in References.pictures_of(references(), e):
		var path := Illustrations.path_for(String(p["key"]))
		if Illustrations.current_index(String(p["key"])) >= 0 and FileAccess.file_exists(path):
			d.reference.append(path)
	var spec := FigureLibrary.spec_of(title)
	if spec.is_empty():
		var built: Variant = CarriedKit.build_for(d.words)
		spec = FigureLibrary.made_for(title, built if built is Dictionary else {})
	d.draft = JSON.stringify(spec, "\t")
	return d.chat.send(Rules.job("figures/designer", "make", {"name": title}), Asking.who(d.chat.role))


## The maker of character [param name]'s key poses, while it works or after it failed; null where none was started.
func poser(name: String) -> PoseMaker:
	return _posers.get(name)


## Character [param name]'s key poses made ([param anew]: every sheet painted again): "" once started, else why not.
func pose(name: String, anew: bool) -> String:
	var m := PoseMaker.new(name, Asking.who("painter"), anew)
	# ...carrying on every guide what its words carry and built as they build it, as they were read when its turnaround was
	# painted
	for e: Dictionary in entries():
		if _is_character(e) and _title(e) == name:
			var kit: Variant = CarriedKit.kept_for(String(e.get("text", "")))
			m.carries = kit if kit is Array else []
			var body: Variant = CarriedKit.build_for(String(e.get("text", "")))
			m.body = body if body is Dictionary else {}
	_posers[name] = m
	return m.start()


## Picture [param p] of entry [param e] painted: a character's turnaround over its stand-in, carrying what its words carry (read
## by the note's Writer, [Readied]), anything else from its words. "" once started, else why not.
func paint(e: Dictionary, p: Dictionary) -> String:
	if String(p.get("view", "")) != "turnaround":
		return Illustrations.generate(p)
	return Readied.paint(p, _title(e), String(e.get("text", "")), Asking.who("writer"))


func _draw_line() -> void:
	var names := PackedStringArray()
	var places := PackedStringArray()
	for e: Dictionary in entries():
		var title := _title(e)
		if _is_character(e):
			names.append(title + ("" if CartoonProducer.rigged(title) else " (no puppet yet)"))
		else:
			places.append(title)
	_line.text = "No characters on the Reference card yet." if names.is_empty() else "%s, at %s." % [", ".join(names),
		places[0] if not places.is_empty() else "no place yet"]


# --- its steps, as [MadeSteps] asks of them ----------------------------------------------------------------------------------

## Every step, a character's or a place's together, in the Reference card's order.
func made_steps() -> Array:
	var all := entries()
	var who := all.filter(_is_character).map(_title)
	_as_figures = figures()
	_steps.given = {"pictures": all.map(_picture_key), "drawn": [] if _as_figures else who, "figures": who if _as_figures else []}
	var listed := _steps.steps()
	_at = {}
	for e: Dictionary in all:
		var key := _picture_key(e)
		for step: String in listed:
			if _of(step) == (key if _kind(step) == "ref" else _title(e)):
				_at[step] = e
	return _at.keys()


## A step's row, by its first word (a name may hold a colon).
func made_row_of(step: String) -> String:
	return _kind(step) + ":K"


## What a step is made from: of the same character.
func made_needs(step: String) -> Array:
	var e := _entry(step)
	return ((_steps.pipeline.rows[made_row_of(step)] as Dictionary).get("needs", []) as Array).map(func(n: String) -> String:
		return "%s:%s" % [_kind(n), _picture_key(e) if _kind(n) == "ref" else _title(e)])


func step_row(step: String, r: PipelineRow) -> void:
	var e := _entry(step)
	r.vars = {"name": _title(e), "character": _is_character(e)}
	r.label = Rules.fill(r.label, r.vars)
	var why := _error(step)
	if _working(step):
		r.state = "running"
		r.said = _doing(step)
	else:
		r.state = "made" if _is_made(step) else ("failed" if not why.is_empty() else "missing")
		r.said = why
	r.open = made_needs(step).all(_is_made)


func step_redo(step: String) -> void:
	_section.tell(_make(step, true))


func made_busy() -> bool:
	return _producer != null and _producer.busy() or _posers.values().any(func(m: PoseMaker) -> bool: return m.busy()) \
		or made_steps().any(_working)


func made_missing() -> bool:
	return made_steps().any(_wanting)


func made_stop() -> void:
	_walking = false
	if _producer != null:
		_producer.stop()
	for m: PoseMaker in _posers.values():
		if m.busy():
			m.stop()
	var refs: Array = []
	for step: String in made_steps():
		if _kind(step) == "ref":
			refs.append(_of(step))
		elif _kind(step) == "figure" and designing(_of(step)):
			FigureDesign.held(_of(step)).stop()
	Illustrations.stop(refs)


func made_line() -> String:
	return "Agents at work on the cartoon." if made_busy() else ""


## Generate: what is missing made, a step once what it is made from is ([method _walk]), until nothing is.
func made_generate() -> void:
	_walking = true
	_tried = {}
	_section.tell("")
	_walk()


# Each step wanting that can be made now started; once nothing is being made, what the press came to said.
func _walk() -> void:
	var why := ""
	for step: String in made_steps():
		if _tried.has(step) or not _wanting(step) or _working(step) or not made_needs(step).all(_is_made):
			continue
		_tried[step] = true
		var said := _make(step, false)
		why = said if not said.is_empty() else why
	if not made_busy():
		_walking = false
		_section.tell(why if not why.is_empty() else _outcome())


# What a press of Generate came to: the first thing that failed, else whether everything is made.
func _outcome() -> String:
	var steps := made_steps()
	for step: String in steps:
		if not _error(step).is_empty():
			return "%s was not made: %s" % [_section.row_of(step).label, _error(step)]
	if steps.is_empty():
		return "Add characters and a place on the Reference card first."
	return "Some of it is not made yet: Generate again." if made_missing() \
		else "Everything is made; ⟳ on a row makes that one again."


## [param step] made ([param anew]: though it is made): "" once started, else why not.
func _make(step: String, anew: bool) -> String:
	var e := _entry(step)
	match _kind(step):
		"ref":
			return paint(e, picture_of(e))
		"rig":
			producer().block = {"cast": entries().filter(_is_character).map(cast_of)}
			return producer().sheet(cast_of(e), true) if anew else producer().make(cast_of(e))
		"poses":
			return pose(_title(e), anew)
	return figure(e)


# Whether Generate has it to make: not made, and not a sheet its figure is made without.
func _wanting(step: String) -> bool:
	return not _is_made(step) and not (_kind(step) == "ref" and _is_character(_entry(step)) and _as_figures)


func _is_made(step: String) -> bool:
	match _kind(step):
		"ref":
			return Illustrations.current_index(_of(step)) >= 0
		"rig":
			return CartoonProducer.rigged(_of(step))
		"poses":
			return PoseBank.exists(_of(step))
	return not FigureLibrary.spec_of(_of(step)).is_empty()


func _working(step: String) -> bool:
	match _kind(step):
		"ref":
			return Illustrations.status(_of(step)) in ["queued", "running"] or Readied.working(_of(step))
		"rig":
			return producer().busy(step)
		"poses":
			return poser(_of(step)) != null and poser(_of(step)).busy()
	return designing(_of(step))


# What its maker is doing, said while it works.
func _doing(step: String) -> String:
	match _kind(step):
		"ref":
			return Readied.doing(_of(step)) if Readied.working(_of(step)) else ""
		"rig":
			return producer().activity(step)
		"poses":
			return poser(_of(step)).activity()
	return FigureDesign.held(_of(step)).doing


# Why it was not made the last time it was tried, "" where nothing went wrong.
func _error(step: String) -> String:
	match _kind(step):
		"ref":
			var why := Readied.error_of(_of(step))
			return why if not why.is_empty() or Illustrations.status(_of(step)) != "error" else Illustrations.error_of(_of(step))
		"rig":
			return producer().error_of(step)
		"poses":
			return poser(_of(step)).error if poser(_of(step)) != null else ""
	return FigureDesign.held(_of(step)).error if FigureDesign.held(_of(step)) != null else ""


# Which row a step is of, and which one of it: its first word, and the rest.
static func _kind(step: String) -> String:
	return step.get_slice(":", 0)


static func _of(step: String) -> String:
	return step.substr(step.find(":") + 1)


# The Reference entry [param step] is of; {} for none listed.
func _entry(step: String) -> Dictionary:
	return _at.get(step, {})


func _picture_key(e: Dictionary) -> String:
	return String(picture_of(e).get("key", ""))


static func _title(e: Dictionary) -> String:
	return String(e.get("title", "")).strip_edges()


static func _is_character(e: Dictionary) -> bool:
	return String(e.get("kind", "")) == "character"

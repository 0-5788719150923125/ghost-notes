extends VBoxContainer
class_name AnimationRows

## AnimationRows - what a voiced cartoon brings the Format card (the `animation` part's `card`; [AnimationPart]): what it is made
## of, and the Pipeline's steps that make it. Its cast and places are the Reference card's ([References]), so this card holds
## nothing of its own: a line of who is in it and what is made.
##
## Generate paints what the Reference card has not painted yet of what the cartoon needs (each character's model sheet, each
## place's wide picture, [Illustrations]), then makes each character a puppet from its model sheet ([CartoonProducer]: its
## drawings in [constant DRAWINGS] painted from that sheet, cut, and the front and profile rigged), on the library's `puppets`
## shelf under the character's name; then paints and cuts each character's key poses from its puppet's front ([PoseMaker]), which
## the cartoon holds it in wherever they are cut.
##
## WITH THE FORMAT CARD'S CAST AT `figures`, a character is its 3D figure instead ([FigurePuppet]): Generate has its designer make
## each one not kept yet from its words and whatever sheets of it are painted ([FigureDesign]), and a character's Pipeline row is
## its figure; its sheet is not painted for it (the designer matches one where the author has painted it).
##
## WHO DOES IT is the note's Agents card's ([NoteAgents]): its Painter paints every picture the cartoon needs - the model sheets,
## the place and each puppet's drawings - and its Rigger rigs each puppet.

## The part whose settings say how the cast is drawn ([AnimationPart]).
const PART := "animation"
## The drawings a talking puppet is made of: facing us and in profile, each with its mouth open, and wide facing us.
const DRAWINGS := ["front", "front_open", "front_wide", "side", "side_open"]
## How often its line is drawn again (seconds).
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
var _section := Section.new()
var _line: Label
var _walking := false
var _tried := {}                 # what this press of Generate has started: never started twice in one press
var _look := 0.0


## The card for a note's Format card. From [param ctx]: `workspace` (whose document hands the Reference card's block), `path`,
## `folder` and `blocks` (the note's, as it opened).
static func for_note(ctx: Dictionary) -> AnimationRows:
	var c := AnimationRows.new()
	c._panel = ctx.get("workspace")
	c._path = String(ctx.get("path", ""))
	c._folder = String(ctx.get("folder", ""))
	c._blocks = ctx.get("blocks", {}) if ctx.get("blocks") is Dictionary else {}
	return c


func _init() -> void:
	_section.card = self
	_section.owner = self
	_section.title = "Animation"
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
	if _walking and not busy():
		_step()
	_look += delta
	if _look >= LOOK_EVERY:
		_look = 0.0
		_draw_line()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_section.card = null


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
	return {"name": String(e["title"]).strip_edges(), "picture": Illustrations.path_for(String(picture_of(e).get("key", ""))),
		"about": String(e.get("text", "")), "drawings": DRAWINGS.duplicate()}


## The producer of its puppets, kept while the card is, painting with the note's Painter and rigging with its Rigger.
func producer() -> CartoonProducer:
	if _producer == null:
		_producer = CartoonProducer.new(_path, _folder, {"cast": []})
	_producer.painter = NoteAgents.pick("painter")
	_producer.rigger = NoteAgents.pick("rigger")
	return _producer


## Whether a picture, a puppet or key poses are being made.
func busy() -> bool:
	if _producer != null and _producer.busy():
		return true
	for k: Variant in _posers:
		if (_posers[k] as PoseMaker).busy():
			return true
	for e: Dictionary in entries():
		if String(e["kind"]) == "character" and designing(String(e["title"]).strip_edges()):
			return true
		var key := String(picture_of(e).get("key", ""))
		if Illustrations.status(key) in ["queued", "running"] or TurnaroundPainter.working(key):
			return true
	return false


## Whether anything the cartoon needs is not made yet.
func missing() -> bool:
	var figures := figures()
	for e: Dictionary in entries():
		var title := String(e["title"]).strip_edges()
		if String(e["kind"]) == "character" and figures:
			if FigureLibrary.spec_of(title).is_empty():
				return true
			continue
		if Illustrations.current_index(String(picture_of(e).get("key", ""))) < 0:
			return true
		if String(e["kind"]) == "character" and not (CartoonProducer.rigged(title) and PoseBank.exists(title)):
			return true
	return false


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
	var title := String(e["title"]).strip_edges()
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
	return d.chat.send(Rules.job("cartoon/figure_designer", "make", {"name": title}), NoteAgents.pick(d.chat.role))


## The maker of character [param name]'s key poses, while it works or after it failed; null where none was started.
func poser(name: String) -> PoseMaker:
	return _posers.get(name)


## Character [param name]'s key poses made ([param anew]: every sheet painted again): "" once started, else why not.
func pose(name: String, anew: bool) -> String:
	var m := PoseMaker.new(name, NoteAgents.pick("painter"), anew)
	# ...carrying on every guide what its words carry and built as they build it, as they were read when its turnaround was
	# painted
	for e: Dictionary in entries():
		if String(e["kind"]) == "character" and String(e["title"]).strip_edges() == name:
			var kit: Variant = CarriedKit.kept_for(String(e.get("text", "")))
			m.carries = kit if kit is Array else []
			var body: Variant = CarriedKit.build_for(String(e.get("text", "")))
			m.body = body if body is Dictionary else {}
	_posers[name] = m
	return m.start()


## Picture [param p] of entry [param e] painted: a character's turnaround over its stand-in, carrying what its words carry (read
## by the note's Writer, [TurnaroundPainter]), anything else from its words. "" once started, else why not.
func paint(e: Dictionary, p: Dictionary) -> String:
	if String(p.get("view", "")) != "turnaround":
		return Illustrations.generate(p)
	return TurnaroundPainter.paint(p, String(e["title"]).strip_edges(), String(e.get("text", "")), NoteAgents.pick("writer"))


## Generate: what is missing made, a step at a time ([method _step]) until nothing is; each picture and puppet started at most
## once a press, so one that fails is said rather than started again.
func generate() -> void:
	_walking = true
	_tried = {}
	_section.told = ""
	_step()


# The next of what is missing started: every picture not painted, then (each model sheet painted) every puppet not made, then
# (each puppet made) every character's key poses not cut.
func _step() -> void:
	var why := ""
	var painting := false
	var figures := figures()
	for e: Dictionary in entries():
		if figures and String(e["kind"]) == "character":
			var title := String(e["title"]).strip_edges()
			if FigureLibrary.spec_of(title).is_empty() and not _tried.has("figure:" + title):
				_tried["figure:" + title] = true
				var said := figure(e)
				why = said if not said.is_empty() else why
			continue
		var p := picture_of(e)
		var key := String(p.get("key", ""))
		if Illustrations.current_index(key) < 0 and not _tried.has(key):
			_tried[key] = true
			# ...a character's turnaround over its stand-in, carrying what its words carry
			why = paint(e, p)
			painting = painting or why.is_empty()
	if not painting and not figures:
		var cast: Array = entries().filter(func(e: Dictionary) -> bool: return String(e["kind"]) == "character").map(cast_of)
		producer().block = {"cast": cast}
		for c: Dictionary in cast:
			var name := String(c["name"])
			if not CartoonProducer.rigged(name) and not producer().busy("rig:" + name) and not _tried.has("rig:" + name):
				_tried["rig:" + name] = true
				why = producer().make(c)
		for c: Dictionary in cast:
			var name := String(c["name"])
			if CartoonProducer.rigged(name) and not producer().busy("rig:" + name) and not PoseBank.exists(name) \
					and not _tried.has("poses:" + name) and not (poser(name) != null and poser(name).busy()):
				_tried["poses:" + name] = true
				var said := pose(name, false)
				why = said if not said.is_empty() else why
	if not busy():
		_walking = false
		_section.tell(why if not why.is_empty() else _outcome())


# What a press of Generate came to: the first thing that failed, else whether everything is made.
func _outcome() -> String:
	for e: Dictionary in entries():
		var title := String(e["title"]).strip_edges()
		var key := String(picture_of(e).get("key", ""))
		if not TurnaroundPainter.error_of(key).is_empty():
			return "%s's picture was not painted: %s" % [title, TurnaroundPainter.error_of(key)]
		if Illustrations.status(key) == "error":
			return "%s's picture was not painted: %s" % [title, Illustrations.error_of(key)]
		if String(e["kind"]) == "character" and FigureDesign.held(title) != null \
			and not FigureDesign.held(title).error.is_empty():
			return "%s's figure was not made: %s" % [title, FigureDesign.held(title).error]
		if String(e["kind"]) == "character" and not producer().error_of("rig:" + title).is_empty():
			return "%s's puppet was not made: %s" % [title, producer().error_of("rig:" + title)]
		if poser(title) != null and not poser(title).error.is_empty():
			return "%s's key poses were not made: %s" % [title, poser(title).error]
	if entries().is_empty():
		return "Add characters and a place on the Reference card first."
	if missing():
		return "Some of it is not made yet: Generate again."
	return "Everything is made; ⟳ on a row makes that one again."


func _draw_line() -> void:
	var names := PackedStringArray()
	var places := PackedStringArray()
	for e: Dictionary in entries():
		var title := String(e["title"]).strip_edges()
		if String(e["kind"]) == "character":
			names.append(title + ("" if CartoonProducer.rigged(title) else " (no puppet yet)"))
		else:
			places.append(title)
	_line.text = "No characters on the Reference card yet." if names.is_empty() else "%s, at %s." % [", ".join(names),
		places[0] if not places.is_empty() else "no place yet"]


## The cartoon's rows on the Pipeline card: each place's picture; each character's model sheet, then its puppet, then its key
## poses.
class Section extends PipelineSection:
	var card: AnimationRows = null

	func shown() -> bool:
		return card != null and is_instance_valid(card)

	func rows() -> Array:
		var out: Array = []
		for e: Dictionary in card.entries():
			var title := String(e["title"]).strip_edges()
			var p := card.picture_of(e)
			var key := String(p.get("key", ""))
			var painted := Illustrations.current_index(key) >= 0
			var r := PipelineRow.new("ref:" + key, ("%s's model sheet" if String(e["kind"]) == "character" else "%s painted")
				% title, "Animation")
			var st := Illustrations.status(key)
			var readying := TurnaroundPainter.working(key)
			r.state = "running" if st in ["queued", "running"] or readying else ("made" if painted else "missing")
			r.said = TurnaroundPainter.doing(key) if readying else TurnaroundPainter.error_of(key)
			r.again = Rules.job("pictures/painter", "reference")
			r.open = not st in ["queued", "running"] and not readying
			r.redo = func() -> void: card.paint(e, p)
			out.append(r)
			if String(e["kind"]) != "character":
				continue
			if card.figures():
				out.append(_figure_row(e, title))
				continue
			var pr := card.producer()
			var rig := PipelineRow.new("rig:" + title, "%s's puppet" % title, "Animation")
			var rigged := CartoonProducer.rigged(title)
			rig.state = "running" if pr.busy("rig:" + title) else ("failed" if not pr.error_of("rig:" + title).is_empty()
				else ("made" if rigged else "missing"))
			rig.said = pr.activity("rig:" + title) if pr.busy("rig:" + title) else pr.error_of("rig:" + title)
			rig.again = Rules.job("cartoon/rigger", "again", {"name": title})
			rig.asks = Rules.job("cartoon/rigger", "asks", {"name": title}) if rigged else ""
			rig.open = painted and not pr.busy("rig:" + title)
			rig.redo = func() -> void:
				pr.block = {"cast": [card.cast_of(e)]}
				pr.sheet(card.cast_of(e), true)
			out.append(rig)
			var pm := card.poser(title)
			var posing := pm != null and pm.busy()
			var cut := PoseBank.exists(title)
			var poses := PipelineRow.new("poses:" + title, "%s's key poses" % title, "Animation")
			poses.state = "running" if posing else ("failed" if pm != null and not pm.error.is_empty() else ("made" if cut
				else "missing"))
			poses.said = pm.activity() if posing else (pm.error if pm != null else "")
			poses.again = Rules.job("cartoon/poses", "again", {"name": title})
			poses.asks = Rules.job("cartoon/poses", "asks", {"name": title}) if cut else ""
			poses.open = rigged and not posing and not pr.busy("rig:" + title)
			poses.redo = func() -> void: card.pose(title, true)
			out.append(poses)
		return out

	# Character [param e]'s 3D figure as a row: made where one is kept, at work while its designer is.
	func _figure_row(e: Dictionary, title: String) -> PipelineRow:
		var f := PipelineRow.new("figure:" + title, "%s's 3D figure" % title, "Animation")
		var d := FigureDesign.held(title)
		var kept := not FigureLibrary.spec_of(title).is_empty()
		f.state = "running" if card.designing(title) else ("failed" if d != null and not d.error.is_empty() and not kept
			else ("made" if kept else "missing"))
		f.said = d.doing if card.designing(title) else (d.error if d != null else "")
		f.again = Rules.job("cartoon/figure_designer", "again", {"name": title})
		f.asks = Rules.job("cartoon/figure_designer", "asks", {"name": title}) if kept else ""
		f.open = not card.designing(title)
		f.redo = func() -> void: card.figure(e)
		return f

	func line() -> String:
		if not told.is_empty():
			return told
		return "Agents at work on the cartoon." if card.busy() else ""

	func make() -> void:
		card.generate()

	func make_tip() -> String:
		if card.figures():
			return "Paint each place on the Reference card, and have the designer make each character's 3D figure."
		return ("Paint each character's model sheet and each place on the Reference card, then make each character a puppet "
			+ "and paint its key poses.")

	func busy() -> bool:
		return card.busy()

	func missing() -> bool:
		return card.missing()

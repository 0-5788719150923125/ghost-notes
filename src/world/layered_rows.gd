extends VBoxContainer
class_name LayeredRows

## LayeredRows - what a book of scenes made in layers brings the Format card (the part `spread_layers`, [SpreadLayersPart]): its
## top's rows ([method TopRows.on_card]) carried to the book in the reading's document beside the note's design ([LayeredDesign],
## of the part's `design`). It hands the reading the walk that rests the voice for the book ([FormatWalk], [method
## BookOpensPart.voiced]), the Props card each layer as an entry under its scene ([LayerEntries]), and the note's Pipeline card
## the steps of data/pipelines/ by the design's name ([MadeSteps]): the scenes made in layers from the script's briefs by the
## design's engineer ([method _engineer]), ⟳ making them again, and each layer's picture, painted on Generate where it is missing
## once they are made.
##
## A number of 0 is the note's own top ([method TopDress.number]).
##
## Test: tests/world/layered_rows_check.gd.

## The part whose settings name the design.
const PART := "spread_layers"

## The design's row (data/layered/), and the note's design in it.
var design_key := ""
var made: LayeredDesign
var _top: TopRows
var _panel: ReadingPanel = null
var _section: MadeSteps = null
var _steps: Episode


static func for_note(ctx: Dictionary) -> LayeredRows:
	var card := LayeredRows.new()
	var key := String(ctx.get("format", ""))
	card.design_key = String(Format.part_settings(key, PART).get("design", ""))
	card.made = LayeredDesign.of(card.design_key)
	card._steps = Episode.open("", 0, card.design_key)
	card._panel = ctx.get("workspace") as ReadingPanel
	card._top = TopRows.on_card(ctx)
	if card._panel != null:
		card._panel.walk = FormatWalk.new(key, Callable())
		card._panel.prop_sections.append(LayerEntries.new(card))
		card._panel.document_parts[card.made.block] = func() -> Dictionary:
			return {card.made.block: card.made.held_of(card._panel.note_path)}
	card._section = MadeSteps.of(card._steps.pipeline.label, card._steps.pipeline.grouped(), card)
	return card


## What it hands the note's Pipeline card.
func pipeline() -> PipelineSection:
	return _section


func _note() -> String:
	return _panel.note_path if _panel != null and is_instance_valid(_panel) else ""


func _words() -> String:
	var box := _panel.source_box() if _panel != null and is_instance_valid(_panel) else null
	return box.text if box != null else ""


## The engineer's tools (data/toolsets/ by the design's name), over the note as it stands.
func _tools() -> Object:
	return Asking.ask("draft_tools", [design_key, "", {"note": _note(), "body": _words, "begun": made.load_of(_note()), "painter": Illustrations, "live": func() -> Dictionary:
		var subs: Node = _panel.subtitles if _panel != null and is_instance_valid(_panel) else null
		var live: Variant = subs.get("document") if subs != null and is_instance_valid(subs) else null
		return live if live is Dictionary else _top.parts().shown()}])


## The design's layers' pictures, each painted or not ([method LayeredDesign.pictures_of]).
## Listed once for each design read ([method _design_held]): SHARED, never changed.
func _layer_pictures() -> Array:
	var design := _design_held()
	if not _same_read(_pictures_from, design):
		_pictures_from = design
		_pictures = made.pictures_of(design)
	return _pictures


var _pictures_from: Variant = null     # the design [member _pictures] lists
var _pictures: Array = []


## Whether every scene is made: in layers where it has a brief to make them from, as its own marks say where it has none.
## Worked out once for each design read and each change of the words.
func _stood() -> bool:
	var design := _design_held()
	var words := _words()
	if _same_read(_stood_from, design) and words == _stood_words:
		return _stood_is
	_stood_from = design
	_stood_words = words
	_stood_is = _stood_of(design, words)
	return _stood_is


var _stood_from: Variant = null        # the design and the words [member _stood_is] was worked out from
var _stood_words := ""
var _stood_is := false


## Whether [param design] is the read [param from] was (a note with no design reads as a new empty one each time).
static func _same_read(from: Variant, design: Dictionary) -> bool:
	return from is Dictionary and (is_same(from, design) or ((from as Dictionary).is_empty() and design.is_empty()))


static func _stood_of(design: Dictionary, words: String) -> bool:
	var scenes := SpreadLayout.scenes_of(Manuscript.blocks(Manuscript.read_part(words)).filter(func(b: Dictionary) -> bool:
		return String(b.get("placement", "")) != "cover"))
	if scenes.is_empty():
		return false
	for n in scenes.size():
		if not ((scenes[n] as Dictionary).get("brief", []) as Array).is_empty() \
			and not LayeredDesign.layered(LayeredDesign.scene_of(design, n)):
			return false
	return true


## The design's engineer set to work (its tools, and the words of the design's `rules`): it sets the cover right first, then makes
## each scene in layers of its own from the script's brief, has each layer's picture painted, looks at the cover and every scene
## as the show sees them, and refines them in rounds. One at a time a note ([method Asking.Jobs.run]); what it made is kept at
## each change ([LayeredDesign]).
func _engineer() -> void:
	var note := _note()
	var tools := _tools()
	if tools == null:
		if _section != null:
			_section.tell("The %s did not start: %s." % [_engineer_name(), Asking.NOBODY])
		return
	var kept: Dictionary = tools.get("kept")
	var words := _words()
	var dir := LayeredDesign.folder_of(note)
	if dir.is_empty():
		if _section != null:
			_section.tell("The %s did not start: the note has no file." % _engineer_name())
		return
	var look: Variant = (FrontMatter.read_block(words).data as Dictionary).get("illustrations", {})
	var style := Illustrations.style_in(look as Dictionary) if look is Dictionary else ""
	var vars := {"title": FrontMatter.field_of(words, "title"), "most": made.most,
		"scenes": LayeredDesign.told(design_key, kept, words, Illustrations),
			"cover": LayeredDesign.cover_told(design_key, kept, words, Illustrations),
		"style": style.replace("\"", "'") if not style.is_empty() else Rules.say(made.rules + ".style_own"),
		"fold": int(made.cards.fold), "words_z": "%.2f" % made.cards.front}
	var who := Asking.who("designer")
	var res := await Asking.jobs().run(engineer_key(note),
		{"kind": "text", "backend": String(who["agent"]), "tier": "best", "role": "designer",
		"dir": dir.path_join("jobs").path_join("%s_engineer_%d" % [design_key, int(Time.get_unix_time_from_system())]),
			"label": _engineer_name(),
		"model": String(who["model"]), "effort": String(who["effort"]),
		"system": Rules.say(made.rules + ".system", vars), "prompt": Rules.say(made.rules + ".prompt", vars)}, tools)
	# the whole answer to the log, where it can be copied: the row shows the start of it
	StatusLog.say(_engineer_name(), String(res["text"]).strip_edges() if bool(res.get("ok", false)) else String(res["error"]))


## What the engineer of note [param note] is known by ([method Asking.Jobs.at_work]).
func engineer_key(note: String) -> String:
	return "%s|%s" % [design_key, note]


## Who makes the scenes, as the step's row says.
func _engineer_name() -> String:
	return String(_steps.pipeline.rows[_design_step()]["by"])


func _design_step() -> String:
	return "design"


# --- the steps' maker: what [MadeSteps] asks -------------------------------------------------------------------------------

func made_shown() -> bool:
	return not _words().is_empty()


func made_stop() -> void:
	Asking.jobs().give_up(engineer_key(_note()))
	Illustrations.stop(layer_keys())


## The design's layers' pictures, by key.
func layer_keys() -> Array:
	return _layer_pictures().map(func(im: Dictionary) -> String: return String(im["key"]))


func made_steps() -> Array:
	return _told().steps()


func made_needs(step: String) -> Array:
	return _told().needs(step)


func _told() -> Episode:
	_steps.given = {"layers": layer_keys()}
	return _steps


func step_row(step: String, r: PipelineRow) -> void:
	var note := _note()
	if step == _design_step():
		var key := engineer_key(note)
		var error := Asking.jobs().error_of(key)
		r.state = "running" if Asking.jobs().at_work(key) \
			else ("failed" if not error.is_empty() else ("made" if _stood() else "missing"))
		r.said = error if not error.is_empty() else Asking.jobs().line_of(key) if not Asking.jobs().line_of(key).is_empty() \
			else ("every spread made" if r.state == "made" else "")
		r.wraps = true
		r.vars = {"made": not _layer_pictures().is_empty()}
		return
	var im := _layer(step)
	Illustrations.fill_row(im, r)
	r.label = "Scene %d, %s" % [int(im.get("scene", 0)) + 1, String(im.get("layer", ""))]


func step_redo(step: String) -> void:
	if step == _design_step():
		if not Asking.jobs().at_work(engineer_key(_note())):
			_engineer()
		return
	var im := _layer(step)
	Illustrations.generate({"key": im["key"], "prompt": im["prompt"], "placement": im["placement"]})


## The layer's picture [param step] stands for.
func _layer(step: String) -> Dictionary:
	var key := step.trim_prefix("layer:")
	for im: Variant in _layer_pictures():
		if String(im["key"]) == key:
			return im
	return {"key": key, "prompt": "", "placement": Illustrations.POPUP}


## The note's design as its file has it, read once for each time the file changes ([method Files.held]): shared, never changed.
func _design_held() -> Dictionary:
	return made.held_of(_note())


## Field [param field] of layer [param layer] of scene [param scene] set by hand ([method LayeredDesign.set_by_hand]), kept in
## the note's design and handed to the book where it plays. "" done, else why not.
func _set_layer(scene: int, layer: String, field: String, value: Variant) -> String:
	# (the design as written: what is read into it at each load is never kept)
	var design := LayeredDesign.written(made.path_of(_note()))
	var words := String(LayeredDesign.layer_of(design, scene, layer).get("picture", "")).strip_edges()
	var role := LayeredDesign.role_of(layer)
	var got := made.set_by_hand(design, scene, layer, field, value,
		made.shape_of(LayeredDesign.key_of(role, words)) if role == "piece" and not words.is_empty() else made.shape)
	if got.has("error"):
		return String(got["error"])
	var err := made.save(_note(), got["design"])
	if not err.is_empty():
		return err
	if _panel != null and is_instance_valid(_panel):
		_panel.publish_live_block(made.block, made.migrated(got["design"]))
		_panel.touch()
	# (set, and held smaller than asked: the card says why)
	return String(got.get("held", ""))


## The block taken: each thing's turn, place and size an older note kept on the desk's rows handed to the thing ([method
## TopRows.apply]).
func apply(cfg: Dictionary) -> void:
	_top.apply(cfg)

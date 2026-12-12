extends VBoxContainer
class_name PopupRows

## PopupRows - the pop-up book's own rows on the Format card ([PopupPart]): the Letter's desk rows ([method DeskRows.on_card]:
## which desk by number and the index cards' words; what is on it ticked on the Props card, [DeskProps]), kept on the Format
## card's generic rows and carried to the book in the reading's document (`parts`), beside the note's pop-up design
## ([PopupDesign], `popup`). It hands the reading the walk that rests the voice for the book ([FormatWalk], [method
## PopupPart.voiced]), and the note's Pipeline card the paper engineer's steps ([constant STEPS], [PopupEngineer]): the spreads
## made in layers from the script's briefs, ⟳ making them again, and a step for each layer's picture, painted on Generate where it
## is missing once the spreads are made; and the Props card each layer as an entry under its scene ([Pieces]), where a person
## moves, sizes and turns it by hand ([constant PopupDesign.HAND]) and sets what the note sets on its picture (the `picture`
## facet, as the Pictures card does: its words, style, painter and the version shown).
##
## A number of 0 is the note's own desk ([method PopupPart.desk_seed]).

## Its format, by key in [constant Format.REGISTRY].
const FORMAT_KEY := "popup"
## The paper engineer's steps on the note's Pipeline card ([MadeSteps]): the spreads, then each layer's picture once they are
## made.
const STEPS := {
	"popup:design": {"label": "The spreads made in layers",
		"blurb": "Every spread of the book made in layers from the script's briefs, painted, looked at and refined.",
		"rules": "popup/engineer", "again": true, "asks": "asks", "by": "paper engineer"},
	"popup:K": {"label": "Layer", "blurb": "A layer's own picture, painted from the words its engineer wrote.", "group": "Layers",
		"rules": "popup/engineer", "again": "layer", "keeps_stale": true,
		"by": "painter"},
}
var _desk: DeskRows
var _panel: ReadingPanel = null
var _section: MadeSteps = null


static func for_note(ctx: Dictionary) -> PopupRows:
	var card := PopupRows.new()
	card._panel = ctx.get("workspace") as ReadingPanel
	card._desk = DeskRows.on_card(ctx, FORMAT_KEY, card._own_seed)
	if card._panel != null:
		card._panel.walk = FormatWalk.new(FORMAT_KEY, Callable())
		card._panel.prop_sections.append(Pieces.new(card))
		card._panel.document_parts["popup"] = func() -> Dictionary:
			return {"popup": PopupDesign.held_of(card._panel.note_path)}
	card._section = MadeSteps.of("Pop-ups", STEPS, card)
	return card


## What it hands the note's Pipeline card.
func pipeline() -> PipelineSection:
	return _section


func _note() -> String:
	return _panel.note_path if _panel != null and is_instance_valid(_panel) else ""


func _words() -> String:
	var box := _panel.source_box() if _panel != null and is_instance_valid(_panel) else null
	return box.text if box != null else ""


## The paper engineer's tools, over the note as it stands.
func _tools() -> PopupTools:
	var t := PopupTools.new()
	t.note = _note()
	t.body = _words
	t.design = PopupDesign.load_of(_note())
	t.document = func() -> Dictionary:
		var subs: Node = _panel.subtitles if _panel != null and is_instance_valid(_panel) else null
		var live: Variant = subs.get("document") if subs != null and is_instance_valid(subs) else null
		return live if live is Dictionary else _desk.parts().shown()
	return t


## The design's layers' pictures, each painted or not ([method PopupDesign.pictures_of]).
## Listed once for each design read ([method _design_held]): SHARED, never changed.
func _layer_pictures() -> Array:
	var design := _design_held()
	if not _same_read(_pictures_from, design):
		_pictures_from = design
		_pictures = PopupDesign.pictures_of(design)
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
	var scenes := PopupLayout.scenes_of(Manuscript.blocks(Manuscript.read_part(words)).filter(func(b: Dictionary) -> bool:
		return String(b.get("placement", "")) != "cover"))
	if scenes.is_empty():
		return false
	for n in scenes.size():
		if not ((scenes[n] as Dictionary).get("brief", []) as Array).is_empty() \
			and not PopupDesign.layered(PopupDesign.scene_of(design, n)):
			return false
	return true


func _engineer() -> void:
	var why := PopupEngineer.start(_note(), _tools())
	if not why.is_empty() and _section != null:
		_section.tell("The paper engineer did not start: %s." % why)


# --- the steps' maker: what [MadeSteps] asks -------------------------------------------------------------------------------

func made_shown() -> bool:
	return not _words().is_empty()


func made_stop() -> void:
	PopupEngineer.stop(_note())
	Illustrations.stop(layer_keys())


## The design's layers' pictures, by key.
func layer_keys() -> Array:
	return _layer_pictures().map(func(im: Dictionary) -> String: return String(im["key"]))


## The spreads, then each layer's picture ([StepPlan]).
func made_steps() -> Array:
	return ["popup:design"] + StepPlan.each("popup:K", layer_keys())


## A layer's picture is painted from the spreads' words.
func made_needs(step: String) -> Array:
	return ["popup:design"] if step.begins_with("popup:") and step != "popup:design" else []


func step_row(step: String, r: PipelineRow) -> void:
	var note := _note()
	if step == "popup:design":
		r.state = "running" if PopupEngineer.busy(note) \
			else ("failed" if PopupEngineer.failed(note) else ("made" if _stood() else "missing"))
		r.said = PopupEngineer.line(note) if not PopupEngineer.line(note).is_empty() \
			else ("every spread made" if r.state == "made" else "")
		r.wraps = true
		r.vars = {"made": not _layer_pictures().is_empty()}
		return
	var im := _layer(step)
	Illustrations.fill_row(im, r)
	r.label = "Scene %d, %s" % [int(im.get("scene", 0)) + 1, String(im.get("layer", ""))]


func step_redo(step: String) -> void:
	if step == "popup:design":
		if not PopupEngineer.busy(_note()):
			_engineer()
		return
	var im := _layer(step)
	Illustrations.generate({"key": im["key"], "prompt": im["prompt"], "placement": im["placement"]})


## The layer's picture [param step] (`popup:<key>`) stands for.
func _layer(step: String) -> Dictionary:
	var key := step.trim_prefix("popup:")
	for im: Variant in _layer_pictures():
		if String(im["key"]) == key:
			return im
	return {"key": key, "prompt": "", "placement": Illustrations.POPUP}


## The note's design as its file has it, read once for each time the file changes ([method Files.held]): shared, never changed.
func _design_held() -> Dictionary:
	return PopupDesign.held_of(_note())


## Field [param field] of layer [param layer] of scene [param scene] set by hand ([method PopupDesign.set_by_hand]), kept in
## the note's design and handed to the book where it plays. "" done, else why not.
func _set_layer(scene: int, layer: String, field: String, value: Variant) -> String:
	# (the design as written: what is read into it at each load is never kept)
	var design := PopupDesign.written(PopupDesign.path_of(_note()))
	var words := String(PopupDesign.layer_of(design, scene, layer).get("picture", "")).strip_edges()
	var role := PopupDesign.role_of(layer)
	var got := PopupDesign.set_by_hand(design, scene, layer, field, value,
		PopupDesign.shape_of(PopupDesign.key_of(role, words)) if role == "piece" and not words.is_empty() else PopupDesign.SHAPE)
	if got.has("error"):
		return String(got["error"])
	var err := PopupDesign.save(_note(), got["design"])
	if not err.is_empty():
		return err
	if _panel != null and is_instance_valid(_panel):
		_panel.publish_live_block("popup", PopupDesign.migrated(got["design"]))
		_panel.touch()
	# (set, and held smaller than asked: the card says why)
	return String(got.get("held", ""))


## The paper pieces of each spread, on the Props card ([PropSection]): an entry for each layer of the design under its scene,
## named by what it is, pictured by its painting and said by its words; its fields where it stands, how large and how its folds
## are turned ([method PopupDesign.hand_fields]), each change kept in the note's design ([method PopupRows._set_layer]), and what
## the note sets on its picture ([method Illustrations.fields_of]: its words, style and painter; ‹ and › the version shown), the
## same values the Pictures card and the Pipeline card show.
class Pieces extends PropSection:
	var card: PopupRows
	var _from: Variant = null   # the design the rows were last made from, as held
	var _rows: Array = []
	var _groups: Array = []     # ...and their groups, a scene each
	var _pictures := {}         # row key -> its layer's picture ({key, prompt, placement})
	var _thumbs := StickerThumbs.new()

	func _init(c: PopupRows) -> void:
		card = c

	func turns() -> bool:
		return false

	func file_kind() -> Dictionary:
		return {}

	func groups() -> Array:
		if not (_from is Dictionary and is_same(_from, card._design_held())):
			rows()
		return _groups

	func rows() -> Array:
		var design := card._design_held()
		if not (_from is Dictionary and is_same(_from, design)):
			_lay(design)
		# (what a painting and the note's values for it are now: each painting small, as it is read or painted again,
		# [StickerThumbs])
		for r: Variant in _rows:
			_show(r)
		return _rows

	func _lay(design: Dictionary) -> void:
		_from = design
		_rows = []
		_pictures = {}
		for d: Dictionary in PopupDesign.layers_of(design):
			var role := String(d["role"])
			var fields := PopupDesign.hand_fields(role)
			var hand: Variant = PopupDesign.layer_of(design, int(d["scene"]), String(d["layer"])).get("hand")
			for f: Variant in fields:
				fields[f]["default"] = PopupDesign.hand_now(design, int(d["scene"]), String(d["layer"]), String(f))
			var key := "%d:%s" % [int(d["scene"]), String(d["layer"])]
			var im := {"key": String(d["key"]), "prompt": String(d["words"]), "placement": PopupDesign.placement_of(role)}
			_pictures[key] = im
			fields.merge(Illustrations.fields_of(im))
			_rows.append({"key": key,
				"remove_off": "A spread's paper is its engineer's: the Pipeline card's ⟳ makes the spread again.",
				"name": {"back": "Scenery", "floor": "Floor"}.get(role, "Cut-out %d"
					% (int(String(d["layer"]).get_slice(" ", 1)) + 1)),
				"line": String(d["words"]).left(120), "tip": String(d["words"]), "group": "scene:%d" % int(d["scene"]),
				"fields": fields, "hand": (hand as Dictionary).duplicate() if hand is Dictionary else {}})
		_groups = []
		var seen := {}
		for r: Variant in _rows:
			var g := String(r["group"])
			if not seen.has(g):
				seen[g] = true
				_groups.append({"key": g, "label": "Scene %d's paper" % (int(g.get_slice(":", 1)) + 1),
					"tip": "The layers of this scene's spread: its scenery, its floor and its cut-outs. Open one to move, size and turn it by hand."})

	## Row [param r]'s painting, the note's values for its picture and its ‹ and ›, as they stand.
	func _show(r: Dictionary) -> void:
		var pic := String((_pictures[r["key"]] as Dictionary)["key"])
		r["picture"] = _thumbs.of(Illustrations.path_for(pic))
		var values: Dictionary = (r["hand"] as Dictionary).duplicate()
		for p: String in ["words", "style", "painter"]:
			var v: Variant = Illustrations.set_of(pic, p)
			if v != null:
				values["%s.%s" % [Illustrations.FACET, p]] = v
		r["values"] = values
		var at := Illustrations.current_index(pic)
		var n := Illustrations.versions(pic).size()
		r["verbs"] = [] if n < 2 else [
			{"key": "previous", "label": "‹", "tip": "Show the version before this one (v%d of %d)." % [at + 1, n],
				"off": at <= 0},
			{"key": "next", "label": "›", "tip": "Show the version after this one (v%d of %d)." % [at + 1, n], "off": at >= n
				- 1}]

	func act(key: String, verb: String) -> String:
		var im: Dictionary = _pictures.get(key, {})
		if im.is_empty() or not verb in ["previous", "next"]:
			return "nothing here does that"
		var pic := String(im["key"])
		Illustrations.select_version(pic, Illustrations.current_index(pic) + (-1 if verb == "previous" else 1))
		return ""

	func set_field(key: String, field: String, value: Variant) -> String:
		if field.begins_with(Illustrations.FACET + "."):
			var im: Dictionary = _pictures.get(key, {})
			return Illustrations.set_value(String(im.get("key", "")), field.trim_prefix(Illustrations.FACET + "."), value) \
				if not im.is_empty() else "no such layer"
		_from = null
		return card._set_layer(int(key.get_slice(":", 0)), key.get_slice(":", 1), field, value)


## The block taken: each thing's turn, place and size an older note kept on the desk's rows handed to the thing ([method
## DeskRows.apply]).
func apply(cfg: Dictionary) -> void:
	_desk.apply(cfg)


## The note's own desk's number: the one the book draws from its title, read as the reading reads it - the note's field, the
## shown words hiding their front matter.
func _own_seed() -> int:
	var doc := _panel.doc_source() if _panel != null and is_instance_valid(_panel) else null
	var title := doc.field("title") if doc != null else ""
	if title.is_empty() and doc != null:
		title = FrontMatter.field_of(doc.shown(), "title")
	return PopupPart.desk_seed({}, title)

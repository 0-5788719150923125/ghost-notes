extends VBoxContainer
class_name PopupRows

## PopupRows - the pop-up book's own rows on the Format card ([PopupPart]; next/reading_formats.md): the Letter's desk rows
## ([DeskRows]: which desk by number and the index cards' words; what is on it ticked on the Props card, [DeskProps]), kept
## in the note's `format:` block and carried to the book in the reading's document (`format`), beside the note's pop-up
## design ([PopupDesign], `popup`). It hands the reading the walk that rests the voice for the book ([PopupWalk]), and the
## note's Pipeline card the paper engineer's rows ([PopupEngineer]): the spreads made in layers from the script's briefs, ⟳
## making them again, and a row for each layer's picture, painted on Generate where it is missing; and the Props card each
## layer as an entry under its scene ([Pieces]), where a person moves, sizes and turns it by hand ([constant PopupDesign.HAND]).
##
## A number of 0 is the note's own desk ([method PopupPart.desk_seed]). Changed while the book plays, the desk is dressed
## again at once.

## Its format, by key in [constant Format.REGISTRY].
const FORMAT_KEY := "popup"
var _desk: DeskRows
var _panel: ReadingPanel = null
var _section: Section = null


static func for_note(ctx: Dictionary) -> PopupRows:
	var card := PopupRows.new()
	card._panel = ctx.get("workspace") as ReadingPanel
	card._desk = DeskRows.new(card._own_seed, "", ctx.get("parts_rows") as PartRows)
	card._desk.seen_root = TableEpisode.root
	card._desk.told = DeskLook.told_for(FORMAT_KEY)
	# its light sets the candles the Props card lists, as it sets the desk's
	card._desk.environment = func() -> Variant: return card._panel.block_now("environment") if card._panel != null and is_instance_valid(card._panel) else {}
	# each thing's turn, place and size its own, in the note's store
	card._desk.things = card._panel.things if card._panel != null else null
	# the desk's own light set out as the Environment's entries, the light its number draws
	if card._panel != null:
		card._panel.own_lights = func(block: Variant) -> Dictionary: return card._desk.lights_of(block)
	card._desk.changed.connect(card._touch)
	card._desk.redress.connect(card._redress_live)
	if card._panel != null:
		card._panel.walk = PopupWalk.new()
		card._panel.prop_sections.append(card._desk.props())
		card._panel.prop_sections.append(Pieces.new(card))
		card._panel.document_parts["popup"] = func() -> Dictionary:
			return {"format": card._desk.capture(), "popup": PopupDesign.held_of(card._panel.note_path)}
	card._section = Section.new(card)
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
		return live if live is Dictionary else {"format": _desk.capture()}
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


## The layers' pictures not painted yet (nor painting).
func _unpainted() -> Array:
	return _layer_pictures().filter(func(im: Dictionary) -> bool:
		return Illustrations.status(String(im["key"])) in ["missing", "error"])


func _engineer() -> void:
	var why := PopupEngineer.start(_note(), _tools())
	if not why.is_empty() and _section != null:
		_section.tell("The paper engineer did not start: %s." % why)


func _step_rows() -> Array:
	var row := PipelineRow.new("popup:design", "The spreads made in layers")
	var note := _note()
	row.state = "running" if PopupEngineer.busy(note) \
		else ("failed" if PopupEngineer.failed(note) else ("made" if _stood() else "missing"))
	row.said = PopupEngineer.line(note) if not PopupEngineer.line(note).is_empty() \
		else ("every spread made" if row.state == "made" else "")
	row.wraps = true
	row.again = Rules.job("popup/engineer")
	row.asks = Rules.job("popup/engineer", "asks")
	row.open = not PopupEngineer.busy(note)
	row.redo = _engineer
	var rows: Array = [row]
	for im: Variant in _layer_pictures():
		var d: Dictionary = im
		var r := PipelineRow.new("popup:" + String(d["key"]), "Scene %d, %s" % [int(d["scene"]) + 1, String(d["layer"])],
			"Layers")
		var st := Illustrations.status(String(d["key"]))
		r.state = PipelineRow.from_picture(st, Illustrations.is_stale(String(d["key"])))
		r.said = Illustrations.activity(String(d["key"])) if st in ["queued", "running"] else String(d["prompt"]).left(90)
		r.tip = String(d["prompt"])
		r.again = Rules.job("popup/engineer", "layer")
		r.redo = func() -> void: Illustrations.generate({"key": d["key"], "prompt": d["prompt"], "placement": d["placement"]})
		rows.append(r)
	return rows


## The paper engineer's row on the note's one list ([PipelineCard]).
class Section extends PipelineSection:
	var card: PopupRows

	func _init(c: PopupRows) -> void:
		card = c
		owner = c
		title = "Pop-ups"

	func shown() -> bool:
		return not card._words().is_empty()

	func rows() -> Array:
		return card._step_rows()

	func make() -> void:
		if PopupEngineer.busy(card._note()):
			return
		if not card._stood():
			card._engineer()
			return
		for im: Variant in card._unpainted():
			Illustrations.generate({"key": im["key"], "prompt": im["prompt"], "placement": im["placement"]})

	func make_tip() -> String:
		return "Have the paper engineer make every spread in layers from the script's briefs (painting, looking and refining), and paint any layer still missing. Spends the agent's and the painter's quota."

	func stop() -> void:
		PopupEngineer.stop(card._note())

	func busy() -> bool:
		return PopupEngineer.busy(card._note())

	func missing() -> bool:
		return not card._stood() or not card._unpainted().is_empty()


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
## named by what it is, pictured by its painting and said by its words, its fields where it stands, how large and how its
## folds are turned
## ([method PopupDesign.hand_fields]), each change kept in the note's design ([method PopupRows._set_layer]).
class Pieces extends PropSection:
	var card: PopupRows
	var _from: Variant = null   # the design the rows were last made from, as held
	var _rows: Array = []
	var _groups: Array = []     # ...and their groups, a scene each
	var _files := {}            # row key -> its painting's file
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
		if _from is Dictionary and is_same(_from, design):
			# (each painting small, as it is read or painted again: [StickerThumbs])
			for r: Variant in _rows:
				r["picture"] = _thumbs.of(String(_files.get(String(r["key"]), "")))
			return _rows
		_from = design
		_rows = []
		_files = {}
		for l: Variant in PopupDesign.layers_of(design):
			var d: Dictionary = l
			var role := String(d["role"])
			var fields := PopupDesign.hand_fields(role)
			var hand: Variant = PopupDesign.layer_of(design, int(d["scene"]), String(d["layer"])).get("hand")
			for f: Variant in fields:
				fields[f]["default"] = PopupDesign.hand_now(design, int(d["scene"]), String(d["layer"]), String(f))
			var key := "%d:%s" % [int(d["scene"]), String(d["layer"])]
			_files[key] = Illustrations.path_for(String(d["key"]))
			_rows.append({"key": key, "picture": _thumbs.of(String(_files[key])),
				"remove_off": "A spread's paper is its engineer's: the Pipeline card's ⟳ makes the spread again.",
				"name": {"back": "Scenery", "floor": "Floor"}.get(role, "Cut-out %d"
					% (int(String(d["layer"]).get_slice(" ", 1)) + 1)),
				"line": String(d["words"]).left(120), "tip": String(d["words"]), "group": "scene:%d" % int(d["scene"]),
				"fields": fields, "values": (hand as Dictionary).duplicate() if hand is Dictionary else {}, "verbs": []})
		_groups = []
		var seen := {}
		for r: Variant in _rows:
			var g := String(r["group"])
			if not seen.has(g):
				seen[g] = true
				_groups.append({"key": g, "label": "Scene %d's paper" % (int(g.get_slice(":", 1)) + 1),
					"tip": "The layers of this scene's spread: its scenery, its floor and its cut-outs. Open one to move, size and turn it by hand."})
		return _rows

	func set_field(key: String, field: String, value: Variant) -> String:
		_from = null
		return card._set_layer(int(key.get_slice(":", 0)), key.get_slice(":", 1), field, value)


func capture() -> Dictionary:
	return _desk.capture()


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


func _touch() -> void:
	if _panel != null:
		_panel.touch()


## The desk dressed again while the book plays: the rows as they stand, in the reading's live document's `format`.
func _redress_live() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.publish_live("format", _desk.capture())

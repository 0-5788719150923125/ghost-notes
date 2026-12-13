extends VBoxContainer
class_name WrittenRows

## WrittenRows - the rows on the Format card of a format whose script is written by hand as the voice reads it ([WrittenPart]).
## The note is the script, word for word: nothing writes it but its author. What these rows make is what the words only describe:
## each sketch, drawn as SVG by an agent and laid out by ghost's own TeX ([SketchStep], told the rules its part's `sketcher`
## names), so the pen draws it. Each picture a passage is read over is the note's Pictures card's ([PicturesCard]: never its
## sketches, [method WrittenPart.pictures_in]). A script plays without either: a sketch not drawn yet is not drawn, a picture not
## painted leaves its passage over the page.
##
## [FormatCard] builds it from the part's `card` ([constant FormatPart.PARTS]). It hands the reading what is read
## ([WrittenRows.Walk]: the script as the voice says it, the pen's rests in it, no title announced) and how it goes out
## ([WrittenRows.Publish]: the document a render writes from, in the block the part reads, its `rows`). What it keeps is part of
## the Format card's one block.
##
## The hand is the note's: how each word wavers (and so where the lines break and the rests the voice takes) is always the note's
## own ([method hand_seed]), so the same script is written the same way on any top; the hand is one of [Handwriting]'s, the Format
## card's Handwriting ([method hand]). Where it is written on a dressed top ([TopPart]), which one, what is on it and the words on
## it are [TopRows]', 0 the note's own: changed while the script plays, it is dressed again at once ([method _redress_live]); the
## hand waits for the next Play, since it changes how every word is written.
##
## Test: tests/legacy/bespoke/letter_rows_check.gd, tests/world/top_rows_check.gd (written at a kitchen counter).

signal noted(text: String)

## Its format, by key in [member Format.REGISTRY].
var key := ""
var _panel: ReadingPanel = null
## The sketches made ([SketchStep]): who draws them, their rows on the Pipeline card; null where its part names nobody to.
var _step: SketchStep = null
var _top: TopRows = null         # the top it is written on and what is on that; null where it is written on none
var _block := ""                 # the document's block its part reads


static func for_note(ctx: Dictionary) -> WrittenRows:
	var card := WrittenRows.new()
	card.key = String(ctx["format"])
	card._block = String(Format.part_settings(card.key, "written").get("rows", WrittenPart.FIELDS["rows"]["default"]))
	card._panel = ctx.get("workspace") as ReadingPanel
	var doc: DocSource = card._panel.doc_source() if card._panel != null else null
	if card._panel != null:
		card._panel.walk = Walk.new(card)
		card._panel.publish = Publish.new(card)
	if Format.names_part(card.key, "top"):
		card._top = TopRows.on_card(ctx, card.hand_seed)
		card._top.redress.connect(card._redress_live)
	card._build(doc.doc_path() if doc != null else "")
	# a note saved elsewhere has its sketches carried there ([method Sketches.carry]): read them there
	if doc != null and card._step != null:
		doc.moved.connect(func(_from: String, to: String) -> void: card._step.sketches.dir = Sketches.folder_of(to))
	return card


# --- the block ---------------------------------------------------------------------------------

func capture() -> Dictionary:
	var out := _step.capture() if _step != null else {}
	if _top != null:
		out.merge(_top.capture(), true)
	return out


func apply(cfg: Dictionary) -> void:
	if _step != null:
		_step.apply(cfg)
	if _top != null:
		_top.apply(cfg)


# --- what it hands the reading -------------------------------------------------------------------

## What is read: the script as the voice says it, the pen's rests in it ([method WrittenScript.speakable]: a turn of the page, a
## strike, a tap, a drawing the pen owes after its paragraph, a line written and never said), sized from what the rows made
## exactly as [WrittenPart] writes and lays it out, so the voice and the pen keep time. No title is announced: what is
## written does not begin with its own name; it is on the title screen while the intro holds.
class Walk extends TextWalk:
	var card: WrittenRows

	func _init(c: WrittenRows) -> void:
		card = c

	func spoken(text: String, _title: String) -> Dictionary:
		var d := card.document()
		var records := WorkInk.records_of(d.get("ink", {}))
		var fonts: Dictionary = (d["ink"] as Dictionary).get("fonts", {}) if d.get("ink") is Dictionary else {}
		return {"body": memo([text, d], func() -> String: return WrittenScript.speakable(text, int(d["seed"]), d["svgs"],
			WorkInk.lengths_of(records, int(d["seed"]), fonts), records, String(d["hand"]), WrittenPart.how_of(card.key))),
				"title": ""}


## How it goes out: the document a render writes the script from carries what these rows made.
class Publish extends ReadingPublish:
	var card: WrittenRows

	func _init(c: WrittenRows) -> void:
		card = c

	func book(d: Dictionary, _body: String) -> Dictionary:
		d[card._block] = card.document()
		return d


## The hand's seed, how each word wavers and where the lines break: the note's own file's (a draft with no file, the first),
## whatever the top's number.
func hand_seed() -> int:
	var doc := _panel.doc_source() if _panel != null else null
	var path := doc.doc_path() if doc != null else ""
	return 1 if path.is_empty() else 1 + absi(hash(path)) % 99999


## The hand it is written in: the Format card's Handwriting ([member Director.hand]); Random is drawn from
## the note's own number ([method hand_seed]).
func hand() -> String:
	var h := String(Director.hand)
	if h == "random":
		var keys: Array = Handwriting.HANDS.keys()
		keys.sort()
		return String(keys[hand_seed() % keys.size()])
	return Handwriting.of(h)


## Its part's block of the document: the hand's seed (`seed`), the hand, each sketch's laid-out drawing, the ink, each picture's
## file, and what its top is dressed with ([method TopRows.picks]); what [WrittenPart] and [WrittenRows.Walk] read, so the voice's
## rests and the pen are sized alike.
func document() -> Dictionary:
	var body := _body()
	var ink := _step.sketches.ink() if _step != null else {}
	var svgs := _step.laid_out(body, WorkInk.records_of(ink)) if _step != null else {}
	var pictures := {}
	for im: Variant in WrittenPart.pictures_in(body):
		var path := Illustrations.path_for(String((im as Dictionary)["key"]))
		if not path.is_empty():
			pictures[String(im["key"])] = ProjectSettings.globalize_path(path)
	var out := {"seed": hand_seed(), "hand": hand(), "svgs": svgs, "ink": ink, "pictures": pictures}
	if _top != null:
		out.merge(_top.picks(), true)
	return out


## The top dressed again while the script plays: its number, what is on it, its light and the words on it, handed to the
## reading's live document ([WrittenPart] dresses it again when they change).
func _redress_live() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.publish_live(_block, _top.picks(), true)


func _body() -> String:
	var doc := _panel.doc_source() if _panel != null else null
	if _panel != null and _panel.source_box() != null:
		return _panel.source_box().text
	return doc.held_body() if doc != null else ""


## What it hands the note's Pipeline card: its sketches' step.
func pipeline() -> PipelineSection:
	return _step.pipeline() if _step != null else null


func _say(text: String) -> void:
	if _panel != null:
		_panel.status(text)
	noted.emit(text)


# --- the rows -----------------------------------------------------------------------------------

func _build(note: String) -> void:
	add_theme_constant_override("separation", 8)
	var told := String(Format.part_settings(key, "written").get("sketcher", ""))
	if told.is_empty():
		return
	_step = SketchStep.make(note, told, Registry.label(Format.REGISTRY, key),
		func(body: String) -> Array: return WrittenScript.sketches(body),
		func(body: String, svgs: Dictionary) -> Array: return WrittenScript.items(body, svgs), _body)
	_step.noted.connect(_say)
	add_child(_step)

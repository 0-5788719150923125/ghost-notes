extends VBoxContainer
class_name LetterRows

## LetterRows - the Letter's own rows on the Format card: the note read as a letter, written by hand at a desk while the voice
## reads it (next/letter.md, [LetterPart]). The Letter is one of the Format card's formats ([FormatCard]).
##
## The note is the letter, word for word: nothing writes it but its author. What these rows make is what the words only describe:
## each sketch, drawn as SVG by an agent and laid out by ghost's own TeX ([SketchStep], told the rules `letter/sketcher`), so the
## pen draws it. Each picture a passage is read over is the note's Pictures card's ([PicturesCard]: the letter's pictures, never
## its sketches, [method LetterPart.pictures_in]). A letter plays without either: a sketch not drawn yet is not drawn, a picture
## not painted leaves its passage over the desk.
##
## Rows on the reading's Format card: built by [FormatCard] from the `letter` row's `card` while the Letter is the format, they
## hand the reading what is read ([LetterRows.Walk]: the letter as the voice says it, the pen's rests in it, no title announced)
## and how it goes out ([LetterRows.Publish]: the document a render draws the letter from). What they keep is part of the Format
## card's one block.
##
## The desk and the hand are the note's: the desk's seed is the note's own file's unless the rows are given one ([method
## DeskRows.desk_seed]); how each word wavers (and so where the lines break and the rests the voice takes) is always the note's
## own ([method hand_seed]), so the same letter is written the same way at any desk; the hand is one of the journal's
## ([Handwriting], the Notebook's): the Format card's Handwriting ([method hand]).
##
## Which desk, its light, what is on it and the index cards' words are the desk's rows ([DeskRows], the Desk format's too), 0 the
## note's own desk. Changed while the letter plays, the desk is dressed again at once ([method _redress_live]); the hand waits for
## the next Play, since it changes how every word is written.
##
## Test: tests/row/letter_rows_check.gd.

## Its format's key in [member Format.REGISTRY].
const KEY := "letter"
## What its sketches' drawer is told (rules/).
const SKETCHER := "letter/sketcher"

signal noted(text: String)

var _panel: ReadingPanel = null
## The sketches made ([SketchStep]): who draws them, their rows on the Pipeline card.
var _step: SketchStep = null
var _desk: DeskRows              # which desk, its light, what is on it, the index cards' words
var _parts_rows: PartRows = null # the Format card's generic rows the desk's are kept on ([PartRows])


static func for_note(ctx: Dictionary) -> LetterRows:
	var card := LetterRows.new()
	card._panel = ctx.get("workspace") as ReadingPanel
	var doc: DocSource = card._panel.doc_source() if card._panel != null else null
	if card._panel != null:
		card._panel.walk = Walk.new(card)
		card._panel.publish = Publish.new(card)
	card._parts_rows = ctx.get("parts_rows") as PartRows
	card._build(doc.doc_path() if doc != null else "")
	# a note saved elsewhere has its sketches carried there ([method Sketches.carry]): read them there
	if doc != null:
		doc.moved.connect(func(_from: String, to: String) -> void: card._step.sketches.dir = Sketches.folder_of(to))
	# what is on its desk, on the Props card ([DeskProps])
	if card._panel != null:
		card._panel.prop_sections.append(card._desk.props())
	return card


# --- the block ---------------------------------------------------------------------------------

func capture() -> Dictionary:
	var out := _step.capture()
	out.merge(_desk.capture(), true)
	return out


func apply(cfg: Dictionary) -> void:
	_step.apply(cfg)
	_desk.apply(cfg)


# --- what it hands the reading -------------------------------------------------------------------

## What is read: the letter as the voice says it, the pen's rests in it ([method LetterScript.speakable]: a turn of the page, a
## strike, a tap, a drawing the pen owes after its paragraph, a line written and never said), sized from what the rows made
## exactly as [LetterPart] writes and lays it out, so the voice and the pen keep time. No title is announced: a letter does not
## begin with its own name; it is on the title screen, over the desk, while the intro holds.
class Walk extends TextWalk:
	var card: LetterRows

	func _init(c: LetterRows) -> void:
		card = c

	func spoken(text: String, _title: String) -> Dictionary:
		var d := card.document()
		var records := LetterScript.records_of(d.get("ink", {}))
		var fonts: Dictionary = (d["ink"] as Dictionary).get("fonts", {}) if d.get("ink") is Dictionary else {}
		return {"body": LetterScript.speakable(text, int(d["seed"]), d["svgs"],
			LetterScript.lengths_of(records, int(d["seed"]), fonts), records, String(d["hand"])), "title": ""}


## How it goes out: the document a render draws the letter from carries what these rows made.
class Publish extends ReadingPublish:
	var card: LetterRows

	func _init(c: LetterRows) -> void:
		card = c

	func book(d: Dictionary, _body: String) -> Dictionary:
		d["letter"] = card.document()
		return d


## The hand's seed, how each word wavers and where the lines break: the note's own file's (a draft with no file, the first),
## whatever the desk's number.
func hand_seed() -> int:
	var doc := _panel.doc_source() if _panel != null else null
	var path := doc.doc_path() if doc != null else ""
	return 1 if path.is_empty() else 1 + absi(hash(path)) % 99999


## The hand it is written in: the Format card's Handwriting ([member Director.hand], the Notebook's hands); Random is drawn from
## the note's own number ([method hand_seed]).
func hand() -> String:
	var h := String(Director.hand)
	if h == "random":
		var keys: Array = Handwriting.HANDS.keys()
		keys.sort()
		return String(keys[hand_seed() % keys.size()])
	return Handwriting.of(h)


## The document's `letter`: the hand's seed (`seed`) and the desk's (`desk`), the hand, each sketch's laid-out drawing, the ink,
## each picture's file, and what is on the desk, its light and the index cards' words; what [LetterPart] and [LetterRows.Walk]
## read, so the voice's rests and the pen are sized alike.
func document() -> Dictionary:
	var body := _body()
	var ink := _step.sketches.ink()
	var svgs := _step.laid_out(body, LetterScript.records_of(ink))
	var pictures := {}
	for im: Variant in LetterPart.pictures_in(body):
		var path := Illustrations.path_for(String((im as Dictionary)["key"]))
		if not path.is_empty():
			pictures[String(im["key"])] = ProjectSettings.globalize_path(path)
	var out := {"seed": hand_seed(), "hand": hand(), "svgs": svgs, "ink": ink, "pictures": pictures}
	out.merge(_desk.picks(), true)
	return out


## The desk dressed again while the letter plays: its number, what is on it, its light and the cards' words, handed to the
## reading's live document ([LetterPart] dresses the desk again when they change).
func _redress_live() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.publish_live("letter", _desk.picks(), true)


func _body() -> String:
	var doc := _panel.doc_source() if _panel != null else null
	if _panel != null and _panel.source_box() != null:
		return _panel.source_box().text
	return doc.pull() if doc != null else ""


## What it hands the note's Pipeline card: its sketches' step.
func pipeline() -> PipelineSection:
	return _step.pipeline()


func _say(text: String) -> void:
	if _panel != null:
		_panel.status(text)
	noted.emit(text)


# --- the rows -----------------------------------------------------------------------------------

func _build(note: String) -> void:
	add_theme_constant_override("separation", 8)
	# (which desk and its cards' words are the Format card's generic rows, [DeskLookPart]; what is on it the Props card's)
	_desk = DeskRows.new(hand_seed, "", _parts_rows)
	_desk.seen_root = TableEpisode.root
	_desk.told = DeskLook.told_for(KEY)
	# its light sets the candles the Props card lists, as it sets the desk's
	_desk.environment = func() -> Variant: return _panel.block_now("environment") if _panel != null and is_instance_valid(_panel) else {}
	# each thing's turn, place and size its own, in the note's store
	_desk.things = _panel.things if _panel != null else null
	# the desk's own light set out as the Environment's entries, the light its number draws
	if _panel != null:
		_panel.own_lights = func(block: Variant) -> Dictionary: return _desk.lights_of(block)
	_desk.changed.connect(_touch)
	_desk.redress.connect(_redress_live)
	_step = SketchStep.make(note, SKETCHER, Registry.label(Format.REGISTRY, KEY),
		func(body: String) -> Array: return LetterScript.sketches(body),
		func(body: String, svgs: Dictionary) -> Array: return LetterScript.items(body, svgs), _body)
	_step.changed.connect(_touch)
	_step.noted.connect(_say)
	add_child(_step)


func _touch() -> void:
	if _panel != null:
		_panel.touch()

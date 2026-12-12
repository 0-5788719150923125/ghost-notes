extends TextWalk
class_name FormatWalk

## FormatWalk - a note read in a format whose parts rest the voice for their own work: the note's words as any note's
## ([TextWalk]), with the rests the first of the format's parts to answer `voiced(key, body, doc)` writes in them ([method
## Format.answer]: the notebook's pen, [BookHandPart], the pop-up book's scenes), and its title only where none answers
## `reads_title` false. It is handed the format's key and the session it is read in (`() -> {seed,
## hand}`: the seed the session's draws come from and the author's hand), never reading either from the show; the parts are handed
## that, the note's words (`source`) and its title. Kept for the words and session it was worked out for: a reading asks again and
## again before it plays. A part's row may name this script as its `card` ([constant FormatPart.PARTS]): [method for_note] hands
## it to the reading.

## The format's key in [member Format.REGISTRY].
var key := ""
## The session it is read in: `() -> {seed, hand}`.
var session := Callable()

var _kept_for: Array = []
var _kept := {}


func _init(format_key: String, read_in: Callable) -> void:
	key = format_key
	session = read_in


## The rows a part whose walk this is brings the Format card: none drawn; the reading ([param ctx]'s `workspace`) handed a walk of
## the format, read in the session the reading's will be drawn from ([method ReadingPanel.session_seed]), the hand the Handwriting
## row chose ([member ShowFeed.hand]) and what the note sets of the format's parts (`parts`, [member
## ReadingPanel.document_parts]), so the rests are sized on what the pen writes.
static func for_note(ctx: Dictionary) -> Control:
	var panel := ctx.get("workspace") as ReadingPanel
	if panel != null:
		panel.walk = FormatWalk.new(String(ctx.get("format", "")), func() -> Dictionary:
			return {"seed": panel.session_seed(), "hand": ShowFeed.playing().hand, "parts": _parts_of(panel)} \
				if is_instance_valid(panel) and ShowFeed.playing() != null else {})
	return Control.new()


## What the note sets of its format's parts, as the Format card hands it to the document (`parts`; {} before it does).
static func _parts_of(panel: ReadingPanel) -> Dictionary:
	var got: Variant = panel.document_parts.get("parts")
	var d: Variant = (got as Callable).call() if got is Callable else {}
	return (d as Dictionary).get("parts", {}) if d is Dictionary and (d as Dictionary).get("parts") is Dictionary else {}


func spoken(text: String, title: String) -> Dictionary:
	var read := super(text, title)
	var doc: Dictionary = (session.call() as Dictionary).duplicate() if session.is_valid() else {}
	doc["source"] = text
	doc["title"] = title
	var of := [text, title, doc, Illustrations.revision]
	if of != _kept_for:
		var said: Variant = Format.answer(key, "voiced", [String(read["body"]), doc])
		_kept_for = of
		_kept = {"body": String(said) if said is String else String(read["body"]),
			"title": "" if Format.answer(key, "reads_title") == false else read["title"]}
	return _kept.duplicate()

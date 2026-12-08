extends TextWalk
class_name FormatWalk

## FormatWalk - a note read in a format whose parts rest the voice for their own work: the note's words as any note's
## ([TextWalk]), with the rests the first of the format's parts to answer `voiced(key, body, doc)` writes in them ([method
## Format.answer]: the notebook's pen, [BookHandPart], the pop-up book's scenes), and its title only where none answers
## `reads_title` false. It is handed the format's key and the session it is read in (`() -> {seed,
## hand}`: the seed the session's draws come from and the author's hand), never reading either from the show; the parts are handed
## that, the note's words (`source`) and its title. Kept for the words and session it was worked out for: a reading asks again and
## again before it plays. Handed to the reading by its format's rows ([BookHandRows]).

## The format's key in [member Format.REGISTRY].
var key := ""
## The session it is read in: `() -> {seed, hand}`.
var session := Callable()

var _kept_for: Array = []
var _kept := {}


func _init(format_key: String, read_in: Callable) -> void:
	key = format_key
	session = read_in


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

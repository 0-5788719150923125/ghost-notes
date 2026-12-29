extends PrintBake
class_name PaperBake

## PaperBake - a paper made ([PrintBake]): the Word file it is handed in as ([PaperWord]) and its pages as a PDF ([PaperTex]),
## each from the same words and the same style.
##
## Test: tests/book/paper_card_check.gd.

const ROWS := {
	"word": {"label": "Word file", "local": true, "again": true, "rules": "paper",
		"blurb": "The paper as a Word document, for whoever asks for one: every kind of paragraph a style of its own."},
	"pages": {"label": "PDF", "local": true, "again": true, "rules": "paper",
		"blurb": "The paper's pages as they print, its type inside the file: what tells how many pages it comes to."},
}

## The paper as last looked up, null before, and how long it is ([method Paper.counts]).
var paper: Paper = null
var counts := {}


func _reader(at: String, over: Dictionary) -> Callable:
	return _looked.bind(at, over)


static func _looked(at: String, over: Dictionary) -> Dictionary:
	var p := Paper.read(at, over)
	return {"paper": p, "counts": p.counts()}


func _took(got: Dictionary) -> void:
	paper = got["paper"]
	counts = got["counts"]


func ready() -> bool:
	return paper != null


func steps() -> PackedStringArray:
	return PackedStringArray(["word", "pages"])


func _stamp(_step: String) -> String:
	return paper.stamp()


func _begin(step: String) -> String:
	if step == "pages":
		return _begin_tex(step, PaperTex.files.bind(paper))
	_make_word(step)
	return ""


func _named_pages(_step: String) -> String:
	return Manuscript.slug(paper.title) + ".pdf"


func _make_word(step: String) -> void:
	var _me := self
	_doing[step] = "writing the Word file"
	var stamp := String(_stamps.get(step, ""))
	var name := Manuscript.slug(paper.title) + ".docx"
	var words := int(counts.get("words", 0))
	var why := String(await Workers.away(_word_to.bind(paper, folder.path_join(name)), "word file written",
		"the Word file could not be written"))
	_ended(step, why, {"stamp": stamp, "file": name, "said": "%d word%s" % [words, "" if words == 1 else "s"]})


static func _word_to(p: Paper, path: String) -> String:
	return PaperWord.write(path, PaperWord.files(p, Time.get_datetime_string_from_system(true) + "Z"))

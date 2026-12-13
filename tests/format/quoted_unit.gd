extends "res://tests/unit_ok_case.gd"

## quoted_unit - what a voice reads off a written text while it says much else ([Quoted]), on a notice and what is said of it:
##
## - a sentence read off it is found whole, its short first words too, though much is said before and after it (the control: the
##   same words in a longer sentence there are followed, and read off nothing);
## - a stray word of it said in passing is not found;
## - a mark with no letters is read past, and reading goes on over a sentence's end only onto two words said;
## - what is said to something else (typed into a box) is never looked for, and breaks a run;
## - a word as written ends a sentence through its closing quotes and brackets.
##
##     a unit of tests/format/format_units_check.gd (`-- --only=quoted_unit`)

const NOTICE := "The pool is closed until Monday. | A child's red shoe was found by the deep end - ask at the desk. | Swimmers must shower first."


func _init() -> void:
	_ok(Quoted.ends_sentence("done.\")") and Quoted.ends_sentence("what?*") and not Quoted.ends_sentence("done")
		and not Quoted.ends_sentence(")"),
		"a word ends a sentence through its closing marks")
	var text := _text(NOTICE)
	var said := "so it says a child's red shoe was found by the deep end ask at the desk and nobody has"
	var got := _read(text, said)
	_ok(_words(text, got) == "a childs red shoe was found by the deep end ask at the desk",
		"a sentence is found whole, over a dash in it (%s)" % _words(text, got))
	_ok(got.hits[0].said > got.hits[0].since and said.split(" ")[got.hits[0].since] == "a",
		"its run starts at the short word before the first found")
	got = _read(text, "look a shoe was found by the deep end of the lake")
	_ok(got.hits.size() >= 5 and got.whole.is_empty(),
		"the control: part of a longer sentence is followed, and read off nothing (%d)" % got.hits.size())
	got = _read(text, "until then nobody swims in the deep water")
	_ok(got.hits.is_empty(), "a stray word is not found (%d)" % got.hits.size())
	got = _read(text, "the sign says closed until monday. a woman came".replace(".", ""))
	_ok(got.hits.size() == 3, "reading goes on over a sentence's end only onto two words said (%d)" % got.hits.size())
	got = _read(text, "closed until monday a childs shoe")
	_ok(got.hits.size() == 5, "...as here (%d)" % got.hits.size())
	var words := said.split(" ")
	var put: Array[Vector2i] = [Vector2i(5, 8)]
	got = Quoted.new().read(text, _norms(words), 0, words.size(), put)
	_ok(got.hits.all(func(h: Quoted.Hit) -> bool: return h.said < 5 or h.said >= 8) and got.whole.is_empty(), "what is said to something else is never looked for, and breaks a run")
	print("quoted_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _norms(words: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for w in words:
		out.append(WordMatch.norm(w))
	return out


## A text written as paragraphs parted by bars.
static func _text(of: String) -> Quoted.Text:
	var written: Array = []
	for para in of.split(" | "):
		var first := true
		for w in para.split(" "):
			written.append({"text": w, "norm": WordMatch.norm(w), "page": 0, "lead": first})
			first = false
	return Quoted.Text.of(written, PackedInt32Array(range(written.size())))


static func _read(text: Quoted.Text, said: String) -> Quoted.Found:
	var words := _norms(said.split(" "))
	return Quoted.new().read(text, words, 0, words.size())


static func _words(text: Quoted.Text, got: Quoted.Found) -> String:
	var out := PackedStringArray()
	for v in got.whole:
		out.append(text.norms[v.x])
	return " ".join(out)

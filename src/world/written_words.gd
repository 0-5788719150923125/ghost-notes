extends RefCounted
class_name WrittenWords

## WrittenWords - a paragraph that is written by hand and read aloud at once, read for both: the words the hand writes ([method
## written]: marks out, emphasis an underline, each with the spoken word it is), the words the voice says ([method said], [method
## voiced]), and where the writer stops inside it ([method marked]: words struck and the ones written beside them, a change of
## ink, words written and never said). Pure. [WrittenScript] walks a whole text of them.
##
## Inside a paragraph: `<!-- struck: words -->` written, said and crossed out; `<!-- color: red -->` the ink from there on;
## `<!-- unspoken: words -->` written and never said. A paragraph whole in single asterisks is thought: said, never written.
## Test: tests/world/written_script_unit.gd.

## Words written and struck inside a line, the words after the mark written beside them: group 1 the struck words.
const STRUCK := "<!--\\s*struck\\s*:\\s*([^>]*?)\\s*-->"
## The pen's ink from here on: group 1 its name ([method ink_of]).
const COLOR := "<!--\\s*color\\s*:\\s*([^>]*?)\\s*-->"
## Words written and never said inside a line: group 1 its words - kept in the line between UNSAID_OPEN and UNSAID_CLOSE,
## characters no script holds, written ([method written]: none of them said) and taken out of everything the voice is given.
const UNSAID := "<!--\\s*unspoken\\s*:\\s*([^>]*?)\\s*-->"
const UNSAID_OPEN := "\ue002"
const UNSAID_CLOSE := "\ue003"
## A passage the writer thinks and does not write: a paragraph in single asterisks, whole.
const THOUGHT := "^\\*(?!\\*)([^*]*[^*\\s])\\*$"
## Any mark the voice pauses at: a stop, a comma, a semicolon, a colon, a dash.
const PAUSE_END := "[.?!…,;:—–][\"'’”)\\]]*$"
## Where a rest goes inside a paragraph while its voice text is made: a character no script holds, put back as the rest once the
## voice's own marks are taken out round it ([method with_rests]).
const HOLD_AT := "\ue000"
## Where an ink changes inside a word: a character no script holds, splitting the word there into two pieces written with
## no space between ([method written]'s `glued`), never said.
const GLUE := "\ue001"


static func _rx(pattern: String) -> RegEx:
	return Manuscript._rx(pattern)


## Is paragraph [param text] a thought - in italics, whole, the marks in it aside?
static func is_thought(text: String) -> bool:
	return _rx(THOUGHT).search(Manuscript.unspoken(text).strip_edges()) != null


## A paragraph's spoken words, normalized - what the voice says of it ([method ScriptWalk.words_of]), its voiced words.
static func said(text: String) -> PackedStringArray:
	return ScriptWalk.words_of(voiced(text))


## [param text] as the voice is given it: words written and never said ([constant UNSAID]) out, and the splits of words
## an ink changes in ([constant GLUE]).
static func voiced(text: String) -> String:
	if not text.contains(UNSAID_OPEN) and not text.contains(GLUE):
		return text
	# with the space before them, so a stop after them is the last word's ("morning.", never "morning .") and the
	# sentence's own marks they end on kept: `<!-- unspoken: mourning. -->` still ends the sentence it is in
	return _rx("\\s*" + UNSAID_OPEN + "[^" + UNSAID_CLOSE + "]*?([.,;:!?…]*)" + UNSAID_CLOSE).sub(text, "$1", true) \
		.replace(GLUE, "")


## The words the hand writes of paragraph [param text]: `[{text, emph, spoken, at}]` - each word as the hand writes it (marks out,
## emphasis's asterisks off and the word underlined instead), the index among the paragraph's spoken words it is, -1 for
## one the voice does not say (a dash alone), and where it begins in [param text], for a rest to be put before it.
static func written(text: String) -> Array:
	var out: Array = []
	var comment := _rx(Manuscript.COMMENT)
	var spans: Array = []
	for m in comment.search_all(text):
		spans.append(Vector2i(m.get_start(), m.get_end()))
	var spoken := 0
	var emph := false
	var unsaid := false              # inside words written and never said ([constant UNSAID])
	var tok := _rx("[^\\s\\x{E001}]+")
	for m in tok.search_all(text):
		var at := m.get_start()
		var glued := at > 0 and text[at - 1] == GLUE
		var piece := m.get_string()
		var quiet := unsaid or piece.contains(UNSAID_OPEN)
		if piece.contains(UNSAID_OPEN):
			unsaid = true
		if piece.contains(UNSAID_CLOSE):
			unsaid = false
		var inside := false
		for s: Variant in spans:
			if at >= (s as Vector2i).x and at < (s as Vector2i).y:
				inside = true
		if inside:
			continue
		var raw := comment.sub(piece, "", true).replace(UNSAID_OPEN, "").replace(UNSAID_CLOSE, "")
		if raw.is_empty():
			continue
		var opens := raw.begins_with("*") or raw.begins_with("_")
		var bare := raw.replace("*", "").replace("_", "")
		bare = _rx("\\[([A-Za-z])\\]").sub(bare, "$1", true)
		bare = _rx("\\$\\{[A-Z_]+:([^}]*)\\}").sub(bare, "$1", true)
		if bare.is_empty():
			continue
		if opens:
			emph = true
		var on := emph
		if raw.ends_with("*") or raw.ends_with("_") or raw.rstrip(".,;:!?)'\"").ends_with("*"):
			emph = false
		var n := WordMatch.norm(bare)
		var voiced_too := not n.is_empty() and not quiet
		out.append({"text": bare, "emph": on, "spoken": spoken if voiced_too else -1, "at": at, "glued": glued})
		if voiced_too:
			spoken += 1
	return out


## The sentences of paragraph [param text] after its first: their first spoken words (the indices among the paragraph's
## spoken words) - where the voice may wait for the pen ([PenWaits]).
static func beats(text: String) -> Dictionary:
	var out := {}
	var ended := false
	for w: Variant in written(text):
		var k := int((w as Dictionary)["spoken"])
		if k < 0:
			continue
		if ended:
			out[k] = true
		ended = _rx(Manuscript.SENTENCE_END).search(String(w["text"])) != null
	return out


## The words of paragraph [param text] after a mark the voice may pause at ([constant PAUSE_END]): their spoken indices -
## where a page turned is waited for ([PenWaits]).
static func paused(text: String) -> Dictionary:
	var out := {}
	var after := false
	for w: Variant in written(text):
		var k := int((w as Dictionary)["spoken"])
		if k < 0:
			after = after or _rx(PAUSE_END).search(String(w["text"])) != null
			continue
		if after:
			out[k] = true
		after = _rx(PAUSE_END).search(String(w["text"])) != null
	return out


## [param text] (a paragraph) with a rest's mark before each of its spoken words [param rests] (their
## indices among its words, the keys), where a sentence begins or a turned line does.
static func _hold_before(text: String, rests: Dictionary) -> String:
	var cuts: Array = []
	for w: Variant in written(text):
		if rests.has(int((w as Dictionary)["spoken"])):
			cuts.append(int(w["at"]))
	cuts.reverse()
	var out := text
	for c: Variant in cuts:
		out = out.substr(0, int(c)) + HOLD_AT + " " + out.substr(int(c))
	return out


## A color mark's ink as it is kept: "" the pen's own ("default", or nothing), else its name lower-cased
## ([HandLayout.ink_color] reads it).
static func ink_of(arg: String) -> String:
	var k := arg.strip_edges().to_lower()
	return "" if k in ["", "default"] else k


## The pens [param body] writes with, scanned before anything is written: the pen's own first, then each ink its color
## marks name, in the order they first do - every one lying by the page from the start.
static func pens_of(body: String) -> PackedStringArray:
	var out := PackedStringArray([""])
	for m in _rx(COLOR).search_all(Manuscript.strip_frontmatter(body)):
		var k := ink_of(m.get_string(1))
		if not out.has(k):
			out.append(k)
	return out


## The ink in force after [param text], begun in [param ink]: its last color mark's, else [param ink].
static func ink_after(text: String, ink: String) -> String:
	for m in _rx(COLOR).search_all(text):
		ink = ink_of(m.get_string(1))
	return ink


## [param text] (a written paragraph) begun in [param ink], with each `<!-- struck: words -->` made its words and each
## color mark read: `{text, cuts, first, last}` - a cut `{at, struck, ink}` where the writer stops (the written word after
## it, [method written]'s count; how many words before it were struck; the ink after it), `first` the ink of its first
## word, `last` the ink it ends in. A color mark straight after a struck run is that run's cut: the writer strikes with
## the pen in hand, then changes it. One before any word is the paragraph's own; one after the last is left for whatever
## is written next.
static func marked(text: String, ink: String) -> Dictionary:
	var out := ""
	var at := 0
	var cuts: Array = []
	var first := ink
	var cur := ink
	for m in _rx(STRUCK + "|" + COLOR + "|" + UNSAID).search_all(text):
		out += text.substr(at, m.get_start() - at)
		at = m.get_end()
		var before := written(out).size()
		if m.get_start(3) >= 0:
			var unsaid := m.get_string(3).strip_edges()
			if not unsaid.is_empty():
				out += UNSAID_OPEN + unsaid + UNSAID_CLOSE
			continue
		if m.get_start(1) >= 0:
			var words := m.get_string(1).strip_edges()
			if words.is_empty():
				continue
			out += words
			var after := written(out).size()
			if after > before:
				cuts.append({"at": after, "struck": after - before, "ink": cur})
			continue
		cur = ink_of(m.get_string(2))
		# inside a word: the word split there, its pieces written with no space between
		if not out.is_empty() and not out[out.length() - 1] in [" ", "\t", "\n"] and at < text.length() \
				and not text[at] in [" ", "\t", "\n"]:
			out += GLUE
		if before == 0:
			first = cur
		elif not cuts.is_empty() and int((cuts.back() as Dictionary)["at"]) == before:
			cuts.back()["ink"] = cur
		else:
			cuts.append({"at": before, "struck": 0, "ink": cur})
	out += text.substr(at)
	var n := written(out).size()
	while not cuts.is_empty() and int((cuts.back() as Dictionary)["at"]) >= n and int(cuts.back()["struck"]) == 0:
		cuts.pop_back()
	return {"text": out, "cuts": cuts, "first": first, "last": cur}


## [param text] (a paragraph) as the voice reads it, its own marks kept and a rest of [param rests]' seconds before each spoken
## word named (their indices among its words, the keys).
static func with_rests(text: String, rests: Dictionary) -> String:
	var out := Manuscript.voice_marks(_hold_before(text, rests) if not rests.is_empty() else text)
	var keys := rests.keys()
	keys.sort()
	for k: int in keys:
		var cut := out.find(HOLD_AT)
		if cut < 0:
			break
		out = out.substr(0, cut) + rest_mark(float(rests[k])) + out.substr(cut + HOLD_AT.length())
	return out


## A rest of [param seconds] as the voice is told it.
static func rest_mark(seconds: float) -> String:
	return "<!-- action-hold: %s -->" % String.num(seconds, 2)

extends RefCounted
class_name PassageMarks

## PassageMarks - what a script says of the book it reads from, written as marks among its words ([PassagesPart]; the text read
## from is a [VerseText]):
##
##   <!-- open: Mark 11 -->                the book is opened there: the page that reference begins on lies open
##   <!-- read: Mark 11:12-14 --> ... <!-- /read -->   the words between are read off the page, word for word: a run of that
##                                          reference's own words, in order, nothing added and nothing left out of the run
##   <!-- turn: forward -->                the leaf turned by hand, on to the next two pages (`back`: to the two before);
##                                          it lies there until the next turn, reading or opening
##   <!-- mark: fig tree -->               those words, where they were last read, underlined: they stay underlined
##   <!-- loved: John 3:16 -->             a passage highlighted from here on, wherever the book lies open to it
##
## [method read] reads a script: every word it says, which of them are the page's own (the verse and the word of it each is),
## where each mark falls among the words said, and what is wrong with it ([member Read.faults], a line each: a reference the
## text has not, words read that are not the passage's - with the passage's own, so they can be copied). Pure.
##
## Test: tests/format/passage_marks_unit.gd.

## A pattern finding any of the marks in a comment (what cleans a written passage keeps a comment it finds).
const EITHER := "<!--\\s*/?\\s*(?:open|read|turn|mark|loved)\\b"
## Any comment; a mark: its closing slash, its verb, what follows its colon.
const COMMENT := "<!--[\\s\\S]*?-->"
const MARK := "^<!--\\s*(/?)\\s*(open|read|turn|mark|loved)\\s*(?::\\s*([\\s\\S]*?))?\\s*-->$"
## What is wrong with a mark, in the words its writer reads (rules/table/study.md).
const FAULTS := "table/study.fault_"
## The most of a passage a fault quotes back (letters).
const QUOTED_MOST := 900

## A mark as it falls in a script: what it is (`open`, `loved`, `turn`, `mark`, or `read` for each run read) and how many words
## are said before it. An `open`, a `loved` and a `read` have their verses, first and last; a `turn` its way (1 forward, -1
## back); a `mark` the verses and the words of them it underlines, first and last.
class Event:
	extends RefCounted
	var verb := ""
	var at := 0
	var from := -1
	var to := -1
	var by := 0
	var verses := Vector2i(-1, -1)
	var words := Vector2i(-1, -1)

	static func of(is_a: String, after: int) -> Event:
		var e := Event.new()
		e.verb = is_a
		e.at = after
		return e

	## ...over verses [param first] to [param last].
	func over(first: int, last: int) -> Event:
		from = first
		to = last
		return self


## A script as read.
class Read:
	extends RefCounted
	## Every word said, normalized ([method PassageMarks.norm]), in order.
	var spoken := PackedStringArray()
	## Each word said: the verse of the text it is read from (-1: the speaker's own) and its place among that verse's words.
	var verse_of := PackedInt32Array()
	var word_of := PackedInt32Array()
	## Each mark, in the order they fall.
	var events: Array[Event] = []
	## What is wrong with its marks, a line each.
	var faults := PackedStringArray()


static var _norm_rx := RegEx.create_from_string("[^\\p{L}\\p{N}]")
static var _comment_rx := RegEx.create_from_string(COMMENT)
static var _mark_rx := RegEx.create_from_string(MARK)
static var _either_rx := RegEx.create_from_string(EITHER)


## Whether [param script] carries any of the marks.
static func marked(script: String) -> bool:
	return _either_rx.search(script) != null


## [param word] as words are matched: lower case, letters and digits alone ([method BookLayout.norm]).
static func norm(word: String) -> String:
	return _norm_rx.sub(word.to_lower(), "", true)


## [param script] read against [param text], its books named by [param names] (`{code: name}`).
static func read(script: String, text: VerseText, names: Dictionary = {}) -> Read:
	var out := Read.new()
	var at := 0
	var reading := Vector2i(-1, -1)       # the verses being read from, and where the run's first word was said
	var reading_ref := ""
	var run_from := 0
	var last_read: Array[Vector2i] = []   # the last reading's words: (verse, word) each
	for m in _comment_rx.search_all(script):
		_say(out, script.substr(at, m.get_start() - at))
		at = m.get_end()
		var mark := _mark_rx.search(m.get_string())
		if mark == null:
			continue
		var closes := mark.get_string(1) == "/"
		var verb := mark.get_string(2)
		var arg := " ".join(mark.get_string(3).split("\n", false)).strip_edges()
		if reading.x >= 0:
			# (a mark inside a reading lands what was read up to it; the reading goes on after it)
			if out.spoken.size() > run_from or closes:
				last_read = _land_run(out, text, reading, reading_ref, run_from)
			run_from = out.spoken.size()
			if closes or verb == "read" or verb == "open":
				reading = Vector2i(-1, -1)
		if closes:
			continue
		match verb:
			"open", "loved", "read":
				var span := text.find(arg, names)
				if span.x < 0:
					out.faults.append(Rules.say(FAULTS + ("no_passage" if not text.is_empty() else "no_text"),
						{"mark": verb, "ref": arg}))
				elif verb == "read":
					reading = span
					reading_ref = arg
					run_from = out.spoken.size()
				else:
					out.events.append(Event.of(verb, out.spoken.size()).over(span.x, span.y))
			"turn":
				var way := arg.to_lower()
				if way != "forward" and way != "back":
					out.faults.append(Rules.say(FAULTS + "no_way", {"way": arg}))
				else:
					var turn := Event.of("turn", out.spoken.size())
					turn.by = 1 if way == "forward" else -1
					out.events.append(turn)
			"mark":
				var found := _marked(text, last_read, arg)
				if found.is_empty():
					out.faults.append(Rules.say(FAULTS + "not_read", {"words": arg}))
				else:
					var under := Event.of("mark", out.spoken.size())
					under.verses = found[0]
					under.words = found[1]
					out.events.append(under)
	_say(out, script.substr(at))
	if reading.x >= 0 and out.spoken.size() > run_from:
		_land_run(out, text, reading, reading_ref, run_from)
	out.events.sort_custom(func(a: Event, b: Event) -> bool: return a.at < b.at)
	return out


## [param words] said: each its own word of [param out], the speaker's own until a reading lands them ([method _land_run]). A
## heading's line is not said.
static func _say(out: Read, words: String) -> void:
	for line in words.split("\n", false):
		if line.strip_edges().begins_with("#"):
			continue
		for w in line.split(" ", false):
			var n := norm(w)
			if not n.is_empty():
				out.spoken.append(n)
				out.verse_of.append(-1)
				out.word_of.append(-1)


## The words said since [param run_from] landed on verses [param span] of [param text] as a run of their own words - each word
## said given its verse and place - or a fault saying they are not, with the passage's words. The words landed, (verse, word).
static func _land_run(out: Read, text: VerseText, span: Vector2i, ref: String, run_from: int) -> Array[Vector2i]:
	var own := PackedStringArray()
	var where: Array[Vector2i] = []
	for v in range(span.x, span.y + 1):
		var said := VerseText.plain(text.lines[v]).split(" ", false)
		for k in said.size():
			var n := norm(said[k])
			if not n.is_empty():
				own.append(n)
				where.append(Vector2i(v, k))
	var n_said := out.spoken.size() - run_from
	if n_said <= 0:
		out.faults.append(Rules.say(FAULTS + "nothing_read", {"ref": ref}))
		return []
	var landed: Array[Vector2i] = []
	for start in range(0, own.size() - n_said + 1):
		var fits := true
		for k in n_said:
			if own[start + k] != out.spoken[run_from + k]:
				fits = false
				break
		if fits:
			for k in n_said:
				out.verse_of[run_from + k] = where[start + k].x
				out.word_of[run_from + k] = where[start + k].y
				landed.append(where[start + k])
			out.events.append(Event.of("read", run_from).over(landed[0].x, landed[landed.size() - 1].x))
			return landed
	var quoted := text.said(span.x, span.y)
	out.faults.append(Rules.say(FAULTS + "not_its_words", {"ref": ref, "words": quoted.left(QUOTED_MOST),
		"cut": quoted.length() > QUOTED_MOST}))
	return []


## Where [param words] stand among the words last read ([param read], (verse, word) each): `[verses, words]`, a pair of the
## first and the last, [] where they are not there in a row.
static func _marked(text: VerseText, last: Array[Vector2i], words: String) -> Array:
	var want := PackedStringArray()
	for w in words.split(" ", false):
		if not norm(w).is_empty():
			want.append(norm(w))
	if want.is_empty():
		return []
	var have := PackedStringArray()
	for at in last:
		have.append(norm(VerseText.plain(text.lines[at.x]).split(" ", false)[at.y]))
	for start in range(0, have.size() - want.size() + 1):
		var fits := true
		for k in want.size():
			if have[start + k] != want[k]:
				fits = false
				break
		if fits:
			var a := last[start]
			var b := last[start + want.size() - 1]
			return [Vector2i(a.x, b.x), Vector2i(a.y, b.y)]
	return []


## The references [param words] name among the books of [param text] ([param names], `{code: name}`), in the order they stand,
## each once: a book's name or code, a chapter, and a verse or a run where one follows. A chapter and verse written with no book
## ("3:22") is of the book named last before it that has such a verse - in [param words], or in what stood before them ([param
## before]: read for its books alone) - and is given with that book's name.
static func references_in(words: String, text: VerseText, names: Dictionary = {}, before := "") -> PackedStringArray:
	var whole := (before + "\n" + words) if not before.is_empty() else words
	var from := whole.length() - words.length()
	var found := {}
	for code in text.books:
		for said: String in [String(names.get(code, "")), code]:
			if said.is_empty():
				continue
			var rx := RegEx.create_from_string("(?i)(?<![\\p{L}\\p{N}])%s\\s+\\d+(?:\\s*:\\s*\\d+)?(?:\\s*-\\s*(?:\\d+\\s*:\\s*)?\\d+)?"
				% _escaped(said))
			# (by where it ends, the longest kept: "1 John 3:16" is never also "John 3:16")
			for m in rx.search_all(whole):
				if text.find(m.get_string(), names).x >= 0 and (not found.has(m.get_end())
						or int((found[m.get_end()] as Array)[0]) > m.get_start()):
					found[m.get_end()] = [m.get_start(), m.get_string(), code]
	var named := found.keys()
	named.sort()
	var bare := RegEx.create_from_string("(?<![\\p{L}\\p{N}:.])\\d+\\s*:\\s*\\d+(?:\\s*-\\s*(?:\\d+\\s*:\\s*)?\\d+)?")
	for m in bare.search_all(whole, from):
		if found.has(m.get_end()):
			continue
		for i in range(named.size() - 1, -1, -1):
			if int(named[i]) > m.get_start():
				continue
			var code := String((found[named[i]] as Array)[2])
			var ref := "%s %s" % [String(names.get(code, code)), m.get_string()]
			if text.find(ref, names).x >= 0:
				found[m.get_end()] = [m.get_start(), ref, code]
				break
	var order := found.keys()
	order.sort()
	var out := PackedStringArray()
	for k: int in order:
		var ref := String((found[k] as Array)[1])
		if int((found[k] as Array)[0]) >= from and not out.has(ref):
			out.append(ref)
	return out


static func _escaped(word: String) -> String:
	var out := ""
	for ch in word:
		out += ("\\" + ch) if ch in ".^$*+?()[]{}|\\" else ch
	return out

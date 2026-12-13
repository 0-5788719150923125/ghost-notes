extends RefCounted
class_name Quoted

## Quoted - what a voice reads off a written text while it says much else: which of its words are said and when, and which of its
## sentences are read whole. A reader tells, comments and quotes; the text stands still. (Where the voice reads the whole text straight
## through, [WordMatch].)
##
## A word said is found where the reading goes on from the last one found; or, [member letters] long or more and the word said after it the
## next one there (a phrase, never a stray word), further on within [member window] words, its run starting back at the short words said just
## before it that stand just before it there. A run goes on past a sentence's end only onto two words said. A run of [member least] or more
## is read off the text, the sentences it has whole: a few words said in a sentence of one's own that happen to stand in a longer one are
## read off nothing.
##
## Pure: it knows neither where a word is drawn nor when it is said. Test: tests/format/quoted_unit.gd.

var letters := 5
var window := 400
var least := 3


## A written text as it is looked through: its words in reading order, normalized (empty for a mark with no letters: a dash, an arrow), and
## of each whether a sentence opens on it, closes on it, and whether it bears a stop itself.
class Text extends RefCounted:
	var norms := PackedStringArray()
	var opens := PackedByteArray()
	var closes := PackedByteArray()
	var stops := PackedByteArray()

	## The words [param at] of [param written] (`{text, norm, page, lead, brk}`: `lead` the first of its paragraph, heading, item or cell,
	## `brk` the first after a line break), their sentences as the whole page is written.
	static func of(written: Array, at: PackedInt32Array) -> Text:
		var out := Text.new()
		for wi in at:
			var w: Dictionary = written[wi]
			out.norms.append(String(w["norm"]))
			out.opens.append(1 if _opens(written, wi) else 0)
			out.closes.append(1 if _closes(written, wi) else 0)
			out.stops.append(1 if Quoted.ends_sentence(String(w["text"])) else 0)
		return out

	static func _begins(w: Dictionary) -> bool:
		return bool(w.get("lead", false)) or bool(w.get("brk", false))

	# (a mark with no letters before it or after it is read past)
	static func _opens(written: Array, wi: int) -> bool:
		var w: Dictionary = written[wi]
		if _begins(w):
			return true
		for k in range(wi - 1, -1, -1):
			var p: Dictionary = written[k]
			if int(p["page"]) != int(w["page"]) or Quoted.ends_sentence(String(p["text"])):
				return true
			if not String(p["norm"]).is_empty():
				return false
			if _begins(p):
				return true
		return true

	static func _closes(written: Array, wi: int) -> bool:
		var w: Dictionary = written[wi]
		if Quoted.ends_sentence(String(w["text"])):
			return true
		for k in range(wi + 1, written.size()):
			var n: Dictionary = written[k]
			if int(n["page"]) != int(w["page"]) or _begins(n):
				return true
			if not String(n["norm"]).is_empty():
				return false
			if Quoted.ends_sentence(String(n["text"])):
				return true
		return true


## A word found: `word` of the text at said word `said`; `since` the said word its run starts at, where this is the first found of one
## (else `said`).
class Hit extends RefCounted:
	var word := 0
	var said := 0
	var since := 0


## What was found: each word as it was, in order, and the words of the sentences read whole, each with the said word it was read by (x the
## text's, y the said).
class Found extends RefCounted:
	var hits: Array[Hit] = []
	var whole: Array[Vector2i] = []


## Whether [param text], a word as written, ends a sentence: a stop, then any closing quote, bracket or emphasis.
static func ends_sentence(text: String) -> bool:
	var bare := text.rstrip("\"')]”’*_")
	return not bare.is_empty() and bare[bare.length() - 1] in [".", "!", "?"]


## What [param said]'s words [param from] to [param to] (normalized as the text's are) read off [param text], those in one of [param
## aside] (said words from x to before y) said to something else.
func read(text: Text, said: PackedStringArray, from: int, to: int, aside: Array[Vector2i] = []) -> Found:
	var out := Found.new()
	var n := text.norms.size()
	var cursor := 0
	var used := from - 1                      # the last said word found or put aside: a run reaches back no further
	var run: Array[Vector2i] = []             # read on in a row
	for si in range(from, mini(to, said.size())):
		if aside.any(func(a: Vector2i) -> bool: return si >= a.x and si < a.y):
			_keep(text, run, out)
			run = []
			used = si
			continue
		var after := said[si + 1] if si + 1 < said.size() else ""
		var last := si + 1 >= said.size()
		while not run.is_empty() and cursor < n and text.norms[cursor].is_empty():
			cursor += 1
		var j := -1
		if not run.is_empty() and cursor < n and text.norms[cursor] == said[si] \
				and (text.stops[cursor - 1] == 0 or last or cursor + 1 >= n or text.norms[cursor + 1] == after):
			j = cursor
		elif said[si].length() >= letters and not last:
			for k in range(cursor, mini(cursor + window, n - 1)):
				if text.norms[k] == said[si] and text.norms[k + 1] == after:
					j = k
					break
		if j < 0 or j != cursor:
			_keep(text, run, out)
			run = []
		if j < 0:
			continue
		var hit := Hit.new()
		hit.word = j
		hit.said = si
		hit.since = si
		if run.is_empty():
			run = _back(text, said, j, si, cursor, used)
			if not run.is_empty():
				hit.since = run[0].y
		run.append(Vector2i(j, si))
		out.hits.append(hit)
		cursor = j + 1
		used = si
	_keep(text, run, out)
	return out


## The words said just before said word [param si] that stand just before word [param j] of the text, back to [param cursor] there and no
## further than after [param used].
static func _back(text: Text, said: PackedStringArray, j: int, si: int, cursor: int, used: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var at := si - 1
	for k in range(j - 1, cursor - 1, -1):
		if at <= used:
			break
		if text.norms[k].is_empty():
			continue
		if text.norms[k] != said[at]:
			break
		out.push_front(Vector2i(k, at))
		at -= 1
	return out


## The sentences [param run] has whole, where it is long enough to be a reading.
func _keep(text: Text, run: Array[Vector2i], out: Found) -> void:
	if run.size() < least:
		return
	var open := -1
	for k in run.size():
		if text.opens[run[k].x] == 1:
			open = k
		if open >= 0 and text.closes[run[k].x] == 1:
			out.whole.append_array(run.slice(open, k + 1))
			open = -1

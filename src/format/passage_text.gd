extends RefCounted
class_name PassageText

## PassageText - what an agent wrote to be said, made fit to say and read back: the marks it may carry kept and every other taken
## out, its speakers the show's own, its notation and its length judged, a silence left where what is done under it needs one -
## and earlier passages as a writer is shown them: as they are heard, without what every episode says, cut to a length.
##
## Pure, any thread. Tests: tests/note/script_marks_unit.gd, tests/world/cards_check.gd.

## Characters that are notation, never words: a voice is never handed them ([method notation_in]).
const NOTATION := ["$", "\\", "^", "_", "{", "}"]
## How much of what its acts take at an easy pace a passage must cover, and the least it is worth saying a silence for (seconds).
const SILENCE_FITS := 0.9
const SILENCE_LEAST := 6.0


## A writer's words as the voice gets them. It is asked for spoken words only; this is what is left to do when it adds a little
## anyway - wrapping quotes, a heading, a bracketed stage direction, a line that is nothing but an action in asterisks - and the
## em dash, which the voice reads as a pause either way and the subtitles show as a plain one.
static func clean_spoken(text: String, acts: Array = [], marks := "") -> String:
	# words said a way (`[words]{terms}`) are a delivery round them before any bracket is taken as a direction
	var t := voice_marks_only(Manuscript.delivered_as_marks(text.strip_edges()), acts, marks)
	if t.length() >= 2 and t.begins_with("\"") and t.ends_with("\""):
		t = t.substr(1, t.length() - 2)
	var keep := PackedStringArray()
	var action := Manuscript._rx("^\\s*(\\*[^*]+\\*|\\([^)]*\\)|\\[[^\\]]*\\])\\s*$")
	for line in t.split("\n"):
		var l := String(line)
		if l.strip_edges().begins_with("#") or action.search(l) != null:
			continue
		keep.append(l)
	t = "\n".join(keep)
	# (...a bracket round a direction goes; one round a single letter is the letter's name said, `[a]` - TextNorm's `letter` -
	# and one round a word's phonemes is the word said so, `[K AE T]`: [method Phonemes.spells_phones])
	var kept := ""
	var from := 0
	for m in Manuscript._rx("\\[(?![A-Za-z]\\])([^\\]]*)\\]").search_all(t):
		kept += t.substr(from, m.get_start() - from)
		if Phonemes.spells_phones(m.get_string(1)):
			kept += m.get_string()
		from = m.get_end()
	t = kept + t.substr(from)
	# (`**word**` stays as written: it is the harder of the two stresses, and shown in bold)
	t = t.replace("\u2014", " - ").replace("\u2013", " - ")
	t = Manuscript._rx("[ \\t]{2,}").sub(t, " ", true)
	t = Manuscript._rx("\\n{3,}").sub(t, "\n\n", true)
	return t.strip_edges()


## [param text] with none of its marks but those a passage may carry. A reader writes words and the voice's marks - a delivery, a
## hesitation, a change of speaker, how a word is said (`say:`, `always:`, read by the episode's reading wherever it stands in the
## script) - and nothing else (next/notes.md step 9): every other comment in a reply goes, a table mark above all (`<!-- table:
## draw 2 -->` would be parsed as an action when the script is composed - [method MarkedScript.parse] reads every own-line mark -
## and deal a card nobody drew; the table's actions are the producer's to write, [method MarkedScript.compose]).
##
## [param acts]: the names of the acts this passage may start at a word (`<!-- act: name -->`, [MarkedScript]); a cue naming any
## other is dropped as any mark is. A chapter the reader names (`<!-- chapter: name -->`) stays, its name one line: the export
## times it from the take ([method MarkedScript.chapters]).
static func voice_marks_only(text: String, acts: Array = [], marks := "") -> String:
	var keep := [Manuscript._rx(Manuscript.DELIVERY), Manuscript._rx(Manuscript.DELIVERY_END),
		Manuscript._rx(Manuscript.HESITATION),
		Manuscript._rx(Manuscript.SPEAKER), Manuscript._rx(Manuscript.QUIET), Manuscript._rx(Manuscript.SAY),
		Manuscript._rx(Manuscript.ALWAYS)]
	# ...and the marks the episode's format lets its reader write (a show's own)
	if not marks.is_empty():
		keep.append(Manuscript._rx(marks))
	var cue := Manuscript._rx(MarkedScript.ACT_MARK)
	var chapter := Manuscript._rx(MarkedScript.CHAPTER_MARK)
	var out := ""
	var at := 0
	for m in Manuscript._rx(Manuscript.COMMENT).search_all(text):
		out += text.substr(at, m.get_start() - at)
		at = m.get_end()
		var c := m.get_string()
		var named := cue.search(c)
		if named != null:
			if acts.has(named.get_string(1).strip_edges().to_lower()):
				out += "<!-- act: %s -->" % named.get_string(1).strip_edges().to_lower()
			continue
		var part := chapter.search(c)
		if part != null:
			var title := " ".join(part.get_string(1).split("\n", false)).strip_edges()
			if not title.is_empty():
				out += "<!-- chapter: %s -->" % title
			continue
		if keep.any(func(r: RegEx) -> bool: return r.search(c) != null):
			out += c
	return out + text.substr(at)


## Every comment in passage [param text] that is no mark a passage may carry (what [method voice_marks_only] would drop: not the
## voice's, not a chapter, not one of [param marks], the format's own): nothing plays it, so it is said, never passed silently.
static func odd_marks(text: String, marks := "") -> PackedStringArray:
	var out := PackedStringArray()
	for m in Manuscript._rx(Manuscript.COMMENT).search_all(text):
		if voice_marks_only(m.get_string(), [], marks).strip_edges().is_empty():
			out.append(m.get_string())
	return out


## [param text] with every change of speaker naming one of the show's own [param voices] (or the reader), spelled as the show
## spells it; a cue naming anyone else is taken out, and its words stay with whoever was speaking (otherwise a writer's invented
## name would become a new voice in the show's document). A cue naming the reader by the show's own name for it ([param reader])
## hands the line back to the reader.
static func own_voices(text: String, voices: Array, reader := "") -> String:
	var known := {Manuscript.NARRATOR.to_lower(): Manuscript.NARRATOR}
	if not reader.is_empty():
		known[reader.to_lower()] = Manuscript.NARRATOR
	for v: Variant in voices:
		known[String(v).to_lower()] = String(v)
	var cue := Manuscript._rx(Manuscript.SPEAKER)
	var out := ""
	var at := 0
	for m in Manuscript._rx(Manuscript.COMMENT).search_all(text):
		var c := cue.search(m.get_string())
		if c == null:
			continue
		out += text.substr(at, m.get_start() - at)
		at = m.get_end()
		var who := (c.get_string(1) if not c.get_string(1).is_empty() else c.get_string(2)).strip_edges()
		if known.has(who.to_lower()):
			out += "<!-- speaker: %s -->" % String(known[who.to_lower()])
	return out + text.substr(at)


## What is done over [param text] takes [param takes] seconds at the least, and the voice leaves room for it: a passage whose
## words and silences come to less has the difference added as a silence before its last sentence, so what is done never runs on
## past the talk and the talk is never quickened. It adds nothing to one that gives it room.
static func fit_silence(text: String, takes: float, said_word := Manuscript.SAID_WORD) -> String:
	var least := takes * SILENCE_FITS
	if least <= 0.0:
		return text
	var words := Manuscript._rx(Manuscript.COMMENT).sub(text, "", true).split(" ", false).size()
	var quiet := 0.0
	for m in Manuscript._rx(Manuscript.QUIET).search_all(text):
		quiet += float(m.get_string(1))
	var short := least - float(words) * said_word - quiet
	if short < SILENCE_LEAST:
		return text
	short = minf(short, Manuscript.QUIET_MOST)
	var mark := "<!-- quiet: %d --> " % roundi(short)
	# ...before its last sentence, its last words left for after it
	var at := -1
	for rx: Variant in [". ", "? ", "! "]:
		at = maxi(at, text.rstrip(" \n").rfind(rx))
	if at < 0:
		return mark + text
	return text.substr(0, at + 2) + mark + text.substr(at + 2)


## What in [param text] the voice would be handed that is notation, never words: each line of it (marks aside) carrying a
## character of [constant NOTATION], cut short - none when there is none. Math is said in words; a letter that names something is
## `[x]`.
static func notation_in(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var said := Manuscript._rx("<!--[\\s\\S]*?-->").sub(text, "", true)
	for line in said.split("\n"):
		for c: Variant in NOTATION:
			if String(line).contains(c):
				out.append(String(line).strip_edges().substr(0, 120))
				break
	return out


## Whether [param text] is written as something other than words to say (a program, a tool's calls): a third or more of the
## lines it says (marks aside) carry notation ([constant NOTATION]) or a markup tag. A passage with a stray mark in it is not.
static func not_words(text: String) -> bool:
	var said := Manuscript._rx("<!--[\\s\\S]*?-->").sub(text, "", true)
	var tag := Manuscript._rx("</?[A-Za-z][^>]*>")
	var lines := 0
	var odd := 0
	for line in said.split("\n"):
		if String(line).strip_edges().is_empty():
			continue
		lines += 1
		if tag.search(line) != null or NOTATION.any(func(c: String) -> bool: return String(line).contains(c)):
			odd += 1
	return odd > 0 and odd * 3 >= lines


## How many words [param text] says, its marks aside.
static func words_said(text: String) -> int:
	return Manuscript._rx("\\S+").search_all(Manuscript._rx(Manuscript.COMMENT).sub(text, " ", true)).size()


## Whether it says fewer than [param least] asked for; a small tolerance allows for differing word counters.
static func falls_short(text: String, least: int) -> bool:
	return words_said(text) < floori(float(least) * 0.9)


# --- earlier passages, as a writer is shown them ------------------------------------------------------------

## Spoken text as it is heard: no marks, no emphasis, one line.
static func heard(text: String) -> String:
	# who said a line stays with it: the familiar's quip is not the reader's opening
	var named := Manuscript._rx("<!--\\s*speaker\\s*:\\s*(.+?)\\s*-->").sub(text, " ($1:) ", true)
	return DataPath.one_line(Manuscript._rx("<!--[\\s\\S]*?-->").sub(named, " ", true).replace("*", ""))


## [param text] without the sentences [param brief] gives word for word (a greeting, a sign-off):
## those are the same in every episode by design, and the record is of what changes.
static func unfixed(text: String, brief: String) -> String:
	# (a mark the brief put in such a line is not one of its words)
	var fixed := " %s " % _bare(Manuscript._rx(Manuscript.COMMENT).sub(brief, " ", true))
	var keep := PackedStringArray()
	for m in Manuscript._rx("[^.!?]+[.!?]*").search_all(text):
		var sentence := m.get_string().strip_edges()
		var bare := _bare(sentence)
		if sentence.is_empty() or (bare.split(" ", false).size() >= 3 and fixed.contains(" %s " % bare)):
			continue
		keep.append(sentence)
	return " ".join(keep)


## Every name in [param names] out of [param text], as "[card]" - "The " before it included.
static func masked(text: String, names: Array) -> String:
	var alts := PackedStringArray()
	for n: Variant in names:
		var bare := Manuscript._rx("(?i)^the\\s+").sub(String(n).strip_edges(), "")
		if not bare.is_empty():
			alts.append(_rx_escape(bare))
	if alts.is_empty():
		return text
	alts.sort()
	alts.reverse()          # the longer of two names sharing a start is tried first
	return Manuscript._rx("\\b(?:[Tt]he\\s+)?(?:%s)\\b" % "|".join(alts)).sub(text, "[card]", true)


## Lowercase words and digits, single-spaced: what two spellings of one sentence share.
static func _bare(text: String) -> String:
	return Manuscript._rx("[^a-z0-9]+").sub(text.to_lower().replace("'", "").replace("’", ""), " ", true).strip_edges()


static func _rx_escape(s: String) -> String:
	var out := ""
	for ch in s:
		out += ("\\" + ch) if "\\.^$|?*+()[]{}".contains(ch) else ch
	return out


# --- a passage asked for ---------------------------------------------------------------------------------

## How many words each of [param passages] has: `{step: [least, most]}`. Each is `{step, lo, hi}`, and where the episode runs to
## [param minutes] (`[least, most]`; null leaves them as they are) one that is `open` shares the time the others leave, at [param
## said_word] seconds a word; a `quiet` one gives [param quiet] of its share to silence. With none open, the last is.
## The others together take at most their even part of it, so a short episode is never all opening and close.
static func shared_out(passages: Array, minutes: Variant, said_word: float, quiet := 0.0, breaks: Variant = []) -> Dictionary:
	var out := {}
	if not (minutes is Array):
		for p: Dictionary in passages:
			out[p["step"]] = [int(p["lo"]), int(p["hi"])]
		return out
	var open := passages.filter(func(p: Dictionary) -> bool: return float(p.get("open", 0)) > 0.0)
	if open.is_empty():
		open = passages.slice(-1)
	var set := passages.filter(func(p: Dictionary) -> bool: return not open.has(p))
	var total := Vector2.ZERO
	for p: Dictionary in set:
		total += Vector2(float(p["lo"]), float(p["hi"]))
	var still := 0.0
	for s: Variant in (breaks as Array).slice(0, passages.size() - 1) if breaks is Array else []:
		still += float(s)
	# (never more than half the show, however its breaks were written)
	var least := minf(still, float(minutes[0]) * 30.0)
	var target := Vector2(float(minutes[0]) * 60.0 - least, float(minutes[1]) * 60.0 - least) / maxf(said_word, 0.01)
	var even := target.x * float(set.size()) / float(maxi(passages.size(), 1))
	var scale := minf(1.0, minf(target.x / maxf(total.x + 30.0 * open.size(), 1.0), even / maxf(total.x, 1.0)))
	var used := Vector2.ZERO
	for p: Dictionary in set:
		var span := Vector2(float(p["lo"]), float(p["hi"])) * scale
		out[p["step"]] = [roundi(span.x), roundi(span.y)]
		used += Vector2(roundi(span.x), roundi(span.y))
	var share := (target - used) / float(open.size())
	for p: Dictionary in open:
		var talk := share * (1.0 - quiet) if float(p.get("quiet", 0)) > 0.0 else share
		out[p["step"]] = [maxi(1, roundi(talk.x)), maxi(1, roundi(maxf(talk.x, talk.y)))]
	return out


## What the audience has heard before at a point of an episode: the first [param most] of [param texts] that say anything, each
## its first [param words] words (its last, [param from_end]), without what [param brief] gives word for word and with each of
## [param names] masked.
static func told_before(texts: Array, brief: String, names: Array, words: int, most: int, from_end := false) -> Array:
	var out: Array = []
	for t: Variant in texts:
		var line := masked(unfixed(heard(DataPath.text(t)), brief), names)
		line = DataPath.tail(line, words) if from_end else DataPath.clip(line, words)
		if not line.is_empty() and out.size() < most:
			out.append(line)
	return out


## A show's [param voices] besides its first, the host's, in order.
static func other_voices(voices: Variant) -> Array:
	var all := DataPath.strings(voices)
	var out: Array = []
	for k in range(1, all.size()):
		if all[k] != Manuscript.NARRATOR and not out.has(all[k]):
			out.append(all[k])
	return out


## A passage as its writer's [param reply] gives it, or `{"error": why}` - with `again`, what the writer is told of that. What may
## be mended by asking once more stands on the [param last] try. [param how]: `acts` (the names its marks may cue) and the seconds
## they `take`, the `voices` beside the host's and the `host`, the `said_word`, how many words it is asked for (`lo`, `hi`; 0 for
## any) and the `least` that are a passage, the line that says it is `short`, and the `format` it is shown in with what that is
## `told` of it.
static func landed(reply: String, last: bool, how: Dictionary) -> Variant:
	var marks: Variant = Format.answer(String(how["format"]), "reader_marks", [])
	var t := own_voices(clean_spoken(reply, how["acts"], String(marks) if marks is String else ""), how["voices"],
		String(how["host"]))
	t = fit_silence(t, float(how["takes"]), float(how["said_word"]))
	if t.split(" ", false).size() < int(how["least"]):
		return {"error": "the reader wrote nothing speakable"}
	if falls_short(t, int(how["lo"])):
		var short := Rules.say(String(how["short"]), {"count": words_said(t), "lo": how["lo"], "hi": how["hi"]})
		return {"error": short, "again": short}
	# ...what the format finds wrong with the marks it lets its writer write
	var fault: Variant = Format.answer(String(how["format"]), "reader_check", [t, how["told"]])
	if fault is String and not String(fault).is_empty() and not last:
		return {"error": fault, "again": fault}
	if not_words(t):
		return {"error": "it is not written as words to say"}
	# no notation in what is said: a voice handed TeX reads its marks
	var notation := notation_in(t)
	if not notation.is_empty() and not last:
		return {"error": "its words carry notation the voice cannot say (%d line%s): %s"
			% [notation.size(), "" if notation.size() == 1 else "s",
			notation[0]]}
	if not notation.is_empty():
		push_warning("ghost: a passage kept with notation in its words: %s" % notation[0])
	return t

extends RefCounted
class_name Manuscript

## Manuscript - what a chapter file says about itself, beyond the words to be read.
##
## A chapter carries authoring marks as HTML comments, so the book build never prints them:
##
##     <!-- speaker: Emily White -->     a line of its own; hands the text after it to a voice
##     <!-- hesitation -->               a longer rest here, for effect (anywhere, even mid-line)
##     <!-- hesitation: 2.5 -->          ...the same, for exactly this many seconds
##     <!-- image: a wolf in a coat -->  an illustration, described; placed where it sits
##     <!-- sketch: a wiring diagram -->   a drawing made on the page, in the writer's own ink
##     <!-- popup: a lighthouse -->      a picture cut out of its ground and stood up off the page
##     <!-- spread: a harbor at dawn --> what a pop-up book's spread shows, for its paper engineer to make in layers
##     <!-- image (cover): a lighthouse -->   the book's front cover, painted; its title and author set over it
##     <!-- unread -->                   a line of its own: what follows is printed, never read (sources)
##
## One parser, several readers: the Generative panel (speakers, hesitations), the book format (page blocks) and
## the illustration library (image prompts). Speakers are names, not numbers (`<!-- speaker: 2 -->` parses, but
## "2" is just a name).

## A cue owns its line: prose that mentions a speaker must never be mistaken for one.
const SPEAKER := "^\\s*(?:<!--\\s*speaker\\s*:\\s*(.+?)\\s*-->|\\[\\s*speaker\\s*:\\s*([^\\]]+?)\\s*\\])\\s*$"
## A hesitation may sit anywhere - "She comes all the way around, <!-- hesitation --> and stops".
## The optional number is seconds.
const HESITATION := "<!--\\s*hesitation\\s*(?::\\s*([0-9]*\\.?[0-9]+)\\s*(?:s|secs?|seconds)?)?\\s*-->|\\[\\s*hesitation\\s*(?::\\s*([0-9]*\\.?[0-9]+)\\s*(?:s|secs?|seconds)?)?\\s*\\]"
## An image. The optional `(full)`, `(inline)`, `(left)` or `(right)` pins its placement; without one it is
## decided from where it sits (see [method _auto_placement]).
##
## A sketch is the same marker with `sketch` for `image`: a drawing made on the page (black ink on white,
## generated without the book's style or references, drawn with the white taken out so it lies on the paper).
## A sketch's pin may instead be a time, `(10s)`: how long a letter takes to draw it at the most ([method
## WrittenScript.drawn_in_of]); a page leaves it be, and on an image it is no pin.
## A pop-up is the same marker with `popup`: a picture painted on a flat ground and cut out of it, which a pop-up
## book stands up off its spread ([SpreadLayersPart]) and any other page prints as a picture.
## A spread is the same marker with `spread`: a brief for a pop-up book's spread - what it shows, never painted itself - which
## its paper engineer makes in layers of its own; any other page prints it as a picture.
## Group 1 is which kind, 2 the pin, 3 the description.
const IMAGE := "<!--\\s*(image|sketch|popup|spread)\\s*(?:\\(\\s*(full|inline|left|right|screen|cover|floor|[0-9]*\\.?[0-9]+\\s*(?:s|secs?|seconds)?)\\s*\\))?\\s*:\\s*([\\s\\S]*?)\\s*-->"
## Where the read part of a note ends: a line of its own, and what follows it (a paper's references, a book's
## credits) is printed by a page and never read ([method read_part], [method unread_part]).
## A sentence's last word: its stop, then any closing quote, bracket or emphasis.
const SENTENCE_END := "[.?!…][\"'’”)\\]*_]*$"
## A voice's seconds a word inside a sentence, a quick reader's: what a pen, the rests the voice takes for it and a reading not
## timed yet are planned on before the voice is heard, in every format (a slower voice finds the pen a little further ahead).
const VOICE_WORD := 0.38
## A spoken word in a real reading, the voice's pauses between sentences and paragraphs with it (seconds): what a lesson's or an
## episode's length and the words its passages need are worked out by (0.49 to 0.53 s a word measured on exported lessons, the
## Narrator at pace 0.9); a voice set faster or slower moves it.
const SAID_WORD := 0.52
const UNREAD := "(?m)^[ \\t]*<!--\\s*unread\\s*-->[ \\t]*$"
## A source cited in parentheses, author and year (`(Leavitt et al., 2015)`, `(Jeffery, 2021, p. 4)`, two
## joined by a semicolon): printed with the words, never read ([method without_citations]). An author's name
## starts with a capital and the year is four digits (a letter after it allowed) or `n.d.`.
const CITATION := "[ \\t]*\\((?:[A-Z][^()\\n]*?,\\s*(?:\\d{4}[a-z]?|n\\.d\\.)(?:,\\s*(?:pp?\\.|para\\.)\\s*[0-9-]+)?\\s*;?\\s*)+\\)"
## A time that opens a paragraph (a log entry, "21:40 The subject has been moved...") is followed by a
## hesitation, as if the author had written `<!-- hesitation -->` after it, so it does not sound like the
## sentence's first words. Only at the start of a line, and never where the author put a hesitation of their
## own. The same forms the notebook sets in its margin ([method HandLayout._margin_lead]).
const TIMESTAMP_LEAD := "(?m)^([ \\t]*[\\[(]?\\d{1,2}[:.h]\\d{2}(?::\\d{2})?(?:[ \\t]*[aApP]\\.?[mM]\\.?)?[\\])]?[,:;.]?)(?=[ \\t]+\\S)(?![ \\t]*<!--\\s*hesitation)"
## The end starts here: from this point the reading fades out (voice and picture, over the Outro setting) and
## whatever text is left is cut. Own line or mid-sentence; the first one counts.
const OUTRO := "<!--\\s*outro\\s*-->"
## Any other comment is an authoring note.
const COMMENT := "<!--[\\s\\S]*?-->"
## How a stretch is said: `<!-- delivery: excited, building -->` in the terms of [DeliveryBank] -
## from here to the end of its paragraph, eased in and out, or to a [constant DELIVERY_END] after it, exactly. Group 1
## its terms. One that names a delivery of the note's own (`giddy = excited, speeding up`) says how that is said and
## moves nothing itself. A lean of the voice's own delivery, never a different voice.
const DELIVERY := "<!--\\s*delivery\\s*(?::\\s*([^>]*?))?\\s*-->"
const DELIVERY_END := "<!--\\s*/\\s*delivery\\s*-->"
## Words said a way: `[and]{drawn, held}` - the bracketed words, the terms in braces. Read as a closed delivery round them
## ([method delivered_as_marks]), and shown as the words alone ([method plain]). Group 1 the words, group 2 the terms.
const DELIVERED := "\\[([^\\[\\]\\n{}]+)\\]\\{([^{}\\n]*)\\}"
## How the words it wraps are inflected: `<!-- inflect: none -->Am I fired?<!-- /inflect -->`, a closed delivery with that
## act ([DeliveryBank], `none` or `rise`). Group 1 the closing slash, group 2 the kind. [ReadingPlan].
const INFLECT := "<!--\\s*(/)?\\s*inflect\\s*(?::\\s*([A-Za-z]+))?\\s*-->"
## Text before the first cue belongs to this voice. A chapter that opens on a cue never has one.
const NARRATOR := "Narrator"
## Voices over each other (next/tabletop.md): `<!-- over -->`, at the top of a speaker's turn: the turn comes in on the last one's
## last words, [constant OVER_BARE] or the seconds given before they end: group 1. Less than half a second is heard as one voice
## handing straight on to the next, never as two at once. `<!-- together -->`: it comes in just after the last one began, as a
## table reacts as one. [ReadingPlan], [ReadingJoin].
const OVER := "<!--\\s*over\\s*(?::\\s*([0-9]*\\.?[0-9]+)\\s*(?:s|secs?|seconds)?)?\\s*-->"
const TOGETHER := "<!--\\s*together\\s*-->"
const OVER_BARE := 0.8
## A voice heard through something: `<!-- heard: phone -->` at the top of a speaker's turn:
## the whole turn is heard through that, a key of [constant VoiceFX.HEARD] - group 1. A turn with none is heard
## in the room. [ReadingPlan], [ReadingJoin].
const HEARD := "<!--\\s*heard\\s*:\\s*([A-Za-z_]+)\\s*-->"
## How a word is said: `<!-- say: Io-A = AY1 OW0 EY1; Io-B = AY1 OW0 B IY1 -->` - each word its ARPAbet, a
## vowel's stress its digit - said so wherever it comes in the note, and shown as written: group 1. [ReadingPlan], [Phonemes].
const SAY := "<!--\\s*say\\s*:\\s*([^>]*?)\\s*-->"
## Words said one way wherever they come: `<!-- always: He, Him, His = hit -->` - group 1. [AlwaysWords].
const ALWAYS := "<!--\\s*always\\s*:\\s*([^>]*?)\\s*-->"
## A silence, written where the reader stops talking and the work goes on: `<!-- quiet: 4 -->`, group 1 its seconds. A rest as a
## table's move is, never a hesitation, as long as it says up to QUIET_MOST ([method voice_marks]).
const QUIET := "<!--\\s*quiet\\s*:\\s*([0-9]*\\.?[0-9]+)\\s*-->"
const QUIET_MOST := 240.0
## A rest the voice leaves for what a hand does between its words: `<!-- action-hold: 2.4 -->`, group 1 its seconds - spliced
## as a hesitation is ([ReadingPlan]); a browsing script writes one for each run of its actions ([WebScript]).
const ACTION_HOLD := "<!--\\s*action-hold\\s*:\\s*([0-9]*\\.?[0-9]+)\\s*-->"

static var _re := {}
static var _re_lock := Mutex.new()


## [param pattern] compiled, once. Asked from workers too (a reading planned off the app's thread), so the table
## takes a lock.
static func _rx(pattern: String) -> RegEx:
	_re_lock.lock()
	var r: RegEx = _re.get(pattern)
	if r == null:
		r = RegEx.new()
		r.compile(pattern)
		_re[pattern] = r
	_re_lock.unlock()
	return r


## [param text] with every comment taken out but the ones the voice acts on: a delivery, a hesitation, a voice over another, what
## a turn is heard through, a change of speaker - put on a line of its own, since a cue anywhere else is read past as a note and
## the line goes to whoever spoke before it - and a silence ([constant QUIET]), made the rest it writes (`<!-- action-hold: S
## -->`).
static func voice_marks(text: String) -> String:
	var quiet := _rx(QUIET)
	var cue := _rx(SPEAKER)
	var kept: Array[RegEx] = [_rx(DELIVERY), _rx(DELIVERY_END), _rx(HESITATION), _rx(OVER), _rx(TOGETHER), _rx(HEARD)]
	var out := ""
	var at := 0
	for m in _rx(COMMENT).search_all(text):
		out += text.substr(at, m.get_start() - at)
		at = m.get_end()
		var said := m.get_string()
		var q := quiet.search(said)
		if q != null:
			out += action_hold(minf(float(q.get_string(1)), QUIET_MOST))
		elif kept.any(func(r: RegEx) -> bool: return r.search(said) != null):
			out += said
		elif cue.search(said) != null:
			out = out.rstrip(" \t") + "\n" + said.strip_edges() + "\n"
	return (out + text.substr(at)).strip_edges()


## A title as a key (a show's folder, a printing's file): lowercase words joined by dashes.
static func slug(title: String) -> String:
	var s := _rx("[^a-z0-9]+").sub(title.to_lower(), "-", true).strip_edges()
	while s.begins_with("-"):
		s = s.substr(1)
	while s.ends_with("-"):
		s = s.left(-1)
	return s if not s.is_empty() else "untitled"


## The section of [param body] under the first heading [param heading] matches (a pattern whose first group is
## the heading's `#`s): `{before, head, lines, after}`, or empty when none. It runs to the next heading of its
## own level or above; frontmatter is not part of it. Patterns are compiled per call, not through [method _rx],
## whose cache is one Dictionary for every thread.
static func section(body: String, heading: String) -> Dictionary:
	var src := strip_frontmatter(body)
	var lines := src.split("\n")
	var head := RegEx.create_from_string(heading)
	var start := -1
	var level := 0
	for i in lines.size():
		var m := head.search(String(lines[i]))
		if m != null:
			start = i
			level = m.get_string(1).length()
			break
	if start < 0:
		return {}
	var end := lines.size()
	var any := RegEx.create_from_string("^(#{1,6})\\s+")
	for i in range(start + 1, lines.size()):
		var m := any.search(String(lines[i]))
		if m != null and m.get_string(1).length() <= level:
			end = i
			break
	return {"before": "\n".join(lines.slice(0, start)) + ("\n" if start > 0 else ""),
		"head": String(lines[start]), "lines": lines.slice(start + 1, end),
		"after": ("\n" + "\n".join(lines.slice(end))) if end < lines.size() else ""}


## Where that section is in [param body] (a body with no frontmatter, as an editor shows it): the character span
## of its own lines after its heading, which [ScriptHighlighter] colors a mark `within` a section inside.
## (-1, -1) when there is no such section.
static func section_span(body: String, heading: String) -> Vector2i:
	var s := section(body, heading)
	if s.is_empty():
		return Vector2i(-1, -1)
	return Vector2i(String(s["before"]).length() + String(s["head"]).length() + 1,
		body.length() - String(s["after"]).length())


## The body without its YAML frontmatter: only the first block, and only at the very top (blank lines before it
## allowed), so a `---` rule mid-chapter is left alone.
static func strip_frontmatter(body: String) -> String:
	var lines := body.split("\n")
	var i := 0
	while i < lines.size() and String(lines[i]).strip_edges().is_empty():
		i += 1
	if i >= lines.size() or String(lines[i]).strip_edges() != "---":
		return body
	for j in range(i + 1, lines.size()):
		if String(lines[j]).strip_edges() == "---":
			return "\n".join(lines.slice(j + 1))
	return body          # unterminated: not frontmatter, the whole thing is text


## [param text] with every HTML comment removed, for a reader that honors none of the marks (the Lab's fishing
## line); otherwise a cue or hesitation is read aloud.
static func unspoken(text: String) -> String:
	return plain(_rx(COMMENT).sub(text, "", true))


## How many words [param text] says, its marks and comments left out ([method unspoken]): a word is letters and digits, an
## apostrophe inside one - what a card's entry counts.
static func word_count(text: String) -> int:
	return _rx("[\\p{L}\\p{N}][\\p{L}\\p{N}'’]*").search_all(unspoken(text)).size()


## [param text] up to its [constant UNREAD] line: what is read (all of it where there is none).
static func read_part(text: String) -> String:
	var m := _rx(UNREAD).search(text)
	return text if m == null else text.substr(0, m.get_start())


## What follows [param text]'s [constant UNREAD] line, printed and never read ("" where there is none).
static func unread_part(text: String) -> String:
	var m := _rx(UNREAD).search(text)
	return "" if m == null else text.substr(m.get_end())


## [param text] with every parenthetical citation ([constant CITATION]) taken out, and the space before it: what the
## voice reads of a sentence a page prints with its source. Frontmatter is left as it is.
static func without_citations(text: String) -> String:
	if not text.contains("("):
		return text
	var body := strip_frontmatter(text)
	var head := text.substr(0, text.length() - body.length())
	return head + _rx(CITATION).sub(body, "", true)


## [param text] with every `[words]{terms}` ([constant DELIVERED]) a closed delivery mark round its words - the form every
## reader of marks already takes, so a word said a way is a delivery wherever a reading's text goes.
static func delivered_as_marks(text: String) -> String:
	if not text.contains("]{"):
		return text
	return _rx(DELIVERED).sub(text, "<!-- delivery: $2 -->$1<!-- /delivery -->", true)


## [param text] with every `[words]{terms}` its words alone: what a page, a tile or a letter shows.
static func plain(text: String) -> String:
	if not text.contains("]{"):
		return text
	return _rx(DELIVERED).sub(text, "$1", true)


## [param body] with every speaker cue that names [param old] naming [param new] instead, each cue keeping its own form
## (`<!-- speaker: -->` or `[speaker: ]`) and spacing. Nothing else is touched: prose that mentions a name is prose.
static func rename_speaker(body: String, old: String, new: String) -> String:
	var lines := body.split("\n")
	var rx := _rx(SPEAKER)
	for i in lines.size():
		var m := rx.search(lines[i])
		if m == null:
			continue
		var g := 1 if not m.get_string(1).is_empty() else 2
		if m.get_string(g).strip_edges() != old:
			continue
		lines[i] = lines[i].substr(0, m.get_start(g)) + new + lines[i].substr(m.get_end(g))
	return "\n".join(lines)


## The speaker a line hands over to, or "" when the line is not a cue.
static func speaker_of_line(line: String) -> String:
	var m := _rx(SPEAKER).search(line)
	if m == null:
		return ""
	var name := m.get_string(1) if not m.get_string(1).is_empty() else m.get_string(2)
	return name.strip_edges()


## Every speaker the script uses, in order of first appearance. [constant NARRATOR] leads the list only when
## there is something to read before the first cue.
static func speakers(body: String) -> PackedStringArray:
	var out := PackedStringArray()
	var text_before := false
	var seen_cue := false
	for line in strip_frontmatter(body).split("\n"):
		var who := speaker_of_line(String(line))
		if who.is_empty():
			if not seen_cue and not _is_blank_or_note(String(line)):
				text_before = true
			continue
		if not seen_cue and text_before:
			out.append(NARRATOR)
		seen_cue = true
		if not out.has(who):
			out.append(who)
	if not seen_cue:
		out.append(NARRATOR)
	return out


## Nothing to read on this line: blank, or nothing but comments.
static func _is_blank_or_note(line: String) -> bool:
	return _rx(COMMENT).sub(line, "", true).strip_edges().is_empty()


## The script cut into passages by speaker: `[{speaker, text}]`, in order, with the cues consumed. Text before
## the first cue is the narrator's. A cue for the voice already speaking starts a new passage only where what it is
## heard through changes ([constant HEARD]): its own turn heard through a television, then back in the room. Comments
## are not stripped here: a hesitation is a comment and its position matters to the caller.
static func passages(body: String) -> Array:
	var out: Array = []
	var who := NARRATOR
	var buf := PackedStringArray()
	var lines := strip_frontmatter(body).split("\n")
	var band := _band_after(lines, -1)
	for i in lines.size():
		var line := String(lines[i])
		var next := speaker_of_line(line)
		if next.is_empty():
			buf.append(line)
			continue
		var heard := _band_after(lines, i)
		if next == who and heard == band:
			continue
		out.append({"speaker": who, "text": "\n".join(buf)})
		buf = PackedStringArray()
		who = next
		band = heard
	out.append({"speaker": who, "text": "\n".join(buf)})
	return out


## What the turn opening after line [param i] of [param lines] is heard through: the band of a [constant HEARD] mark on its
## first line with anything on it, "" for the room.
static func _band_after(lines: PackedStringArray, i: int) -> String:
	for k in range(i + 1, lines.size()):
		var line := String(lines[k])
		if line.strip_edges().is_empty():
			continue
		var m := _rx(HEARD).search(line)
		return m.get_string(1).to_lower() if m != null else ""
	return ""


## Every hesitation in [param text]: `[{at, len, seconds}]`, ascending, where `seconds` is
## the author's own figure or -1 for "the panel's default".
static func hesitations(text: String) -> Array:
	var out: Array = []
	for m in _rx(HESITATION).search_all(text):
		var v := m.get_string(1) if not m.get_string(1).is_empty() else m.get_string(2)
		out.append({"at": m.get_start(), "len": m.get_end() - m.get_start(),
			"seconds": float(v) if not v.is_empty() else -1.0})
	return out


## [param text] with a hesitation after every paragraph-opening time (see [constant TIMESTAMP_LEAD]).
static func mark_timestamp_pauses(text: String) -> String:
	return _rx(TIMESTAMP_LEAD).sub(text, "$1 <!-- hesitation -->", true)


## A stable key for an image description: whitespace-folded and hashed, so re-wrapping a comment does not turn
## it into a different picture.
static func image_key(prompt: String) -> String:
	var folded := " ".join(prompt.strip_edges().split(" ", false)).replace("\n", " ")
	folded = " ".join(folded.split(" ", false))
	return folded.sha256_text().substr(0, 16)


## Every image in the script, in reading order: `[{prompt, key, placement, side, ordinal}]`. `placement` is
## "full" (a page of its own) or "inline" (text wraps around it); `side` is "left" or "right" - for an inline
## picture the edge it floats against, for a full one the page of the spread it prefers.
static func images(body: String) -> Array:
	var out: Array = []
	for b: Dictionary in blocks(body):
		if String((b as Dictionary)["kind"]) == "image":
			out.append(b)
	return out


## The chapter as a sequence of page blocks, for a format that typesets it:
##
##     {kind: "heading", level, text}
##     {kind: "para", text, speaker}      - inline markdown kept (*italic*, **bold**); hesitation marks kept
##                                          (the page ignores them; they keep offsets lined up with speech)
##     {kind: "image", prompt, key, placement, side, ordinal}   - placement "full" or "inline"
##     {kind: "image", prompt, key, placement: "sketch", sketch: true, ordinal}
##     {kind: "image", prompt, key, placement: "popup", popup: true, ordinal}
##     {kind: "rule"}
##
## Speaker cues are consumed but every paragraph records whose voice reads it. Authoring notes other than
## hesitations are removed.
static func blocks(body: String) -> Array:
	var out: Array = []
	var who := NARRATOR
	var para: Array = []
	var text := strip_frontmatter(body)
	#Images first, as whole units (a description may run over several lines): each is replaced by a placeholder
	#line of its own.
	var imgs: Array = []
	var img_re := _rx(IMAGE)
	var cursor := 0
	var flat := ""
	for m in img_re.search_all(text):
		flat += text.substr(cursor, m.get_start() - cursor)
		flat += "\n\uE0F0IMG%d\uE0F0\n" % imgs.size()
		imgs.append({"prompt": m.get_string(3).strip_edges(), "pin": m.get_string(2),
			"sketch": m.get_string(1) == "sketch", "popup": m.get_string(1) == "popup", "brief": m.get_string(1) == "spread"})
		cursor = m.get_end()
	flat += text.substr(cursor)

	for raw in flat.split("\n"):
		var line := String(raw)
		var cue := speaker_of_line(line)
		if not cue.is_empty():
			_flush(out, para, who)
			who = cue
			continue
		var s := line.strip_edges()
		if s.begins_with("\uE0F0IMG") and s.ends_with("\uE0F0"):
			_flush(out, para, who)
			var n := int(s.substr(4, s.length() - 5))
			var im: Dictionary = imgs[n]
			var blk := {"kind": "image", "prompt": String(im["prompt"]),
				"key": image_key(String(im["prompt"])), "pin": String(im["pin"]),
				"ordinal": n}
			if bool(im["sketch"]):
				#its own key, so a sketch and a picture with the same words are two files
				blk["key"] = image_key("sketch: " + String(im["prompt"]))
				blk["placement"] = "sketch"
				blk["sketch"] = true
			elif bool(im["brief"]):
				#a brief: what a pop-up spread shows, made in layers by its engineer, never painted as it is in a pop-up book
				blk["key"] = image_key("spread: " + String(im["prompt"]))
				blk["placement"] = "brief"
				blk["brief"] = true
			elif bool(im["popup"]):
				#its own key too: a pop-up is painted on a flat ground and cut out of it
				blk["key"] = image_key("popup: " + String(im["prompt"]))
				blk["placement"] = "popup"
				blk["popup"] = true
			out.append(blk)
			continue
		if s.is_empty():
			_flush(out, para, who)          # a blank line ends a paragraph
			continue
		#Notes go; hesitations stay, so a paragraph's text lines up with what is spoken. A line holding only a note
		#neither adds text nor ends a paragraph.
		var kept := _strip_notes(line)
		if kept.strip_edges().is_empty():
			continue
		if s == "---" or s == "***" or s == "* * *":
			_flush(out, para, who)
			out.append({"kind": "rule"})
			continue
		if s.begins_with("#"):
			_flush(out, para, who)
			var level := 0
			while level < s.length() and s[level] == "#":
				level += 1
			out.append({"kind": "heading", "level": level, "text": s.substr(level).strip_edges(),
				"speaker": who})
			continue
		para.append(kept.strip_edges())
	_flush(out, para, who)
	_place_images(out)
	return out


## End the paragraph being gathered. A paragraph of nothing but a hesitation is a beat between paragraphs: heard,
## with nothing on it to print.
static func _flush(out: Array, para: Array, who: String) -> void:
	if para.is_empty():
		return
	var t := " ".join(PackedStringArray(para)).strip_edges()
	para.clear()
	if not _rx(HESITATION).sub(t, "", true).strip_edges().is_empty():
		out.append({"kind": "para", "text": t, "speaker": who})


## Remove every comment that is not a hesitation.
static func _strip_notes(line: String) -> String:
	var res := ""
	var at := 0
	for m in _rx(COMMENT).search_all(line):
		res += line.substr(at, m.get_start() - at)
		if _rx(HESITATION).search(m.get_string()) != null:
			res += m.get_string()
		at = m.get_end()
	return plain(res + line.substr(at))


## Where a picture goes, decided by where the author put it. Full page when it opens something: the chapter's
## first block, or an image followed (past other images) by a scene line (a short paragraph set entirely in
## italics, announcing a change of time or place), which a book gives a page. Inline everywhere else, beside the
## lines it illustrates; inline pictures alternate edges, starting on the right. A pin in the marker overrides
## all of this.
static func _place_images(blocks_out: Array) -> void:
	var float_right := true
	var full_right := true
	var seen_text := false
	for i in blocks_out.size():
		var b: Dictionary = blocks_out[i]
		var kind := String(b["kind"])
		if kind == "para" or kind == "heading":
			seen_text = true
			continue
		if kind != "image":
			continue
		if bool(b.get("sketch", false)) or bool(b.get("popup", false)) or bool(b.get("brief", false)):
			b.erase("pin")
			continue
		var pin := String(b.get("pin", ""))
		if not pin.is_empty() and "0123456789.".contains(pin[0]):
			pin = ""                         # a time is a sketch's, never an image's pin
			#A picture over the whole screen, for a format that shows one so (WrittenScript)
		if pin == "screen":
			b["placement"] = "screen"
			b.erase("pin")
			continue
		#The book's own cover, printed on no page ([BookLayout.cover]); a pop-up spread's floor, seen from above
		if pin == "cover" or pin == "floor":
			b["placement"] = pin
			b.erase("pin")
			continue
		var full := false
		if pin == "full":
			full = true
		elif pin.is_empty():
			full = not seen_text or _opens_scene(blocks_out, i)
		b["placement"] = "full" if full else "inline"
		if full:
			b["side"] = "right" if full_right else "left"
			full_right = not full_right
		elif pin == "left" or pin == "right":
			b["side"] = pin
			float_right = pin == "left"
		else:
			b["side"] = "right" if float_right else "left"
			float_right = not float_right
		b.erase("pin")


static func _opens_scene(blocks_out: Array, i: int) -> bool:
	for j in range(i + 1, blocks_out.size()):
		var b: Dictionary = blocks_out[j]
		var kind := String(b["kind"])
		if kind == "image":
			continue
		if kind == "heading":
			return true
		if kind != "para":
			return false
		return is_scene_line(String(b["text"]))
	return false


## A paragraph that is one short italic run: `*Seven-thirty in the morning.*`
static func is_scene_line(text: String) -> bool:
	var t := _rx(HESITATION).sub(text, "", true).strip_edges()
	if t.length() < 3 or t.length() > 160:
		return false
	var single := t.begins_with("*") and t.ends_with("*") and not t.begins_with("**") \
		and t.count("*") == 2
	var under := t.begins_with("_") and t.ends_with("_") and t.count("_") == 2
	return single or under


## The first words of [param plain], for a note's tile and a card's preview: its paragraphs one to a line, blank
## lines and runs of spaces closed up, cut at a word near [param most] characters.
static func preview_of(text: String, most := 600) -> String:
	var lines: Array = []
	var n := 0
	for line in plain(text).split("\n"):
		var l := RegEx.create_from_string("\\s+").sub(String(line), " ", true).strip_edges()
		if l.is_empty():
			continue
		lines.append(l)
		n += l.length() + 1
		if n >= most:
			break
	var out := "\n".join(lines)
	if out.length() > most:
		var cut := out.rfind(" ", most)
		out = out.substr(0, cut if cut > most / 2 else most).strip_edges() + "…"
	return out


## A rest of [param seconds] as the voice is told it ([constant ACTION_HOLD]).
static func action_hold(seconds: float) -> String:
	return "<!-- action-hold: %s -->" % String.num(seconds, 2)


## The length of an `action-hold` comment ([constant ACTION_HOLD]), or -1 for any other comment.
static func hold_of(comment: String) -> float:
	var m := _rx(ACTION_HOLD).search(comment)
	return float(m.get_string(1)) if m != null else -1.0

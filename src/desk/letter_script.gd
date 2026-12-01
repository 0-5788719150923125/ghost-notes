extends RefCounted
class_name LetterScript

## LetterScript - a letter as the voice reads it and the desk writes it (next/letter.md).
##
## The pen writes two words ahead of the voice: every paragraph is put on the page a line at a time, each word written
## while the voice says the word [constant AHEAD_WORDS] before it (the desk's elastic pen, [LetterPart], on the voice's
## own times) and never quicker than [constant QUICKEST] the hand's pace. The voice waits at a sentence's start only where
## the pen cannot be that far ahead: after a thought, a still or the blank page, at a page turned between two paragraphs
## (one turned inside a paragraph it reads on through), and where the words are more ink than the quickest pen can put
## down while they are said. Under a picture nobody reads along: the pen keeps with the voice, unseen. The rest is marks:
##
##     *A paragraph in italics, whole.*        a thought: said, never written - the writer stops and thinks it,
##                                             the pen lifted.
##     <!-- strike -->, <!-- strike: 4 -->     the writer stops, decides (a few seconds; the mark's own number of
##                                             them), then crosses out the paragraph last written, every line of it.
##     like <!-- struck: morning --> mourning   inside a written line: the struck words written and said, then the
##                                             writer stops to decide ([constant DECIDE]), the pen crosses out those
##                                             words alone and writes the words after the mark beside them, on the
##                                             same rule.
##     <!-- color: red -->, <!-- color: default -->
##                                             the pen's ink from here on - a name of [constant NotebookLayout.INKS],
##                                             a hex color, or the desk's own: the writer puts the pen in hand down
##                                             and picks up that ink's ([constant SWAP]; a pen each ink the letter
##                                             uses lies by the pad from the start, [method pens_of]). Inside a
##                                             written line the line stops there and goes on beside it in the new ink.
##     <!-- unspoken: Dear Ink, -->            written and not said: the voice waits while the pen writes it. Inside
##                                             a written line, words written in it and never said ([constant
##                                             UNSAID]): `like <!-- struck: morning --> <!-- unspoken: mourning. -->`
##                                             says "like morning."
##     <!-- sketch: what it shows -->          a drawing the pen makes on the page where the mark is - an agent draws
##                                             it from the words as SVG ([LetterRows]), TeX's figure reader lays it
##                                             out - the voice waiting for the pen before the next written words (a
##                                             big one dashed off, [method drawn_alone]); a rule is left empty under
##                                             it ([constant UNDER_SKETCH]). A thought right after it (no point in
##                                             it) is thought while it is drawn. Not drawn yet, nothing is.
##     <!-- sketch (10s): what it shows -->    the same, drawn in at most that many seconds: the pen paced to take
##                                             that long where it has more ink, its own pace where less ([method
##                                             drawn_in_of]).
##     <!-- point: sketch -->, <!-- point: sketch, the dot on its own -->
##                                             inside speech: at the next word the pen points at the last sketch, or
##                                             at the part of it so described (the agent names that part, [method
##                                             part_id]) - in a thought held [constant POINT_LINGER] past its
##                                             sentence, the voice resting.
##     <!-- point: camera -->                  the pen is lifted and pointed at whoever is watching.
##     <!-- tap -->, <!-- tap: desk -->        the pen turned over and its top tapped on the pad, or on the desk
##                                             beside it, while the writer thinks.
##     <!-- image (full): what it shows -->  ... <!-- /image -->
##                                             a picture over the whole screen, panned slowly, from the word after it
##                                             to the close: a flashback the voice reads over, while the pen goes on
##                                             writing unseen. Another image mark before the close, or straight after
##                                             it, dissolves into its picture (`blend`): the page is not seen between.
##     <!-- still -->                          from here to the next written line the camera holds dead still on what
##                                             was last drawn, the pen off the page.
##     <!-- new page -->                       the next writing starts a page of its own.
##
## The voice's own marks (a hesitation, a delivery, a speaker) pass to the voice; any other comment is a note, neither read
## nor written.
##
## One walk, two readers ([DeskScript]'s rule): [method parse] gives the spoken words the desk follows the voice by, the
## pen's actions anchored to them, the spans the camera and the pictures follow, and the text the voice reads ([member
## speakable]) with its rests (`<!-- action-hold: S -->`), from the same numbers. A line is the hand's own ([Handwriting]),
## so its strokes and timing are known here; only a sketch's drawing comes from the ink step, handed in as [param lengths]
## and [param sizes] as [DeskScript.parse] takes them.
##
## The page is filled: lines on the pad's rules, a rule left empty between two paragraphs and none indented ([constant
## BookLayout.INDENT_EM]), a sketch centered half a rule clear of what is above it, the page turned where the next line or
## drawing would run off its foot - mid-sentence too, where the voice reads on and the pen catches up ([method _voice_text]).

## A point inside speech: group 1 what it points at.
const POINT := "<!--\\s*point\\s*:\\s*([^>]*?)\\s*-->"
## Words written and struck inside a line, the words after the mark written beside them: group 1 the struck words.
const STRUCK := "<!--\\s*struck\\s*:\\s*([^>]*?)\\s*-->"
## The pen's ink from here on: group 1 its name ([method ink_of]).
const COLOR := "<!--\\s*color\\s*:\\s*([^>]*?)\\s*-->"
## Words written and never said inside a line: the unspoken mark inside a written paragraph - group 1 its words - kept in
## the line between UNSAID_OPEN and UNSAID_CLOSE, characters no script holds, written ([method _written]: none of them
## said) and taken out of everything the voice is given.
const UNSAID := "<!--\\s*unspoken\\s*:\\s*([^>]*?)\\s*-->"
const UNSAID_OPEN := "\ue002"
const UNSAID_CLOSE := "\ue003"
## A pen each ink: the writer changes ink by putting down the pen in hand at its place by the pad (SWAP_DOWN, seconds) and
## picking up the other (SWAP_UP), the voice resting through it ([LetterPart]).
const SWAP_DOWN := 1.0
const SWAP_UP := 1.6
const SWAP := SWAP_DOWN + SWAP_UP
## A passage the writer thinks and does not write: a paragraph in single asterisks, whole.
const THOUGHT := "^\\*(?!\\*)([^*]*[^*\\s])\\*$"
## The rest before a paragraph's pen comes down, and before a strike, a tap and an unspoken line.
const LEAD := 0.35
## A strike through one line.
const STRIKE := 0.55
## The writer decides before striking: the pen done and the voice done, this long with the pen held still over the line
## (seconds) - or the mark's own number, `<!-- strike: 4 -->`, held to [constant DECIDE_MOST].
const DECIDE := 3.0
const DECIDE_MOST := 30.0
## The page lies blank a moment first: the voice rests this long (seconds) before its first word, and nothing is written
## before it, while the camera comes in over the empty pad ([LetterPart]).
const BLANK_PAGE := 4.0
## A picture clears before the letter goes on: it fades out from just after the passage's last word, and the voice rests
## until it is gone, so what the pen does next is seen from its start ([LetterPart]) - unless another picture comes up
## over it there. Every fade, in, out and from one picture into the next, is this long (seconds).
const IMAGE_AFTER := 0.1
const IMAGE_FADE := 2.5
## A tap: how long the pen is turned over and tapping, and the rest the voice leaves for it before it
## goes on (the taps run on under the next words).
const TAP := 2.4
const TAP_HOLD := 1.0
## A point lingers: a point in a thought - at a sketch or at whoever watches - is held this long (seconds) after its
## sentence is said, the voice resting through it ([LetterPart]: the pen on what it points at, the camera there).
const POINT_LINGER := 3.0
## A page turned between two lines: the pen goes off the pad, the sheet goes over, the pen comes back
## ([DeskPart]'s turn, [constant DeskKit.PARK_CLEAR] and the turn itself).
const TURN_REST := DeskScript.TURN + 1.3
## The pen ahead of the voice: each word written while the voice says the one this many words before it - and where the
## voice must wait for the pen (a new paragraph, a turn, a dense sentence) until a sentence's first that many words are on
## the page, its last said no more than OVERTAKE before it is written.
const AHEAD_WORDS := 2
const OVERTAKE := 0.6
## A drawing dashed off: a sketch with more ink than its words leave time for at the desk's quickest ([constant
## DeskScript.MAX_PACE]) is drawn quicker, up to DRAW_QUICKEST the hand's pace, to be done DRAW_TAIL (seconds) after them
## ([method draw_pace]).
const DRAW_QUICKEST := 7.0
const DRAW_TAIL := 1.5
## A sketch drawn alone, the voice waiting it out: done in this long (seconds), or at the hand's pace if that is sooner
## ([method drawn_alone]) - unless its mark says how long, `<!-- sketch (10s): ... -->`, which it then takes, the words
## over it or not ([method drawn_in_of]).
const DRAW_ALONE := 5.0
## A sketch's own time in its mark's brackets: group 1 the seconds (as a timed hesitation writes them).
const DRAWN_IN := "^([0-9]*\\.?[0-9]+)\\s*(?:s|secs?|seconds)?$"
## The pen at its quickest, against the hand's own pace ([constant Handwriting.PACE]): past a quick voice's 180 words a
## minute, so the pen keeps with the voice it has.
const QUICKEST := 2.5
## A voice this quick a word inside a sentence (the chapter's is about 0.45), for the rests the voice is written:
## the pen keeps to the voice's own times whatever they are.
const READ_WORD := 0.45
## A sentence's end: its stop, and any quote or bracket closing after it.
const SENTENCE_END := "[.?!…][\"'’”)\\]]*$"
## ...and any mark the voice pauses at - a stop, a comma, a semicolon, a colon, a dash: a page that ends on one is
## turned with the voice waiting ([method _voice_text]).
const PAUSE_END := "[.?!…,;:—–][\"'’”)\\]]*$"
## A line's return to the margin, at the least (seconds) - [LetterPart]'s pen, and the walk's guess of it.
const RETURN := 0.28
## The page, as the pad's: the first line's baseline (a rule below the pad's first) and how far a line may
## run (px).
const FIRST_LINE := DeskScript.FIRST_RULE + DeskScript.RULE
## Rules left empty under a sketch before the writing goes on.
const UNDER_SKETCH := 1.0
## A drawing that opens a page waits for the camera (seconds after the turn; the action's `settle`, which [DeskPart]'s
## plan and the voice's rests both read): the turn is seen wide, and [LetterPart]'s camera comes in on the drawing from
## its middle.
const DRAW_SETTLE := 1.5
const LINE_W := DeskScript.PW - DeskScript.RIGHT - DeskScript.TEXT_X
## A struck line is crossed through this high: the share of the hand's body above the baseline.
const STRIKE_H := 20.0
## Where a rest goes inside a paragraph while its voice text is made (a turn's, a sentence's beat): a
## character no script holds, put back as the rest once the voice's own marks are taken out round it.
const HOLD_AT := "\ue000"
## Where an ink changes inside a word: a character no script holds, splitting the word there into two pieces written with
## no space between ([method _written]'s `glued`), never said.
const GLUE := "\ue001"


static func _rx(pattern: String) -> RegEx:
	return Manuscript._rx(pattern)


## Is [param body] a letter? Every text can be one - a letter is prose - so this is only whether it has
## words to write.
static func is_letter(body: String) -> bool:
	return not Manuscript.unspoken(Manuscript.strip_frontmatter(body)).strip_edges().is_empty()


## The id a part of a sketch carries in its SVG, from the words a point says it with ("the figure on
## the bed" -> "the-figure-on-the-bed").
static func part_id(words: String) -> String:
	var s := _rx("[^a-z0-9]+").sub(words.to_lower().strip_edges(), "-", true)
	return s.trim_prefix("-").trim_suffix("-")


## How long the writer decides before a strike: the mark's own number of seconds ([param arg], from
## `<!-- strike: 4 -->`), else [constant DECIDE].
static func decide_of(arg: String) -> float:
	var a := arg.strip_edges().trim_suffix("s").strip_edges()
	return clampf(a.to_float(), 0.0, DECIDE_MOST) if a.is_valid_float() else DECIDE


## The sketches of [param body], in order: `[{key, prompt, said, parts}]` - the key its description's ([method
## Manuscript.image_key]), what is said while it is drawn (its paragraph, as [method parse] finds it), the parts each point
## at it names ([method part_id] of each): what an agent is handed to draw it.
static func sketches(body: String) -> Array:
	var out: Array = []
	var cur: Dictionary = {}
	var said_next := false
	for b in blocks(body):
		var blk: Dictionary = b
		var kind := String(blk["kind"])
		if kind == "sketch":
			cur = {"key": Manuscript.image_key(String(blk["arg"])), "prompt": String(blk["arg"]), "said": "",
				"parts": []}
			out.append(cur)
			said_next = true
		elif kind == "para" and not cur.is_empty():
			var text := String(blk["text"])
			if said_next and not _words(text).is_empty():
				cur["said"] = Manuscript.unspoken(text).strip_edges()
				said_next = false
			for m in _rx(POINT).search_all(text):
				var t := _target(m.get_string(1))
				if String(t["at"]) == "sketch" and not String(t["part"]).is_empty() \
						and not (cur["parts"] as Array).has(String(t["part"])):
					(cur["parts"] as Array).append(String(t["part"]))
		elif kind != "para":
			said_next = false
	return out


## The pictures of [param body] as the painter is handed them ([IllustrationPanel]): its image marks, each pinned to the
## screen (`(screen)`: a letter shows every picture over the whole frame, so it is painted wide), and no sketch (the pen's,
## never painted). A picture's key is its words', so the format finds the painting whatever it was pinned to.
static func pictures_only(body: String) -> String:
	var out := _rx("<!--\\s*sketch\\s*(?:\\([^)]*\\))?\\s*:[\\s\\S]*?-->").sub(body, "", true)
	return _rx("<!--\\s*image\\s*(?:\\(\\s*\\w+\\s*\\))?\\s*:").sub(out, "<!-- image (screen):", true)


## What a point points at: `{at, part}` - "sketch" (the last one; `part` the id of the piece named),
## "camera", or whatever else was written, which the pen leaves be.
static func _target(arg: String) -> Dictionary:
	var a := arg.strip_edges()
	var head := a.get_slice(",", 0).strip_edges().to_lower()
	var rest := a.substr(a.find(",") + 1).strip_edges() if a.contains(",") else ""
	return {"at": head, "part": part_id(rest)}


## The letter in blocks: each own-line mark `{kind, arg}` (kind one of strike, tap, still, page, image_end, unspoken,
## sketch, image; an image's and a sketch's `placement` what its brackets say, a sketch's its time) and each paragraph
## `{kind: "para", text}` - a comment over several lines read as one line, any other own-line comment a note that ends
## the paragraph and is dropped.
static func blocks(body: String) -> Array:
	# words said a way (`[words]{terms}`) are the delivery round them: a voice mark, never words the pen writes
	var src := Manuscript.delivered_as_marks(Manuscript.strip_frontmatter(body))
	var out: Array = []
	for b in ScriptGrammar.blocks(src, ScriptGrammar.grammar("", LetterScript)):
		match String(b["kind"]):
			"mark":
				var verb := String(b["verb"])
				out.append({"kind": {"newpage": "page", "/image": "image_end"}.get(verb, verb), "arg": String(b["arg"])})
			"heard":
				pass
			_:
				out.append(b)
	return out


## The marks a letter reads on their own line ([method ScriptGrammar.verbs]), its voice comments - kept in the paragraph round
## them, with its speaker cues - and an image or a sketch on its own line ([method classify]).
const MARKS := {"strike": "on_strike", "tap": "on_tap", "still": "on_still", "new page": "on_page",
	"/image": "on_image_end", "unspoken": "on_unspoken", "color": "on_color"}
const BLOCKS := {"image": "on_image", "sketch": "on_sketch", "para": "on_para"}
const VOICE := ["hesitation", "delivery", "speaker", "point"]
const IN_PARA := ["voice", "speaker"]


## An image or a sketch on its own line: `{kind, arg, placement}` (what its brackets say), {} for any other line.
static func classify(s: String) -> Dictionary:
	var p := _rx("^\\s*<!--\\s*(image|sketch)\\s*(?:\\(\\s*([^)]*?)\\s*\\))?\\s*:\\s*((?:(?!-->)[\\s\\S])*?)\\s*-->\\s*$").search(s)
	if p == null:
		return {}
	return {"kind": p.get_string(1), "arg": p.get_string(3).strip_edges(), "placement": p.get_string(2)}


## Is paragraph [param text] a thought - in italics, whole, the marks in it aside?
static func is_thought(text: String) -> bool:
	return _rx(THOUGHT).search(Manuscript.unspoken(text).strip_edges()) != null


## A paragraph's spoken words, normalized - what the voice says of it ([method ScriptWalk.words_of]), its voiced words.
static func _words(text: String) -> PackedStringArray:
	return ScriptWalk.words_of(_voiced(text))


## [param text] as the voice is given it: words written and never said ([constant UNSAID]) out, and the splits of words
## an ink changes in ([constant GLUE]).
static func _voiced(text: String) -> String:
	if not text.contains(UNSAID_OPEN) and not text.contains(GLUE):
		return text
	# with the space before them, so a stop after them is the last word's ("morning.", never "morning .") and the
	# sentence's own marks they end on kept: `<!-- unspoken: mourning. -->` still ends the sentence it is in
	return _rx("\\s*" + UNSAID_OPEN + "[^" + UNSAID_CLOSE + "]*?([.,;:!?…]*)" + UNSAID_CLOSE).sub(text, "$1", true) \
		.replace(GLUE, "")


## The written words of paragraph [param text]: `[{text, emph, spoken, at}]` - each word as the hand writes it (marks out,
## emphasis's asterisks off and the word underlined instead), the index among the paragraph's spoken words it is, -1 for
## one the voice does not say (a dash alone), and where it begins in [param text], for a rest to be put before it.
static func _written(text: String) -> Array:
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
		for s in spans:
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
		var n := TabletScript.norm(bare)
		var said := not n.is_empty() and not quiet
		out.append({"text": bare, "emph": on, "spoken": spoken if said else -1, "at": at, "glued": glued})
		if said:
			spoken += 1
	return out


## The walk. [param seed]: the hand's unsteadiness. [param hand]: which hand writes it ([Handwriting]). [param svgs]: a
## sketch's key -> its SVG (one not drawn yet is left off the page, and its paragraph is only said). [param lengths] and
## [param sizes]: a drawing's id -> its drawing time and typeset record, as [method DeskScript.parse] takes them. Returns:
##   actions   - the pen's, in [DeskPart]'s shape (each with an `id`, "" for what puts no ink down) and the words'
##               order: a line `pad-text` (its `strokes` the hand's schedule, `span` its spoken words, `k` 1), a
##               sketch `draw` (`drawn_in` its mark's own time, when it says one), a `strike` per struck line, a
##               `point` (in a paragraph the pen is not busy with), a `tap` (`target` desk or pad)
##   spans     - what the camera and the screen follow, by spoken word (`from` to `to`, exclusive):
##               `image` (`key`, `prompt`, `blend` when it comes up over the picture before it,
##               `after_hesitation` when a hesitation stands between the word before it and its mark), `still`,
##               `thought`, `camera` (a point at whoever watches)
##   spoken    - PackedStringArray: every spoken word, normalized
##   speakable - the text the voice reads
##   ignored   - the points the pen could not make (it was writing or drawing then), for the log
##   pauses    - the spoken words a hesitation follows (on a line of its own, or in a written paragraph): the writer
##               stops there too ([LetterPart])
static func parse(body: String, seed := 1, svgs: Dictionary = {}, lengths: Dictionary = {},
		sizes: Dictionary = {}, hand := Handwriting.DEFAULT) -> Dictionary:
	var st := _Letter.new()
	st.seed = seed
	st.svgs = svgs
	st.lengths = lengths
	st.hand = hand
	st.pens = pens_of(body)
	st.voice.append({"hold": BLANK_PAGE, "act": -1})
	var g := ScriptGrammar.grammar("", LetterScript)
	# words said a way (`[words]{terms}`) are the delivery round them: a voice mark, never words the pen writes
	ScriptGrammar.each_block(ScriptGrammar.blocks(Manuscript.delivered_as_marks(Manuscript.strip_frontmatter(body)), g), g, st)
	var actions := st.actions
	var spans := st.spans
	var voice := st.voice
	var spoken := st.spoken
	if st.pending >= 0:
		var w := _drawn(actions[st.pending])
		voice.append({"hold": w, "act": -1, "pen": w})
	for s in spans:
		if int((s as Dictionary)["to"]) < 0:
			s["to"] = spoken.size()
	_keep_with(actions, spans)
	actions = lay_out(actions, sizes, hand)
	var first_pen := 0
	for a in actions:
		if (a as Dictionary).has("ink"):
			first_pen = st.pens.find(String(a["ink"]))
			break
	return {"actions": actions, "spans": spans, "spoken": spoken, "ignored": st.ignored, "pauses": st.pauses,
		"pens": st.pens, "first_pen": first_pen,
		"speakable": _voice_text(voice, actions, spans)}


## What [method parse]'s walk keeps as it goes ([method ScriptGrammar.each_block]): what it was handed, what it has made, and
## the block being walked as [method before_block] read it.
class _Letter:
	extends RefCounted
	var seed := 1
	var svgs := {}
	var lengths := {}
	var hand := Handwriting.DEFAULT
	var actions: Array = []
	var spans: Array = []
	var voice: Array = []            # in order: {hold, act} (a rest, and the action it is for) or {para, base}
	var spoken := PackedStringArray()
	var ignored := PackedStringArray()
	var pending := -1                # a sketch being drawn (its action), what comes after it not reached yet: -1 for none
	var last_sketch := -1
	var last_para: Array = []        # the lines of the paragraph last written
	var image := {}
	var still := {}
	var new_page := false
	var line_n := 0
	var pauses: Array = []           # the spoken words a hesitation follows, where the writer stops too
	var pens := PackedStringArray()
	var ink := ""                    # the ink the letter asks for now ([constant COLOR])
	var held := -1                   # the pen in hand (pens' index), -1 before the first is picked up
	var text := ""                   # the block's words, its struck runs and inline marks read ([method _marked])
	var cuts: Array = []             # ...where the writer stops in it
	var ink_to := ""                 # ...the ink it ends in
	var said := PackedStringArray()  # ...its spoken words
	var thought: Dictionary = {}     # the voice's entry for a thought paragraph, where a point's linger rests


## Each block before its handler ([method ScriptGrammar.each_block]): words struck inside a written line are its words, written
## and said, and a color mark in one changes the pen there (where each run of them ends, and each change, is a cut); a
## paragraph with nothing to say is the voice's alone (a hesitation on a line of its own) and goes no further. A sketch is drawn
## where its mark is: what comes after it waits for the pen (the voice silent while it draws), but a thought, which needs no
## pen, is thought while it draws (one with a point in it needs the pen, and waits).
static func before_block(st: _Letter, blk: Dictionary, _bi: int) -> bool:
	var kind := String(blk["kind"])
	st.text = String(blk.get("text", ""))
	st.cuts = []
	st.ink_to = st.ink
	if kind == "para" and not is_thought(st.text) and (_rx(STRUCK).search(st.text) != null
			or _rx(COLOR).search(st.text) != null or _rx(UNSAID).search(st.text) != null):
		var un := _marked(st.text, st.ink)
		st.text = String(un["text"])
		st.cuts = un["cuts"]
		st.ink = String(un["first"])
		st.ink_to = String(un["last"])
	elif kind == "para":
		st.ink_to = _ink_after(st.text, st.ink)
	st.said = _words(st.text) if kind == "para" else PackedStringArray()
	st.thought = {}
	if kind == "para" and st.said.is_empty():
		st.ink = st.ink_to
		st.voice.append({"para": st.text, "base": st.spoken.size()})      # a hesitation on a line of its own
		if st.spoken.size() > 0 and _rx(Manuscript.HESITATION).search(st.text) != null:
			st.pauses.append(st.spoken.size() - 1)
		return false
	if st.pending >= 0 and not (kind == "para" and is_thought(st.text) and _rx(POINT).search(st.text) == null):
		var w := _drawn(st.actions[st.pending])
		st.voice.append({"hold": w, "act": -1, "pen": w})
		st.pending = -1
	return true


## `<!-- strike -->` ([constant MARKS]): the writer decides, then crosses out every line of the paragraph last written.
static func on_strike(st: _Letter, blk: Dictionary, _bi: int) -> void:
	var decide := decide_of(String(blk["arg"]))
	if not st.last_para.is_empty():
		st.held = _hold_pen(st.actions, st.voice, st.held, st.pens.find(st.ink), st.spoken.size())
	for li in st.last_para:
		var wait := decide if li == st.last_para[0] else 0.0
		st.voice.append({"hold": wait + STRIKE, "act": st.actions.size(), "pen": wait + STRIKE, "sync": true})
		st.actions.append({"kind": "strike", "id": "", "of": int(li), "write": STRIKE, "dur": STRIKE,
			"after": st.spoken.size(), "span": 0, "decide": wait, "ink": st.pens[st.held]})
	st.last_para = []


## `<!-- color: red -->` on its own line ([constant MARKS]): the ink from here on.
static func on_color(st: _Letter, blk: Dictionary, _bi: int) -> void:
	st.ink = ink_of(String(blk["arg"]))


## `<!-- tap -->` ([constant MARKS]): the pen's top tapped on the pad, or on the desk.
static func on_tap(st: _Letter, blk: Dictionary, _bi: int) -> void:
	var where := String(blk["arg"]).to_lower()
	st.voice.append({"hold": TAP_HOLD, "act": st.actions.size(), "pen": TAP, "sync": true})
	st.actions.append({"kind": "tap", "id": "", "target": "desk" if where == "desk" else "pad",
		"write": TAP, "dur": TAP_HOLD, "after": st.spoken.size(), "span": 0})


## `<!-- still -->` ([constant MARKS]): the camera dead still to the next written line, the pen off the page for it and kept
## off it until the voice is past it.
static func on_still(st: _Letter, _blk: Dictionary, _bi: int) -> void:
	st.still = {"kind": "still", "from": st.spoken.size(), "to": -1}
	st.spans.append(st.still)
	st.voice.append({"hold": 0.0, "act": -1, "sync": true, "still": true})


## `<!-- new page -->` ([constant MARKS]): the next writing starts a page of its own.
static func on_page(st: _Letter, _blk: Dictionary, _bi: int) -> void:
	st.new_page = true


## An image on its own line ([method classify]): a picture over the whole screen from the word after it. One straight after
## another's passage comes up over it: nothing between to see the page for, and no rest for the page to come back.
static func on_image(st: _Letter, blk: Dictionary, _bi: int) -> void:
	var blend := false
	if not st.image.is_empty() and int(st.image["to"]) < 0:
		st.image["to"] = st.spoken.size()
		blend = st.spoken.size() > int(st.image["from"])
	elif not st.image.is_empty() and int(st.image["to"]) == st.spoken.size() and st.spoken.size() > int(st.image["from"]) \
			and bool((st.voice.back() as Dictionary).get("image_end", false)):
		st.voice.pop_back()
		blend = true
	st.image = {"kind": "image", "key": Manuscript.image_key(String(blk["arg"])),
		"prompt": String(blk["arg"]), "from": st.spoken.size(), "to": -1, "blend": blend,
		"after_hesitation": st.pauses.has(st.spoken.size() - 1)}
	st.spans.append(st.image)


## `<!-- /image -->` ([constant MARKS]): the picture's passage ends, and the voice rests while it fades.
static func on_image_end(st: _Letter, _blk: Dictionary, _bi: int) -> void:
	if not st.image.is_empty() and int(st.image["to"]) < 0:
		st.image["to"] = st.spoken.size()
		st.voice.append({"hold": IMAGE_AFTER + IMAGE_FADE, "act": -1, "image_end": true})


## A sketch on its own line ([method classify]): drawn where the mark is, once it has been drawn ([param st]'s `svgs`).
static func on_sketch(st: _Letter, blk: Dictionary, _bi: int) -> void:
	var key := Manuscript.image_key(String(blk["arg"]))
	var svg := String(st.svgs.get(key, ""))
	if svg.is_empty():
		return
	var act := {"kind": "draw", "key": key, "span": 0, "about": 0, "tail": 0.0,
		"after": st.spoken.size(), "page_break": st.new_page}
	act.merge(DeskScript.item("draw", svg), true)
	act["write"] = float(st.lengths.get(String(act["id"]), DeskScript.estimate(svg)))
	var told := drawn_in_of(String(blk.get("placement", "")))
	if told > 0.0:
		act["drawn_in"] = told
	act["dur"] = LEAD + _drawn(act)
	st.new_page = false
	st.held = _hold_pen(st.actions, st.voice, st.held, st.pens.find(st.ink), st.spoken.size())
	act["ink"] = st.pens[st.held]
	st.pending = st.actions.size()
	st.last_sketch = st.pending
	st.voice.append({"hold": LEAD, "act": st.pending, "sync": true})
	st.actions.append(act)


## `<!-- unspoken: Dear Ink, -->` on its own line ([constant MARKS]): written and not said, the voice waiting while the pen
## writes it.
static func on_unspoken(st: _Letter, blk: Dictionary, _bi: int) -> void:
	st.held = _hold_pen(st.actions, st.voice, st.held, st.pens.find(st.ink), st.spoken.size())
	var from := st.actions.size()
	for la in _lay_para(String(blk["arg"]), st.spoken.size(), st.seed, st.line_n, st.new_page, st.hand):
		var a: Dictionary = la
		a["span"] = 0
		a["ink"] = st.pens[st.held]
		a["dur"] = LEAD + float(a["write"])
		st.voice.append({"hold": LEAD + float(a["write"]), "act": st.actions.size(), "pen": LEAD + float(a["write"]),
			"sync": true})
		st.actions.append(a)
		st.line_n += 1
	st.new_page = false
	st.last_para = range(from, st.actions.size())
	if not st.still.is_empty() and int(st.still["to"]) < 0:
		st.still["to"] = st.spoken.size()


## A paragraph: a thought as a sketch is drawn (said, the pen drawing across its words), a thought (said, never written), or
## written - line by line, stopping at each struck run and change of ink - and then the points in it.
static func on_para(st: _Letter, _blk: Dictionary, _bi: int) -> void:
	var text := st.text
	var said := st.said
	var cuts := st.cuts
	var actions := st.actions
	var voice := st.voice
	var spans := st.spans
	var base := st.spoken.size()
	var busy := true             # the pen writes or draws through it: no point in it
	if st.pending >= 0:
		# a thought as the sketch is drawn: said, never written, the pen drawing across its words
		var s: Dictionary = actions[st.pending]
		s["dur"] = LEAD
		s["after"] = base
		s["span"] = said.size()
		voice.append({"para": text, "base": base, "pen": float(s["write"]), "sync": true})
		if s.has("drawn_in"):
			voice.back()["drawn_in"] = s["drawn_in"]
		st.pending = -1
	elif is_thought(text):
		spans.append({"kind": "thought", "from": base, "to": base + said.size()})
		voice.append({"para": text, "base": base})
		st.thought = voice.back()
		busy = false
		if _rx(POINT).search(text) != null and not String(_target(_rx(POINT).search(text).get_string(1))["at"]) == "camera":
			voice.back()["sync"] = true
	else:
		var struck: Array = []
		var lines := _lay_para(text, base, st.seed, st.line_n, st.new_page, st.hand, cuts, struck)
		st.new_page = false
		st.last_para = []
		st.held = _hold_pen(actions, voice, st.held, st.pens.find(st.ink), st.spoken.size())
		# a struck run ends its part of the paragraph: said and written up to it, the writer decides, the pen crosses those
		# words out, and the rest is the paragraph's next part, written on beside them - and so does a change of ink, the
		# writer putting one pen down and picking up the other there
		var ws := _written(text)
		var part_lines: Array = []
		var part_at := 0             # where the part begins in the text
		var part_base := base
		for li in lines.size():
			st.last_para.append(actions.size())
			part_lines.append(actions.size())
			var line_i := actions.size()
			(lines[li] as Dictionary)["ink"] = st.pens[st.held]
			actions.append(lines[li])
			st.line_n += 1
			var c := int((lines[li] as Dictionary).get("cut", -1))
			if c < 0:
				continue
			var at_word := int((cuts[c] as Dictionary)["at"])
			var next_said := at_word
			while next_said < ws.size() and int((ws[next_said] as Dictionary)["spoken"]) < 0:
				next_said += 1
			var end := int((ws[next_said] as Dictionary)["at"]) if next_said < ws.size() else text.length()
			_voice_part(voice, actions, text.substr(part_at, end - part_at), part_base, part_lines)
			var said_to := base
			for wi in at_word:
				if int((ws[wi] as Dictionary)["spoken"]) >= 0:
					said_to += 1
			var first := true
			for sk in struck:
				if int((sk as Dictionary)["cut"]) != c:
					continue
				var wait := DECIDE if first else 0.0
				first = false
				voice.append({"hold": wait + STRIKE, "act": actions.size(), "pen": wait + STRIKE, "sync": true})
				actions.append({"kind": "strike", "id": "", "of": line_i - li + int(sk["line"]),
					"x0": float(sk["x0"]), "x1": float(sk["x1"]), "write": STRIKE, "dur": STRIKE,
					"after": said_to, "span": 0, "decide": wait, "ink": st.pens[st.held]})
			st.held = _hold_pen(actions, voice, st.held, st.pens.find(String(cuts[c]["ink"])), said_to)
			part_lines = []
			part_at = end
			part_base = said_to
		_voice_part(voice, actions, text.substr(part_at), part_base, part_lines)
		for m in _rx(Manuscript.HESITATION).search_all(text):
			var before := _words(text.substr(0, m.get_start())).size()
			if before > 0:
				st.pauses.append(base + before - 1)
		if not st.still.is_empty() and int(st.still["to"]) < 0:
			st.still["to"] = base
	# the points in it: at the word after the mark, held to its sentence's end - and in a thought, lingered on past it
	# ([constant POINT_LINGER]): the voice rests at the next sentence, or after the paragraph
	var linger_after := false
	for m in _rx(POINT).search_all(text):
		var t := _target(m.get_string(1))
		var rest := text.substr(m.get_end())
		var stop := _rx("[.?!](?=[*_\\s]|$)").search(rest)
		var after := base + _words(text.substr(0, m.get_start())).size()
		var span := maxi(1, _words(rest.substr(0, stop.get_end()) if stop != null else rest).size())
		var linger := POINT_LINGER if not st.thought.is_empty() else 0.0
		if String(t["at"]) == "camera":
			spans.append({"kind": "camera", "after": after, "span": span, "from": after,
				"to": after + span, "linger": linger})
		elif busy:
			var ignored := st.ignored
			ignored.append(m.get_string().strip_edges())
			st.ignored = ignored
			linger = 0.0
		else:
			actions.append({"kind": "point", "id": "", "target": String(t["at"]), "part": String(t["part"]),
				"of": st.last_sketch if String(t["at"]) == "sketch" else -1, "after": after,
				"span": span, "write": 0.0, "dur": 0.0, "tail": 0.0, "linger": linger})
		if linger > 0.0:
			var k := after + span - base
			if k < said.size():
				var rests: Dictionary = st.thought.get_or_add("rests", {})
				rests[k] = maxf(float(rests.get(k, 0.0)), linger)
			else:
				linger_after = true
	if linger_after:
		voice.append({"hold": POINT_LINGER, "act": -1})
	var spoken := st.spoken
	spoken.append_array(said)
	st.spoken = spoken
	st.ink = st.ink_to


## The voice's text from [param voice] (what [method parse] gathered, in order): each paragraph's words with the voice's
## own marks, one rest between two - the rests the pen asked for summed, a page's turn among them where [param actions]'
## layout turned one for a silent thing - and inside a written paragraph a rest at a sentence's start where the voice
## waits for the pen to be ahead, but never at or after a page turned inside the paragraph.
##
## The pen and the voice are followed through the letter together, as [LetterPart]'s plan follows them: the voice a
## [constant READ_WORD] a word; the pen line after line, each word as the voice says the one [constant AHEAD_WORDS] before
## it and never quicker than [constant QUICKEST] its ink's own time, each line begun no sooner than the last's end and a
## return ([constant RETURN]) - nor, after a thought, a still or the blank page, than the voice gets there, nor, for a line
## a page turns for, than the voice has read the page and the page is turned. At each sentence's start the voice waits
## until the pen at its quickest can be ahead of it there ([method _ahead], the words' times on the page by their lines'
## `ends`). A page turned inside a paragraph is waited for where the page ends on a mark ([constant PAUSE_END]: a stop, a
## comma, a dash), the writer turning the page being the pause there, as between two paragraphs; but a sentence it breaks
## is read on to its end, and the voice then waits for the pen before the next sentence. A paragraph's first line the
## voice is waited for at is handed that rest (`gate` "voice", `gate_rest`), and a line a page turns for is marked
## ("turn"): [LetterPart] begins them as the voice gets there. Before what needs the pen free (`sync`: a strike, a tap, a
## drawing, an unspoken line, a point in a thought, a still) the voice waits until it is. Under a picture ([param spans]'
## images) the voice reads on and the pen keeps up with it, as the desk's does, unseen.
static func _voice_text(voice: Array, actions: Array, spans: Array) -> String:
	var turns := {}                  # spoken index -> the rest: a drawing said from there turns a page
	for a in actions:
		var act: Dictionary = a
		if bool(act.get("turn", false)) and int(act.get("span", 0)) > 0 and String(act["kind"]) != "pad-text":
			turns[int(act["after"])] = TURN_REST + float(act.get("settle", 0.0))
	var speak := PackedStringArray()
	var hold := 0.0
	var tv := 0.0                    # where the voice is
	var tp := 0.0                    # when the pen is free
	var gated := true                # the next written paragraph waits for the voice to get to it (the blank page first)
	var said0 := {}                  # a spoken word -> when the voice begins it (the written paragraphs')
	for v in voice:
		var e: Dictionary = v
		if bool(e.get("sync", false)) and tp > tv + 0.05:
			hold += tp - tv
			tv = tp
		if bool(e.get("still", false)):
			gated = true
		if e.has("hold"):
			var h := float(e["hold"])
			var ai := int(e.get("act", -1))
			if ai >= 0 and bool((actions[ai] as Dictionary).get("turn", false)) \
					and int((actions[ai] as Dictionary).get("span", 0)) == 0:
				h += TURN_REST + float((actions[ai] as Dictionary).get("settle", 0.0))
			tp = maxf(tp, tv) + float(e.get("pen", 0.0)) + (h - float(e["hold"]))
			hold += h
			tv += h
			continue
		var text := String(e["para"])
		var base := int(e["base"])
		var n := _words(text).size()
		var inner := {}                  # a spoken word of the paragraph -> the rest before it
		var lines: Array = e.get("lines", [])
		var pictured := _pictured(base, spans)
		if not lines.is_empty() and not pictured:
			var w_end := {}              # a spoken word of the paragraph -> when it is on the page
			var li := 0
			var t_word := tv
			var points := _beats(text).keys()
			points.append(0)
			for l in lines:
				var line: Dictionary = actions[int(l)]
				if bool(line.get("turn", false)):
					points.append(int(line["after"]) - base)
			points.sort()
			var at := 0
			var paused := _paused(text)
			var read_on := {}            # a turned line's first word the voice reads on through: the page broke its sentence
			while at < points.size():
				var p := int(points[at])
				var q := n
				while at < points.size() and int(points[at]) == p:
					at += 1
				if at < points.size():
					q = int(points[at])
				# the pen's lines as far as this stretch's last word, as soon as they can be at its quickest -
				# how long the voice must wait for it
				var fresh: Array = []        # [line, the soonest it can begin]
				var soonest := tp
				while li < lines.size() and int((actions[int(lines[li])] as Dictionary)["after"]) - base < q:
					var line: Dictionary = actions[int(lines[li])]
					var k0 := int(line["after"]) - base
					var begin := soonest + RETURN
					line["gate"] = ""
					if bool(line.get("turn", false)):
						begin = maxf(begin, t_word + TURN_REST)
						line["gate"] = "turn"
						if k0 > 0 and not paused.has(k0):
							read_on[k0] = true
					elif li == 0 and gated:
						begin = maxf(begin, tv)
						line["gate"] = "voice"
					var ends: PackedFloat32Array = line.get("ends", PackedFloat32Array())
					for j in int(line["span"]):
						w_end[k0 + j] = begin + (ends[j] if j < ends.size() else float(line["write"])) / QUICKEST
					soonest = begin + float(line["write"]) / QUICKEST
					fresh.append([line, begin])
					li += 1
				var head := mini(p + AHEAD_WORDS - 1, q - 1)
				var wait := _ahead(t_word, float(w_end.get(head, t_word)), float(w_end.get(q - 1, t_word)), q - 1 - p)
				if p == 0:
					hold += wait
					if not fresh.is_empty() and String((fresh[0][0] as Dictionary)["gate"]) == "voice":
						(fresh[0][0] as Dictionary)["gate_rest"] = wait
				elif read_on.has(p):
					# a sentence a page breaks is read on to its end: the pen comes back behind the voice, and the voice
					# waits for it at the next sentence (or paragraph) if it must
					wait = 0.0
				elif wait > 0.0:
					inner[p] = float(inner.get(p, 0.0)) + wait
				for k in range(p, q):
					said0[base + k] = t_word + wait + float(k - p) * READ_WORD
				# ...and as the pen does write them: each word while the voice says the one AHEAD_WORDS before it,
				# never quicker than its quickest
				for f in fresh:
					var line: Dictionary = f[0]
					var first := int(line["after"]) - AHEAD_WORDS
					var last := int(line["after"]) + int(line["span"]) - 1 - AHEAD_WORDS
					var begin := maxf(maxf(float(f[1]), tp + RETURN), float(said0.get(first, -INF)))
					tp = maxf(begin + float(line["write"]) / QUICKEST, float(said0.get(last, -INF)) + READ_WORD)
				t_word += wait + float(q - p) * READ_WORD
			gated = false
			if hold > 0.005:
				speak.append("<!-- action-hold: %s -->" % String.num(hold, 2))
			hold = 0.0
			tv = t_word
		else:
			if turns.has(base):
				hold += float(turns[base])
				tv += float(turns[base])
				tp = maxf(tp, tv)
			if hold > 0.005:
				speak.append("<!-- action-hold: %s -->" % String.num(hold, 2))
			hold = 0.0
			var said_from := tv
			if not lines.is_empty():
				var t_word := tv
				for l in lines:
					var line: Dictionary = actions[int(l)]
					var words_end := t_word + float(int(line["span"])) * READ_WORD
					var begin := maxf(tp + RETURN, t_word - 0.2)
					tp = maxf(begin + float(line["write"]) / DeskScript.MAX_PACE, words_end)
					t_word = words_end
				tv = t_word
			else:
				for k in range(1, n):
					if turns.has(base + k):
						inner[k] = float(turns[base + k])
				var rests: Dictionary = e.get("rests", {})
				for k in rests:
					inner[int(k)] = float(inner.get(int(k), 0.0)) + float(rests[k])
				var resting := 0.0
				for k in inner:
					resting += float(inner[k])
				tv += float(n) * READ_WORD + resting
				var work := float(e.get("pen", 0.0))
				if work > 0.0:
					var takes := drawn_alone(work, float(e["drawn_in"])) if e.has("drawn_in") \
						else work / draw_pace(work, float(n) * READ_WORD)
					tp = maxf(maxf(tp, said_from) + takes, tv)
				elif n > 0 and is_thought(text):
					gated = true
		var voiced := CardReading._voice_marks(_hold_before(text, inner) if not inner.is_empty() else text)
		for k in _sorted_keys(inner):
			var cut := voiced.find(HOLD_AT)
			if cut < 0:
				break
			voiced = voiced.substr(0, cut) + "<!-- action-hold: %s -->" % String.num(float(inner[k]), 2) \
				+ voiced.substr(cut + HOLD_AT.length())
		if not voiced.is_empty():
			speak.append(voiced)
	if hold > 0.005:
		speak.append("<!-- action-hold: %s -->" % String.num(hold, 2))
	return "\n\n".join(speak)


## How long the voice waits, come to a stretch at [param tv] that the pen has written its first [constant AHEAD_WORDS]
## words of by [param head] and its last of by [param last], [param words] words on: until those first words are on the
## page, and its last is said no more than [constant OVERTAKE] before it is written.
static func _ahead(tv: float, head: float, last: float, words: int) -> float:
	var w := maxf(head + 0.1 - tv, last - OVERTAKE - (tv + float(words) * READ_WORD))
	return w if w > 0.05 else 0.0


## How fast a sketch is drawn, against the hand's pace: [param work] seconds of ink at the hand's own, to be done
## [constant DRAW_TAIL] after the [param said] seconds of its words - never slower than the desk's quickest, which a
## drawing with room is drawn at, nor quicker than [constant DRAW_QUICKEST] ([LetterPart] draws one as slowly as the
## next line leaves it time for).
static func draw_pace(work: float, said: float) -> float:
	return clampf(work / maxf(said + DRAW_TAIL, 0.1), DeskScript.MAX_PACE, DRAW_QUICKEST)


## How long a sketch drawn alone takes, the voice waiting it out: its [param work] seconds of ink at the hand's own pace
## while that is done within [param most] (its mark's own time, else [constant DRAW_ALONE]), else that long, never quicker
## than [constant DRAW_QUICKEST] the hand's pace - the rest the voice is given, and what [LetterPart] draws it in.
static func drawn_alone(work: float, most := DRAW_ALONE) -> float:
	return work / clampf(work / maxf(most, 0.01), 1.0, DRAW_QUICKEST)


## How long sketch action [param act] takes drawn alone ([method drawn_alone]), told its time or not.
static func _drawn(act: Dictionary) -> float:
	return drawn_alone(float(act["write"]), float(act.get("drawn_in", DRAW_ALONE)))


## A sketch's own time from what its mark's brackets say ([param arg]: `10s` of `<!-- sketch (10s): ... -->`, also `10`,
## `12.5 seconds`) - the most it takes to draw, its words over it or not ([method drawn_alone]) - else 0.0, the sketch
## then drawn alone in [constant DRAW_ALONE] at the most, or dashed off over its words ([method draw_pace]).
static func drawn_in_of(arg: String) -> float:
	var m := _rx(DRAWN_IN).search(arg.strip_edges().to_lower())
	return maxf(m.get_string(1).to_float(), 0.0) if m != null else 0.0


## Is the paragraph whose first spoken word is [param base] read under a picture ([param spans]' images)?
static func _pictured(base: int, spans: Array) -> bool:
	for s in spans:
		var sp: Dictionary = s
		if String(sp["kind"]) == "image" and base >= int(sp["from"]) and base < int(sp["to"]):
			return true
	return false


## The sentences of paragraph [param text] after its first: their first spoken words (the indices among the paragraph's
## spoken words) - where the voice may wait for the pen ([method _voice_text]).
static func _beats(text: String) -> Dictionary:
	var out := {}
	var ended := false
	for w in _written(text):
		var k := int((w as Dictionary)["spoken"])
		if k < 0:
			continue
		if ended:
			out[k] = true
		ended = _rx(SENTENCE_END).search(String(w["text"])) != null
	return out


## The words of paragraph [param text] after a mark the voice may pause at ([constant PAUSE_END]): their spoken indices -
## where a page turned is waited for ([method _voice_text]).
static func _paused(text: String) -> Dictionary:
	var out := {}
	var after := false
	for w in _written(text):
		var k := int((w as Dictionary)["spoken"])
		if k < 0:
			after = after or _rx(PAUSE_END).search(String(w["text"])) != null
			continue
		if after:
			out[k] = true
		after = _rx(PAUSE_END).search(String(w["text"])) != null
	return out


## [param d]'s keys, smallest first.
static func _sorted_keys(d: Dictionary) -> Array:
	var keys := d.keys()
	keys.sort()
	return keys


## [param text] (a paragraph) with a rest's mark before each of its spoken words [param rests] (their
## indices among its words, the keys), where a sentence begins or a turned line does.
static func _hold_before(text: String, rests: Dictionary) -> String:
	var cuts: Array = []
	for w in _written(text):
		if rests.has(int((w as Dictionary)["spoken"])):
			cuts.append(int(w["at"]))
	cuts.reverse()
	var out := text
	for c in cuts:
		out = out.substr(0, int(c)) + HOLD_AT + " " + out.substr(int(c))
	return out


## A color mark's ink as the letter keeps it: "" the desk's own ("default", or nothing), else its name lower-cased
## ([NotebookLayout.ink_color] reads it).
static func ink_of(arg: String) -> String:
	var k := arg.strip_edges().to_lower()
	return "" if k in ["", "default"] else k


## The pens [param body] writes with, scanned before anything is written: the desk's own first, then each ink its color
## marks name, in the order they first do - every one lying by the pad from the start ([LetterPart]).
static func pens_of(body: String) -> PackedStringArray:
	var out := PackedStringArray([""])
	for m in _rx(COLOR).search_all(Manuscript.strip_frontmatter(body)):
		var k := ink_of(m.get_string(1))
		if not out.has(k):
			out.append(k)
	return out


## The ink in force after [param text], begun in [param ink]: its last color mark's, else [param ink].
static func _ink_after(text: String, ink: String) -> String:
	for m in _rx(COLOR).search_all(text):
		ink = ink_of(m.get_string(1))
	return ink


## [param text] (a written paragraph) begun in [param ink], with each `<!-- struck: words -->` made its words and each
## color mark read: `{text, cuts, first, last}` - a cut `{at, struck, ink}` where the writer stops (the written word after
## it, [method _written]'s count; how many words before it were struck; the ink after it), `first` the ink of its first
## word, `last` the ink it ends in. A color mark straight after a struck run is that run's cut: the writer strikes with
## the pen in hand, then changes it. One before any word is the paragraph's own; one after the last is left for whatever
## is written next.
static func _marked(text: String, ink: String) -> Dictionary:
	var out := ""
	var at := 0
	var cuts: Array = []
	var first := ink
	var cur := ink
	for m in _rx(STRUCK + "|" + COLOR + "|" + UNSAID).search_all(text):
		out += text.substr(at, m.get_start() - at)
		at = m.get_end()
		var before := _written(out).size()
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
			var after := _written(out).size()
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
	var n := _written(out).size()
	while not cuts.is_empty() and int((cuts.back() as Dictionary)["at"]) >= n and int(cuts.back()["struck"]) == 0:
		cuts.pop_back()
	return {"text": out, "cuts": cuts, "first": first, "last": cur}


## A part of a written paragraph, to the voice ([method parse]: the parts between where the writer stops): [param part] of
## its text, its first word said [param base], its lines [param lines] - said as a paragraph is, or with nothing in it to
## say (a stop in another ink, words written and never said) the pen's alone, the voice resting while its lines are written
## as for an unspoken line, the rests either side of it one.
static func _voice_part(voice: Array, actions: Array, part: String, base: int, lines: Array) -> void:
	var said := _voiced(part)
	if not _words(said).is_empty() or said.contains("<!--"):
		voice.append({"para": said, "base": base, "lines": lines})
		return
	var w := 0.0
	for li in lines:
		w += float((actions[int(li)] as Dictionary).get("write", 0.0))
	if w > 0.0:
		voice.append({"hold": LEAD + w, "act": int(lines[0]), "pen": LEAD + w, "sync": true})


## The pen in hand for ink [param want] ([param pens]' index): [param held] as it is, or the pen there is to change to - a
## `swap` action ([constant SWAP]) and the voice's rest for it put in, after spoken word [param after]. The first pen asked
## for is the one picked up at the start, with no swap. Returns the pen held after.
static func _hold_pen(actions: Array, voice: Array, held: int, want: int, after: int) -> int:
	if held < 0 or held == want:
		return want
	voice.append({"hold": SWAP, "act": actions.size(), "pen": SWAP, "sync": true})
	actions.append({"kind": "swap", "id": "", "pen": want, "from": held, "write": SWAP, "dur": SWAP, "after": after,
		"span": 0})
	return want


## The lines of a paragraph: [param text] cut into lines as the page's width allows ([constant LINE_W]), each a `pad-text`
## action with the [param hand]'s strokes - laid on the page by [method lay_out], the first marked `para` (a rule is left
## empty above it). [param base] is the paragraph's first spoken word, [param n] the letter's line count so far (each
## line's hand is salted by its place), [param page_break] whether its first line starts a page.
##
## At a cut ([param cuts], [method _marked]) the line ends - with the struck words, if it struck any - marked `cut`, the
## cut's index - and the next goes on beside them on the same rule (`cont`, `cont_x` px along it), unless its first word
## will not fit there; [param struck] is handed, for each line a struck run crosses, `{cut, line, x0, x1}` (px along that
## line, its local index).
static func _lay_para(text: String, base: int, seed: int, n: int, page_break: bool, hand: String,
		cuts: Array = [], struck: Array = []) -> Array:
	var out: Array = []
	var cur: Array = []
	var x := 0.0
	var from_x := 0.0                # where the line being built begins, along its rule
	var sp := Handwriting.space(hand) * DeskScript.PX_PER_PT
	var ends := {}                   # a written word's index after a struck run -> the cut's index
	for c in cuts.size():
		ends[int((cuts[c] as Dictionary)["at"])] = c
	var placed: Array = []           # every word laid: [local line, x0, x1]
	var said := 0                    # the spoken words laid before the line being built
	var ws := _written(text)
	for wi in ws.size():
		var w: Dictionary = ws[wi]
		var adv := Handwriting.advance(String(w["text"]), hand) * DeskScript.PX_PER_PT
		if bool(w.get("glued", false)) and x > 0.0:
			x -= sp
			if cur.is_empty():
				from_x = x
		if x + adv > LINE_W and (not cur.is_empty() or from_x > 0.0):
			if not cur.is_empty():
				out.append(_line_of(cur, base, seed, n + out.size(), hand, from_x, -1, said))
				said += _said_in(cur)
			cur = []
			x = 0.0
			from_x = 0.0
		cur.append(w)
		placed.append([out.size(), x - from_x, x - from_x + adv])
		x += adv + sp
		if ends.has(wi + 1):
			var c := int(ends[wi + 1])
			var runs := {}
			for k in range(wi + 1 - int((cuts[c] as Dictionary)["struck"]), wi + 1):
				var pl: Array = placed[k]
				var r: Array = runs.get(int(pl[0]), [float(pl[1]), float(pl[2])])
				runs[int(pl[0])] = [minf(float(r[0]), float(pl[1])), maxf(float(r[1]), float(pl[2]))]
			for li in runs:
				struck.append({"cut": c, "line": int(li), "x0": float(runs[li][0]), "x1": float(runs[li][1])})
			out.append(_line_of(cur, base, seed, n + out.size(), hand, from_x, c, said))
			said += _said_in(cur)
			cur = []
			from_x = x
	if not cur.is_empty():
		out.append(_line_of(cur, base, seed, n + out.size(), hand, from_x, -1, said))
	if not out.is_empty():
		(out[0] as Dictionary)["page_break"] = page_break
		(out[0] as Dictionary)["para"] = true
	return out


## A line of [method _lay_para]'s: [method _line_action], going on along its rule from [param from_x] px (`cont`),
## and ending a struck run [param cut] (`cut`; -1 none) - one with no word in it said (a stop written in another
## ink) after the [param said] words said before it in its paragraph.
static func _line_of(words: Array, base: int, seed: int, n: int, hand: String, from_x: float, cut: int,
		said := 0) -> Dictionary:
	var act := _line_action(words, base, seed, n, hand)
	if int(act["span"]) == 0:
		act["after"] = base + said
	if from_x > 0.0:
		act["cont"] = true
		act["cont_x"] = from_x
	if cut >= 0:
		act["cut"] = cut
	return act


## How many of [param words] ([method _written]'s) are said.
static func _said_in(words: Array) -> int:
	var k := 0
	for w in words:
		if int((w as Dictionary)["spoken"]) >= 0:
			k += 1
	return k


## One line's action: its words written by the [param hand] ([Handwriting]), timed by [method Ink.schedule].
static func _line_action(words: Array, base: int, seed: int, n: int, hand: String) -> Dictionary:
	var texts := PackedStringArray()
	var emph: Array = []
	var first := -1
	var said := 0
	for w in words:
		texts.append(String((w as Dictionary)["text"]))
		emph.append(bool(w["emph"]))
		if int(w["spoken"]) >= 0:
			said += 1
			if first < 0:
				first = int(w["spoken"])
	var salt := "line-%d" % n
	var written := Handwriting.line(texts, emph, seed, salt, hand)
	var sched := Ink.schedule(written["strokes"], seed, Handwriting.PACE)
	# when each spoken word is on the page, seconds into the line: its last stroke's end (a word drawn with none, the one
	# before's) - what the voice is held behind ([method _voice_text])
	var done := {}
	for st in sched["strokes"]:
		done[int((st as Dictionary).get("k", 0))] = maxf(float(done.get(int(st.get("k", 0)), 0.0)), float(st["t1"]))
	var ends := PackedFloat32Array()
	var last := 0.0
	for wi in words.size():
		last = maxf(last, float(done.get(wi, last)))
		if int((words[wi] as Dictionary)["spoken"]) >= 0:
			ends.append(last)
	return {"kind": "pad-text", "id": "l%d-%s" % [n, (" ".join(texts) + salt + hand).sha256_text().substr(0, 8)],
		"text": " ".join(texts), "strokes": sched, "write": float(sched["length"]), "ends": ends,
		"after": base + maxi(first, 0), "span": said, "about": 0, "tail": 0.0, "dur": 0.0,
		"w_pt": float(written["width"])}


## A sketch stays on the page with what is said about it: each `draw` in [param actions] is told how many lines are
## written after it before the last point at it, or before the end of a still after it (`keep`: rows, a paragraph's empty
## rule above it among them), and [method lay_out] starts it on a page of its own when they would not fit under it.
static func _keep_with(actions: Array, spans: Array) -> void:
	for di in actions.size():
		var d: Dictionary = actions[di]
		if String(d["kind"]) != "draw":
			continue
		var upto := -1                   # the last spoken word it must be seen through
		for pi in actions.size():
			var p: Dictionary = actions[pi]
			if String(p["kind"]) == "point" and int(p.get("of", -1)) == di:
				upto = maxi(upto, int(p["after"]))
		var next_draw := INF
		for j in range(di + 1, actions.size()):
			if String((actions[j] as Dictionary)["kind"]) == "draw":
				next_draw = float(int((actions[j] as Dictionary)["after"]))
				break
		for s in spans:
			var sp: Dictionary = s
			if String(sp["kind"]) == "still" and int(sp["from"]) >= int(d["after"]) and float(sp["from"]) < next_draw:
				upto = maxi(upto, int(sp["to"]))
		var n := 0
		for j in range(di + 1, actions.size()):
			var a: Dictionary = actions[j]
			if String(a["kind"]) == "pad-text" and int(a["after"]) < upto:
				n += 2 if n > 0 and bool(a.get("para", false)) else 1
		d["keep"] = n


## Where each action goes on the page ([method DeskScript.lay_out]'s, for a letter's lines, in [param hand]): a line on the
## next rule - a paragraph's first a rule further, under a line of the paragraph before it - a sketch centered half a rule
## below what is above it, a page turned where the next line or drawing would run off the foot (or where the letter asks
## for a new page), `turn` on what starts it. A strike stands on the page of what it crosses out; a point on the page it is
## made over, which may no longer hold what it names ([method DeskPart.target_box]). Pure: a function of the actions and
## the typeset drawings.
static func lay_out(actions: Array, sizes: Dictionary, hand := Handwriting.DEFAULT) -> Array:
	var out: Array = []
	var page := 0
	var y := FIRST_LINE - DeskScript.RULE       # the last baseline used
	var bottom := y                             # how far down the page is written
	var started := false                        # anything on this page yet
	var under_text := false                     # ...and the last of it a line of writing
	var foot := DeskScript.PH - DeskScript.FOOT
	for a in actions:
		var act: Dictionary = (a as Dictionary).duplicate()
		act["i"] = out.size()
		act["page"] = page
		act["turn"] = false
		match String(act["kind"]):
			"pad-text":
				var gap := DeskScript.RULE if under_text and bool(act.get("para", false)) else 0.0
				var base := _snap_rule(maxf(y + DeskScript.RULE, bottom + Handwriting.ascent_px(hand) * 0.8) + gap)
				var x := DeskScript.TEXT_X
				if bool(act.get("cont", false)) and started and under_text:
					# beside the words struck: on the same rule, from where they end ([method _lay_para])
					base = y
					x += float(act.get("cont_x", 0.0))
				elif started and (bool(act.get("page_break", false)) or base + Handwriting.descent_px(hand) > foot):
					page += 1
					act["turn"] = true
					base = FIRST_LINE
				act["page"] = page
				act["at"] = Vector2(x, base)
				act["k"] = 1.0
				act["w"] = float(act.get("w_pt", 0.0)) * DeskScript.PX_PER_PT
				act["h"] = STRIKE_H
				act["d"] = Handwriting.descent_px(hand) * 0.5
				y = base
				bottom = base + Handwriting.descent_px(hand) * 0.6
				started = true
				under_text = true
			"draw":
				var r: Dictionary = sizes.get(String(act["id"]), {})
				if r.is_empty():
					r = DeskScript.figure_size(String(act.get("tex", "")))
				var w := float(r.get("w", 200.0)) * DeskScript.PX_PER_PT
				var h := float(r.get("h", 100.0)) * DeskScript.PX_PER_PT
				var d := float(r.get("d", 0.0)) * DeskScript.PX_PER_PT
				var room := DeskScript.PW - DeskScript.RIGHT - DeskScript.TEXT_X
				var k := minf(1.0, room / w) if w > 0.0 else 1.0
				var top := bottom + DeskScript.RULE * 0.5
				# the lines kept with it: the first lands up to a rule and a half under it past the rule left empty, each next a
				# rule on
				var keep := int(act.get("keep", 0))
				var kept := (float(keep) + 1.0 + UNDER_SKETCH) * DeskScript.RULE + Handwriting.descent_px(hand) if keep > 0 \
					else 0.0
				var fresh := FIRST_LINE - DeskScript.RULE * 0.5 + (h + d) * k + kept <= foot
				if started and (bool(act.get("page_break", false)) or top + (h + d) * k > foot
						or (fresh and top + (h + d) * k + kept > foot)):
					page += 1
					act["turn"] = true
					act["settle"] = DRAW_SETTLE
					top = FIRST_LINE - DeskScript.RULE * 0.5
				act["page"] = page
				act["at"] = Vector2(DeskScript.TEXT_X + maxf(0.0, (room - w * k) * 0.5), top + h * k)
				act["k"] = k
				act["w"] = w * k
				act["h"] = h * k
				act["d"] = d * k
				bottom = top + (h + d) * k + DeskScript.RULE * (0.25 + UNDER_SKETCH)
				y = _snap_rule(bottom) - DeskScript.RULE
				started = true
				under_text = false
			"strike":
				var of := int(act.get("of", -1))
				act["page"] = int((out[of] as Dictionary)["page"]) if of >= 0 and of < out.size() else page
		out.append(act)
	return out


## The first rule at or below [param y].
static func _snap_rule(y: float) -> float:
	return DeskScript._snap_rule(y)


## [param body] as the voice reads it.
static func speakable(body: String, seed := 1, svgs: Dictionary = {}, lengths: Dictionary = {},
		sizes: Dictionary = {}, hand := Handwriting.DEFAULT) -> String:
	return String(parse(body, seed, svgs, lengths, sizes, hand)["speakable"])


## How long [param body] runs when it is read (seconds, the bookends aside): every spoken word at
## [constant DeskScript.SAID_WORD] and every rest the letter asks the voice for.
static func runtime(body: String, seed := 1, svgs: Dictionary = {}, lengths: Dictionary = {},
		sizes: Dictionary = {}, hand := Handwriting.DEFAULT) -> float:
	var parsed := parse(body, seed, svgs, lengths, sizes, hand)
	var t := float((parsed["spoken"] as PackedStringArray).size()) * DeskScript.SAID_WORD
	for m in _rx("<!--\\s*action-hold\\s*:\\s*([0-9.]+)\\s*-->").search_all(String(parsed["speakable"])):
		t += float(m.get_string(1))
	return t


## The sketches' drawing times from the ink step's records ([param records], id -> record) in the hand of [param seed],
## glyphs no hand has traced from [param fonts] (the answer's `fonts`): what [method parse] takes as `lengths` (the
## records themselves are its `sizes`).
static func lengths_of(records: Dictionary, seed: int, fonts: Dictionary = {}) -> Dictionary:
	var out := {}
	for id in records:
		var got := Ink.strokes_of(records[id], seed, fonts)
		out[id] = float(Ink.schedule(got["strokes"], seed)["length"])
	return out


## The ink step's answer ([param ink], `{items}`) as records by id: the ones TeX set.
static func records_of(ink: Variant) -> Dictionary:
	var out := {}
	if ink is Dictionary:
		for r in (ink as Dictionary).get("items", []):
			if r is Dictionary and bool((r as Dictionary).get("ok", false)):
				out[String((r as Dictionary)["id"])] = r
	return out


## The items the ink step lays out: each sketch's drawing, from [param svgs] (key -> SVG), as [method DeskScript.item]
## makes a `draw` mark's.
static func items(body: String, svgs: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	for s in sketches(body):
		var svg := String(svgs.get(String((s as Dictionary)["key"]), ""))
		if svg.is_empty():
			continue
		var it := DeskScript.item("draw", svg)
		if not seen.has(String(it["id"])):
			seen[String(it["id"])] = true
			out.append(it)
	return out

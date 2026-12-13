extends RefCounted
class_name WrittenScript

## WrittenScript - a script written by hand as it is read aloud, as the voice reads it and the pen writes it: every paragraph put
## on the page a line at a time ([HandLines]), the pen a word or two ahead of the voice and the voice waiting where it cannot be
## ([PenWaits]), each thing laid down the ruled page ([RuledFill]). What is inside a paragraph is [WrittenWords]'s. The rest is
## marks:
##
##     *A paragraph in italics, whole.*        a thought: said, never written - the writer stops and thinks it,
##                                             the pen lifted.
##     <!-- strike -->, <!-- strike: 4 -->     the writer stops, decides (a few seconds; the mark's own number of
##                                             them), then crosses out the paragraph last written, every line of it.
##     like <!-- struck: morning --> mourning   inside a written line: the struck words written and said, then the
##                                             writer stops to decide (`decide`), the pen crosses out those
##                                             words alone and writes the words after the mark beside them, on the
##                                             same rule.
##     <!-- color: red -->, <!-- color: default -->
##                                             the pen's ink from here on - a name of [constant HandLayout.INKS],
##                                             a hex color, or the pen's own: the writer puts the pen in hand down
##                                             and picks up that ink's ([constant PenPlan.SWAP]; a pen each ink the script
##                                             uses lies by the pad from the start, [method WrittenWords.pens_of]). Inside a
##                                             written line the line stops there and goes on beside it in the new ink.
##     <!-- unspoken: Dear Ink, -->            written and not said: the voice waits while the pen writes it. Inside
##                                             a written line, words written in it and never said ([constant
##                                             WrittenWords.UNSAID]): `like <!-- struck: morning --> <!-- unspoken: mourning. -->`
##                                             says "like morning."
##     <!-- sketch: what it shows -->          a drawing the pen makes on the page where the mark is - an agent draws
##                                             it from the words as SVG ([SketchStep]), TeX's figure reader lays it
##                                             out - the voice waiting for the pen before the next written words (a
##                                             big one dashed off, [method PenPlan.drawn_alone]); a rule is left empty under
##                                             it ([RuledFill]'s `below`). A thought right after it (no point in
##                                             it) is thought while it is drawn. Not drawn yet, nothing is.
##     <!-- sketch (10s): what it shows -->    the same, drawn in at most that many seconds: the pen paced to take
##                                             that long where it has more ink, its own pace where less ([method
##                                             drawn_in_of]).
##     <!-- point: sketch -->, <!-- point: sketch, the dot on its own -->
##                                             inside speech: at the next word the pen points at the last sketch, or
##                                             at the part of it so described (the agent names that part, [method
##                                             part_id]) - in a thought held a while (`linger`) past its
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
## One walk, two readers: [method parse] gives the spoken words the page follows the voice by, the pen's actions anchored to them,
## the spans the camera and the pictures follow, and the text the voice reads ([member speakable]) with its rests
## (`<!-- action-hold: S -->`), from the same numbers. How long the writer stops for each mark, and the sheet, are a definition's
## ([How], [constant SCHEMA]). Pure. Test: tests/world/written_script_unit.gd, tests/legacy/bespoke/letter_check.gd.

const SCHEMA := {"type": "record", "fields": {
	"sheet": {"type": "key", "default": "legal", "label": "Sheet", "blurb": "The sheet it is written on ([Pad], `data/pads/`)."},
	"fill": {"type": "map", "fields": RuledFill.SCHEMA["fields"], "default": {}, "label": "Page",
		"blurb": "How what is written goes down the sheet."},
	"lead": {"type": "seconds", "max": 5.0, "default": 0.35, "label": "Pen down",
		"blurb": "The voice's rest for the pen to come down, before a drawing and a line it does not say."},
	"strike": {"type": "seconds", "max": 5.0, "default": 0.55, "label": "Strike", "blurb": "A line crossed out."},
	"decide": {"type": "seconds", "max": 30.0, "default": 3.0, "label": "Decides",
		"blurb": "...the pen held still over it first this long, where its mark does not say (`<!-- strike: 4 -->`)."},
	"tap": {"type": "seconds", "max": 10.0, "default": 2.4, "label": "Tap", "blurb": "The pen turned over and tapped."},
	"tap_hold": {"type": "seconds", "max": 10.0, "default": 1.0, "label": "...the voice",
		"blurb": "...of which the voice rests this long, the taps running on under its next words."},
	"linger": {"type": "seconds", "max": 20.0, "default": 3.0, "label": "Lingers",
		"blurb": "A point in a thought is held this long past its sentence, the voice resting."},
	"clears": {"type": "seconds", "max": 10.0, "default": 0.1, "label": "Picture clears",
		"blurb": "A picture begins to fade this long after its passage's last word, the voice resting till it is gone."}}}

## The longest a strike's own mark may have the writer decide (seconds).
const DECIDE_MOST := 30.0
## What a drawing's item is marked by ([method WorkInk.item]): the hand wavers by it, so it is never renamed.
const ITEM := "p"
## A point inside speech: group 1 what it points at.
const POINT := "<!--\\s*point\\s*:\\s*([^>]*?)\\s*-->"
## A sketch's own time in its mark's brackets: group 1 the seconds (as a timed hesitation writes them).
const DRAWN_IN := "^([0-9]*\\.?[0-9]+)\\s*(?:s|secs?|seconds)?$"


## What a definition says of it ([constant SCHEMA]), read once.
class How:
	extends RefCounted
	var sheet := Pad.page("legal")
	var fill := {}
	var lead := 0.35
	var strike := 0.55
	var decide := 3.0
	var tap := 2.4
	var tap_hold := 1.0
	var linger := 3.0
	var clears := 0.1

	func _init(row: Dictionary = {}) -> void:
		var r: Dictionary = Schema.filled(row, SCHEMA)
		sheet = Pad.page(String(r["sheet"]))
		fill = r["fill"]
		lead = float(r["lead"])
		strike = float(r["strike"])
		decide = float(r["decide"])
		tap = float(r["tap"])
		tap_hold = float(r["tap_hold"])
		linger = float(r["linger"])
		clears = float(r["clears"])


static func _rx(pattern: String) -> RegEx:
	return Manuscript._rx(pattern)


## The id a part of a sketch carries in its SVG, from the words a point says it with ("the figure on
## the bed" -> "the-figure-on-the-bed").
static func part_id(words: String) -> String:
	var s := _rx("[^a-z0-9]+").sub(words.to_lower().strip_edges(), "-", true)
	return s.trim_prefix("-").trim_suffix("-")


## How long the writer decides before a strike: the mark's own number of seconds ([param arg], from
## `<!-- strike: 4 -->`), else [param unsaid].
static func decide_of(arg: String, unsaid: float) -> float:
	var a := arg.strip_edges().trim_suffix("s").strip_edges()
	return clampf(a.to_float(), 0.0, DECIDE_MOST) if a.is_valid_float() else unsaid


## The sketches of [param body], in order: `[{key, prompt, said, parts}]` - the key its description's ([method
## Manuscript.image_key]), what is said while it is drawn (its paragraph, as [method parse] finds it), the parts each point
## at it names ([method part_id] of each): what an agent is handed to draw it.
static func sketches(body: String) -> Array:
	var out: Array = []
	var cur: Dictionary = {}
	var said_next := false
	for blk: Dictionary in blocks(body):
		var kind := String(blk["kind"])
		if kind == "sketch":
			cur = {"key": Manuscript.image_key(String(blk["arg"])), "prompt": String(blk["arg"]), "said": "",
				"parts": []}
			out.append(cur)
			said_next = true
		elif kind == "para" and not cur.is_empty():
			var text := String(blk["text"])
			if said_next and not WrittenWords.said(text).is_empty():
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
## screen (`(screen)`: every one is shown over the whole frame, so it is painted wide), and no sketch (the pen's,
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


## The script in blocks: each own-line mark `{kind, arg}` (kind one of strike, tap, still, page, image_end, unspoken,
## sketch, image; an image's and a sketch's `placement` what its brackets say, a sketch's its time) and each paragraph
## `{kind: "para", text}` - a comment over several lines read as one line, any other own-line comment a note that ends
## the paragraph and is dropped.
static func blocks(body: String) -> Array:
	# words said a way (`[words]{terms}`) are the delivery round them: a voice mark, never words the pen writes
	var src := Manuscript.delivered_as_marks(Manuscript.strip_frontmatter(body))
	var out: Array = []
	for b: Variant in ScriptGrammar.blocks(src, ScriptGrammar.grammar("", WrittenScript)):
		match String(b["kind"]):
			"mark":
				var verb := String(b["verb"])
				out.append({"kind": {"newpage": "page", "/image": "image_end"}.get(verb, verb), "arg": String(b["arg"])})
			"heard":
				pass
			_:
				out.append(b)
	return out


## The marks read on their own line ([method ScriptGrammar.verbs]), the voice's comments - kept in the paragraph round them, with
## its speaker cues - and a picture or a sketch on its own line ([method classify]).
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


## The walk. [param seed]: the hand's unsteadiness. [param hand]: which hand writes it ([Handwriting]). [param svgs]: a sketch's
## key -> its SVG (one not drawn yet is left off the page, and its paragraph is only said). [param lengths] and [param sizes]: a
## drawing's id -> its drawing time and typeset record ([method WorkInk.lengths_of], [method WorkInk.records_of]). Returns:
##   actions   - the pen's, in order, each with an `id` ("" for what puts no ink down) and its place ([RuledFill]): a line
##               `pad-text` (its `strokes` the hand's schedule, `span` its spoken words), a sketch `draw` (`drawn_in` its mark's
##               own time, when it says one), a `strike` per struck line, a `swap` of pens, a `point` (in a paragraph the pen is
##               not busy with), a `tap` (`target` desk or pad)
##   spans     - what the camera and the screen follow, by spoken word (`from` to `to`, exclusive): `image` (`key`, `prompt`,
##               `blend` when it comes up over the picture before it, `after_hesitation` when a hesitation stands between the
##               word before it and its mark), `still`, `thought`, `camera` (a point at whoever watches)
##   spoken    - PackedStringArray: every spoken word, normalized
##   speakable - the text the voice reads
##   ignored   - the points the pen could not make (it was writing or drawing then), for the log
##   pauses    - the spoken words a hesitation follows: the writer stops there too
##   pens, first_pen - the inks it is written in ([method WrittenWords.pens_of]), and which is in hand first
static func parse(body: String, seed := 1, svgs: Dictionary = {}, lengths: Dictionary = {},
		sizes: Dictionary = {}, hand := Handwriting.DEFAULT, how: How = null) -> Dictionary:
	var st := Walk.new()
	st.how = how if how != null else How.new()
	st.seed = seed
	st.svgs = svgs
	st.lengths = lengths
	st.hand = hand
	st.pens = WrittenWords.pens_of(body)
	st.voice.append({"hold": PenPlan.BLANK_PAGE, "act": -1})
	var g := ScriptGrammar.grammar("", WrittenScript)
	# words said a way (`[words]{terms}`) are the delivery round them: a voice mark, never words the pen writes
	ScriptGrammar.each_block(ScriptGrammar.blocks(Manuscript.delivered_as_marks(Manuscript.strip_frontmatter(body)), g), g, st)
	if st.pending >= 0:
		st.wait_for_drawing()
	for s: Dictionary in st.spans:
		if int(s["to"]) < 0:
			s["to"] = st.spoken.size()
	_keep_with(st.actions, st.spans)
	var actions := RuledFill.new(st.how.sheet, st.how.fill, hand).lay(st.actions, sizes)
	var first_pen := 0
	for a: Dictionary in actions:
		if a.has("ink"):
			first_pen = st.pens.find(String(a["ink"]))
			break
	return {"actions": actions, "spans": st.spans, "spoken": st.spoken, "ignored": st.ignored, "pauses": st.pauses,
		"pens": st.pens, "first_pen": first_pen, "speakable": PenWaits.text(st.voice, actions, st.spans)}


## What [method parse]'s walk keeps as it goes ([method ScriptGrammar.each_block]): what it was handed, what it has made, and
## the block being walked as [method before_block] read it.
class Walk:
	extends RefCounted
	var how: How
	var seed := 1
	var svgs := {}
	var lengths := {}
	var hand := Handwriting.DEFAULT
	var actions: Array = []
	var spans: Array = []
	var voice: Array = []            # what the voice is handed, in order ([PenWaits])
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
	var ink := ""                    # the ink asked for now ([constant WrittenWords.COLOR])
	var held := -1                   # the pen in hand (pens' index), -1 before the first is picked up
	var text := ""                   # the block's words, its struck runs and inline marks read ([method WrittenWords.marked])
	var cuts: Array = []             # ...where the writer stops in it
	var ink_to := ""                 # ...the ink it ends in
	var said := PackedStringArray()  # ...its spoken words
	var thought: Dictionary = {}     # the voice's entry for a thought paragraph, where a point's linger rests

	## The voice waits out the sketch being drawn, nothing said over it.
	func wait_for_drawing() -> void:
		var act: Dictionary = actions[pending]
		var takes := PenPlan.drawn_alone(float(act["write"]), float(act.get("drawn_in", PenPlan.DRAW_ALONE)))
		voice.append({"hold": takes, "act": -1, "pen": takes})
		pending = -1

	## The pen for ink [param want] in hand, after spoken word [param after]: changed for it (a `swap`, [constant PenPlan.SWAP],
	## the voice resting through it) where another is held. The first asked for is the one picked up at the start.
	func take_pen(want: String, after: int) -> void:
		var to := pens.find(want)
		if held >= 0 and held != to:
			voice.append({"hold": PenPlan.SWAP, "act": actions.size(), "pen": PenPlan.SWAP, "sync": true})
			actions.append({"kind": "swap", "id": "", "pen": to, "from": held, "write": PenPlan.SWAP, "dur": PenPlan.SWAP,
				"after": after, "span": 0})
		held = to

	## The writer decides [param wait] seconds, then crosses out action [param of] - or, [param along] not zero, that much of it
	## (px from its start to its end).
	func cross_out(of: int, wait: float, after: int, along := Vector2.ZERO) -> void:
		voice.append({"hold": wait + how.strike, "act": actions.size(), "pen": wait + how.strike, "sync": true})
		var act := {"kind": "strike", "id": "", "of": of, "write": how.strike, "dur": how.strike, "after": after, "span": 0,
			"decide": wait, "ink": pens[held]}
		if along != Vector2.ZERO:
			act["x0"] = along.x
			act["x1"] = along.y
		actions.append(act)

	## The lines of words [param words], the first of them spoken word [param base] ([method HandLines.lay]).
	func lines_of(words: String, base: int, at: Array = [], struck: Array = []) -> Array:
		var out := HandLines.lay(words, base, seed, line_n, new_page, hand, how.sheet.room(how.sheet.left), at, struck)
		new_page = false
		return out

	## A line written, in the ink in hand.
	func write_line(line: Dictionary) -> void:
		line["ink"] = pens[held]
		last_para.append(actions.size())
		actions.append(line)
		line_n += 1

	## The camera's still ends with what is written next.
	func end_still(at: int) -> void:
		if not still.is_empty() and int(still["to"]) < 0:
			still["to"] = at

	## A part of a written paragraph, to the voice: [param part] of its text, its first word said [param base], its lines [param
	## lines] - said as a paragraph is, or with nothing in it to say (a stop in another ink, words written and never said) the
	## pen's alone, the voice resting while its lines are written.
	func say_part(part: String, base: int, lines: Array) -> void:
		var words := WrittenWords.voiced(part)
		if not WrittenWords.said(words).is_empty() or words.contains("<!--"):
			voice.append({"para": words, "base": base, "lines": lines})
			return
		var w := 0.0
		for li: int in lines:
			w += float((actions[li] as Dictionary).get("write", 0.0))
		if w > 0.0:
			voice.append({"hold": how.lead + w, "act": int(lines[0]), "pen": how.lead + w, "sync": true})


## Each block before its handler ([method ScriptGrammar.each_block]): words struck inside a written line are its words, written
## and said, and a color mark in one changes the pen there (where each run of them ends, and each change, is a cut); a
## paragraph with nothing to say is the voice's alone (a hesitation on a line of its own) and goes no further. A sketch is drawn
## where its mark is: what comes after it waits for the pen (the voice silent while it draws), but a thought, which needs no
## pen, is thought while it draws (one with a point in it needs the pen, and waits).
static func before_block(st: Walk, blk: Dictionary, _bi: int) -> bool:
	var kind := String(blk["kind"])
	st.text = String(blk.get("text", ""))
	st.cuts = []
	st.ink_to = st.ink
	if kind == "para" and not WrittenWords.is_thought(st.text) and (_rx(WrittenWords.STRUCK).search(st.text) != null
			or _rx(WrittenWords.COLOR).search(st.text) != null or _rx(WrittenWords.UNSAID).search(st.text) != null):
		var un := WrittenWords.marked(st.text, st.ink)
		st.text = String(un["text"])
		st.cuts = un["cuts"]
		st.ink = String(un["first"])
		st.ink_to = String(un["last"])
	elif kind == "para":
		st.ink_to = WrittenWords.ink_after(st.text, st.ink)
	st.said = WrittenWords.said(st.text) if kind == "para" else PackedStringArray()
	st.thought = {}
	if kind == "para" and st.said.is_empty():
		st.ink = st.ink_to
		st.voice.append({"para": st.text, "base": st.spoken.size()})      # a hesitation on a line of its own
		if st.spoken.size() > 0 and _rx(Manuscript.HESITATION).search(st.text) != null:
			st.pauses.append(st.spoken.size() - 1)
		return false
	if st.pending >= 0 and not (kind == "para" and WrittenWords.is_thought(st.text) and _rx(POINT).search(st.text) == null):
		st.wait_for_drawing()
	return true


## `<!-- strike -->` ([constant MARKS]): the writer decides, then crosses out every line of the paragraph last written.
static func on_strike(st: Walk, blk: Dictionary, _bi: int) -> void:
	var wait := decide_of(String(blk["arg"]), st.how.decide)
	if not st.last_para.is_empty():
		st.take_pen(st.ink, st.spoken.size())
	for li: int in st.last_para:
		st.cross_out(li, wait, st.spoken.size())
		wait = 0.0
	st.last_para = []


## `<!-- color: red -->` on its own line ([constant MARKS]): the ink from here on.
static func on_color(st: Walk, blk: Dictionary, _bi: int) -> void:
	st.ink = WrittenWords.ink_of(String(blk["arg"]))


## `<!-- tap -->` ([constant MARKS]): the pen's top tapped on the page, or on what it lies on (`desk`).
static func on_tap(st: Walk, blk: Dictionary, _bi: int) -> void:
	var where := String(blk["arg"]).to_lower()
	st.voice.append({"hold": st.how.tap_hold, "act": st.actions.size(), "pen": st.how.tap, "sync": true})
	st.actions.append({"kind": "tap", "id": "", "target": "desk" if where == "desk" else "pad",
		"write": st.how.tap, "dur": st.how.tap_hold, "after": st.spoken.size(), "span": 0})


## `<!-- still -->` ([constant MARKS]): the camera dead still to the next written line, the pen off the page for it and kept
## off it until the voice is past it.
static func on_still(st: Walk, _blk: Dictionary, _bi: int) -> void:
	st.still = {"kind": "still", "from": st.spoken.size(), "to": -1}
	st.spans.append(st.still)
	st.voice.append({"hold": 0.0, "act": -1, "sync": true, "still": true})


## `<!-- new page -->` ([constant MARKS]): the next writing starts a page of its own.
static func on_page(st: Walk, _blk: Dictionary, _bi: int) -> void:
	st.new_page = true


## An image on its own line ([method classify]): a picture over the whole screen from the word after it. One straight after
## another's passage comes up over it: nothing between to see the page for, and no rest for the page to come back.
static func on_image(st: Walk, blk: Dictionary, _bi: int) -> void:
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
static func on_image_end(st: Walk, _blk: Dictionary, _bi: int) -> void:
	if not st.image.is_empty() and int(st.image["to"]) < 0:
		st.image["to"] = st.spoken.size()
		st.voice.append({"hold": st.how.clears + FramePictures.FADE, "act": -1, "image_end": true})


## A sketch on its own line ([method classify]): drawn where the mark is, once it has been drawn ([param st]'s `svgs`).
static func on_sketch(st: Walk, blk: Dictionary, _bi: int) -> void:
	var key := Manuscript.image_key(String(blk["arg"]))
	var svg := String(st.svgs.get(key, ""))
	if svg.is_empty():
		return
	var act := {"kind": "draw", "key": key, "span": 0, "about": 0, "tail": 0.0,
		"after": st.spoken.size(), "page_break": st.new_page}
	act.merge(WorkInk.item("draw", svg, ITEM), true)
	act["write"] = float(st.lengths.get(String(act["id"]), WorkInk.estimate(svg)))
	var told := drawn_in_of(String(blk.get("placement", "")))
	if told > 0.0:
		act["drawn_in"] = told
	act["dur"] = st.how.lead + PenPlan.drawn_alone(float(act["write"]), told if told > 0.0 else PenPlan.DRAW_ALONE)
	st.new_page = false
	st.take_pen(st.ink, st.spoken.size())
	act["ink"] = st.pens[st.held]
	st.pending = st.actions.size()
	st.last_sketch = st.pending
	st.voice.append({"hold": st.how.lead, "act": st.pending, "sync": true})
	st.actions.append(act)


## `<!-- unspoken: Dear Ink, -->` on its own line ([constant MARKS]): written and not said, the voice waiting while the pen
## writes it.
static func on_unspoken(st: Walk, blk: Dictionary, _bi: int) -> void:
	st.take_pen(st.ink, st.spoken.size())
	st.last_para = []
	for a: Dictionary in st.lines_of(String(blk["arg"]), st.spoken.size()):
		var takes := st.how.lead + float(a["write"])
		a["span"] = 0
		a["dur"] = takes
		st.voice.append({"hold": takes, "act": st.actions.size(), "pen": takes, "sync": true})
		st.write_line(a)
	st.end_still(st.spoken.size())


## A paragraph: a thought as a sketch is drawn (said, the pen drawing across its words), a thought (said, never written), or
## written ([method _write]) - and then the points in it, which a pen writing or drawing through it cannot make.
static func on_para(st: Walk, _blk: Dictionary, _bi: int) -> void:
	var base := st.spoken.size()
	var busy := true
	if st.pending >= 0:
		var s: Dictionary = st.actions[st.pending]
		s["dur"] = st.how.lead
		s["after"] = base
		s["span"] = st.said.size()
		var over := {"para": st.text, "base": base, "pen": float(s["write"]), "sync": true}
		if s.has("drawn_in"):
			over["drawn_in"] = s["drawn_in"]
		st.voice.append(over)
		st.pending = -1
	elif WrittenWords.is_thought(st.text):
		busy = false
		st.spans.append({"kind": "thought", "from": base, "to": base + st.said.size()})
		st.thought = {"para": st.text, "base": base}
		var point := _rx(POINT).search(st.text)
		if point != null and String(_target(point.get_string(1))["at"]) != "camera":
			st.thought["sync"] = true
		st.voice.append(st.thought)
	else:
		_write(st, base)
	_points(st, base, busy)
	st.spoken.append_array(st.said)
	st.ink = st.ink_to


## The walk's paragraph written, its first spoken word [param base]: line by line, in parts - a struck run ends one: said and
## written up to it, the writer decides, the pen crosses those words out, and the rest is written on beside them - and so does a
## change of ink, the writer putting one pen down and picking up the other there.
static func _write(st: Walk, base: int) -> void:
	var text := st.text
	var struck: Array = []
	var lines := st.lines_of(text, base, st.cuts, struck)
	st.last_para = []
	st.take_pen(st.ink, base)
	var ws := WrittenWords.written(text)
	var part: Array = []
	var part_at := 0             # where the part begins in the text
	var part_base := base
	for li in lines.size():
		var line: Dictionary = lines[li]
		part.append(st.actions.size())
		var line_i := st.actions.size()
		st.write_line(line)
		var c := int(line.get("cut", -1))
		if c < 0:
			continue
		var cut: Dictionary = st.cuts[c]
		var at_word := int(cut["at"])
		var next := at_word
		while next < ws.size() and int((ws[next] as Dictionary)["spoken"]) < 0:
			next += 1
		var end := int((ws[next] as Dictionary)["at"]) if next < ws.size() else text.length()
		st.say_part(text.substr(part_at, end - part_at), part_base, part)
		var said_to := base
		for wi in at_word:
			if int((ws[wi] as Dictionary)["spoken"]) >= 0:
				said_to += 1
		var wait := st.how.decide
		for sk: Dictionary in struck:
			if int(sk["cut"]) == c:
				st.cross_out(line_i - li + int(sk["line"]), wait, said_to, Vector2(float(sk["x0"]), float(sk["x1"])))
				wait = 0.0
		st.take_pen(String(cut["ink"]), said_to)
		part = []
		part_at = end
		part_base = said_to
	st.say_part(text.substr(part_at), part_base, part)
	for m in _rx(Manuscript.HESITATION).search_all(text):
		var before := WrittenWords.said(text.substr(0, m.get_start())).size()
		if before > 0:
			st.pauses.append(base + before - 1)
	st.end_still(base)


## The points in the walk's paragraph, its first spoken word [param base]: each at the word after its mark, held to its sentence's
## end - and in a thought, lingered on past it (`linger`), the voice resting at the next sentence or after the paragraph. The pen
## [param busy] makes none but at the camera.
static func _points(st: Walk, base: int, busy: bool) -> void:
	var linger_after := false
	for m in _rx(POINT).search_all(st.text):
		var t := _target(m.get_string(1))
		var rest := st.text.substr(m.get_end())
		var stop := _rx("[.?!](?=[*_\\s]|$)").search(rest)
		var after := base + WrittenWords.said(st.text.substr(0, m.get_start())).size()
		var span := maxi(1, WrittenWords.said(rest.substr(0, stop.get_end()) if stop != null else rest).size())
		var linger := st.how.linger if not st.thought.is_empty() else 0.0
		if String(t["at"]) == "camera":
			st.spans.append({"kind": "camera", "after": after, "span": span, "from": after, "to": after + span,
				"linger": linger})
		elif busy:
			st.ignored.append(m.get_string().strip_edges())
			continue
		else:
			st.actions.append({"kind": "point", "id": "", "target": String(t["at"]), "part": String(t["part"]),
				"of": st.last_sketch if String(t["at"]) == "sketch" else -1, "after": after,
				"span": span, "write": 0.0, "dur": 0.0, "tail": 0.0, "linger": linger})
		if linger > 0.0:
			var k := after + span - base
			if k < st.said.size():
				var rests: Dictionary = st.thought.get_or_add("rests", {})
				rests[k] = maxf(float(rests.get(k, 0.0)), linger)
			else:
				linger_after = true
	if linger_after:
		st.voice.append({"hold": st.how.linger, "act": -1})


## A sketch's own time from what its mark's brackets say ([param arg]: `10s` of `<!-- sketch (10s): ... -->`, also `10`,
## `12.5 seconds`) - the most it takes to draw, its words over it or not ([method PenPlan.drawn_alone]) - else 0.0, the sketch
## then drawn alone in [constant PenPlan.DRAW_ALONE] at the most, or dashed off over its words ([method PenPlan.draw_pace]).
static func drawn_in_of(arg: String) -> float:
	var m := _rx(DRAWN_IN).search(arg.strip_edges().to_lower())
	return maxf(m.get_string(1).to_float(), 0.0) if m != null else 0.0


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
		for sp: Dictionary in spans:
			if String(sp["kind"]) == "still" and int(sp["from"]) >= int(d["after"]) and float(sp["from"]) < next_draw:
				upto = maxi(upto, int(sp["to"]))
		var n := 0
		for j in range(di + 1, actions.size()):
			var a: Dictionary = actions[j]
			if String(a["kind"]) == "pad-text" and int(a["after"]) < upto:
				n += 2 if n > 0 and bool(a.get("para", false)) else 1
		d["keep"] = n


## [param body] as the voice reads it.
static func speakable(body: String, seed := 1, svgs: Dictionary = {}, lengths: Dictionary = {},
		sizes: Dictionary = {}, hand := Handwriting.DEFAULT, how: How = null) -> String:
	return String(parse(body, seed, svgs, lengths, sizes, hand, how)["speakable"])


## The items the ink step lays out: each sketch's drawing, once, from [param svgs] (key -> SVG).
static func items(body: String, svgs: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	for s: Dictionary in sketches(body):
		var svg := String(svgs.get(String(s["key"]), ""))
		var it := WorkInk.item("draw", svg, ITEM)
		if not svg.is_empty() and not seen.has(String(it["id"])):
			seen[String(it["id"])] = true
			out.append(it)
	return out

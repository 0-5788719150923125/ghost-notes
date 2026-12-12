extends SceneTree

## reading_plan_check - a reading's plan is a function of the words and what is asked, and nothing else:
##
##   godot --headless --path . --script tests/reading/reading_plan_check.gd
##
## Holds ([ReadingPlan] planned with no panel, no voice and no host: text in, plan out):
##
## - same words, same plan: planned twice, the two are equal and the `ask` handed in comes back unchanged;
##   told something else (no hesitations), the plan differs;
## - the reader's cue is the reader's: a cue naming the narrator goes to the `reader` asked, whoever that is,
##   and so does the text before the first cue;
## - a passage's rests are its own: each passage carries the lengths of its own hesitations and its chunks
##   rest exactly those;
## - the voice is told of a rest: the word a hesitation follows carries its length to the host (`rest_after`),
##   which reads that word as the end of a phrase and rests after it itself (piper.py `REST_AFTER_FLOOR`);
## - the fade is the plan's: an outro mark fades for the Outro asked (at least half a second), text with no
##   mark has none;
## - a reading can grow: a second piece planned on from the first's `sentences` numbers its sentences after the
##   first's, says the same words it would as one script, and starts where the scrub's estimate of the first ends.
##
## - a `say:` mark tells the voice how a word is said: that word goes to the host pinned to the mark's phonemes (`arpa`, which
##   always wins) and is shown as written; the mark itself is never said; a bracketed spelling keeps its stressed phonemes;
##   IPA between slashes after the phonemes goes beside them (`say`, what a neural voice says), and IPA alone pins the word
##   to its own reading with the IPA beside it;
##
## - a chunk carries the last words of the sentence before it in its paragraph (`before`, at most `BEFORE_WORDS`), how
##   each is said and nothing of how it is delivered;
## - a chunk is placed in the paragraph it is written in, whatever the marks before it: a paragraph ending on no full stop, one
##   read on into the next, an ellipsis and a dotted number move nothing after them (control: the same paragraphs with plain
##   full stops place the last the same);
## - the first chunk of each of the text's own paragraphs after the first is marked `para_start`, a turn that begins one too, and
##   its seam rests at the Pause at paragraph ends (control: a long paragraph cut at PARA_CEILING is not marked at the cut, and a
##   sentence's seam rests at the Pause at sentence ends); the host is told the Pause at sentence ends only where it is not the
##   Pause at commas (control: equal, the request is as it was);
##
## Controls: a word no mark tells goes to the host to say as it would; a mark with phonemes alone sends no IPA; a voice at no
## hesitations rests at no bare one and tells the voice of none (a named one kept); a reader asked by another name gets the cue; a
## second piece planned from sentence 0 collides with the first; the first chunk of a paragraph or a turn carries no words before;
## the word leaned on carries its lean in its own sentence.
##
## Loaded by path after the tree is up: named here, the plan would compile with this test before the autoloads
## its libraries read exist.

var _fails: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var ask := {"reader": "Ryan", "bare": 1.5, "outro": 3.0}
	var text := "First line here. <!-- hesitation: 2 --> Then a pause.\n\n<!-- speaker: Judge -->\n" \
		+ "Order in the court. <!-- hesitation --> Sit.\n\n<!-- speaker: Narrator -->\nBack to Ryan."
	_check_pure(text, ask)
	_check_reader(text, ask)
	_check_rests(text, ask)
	_check_told(ask)
	_check_fade(ask)
	_check_grows(ask)
	_check_said()
	_check_before(ask)
	_check_paragraphs(ask)
	_check_placed(ask)
	for f: Variant in _fails:
		printerr("FAIL: ", f)
	print("reading_plan_check: %s" % ("ALL OK" if _fails.is_empty() else "%d FAILED" % _fails.size()))
	quit(0 if _fails.is_empty() else 1)


func _check_pure(text: String, ask: Dictionary) -> void:
	var asked := ask.duplicate(true)
	var a: Dictionary = ReadingPlan.make(text, "", ask)
	var b: Dictionary = ReadingPlan.make(text, "", ask)
	_ok(var_to_str(a) == var_to_str(b), "the same words and the same ask planned two different readings")
	_ok(ask == asked, "planning changed what it was asked: %s" % str(ask))
	_ok((a["chunks"] as Array).size() == 5, "five sentences, five chunks (got %d)" % (a["chunks"] as Array).size())
	var off := ask.duplicate()
	off["bare"] = 0.0
	_ok(var_to_str(ReadingPlan.make(text, "", off)) != var_to_str(a), "control: no hesitations planned the same reading")


func _check_reader(text: String, ask: Dictionary) -> void:
	var who: Array = []
	for p: Variant in ReadingPlan.passages(text, "", ask):
		who.append(String((p as Dictionary)["speaker"]))
	_ok(who == ["Ryan", "Judge", "Ryan"], "the passages went to %s - the reader's cue is not the reader's" % str(who))
	var other := ask.duplicate()
	other["reader"] = "Ada"
	var first := String((ReadingPlan.passages(text, "", other)[0] as Dictionary)["speaker"])
	_ok(first == "Ada", "control: a reader asked as Ada read the opening as %s" % first)
	var titled: Array = ReadingPlan.passages("The words.", "A Title", ask)
	_ok(not titled.is_empty() and String((titled[0] as Dictionary)["text"]).begins_with("# A Title"),
		"the title is not announced first")


func _check_rests(text: String, ask: Dictionary) -> void:
	var segs: Array = ReadingPlan.passages(text, "", ask)
	var holds: Array = []
	for p: Variant in segs:
		holds.append((p as Dictionary)["holds"])
	_ok(holds == [[2.0], [1.5], []], "each passage's rests are not its own: %s" % str(holds))
	var rested: Array = []
	for c: Variant in ReadingPlan.make(text, "", ask)["chunks"]:
		for h: Variant in (c as Dictionary)["holds"]:
			if float((h as Dictionary)["sec"]) > 0.0:
				rested.append([String((c as Dictionary)["speaker"]), float((h as Dictionary)["sec"])])
	_ok(rested == [["Ryan", 2.0], ["Judge", 1.5]], "the chunks rest %s" % str(rested))
	# each voice its own: the Judge's at 0.4 (the control: Ryan's, unnamed, the bare); at 0 a bare one is read straight through
	var each := ask.duplicate()
	each["bare_of"] = {"Judge": 0.4}
	var mine: Array = []
	for p: Variant in ReadingPlan.passages(text, "", each):
		mine.append((p as Dictionary)["holds"])
	_ok(mine == [[2.0], [0.4], []], "a voice's own rest is not its bare hesitations: %s" % str(mine))
	var off := ask.duplicate()
	off["bare_of"] = {"Judge": 0.0}
	var none: Array = []
	for p: Variant in ReadingPlan.passages(text, "", off):
		none.append((p as Dictionary)["holds"])
	_ok(none == [[2.0], [], []], "control: a voice at 0 still rests at a bare hesitation, or the named one goes: %s" % str(none))


func _check_told(ask: Dictionary) -> void:
	var text := "It had moved on to <!-- hesitation --> someone new. It stopped. <!-- hesitation: 2 --> It waited."
	var told := _told(text, ask)
	_ok(told == [["to", 1.5], ["stopped", 2.0]], "the voice is told of the rests after %s" % str(told))
	var off := ask.duplicate()
	off["bare"] = 0.0
	_ok(_told(text, off) == [["stopped", 2.0]], "control: a voice at 0 still tells the voice of a bare rest: %s"
		% str(_told(text, off)))


## Every token of [param text]'s plan the voice is told a rest follows, as [text, seconds].
func _told(text: String, ask: Dictionary) -> Array:
	var out: Array = []
	for c: Variant in ReadingPlan.make(text, "", ask)["chunks"]:
		for t: Variant in (c as Dictionary)["tokens"]:
			if (t as Dictionary).has("rest_after"):
				out.append([String((t as Dictionary)["text"]), float((t as Dictionary)["rest_after"])])
	return out


func _check_fade(ask: Dictionary) -> void:
	var marked: Dictionary = ReadingPlan.make("One. Two. <!-- outro --> Three. Four.", "", ask)
	_ok(is_equal_approx(float(marked["fade"]), 3.0), "an outro mark fades for %s s, not the Outro's 3" % marked["fade"])
	var brief := ask.duplicate()
	brief["outro"] = 0.1
	_ok(is_equal_approx(float(ReadingPlan.make("One. <!-- outro --> Two.", "", brief)["fade"]), ReadingPlan.OUTRO_MIN_FADE),
		"a short Outro's fade is not held to the least a fade can be")
	_ok(float(ReadingPlan.make("One. Two.", "", ask)["fade"]) == 0.0, "text with no outro mark fades")


func _check_grows(ask: Dictionary) -> void:
	var one := "The first piece goes here. It has two sentences."
	var two := "The second piece arrives later. It has two as well."
	var a: Dictionary = ReadingPlan.make(one, "", ask)
	var b: Dictionary = ReadingPlan.make(two, "", ask, int(a["sentences"]))
	var whole: Dictionary = ReadingPlan.make(one + " " + two, "", ask)
	_ok(int(a["sentences"]) == 2 and int(b["sentences"]) == 4, "the pieces end at sentences %s and %s"
		% [a["sentences"], b["sentences"]])
	var grown: Array = (a["chunks"] as Array) + (b["chunks"] as Array)
	_ok(_said(grown) == _said(whole["chunks"]), "the pieces said %s, the whole %s"
		% [str(_said(grown)), str(_said(whole["chunks"]))])
	var at: PackedFloat32Array = ReadingPlan.timeline(a["chunks"])
	var all: PackedFloat32Array = ReadingPlan.timeline(grown)
	_ok(at.size() == 3 and is_equal_approx(all[2], at[2]), "the second piece does not start where the first's estimate ends")
	var clash: Dictionary = ReadingPlan.make(two, "", ask)
	_ok(_said(clash["chunks"])[0][0] == 0, "control: a piece planned from sentence 0 numbered its first sentence %s"
		% _said(clash["chunks"])[0][0])


func _check_before(ask: Dictionary) -> void:
	var text := "We waited so *very* long. Then it came! Did it?\n\nA new one.\n\n<!-- speaker: Judge -->\nThe judge."
	var chunks: Array = ReadingPlan.make(text, "", ask)["chunks"]
	var before: Array = []
	for c: Variant in chunks:
		var words: PackedStringArray = []
		for t: Variant in (c as Dictionary).get("before", []):
			words.append(String((t as Dictionary)["text"]).to_lower() + String((t as Dictionary).get("punct", "")))
		before.append(" ".join(words))
	_ok(before == ["", "so very long.", "then it came!", "", ""],
		"the words before each chunk are %s (its paragraph's sentence before, its last %d words)"
			% [str(before), ReadingPlan.BEFORE_WORDS])
	if before.size() != 5:
		return
	var leaned: Dictionary = ((chunks[0] as Dictionary)["tokens"] as Array)[3]
	var carried: Dictionary = ((chunks[1] as Dictionary)["before"] as Array)[1]
	_ok(leaned.has("emph"), "control: the leaned-on word is not leaned on in its own sentence")
	_ok(not carried.has("emph") and carried.has("fallback"),
		"the words before carry how they are delivered, or lack how they are said: %s" % str(carried.keys()))


## Every word of [param chunks] as [sentence, text].
func _said(chunks: Array) -> Array:
	var out: Array = []
	for c: Variant in chunks:
		for w: Variant in (c as Dictionary)["words"]:
			out.append([int((w as Dictionary)["sentence"]), String((w as Dictionary)["text"])])
	return out


func _check_paragraphs(ask: Dictionary) -> void:
	var long := ""
	for i: Variant in ReadingPlan.PARA_CEILING + 3:
		long += "Sentence %d is here. " % (i + 1)
	var text := "One. Two.\n\nThree. " + long.strip_edges() + "\n\n<!-- speaker: Judge -->\nThe judge."
	var chunks: Array = ReadingPlan.make(text, "", ask)["chunks"]
	var starts: Array = []
	for i in chunks.size():
		if bool((chunks[i] as Dictionary).get("para_start", false)):
			starts.append(i)
	_ok(starts == [2, chunks.size() - 1],
		"the first of each paragraph after the first, and a turn beginning one, start a paragraph: %s of %d"
		% [str(starts), chunks.size()])
	var s := {"pause": 1.0, "pause_sentence": 2.0, "pause_paragraph": 6.0}
	_ok(is_equal_approx(Delivery.gap_before(chunks, 2, s), Delivery.paragraph_gap_of(s)),
		"a paragraph's seam rests at the Pause at paragraph ends")
	_ok(is_equal_approx(Delivery.gap_before(chunks, 1, s), Delivery.seam_gap_of(s)) and Delivery.seam_gap_of(s)
		< Delivery.paragraph_gap_of(s),
		"the control: a sentence's seam rests at the Pause at sentence ends")
	var cut := 3 + int(ReadingPlan.PARA_CEILING)
	_ok(cut < chunks.size() and not bool((chunks[cut] as Dictionary).get("para_start", false)),
		"the control: a long paragraph is not marked where it is cut")
	var row := {"tone": 0, "pace": 1.0, "pause": 1.0, "pause_sentence": 2.0, "dynamics": 0.5, "arc": 0.4, "effort": 0.35}
	var same := row.merged({"pause_sentence": 1.0}, true)
	_ok(Delivery.request_args(row, chunks[0]).has("sentence_scale")
		and not Delivery.request_args(same, chunks[0]).has("sentence_scale"),
		"the host is told the Pause at sentence ends only where it differs")


func _check_placed(ask: Dictionary) -> void:
	for lead: String in ["A heading\n\nNot them. Him.\n\nan excellent spirit\n\nWell... okay. It was 2.5 miles.",
			"A heading.\n\nNot them.\n\nHim.\n\nWell. Okay."]:
		var chunks: Array = ReadingPlan.make(lead + "\n\nAlone here.\n\nFirst one. Second one.", "", ask)["chunks"]
		var tail := chunks.slice(chunks.size() - 3)
		_ok(tail.map(func(c: Dictionary) -> float: return float(c["plan_u"])) == [0.5, 0.0, 1.0]
			and tail.map(func(c: Dictionary) -> bool: return bool(c.get("para_start", false))) == [true, true, false]
			and int(tail[1]["plan_p"]) == int(tail[0]["plan_p"]) + 1 and int(tail[2]["plan_p"]) == int(tail[1]["plan_p"]),
			"a sentence stands in its own paragraph after %s: %s" % [lead.c_escape(),
			str(tail.map(func(c: Dictionary) -> Array: return [c["plan_p"], c["plan_u"], c.get("para_start", false)]))])
	var lines: Array = ReadingPlan.make("One here. Two here.\nThree here.\nFour here. Five here.", "", ask)["chunks"]
	_ok(lines.map(func(c: Dictionary) -> int: return int(c["plan_p"])) == [0, 0, 1, 2, 2],
		"a script with a line a paragraph is placed by its lines")


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)


func _check_said() -> void:
	var src := "<!-- say: Io-A = AY1 OW0 EY1; Io-B = AY1 OW0 B IY1 -->\n\nThree columns, Io-A, Io-B and Io-C. Then [AY1 OW0 EY1] once."
	var plan: Dictionary = ReadingPlan.make(src, "", {"reader": "Ryan", "said": ReadingPlan.said_in(src)})
	var told := {}
	var said_words: Array = []
	var bracket: Array = []
	for c: Variant in plan["chunks"]:
		for t: Variant in (c as Dictionary).get("tokens", []):
			told[String((t as Dictionary).get("text", ""))] = (t as Dictionary).get("arpa", [])
		for w: Variant in (c as Dictionary).get("words", []):
			var wd: Dictionary = w
			said_words.append(String(wd.get("text", "")).to_lower())
			if String(wd.get("text", "")).begins_with("[AY1") or String(wd.get("text", "")).begins_with("AY1"):
				bracket.append(String(wd.get("text", "")))
	_ok(told.get("io-a", []) == ["AY1", "OW0", "EY1"] and (told.get("io-b", []) as Array).size() == 4 and said_words.has("io-a,"),
		"a word a `say:` mark tells goes to the voice pinned to its phonemes, and is shown as written (%s; shown %s)"
			% [str(told.get("io-a")), str(said_words)])
	_ok((told.get("io-c", []) as Array).is_empty() and told.has("io-c"),
		"the control: a word no mark tells goes to the voice to say as it would")
	# ...its possessive and plural as told, the s voiced as ever; and a mark in the note's own words reaches a script that carries
	# none
	var owner := "<!-- say: Uthal = UW1 TH AA0 L -->\n\nUthal's hat. Two Uthals. Uthal."
	var op: Dictionary = ReadingPlan.make("Uthal's hat. Two Uthals.", "",
		{"reader": "Ryan", "said": ReadingPlan.said_in(owner)})
	var ot := {}
	for c: Variant in op["chunks"]:
		for t: Variant in (c as Dictionary).get("tokens", []):
			ot[String((t as Dictionary).get("text", ""))] = (t as Dictionary).get("arpa", [])
	_ok(ot.get("uthal's", []) == ["UW1", "TH0", "AA0", "L0", "Z0"] and ot.get("uthals", []) == ["UW1", "TH0", "AA0", "L0", "Z0"],
		"a told word's possessive and plural are said as told, the s on it: %s, %s"
			% [str(ot.get("uthal's")), str(ot.get("uthals"))])
	_ok(not said_words.has("say") and not said_words.has("say:"), "the mark itself is never said (%s)"
		% " ".join(PackedStringArray(said_words)))
	# IPA between slashes goes beside the phonemes, for a neural voice to say; IPA alone beside the word's own reading (the
	# control: a mark with phonemes alone sends none)
	var ipa_src := "<!-- say: Gödel = G ER1 D AH0 L /ɡˈøːdəl/; Escher = /ˈɛʃɚ/ -->\n\nGödel, Escher and Io-A. "
	var ipa_plan: Dictionary = ReadingPlan.make(ipa_src + src, "",
		{"reader": "Ryan", "said": ReadingPlan.said_in(ipa_src + src)})
	var toks := {}
	for c: Variant in ipa_plan["chunks"]:
		for t: Variant in (c as Dictionary).get("tokens", []):
			toks[String((t as Dictionary).get("text", ""))] = t
	var godel: Dictionary = toks.get("gödel", {})
	var escher: Dictionary = toks.get("escher", {})
	_ok(String(godel.get("say", "")) == "ɡˈøːdəl" and (godel.get("arpa", []) as Array).size() == 5 and String(godel["arpa"][1])
		== "ER1"
		and String(escher.get("say", "")) == "ˈɛʃɚ" and not (escher.get("arpa", []) as Array).is_empty()
		and not (toks.get("io-a", {}) as Dictionary).has("say"),
		"a mark's IPA goes beside its phonemes, IPA alone beside the word's own reading; the control: phonemes alone send none (%s; %s; %s)"
			% [str(godel), str(escher), str(toks.get("io-a"))])
	var spelled: Array = told.get("ay1 ow0 ey1", told.get("[ay1 ow0 ey1]", []))
	_ok(spelled == ["AY1", "OW0", "EY1"] and not said_words.has("zero"),
		"a bracketed spelling keeps its stressed phonemes, its digits never read as numbers (%s; shown %s)"
			% [str(spelled), str(bracket)])

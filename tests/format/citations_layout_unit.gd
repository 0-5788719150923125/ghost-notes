extends "res://tests/unit_case.gd"

## citations_layout_unit - a note's citations as each layout that sets words prints them ([code]src/core/citations.gd[/code],
## [BookLayout], [SpreadLayout], [HandLayout], [WebScript], [WebPage]). No renderer.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=citations_layout_unit`)
##
## - The pop-up book and the novel, in each mode: inline sets the citations' words (the control the others are held against);
##   footnotes sets none of them, a raised mark after the word each followed and the notes under every word of their page,
##   numbered afresh on each page, in numbers or letters; off sets none and no mark. The references hidden leave the pop-up no
##   back matter, printed keep it.
## - The voice: one text in every mode, no citation in it, and every word of it on the page in order in every mode.
## - The notebook's hand takes footnotes as off: no mark, no citation, the references written.
## - The web page: a citation shown and never spoken (control: a parenthesis that cites nothing is spoken); footnoted, its mark on
##   the word before it and the page's notes after its last word.
## - A source's address too wide for the pop-up's back matter breaks after its slashes and dots, and inside a run of none where
##   it outgrows the column ([method SpreadLayout.breaks]); every line the breaker sets of them fits, joined back it is the word
##   (control: the word whole is wider than the column).

const DOC := """---
title: A Paper
---
<!-- popup: a shield on a hill -->

Every mother sent her son with the same goodbye: *Come back with your shield* (Plutarch, 1931). Nobody planned for it. As boys we were kept hungry, so we would learn to steal (Plutarch, 1914). We stood in formation and there was no work in that for one man.

<!-- popup: a valley of oaks -->

They took its children to schools (Horton, 2025; Howe, 2016). A line so blunt: "*Kill the Indian in him*" (Pratt, 1892, p. 46). A figure from long ago who never lived (Leavitt et al., 2015), as the books still have it (Plutarch, 1914).

<!-- unread -->

## References

Horton, K. (Producer). (2025). *Uncovering boarding schools* [Film]. Oregon Public Broadcasting. https://watch.opb.org/video/x

Howe, J. (Producer). (2016). *Unspoken* [Film]. KUED. https://www.youtube.com/watch?v=x

Leavitt, P. A., Covarrubias, R., Perez, Y. A., & Fryberg, S. A. (2015). "Frozen in time": The impact of media representations. *Journal of Social Issues, 71*(1), 39-53.

Plutarch. (1914). Lycurgus (B. Perrin, Trans.). In *Plutarch's lives* (Vol. 1). Harvard University Press.

Plutarch. (1931). Sayings of Spartan women (F. C. Babbitt, Trans.). In *Moralia* (Vol. 3). Harvard University Press.

Pratt, R. H. (1892). The advantages of mingling Indians with whites. Press of Geo. H. Ellis.
"""

const WEB := """<!-- url: notes.example/paper -->

# A paper

As boys we were kept hungry, so we would learn to steal (Plutarch, 1914). They stood in formation (see below) all day.

<!-- skip -->

Plutarch. (1914). Lycurgus (B. Perrin, Trans.). In *Plutarch's lives* (Vol. 1). Harvard University Press.
"""

const MODES := {
	"inline": {"citations": "inline"},
	"numbers": {"citations": "footnotes", "marks": "numbers", "references": "hidden"},
	"letters": {"citations": "footnotes", "marks": "letters", "references": "printed"},
	"off": {"citations": "off"},
}

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	print("citations_layout_unit")
	var voice := _voice()
	for kind: Variant in ["popup", "print"]:
		for mode: Variant in MODES:
			_book(kind, mode, voice)
	_hand()
	_web()
	_address()
	print("citations_layout_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


func _address() -> void:
	var word := "https://example.org/papers/averyveryverylongname.pdf"
	var wide := func(t: String) -> float: return t.length() * 10.0
	var room := 160.0
	var parts := SpreadLayout.breaks(word, wide, room)
	_ok(float(wide.call(word)) > room, "control: the address whole is wider than the column")
	_ok("".join(parts) == word and parts[0] == "https:/" and parts.has("averyveryverylon"),
		"an address breaks after its slashes and dots, inside a run of none where it outgrows the column (%s)" % str(parts))
	var widths := PackedFloat64Array()
	for q in parts:
		widths.append(float(wide.call(q)))
	var gaps := PackedFloat64Array()
	gaps.resize(parts.size())
	var lines := PackedStringArray()
	var i := 0
	for e in LineBreak.ends(widths, gaps, 0, parts.size(), room):
		lines.append("".join(parts.slice(i, e)))
		i = e
	_ok(lines.size() > 1 and Array(lines).all(func(l: String) -> bool: return float(wide.call(l)) <= room)
		and "".join(lines) == word, "every line of it fits the column (%s)" % str(lines))


func _built(kind: String, how: Dictionary) -> BookLayout:
	var lay: BookLayout = SpreadLayout.new(Data.read("spreads", "popup")) if kind == "popup" \
		else (HandLayout.new() if kind == "hand" else BookLayout.new())
	lay.citations = how
	lay.build(DOC, func(_k: String) -> Vector2: return Vector2.ZERO)
	return lay


## The voice's words of the note, normalized: the pop-up's walk, the same whatever the page prints.
func _voice() -> PackedStringArray:
	var said := String(FormatWalk.new("popup", Callable()).spoken(DOC, "A Paper")["body"])
	_ok(Citations.cited(said).is_empty() and not said.contains("1914") and not said.contains("Harvard"),
		"the voice reads no citation and no reference")
	var out := PackedStringArray()
	for w in Manuscript._rx(Manuscript.COMMENT).sub(Manuscript.strip_frontmatter(said), " ", true).split(" ", false):
		var n := WordMatch.norm(String(w))
		if not n.is_empty() and not String(w).begins_with("#"):
			out.append(n)
	return out


func _book(kind: String, mode: String, voice: PackedStringArray) -> void:
	var lay := _built(kind, MODES[mode])
	var at := "%s %s:" % [kind, mode]
	var cited := 0
	for w: Variant in lay.words:
		var t := String((w as Dictionary)["text"])
		if t in ["(Plutarch,", "1914).", "(Horton,", "(Leavitt", "al.,", "46)."]:
			cited += 1
	var marks: Array = []
	var notes: Array = []
	for p in lay.pages.size():
		for l: Variant in (lay.pages[p] as Dictionary)["labels"]:
			if not bool((l as Dictionary).get("cite", false)) or (l as Dictionary).has("rule"):
				continue
			if not (l as Dictionary).has("foot"):
				marks.append({"page": p, "label": l})
			elif not (l as Dictionary).has("mark"):
				notes.append({"page": p, "label": l})
	if mode == "inline":
		_ok(cited >= 6 and marks.is_empty(), "%s the citations set as written, no mark (the control)" % at)
	elif mode == "off":
		_ok(cited == 0 and marks.is_empty() and notes.is_empty(), "%s no citation set, no mark, no note" % at)
	else:
		_ok(cited == 0 and not marks.is_empty() and not notes.is_empty(), "%s no citation set; marks and notes instead" % at)
		_held(lay, at, marks, notes, String(MODES[mode]["marks"]), 2 if kind == "popup" else 1)
	# the voice, the same text in every mode, every word of it on the page in order
	var norms := PackedStringArray()
	for w: Variant in lay.words:
		norms.append(String((w as Dictionary)["norm"]))
	var m := WordMatch.new()
	m.reset(0)
	var found := 0
	for n in voice:
		if m.step(n, norms) >= 0 and m.fresh():
			found += 1
	_ok(found == voice.size(), "%s every word the voice says is on the page, in order (%d of %d)" % [at, found, voice.size()])
	if kind == "popup":
		var back := (lay as SpreadLayout).back_from
		var hides := mode == "numbers"
		_ok((back < 0) == hides, "%s the references %s (back matter from spread %d)"
			% [at, "hidden" if hides else "printed", back])


## Footnotes held to their page: each mark raised after its word, the notes under every word of the page and above its foot, the
## first mark of each page its first label, in numbers or letters.
func _held(lay: BookLayout, at: String, marks: Array, notes: Array, kind: String, pages: int) -> void:
	var first := {}
	var raised := true
	for mk: Variant in marks:
		var p := int(mk["page"])
		var l: Dictionary = mk["label"]
		if not first.has(p):
			first[p] = String(l["text"]).split(",")[0]
		var near := false
		for wi: Variant in (lay.pages[p] as Dictionary)["words"]:
			var w: Dictionary = lay.words[int(wi)]
			var base: Vector2 = w["base"]
			var r: Rect2 = w["rect"]
			if absf((l["pos"] as Vector2).x - r.end.x) < float(lay.body_fs) * 0.2 and (l["pos"] as Vector2).y < base.y \
					and (l["pos"] as Vector2).y > base.y - float(lay.body_fs):
				near = true
		raised = raised and near
	_ok(raised, "%s each mark raised hard after the word it follows" % at)
	var clear := true
	for mk: Variant in marks:
		var l: Dictionary = mk["label"]
		var x0 := float((l["pos"] as Vector2).x)
		var x1 := x0 + lay.measure(String(l["text"]), 0, int(l["fs"]))
		for wi: Variant in (lay.pages[int(mk["page"])] as Dictionary)["words"]:
			var r: Rect2 = (lay.words[int(wi)] as Dictionary)["rect"]
			if r.position.y < (l["pos"] as Vector2).y and r.end.y > (l["pos"] as Vector2).y and r.position.x < x1 \
					and r.end.x > x0 + 0.5:
				clear = false
	_ok(clear, "%s no mark runs into the next word (two sources' marks included)" % at)
	var want := Citations.label_of(1, kind)
	_ok(first.values().all(func(s: String) -> bool: return s == want) and first.size() >= pages,
		"%s marks counted afresh on each page (%d pages open on %s)" % [at, first.size(), want])
	var under := true
	for nt: Variant in notes:
		var p := int(nt["page"])
		var y := float((nt["label"]["pos"] as Vector2).y)
		for wi: Variant in (lay.pages[p] as Dictionary)["words"]:
			under = under and y > ((lay.words[int(wi)] as Dictionary)["rect"] as Rect2).end.y
		under = under and y <= lay._notes_end(p) + 1.0
	_ok(under, "%s every note under the words of its page and above its foot" % at)
	var said := PackedStringArray()
	for nt: Variant in notes:
		said.append(String(nt["label"]["text"]))
	var joined := " ".join(said)
	_ok(joined.contains("Plutarch. (1914). Lycurgus") and joined.contains("Leavitt, P. A., et al.")
		and not joined.contains("https"), "%s the notes are the references, shortened" % at)


func _hand() -> void:
	var lay := _built("hand", MODES["numbers"])
	var marks := 0
	var cited := 0
	var refs := false
	for p: Variant in lay.pages:
		for l: Variant in (p as Dictionary)["labels"]:
			marks += 1 if bool((l as Dictionary).get("cite", false)) else 0
	for w: Variant in lay.words:
		cited += 1 if String((w as Dictionary)["text"]) in ["(Plutarch,", "1914)."] else 0
		refs = refs or String((w as Dictionary)["text"]) == "Lycurgus"
	_ok(marks == 0 and cited == 0 and refs, "the hand takes footnotes as off: no mark, no citation, the references written")
	var inline := _built("hand", MODES["inline"])
	var cited_inline := 0
	for w: Variant in inline.words:
		cited_inline += 1 if String((w as Dictionary)["text"]) in ["(Plutarch,", "1914)."] else 0
	_ok(cited_inline > 0, "control: the hand inline writes them")


func _web() -> void:
	var plain := WebScript.parse(WEB)
	var said := String(plain["speakable"])
	_ok(not said.contains("Plutarch, 1914") and said.contains("learn to steal.") and said.contains("(see below)"),
		"the web: a citation is never spoken; a parenthesis citing nothing is (control): %s" % said)
	var shown := false
	for w: Variant in plain["words"]:
		if String((w as Dictionary)["text"]) == "(Plutarch,":
			shown = not bool(w["spoken"])
	_ok(shown, "the web: inline, the citation is shown and not spoken")
	var cited := Citations.printed(WEB, {"citations": "footnotes", "references": "hidden"})
	var d := WebScript.parse(String(cited["text"]))
	d["citations"] = cited["notes"]
	d["citation_marks"] = "letters"
	_ok(String(d["speakable"]) == said, "the web: the voice's text the same footnoted")
	var steal := -1
	for wi in (d["words"] as Array).size():
		if String(d["words"][wi]["text"]) == "steal.":
			steal = wi
	_ok(steal >= 0 and Array((d["words"][steal] as Dictionary).get("cites", PackedInt32Array())) == [0],
		"the web: the mark rides on the word before it")
	var page := WebPage.new()
	page.placeholders = false
	page.build(d, 0, 1200.0, 1400.0 * 2.4, 1400.0)
	var last := 0.0
	var mark := {}
	var note := {}
	for it: Variant in page.items:
		var dd: Dictionary = it
		if String(dd["kind"]) == "word":
			last = maxf(last, (dd["rect"] as Rect2).end.y)
		elif String(dd["kind"]) == "label" and String(dd["text"]) == "a" and mark.is_empty():
			mark = dd
		elif String(dd["kind"]) == "label" and String(dd["text"]).begins_with("Plutarch. (1914)"):
			note = dd
	var sr: Rect2 = page.word_rect.get(steal, Rect2())
	_ok(not mark.is_empty() and absf((mark["pos"] as Vector2).x - sr.end.x) < 12.0 and (mark["pos"] as Vector2).y < sr.end.y,
		"the web: the mark raised after its word")
	_ok(not note.is_empty() and (note["pos"] as Vector2).y > last and not String(d["speakable"]).contains("Harvard"),
		"the web: the page's note after its last word, the references hidden")

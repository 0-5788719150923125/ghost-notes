extends RefCounted
class_name HandLines

## HandLines - a paragraph cut into the lines a hand writes it in: as many words as the line has room for, each line its strokes
## in that hand ([Handwriting]), when each of its words is on the page, and the spoken words it writes. Where the writer stops
## inside it (words struck, a change of ink: [method WrittenWords.marked]'s cuts) the line ends and the next goes on beside it on
## the same rule. Where a line goes down the page is [RuledFill]'s. Pure. Test: tests/world/written_script_unit.gd.


## The lines of a paragraph: [param text] cut into lines as [param wide] px allow, each a `pad-text`
## action with the [param hand]'s strokes - laid on the page by [RuledFill], the first marked `para` (a rule is left
## empty above it). [param base] is the paragraph's first spoken word, [param n] how many lines are written before it (each
## line's hand is salted by its place), [param page_break] whether its first line starts a page.
##
## At a cut ([param cuts], [method WrittenWords.marked]) the line ends - with the struck words, if it struck any - marked `cut`,
## the cut's index - and the next goes on beside them on the same rule (`cont`, `cont_x` px along it), unless its first word will
## not fit there; [param struck] is handed, for each line a struck run crosses, `{cut, line, x0, x1}` (px along that line, its
## local index).
static func lay(text: String, base: int, seed: int, n: int, page_break: bool, hand: String, wide: float,
		cuts: Array = [], struck: Array = []) -> Array:
	var out: Array = []
	var cur: Array = []
	var x := 0.0
	var from_x := 0.0                # where the line being built begins, along its rule
	var sp := Handwriting.space(hand) * Handwriting.PX_PER_PT
	var ends := {}                   # a written word's index after a struck run -> the cut's index
	for c in cuts.size():
		ends[int((cuts[c] as Dictionary)["at"])] = c
	var placed: Array = []           # every word laid: [local line, x0, x1]
	var said := 0                    # the spoken words laid before the line being built
	var ws := WrittenWords.written(text)
	for wi in ws.size():
		var w: Dictionary = ws[wi]
		var adv := Handwriting.advance(String(w["text"]), hand) * Handwriting.PX_PER_PT
		if bool(w.get("glued", false)) and x > 0.0:
			x -= sp
			if cur.is_empty():
				from_x = x
		if x + adv > wide and (not cur.is_empty() or from_x > 0.0):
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
			for li: Variant in runs:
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


## A line of [method lay]'s: [method _line_action], going on along its rule from [param from_x] px (`cont`),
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


## How many of [param words] ([method WrittenWords.written]'s) are said.
static func _said_in(words: Array) -> int:
	var k := 0
	for w: Variant in words:
		if int((w as Dictionary)["spoken"]) >= 0:
			k += 1
	return k


## One line's action: its words written by the [param hand] ([Handwriting]), timed by [method Ink.schedule].
static func _line_action(words: Array, base: int, seed: int, n: int, hand: String) -> Dictionary:
	var texts := PackedStringArray()
	var emph: Array = []
	var first := -1
	var said := 0
	for w: Variant in words:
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
	# before's) - what the voice is held behind ([PenWaits])
	var done := {}
	for st: Dictionary in sched["strokes"]:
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

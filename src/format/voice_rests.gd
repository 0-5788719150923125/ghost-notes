extends RefCounted
class_name VoiceRests

## VoiceRests - where a voice rests for what is done beside it: the words it may rest after ([method stops]), and a text with the
## rests written into it as hesitations ([method rested]), which the voice keeps ([constant Manuscript.HESITATION]) and no page
## prints.
##
## Pure. Test: tests/format/voice_rests_unit.gd.


## Each of [param n] words, true where it ends a sentence (the voice's own pause) - and, with [param blocks], where it is the last
## of a title, a heading or a note in the margin too: [param lines] as [method HandLayout.written] has them, `{kind, words:
## [{text, index}], bold, margin}`.
static func stops(lines: Array, n: int, blocks: bool) -> Array:
	var out: Array = []
	out.resize(n)
	out.fill(false)
	var stop := RegEx.create_from_string(Manuscript.SENTENCE_END)
	for l: Dictionary in lines:
		if String(l["kind"]) != "line" or (l["words"] as Array).is_empty():
			continue
		for w: Dictionary in l["words"]:
			if int(w["index"]) >= 0 and stop.search(String(w["text"])) != null:
				out[int(w["index"])] = true
		var last := int(((l["words"] as Array).back() as Dictionary)["index"])
		if blocks and last >= 0 and (bool(l.get("bold", false)) or bool(l.get("margin", false))):
			out[last] = true
	return out


## [param body] with each of [param rests] (a place in [param norms], the words as printed, normalized ([method WordMatch.norm])
## -> seconds) a hesitation before the word the voice says for it, matched in order as a page follows the voice ([WordMatch]); a
## word the voice does not say, before the next it does.
static func rested(body: String, norms: PackedStringArray, rests: Dictionary) -> String:
	if rests.is_empty():
		return body
	var at := {}                     # a printed word -> where the voice's word for it begins in the body
	var follow := WordMatch.new()
	var said := RegEx.create_from_string("%s|\\S+" % Manuscript.COMMENT)
	for m in said.search_all(body, body.length() - Manuscript.strip_frontmatter(body).length()):
		if m.get_string().begins_with("<!--"):
			continue
		var k := follow.step(WordMatch.norm(m.get_string()), norms)
		if follow.fresh() and not at.has(k):
			at[k] = m.get_start()
	var cuts := {}                   # where in the body -> seconds
	for k: int in rests:
		for j in range(k, norms.size()):
			if at.has(j):
				cuts[int(at[j])] = float(cuts.get(int(at[j]), 0.0)) + float(rests[k])
				break
	var keys := cuts.keys()
	keys.sort()
	keys.reverse()
	var out := body
	for c: int in keys:
		out = out.insert(c, "<!-- hesitation: %s --> " % String.num(float(cuts[c]), 1))
	return out

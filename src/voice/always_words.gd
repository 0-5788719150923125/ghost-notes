extends RefCounted
class_name AlwaysWords

## AlwaysWords - words said one way wherever they come, told once ([constant Manuscript.ALWAYS]):
##
##   <!-- always: He, Him, His = hit; praise God = excited -->
##
## Each rule is its words (or runs of words), commas between, then the delivery they are said with, in [DeliveryBank]'s terms.
## A word written with a capital is matched where it has that capital and it means something: inside a sentence, never at the
## start of one or of a quotation, where any word has one. Written in lower case it is matched wherever it comes. Either is matched
## with an apostrophe's ending on it too (He's, He'll, God's).
##
## [method in_text] reads the rules of a text, the later of two on one word kept; [method found] finds their words in a passage
## as it is cut ([method ReadingPlan.cut]), for [method DeliveryBank.resolve] to lay under what the script marks: a mark that
## gives a word its own pitch has it, and one that says it plain (`[He]{none}`) leaves it plain. Pure.
##
## Test: tests/voice/always_words_unit.gd.

## What opens a quotation.
const QUOTES := "\"“‘'«"
const APOSTROPHES := ["'", "’"]
const SENTENCE_ENDS := [".", "?", "!"]


## The rules of [param source]: `{words as written: their terms}`.
static func in_text(source: String) -> Dictionary:
	var out := {}
	for m in Manuscript._rx(Manuscript.ALWAYS).search_all(source):
		for rule in m.get_string(1).split(";", false):
			var kv := rule.split("=", true, 1)
			if kv.size() != 2 or kv[1].strip_edges().is_empty():
				continue
			for words in kv[0].split(",", false):
				var key := " ".join(words.replace("\n", " ").split(" ", false))
				if not key.is_empty():
					out[key] = " ".join(kv[1].replace("\n", " ").split(" ", false))
	return out


## Where the words of [param rules] come in [param chunks] (a passage's, [method ReadingPlan.cut]), as places among all its tokens
## in order: `[{words, terms, at: [first, ...]}]`, one for each time, a longer run of words before a shorter one inside it.
static func found(rules: Dictionary, chunks: Array) -> Array:
	var out: Array = []
	if rules.is_empty():
		return out
	var toks: Array = []
	var opens := {}             # the places a sentence or a quotation starts
	for c: Dictionary in chunks:
		var first := {}         # sentence -> seen
		for w: Dictionary in c["words"]:
			var at := toks.size() + int(w["index"])
			if not first.has(w["sentence"]) or QUOTES.contains(String(w["text"]).left(1)):
				opens[at] = true
			first[w["sentence"]] = true
		toks.append_array(c["tokens"])
	var keys := rules.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return a.count(" ") > b.count(" "))
	var taken := {}
	for key: String in keys:
		var words := key.split(" ", false)
		for i in range(toks.size() - words.size() + 1):
			var at := range(i, i + words.size())
			if at.any(func(k: int) -> bool: return taken.has(k)) or not _said(words, toks, i, opens.has(i)):
				continue
			for k: int in at:
				taken[k] = true
			out.append({"words": key, "terms": rules[key], "at": at})
	return out


## Whether [param words] are the tokens from [param i], which [param opens] a sentence or not: in one sentence, an ending only on
## the last.
static func _said(words: PackedStringArray, toks: Array, i: int, opens: bool) -> bool:
	for k in words.size():
		var t: Dictionary = toks[i + k]
		var last := k == words.size() - 1
		var word := words[k]
		var capital := word != word.to_lower()
		if capital and opens and k == 0:
			return false
		var said := String(t.get("cased", t.get("text", ""))) if capital else String(t.get("text", "")).to_lower()
		if said != word and not (last and APOSTROPHES.any(func(a: String) -> bool: return said.begins_with(word + a))):
			return false
		if not last and String(t.get("punct", "")) in SENTENCE_ENDS:
			return false
	return true

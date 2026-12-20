extends RefCounted
class_name NoteMerge

## NoteMerge - one text changed on two machines since they last agreed, made one again: what only one side changed is taken, and
## where both changed the same part THIS side's stands and the other's words are handed back ([code]left[/code]) to be kept as a
## note of their own. Nothing is blended inside a part, and nothing is lost.
##
## A note's parts are its frontmatter and its words ([method note]). An episode's script's are its passages ([method script]): the
## words between the marks that stand alone on a line and name the show's moves ([method passages]), which no hand writes.
##
## Pure. Test: tests/note/note_merge_unit.gd.

## What a note that keeps the words handed back is called, after what they were of.
const LEFT := "%s - changed on the phone"


## The note [param ours] with what [param theirs] changed of it since [param base]: `{text, left}`.
static func note(base: String, ours: String, theirs: String) -> Dictionary:
	if theirs == base or theirs == ours:
		return {"text": ours, "left": ""}
	if ours == base:
		return {"text": theirs, "left": ""}
	var b := String(FrontMatter.split(base)["body"])
	var o := String(FrontMatter.split(ours)["body"])
	var t := String(FrontMatter.split(theirs)["body"])
	var head_theirs := _head(ours, o) == _head(base, b)
	var from := theirs if head_theirs else ours
	if FrontMatter.lf(t) == FrontMatter.lf(b) or FrontMatter.lf(t) == FrontMatter.lf(o):
		return {"text": _with(from, o, ours), "left": ""}
	if FrontMatter.lf(o) == FrontMatter.lf(b):
		return {"text": _with(from, t, theirs), "left": ""}
	return {"text": _with(from, o, ours), "left": t.strip_edges()}


static func _head(raw: String, body: String) -> String:
	return FrontMatter.lf(raw.left(raw.length() - body.length()))


# [param raw] with the words [param body]; [param other], which has them, where its frontmatter cannot be told from its words.
static func _with(raw: String, body: String, other: String) -> String:
	var out := FrontMatter.put_body(raw, body)
	return out if not out.is_empty() or body.is_empty() else other


## A copy, or any text with no parts: `{text, left}`.
static func whole(base: String, ours: String, theirs: String) -> Dictionary:
	if ours == base:
		return {"text": theirs, "left": ""}
	return {"text": ours, "left": "" if theirs == base or theirs == ours else theirs.strip_edges()}


## The script [param ours] with the passages [param theirs] changed since [param base]: `{text, left}`. Where the three are not
## the same moves (the episode was made again) [param ours] stands, and each passage changed there is handed back. [param key] is
## the word its marks begin with.
static func script(base: String, ours: String, theirs: String, key: String) -> Dictionary:
	if theirs == base or theirs == ours:
		return {"text": ours, "left": ""}
	if ours == base:
		return {"text": theirs, "left": ""}
	var b := passages(base, key)
	var o := passages(ours, key)
	var t := passages(theirs, key)
	var left := PackedStringArray()
	var same := _marks(b) == _marks(t)
	var one := same and _marks(b) == _marks(o)
	for i in t.size():
		var words := String(t[i]["words"])
		if same and words == String(b[i]["words"]) or words.strip_edges().is_empty():
			continue
		if one and String(o[i]["words"]) == String(b[i]["words"]):
			o[i]["words"] = words
		elif not (one and String(o[i]["words"]) == words):
			left.append(words.strip_edges())
	return {"text": put_together(o), "left": "\n\n".join(left)}


## The passages of the script [param theirs] that [param base] does not say, as words of their own.
static func changed(base: String, theirs: String, key: String) -> String:
	var had := passages(base, key).map(func(p: Dictionary) -> String: return String(p["words"]).strip_edges())
	return "\n\n".join(passages(theirs, key).map(func(p: Dictionary) -> String: return String(p["words"]).strip_edges()).filter(
		func(words: String) -> bool: return not words.is_empty() and not had.has(words)))


static func _marks(parts: Array[Dictionary]) -> Array:
	return parts.map(func(p: Dictionary) -> String: return p["mark"])


## The script [param text] taken apart: `[{mark, words}]`, each mark its whole line and the words all that follows to the next,
## the first with no mark. [method put_together] gives the text back, byte for byte.
static func passages(text: String, key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var mark := ""
	var at := 0
	for m in RegEx.create_from_string("(?m)^[ \\t]*<!--[ \\t]*%s:[^\\n]*-->[ \\t]*\\n?" % key).search_all(text):
		out.append({"mark": mark, "words": text.substr(at, m.get_start() - at)})
		mark = m.get_string()
		at = m.get_end()
	out.append({"mark": mark, "words": text.substr(at)})
	return out


static func put_together(parts: Array[Dictionary]) -> String:
	return "".join(parts.map(func(p: Dictionary) -> String: return String(p["mark"]) + String(p["words"])))


## The script [param text] with passage [param i] ([method passages]) saying [param words], the blank lines round it as they were.
static func with_passage(text: String, key: String, i: int, words: String) -> String:
	var parts := passages(text, key)
	var was := String(parts[i]["words"])
	var said := was.strip_edges()
	var from := was.find(said) if not said.is_empty() else 0
	parts[i]["words"] = was.left(from) + words.strip_edges() + was.substr(from + said.length())
	return put_together(parts)


## Why [param words], typed where no mark is colored or checked, would break what they are part of, "" where they would not: a
## mark opened and not closed, or one of the show's own ([param key], "" for a text that has none).
static func wrong_in(words: String, key := "") -> String:
	var at := 0
	while true:
		var from := words.find("<!--", at)
		var to := words.find("-->", at)
		if from < 0 and to < 0:
			break
		var next := words.find("<!--", from + 4) if from >= 0 else -1
		if from < 0 or to < from or next >= 0 and next < to:
			return "a mark is not whole: each begins with <!-- and ends with -->"
		at = to + 3
	if not key.is_empty() and passages(words, key).size() > 1:
		return "a \"%s:\" mark is the show's own: take it out" % key
	return ""

extends AgentToolset
class_name TextTools

## TextTools - what a writer can do to one text while it talks it over with its author ([WriterChat]): read it, change a part
## of it, write it whole, for a text that stands beside the note's words (the Direction), read the note, and, for a script, read
## what an actor said in their own recordings ([member actors]), whose lines a voice cued by their name says word for word. Served
## as tools
## ([AgentTools]) like every toolset. Each call reads the text as it stands then (the author may be typing in it), and a
## change lands through [member apply] at once, where the author sees it and can take it back.
##
## A change names a part copied exactly from the text and what replaces it. A part that is not there, or is there more than
## once when one place is meant, is refused with why, so a change never lands where it was not meant. A text with a limit
## ([member most]) is told it, and a change that would take it past is refused with how much over: nothing is ever cut.
##
## Every writer works on its text with these tools, whatever its role: what it reads of them and their answers is the words every
## toolset shares ([constant AgentToolset.SHARED], rules/agents/tools.md).

const RULES := "agents/tools"
const TOOLS := {
	"read": {"writes": "nothing", "by": "_read"},
	"edit": {"args": {"old": {"type": "string"}, "new": {"type": "string"}, "every": {"type": "boolean"}},
		"required": ["old", "new"], "writes": "text", "by": "_edit"},
	"write": {"args": {"text": {"type": "string"}}, "required": ["text"], "writes": "text", "by": "_write"},
	"read_note": {"writes": "nothing", "by": "_read_note", "when": "_has_note"},
	"actor_lines": {"args": {"actor": {"type": "string"}, "words": {"type": "string"}, "from": {"type": "integer"}},
		"required": ["actor"], "writes": "nothing", "by": "_actor_lines", "when": "_has_actors"},
}

## The most of an actor's lines one call of `actor_lines` shows.
const LINES_MOST := 300

## The text as it stands now: `func() -> String`, or null once nobody holds it (the note was left): every call is then refused.
var read_text: Callable
## A change to land: `func(at: int, gone: int, put: String)`, [param gone] characters from [param at] replaced by [param put].
var apply: Callable
## The note's own words, for a text beside them: `func() -> String`. Unset, there is no `read_note`.
var read_note: Callable
## A call is about to be answered: `func()`, so whoever shows the conversation can show what was said before it first.
var calling: Callable
## A change landed: `func(entry: Dictionary)` - `{tool, old, new, count}` for an edit, `{tool, words}` for a text written whole.
var changed: Callable
## What is wrong with the text's marks as it now stands: `func(text: String) -> String`, "" for nothing. Unset, nothing is
## checked; set, every change's answer says it, so a mark nothing plays is put right before the author hears it.
var check: Callable
## The most characters the text holds, 0 for no limit: a change that leaves it longer than this, and longer than it was, is
## refused.
var most := 0
## Whether the text is spoken (a script, a show's brief): the actors of the Dex are offered ([method actor_lines]).
var spoken := false

## The Dex's actors: `func() -> Array` of `{name, said, lines: PackedStringArray}` ([method SampleBank.told]), set by the app;
## unset, there are none. A seam, so a writer's tools compile where the library's recordings cannot be read.
static var actors := Callable()


func instructions() -> String:
	var names := _actors().map(func(a: Dictionary) -> String: return String(a["name"])) if spoken else []
	return say("instructions", {"has_note": read_note.is_valid(), "most": most, "has_actors": not names.is_empty(),
		"actors": ", ".join(names), "actor": String(names[0]) if not names.is_empty() else ""})


## Every operation answers at once: a caller need not await it.
func call_tool(name: String, args: Dictionary) -> Dictionary:
	return answer(name, args)


func _refuse(_name: String) -> Dictionary:
	if calling.is_valid():
		calling.call()
	if not read_text.is_valid() or read_text.call() == null:
		return {"error": reply("closed")}
	return {}


func _has_note() -> bool:
	return read_note.is_valid()


func _read() -> Dictionary:
	var t := _text()
	return {"text": t if not t.is_empty() else reply("empty")}


func _edit(args: Dictionary) -> Dictionary:
	return edit(String(args.get("old", "")), String(args.get("new", "")), bool(args.get("every", false)))


func _write(args: Dictionary) -> Dictionary:
	return write(String(args.get("text", "")))


func _has_actors() -> bool:
	return spoken and not _actors().is_empty()


static func _actors() -> Array:
	var got: Variant = actors.call() if actors.is_valid() else []
	return got if got is Array else []


func _actor_lines(args: Dictionary) -> Dictionary:
	return actor_lines(String(args.get("actor", "")), String(args.get("words", "")), int(args.get("from", 1)))


## What actor [param actor] said, a line each numbered in the order their bank keeps them: those holding every one of
## [param words] where it is given, at most [constant LINES_MOST] from line [param from] on. `{text}`, or `{error}` for no such
## actor.
func actor_lines(actor: String, words := "", from := 1) -> Dictionary:
	var bank := {}
	var names := PackedStringArray()
	for a: Dictionary in _actors():
		names.append(String(a["name"]))
		if String(a["name"]).to_lower() == actor.strip_edges().to_lower():
			bank = a
	if bank.is_empty():
		return {"error": reply("no_actor", {"actor": actor, "actors": ", ".join(names)})}
	var want := words.to_lower().split(" ", false)
	var out := PackedStringArray()
	var all := bank["lines"] as PackedStringArray
	var shown := 0
	var last := 0
	for i in range(maxi(from, 1) - 1, all.size()):
		var t := all[i].strip_edges()
		var low := t.to_lower()
		if not Array(want).all(func(w: String) -> bool: return low.contains(w)):
			continue
		if shown == LINES_MOST:
			out.append(reply("more_lines", {"from": i + 1}))
			break
		out.append("%d. %s" % [i + 1, t])
		shown += 1
		last = i + 1
	if out.is_empty():
		return {"text": reply("no_lines", {"actor": String(bank["name"]), "words": words})}
	return {"text": reply("lines", {"actor": String(bank["name"]), "count": all.size(), "said": String(bank["said"]),
		"last": last}) + "\n\n" + "\n".join(out)}


func _read_note() -> Dictionary:
	var n := String(read_note.call())
	return {"text": n if not n.strip_edges().is_empty() else reply("no_words")}


## [param old] replaced by [param new] in the text: once, or every place it is when [param every]. `{text}` saying what was
## done, or `{error}` saying why nothing was.
func edit(old: String, new: String, every := false) -> Dictionary:
	if old.is_empty():
		return {"error": reply("old_empty")}
	if old == new:
		return {"error": reply("same")}
	var t := _text()
	var n := t.count(old)
	if n == 0:
		return {"error": reply("not_found")}
	if n > 1 and not every:
		return {"error": reply("many", {"count": n})}
	var over := _past_most(t.length(), t.length() + (n if every else 1) * (new.length() - old.length()))
	if not over.is_empty():
		return {"error": over}
	# from the last place to the first, so each place found stands where it was found
	var at := t.rfind(old)
	while at >= 0:
		_put(at, old.length(), new)
		at = t.rfind(old, at - old.length()) if every and at - old.length() >= 0 else -1
	if changed.is_valid():
		changed.call({"tool": "edit", "old": old, "new": new, "count": n})
	return {"text": reply("changed", {"one": n == 1, "count": n}) + _faults()}


## The whole text replaced by [param text].
func write(text: String) -> Dictionary:
	var t := _text()
	if text == t:
		return {"text": reply("unchanged")}
	var over := _past_most(t.length(), text.length())
	if not over.is_empty():
		return {"error": over}
	_put(0, t.length(), text)
	if changed.is_valid():
		changed.call({"tool": "write", "words": text.split(" ", false).size()})
	return {"text": reply("written") + _faults()}


## Why a change from [param was] characters to [param would] is refused, "" where it is taken: past [member most], and longer than
## it stood (one already over may still be shortened).
func _past_most(was: int, would: int) -> String:
	if most <= 0 or would <= most or would <= was:
		return ""
	return reply("too_long", {"most": most, "would": would, "over": would - most})


## What [member check] finds in the text as it now stands, said after a change's answer; "" for nothing.
func _faults() -> String:
	if not check.is_valid():
		return ""
	var f := String(check.call(_text())).strip_edges()
	return "" if f.is_empty() else "\n\n" + reply("faults", {"faults": f})


func _text() -> String:
	var t: Variant = read_text.call() if read_text.is_valid() else null
	return String(t) if t != null else ""


func _put(at: int, gone: int, put: String) -> void:
	if apply.is_valid():
		apply.call(at, gone, put)

extends RefCounted
class_name PlayedTold

## PlayedTold - a session played on a top as an agent is told it: what happened, what it all comes to, who was drawn and what was
## heard. Each is a gatherer a step's prompt asks by name ([constant Pipeline.ASKS]).


## Everyone its pages may show: those with a sheet, and whoever has been drawn who is no thing.
static func drawn(draft: Dictionary, of: Dictionary) -> Array:
	var so := PlayedOut.ledger(draft, of)
	return Pipeline.distinct(so.sheets.keys() + so.pages.drawn.keys().filter(func(n: Variant) -> bool:
		return not bool((so.pages.drawn[n] as Dictionary).get("thing", false))))


## All that has been heard, [param before] and in this stretch: its last [param most] words.
static func heard(draft: Dictionary, before: String, most: int, of: Dictionary) -> String:
	var text := "\n".join(PackedStringArray([before,
		PlayedOut.transcript(draft.get("items", []), draft.get("events", []), String(of.get("rolled", "")))])).strip_edges()
	var words := text.split(" ", false)
	return text if words.size() <= most else "... " + " ".join(words.slice(words.size() - most))


## [param lines] said (`{who, says, over, together, chapter}` each), at most [param most] at once: `over`, over the end of the
## line before, by so many seconds or only just.
static func played_out_said(draft: Dictionary, lines: Variant, most: int, of: Dictionary) -> Dictionary:
	var list: Array = lines if lines is Array else []
	if list.is_empty():
		return {"refused": "no_lines"}
	if list.size() > most:
		return {"refused": "too_many", "count": list.size(), "most": most}
	var people: Array = of["people"]
	var items: Array = (draft.get("items", []) as Array).duplicate()
	for l: Variant in list:
		if not l is Dictionary:
			return {"refused": "not_a_line"}
		var line: Dictionary = l
		var who := Pipeline.spelled(people, str(line.get("who", "")))
		if not people.has(who):
			return {"refused": "nobody", "name": str(line.get("who", "")), "people": ", ".join(PackedStringArray(people))}
		var words := PlayedOut.spoken(str(line.get("says", "")), String(of.get("marks", "")))
		if words.is_empty():
			return {"refused": "wordless", "who": who}
		var item := {"who": who, "says": words}
		var over: Variant = line.get("over")
		if over is bool and over:
			item["over"] = 0.0
		elif (over is float or over is int) and float(over) > 0.0:
			item["over"] = clampf(float(over), PlayedOut.OVER.x, PlayedOut.OVER.y)
		if line.get("together") is bool and line["together"]:
			item["together"] = true
		var named := PlayedOut._named(str(line.get("chapter", "")))
		if not named.is_empty():
			items.append({"chapter": named})
		items.append(item)
	return {"draft": draft.merged({"items": items}, true)}


## This stretch as a script ([MarkedScript]), chapter [param chapter] opening it where one is named: each line under its speaker's
## cue, an overlap's mark after the cue, each act's on a line of its own. Whoever runs it speaks as the reader ([constant
## Manuscript.NARRATOR]).
static func played_out_script(draft: Dictionary, chapter: String, of: Dictionary) -> Dictionary:
	var items: Array = (draft.get("items", []) as Array).duplicate()
	var named := PlayedOut._named(chapter)
	if not named.is_empty():
		if not items.is_empty() and (items[0] as Dictionary).has("chapter"):
			items.remove_at(0)
		items.push_front({"chapter": named})
	return {"text": PlayedOut.composed(items, of), "items": items}


## What [param who]'s sheet says now, a line a field.
static func played_out_sheet(draft: Dictionary, of: Dictionary, who: String) -> String:
	var fields: Dictionary = PlayedOut.ledger(draft, of).sheets.get(who, {})
	return "\n".join(PackedStringArray(fields.keys().map(func(k: Variant) -> String: return "%s: %s" % [k, Ledger.plain(fields[k])])))


## How far this stretch of it has come: its `words`, how many of each mark (`marks`), the mark it stands on now (`last`, "" for
## words), and the words said (`bare`) since the last of [param shown].
static func tally(items: Array, shown: Array) -> Dictionary:
	var out := {"words": 0, "marks": {}, "last": "", "bare": 0}
	for it: Dictionary in items:
		var mark := String(it.get("mark", ""))
		out["last"] = mark
		if not mark.is_empty():
			out["marks"][mark] = int((out["marks"] as Dictionary).get(mark, 0)) + 1
			out["bare"] = 0 if shown.has(mark) else out["bare"]
		var n := String(it.get("says", "")).split(" ", false).size()
		out["words"] += n
		out["bare"] += n
	return out


## What is heard while each page of [param kept] is up, by page: `[{who, says}]` out of its [param script], and `{table: true}`
## where the view goes to the top between them (a roll, a figure moved).
static func heard_over(key: String, kept: Dictionary, script: Variant) -> Array:
	var out: Array = (kept.get("pages", []) as Array).map(func(_p: Variant) -> Array: return [])
	var pages := PlayedKind._page_of(kept)
	for t: Dictionary in PlayedKind.of(key)._turns(DataPath.text(script)):
		var i := int(pages.get(int(t["page"]), -1))
		if i < 0:
			continue
		var over: Array = out[i]
		if String(t["view"]) in ["glance", "top"] and (over.is_empty() or not (over.back() as Dictionary).has("table")):
			over.append({"table": true})
		if not String(t["text"]).is_empty():
			over.append({"who": t["who"], "says": " ".join(String(t["text"]).split("\n"))})
	return out

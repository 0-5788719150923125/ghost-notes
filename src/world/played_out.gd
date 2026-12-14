extends RefCounted
class_name PlayedOut

## PlayedOut - a session as it is played: what is said and what is done, in the order it happens, and the script that makes. It is
## plain data, `{items, events}`: `events` everything that has happened, in the stretches before too ([Ledger]), and `items` this
## stretch of its script, `{who, says, over, together}`, `{mark, id}` or `{chapter}` each. Nothing written can contradict an act,
## which came first, and nothing here takes one back.
##
## What it is played as (`of`): `people`, whoever runs it first, as its voices are named; `kind`, its row of `data/played/`
## ([PlayedKind]); `sheets`, what is so of each as it begins; `land`, the model's land it is played on ({} for maps laid as it
## goes); `marks`, the word its script's marks begin with ([Moves]); `rolled`, the line of rules/ a throw is heard as. One with
## nothing but people is only talk.
##
## What is asked is answered with the session as it is then, `{draft, ...}`, or turned away with nothing changed: `{refused,
## ...}`, the reply it is, or `{error}`, the ledger's own words.
##
## Pure, any thread. Test: tests/world/played_out_unit.gd.

## How far a line may come in over the one before (seconds), where it says: less is heard as one voice handing straight on to the
## next.
const OVER := Vector2(0.5, 3.0)


## The state of [param draft], played as [param of].
static func ledger(draft: Dictionary, of: Dictionary) -> Ledger:
	var kind := PlayedKind.of(String(of["kind"]))
	var land: Dictionary = of.get("land", {})
	return Ledger.of(String(kind.row["ledger"]), of.get("sheets", {}), draft.get("events", []), kind.land.map_of(land)
		if not land.is_empty() else {})


## [param lines] said (`{who, says, over, together, chapter}` each), at most [param most] at once: `over`, over the end of the
## line before, by so many seconds or only just.
static func said(draft: Dictionary, lines: Variant, most: int, of: Dictionary) -> Dictionary:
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
		var words := spoken(str(line.get("says", "")), String(of.get("marks", "")))
		if words.is_empty():
			return {"refused": "wordless", "who": who}
		var item := {"who": who, "says": words}
		var over: Variant = line.get("over")
		if over is bool and over:
			item["over"] = 0.0
		elif (over is float or over is int) and float(over) > 0.0:
			item["over"] = clampf(float(over), OVER.x, OVER.y)
		if line.get("together") is bool and line["together"]:
			item["together"] = true
		var named := _named(str(line.get("chapter", "")))
		if not named.is_empty():
			items.append({"chapter": named})
		items.append(item)
	return {"draft": draft.merged({"items": items}, true)}


## What a person can say of [param text]: its words and the voice's own marks, never a direction, a change of speaker or a mark
## that begins with [param marks].
static func spoken(text: String, marks := "") -> String:
	var t := Manuscript._rx(Manuscript.SPEAKER).sub(PassageText.clean_spoken(text), "", true)
	for bad: String in ["speaker", marks]:
		if not bad.is_empty() and t.contains("<!-- " + bad):
			t = Manuscript._rx("<!--\\s*(?:speaker|%s)\\s*:[^>]*-->" % marks).sub(t, "", true)
	return t.strip_edges()


## [param acts] done one after another, each a method of the [Ledger] (`do`) handed `with`: its `mark` put in the script where a
## viewer sees it, and `watch` kept of it where it is given. `spot`: which of `with` is a place - as it is, or by its name on the
## land, beside what stands there. One that only goes `first` is nothing by itself: passed over where it is turned away, and not
## done where what it is for is not. Past the first, one turned away (`wrong`, its words) ends them, those before it done.
## Answered with the `words` of each and the last `event`.
static func acted(draft: Dictionary, of: Dictionary, acts: Array) -> Dictionary:
	var so := ledger(draft, of)
	var items: Array = (draft.get("items", []) as Array).duplicate()
	var words: Array = []
	var last := {}
	var wrong := ""
	for act: Dictionary in acts:
		var with: Array = (act.get("with", []) as Array).duplicate()
		if act.has("spot"):
			var at := int(act["spot"])
			var spot := _spot(with[at], String(with[0]), so, of)
			if spot.is_empty():
				return _nowhere(with[at], of)
			with[at] = spot
		var got: Dictionary = so.callv(StringName(act["do"]), with)
		if not bool(got["ok"]):
			if bool(act.get("first", false)):
				continue
			if words.is_empty():
				return {"error": String(got["words"])}
			wrong = String(got["words"])
			break
		var event: Dictionary = got["event"]
		if act.get("watch") != null:
			event["watch"] = act["watch"]
		if act.has("mark"):
			items.append({"mark": String(act["mark"]), "id": int(event["id"])})
		if not bool(act.get("first", false)):
			words.append(String(got["words"]))
			last = event
	return {"draft": draft.merged({"items": items, "events": so.events}, true), "words": words, "wrong": wrong, "event": last}


# Where [param v] is on the map: `[x, y]`, or the place it names on the land, for [param figure]; [] for nowhere.
static func _spot(v: Variant, figure: String, so: Ledger, of: Dictionary) -> Array:
	if v is Array:
		return v
	var land: Dictionary = of.get("land", {})
	if land.is_empty() or not v is String:
		return []
	var taken: Array = []
	for name: String in so.figures:
		if name != figure:
			taken.append((so.figures[name] as Dictionary)["at"])
	return PlayedKind.of(String(of["kind"])).land.room_at(land, String(v), taken)


static func _nowhere(v: Variant, of: Dictionary) -> Dictionary:
	var land: Dictionary = of.get("land", {})
	if land.is_empty():
		return {"refused": "on_the_map"}
	return {"refused": "no_place", "name": DataPath.text(v),
		"places": ", ".join(PackedStringArray((land.get("places", []) as Array).map(func(p: Dictionary) -> String: return String(p["name"]))))}


static func _named(chapter: String) -> String:
	return " ".join(chapter.strip_edges().split("\n", false))


# --- reading it -------------------------------------------------------------------------------------------

## Everything as it stands, in words.
static func state(draft: Dictionary, of: Dictionary) -> String:
	return ledger(draft, of).describe()


## What [param who]'s sheet says now, a line a field.
static func sheet(draft: Dictionary, of: Dictionary, who: String) -> String:
	var fields: Dictionary = ledger(draft, of).sheets.get(who, {})
	return "\n".join(PackedStringArray(fields.keys().map(func(k: Variant) -> String: return "%s: %s" % [k, Ledger.plain(fields[k])])))


## Everyone its pages may show: those with a sheet, and whoever has been drawn who is no thing.
static func drawn(draft: Dictionary, of: Dictionary) -> Array:
	var so := ledger(draft, of)
	return Pipeline.distinct(so.sheets.keys() + so.pages.drawn.keys().filter(func(n: Variant) -> bool:
		return not bool((so.pages.drawn[n] as Dictionary).get("thing", false))))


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


## [param items] as they were heard: each line with its speaker, each throw of [param events] as what was seen to land, by line
## [param rolled] of rules/.
static func transcript(items: Array, events: Array, rolled: String) -> String:
	var by_id := {}
	for e: Dictionary in events:
		by_id[int(e.get("id", 0))] = e
	var out := PackedStringArray()
	for it: Dictionary in items:
		if it.has("says"):
			out.append("%s: %s" % [it["who"], it["says"]])
		elif String(it.get("mark", "")) == "roll":
			var e: Dictionary = by_id.get(int(it["id"]), {})
			out.append(Rules.say(rolled,
				{"who": String(e.get("who", "")), "words": String(e.get("words", "")), "hidden": bool(e.get("hidden", false))}))
	return "\n".join(out)


## All that has been heard, [param before] and in this stretch: its last [param most] words.
static func heard(draft: Dictionary, before: String, most: int, of: Dictionary) -> String:
	var text := "\n".join(PackedStringArray([before,
		transcript(draft.get("items", []), draft.get("events", []), String(of.get("rolled", "")))])).strip_edges()
	var words := text.split(" ", false)
	return text if words.size() <= most else "... " + " ".join(words.slice(words.size() - most))


## This stretch as a script ([MarkedScript]), chapter [param chapter] opening it where one is named: each line under its speaker's
## cue, an overlap's mark after the cue, each act's on a line of its own. Whoever runs it speaks as the reader ([constant
## Manuscript.NARRATOR]).
static func script(draft: Dictionary, chapter: String, of: Dictionary) -> Dictionary:
	var items: Array = (draft.get("items", []) as Array).duplicate()
	var named := _named(chapter)
	if not named.is_empty():
		if not items.is_empty() and (items[0] as Dictionary).has("chapter"):
			items.remove_at(0)
		items.push_front({"chapter": named})
	return {"text": composed(items, of), "items": items}


static func composed(items: Array, of: Dictionary) -> String:
	var out := PackedStringArray()
	var last := ""
	for it: Dictionary in items:
		if it.has("chapter"):
			out.append("<!-- chapter: %s -->" % it["chapter"])
		elif it.has("mark"):
			out.append("<!-- %s: %s %d -->" % [of["marks"], it["mark"], int(it["id"])])
		else:
			var cue := Manuscript.NARRATOR if it["who"] == (of["people"] as Array)[0] else String(it["who"])
			var lines := PackedStringArray()
			if cue != last or it.has("over") or it.has("together"):
				lines.append("<!-- speaker: %s -->" % cue)
			last = cue
			if it.has("together"):
				lines.append("<!-- together -->")
			elif it.has("over"):
				lines.append("<!-- over -->" if float(it["over"]) <= 0.0 else "<!-- over: %s -->"
					% String.num(float(it["over"]), 2))
			lines.append(String(it["says"]))
			out.append("\n".join(lines))
	return "\n\n".join(out)


# --- as it is kept ----------------------------------------------------------------------------------------

## Stretch [param step] handed in as [param reply] (`{text, items, events}`), as it is kept: its words, in the voices of [param
## people]; beside them its events (written first, so words that are there have theirs) and what was heard, for whoever plays the
## next. `{error}`, line [param empty] of rules/, for one with no words.
static func kept(step: String, people: Array, reply: String, rolled: String, empty: String) -> Dictionary:
	var got := DataPath.record(JSON.parse_string(reply))
	if DataPath.text(got.get("text")).is_empty():
		return {"error": Rules.say(empty)}
	var events: Array = got["events"] if got.get("events") is Array else []
	var items: Array = got["items"] if got.get("items") is Array else []
	return {"beside": {PlayedKind.events_file(step): JSON.stringify(events), heard_file(step): transcript(items, events, rolled)},
		"keeps": PassageText.own_voices(String(got["text"]), PassageText.other_voices(people), String(people[0])
			if not people.is_empty() else "")}


## The file of an episode's folder what was heard in stretch [param step] is kept in.
static func heard_file(step: String) -> String:
	return "heard_%s.txt" % step.trim_prefix("say:")


## What was heard in [param ep] before stretch [param step].
static func heard_before(ep: Episode, step: String) -> String:
	var out := PackedStringArray()
	for one: String in ep.steps():
		if one == step:
			break
		var text := FileAccess.get_file_as_string(ep.dir.path_join(heard_file(one))) if one.begins_with("say:") else ""
		if not text.is_empty():
			out.append(text)
	return "\n".join(out)

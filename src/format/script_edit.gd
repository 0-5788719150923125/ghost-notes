extends RefCounted
class_name ScriptEdit

## ScriptEdit - a script of moves ([MarkedScript]) as a person reads and changes it, and what their change comes to: the script is
## joined from an episode's passages ([method joined]), read with each mark of what happened saying what it was ([method read_as],
## [method line_said]), and what is written over it is taken back to the passages it came from ([method taken_back]), its faults
## said a passage at a time ([method faults_in]).
##
## A move that happened stands as it did, but one its row lets a person reword ([member Moves.Move.reworded]): its words after the
## bar ("NAME: what it shows") are the event's, one taken out is gone from the script, and a new one (`<!-- table: picture new |
## NAME: what it shows -->`) is the last thing that happened, so nothing made of those before it changes its number.
##
## Pure but for the episode's own files. Test: tests/format/script_edit_unit.gd, tests/world/episode_script_check.gd.


## The script of [param ep], by the moves of [param key]: each of [param moves] (`{kind, THING, last, say}`, `say` the step whose
## words are said after it) marked, and its words. One [param played] leaves out a stretch that was never played.
##
## [param breaks] are the seconds nobody speaks between one passage and the next, in order: a silence at the head of each after
## the first, but one whose words begin with a silence of their own. With [param wordless] (`[least, most]` minutes) nobody speaks
## at all: each move is followed by its even share of that long, in silence - until a passage is given words, by a hand or an
## agent, when the passages are the script as in any episode.
static func joined(key: String, moves: Array, ep: Episode, played: bool, breaks: Variant = [],
	wordless: Variant = null) -> String:
	var by := MarkedScript.of(key)
	var thing := by.moves.thing
	var passages: Array = []
	# (nobody speaks only while nobody has written words: a passage written by hand or by an agent is the script's)
	var written := ep != null and moves.any(func(mv: Dictionary) -> bool:
		return not String(mv.get("say", "")).is_empty() and _has_words(ep.read_text(String(mv["say"]))))
	if wordless is Array and (wordless as Array).size() > 1 and not written:
		var long := (float(wordless[0]) + float(wordless[1])) * 30.0
		for mv: Dictionary in moves:
			passages.append({"kind": mv["kind"], thing: mv.get(thing, 0), "last": mv.get("last", mv.get(thing, 0)),
				"text": "<!-- quiet: %.1f -->" % (long / float(moves.size()))})
		return by.compose(passages)
	for mv: Dictionary in _stood(moves, ep, played):
		var text := ep.read_text(String(mv["say"])) if not String(mv.get("say", "")).is_empty() else ""
		var k := passages.size() - 1
		if breaks is Array and k >= 0 and k < (breaks as Array).size() and not text.strip_edges().is_empty() \
				and MarkedScript.quiet_at_start(text) <= 0.0 and float(breaks[k]) > 0.0:
			text = "<!-- quiet: %d -->\n\n%s" % [roundi(float(breaks[k])), text.strip_edges()]
		passages.append({"kind": mv["kind"], thing: mv.get(thing, 0), "last": mv.get("last", mv.get(thing, 0)), "text": text})
	return by.compose(passages)


## Whether [param text] says anything: words, beside its marks.
static func _has_words(text: String) -> bool:
	return not RegEx.create_from_string("(?s)<!--.*?-->").sub(text, "", true).strip_edges().is_empty()


## Those of [param moves] the script of [param ep] has: one [param played] has none for a stretch never played.
static func _stood(moves: Array, ep: Episode, played: bool) -> Array:
	return moves if not played else moves.filter(func(mv: Dictionary) -> bool: return String(mv["kind"]) != "work" \
		or not ep.read_text(String(mv.get("say", ""))).is_empty())


# --- as it is read ------------------------------------------------------------------------------------------------------------

## What the mark on [param line] of a script in marks [param key] says, for the person reading it; "" for a line with none.
static func line_said(key: String, line: String) -> String:
	var by := MarkedScript.of(key)
	var found := by.marks_in(line)
	if found.is_empty():
		return ""
	var m := found[0]
	var said := m.get_string(3).strip_edges()
	return "%s %s: %s  - %s" % [m.get_string(1).capitalize(), m.get_string(2), said if not said.is_empty() else "(nothing more)",
		"its words may be changed" if by.moves.move(m.get_string(1)).reworded else "stands as it happened"]


## Script [param text] in marks [param key] with each mark of [param events] (what happened, each by its `id`) saying what it was
## after a bar. That is read back only of one that may be reworded; every other's is for reading.
static func read_as(key: String, text: String, events: Array) -> String:
	var by := MarkedScript.of(key)
	var by_id := _by_id(events)
	return _marked_again(by, text, func(m: RegExMatch) -> String:
		var id := m.get_string(2)
		return _mark(by, m.get_string(1), id,
			_event_said(by, m.get_string(1), by_id.get(int(id), {}) if id.is_valid_int() else {})))


## [param text] with every mark of a move written again as [param write] says its match.
static func _marked_again(by: MarkedScript, text: String, write: Callable) -> String:
	var out := ""
	var at := 0
	for m in by.marks_in(text):
		out += text.substr(at, m.get_start() - at) + String(write.call(m))
		at = m.get_end()
	return out + text.substr(at)


static func _mark(by: MarkedScript, kind: String, id: String, said := "") -> String:
	return "<!-- %s: %s%s%s -->" % [by.moves.mark, kind, (" " + id) if not id.is_empty() else "",
		(" | " + said) if not said.is_empty() else ""]


static func _by_id(events: Array) -> Dictionary:
	var out := {}
	for e: Dictionary in events:
		out[int(e.get("id", 0))] = e
	return out


## What a mark of [param kind] says it is, from its event [param e]: its line of rules/ ([member Moves.said]), "" for one with
## none.
static func _event_said(by: MarkedScript, kind: String, e: Dictionary) -> String:
	var line := by.moves.said + kind
	if e.is_empty() or not Rules.has(line):
		return ""
	var told := {"name": "", "looks": "", "who": "", "notation": "", "why": "", "words": "", "figure": "", "to": "", "at": ""}
	for field: String in told:
		told[field] = str(e.get(field, ""))
	return " ".join(Rules.say(line, told).replace("-->", "").replace("--", "-").replace(">", "").split("\n", false)).strip_edges()


# --- as it is taken back --------------------------------------------------------------------------------------------------------

## What a hand's edit [param text] of the script of [param ep] comes to: `{"writes": {a step: its words}, "beside": {a file: its
## text}}`, the passages changed here alone - one the same as in [param base], the text as it was read, is left as [param ep] has
## it, so a passage made again meanwhile is never written back as it was. Its marks are the show's moves, the same in the same
## order: the words between them, and every mark among the words, are the hand's. `{"error": why}` where a mark of the show's was
## changed, or words hold a new one that nothing plays ([param marks], the pattern of those a passage may carry). One [param
## played] has what happened in it marked among its words ([method _happened]), and its events' files are `beside`.
static func taken_back(key: String, text: String, base: String, moves: Array, ep: Episode, marks: Variant,
	played: bool) -> Dictionary:
	var by := MarkedScript.of(key)
	var thing := by.moves.thing
	var now := _happened(by, text, moves, ep) if played else {"text": text, "beside": {}}
	if now.has("error"):
		return now
	var stood := _stood(moves, ep, played)
	var parts := by.split(String(now["text"]), played)
	if not String((parts[0] as Dictionary)["text"]).is_empty():
		return {"error": "the script has words before its first mark, where no passage is"}
	var marked: Array = parts.slice(1)
	if marked.size() != stood.size():
		return {"error": "the script has %d marks where the show has %d moves: edit the words between them, and leave the marks as they are" % [marked.size(), stood.size()]}
	var before: Array = by.split(_bare(by, base) if played else base, played).slice(1) if not base.is_empty() else []
	var writes := {}
	for i in stood.size():
		var mv: Dictionary = stood[i]
		var p: Dictionary = marked[i]
		if String(p["kind"]) != String(mv["kind"]) or int(p[thing]) != int(mv.get(thing, 0)):
			return {"error": "mark %d is \"%s %d\" where the show has \"%s %d\": the marks are the show's moves" \
				% [i + 1, String(p["kind"]), int(p[thing]), String(mv["kind"]), int(mv.get(thing, 0))]}
		var say := String(mv.get("say", ""))
		if say.is_empty():
			if not String(p["text"]).is_empty():
				return {"error": "the words after mark %d (%s) have no passage to go in: that move has none"
					% [i + 1, String(mv["kind"])]}
			continue
		if before.size() == marked.size() and String((before[i] as Dictionary)["text"]) == String(p["text"]):
			continue
		if ep.read_text(say).strip_edges() != String(p["text"]):
			var odd: Array = PassageText.odd_marks(String(p["text"]), String(marks) if marks is String else "") if not played \
				else PackedStringArray()
			# (one its writer put there is its work's, whose names only the making of it knows)
			odd = odd.filter(func(m: String) -> bool: return not ep.read_text(say).contains(m))
			if not odd.is_empty():
				return {"error": "%s after mark %d (%s) is no mark the show plays: write it as one it knows, or take it out" \
					% [odd[0], i + 1, String(mv["kind"])]}
			writes[say] = String(p["text"])
	return {"writes": writes, "beside": now["beside"]}


## [param text] with nothing after any mark's bar.
static func _bare(by: MarkedScript, text: String) -> String:
	return _marked_again(by, text, func(m: RegExMatch) -> String: return _mark(by, m.get_string(1), m.get_string(2)))


## [param text] with its marks of what happened bare, a new one numbered, and the files of the events one was reworded in or added
## to: `{text, beside}`, or `{error}` where another mark is not as it stood.
static func _happened(by: MarkedScript, text: String, moves: Array, ep: Episode) -> Dictionary:
	var fixed := func(t: String) -> Array:
		return by.marks_in(t).filter(func(m: RegExMatch) -> bool: return not by.moves.move(m.get_string(1)).reworded).map(
			func(m: RegExMatch) -> String: return "%s %s" % [m.get_string(1), m.get_string(2)])
	var was: Array = fixed.call(ep.read_text("script"))
	var now: Array = fixed.call(text)
	if was != now:
		for i in mini(was.size(), now.size()) + 1:
			if i >= was.size() or i >= now.size() or was[i] != now[i]:
				return {"error": "the marks are as it happened: \"%s\" is where \"%s\" was - edit the words and what may be given others (%s), and leave the rest as it stands"
					% [now[i] if i < now.size() else "nothing", was[i] if i < was.size() else "nothing",
					", ".join(PackedStringArray(by.moves.keys().filter(func(k: String) -> bool: return by.moves.move(k).reworded)))]}
	var by_id := _by_id(ep.fact("events_now") as Array)
	var last: int = by_id.keys().reduce(func(a: int, b: int) -> int: return maxi(a, b), 0)
	var reworded := {}
	var made: Array = []
	var wrong: Array[String] = []
	var bare := _marked_again(by, text, func(m: RegExMatch) -> String:
		var kind := m.get_string(1)
		var id := m.get_string(2)
		if not by.moves.move(kind).reworded:
			return _mark(by, kind, id)
		var said := m.get_string(3).strip_edges()
		var colon := said.find(":")
		var name := said.substr(0, colon).strip_edges() if colon > 0 else ""
		var looks := said.substr(colon + 1).strip_edges() if colon > 0 else said
		if id == "new":
			if looks.is_empty():
				wrong.append("a new %s says what it shows: %s" % [kind, _mark(by, kind, "new", "NAME: what it shows")])
			id = str(last + made.size() + 1)
			made.append({"id": int(id), "kind": kind, "name": name if not name.is_empty() else looks.left(40), "looks": looks,
				"shows": []})
		elif not id.is_valid_int() or not by_id.has(int(id)):
			wrong.append("there is no %s %s in this episode: a new one is written \"%s new\"" % [kind, id, kind])
		elif not looks.is_empty():
			var e: Dictionary = by_id[int(id)]
			if looks != String(e.get("looks", "")) or (not name.is_empty() and name != String(e.get("name", ""))):
				reworded[int(id)] = {"name": name if not name.is_empty() else String(e.get("name", "")), "looks": looks}
		return _mark(by, kind, id))
	if not wrong.is_empty():
		return {"error": wrong[0]}
	return {"text": bare, "beside": _events_as(reworded, made, moves, ep)}


## The files of the events of [param ep] with those of [param reworded] (an event's id -> the fields that are other) as they now
## are, and [param made] the last of the last one's.
static func _events_as(reworded: Dictionary, made: Array, moves: Array, ep: Episode) -> Dictionary:
	var out := {}
	if reworded.is_empty() and made.is_empty():
		return out
	var files := moves.map(func(mv: Dictionary) -> String: return Episode.events_file(String(mv.get("say", "")))).filter(
		func(f: String) -> bool: return FileAccess.file_exists(ep.dir.path_join(f)))
	for i in files.size():
		var got: Variant = Episode.json_at(ep.dir.path_join(String(files[i])))
		if not (got is Array):
			continue
		var list: Array = DataPath.copy(got)
		for e: Dictionary in list:
			e.merge(reworded.get(int(e.get("id", 0)), {}) as Dictionary, true)
		if i == files.size() - 1:
			list.append_array(made)
		out[files[i]] = JSON.stringify(list)
	return out


## What is wrong with the marks of script [param text], a line a passage as its writer is told it, "" for nothing: one that
## nothing plays ([param marks]), and what format [param format] finds (its `reader_check`, told [param about]).
static func faults_in(key: String, text: String, format: String, marks: Variant, about: Dictionary) -> String:
	var by := MarkedScript.of(key)
	var out := PackedStringArray()
	for d: Dictionary in by.split(text).slice(1):
		var t := String(d.get("text", ""))
		if t.is_empty():
			continue
		var said := PackedStringArray()
		var odd := PassageText.odd_marks(t, String(marks) if marks is String else "")
		if not odd.is_empty():
			said.append(Rules.say("table/show.no_mark", {"marks": ", ".join(odd)}))
		var check: Variant = Format.answer(format, "reader_check", [t, about])
		if check is String and not String(check).is_empty():
			said.append(String(check))
		if not said.is_empty():
			var n := int(d.get(by.moves.thing, 0))
			out.append(Rules.say("table/show.passage_faults", {"mark": "%s: %s%s" % [by.moves.mark, String(d.get("kind", "")),
				(" %d" % n) if n > 0 else ""], "faults": "; ".join(said)}))
	return "\n".join(out)

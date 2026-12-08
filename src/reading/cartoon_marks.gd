extends RefCounted
class_name CartoonMarks

## CartoonMarks - what a voiced cartoon's script marks beside its words (next/figures_3d.md), each timed at the word after it as
## the take says it - the script's spoken words matched to the take's own as head marks are ([method HeadMarks.heard]).
##
## ACTS ([method timed]): `<!-- act: ACTION -->` has whoever says the word after it play the action of that name ([FigureActions]:
## the app's or one kept in the library), and `<!-- act: NAME, ACTION -->` has the one of the cast named play it, held for as long
## as a take of it can last ([method FigureTake.span_of]); another act of the same one cuts it short. A show whose cast is drawn
## shows none.
##
## SHOTS ([method shots]): `<!-- shot: NAME -->` puts the camera close on one of the cast, `<!-- shot: wide -->` on the scene's
## home shot, from the word after it until the next turn after it begins ([method Coverage.marked]): what the camera covers
## between is the author's.
##
## Laid over a voiced cartoon's keys as channels ([method channels]: `NAME.act`, `NAME.act_t`, `NAME.act_seed`, [CartoonKeys]),
## each act its own take, seeded by the show and its place in the script, so the same moment plays the same take however it is
## reached. AN UNKNOWN NAME IS AN ERROR: an action there is none of, a name not in the cast, or a word no one of the cast says,
## left out and said. A mark's own words are never spoken. Pure. Test: tests/reading/cartoon_marks_unit.gd.

## A mark of its kind (`act`, `shot`): group 1 its words.
const MARK := "<!--\\s*%s\\s*:\\s*([^>]*?)\\s*-->"
## The word a shot mark names the scene's home shot by.
const WIDE := "wide"
## How long an act eases in from the keys and back to them (s).
const EASE := 0.3


## [param body]'s marks of kind [param which] (`act`, `shot`) and its spoken words: `{marks: [{after, words}], spoken}` - `after`
## how many spoken words come before it.
static func read(body: String, which := "act") -> Dictionary:
	var src := Manuscript.strip_frontmatter(body)
	var mark := RegEx.create_from_string(MARK % which)
	var marks: Array = []
	var spoken := PackedStringArray()
	for raw_line in src.split("\n"):
		var line := String(raw_line)
		var stripped := line.strip_edges()
		if stripped.begins_with("#") or stripped == "---" or stripped == "***":
			continue
		var at := 0
		for m in mark.search_all(line):
			spoken.append_array(HeadMarks.words_of(line.substr(at, m.get_start() - at)))
			at = m.get_end()
			marks.append({"after": spoken.size(), "words": m.get_string(1)})
		spoken.append_array(HeadMarks.words_of(line.substr(at)))
	return {"marks": marks, "spoken": spoken}


## Whether [param body] has marks of kind [param which] at all.
static func has_marks(body: String, which := "act") -> bool:
	return RegEx.create_from_string(MARK % which).search(body) != null


## [param body]'s shot marks timed on [param words] (from where a reading started part way, [param start]), each at the start of
## the word after it: `{shots: [{at, on}], errors}` as [method Coverage.marked] takes them - `on` a speaker key of [param cast],
## "" the home shot. A mark whose word is not heard yet is left out, and so, said in `errors`, is one naming none of the cast.
static func shots(body: String, words: Array, cast: PackedStringArray, start := {}) -> Dictionary:
	var d := read(body, "shot")
	var marks: Array = d["marks"]
	var out: Array = []
	var errors := PackedStringArray()
	if marks.is_empty():
		return {"shots": out, "errors": errors}
	var h := HeadMarks.heard(d, words, start)
	for m: Dictionary in marks:
		var at := HeadMarks.said_at(h["f"], int(m["after"]), int(h["from"]))
		if at == ReadingFollower.NO_TIME:
			continue
		var on := Speech.key_of(String(m["words"]))
		if on == WIDE:
			out.append({"at": at, "on": ""})
		elif cast.has(on):
			out.append({"at": at, "on": on})
		else:
			errors.append("a shot mark names \"%s\", neither %s nor one of the cast" % [on, WIDE])
	return {"shots": out, "errors": errors}


## [param body]'s act marks timed on [param words] (a take's: each `{text, t0, t1, speaker}`; from where a reading started part
## way, [param start]), each at the start of the word after it: `{acts: [{at, who, action, k}], errors}` - `who` a speaker key
## ([method Speech.key_of]), `k` the mark's place in the script. A mark whose word is not heard yet is left out, and so, said in
## `errors`, is one naming an action there is none of or no one of [param cast] (speaker keys).
static func timed(body: String, words: Array, cast: PackedStringArray, start := {}) -> Dictionary:
	var d := read(body)
	var marks: Array = d["marks"]
	var acts: Array = []
	var errors := PackedStringArray()
	if marks.is_empty():
		return {"acts": acts, "errors": errors}
	var h := HeadMarks.heard(d, words, start)
	for i in marks.size():
		var m: Dictionary = marks[i]
		var at := HeadMarks.said_at(h["f"], int(m["after"]), int(h["from"]))
		if at == ReadingFollower.NO_TIME:
			continue
		var parts := String(m["words"]).split(",", false)
		var action := String(parts[parts.size() - 1]).strip_edges() if not parts.is_empty() else ""
		var who := Speech.key_of(String(parts[0])) if parts.size() > 1 else _speaker_at(words, at)
		if FigureActions.row_of(action).is_empty():
			errors.append("an act mark names no action \"%s\"" % action)
		elif not cast.has(who):
			errors.append("an act mark's \"%s\" is played by %s, not one of the cast" % [action, "no one" if who.is_empty() else
				"\"%s\"" % who])
		else:
			acts.append({"at": at, "who": who, "action": action, "k": i})
	return {"acts": acts, "errors": errors}


## Acts [param acts] ([method timed]) as a voiced cartoon's channels ([CartoonKeys]), each seeded by [param seed] and its place
## in the script: `{NAME.act, NAME.act_t, NAME.act_seed}` for each of the cast that acts, held from its word for as long as a take
## of it can last, or until that one's next act.
static func channels(acts: Array, seed: int) -> Dictionary:
	var by := {}
	for a: Variant in acts:
		var who := String((a as Dictionary)["who"])
		if not by.has(who):
			by[who] = []
		(by[who] as Array).append(a)
	var out := {}
	for who: Variant in by:
		var list: Array = by[who]
		list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["at"]) < float(y["at"]))
		# (between acts `act` is nothing and the others are not read: each act's keys hold its own values, its first and last)
		var act: Array = [{"t": 0.0, "v": ""}]
		var act_t: Array = []
		var act_seed: Array = []
		for i in list.size():
			var a: Dictionary = list[i]
			var t0 := float(a["at"])
			var span := FigureTake.span_of(FigureActions.row_of(String(a["action"])))
			var t1 := t0 + span
			if i + 1 < list.size():
				t1 = minf(t1, float((list[i + 1] as Dictionary)["at"]))
			act.append_array([{"t": t0, "v": String(a["action"])}, {"t": t1, "v": ""}])
			act_t.append_array([{"t": t0, "v": 0.0, "ease": "linear"}, {"t": t1, "v": t1 - t0, "ease": "linear"}])
			var s := float(hash([seed, int(a["k"])]) % 100000)
			act_seed.append_array([{"t": t0, "v": s, "ease": "linear"}, {"t": t1, "v": s, "ease": "linear"}])
		out["%s.act" % who] = act
		out["%s.act_t" % who] = act_t
		out["%s.act_seed" % who] = act_seed
	return out


# The speaker key of the word heard at [param at] (s): the one that begins there, else the last begun before it.
static func _speaker_at(words: Array, at: float) -> String:
	var who := ""
	for w: Variant in words:
		var d: Dictionary = w
		if float(d.get("t0", 0.0)) > at + 0.001:
			break
		who = Speech.key_of(String(d.get("speaker", "")))
	return who

extends FormatPart
class_name EpisodeDeskPart

## EpisodeDeskPart - a table show's episode at the desk: what its acts write and point at, on the desk's pad.
##
## The episode is made by Table's agents ([TableEpisode]) and drawn from the reading's document as the card table draws it:
## its `table` (the episode's folder, seed and plan) and its `source` (the episode's script, the reader's marks in it,
## [CardReading]). Each act's writes (`tex`, `draw`, words, `strike`) and points ([constant Motions.LAWS] `write`, `point`)
## are the desk's actions ([DeskScript]'s kinds), whatever sheet and pen they name: the desk has one pad and one pen. What
## else an act does has no thing here to do it to, and is not shown.
##
## When each is done is the desk's ([method PenPart._build_plan]): a write begins at its act's word (`<!-- act: name -->`)
## and keeps with the words said from there to the next act's word (a line's 40 at most), ended at the last said by the voice
## its act's word is in; an act with no word follows the one before, or begins its beat. How its pen keeps with them is
## [PenPace]'s, one way for every write: its labels - a drawing's, a line's words, a formula's digits, letters and signs -
## matched to its words all at once ([method PenPace.align]); the pen one to four words ahead of the voice on that map, at
## the evenest pace that allows and never past three times its hand's ([method PenPace.path]); and where it would still fall
## behind, a short rest for it at the sentence end before, never inside a sentence ([method voiced], [method PenPace.rests];
## [EpisodeWalk] asks for it through the Format row). A drawing is done with its words, never drawn on through the talk
## after them. The camera stays wide until the pen is picked up.
##
## The desk is the Letter's ([DeskLook]), dressed as the note's Format card says ([EpisodeDeskRows]; the document's `format`: its
## number `seed`, `things`, `mood`, `card_text`), each left out drawn from the episode's own number; chosen while it plays, the
## desk is dressed again and nothing written changes ([method DeskPart.set_look]). Its camera is the old desk's, a little closer
## (the desk's `wide` and `close` in its definition): on the line being written, the whole pad as a page turns. The desk is seen
## whole after the title has gone before the pen is picked up, and a drawing is done with its words (its pen part's settings,
## [PenPart]). How each write's pen keeps with its words is its way's ([method PenPart.write_way]).

## The desk it is a part beside ([DeskPart], found by its question, never its class): its document, its camera and its light. This
## episode's desk as its definition makes it, for a test or a tool that drives one by hand ([param desk]: a desk of its own in
## place of the definition's, [method Format.use_part]): the format it stands in is its `format`, the desk beside it its `dk`.
static func made(desk: FormatPart = null) -> EpisodeDeskPart:
	var f := Format.make("desk")
	if desk != null:
		f.use_part("desk", desk)
	return f.part_by("episode_desk") as EpisodeDeskPart


const FIELDS := {
	"table": {"label": "Table", "type": "map",
		"fields": {"idea": {"type": "told"},
		"things": {"type": "list",
		"of": {"type": "record",
		"fields": {"name": {"type": "text"}, "role": {"type": "ref", "to": "roles"}, "group": {"type": "key"},
		"at": {"type": "pair"}, "turn": {"type": "degrees"}, "why": {"type": "told"}}}}}, "default": {},
		"blurb": "What the episode's acts are blocked on, as a set dresser writes a table: its `idea` and its `things`, each a prop in a role (`{name, role, group, at: [x, z] cm, turn, why}`), the make each role's own or the one chosen."},
}


var dk: FormatPart:
	get:
		if _dk == null and format != null:
			_dk = format.answerer("the_desk")
		return _dk

var _dk: FormatPart = null
## The page beside it ([PagePart], found by its key, never its class): what is laid out on it, the moment it is at, its pen.
var pg: FormatPart:
	get:
		if (_pg == null or not is_instance_valid(_pg)) and format != null:
			_pg = format.part_by("page")
		return _pg

var _pg: FormatPart = null
## The pen part beside it ([PenPart], found by its key, never its class): when the pen does each thing - the plan a test or a
## tool driving the episode reads.
var pen_part: FormatPart:
	get:
		if (_pen_part == null or not is_instance_valid(_pen_part)) and format != null:
			_pen_part = format.part_by("pen")
		return _pen_part

var _pen_part: FormatPart = null
## What the page and the desk share ([PageState], [DeskState]), each taken once: what is laid out on the page, the desk's
## document.
var page_st: PageState
var desk_st: DeskState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	page_st = PageState.of(format)
	desk_st = DeskState.of(format)


## The most words a write keeps with, and a point is held over, when the next act's word is further off. A drawing keeps
## with every word to the next act's: they say what it shows, to its end.
const DICTATION_MOST := 40
const POINT_MOST := 24
## A beat's place in the episode, for the acts' order: the intro first, then the beats by number, the close last.
const CLOSE := 1000000
## The least silence the voice is given for the pen ([method voiced]), seconds ([PenPace]'s).
const REST_LEAST := PenPace.REST_LEAST
## The voice the rests are sized for before it is heard ([method voiced]): seconds a word - a quick one, so a slower voice
## only waits a little more at a sentence's end - and its pause after a sentence ([PenPace]'s).
const VOICE_WORD := 0.38
const VOICE_PAUSE := PenPace.VOICE_PAUSE

## What the episode wrote nothing for: lines TeX has not laid out, strikes and points at nothing - said once a load.
var notes := PackedStringArray()
## The episode's number: how its hand wavers. The desk's own is [member PageState.seed], the rows' number where they give one.
var _hand := 1
## Who says each spoken word ([method _word_ends]), empty where the script's words could not be counted as the reading's.
var _voices := PackedStringArray()


## The table an episode at format [param key]'s desk is blocked on, as its definition writes it (the part's `table`): each thing
## the make [param choices] chose for its role (role -> a [PropMakes] choice; none, the role's own), put on the table as a set
## dresser's things are ([method ThingLibrary.put_on]) - what the producer lands for it ([member Format.REGISTRY] `own_set`).
static func own_table(key := "desk", choices := {}) -> Dictionary:
	var told: Dictionary = Format.part_settings(key, "episode_desk").get("table", {})
	var out := {"idea": String(told.get("idea", "")), "materials": {}, "things": []}
	for s: Variant in told.get("things", []):
		var row: Dictionary = s
		var role := String(row["role"])
		var make := PropMakes.spec(role, choices.get(role, {}) if choices.get(role) is Dictionary else {}, 0)
		if make.is_empty():
			continue
		var at: Array = row.get("at", [0.0, 0.0])
		out = ThingLibrary.put_on(out, {"name": row["name"], "thing": make["thing"], "materials": make["materials"]},
			Vector2(float(at[0]), float(at[1])))
		(out["things"][-1] as Dictionary).merge({"group": row.get("group", ""), "turn": float(row.get("turn", 0.0)),
			"why": row.get("why", "")}, true)
	return out


func desk_ensure_doc() -> void:
	var ds := desk_st
	if ds.subs == null or not is_instance_valid(ds.subs):
		return
	if not ds.doc_key.is_empty() and not format.doc_changed(ds.subs):
		return
	var d: Dictionary = ds.subs.get(&"document")
	dk.call(&"set_environment", Surroundings.sanitize(Format.environment_of(format, d)))
	var pay: Dictionary = d.get("table", {}) if d.get("table") is Dictionary else {}
	var src := String(d.get("source", ""))
	var rows: Dictionary = d.get("format", {}) if d.get("format") is Dictionary else {}
	# (the desk's own rows over it, [DeskLookPart])
	var lk := format.part_by("desk_look")
	if lk != null:
		rows = lk.call(&"rows_over", rows)
	var start: PackedStringArray = d.get("start_words", PackedStringArray()) \
		if d.get("start_words") is PackedStringArray else PackedStringArray()
	var dir := String(pay.get("dir", ""))
	# ...and the files the acts and their ink are read from, as they stand: blocked or laid out again, the desk is too
	var key := "%s|%d|%d|%d|%s" % [dir, int(pay.get("seed", 0)), src.hash(), _files_changed, " ".join(start)]
	_watch_files(dir)
	if key == ds.doc_key:
		# the desk's rows, chosen while it plays: the desk dressed again, the episode as it is
		var picks := DeskLook.picks_of(rows, ds.environment, _desk_of(rows), DeskLook.told_by(format))
		if picks != ds.picks or _desk_of(rows) != page_st.seed:
			dk.call(&"set_look", picks, _desk_of(rows))
		return
	ds.doc_key = key
	load_episode(pay, src, rows, start, int(d.get("start_index", -1)))


## Load an episode: [param pay] (`{dir, seed, plan}`, [method TableEpisode.document]), its script [param src], the desk's
## rows [param rows] (`things`, `mood`); for a reading started mid-way its first words [param start] (normalized), [param
## near] the index they are about. Public for a test, which hands it one by hand.
func load_episode(pay: Dictionary, src: String, rows := {}, start := PackedStringArray(), near := -1) -> void:
	_hand = int(pay.get("seed", 1))
	dk.call(&"set_look", DeskLook.picks_of(rows, desk_st.environment, _desk_of(rows), DeskLook.told_by(format)), _desk_of(rows))
	var dir := String(pay.get("dir", ""))
	var plan: Dictionary = pay.get("plan", {}) if pay.get("plan") is Dictionary else {}
	var parsed := CardReading.parse(src)
	_voices = _with_words(parsed, _word_ends(src))
	var lesson := lesson_of(_json(dir.path_join("acts.json")), _json(dir.path_join("ink.json")), parsed,
		TableLook.beats(plan) if TableLook.cardless(plan) else 0, _hand)
	page_st.records = lesson["records"]
	page_st.strokes = lesson["strokes"]
	notes = lesson["notes"]
	for n in notes:
		push_warning("ghost: desk - %s" % n)
	page_st.actions = DeskScript.lay_out(lesson["actions"], page_st.records)
	var spoken: PackedStringArray = parsed.get("spoken", PackedStringArray())
	dk.call(&"_begin", spoken, start, near, func() -> PackedFloat32Array: return _steady(spoken.size()))


## The desk's lesson from an episode, pure: the acts [param raw] (`acts.json` as parsed), TeX's layout [param ink] (`ink.json`),
## the script's walk [param parsed] ([method CardReading.parse]; its `voices`, who says each word, where it has them: [method
## _with_words]), how many beats the episode has ([param beats]) and the hand's [param seed]. A write's `own` are its words (their
## indices among the spoken: its voice's), and its `map` how much of its ink goes with how many of them ([method PenPace.align]: a
## drawing's labels, a line's words, a formula's glyphs, matched to them: [method PenPace.parts_of]). `{actions (the desk's, not
## laid out yet: [method DeskScript.lay_out]), records (each written line's size, by id), strokes (each one's schedule, by id),
## notes}`.
static func lesson_of(raw: Variant, ink: Variant, parsed: Dictionary, beats: int, seed: int) -> Dictionary:
	var notes := PackedStringArray()
	var doc: Dictionary = ink if ink is Dictionary else {}
	var fonts: Dictionary = doc.get("fonts", {}) if doc.get("fonts") is Dictionary else {}
	var records := {}
	var strokes := {}
	var spoken: PackedStringArray = parsed.get("spoken", PackedStringArray())
	var voices: PackedStringArray = parsed.get("voices", PackedStringArray())
	# where each beat's words begin, and each act's word
	var beat_at := {}
	for a: Dictionary in parsed.get("actions", []):
		var kind := String((a as Dictionary)["kind"])
		if not CardActions.source_of(kind).is_empty():
			beat_at["intro"] = int(a["after"])
		elif kind == "work":
			beat_at[str(int(a.get("card", 0)))] = int(a["after"])
		elif kind == "spread":
			beat_at["close"] = int(a["after"])
	var cue := {}
	var cue_si: Array = []
	for c: Variant in parsed.get("cues", []):
		cue[String((c as Dictionary)["name"]).to_lower()] = int(c["si"])
		cue_si.append(int(c["si"]))
	cue_si.sort()
	var acts := Motions.sanitize_acts(raw if raw != null else {}, beats)
	var order: Array = []
	for i in acts.size():
		order.append([_beat_rank(acts[i].beat), i])
	order.sort()
	var out: Array = []
	var line_of := {}           # an act's name -> the first line it wrote (what a strike and a point name it by)
	var follows := 0            # the word an act with none of its own follows from
	for o: Variant in order:
		var act: Act = acts[int(o[1])]
		var name := act.name.to_lower()
		var beat := act.beat
		var after := int(cue.get(name, -1))
		if after < 0:
			after = maxi(follows, int(beat_at.get(beat, 0)))
		var next := _next_cue(cue_si, after, spoken.size())
		var span := mini(next - after, DICTATION_MOST)
		for tr in act.tracks:
			match tr.law:
				"write":
					if not tr.strike.is_empty():
						var of := int(line_of.get(tr.strike.to_lower(), -1))
						if of < 0:
							notes.append("%s strikes \"%s\", which wrote no line" % [name, tr.strike])
							continue
						out.append({"kind": "strike", "of": of, "id": "", "after": after, "span": 0, "write": DeskScript.STRIKE})
						continue
					var a := _write_of(tr, records, strokes, doc, fonts, seed)
					if a.is_empty():
						notes.append("%s writes a line TeX has not laid out yet" % name)
						continue
					a["after"] = after
					a["span"] = _own_span(voices, after, next - after if String(a["kind"]) == "draw" else span)
					var sched: Dictionary = strokes.get(String(a["id"]), {})
					var own := PackedInt32Array()
					var said := PackedStringArray()
					for j in int(a["span"]):
						var k := after + j
						if k < spoken.size() and (voices.size() != spoken.size() or voices[k] == voices[after]):
							own.append(k)
							said.append(spoken[k])
					var parts := PenPace.parts_of(String(a["kind"]), String(a["tex"]), bool(a.get("hand", false)), sched)
					a["own"] = own
					a["map"] = PenPace.align(parts[0], parts[1], said, float(a["write"]))
					if not line_of.has(name):
						line_of[name] = out.size()
						a["name"] = name
					out.append(a)
				"point":
					out.append({"kind": "point", "target": (String(tr.at) if tr.has_at else "").to_lower(), "id": "",
						"after": after,
						"span": maxi(1, mini(next - after, POINT_MOST)), "write": 0.0})
		follows = after + maxi(span, 0)
	return {"actions": out, "records": records, "strokes": strokes, "notes": notes}


## Write [param tr] as a desk action - its kind, id, what it writes and how long the hand takes - its size kept in [param
## records] and its strokes in [param strokes]: TeX's record of it in [param doc] (`{}` while it has none), or words in its
## hand on the pad's rules.
static func _write_of(tr: ActTrack, records: Dictionary, strokes: Dictionary, doc: Dictionary, fonts: Dictionary,
		seed: int) -> Dictionary:
	var it := WorkInk.item_of(tr.draw, tr.tex, tr.text)
	if not it.is_empty():
		var rec := WorkInk.record_in(doc, it)
		if rec.is_empty():
			return {}
		var id := String(it["id"])
		if not strokes.has(id):
			records[id] = rec
			strokes[id] = Ink.schedule(Ink.strokes_of(rec, seed, fonts)["strokes"], seed)
		var kind := "draw" if String(it["mode"]) == "figure" else ("pad-text" if String(it["mode"]) == "text" else "pad")
		return {"kind": kind, "id": id, "tex": String(it["tex"]), "write": float((strokes[id] as Dictionary)["length"])}
	var text := tr.text.strip_edges()
	if text.is_empty():
		return {}
	var hand := tr.hand if not tr.hand.is_empty() else "neat"
	var id := "w" + (hand + "|" + text).sha256_text().substr(0, 12)
	if not strokes.has(id):
		var room := (LegalPad.PW - LegalPad.RIGHT - LegalPad.TEXT_X) / LegalPad.PX_PER_PT
		var got := SheetWriting.words(text, hand if not SheetWriting.stroke_hand(hand).is_empty() else "neat", seed, 1.0, room,
			false,
			LegalPad.RULE / LegalPad.PX_PER_PT)
		# (from the block's top to its first baseline: the desk lays a line by its baseline)
		var asc := float(got["ascent"])
		var lines: Array = []
		for st: Variant in got["strokes"]:
			var row: Dictionary = (st as Dictionary).duplicate()
			var pts := PackedVector2Array()
			for q in row["points"] as PackedVector2Array:
				pts.append(q - Vector2(0.0, asc))
			row["points"] = pts
			lines.append(row)
		var size: Vector2 = got["size"]
		records[id] = {"id": id, "ok": true, "w": size.x, "h": asc, "d": size.y - asc, "anchors": {}}
		strokes[id] = {"strokes": lines, "length": float(got["length"])}
	return {"kind": "pad-text", "id": id, "tex": text, "write": float((strokes[id] as Dictionary)["length"]), "hand": true}


## [param text], an episode's script, as the voice reads it at the desk ([method Format.answer] hands the format's key first),
## with silences (`<!-- quiet: S -->`, [constant CardReading.QUIET_MARK]) where the pen needs the voice to wait, each less a
## silence already written there: before the words of a write a page is turned for, as long as the turn and the pen's way off the
## pad take ([constant PenPlan.TURN], [constant PenPlan.PARK_CLEAR]) past the words since the pen was last busy; and for the pens'
## ways, planned on a voice of [constant VOICE_WORD] a word and [constant VOICE_PAUSE] after a sentence ([method PenPace.rests]: a
## short rest at a sentence end where a pen would fall behind, never inside a sentence). [param pay] is the episode's `{dir, seed,
## plan}` ([method TableEpisode.document]). The script is returned as it is where nothing is owed, and where its words cannot be
## counted as the reading counts them.
static func voiced(_key: String, text: String, pay: Dictionary) -> String:
	var dir := String(pay.get("dir", ""))
	var plan: Dictionary = pay.get("plan", {}) if pay.get("plan") is Dictionary else {}
	var parsed := CardReading.parse(text)
	var ends := _word_ends(text)
	if ends.is_empty() or ends.size() != (parsed.get("spoken", PackedStringArray()) as PackedStringArray).size():
		return text
	_with_words(parsed, ends)
	var quiet := {}
	for q: Variant in parsed.get("quiets", []):
		quiet[int((q as Dictionary)["si"])] = float(quiet.get(int(q["si"]), 0.0)) + float(q["s"])
	var lesson := lesson_of(_json(dir.path_join("acts.json")), _json(dir.path_join("ink.json")), parsed,
		TableLook.beats(plan) if TableLook.cardless(plan) else 0, int(pay.get("seed", 1)))
	var rests := {}
	var free := 0                       # the first word after the pen's last action's words
	var writes: Array = []
	for a: Dictionary in DeskScript.lay_out(lesson["actions"], lesson["records"]):
		var after := int((a as Dictionary).get("after", 0))
		var span := int(a.get("span", 0))
		if bool(a.get("turn", false)) and after > 0:
			var gap := float(after - free) * VOICE_WORD
			for j in range(free + 1, after + 1):
				gap += float(quiet.get(j, 0.0))
			_rest(rests, mini(after, ends.size()) - 1, PenPlan.TURN + PenPlan.PARK_CLEAR - gap)
		if String(a["kind"]) in PenPlan.WRITES and not (a.get("own", PackedInt32Array()) as PackedInt32Array).is_empty():
			writes.append({"map": a["map"], "own": a["own"], "ink": float(a["write"]), "after": after,
				"most": PenPace.PACE_MOST if String(a["kind"]) == "draw" else PenPace.PACE_MOST_WORDS})
		free = maxi(free, after + span)
	# ...the pens' ways, planned with the turns' rests in front of the words they come before
	var before := quiet.duplicate()
	for k: Variant in rests:
		before[int(k) + 1] = float(before.get(int(k) + 1, 0.0)) + float(rests[k])
	var full: Array = []
	for e: Variant in ends:
		full.append(bool((e as Dictionary)["stop"]))
	var given := PenPace.rests(writes, ends.size(), full, before, VOICE_WORD, VOICE_PAUSE)
	for k: Variant in given:
		_rest(rests, int(k), float(given[k]))
	var keys := rests.keys()
	keys.sort()
	keys.reverse()
	var out := text
	for k: Variant in keys:
		out = out.insert(int((ends[int(k)] as Dictionary)["end"]), " <!-- quiet: %s -->" % String.num(float(rests[k]), 1))
	return out


## A silence of [param s] seconds after word [param k] in [param rests], where it is worth one ([constant REST_LEAST]) and
## longer than one already there.
static func _rest(rests: Dictionary, k: int, s: float) -> void:
	if k >= 0 and s >= REST_LEAST:
		rests[k] = maxf(float(rests.get(k, 0.0)), s)


## Where each word the reading says ends in [param text] (`{end, stop, voice}`: the character after it, whether it ends a
## sentence, [constant Manuscript.SENTENCE_END], and who says it, lowercase), counted as [method CardReading.parse] counts them:
## the comments taken out first, so a word a comment is glued into is one word; a speaker's mark gives the words after it to that
## voice, and every passage (a table's mark) opens in the reader's.
static func _word_ends(text: String) -> Array:
	var from := text.length() - Manuscript.strip_frontmatter(text).length()
	var bare := ""
	var at := PackedInt32Array()          # each character of `bare`, where it is in `text`
	var turns: Array = []                 # [where in `bare` a voice begins, who]
	var speaker := RegEx.create_from_string(Manuscript.SPEAKER)
	var passage := RegEx.create_from_string("^<!--\\s*table\\s*:")
	var pos := from
	for m in Manuscript._rx(Manuscript.COMMENT).search_all(text, from):
		bare += text.substr(pos, m.get_start() - pos)
		for c in range(pos, m.get_start()):
			at.append(c)
		pos = m.get_end()
		var cue := speaker.search(m.get_string())
		if cue != null:
			turns.append([bare.length(),
				(cue.get_string(1) if not cue.get_string(1).is_empty() else cue.get_string(2)).to_lower()])
		elif passage.search(m.get_string()) != null:
			turns.append([bare.length(), Manuscript.NARRATOR.to_lower()])
	bare += text.substr(pos)
	for c in range(pos, text.length()):
		at.append(c)
	var stop := RegEx.create_from_string(Manuscript.SENTENCE_END)
	var out: Array = []
	var who := Manuscript.NARRATOR.to_lower()
	var turn := 0
	for m in RegEx.create_from_string("\\S+").search_all(bare):
		while turn < turns.size() and int(turns[turn][0]) <= m.get_start():
			who = String(turns[turn][1])
			turn += 1
		if WordMatch.norm(m.get_string()).is_empty():
			continue
		out.append({"end": at[m.get_end() - 1] + 1, "stop": stop.search(m.get_string()) != null, "voice": who})
	return out


## [param parsed] told who says each of its spoken words (`voices`) and whether it ends a sentence (`stops`), from the script's
## [param ends] ([method _word_ends]) - neither where they do not count the same words. Returns the voices.
static func _with_words(parsed: Dictionary, ends: Array) -> PackedStringArray:
	var voices := PackedStringArray()
	var stops: Array = []
	if ends.size() == (parsed.get("spoken", PackedStringArray()) as PackedStringArray).size():
		for e: Variant in ends:
			voices.append(String((e as Dictionary)["voice"]))
			stops.append(bool(e["stop"]))
	parsed["voices"] = voices
	parsed["stops"] = stops
	return voices


## A write's [param span] words from word [param after], ended at the last of them said by the voice that says word [param
## after] ([param voices], who says each; all of them where it has none).
static func _own_span(voices: PackedStringArray, after: int, span: int) -> int:
	if after < 0 or after >= voices.size() or span <= 1:
		return span
	var k := mini(after + span, voices.size()) - 1
	while k > after and voices[k] != voices[after]:
		k -= 1
	return k - after + 1


## The desk's number: the rows' [param rows] `seed` where they give one, else the episode's own.
func _desk_of(rows: Dictionary) -> int:
	return int(rows.get("seed", 0)) if int(rows.get("seed", 0)) > 0 else _hand


## Where beat [param beat] stands among an episode's: the intro, the beats by number, the close.
static func _beat_rank(beat: String) -> int:
	if beat == "intro":
		return 0
	if beat == "close":
		return CLOSE
	return int(beat) if beat.is_valid_int() else CLOSE - 1


## The first act's word after word [param after] in [param cue_si] (sorted), else [param n] (the last word's).
static func _next_cue(cue_si: Array, after: int, n: int) -> int:
	for si: Variant in cue_si:
		if int(si) > after:
			return int(si)
	return n


## Each of [param n] words' start in a steady voice, from the top: what the desk guesses a reading started mid-way by.
static func _steady(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in n:
		out.append(Openings.SETTLE + float(i) * PenPlan.SAID_WORD)
	return out


static func _json(path: String) -> Variant:
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## The episode's acts and ink watched ([FileWatch]): blocked or laid out again on the disk, the desk is worked out again.
func _watch_files(dir: String) -> void:
	if dir == _files_dir:
		return
	FileWatch.unwatch("", self)
	_files_dir = dir
	if dir.is_empty():
		return
	for f: Variant in ["acts.json", "ink.json"]:
		FileWatch.watch(dir.path_join(f), self, func(_path: String) -> void:
			_files_changed += 1
			format.doc_forget())


var _files_dir := ""
var _files_changed := 0                # how many times the episode's acts or ink changed on the disk while it plays


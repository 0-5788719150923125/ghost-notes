extends RefCounted
class_name WrittenActs

## WrittenActs - what a show's acts write and point at, worked out for a pen on one page: each act's writes (`tex`, `draw`,
## words, `strike`) and points ([constant Motions.LAWS] `write`, `point`) as the actions a pen does ([RuledFill]'s kinds),
## whatever sheet and pen the acts name. What else an act does has no thing here to do it to, and is not shown.
##
## A write begins at its act's word (`<!-- act: name -->`, [MarkedScript]) and keeps with the words said from there to the next
## act's word (a line's [constant DICTATION_MOST] at most), ended at the last said by the voice its act's word is in; an act with
## no word follows the one before, or begins its beat. How its pen keeps with them is [PenPace]'s, one way for every write: its
## labels - a drawing's, a line's words, a formula's digits, letters and signs - matched to its words all at once ([method
## PenPace.align]). Where a pen would still fall behind, the voice rests for it at the sentence end before, never inside a
## sentence ([method rested], [method PenPace.voice_rests]).
##
## A drawing keeps with every word to the next act's: they say what it shows, to its end.
##
## Pure, any thread. Test: tests/world/written_acts_unit.gd, tests/legacy/bespoke/episode_desk_check.gd.

## The most words a write keeps with, and a point is held over, where the next act's word is further off.
const DICTATION_MOST := 40
const POINT_MOST := 24
## A cross-out: the pen draws a line through the last thing written, deliberately (seconds).
const STRIKE := 0.9
## A beat's place in a show, for the acts' order: the intro first, then the beats by number, the close last.
const CLOSE := 1000000


## What the acts came to: the pen's `actions` (not laid out yet, [method laid]), each written line's size (`records`, by id), each
## one's strokes (`strokes`, by id) and what wrote nothing (`notes`).
class Lesson extends RefCounted:
	var actions: Array = []
	var records := {}
	var strokes := {}
	var notes := PackedStringArray()


## The script's marks, and the moves they name.
var marked: MarkedScript
## What the pen writes on ([Pad]).
var page: Pad.Page


## Acts under scripts [param by] reads, written on [param on].
func _init(by: MarkedScript, on: Pad.Page) -> void:
	marked = by
	page = on


## The acts and ink of the show kept in [param dir] (its `acts.json` and `ink.json`) under its script [param src], [param beats]
## how many beats its acts are numbered by and [param seed] its hand's: `[the script as walked ([method MarkedScript.parse], with
## who says each word: [method with_words]), the [Lesson]]`.
func read(dir: String, src: String, beats: int, seed: int) -> Array:
	var parsed := marked.parse(src)
	with_words(parsed, word_ends(src))
	return [parsed, lesson_of(_json(dir.path_join("acts.json")), _json(dir.path_join("ink.json")), parsed, beats, seed)]


## The pen's lesson, pure: the acts [param raw] (`acts.json` as parsed), TeX's layout [param ink] (`ink.json`), the script's walk
## [param parsed] ([method MarkedScript.parse]; its `voices`, who says each word, where it has them: [method with_words]), how many
## beats the show has ([param beats]) and the hand's [param seed]. A write's `own` are its words (their indices among the spoken:
## its voice's), and its `map` how much of its ink goes with how many of them ([method PenPace.align], [method PenPace.parts_of]).
func lesson_of(raw: Variant, ink: Variant, parsed: Dictionary, beats: int, seed: int) -> Lesson:
	var got := Lesson.new()
	var doc: Dictionary = ink if ink is Dictionary else {}
	var fonts: Dictionary = doc.get("fonts", {}) if doc.get("fonts") is Dictionary else {}
	var spoken: PackedStringArray = parsed.get("spoken", PackedStringArray())
	var voices: PackedStringArray = parsed.get("voices", PackedStringArray())
	# where each beat's words begin, and each act's word
	var beat_at := {}
	for a: Dictionary in parsed.get("actions", []):
		var move := marked.moves.move(String(a["kind"]))
		if not move.source.is_empty():
			beat_at["intro"] = int(a["after"])
		elif move.names == "beat":
			beat_at[str(int(a.get(marked.moves.thing, 0)))] = int(a["after"])
		elif move.ends:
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
	var out := got.actions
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
							got.notes.append("%s strikes \"%s\", which wrote no line" % [name, tr.strike])
							continue
						out.append({"kind": "strike", "of": of, "id": "", "after": after, "span": 0, "write": STRIKE})
						continue
					var a := _write_of(tr, got, doc, fonts, seed)
					if a.is_empty():
						got.notes.append("%s writes a line TeX has not laid out yet" % name)
						continue
					a["after"] = after
					a["span"] = _own_span(voices, after, next - after if String(a["kind"]) == "draw" else span)
					var sched: Dictionary = got.strokes.get(String(a["id"]), {})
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
	return got


## [param lesson]'s actions placed down the page ([RuledFill]), by the sizes of what they write.
func laid(lesson: Lesson) -> Array:
	return RuledFill.new(page).lay(lesson.actions, lesson.records)


## Write [param tr] as a pen's action - its kind, id, what it writes and how long the hand takes - its size and its strokes kept
## in [param got]: TeX's record of it in [param doc] (`{}` while it has none), or words in its hand on the page's rules.
func _write_of(tr: ActTrack, got: Lesson, doc: Dictionary, fonts: Dictionary, seed: int) -> Dictionary:
	var it := WorkInk.item_of(tr.draw, tr.tex, tr.text)
	if not it.is_empty():
		var rec := WorkInk.record_in(doc, it)
		if rec.is_empty():
			return {}
		var id := String(it["id"])
		if not got.strokes.has(id):
			got.records[id] = rec
			got.strokes[id] = Ink.schedule(Ink.strokes_of(rec, seed, fonts)["strokes"], seed)
		var kind := "draw" if String(it["mode"]) == "figure" else ("pad-text" if String(it["mode"]) == "text" else "pad")
		return {"kind": kind, "id": id, "tex": String(it["tex"]), "write": float((got.strokes[id] as Dictionary)["length"])}
	var text := tr.text.strip_edges()
	if text.is_empty():
		return {}
	var hand := tr.hand if not tr.hand.is_empty() else "neat"
	var id := "w" + (hand + "|" + text).sha256_text().substr(0, 12)
	if not got.strokes.has(id):
		var room := (page.px.x - page.right - page.left) / Handwriting.PX_PER_PT
		var set_down := SheetWriting.words(text, hand if not SheetWriting.stroke_hand(hand).is_empty() else "neat", seed, 1.0, room,
			false,
			page.rule / Handwriting.PX_PER_PT)
		# (from the block's top to its first baseline: the desk lays a line by its baseline)
		var asc := float(set_down["ascent"])
		var lines: Array = []
		for st: Variant in set_down["strokes"]:
			var row: Dictionary = (st as Dictionary).duplicate()
			var pts := PackedVector2Array()
			for q in row["points"] as PackedVector2Array:
				pts.append(q - Vector2(0.0, asc))
			row["points"] = pts
			lines.append(row)
		var size: Vector2 = set_down["size"]
		got.records[id] = {"id": id, "ok": true, "w": size.x, "h": asc, "d": size.y - asc, "anchors": {}}
		got.strokes[id] = {"strokes": lines, "length": float(set_down["length"])}
	return {"kind": "pad-text", "id": id, "tex": text, "write": float((got.strokes[id] as Dictionary)["length"]), "hand": true}


## Script [param text] as the voice reads it here, with silences ([constant Manuscript.QUIET]) where the pen needs the voice to
## wait, each less a silence already written there ([method PenPace.voice_rests], the one rule every pen keeps: a page's turn, a
## write with no words of its own, and a short rest at a sentence end where a pen would fall behind). [param dir], [param beats]
## and [param seed] are [method read]'s; [param by_hand] where a page's turn is the hand's own. The script is returned as it is
## where nothing is owed, and where its words cannot be counted as the reading counts them.
func rested(text: String, dir: String, beats: int, seed: int, by_hand: bool) -> String:
	var ends := word_ends(text)
	var got := read(dir, text, beats, seed)
	var parsed: Dictionary = got[0]
	if ends.is_empty() or ends.size() != (parsed["spoken"] as PackedStringArray).size():
		return text
	var quiet := {}
	for q: Dictionary in parsed["quiets"]:
		quiet[int(q["si"])] = float(quiet.get(int(q["si"]), 0.0)) + float(q["s"])
	var full: Array = []
	for e: Dictionary in ends:
		full.append(bool(e["stop"]))
	var rests := PenPace.voice_rests(laid(got[1]), full, full, quiet, page.park(), by_hand)
	var keys := rests.keys()
	keys.sort()
	keys.reverse()
	var out := text
	for k: int in keys:
		if k >= 1 and k <= ends.size():
			out = out.insert(int((ends[k - 1] as Dictionary)["end"]), " <!-- quiet: %s -->" % String.num(float(rests[k]), 1))
	return out


## Where each word the reading says ends in [param text] (`{end, stop, voice}`: the character after it, whether it ends a
## sentence, [constant Manuscript.SENTENCE_END], and who says it, lowercase), counted as [method MarkedScript.parse] counts them:
## the comments taken out first, so a word a comment is glued into is one word; a speaker's mark gives the words after it to that
## voice, and every passage (a move's mark) opens in the narrator's.
func word_ends(text: String) -> Array:
	var from := text.length() - Manuscript.strip_frontmatter(text).length()
	var bare := ""
	var at := PackedInt32Array()          # each character of `bare`, where it is in `text`
	var turns: Array = []                 # [where in `bare` a voice begins, who]
	var speaker := RegEx.create_from_string(Manuscript.SPEAKER)
	var passage := RegEx.create_from_string("^<!--\\s*%s\\s*:" % marked.moves.mark)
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
## [param ends] ([method word_ends]) - neither where they do not count the same words. Returns the voices.
static func with_words(parsed: Dictionary, ends: Array) -> PackedStringArray:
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


static func _json(path: String) -> Variant:
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))

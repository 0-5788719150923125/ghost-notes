extends RefCounted
class_name MarkedScript

## MarkedScript - a script that is prose with moves between its passages ([Moves]), as the voice reads it and whatever performs
## it follows it. A move is an own-line mark, its verb and the number of what it names; the words after it are read as it is done:
##
##     <!-- table: shuffle -->    the deck shuffles under the words that follow
##     <!-- table: draw 3 -->     the third card is drawn and held up, and the words after it are about it
##     <!-- table: fan 3-5 -->    a run of them
##
## Inside the words, `<!-- act: grind -->` starts the act `grind` as the word after it is said, `<!-- quiet: 8 -->`
## ([constant Manuscript.QUIET]) is a silence the work goes on through, and `<!-- chapter: its name -->` begins a chapter there
## (before a passage's first word, it names the chapter its own move begins, [method chapters]). The voice hears no mark.
##
## One walk, two readers: [method parse] gives the spoken words the moves follow the voice by and the text the voice reads
## (`speakable`), in which every move is a rest long enough to do it in (`<!-- action-hold: S -->`). Both come from [method
## Moves.rest_of], so the voice waits exactly as long as the move takes.
##
## A silence is a rest as a move's is, never a hesitation: it stays whatever a voice's Hesitations, as long as it says up to
## [constant Manuscript.QUIET_MOST]. A passage's words may end on one, and it is still that passage's (a move's `tail`).
##
## Pure, any thread. Test: tests/format/marked_script_unit.gd.

## An act cued at a word: group 1 the act's name.
const ACT_MARK := "<!--\\s*act\\s*:\\s*([\\w-]+)\\s*-->"
## A chapter of the video, named where its words begin: group 1 its name.
const CHAPTER_MARK := "<!--\\s*chapter\\s*:\\s*([\\s\\S]*?)\\s*-->"
## A script is read as passages ([method ScriptGrammar.blocks]): every line between two moves, kept as written.
const PASSAGES := true
const BLOCKS := {"move": "on_move", "passage": "on_passage"}

var moves: Moves
var _g: Dictionary
var _line: RegEx
var _any: RegEx
var _barred: RegEx
var _stretches: Dictionary
static var _quiet := RegEx.create_from_string(Manuscript.QUIET)
static var _act := RegEx.create_from_string(ACT_MARK)
static var _chapter := RegEx.create_from_string(CHAPTER_MARK)
static var _comment := RegEx.create_from_string(Manuscript.COMMENT)
static var _read: Dictionary[String, MarkedScript] = {}
static var _lock := Mutex.new()


func _init(by: Moves) -> void:
	moves = by
	var verbs := "|".join(PackedStringArray(moves.written()))
	# (group 1 the verb, 2 the number it names, counted from 1, 3 the last of a run)
	_line = RegEx.create_from_string("^\\s*<!--\\s*%s\\s*:\\s*(%s)\\s*(\\d+)?(?:\\s*-\\s*(\\d+))?\\s*-->\\s*$"
		% [moves.mark, verbs])
	_any = RegEx.create_from_string("<!--\\s*%s\\s*:\\s*(?:%s)" % [moves.mark, verbs])
	# (group 1 the verb, 2 which one, 3 what is said of it after a bar)
	_barred = RegEx.create_from_string("<!--\\s*%s:\\s*([a-z_]+)(?:\\s+([a-z0-9-]+))?\\s*(?:\\|([^>]*?))?\\s*-->" % moves.mark)
	_g = ScriptGrammar.grammar("", MarkedScript).merged({"reads": _move_on})
	_stretches = _g.merged({"reads": _stretch_on}, true)


## Scripts by the moves of `data/moves/`[param key].
static func of(key: String) -> MarkedScript:
	_lock.lock()
	var out: MarkedScript = _read.get(key)
	_lock.unlock()
	if out == null:
		out = MarkedScript.new(Moves.of(key))
		_lock.lock()
		_read[key] = out
		_lock.unlock()
	return out


## Whether [param body] is one: a mark in it names a written move.
func is_marked(body: String) -> bool:
	return _any.search(body) != null


## [param body] as the voice reads it. A text with no move in it is returned untouched.
func speakable(body: String) -> String:
	return String(parse(body)["speakable"]) if is_marked(body) else body


## The walk. A thing's number is under the moves' own word for it ([member Moves.thing], here THING). Returns:
##   passages  - [{kind, THING, last, text}]: each move and the words read after it, in order ("" before the first)
##   actions   - [{kind, THING, last, after, dur, tail, lead}]: `after` the spoken words before the mark, `last` the run's last
##               (THING's own for one), `dur` its rest, `tail` and `lead` the silences its passage ends and opens on
##   source    - where things come from: what the opening move says
##   spoken    - PackedStringArray: every spoken word, normalized ([method WordMatch.norm])
##   speakable - the text the voice reads, opening on a settle's rest ([constant Openings.SETTLE])
##   settle    - that rest (seconds)
##   count     - how many things the script names
##   cues      - [{name, si}]: each act cued at a word, `si` the spoken word it starts at; `quiet` how far into a silence
##   chapters  - [{name, si, opens, action}]: each chapter mark; `opens` when no word of its passage is before it, `action` the
##               index of its passage's own move (-1: none)
##   quiets    - [{si, s}]: each silence, `si` the spoken word it comes before, `s` its seconds
func parse(body: String) -> Dictionary:
	var st := _Reading.new(moves)
	st.all = ScriptGrammar.blocks(opens_talking(Manuscript.strip_frontmatter(body)), _g, true)
	st.over(_g)
	return {"passages": st.out_passages, "actions": st.actions, "spoken": st.spoken,
		"speakable": "\n\n".join(st.speak), "count": st.count, "source": st.source, "cues": st.cues,
		"chapters": st.chapters, "quiets": st.quiets, "settle": Openings.SETTLE}


## An own-line mark as a block: `{kind: "move", verb, n, last}` - its number (0 for none) and its run's last (`n` for one); {}
## for any other line.
func _move_on(line: String) -> Dictionary:
	var m := _line.search(line)
	if m == null:
		return {}
	var n := int(m.get_string(2))
	var to := m.get_string(3)
	return {"kind": "move", "verb": m.get_string(1), "n": n, "last": int(to) if not to.is_empty() else n}


## ...but what only happened ([member Moves.Move.names] "event") is a line of the passage it is in.
func _stretch_on(line: String) -> Dictionary:
	var b := _move_on(line)
	return b if b.is_empty() or moves.move(String(b["verb"])).names != "event" else {}


## Every mark of a move in [param text], wherever it stands: each match's groups the verb, which one it names, and what is said of
## it after a bar (`<!-- table: picture 3 | The mill: a mill at dusk -->`).
func marks_in(text: String) -> Array[RegExMatch]:
	return _barred.search_all(text)


## [param script] a turn at a time, as blank lines part it: `[{marks, who, text}]` - the moves marked in it (`[verb, which one]`
## each), whoever its last speaker cue names ("" before the first), and its lines but those that are only marks.
func turns(script: String) -> Array:
	var out: Array = []
	var who := ""
	for block in script.split("\n\n", false):
		var marks: Array = []
		var lines := PackedStringArray()
		for line in block.split("\n"):
			var cue := Manuscript.speaker_of_line(line)
			var mv := _move_on(line)
			if not cue.is_empty():
				who = cue
			elif not mv.is_empty():
				marks.append([mv["verb"], mv["n"]])
			elif not _comment.sub(line, "", true).strip_edges().is_empty():
				lines.append(line.strip_edges())
		out.append({"marks": marks, "who": who, "text": "\n".join(lines)})
	return out


## What [method parse]'s walk keeps as it goes: the move the next passage follows, and what the script has made so far.
class _Reading:
	extends ScriptWalk
	var moves: Moves
	var kind := ""
	var n := 0
	var last := 0
	var out_passages: Array = []
	var cues: Array = []
	var chapters: Array = []
	var quiets: Array = []
	var showing := false
	var count := 0
	var taken := false
	var source := ""

	func _init(by: Moves) -> void:
		super()
		moves = by
		source = by.source
		said_as = Manuscript.NARRATOR

	func settle() -> void:
		speak.append(Manuscript.action_hold(OPENING))


## A move ([constant BLOCKS]): what the passage after it follows.
static func on_move(st: _Reading, blk: Dictionary, _bi: int) -> void:
	st.kind = String(blk["verb"])
	st.n = int(blk["n"])
	st.last = int(blk["last"])


## A passage ([constant BLOCKS]): its move and that move's rest, its words, the acts, chapters and silences marked in it, and the
## voice's text.
static func on_passage(st: _Reading, blk: Dictionary, _bi: int) -> void:
	var kind := st.kind
	var move := st.moves.move(kind)
	# words said a way (`[words]{terms}`) are a delivery round them from here on: marks, never words that are counted
	var text := Manuscript.delivered_as_marks(String(blk["text"]).strip_edges())
	# the marks the voice acts on go on to it; no comment is ever a word the moves follow
	var voiced := Manuscript.voice_marks(text)
	for m in _act.search_all(text):
		var cue := {"name": m.get_string(1).strip_edges().to_lower(), "si": st.spoken.size() + _words_before(text, m.get_start())}
		# in a silence, no word comes at it: it is timed from the word before, and how far into the silence it stands
		var into := quiet_around(text, m.get_start(), m.get_end())
		if into >= 0.0:
			cue["quiet"] = into
		st.cues.append(cue)
	for m in _quiet.search_all(text):
		st.quiets.append({"si": st.spoken.size() + _words_before(text, m.get_start()), "s": _quiet_s(m)})
	for m in _chapter.search_all(text):
		var named := " ".join(m.get_string(1).split("\n", false)).strip_edges()
		if named.is_empty():
			continue
		var n_before := _words_before(text, m.get_start())
		# (one that opens its passage names the chapter of the passage's own move, the next of `actions`)
		st.chapters.append({"name": named, "si": st.spoken.size() + n_before, "opens": n_before == 0,
			"action": st.actions.size() if not kind.is_empty() else -1})
	var tail_quiet := quiet_at_end(text)
	var lead_quiet := quiet_at_start(text)
	text = _comment.sub(text, "", true).strip_edges()
	if not kind.is_empty():
		if not move.source.is_empty():
			st.source = move.source
		var last := maxi(st.last, st.n)
		var dur := st.moves.rest_of(kind, st.showing, move.takes and not st.taken, st.moves.source_of(st.source).pushes,
			last - st.n + 1)
		st.actions.append({"kind": kind, st.moves.thing: st.n, "last": last, "after": st.spoken.size(), "dur": dur,
			"tail": tail_quiet, "lead": lead_quiet})
		st.speak.append(Manuscript.action_hold(dur))
		st.taken = st.taken or move.takes
		if move.shows:
			st.showing = true
		elif move.ends or move.lays:
			st.showing = false
		if move.names == "thing":
			st.count = maxi(st.count, last)
	if kind.is_empty() and text.is_empty():
		return
	st.out_passages.append({"kind": kind, st.moves.thing: st.n, "last": st.last, "text": text})
	st.spoken.append_array(WordMatch.words(text))
	if not text.is_empty():
		# after the rest, so the rest stays on a word of the voice that spoke last
		if st.said_as != Manuscript.NARRATOR and Manuscript.speaker_of_line(voiced.get_slice("\n", 0)).is_empty() \
			and move.names != "event":
			st.speak.append("<!-- speaker: %s -->" % Manuscript.NARRATOR)
		st.speak.append(voiced)
		st.said_as = Manuscript.NARRATOR
		for line in voiced.split("\n"):
			var cued := Manuscript.speaker_of_line(String(line))
			if not cued.is_empty():
				st.said_as = cued
	elif tail_quiet > 0.0 or lead_quiet > 0.0:
		st.speak.append(Manuscript.action_hold(maxf(tail_quiet, lead_quiet)))


## [param src] opening on talk: whatever was written, a silence before the first [member Moves.opening_words] words comes out,
## and as much as [member Moves.opening_held] of what came out falls at the next paragraph's end instead. A breath stays. The
## work goes on under the talk, and its stops take what the silence would have given it.
func opens_talking(src: String) -> String:
	var words := 0
	var cuts: Array = []
	var total := 0.0
	var at_end := -1
	var opens := "%s:" % moves.mark
	for m in RegEx.create_from_string("<!--.*?-->|\\S+").search_all(src):
		var tok := m.get_string()
		if tok.begins_with("<!--"):
			var q := _quiet.search(tok)
			if q != null and float(q.get_string(1)) > moves.opening_breath:
				cuts.append([m.get_start(), m.get_end()])
				total += float(q.get_string(1))
			elif tok.contains(opens) and words > 0:
				at_end = m.get_start()
				break
			continue
		words += 1
		if words >= moves.opening_words:
			at_end = m.get_end()
			break
	# (nobody speaks in it: its silences are the show)
	if cuts.is_empty() or words == 0:
		return src
	if at_end < 0:
		at_end = src.length()
	elif words >= moves.opening_words:
		# ...at the paragraph's end, or before the next move if that comes first: never in the middle of a thought
		var para := src.find("\n\n", at_end)
		var beat := src.find("<!-- " + opens, at_end)
		at_end = src.length() if para < 0 and beat < 0 else (mini(para, beat) if para >= 0 and beat >= 0 else maxi(para, beat))
	var held := "\n\n<!-- quiet: %d -->\n\n" % roundi(minf(total, moves.opening_held))
	var out := src.substr(0, at_end) + held + src.substr(at_end)
	cuts.reverse()
	for c: Variant in cuts:
		out = out.substr(0, int(c[0])) + out.substr(int(c[1]))
	return out


## How far into a silence a mark from [param from] to [param to] in [param text] stands: the seconds of the quiet marks between
## the word before it and it, if there is any quiet between the word before it and the word after it; -1 when it is at a word.
static func quiet_around(text: String, from: int, to: int) -> float:
	var before := 0.0
	var some := false
	var head := text.substr(0, from)
	var last_word := -1
	# the end of the last word before it: the last place outside a comment that holds other than space
	var at := 0
	for m in _comment.search_all(head):
		if not head.substr(at, m.get_start() - at).strip_edges().is_empty():
			last_word = m.get_start()
		at = m.get_end()
	if not head.substr(at).strip_edges().is_empty():
		last_word = head.length()
	for m in _quiet.search_all(head):
		if m.get_start() >= last_word:
			before += _quiet_s(m)
			some = true
	var tail := text.substr(to)
	var next_word := tail.length()
	at = 0
	for m in _comment.search_all(tail):
		if not tail.substr(at, m.get_start() - at).strip_edges().is_empty():
			next_word = at
			break
		at = m.get_end()
	if next_word == tail.length() and not tail.substr(at).strip_edges().is_empty():
		next_word = at
	for m in _quiet.search_all(tail):
		if m.get_start() < next_word:
			some = true
	return before if some else -1.0


## The silence [param text] opens on: the seconds of the quiet marks before its first word. The move of a mark is made before it,
## not after ([method ReadingFollower.place], `lead`): a beat that opens in silence opens as the silence does.
static func quiet_at_start(text: String) -> float:
	var at := 0
	var out := 0.0
	for m in _comment.search_all(text):
		if not text.substr(at, m.get_start() - at).strip_edges().is_empty():
			return out
		var hit := _quiet.search(m.get_string())
		if hit != null:
			out += _quiet_s(hit)
		at = m.get_end()
	return out


## The silence [param text] ends on: the seconds of the quiet marks after its last word.
static func quiet_at_end(text: String) -> float:
	var last_word := 0
	var at := 0
	for m in _comment.search_all(text):
		if not text.substr(at, m.get_start() - at).strip_edges().is_empty():
			last_word = m.get_start()
		at = m.get_end()
	if not text.substr(at).strip_edges().is_empty():
		return 0.0
	var out := 0.0
	for m in _quiet.search_all(text):
		if m.get_start() >= last_word:
			out += _quiet_s(m)
	return out


## A silence's seconds, as its mark [param m] says them.
static func _quiet_s(m: RegExMatch) -> float:
	return minf(float(m.get_string(1)), Manuscript.QUIET_MOST)


## How many spoken words of [param text] come before [param at], counted as the moves count them.
static func _words_before(text: String, at: int) -> int:
	return WordMatch.words(text.substr(0, at)).size()


## The video's chapters, from a rendered take: when the intro, each chapter's move and each chapter named in the words begin,
## found by following the take's own word timings ([param words], a sidecar's) through the script exactly as the moves do. `[{t,
## kind, THING, name}]` in time order, the first the intro at 0; `name` is the script's own (a passage's opening mark names its
## own move's chapter, the opening move's the intro's, and makes a chapter of a move that is none of itself), "" where it named
## none. Where nothing is taken ([member Moves.Source.beats]) each beat's move begins one. A mark inside a passage is `kind`
## "named".
func chapters(body: String, words: Array) -> Array:
	var p := parse(body)
	var f := ReadingFollower.new()
	f.reset(p["spoken"])
	f.extend(words)
	var actions: Array = p["actions"]
	var names := {}           # an action's index (-1, the intro) -> the name its passage opens with
	var inside: Array = []
	for d: Dictionary in p["chapters"]:
		var i := int(d["action"])
		if not bool(d["opens"]):
			inside.append(d)
			continue
		if i < 0 or i >= actions.size() or not moves.move(String((actions[i] as Dictionary)["kind"])).source.is_empty():
			i = -1
		if not names.has(i):
			names[i] = String(d["name"])
	var out: Array = [{"t": 0.0, "kind": "intro", moves.thing: 0, "name": String(names.get(-1, ""))}]
	var beats := moves.source_of(String(p["source"])).beats
	var placed := f.place(actions, 0.0, 0.25, 0.2)
	for k in placed.size():
		var a: Dictionary = (placed[k] as Dictionary)["a"]
		var kind := String(a["kind"])
		var move := moves.move(kind)
		if not names.has(k) and not move.chapter and not (beats and move.names == "beat"):
			continue
		out.append({"t": maxf(0.0, float((placed[k] as Dictionary)["t0"])), "kind": kind, moves.thing: int(a[moves.thing]),
			"name": String(names.get(k, ""))})
	for d: Variant in inside:
		var si := int(d["si"])
		if si < f.said0.size() and f.said0[si] != ReadingFollower.NO_TIME:
			out.append({"t": maxf(0.0, f.said0[si]), "kind": "named", moves.thing: 0, "name": String(d["name"])})
	# (the intro stays first: a sort is not stable, and a move may start at 0 too)
	var rest := out.slice(1)
	rest.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t"]) < float(y["t"]))
	return [out[0]] + rest


## ...of script [param body] in marks [param key], where a take has its [param words]: [] for none.
static func chapters_in(key: String, body: String, words: Variant) -> Array:
	return of(key).chapters(body, words as Array) if words is Array else []


## What [method compose] joined, taken apart: `[{kind, THING, last, text}]`, the first the words before any move (kind ""), each
## after it a move and the words up to the next. `split(compose(p))` gives back `p`'s marks and words, each stripped. [param
## happened]: what only happened parts nothing, its marks among the words they were written in.
func split(script: String, happened := false) -> Array:
	var out: Array = []
	var cur := {"kind": "", moves.thing: 0, "last": 0}
	for blk: Dictionary in ScriptGrammar.blocks(script, _stretches if happened else _g, true):
		if String(blk["kind"]) == "move":
			cur = {"kind": String(blk["verb"]), moves.thing: int(blk["n"]), "last": int(blk["last"])}
			continue
		cur["text"] = String(blk["text"]).strip_edges()
		out.append(cur)
	return out


## A script written out: [param passages] (`{kind, THING, last, text}`, as [method parse] gives them), each its move's mark and
## then its words.
func compose(passages: Array) -> String:
	var parts := PackedStringArray()
	for p: Dictionary in passages:
		var move := moves.move(String(p.get("kind", "")))
		var n := int(p.get(moves.thing, 0))
		var last := int(p.get("last", n))
		if not move.key.is_empty():
			var said := move.key
			if move.run and last > n:
				said += " %d-%d" % [n, last]
			elif not move.names.is_empty():
				said += " %d" % n
			parts.append("<!-- %s: %s -->" % [moves.mark, said])
		var text := String(p.get("text", "")).strip_edges()
		if not text.is_empty():
			parts.append(text)
	return "\n\n".join(parts) + "\n"

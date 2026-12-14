extends RefCounted
class_name PenWaits

## PenWaits - the voice of a script written as it is read, held where the pen needs it: the text it is handed, each paragraph's
## words with their own marks, and one rest between two, the pen's all in one. Pure. The pen that then writes is [PenPart]'s, its
## pace `ahead`, sized by the same numbers ([PenPlan]).
##
## The voice and the pen are followed through the script together: the voice a [constant Manuscript.VOICE_WORD] a word; the pen
## line after line, each word as the voice says the one [constant PenPlan.AHEAD_WORDS] before it and never quicker than [constant
## PenPlan.QUICKEST] its ink's own time, each line begun no sooner than the last's end and a return ([constant PenPlan.RETURN]) -
## nor, after a thought, a still or the blank page, than the voice gets there, nor, for a line a page turns for, than the voice
## has read the page and the page is turned. At each sentence's start the voice waits until the pen at its quickest can be ahead
## of it there ([method _ahead]).
##
## A page turned inside a paragraph is waited for where the page ends on a mark ([constant WrittenWords.PAUSE_END]), the writer
## turning it being the pause there; a sentence it breaks is read on to its end, the voice waiting before the next. Before what
## needs the pen free (`sync`: a strike, a tap, a drawing, a point) the voice waits until it is. Under a picture over the frame
## the voice reads on and the pen keeps up with it, unseen.
##
## What it is handed, in order: a rest `{hold, act, pen}` (seconds, the action it is for, -1 none, and how long the pen works in
## it) or a paragraph `{para, base, lines, pen, drawn_in, rests}` (its text, its first spoken word, the lines it is written in, or
## how long the pen draws over it, and a rest before some of its words), any of them `sync`, a rest `still`. A line the voice
## gates is told so (`gate`: "voice" with its `gate_rest`, or "turn"). Test: tests/world/written_script_unit.gd.

## Where the voice waits for the pen ahead of it, a sentence's last word is said no more than this long (seconds) before it is
## written.
const OVERTAKE := 0.6
## A rest shorter than this is not asked for (seconds).
const LEAST := 0.005

var _actions: Array
var _spans: Array
## Where the voice is, and when the pen is free (seconds).
var _voice := 0.0
var _pen := 0.0
## The rest owed before the next words.
var _owed := 0.0
## Does the next written paragraph wait for the voice to get to it (the blank page first)?
var _gated := true
## A spoken word -> when the voice begins it, and when it is on the page at the pen's quickest (the written paragraphs').
var _said := {}
var _written := {}
## Spoken word -> the rest there: a drawing said from it turns a page.
var _turns := {}
var _out := PackedStringArray()


## The voice's text of [param entries], their lines and drawings [param actions] as laid out ([RuledFill]), under the pictures in
## [param spans] ([FramePictures]).
static func text(entries: Array, actions: Array, spans: Array) -> String:
	var w := PenWaits.new()
	w._actions = actions
	w._spans = spans
	return w._read(entries)


func _read(entries: Array) -> String:
	for act: Dictionary in _actions:
		if bool(act.get("turn", false)) and int(act.get("span", 0)) > 0 and String(act["kind"]) != "pad-text":
			_turns[int(act["after"])] = _turn_rest(act)
	for e: Dictionary in entries:
		if bool(e.get("sync", false)) and _pen > _voice + 0.05:
			_owed += _pen - _voice
			_voice = _pen
		if bool(e.get("still", false)):
			_gated = true
		if e.has("hold"):
			_hold(e)
			continue
		var para := String(e["para"])
		var inner := {}                  # a spoken word of the paragraph -> the rest before it
		if (e.get("lines", []) as Array).is_empty():
			_say(e, para, inner)
		elif FramePictures.over(int(e["base"]), _spans):
			_write_unseen(e)
		else:
			_write(e, para, inner)
		var voiced := WrittenWords.with_rests(para, inner)
		if not voiced.is_empty():
			_out.append(voiced)
	_speak_rest()
	return "\n\n".join(_out)


static func _turn_rest(act: Dictionary) -> float:
	return PenPlan.TURN_REST + float(act.get("settle", 0.0))


func _speak_rest() -> void:
	if _owed > LEAST:
		_out.append(Manuscript.action_hold(_owed))
	_owed = 0.0


## A rest of the voice's, what the pen does in it and a page turned for it among it.
func _hold(e: Dictionary) -> void:
	var held := float(e["hold"])
	var turned := 0.0
	var act := _action(int(e.get("act", -1)))
	if bool(act.get("turn", false)) and int(act.get("span", 0)) == 0:
		turned = _turn_rest(act)
	_pen = maxf(_pen, _voice) + float(e.get("pen", 0.0)) + turned
	_owed += held + turned
	_voice += held + turned


func _action(i: int) -> Dictionary:
	return _actions[i] if i >= 0 else {}


## Paragraph [param e] written as it is said, its words [param para]: the voice waiting at each stretch's start ([method _cuts])
## for the pen ahead of it, the rests inside it put in [param inner].
func _write(e: Dictionary, para: String, inner: Dictionary) -> void:
	var base := int(e["base"])
	var lines: Array = e["lines"]
	var n := WrittenWords.said(para).size()
	var pauses := WrittenWords.paused(para)
	var cuts := _cuts(para, base, lines)
	var read_on := {}            # a turned line's first word the voice reads on through: the page broke its sentence
	var li := 0
	_written.clear()
	for c in cuts.size():
		var from := cuts[c]
		var to := cuts[c + 1] if c + 1 < cuts.size() else n
		var fresh: Array[Array] = []        # this stretch's lines, and the soonest each can begin
		var soonest := _pen
		while li < lines.size() and int(_action(int(lines[li]))["after"]) - base < to:
			var line := _action(int(lines[li]))
			var k0 := int(line["after"]) - base
			var begin := soonest + PenPlan.RETURN
			line["gate"] = ""
			if bool(line.get("turn", false)):
				begin = maxf(begin, _voice + PenPlan.TURN_REST)
				line["gate"] = "turn"
				if k0 > 0 and not pauses.has(k0):
					read_on[k0] = true
			elif li == 0 and _gated:
				begin = maxf(begin, _voice)
				line["gate"] = "voice"
			var ends: PackedFloat32Array = line.get("ends", PackedFloat32Array())
			for j in int(line["span"]):
				_written[k0 + j] = begin + (ends[j] if j < ends.size() else float(line["write"])) / PenPlan.QUICKEST
			soonest = begin + float(line["write"]) / PenPlan.QUICKEST
			fresh.append([line, begin])
			li += 1
		var head := mini(from + PenPlan.AHEAD_WORDS - 1, to - 1)
		var wait := _ahead(_voice, float(_written.get(head, _voice)), float(_written.get(to - 1, _voice)), to - 1 - from)
		if from == 0:
			_owed += wait
			if not fresh.is_empty() and String((fresh[0][0] as Dictionary)["gate"]) == "voice":
				(fresh[0][0] as Dictionary)["gate_rest"] = wait
		elif read_on.has(from):
			# a sentence a page breaks is read on to its end: the pen comes back behind the voice, and the voice waits for it at
			# the next sentence (or paragraph) if it must
			wait = 0.0
		elif wait > 0.0:
			inner[from] = float(inner.get(from, 0.0)) + wait
		for k in range(from, to):
			_said[base + k] = _voice + wait + float(k - from) * Manuscript.VOICE_WORD
		_follow(fresh)
		_voice += wait + float(to - from) * Manuscript.VOICE_WORD
	_gated = false
	_speak_rest()


## Where the voice may wait in paragraph [param para], written in [param lines]: its first word, each sentence's, and each a page
## is turned for, in order.
func _cuts(para: String, base: int, lines: Array) -> PackedInt32Array:
	var at := {0: true}
	at.merge(WrittenWords.beats(para))
	for l: Variant in lines:
		var line := _action(int(l))
		if bool(line.get("turn", false)):
			at[int(line["after"]) - base] = true
	var out := PackedInt32Array(at.keys())
	out.sort()
	return out


## The pen through [param fresh] (lines, and the soonest each can begin) as it does write them: each word while the voice says the
## one [constant PenPlan.AHEAD_WORDS] before it, never quicker than its quickest.
func _follow(fresh: Array[Array]) -> void:
	for f in fresh:
		var line: Dictionary = f[0]
		var first := int(line["after"]) - PenPlan.AHEAD_WORDS
		var last := first + int(line["span"]) - 1
		var begin := maxf(maxf(float(f[1]), _pen + PenPlan.RETURN), float(_said.get(first, -INF)))
		_pen = maxf(begin + float(line["write"]) / PenPlan.QUICKEST, float(_said.get(last, -INF)) + Manuscript.VOICE_WORD)


## Paragraph [param e] written under a picture: the voice reads on, the pen keeping up as it can.
func _write_unseen(e: Dictionary) -> void:
	_before(int(e["base"]))
	for l: Variant in e["lines"]:
		var line := _action(int(l))
		var words_end := _voice + float(int(line["span"])) * Manuscript.VOICE_WORD
		_pen = maxf(maxf(_pen + PenPlan.RETURN, _voice - 0.2) + float(line["write"]) / PenPlan.MAX_PACE, words_end)
		_voice = words_end


## Paragraph [param e], its words [param para], said and not written - the pen drawing over it or still - its rests put in [param
## inner].
func _say(e: Dictionary, para: String, inner: Dictionary) -> void:
	var base := int(e["base"])
	var n := WrittenWords.said(para).size()
	_before(base)
	var from := _voice
	for k in range(1, n):
		if _turns.has(base + k):
			inner[k] = float(_turns[base + k])
	var rests: Dictionary = e.get("rests", {})
	for k: int in rests:
		inner[k] = float(inner.get(k, 0.0)) + float(rests[k])
	_voice += float(n) * Manuscript.VOICE_WORD
	for k: int in inner:
		_voice += float(inner[k])
	var work := float(e.get("pen", 0.0))
	if work > 0.0:
		var takes := PenPlan.drawn_alone(work, float(e["drawn_in"])) if e.has("drawn_in") \
			else work / PenPlan.draw_pace(work, float(n) * Manuscript.VOICE_WORD)
		_pen = maxf(maxf(_pen, from) + takes, _voice)
	elif n > 0 and WrittenWords.is_thought(para):
		_gated = true


## A page turned for what is said from word [param base], and the rest owed before it.
func _before(base: int) -> void:
	if _turns.has(base):
		_owed += float(_turns[base])
		_voice += float(_turns[base])
		_pen = maxf(_pen, _voice)
	_speak_rest()


## How long the voice waits, come to a stretch at [param at] that the pen has written its first [constant PenPlan.AHEAD_WORDS]
## words of by [param head] and its last of by [param last], [param words] words on: until those first words are on the
## page, and its last is said no more than [constant OVERTAKE] before it is written.
static func _ahead(at: float, head: float, last: float, words: int) -> float:
	var w := maxf(head + 0.1 - at, last - OVERTAKE - (at + float(words) * Manuscript.VOICE_WORD))
	return w if w > 0.05 else 0.0

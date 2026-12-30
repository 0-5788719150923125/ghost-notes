class_name SampledTake
extends RefCounted

## SampledTake - a script's line said by an actor's own recording: the line of the actor's bank ([SampleBank]) whose words are the
## line's, its piece of the stream cut, folded to one ear's middle and side, and set at the reading's rate, with a time for each
## word, as a voice's take lands ([ReadingStream]). A speaker is sampled where the Voice card's Actor names a bank.
##
## A script line is written from the bank, so it finds itself; a line that differs plays the bank's nearest by the words they
## share, never a voice made up - unless the voice's Other lines are said ([constant GAPS]): then only a line in its own words is the
## recording's ([method exactly]), and every other is said by the voice's reader, its own or the actor's ([VoiceConvert]). The bank cuts where the actor rests, so a sentence may run over two or three of its lines: a
## run of them one after another in one recording ([constant RUN], [constant RUN_GAP]) is one line, cut as one piece. What the
## recording notes in brackets (`[sighs]`) is no word. Pure: called on a worker.
##
## Test: tests/reading/sampled_take_unit.gd.

## How a line is found and cut, as a take's signature counts it ([method ReadingPanel.take_sig]): a change to either says every
## take an actor is heard in again.
const MADE := 6
## The least share of a line's words a bank's line must hold to be said for it.
const LEAST := 0.5
## The most of the bank's lines one script line may run over, and the longest rest between two of them (seconds).
const RUN := 3
const RUN_GAP := 3.0

## What is done with a line the bank does not have, a voice's `gaps`: nothing more than its nearest or silence (""), said in the
## reader's own voice, or said by the reader and given the actor's.
const LEFT := ""
const READER := "reader"
const ACTOR := "actor"
const GAPS := {LEFT: "Nearest, or silent", READER: "Said in this voice", ACTOR: "Said as the actor"}

## What a recording notes in brackets (`[sighs]`).
static var _NOTES := RegEx.create_from_string("\\[[^\\]]*\\]")


## The line of bank [param bank] (an actor's entry) that says [param text]: its own words first, else the most of them in turn;
## {} where none holds [constant LEAST] of them.
static func line_for(bank: Dictionary, text: String) -> Dictionary:
	var want := _words(text)
	if want.is_empty():
		return {}
	var best := {}
	var most := 0.0
	var all := SampleBank.lines_of(bank)
	for n in range(1, RUN + 1):
		for i in all.size() - n + 1:
			var line := _run(all, i, n)
			if line.is_empty():
				continue
			var has := _words(String(line.get("text", "")))
			if has == want:
				return _bounded(line, all, i, n)
			# (each word of the script counted once for each time it is said: a line missing a word said twice, one of them,
			# shares less than the run that has both)
			var left := Array(has)
			var shared := 0
			for w in want:
				var at := left.find(w)
				if at >= 0:
					left.remove_at(at)
					shared += 1
			var score := float(shared) / float(maxi(want.size(), has.size()))
			if score > most:
				most = score
				best = _bounded(line, all, i, n)
	return best if most >= LEAST else {}


## The line of bank [param bank] that says [param text] in just its words, case and marks aside: {} for none.
static func exactly(bank: Dictionary, text: String) -> Dictionary:
	var all := SampleBank.lines_of(bank)
	return _exactly(all, _said_in(all), text)


## The words of each of a bank's lines [param all].
static func _said_in(all: Array) -> Array[PackedStringArray]:
	var said: Array[PackedStringArray] = []
	for l: Dictionary in all:
		said.append(_words(String(l.get("text", ""))))
	return said


static func _exactly(all: Array, said: Array[PackedStringArray], text: String) -> Dictionary:
	var want := _words(text)
	if want.is_empty():
		return {}
	for i in all.size():
		var has := PackedStringArray()
		for n in range(1, mini(RUN, all.size() - i) + 1):
			has.append_array(said[i + n - 1])
			if has.size() > want.size():
				break
			if has == want:
				var line := _run(all, i, n)
				if not line.is_empty():
					return _bounded(line, all, i, n)
	return {}


## How many of lines [param texts] the actor of voice settings [param s] recorded, and those they did not, as the voice's row says
## them: `{recorded, other: [text]}`. A worker's: a bank is read word by word.
static func told(s: Dictionary, texts: PackedStringArray) -> Dictionary:
	var bank := SampleBank.shelf.find(String(s.get("actor", "")), false)
	var all := SampleBank.lines_of(bank)
	var said := _said_in(all)
	var other := PackedStringArray()
	for t in texts:
		if _exactly(all, said, t).is_empty():
			other.append(t)
	return {"recorded": texts.size() - other.size(), "other": other}


## The line [param text] plays in voice settings [param s] (its `actor` and `gaps`): {} for none.
static func said_for(s: Dictionary, text: String) -> Dictionary:
	var bank := SampleBank.shelf.find(String(s.get("actor", "")), false)
	return line_for(bank, text) if String(s.get("gaps", LEFT)) == LEFT else exactly(bank, text)


## [param line] (lines [param i] to [param i] + [param n] of [param all]) with where the lines said either side of it in its
## recording end and begin (`after`, `before`), so its piece is never cut into them ([method SampleBank.cut_of]). A line with no
## words (`[sighs]`) is no fence: a caption's times run late, and the word before a sigh is often still being said where the
## caption has the sigh begin.
static func _bounded(line: Dictionary, all: Array, i: int, n: int) -> Dictionary:
	var k := i - 1
	while k >= 0 and String((all[k] as Dictionary)["source"]) == String(line["source"]) \
			and _words(String((all[k] as Dictionary)["text"])).is_empty():
		k -= 1
	if k >= 0 and String((all[k] as Dictionary)["source"]) == String(line["source"]):
		line["after"] = float((all[k] as Dictionary)["t1"])
	k = i + n
	while k < all.size() and String((all[k] as Dictionary)["source"]) == String(line["source"]) \
			and _words(String((all[k] as Dictionary)["text"])).is_empty():
		k += 1
	if k < all.size() and String((all[k] as Dictionary)["source"]) == String(line["source"]):
		line["before"] = float((all[k] as Dictionary)["t0"])
	return line


## Lines [param i] to [param i] + [param n] of [param all] as one: from the first's start to the last's end, their words in
## turn; {} where they are not one after another in one recording.
static func _run(all: Array, i: int, n: int) -> Dictionary:
	var out := (all[i] as Dictionary).duplicate()
	for k in range(i + 1, i + n):
		var next := all[k] as Dictionary
		if String(next["source"]) != String(out["source"]) or float(next["t0"]) - float(out["t1"]) > RUN_GAP \
				or float(next["t0"]) < float(out["t1"]) - 0.01:
			return {}
		out["t1"] = next["t1"]
		out["text"] = String(out["text"]) + " " + String(next["text"])
	return out


## [param line]'s sound at [param rate]: `[middle, side, tokens]`, each of [param words] (the script's, in order) timed where
## it is said ([method timed]); empty arrays where its stream is not kept. The piece is cut wide ([constant SampleBank.PAD]) and
## trimmed here ([method bounds]): a caption's times are rough, so a cut at them clips a word or takes the next one's start.
static func made(line: Dictionary, words: PackedStringArray, rate: int) -> Array:
	var path := SampleBank.line_sound(line)
	if path.is_empty():
		return [PackedFloat32Array(), PackedFloat32Array(), []]
	var got := Splice.decode_take(path)
	var from := _rate_of(path)
	var whole := got[0] as PackedFloat32Array
	var hop := maxi(int(from * FRAME), 1)
	var rms := framed(whole, hop)
	var wide := SampleBank.cut_of(line)
	var cut := bounds(rms, Vector2i(roundi((float(line["t0"]) - wide.x) / FRAME), roundi((wide.y - float(line["t1"])) / FRAME)))
	var a := cut.x * hop
	var b := mini(cut.y * hop, whole.size())
	var mid := resampled(whole.slice(a, b), from, rate)
	var side := resampled((got[1] as PackedFloat32Array).slice(a, b), from, rate) \
		if not (got[1] as PackedFloat32Array).is_empty() \
		else PackedFloat32Array()
	return [mid, side, timed(rms, cut, words)]


## How long a frame of [method framed] is (seconds), and how far a cut is moved toward its words once at a quiet place
## ([method bounds]): a little before the first and after the last is kept.
const FRAME := 0.01
const LEAD := 4
const TAIL := 12
## How far into the line a margin's quiet is looked for (frames).
const INTO := 10
## How far either side of where one word is reckoned to end and the next to begin the quiet between them is looked for (frames).
const BETWEEN := 25
## How loud a frame must be to be speech, against the line's loudest: low, for a whispered word's ends.
const SPOKEN := 0.03
## A piece's words lie between its first and last frame this loud beside its loudest: the room heard round them holds none.
const SAID := 0.16


## [param pcm]'s loudness in frames of [param hop] samples (the root of each one's mean square).
static func framed(pcm: PackedFloat32Array, hop: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(pcm.size() / hop)
	for f in out.size():
		var sum := 0.0
		for k in range(f * hop, (f + 1) * hop):
			sum += pcm[k] * pcm[k]
		out[f] = sqrt(sum / hop)
	return out


## Where a piece cut wide of its line, [param reach] frames before it and after it, is cut again, in frames `(first, end)`: at
## the quietest frame of each margin (and [constant INTO] of the line beside it, the caption's times being rough), then in to
## the speech ([constant SPOKEN]) with [constant LEAD] and [constant TAIL] kept.
static func bounds(rms: PackedFloat32Array, reach: Vector2i) -> Vector2i:
	var n := rms.size()
	if n == 0:
		return Vector2i.ZERO
	var qs := _quietest(rms, 0, mini(maxi(reach.x, 0) + INTO, n))
	var qe := _quietest(rms, maxi(n - maxi(reach.y, 0) - INTO, qs + 1), n, true)
	if qe <= qs:
		return Vector2i(0, n)
	var loud := _speech_floor(rms)
	var first := qs
	while first < qe and rms[first] < loud:
		first += 1
	var last := qe
	while last > first and rms[last - 1] < loud:
		last -= 1
	if first >= last:
		return Vector2i(qs, qe + 1)
	return Vector2i(maxi(qs, first - LEAD), mini(qe + 1, last + TAIL))


## The quietest of frames [param from] to [param to]: of several as quiet, the first, or the last where [param latest].
static func _quietest(rms: PackedFloat32Array, from: int, to: int, latest := false) -> int:
	var at := from
	for f in range(from, mini(to, rms.size())):
		if rms[f] < rms[at] or (latest and rms[f] == rms[at]):
			at = f
	return at


static func _speech_floor(rms: PackedFloat32Array) -> float:
	var peak := 0.0
	for v in rms:
		peak = maxf(peak, v)
	return peak * SPOKEN


## Each of [param words] timed in the piece [param cut] keeps of frames [param rms] (seconds from its start): the frames
## spoken shared among them by their letters, so a pause holds no word and a long word holds more; evenly where none is spoken.
## Only frames from its first to its last as loud as [constant SAID] of its loudest are shared, so the room heard before and after
## the words holds none.
## Each but the last says where a rest after it is spliced (`rest`).
static func timed(rms: PackedFloat32Array, cut: Vector2i, words: PackedStringArray) -> Array:
	var loud := _speech_floor(rms)
	var said := loud / SPOKEN * SAID
	var first := cut.y
	var last := cut.x - 1
	for f in range(cut.x, cut.y):
		if rms[f] >= said:
			first = mini(first, f)
			last = f
	var spoken := PackedInt32Array()
	for f in range(first, last + 1):
		if rms[f] >= loud:
			spoken.append(f - cut.x)
	var weights := PackedFloat32Array()
	var total := 0.0
	for w in words:
		var letters := 1.0
		for x in _words(w):
			letters += x.length()
		weights.append(letters)
		total += letters
	var out: Array = []
	var at := 0.0
	for i in words.size():
		var share := weights[i] / maxf(total, 1.0)
		if spoken.is_empty():
			var span := float(cut.y - cut.x) * FRAME
			out.append({"index": i, "t0": at * span, "t1": (at + share) * span})
		else:
			var a := spoken[mini(int(at * spoken.size()), spoken.size() - 1)]
			var b := spoken[mini(maxi(int((at + share) * spoken.size()) - 1, 0), spoken.size() - 1)] + 1
			out.append({"index": i, "t0": float(a) * FRAME, "t1": float(maxi(b, a + 1)) * FRAME})
		at += share
	# Where a rest goes after each word ([method Splice.chunk]'s `rest`): the quietest frame near where it is reckoned to end, the
	# nearer the better, so a hesitation spliced in falls between the actor's words, never through one.
	for i in out.size() - 1:
		var mid := roundi((float(out[i]["t1"]) + float(out[i + 1]["t0"])) * 0.5 / FRAME) + cut.x
		var best := mid
		var low := INF
		for f in range(maxi(mid - BETWEEN, cut.x), mini(mid + BETWEEN + 1, cut.y)):
			var cost := rms[f] * (1.0 + 0.5 * absf(float(f - mid)) / float(BETWEEN))
			if cost < low:
				low = cost
				best = f
		out[i]["rest"] = float(best - cut.x) * FRAME
	return out


## [param pcm] at [param from] samples a second, at [param to]: linear between neighbors.
static func resampled(pcm: PackedFloat32Array, from: int, to: int) -> PackedFloat32Array:
	if pcm.is_empty() or from == to or from <= 0 or to <= 0:
		return pcm
	var n := int(float(pcm.size()) * to / from)
	var out := PackedFloat32Array()
	out.resize(n)
	var step := float(from) / float(to)
	var last := pcm.size() - 1
	for i in n:
		var at := i * step
		var k := mini(int(at), last)
		out[i] = lerpf(pcm[k], pcm[mini(k + 1, last)], at - k)
	return out


static func _rate_of(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return MediaFeed.RATE
	f.seek(24)
	return int(f.get_32())


static func _words(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for w in _NOTES.sub(text, " ", true).to_lower().split(" ", false):
		var bare := ""
		for c in w:
			if c.unicode_at(0) > 127 or c == "'" or (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
				bare += c
		if not bare.is_empty():
			out.append(bare)
	return out


## The words of chunk [param ch] of a reading's plan, one each as its tokens have them (else its text's).
static func words_of(ch: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for w: Variant in (ch.get("tokens", []) as Array):
		if w is Dictionary:
			out.append(String((w as Dictionary).get("text", "")))
	return out if not out.is_empty() else String(ch.get("text", "")).split(" ", false)


## The words of chunk [param ch] of a reading's plan, as one line.
static func text_of(ch: Dictionary) -> String:
	if ch.has("text"):
		return String(ch["text"])
	var said := PackedStringArray()
	for w: Variant in (ch.get("tokens", []) as Array):
		if w is Dictionary:
			said.append(String((w as Dictionary).get("text", "")))
	return " ".join(said)


## Chunk [param ch] said by the actor of voice settings [param s] kept as a voice's reply is, its sound written to [param to] at
## [param rate]: `{wav, tokens, phones, sample_rate}`, its `wav` "" where the bank has no line for it.
static func reply(s: Dictionary, ch: Dictionary, rate: int, to: String) -> Dictionary:
	var line := said_for(s, text_of(ch))
	var got := made(line, words_of(ch), rate) if not line.is_empty() else [PackedFloat32Array(), PackedFloat32Array(), []]
	var mid := got[0] as PackedFloat32Array
	var side := got[1] as PackedFloat32Array
	var out := {"wav": "", "tokens": got[2], "phones": [], "sample_rate": rate, "ok": true}
	if mid.is_empty():
		return out
	var frames := PackedVector2Array()
	frames.resize(mid.size())
	for i in mid.size():
		var d := side[i] if i < side.size() else 0.0
		frames[i] = Vector2(mid[i] + d, mid[i] - d)
	out["wav"] = Splice.write_wav(to, frames, 1 if side.is_empty() else 2, rate)
	out["duration"] = float(mid.size()) / float(rate)
	return out

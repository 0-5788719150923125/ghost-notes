class_name SampledTake
extends RefCounted

## SampledTake - a script's line said by an actor's own recording: the line of the actor's bank ([SampleBank]) whose words are the
## line's, its piece of the stream cut, folded to one ear's middle and side, and set at the reading's rate, with a time for each
## word, as a voice's take lands ([ReadingStream]). A speaker is sampled where the Voice card's Actor names a bank.
##
## A script line is written from the bank, so it finds itself; a line that differs plays the bank's nearest by the words they
## share, never a voice made up - unless the voice's Other lines are said ([constant GAPS]): then only a line in its own words is
## the recording's ([method exactly]), and every other is said by the voice's reader, its own or the actor's ([VoiceConvert]). The
## bank cuts where the actor rests, so a sentence may run over two or three of its lines: a run of them one after another in one
## recording ([constant RUN], [constant RUN_GAP]) is one line, cut as one piece. A few words out of a longer sentence are a line
## of their own too ([method phrase]), cut between the words either side of them. What the recording notes in brackets (`[sighs]`)
## is no word. A voice's Double is heard on it as on a reader ([method said_twice], [Doubled]). Pure: called on a worker.
##
## Test: tests/reading/sampled_take_unit.gd.

## How a line is found and cut, as a take's signature counts it ([method ReadingPanel.take_sig]): a change to either says every
## take an actor is heard in again.
const MADE := 10
## The least share of a line's words a bank's line must hold to be said for it.
const LEAST := 0.5
## The most of the bank's lines one script line may run over, and the longest rest between two of them (seconds).
const RUN := 3
const RUN_GAP := 3.0
## The fewest words of a longer line that are looked for inside it, how far past its first and last word's times a phrase is cut
## (a recognizer's times are near, never exact), and how much of the rest either side of one counts as clean (seconds).
const PHRASE := 2
const SLACK := 0.4
const CLEAN := 0.5
## How loud a recording is brought to (dBFS, by [method SampleBank.level_of]): what the readers speak at, so a line made for an
## actor and a voice beside them are as loud as what they recorded.
const LEVEL := -22.7
## How a phrase comes in and goes out where the actor was talking on (seconds).
const COMES := 0.012
const GOES := 0.04

## What is done with a line the bank does not have, a voice's `gaps`: nothing more than its nearest or silence (""), said in the
## reader's own voice, or said by the reader and given the actor's.
const LEFT := ""
const READER := "reader"
const ACTOR := "actor"
const GAPS := {LEFT: "Nearest, or silent", READER: "Said in this voice", ACTOR: "Said as the actor"}

## The right ear's share of an actor's lines where the others are said too, in percent: their recordings to the left, what is
## made to the right.
const RIGHT := {"recorded_right": 30.0, "gaps_right": 70.0}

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


## What of bank [param bank] says [param text] in just its words, case and marks aside: a line, a run of them, else those words
## inside a longer one ([method phrase]); {} for none.
static func exactly(bank: Dictionary, text: String) -> Dictionary:
	var all := SampleBank.lines_of(bank)
	var line := _exactly(all, _said_in(all), text)
	return line if not line.is_empty() else phrase(bank, text)


## [param text]'s words where bank [param bank]'s actor said them one after another inside something longer, a line of their own:
## of several places the one with the most rest round it. {} where they never did, or it is under [constant PHRASE] words.
static func phrase(bank: Dictionary, text: String) -> Dictionary:
	var want := _words(text)
	if want.size() < PHRASE:
		return {}
	var out := {}
	var most := -1.0
	var sources: Dictionary = bank.get("sources", {}) if bank.get("sources") is Dictionary else {}
	for address: Variant in sources:
		var h := heard_in(String(address))
		var at := h.said.find(want[0])
		while at >= 0 and at + want.size() <= h.said.size():
			var last := at + want.size() - 1
			if h.said.slice(at, last + 1) == want and h.t1[last] > h.t0[at]:
				var after := h.t1[at - 1] if at > 0 else 0.0
				var before := h.t0[last + 1] if last + 1 < h.said.size() else INF
				var rest := clampf(h.t0[at] - after, 0.0, CLEAN) + clampf(before - h.t1[last], 0.0, CLEAN)
				if rest > most:
					most = rest
					out = {"source": String(address), "title": String((sources[address] as Dictionary).get("title", "")),
						"t0": h.t0[at], "t1": h.t1[last], "text": text, "after": minf(after, h.t0[at]) - SLACK,
						"before": maxf(before, h.t1[last]) + SLACK, "phrase": true,
						"into": Vector2(hiss_into(h.said[at - 1] if at > 0 else "", want[0]),
							hiss_into(want[want.size() - 1], h.said[last + 1] if last + 1 < h.said.size() else "")),
						"rests": Vector2(minf(after, h.t0[at]), maxf(before, h.t1[last]))}
			at = h.said.find(want[0], at + 1)
	return out


## Every word of a recording as [method _words] compares them, and when each is said.
class Heard:
	var said := PackedStringArray()
	var t0 := PackedFloat32Array()
	var t1 := PackedFloat32Array()
	var made := 0                          # the file they are from, by its time


static var _heard := {}                  # an address -> its Heard
static var _heard_lock := Mutex.new()


## The words of the recording at [param address] ([method MediaFeed.words_of]), read once; none where it was never heard.
static func heard_in(address: String) -> Heard:
	var file := MediaFeed.words_of(address)
	var made := FileAccess.get_modified_time(file) if not file.is_empty() else 0
	_heard_lock.lock()
	var h: Heard = _heard.get(address)
	if h == null or h.made != made:
		h = Heard.new()
		h.made = made
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(file)) if made > 0 else null
		for w: Variant in ((d as Dictionary).get("words", []) as Array if d is Dictionary else []):
			# (several under one time share it by their letters)
			var several := _words(String((w as Dictionary).get("text", "")))
			var at := float((w as Dictionary).get("t0", 0.0))
			var each := (float((w as Dictionary).get("t1", 0.0)) - at) / maxf("".join(several).length(), 1.0)
			for bare in several:
				h.said.append(bare)
				h.t0.append(at)
				at += each * bare.length()
				h.t1.append(at)
		_heard[address] = h
	_heard_lock.unlock()
	return h


## How much voice settings [param s] double a take that is one performance, for [method Doubled.onto]: its Double where an actor
## says its lines, 0 where a reader does (who is asked for a second reading).
static func said_twice(s: Dictionary) -> float:
	return float(s.get("double", 0.0)) if not String(s.get("actor", "")).is_empty() else 0.0


## ...and of a take the host made for them: only one said as the actor, a reader's being doubled as it is made.
static func made_twice(s: Dictionary) -> float:
	return said_twice(s) if String(s.get("gaps", LEFT)) == ACTOR else 0.0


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


## What each ear hears of take [param got] (`[middle, spread, ...]` at [param rate]), said by voice settings [param s], in place:
## its Double where it is one performance, then the side its lines are heard from ([method right_of]): those [param recorded], or
## the others.
static func placed(got: Array, rate: int, s: Dictionary, recorded: bool) -> void:
	Doubled.onto(got, rate, said_twice(s) if recorded else made_twice(s))
	onto_side(got, right_of(s, recorded))


## The right ear's share (0 to 1) of voice settings [param s]' lines: those [param recorded], or the others. Half where no other
## is said, for there is nobody to be apart from.
static func right_of(s: Dictionary, recorded: bool) -> float:
	if String(s.get("actor", "")).is_empty() or String(s.get("gaps", LEFT)) == LEFT:
		return 0.5
	var k := "recorded_right" if recorded else "gaps_right"
	return clampf(float(s.get(k, RIGHT[k])) / 100.0, 0.0, 1.0)


## Take [param got] heard with [param share] of it in the right ear and the rest in the left, in place, as loud as it was.
static func onto_side(got: Array, share: float) -> void:
	var mid := got[0] as PackedFloat32Array
	if mid.is_empty() or is_equal_approx(share, 0.5):
		return
	var side := got[1] as PackedFloat32Array
	side.resize(mid.size())
	var right := share / sqrt((share * share + (1.0 - share) * (1.0 - share)) * 0.5)
	var left := right * (1.0 - share) / share if share > 0.0 else sqrt(2.0)
	for i in mid.size():
		var l := (mid[i] + side[i]) * left
		var r := (mid[i] - side[i]) * right
		mid[i] = (l + r) * 0.5
		side[i] = (l - r) * 0.5
	got[0] = mid
	got[1] = side


## How many of lines [param texts] the actor of voice settings [param s] recorded, and those they did not, as the voice's row says
## them: `{recorded, other: [text]}`. A worker's: a bank is read word by word.
static func told(s: Dictionary, texts: PackedStringArray) -> Dictionary:
	var bank := SampleBank.shelf.find(String(s.get("actor", "")), false)
	var all := SampleBank.lines_of(bank)
	var said := _said_in(all)
	var other := PackedStringArray()
	for t in texts:
		if _exactly(all, said, t).is_empty() and phrase(bank, t).is_empty():
			other.append(t)
	return {"recorded": texts.size() - other.size(), "other": other}


## The line [param text] plays in voice settings [param s] (its `actor` and `gaps`): {} for none.
static func said_for(s: Dictionary, text: String) -> Dictionary:
	var bank := SampleBank.shelf.find(String(s.get("actor", "")), false)
	var line := exactly(bank, text)
	if line.is_empty() and String(s.get("gaps", LEFT)) == LEFT:
		line = line_for(bank, text)
	if not line.is_empty():
		var from := String(line.get("source", ""))
		line["level"] = SampleBank.level_of(SampleBank.lines_of(bank).filter(func(l: Dictionary) -> bool:
			return String(l["source"]) == from))
	return line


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
	var cut := Vector2i.ZERO
	if bool(line.get("phrase", false)):
		var rests: Vector2 = line["rests"]
		cut = edges(rms, turned(whole, hop, from), Vector2(float(line["t0"]) - wide.x, float(line["t1"]) - wide.x) / FRAME,
			(rests - Vector2.ONE * wide.x) / FRAME, line.get("into", Vector2.ZERO))
	else:
		cut = bounds(rms, Vector2i(roundi((float(line["t0"]) - wide.x) / FRAME), roundi((wide.y - float(line["t1"])) / FRAME)))
	var a := cut.x * hop
	var b := mini(cut.y * hop, whole.size())
	var mid := resampled(whole.slice(a, b), from, rate)
	var side := resampled((got[1] as PackedFloat32Array).slice(a, b), from, rate) \
		if not (got[1] as PackedFloat32Array).is_empty() \
		else PackedFloat32Array()
	var usual := float(line.get("level", 0.0))
	if usual < 0.0:
		var by := db_to_linear(LEVEL - usual)
		for i in mid.size():
			mid[i] *= by
		for i in side.size():
			side[i] *= by
	if bool(line.get("phrase", false)):
		_eased(mid, rate)
		_eased(side, rate)
	return [mid, side, timed(rms, cut, words)]


## [param pcm] brought in and let go in place ([constant COMES], [constant GOES]), so a cut through a voice is no click.
static func _eased(pcm: PackedFloat32Array, rate: int) -> void:
	var up := mini(int(COMES * rate), pcm.size() / 2)
	for i in up:
		pcm[i] *= float(i) / float(up)
	var down := mini(int(GOES * rate), pcm.size() / 2)
	for i in down:
		pcm[pcm.size() - 1 - i] *= float(i) / float(down)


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


## A PHRASE'S ENDS ARE IN RUNNING SPEECH, where the quietest place near one is as likely the stop inside a word (the "g" of
## "significantly") as the seam between two. It is cut where the sound turns from one thing into another near its time and falls
## off there ([method edges]): how far from its time either way it is looked for and where it is likeliest (frames; a recognizer
## has a word begin late), and what each frame off that, a turn and a fall are worth.
const BEGINS := Vector3i(-14, 3, -1)
const ENDS := Vector3i(-4, 10, 3)
const OFF := 0.12
const TURN := 1.2
## ...and what a turn into a hiss is worth where the spelling says one begins there, or out of one where one ends ([method
## hiss_into]): an "s" is a turn at each end of it, and only the first of them is where its word begins.
const HISS := 1.6
## What a word spelled so begins or ends with is a hiss.
static var _HISS_FIRST := RegEx.create_from_string("^(s|z|f|ph|ch|c[eiy])")
static var _HISS_LAST := RegEx.create_from_string("(s|z|x|f|gh|ph|sh|ch|[csz]e)$")
## How many frames either side of one are told apart, and how many a fall is measured against.
const EITHER := 4
const ROUND := 12
## A rest is this many frames under [constant SPOKEN]; it is looked for this far out from a phrase's times, and may lie this far
## into the neighbor's (frames).
const RESTS := 8
const FAR := 36
const INTO_NEXT := 10
## Where the sound is split to tell what it is (Hz).
const SPLITS: Array[float] = [400.0, 1200.0, 2800.0, 5500.0]


## Where a phrase said from [param at].x to [param at].y is cut out of frames [param rms] (`(first, end)`), its sound turning by
## [param turns] at each ([method turned]) and the words either side of it ending and beginning at [param rests] (all frames): at
## the rest beside it where there is one, else at the seam.
static func edges(rms: PackedFloat32Array, turns: PackedVector2Array, at: Vector2, rests: Vector2, into := Vector2.ZERO) \
		-> Vector2i:
	var n := rms.size()
	if n == 0:
		return Vector2i.ZERO
	var loud := _speech_floor(rms)
	var first := -1
	var still := 0
	for f in range(maxi(maxi(int(at.x) - FAR, int(rests.x) - INTO_NEXT), 0), mini(int(at.x) + BEGINS.y + 1, n)):
		if rms[f] < loud:
			still += 1
		else:
			if still >= RESTS:
				first = maxi(f - LEAD, 0)
			still = 0
	var last := -1
	still = 0
	for f in range(maxi(int(at.y) + ENDS.x, 0), mini(mini(int(at.y) + FAR, int(minf(rests.y, n))) + INTO_NEXT, n)):
		still = still + 1 if rms[f] < loud else 0
		if still >= RESTS:
			last = mini(f - still + 1 + TAIL, n)
			break
	if first < 0:
		first = _seam(rms, turns, int(at.x), BEGINS, into.x)
	if last < 0:
		last = _seam(rms, turns, int(at.y), ENDS, into.y)
	return Vector2i(first, last) if last > first else Vector2i(0, n)


## Whether word [param after] coming after word [param before] turns the sound into a hiss (1), out of one (-1), or neither (0),
## by how they are spelled.
static func hiss_into(before: String, after: String) -> float:
	return (1.0 if _HISS_FIRST.search(after) != null else 0.0) - (1.0 if _HISS_LAST.search(before) != null else 0.0)


## The likeliest seam between two words near frame [param at], as [param where] looks for it ([constant BEGINS]), going into a
## hiss, out of one or neither as [param into] says ([method hiss_into]).
static func _seam(rms: PackedFloat32Array, turns: PackedVector2Array, at: int, where: Vector3i, into: float) -> int:
	var n := rms.size()
	var best := clampi(at + where.z, 0, n)
	var most := -INF
	for f in range(maxi(at + where.x, 1), mini(at + where.y + 1, n)):
		var about := rms.slice(maxi(f - ROUND, 0), mini(f + ROUND, n))
		about.sort()
		var fall := log((about[about.size() / 2] + 1e-4) / (minf(rms[f - 1], rms[f]) + 1e-4))
		var worth := TURN * turns[f].x + HISS * clampf(turns[f].y * into, -1.0, 2.0) + fall - OFF * absf(float(f - at - where.z))
		if worth > most:
			most = worth
			best = f
	return best


## How much [param pcm] (at [param rate] samples a second) turns into something else at each frame of [param hop] samples: how far
## apart the [constant EITHER] frames before it and after it are in the loudness of each of its parts ([constant SPLITS]) (x), and
## how much more of it is hiss after than before (y).
static func turned(pcm: PackedFloat32Array, hop: int, rate: int) -> PackedVector2Array:
	var n := pcm.size() / hop
	var parts := SPLITS.size() + 1
	var by := PackedFloat32Array()
	for hz in SPLITS:
		by.append(1.0 - exp(-TAU * hz / rate))
	var once := PackedFloat32Array()
	var twice := PackedFloat32Array()
	once.resize(parts)
	twice.resize(parts)
	var loud := PackedFloat32Array()
	loud.resize(n * parts)
	var sums := PackedFloat32Array()
	sums.resize(parts)
	for f in n:
		sums.fill(0.0)
		for i in range(f * hop, (f + 1) * hop):
			var v := pcm[i]
			var under := 0.0
			for p in parts - 1:
				once[p] += (v - once[p]) * by[p]
				twice[p] += (once[p] - twice[p]) * by[p]
				var own := twice[p] - under
				under = twice[p]
				sums[p] += own * own
			sums[parts - 1] += (v - under) * (v - under)
		for p in parts:
			loud[f * parts + p] = log(sqrt(sums[p] / hop) + 1e-4)
	var out := PackedVector2Array()
	out.resize(n)
	for f in range(EITHER, n - EITHER + 1):
		var apart := 0.0
		var hiss := 0.0
		for p in parts:
			var d := 0.0
			for k in EITHER:
				d += loud[(f + k) * parts + p] - loud[(f - 1 - k) * parts + p]
			apart += absf(d)
			hiss += d / (2.0 if p >= parts - 2 else 2.0 - parts)
		if f < n:
			out[f] = Vector2(apart / parts, hiss) / EITHER
	return out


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


## Take [param got] (`[middle, spread, ...]`) at [param from] samples a second brought to [param to], in place: a reading is one
## sound at one rate, whatever each voice in it is made at.
static func at_rate(got: Array, from: int, to: int) -> void:
	if from <= 0 or to <= 0 or from == to:
		return
	got[0] = resampled(got[0] as PackedFloat32Array, from, to)
	got[1] = resampled(got[1] as PackedFloat32Array, from, to)


## Half the width of the filter a sound is brought to a lower rate through, in samples of the lower rate, and what is kept of its
## range.
const FILTER := 8
const KEPT := 0.92


## [param pcm] at [param from] samples a second, at [param to]: linear between neighbors, and to a lower rate through a filter
## first, so what the lower rate cannot hold is gone and not folded down into the voice.
static func resampled(pcm: PackedFloat32Array, from: int, to: int) -> PackedFloat32Array:
	if pcm.is_empty() or from == to or from <= 0 or to <= 0:
		return pcm
	var n := int(float(pcm.size()) * to / from)
	var out := PackedFloat32Array()
	out.resize(n)
	var step := float(from) / float(to)
	var last := pcm.size() - 1
	if from > to:
		var half := ceili(FILTER * step)
		var by := PackedFloat32Array()
		var sum := 0.0
		for j in half + 1:
			var x := KEPT * j / step
			by.append((sin(PI * x) / (PI * x) if j > 0 else 1.0) * (0.5 + 0.5 * cos(PI * j / (half + 1.0))))
			sum += by[j] * (1.0 if j == 0 else 2.0)
		for i in n:
			var k := mini(roundi(i * step), last)
			var v := pcm[k] * by[0]
			for j in range(1, half + 1):
				v += (pcm[maxi(k - j, 0)] + pcm[mini(k + j, last)]) * by[j]
			out[i] = v / sum
		return out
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
	AutoTune.onto(got, rate, ch, got[2], [])
	placed(got, rate, s, true)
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

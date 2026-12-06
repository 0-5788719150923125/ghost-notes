extends RefCounted
class_name Speech

## Speech - who is speaking at a moment, and how far their mouth is open, for a drawn character's mouth (next/cartoon.md): read
## off the reading's words, each of which names its speaker, and its phones, each a class of mouth ([Visemes]) whose `range`'s
## `jawOpen` says how open it holds the jaw. Taken as they grow ([method take]: only what is new is read), and every answer
## after that is a pure function of show time, so a scrub and an export see what the live show saw.
##
## A mouth is a drawing, so it is read at [constant DRAWN] a second and held between, as a hand-drawn mouth is: open
## ([method open]) where the jaw is past [constant OPEN] of its range, shut where it is not.
##
## A LINE ([method lines]) is a speaker's words run together where they come closer than [constant LINE_GAP]: what a camera
## covering a scene cuts on ([Coverage]). A phone is its speaker's where its middle falls within one of their words; where two
## voices overlap, it is both of theirs.
##
## Test: tests/voice/speech_unit.gd.

## How often a drawn mouth changes, a second: on twos at twenty-four frames.
const DRAWN := 12.0
## How far the jaw is open (a share of its range) for the mouth to be drawn open.
const OPEN := 0.34
## Words of one speaker closer together than this (s) are one line.
const LINE_GAP := 0.7
## Words of one speaker closer than this (s) are one span its phones are found in.
const TOUCH := 0.15
## How far outside its word a phone's middle may lie and still be its speaker's (s).
const SLACK := 0.06
## The jaw for a class whose shape says nothing of it (a breath, already in the next sound's shape).
const JAW_UNSAID := 0.3

var _words_n := 0
var _phones_n := 0
var _heard_to := -INF            # the end of the last word taken: a phone past it waits for its word
var _spans := {}                 # speaker -> PackedFloat32Array [t0, t1, t0, t1, ...], words run together where they touch
var _said := {}                  # speaker -> [{p, t0, t1}] their phones, in order
var _line := {}                  # speaker -> [method Visemes.timeline] of their phones
var _lines: Array = []           # [{who, t0, t1}] in order of first word
var _open_line := {}             # speaker -> its last line's place in _lines

static var _jaw := {}


## The speaker [param who] is known by: their name in lowercase ("" the reading's first voice, for words that name none).
static func key_of(who: String) -> String:
	return who.strip_edges().to_lower()


## Everything forgotten, for a new reading.
func clear() -> void:
	_words_n = 0
	_phones_n = 0
	_heard_to = -INF
	_spans = {}
	_said = {}
	_line = {}
	_lines = []
	_open_line = {}


## The reading's [param words] (`[{text, t0, t1, speaker}]`) and [param phones] (`[{p, t0, t1}]`) as they stand: what came
## since the last call read, and the rest kept. Either grown shorter is a new reading, read from its start.
func take(words: Array, phones: Array) -> void:
	if words.size() < _words_n or phones.size() < _phones_n:
		clear()
	if words.size() == _words_n and phones.size() == _phones_n:
		return
	for i in range(_words_n, words.size()):
		var w: Dictionary = words[i]
		var who := key_of(String(w.get("speaker", "")))
		var t0 := float(w.get("t0", 0.0))
		var t1 := maxf(t0, float(w.get("t1", t0)))
		_heard_to = maxf(_heard_to, t1)
		var spans: PackedFloat32Array = _spans.get(who, PackedFloat32Array())
		if spans.size() >= 2 and t0 - spans[spans.size() - 1] < TOUCH:
			spans[spans.size() - 1] = maxf(spans[spans.size() - 1], t1)
		else:
			spans.append(t0)
			spans.append(t1)
		_spans[who] = spans
		var at := int(_open_line.get(who, -1))
		if at >= 0 and t0 - float((_lines[at] as Dictionary)["t1"]) < LINE_GAP:
			_lines[at]["t1"] = maxf(float((_lines[at] as Dictionary)["t1"]), t1)
		else:
			_lines.append({"who": who, "t0": t0, "t1": t1})
			_open_line[who] = _lines.size() - 1
	_words_n = words.size()
	var grown := {}
	var i := _phones_n
	while i < phones.size():
		var d: Dictionary = phones[i]
		var mid := (float(d.get("t0", 0.0)) + float(d.get("t1", 0.0))) * 0.5
		if mid > _heard_to + SLACK:
			break
		for who: Variant in _spans:
			if _covers(_spans[who], mid):
				if not _said.has(who):
					_said[who] = []
				(_said[who] as Array).append(d)
				grown[who] = true
		i += 1
	_phones_n = i
	for who: Variant in grown:
		_line[who] = Visemes.timeline(_said[who])


## Every line said so far: `[{who, t0, t1}]`, in the order they began.
func lines() -> Array:
	return _lines


## Whether [param who] is saying a line at show time [param t].
func speaking(who: String, t: float) -> bool:
	var spans: PackedFloat32Array = _spans.get(key_of(who), PackedFloat32Array())
	return _covers(spans, t)


## How far [param who]'s mouth is open at show time [param t], 0 shut to 1 as wide as speech opens it: read at the drawn
## frame [param t] falls in, so it holds between frames, and shut outside their words.
func mouth(who: String, t: float) -> float:
	var k := key_of(who)
	var line: Array = _line.get(k, [])
	var at := floorf(t * DRAWN) / DRAWN
	# ...shut outside their words: far from every sound, a vowel's faint pull would be most of what little pulls
	if line.is_empty() or not _covers(_spans.get(k, PackedFloat32Array()), at):
		return 0.0
	var from := _from(line, at - Visemes.REACH)
	var mix := Visemes.mix(at, line, from)
	var out := 0.0
	for c: Variant in mix:
		out += float(mix[c]) * jaw_of(String(c))
	return out


## The mouth [param who]'s drawn face says the sound at show time [param t] with ([constant PoseBank.MOUTHS]): the drawn mouth of
## the class that holds their mouth most at the drawn frame [param t] falls in ([constant Visemes.REGISTRY] `drawn`), so it
## holds between frames, and `rest` outside their words.
func shape(who: String, t: float) -> String:
	var k := key_of(who)
	var line: Array = _line.get(k, [])
	var at := floorf(t * DRAWN) / DRAWN
	if line.is_empty() or not _covers(_spans.get(k, PackedFloat32Array()), at):
		return "rest"
	var mix := Visemes.mix(at, line, _from(line, at - Visemes.REACH))
	var best := "rest"
	var most := -1.0
	for c: Variant in mix:
		if float(mix[c]) > most:
			most = float(mix[c])
			best = String(c)
	return String(Registry.field(Visemes.REGISTRY, best, "drawn", "rest"))


## Whether [param who]'s mouth is drawn open at show time [param t].
func open(who: String, t: float) -> bool:
	return mouth(who, t) >= OPEN


## How open class [param c] ([constant Visemes.REGISTRY]) holds the jaw, 0 to 1: its `range`'s `jawOpen`.
static func jaw_of(c: String) -> float:
	if _jaw.is_empty():
		for k: Variant in Visemes.REGISTRY:
			var r: Dictionary = (Visemes.REGISTRY[k] as Dictionary)["range"]
			_jaw[k] = float(r["jawOpen"]) / 100.0 if r.has("jawOpen") else JAW_UNSAID
	return float(_jaw.get(c, JAW_UNSAID))


## Whether one of [param spans] (pairs, in order) holds [param t], [constant SLACK] either side.
static func _covers(spans: PackedFloat32Array, t: float) -> bool:
	var n := spans.size() / 2
	var lo := 0
	var hi := n - 1
	while lo <= hi:
		var m := (lo + hi) / 2
		if spans[m * 2 + 1] + SLACK < t:
			lo = m + 1
		elif spans[m * 2] - SLACK > t:
			hi = m - 1
		else:
			return true
	return false


## The first phone of [param line] that ends after [param t].
static func _from(line: Array, t: float) -> int:
	var lo := 0
	var hi := line.size()
	while lo < hi:
		var m := (lo + hi) / 2
		if float((line[m] as Dictionary)["t1"]) <= t:
			lo = m + 1
		else:
			hi = m
	return lo

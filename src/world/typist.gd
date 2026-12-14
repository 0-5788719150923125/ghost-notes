extends RefCounted
class_name Typist

## Typist - a hand at a keyboard, as numbers (data/typists/, [constant SCHEMA]): how long a key takes and how unevenly, and how
## far ahead of a voice it types what the voice reads. Typed ahead as a letter is written ahead of its reading: its first `ahead`
## words in the rest before the voice, at its own pace; then the keys at least `least` and at most `most` words ahead of the word
## being said, at the evenest pace that band allows ([method PenPace.taut]), so the voice reads what is already there and the keys
## neither rush a short word nor crawl through a pause. A pad whose keys hold several letters (`pad`) is typed on the same way, a
## letter as many presses as its place on its key.
##
## Test: tests/world/typist_unit.gd (a pad), tests/world/menu_program_unit.gd (ahead of a voice).

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "Who types."},
	"blurb": {"type": "text", "required": true, "blurb": "How, in a sentence."},
	"key": {"type": "number", "min": 0.005, "max": 5.0, "required": true, "blurb": "How long a key takes (s)..."},
	"give": {"type": "fraction", "default": 0.0, "blurb": "...give or take this share of it..."},
	"space": {"type": "number", "min": 0.1, "max": 10.0, "default": 1.0, "blurb": "...a space this many times as long."},
	"pad": {"type": "list", "of": {"type": "text"}, "default": [],
		"blurb": "The letters of each key that holds several, in the order it is pressed through them; none where each has its own."},
	"reach": {"type": "fraction", "default": 0.55,
		"blurb": "What a character on such a pad takes beside its presses, a share of a one-press character's time."},
	"longest": {"type": "seconds", "default": 600.0,
		"blurb": "The longest any text takes to key on its own ([method secs]): past it, keyed faster."},
	"lead": {"type": "number", "min": 0.0, "max": 60.0, "default": 1.0,
		"blurb": "How long the cursor waits before a line that is said (s), the eye there."},
	"ahead": {"type": "count", "min": 1, "max": 50, "default": 2, "blurb": "How many words are typed before the voice begins."},
	"least": {"type": "count", "max": 50, "default": 1, "blurb": "The fewest words the keys are ahead of the word being said..."},
	"most": {"type": "count", "min": 1, "max": 50, "default": 3, "blurb": "...and the most."},
	"quickest": {"type": "number", "min": 0.005, "max": 5.0, "default": 0.04,
		"blurb": "What is typed on past the words said is typed no quicker than this a key (s)."}}}

var key := 0.1
var give := 0.0
var space := 1.0
var lead := 1.0
var ahead := 2
var least := 1
var most := 3
var quickest := 0.04
var longest := 600.0
var _reach := 0.0
var _presses := {}               # a letter of its pad -> how many presses it takes

static var _made := {}
static var _guard := Mutex.new()


func _init(of_row: Dictionary) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	key = float(row["key"])
	give = float(row["give"])
	space = float(row["space"])
	lead = float(row["lead"])
	ahead = int(row["ahead"])
	least = int(row["least"])
	most = int(row["most"])
	quickest = float(row["quickest"])
	longest = float(row["longest"])
	_reach = float(row["reach"])
	for letters: String in row["pad"]:
		for i in letters.length():
			_presses[letters[i]] = i + 1


## Typist [param named] (data/typists/), read once.
static func of(named: String) -> Typist:
	_guard.lock()
	var out: Typist = _made.get(named)
	if out == null:
		out = Typist.new(Data.read("typists", named))
		_made[named] = out
	_guard.unlock()
	return out


## How many presses [param letter] takes.
func presses(letter: String) -> int:
	return int(_presses.get(letter.to_lower(), 1))


## How long [param text] takes keyed on its own (s): its characters at `key` each, at most [member longest].
func secs(text: String) -> float:
	return minf(float(text.length()) * key, longest)


## How long key [param n] of a line numbered [param salt] takes, struck on [param ch]: [param each] (its `key`, for seconds),
## given its hand's give, a space's length and its presses on a pad.
func stroke(salt: int, n: int, ch: String, each := 1.0) -> float:
	var out := each * (1.0 + give * (TextGrid.unit(salt, n) * 2.0 - 1.0)) * (space if ch == " " or ch == "\n" else 1.0)
	return out if _presses.is_empty() else out * (_reach + (1.0 - _reach) * float(presses(ch)))


## Where each key of [param text]'s characters [param c0] to [param c1] (a said word) is struck in
## the word's time, 0 to 1 of the way through (the middle of its key): each with a hand's give (its
## `give`), a space or line break its `space` longer - drawn from the
## text, so the same line is typed the same way.
func times(text: String, c0: int, c1: int) -> PackedFloat32Array:
	var n := maxi(c1 - c0, 0)
	var w := PackedFloat32Array()
	w.resize(n)
	var total := 0.0
	var seed := hash(text)
	for k in n:
		var ch := text[c0 + k]
		w[k] = stroke(seed, c0 + k, ch)
		total += w[k]
	var out := PackedFloat32Array()
	out.resize(n)
	var run := 0.0
	for k in n:
		out[k] = (run + w[k] * 0.5) / maxf(total, 1e-6)
		run += w[k]
	return out


## When each key of [param text] is struck (show seconds, INF past the words heard yet) by a hand typing ahead of a voice that
## says it: its first [member ahead] words at its own pace from [param start] (after part of its [member lead]), done as the voice
## begins; then a way through the band - the keys at least [member least] and at most [member most] words ahead of the word being
## said - at its evenest pace ([method PenPace.taut]), so a short word is not rushed nor a pause crawled through; each word's keys
## struck unevenly on it ([method times]). [param spans] are the words said, each its characters (`{c0, c1}`), and [param said]
## when each is said (INF not heard yet). The keys already struck by [param now] in [param was] stay as they were, the way going
## on from the last of them.
func keys_ahead(text: String, spans: Array, said: PackedFloat32Array, start: float, was := PackedFloat32Array(),
		now := -INF) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(text.length())
	out.fill(INF)
	if spans.is_empty():
		return out
	var heard := 0
	while heard < spans.size() and said[heard] < INF:
		heard += 1
	var begins := start + lead * 0.6
	var first := mini(ahead, spans.size())
	var first_c := _end_of(spans, first - 1)
	var first_end := begins + first_c * key
	if heard > 0:
		first_end = minf(first_end, said[0] - 0.05)
	var done := 0
	var go := Vector2(begins, 0.0)
	if was.size() == text.length():
		while done < text.length() and was[done] <= now:
			out[done] = was[done]
			done += 1
		if done > 0:
			go = Vector2(was[done - 1], float(done))
	var knots := PackedVector2Array([go])
	if go.y < first_c:
		knots.append(Vector2(maxf(first_end, go.x + 0.01), first_c))
	if heard > first:
		var lows := PackedVector2Array()
		var highs := PackedVector2Array()
		for k in heard:
			lows.append(Vector2(said[k] - 0.05, _end_of(spans, mini(k + least, heard - 1))))
			if k + most < spans.size():
				highs.append(Vector2(said[k], _end_of(spans, k + most)))
		var end := Vector2(said[heard - 1] - 0.05, _end_of(spans, heard - 1))
		var here := knots[knots.size() - 1]
		if end.y > here.y:
			end.x = maxf(end.x, here.x + 0.01)
			var way := PenPace.taut(here, lows, highs, end)
			for p in way.slice(1):
				knots.append(p)
	# what is typed past the last word said (a line said only in part): on at the pace it was typed at, once all are heard
	var tail_from := knots[knots.size() - 1]
	var said_to := _end_of(spans, spans.size() - 1)
	if heard == spans.size() and tail_from.y >= said_to and tail_from.y < float(text.length()):
		var pace := (tail_from.x - knots[0].x) / maxf(tail_from.y - knots[0].y, 1.0)
		pace = clampf(pace, quickest, key)
		knots.append(Vector2(tail_from.x + pace * (float(text.length()) - tail_from.y), float(text.length())))
	var reach := knots[knots.size() - 1].y
	if reach >= float(text.length()) and said_to < float(text.length()):
		spans = spans.duplicate()
		spans.append({"c0": int(said_to), "c1": text.length()})
	for k in spans.size():
		var c0 := int((spans[k] as Dictionary)["c0"])
		var c1 := int((spans[k] as Dictionary)["c1"])
		if float(c1) > reach + 0.001:
			break
		if c1 <= done:
			continue
		var s := _on_way(knots, float(c0))
		var e := _on_way(knots, float(c1))
		var hand := times(text, c0, c1)
		for c in range(maxi(c0, done), c1):
			out[c] = maxf(s + hand[c - c0] * (e - s), go.x)
	return out


## How many characters are typed when span [param k] of [param spans] is.
static func _end_of(spans: Array, k: int) -> float:
	return float(int((spans[k] as Dictionary)["c1"]))


## When a way of keys ([method keys_ahead]'s knots, `Vector2(time, keys struck)`) has struck [param keys]; INF past it.
static func _on_way(knots: PackedVector2Array, keys: float) -> float:
	if keys <= knots[0].y:
		return knots[0].x
	for k in range(1, knots.size()):
		if keys <= knots[k].y:
			var dy := knots[k].y - knots[k - 1].y
			return knots[k].x if dy <= 1e-6 else lerpf(knots[k - 1].x, knots[k].x, (keys - knots[k - 1].y) / dy)
	return INF

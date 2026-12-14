extends FacePlay
class_name Counted

## Counted - a number running over show time, shown on wheels whose marks turn over one at a time: a flip clock, an odometer, a
## departures board, a game's score. The play `count` ([FacePlay]): its row (data/plays/) says its wheels from the left, how often
## it goes on by one, how a wheel turns and what is heard as it lands.
##
## An act that carries a number (`to`, at or over nought) sets it, its wheels turning `after` seconds into the act: the number
## comes up `short` of it and turns that much to it, whatever it had run to before; between acts it goes on by itself. Any moment
## can be asked in any order: [method at] what it shows, [method turns] every turn it makes, [method states] what a face of it is
## told ([Faces]).
##
## Pure. Test: tests/world/counted_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it counts."},
	"blurb": {"type": "text", "required": true, "blurb": "How it is seen to count, in a sentence."},
	"wheels": {"type": "list", "required": true, "blurb": "Its wheels, from the left.", "of": {"type": "record", "fields": {
		"each": {"type": "count", "default": 1,
			"blurb": "How much it counts between one of its marks and the next (a tens wheel: 10)."},
		"marks": {"type": "count", "default": 10, "blurb": "How many marks it has before it comes round, ten at most."}}}},
	"wraps": {"type": "count", "default": 0, "blurb": "What it comes round to nought at (a day's minutes: 1440); 0 never."},
	"written": {"type": "text", "default": "",
		"blurb": "How it is written, a `_` for each wheel (`__:__`); its marks side by side where empty."},
	"every": {"type": "seconds", "default": 0.0, "blurb": "How often it goes on by one; 0 only where it is set."},
	"short": {"type": "count", "default": 1, "blurb": "How far short of a number set it comes up, turning the rest."},
	"flap": {"type": "seconds", "default": 0.2, "blurb": "How long one wheel takes to turn over."},
	"lands": {"type": "fraction", "default": 1.0, "blurb": "The share of that at which it lands, and is heard."},
	"stagger": {"type": "seconds", "default": 0.0,
		"blurb": "How long after the changed wheel on its right each turns, the rightmost first."},
	"sound": {"type": "key", "default": "", "blurb": "What is heard as a wheel lands; nothing where empty."}}}

## Most turns counted after a number set, so one never set again stops counting somewhere.
const TURNS_MOST := 600


## What it shows at a moment: the numbers it turns `from` and `to`, and how far through the turn (1 done).
class Standing extends RefCounted:
	var from := 0
	var to := 0
	var u := 1.0

	func _init(was: int, now: int, through: float) -> void:
		from = was
		to = now
		u = through


## A turn it makes: when, and the numbers it turns from and to.
class Turn extends RefCounted:
	var t := 0.0
	var from := 0
	var to := 0

	func _init(at_t: float, was: int, now: int) -> void:
		t = at_t
		from = was
		to = now


var _from := PackedFloat64Array()     # each number set: when it is set, when its wheels turn to it, and the number
var _turns := PackedFloat64Array()
var _numbers := PackedInt32Array()
var _each := PackedInt32Array()
var _marks := PackedInt32Array()
var _wraps := 0
var _every := 0.0
var _short := 1
var _flap := 0.2
var _lands := 1.0
var _stagger := 0.0


func _init(of_row: Dictionary) -> void:
	row = Schema.filled(of_row, SCHEMA)
	for w: Dictionary in row["wheels"]:
		_each.append(maxi(int(w["each"]), 1))
		_marks.append(clampi(int(w["marks"]), 1, 10))
	_wraps = int(row["wraps"])
	_every = float(row["every"])
	_short = int(row["short"])
	_flap = maxf(float(row["flap"]), 0.001)
	_lands = float(row["lands"])
	_stagger = float(row["stagger"])


func takes(act: Dictionary) -> bool:
	return int(field(act, "to", -1)) >= 0


func take(given: Given) -> void:
	_from.clear()
	_turns.clear()
	_numbers.clear()
	for k in given.acts.size():
		_from.append(given.said[k])
		_turns.append(given.said[k] + float(field(given.acts[k], "after", 0.0)) / given.said_sp[k])
		_numbers.append(int(field(given.acts[k], "to", -1)))


func shown(t: float) -> Told:
	var out := Told.new()
	out.states = states(at(t))
	return out


## Each wheel heard as it lands.
func heard(until: float) -> Array:
	var what := String(row["sound"])
	var out: Array = []
	if not what.is_empty():
		for t in landings(until):
			out.append({"t": t, "what": what})
	return out


func secs(_act: Dictionary) -> float:
	return whole()


## The number it shows at [param t], -1 before it is set: what another thing of the world showing the same reads ([method
## Format.asked]).
func count_at(t: float) -> int:
	var now := at(t)
	return now.to if now != null else -1


## How long a turn of every wheel takes (s).
func whole() -> float:
	return _flap + float(maxi(_each.size() - 1, 0)) * _stagger


## The mark each wheel stands at for [param n].
func marks_of(n: int) -> PackedInt32Array:
	var m := posmod(n, _wraps) if _wraps > 0 else maxi(n, 0)
	var out := PackedInt32Array()
	for k in _each.size():
		out.append((m / _each[k]) % _marks[k])
	return out


## [param n] as it is written.
func text(n: int) -> String:
	var marks := marks_of(n)
	var form := String(row["written"]) if not String(row["written"]).is_empty() else "_".repeat(marks.size())
	var out := ""
	var k := 0
	for c in form:
		out += str(marks[k]) if c == "_" and k < marks.size() else c
		k += 1 if c == "_" else 0
	return out


## The number [param said] opens on, written as it is ([method text]; the first of its groups may go without its noughts): -1 for
## none.
func read(said: String) -> int:
	var form := String(row["written"]) if not String(row["written"]).is_empty() else "_".repeat(_each.size())
	var rest := said.strip_edges(true, false)
	var lead := 0
	while lead < form.length() and form[lead] == "_":
		lead += 1
	var digits := 0
	while digits < rest.length() and rest[digits] >= "0" and rest[digits] <= "9":
		digits += 1
	if digits < 1 or digits > lead:
		return -1
	rest = "0".repeat(lead - digits) + rest
	if rest.length() < form.length() \
		or (rest.length() > form.length() and rest[form.length()] >= "0" and rest[form.length()] <= "9"):
		return -1
	var n := 0
	var k := 0
	for i in form.length():
		if form[i] != "_":
			if rest[i] != form[i]:
				return -1
			continue
		if rest[i] < "0" or rest[i] > "9":
			return -1
		n += int(rest[i]) * (_each[k] if k < _each.size() else 0)
		k += 1
	return n


## When each wheel of a turn from [param was] to [param now] begins to turn, in seconds after the turn begins: the rightmost that
## changes first, each changed one to its left `stagger` after; -1 for a wheel that stays.
func starts(was: int, now: int) -> PackedFloat32Array:
	var a := marks_of(was)
	var b := marks_of(now)
	var out := PackedFloat32Array()
	out.resize(a.size())
	out.fill(-1.0)
	var n := 0
	for k in range(a.size() - 1, -1, -1):
		if a[k] != b[k]:
			out[k] = float(n) * _stagger
			n += 1
	return out


## What it shows at [param t]: null before any number is set.
func at(t: float) -> Standing:
	var last := -1
	for k in _from.size():
		if _from[k] > t:
			break
		last = k
	if last < 0:
		return null
	var was := _numbers[last] - _short
	if t < _turns[last]:
		return Standing.new(was, was, 1.0)
	var gone := int(floor((t - _turns[last]) / _every)) if _every > 0.0 else 0
	var into := t - _turns[last] - float(gone) * _every
	var now := _numbers[last] + gone
	return Standing.new(was if gone == 0 else now - 1, now, into / whole()) if into < whole() else Standing.new(now, now, 1.0)


## Every turn it makes, running to [param until]: to each number set, from `short` of it, and each it goes on by after, to the
## next. Counted, never asked of [method at] a moment at a time.
func turns(until: float) -> Array[Turn]:
	var out: Array[Turn] = []
	for k in _turns.size():
		out.append(Turn.new(_turns[k], _numbers[k] - _short, _numbers[k]))
		var stop := _turns[k + 1] if k + 1 < _turns.size() else until
		var g := 1
		while _every > 0.0 and _turns[k] + _every * float(g) < stop and g < TURNS_MOST:
			out.append(Turn.new(_turns[k] + _every * float(g), _numbers[k] + g - 1, _numbers[k] + g))
			g += 1
	return out


## When a wheel lands, through [method turns]: every moment something is heard.
func landings(until: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for turn in turns(until):
		for start in starts(turn.from, turn.to):
			if start >= 0.0:
				out.append(turn.t + start + _lands * _flap)
	return out


## What a face of it is told ([Faces]' states): for each wheel k, `dk` the mark it turns from times ten plus the one it turns to
## (-1 blank, with nothing set yet: [param standing] null) and `fk` how far it has turned over, 0 to 1.
func states(standing: Standing) -> Dictionary:
	var out := {}
	var a := marks_of(standing.from) if standing != null else PackedInt32Array()
	var b := marks_of(standing.to) if standing != null else PackedInt32Array()
	var begin := starts(standing.from, standing.to) if standing != null else PackedFloat32Array()
	for k in _each.size():
		out["d%d" % k] = float(a[k] * 10 + b[k]) if standing != null else -1.0
		out["f%d" % k] = clampf((standing.u * whole() - begin[k]) / _flap, 0.0, 1.0) \
			if standing != null and begin[k] >= 0.0 and standing.u < 1.0 else 1.0
	return out


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## A steady voice, seconds a word: how a script never heard yet is placed, to judge what it says of the count.
const WORD := 0.42


## How long its wheels take to turn to a number set (s), as the act that sets it asks ([method ScriptWalk.asked]).
static func count_turn(c: ScriptWalk) -> float:
	return Counted.new(Data.read("plays", String(thing_in(c, "count")["plays"]))).whole()


## The walk done ([method ScriptWalk.read]): words (`said_by`) that open on a number more than `off` from the count as they are
## said are warned of, both placed by a steady voice ([constant WORD], the rests at their lengths).
static func walked(c: ScriptWalk) -> void:
	var told := thing_in(c, "count")
	var kind := String(told["said_by"])
	if kind.is_empty():
		return
	var count := Counted.new(Data.read("plays", String(told["plays"])))
	count.reads = told["reads"]
	var at_word := PackedFloat32Array()        # each word's moment, and one past the last
	at_word.resize(c.spoken.size() + 1)
	var t := 0.0
	var k := 0
	for w in at_word.size():
		while k < c.actions.size() and int((c.actions[k] as Dictionary)["after"]) <= w:
			t += float((c.actions[k] as Dictionary)["rest"])
			k += 1
		at_word[w] = t
		t += WORD
	for act: Dictionary in c.actions:
		if String(act["kind"]) in (told["acts"] as Array) and count.takes(act):
			count._set_at_once(int(count.field(act, "to")), at_word[int(act["after"])])
		elif String(act["kind"]) == kind and not count._numbers.is_empty():
			var number := count.read(String(act["text"]))
			if number < 0:
				continue
			var now := count.count_at(at_word[int(act["from"])])
			var off := number - now
			var wraps := int(count.row["wraps"])
			if wraps > 0:
				off = posmod(off + wraps / 2, wraps) - wraps / 2
			if absi(off) > int(told["off"]):
				c.warnings.append("%s: %s is said about %s on it (%+d, by a steady voice)"
					% [told["role"], count.text(number), count.text(now), off])


## Set to [param number] at [param t], and to nothing before it.
func _set_at_once(number: int, t: float) -> void:
	_from = PackedFloat64Array([t])
	_turns = PackedFloat64Array([t])
	_numbers = PackedInt32Array([number])

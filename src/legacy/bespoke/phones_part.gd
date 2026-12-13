extends FormatPart
class_name PhonesPart

## PhonesPart - flip phones over show time (next/formats_as_data.md): each `call` act's parts (`label`, `move`, `at`) - out of its
## row to the ear, dialed (up before the eye, speed-dialed, then to the ear), picked back up off the desk, laid open on it - a
## `hang_up` home, a `ring` buzzing in its row, a `text` brought up out of its row to be read and home again once read and
## answered (`reply`, typed and sent). How long a move takes where its way is longer than the script times it is its own ([method
## secs_of]); where a moment falls on the reading it asks through the format (`on_reading`); it plans the moves ([method build],
## [method moves]), where a phone is ([method phone_at]), what its screens show ([method _screens]: who is on it and for how
## long, a message thread as it is typed) and when a reply is sent ([method sent_at]).
##
## Test: tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's phones), tests/legacy/bespoke/dispatch_audit_check.gd.

const FIELDS := {
	"rattle": {"label": "Rattle", "type": "meters", "default": 0.0025,
		"blurb": "How far a ringing phone shakes in its row; a texted one, a little less."},
	"rattle_turn": {"label": "Rattle turn", "type": "degrees", "default": 3.0,
		"blurb": "How far a ringing phone twists as it shakes."},
	"desk_rise": {"label": "Desk lift", "type": "meters", "default": 0.07,
		"blurb": "How high a phone is lifted onto the desk or off it, clear of the phones lying open beside it."},
	"role": {"label": "Role", "type": "text", "default": "phone",
		"blurb": "What a phone plays in the set, its label after it (`phone AISLE`): where it is heard from ([method Format.where])."},
	"held": {"label": "Held", "type": "vec3", "default": [0.0, -0.12, -0.25],
		"blurb": "Where a phone in the hand is heard, in the eye's frame (meters)."},
	"ear": {"label": "At the ear", "type": "vec3", "default": [0.165, -0.105, -0.36],
		"blurb": "Where a phone at the ear floats in the eye's frame (meters)."},
	"ear_turn": {"label": "Turned at the ear", "type": "vec3", "default": [58.0, -28.0, -18.0],
		"blurb": "...and how it is turned there (degrees: tipped, turned, rolled)."},
	"read": {"label": "Read", "type": "vec3", "default": [0.0, -0.118, -0.27],
		"blurb": "Where a phone held up to be read or dialed is in the eye's frame (meters): low in the middle of the picture, open."},
	"read_lean": {"label": "Read lean", "type": "degrees", "default": 74.0,
		"blurb": "...its screen to the eye, leaning back a little (degrees about its width: 90 holds it straight up at the eye)."},
	"nearest": {"label": "Drawn in to", "type": "fraction", "default": 0.45,
		"blurb": "A phone held before the eye is drawn in along its line from it, to keep clear of the set, to this share of its reach at the nearest."},
	"gap": {"label": "Gap", "type": "meters", "default": 0.01,
		"blurb": "...and keeps this far clear of everything."},
}
## A phone (seconds): out of its row, opened and to the ear; dialed; the two rings in the earpiece,
## each a pair of short rings on a cycle, answered as the second's pair ends; answered at once when it was ringing;
## picked back up off the desk; the one in hand laid down open on the desk first; snapped shut and home. Each move of a phone
## is long enough for the farthest phone's way with the camera on the whole desk at the show audit's pace ([method
## ShowAudit.least_secs]); the format's `secs` takes longer where its way is longer.
const LIFT := 1.9
const DIAL := 1.3
## Speed dial, inside the dialing ([constant DIAL]): every phone's one contact is on 1 - held, then Send, and up to the ear.
const SPEED_PRESS := 0.15
const SPEED_HOLD := 0.45
const SEND_AT := 0.72
const TO_EAR := 0.5
const RING_CYCLE := 2.6
const RING_ON := 1.0
const RINGS := 2
const ANSWER := 0.35
const PICK_UP := 1.6
const LAY_DOWN := 1.6
const HANG_UP := 1.9
const HANG_UP_REST := 0.7
## An incoming ring: a buzz this long, then quiet this long, rung this many times before a call answers it, and this
## many when nobody does.
const BUZZ_ON := 0.8
const BUZZ_OFF := 0.6
const BUZZES := 2
const BUZZES_OUT := 4
## A text: its chime and buzz; the phone up out of its row and open, held to be read; long enough to read it (seconds a
## word, and a beat); and back down to its row, unless it texts again within [constant TEXT_AGAIN], when it stays up.
const TEXT_BUZZ := 0.5
const TEXT_CHIME := 0.6
const READ_LIFT := 1.8
const READ_WORD := 0.32
const READ_BEAT := 0.9
const READ_DOWN := 1.8
const TEXT_AGAIN := 9.0
## A reply's sending, once it is typed and said.
const REPLY_SEND := 0.7
## A reply, typed into the phone in hand on its keypad before it is said: a beat before its first key, its keys at a practiced
## thumb's pace ([Keypad], the row of data/keypads/ it names).
const REPLY_LEAD := 0.4
const PAD := "phone"
## A phone's screen (px), how many can be lit at once (the one in hand, the ones on the desk, one ringing or texting), and the
## type they show.
const FACE := "phone_screen"
const FACE_WIDE := 200.0
const FACE_TALL := 245.0
const FACES := 5
## The most rings the far end sends back before a dialed call is answered.
const RINGBACK_MOST := 4

var _faces: Array[Faces.Shown] = []   # the screens, a pool the lit faces take in turn
var _font: Font
var _hand := Handled.new("row")  # the phones' moves ([Carry])
var _acts: Array = []
var _t0 := PackedFloat32Array()
var _sp := PackedFloat32Array()
var _chars := {}
var _said0 := PackedFloat32Array()
var _said1 := PackedFloat32Array()


## The moves as last planned ([method build]), in order, each a [Carry].
func moves() -> Array[Handled.Move]:
	return _hand.moves


## The acts and the words as they stand now; the acts indexed again where they are another list ([method _index]).
func _p() -> void:
	var plan := format.held_plan() if format != null else Format.ActPlan.new()
	_acts = plan.acts
	_t0 = plan.t0
	_sp = plan.sp
	_chars = plan.chars
	if _acts_changed():
		_index()
	var w := format.held_words() if format != null else Format.WordsHeld.new()
	var f := w.follower
	_said0 = f.said0 if f != null else PackedFloat32Array()
	_said1 = f.said1 if f != null else PackedFloat32Array()


## The acts as a frame reads them ([method _index]): each one's kind, its phone, its length; a text's words; a reply's text; the
## word after a typed act (a reply's, a post's: [method sent_at]); a fade's clock (-1 for none) and how long it takes.
enum Act { OTHER, RING, TEXT, REPLY, FADE }
var _ix_of: Variant = null                         # the acts indexed, and how many there were
var _ix_n := -1
var _ix_kind := PackedByteArray()
var _ix_label := PackedStringArray()
var _ix_len := PackedFloat64Array()
var _ix_words := PackedStringArray()
var _ix_text := PackedStringArray()
var _ix_to := PackedInt32Array()
var _ix_clock := PackedInt32Array()
var _ix_secs := PackedFloat64Array()


func _acts_changed() -> bool:
	return not is_same(_acts, _ix_of) or _acts.size() != _ix_n


func _index() -> void:
	_ix_of = _acts
	_ix_n = _acts.size()
	_ix_kind.resize(_ix_n)
	_ix_label.resize(_ix_n)
	_ix_len.resize(_ix_n)
	_ix_words.resize(_ix_n)
	_ix_text.resize(_ix_n)
	_ix_to.resize(_ix_n)
	_ix_clock.resize(_ix_n)
	_ix_secs.resize(_ix_n)
	for i in _ix_n:
		var a: Dictionary = _acts[i]
		var kind := Act.OTHER
		match String(a["kind"]):
			"ring": kind = Act.RING
			"text": kind = Act.TEXT
			"reply": kind = Act.REPLY
			"fade": kind = Act.FADE
		_ix_kind[i] = kind
		_ix_label[i] = String(a.get("label", ""))
		_ix_len[i] = float(a.get("len", 0.0))
		_ix_words[i] = String(a.get("words", "")) if kind == Act.TEXT else ""
		_ix_text[i] = String(a.get("text", "")) if kind == Act.REPLY else ""
		_ix_to[i] = int(a.get("to", 0))
		_ix_clock[i] = int(a.get("clock", -1)) if kind == Act.FADE else -1
		_ix_secs[i] = float(a.get("secs", 0.0)) if kind == Act.FADE and _ix_clock[i] >= 0 else 0.0


## A phone's move: how it is part of its call (`dial`, `answer`), a dial's `until` and when it is dialed, when its call began and
## when its first word is said; since when a phone held up has been read, and when it goes home.
class Carry extends Handled.Move:
	var how := ""
	var until := -INF
	var dialed := INF
	var began := NAN
	var answered := INF
	var since := NAN
	var down := INF

	func wait(by: float) -> void:
		super.wait(by)
		dialed += by


## Phone [param label] carried from [param from] to [param to] at [param t0], part of an action at speed [param sp]: at least
## [param secs].
func _carry(label: String, from: String, to: String, slot: int, t0: float, secs: float, sp: float) -> Carry:
	var mv := Carry.new()
	mv.thing = label
	mv.from = from
	mv.to = to
	mv.slot = slot
	mv.t0 = t0
	mv.sp = sp
	mv.dur = secs_of(label, from, to, slot, t0, secs)
	_hand.moves.append(mv)
	return mv


## What a phone's screens show at a moment ([method _screens]), typed: its lid, whether a hand has it, and each lit screen (0
## inner, 1 outer), what it shows and its rank in the pool of lit faces: the phone in hand 0, those on the desk 1, one ringing or
## texting 2.
class _Screens:
	var open := 0.0
	var held := false
	var which := PackedByteArray()
	var states: Array = []
	var ranks := PackedByteArray()

	func lit(on: int, st: Dictionary, rank: int) -> void:
		which.append(on)
		states.append(st)
		ranks.append(rank)


func _word_t0(si: int) -> float:
	return INF if si < 0 or si >= _said0.size() or _said0[si] == ReadingFollower.NO_TIME else _said0[si]


func _word_t1(si: int) -> float:
	return INF if si < 0 or si >= _said1.size() or _said1[si] == ReadingFollower.NO_TIME else _said1[si]


func _on_reading(i: int, x: float) -> float:
	return float(format.asked("on_reading", [i, x], x))


## Where phone [param label] is at [param t]: "row", "ear", "read", "desk", or "moving".
func phone_at(label: String, t: float) -> String:
	return _hand.place(label, t)


## What phone [param label]'s screens show at [param t], typed: its lid, whether a hand has it, and each screen's state.
func _screens(label: String, t: float) -> _Screens:
	_p()
	var sc := _Screens.new()
	var place := "row"
	var mv := _hand.last(label, t) as Carry
	var open := 0.0
	if mv != null:
		var u := clampf((t - mv.t0) / maxf(mv.dur, 0.01), 0.0, 1.0)
		place = mv.to if u >= 1.0 else "moving"
		var to_open := 0.0 if mv.to == "row" else 1.0
		var from_open := 0.0 if mv.from == "row" else 1.0
		var ou := clampf(u * 2.2, 0.0, 1.0) if to_open > from_open else clampf(u * 2.5, 0.0, 1.0)
		open = lerpf(from_open, to_open, Hands.smooth(ou))
		var dialing := mv.how == "dial" and t < mv.until
		if dialing and mv.dialed < INF and t < mv.dialed + SEND_AT / mv.sp:
			var pressed := t >= mv.dialed + SPEED_PRESS / mv.sp
			sc.lit(0, {"mode": "dial", "label": label, "digits": "1" if pressed else ""}, 0)
		elif place == "ear" or (place == "moving" and mv.to == "ear") or dialing:
			sc.lit(0, {"mode": "calling" if dialing else "call", "label": label, "secs": call_secs(label, t)}, 0)
		elif place == "read" or (place == "moving" and (mv.to == "read" or mv.from == "read")):
			sc.lit(0, reading(label, t), 0)
		elif place == "desk" or (place == "moving" and mv.to == "desk"):
			sc.lit(0, {"mode": "hold", "label": label, "secs": call_secs(label, t)}, 1)
	# ringing: rattling in the row, its little screen saying who; a text: its little screen with the words
	for k in _acts.size():
		if _ix_label[k] != label or _t0[k] > t or _t0[k] == INF:
			continue
		var kind := _ix_kind[k]
		var e := _t0[k] + _ix_len[k] / _sp[k]
		if kind == Act.RING and t < e and place == "row":
			sc.lit(1, {"mode": "ring", "label": label}, 2)
		elif kind == Act.TEXT and t < _t0[k] + TEXT_CHIME + READ_LIFT and place == "row":
			sc.lit(1, {"mode": "text", "label": label, "words": _ix_words[k]}, 2)
	sc.open = open
	sc.held = place in ["ear", "read", "moving"]
	return sc


## The phones' moves from the calls, hang-ups, rings and texts ([Handled]): each takes as long as the script times it, or longer
## where its way is longer than that allows at the show audit's pace ([method secs_of]), a dial's lift and its way to the ear
## together, and a text is held up as long as it takes to read once it is up.
func build() -> void:
	_p()
	_hand.moves.clear()
	var lying := Handled.Slots.new()         # what lies open on the desk
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		var t := _t0[i]
		if t == INF:
			continue
		var s := _sp[i]
		match String(a["kind"]):
			"call":
				for part: Dictionary in a["parts"]:
					var label := String(part["label"])
					var at := t + float(part["at"]) / s
					var until := t + float(a["rest"]) / s
					match String(part["move"]):
						"lay_down":
							_carry(label, "ear", "desk", lying.take(label), at, LAY_DOWN / s, s)
						"pick_up":
							_carry(label, "desk", "ear", lying.free_of(label), at, PICK_UP / s, s)
						"dial":
							var up := _carry(label, "row", "read", -1, at, LIFT / s, s)
							up.how = "dial"
							up.until = until
							up.dialed = up.ends()
							up.began = _on_reading(i, t)
							up.answered = _word_t0(int(a["after"]))
							var to_ear := _carry(label, "read", "ear", -1, up.dialed + (DIAL - TO_EAR) / s, TO_EAR / s, s)
							to_ear.how = "dial"
							to_ear.until = until
							to_ear.began = up.began
							up.then = to_ear
						_:
							var mv := _carry(label, "row", "ear", -1, at, LIFT / s, s)
							mv.how = String(part["move"])
							mv.until = until
							mv.began = _on_reading(i, t)
			"hang_up":
				var label := String(a["label"])
				var slot := lying.free_of(label)
				_carry(label, "desk" if slot >= 0 else "ear", "row", slot, t, HANG_UP / s, s)
	# The texts, once the calls are laid out: each phone up out of its row to be read (when the calls leave it there), and
	# home again once read and answered - unless it texts again in a moment, when it stays up
	var up := {}                             # a phone held up -> the move that brought it, its `down` when it goes home
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		if String(a["kind"]) != "text" or _t0[i] == INF:
			continue
		var label := String(a["label"])
		var arrives := _t0[i] + TEXT_CHIME / _sp[i]
		if up.has(label):
			var brought: Carry = up[label]
			if arrives < brought.down + TEXT_AGAIN:
				brought.down = maxf(brought.down, read_until(i))
				continue
			_put_down(brought)
			up.erase(label)
		if _hand.bound(label, arrives) != "row":
			continue
		var mv := _carry(label, "row", "read", -1, arrives, READ_LIFT / _sp[i], _sp[i])
		# read once it is up, for as long as the script gives it after the lift
		mv.since = arrives
		mv.down = maxf(read_until(i), mv.ends() + (float(a["rest"]) - TEXT_CHIME - READ_LIFT) / _sp[i])
		up[label] = mv
	for label: Variant in up:
		_put_down(up[label])
	_hand.lay()


## A phone held up to be read [param mv] goes home at its `down` (not while what it waits for is unheard).
func _put_down(mv: Carry) -> void:
	if mv.down < INF:
		_carry(mv.thing, "read", "row", -1, mv.down, READ_DOWN, 1.0)


## When a text is done with: read - and, where the room answers it, the answer typed and sent ([constant
## REPLY_SEND] after its last key); INF while the answer is not heard yet.
func read_until(i: int) -> float:
	_p()
	var a: Dictionary = _acts[i]
	var done := _t0[i] + float(a["rest"]) / _sp[i]
	var label := String(a["label"])
	for k in range(i + 1, _acts.size()):
		var b: Dictionary = _acts[k]
		if String(b.get("label", "")) != label:
			continue
		if String(b["kind"]) == "reply":
			return maxf(done, sent_at(k))
		if String(b["kind"]) == "text":
			break
	return done


## When reply [param k] is sent: typed and said, and a beat; INF until it is heard.
func sent_at(k: int) -> float:
	_p()
	var times: PackedFloat32Array = _chars.get(k, PackedFloat32Array())
	var said := _word_t1(_ix_to[k] - 1)
	if times.is_empty() or times[times.size() - 1] == INF or said == INF:
		return INF
	return maxf(times[times.size() - 1], said) + REPLY_SEND / _sp[k]


## How long the call phone [param label] is on at [param t] has been on, in the night's own time ([method _night_at]): a call
## held across a black has been on the hours the clock jumped.
func call_secs(label: String, t: float) -> float:
	return snappedf(maxf(_night_at(t) - _night_at(call_began(label, t)), 0.0), 1.0)


## The night's own time at [param t] (seconds since its midnight before): the time the last fade up set the clock to and how long
## since, as the clock shows it (the clock's) - so a black jumps it the hours the story does. A set earlier in the day than the
## one before it is the next day. Before the first set, counted back from it; with none, the show's own time. [param t] is on the
## reading's scale, so a fade is judged where it falls on it (the format's `on_reading`): after a mid-way start the fades before
## it lie in the far past, and a call begun before one of them would count it.
func _night_at(t: float) -> float:
	var first := Vector2(INF, 0.0)
	var at := -INF
	var night := 0.0
	var prev := -1.0
	for i in _acts.size():
		if _ix_kind[i] != Act.FADE or _ix_clock[i] < 0 or _t0[i] == INF:
			continue
		var mins := float(_ix_clock[i])
		while prev >= 0.0 and mins < prev:
			mins += 24.0 * 60.0
		prev = mins
		var turn := _on_reading(i, _t0[i] + _ix_secs[i] / _sp[i])
		if first.x == INF:
			first = Vector2(turn, mins * 60.0)
		if _on_reading(i, _t0[i]) > t:
			break
		at = turn
		night = mins * 60.0
	if at > -INF:
		return night + (t - at)
	return first.y - (first.x - t) if first.x < INF else t


## When the call phone [param label] is on at [param t] began: its call's first move up out of its row, whether it has been laid
## on the desk and picked up since - a call's timer runs from there until it is hung up, wherever the handset lies. A call begun
## before a mid-way start began where it falls on the reading (the format's `on_reading`), never in the far past it is placed in.
func call_began(label: String, t: float) -> float:
	_p()
	var began := t
	var latest := -INF
	for mv: Carry in _hand.moves:
		var at := mv.t0
		if mv.thing != label or at > t or at < latest:
			continue
		if mv.from == "row" and mv.to in ["ear", "read"]:
			began = at if is_nan(mv.began) else mv.began
			latest = at
		elif mv.to == "row":
			began = t
			latest = at
	return began


## What a phone held up to be read shows at [param t]: `{mode: read, label, thread: [[in | out, words, sent]]}` - the texts from
## it since a text last called it up, and the room's answers under each, as far as they are typed and whether sent: the latest
## few, as a phone's screen keeps them.
func reading(label: String, t: float) -> Dictionary:
	_p()
	var since := -INF
	for mv: Carry in _hand.moves:
		if mv.thing == label and mv.to == "read" and mv.t0 <= t + 0.001:
			since = mv.t0 if is_nan(mv.since) else mv.since
	var thread: Array = []
	for k in _acts.size():
		if _ix_label[k] != label or _t0[k] == INF or _t0[k] > t:
			continue
		match _ix_kind[k]:
			Act.TEXT:
				if _t0[k] + TEXT_CHIME >= since - 0.01:
					thread.append(["in", _ix_words[k], true])
			Act.REPLY:
				if not thread.is_empty():
					var times: PackedFloat32Array = _chars.get(k, PackedFloat32Array())
					var n := 0
					while n < times.size() and times[n] <= t:
						n += 1
					thread.append(["out", _ix_text[k].substr(0, n), t >= sent_at(k) - 0.15])
	if thread.size() > 4:
		thread = thread.slice(thread.size() - 4)
	return {"mode": "read", "label": label, "thread": thread}


## What the phones are heard doing, as sounds of the format's plan: each move's flip, lay, click and snap at its phone's home in
## its row , a dial's key and Send and the far end ringing until it answers; a ring buzzing in
## its row until a hand takes it up, a text's chime and buzz; a reply's keys and its sending in the hand (`held`). What goes on
## carries its own timing, which its recipe reads (data/sounds/dispatch.json): a ring's `cycle` and the share `on`, a text's buzz
## `until`.
func sounds() -> Array:
	_p()
	var near := format.before_eye(vec3("held")) if format != null else Vector3.ZERO
	var home_of := func(label: String) -> Vector3: return format.where("%s %s" % [String(setting("role")), label]) if format != null else Vector3.ZERO
	var out: Array = []
	for m: Carry in _hand.moves:
		var at: Vector3 = home_of.call(m.thing)
		var t := m.t0
		var dur := m.dur
		match [m.from, m.to]:
			["row", "ear"]:
				out.append({"t": t + dur * 0.25, "what": "flip", "at": at})
			["row", "read"]:
				out.append({"t": t + dur * 0.25, "what": "flip", "at": at})
				if m.how == "dial":
					var k := m.sp
					var dialed := m.dialed
					out.append({"t": dialed + SPEED_PRESS / k, "what": "dtmf", "digit": 1, "secs": SPEED_HOLD / k, "at": at})
					out.append({"t": dialed + SEND_AT / k, "what": "pad", "at": at})
					var ring_from := dialed + DIAL / k
					# the far end rings until it answers: its rings, cut off the moment its first word is said
					var rung := ring_from + RING_CYCLE * float(RINGBACK_MOST - 1) + RING_ON
					out.append({"t": ring_from, "t1": minf(rung, m.answered), "kind": "ringback",
						"cycle": RING_CYCLE, "on": RING_ON})
			["ear", "desk"]:
				out.append({"t": t + dur * 0.9, "what": "lay", "at": at})
			["desk", "ear"]:
				out.append({"t": t + dur * 0.1, "what": "click", "at": at})
			[_, "row"]:
				out.append({"t": t + dur * 0.15, "what": "snap", "at": at})
				out.append({"t": t + dur * 0.92, "what": "lay", "at": at})
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		var t := _t0[i]
		if t == INF:
			continue
		match String(a["kind"]):
			"ring":
				var label := String(a["label"])
				var stop := _hand.taken(label, t, t + float(a["len"]) / _sp[i])
				out.append({"t": t, "t1": stop, "kind": "buzz", "pattern": "ring", "at": home_of.call(label), "cycle": BUZZ_ON
					+ BUZZ_OFF,
					"on": BUZZ_ON})
			"text":
				var home: Vector3 = home_of.call(String(a["label"]))
				out.append({"t": t, "what": "chime", "at": home})
				out.append({"t": t, "t1": t + TEXT_BUZZ, "kind": "buzz", "pattern": "text", "at": home, "until": TEXT_BUZZ})
			"reply":
				var times: PackedFloat32Array = _chars.get(i, PackedFloat32Array())
				var text := String(a["text"])
				for c in times.size():
					if times[c] == INF:
						break
					if text[c] != " ":
						out.append({"t": times[c], "what": "pad", "at": near})
				var sent := sent_at(i)
				if sent < INF:
					out.append({"t": sent - 0.15, "what": "sent", "at": near})
	return out


## Act [param i]'s [param look] as this part works it out ([method AttentionPart.looks_for]): a phone called is close until it is
## lifted, a text until it is read, a reply until it is sent.
func look_timed(i: int, look: Dictionary) -> void:
	var plan := format.held_plan()
	var a: Dictionary = plan.acts[i]
	match String(a["kind"]):
		"call":
			look["t1"] = plan.t0[i] + float((a["parts"] as Array).back()["at"]) / plan.sp[i] + LIFT * 0.7
		"text", "reply":
			var until := read_until(i) if String(a["kind"]) == "text" else sent_at(i)
			look["t1"] = until + 0.3 if until < INF else look["t1"]


## The pad a reply is keyed on.
static func pad() -> Keypad:
	return Keypad.new(Data.read("keypads", PAD))


## Each reply's keys, each key's moment: typed on the keypad in the rest before it is said, every key as long as its presses and a
## hand's unevenness make it ([Keypad]), `REPLY_LEAD` after the act begins. INF until it is placed.
func keys(_was: Dictionary) -> Dictionary:
	_p()
	var keyed := pad()
	var out := {}
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		if String(a["kind"]) != "reply":
			continue
		var text := String(a["text"])
		var times := PackedFloat32Array()
		times.resize(text.length())
		times.fill(INF)
		if _t0[i] < INF:
			var at := keyed.times(text)
			var from := _t0[i] + REPLY_LEAD / _sp[i]
			var typing := keyed.secs(text) / _sp[i]
			for c in text.length():
				times[c] = from + at[c] * typing
		out[i] = times
	return out


## What a hand carries of the phones, as the one act engine's acts ([method Format.part_work]): each move from its place to the
## next (a carry to the ear or before the eye - places that move with the eye - onto the desk, where it rests open, home to its
## row), and each phone ringing or texted buzzing where it stands until a hand takes it up. [param thing_of]: a phone's thing in
## the work (`phone LABEL`).
func work_acts(thing_of: Callable) -> Array:
	_p()
	var out: Array = []
	for k in _hand.moves.size():
		var mv := _hand.moves[k]
		var label := mv.thing
		var ti := int(thing_of.call("phone " + label))
		if ti < 0:
			continue
		var tr := {"_ch": "t%d:pose" % ti, "_ti": ti, "law": "carry", "between": Vector2(0.0, 1.0), "by": Vector3.ZERO,
			"lift": lift(mv.from, mv.to) * 100.0}
		if mv.from in ["ear", "read"]:
			tr["from_place"] = mv.from
		match mv.to:
			"ear", "read":
				tr["place"] = mv.to
			"desk":
				tr["place"] = "desk %d" % maxi(mv.slot, 0)
				tr["rests"] = true
		out.append({"name": "phone %s %d" % [label, k], "tracks": [tr], "t0": mv.t0, "t1": mv.ends()})
	var shake := float(setting("rattle")) * 100.0
	for k in _acts.size():
		var a: Dictionary = _acts[k]
		var kind := String(a["kind"])
		if not kind in ["ring", "text"] or _t0[k] == INF:
			continue
		var ti := int(thing_of.call("phone " + String(a.get("label", ""))))
		if ti < 0:
			continue
		var t0 := _t0[k]
		var t1 := t0 + float(a["len"]) / _sp[k] if kind == "ring" else t0 + TEXT_BUZZ
		t1 = _hand.taken(String(a["label"]), t0, t1)
		var buzz := {"_ch": "t%d:pose" % ti, "_ti": ti, "law": "buzz", "on": BUZZ_ON, "off": BUZZ_OFF, "shake": shake,
			"twist": float(setting("rattle_turn")), "rate": 37.0}
		if kind == "text":
			buzz = {"_ch": "t%d:pose" % ti, "_ti": ti, "law": "buzz", "on": 1.0, "off": 0.0, "shake": shake * 0.6, "twist": 0.0,
				"rate": 41.0}
		out.append({"name": "%s %s %d" % [kind, String(a["label"]), k], "tracks": [buzz], "t0": t0, "t1": t1})
	return out


## How high a phone is lifted on its way from [param from] to [param to] (m): straight up off the desk and down onto it as high as
## `desk_rise` (clear of the phones lying open beside it), a hand's arc out of its row, half that between two places held.
func lift(from: String, to: String) -> float:
	if from == "desk" or to == "desk":
		return float(setting("desk_rise"))
	return 0.08 if from == "row" or to == "row" else 0.04


func mount(_st: SubViewport) -> void:
	_font = Fonts.face("typed")
	for k in FACES:
		_faces.append(Faces.shown(self, Data.read("faces", FACE)))


## Screen [param k] of the pool (null past it).
func face_texture(k: int) -> Texture2D:
	return _faces[k].texture() if k >= 0 and k < _faces.size() else null


## Screen [param k] of the pool drawn as [param st] ([method _screens]'s: `{mode: call | hold | calling | dial | read | text |
## ring | idle, label, words, secs, thread}`), only when that changed.
func show_face(k: int, st: Dictionary) -> void:
	if k >= 0 and k < _faces.size():
		var mode := String(st.get("mode", "idle"))
		_faces[k].fill({"awake": 0.0 if mode == "idle" else 1.0, "ruled": 1.0 if mode == "read" else 0.0,
			"rows": _rows(mode, st)})


## A call's time as a phone shows it: minutes and seconds padded to two digits, and once it has run an hour, the
## [Clock]'s h:mm:ss.
static func call_time(secs: int) -> String:
	if secs >= 3600:
		return Clock.text(float(secs))
	return "%02d:%02d" % [secs / 60, secs % 60]


## What a phone's screen says in [param mode], each `{said, x, y, px, middle, room}` in its units: the one in hand, or one laid
## open on the desk mid-call (`hold`), its caller's name and the call's clock, one dialing CALLING; the little one outside a
## text's sender and words, or a ring's caller.
func _rows(mode: String, st: Dictionary) -> Array:
	var label := String(st.get("label", ""))
	match mode:
		"call", "hold", "calling":
			return [_row(label, 98, 30),
				_row("CALLING" if mode == "calling" else call_time(int(float(st.get("secs", 0.0)))), 150, 26)]
		"dial":
			var digits := String(st.get("digits", ""))
			return [_row(digits, 118, 64), _row("SPEED DIAL", 168, 18), _row(label, 196, 24)] if not digits.is_empty() else []
		"ring":
			return [_row(label, 100, 30), _row("CALLING", 150, 24)]
		"text":
			return [_row(label, 70, 26, 0.0), _row(String(st.get("words", "")), 108, 24, 0.0, FACE_WIDE - 20.0)]
		"read":
			return _thread(st)
	return []


## One line of it: [param said] at [param y] in letters [param px] tall, in the middle (0.5), from the left (0) or up to the right
## (1), wrapped where it is given [param room].
static func _row(said: String, y: float, px: float, middle := 0.5, room := 0.0) -> Dictionary:
	return {"said": said, "x": 10.0 + (FACE_WIDE - 20.0) * middle, "y": y, "px": px, "middle": middle, "room": room}


## A text thread on a phone held up: who it is with across the top, then each message in turn - theirs at the left, the
## answers at the right as they are typed, a cursor while one is, SENT under it once it goes - the newest at the bottom.
func _thread(st: Dictionary) -> Array:
	var px := 19
	var lines: Array = []
	for e: Array in st.get("thread", []):
		var out := String(e[0]) == "out"
		var sent := out and bool(e[2])
		for l in _wrap(String(e[1]) + ("_" if out and not sent else ""), FACE_WIDE - 50.0, px):
			lines.append(_row(l, 0.0, px, 1.0 if out else 0.0))
		if sent:
			lines.append(_row("SENT", 0.0, 14, 1.0))
		lines.append(_row("", 0.0, px))
	lines = lines.slice(-int((FACE_TALL - 92.0) / float(px + 5)))
	for k in lines.size():
		(lines[k] as Dictionary)["y"] = 96.0 + float(px + 5) * float(k)
	lines.push_front(_row(String(st.get("label", "")), 64, 24, 0.0))
	return lines


## [param text] in lines no wider than [param width] at [param px].
func _wrap(text: String, width: float, px: int) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
		var tried := word if line.is_empty() else line + " " + word
		if _font.get_string_size(tried, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width and not line.is_empty():
			out.append(line)
			line = word
		else:
			line = tried
	if not line.is_empty():
		out.append(line)
	return out


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"call": "mark_call", "/call": "mark_end_call", "ring": "mark_ring", "text": "mark_text", "reply": "mark_reply"}
const THEIRS_MOST := 16.0
## The timing of each action (seconds). `rest` is what the voice waits for it; an action may move on past its rest,
## under the next words (`len`). A phone's own are its part's ([PhonesPart]).
## A reply typed into the phone in hand is its part's ([PhonesPart]: its lead, its keys' pace, its most); an answer to it comes
## back no sooner than the other end could have read it, thought a moment and typed it back at the same pace (at most this
## long).
const THEIRS_THINK := 2.5
## What a turn of [param who] is heard through: the room's own voice in the room; a voice whose phone is in hand
## through it, one whose phone lies open on the desk from the desk, and any other through the phone in hand (a voice in
## the caller's room) - or the one on the desk.
static func _heard(who: String, room: String, in_hand: String, held: Array) -> String:
	if who == room:
		return ""
	var label := label_of(who)
	if label == in_hand:
		return "phone"
	if held.has(label):
		return "desk"
	if not in_hand.is_empty() or not held.is_empty():
		return "far"
	return ""
## How long a dialed phone rings in the earpiece before it is answered: [constant RINGS] rings' cycles, answered as the
## last one's pair of rings ends.
static func _rung() -> float:
	return RING_CYCLE * float(RINGS - 1) + RING_ON + ANSWER
## How long after the room's reply its answer [param words] comes back: read and thought over ([constant THEIRS_THINK]), and
## typed at the same pace, at most [constant THEIRS_MOST].
static func answer_wait(words: String) -> float:
	return minf(THEIRS_THINK + float(words.length()) / pad().rate, THEIRS_MOST)
## A label as the phones are labeled: capitals, trimmed.
static func label_of(s: String) -> String:
	return s.strip_edges().to_upper()
## Is a typed block after [param speaker]'s cue the receiver's: a voice that is not the room's, with no phone on the desk.
static func on_receiver(speaker: String, room: String, phones: PackedStringArray) -> bool:
	return not speaker.is_empty() and not room.is_empty() and speaker != room and not phones.has(label_of(speaker))


## What a script has left this part as it is walked ([method ScriptWalk.of]).
class Marks extends RefCounted:
	var phones := PackedStringArray()  # the phones on the desk, by label
	var in_hand: String = ""  # the phone held to the ear
	var held: Array = []  # the phones lying open on the desk, in the order they were laid down
	var last_text: String = ""  # the phone that texted last
	var replied: Dictionary = {}  # a phone the room has just sent a reply to, whose next text answers it


static func walk_state(_c: ScriptWalk) -> Marks:
	return Marks.new()


## Phone [param label] hung up earlier in this silence and still on its way home: what moves it next waits for it - the hang-up's
## own rest grown by what is left of its way after what is written after it there, in the voice's text too (its hold at
## `hold_at`) - so one phone's moves never overlap.
static func _wait_home(c: ScriptWalk, label: String) -> void:
	for k in range(c.gap.size() - 1, -1, -1):
		var i := int((c.gap[k] as Array)[1])
		if i < 0 or String((c.actions[i] as Dictionary)["kind"]) != "hang_up" or String(c.actions[i]["label"]) != label:
			continue
		var hung: Dictionary = c.actions[i]
		var left := float(hung["len"]) - ScriptWalk.written(c.gap, k, c.gap.size())
		var at := int(hung.get("hold_at", -1))
		var was := "<!-- action-hold: %s -->" % String.num(float(hung["rest"]) + ScriptWalk.REST_PAD, 2)
		if left > 0.05 and at >= 0 and at < c.pending.size() and c.pending[at] == was:
			hung["rest"] = float(hung["rest"]) + left
			(c.gap[k] as Array)[0] = hung["rest"]
			c.pending[at] = "<!-- action-hold: %s -->" % String.num(float(hung["rest"]) + ScriptWalk.REST_PAD, 2)
		return


## What a turn of [param who] is heard through ([method ScriptWalk.heard_of]): the receiver for a voice with no phone of its own
## (on a paragraph, [param free_hand], only while no phone is at the ear), else as the phones lie ([method _heard]).
static func heard_through(c: ScriptWalk, who: String, free_hand: bool) -> String:
	var m := c.of("phones") as Marks
	if on_receiver(who, c.room, m.phones) and (not free_hand or m.in_hand.is_empty()):
		return ScriptWalk.RECEIVER
	return _heard(who, c.room, m.in_hand, m.held)


## The room's words, typed into the phone a `reply` named ([method ScriptWalk.on_para]): sent as said. A reply to the tablet is
## the tablet's (its key).
static func before_said(c: ScriptWalk, who: String, _heard_as: String, text: String) -> void:
	if c.reply_to.is_empty() or c.reply_to == "tablet" or who != c.room:
		return
	var m := c.of("phones") as Marks
	var shown := " ".join(text.split("\n", false))
	var wn := ScriptWalk.words_of(text).size()
	var typing := pad().secs(shown)
	c.act(c.spoken.size(), {"kind": "reply", "label": c.reply_to, "text": shown, "from": c.spoken.size(),
		"to": c.spoken.size() + wn, "spans": ScriptWalk.typed_spans(shown)}, REPLY_LEAD + typing, REPLY_LEAD + typing)
	m.replied[c.reply_to] = true
	c.reply_to = ""


## The `call` mark ([ScriptWalk]).
static func mark_call(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var m := c.of("phones") as Marks
	var label := label_of(arg)
	if not m.phones.has(label):
		c.warnings.append("call: %s is no phone on the desk" % label)
		m.phones.append(label)
	if label == m.in_hand:
		return
	var rest := 0.0
	var parts: Array = []
	if not m.in_hand.is_empty():
		parts.append({"label": m.in_hand, "move": "lay_down", "at": 0.0})
		m.held.append(m.in_hand)
		rest += LAY_DOWN
	var how := "dial"
	if m.held.has(label):
		how = "pick_up"
		m.held.erase(label)
	elif c.ringing == label:
		how = "answer"
	var own := float({"pick_up": PICK_UP, "answer": LIFT + ANSWER}.get(how,
		LIFT + DIAL + _rung()))
	parts.append({"label": label, "move": how, "at": rest})
	rest += float(own)
	m.in_hand = label
	c.ringing = ""
	_wait_home(c, label)
	c.act(at, {"kind": "call", "label": label, "how": how, "parts": parts}, rest, rest)

## The `/call` mark ([ScriptWalk]).
static func mark_end_call(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var m := c.of("phones") as Marks
	var label := label_of(arg) if not arg.is_empty() else m.in_hand
	if label.is_empty():
		c.warnings.append("/call with no phone in hand")
		return
	if label == m.in_hand:
		m.in_hand = ""
	elif m.held.has(label):
		m.held.erase(label)
	else:
		c.warnings.append("/call: %s is not open" % label)
		return
	var hung := c.act(at, {"kind": "hang_up", "label": label}, HANG_UP_REST,
		HANG_UP)
	(c.actions[hung] as Dictionary)["hold_at"] = c.pending.size() - 1

## The `ring` mark ([ScriptWalk]).
static func mark_ring(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var m := c.of("phones") as Marks
	var label := label_of(arg)
	if not m.phones.has(label):
		c.warnings.append("ring: %s is no phone on the desk" % label)
		m.phones.append(label)
	c.ringing = label
	var cycle := BUZZ_ON + BUZZ_OFF
	c.act(at, {"kind": "ring", "label": label}, cycle * BUZZES, cycle
		* BUZZES_OUT)

## The `text` mark ([ScriptWalk]).
static func mark_text(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var m := c.of("phones") as Marks
	var label := label_of(arg.get_slice("|", 0))
	var words := arg.get_slice("|", 1).strip_edges() if arg.contains("|") else ""
	if not m.phones.has(label):
		c.warnings.append("text: %s is no phone on the desk" % label)
		m.phones.append(label)
	var rest := TEXT_CHIME + READ_LIFT + READ_WORD \
		* float(words.split(" ", false).size()) + READ_BEAT
	# an answer to what was just sent: not before the other end could have typed it back
	if m.replied.has(label):
		var theirs := answer_wait(words)
		c.gap.append([theirs, -1])
		c.pending.append("<!-- action-hold: %s -->" % String.num(theirs, 2))
		m.replied.erase(label)
	_wait_home(c, label)
	c.act(at, {"kind": "text", "label": label, "words": words}, rest, rest
		+ READ_DOWN)
	m.last_text = label

## The `reply` mark ([ScriptWalk]).
static func mark_reply(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, _at: int) -> void:
	var m := c.of("phones") as Marks
	if arg.strip_edges().to_lower() == "tablet" and not m.phones.has(label_of(arg)):
		var tm := c.of("tablet")
		if not (tm as Object).get(&"tablet_up") or (tm as Object).get(&"on_page") < 0:
			c.warnings.append("reply: tablet with no page up on it")
			return
		c.reply_to = "tablet"
		return
	var label := label_of(arg) if not arg.is_empty() else m.last_text
	if label.is_empty():
		c.warnings.append("reply with no text to answer")
		return
	c.reply_to = label


# --- its things on the desk ([method stood]) ------------------------------------------------------------------------------------

var _phones: Array = []         # each phone as the set made it: {label, node, rig, inner, outer, home}
var _glass := {}                # a phone's screen ("inner 0", "outer 0") -> its glass
var _held := {}                 # a phone's label -> whether a hand holds it, as last posed
var _ph_label := PackedStringArray()   # each phone's label, its rig, and its screens' glass (inner, outer: null for none)
var _ph_rig: Array = []
var _ph_glass: Array = []
var _lit: Array = [[], [], [], []]     # a pose's lit screens by their rank ([_Screens]): each [phone, screen, state]
var _used := PackedByteArray()


## The phones the set made (its generator's `phones`), each screen's glass bound as its make's face says ([Glass]).
func stood(on: Dictionary) -> void:
	var made: Dictionary = on.get("generated", {})
	_phones = made.get("phones", [])
	_box = made.get("phone_box", AABB())
	_held_xf = made.get("held_xf", Callable())
	_held_clear = made.get("held_clear", Callable())
	_desk_root = made.get("desk_root")
	_ways = {}
	_glass = {}
	_held = {}
	_ph_label = PackedStringArray()
	_ph_rig = []
	_ph_glass = []
	for i in _phones.size():
		var ph: Dictionary = _phones[i]
		_ph_label.append(String(ph["label"]))
		_ph_rig.append(ph["rig"])
		for which: Variant in ["inner", "outer"]:
			var m: ShaderMaterial = null
			if ph[which] != null:
				m = Glass.material(null, Color(1, 1, 1), Glass.of_face((ph["rig"] as PropRig).face_part(which)))
				(ph[which] as MeshInstance3D).material_override = m
				_glass["%s %d" % [which, i]] = m
			_ph_glass.append(m)
	_used.resize(_ph_glass.size())


## Each phone at [param t]: its lid and what its screens show - its little screen lit by a ring or a text (where it is, the
## work's). The pool of lit faces goes first to the phone in hand, then those on the desk, then one ringing or texting.
func pose(t: float) -> void:
	for r: Variant in _lit:
		(r as Array).clear()
	for i in _ph_label.size():
		var label := _ph_label[i]
		var st := _screens(label, t)
		for j in st.which.size():
			(_lit[st.ranks[j]] as Array).append([i, st.which[j], st.states[j]])
		(_ph_rig[i] as PropRig).pose(t, {"open": st.open})
		_held[label] = st.held
	_used.fill(0)
	var k := 0
	for r: Variant in _lit:
		for l: Variant in r:
			if k >= FACES:
				break
			var gi := int(l[0]) * 2 + int(l[1])
			show_face(k, l[2])
			var m: ShaderMaterial = _ph_glass[gi]
			m.set_shader_parameter("has_face", true)
			m.set_shader_parameter("face", face_texture(k))
			m.set_shader_parameter("power", 1.0)
			_used[gi] = 1
			k += 1
	for gi in _ph_glass.size():
		if _used[gi] == 0:
			var m: ShaderMaterial = _ph_glass[gi]
			m.set_shader_parameter("has_face", false)
			m.set_shader_parameter("power", 0.0)


## The phones as the show audit samples them ([method SetPart.audit_things], [RigSamples]): `phone LABEL` -> its node, its kind
## and whether a hand holds it as last posed (at the ear, read, or on its way).
func audit_things() -> Dictionary:
	var out := {}
	for ph: Variant in _phones:
		var label := String((ph as Dictionary)["label"])
		out["phone " + label] = {"node": (ph as Dictionary)["node"], "kind": "phone", "held": bool(_held.get(label, false))}
	return out


# --- where a phone is held ([method stood]) -------------------------------------------------------------------------------------

var _box := AABB()                    # a phone's box, where it is laid open on the desk by its slot, and how a held one clears
var _held_xf := Callable()
var _held_clear := Callable()
var _desk_root: Node3D = null         # the set its places are in
var _ways := {}                       # each move's least, by the camera it was measured for ([method CarryWays.least_secs])


## A phone at the ear and one held up to be read, in the eye's frame (`ear`, `ear_turn`, `read`, `read_lean`).
func ear_local() -> Transform3D:
	return Transform3D(Basis.from_euler(vec3("ear_turn") * (PI / 180.0)), vec3("ear"))


func read_local() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(setting("read_lean")))), vec3("read"))


## A phone held at [param local] in the eye's frame, the eye at [param cam_xf]: drawn in toward the eye as far as keeps it `gap`
## clear of the set ([method CarryWays.held_before]).
func held_in(cam_xf: Transform3D, local: Transform3D) -> Transform3D:
	if _box.size == Vector3.ZERO or not _held_clear.is_valid():
		return cam_xf * local
	var gap := float(setting("gap"))
	return CarryWays.held_before(cam_xf, local, func(xf: Transform3D) -> bool: return bool(_held_clear.call(_box, xf, gap)),
		float(setting("nearest")))


## Where a phone is in [param place]: "row" its [param home], "ear" ([param ear]), "read" held up before the eye ([param held]) or
## "desk", laid open in its [param slot].
func where(place: String, home: Transform3D, ear: Transform3D, held: Transform3D, slot: int) -> Transform3D:
	match place:
		"read":
			return held
		"ear":
			return ear
		"desk":
			return _held_xf.call(maxi(slot, 0)) if _held_xf.is_valid() else home
	return home


func _rise(place: String) -> float:
	return _box.size.y + Work.CLEAR_GAP if place in ["row", "desk"] else 0.0


## How long phone [param label]'s move from [param from] to [param to] (its desk slot [param slot]) begun at [param t0] takes (s):
## [param secs] as the script times it, or longer where its way is longer than that allows at the show audit's pace. A phone at
## the ear or before the eye is held in the eye's frame, so its way is measured as the camera the plan turns to has it as the
## move begins and as it ends, and where it looked just before (the camera eases from there; the attention's `eye_spot`). As
## timed until the set stands.
func secs_of(label: String, from: String, to: String, slot: int, t0: float, secs: float) -> float:
	var li := -1
	for k in _phones.size():
		if String((_phones[k] as Dictionary)["label"]) == label:
			li = k
	if li < 0:
		return secs
	var least := 0.0
	for when: Variant in [t0 - 0.01, t0, t0 + secs]:
		least = maxf(least, CarryWays.least_secs(_ways, format.asked("eye_spot", [when], {}),
			"phone|%d|%s|%s|%d" % [li, from, to, slot], func(cam: Transform3D) -> Callable:
				var home: Transform3D = (_phones[li] as Dictionary)["home"]
				var ear := held_in(cam, ear_local())
				var read := held_in(cam, read_local())
				var mid := _box.get_center()
				var a := where(from, home, ear, read, slot) * mid
				var b := where(to, home, ear, read, slot) * mid
				# ...as the work carries it: straight up clear of the phones beside it in its row or on the desk before it goes
				# across, lifted no lower than that ([method Work._rise_among])
				var rise := Vector2(_rise(from), _rise(to))
				var lift_by := maxf(lift(from, to), maxf(rise.x, rise.y) + Work.CLEAR_GAP)
				return func(u: float) -> Vector3: return Hands.carried(a, b, Vector3.ZERO, Vector3.ZERO, lift_by, u, 0, rise)))
	return maxf(secs, least)


## The places a phone is carried to, for the work ([member Work.places]): at the ear and up before the eye - places that move with
## the camera, drawn in toward the eye clear of the set ([method held_in]) - and laid open on the desk in each slot.
func work_places() -> Dictionary:
	var inv := func() -> Transform3D:
		return _desk_root.global_transform.affine_inverse() if _desk_root != null and _desk_root.is_inside_tree() \
			else Transform3D.IDENTITY
	var cam := func() -> Transform3D:
		return format.world_camera.global_transform if format.world_camera != null else Transform3D()
	var out := {
		"ear": func(_t: float) -> Transform3D: return inv.call() * held_in(cam.call(), ear_local()),
		"read": func(_t: float) -> Transform3D: return inv.call() * held_in(cam.call(), read_local()),
	}
	for k in _phones.size():
		var slot: int = k
		out["desk %d" % k] = func(_t: float) -> Transform3D: return inv.call() * (_held_xf.call(slot) as Transform3D)
	return out


## The phones' labels, in order along the rows: the note's `desk:` block's `phones`, else every label its marks name, in
## the order they first do.
static func phones_in(body: String) -> PackedStringArray:
	var out := PackedStringArray()
	var block := FrontMatter.read_block(body, "desk")
	var listed: Variant = (block.get("data", {}) as Dictionary).get("phones", null)
	if listed is Array:
		for v: Variant in listed as Array:
			var s := String(v).strip_edges().to_upper()
			if not s.is_empty() and not out.has(s):
				out.append(s)
	if out.is_empty():
		for m in ScriptWalk.rx("<!--\\s*(?:call|ring|text|/\\s*call)\\s*:\\s*([^|>]*?)\\s*(?:\\|[^>]*)?-->").search_all(body):
			var s := m.get_string(1).strip_edges().to_upper()
			if not s.is_empty() and not out.has(s):
				out.append(s)
	return out


## Before the walk ([method ScriptWalk.read]): the phones the note names ([method phones_in]).
static func walk_begin(c: ScriptWalk) -> void:
	(c.of("phones") as Marks).phones = phones_in(c.body)


## The walk done: a phone left open is said so.
static func walked(c: ScriptWalk) -> void:
	var m := c.of("phones") as Marks
	if m.in_hand != "" or not m.held.is_empty():
		c.warnings.append("left open at the end: %s"
			% ", ".join(PackedStringArray(([m.in_hand] if not m.in_hand.is_empty() else []) + m.held)))


## What the read says of the phones: their labels, in order.
static func read_out(c: ScriptWalk) -> Dictionary:
	return {"phones": (c.of("phones") as Marks).phones}


## The acts placed again and the eye's looks laid ([method SpinePart.plan_after]): the phones' moves planned, each as long as the
## eye where it turns lets it be.
func looked() -> void:
	build()


## The phones a hand carries ([WorkPart]): each by its name (`phone LABEL`), its rig and the node it stands in.
func work_things() -> Array:
	var out: Array = []
	for ph: Variant in _phones:
		out.append({"name": "phone " + String((ph as Dictionary)["label"]), "rig": (ph as Dictionary)["rig"],
			"node": (ph as Dictionary)["node"]})
	return out

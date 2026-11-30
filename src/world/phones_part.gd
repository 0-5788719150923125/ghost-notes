extends FormatPart
class_name PhonesPart

## PhonesPart - flip phones over show time (next/formats_as_data.md): each `call` act's parts (`label`, `move`, `at`) - out of its
## row to the ear, dialed (up before the eye, speed-dialed, then to the ear), picked back up off the desk, laid open on it - a
## `hang_up` home, a `ring` buzzing in its row, a `text` brought up out of its row to be read and home again once read and
## answered (`reply`, typed and sent). The format hands it how long a move takes where its way is longer than the script times it
## ([method answer]: `secs`) and where a moment falls on the reading (`on_reading`); it plans the moves ([method build], [method
## moves]), where a phone is ([method phone_at]), what its screens show ([method screens_at]: who is on it and for how long, a
## message thread as it is typed) and when a reply is sent ([method sent_at]).
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's phones), tests/dispatch/dispatch_audit_check.gd.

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
## The most rings the far end sends back before a dialed call is answered.
const RINGBACK_MOST := 4

var _hooks := {}
var _moves: Array = []           # {label, from, to, t0, dur, slot, sp, how}
var _acts: Array = []
var _t0 := PackedFloat32Array()
var _sp := PackedFloat32Array()
var _chars := {}
var _said0 := PackedFloat32Array()
var _said1 := PackedFloat32Array()


## What the format answers for it ([param hooks]): `secs` (label, from, to, slot, t0, secs) -> how long a move takes on this desk,
## `on_reading` (i, x) -> moment x of act i on the reading's clock.
func answer(hooks: Dictionary) -> void:
	_hooks = hooks


## The moves as last planned ([method build]), in order: `{label, from, to, t0, dur, slot, sp, how...}`.
func moves() -> Array:
	return _moves


func _p() -> void:
	var plan := format.act_plan() if format != null else {}
	_acts = plan.get("acts", [])
	_t0 = plan.get("t0", PackedFloat32Array())
	_sp = plan.get("sp", PackedFloat32Array())
	_chars = plan.get("chars", {})
	var w := format.words_followed() if format != null else {}
	var f: ReadingFollower = w.get("follower")
	_said0 = f.said0 if f != null else PackedFloat32Array()
	_said1 = f.said1 if f != null else PackedFloat32Array()


func _word_t0(si: int) -> float:
	return INF if si < 0 or si >= _said0.size() or _said0[si] == ReadingFollower.NO_TIME else _said0[si]


func _word_t1(si: int) -> float:
	return INF if si < 0 or si >= _said1.size() or _said1[si] == ReadingFollower.NO_TIME else _said1[si]


func _secs(label: String, from: String, to: String, slot: int, t0: float, secs: float) -> float:
	return float(_hooks["secs"].call(label, from, to, slot, t0, secs)) if _hooks.has("secs") else secs


func _on_reading(i: int, x: float) -> float:
	return float(_hooks["on_reading"].call(i, x)) if _hooks.has("on_reading") else x


## Where phone [param label] is at [param t]: "row", "ear", "read", "desk", or "moving".
func phone_at(label: String, t: float) -> String:
	var mv := {}
	for m in _moves:
		if String((m as Dictionary)["label"]) == label and float(m["t0"]) <= t:
			mv = m
	if mv.is_empty():
		return "row"
	return String(mv["to"]) if t >= float(mv["t0"]) + float(mv["dur"]) else "moving"


## Phone [param label] at [param t]: `{open (its lid, 0-1), held (a hand has it), screens: [[which, state]]}` - its inner screen
## dialing, on a call (`calling` while it rings out), reading a thread or on hold on the desk; its outer one ringing or showing a
## text, while it is in its row.
func screens_at(label: String, t: float) -> Dictionary:
	_p()
	var place := "row"
	var mv := {}
	for m in _moves:
		if String((m as Dictionary)["label"]) == label and float(m["t0"]) <= t:
			mv = m
	var open := 0.0
	var out: Array = []
	if not mv.is_empty():
		var u := clampf((t - float(mv["t0"])) / maxf(float(mv["dur"]), 0.01), 0.0, 1.0)
		place = String(mv["to"]) if u >= 1.0 else "moving"
		var to_open := 0.0 if String(mv["to"]) == "row" else 1.0
		var from_open := 0.0 if String(mv["from"]) == "row" else 1.0
		var ou := clampf(u * 2.2, 0.0, 1.0) if to_open > from_open else clampf(u * 2.5, 0.0, 1.0)
		open = lerpf(from_open, to_open, Hands.smooth(ou))
		var dialing := String(mv.get("how", "")) == "dial" and t < float(mv.get("until", -INF))
		if dialing and t < float(mv.get("dialed", -INF)) + SEND_AT / _sp_of(mv):
			var pressed := t >= float(mv.get("dialed", INF)) + SPEED_PRESS / _sp_of(mv)
			out.append(["inner", {"mode": "dial", "label": label, "digits": "1" if pressed else ""}])
		elif place == "ear" or (place == "moving" and String(mv["to"]) == "ear") or dialing:
			out.append(["inner", {"mode": "calling" if dialing else "call", "label": label, "secs": call_secs(label, t)}])
		elif place == "read" or (place == "moving" and (String(mv["to"]) == "read" or String(mv["from"]) == "read")):
			out.append(["inner", reading(label, t)])
		elif place == "desk" or (place == "moving" and String(mv["to"]) == "desk"):
			out.append(["inner", {"mode": "hold", "label": label, "secs": call_secs(label, t)}])
	# ringing: rattling in the row, its little screen saying who; a text: its little screen with the words
	for k in _acts.size():
		var a: Dictionary = _acts[k]
		if String(a.get("label", "")) != label or _t0[k] > t or _t0[k] == INF:
			continue
		var kind := String(a["kind"])
		var e := _t0[k] + float(a["len"]) / _sp[k]
		if kind == "ring" and t < e and place == "row":
			out.append(["outer", {"mode": "ring", "label": label}])
		elif kind == "text" and t < _t0[k] + TEXT_CHIME + READ_LIFT and place == "row":
			out.append(["outer", {"mode": "text", "label": label, "words": String(a["words"])}])
	return {"open": open, "held": place in ["ear", "read", "moving"], "screens": out}


## The phones' moves from the calls, hang-ups, rings and texts: `{label, from, to, t0, dur, slot, sp, how}` - from and to "row",
## "ear", "read" or "desk", `sp` the speed of the action it is part of. Each takes as long as the script times it, or longer where
## its way is longer than that allows at the show audit's pace (the format's `secs`); a phone's moves never overlap, one pushed
## on until the one before it is done (a dial's lift and its way to the ear together), and a text is held up as long as it takes
## to read once it is up.
func build() -> void:
	_p()
	_moves = []
	var on_desk: Array = []                  # what lies open on the desk, by slot
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		var t := _t0[i]
		if t == INF:
			continue
		var s := _sp[i]
		match String(a["kind"]):
			"call":
				for p in a["parts"]:
					var part: Dictionary = p
					var label := String(part["label"])
					var at := t + float(part["at"]) / s
					match String(part["move"]):
						"lay_down":
							var slot := on_desk.find("")
							if slot < 0:
								slot = on_desk.size()
								on_desk.append(label)
							else:
								on_desk[slot] = label
							_moves.append({"label": label, "from": "ear", "to": "desk", "t0": at, "slot": slot, "sp": s,
								"dur": _secs(label, "ear", "desk", slot, at, PhonesPart.LAY_DOWN / s)})
						"pick_up":
							var slot := on_desk.find(label)
							if slot >= 0:
								on_desk[slot] = ""
							_moves.append({"label": label, "from": "desk", "to": "ear", "t0": at, "slot": slot, "sp": s,
								"dur": _secs(label, "desk", "ear", slot, at, PhonesPart.PICK_UP / s)})
						"dial":
							var until := t + float(a["rest"]) / s
							var up := _secs(label, "row", "read", -1, at, PhonesPart.LIFT / s)
							var ear_at := at + up + (PhonesPart.DIAL - PhonesPart.TO_EAR) / s
							var to_ear := {"label": label, "from": "read", "to": "ear", "t0": ear_at, "how": "dial",
								"until": until, "slot": -1,
								"sp": s, "began": _on_reading(i, t),
									"dur": _secs(label, "read", "ear", -1, ear_at, PhonesPart.TO_EAR / s)}
							_moves.append({"label": label, "from": "row", "to": "read", "t0": at, "dur": up, "how": "dial",
								"dialed": at + up,
								"until": until, "slot": -1, "sp": s, "began": _on_reading(i, t),
									"answered": _word_t0(int(a["after"])), "then": to_ear})
							_moves.append(to_ear)
							continue
						_:
							_moves.append({"label": label, "from": "row", "to": "ear", "t0": at,
								"how": String(part["move"]),
								"until": t + float(a["rest"]) / s, "slot": -1, "sp": s, "began": _on_reading(i, t),
								"dur": _secs(label, "row", "ear", -1, at, PhonesPart.LIFT / s)})
			"hang_up":
				var label := String(a["label"])
				var slot := on_desk.find(label)
				var from := "ear"
				if slot >= 0:
					on_desk[slot] = ""
					from = "desk"
				_moves.append({"label": label, "from": from, "to": "row", "t0": t, "slot": slot, "sp": s,
					"dur": _secs(label, from, "row", slot, t, PhonesPart.HANG_UP / s)})
	# The texts, once the calls are laid out: each phone up out of its row to be read (when the calls leave it there), and
	# home again once read and answered - unless it texts again in a moment, when it stays up
	var up := {}                             # a phone held up -> the move that brought it, its `down` when it goes home
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		if String(a["kind"]) != "text" or _t0[i] == INF:
			continue
		var label := String(a["label"])
		var arrives := _t0[i] + PhonesPart.TEXT_CHIME / _sp[i]
		if up.has(label):
			var open_mv: Dictionary = up[label]
			if arrives < float(open_mv["down"]) + PhonesPart.TEXT_AGAIN:
				open_mv["down"] = maxf(float(open_mv["down"]), read_until(i))
				continue
			_put_down(open_mv)
			up.erase(label)
		if _call_place(label, arrives) != "row":
			continue
		var lift := _secs(label, "row", "read", -1, arrives, PhonesPart.READ_LIFT / _sp[i])
		# read once it is up, for as long as the script gives it after the lift
		var reading := (float(a["rest"]) - PhonesPart.TEXT_CHIME - PhonesPart.READ_LIFT) / _sp[i]
		var mv := {"label": label, "from": "row", "to": "read", "t0": arrives, "dur": lift, "slot": -1, "sp": _sp[i],
			"since": arrives,
			"down": maxf(read_until(i), arrives + lift + reading)}
		_moves.append(mv)
		up[label] = mv
	for label in up:
		_put_down(up[label])
	_moves.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t0"]) < float(y["t0"]))
	# one phone's moves one after another: a move begun before the one before it is done waits for it
	var free := {}
	for m in _moves:
		var mv: Dictionary = m
		var late := float(free.get(String(mv["label"]), -INF)) - float(mv["t0"])
		if late > 0.0:
			mv["t0"] = float(mv["t0"]) + late
			if mv.has("dialed"):
				mv["dialed"] = float(mv["dialed"]) + late
				(mv["then"] as Dictionary)["t0"] = float((mv["then"] as Dictionary)["t0"]) + late
		free[String(mv["label"])] = float(mv["t0"]) + float(mv["dur"])
	_moves.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t0"]) < float(y["t0"]))


## A phone held up to be read [param mv] goes home at its `down` (not while what it waits for is unheard).
func _put_down(mv: Dictionary) -> void:
	if float(mv["down"]) < INF:
		var at := float(mv["down"])
		var label := String(mv["label"])
		_moves.append({"label": label, "from": "read", "to": "row", "t0": at, "slot": -1, "sp": 1.0,
			"dur": _secs(label, "read", "row", -1, at, PhonesPart.READ_DOWN)})


## Where the calls have phone [param label] at [param t]: "row", "ear", "desk" (or on its way).
func _call_place(label: String, t: float) -> String:
	var at := "row"
	for m in _moves:
		var d: Dictionary = m
		if String(d["label"]) == label and float(d["t0"]) <= t:
			at = String(d["to"])
	return at


## When a text is done with: read - and, where the room answers it, the answer typed and sent ([constant
## PhonesPart.REPLY_SEND] after its last key); INF while the answer is not heard yet.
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
	var said := _word_t1(int((_acts[k] as Dictionary)["to"]) - 1)
	if times.is_empty() or times[times.size() - 1] == INF or said == INF:
		return INF
	return maxf(times[times.size() - 1], said) + PhonesPart.REPLY_SEND / _sp[k]


## The next text from [param label] after action [param i], -1 for none.
func _next_text(label: String, i: int) -> int:
	for k in range(i + 1, _acts.size()):
		var b: Dictionary = _acts[k]
		if String(b["kind"]) == "text" and String(b["label"]) == label:
			return k
	return -1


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
		var a: Dictionary = _acts[i]
		if String(a["kind"]) != "fade" or int(a.get("clock", -1)) < 0 or _t0[i] == INF:
			continue
		var mins := float(int(a["clock"]))
		while prev >= 0.0 and mins < prev:
			mins += 24.0 * 60.0
		prev = mins
		var turn := _on_reading(i, _t0[i] + float(a["secs"]) / _sp[i])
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
	for m in _moves:
		var mv: Dictionary = m
		var at := float(mv["t0"])
		if String(mv["label"]) != label or at > t or at < latest:
			continue
		if String(mv["from"]) == "row" and String(mv["to"]) in ["ear", "read"]:
			began = float(mv.get("began", at))
			latest = at
		elif String(mv["to"]) == "row":
			began = t
			latest = at
	return began


## The speed a move [param mv] was made at (its action's), for the moments inside it.
func _sp_of(mv: Dictionary) -> float:
	return float(mv.get("sp", 1.0))


## What a phone held up to be read shows at [param t]: `{mode: read, label, thread: [[in | out, words, sent]]}` - the texts from
## it since a text last called it up, and the room's answers under each, as far as they are typed and whether sent: the latest
## few, as a phone's screen keeps them.
func reading(label: String, t: float) -> Dictionary:
	_p()
	var since := -INF
	for m in _moves:
		var d: Dictionary = m
		if String(d["label"]) == label and String(d["to"]) == "read" and float(d["t0"]) <= t + 0.001:
			since = float(d.get("since", d["t0"]))
	var thread: Array = []
	for k in _acts.size():
		var a: Dictionary = _acts[k]
		if String(a.get("label", "")) != label or _t0[k] == INF or _t0[k] > t:
			continue
		match String(a["kind"]):
			"text":
				if _t0[k] + PhonesPart.TEXT_CHIME >= since - 0.01:
					thread.append(["in", String(a["words"]), true])
			"reply":
				if not thread.is_empty():
					var times: PackedFloat32Array = _chars.get(k, PackedFloat32Array())
					var n := 0
					while n < times.size() and times[n] <= t:
						n += 1
					thread.append(["out", String(a["text"]).substr(0, n), t >= sent_at(k) - 0.15])
	if thread.size() > 4:
		thread = thread.slice(thread.size() - 4)
	return {"mode": "read", "label": label, "thread": thread}


## What the phones are heard doing, as sounds of the format's plan: each move's flip, lay, click and snap at its phone's home in
## its row ([param home_of]: label -> where), a dial's key and Send and the far end ringing until it answers; a ring buzzing in
## its row until a hand takes it up, a text's chime and buzz; a reply's keys and its sending in the hand ([param near]).
func sounds(home_of: Callable, near: Vector3) -> Array:
	_p()
	var out: Array = []
	for mv in _moves:
		var m: Dictionary = mv
		var at: Vector3 = home_of.call(String(m["label"]))
		var t := float(m["t0"])
		var dur := float(m["dur"])
		match [String(m["from"]), String(m["to"])]:
			["row", "ear"]:
				out.append({"t": t + dur * 0.25, "what": "flip", "at": at})
			["row", "read"]:
				out.append({"t": t + dur * 0.25, "what": "flip", "at": at})
				if String(m.get("how", "")) == "dial":
					var k := _sp_of(m)
					var dialed := float(m["dialed"])
					out.append({"t": dialed + SPEED_PRESS / k, "what": "dtmf", "digit": 1, "secs": SPEED_HOLD / k, "at": at})
					out.append({"t": dialed + SEND_AT / k, "what": "pad", "at": at})
					var ring_from := dialed + DIAL / k
					# the far end rings until it answers: its rings, cut off the moment its first word is said
					var rung := ring_from + RING_CYCLE * float(RINGBACK_MOST - 1) + RING_ON
					out.append({"t": ring_from, "t1": minf(rung, float(m.get("answered", INF))), "kind": "ringback"})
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
				var stop := t + float(a["len"]) / _sp[i]
				for mv in _moves:
					if String((mv as Dictionary)["label"]) == label and float(mv["t0"]) >= t and float(mv["t0"]) < stop:
						stop = float(mv["t0"])
				out.append({"t": t, "t1": stop, "kind": "buzz", "pattern": "ring", "at": home_of.call(label)})
			"text":
				var home: Vector3 = home_of.call(String(a["label"]))
				out.append({"t": t, "what": "chime", "at": home})
				out.append({"t": t, "t1": t + TEXT_BUZZ, "kind": "buzz", "pattern": "text", "at": home})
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

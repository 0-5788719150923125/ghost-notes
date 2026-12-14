extends RefCounted
class_name HeadPlan

## HeadPlan - a speaker's head performed over show time: where the mouth is round a microphone, how the head is
## turned, tipped and leaned, where the eyes are and which way they look. One plan moves a camera that is the head (the Studio's)
## and places the voice ([method lane_at]: its pan, its nearness and how muffled it is, turned away), so what is seen and what is
## heard agree.
##
## IT IS A PERFORMANCE OF PHRASES ([HeadBank]: a show's own, designed by an agent): each phrase a short choreography written in
## ranges ([method sanitize_phrase], [constant PHRASE_FIELDS]) and drawn afresh every time it is performed - its places, its turn,
## tip and lean, how long each move takes, how many times it runs through. A phrase the script calls (`<!-- head: NAME -->`,
## [HeadMarks]) begins at its word; between calls the performer picks one from the bank by its weight, a short settle between, so
## the head is never parked. A move's arrival lands on a stressed word or a sentence's end where the phrase says (head motion
## follows speech), and the head keeps near home through the opening and the close ([method calm]). Home is the chair: where the
## microphone is moved, the head still rests there, so the voice is heard from where it really is ([method feel_of] `home`). The
## close is calmed only once the last word is known, so a plan made as the words arrive performs what the plan of all of them
## does.
##
## How a head moves, kept: a move is minimum-jerk ROUND THE MICROPHONE, never across it ([method _round]: its angle round the
## capsule's upright, its distance out and its height each eased, bowed out a little, so a head going from one side to the other
## goes round the chair's side facing the microphone all the way), never faster than the Pace allows - the way it goes and how far
## its face turns ([constant MOVE_SPEED], [constant TURN_SPEED]); the turn leads it and the lean lags it, each on its own clock,
## with a swing of its own on the way; a held head drifts and breathes ([method Gesture.idle]), its eyes wavering with it even
## while they are held on the lens or the screen. WHILE THE HANDS WORK SOMETHING ONLY A NEAR HEAD REACHES, the head stays that
## near ([method reach_at], the feel's `near`, eased in before and out after); WHILE THEY HOLD A THING UP TO SHOW IT, the head
## stays on the chair's side and sat back enough to see it whole ([method _shown_place]). THE EYES NEVER LOOK BEHIND: never
## further round than [constant LOOK_ROUND] from facing the camera's side, where what waits out of shot beside the chair would be
## seen ([method _ahead]). A look the script marks takes the eyes to a thing or a way, or sweeps them across one ([method
## _marked_look], the feel's `looks`, [HeadMarks]). Space is the microphone's listener frame, in meters: the capsule at the
## origin, x toward the viewer's right, y up, +z toward the chair; the mouth stays where a seated head can be ([method bounded]).
## A pure function of its calls, words, bank and number: no tree, no clock. A READING STARTED PART WAY (a scrub) is performed on
## the whole reading's clock ([method make]'s `since`): what is posed at its first word is the performance under way there, never
## an opening. Gate: tests/motion/head_plan_check.gd.
##
## HOW GENTLY IT IS PERFORMED is the head camera's on the Camera card ([method feel_of], [constant FEEL]): how far each move goes
## round the microphone, how far the head turns, tips and leans, and how often it moves (each phrase played longer) - shaping the
## eye and the voice alike, as one performance.

## What a phrase is written as, field by field - each range a [lo, hi] drawn afresh each time (a number is both), as its designer
## is told ([method fields_told]).
const PHRASE_FIELDS := {
	"name": "a few plain words for what the head does",
	"line": "a sentence saying what it does, and what it does to the voice",
	"moves": "the places it goes in order, each {side, distance, rise, turn, tilt, roll, look, take, hold, land}",
	"side": "degrees round the microphone of a move's place: 0 the chair's side, -90 its left (the left ear), 90 its right; never past -135 or 135 (the camera's side)",
	"distance": "meters from the capsule to the mouth: 0.13 the closest (on the fur), 0.25 leaning in, 0.58 sat back, 0.8 far back",
	"rise": "meters the mouth is over the capsule (up to 0.3)",
	"turn": "degrees the head is turned from facing the microphone, positive to its own right: turned away, the voice muffles",
	"tilt": "degrees the head is tipped, positive up",
	"roll": "degrees the head leans ear toward shoulder, positive to its right",
	"look": "what the eyes look at instead: \"screen\" (the flip screen) or \"lens\"; left out, where the head faces",
	"take": "how long the move takes, against the phrase's other moves (the phrase is stretched to its length)",
	"hold": "the share of the move spent still at its end",
	"land": "where its arrival falls: \"stress\" (a stressed word), \"end\" (a sentence's end) or \"free\"",
	"repeat": "how many times its moves run through",
	"length": "seconds it lasts when performed on its own",
	"weight": "how often it is picked when the script calls nothing (1 the usual)",
	"calm": "true for a phrase that keeps near home, the one the opening and the close favor",
}
## How gently it is performed, each 1 as the show's own ([method feel_of]): `reach` (how far a move goes from home), `turns` (how
## far the head turns, tips and leans), `pace` (how often it moves: each phrase lasts 1 / pace as long) and `sway` (how much a
## held head drifts, breathes and wavers between moves: 0 still). A feel may also carry `home` (where it rests, [method feel_of]),
## `reach` rows' source `hands` ([method feel_of]), `near` (`[[t0, t1, most], ...]`: from t0 to t1 s the mouth within `most` m of
## the capsule, [method reach_at]), `shows` (`[[t0, t1, name], ...]`: from t0 to t1 s the hands hold up the thing whose place is
## `targets[name]` to show it, and the eyes go to it, [method _shown_look]) and `looks` (`[[t0, t1, from, to], ...]`: from t0 to
## t1 s the eyes on listener-frame point `from`, going over to `to`, [method _marked_look]).
const FEEL := {"reach": 1.0, "turns": 1.0, "pace": 1.0, "sway": 1.0}

## The nearest the mouth comes to the capsule (m); the highest over it a seated head reaches; the furthest out past it toward the
## camera; how far to either side (m); the least it keeps out from the capsule's upright (m: never right over it) and the steepest
## it looks down at it from (degrees over level).
const NEAREST := 0.13
const HIGHEST := 0.3
const PAST := 0.04
const SIDEWAYS := 0.42
const AROUND_LEAST := 0.1
const STEEPEST := 55.0
## Where the head rests: the mouth sat back on the chair's side, facing the microphone.
const HOME := Vector3(0.0, 0.088, 0.57)
## The eyes from the mouth (m, the head's own frame: y up, -z the way it faces).
const EYES := Vector3(0.0, 0.075, 0.02)
## How fast the head goes at Pace 1, at most: the mouth round the microphone (m/s) and the head turned or tipped (degrees/s) - a
## slower Pace slower still.
const MOVE_SPEED := 0.3
const TURN_SPEED := 90.0
## Which way the head moves, as the take's voice is placed by it (in the take's signature: a change places the voice again).
const MOTION := "round the microphone, within reach"
## A head kept near while the hands work ([method reach_at]): how long it eases in before a span and out after (s), how far out
## nothing holds it (m: past every head), and how soft the hold is as the mouth nears its most (m: it slows into it, never stops
## dead) - never softer than leaves a head resting at home where it is, while home is within reach ([method within]): least that.
const REACH_EASE := 1.6
const REACH_OPEN := 1.0
## How long the eyes take to come to a thing the hands bring up to show, and to leave it once it is taken back (s).
const LOOK_EASE := 1.2
## The furthest round from facing the camera's side the eyes ever look (degrees, either way): past it they see behind the chair.
const LOOK_ROUND := 90.0
## A look the script marks, as a calm head takes it ([method _marked_look]): how fast the eyes turn to it and back (degrees a
## second; a longer turn takes longer, never less than [constant LOOK_EASE] and never more than LOOK_EASE_MOST seconds), how fast
## a sweep across a thing goes at most (degrees a second: a wider one goes part of the way), and the neck's comfort - no further
## round than LOOK_NECK from facing the camera's side, no higher than LOOK_UP over level and no lower than LOOK_DOWN under it.
const LOOK_SPEED := 30.0
const LOOK_EASE_MOST := 4.0
const SWEEP_SPEED := 8.0
const LOOK_NECK := 45.0
const LOOK_UP := 15.0
const LOOK_DOWN := -40.0
## While a thing is held up to show it ([method _shown_place]): the furthest round the microphone from the chair's side the mouth
## goes (degrees), and the least it sits back from the capsule (m).
const SHOW_SIDE := 30.0
const SHOW_BACK := 0.5
const REACH_KNEE := 0.08
const REACH_KNEE_LEAST := 0.005
## How long the opening and the close keep the head near home (s, from the first word and to the last), and how near.
const OPENING := 30.0
const CLOSING := 35.0
const CALM_PULL := 0.9
## A settle between two phrases the script did not call (s, least and most).
const SETTLE := Vector2(0.4, 1.6)
## How far a move's arrival may slide to land on a word (a share of the move).
const LAND_REACH := 0.6
## How muffled the voice is with the mouth turned away: none within this many degrees of facing the microphone, all of it here.
const MUFFLE_FROM := 20.0
const MUFFLE_FULL := 160.0
## The most keyposes a plan holds (a show hours long is still bounded).
const MOST_KEYS := 6000


## A phrase as written, made safe: its moves bounded, its ranges [lo, hi], its name and line kept; {} where it has no move.
static func sanitize_phrase(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {}
	var src: Dictionary = d
	var moves: Array = []
	for m: Variant in (src.get("moves", []) if src.get("moves") is Array else []):
		if not (m is Dictionary):
			continue
		var mm: Dictionary = m
		moves.append({"side": _range(mm.get("side"), 0.0, -135.0, 135.0),
			"distance": _range(mm.get("distance"), 0.3, NEAREST, 0.85),
			"rise": _range(mm.get("rise"), 0.04, -0.1, HIGHEST), "turn": _range(mm.get("turn"), 0.0, -110.0, 110.0),
			"tilt": _range(mm.get("tilt"), 0.0, -40.0, 40.0), "roll": _range(mm.get("roll"), 0.0, -30.0, 30.0),
			"look": String(mm.get("look", "")) if String(mm.get("look", "")) in ["screen", "lens"] else "",
			"take": _range(mm.get("take"), 1.0, 0.1, 10.0), "hold": _range(mm.get("hold"), 0.2, 0.0, 0.9),
			"land": String(mm.get("land", "free")) if String(mm.get("land", "free")) in ["stress", "end", "free"] else "free"})
		if moves.size() >= 12:
			break
	if moves.is_empty():
		return {}
	return {"name": String(src.get("name", "")).strip_edges().to_lower().left(40),
		"line": String(src.get("line", "")).strip_edges().left(300),
		"moves": moves, "repeat": _range(src.get("repeat"), 1.0, 1.0, 6.0), "length": _range(src.get("length"), 4.0, 0.8, 30.0),
		"weight": clampf(float(src.get("weight", 1.0)) if (src.get("weight") is float or src.get("weight") is int) else 1.0, 0.0,
			10.0),
		"calm": src.get("calm") == true}


## [param v] as a range [lo, hi] within [param lo]..[param hi] ([param fallback] where it says none).
static func _range(v: Variant, fallback: float, lo: float, hi: float) -> Array:
	var a := fallback
	var b := fallback
	if v is float or v is int:
		a = float(v)
		b = float(v)
	elif v is Array and (v as Array).size() == 2 and ((v as Array)[0] is float or (v as Array)[0] is int) \
		and ((v as Array)[1] is float or (v as Array)[1] is int):
		a = float((v as Array)[0])
		b = float((v as Array)[1])
	return [clampf(minf(a, b), lo, hi), clampf(maxf(a, b), lo, hi)]


## A range [param r] drawn with [param rng].
static func _draw(r: Array, rng: RandomNumberGenerator) -> float:
	return rng.randf_range(float(r[0]), float(r[1]))


## What a phrase's designer is told of its fields, a line each.
static func fields_told() -> String:
	var out := PackedStringArray()
	for k: Variant in PHRASE_FIELDS:
		out.append("- %s: %s" % [k, PHRASE_FIELDS[k]])
	return "\n".join(out)


## The head performed: the phrases [param calls] (each `{at, name}`: the time of the word it was called at) from [param bank]
## (sanitized phrases), the rest of the time phrases the performer picks, on [param words] (a take's: `{t0, t1, emph, sentence}`)
## with [param seed]; [param targets] where `look` looks (`screen`, `lens`: listener-frame points); [param until] where it stops
## (s; past the close where it is less than 0). A plan: `{keys, targets, first, last, seed, since}`, each key `{t, mouth, turn,
## tilt, roll, look, swing}` - the pose it reaches at `t`. [param since]: how far into the whole reading these words begin (s, a
## reading started part way: [method ReadingStream.start_time]) - the plan is made on the whole reading's clock, so its opening
## is long past, and posed on the words' own ([method posed] adds it back).
static func make(calls: Array, words: Array, bank: Array, seed: int, targets := {}, until := -1.0, feel := {},
	whole := true, since := 0.0) -> Dictionary:
	since = maxf(since, 0.0)
	var how := FEEL.merged(feel, true)
	if since > 0.0:
		calls = calls.map(func(c: Variant) -> Variant:
			if not (c is Dictionary):
				return c
			var d := (c as Dictionary).duplicate()
			d["at"] = float(d.get("at", 0.0)) + since
			return d)
		how = _later(how, since)
		if until >= 0.0:
			until += since
	var home: Vector3 = how["home"] if how.get("home") is Vector3 else HOME
	var by_name := {}
	for p: Variant in bank:
		if p is Dictionary and not String((p as Dictionary).get("name", "")).is_empty():
			by_name[String(p["name"])] = p
	# (a reading started part way: its first word is not the whole reading's, whose opening is at its top)
	var first := 0.0 if since > 0.0 else float((words[0] as Dictionary)["t0"]) if not words.is_empty() else 0.0
	var last := float((words[words.size() - 1] as Dictionary)["t1"]) + since if not words.is_empty() else 0.0
	var stresses := PackedFloat32Array()
	var ends := PackedFloat32Array()
	for i in words.size():
		var w: Dictionary = words[i]
		if int(w.get("emph", 0)) > 0:
			stresses.append(float(w["t0"]) + since)
		var next_sentence := i + 1 >= words.size() or int((words[i + 1] as Dictionary).get("sentence", 0)) \
			!= int(w.get("sentence", 0))
		if next_sentence or String(w.get("text", "")).strip_edges().right(1) in [".", "?", "!"]:
			ends.append(float(w["t1"]) + since)
	var sorted := calls.filter(func(c: Variant) -> bool: return c is Dictionary and by_name.has(String((c as Dictionary).get("name", ""))))
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	# (the close is calmed only once the last word is known: words still arriving would calm wherever the reading has reached)
	var plan := {"keys": [], "targets": targets, "first": first, "last": last if whole else INF, "seed": seed, "feel": how,
		"home": home, "since": since}
	var keys: Array = plan["keys"]
	keys.append(_key(0.0, home, 0.0, 0.0, 0.0, "", 0.0))
	var end_t := until if until >= 0.0 \
		else maxf(last, float((sorted[sorted.size() - 1] as Dictionary)["at"]) if not sorted.is_empty() else 0.0) + CLOSING
	var t := 0.0
	var ci := 0
	var slot := 0
	var seen := {}
	while t < end_t and keys.size() < MOST_KEYS:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed, "slot", slot])
		var phrase := {}
		var start := t
		var called := false
		if ci < sorted.size() and float((sorted[ci] as Dictionary)["at"]) <= t + SETTLE.x:
			phrase = by_name[String((sorted[ci] as Dictionary)["name"])]
			start = maxf(t, float((sorted[ci] as Dictionary)["at"]))
			called = true
			ci += 1
		elif not bank.is_empty():
			start = t + rng.randf_range(SETTLE.x, SETTLE.y)
			phrase = _pick(bank, calm(plan, start), rng)
		if phrase.is_empty():
			# nothing to perform: rest at home until the next call, or the end
			var rest_to := float((sorted[ci] as Dictionary)["at"]) if ci < sorted.size() else end_t
			keys.append(_key(rest_to, within(_home_of(plan, rng), reach_at(plan, rest_to), _rest_of(plan)), 0.0, 0.0, 0.0, "",
				0.0))
			t = rest_to
			slot += 1
			continue
		var length := _draw(phrase["length"], rng) / clampf(float(how["pace"]), 0.05, 4.0)
		# a called phrase runs to the next call at most; one the performer picked gives way to a call that comes
		var stop := float((sorted[ci] as Dictionary)["at"]) if ci < sorted.size() else INF
		var dur := minf(length, stop - start) if stop > start + 0.5 else length
		# a phrase the script called is stretched to the end of its sentence, where that is near
		if called:
			var e := _after(ends, start + length)
			if e < start + length * 1.5 and e < stop:
				dur = e - start
		if dur < 0.5:
			t = maxf(start, t + 0.1)
			slot += 1
			continue
		var key := String(phrase["name"])
		seen[key] = int(seen.get(key, 0)) + 1
		var own := RandomNumberGenerator.new()
		own.seed = hash([seed, key, int(seen[key]), called])
		_perform(plan, phrase, start, dur, own, stresses, ends, length)
		# (a move slowed past the phrase's end is waited out)
		t = maxf(start + dur, float((keys[keys.size() - 1] as Dictionary)["t"]))
		slot += 1
	return plan


## [param feel]'s spans (`near`, `shows`, `looks`: each `[t0, t1, ...]`) [param by] seconds later: a reading started part way
## timed on the whole reading's clock ([method make]).
static func _later(feel: Dictionary, by: float) -> Dictionary:
	var out := feel.duplicate()
	for k: String in ["near", "shows", "looks"]:
		if not (feel.get(k) is Array):
			continue
		out[k] = (feel[k] as Array).map(func(sp: Variant) -> Variant:
			var a := (sp as Array).duplicate()
			a[0] = float(a[0]) + by
			a[1] = float(a[1]) + by
			return a)
	return out


## How gently the head is performed, from a show's camera list [param cameras] (its studio head camera's Reach, Turns and Pace,
## [Cameras] `creator`): [constant FEEL]'s fields - and, where the microphone is moved from where the studio stands it ([param
## mic]: its place, `x`, `y`, `z` cm), `home`: the chair where the head rests, as seen from the capsule where it is now; and,
## where the show's hands work things only a near head reaches ([param hands]: their rows, each thing's `reach` in m, [method
## HeadMarks.reach_rows]), `hands`: what the head is kept near by as the script's acts go on ([method HeadMarks.plan]).
static func feel_of(cameras: Array, mic := {}, hands := {}) -> Dictionary:
	var e := Cameras.entry_of(Cameras.sanitize(cameras, true, "studio"), "creator")
	var out := {"reach": Cameras.value(e, "reach"), "turns": Cameras.value(e, "turns"), "pace": Cameras.value(e, "pace"),
		"sway": Cameras.value(e, "sway")}
	var by := Vector3(float(mic.get("x", 0.0)), float(mic.get("y", 0.0)), float(mic.get("z", 0.0))) * 0.01
	if not by.is_zero_approx():
		out["home"] = HOME - by
	if not hands.is_empty():
		out["hands"] = hands
	return out


## A key: the pose reached at [param t].
static func _key(t: float, mouth: Vector3, turn: float, tilt: float, roll: float, look: String, swing: float) -> Dictionary:
	return {"t": t, "mouth": mouth, "turn": turn, "tilt": tilt, "roll": roll, "look": look, "swing": swing}


## Home, a little off where it was last time.
static func _home_of(plan: Dictionary, rng: RandomNumberGenerator) -> Vector3:
	var sway := clampf(float((plan.get("feel", FEEL) as Dictionary).get("sway", 1.0)), 0.0, 3.0)
	return bounded((plan.get("home", HOME) as Vector3)
		+ Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.015, 0.015), rng.randf_range(-0.04, 0.04)) * sway)


## A phrase picked from [param bank] by its weight, the calm ones favored as [param calm_k] (0..1) is high.
static func _pick(bank: Array, calm_k: float, rng: RandomNumberGenerator) -> Dictionary:
	var total := 0.0
	var ws := PackedFloat32Array()
	for p: Variant in bank:
		var w := float((p as Dictionary)["weight"]) \
			* (lerpf(0.6, 4.0, calm_k) if bool((p as Dictionary)["calm"]) else lerpf(1.0, 0.25, calm_k))
		ws.append(w)
		total += w
	if total <= 0.0:
		return {}
	var x := rng.randf() * total
	for i in ws.size():
		x -= ws[i]
		if x <= 0.0:
			return bank[i]
	return bank[bank.size() - 1]


## [param phrase] performed from [param start] for [param dur] seconds with [param rng]: its keys appended to [param plan]. Its
## moves keep the timing of its own [param length] (stretched where [param dur] is longer); cut short, it does only the moves that
## fit.
static func _perform(plan: Dictionary, phrase: Dictionary, start: float, dur: float, rng: RandomNumberGenerator,
	stresses: PackedFloat32Array,
		ends: PackedFloat32Array, length := -1.0) -> void:
	var keys: Array = plan["keys"]
	var moves: Array = []
	for _r in roundi(_draw(phrase["repeat"], rng)):
		moves.append_array(phrase["moves"])
	var takes := PackedFloat32Array()
	var total := 0.0
	for m: Variant in moves:
		var tk := _draw((m as Dictionary)["take"], rng)
		takes.append(tk)
		total += tk
	# its moves at its own length (stretched to a sentence's end where it was called to one); cut short, it does the moves that
	# fit
	var span := maxf(dur, length) if length > 0.0 else dur
	var at := start
	for i in moves.size():
		if at >= start + dur - 0.3:
			break
		var m: Dictionary = moves[i]
		var mdur := minf(span * takes[i] / maxf(total, 1e-4), start + dur - at)
		var hold := _draw(m["hold"], rng)
		var arrive := at + mdur
		var reach := at + mdur * (1.0 - hold)
		# where it comes to rest, on a word where the phrase says (never past the phrase's end, never too soon after it set off)
		var land := String(m["land"])
		if land != "free":
			reach = clampf(_nearest(stresses if land == "stress" else ends, reach, mdur * LAND_REACH), at + mdur * 0.4, start
				+ dur)
			arrive = maxf(arrive, reach)
		var calm_k := calm(plan, reach)
		# how much of each move is kept: less near the opening and the close, and as the camera's Reach and Turns say
		var feel: Dictionary = plan.get("feel", FEEL)
		var keep := (1.0 - CALM_PULL * calm_k) * clampf(float(feel["reach"]), 0.0, 2.0)
		var spin := (1.0 - CALM_PULL * calm_k) * clampf(float(feel["turns"]), 0.0, 2.0)
		# the place the move is written to round the microphone, then only as much of the way there from home as is kept
		var side := deg_to_rad(_draw(m["side"], rng))
		var dist := _draw(m["distance"], rng)
		var rise := clampf(_draw(m["rise"], rng), -0.1, minf(dist, HIGHEST))
		var flat := sqrt(maxf(dist * dist - rise * rise, 0.0))
		var home: Vector3 = plan.get("home", HOME)
		var mouth := within(bounded(home + (Vector3(sin(side) * flat, rise, cos(side) * flat) - home) * keep),
			reach_at(plan, reach), _rest_of(plan))
		var swing := rng.randf_range(-12.0, 12.0) * spin
		var turn := _draw(m["turn"], rng) * spin
		var tilt := _draw(m["tilt"], rng) * spin
		var roll := _draw(m["roll"], rng) * spin
		# never there sooner than a head goes that far at this pace: the way round the microphone and the turn each take their
		# time
		var prev: Dictionary = keys[keys.size() - 1]
		var pace := clampf(float(feel["pace"]), 0.05, 4.0)
		var least := maxf(way_round(prev["mouth"], mouth) / (MOVE_SPEED * pace),
			maxf(maxf(absf(turn - float(prev["turn"])), absf(tilt - float(prev["tilt"]))), face_turn(prev["mouth"], mouth))
				/ (TURN_SPEED * pace))
		reach = maxf(reach, float(prev["t"]) + least)
		arrive = maxf(arrive, reach)
		keys.append(_key(reach, mouth, turn, tilt, roll, String(m["look"]), swing))
		if arrive - reach > 0.05:
			var held: Dictionary = (keys[keys.size() - 1] as Dictionary).duplicate()
			held["t"] = arrive
			held["swing"] = 0.0
			keys.append(held)
		at = arrive


## The first time in [param times] at or after [param t], INF for none.
static func _after(times: PackedFloat32Array, t: float) -> float:
	for x in times:
		if x >= t:
			return x
	return INF


## The time in [param times] nearest [param t] within [param reach] of it, else [param t].
static func _nearest(times: PackedFloat32Array, t: float, reach: float) -> float:
	var best := t
	var gap := reach
	for x in times:
		if absf(x - t) < gap:
			gap = absf(x - t)
			best = x
	return best


## How much the head keeps near home at time [param t] of [param plan]: 1 through the opening and the close, 0 between ([constant
## OPENING], [constant CLOSING]).
static func calm(plan: Dictionary, t: float) -> float:
	var first := float(plan.get("first", 0.0))
	var last := float(plan.get("last", 0.0))
	if last <= first:
		return 0.0
	var opening := 1.0 - smoothstep(first, first + OPENING, t)
	var closing := 0.0 if is_inf(last) else smoothstep(maxf(last - CLOSING, first), last, t)
	return clampf(maxf(opening, closing), 0.0, 1.0)


## [param p] kept where a seated head can be: never nearer the capsule than [constant NEAREST], higher over it than [constant
## HIGHEST], further out past it than [constant PAST] or further to a side than [constant SIDEWAYS] - and never right over it: at
## least [constant AROUND_LEAST] out from its upright (round on the side it is on, the chair's where it is on none), looking down
## at it no steeper than [constant STEEPEST].
static func bounded(p: Vector3) -> Vector3:
	var q := Vector3(clampf(p.x, -SIDEWAYS, SIDEWAYS), minf(p.y, HIGHEST), maxf(p.z, -PAST))
	var flat := Vector2(q.x, q.z)
	if flat.length() < AROUND_LEAST:
		flat = (flat.normalized() if flat.length() > 1e-5 else Vector2(0.0, 1.0)) * AROUND_LEAST
		if flat.y < -PAST:
			flat = Vector2(signf(flat.x) * sqrt(AROUND_LEAST * AROUND_LEAST - PAST * PAST) if flat.x != 0.0
				else sqrt(AROUND_LEAST * AROUND_LEAST - PAST * PAST), -PAST)
		q = Vector3(flat.x, q.y, flat.y)
	q.y = minf(q.y, flat.length() * tan(deg_to_rad(STEEPEST)))
	var d := q.length()
	return q if d >= NEAREST else (q.normalized() if d > 1e-5 else Vector3.BACK) * NEAREST


## [param p] held within [param most] m of the capsule, slowing into it softly ([constant REACH_KNEE]); as it is where [param
## most] is INF. A head resting [param rest] m out (its home's, [method _rest_of]) is left where it is while that is within
## reach: the soft edge narrows to begin there, down to [constant REACH_KNEE_LEAST] as the reach closes on it, and widens again
## as it closes past it - so a reach easing in never moves a head it does not need to, and never jumps.
static func within(p: Vector3, most: float, rest := 0.0) -> Vector3:
	var d := p.length()
	if is_inf(most) or d < 1e-5:
		return p
	var gap := most - rest
	var knee := clampf(gap, REACH_KNEE_LEAST, REACH_KNEE) if gap >= 0.0 \
		else lerpf(REACH_KNEE_LEAST, REACH_KNEE, clampf(-gap / REACH_KNEE, 0.0, 1.0))
	var start := most - knee
	if d <= start:
		return p
	return p * ((start + knee * (1.0 - exp(-(d - start) / knee))) / d)


## How far out [param plan]'s head rests at home (m): what [method within] leaves where it is.
static func _rest_of(plan: Dictionary) -> float:
	return (plan.get("home", HOME) as Vector3).length()


## How far from the capsule the mouth may be at time [param t] of [param plan] (m): the least of the feel's `near` spans holding
## then - each `[t0, t1, most]`, the hands at work from t0 to t1 on something only a head that near reaches - eased in over
## [constant REACH_EASE] before it and out after; INF where none holds.
static func reach_at(plan: Dictionary, t: float) -> float:
	var near: Variant = (plan.get("feel", {}) as Dictionary).get("near")
	if not (near is Array):
		return INF
	var most := INF
	for sp: Variant in near:
		var t0 := float((sp as Array)[0])
		var t1 := float((sp as Array)[1])
		if t < t0 - REACH_EASE or t > t1 + REACH_EASE:
			continue
		var k := smoothstep(t0 - REACH_EASE, t0, t) * (1.0 - smoothstep(t1, t1 + REACH_EASE, t))
		most = minf(most, lerpf(REACH_OPEN, float((sp as Array)[2]), k))
	return most


## The mouth [param s] (eased) of the way from [param pa] to [param pb], [param u] of the time: round the capsule's upright, never
## across it - its angle round it, its distance out from it and its height each eased on their own (the angle never through the
## camera's side: a head stays on the chair's), bowed a little out and up on the way.
static func _round(pa: Vector3, pb: Vector3, s: float, u: float) -> Vector3:
	var aa := atan2(pa.x, pa.z)
	var ab := atan2(pb.x, pb.z)
	var a := lerpf(aa, ab, s)
	var r := lerpf(Vector2(pa.x, pa.z).length(), Vector2(pb.x, pb.z).length(), s)
	var far := minf(pa.distance_to(pb) * 3.0, 1.0)
	r += 0.05 * far * Gesture.bump(u)
	return Vector3(sin(a) * r, lerpf(pa.y, pb.y, s) + 0.02 * far * Gesture.bump(u), cos(a) * r)


## How far the mouth goes from [param pa] to [param pb] round the capsule ([method _round]): along the arc, out and up (m).
static func way_round(pa: Vector3, pb: Vector3) -> float:
	var ra := Vector2(pa.x, pa.z).length()
	var rb := Vector2(pb.x, pb.z).length()
	var da := absf(atan2(pb.x, pb.z) - atan2(pa.x, pa.z))
	return sqrt((rb - ra) * (rb - ra) + (pb.y - pa.y) * (pb.y - pa.y) + (da * (ra + rb) * 0.5) * (da * (ra + rb) * 0.5))


## How far the face turns going from [param pa] to [param pb] round the capsule, facing it (degrees).
static func face_turn(pa: Vector3, pb: Vector3) -> float:
	return rad_to_deg(absf(atan2(pb.x, pb.z) - atan2(pa.x, pa.z)))


## The head at time [param t] of [param plan]: `{mouth, eyes, look, up, facing, turn, tilt, roll}` - the mouth's and the eyes'
## places (listener frame, m), the way the eyes look, the head's up and the way it faces (unit vectors), its turn, tip and lean
## (degrees).
static func pose_at(plan: Dictionary, t: float) -> Dictionary:
	return posed(plan, t).as_dict()


## The head at a moment ([method pose_at]), typed.
class Pose:
	var mouth := Vector3.ZERO
	var eyes := Vector3.ZERO
	var look := Vector3.ZERO
	var up := Vector3.ZERO
	var facing := Vector3.ZERO
	var turn := 0.0
	var tilt := 0.0
	var roll := 0.0

	func as_dict() -> Dictionary:
		return {"mouth": mouth, "eyes": eyes, "look": look, "up": up, "facing": facing, "turn": turn, "tilt": tilt, "roll": roll}


## [method pose_at] typed ([Pose]).
static func posed(plan: Dictionary, t: float) -> Pose:
	# (on the whole reading's clock: a reading started part way is posed where the performance is by then)
	t += float(plan.get("since", 0.0))
	var keys: Array = plan.get("keys", [])
	var seed := int(plan.get("seed", 1))
	if keys.is_empty():
		return _posed(plan.get("home", HOME), 0.0, 0.0, 0.0, "", "", 0.0, seed, t, plan)
	var j := keys.bsearch_custom(t, func(k: Variant, x: Variant) -> bool: return float((k as Dictionary)["t"]) < float(x))
	if j <= 0:
		var k0: Dictionary = keys[0]
		return _posed(_placed(plan, t, k0["mouth"]), float(k0["turn"]), float(k0["tilt"]), float(k0["roll"]),
			String(k0["look"]), String(k0["look"]), 0.0, seed, t, plan)
	if j >= keys.size():
		var kl: Dictionary = keys[keys.size() - 1]
		return _posed(_placed(plan, t, kl["mouth"]), float(kl["turn"]), float(kl["tilt"]), float(kl["roll"]),
			String(kl["look"]), String(kl["look"]), 0.0, seed, t, plan)
	var a: Dictionary = keys[j - 1]
	var b: Dictionary = keys[j]
	var span := maxf(float(b["t"]) - float(a["t"]), 1e-4)
	var u := clampf((t - float(a["t"])) / span, 0.0, 1.0)
	var s := Hands.smooth(u)
	# round the microphone, never across it, and as near as the hands at work need it
	var mouth := _placed(plan, t, _round(a["mouth"], b["mouth"], s, u))
	# the turn leads, the lean lags, each with its own swing on the way
	var s_turn := Hands.smooth(clampf(u * 1.3, 0.0, 1.0))
	var s_roll := Hands.smooth(clampf((u - 0.15) / 0.85, 0.0, 1.0))
	var turn := lerpf(float(a["turn"]), float(b["turn"]), s_turn) + float(b["swing"]) * Gesture.bump(u)
	var tilt := lerpf(float(a["tilt"]), float(b["tilt"]), s) + float(b["swing"]) * 0.35 * Gesture.bump(clampf(u * 1.2, 0.0, 1.0))
	var roll := lerpf(float(a["roll"]), float(b["roll"]), s_roll)
	# (the eyes go from what they looked at to what they look at next with the turn, never in one frame)
	return _posed(mouth, turn, tilt, roll, String(a["look"]), String(b["look"]), s_turn, seed, t, plan)


## The pose from where the mouth is and how the head is turned, drifting and breathing: the eyes, the way they look and the head's
## up. The eyes look [param k] of the way from [param look_from] to [param look_to] (each a target's name, "" where the head
## faces).
static func _posed(mouth_in: Vector3, turn_in: float, tilt_in: float, roll_in: float, look_from: String, look_to: String,
	k: float,
		seed: int, t: float, plan: Dictionary) -> Pose:
	var feel: Dictionary = plan.get("feel", FEEL)
	var sway := clampf(float(feel.get("sway", 1.0)), 0.0, 3.0)
	var spin := clampf(float(feel.get("turns", 1.0)), 0.0, 2.0) * sway
	var mouth := bounded(mouth_in + (Gesture.idle(seed, t, 0.004) + Vector3(0.0, 0.0025 * sin(TAU * t / 4.1), 0.0)) * sway)
	var waver_turn := 2.0 * spin * Gesture.wave(seed + 5, t, 7.0, 2.5)
	var waver_tilt := 1.5 * spin * Gesture.wave(seed + 9, t, 6.0, 2.0)
	var turn := turn_in + waver_turn
	var tilt := tilt_in + waver_tilt
	var roll := roll_in + 1.2 * spin * Gesture.wave(seed + 13, t, 8.0, 3.0)
	var facing := -mouth.normalized() if mouth.length() > 0.001 else Vector3.FORWARD
	var face := Basis.looking_at(facing, Vector3.UP)
	var head := face * Basis(Vector3.UP, -deg_to_rad(turn)) * Basis(Vector3.RIGHT, deg_to_rad(tilt)) \
		* Basis(Vector3.BACK, -deg_to_rad(roll))
	var look := head * Vector3.FORWARD
	var up := head * Vector3.UP
	var eyes := mouth + face * EYES
	var targets: Dictionary = plan.get("targets", {})
	var ahead := look.normalized()
	# (eyes held on a target still waver as the held head does: never locked still)
	var waver := Basis(Vector3.UP, -deg_to_rad(waver_turn)) * Basis(Vector3.RIGHT, deg_to_rad(waver_tilt))
	var from := _wavered(((targets[look_from] as Vector3) - eyes).normalized(), waver) if targets.get(look_from) is Vector3 \
		else ahead
	var to := _wavered(((targets[look_to] as Vector3) - eyes).normalized(), waver) if targets.get(look_to) is Vector3 else ahead
	look = from.slerp(to, clampf(k, 0.0, 1.0)) if from.dot(to) > -0.999 else to
	look = _ahead(_marked_look(plan, t, eyes, _shown_look(plan, t, eyes, look, waver), waver))
	var p := Pose.new()
	p.mouth = mouth
	p.eyes = eyes
	p.look = look.normalized()
	p.up = up.normalized()
	p.facing = (head * Vector3.FORWARD).normalized()
	p.turn = turn
	p.tilt = tilt
	p.roll = roll
	return p


## The way the eyes look ([param look], from [param eyes]) at time [param t] of [param plan], turned to a thing the hands hold up
## to show while they show it (the feel's `shows`): coming to it over [constant LOOK_EASE] as it is brought up, and back after
## - kept on it where the next is shown straight after ([method _taken]) - wavering as a held head does ([param waver]).
static func _shown_look(plan: Dictionary, t: float, eyes: Vector3, look: Vector3, waver: Basis) -> Vector3:
	var shows: Variant = (plan.get("feel", {}) as Dictionary).get("shows")
	if not (shows is Array):
		return look
	var targets: Dictionary = plan.get("targets", {})
	# (each in turn, as far as it has the eyes: one shown as another is put back is the eyes' at once, never left and come back
	# to)
	for i in (shows as Array).size():
		var sp: Array = shows[i]
		var at: Variant = targets.get(String(sp[2]))
		var k := _taken(shows, i, t, LOOK_EASE, LOOK_EASE)
		if k <= 0.0 or not (at is Vector3):
			continue
		var to := _wavered(((at as Vector3) - eyes).normalized(), waver)
		look = look.slerp(to, k) if look.dot(to) > -0.999 else to
	return look


## The way the eyes look ([param look]) at time [param t] of [param plan], taken by a look the script marks (the feel's `looks`,
## [HeadMarks]) AS A CALM HEAD TAKES IT: turned to its first point from its word, over as long as the turn needs at [constant
## LOOK_SPEED], going over to its second by its end (a sweep across a thing, its way turned evenly, no faster than [constant
## SWEEP_SPEED]: a wide one goes part of the way), and back as slowly after - never further than the neck goes in comfort
## ([method _within_neck]: what lies past it is looked toward, its edge in view), wavering as a held head does ([param waver]).
static func _marked_look(plan: Dictionary, t: float, eyes: Vector3, look: Vector3, waver: Basis) -> Vector3:
	var looks: Variant = (plan.get("feel", {}) as Dictionary).get("looks")
	if not (looks is Array):
		return look
	for i in (looks as Array).size():
		var a: Array = looks[i]
		var t0 := float(a[0])
		var t1 := float(a[1])
		if t < t0 or not (a[2] is Vector3) or not (a[3] is Vector3):
			continue
		var first := _within_neck(((a[2] as Vector3) - eyes).normalized())
		var last := _within_neck(((a[3] as Vector3) - eyes).normalized())
		var ease := clampf(rad_to_deg(Vector3.FORWARD.angle_to(first)) / LOOK_SPEED, LOOK_EASE, LOOK_EASE_MOST)
		var k := _taken(looks, i, t, ease, LOOK_EASE_MOST)
		if k <= 0.0:
			continue
		# (a sweep no faster than SWEEP_SPEED over what is left of the look once the eyes are on it)
		var span := rad_to_deg(first.angle_to(last))
		var most := SWEEP_SPEED * maxf(t1 - t0 - ease, 0.0)
		if span > most and span > 0.01:
			last = first.slerp(last, most / span)
		var on := Hands.smooth(clampf((t - t0 - ease) / maxf(t1 - t0 - ease, 0.01), 0.0, 1.0))
		var to := _within_neck(_wavered(first.slerp(last, on) if first.dot(last) > -0.999 else last, waver))
		# (each in turn, as far as it has the eyes: one begun as another ends takes them from where they are)
		look = look.slerp(to, k) if look.dot(to) > -0.999 else to
	return look


## How far span [param i] of [param spans] (`[t0, t1, ...]`, in order) has the eyes at time [param t]: coming to it over [param
## ease] from its start and leaving over as long after its end - unless the next begins before it has left, when it keeps them
## until the next has them (over [param next_ease]), so one handed straight to the next never lets the eyes go between.
static func _taken(spans: Array, i: int, t: float, ease: float, next_ease: float) -> float:
	var t0 := float((spans[i] as Array)[0])
	var t1 := float((spans[i] as Array)[1])
	if t < t0:
		return 0.0
	var on := smoothstep(t0, t0 + ease, t)
	if i + 1 < spans.size():
		var next := float((spans[i + 1] as Array)[0])
		if next <= t1 + ease:
			return on if t < next + next_ease else 0.0
	return on * (1.0 - smoothstep(t1, t1 + ease, t))


## Way [param dir] as far as the neck goes in comfort from facing the camera's side (-z), whichever way the head was turned: no
## further round than [constant LOOK_NECK], and between [constant LOOK_DOWN] and [constant LOOK_UP] of level - held there while
## the eyes are on a thing, the head's own turns left aside.
static func _within_neck(dir: Vector3) -> Vector3:
	var round := clampf(atan2(dir.x, -dir.z), -deg_to_rad(LOOK_NECK), deg_to_rad(LOOK_NECK))
	var up := clampf(asin(clampf(dir.y, -1.0, 1.0)), deg_to_rad(LOOK_DOWN), deg_to_rad(LOOK_UP))
	return Vector3(sin(round) * cos(up), sin(up), -cos(round) * cos(up))


## [param look] (listener frame) never further round than [constant LOOK_ROUND] from facing the camera's side (-z): turned past
## it, it is brought back to it, as high as it was.
static func _ahead(look: Vector3) -> Vector3:
	var aside := atan2(look.x, -look.z)
	var most := deg_to_rad(LOOK_ROUND)
	if absf(aside) <= most:
		return look
	var flat := Vector2(look.x, look.z).length()
	var r := signf(aside) * most
	return Vector3(sin(r) * flat, look.y, -cos(r) * flat).normalized()


## The mouth [param raw] at time [param t] of [param plan] where it may be: on the chair's side and sat back while a thing is
## shown ([method _shown_place]), then as near as the hands at work need it ([method within], [method reach_at]).
static func _placed(plan: Dictionary, t: float, raw: Vector3) -> Vector3:
	return within(_shown_place(plan, t, raw), reach_at(plan, t), _rest_of(plan))


## [param mouth] while the hands hold a thing up to show it (the feel's `shows`, eased in and out over [constant LOOK_EASE]): no
## further round the microphone than [constant SHOW_SIDE] from the chair's side and at least [constant SHOW_BACK] out from the
## capsule, so the eyes see it whole, ahead.
static func _shown_place(plan: Dictionary, t: float, mouth: Vector3) -> Vector3:
	var shows: Variant = (plan.get("feel", {}) as Dictionary).get("shows")
	if not (shows is Array):
		return mouth
	var k := 0.0
	for sp: Variant in shows:
		var t0 := float((sp as Array)[0])
		var t1 := float((sp as Array)[1])
		if t < t0 - LOOK_EASE or t > t1 + LOOK_EASE:
			continue
		k = maxf(k, smoothstep(t0 - LOOK_EASE, t0, t) * (1.0 - smoothstep(t1, t1 + LOOK_EASE, t)))
	if k <= 0.0:
		return mouth
	# (round the capsule, as every move goes: its angle and its distance out each eased, never a line across)
	var flat := Vector2(mouth.x, mouth.z)
	var side := atan2(flat.x, flat.y)
	var side_held := clampf(side, -deg_to_rad(SHOW_SIDE), deg_to_rad(SHOW_SIDE))
	var a := lerpf(side, side_held, k)
	var r := lerpf(flat.length(), maxf(flat.length(), SHOW_BACK), k)
	return Vector3(sin(a) * r, mouth.y, cos(a) * r)


## The way [param dir] (a unit vector) turned by [param waver] in its own frame.
static func _wavered(dir: Vector3, waver: Basis) -> Vector3:
	if absf(dir.dot(Vector3.UP)) > 0.999:
		return dir
	return (Basis.looking_at(dir, Vector3.UP) * waver * Vector3.FORWARD).normalized()


## What the voice does at time [param t] of [param plan], heard at the microphone: `x` its pan (-1 the left ear to 1 the right,
## from the mouth's angle round it), `y` its nearness (-1 backed off to 1 fully in, home 0) and `z` how muffled it is (0 the mouth
## facing the microphone, 1 turned away).
static func lane_at(plan: Dictionary, t: float) -> Vector3:
	var pose := posed(plan, t)
	var m := pose.mouth
	var pan := clampf(m.x / maxf(m.length(), 1e-4), -1.0, 1.0)
	var d := maxf(m.length(), NEAREST)
	var home := HOME.length()
	var near := log(home / d) / log(home / 0.15) if d < home else -log(d / home) / log(0.8 / home)
	var off := rad_to_deg(pose.facing.angle_to(-m.normalized()))
	var muffle := pow(clampf((off - MUFFLE_FROM) / (MUFFLE_FULL - MUFFLE_FROM), 0.0, 1.0), 1.2)
	return Vector3(pan, clampf(near, -1.0, 1.0), muffle)


## [param phrase] performed alone, measured as its designer is told it ([HeadBank]): over [param tries]
## performances, how many times the voice crosses from ear to ear, its pan's range, how near and how far it comes, how muffled it
## gets, how long it lasts, and how much two performances differ. `{crossings, pan_lo, pan_hi, nearest, farthest, muffled,
## seconds, differ}`.
static func measure(phrase: Dictionary, tries := 3) -> Dictionary:
	var out := {"crossings": 0.0, "pan_lo": 1.0, "pan_hi": -1.0, "nearest": 9.0, "farthest": 0.0, "muffled": 0.0, "seconds": 0.0,
		"differ": 0.0}
	var first: Array = []
	for k in tries:
		# the phrase called at the start and nothing after it
		var plan := make([{"at": 0.0, "name": phrase["name"]}], [], [phrase], 977 + k * 31, {}, 0.01)
		var keys: Array = plan["keys"]
		var end := float((keys[keys.size() - 1] as Dictionary)["t"]) if keys.size() > 1 else 4.0
		var last_side := 0
		var n := 0
		var samples: Array = []
		var t := 0.0
		while t <= end:
			var l := lane_at(plan, t)
			var m := posed(plan, t).mouth
			samples.append(m)
			out["pan_lo"] = minf(float(out["pan_lo"]), l.x)
			out["pan_hi"] = maxf(float(out["pan_hi"]), l.x)
			out["nearest"] = minf(float(out["nearest"]), m.length())
			out["farthest"] = maxf(float(out["farthest"]), m.length())
			out["muffled"] = maxf(float(out["muffled"]), l.z)
			var side := 1 if l.x > 0.25 else (-1 if l.x < -0.25 else 0)
			if side != 0 and last_side != 0 and side != last_side:
				n += 1
			if side != 0:
				last_side = side
			t += 0.05
		out["crossings"] = float(out["crossings"]) + float(n) / float(tries)
		out["seconds"] = float(out["seconds"]) + end / float(tries)
		if k == 0:
			first = samples
		else:
			var diff := 0.0
			for i in mini(first.size(), samples.size()):
				diff += (first[i] as Vector3).distance_to(samples[i])
			out["differ"] = maxf(float(out["differ"]), diff / maxf(float(mini(first.size(), samples.size())), 1.0))
	return out


## What [param phrases] really do, measured, a line each as the designer is told it (rules/table/head_designer.md's `report`).
static func report(phrases: Array) -> String:
	var told: Array = []
	for p: Variant in phrases:
		var m := measure(p)
		told.append({"name": String((p as Dictionary)["name"]), "line": String((p as Dictionary)["line"]).left(80),
			"crossings": "%.1f" % float(m["crossings"]), "pan_lo": "%.2f" % float(m["pan_lo"]),
			"pan_hi": "%.2f" % float(m["pan_hi"]), "nearest": "%.2f" % float(m["nearest"]),
			"farthest": "%.2f" % float(m["farthest"]), "muffled": "%.2f" % float(m["muffled"]),
			"seconds": "%.1f" % float(m["seconds"]), "differ": "%.3f" % float(m["differ"])})
	return Rules.say("table/head_designer.report", {"phrases": told})

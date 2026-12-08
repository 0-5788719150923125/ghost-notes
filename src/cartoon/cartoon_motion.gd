extends RefCounted
class_name CartoonMotion

## CartoonMotion - a voiced cartoon's keys ([CartoonKeys]) written from its cast and what its voices say
## (next/animation_study.md): each a generator writing its own channels, so an author's key replaces one of them and leaves
## the rest ([method CartoonKeys.merged]). A pure function of the cast, the words and phones heard, their bodies, the set's
## shape and a seed.
##
## - BLOCKING ([method blocking]): the cast in a row across the set, every other one a step back (higher, smaller, drawn
##   behind), so they overlap as a group shot stages them; framed from the waist up, their feet below the frame. Each faces the
##   middle of the row the whole scene: a body never turns to look.
## - ATTENTION: those listening incline their heads and lean a little toward whoever talks, a beat after the line begins
##   ([constant ATTEND_AFTER]), each on their own beat, and come back upright once the talk has stopped ([constant
##   BACK_AFTER]). Every change of attention is a blink.
## - LIPS: each mouth as far open as its voice's phones hold the jaw ([method Speech.mouth]), [constant LEAD] ahead of the sound,
##   as drawn mouths lead what is heard.
## - ACCENTS: a speaker's head tilts at the start of a line and settles past where it was going (a spring), leans toward who
##   they talk to, and tilts a little on a long word, no oftener than [constant NOD_EVERY].
## - HANDS: a speaker talks with a hand - the one toward who they talk to, unless it holds something - or with both on a long
##   line: a pose any rig has ([constant PuppetBody.POSES]) raised with a spring, beaten a little on long words, lowered as the
##   line ends. Out from the body where its skin allows, else in front of the chest, and no further into either than its skin
##   lets it go (a body's `reach`, [method KeyPuppet.body_of]); none where neither goes far. How often is each one's own
##   ([constant LIVELY]).
## - BUSINESS: one who is neither talking nor talked to does a thing of their own now and then - their habit ([constant
##   HABITS]) or a glance away - never two at once in the cast and never often ([constant BUSINESS_EVERY], [constant
##   OWN_EVERY]). One who answers after a long pause ([constant CONSIDER]) is seen thinking first.
## - A PAPER DOLL'S BODY ([DollBody]): one whose body is a doll (`doll` in its body, [method Doll.body]) takes whole-body poses
##   instead - its stance its own, weight on one leg and shifted now and then as it begins to talk; its arms at rest in one of
##   its own two resting habits ([constant DOLL_RESTS]: arms crossed, behind its back, a hand on a hip, its arms down...; its
##   body's `rests` where it says them), held from the start and now and then changed once it has talked, a gesture with one
##   hand leaving the other where a rest keeps it (`keeps`: on its hip, behind its back); a gesture by how its line is
##   said (shouted: a fist or a point; asked: a shrug or an open hand; long: both hands, changing halfway); hands on hips or
##   clasped, or a hand to the chin, as business, and a hand to the chin before a slow answer; one shouted at recoils. Each
##   joint is keyed (`NAME.bone.JOINT`), the body first and the hand last ([DollBody] `lag`), springing into a gesture and easing
##   back, the chest drawing back before it throws forward; its hands' drawings (`NAME.draw.hand_l`), where each hand is put
##   by intent (`NAME.at.hand_l`: front, behind, its side - the stage layers its arm for it), a beat on its long words and
##   what keeps moving in a pose held (a shaken fist) are keyed with it.
## - LOOKS: the eyes up while thinking before an answer after a long pause, else at whoever it faces.
## - BLINKS: a blink every few seconds ([constant BLINK_EVERY]).
## - THE CAMERA covers the talk as [Coverage] says: the group, or close on whoever says a line, each shot a cut (two keys at one
##   time) drifting slowly while it is up - the opening pushed in, the group pulled back, a close pushed in. A close puts its
##   speaker a third of the way in from the side behind them, the frame open toward who they talk to.
##
## Test: tests/cartoon/cartoon_motion_unit.gd.

## How far ahead of the sound a mouth moves (s): one drawing, two frames at twenty-four (less is lost in the drawing it falls in).
const LEAD := 1.0 / 12.0
## Where the front row's feet are down the set, and how tall it is drawn (shares of the set's height); the row behind a step
## higher and smaller.
const GROUND := 1.22
const TALL := 0.92
const BACK_RISE := 0.05
const BACK_SCALE := 0.92
## How wide the row stands at most, a share of the set's width; and how far apart two of it are.
const ROW_MOST := 0.62
const ROW_STEP := 0.2
## How long after a line begins a listener attends to its speaker (s), the least and the most; how long the turn of attention
## takes (s); how far the head inclines and the body leans toward them (degrees).
const ATTEND_AFTER := [0.18, 0.5]
const ATTEND_EASE := 0.4
const ATTEND_TILT := 4.0
const ATTEND_LEAN := 0.8
## How long after the talk stops everyone comes back upright (s); and the least attention is held before it changes.
const BACK_AFTER := 1.1
const TURN_HOLD := 0.5
## How far a head tilts at a line's start (degrees), and on a long word; and how soon after one it may tilt again (s).
const ACCENT := 4.0
const NOD := 2.0
const NOD_EVERY := 1.2
## A word long enough to tilt on, and to beat a hand on (s).
const LONG_WORD := 0.34
## How far a speaker leans toward who they talk to (degrees).
const LEAN := 1.5
## How likely a speaker is to talk with their hands on a line: each one's own, between these.
const LIVELY := [0.35, 0.85]
## The shortest line talked with the hands (s); how long a hand takes to rise and to fall (s); how far into its pose a beat
## drops it.
const GESTURE_LINE := 1.2
const RAISE := 0.35
const LOWER := 0.5
## How far past where a hand is raised to its spring carries it, a share of the way: what is held is that much short of how far
## the body goes, so the spring's peak is no further.
const OVERSHOOT := 0.15
const BEAT_DIP := 0.82
## Two lines of one speaker closer than this keep the hands up between them (s).
const KEEP_UP := 0.8
## The poses a speaker talks with, the hand out from the body or in front of the chest ("_left", "_right" after each, or neither
## for both hands out); and what one may do with their hands when not talking, each one's own.
const GESTURES := ["explain", "explain_in"]
const HABITS := ["hands_together", "hips"]
## The least of a pose a body must reach to be made at all ([method KeyPuppet.body_of]).
const REACH_LEAST := 0.75
## The least time between two things done in the cast, and between two of one's own (s); how long one is held (s), the least and
## the most; how far a glance turns the head away (degrees); the shortest line someone does a thing during (s).
const BUSINESS_EVERY := 3.0
const OWN_EVERY := 7.0
const HABIT_HOLD := [1.6, 3.2]
const GLANCE := 6.0
const BUSINESS_LINE := 2.0
## How likely a thing is done during a long line.
const BUSINESS_ODDS := 0.55
## A paper doll's stances, each one's own; what it does when not talking; the odds it gestures with the arm away from who it talks
## to, and shifts its weight as it begins to talk; a stretch of talk long enough to change gesture halfway (s); how long a doll
## takes into a pose and back to its stance (s); how far past it a spring carries it (a share); how far the chest draws back
## before a gesture (a share of its move) and how soon before (s); a beat's turn of the forearm (degrees); how long one shouted
## at recoils (s), and how far.
const DOLL_STANCES := ["easy", "stand"]
## A paper doll's resting habits ("" its arms down), two its own by its name; how likely it changes to the other once it has
## gestured.
const DOLL_RESTS := ["crossed", "behind", "hip", "belt", "clasp", ""]
const DOLL_REST_CHANGE := 0.35
const DOLL_HABITS := ["hips", "clasp", "chin"]
## The poses a doll gestures in as it talks, recoils in and thinks in.
const DOLL_GESTURES := ["explain", "explain_both", "point", "fist", "shrug", "recoil"]
const DOLL_FAR := 0.25
const DOLL_SHIFT := 0.35
const DOLL_SPLIT := 4.5
const DOLL_MOVE := 0.3
const DOLL_SETTLE := 0.45
const DOLL_OVERSHOOT := 0.12
const DOLL_ANTICIPATE := 0.3
const DOLL_WIND := 0.12
const DOLL_BEAT := 6.0
const DOLL_RECOIL := 0.9
const DOLL_RECOIL_MIX := 0.6
## The least time between two of a doll's changes of pose (s): one settles before the next begins.
const DOLL_GAP := 0.75
## A pause before a line at least this long shows its speaker thinking (s), the head tilted this far (degrees).
const CONSIDER := 1.0
const THINK := 5.0
## How long between blinks (s), the least and the most; and the least between two.
const BLINK_EVERY := [2.4, 6.0]
const BLINK_APART := 0.6
## How much of the set's height a close shot frames at least, and how much room over a head.
const CLOSE := 0.5
const HEADROOM := 0.06
## A close holds its speaker's face down to the chin and a little under it ([method KeyPuppet.chin_of]), as wide as it must
## to (at most CLOSE_MOST); a face not known ends CHIN of the way down.
const CHIN := 0.3
const CHIN_ROOM := 0.06
const CLOSE_MOST := 0.85
## Where a close puts its speaker across the frame, from the side behind them.
const THIRD := 1.0 / 3.0
## How far each shot drifts while it is up: the opening pushed in, the group pulled back, a close pushed in (zoom times).
const OPEN_PUSH := 0.94
const GROUP_PULL := 0.95
const CLOSE_PUSH := 0.96
## How long the show runs past its last word (s).
const TAIL := 2.0


## The channels of a cartoon of [param cast] (names, as [method Speech.key_of] has them) on set [param set_name], from the
## words ([code][{text, t0, t1, speaker}][/code]) and phones heard, rolled from [param seed]. [param bodies]: each one's body as
## the stage knows it, `{name: {chin, holds, reach}}` - how far down its face ends, a share of its height ([method
## KeyPuppet.chin_of]; [constant CHIN] where not known), the side of the hand that holds something as drawn ([method
## KeyPuppet.holds_of]; "" for none), and how far into each pose its skin lets it go (every pose wholly where not known); or a
## paper doll's, `{doll: true, chin, shape}` ([method Doll.body]).
## [param shape]: how much of the set's width the frame shows at a zoom of 1 (the frame's width over its height,
## over the set's). [param shots]: the shots the script marks (`[{at, on}]`, [method Coverage.marked]), laid over its coverage.
static func made(cast: PackedStringArray, words: Array, phones: Array, set_name: String, seed: int, bodies := {},
		shape := 1.0, shots: Array = []) -> Dictionary:
	var speech := Speech.new()
	speech.take(words, phones)
	var lines: Array = speech.lines()
	var length := TAIL
	for w: Variant in words:
		length = maxf(length, float((w as Dictionary).get("t1", 0.0)) + TAIL)
	var out := {"set": [{"t": 0.0, "v": set_name}]}
	var placed := blocking(cast, seed)
	var mid := _mid(placed)
	var flips := {}
	for n: String in placed:
		var p: Dictionary = placed[n]
		for prop: String in ["x", "ground", "depth", "height"]:
			out["%s.%s" % [n, prop]] = [{"t": 0.0, "v": p[prop]}]
		var facing := _toward(float(p["x"]), mid)
		out[n + ".facing"] = [{"t": 0.0, "v": facing}]
		out[n + ".drawing"] = [{"t": 0.0, "v": "front"}]
		flips[n] = 1.0 if facing == "right" else -1.0
	_attention(out, placed, flips, lines, seed)
	_lips(out, cast, speech, length)
	_accents(out, placed, lines, words, seed)
	_hands(out, placed, flips, lines, words, bodies, seed)
	_looks(out, placed, lines)
	_blinks(out, cast, length, seed)
	_camera(out, placed, lines, length, bodies, shape, shots)
	return out


## Every pose the keys may name: what a body's `reach` is asked for ([method KeyPuppet.body_of]).
static func poses_used() -> Array:
	var out: Array = HABITS.duplicate()
	for g: String in GESTURES:
		out.append_array([g + "_left", g + "_right"])
	out.append(GESTURES[0])
	return out


## Where each of [param cast] stands: `{name: {x, ground, depth, height}}`, left to right as listed, every other one a step back.
static func blocking(cast: PackedStringArray, seed: int) -> Dictionary:
	var out := {}
	var n := cast.size()
	var span := minf(ROW_STEP * float(n - 1), ROW_MOST)
	for i in n:
		var r := _rng(seed, cast[i], "stand")
		var back := i % 2 == 1
		var u := 0.5 if n == 1 else float(i) / float(n - 1)
		out[cast[i]] = {"x": 0.5 + (u - 0.5) * span + r.randf_range(-0.015, 0.015),
			"ground": GROUND - (BACK_RISE if back else 0.0), "depth": 1.0 if back else 0.0,
			"height": TALL * (BACK_SCALE if back else 1.0)}
	return out


# Who attends to whom: a head inclined and a lean toward them (`NAME.bone.head+attend`, `NAME.lean+attend`), a blink at each
# change (`NAME.eyes+attend`). [param flips]: 1 for one drawn as it is, -1 for one mirrored (a bone turns as drawn, a lean on
# the screen).
static func _attention(out: Dictionary, placed: Dictionary, flips: Dictionary, lines: Array, seed: int) -> void:
	var wants := {}                     # name -> [[t, toward]]: -1 left, 1 right, 0 upright
	for n: String in placed:
		wants[n] = [[0.0, 0.0]]
	for i in lines.size():
		var d: Dictionary = lines[i]
		var who := String(d["who"])
		var t0 := float(d["t0"])
		var t1 := float(d["t1"])
		for n: String in placed:
			var x := float((placed[n] as Dictionary)["x"])
			var r := _rng(seed, n, "attend%d" % i)
			if n == who:
				(wants[n] as Array).append([t0 - 0.15, 0.0])
			elif placed.has(who):
				(wants[n] as Array).append([t0 + r.randf_range(ATTEND_AFTER[0], ATTEND_AFTER[1]),
					signf(float((placed[who] as Dictionary)["x"]) - x)])
			else:
				(wants[n] as Array).append([t0 + r.randf_range(ATTEND_AFTER[0], ATTEND_AFTER[1]), 0.0])
		var next := float((lines[i + 1] as Dictionary)["t0"]) if i + 1 < lines.size() else INF
		if next - t1 > BACK_AFTER:
			for n: String in placed:
				(wants[n] as Array).append([t1 + BACK_AFTER * _rng(seed, n, "back%d" % i).randf_range(0.7, 1.2), 0.0])
	for n: String in wants:
		var list: Array = wants[n]
		list.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		# a change too soon after the last is where that one goes: no attention held for less than TURN_HOLD
		var kept: Array = []
		for e: Array in list:
			var t := maxf(0.0, float(e[0]))
			if kept.size() > 1 and t - float((kept.back() as Array)[0]) < TURN_HOLD:
				(kept.back() as Array)[1] = e[1]
			elif kept.is_empty() or float(e[1]) != float((kept.back() as Array)[1]):
				kept.append([t, e[1]])
		var flip := float(flips[n])
		var tilt: Array = [{"t": 0.0, "v": 0.0}]
		var lean: Array = [{"t": 0.0, "v": 0.0}]
		var blinks: Array = []
		var was := 0.0
		for e: Array in kept:
			var t := float(e[0])
			var to := float(e[1])
			if to == was:
				continue
			blinks.append_array(_blink(maxf(0.0, t - 0.04)))
			tilt.append_array([{"t": t, "v": was * flip * ATTEND_TILT},
				{"t": t + ATTEND_EASE, "v": to * flip * ATTEND_TILT, "ease": "smooth"}])
			lean.append_array([{"t": t, "v": was * ATTEND_LEAN}, {"t": t + ATTEND_EASE, "v": to * ATTEND_LEAN, "ease": "smooth"}])
			was = to
		out[n + ".bone.head+attend"] = tilt
		out[n + ".lean+attend"] = lean
		if not blinks.is_empty():
			out[n + ".eyes+attend"] = blinks


# Each mouth from its voice's phones, as `NAME.mouth`, a key where it changes (and one holding the drawing before).
static func _lips(out: Dictionary, cast: PackedStringArray, speech: Speech, length: float) -> void:
	var step := 1.0 / CartoonKeys.DRAWN
	var frames := int(ceilf(length / step))
	for n in cast:
		var keys: Array = [{"t": 0.0, "v": 0.0}]
		var was := 0.0
		var kept := 0
		for f in range(1, frames):
			var t := float(f) * step
			var v := snappedf(speech.mouth(n, t + LEAD + 0.01), 0.01)      # (inside its drawing, never on its edge)
			if absf(v - was) < 0.02:
				continue
			if kept != f - 1:
				keys.append({"t": t - step, "v": was, "ease": "linear"})
			keys.append({"t": t, "v": v, "ease": "linear"})
			was = v
			kept = f
		out[n + ".mouth"] = keys


# A speaker's tilt as a line begins and on its long words (`NAME.bone.head+accent`), and their lean toward who they talk to
# while they talk (`NAME.lean+talk`, lines close together one lean).
static func _accents(out: Dictionary, placed: Dictionary, lines: Array, words: Array, seed: int) -> void:
	var tilts := {}
	var busy := {}                      # name -> [[t0, t1]] where a tilt is under way, padded
	var talks := {}                     # name -> [[t0, t1]] its lines, merged where close
	for i in lines.size():
		var d: Dictionary = lines[i]
		var who := String(d["who"])
		if not placed.has(who):
			continue
		var t0 := float(d["t0"])
		var t1 := maxf(float(d["t1"]), t0 + 0.8)
		var r := _rng(seed, who, "accent%d" % i)
		var side := 1.0 if r.randf() < 0.5 else -1.0
		if not tilts.has(who):
			tilts[who] = []
			busy[who] = []
			talks[who] = []
		(tilts[who] as Array).append_array([{"t": t0 - 0.1, "v": 0.0}, {"t": t0 + 0.15, "v": ACCENT * side, "ease": "out_quad"},
			{"t": t0 + 0.7, "v": 0.0, "ease": ["spring", 0.35, 1.0]}])
		(busy[who] as Array).append([t0 - 0.3, t0 + 0.7 + NOD_EVERY * 0.5])
		var spans: Array = talks[who]
		if not spans.is_empty() and t0 - float((spans.back() as Array)[1]) < 0.9:
			(spans.back() as Array)[1] = t1
		else:
			spans.append([t0, t1])
	for wd: Dictionary in words:
		var who := Speech.key_of(String(wd.get("speaker", "")))
		var t0 := float(wd.get("t0", 0.0))
		if not tilts.has(who) or float(wd.get("t1", t0)) - t0 < LONG_WORD:
			continue
		if (busy[who] as Array).any(func(b: Array) -> bool: return t0 + 0.45 > float(b[0]) and t0 < float(b[1])):
			continue
		var r := _rng(seed, who, "nod%.2f" % t0)
		(tilts[who] as Array).append_array([{"t": t0, "v": 0.0}, {"t": t0 + 0.12, "v": NOD * (1.0 if r.randf() < 0.5 else -1.0)},
			{"t": t0 + 0.45, "v": 0.0}])
		(busy[who] as Array).append([t0 - 0.1, t0 + NOD_EVERY])
	for who: String in tilts:
		out[who + ".bone.head+accent"] = tilts[who]
		var x := float((placed[who] as Dictionary)["x"])
		var lean := LEAN * (1.0 if _toward(x, _others_mid(placed, who, x)) == "right" else -1.0)
		var keys: Array = []
		for sp: Array in talks[who]:
			keys.append_array([{"t": float(sp[0]), "v": 0.0}, {"t": float(sp[0]) + 0.4, "v": lean},
				{"t": float(sp[1]), "v": lean}, {"t": float(sp[1]) + 0.5, "v": 0.0}])
		out[who + ".lean+talk"] = keys


# What each does with their hands (`NAME.pose`, `NAME.pose_mix`): a speaker's gestures, and the habits of those who are
# neither talking nor talked to; with the glances away (`NAME.bone.head+glance`) and the thinking before a slow answer
# (`NAME.bone.head+think`).
static func _hands(out: Dictionary, placed: Dictionary, flips: Dictionary, lines: Array, words: Array, bodies: Dictionary,
		seed: int) -> void:
	var spans := {}                     # name -> [[t0, t1, pose, beats]]
	for n: String in placed:
		spans[n] = []
	# a speaker's lines, those close together one stretch
	var talks := {}
	for d: Dictionary in lines:
		var who := String(d["who"])
		if not placed.has(who):
			continue
		if not talks.has(who):
			talks[who] = []
		var list: Array = talks[who]
		if not list.is_empty() and float(d["t0"]) - float((list.back() as Array)[1]) < KEEP_UP:
			(list.back() as Array)[1] = float(d["t1"])
		else:
			list.append([float(d["t0"]), float(d["t1"])])
	for who: String in talks:
		if _is_doll(bodies, who):
			_doll_talk(spans, who, talks[who], words, seed)
			continue
		var lively := _rng(seed, who, "lively").randf_range(LIVELY[0], LIVELY[1])
		var holds := String((bodies.get(who, {}) as Dictionary).get("holds", "")) if bodies.get(who) is Dictionary else ""
		var x := float((placed[who] as Dictionary)["x"])
		var to := signf(_others_mid(placed, who, x) - x)
		var near := "right" if (to if to != 0.0 else 1.0) * float(flips[who]) > 0.0 else "left"
		var side := near if near != holds else ("left" if near == "right" else "right")
		var list: Array = talks[who]
		for j in list.size():
			var t0 := float((list[j] as Array)[0])
			var t1 := float((list[j] as Array)[1])
			var r := _rng(seed, who, "hands%d" % j)
			if t1 - t0 < GESTURE_LINE or r.randf() > lively:
				continue
			var tries: Array = [GESTURES[0]] if t1 - t0 > 3.0 and holds.is_empty() and r.randf() < 0.35 else []
			for g: String in GESTURES:
				tries.append(g + "_" + side)
			var pose := ""
			var peak := 0.0
			for g: String in tries:
				peak = _reach(bodies, who, g)
				if peak >= REACH_LEAST:
					pose = g
					break
			if pose.is_empty():
				continue
			var start := t0 + r.randf_range(0.05, 0.3)
			var beats: Array = []
			for w: Dictionary in words:
				var b := float(w.get("t0", 0.0))
				if Speech.key_of(String(w.get("speaker", ""))) == who and float(w.get("t1", b)) - b >= LONG_WORD \
						and b > start + RAISE + 0.1 and b + 0.45 < t1 and (beats.is_empty() or b - float(beats.back()) > 0.6):
					beats.append(b)
			(spans[who] as Array).append([start, t1 + 0.15, pose, beats, peak])
	# thinking before an answer after a long pause
	var think := {}
	for i in range(1, lines.size()):
		var d: Dictionary = lines[i]
		var who := String(d["who"])
		var gap := float(d["t0"]) - float((lines[i - 1] as Dictionary)["t1"])
		if not placed.has(who) or gap < CONSIDER:
			continue
		var side := THINK * (1.0 if _rng(seed, who, "think%d" % i).randf() < 0.5 else -1.0)
		var from := float((lines[i - 1] as Dictionary)["t1"]) + 0.15
		if not think.has(who):
			think[who] = []
		(think[who] as Array).append_array([{"t": from, "v": 0.0}, {"t": from + 0.5, "v": side, "ease": "smooth"},
			{"t": float(d["t0"]) - 0.05, "v": side}, {"t": float(d["t0"]) + 0.3, "v": 0.0, "ease": "smooth"}])
		if _is_doll(bodies, who) and float(d["t0"]) - from > DOLL_GAP:
			(spans[who] as Array).append([from, float(d["t0"]), "chin", [], 1.0, "l"])
	for who: String in think:
		out[who + ".bone.head+think"] = think[who]
	# business: during a long line, now and then, one who is neither talking nor talked to
	var glances := {}
	var cast_free := 0.0
	var own_free := {}
	for i in lines.size():
		var d: Dictionary = lines[i]
		var who := String(d["who"])
		var t0 := float(d["t0"])
		var t1 := float(d["t1"])
		var r := _rng(seed, "the cast", "business%d" % i)
		if t1 - t0 < BUSINESS_LINE or r.randf() > BUSINESS_ODDS:
			continue
		var asked := String((lines[i + 1] as Dictionary)["who"]) if i + 1 < lines.size() else ""
		var free: Array = []
		for n: String in placed:
			if n != who and n != asked:
				free.append(n)
		if free.is_empty():
			continue
		var doer := String(free[r.randi() % free.size()])
		var start := t0 + r.randf_range(0.5, 1.2)
		var end := minf(start + r.randf_range(HABIT_HOLD[0], HABIT_HOLD[1]), t1 + 0.5)
		for later: Dictionary in lines.slice(i + 1):
			if String(later["who"]) == doer:
				end = minf(end, float(later["t0"]) - LOWER - 0.2)
				break
		if start < cast_free or start < float(own_free.get(doer, 0.0)) or end - start < 1.0:
			continue
		cast_free = end + LOWER + BUSINESS_EVERY
		own_free[doer] = end + LOWER + OWN_EVERY
		var holds := String((bodies.get(doer, {}) as Dictionary).get("holds", "")) if bodies.get(doer) is Dictionary else ""
		if _is_doll(bodies, doer) and r.randf() >= 0.35:
			var first := _rng(seed, doer, "habit").randi() % DOLL_HABITS.size()
			(spans[doer] as Array).append([start, end, DOLL_HABITS[(first + i) % DOLL_HABITS.size()], [], 1.0,
				"l" if r.randf() < 0.5 else "r"])
		elif _is_doll(bodies, doer) or not holds.is_empty() or r.randf() < 0.35 or not HABITS.any(func(h: String) -> bool:
				return _reach(bodies, doer, h) >= REACH_LEAST):
			# a glance away from whoever talks, and back
			var x := float((placed[doer] as Dictionary)["x"])
			var away := -signf(float((placed[who] as Dictionary)["x"]) - x) if placed.has(who) \
				else (1.0 if r.randf() < 0.5 else -1.0)
			var v := (away if away != 0.0 else 1.0) * float(flips[doer]) * GLANCE
			if not glances.has(doer):
				glances[doer] = []
			(glances[doer] as Array).append_array([{"t": start, "v": 0.0}, {"t": start + 0.3, "v": v, "ease": "smooth"},
				{"t": end, "v": v}, {"t": end + 0.35, "v": 0.0, "ease": "smooth"}])
		else:
			var first := _rng(seed, doer, "habit").randi() % HABITS.size()
			for j in HABITS.size():
				var habit := String(HABITS[(first + j) % HABITS.size()])
				if _reach(bodies, doer, habit) >= REACH_LEAST:
					(spans[doer] as Array).append([start, end, habit, [], _reach(bodies, doer, habit)])
					break
	for n: String in glances:
		out[n + ".bone.head+glance"] = glances[n]
	# one shouted at recoils
	for i in range(0, lines.size() - 1):
		var d: Dictionary = lines[i]
		var asked := String((lines[i + 1] as Dictionary)["who"])
		var end := _last_word(words, String(d["who"]), float(d["t0"]), float(d["t1"]))
		var shouted := String(end.get("text", "")).strip_edges().ends_with("!")
		if asked == String(d["who"]) or not _is_doll(bodies, asked) or not shouted:
			continue
		var at := float(end.get("t0", d["t1"])) + 0.08
		(spans[asked] as Array).append([at, minf(at + DOLL_RECOIL, float((lines[i + 1] as Dictionary)["t0"])), "recoil", [],
			DOLL_RECOIL_MIX, "l"])
	# the keys: a pose named while its mix is 0, raised with a spring as far as the body goes, beaten, lowered smoothly
	for n: String in spans:
		var list: Array = spans[n]
		if _is_doll(bodies, n):
			_doll_keys(out, n, list, bodies[n], seed)
			continue
		if list.is_empty():
			continue
		list.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var pose: Array = [{"t": 0.0, "v": "rest"}]
		var mix: Array = [{"t": 0.0, "v": 0.0}]
		var down := 0.0
		for sp: Array in list:
			var s0 := float(sp[0])
			var s1 := float(sp[1])
			if s0 < down + 0.05 or s1 - s0 < RAISE + 0.2:
				continue
			var top := float(sp[4]) / (1.0 + OVERSHOOT)
			pose.append({"t": s0 - 0.02, "v": String(sp[2])})
			mix.append_array([{"t": s0, "v": 0.0}, {"t": s0 + RAISE, "v": top, "ease": ["spring", OVERSHOOT, 1.0]}])
			for b: float in (sp[3] as Array):
				mix.append_array([{"t": b, "v": top}, {"t": b + 0.12, "v": top * BEAT_DIP, "ease": "out_quad"},
					{"t": b + 0.4, "v": top, "ease": "smooth"}])
			mix.append_array([{"t": s1, "v": top}, {"t": s1 + LOWER, "v": 0.0, "ease": "smoother"}])
			down = s1 + LOWER
		out[n + ".pose"] = pose
		out[n + ".pose_mix"] = mix


# Whether [param who]'s body is a paper doll's.
static func _is_doll(bodies: Dictionary, who: String) -> bool:
	return bodies.get(who) is Dictionary and bool((bodies[who] as Dictionary).get("doll", false))


# A paper doll's gestures as it talks, into [param spans] (`[t0, t1, pose, beats, mix, side]`): each stretch of its talk
# ([param talks], `[[t0, t1]]`) by how it ends - shouted, asked, or said - and a long one changing gesture halfway at a word.
static func _doll_talk(spans: Dictionary, who: String, talks: Array, words: Array, seed: int) -> void:
	for j in talks.size():
		var t0 := float((talks[j] as Array)[0])
		var t1 := float((talks[j] as Array)[1])
		if t1 - t0 < GESTURE_LINE:
			continue
		var r := _rng(seed, who, "doll%d" % j)
		var side := "r" if r.randf() < DOLL_FAR else "l"
		var said := String(_last_word(words, who, t0, t1).get("text", "")).strip_edges()
		var last := "explain"
		if said.ends_with("!"):
			last = "fist" if r.randf() < 0.5 else "point"
		elif said.ends_with("?"):
			last = "shrug" if r.randf() < 0.5 else "explain"
		elif t1 - t0 > 3.0:
			last = "explain_both"
		var start := t0 + r.randf_range(0.05, 0.25)
		var beats: Array = []
		var half := -1.0
		for w: Dictionary in words:
			var b := float(w.get("t0", 0.0))
			if Speech.key_of(String(w.get("speaker", ""))) != who or b <= start + DOLL_MOVE or b + 0.45 >= t1:
				continue
			if half < 0.0 and t1 - t0 > DOLL_SPLIT and b >= (t0 + t1) * 0.5:
				half = b
			if float(w.get("t1", b)) - b >= LONG_WORD and (beats.is_empty() or b - float(beats.back()) > 0.6):
				beats.append(b)
		if half > 0.0 and last != "explain":
			var before := beats.filter(func(b: float) -> bool: return b < half)
			var after := beats.filter(func(b: float) -> bool: return b > half + DOLL_MOVE)
			(spans[who] as Array).append([start, half, "explain", before, 1.0, side])
			(spans[who] as Array).append([half, t1 + 0.15, last, after, 1.0, side])
		else:
			(spans[who] as Array).append([start, t1 + 0.15, last, beats, 1.0, side])


# The last word [param who] says between [param t0] and [param t1] ({} for none).
static func _last_word(words: Array, who: String, t0: float, t1: float) -> Dictionary:
	var out := {}
	for w: Dictionary in words:
		var b := float(w.get("t0", 0.0))
		if Speech.key_of(String(w.get("speaker", ""))) == who and b >= t0 - 0.01 and b <= t1 + 0.01:
			out = w
	return out


# A paper doll's keys from its [param list] of spans (`[t0, t1, pose, beats, mix, side]`) over its stance: each joint
# (`NAME.bone.JOINT`), its hands' drawings and where each is put, its beats and stirs.
static func _doll_keys(out: Dictionary, n: String, list: Array, body: Dictionary, seed: int) -> void:
	var shape: Dictionary = body.get("shape", {})
	var r := _rng(seed, n, "stance")
	var stance := String(DOLL_STANCES[r.randi() % DOLL_STANCES.size()])
	var foot := "l" if r.randf() < 0.5 else "r"
	list.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var rests: Array = body["rests"] if body.get("rests") is Array and not (body["rests"] as Array).is_empty() \
		else _doll_rests(n)
	var rest: Array = rests[0]
	# the holds, each [t, pose, side, beats, mix, stance's side, rest ([pose, side], or none)], from its start until the next
	var holds: Array = [[0.0, stance, foot, [], 1.0, foot, rest]]
	for sp: Array in list:
		var s0 := float(sp[0])
		var s1 := float(sp[1])
		var popped: Array = []
		var last: Array = holds.back()
		# a gesture beginning as the last one eases back goes on from it
		if holds.size() > 1 and String(last[1]) == stance and s0 < float(last[0]) + DOLL_GAP:
			popped = holds.pop_back()
			last = holds.back()
		s0 = maxf(s0, float(last[0]) + DOLL_GAP)
		if s1 - s0 < DOLL_GAP:
			if not popped.is_empty():
				holds.append(popped)
			continue
		if String(sp[2]) != "recoil" and r.randf() < DOLL_SHIFT:
			foot = "r" if foot == "l" else "l"
		holds.append([s0, String(sp[2]), String(sp[5]), sp[3], float(sp[4]), foot, rest])
		if String(sp[2]) != "recoil" and rests.size() > 1 and r.randf() < DOLL_REST_CHANGE:
			rest = rests[1] if rest == rests[0] else rests[0]
		holds.append([s1, stance, foot, [], 1.0, foot, rest])
	# each hold's turns and how much of each piece shows: its stance's, its rest's over them (only a kept arm's under a
	# gesture), and its gesture's over those (part of it where its mix is less)
	var turns: Array = []
	var nears: Array = []
	var joints := {}
	var near_joints := {}
	for h: Array in holds:
		var a := DollBody.angles(stance, String(h[5]), shape)
		var nr := DollBody.nears(stance, String(h[5]))
		var gesture := String(h[1]) != stance
		var kept := _kept_arms(h, stance)
		var rp: Array = h[6]
		if not rp.is_empty():
			var ra := DollBody.angles(String(rp[0]), String(rp[1]), shape)
			var rn := DollBody.nears(String(rp[0]), String(rp[1]))
			for j: Variant in ra:
				if not gesture or kept.has(_arm_of(String(j))):
					a[j] = ra[j]
			for j: Variant in rn:
				if not gesture or kept.has(_arm_of(String(j))):
					nr[j] = rn[j]
		if gesture:
			var g := DollBody.angles(String(h[1]), String(h[2]), shape)
			for j: Variant in g:
				if not kept.has(_arm_of(String(j))):
					a[j] = lerpf(float(a.get(j, 0.0)), float(g[j]), float(h[4]))
			var gn := DollBody.nears(String(h[1]), String(h[2]))
			for j: Variant in gn:
				if not kept.has(_arm_of(String(j))):
					nr[j] = lerpf(float(nr.get(j, CartoonKeys.NEAR_REST)), float(gn[j]), float(h[4]))
		turns.append(a)
		nears.append(nr)
		for j: Variant in a:
			joints[j] = true
		for j: Variant in nr:
			near_joints[j] = true
	for j: Variant in joints:
		var lag := float(DollBody.joint(String(j), "lag", 0.0))
		var keys: Array = [{"t": 0.0, "v": float((turns[0] as Dictionary).get(j, 0.0))}]
		for i in range(1, holds.size()):
			var a := float((turns[i - 1] as Dictionary).get(j, 0.0))
			var b := float((turns[i] as Dictionary).get(j, 0.0))
			if absf(b - a) < 0.05:
				continue
			var t := float((holds[i] as Array)[0])
			var back := String((holds[i] as Array)[1]) == stance
			if back:
				keys.append_array([{"t": t + lag * 1.5, "v": a}, {"t": t + lag * 1.5 + DOLL_SETTLE, "v": b, "ease": "smoother"}])
			elif lag == 0.0 and absf(b - a) > 2.0:
				# the body draws back before it throws itself into the gesture
				keys.append_array([{"t": t - DOLL_WIND, "v": a}, {"t": t, "v": a - (b - a) * DOLL_ANTICIPATE, "ease": "smooth"},
					{"t": t + DOLL_MOVE, "v": b, "ease": ["spring", DOLL_OVERSHOOT, 1.0]}])
			else:
				keys.append_array([{"t": t + lag, "v": a},
					{"t": t + lag + DOLL_MOVE, "v": b, "ease": ["spring", DOLL_OVERSHOOT, 1.0]}])
		out["%s.bone.%s" % [n, j]] = keys
	# a piece coming toward the camera shortened as its joint turns, without overshooting
	for j: Variant in near_joints:
		var lag := float(DollBody.joint(String(j), "lag", 0.0))
		var keys: Array = [{"t": 0.0, "v": float((nears[0] as Dictionary).get(j, CartoonKeys.NEAR_REST))}]
		for i in range(1, holds.size()):
			var a := float((nears[i - 1] as Dictionary).get(j, CartoonKeys.NEAR_REST))
			var b := float((nears[i] as Dictionary).get(j, CartoonKeys.NEAR_REST))
			if absf(b - a) < 0.005:
				continue
			var t := float((holds[i] as Array)[0])
			var back := String((holds[i] as Array)[1]) == stance
			var t0 := t + lag * (1.5 if back else 1.0)
			keys.append_array([{"t": t0, "v": a}, {"t": t0 + (DOLL_SETTLE if back else DOLL_MOVE), "v": b, "ease": "smoother"}])
		out["%s.near.%s" % [n, j]] = keys
	# its hands' drawings, changed halfway through each move
	var hand_lag := float(DollBody.joint("hand_l", "lag", 0.0))
	for hand: String in ["hand_l", "hand_r"]:
		var keys: Array = []
		var was := ""
		for i in holds.size():
			var by := _hand_by(holds[i], hand, stance)
			var v := String(DollBody.hands(String(by[0]), String(by[1])).get(hand, "relaxed")) if not by.is_empty() else "relaxed"
			if v != was:
				keys.append({"t": 0.0 if i == 0 else float((holds[i] as Array)[0]) + hand_lag + DOLL_MOVE * 0.4, "v": v})
				was = v
		out["%s.draw.%s" % [n, hand]] = keys
	# where each hand is put, by intent: its arm layered for it as the hand passes halfway
	for hand: String in ["hand_l", "hand_r"]:
		var keys: Array = []
		var was := ""
		for i in holds.size():
			var by := _hand_by(holds[i], hand, stance)
			var v := String(DollBody.intents(String(by[0]), String(by[1])).get(hand, CartoonKeys.AT_REST)) \
				if not by.is_empty() else CartoonKeys.AT_REST
			if v != was:
				keys.append({"t": 0.0 if i == 0 else float((holds[i] as Array)[0]) + DOLL_MOVE * 0.5, "v": v})
				was = v
		out["%s.at.%s" % [n, hand]] = keys
	# the pose each hold shows, for a puppet held in key poses: its gesture, else its rest, else its stance - named a moment
	# into the move, where a drawing held would change
	var shown: Array = []
	var was := ""
	for i in holds.size():
		var h: Array = holds[i]
		var rp: Array = h[6]
		var v := String(h[1])
		if v == stance and not rp.is_empty():
			v = String(rp[0])
		if v != was:
			shown.append({"t": 0.0 if i == 0 else float(h[0]) + DOLL_MOVE * (0.6 if String(h[1]) == stance else 0.3), "v": v})
			was = v
	out[n + ".pose"] = shown
	# a beat on its long words, and what keeps moving in a pose held
	var beat: Array = []
	var stir_keys := {}
	for i in range(1, holds.size()):
		var h: Array = holds[i]
		var t := float(h[0])
		var end := float((holds[i + 1] as Array)[0]) if i + 1 < holds.size() else t + 2.0
		var fore := "forearm_" + String(h[2])
		for b: float in (h[3] as Array):
			var v := -signf(float((turns[i] as Dictionary).get(fore, 0.0))) * DOLL_BEAT
			beat.append_array([{"t": b, "v": 0.0, "j": fore}, {"t": b + 0.12, "v": v, "ease": "out_quad", "j": fore},
				{"t": b + 0.4, "v": 0.0, "ease": "smooth", "j": fore}])
		var st := DollBody.stir(String(h[1]), String(h[2]))
		if st.is_empty() or float(h[4]) < 0.5:
			continue
		var j := String(st["joint"])
		var half := 0.5 / maxf(0.1, float(st.get("rate", 2.0)))
		var amp := float(st.get("amp", 0.0))
		var keys: Array = stir_keys.get(j, [{"t": 0.0, "v": 0.0}])
		var k := t + float(DollBody.joint(j, "lag", 0.0)) + DOLL_MOVE + 0.1
		keys.append({"t": k, "v": 0.0})
		var sign := 1.0
		while k + half < end - 0.1:
			k += half
			keys.append({"t": k, "v": amp * sign, "ease": "smooth"})
			sign = -sign
		keys.append({"t": minf(k + half, end), "v": 0.0, "ease": "smooth"})
		stir_keys[j] = keys
	var beats := {}
	for e: Dictionary in beat:
		var j := String(e["j"])
		if not beats.has(j):
			beats[j] = [{"t": 0.0, "v": 0.0}]
		var k := e.duplicate()
		k.erase("j")
		(beats[j] as Array).append(k)
	for j: Variant in beats:
		out["%s.bone.%s+beat" % [n, j]] = beats[j]
	for j: Variant in stir_keys:
		out["%s.bone.%s+stir" % [n, j]] = stir_keys[j]


# A blink every few seconds for each (`NAME.eyes`), on its own beat.
# Where each one's eyes look ([member CartoonKeys.Pose.look]): up while it thinks before an answer after a long pause, else at
# whoever it faces. An acting track says the rest ([Acting]).
static func _looks(out: Dictionary, placed: Dictionary, lines: Array) -> void:
	var looks := {}
	for i in range(1, lines.size()):
		var d: Dictionary = lines[i]
		var who := String(d["who"])
		var from := float((lines[i - 1] as Dictionary)["t1"]) + 0.3
		if not placed.has(who) or float(d["t0"]) - float((lines[i - 1] as Dictionary)["t1"]) < CONSIDER:
			continue
		if not looks.has(who):
			looks[who] = [{"t": 0.0, "v": ""}]
		(looks[who] as Array).append_array([{"t": from, "v": "up"}, {"t": float(d["t0"]) - 0.1, "v": ""}])
	for who: String in looks:
		out[who + ".look"] = looks[who]


static func _blinks(out: Dictionary, cast: PackedStringArray, length: float, seed: int) -> void:
	for n in cast:
		var r := _rng(seed, n, "blink")
		var keys: Array = [{"t": 0.0, "v": 0.0}]
		var t := r.randf_range(0.5, BLINK_EVERY[1])
		while t < length:
			keys.append_array(_blink(t))
			t += maxf(BLINK_APART, r.randf_range(BLINK_EVERY[0], BLINK_EVERY[1]))
		out[n + ".eyes"] = keys


# One blink from [param t]: shut in a drawing, held one, open over two.
static func _blink(t: float) -> Array:
	return [{"t": t, "v": 0.0}, {"t": t + 0.04, "v": 1.0, "ease": "linear"}, {"t": t + 0.13, "v": 1.0},
		{"t": t + 0.25, "v": 0.0, "ease": "linear"}]


# The camera on the shots [Coverage] gives, with the script's [param marked] laid over them ([method Coverage.marked]): each a
# cut (two keys at one time) and a slow drift while it is up; a close with its speaker a third in from the side behind them.
static func _camera(out: Dictionary, placed: Dictionary, lines: Array, length: float, bodies: Dictionary, shape: float,
		marked: Array) -> void:
	var shown := PackedStringArray(placed.keys())
	var shots: Array = Coverage.marked(Coverage.shots(shown, lines, 0.0, INF), marked, lines)
	var mid := _mid(placed)
	var cx: Array = []
	var cy: Array = []
	var zoom: Array = []
	for i in shots.size():
		var s: Dictionary = shots[i]
		var t0 := float(s["at"])
		var t1 := float((shots[i + 1] as Dictionary)["at"]) if i + 1 < shots.size() else length
		var on := String(s["on"])
		var x := mid
		var y := 0.5
		var z0 := 1.0
		var z1 := OPEN_PUSH if i == 0 else 1.0
		if i > 0 and on.is_empty():
			z0 = GROUP_PULL
		if placed.has(on):
			var p: Dictionary = placed[on]
			var px := float(p["x"])
			var top := float(p["ground"]) - float(p["height"])
			var chin := float((bodies.get(on, {}) as Dictionary).get("chin", CHIN)) if bodies.get(on) is Dictionary else CHIN
			z0 = clampf(chin * float(p["height"]) + CHIN_ROOM + HEADROOM, CLOSE, CLOSE_MOST)
			z1 = z0 * CLOSE_PUSH
			y = top - HEADROOM + z0 * 0.5
			var to := 1.0 if _toward(px, _others_mid(placed, on, px)) == "right" else -1.0
			x = px + to * z0 * shape * (0.5 - THIRD)
		cx.append_array([{"t": t0, "v": x}, {"t": t1, "v": x}])
		cy.append_array([{"t": t0, "v": y}, {"t": t1, "v": y}])
		zoom.append_array([{"t": t0, "v": z0}, {"t": t1, "v": z1, "ease": "smooth"}])
	out["camera.x"] = cx
	out["camera.y"] = cy
	out["camera.zoom"] = zoom


# How far into pose [param pose] the body of [param who] goes ([param bodies]' `reach`): wholly where it is not known.
static func _reach(bodies: Dictionary, who: String, pose: String) -> float:
	var body: Variant = bodies.get(who)
	if not (body is Dictionary) or not ((body as Dictionary).get("reach") is Dictionary):
		return 1.0
	return float(((body as Dictionary)["reach"] as Dictionary).get(pose, 1.0))


# Which way one at [param x] faces to look toward [param at].
static func _toward(x: float, at: float) -> String:
	return "right" if at >= x else "left"


# A paper doll's two resting habits by its name, each [pose, side] (or none, its arms down): always the same for one name.
## Every pose the keys may hold a paper doll called [param n] in: its stances, its own two rests, the habits and its gestures -
## what a bank of its key poses is painted with to be played by them ([PoseMaker]).
static func doll_poses(n: String) -> PackedStringArray:
	var out := PackedStringArray()
	for q: Variant in DOLL_STANCES + DOLL_HABITS + DOLL_GESTURES:
		if not out.has(String(q)):
			out.append(String(q))
	for r: Array in _doll_rests(n):
		if not r.is_empty() and not out.has(String(r[0])):
			out.append(String(r[0]))
	return out


static func _doll_rests(n: String) -> Array:
	var r := _rng(0, n, "rest")
	var pool: Array = DOLL_RESTS.duplicate()
	var out: Array = []
	for i in 2:
		var p := String(pool.pop_at(r.randi() % pool.size()))
		out.append([] if p.is_empty() else [p, "l" if r.randf() < 0.5 else "r"])
	return out


# Which arm joint [param j] is of ("l", "r"), or "" for none.
static func _arm_of(j: String) -> String:
	if j.begins_with("upper_arm_") or j.begins_with("forearm_") or j.begins_with("hand_"):
		return j.right(1)
	return ""


# The arms hold [param h] keeps in its rest under its gesture: `{side: true}`, each one the rest does something with, the
# gesture nothing, and the rest one that keeps ([method DollBody.keeps]).
static func _kept_arms(h: Array, stance: String) -> Dictionary:
	var rp: Array = h[6]
	if String(h[1]) == stance or rp.is_empty() or not DollBody.keeps(String(rp[0])):
		return {}
	var busy := DollBody.uses(String(h[1]), String(h[2]))
	var out := {}
	for hand: Variant in DollBody.uses(String(rp[0]), String(rp[1])):
		if not busy.has(hand):
			out[String(hand).right(1)] = true
	return out


# Which pose says what hand [param hand] does in hold [param h] ([pose, side]): its rest at rest or where it keeps that hand,
# else its gesture where it is more than half in it; [] for neither (the hand relaxed at its side).
static func _hand_by(h: Array, hand: String, stance: String) -> Array:
	var rp: Array = h[6]
	if String(h[1]) == stance:
		return rp
	if _kept_arms(h, stance).has(hand.right(1)):
		return rp
	return [h[1], h[2]] if float(h[4]) >= 0.5 else []


# Where [param placed] stand on average; the middle of the set where nobody does.
static func _mid(placed: Dictionary) -> float:
	if placed.is_empty():
		return 0.5
	var sum := 0.0
	for n: String in placed:
		sum += float((placed[n] as Dictionary)["x"])
	return sum / float(placed.size())


# Where the rest of [param placed] stand on average, but [param n] (at [param x]); its own place where it is alone.
static func _others_mid(placed: Dictionary, n: String, x: float) -> float:
	var sum := 0.0
	var k := 0
	for o: String in placed:
		if o != n:
			sum += float((placed[o] as Dictionary)["x"])
			k += 1
	return sum / float(k) if k > 0 else x + 0.1


static func _rng(seed: int, who: String, what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("cartoon-motion|%d|%s|%s" % [seed, who, what])
	return r

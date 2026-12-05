extends RefCounted
class_name CartoonMotion

## CartoonMotion - a voiced cartoon's keys ([CartoonKeys]) written from its cast and what its voices say
## (next/animation_study.md): each a generator writing its own channels, so an author's key replaces one of them and leaves
## the rest ([method CartoonKeys.merged]). A pure function of the cast, the words and phones heard, the set and a seed.
##
## - BLOCKING ([method blocking]): the cast in a row across the set, every other one a step back (higher, smaller, drawn
##   behind), so they overlap as a group shot stages them; framed from the waist up, their feet below the frame.
## - LOOKS: a speaker faces us; those listening turn to them a beat after their line begins ([constant TURN_AFTER]), each on
##   their own beat, and back to us once the talk has stopped ([constant BACK_AFTER]). Every turn is a blink, and its chin dips
##   and settles after it.
## - LIPS: each mouth as far open as its voice's phones hold the jaw ([method Speech.mouth]), [constant LEAD] ahead of the sound,
##   as drawn mouths lead what is heard.
## - ACCENTS: a speaker's head tilts at the start of a line and settles past where it was going (a spring), leans toward who
##   they talk to, and tilts a little on a long word, no oftener than [constant NOD_EVERY].
## - BREATH AND BLINKS: a slow rise and fall each, on its own phase; a blink every few seconds ([constant BLINK_EVERY]).
## - THE CAMERA covers the talk as [Coverage] says: the group, or close on whoever says a line, each shot a cut (two keys at one
##   time) drifting slowly while it is up - the opening pushed in, the group pulled back, a close pushed in.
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
## How long after a line begins a listener turns to its speaker (s), the least and the most.
const TURN_AFTER := [0.18, 0.5]
## How long after the talk stops everyone turns back to us (s); and the least a turn is held before the next.
const BACK_AFTER := 1.1
const TURN_HOLD := 0.5
## How far a head tilts at a line's start (degrees), and on a long word; and how soon after one it may tilt again (s).
const ACCENT := 4.0
const NOD := 2.0
const NOD_EVERY := 1.2
## A word long enough to tilt on (s).
const LONG_WORD := 0.34
## How far a speaker leans toward who they talk to (degrees).
const LEAN := 1.5
## A breath's length (s), the least and the most; and how high it lifts, a share of the height.
const BREATH := [3.2, 4.4]
const BREATH_HIGH := 0.004
## How long between blinks (s), the least and the most; and the least between two.
const BLINK_EVERY := [2.4, 6.0]
const BLINK_APART := 0.6
## How much of the set's height a close shot frames at least, how much room over a head, and how far off the middle its
## speaker stands (the room left on the side of who they talk to).
const CLOSE := 0.5
const HEADROOM := 0.06
## A close holds its speaker's face down to the chin and a little under it ([method KeyPuppet.chin_of]), as wide as it must
## to (at most CLOSE_MOST); a face not known ends CHIN of the way down.
const CHIN := 0.3
const CHIN_ROOM := 0.06
const CLOSE_MOST := 0.85
const LOOK_ROOM := 0.06
## How far each shot drifts while it is up: the opening pushed in, the group pulled back, a close pushed in (zoom times).
const OPEN_PUSH := 0.94
const GROUP_PULL := 0.95
const CLOSE_PUSH := 0.96
## How long the show runs past its last word (s).
const TAIL := 2.0


## The channels of a cartoon of [param cast] (names, as [method Speech.key_of] has them) on set [param set_name], from the
## words ([code][{text, t0, t1, speaker}][/code]) and phones heard, rolled from [param seed]. [param chins]: how far down each
## one's face ends, a share of its height ([method KeyPuppet.chin_of]), so a close holds it; [constant CHIN] where it is not
## known.
static func made(cast: PackedStringArray, words: Array, phones: Array, set_name: String, seed: int, chins := {}) -> Dictionary:
	var speech := Speech.new()
	speech.take(words, phones)
	var lines: Array = speech.lines()
	var length := TAIL
	for w: Variant in words:
		length = maxf(length, float((w as Dictionary).get("t1", 0.0)) + TAIL)
	var out := {"set": [{"t": 0.0, "v": set_name}]}
	var placed := blocking(cast, seed)
	for n: String in placed:
		var p: Dictionary = placed[n]
		for prop: String in ["x", "ground", "depth", "height"]:
			out["%s.%s" % [n, prop]] = [{"t": 0.0, "v": p[prop]}]
	_looks(out, placed, lines, seed)
	_lips(out, cast, speech, length)
	_accents(out, placed, lines, words, seed)
	_breaths(out, cast, length, seed)
	_blinks(out, cast, length, seed)
	_camera(out, placed, lines, length, chins)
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


# Who faces whom, as `NAME.drawing` and `NAME.facing`; a blink and a chin's dip at each turn (`NAME.eyes+turn`,
# `NAME.bone.head+turn`).
static func _looks(out: Dictionary, placed: Dictionary, lines: Array, seed: int) -> void:
	var mid := 0.0
	for n: String in placed:
		mid += float((placed[n] as Dictionary)["x"]) / float(placed.size())
	var turns := {}                     # name -> [[t, drawing, facing]]
	for n: String in placed:
		turns[n] = [[0.0, "front", _toward(float((placed[n] as Dictionary)["x"]), mid)]]
	for i in lines.size():
		var d: Dictionary = lines[i]
		var who := String(d["who"])
		var t0 := float(d["t0"])
		var t1 := float(d["t1"])
		for n: String in placed:
			var x := float((placed[n] as Dictionary)["x"])
			var r := _rng(seed, n, "turn%d" % i)
			if n == who:
				(turns[n] as Array).append([t0 - 0.15, "front", _toward(x, _others_mid(placed, n, x))])
			elif placed.has(who):
				(turns[n] as Array).append([t0 + r.randf_range(TURN_AFTER[0], TURN_AFTER[1]), "side",
					_toward(x, float((placed[who] as Dictionary)["x"]))])
			else:
				(turns[n] as Array).append([t0 + r.randf_range(TURN_AFTER[0], TURN_AFTER[1]), "front", _toward(x, mid)])
		var next := float((lines[i + 1] as Dictionary)["t0"]) if i + 1 < lines.size() else INF
		if next - t1 > BACK_AFTER:
			for n: String in placed:
				var r := _rng(seed, n, "back%d" % i)
				(turns[n] as Array).append([t1 + BACK_AFTER * r.randf_range(0.7, 1.2), "front",
					_toward(float((placed[n] as Dictionary)["x"]), mid)])
	for n: String in turns:
		var list: Array = turns[n]
		list.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		# a turn too soon after the last is where that one turns to: no drawing held for less than TURN_HOLD
		var kept: Array = []
		for e: Array in list:
			var t := maxf(0.0, float(e[0]))
			if not kept.is_empty() and t - float((kept.back() as Array)[0]) < TURN_HOLD and kept.size() > 1:
				(kept.back() as Array)[1] = e[1]
				(kept.back() as Array)[2] = e[2]
			elif kept.is_empty() or String(e[1]) != String((kept.back() as Array)[1]) \
					or String(e[2]) != String((kept.back() as Array)[2]):
				kept.append([t, e[1], e[2]])
		var drawing: Array = []
		var facing: Array = []
		var blinks: Array = []
		var dips: Array = []
		var was := ["", ""]
		for e: Array in kept:
			var t := float(e[0])
			if String(e[1]) == was[0] and String(e[2]) == was[1]:
				continue
			if not String(was[0]).is_empty():
				blinks.append_array(_blink(t - 0.04))
				dips.append_array([{"t": t, "v": 0.0}, {"t": t + 0.1, "v": 3.0, "ease": "out_quad"},
					{"t": t + TURN_HOLD, "v": 0.0, "ease": ["spring", 0.3, 1.0]}])
			drawing.append({"t": t, "v": String(e[1])})
			facing.append({"t": t, "v": String(e[2])})
			was = [String(e[1]), String(e[2])]
		out[n + ".drawing"] = drawing
		out[n + ".facing"] = facing
		if not blinks.is_empty():
			out[n + ".eyes+turn"] = blinks
			out[n + ".bone.head+turn"] = dips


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
	for w: Variant in words:
		var wd: Dictionary = w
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


# A slow rise and fall for each (`NAME.bob+breath`), on its own phase and pace.
static func _breaths(out: Dictionary, cast: PackedStringArray, length: float, seed: int) -> void:
	for n in cast:
		var r := _rng(seed, n, "breath")
		var half := r.randf_range(BREATH[0], BREATH[1]) * 0.5
		var t := -r.randf() * half
		var up := r.randf() < 0.5
		var keys: Array = []
		while t < length + half:
			keys.append({"t": t, "v": BREATH_HIGH if up else 0.0})
			up = not up
			t += half
		out[n + ".bob+breath"] = keys


# A blink every few seconds for each (`NAME.eyes`), on its own beat.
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


# The camera on the shots [Coverage] gives: each a cut (two keys at one time) and a slow drift while it is up.
static func _camera(out: Dictionary, placed: Dictionary, lines: Array, length: float, chins: Dictionary) -> void:
	var shown := PackedStringArray(placed.keys())
	var shots: Array = Coverage.shots(shown, lines, 0.0, INF)
	var mid := 0.0
	for n: String in placed:
		mid += float((placed[n] as Dictionary)["x"]) / maxf(1.0, float(placed.size()))
	if placed.is_empty():
		mid = 0.5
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
			x = px + LOOK_ROOM * (1.0 if _toward(px, _others_mid(placed, on, px)) == "right" else -1.0)
			var top := float(p["ground"]) - float(p["height"])
			z0 = clampf(float(chins.get(on, CHIN)) * float(p["height"]) + CHIN_ROOM + HEADROOM, CLOSE, CLOSE_MOST)
			z1 = z0 * CLOSE_PUSH
			y = top - HEADROOM + z0 * 0.5
		cx.append_array([{"t": t0, "v": x}, {"t": t1, "v": x}])
		cy.append_array([{"t": t0, "v": y}, {"t": t1, "v": y}])
		zoom.append_array([{"t": t0, "v": z0}, {"t": t1, "v": z1, "ease": "smooth"}])
	out["camera.x"] = cx
	out["camera.y"] = cy
	out["camera.zoom"] = zoom


# Which way one at [param x] faces to look toward [param at].
static func _toward(x: float, at: float) -> String:
	return "right" if at >= x else "left"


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

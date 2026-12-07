extends RefCounted
class_name VerbLaws

## VerbLaws - the laws a hand's verbs move by, as data (next/formats_as_data.md, step 2): each law a row of named terms, each term
## a formula ([Formula]) of the act's time and what the verb sets, that may name the terms before it; a law's last terms are what
## it moves - `u` (along a stroke, m), `w` (across it, m), `press` (N) and `on` (0 off the surface to 1 on it). Closed in time:
## every moment is worked out from the time alone, never stepped from the moment before, so a render, a scrub and a picture of
## one moment agree, and a new law is a row of formulas, never code ([constant LAWS]). Taps are a schedule of their own, each
## roll drawn from its own number ([method taps]).
##
## The names a law's formulas start with: `t` (seconds into the act), `d` (its length), `s` (its seed's number), `pace0` and
## `pace1` (cycles a second as it begins and as it ends), `reach` (half a stroke, m), `arc` (how far a stroke bows out, m),
## `press0` and `press1` (N as it begins and as it ends), `lead` and `tail` (seconds it takes to land and to lift), `ramp`
## (seconds its pace and pressure ease over), `open` (1 for an act with no end: it never lifts), `breaks` (hesitations and
## re-grips a second: each 8 seconds may have one, at its own moment, drawn from the block's number), and `swell` and `swell_hz`
## (how far the pressure rises and falls round where it is, a share, and how often, cycles a second: a hand leaning in and easing
## off in slow waves, each its own length).
##
## THE VERBS ARE ROWS TOO ([constant VERBS]: rub, brush, scratch, tap, scrape, knock, cup, show, swirl), each naming its law and
## setting its numbers, with every word an act's mark may say of one - its side round the microphone, hand, pace, pressure and how
## the pressure goes over the act, pattern and tool ([constant SIDES], [constant PACES], [constant PRESSES], [constant
## PRESS_WAYS], [constant PATTERNS], [constant TOOLS]; [method vocabulary]) - and where on a surface a stroke goes ([method
## stroke_opts], [method dir_at], [method tangents]). What the verbs are done to is a set's, never these rows'. Each verb says
## about how loud it is at its own pace and pressure (`loud`, dB over a rub), and [method loudness] how loud an act of it is: what
## a reader is held to so its voice is never buried under its hands.
##
## Test: tests/studio/studio_script_check.gd (the hands' acts made by these), tests/motion/motion_units_check.gd.

## Each law's terms, in order: `[name, formula]`.
const LAWS := {
	"strokes": {"label": "Strokes", "blurb": "Back and forth over a surface: out along the stroke, back bowed the other way; each cycle its own length and bow, the pace easing from where it begins to where it ends and drifting, pressing hardest where it goes quickest.",
		"terms": [
			["x", "t / ramp"],
			["eased", "clamp(x, 0, 1) ^ 3 - clamp(x, 0, 1) ^ 4 / 2 + max(x - 1, 0)"],
			["blk", "floor(t / 8)"],
			["has", "step(1 - breaks * 8, 0.5 + 0.5 * noise(blk * 5.17 + s + 50))"],
			["regrip", "step(0.6, 0.5 + 0.5 * noise(blk * 3.71 + s + 53))"],
			["te", "blk * 8 + 1.5 + 5 * (0.5 + 0.5 * noise(blk * 4.13 + s + 51))"],
			["du", "0.3 + 0.3 * (0.5 + 0.5 * noise(blk * 6.29 + s + 52))"],
			["kk", "clamp((t - te) / du, 0, 1)"],
			["held", "has * du * (0.94 - 0.34 * regrip) * (kk / 2 - sin(tau * kk) / (4 * pi))"],
			["ph", "pace0 * t + (pace1 - pace0) * ramp * eased + 0.5 * noise(t * 0.13 + s) + 0.25 * noise(t * 0.41 + s + 9) - pace0 * held"],
			["c", "floor(ph)"],
			["fr", "fract(ph)"],
			["k", "smoothstep(0, 1, fr)"],
			["a", "reach * (1 + 0.22 * lerp(noise((c) * 7.31 + s), noise((c + 1) * 7.31 + s), k))"],
			["b", "arc * (1 + 0.4 * lerp(noise((c + 40) * 7.31 + s), noise((c + 41) * 7.31 + s), k))"],
			["r", "0.54 + 0.05 * lerp(noise((c + 80) * 7.31 + s), noise((c + 81) * 7.31 + s), k)"],
			["out", "1 - step(r, fr)"],
			["th", "out * pi * fr / r + (1 - out) * (pi + pi * (fr - r) / (1 - r))"],
			["land", "smoothstep(0, lead, t) * (open + (1 - open) * smoothstep(0, tail, d - t)) * (1 - has * regrip * sin(pi * kk) ^ 2)"],
			["u", "0 - cos(th) * a + 0.004 * noise(t * 0.15 + s + 3) + 0.00005 * noise(t * 9 + s)"],
			["w", "sin(th) * b * (out + (1 - out) * 0.6) + 0.004 * noise(t * 0.17 + s + 4)"],
			["share", "max(sin(th), 0) - 0.25 * max(0 - sin(th), 0)"],
			["wave", "1 + swell * sin(tau * (swell_hz * t + 0.6 * noise(t * 0.07 + s + 61)))"],
			["press",
				"lerp(press0, press1, smoothstep(0, 1, x)) * (0.9 + 0.22 * share) * (1 + 0.03 * noise(t * 0.8 + s + 5)) * wave * land"],
			["on", "land"],
		]},
	"circles": {"label": "Circles", "blurb": "Round and round over a surface instead of back and forth: each turn an ellipse its own shape, the whole slowly tilting, pressing hardest across the turn.",
		"terms": [
			["x", "t / ramp"],
			["eased", "clamp(x, 0, 1) ^ 3 - clamp(x, 0, 1) ^ 4 / 2 + max(x - 1, 0)"],
			["ph", "pace0 * t + (pace1 - pace0) * ramp * eased + 0.5 * noise(t * 0.13 + s)"],
			["c", "floor(ph)"],
			["k", "smoothstep(0, 1, fract(ph))"],
			["a", "reach * (1 + 0.22 * lerp(noise((c) * 7.31 + s), noise((c + 1) * 7.31 + s), k))"],
			["e", "0.78 + 0.08 * lerp(noise((c + 120) * 7.31 + s), noise((c + 121) * 7.31 + s), k)"],
			["th", "tau * ph"],
			["tilt", "0.4 * noise(t * 0.11 + s + 17)"],
			["cu", "cos(th) * a"],
			["cw", "sin(th) * a * e"],
			["land", "smoothstep(0, lead, t) * (open + (1 - open) * smoothstep(0, tail, d - t))"],
			["u", "cu * cos(tilt) - cw * sin(tilt) + 0.004 * noise(t * 0.15 + s + 3)"],
			["w", "cu * sin(tilt) + cw * cos(tilt) + 0.004 * noise(t * 0.17 + s + 4)"],
			["wave", "1 + swell * sin(tau * (swell_hz * t + 0.6 * noise(t * 0.07 + s + 61)))"],
			["press", "lerp(press0, press1, smoothstep(0, 1, x)) * (0.9 + 0.22 * abs(sin(th))) * wave * land"],
			["on", "land"],
		]},
}
## The names every law's formulas start with.
const NAMES := ["t", "d", "s", "pace0", "pace1", "reach", "arc", "press0", "press1", "lead", "tail", "ramp", "open", "breaks",
	"swell", "swell_hz"]
## How often a law is worked out a second; what it moves is drawn between those moments on a smooth curve at [constant
## Gesture.RATE].
const RATE := 60.0



# --- the verbs: what a hand does, and the words a mark may say of it -----------------------------------------------------

## What an act does. `things` what it can be done to (the first its own), `tool` what does it (a material of the hands' sound set,
## data/sounds/hands.json), `secs` how long it takes when its mark gives none, and the motion it is made of: its `strokes` (their
## pace in cycles a second, half a stroke `reach` in m, how hard `press` in N) or its `taps` (taps a second in a roll `rate`, the
## most in a roll `group`, the rest between rolls `gap` in s, the speed landing `speed` in m/s, how far off between rolls `hover`
## in m) - each moved by its `law` ([constant LAWS]; the circles pattern by `circles`). Laid by the layer of the kind of thing it
## is done to: its own way where it names one (`lays`, a function of that layer), unless the thing is one of the kinds it names in
## `not_on`; else that layer's `on`.
const VERBS := {
	"rub": {"label": "Rub", "blurb": "Fingertips rubbed over it: on the windscreen a deep, soft sweep that rises and roughens as they go faster; on a hard thing its grain under a soft fingertip.",
		"tool": "skin", "secs": 14.0, "law": "strokes", "strokes": {"pace": 1.5, "reach": 0.024, "press": 1.1}, "loud": 0.0},
	"brush": {"label": "Brush", "blurb": "The powder brush swept over it: on the windscreen a soft, airy swish and crackle; on the camera's lens, quiet and far from the microphone.",
		"tool": "bristle", "secs": 14.0, "law": "strokes", "strokes": {"pace": 1.1, "reach": 0.03, "press": 1.0},
		"lays": "brush", "not_on": ["pair"], "loud": -4.0},
	"scratch": {"label": "Scratch", "blurb": "Fingernails scratched over it in short strokes: on the windscreen a crisp crackle over a deep rumble; on a hard thing a bright scratch that rings it. Slow and soft, it is a gentle, sustained crackle; quick and firm, a dense, loud one.",
		"tool": "nail", "secs": 10.0, "law": "strokes", "strokes": {"pace": 2.2, "reach": 0.011, "press": 0.9}, "loud": 5.0},
	"tap": {"label": "Tap", "blurb": "Tapped in rolls of two to five with rests between: a nail's click and what the thing rings with - the camera's hollow plastic, the microphone's metal body, a wooden block; on the windscreen a soft thump.",
		"tool": "nail", "secs": 8.0, "law": "taps", "taps": {"rate": 6.5, "group": 4, "gap": 0.55, "speed": 0.38},
			"lays": "tap", "loud": 1.0},
	"scrape": {"label": "Scrape", "blurb": "One wooden block slid along the other: a rasp that rises with the speed, and a creak where it goes slow and presses hard.",
		"tool": "wood", "secs": 12.0, "law": "strokes", "strokes": {"pace": 1.0, "reach": 0.035, "press": 1.4},
			"lays": "scrape", "loud": 4.0},
	"knock": {"label": "Knock",
		"blurb": "The two wooden blocks struck together in rolls: a dry, quick knock, deep this close to the microphone.",
		"tool": "wood", "secs": 8.0, "law": "taps", "taps": {"rate": 4.5, "group": 3, "gap": 0.55, "speed": 0.45, "hover": 0.03},
		"lays": "knock", "loud": 7.0},
	"cup": {"label": "Cup",
		"blurb": "Both hands closed round the windscreen, squeezing and turning: a deep pressure rumble in both ears at once.",
		"tool": "skin", "secs": 12.0, "law": "strokes", "strokes": {"pace": 0.45, "reach": 0.012, "press": 2.6}, "lays": "cup",
		"loud": 3.0},
	"show": {"label": "Show",
		"blurb": "A thing brought out from beside you and held up in view, turned slowly in the light, then put back: silent, for the eye.",
		"tool": "skin", "secs": 8.0, "law": "strokes", "strokes": {"pace": 0.5, "reach": 0.01, "press": 0.0}, "lays": "show",
		"loud": -20.0, "holds": true},
	"swirl": {"label": "Swirl",
		"blurb": "A thing brought out and swirled in small circles in the hand, so what is in it swirls and sloshes: slow, a lazy turn; quick, a brisk one.",
		"tool": "skin", "secs": 8.0, "law": "strokes", "strokes": {"pace": 1.5, "reach": 0.02, "press": 0.0}, "lays": "swirl",
		"loud": -14.0, "holds": true},
}
## Where round the microphone, as the listener hears it: `at` a direction (x right, y up, z toward the viewer), or `sweep`
## for one that moves over the act.
const SIDES := {
	"left": {"label": "Left", "blurb": "The microphone's left, as you see it: the left ear.", "at": Vector3(-1.0, 0.0, 0.0)},
	"right": {"label": "Right", "blurb": "Its right: the right ear.", "at": Vector3(1.0, 0.0, 0.0)},
	"front": {"label": "Front", "blurb": "The side toward the camera.", "at": Vector3(0.0, 0.0, -1.0)},
	"back": {"label": "Back", "blurb": "The side toward you.", "at": Vector3(0.0, 0.0, 1.0)},
	"top": {"label": "Top", "blurb": "Over the top.", "at": Vector3(0.0, 1.0, 0.0)},
	"front-left": {"label": "Front left", "blurb": "Between the camera's side and the left.",
		"at": Vector3(-0.7071, 0.0, -0.7071)},
	"front-right": {"label": "Front right", "blurb": "Between the camera's side and the right.",
		"at": Vector3(0.7071, 0.0, -0.7071)},
	"back-left": {"label": "Back left", "blurb": "Between your side and the left.", "at": Vector3(-0.7071, 0.0, 0.7071)},
	"back-right": {"label": "Back right", "blurb": "Between your side and the right.", "at": Vector3(0.7071, 0.0, 0.7071)},
	"around": {"label": "Around", "blurb": "Circling the microphone once over the act: from the left, round the front, to the right and back round your side.", "sweep": "around"},
	"left to right": {"label": "Left to right", "blurb": "From the left ear over the top to the right.", "sweep": "over"},
	"right to left": {"label": "Right to left", "blurb": "From the right ear over the top to the left.", "sweep": "over back"},
}
## Which hand does it, as a mark names it: each word and the hand it means.
const HANDS := {"left hand": "left", "right hand": "right", "both hands": "both", "two hands": "both"}
## The kind of thing held up in one hand ([HandsPart] `things`): a verb done to it is the holding hand's where its row says
## `holds` (shown, swirled), and takes the other hand too where it does not (tapped by the other hand's nail).
const HELD := "held"
## What takes both hands whatever the mark says.
const BOTH_HANDS := ["cup", "scrape", "knock"]
## How much louder an act is with both hands than with one (dB, [method loudness]).
const BOTH_LOUDER := 3.0
## The longest an act may name in seconds (an act with no seconds goes on as long as the words do).
const LONGEST := 600.0
## How fast: `pace` the strokes' rate as it begins (times the act's own), `to` as it ends (times where it began).
const PACES := {
	"very slow": {"label": "Very slow",
		"blurb": "Barely moving, each stroke drawn out: the darkest, gentlest sound, for long sustained stretches.",
		"pace": 0.3},
	"slow": {"label": "Slow", "blurb": "Unhurried, long strokes: dark and deep.", "pace": 0.55},
	"quick": {"label": "Quick", "blurb": "Brisk: brighter, rougher, louder.", "pace": 1.7},
	"faster": {"label": "Faster", "blurb": "Speeding up over the act: the sound rises and roughens.", "to": 2.1},
	"slower": {"label": "Slower", "blurb": "Slowing over the act: the sound sinks and softens.", "to": 0.42},
}
## How hard, times the act's own press.
const PRESSES := {
	"feather": {"label": "Feather",
		"blurb": "Barely touching, the very tips only: the faintest whisper of a sound; a brush's hairs hardly bend.",
		"press": 0.2},
	"soft": {"label": "Soft", "blurb": "Pressing lightly: light and airy; a brush's hairs bend a little.", "press": 0.45},
	"firm": {"label": "Firm",
		"blurb": "Pressing in: heavier, deeper, and a scrape catches and creaks when slow; a brush's hairs bend well over.",
		"press": 2.0},
	"hard": {"label": "Hard", "blurb": "Pushing hard against what is under it: the most intense sound, a deep rumble; a brush's hairs splay and bend over wildly.",
		"press": 3.2},
}
## How the pressure goes over the act, from where its pressure word sets it: `to` where it ends (times where it began), eased over
## the act; `swell` how far it rises and falls round it in slow waves (a share) and `hz` how often (cycles a second).
const PRESS_WAYS := {
	"swelling": {"label": "Swelling", "blurb": "Leaning in and easing off in slow waves, the pressure rising and falling smoothly: with slow, long strokes, the sound of the sea.",
		"swell": 0.7, "hz": 0.15},
	"harder": {"label": "Harder", "blurb": "Pressing harder and harder over the act: the sound deepens and grows.", "to": 2.4},
	"lighter": {"label": "Lighter", "blurb": "Easing off over the act until it barely touches: the sound thins away.",
		"to": 0.35},
}
## How the strokes go.
const PATTERNS := {
	"circles": {"label": "Circles", "blurb": "Round and round instead of back and forth."},
	"long": {"label": "Long strokes", "blurb": "Strokes nearly twice as long.", "reach": 1.8},
	"short": {"label": "Short strokes", "blurb": "Short, quick strokes.", "reach": 0.5},
}
## The words of a mark that are not a thing, side, pace, pressure or pattern: `under` (the words after it said over it) and a
## tool.
const TOOLS := {"nails": "nail", "fingertips": "skin", "fingers": "skin"}

## An open act's pace and pressure ease over this long (s); one that circles goes round once in [constant AROUND] seconds, and one
## that crosses from ear to ear goes across in [constant OVER] and back.
const RAMP := 20.0
const AROUND := 16.0
const OVER := 9.0


## Law [param law]'s terms compiled once: `[[name, code], ...]`; an unknown law or a term that does not read is an error.
static func compiled(law: String) -> Array:
	if _compiled.has(law):
		return _compiled[law]
	var out: Array = []
	if not LAWS.has(law):
		push_error("VerbLaws: \"%s\" is no law" % law)
		return out
	var names := PackedStringArray(NAMES)
	for term: Variant in (LAWS[law] as Dictionary)["terms"]:
		var made: Dictionary = Formula.compile(String(term[1]), names)
		if not bool(made["ok"]):
			push_error("VerbLaws: %s's %s does not read: %s" % [law, String(term[0]), String(made["error"])])
			return []
		out.append([String(term[0]), made["code"]])
		names.append(String(term[0]))
	_compiled[law] = out
	return out


static var _compiled := {}


## What the law [param o] names (`law`, [constant LAWS]; `strokes` where it names none) moves over [param secs] for seed [param
## seed] and settings [param o] (`pace`, `pace_to`, `reach`, `arc`, `press`, `press_to`, `lead`, `tail`, `ramp`, `open`, `swell`,
## `swell_hz`): tables
## `u`, `w`, `press` and `on`, each [constant Gesture.RATE] a second - worked out at [constant RATE] and drawn between.
static func strokes(seed: int, secs: float, o := {}) -> Dictionary:
	var law := String(o.get("law", "strokes"))
	var code := compiled(law)
	var vars := {"d": secs, "s": float(absi(hash([seed, law])) % 1000) * 1.37,
		"pace0": float(o.get("pace", 1.6)), "pace1": float(o.get("pace_to", o.get("pace", 1.6))),
		"reach": float(o.get("reach", 0.022)), "arc": float(o.get("arc", 0.004)),
		"press0": float(o.get("press", 1.0)), "press1": float(o.get("press_to", o.get("press", 1.0))),
		"lead": maxf(float(o.get("lead", 0.35)), 0.01), "tail": maxf(float(o.get("tail", 0.35)), 0.01),
		"ramp": maxf(float(o.get("ramp", secs)), 0.01), "open": 1.0 if bool(o.get("open", false)) else 0.0,
		"breaks": clampf(float(o.get("breaks", 0.035)), 0.0, 0.1), "swell": clampf(float(o.get("swell", 0.0)), 0.0, 0.85),
		"swell_hz": clampf(float(o.get("swell_hz", 0.15)), 0.02, 2.0)}
	var m := maxi(int(ceil(secs * RATE)) + 1, 2)
	# (each channel its own table: a packed array taken out of a Dictionary is a copy, and writes into it are lost)
	var u := PackedFloat32Array()
	var w := PackedFloat32Array()
	var pr := PackedFloat32Array()
	var on := PackedFloat32Array()
	u.resize(m)
	w.resize(m)
	pr.resize(m)
	on.resize(m)
	for i in m:
		vars["t"] = minf(float(i) / RATE, secs)
		for term: Variant in code:
			vars[String(term[0])] = Formula.run(term[1], vars)
		u[i] = float(vars.get("u", 0.0))
		w[i] = float(vars.get("w", 0.0))
		pr[i] = float(vars.get("press", 0.0))
		on[i] = float(vars.get("on", 0.0))
	var n := maxi(int(secs * Gesture.RATE) + 1, 2)
	return {"u": _drawn(u, n), "w": _drawn(w, n), "press": _drawn(pr, n), "on": _drawn(on, n), "secs": secs}


## [param a] (worked out at [constant RATE]) drawn at [param n] moments [constant Gesture.RATE] a second, on a Catmull-Rom curve
## through it: smooth in its speed as well as where it is.
static func _drawn(a: PackedFloat32Array, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var last := a.size() - 1
	for i in n:
		var x := float(i) / Gesture.RATE * RATE
		var j := clampi(int(floorf(x)), 0, last)
		var f := x - float(j)
		var p0 := a[maxi(j - 1, 0)]
		var p1 := a[j]
		var p2 := a[mini(j + 1, last)]
		var p3 := a[mini(j + 2, last)]
		out[i] = 0.5 * ((2.0 * p1) + (-p0 + p2) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f
			+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f * f * f)
	return out


## Taps over [param secs], in rolls, closed in time: roll `k` starts at its own place in a steady beat of rolls, nudged by its own
## number, and has 2 to `group` taps, each its own speed - drawn from the roll's and the tap's numbers, never one after another.
## Tables `lift` (how far off the surface, m), `u` and `w` (where on it, m), and `hits` - each `{t, speed}`. Settings [param o]:
## `rate` (taps a second in a roll), `group` (the most in a roll, at least 2), `gap` (seconds between rolls), `speed` (m/s
## landing), `hover` (m off the surface between rolls), `lead` (seconds before the first).
static func taps(seed: int, secs: float, o := {}) -> Dictionary:
	var rate := maxf(float(o.get("rate", 6.5)), 0.5)
	var most := maxi(int(o.get("group", 4)), 2)
	var gap := maxf(float(o.get("gap", 0.5)), 0.05)
	var speed := float(o.get("speed", 0.35))
	var hover := float(o.get("hover", 0.018))
	var lead := float(o.get("lead", 0.35))
	var s := float(absi(hash([seed, "taps"])) % 1000) * 1.37
	var beat := float(most) / rate + gap
	var hits: Array = []
	var spots: Array = []
	var k := 0
	while true:
		var start := lead + float(k) * beat + gap * 0.3 * (0.5 + 0.5 * Formula.noise1((float(k)) * 7.31 + s))
		if start >= secs - 0.3:
			break
		var g := clampi(2 + int(floorf(float(most - 1) * (0.5 + 0.5 * Formula.noise1(float(k) * 5.13 + s + 30.0)))), 2, most)
		for j in g:
			var tt := start + float(j) / rate * (1.0 + 0.06 * Formula.noise1(float(k) * 7.0 + float(j) * 1.7 + s + 3.0))
			if tt >= secs - 0.3:
				break
			var v := speed * (1.15 if j == 0 else 0.88 + 0.1 * Formula.noise1(float(k) * 5.0 + float(j) * 2.3 + s + 6.0))
			hits.append({"t": tt, "speed": clampf(v, 0.05, 2.0)})
			spots.append(Vector2(Formula.noise1(float(k) * 3.1 + float(j) * 0.9 + s + 9.0),
				Formula.noise1(float(k) * 3.3 + float(j) * 1.1 + s + 12.0)) * 0.0015)
		k += 1
	# each hit's way down: how long it falls and from how high, so it lands at its speed; between rolls from the hover
	var downs := PackedFloat32Array()
	var tops := PackedFloat32Array()
	for h in hits.size():
		var t0 := float((hits[h - 1] as Dictionary)["t"]) if h > 0 else 0.0
		var span := float((hits[h] as Dictionary)["t"]) - t0
		var down := minf(span * 0.45, 0.13)
		var top := clampf(float((hits[h] as Dictionary)["speed"]) * down / 2.0, 0.003, 0.025)
		if span > 0.4 or h == 0:
			top = maxf(top, hover)
		downs.append(down)
		tops.append(top)
		(hits[h] as Dictionary)["speed"] = 2.0 * top / down
	var n := maxi(int(secs * Gesture.RATE) + 1, 2)
	var lift := PackedFloat32Array()
	var u := PackedFloat32Array()
	var w := PackedFloat32Array()
	lift.resize(n)
	u.resize(n)
	w.resize(n)
	var contact := 0.012
	var at := 0
	for i in n:
		var tt := float(i) / Gesture.RATE
		while at < hits.size() and float((hits[at] as Dictionary)["t"]) <= tt:
			at += 1
		var t0 := float((hits[at - 1] as Dictionary)["t"]) if at > 0 else 0.0
		var hgt: float
		if at >= hits.size():
			hgt = hover * Hands.smooth((tt - t0 - contact) / 0.25) if tt > t0 + contact else 0.0
		else:
			var t1 := float((hits[at] as Dictionary)["t"])
			if at == 0 and tt < t1 - downs[at]:
				hgt = tops[at]
			elif at > 0 and tt < t0 + contact:
				hgt = 0.0
			elif tt < t1 - downs[at]:
				hgt = tops[at] * Hands.smooth((tt - t0 - contact) / maxf(t1 - downs[at] - t0 - contact, 0.01))
			else:
				var f := (tt - (t1 - downs[at])) / downs[at]
				hgt = tops[at] * (1.0 - f * f)
		lift[i] = maxf(hgt + 0.000025 * Formula.noise1(tt * 9.0 + s), 0.0)
		var a: Vector2 = spots[at - 1] if at > 0 else Vector2.ZERO
		var b: Vector2 = spots[at] if at < spots.size() else a
		var t1v := float((hits[at] as Dictionary)["t"]) if at < hits.size() else secs
		var m := smoothstep(t0, t1v, tt) if at > 0 else 1.0
		var spot := a.lerp(b, m) + Vector2(Formula.noise1(tt * 0.2 + s + 8.0), Formula.noise1(tt * 0.18 + s + 9.0)) * 0.002
		u[i] = spot.x
		w[i] = spot.y
	return {"lift": lift, "u": u, "w": w, "hits": hits, "secs": secs}


# --- the words of a mark, and where on a surface a stroke goes ----------------------------------------------------------

## The verbs done by the hand that holds their thing alone ([constant VERBS] `holds`).
static func holding() -> PackedStringArray:
	var out := PackedStringArray()
	for v: Variant in VERBS:
		if bool((VERBS[v] as Dictionary).get("holds", false)):
			out.append(String(v))
	return out


## The hands act [param verb] on a thing of kind [param kind] keeps busy, its mark's hand being [param hand] (left, right or
## both): a person has two, each doing one act at a time - a verb on a thing held up in one hand that is not the holding hand's
## takes the other one too.
static func busy(verb: String, kind: String, hand: String) -> Array:
	if hand == "both" or (kind == HELD and not bool((VERBS.get(verb, {}) as Dictionary).get("holds", false))):
		return ["left", "right"]
	return [hand]


## Every word an act's mark may use, as a reader is told them (rules/table/studio.yaml): each verb with what it sounds like and
## the things it takes, then the things ([param hands]: a set's `things` and `takes`), sides, paces, pressures, patterns and tools
## - from these rows, so what a reader is told is what the format reads.
static func vocabulary(hands: Dictionary) -> String:
	var out := PackedStringArray()
	var takes: Dictionary = hands.get("takes", {})
	var things: Dictionary = hands.get("things", {})
	out.append("Verbs (what the hands do), each with what it can be done to - the first its own when no thing is named:")
	for v: Variant in VERBS:
		if takes.has(v):
			out.append("- %s (%s): %s" % [v, ", ".join(PackedStringArray(takes[v])), String(VERBS[v]["blurb"])])
	out.append("Things:")
	for k: Variant in things:
		var row: Dictionary = things[k]
		var made := PackedStringArray()
		if not String(row.get("material", "")).is_empty():
			made.append(String(row["material"]))
		if float(row.get("wet", 0.0)) > 0.0:
			made.append("liquid")
		out.append("- %s%s: %s" % [k, " (%s)" % ", ".join(made) if not made.is_empty() else "", String(row["blurb"])])
	for group: Variant in [["Sides round the microphone", SIDES], ["Paces", PACES], ["Pressures", PRESSES],
		["The pressure over the act", PRESS_WAYS], ["Patterns", PATTERNS]]:
		out.append("%s:" % String(group[0]))
		var rows: Dictionary = group[1]
		for k: Variant in rows:
			out.append("- %s: %s" % [k, String(rows[k]["blurb"])])
	out.append("Tools: %s (the verb's own when none is named)." % ", ".join(PackedStringArray(TOOLS.keys())))
	out.append("Hands: %s - which hand does it (else the one on the side it works, else a free one; %s take both)."
		% [", ".join(PackedStringArray(HANDS.keys())), ", ".join(PackedStringArray(BOTH_HANDS))])
	var held := PackedStringArray()
	for k: Variant in things:
		if String((things[k] as Dictionary).get("kind", "")) == HELD:
			held.append(String(k))
	if not held.is_empty():
		out.append("Two hands, one act each: %s is held up in the hand named; %s are that hand's alone, and any other verb on it takes the other hand too, so both are busy and nothing else is done until it ends."
			% [", ".join(held), ", ".join(holding())])
	out.append("Seconds: a number, how long the act lasts (%d to %d) - else it goes on until its closing mark, until another act takes its hand, or to the end." % [1, int(LONGEST)])
	out.append("alone: with its seconds, heard on its own - the voice waits it out.")
	return "\n".join(out)


## Whether [param word] names something in [param rows] (a key or one of its `also`), and which.
static func key_in(rows: Dictionary, word: String) -> String:
	var w := word.strip_edges().to_lower()
	if rows.has(w):
		return w
	for k: Variant in rows:
		if ((rows[k] as Dictionary).get("also", []) as Array).has(w):
			return k
	return ""


## The strokes [param act] asks for, over its verb's own ([constant VERBS] `strokes`; a verb with none, the rub's).
static func stroke_opts(act: Dictionary, verb: String) -> Dictionary:
	var own: Dictionary = (VERBS.get(verb, {}) as Dictionary).get("strokes", VERBS["rub"]["strokes"])
	var pace := float(own["pace"])
	var reach := float(own["reach"])
	var press := float(own["press"])
	var pace_k := 1.0
	var to_k := 1.0
	for p: Variant in act.get("paces", []):
		var row: Dictionary = PACES.get(String(p), {})
		pace_k *= float(row.get("pace", 1.0))
		to_k *= float(row.get("to", 1.0))
	var pr := String(act.get("press", ""))
	press *= float((PRESSES.get(pr, {}) as Dictionary).get("press", 1.0))
	var way: Dictionary = PRESS_WAYS.get(String(act.get("press_way", "")), {})
	var pat := String(act.get("pattern", ""))
	reach *= float((PATTERNS.get(pat, {}) as Dictionary).get("reach", 1.0))
	var law := "circles" if pat == "circles" else String((VERBS.get(verb, {}) as Dictionary).get("law", "strokes"))
	var out := {"law": law, "pace": pace * pace_k, "pace_to": pace * pace_k * to_k, "reach": reach, "arc": reach * 0.2,
		"press": press, "press_to": press * float(way.get("to", 1.0)), "swell": float(way.get("swell", 0.0)),
		"swell_hz": float(way.get("hz", 0.15)), "circles": pat == "circles", "breaks": 0.04}
	if bool(act.get("_open", false)):
		out["open"] = true
		out["ramp"] = RAMP
	return out


## About how loud act [param act] is heard ([ActMarks]' reading of a mark: its verb, paces, pressure, how the pressure goes and
## its hand), dB over a rub at its own pace and pressure with one hand: its verb's `loud`, then a stroke's grain as loud as the
## square root of its speed times its force and a tap as loud as it is struck, at the loudest the act gets - where a pace or
## pressure ends higher, at its end; swelling, at a wave's top - and both hands [constant BOTH_LOUDER] dB more. An estimate for
## the reader, never what is heard.
static func loudness(act: Dictionary) -> float:
	var row: Dictionary = VERBS.get(String(act.get("verb", "")), VERBS["rub"])
	var pace := 1.0
	for p: Variant in act.get("paces", []):
		var pr: Dictionary = PACES.get(String(p), {})
		pace *= float(pr.get("pace", 1.0)) * maxf(float(pr.get("to", 1.0)), 1.0)
	var press := float((PRESSES.get(String(act.get("press", "")), {}) as Dictionary).get("press", 1.0))
	var way: Dictionary = PRESS_WAYS.get(String(act.get("press_way", "")), {})
	press *= maxf(float(way.get("to", 1.0)), 1.0) * (1.0 + float(way.get("swell", 0.0)))
	var db := float(row.get("loud", 0.0))
	if String(row.get("law", "")) == "taps":
		db += 20.0 * log(maxf(press, 1e-3)) / log(10.0)
	else:
		db += 10.0 * log(maxf(pace * press, 1e-3)) / log(10.0)
	return db + (BOTH_LOUDER if String(act.get("hand", "")) == "both" else 0.0)


## Where round the microphone side [param side] is, [param s] of the way through the act (a unit direction, the listener's).
static func side_at(side: String, s: float) -> Vector3:
	var row: Dictionary = SIDES.get(side, SIDES["back"])
	if row.has("at"):
		return (row["at"] as Vector3).normalized()
	var k := Hands.smooth(s) * 0.5 + s * 0.5
	match String(row["sweep"]):
		"around":
			# from the left, round the front (toward the camera), to the right and back round the viewer's side
			var a := PI + TAU * k
			return Vector3(cos(a), 0.12 * sin(TAU * k), sin(a)).normalized()
		"over":
			var b := PI * (1.0 - k)
			return Vector3(cos(b), sin(b) * 0.9, 0.35).normalized()
		_:
			var c := PI * k
			return Vector3(cos(c), sin(c) * 0.9, 0.35).normalized()


## Where round the microphone [param act] works at sample [param i] of [param n] (a unit direction, the listener's): its side
## [param s] of the way through a timed act; an open one circles or crosses on its own clock ([constant AROUND], [constant OVER]),
## back and forth, for as long as it goes on.
static func dir_at(act: Dictionary, i: int, n: int) -> Vector3:
	var side := String(act.get("side", "back"))
	if not bool(act.get("_open", false)):
		return side_at(side, float(i) / float(maxi(n - 1, 1)))
	var row: Dictionary = SIDES.get(side, SIDES["back"])
	if row.has("at"):
		return (row["at"] as Vector3).normalized()
	var t := float(i) / Gesture.RATE
	if String(row["sweep"]) == "around":
		var a := PI + TAU * t / AROUND
		return Vector3(cos(a), 0.12 * sin(TAU * t / AROUND), sin(a)).normalized()
	# across and back again, eased at each end as a hand turns
	var k := pingpong(t / OVER, 1.0)
	return side_at(side, Hands.smooth(k))


## The two directions along the surface at [param d]: around it (level) first, then up it.
static func tangents(d: Vector3) -> Array:
	var up := Vector3.UP
	var e1 := up.cross(d)
	if e1.length() < 0.2:
		e1 = Vector3.RIGHT
	e1 = e1.normalized()
	var e2 := d.cross(e1).normalized()
	return [e1, e2]

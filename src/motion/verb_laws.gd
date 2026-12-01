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
## (seconds its pace and pressure ease over), `open` (1 for an act with no end: it never lifts) and `breaks` (hesitations and
## re-grips a second: each 8 seconds may have one, at its own moment, drawn from the block's number).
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
			["press",
				"lerp(press0, press1, smoothstep(0, 1, x)) * (0.9 + 0.22 * share) * (1 + 0.03 * noise(t * 0.8 + s + 5)) * land"],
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
			["press", "lerp(press0, press1, smoothstep(0, 1, x)) * (0.9 + 0.22 * abs(sin(th))) * land"],
			["on", "land"],
		]},
}
## The names every law's formulas start with.
const NAMES := ["t", "d", "s", "pace0", "pace1", "reach", "arc", "press0", "press1", "lead", "tail", "ramp", "open", "breaks"]
## How often a law is worked out a second; what it moves is drawn between those moments on a smooth curve at [constant
## Gesture.RATE].
const RATE := 60.0


## Law [param law]'s terms compiled once: `[[name, code], ...]`; an unknown law or a term that does not read is an error.
static func compiled(law: String) -> Array:
	if _compiled.has(law):
		return _compiled[law]
	var out: Array = []
	if not LAWS.has(law):
		push_error("VerbLaws: \"%s\" is no law" % law)
		return out
	var names := PackedStringArray(NAMES)
	for term in (LAWS[law] as Dictionary)["terms"]:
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
## seed] and settings [param o] (`pace`, `pace_to`, `reach`, `arc`, `press`, `press_to`, `lead`, `tail`, `ramp`, `open`): tables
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
		"breaks": clampf(float(o.get("breaks", 0.035)), 0.0, 0.1)}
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
		for term in code:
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

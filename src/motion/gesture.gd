extends RefCounted
class_name Gesture

## Gesture - a hand's motion as a pure function of time (next/studio.md): a reach from one place to another, a held thing that
## is never still, and what any motion is read with ([method at], [method at3], speeds). The strokes of a rub and a roll of taps
## are laws of their own, as data ([VerbLaws]). Nothing here moves in a straight line or at a constant speed, and nothing repeats
## exactly.
##
## Each gesture is a PLAN: tables sampled [constant RATE] times a second from a seed and a few settings, read at any moment. The
## same tables are what a sound is made from, so what is seen and what is heard are one motion.
##
## What it keeps of how people move:
## - a reach is minimum-jerk (Flash and Hogan 1985: speed a bell, still at both ends) along a bowed path, and a quick one
##   ends a little off and is corrected by a small second move (Meyer et al. 1988);
## - a held thing drifts on slow waves, rises and falls with a breath and trembles at 8-12 Hz (physiological tremor,
##   tens of micrometers), more while it moves (signal-dependent noise, Harris and Wolpert 1998); what sways is drawn from the
##   thing's own name as well as a number ([method held_of]), so two things held at once never move as one.
##
## Lengths are meters, times seconds, forces newtons. Gate: tests/motion/gesture_unit.gd.

## Samples a second of every table: what a sound's lanes are made from.
const RATE := 300.0
## Tremor: its band (Hz), its size at rest (m: about 30 micrometers rms, Stiles 1976), and how much more while moving (times).
const TREMOR_HZ := [8.3, 9.7, 11.2, 12.1]
const TREMOR := 0.00005
const TREMOR_MOVING := 3.0
## A quick reach ends this share of its way off and is corrected over this share of its time.
const MISS := 0.04
const CORRECT := 0.16


## A smooth window over [param s] in 0..1: 0 at both ends, 1 in the middle.
static func bump(s: float) -> float:
	if s <= 0.0 or s >= 1.0:
		return 0.0
	var k := sin(PI * s)
	return k * k


## A slow wave, -1 to 1: three sines with periods between [param slowest] and [param quickest] seconds that never line up,
## their phases from [param seed].
static func wave(seed: int, t: float, slowest := 6.0, quickest := 1.5) -> float:
	var out := 0.0
	for i in 3:
		var h := hash([seed, i])
		var period := lerpf(quickest, slowest, float(h % 1000) / 999.0)
		var ph := float((h / 1000) % 1000) / 1000.0 * TAU
		out += sin(TAU * t / period * (1.0 + 0.137 * i) + ph)
	return out / 3.0


## A hand's tremor at [param t]: four sines in the 8-12 Hz band, their phases from [param seed], [param size] meters.
static func tremor(seed: int, t: float, size := TREMOR) -> Vector3:
	var v := Vector3.ZERO
	for i in TREMOR_HZ.size():
		var h := hash([seed, 77, i])
		var hz: float = TREMOR_HZ[i] * (1.0 + 0.04 * (float(h % 100) / 50.0 - 1.0))
		var ph := float(h % 997) / 997.0 * TAU
		v += Vector3(sin(TAU * hz * t + ph), sin(TAU * hz * 1.07 * t + ph * 1.3), sin(TAU * hz * 0.93 * t + ph * 0.7))
	return v * (size * 0.5)


## A held thing at rest at [param t]: drifting on slow waves (about [param size] meters), a breath's rise and fall, a tremor.
static func idle(seed: int, t: float, size := 0.003) -> Vector3:
	var drift := Vector3(wave(seed, t, 8.0, 2.5), wave(seed + 1, t, 9.0, 3.0) * 0.7, wave(seed + 2, t, 7.0, 2.2)) * size
	var breath := Vector3(0.0, sin(TAU * t * (0.22 + 0.04 * float(hash(seed) % 100) / 100.0)) * size * 0.35, 0.0)
	return drift + breath + tremor(seed, t)


## How a held thing sways at [param t], as a hand holding it is never still: its drift, breath and tremor ([method idle], about
## [param drift] m) and a slow turn of about [param turn] degrees, drawn from [param key] (the thing's own name) and [param seed]
## together - two things held at once never sway alike by accident. A transform about the thing's own middle [param middle]: laid
## over where the thing is (`held_of(...) * xf`).
static func held_of(key: String, seed: int, t: float, middle := Vector3.ZERO, drift := 0.003, turn := 0.0) -> Transform3D:
	var s := hash([key, seed]) & 0x3fffffff
	var rot := Basis.IDENTITY
	if turn > 0.0:
		rot = Basis.from_euler(Vector3(wave(s + 1, t, 7.0, 3.0), wave(s + 2, t, 8.0, 3.5), wave(s + 3, t, 6.5, 2.8))
			* deg_to_rad(turn))
	return Transform3D(rot, middle + idle(s, t, drift) - rot * middle)


# --- reading a plan ----------------------------------------------------------------------------------------------------

## Table [param tab] at [param t] seconds, between its samples (held at its ends).
static func at(tab: PackedFloat32Array, t: float) -> float:
	if tab.is_empty():
		return 0.0
	var x := clampf(t * RATE, 0.0, float(tab.size() - 1))
	var i := int(x)
	if i >= tab.size() - 1:
		return tab[tab.size() - 1]
	return lerpf(tab[i], tab[i + 1], x - float(i))


## A table of points at [param t] seconds.
static func at3(tab: PackedVector3Array, t: float) -> Vector3:
	if tab.is_empty():
		return Vector3.ZERO
	var x := clampf(t * RATE, 0.0, float(tab.size() - 1))
	var i := int(x)
	if i >= tab.size() - 1:
		return tab[tab.size() - 1]
	return tab[i].lerp(tab[i + 1], x - float(i))


## The speed along a path given as tables [param u] and [param w] (m/s a sample each): how fast a contact slides.
static func speeds(u: PackedFloat32Array, w: PackedFloat32Array) -> PackedFloat32Array:
	var n := u.size()
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var a := maxi(i - 1, 0)
		var b := mini(i + 1, n - 1)
		var dt := float(b - a) / RATE
		out[i] = Vector2(u[b] - u[a], w[b] - w[a]).length() / dt if dt > 0.0 else 0.0
	return out


## The speed along a path of points (m/s a sample each).
static func speeds3(p: PackedVector3Array) -> PackedFloat32Array:
	var n := p.size()
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var a := maxi(i - 1, 0)
		var b := mini(i + 1, n - 1)
		var dt := float(b - a) / RATE
		out[i] = (p[b] - p[a]).length() / dt if dt > 0.0 else 0.0
	return out


# --- a reach -----------------------------------------------------------------------------------------------------------

## A reach from [param from] to [param to] over [param secs]: minimum-jerk along a path bowed by [param bow] at its middle,
## a quick one ([param quick]) ending [constant MISS] of its way off and corrected over the last [constant CORRECT] of its
## time. A table of points.
static func reach(seed: int, from: Vector3, to: Vector3, secs: float, bow := Vector3.ZERO, quick := false) -> PackedVector3Array:
	var n := maxi(int(secs * RATE) + 1, 2)
	var out := PackedVector3Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "reach"])
	var miss := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized() \
		* (to - from).length() * MISS if quick else Vector3.ZERO
	var main_end := 1.0 - CORRECT if quick else 1.0
	var land := to + miss
	for i in n:
		var s := float(i) / float(n - 1)
		var p: Vector3
		if s <= main_end:
			var k := Hands.smooth(s / main_end)
			p = from.lerp(land, k) + bow * sin(PI * k)
		else:
			p = land.lerp(to, Hands.smooth((s - main_end) / (1.0 - main_end)))
		var moving := sin(PI * clampf(s, 0.0, 1.0))
		out[i] = p + tremor(seed, float(i) / RATE, TREMOR * (1.0 + TREMOR_MOVING * moving))
	return out



extends RefCounted
class_name ReceiverSound

## ReceiverSound - a shortwave receiver's own sound, as numbers (next/formats_as_data.md): its hiss, always there, and the storms
## it opens up on - Jupiter's at 20.1 MHz as NASA's Radio JOVE describes them: Io-B's S-bursts, short pops in clusters over the
## hiss; Io-A's L-bursts, long swells of noise - brought down under a voice said over it, the needle swinging with each word. Pure
## functions of a stretch the receiver is open (`{t, t1, storm, seed, under, words}`, [method ReceiverPart.stretches]) and the
## seconds into it: the live sound plays them, and the scope ([SignalScope]) and the software radio's screen ([Waterfall]) draw
## the very same ([method receiver_wave], the pops in the very slots and sizes the sound begins them).

## The storms the receiver opens up on (`<!-- static: 5, surf -->`; bare is popcorn).
const STORMS := {
	"popcorn": {"label": "Io-B's crackle",
		"blurb": "Short pops in clusters, like popcorn or pebbles on a tin roof, over the receiver's hiss - Jupiter's S-bursts."},
	"surf": {"label": "Io-A's surf",
		"blurb": "Long swells of noise, rising and falling like surf on a beach - Jupiter's L-bursts."},
}
## The receiver's own hiss, always there (the note's "The receiver hisses, low"), and opened up under a storm.
const HISS := 0.0016
const HISS_OPEN := 0.02
## A storm's pops: a control slot (seconds), the most pops a second inside a cluster, and a pop's loudness and length; a
## cluster's length (seconds), each eased into the next, and how busy a quiet one is.
const POP_SLOT := 0.004
const POP_RATE := 70.0
const POP := 0.05
const POP_LEN := 0.004
const CLUSTER := 0.9
const CLUSTER_QUIET := 0.2
## A storm's surf: how long a swell takes (seconds, least and most) and its loudness at its crest.
const SWELL := Vector2(1.4, 3.6)
const SURF := 0.05
## A voice said over the receiver ([method receiver_level]): the storm brought down to this much under it, eased over this
## many seconds at each end; and how long a syllable swells the needle (seconds).
const UNDER := 0.75
const UNDER_EASE := 0.4
const SYLLABLE := 0.22


## How open the receiver is [param u] seconds into [param d], a stretch of it in the desk's plan (`{t, t1, storm, seed,
## under}`, [method ReceiverPart.stretches]): its storm's level, brought down to [constant UNDER] where a voice is
## said over it (`under`, `[from, to]` in seconds into it). A pure function of them; the sound and the needle both follow.
static func receiver_level(d: Dictionary, u: float) -> float:
	var lv := storm_level(String(d.get("storm", "popcorn")), u, int(d.get("seed", 0)), float(d["t1"]) - float(d["t"]))
	var over := 0.0
	for s: Variant in d.get("under", []):
		var a := float((s as Array)[0])
		var b := float((s as Array)[1])
		over = maxf(over, clampf((u - a) / UNDER_EASE + 1.0, 0.0, 1.0) * clampf((b - u) / UNDER_EASE + 1.0, 0.0, 1.0))
	return lv * lerpf(1.0, UNDER, smoothstep(0.0, 1.0, over))


## How hard a voice said over the receiver moves its needle and trace [param u] seconds into [param d] (0-1): each of its
## `words` (`[from, to]` in seconds into it) a swell a syllable, nothing between them.
static func voice_level(d: Dictionary, u: float) -> float:
	for w: Variant in d.get("words", []):
		var a := float((w as Array)[0])
		var b := float((w as Array)[1])
		if u >= a and u < b:
			var syllables := maxf(1.0, roundf((b - a) / SYLLABLE))
			return 0.5 + 0.5 * absf(sin(PI * syllables * (u - a) / maxf(b - a, 0.01)))
	return 0.0


## How hard a storm is at [param u] seconds of [param span] (0-1), a pure function of them and [param seed]; its sound and
## the receiver's needle both follow. Io-B's in clusters of pops, busy and quiet, each easing into the next; Io-A's in long
## swells. Both open and close
## over their first and last half second.
static func storm_level(kind: String, u: float, seed: int, span := 1e9) -> float:
	var edge := clampf(u / 0.5, 0.0, 1.0) * clampf((span - u) / 0.5, 0.0, 1.0)
	if kind == "surf":
		var s := 0.0
		var k := 0
		var t := 0.0
		while k < 64:
			var len := lerpf(SWELL.x, SWELL.y, unit(seed + 3, k))
			if u < t + len:
				var w := (u - t) / len
				var crest := lerpf(0.45, 1.0, unit(seed + 5, k))
				s = crest * pow(sin(PI * w), 1.6)
				break
			t += len
			k += 1
		return clampf(0.18 + 0.82 * s, 0.0, 1.0) * edge
	# clusters: each a stretch of [constant CLUSTER] seconds, busy or quiet, eased into the next - never switched, which
	# would gate the hiss with it several times a second
	var x := u / CLUSTER
	var c := int(floor(x))
	return lerpf(_cluster(seed, c), _cluster(seed, c + 1), smoothstep(0.0, 1.0, x - float(c))) * edge


## How busy a storm's cluster [param c] is: most are (0.5 to 1), the rest quiet ([constant CLUSTER_QUIET]).
static func _cluster(seed: int, c: int) -> float:
	return lerpf(0.5, 1.0, unit(seed + 17, c)) if unit(seed + 13, c) < 0.62 else CLUSTER_QUIET


## The receiver's own sound for what draws it as it is (the scope, [SignalScope]): how long its filters are run before the
## first sample shown (s), how long a pop is followed after it begins (s), and the share of each side the receiver is heard
## at, as one.
const WAVE_WARM := 0.006
const POP_TAIL := 0.024
const RX := 0.7


## The receiver's own sound - its hiss and the storm it is open on, as the live sound makes them - for the [param n] samples at
## [param rate] up to show time [param t], mono: the same filters (made for [param rate]), the same levels, Io-B's pops in the
## very slots and sizes the live sound begins them, a noise of its own; at [param share] of its level (the Environment's share),
## silent where not [param powered]. [param open]: the receiver's stretches ([method ReceiverPart.stretches]). A pure function of
## them.
static func receiver_wave(open: Array, t: float, n: int, rate: int, share: float, powered: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(maxi(n, 0))
	if not powered or share <= 0.0 or n <= 0:
		return out
	var dt := 1.0 / float(rate)
	var warm := int(WAVE_WARM * float(rate))
	var first := int(round(t * float(rate))) - n + 1
	var t0 := float(first - warm) * dt
	var t1 := float(first + n - 1) * dt
	var o := {}
	for s: Variant in open:
		if float(s["t"]) <= t1 and t0 < float(s["t1"]):
			o = s
			break
	# its level at a few moments across the window (it moves over seconds)
	var lv := PackedFloat32Array()
	for k in 5:
		var at := lerpf(t0, t1, float(k) / 4.0)
		var inside := not o.is_empty() and at >= float(o["t"]) and at < float(o["t1"])
		lv.append(receiver_level(o, at - float(o["t"])) if inside else 0.0)
	var surf := String(o.get("storm", "")) == "surf"
	var f_hs := 2.0 * sin(PI * minf(2400.0, float(rate) / 6.5) / float(rate))
	var f_ss := 2.0 * sin(PI * minf(900.0, float(rate) / 6.5) / float(rate))
	var h0 := 0.0
	var h1 := 0.0
	var s0 := 0.0
	var s1 := 0.0
	var span := float(n + warm - 1)
	for k in n + warm:
		var idx := first - warm + k
		var ts := float(idx) * dt
		var inside := not o.is_empty() and ts >= float(o["t"]) and ts < float(o["t1"])
		var x4 := float(k) / maxf(span, 1.0) * 4.0
		var i4 := mini(int(x4), 3)
		var level := lerpf(lv[i4], lv[i4 + 1], x4 - float(i4)) if inside else 0.0
		var hx := white(idx, 1) * (HISS_OPEN * level * 0.6 + HISS if inside else HISS) * share
		h0 += f_hs * h1
		h1 += f_hs * (hx - h0 - 1.1 * h1)
		var v := h1 * RX
		if surf and inside:
			var x := white(idx, 2) * SURF * level
			s0 += f_ss * s1
			s1 += f_ss * (x - s0 - 0.7 * s1)
			v += (s1 * 1.6 + x * 0.25) * share * RX
		if k >= warm:
			out[k - warm] = v
	if not o.is_empty() and not surf:
		_pops_into(out, o, first, rate, share)
	return out


## Io-B's pops that ring in the window of [param out] (its first sample [param first], at [param rate]) laid into it: each in
## the slot and of the size the live sound begins it, a burst of noise rung through its band and dying away.
static func _pops_into(out: PackedFloat32Array, o: Dictionary, first: int, rate: int, share: float) -> void:
	var seed := int(o.get("seed", 0))
	var dt := 1.0 / float(rate)
	var t0 := float(first) * dt - float(o["t"])
	var t1 := float(first + out.size() - 1) * dt - float(o["t"])
	var span := float(o["t1"]) - float(o["t"])
	for slot in range(int(floor((t0 - POP_TAIL) / POP_SLOT)), int(floor(t1 / POP_SLOT)) + 1):
		var u := float(slot) * POP_SLOT
		if u < 0.0 or u >= span:
			continue
		if unit(seed, slot) >= POP_RATE * POP_SLOT * receiver_level(o, u):
			continue
		var a := POP * lerpf(0.3, 1.0, unit(seed + 7, slot)) * share
		var fc := lerpf(900.0, 3200.0, unit(seed + 11, slot))
		var f := 2.0 * sin(PI * minf(fc, float(rate) / 6.5) / float(rate))
		var kd := exp(-1.0 / (POP_LEN * float(rate)))
		var lo := 0.0
		var bd := 0.0
		var at := int(round((float(o["t"]) + u) * float(rate)))
		for idx in range(at, mini(at + int(POP_TAIL * float(rate)), first + out.size())):
			var x := white(idx, 3 + slot % 7) * a
			lo += f * bd
			bd += f * (x - lo - 0.6 * bd)
			a *= kd
			if idx >= first:
				out[idx - first] += bd * RX


## A noise sample in [-1, 1) for sample [param i] and [param salt], the same every time: an integer mix.
static func white(i: int, salt: int) -> float:
	var h := (i * 73856093) ^ (salt * 19349663)
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 32768.0 - 1.0


## A number from 0 to 1 for [param seed] and [param k], the same every time: where a storm's pops and swells fall.
static func unit(seed: int, k: int) -> float:
	return float(absi(hash([seed, k])) % 100003) / 100003.0

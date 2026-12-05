extends RefCounted
class_name SynthKinds

## SynthKinds - the struck sounds a [Synth] recipe can be played by that are an algorithm, not a list of voices: a phone key's
## two tones, a thing set down on a table, a molded piece, a hit (Farnell, "Designing Sound", 2010; van den Doel, Kry and Pai,
## "FoleyAutomatic", SIGGRAPH 2001) - each set by its recipe's numbers ([constant Synth.PLAYS] says what each takes), each begun
## with the synth's voices and drawing from its generator in the order written here, so a seed is a sound. And what more than one
## asks: a number from a seed and a count ([method hash01]), a moving source's pitch ([method doppler_pitch]).


## A phone key's two tones (recipe [param r]: `rows`, `cols` Hz, `decay`, `amp`): `digit` (5 where it is not said) its row of
## three and its column, the row tone then the column's.
static func dtmf(s: Synth, r: Dictionary, item: Dictionary, to: Vector2) -> void:
	var digit := int(item.get("digit", 5))
	var row := clampi(digit / 3, 0, (r["rows"] as Array).size() - 1)
	var col := digit % (r["cols"] as Array).size()
	for f: Variant in [float(r["rows"][row]), float(r["cols"][col])]:
		s.kit.sine(f, s._val(r["decay"], item), s._val(r["amp"], item), to)


## A thing set down ([method Work.set_down]: `mass`, `size`, `kind`): the table's thump under it (`thump` - a low sine for a
## thing `ref` across, lower for a bigger one, held between `low` and `high`, at `share` of its level), a click of noise
## (`click`), and its material's ring ([method rings]). Its level `level` for a thing of `heavy` kilograms, by the root of its
## mass up to that; under `least`, nothing.
static func set_down(s: Synth, r: Dictionary, sounds: Dictionary, item: Dictionary, to: Vector2) -> void:
	var amp := float(r["level"]) * minf(sqrt(float(item["mass"]) / float(r["heavy"])), 1.0)
	if amp < float(r["least"]):
		return
	var size := maxf(float(item["size"]), float(r["smallest"]))
	var th: Dictionary = r["thump"]
	s.kit.sine(clampf(float(th["hz"]) * sqrt(float(th["ref"]) / size), float(th["low"]), float(th["high"])), float(th["decay"]),
		amp * float(th["share"]), to)
	var ck: Dictionary = r["click"]
	s.kit.burst(float(ck["burst"]), float(ck["q"]), float(ck["decay"]), amp * float(ck["share"]), to)
	rings(s, sounds, String(item["kind"]), size, amp, to)


## What a thing of material [param kind] (the set's `materials`: `f`, the lowest partial for a thing `ring_size` across; `ratios`,
## `decay`, `amp`) rings with, [param size] meters across, struck at [param amp]: each partial a sine, the higher shorter and
## quieter, none past what the rate can make. A material with no row only thumps.
static func rings(s: Synth, sounds: Dictionary, kind: String, size: float, amp: float, to: Vector2) -> void:
	var row: Variant = (sounds.get("materials", {}) as Dictionary).get(kind)
	if not (row is Dictionary):
		return
	var f0 := float(row["f"]) * pow(float(sounds["ring_size"]) / size, 0.6)
	var ratios: Array = row["ratios"]
	for k in ratios.size():
		var f := f0 * float(ratios[k])
		if f < float(s.rate) * 0.45:
			s.kit.sine(f, float(row["decay"]) / (1.0 + 0.5 * k), amp * float(row["amp"]) / (1.0 + k), to)


## A hard plastic piece ([WorkAssembly]'s press home, a piece pulled off, a plate dragged): small and stiff, so it rings high and
## is gone in a few milliseconds, higher the smaller it is (`f` for one 18 mm across, drawn a little either way); its `modes`
## `[ratio, level, share of the decay]` at `amp` times its `strength`, a tick of noise (`noise`), and a low knock of its `body`.
static func molded(s: Synth, r: Dictionary, item: Dictionary, to: Vector2) -> void:
	var strength := float(item.get("strength", 1.0))
	var size := clampf(float(item.get("size", 0.02)), 0.004, 0.08)
	var f := float(r["f"]) * pow(0.018 / size, 0.55) * lerpf(0.85, 1.2, s.kit.rand())
	var amp := float(r["amp"]) * strength
	for m: Variant in (r["modes"] as Array):
		var mode: Array = m
		s.kit.sine(minf(f * float(mode[0]), 9500.0), float(r["decay"]) * float(mode[2]), amp * float(mode[1]), to)
	s.kit.burst(minf(f * 1.6, 9000.0), 1.4, float(r["decay"]) * 0.5, amp * float(r["noise"]), to)
	if float(r.get("body", 0.0)) > 0.0:
		s.kit.sine(float(r["body_f"]) * lerpf(0.9, 1.1, s.kit.rand()), 0.022, amp * float(r["body"]), to)


## How loud a hit is (recipe [param r]): [param v] m/s of a change in a piece's speed - at `full` it is at `amp`, by the power
## `power` of that - a piece of [param weight], against [param against] (a hand gives only `hand` of it).
static func hit_level(r: Dictionary, v: float, weight: float, against: String) -> float:
	var amp := float(r["amp"]) * pow(minf(v / float(r["full"]), 1.6), float(r["power"])) \
		* clampf(pow(weight / 1.5, 0.3), 0.55, 1.4)
	return amp * float(r["hand"]) if against == "hand" else amp


## A piece hitting something, exactly as hard as it did (`strength` m/s on the record): gentle is quiet and dull - a mode `[ratio,
## level, the speed it takes to be heard, share of the decay]` comes in only past its speed - hard is loud and bright; a bigger
## piece is lower; the moment of contact a burst, sharper the harder; and what it struck rings as what it is made of, `share` of
## it, as a thing `thing` meters across. Under `least`, nothing.
static func hit(s: Synth, r: Dictionary, sounds: Dictionary, item: Dictionary, to: Vector2) -> void:
	var v := float(item.get("strength", 0.0))
	var against := String(item.get("against", "plastic"))
	var amp := hit_level(r, v, float(item.get("weight", 1.0)), against)
	if amp < float(r["least"]):
		return
	var size := clampf(float(item.get("size", 0.02)), 0.004, 0.08)
	var f := float(r["f"]) * pow(0.018 / size, 0.6) * lerpf(0.88, 1.14, s.kit.rand())
	for m: Variant in (r["modes"] as Array):
		var mode: Array = m
		if v >= float(mode[2]):
			s.kit.sine(minf(f * float(mode[0]) * lerpf(0.97, 1.03, s.kit.rand()), 9800.0), float(r["decay"]) * float(mode[3]), amp
				* float(mode[1]), to)
	s.kit.burst(minf(f * 1.7, 9000.0), 1.3, 0.0045, amp * clampf(v / float(r["full"]), 0.15, 1.0) * 0.9, to)
	rings(s, sounds, against, float(r["thing"]), amp * float(r["share"]), to)


## A number in [0, 1) from [param seed] and [param k], the same every time.
static func hash01(seed: int, k: int) -> float:
	return float(absi(hash([seed, k])) % 100003) / 100003.0


## A room's own tone (recipe [param r]), made once as a loop at [param rate]: Paul Kellet's economy pink noise, each ear its own,
## through a one-pole darkening (`dark`, its share a sample), brought to `rms`, `loop` seconds whose seam is eased into its start
## over `seam`; its noise Godot's own generator seeded `seed`. Pure; a worker's.
static func room(r: Dictionary, rate: int) -> PackedVector2Array:
	var n := int(float(r["loop"]) * rate)
	var seam := int(float(r["seam"]) * rate)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(r["seed"])
	var dark := float(r["dark"])
	var raw := PackedVector2Array()
	raw.resize(n + seam)
	var st := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var lp := Vector2.ZERO
	var sum := 0.0
	for i in n + seam:
		var w := Vector2(rng.randfn(), rng.randfn())
		st[0] = 0.99765 * st[0] + w.x * 0.0990460
		st[1] = 0.96300 * st[1] + w.x * 0.2965164
		st[2] = 0.57000 * st[2] + w.x * 1.0526913
		st[3] = 0.99765 * st[3] + w.y * 0.0990460
		st[4] = 0.96300 * st[4] + w.y * 0.2965164
		st[5] = 0.57000 * st[5] + w.y * 1.0526913
		var p := Vector2(st[0] + st[1] + st[2] + w.x * 0.1848, st[3] + st[4] + st[5] + w.y * 0.1848)
		lp = lp.lerp(p, dark)
		raw[i] = lp
		sum += lp.x * lp.x
	var k := float(r["rms"]) / sqrt(sum / float(n + seam))
	var out := PackedVector2Array()
	out.resize(n)
	for i in n:
		var v := raw[i]
		if i < seam:
			var f := float(i) / float(seam)
			v = raw[n + i] * sqrt(1.0 - f) + v * sqrt(f)
		out[i] = v * k
	return out


## The pitch factor a moving source (a `doppler` recipe [param r]) is heard at [param u] seconds into its pass.
static func doppler_pitch(r: Dictionary, u: float) -> float:
	var speed := float(r["speed"])
	var near := float(r["near"])
	var c := float(r["sound"])
	var tc := float(r["closest"])
	var te := u
	for _k in 4:
		var x := speed * (te - tc)
		te = u - sqrt(near * near + x * x) / c
	var xe := speed * (te - tc)
	var dist := sqrt(near * near + xe * xe)
	return c / (c + speed * xe / dist)

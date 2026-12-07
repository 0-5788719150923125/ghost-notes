extends "res://tests/unit_ok_case.gd"

## shush_unit - a shush held ([method Splice.shush_cut], [method Splice.chunk]) on a made word shaped as the neural voice says
## "Shh": 0.1 s of hiss that swells and dies, then a louder low murmur. It holds:
##
## - the word comes out a hiss as long as asked, and the murmur after it is gone (control: as made, most of the word's energy is
##   the murmur);
## - the splice makes no step: the fill begins on the take's own sample at the cut;
## - the held hiss is steady: its loudness wobbles little, as noise does (control: the made hiss, swelling and dying, wobbles
##   far more);
## - the held hiss fades out at its end, and the same word held twice is the same samples;
## - a word with no hiss to draw from (a murmur alone) is not held: no cut.
##
##   a unit of tests/voice/voice_units_check.gd (`-- --only=shush_unit`)

const SR := 22050


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pcm := PackedFloat32Array()
	pcm.resize(int(0.55 * SR))
	var prev := 0.0
	for i in pcm.size():
		var t := float(i) / SR
		var v := 0.0
		if t >= 0.05 and t < 0.15:
			# hiss: white noise, its lows taken off
			var w := rng.randf_range(-1.0, 1.0)
			v = 0.06 * (w - prev) * (0.2 + 0.8 * sin(PI * (t - 0.05) / 0.1))
			prev = w
		elif t >= 0.15 and t < 0.4:
			v = 0.25 * sin(TAU * 120.0 * t) * smoothstep(0.15, 0.17, t) * (1.0 - smoothstep(0.36, 0.4, t))
		pcm[i] = v
	print("-- as made")
	_ok(_murmur_share(pcm, 0, pcm.size()) > 0.8, "CONTROL: as made, most of the word is murmur (%.2f)"
		% _murmur_share(pcm, 0, pcm.size()))

	print("-- held")
	var target := 0.6
	var cut := Splice.shush_cut(pcm, 0.05, 0.4, target, 1.0, SR)
	_ok(not cut.is_empty(), "a word with hiss in it is held")
	if cut.is_empty():
		quit(1)
		return
	var fill: PackedFloat32Array = cut["fill"]
	var at := int(cut["at"])
	_ok(absf(fill[0] - pcm[at]) < 1e-6, "the fill begins on the take's own sample at the cut")
	var out: PackedFloat32Array = Splice.chunk(pcm, [{"tok": 0, "shush": target}], [{"index": 0, "t0": 0.05, "t1": 0.4}], 1.0,
		SR)["pcm"]
	var hiss_s := _hiss_seconds(out)
	_ok(hiss_s >= target * 0.8 and hiss_s <= target + 0.05, "it is a hiss %.2f s long, as asked (%.2f)" % [hiss_s, target])
	_ok(_murmur_share(out, 0, out.size()) < 0.05, "the murmur is gone (%.3f of the word)" % _murmur_share(out, 0, out.size()))
	var made_wobble := _wobble(pcm, int(0.05 * SR), int(0.15 * SR))
	var held_wobble := _wobble(fill, int(0.03 * SR), int(0.3 * SR))
	_ok(made_wobble > 0.25, "CONTROL: the made hiss, swelling and dying, wobbles (%.2f)" % made_wobble)
	_ok(held_wobble < 0.15, "the held hiss is steady, as noise is (%.2f)" % held_wobble)
	var n := fill.size()
	_ok(_rms(fill, n - int(0.03 * SR), n) < 0.2 * _rms(fill, 0, int(0.1 * SR)), "it fades out at its end")
	var again := Splice.shush_cut(pcm, 0.05, 0.4, target, 1.0, SR)
	_ok(again["fill"] == fill, "the same word held twice is the same samples")

	print("-- no hiss, no hold")
	var hum := PackedFloat32Array()
	hum.resize(int(0.3 * SR))
	for i in hum.size():
		hum[i] = 0.25 * sin(TAU * 120.0 * float(i) / SR)
	_ok(Splice.shush_cut(hum, 0.0, 0.3, target, 1.0, SR).is_empty(), "a murmur alone is not held")
	quit(1 if _fails > 0 else 0)


## The share of [param x]'s energy over [a, b) in frames that cross zero seldom (a murmur, not a hiss).
func _murmur_share(x: PackedFloat32Array, a: int, b: int) -> float:
	var low := 0.0
	var all := 0.0
	var win := int(0.02 * SR)
	var f := a
	while f + win <= b:
		var cross := 0
		var e := 0.0
		for k in range(1, win):
			if (x[f + k] >= 0.0) != (x[f + k - 1] >= 0.0):
				cross += 1
			e += x[f + k] * x[f + k]
		all += e
		if float(cross) / 0.02 < Splice.SHUSH_CROSSINGS:
			low += e
		f += win
	return low / maxf(all, 1e-12)


## How long [param x] is heard as hiss: its 10 ms frames that cross zero often and are louder than a tenth of its loudest.
func _hiss_seconds(x: PackedFloat32Array) -> float:
	var win := int(0.01 * SR)
	var loud := 0.0
	var f := 0
	while f + win <= x.size():
		loud = maxf(loud, _rms(x, f, f + win))
		f += win
	var n := 0
	f = 0
	while f + win <= x.size():
		var cross := 0
		for k in range(1, win):
			if (x[f + k] >= 0.0) != (x[f + k - 1] >= 0.0):
				cross += 1
		if float(cross) / 0.01 >= Splice.SHUSH_CROSSINGS and _rms(x, f, f + win) > 0.1 * loud:
			n += 1
		f += win
	return float(n) * 0.01


## How much [param x]'s loudness wobbles over [a, b): the spread of its 5 ms loudness over its mean.
func _wobble(x: PackedFloat32Array, a: int, b: int) -> float:
	var win := int(0.005 * SR)
	var v: Array = []
	var f := a
	while f + win <= b:
		v.append(_rms(x, f, f + win))
		f += win
	var mean := 0.0
	for e: Variant in v:
		mean += float(e)
	mean /= float(maxi(1, v.size()))
	var sq := 0.0
	for e: Variant in v:
		sq += (float(e) - mean) * (float(e) - mean)
	return sqrt(sq / float(maxi(1, v.size()))) / maxf(mean, 1e-9)


func _rms(x: PackedFloat32Array, a: int, b: int) -> float:
	var e := 0.0
	for i in range(maxi(a, 0), mini(b, x.size())):
		e += x[i] * x[i]
	return sqrt(e / float(maxi(1, mini(b, x.size()) - maxi(a, 0))))

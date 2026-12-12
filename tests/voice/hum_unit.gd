extends "res://tests/unit_ok_case.gd"

## hum_unit - a hum held longer ([method Splice.hum_cut]) on a made hum: a steady 160 Hz voice-like tone with its overtones. It
## holds:
##
## - the hold drifts as a voice does: its periods vary in length and its loudness wanders (control: the made hum itself, one
##   period laid again and again, varies by neither), slowly - one period is nearly the next (control: the same lengths in
##   another order are not);
## - a hum about as long as asked is left as it is;
## - it settles softer than its onset, and it fades out at its end;
## - it is as long as asked, and the same hum held twice is the same samples.
##
##   a unit of tests/voice/voice_units_check.gd (`-- --only=hum_unit`)

const SR := 22050
const F0 := 160.0


func _init() -> void:
	var pcm := PackedFloat32Array()
	var n := int(0.2 * SR)
	pcm.resize(n)
	for i in n:
		var t := float(i) / SR
		var env := smoothstep(0.0, 0.02, t) * (1.0 - smoothstep(0.17, 0.2, t))
		pcm[i] = env * 0.3 * (sin(TAU * F0 * t) + 0.5 * sin(TAU * 2.0 * F0 * t) + 0.25 * sin(TAU * 3.0 * F0 * t))
	var cut := Splice.hum_cut(pcm, 0.0, 0.2, 0.75, 1.0, SR)
	_ok(not cut.is_empty(), "a steady hum is held")
	if cut.is_empty():
		_end()
		return
	var fill: PackedFloat32Array = cut["fill"]
	_ok(absf(float(cut["add"]) - (0.75 - 0.2)) < 0.12, "held about as long as asked (%.2f s more)" % float(cut["add"]))
	var again := Splice.hum_cut(pcm, 0.0, 0.2, 0.75, 1.0, SR)
	_ok(again["fill"] == fill, "the same hum held twice is the same samples")
	var held := _periods(fill, 0, int(fill.size() * 0.5))
	var made := _periods(pcm, int(0.03 * SR), int(0.16 * SR))
	_ok(made["len_spread"] < 0.003 and made["peak_spread"] < 0.01,
		"control: the made hum, one period again and again, varies by neither (%.4f, %.4f)"
			% [made["len_spread"], made["peak_spread"]])
	_ok(held["len_spread"] > 0.006, "its periods vary in length (%.4f of a period)" % held["len_spread"])
	_ok(held["peak_spread"] > 0.04, "its loudness wanders from period to period (%.3f)" % held["peak_spread"])
	_ok(held["next"] < held["len_spread"] * 0.6, "and slowly: one period is nearly the next (%.4f against %.4f)"
		% [held["next"], held["len_spread"]])
	_ok(held["shuffled"] > held["len_spread"], "CONTROL: the same lengths shuffled jump (%.4f)" % held["shuffled"])
	_ok(Splice.hum_cut(pcm, 0.0, 0.2, 0.25, 1.0, SR).is_empty(), "a hum about as long as asked is left as it is")
	var onset := _rms(fill, 0, int(0.04 * SR))
	var settled := _rms(fill, int(fill.size() * 0.3), int(fill.size() * 0.45))
	var last := _rms(fill, fill.size() - int(0.03 * SR), fill.size())
	_ok(settled < onset * 0.85, "it settles softer than its onset (%.3f against %.3f)" % [settled, onset])
	_ok(last < onset * 0.2, "it fades out at its end (%.3f)" % last)
	_end()


func _end() -> void:
	print("hum_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## How the periods of [param x] from [param a] to [param b] vary: their lengths' spread (a share of the mean, between upward
## zero crossings) and their peaks' spread (a share of the mean).
func _periods(x: PackedFloat32Array, a: int, b: int) -> Dictionary:
	var ups: Array = []
	for i in range(maxi(a, 1), mini(b, x.size())):
		if x[i - 1] < 0.0 and x[i] >= 0.0:
			ups.append(float(i - 1) + (-x[i - 1]) / (x[i] - x[i - 1]))
	var lens: Array = []
	var peaks: Array = []
	for k in range(1, ups.size()):
		lens.append(float(ups[k]) - float(ups[k - 1]))
		var p := 0.0
		for i in range(int(ups[k - 1]), int(ups[k])):
			p = maxf(p, x[i])
		peaks.append(p)
	var other: Array = []
	for k in lens.size():
		other.append(lens[(k * 7) % lens.size()])
	return {"len_spread": _spread(lens), "peak_spread": _spread(peaks), "next": _step(lens), "shuffled": _step(other)}


## How far one of [param v] is from the next, as a share of their mean (rms).
func _step(v: Array) -> float:
	if v.size() < 3:
		return 0.0
	var d := 0.0
	var m := 0.0
	for k in range(1, v.size()):
		d += pow(float(v[k]) - float(v[k - 1]), 2.0)
		m += float(v[k])
	return sqrt(d / float(v.size() - 1)) / maxf(m / float(v.size() - 1), 1e-9)


func _spread(v: Array) -> float:
	if v.size() < 3:
		return 0.0
	var m := 0.0
	for x: float in v:
		m += x
	m /= v.size()
	var d := 0.0
	for x: float in v:
		d += (x - m) * (x - m)
	return sqrt(d / v.size()) / maxf(absf(m), 1e-9)


func _rms(x: PackedFloat32Array, a: int, b: int) -> float:
	var e := 0.0
	for i in range(a, b):
		e += x[i] * x[i]
	return sqrt(e / maxf(float(b - a), 1.0))

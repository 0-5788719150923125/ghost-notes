extends "res://tests/unit_ok_case.gd"

## Words sung by whoever says them (src/voice/auto_tune.gd): a unit of tests/voice/voice_units_check.gd (`--
## --only=auto_tune_unit`)
##
## - stepped down, a low voice sings each syllable of the word on its own note, each long enough to be one, and the rest of its
##   sentence on the last; its throat stays where it was. CONTROLS: what is said before the word is left to the sample, and so is
##   a sentence with no act.
## - its spans and sounds move with it, and none backward.
## - a talkbox puts its words on the machine's notes, and moves nothing in time.

const RATE := 22050
const VOICE := 56.0


func _init() -> void:
	var voice := _buzz(2.0)
	var got := [voice.duplicate(), PackedFloat32Array()]
	var spans := [{"index": 0, "t0": 0.0, "t1": 0.5}, {"index": 1, "t0": 0.5, "t1": 1.1}, {"index": 2, "t0": 1.1, "t1": 1.9}]
	var phones := []
	var at := 0.5
	for p: Array in [["h", 0.05], ["ɑ", 0.15], ["m", 0.05], ["ə", 0.07], ["n", 0.05], ["a", 0.15], ["z", 0.08]]:
		phones.append({"p": p[0], "t0": at, "t1": at + float(p[1]), "w": 1})
		at += float(p[1])
	AutoTune.onto(got, RATE, {"tokens": [{}, {"acts": [["step down", 1.0]]}, {}]}, spans, phones)
	var x: PackedFloat32Array = got[0]
	var home := AutoTune.lands(VOICE)
	_ok(home == AutoTune.LEAST and AutoTune.lands(220.0) == 57, "a growl ends on the lowest note, another voice on its own")
	var o := float(phones[2]["t0"])
	var nize := float(phones[4]["t0"])
	_ok(o - 0.5 >= AutoTune.BEAT - 0.01 and nize - o > 0.35 and spans[1]["t1"] - nize > 0.49, "each a note long: %.2f, %.2f, %.2f"
		% [o - 0.5, nize - o, float(spans[1]["t1"]) - nize])
	for look: Array in [[0.6, 5, "har"], [o + 0.1, 3, "mo"], [nize + 0.15, 0, "nize"],
		[float(spans[2]["t0"]) + 0.3, 0, "the rest"]]:
		var want := AutoTune._hz(home + int(look[1]))
		var hz := AutoTune.tracked(x, RATE).at(float(look[0]))
		_ok(absf(1200.0 * log(hz / want) / log(2.0)) < 25.0, "%s on its note: %.1f Hz, wanted %.1f" % [look[2], hz, want])
	_ok(x.slice(0, int(0.48 * RATE)) == voice.slice(0, int(0.48 * RATE)), "CONTROL: before the word, to the sample as it was")
	_ok(absf(_bright(x, 0.9) / _bright(voice, 0.9) - 1.0) < 0.35, "the throat where it was: %.0f, %.0f"
		% [_bright(x, 0.9), _bright(voice, 0.9)])
	var last := 0.0
	for p: Dictionary in phones:
		_ok(float(p["t0"]) >= last - 0.001, "%s after the one before" % p["p"])
		last = float(p["t1"])
	var plain := [voice.duplicate(), PackedFloat32Array()]
	AutoTune.onto(plain, RATE, {"tokens": [{}, {"acts": [["hit", 1.0]]}, {}]}, [], [])
	_ok(plain[0] == voice, "CONTROL: a sentence with no notes is as it was")
	var talk := [voice.duplicate(), PackedFloat32Array()]
	var act := [["talkbox", 1.0]]
	AutoTune.onto(talk, RATE, {"tokens": [{}, {"acts": act}, {"acts": act}]},
		[{"index": 1, "t0": 0.5, "t1": 1.1}, {"index": 2, "t0": 1.1, "t1": 1.9}], [])
	var y: PackedFloat32Array = talk[0]
	_ok(y.size() == voice.size(), "a talkbox moves nothing in time")
	for look: Array in [[0.8, 0], [1.6, 5]]:
		var want := AutoTune._hz(home + int(look[1]))
		_ok(_on(y, float(look[0]), want) > 2.0 * _on(voice, float(look[0]), want), "the machine's note at %.1f s" % look[0])
	print("auto_tune_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


# A low voice's buzz through a mouth at 700 Hz.
func _buzz(long: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var a := 0.0
	var b := 0.0
	var phase := 0.0
	for i in int(long * RATE):
		phase += VOICE / RATE
		var s := 0.0
		if phase >= 1.0:
			phase -= 1.0
			s = 1.0
		var now := s + 2.0 * 0.985 * cos(TAU * 700.0 / RATE) * a - 0.985 * 0.985 * b
		b = a
		a = now
		out.append(now * 0.1)
	return out


# How much of `x` round `t` lies on the first notes over `hz`.
func _on(x: PackedFloat32Array, t: float, hz: float) -> float:
	var sum := 0.0
	for h in range(1, 13):
		var re := 0.0
		var im := 0.0
		for i in 4410:
			var v := x[int(t * RATE) + i] * (0.5 - 0.5 * cos(TAU * i / 4410.0))
			re += v * cos(TAU * hz * h * i / RATE)
			im += v * sin(TAU * hz * h * i / RATE)
		sum += re * re + im * im
	return sum


# How high `x` sounds round `t`, whatever its note (Hz).
func _bright(x: PackedFloat32Array, t: float) -> float:
	var moves := 0.0
	var loud := 0.0
	for i in range(int(t * RATE), int((t + 0.15) * RATE)):
		moves += (x[i] - x[i - 1]) * (x[i] - x[i - 1])
		loud += x[i] * x[i]
	return asin(sqrt(moves / loud) / 2.0) * RATE / PI

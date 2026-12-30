extends "res://tests/unit_ok_case.gd"

## One performance heard as two (src/voice/doubled.gd): a unit of tests/voice/voice_units_check.gd (`-- --only=doubled_unit`)
##
## - doubled, the ears differ, more the further the dial; their mean is the take, as only the difference is made. CONTROL: at 0
##   nothing is laid between them.
## - neither ear is the louder one.
## - a low hum is left alike in both, where a voice's middle is not.
## - a spread the take had (a recording of two channels) is kept under it.

const RATE := 24000


func _init() -> void:
	var voice := _tone(420.0)
	var little := Doubled.spread(voice, RATE, 0.3)
	var most := Doubled.spread(voice, RATE, 1.0)
	_ok(_loud(little) > 0.001 and _loud(most) > _loud(little) * 3.0, "wider the further the dial: %.4f, %.4f" % [_loud(little),
		_loud(most)])
	_ok(_loud(most) < _loud(voice), "never as much as the take itself: %.3f of %.3f" % [_loud(most), _loud(voice)])
	var none := [voice, PackedFloat32Array()]
	Doubled.onto(none, RATE, 0.0)
	_ok((none[1] as PackedFloat32Array).is_empty(), "CONTROL: at 0, one take in both ears")
	var left := PackedFloat32Array()
	var right := PackedFloat32Array()
	for i in voice.size():
		left.append(voice[i] + most[i])
		right.append(voice[i] - most[i])
	_ok(absf(linear_to_db(_loud(left) / _loud(right))) < 1.5, "neither ear is the louder: %.2f dB"
		% linear_to_db(_loud(left) / _loud(right)))
	var low := _loud(Doubled.spread(_tone(45.0), RATE, 1.0)) / _loud(_tone(45.0))
	_ok(low < 0.35 * _loud(most) / _loud(voice), "a hum is left alike in both: %.3f against %.3f"
		% [low, _loud(most) / _loud(voice)])
	var had := PackedFloat32Array()
	had.resize(voice.size())
	had.fill(0.25)
	var got := [voice, had]
	Doubled.onto(got, RATE, 1.0)
	_ok(is_equal_approx((got[1] as PackedFloat32Array)[100], 0.25 + most[100]) and got[0] == voice,
		"a recording's own spread kept")
	print("doubled_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _tone(hz: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in RATE * 2:
		out.append(0.4 * sin(TAU * hz * i / RATE) + 0.1 * sin(TAU * hz * 2.7 * i / RATE))
	return out


func _loud(x: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in x:
		sum += v * v
	return sqrt(sum / maxi(x.size(), 1))

extends "res://tests/unit_ok_case.gd"

## A bell struck ([StruckBell]): a larger one is lower and rings longer, it dies away, and it is never past full.


static func _loud(a: PackedFloat32Array, from: float, to: float) -> float:
	var s := 0.0
	var n := 0
	for i in range(int(from * StruckBell.RATE), mini(int(to * StruckBell.RATE), a.size())):
		s += a[i] * a[i]
		n += 1
	return sqrt(s / maxf(n, 1.0))


func _init() -> void:
	var r := Synth.sound("environment", "bells")
	_ok(StruckBell.prime(0.9, r) < StruckBell.prime(0.3, r) * 0.6, "a larger bell is lower")
	var big := StruckBell.rung(0.9, 0.6, 1500.0, 1.0, r)
	var small := StruckBell.rung(0.3, 0.6, 1500.0, 1.0, r)
	_ok(big.size() > small.size(), "...and rings longer")
	var most := 0.0
	for v in big:
		most = maxf(most, absf(v))
	_ok(most > 0.01 and most <= 1.0, "it sounds, never past full (%.2f)" % most)
	_ok(_loud(big, 0.1, 0.6) > _loud(big, 8.0, 8.5) * 4.0, "it dies away")
	_ok(not is_equal_approx(_loud(big, 0.1, 0.6), 0.0), "THE CONTROL: it was heard at all")
	quit(0 if _fails == 0 else 1)

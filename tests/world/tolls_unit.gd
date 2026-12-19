extends "res://tests/unit_ok_case.gd"

## Tolls: a bell is at the end of its swing at every stroke heard, crosses between them, and hangs still where none is heard.


func _init() -> void:
	var strokes := PackedVector2Array([Vector2(10, 0.5), Vector2(13, 1.0), Vector2(16, 1.0), Vector2(60, 0.5), Vector2(63, 1.0)])
	var still := Tolls.swung(strokes, 3.0, 0.0) == 0.0 and Tolls.swung(strokes, 3.0, 45.0) == 0.0
	_ok(still, "it hangs still before it rings and between its ringings")
	var ends := true
	for s in strokes:
		ends = ends and absf(Tolls.swung(strokes, 3.0, s.x)) > 0.6 * Tolls.SWING
	_ok(ends, "it is out at the end of its swing at each stroke")
	_ok(Tolls.swung(strokes, 3.0, 10.0) * Tolls.swung(strokes, 3.0, 13.0) < 0.0 and absf(Tolls.swung(strokes, 3.0, 11.5)) < 0.02,
		"...the other way each time, hanging down halfway")
	var jump := 0.0
	var was := 0.0
	for i in 9000:
		var now := Tolls.swung(strokes, 3.0, i * 0.01)
		jump = maxf(jump, absf(now - was))
		was = now
	_ok(jump < 0.02, "it never jumps (%.4f rad in a hundredth of a second)" % jump)
	var sound: Dictionary = Soundscape.of_table({"sound": {"bells": {"first": 5.0}}}, 3)["sound"]
	var t := Tolls.of(sound, 3)
	var heard := Soundscape.strokes_of(sound["bells"], SynthPlace.bell_salt(3, "bells"), 0.0, 60.0)
	_ok(heard.size() > 0 and absf(t.at(heard[0].x).x) > 0.2, "the strokes are the ones its sound plays")
	_ok(Tolls.of({}, 3).at(5.0) == Vector4.ZERO, "control: with no bell heard none moves")
	quit(1 if _fails > 0 else 0)

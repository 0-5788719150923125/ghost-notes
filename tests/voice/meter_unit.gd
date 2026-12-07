extends "res://tests/unit_ok_case.gd"

## Test for the voice's meter as a microphone received it ([member VoiceFX.meter], [method VoiceFX.meter_at]): what the camera's
## flip screen shows of the voice ([ScreenPart]).
##
##   a unit of tests/voice/voice_units_check.gd (`-- --only=meter_unit`)
##
## - SILENCE READS AS SILENCE: a reading at the meter's floor, and past its end, is far under any scale, so the recorder's gain
##   laid on it and the hands' quiet room added to it show only the room (the control: a voice at -30 dBFS reads -30, and with the
##   gain it is lifted by the gain).


func _init() -> void:
	var m := PackedByteArray([VoiceFX.meter_byte(-90.0), VoiceFX.meter_byte(-90.0), VoiceFX.meter_byte(-30.0),
		VoiceFX.meter_byte(-30.0)])
	var quiet := VoiceFX.meter_at(m, 0.0)
	var said := VoiceFX.meter_at(m, 1.0 / VoiceFX.METER_RATE)
	var past := VoiceFX.meter_at(m, 5.0)
	_ok(quiet.x <= -100.0 and past.y <= -100.0 and is_equal_approx(said.x, -30.0),
		"a voice under the floor reads %.1f and past the end %.1f (the control: one at -30 reads %.1f)"
			% [quiet.x, past.y, said.x])
	var gain := 11.8
	var room := -58.0
	var shown := ScreenPart._added_db(room, quiet.x + gain)
	var spoken := ScreenPart._added_db(room, said.x + gain)
	_ok(absf(shown - room) < 0.1 and absf(spoken - (-30.0 + gain)) < 0.1,
		"a silent voice at +%.1f dB of gain shows %.1f over a room at %.1f (the control: one at -30 shows %.1f)"
			% [gain, shown, room, spoken])
	# live, the camera's meters read what the panel's meter reads: the Master as heard
	var screen := ScreenPart.new()
	_ok(not Graphics.exporting() and screen._levels(3.0) == Mixer.peak(&"master"),
		"live, the camera's meters read %s where the Master reads %s" % [screen._levels(3.0), Mixer.peak(&"master")])
	if screen is Node:
		(screen as Object).free()
	print("meter_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)

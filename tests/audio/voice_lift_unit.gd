extends "res://tests/unit_ok_case.gd"

## voice_lift_unit - the voice heard over what is made by lifting it, never lowering the rest ([method VoiceLift.lifted]), on made
## levels:
##
## - a voice under loud hands is lifted until it is OVER_DB over them, and lifted no further than MOST_DB under hands far louder;
## - the lift falls away as the hands fade, slower than it rose;
## - the controls: hands quieter than the voice lift nothing, and loud hands with no voice speaking lift nothing.
##
##   a unit of tests/audio/audio_units_check.gd (`-- --only=voice_lift_unit`)


func _init() -> void:
	var under := _run(-30.0, -26.0, 3.0)
	_ok(absf(float(under["voice"]) + float(under["lift"]) - (-26.0 + VoiceLift.OVER_DB)) < 0.5,
		"a voice at -30 dB under hands at -26 dB is lifted %.1f dB, to %.1f dB over them" % [under["lift"],
		float(under["voice"]) + float(under["lift"]) + 26.0])
	var far := _run(-30.0, -6.0, 3.0)
	_ok(absf(float(far["lift"]) - VoiceLift.MOST_DB) < 0.2, "under hands far louder it is lifted no further than %.0f dB (%.1f)"
		% [VoiceLift.MOST_DB, far["lift"]])
	var rise_half := _time_to(-30.0, -26.0, {"voice": -30.0, "made": -26.0, "lift": 0.0}, 5.0)
	var faded := {"voice": -30.0, "made": -26.0, "lift": 10.0}
	var fall_half := _time_to(-30.0, -80.0, faded, 5.0)
	_ok(fall_half > rise_half * 3.0, "it falls away as the hands fade (half in %.2f s), slower than it rose (%.2f s)"
		% [fall_half, rise_half])
	_ok(float(_run(-24.0, -40.0, 3.0)["lift"]) < 0.01, "control: hands quieter than the voice lift nothing")
	_ok(float(_run(-80.0, -20.0, 3.0)["lift"]) < 0.01, "control: loud hands and no voice speaking lift nothing")
	print("voice_lift_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## The lift after [param secs] of a voice at [param voice] and hands at [param made], 60 frames a second, from nothing.
func _run(voice: float, made: float, secs: float) -> Dictionary:
	var st := {"voice": VoiceLift.FLOOR_DB, "made": VoiceLift.FLOOR_DB, "lift": 0.0}
	for i in int(secs * 60.0):
		st = VoiceLift.lifted(st, voice, made, 1.0 / 60.0)
	return st


## How long from [param from] until the lift has gone half way to where it settles, with the voice and hands held there.
func _time_to(voice: float, made: float, from: Dictionary, secs: float) -> float:
	var settled := float(_run(voice, made, secs)["lift"])
	var start := float(from["lift"])
	var st := from.duplicate()
	for i in int(secs * 60.0):
		st = VoiceLift.lifted(st, voice, made, 1.0 / 60.0)
		if absf(float(st["lift"]) - start) >= absf(settled - start) * 0.5:
			return float(i + 1) / 60.0
	return secs

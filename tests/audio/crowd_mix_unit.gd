extends "res://tests/unit_ok_case.gd"

## How a crowd is heard as it is set (src/audio/crowd_mix.gd), and a crowd bed hearing it: a unit of
## tests/audio/audio_units_check.gd (`-- --only=crowd_mix_unit`)
##
## - As drawn ({}), a voice is heard at its own level (control: Level +6 is 6 dB louder).
## - Spread scales each voice's distance from the crowd's middle in dB: 0 every voice at the middle, 2 twice as far either side;
##   the middle voice never moves.
## - A tier's own level moves that tier alone; Level at its least is off (a gain of none).
## - The middle of an even crowd is between its two middle voices.
## - A crowd bed asks its mix as it renders: its Level heard (control: as drawn, the frames of a bed with no mix), and its Duck
##   taken from the mix.

const SR := 8000


func _init() -> void:
	_drawn()
	_spread()
	_tiers()
	_middle()
	_bed()
	quit(1 if _fails > 0 else 0)


func _drawn() -> void:
	_ok(is_equal_approx(CrowdMix.db_of(-20.0, "far", -24.0, {}), -20.0), "as drawn, a voice is heard at its own level")
	_ok(is_equal_approx(CrowdMix.db_of(-20.0, "far", -24.0, {"level": 6.0}), -14.0), "THE CONTROL: Level +6 is 6 dB louder")


func _spread() -> void:
	_ok(is_equal_approx(CrowdMix.db_of(-20.0, "far", -24.0, {"spread": 0.0}), -24.0), "Spread 0: every voice at the middle")
	_ok(is_equal_approx(CrowdMix.db_of(-20.0, "far", -24.0, {"spread": 2.0}), -16.0)
		and is_equal_approx(CrowdMix.db_of(-28.0, "far", -24.0, {"spread": 2.0}), -32.0), "Spread 2: twice as far either side")
	_ok(is_equal_approx(CrowdMix.db_of(-24.0, "far", -24.0, {"spread": 2.0}), -24.0), "the middle voice never moves")


func _tiers() -> void:
	var mix := {"tiers": {"near": 5.0}}
	_ok(is_equal_approx(CrowdMix.db_of(-20.0, "near", -24.0, mix), -15.0)
		and is_equal_approx(CrowdMix.db_of(-20.0, "far", -24.0, mix), -20.0), "a tier's own level moves that tier alone")
	_ok(CrowdMix.gain_of(-20.0, "far", -24.0, {"level": CrowdMix.LEVEL_LEAST}) == 0.0
		and CrowdMix.gain_of(-20.0, "far", -24.0, {"level": CrowdMix.LEVEL_LEAST + 1.0}) > 0.0, "Level at its least is off")


func _middle() -> void:
	_ok(is_equal_approx(CrowdMix.middle_of(PackedFloat32Array([-30.0, -10.0, -20.0])), -20.0)
		and is_equal_approx(CrowdMix.middle_of(PackedFloat32Array([-30.0, -10.0, -20.0, -12.0])), -16.0),
		"the middle is the middle voice, or between the two middle voices")


func _voice(level: float, tier: String) -> Dictionary:
	var left: Array = []
	var right: Array = []
	for i in 3:
		var clip := PackedFloat32Array()
		clip.resize(int(0.8 * SR))
		clip.fill(0.1)
		left.append(clip)
		right.append(clip.duplicate())
	return {"left": left, "right": right, "speaks": {"every": 1.5}, "level": level, "tier": tier, "seed": 5, "spread": 0.0}


func _bed() -> void:
	var plain := ChorusBed.new([_voice(-6.0, "far")], SR).render(SR * 6)
	var asked := ChorusBed.new([_voice(-6.0, "far")], SR)
	asked.mix_of = func() -> Dictionary: return {}
	var same := asked.render(SR * 6)
	var mix := {"level": -6.0206, "duck": 3.0}
	var lowered := ChorusBed.new([_voice(-6.0, "far")], SR)
	lowered.mix_of = func() -> Dictionary: return mix
	var down := lowered.render(SR * 6)
	var a := 0.0
	var b := 0.0
	var differs := false
	for i in plain.size():
		a += absf(plain[i].x)
		b += absf(down[i].x)
		differs = differs or not plain[i].is_equal_approx(same[i])
	_ok(not differs, "THE CONTROL: a bed asking a mix that is as drawn renders the frames of one with no mix")
	_ok(a > 0.0 and absf(b / a - 0.5) < 0.01, "a bed hears its mix's Level as it renders (%.3f)" % (b / a if a > 0.0 else 0.0))
	var voice := PackedVector2Array()
	voice.resize(64)
	lowered.mix(voice)
	_ok(is_equal_approx(lowered.duck, 3.0), "its Duck is the mix's")

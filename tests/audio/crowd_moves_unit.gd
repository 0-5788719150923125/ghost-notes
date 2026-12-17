extends "res://tests/unit_ok_case.gd"

## The voices of a crowd that move (src/audio/crowd_moves.gd), and a crowd bed mixing one: a unit of
## tests/audio/audio_units_check.gd (`-- --only=crowd_moves_unit`)
##
## - Only the nearer half of a crowd moves, about as many of it as the shares say (control: shares of 0 move none).
## - A walk-by's line is loudest at its middle and goes from one ear to the other; one that comes and goes grows for tens of
##   seconds, is loudest where it passes, fades as it goes, and is silent where one walk gives way to the next.
## - A crowd bed hears a moving voice from one side and then the other across one line (control: the same voice standing still
##   is even between the ears), and the frames are the same however the stretch is sliced.

const SR := 8000


func _init() -> void:
	_who_moves()
	_walk_by()
	_come_go()
	_bed()
	quit(1 if _fails > 0 else 0)


func _who_moves() -> void:
	var mix := {"walk_by": 0.3, "come_go": 0.2}
	var walks := 0
	var comes := 0
	var below := 0
	for i in 2000:
		var m := CrowdMoves.of(i, -10.0, -12.0, mix)
		if String(m.get("kind", "")) == "walk_by":
			walks += 1
		elif String(m.get("kind", "")) == "come_go":
			comes += 1
		if not CrowdMoves.of(i, -14.0, -12.0, mix).is_empty():
			below += 1
	_ok(absi(walks - 600) < 90 and absi(comes - 400) < 80, "as many move as the shares say: %d walk by, %d come and go" % [walks,
		comes])
	_ok(below == 0, "a voice under the crowd's middle stays where it is")
	var none := 0
	for i in 500:
		if not CrowdMoves.of(i, -10.0, -12.0, {"walk_by": 0.0, "come_go": 0.0}).is_empty():
			none += 1
	_ok(none == 0, "control: shares of 0 move nobody")


func _walk_by() -> void:
	var m := {"kind": "walk_by", "near": 1.5, "speed": 1.6, "angle": 0.0, "way": 1, "every": 0.0, "phase": 0.0}
	var start := CrowdMoves.ears(m, 10.0, 10.0, 4.0, 0)
	var middle := CrowdMoves.ears(m, 12.0, 10.0, 4.0, 0)
	var end := CrowdMoves.ears(m, 14.0, 10.0, 4.0, 0)
	_ok(middle.length() > start.length() * 1.4 and middle.length() > end.length() * 1.4,
		"a walk-by is loudest at its line's middle: %.2f, %.2f, %.2f" % [start.length(), middle.length(), end.length()])
	_ok(signf(start.x - start.y) != signf(end.x - end.y) and absf(start.x - start.y) > 0.4,
		"...and goes from one ear to the other: %s to %s" % [start, end])
	var other := CrowdMoves.ears(m, 10.0, 10.0, 4.0, 1001)
	_ok(signf(other.x - other.y) != signf(start.x - start.y), "a line drawn otherwise passes the other way")


func _come_go() -> void:
	var m := {"kind": "come_go", "near": 2.0, "speed": 0.9, "angle": 70.0, "way": 1, "every": 100.0, "phase": 0.0}
	var at := func(t: float) -> float: return CrowdMoves.ears(m, t, 0.0, 3.0, 0).length()
	_ok(float(at.call(1.0)) < 0.02 and float(at.call(99.0)) < 0.02, "silent where one walk gives way to the next: %.3f, %.3f"
		% [at.call(1.0), at.call(99.0)])
	_ok(float(at.call(20.0)) < float(at.call(35.0)) and float(at.call(35.0)) < float(at.call(45.0))
		and float(at.call(45.0)) < float(at.call(50.0)), "it grows as it comes nearer over tens of seconds")
	_ok(float(at.call(50.0)) > float(at.call(60.0)) and float(at.call(60.0)) > float(at.call(80.0)), "...and fades as it goes")
	var still := CrowdMoves.ears({}, 50.0, 0.0, 3.0, 0)
	_ok(still == Vector2.ONE, "a voice that stays is heard as it is")


func _bed() -> void:
	var clip := PackedFloat32Array()
	clip.resize(SR * 4)
	clip.fill(0.25)
	var voice := {"left": [clip], "right": [clip], "speaks": {"act": "steady", "every": 30.0, "burst": 1.0}, "level": 0.0,
		"tier": "", "spread": 0.0, "seed": 7}
	var bed := ChorusBed.new([voice], SR, 0.0)
	var job: Dictionary = bed.call("_job", 0, SR * 60)
	var still: Array = ChorusBed.made(job)
	var walking := job.duplicate(true)
	(walking["voices"][0] as Dictionary)["moves"] = {"kind": "walk_by", "near": 1.2, "speed": 1.6, "angle": 0.0, "way": 1,
		"every": 0.0, "phase": 0.0}
	var moved: Array = ChorusBed.made(walking)
	var first := -1
	for i in (moved[0] as PackedFloat32Array).size():
		if absf((moved[0] as PackedFloat32Array)[i]) + absf((moved[1] as PackedFloat32Array)[i]) > 0.0:
			first = i
			break
	_ok(first >= 0, "the moving voice says its line")
	if first < 0:
		return
	var a := first + SR / 4
	var b := first + SR * 4 - SR / 4
	var lr_a := (moved[0] as PackedFloat32Array)[a] - (moved[1] as PackedFloat32Array)[a]
	var lr_b := (moved[0] as PackedFloat32Array)[b] - (moved[1] as PackedFloat32Array)[b]
	_ok(signf(lr_a) != signf(lr_b) and absf(lr_a) > 0.05, "heard from one side, then the other: %.3f, %.3f" % [lr_a, lr_b])
	_ok(is_equal_approx((still[0] as PackedFloat32Array)[a], (still[1] as PackedFloat32Array)[a]),
		"control: standing still, it is even between the ears")
	var half := walking.duplicate(true)
	half["n"] = SR * 30
	var second := walking.duplicate(true)
	second["from"] = SR * 30
	second["n"] = SR * 30
	var p1: Array = ChorusBed.made(half)
	var p2: Array = ChorusBed.made(second)
	var same := true
	for i in range(0, SR * 60, 97):
		var got := (p1[0] as PackedFloat32Array)[i] if i < SR * 30 else (p2[0] as PackedFloat32Array)[i - SR * 30]
		if not is_equal_approx(got, (moved[0] as PackedFloat32Array)[i]):
			same = false
			break
	_ok(same, "the same frames however the stretch is sliced")

extends "res://tests/unit_ok_case.gd"

## attention_unit - what the eye turned to is seen ([AttentionPart]), held on plain looks with no format mounted:
##
## - a look held at least `look_least` from its start, then let go of after its linger (control: as handed, gone at its own end);
## - a glance the next cuts sooner than `glance_least` is not taken (control: a look of a kind read is taken however short);
## - the eye never leaves for the whole view for less than `away_least` (control: with the whole view next, it goes);
## - two looks at one thing within `same_bridge` are one, held between them (control: at another thing, not bridged);
## - with `follows: eased` the shot at a moment is the same come to frame by frame or at once (control: its springs' are not), the
##   eye goes straight on from one look to the next, a spot that moves is followed and a half weight goes half the way.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=attention_unit`)

var _part: AttentionPart


func _init() -> void:
	_part = AttentionPart.new()
	for k: Variant in AttentionPart.FIELDS:
		_part.settings[k] = AttentionPart.FIELDS[k]["default"]
	_part.settings["read"] = ["text"]
	var radar := {"aim": Vector3(1, 0, 0), "eye": Vector3.ZERO, "fov": 30.0}
	var phone := {"aim": Vector3(0, 0, 1), "eye": Vector3.ZERO, "fov": 30.0}
	var home := {"aim": Vector3(0, 0, -1), "eye": Vector3.ZERO, "fov": 40.0}
	var least := float(_part.setting("look_least"))
	var held := _part.settle([{"t0": 0.0, "t1": 2.0, "spot": radar}], home)
	_part.look_at(held, home)
	var at_least := _part.at(least - 0.3) == radar
	_part.look_at([{"t0": 0.0, "t1": 2.0, "spot": radar, "linger": 0.0}], home)
	_ok(at_least and _part.at(least - 0.3) == home, "a look is held %.0f s, then let go of (control: as handed, gone at its end)"
		% least)
	var cut := _part.settle([{"t0": 0.0, "t1": 8.0, "spot": radar}, {"t0": 1.0, "t1": 9.0, "spot": phone}], home)
	var read := _part.settle([{"t0": 0.0, "t1": 8.0, "spot": radar, "kind": "text"}, {"t0": 1.0, "t1": 9.0, "spot": phone}], home)
	_ok(cut.size() == 1 and cut[0]["spot"] == phone and read.size() == 2,
		"a glance cut by the next is not taken (%d looks), a look read is (%d)" % [cut.size(), read.size()])
	var away := _part.settle([{"t0": 0.0, "t1": 12.0, "spot": radar}, {"t0": 16.0, "t1": 30.0, "spot": phone}], home)
	var to_home := _part.settle([{"t0": 0.0, "t1": 12.0, "spot": radar}, {"t0": 16.0, "t1": 30.0, "spot": home}], home)
	_ok(float(away[0]["t1"]) >= 16.0 and float(to_home[0]["t1"]) < 16.0,
		"the eye stays rather than ease to the whole view and straight back (held to %.1f; control: the whole view next, %.1f)"
		% [float(away[0]["t1"]), float(to_home[0]["t1"])])
	var twice := _part.settle([{"t0": 0.0, "t1": 12.0, "spot": radar}, {"t0": 40.0, "t1": 52.0, "spot": radar}], home)
	var apart := _part.settle([{"t0": 0.0, "t1": 12.0, "spot": radar}, {"t0": 40.0, "t1": 52.0, "spot": phone}], home)
	_ok(float(twice[0]["t1"]) >= 40.0 and float(apart[0]["t1"]) < 40.0,
		"two looks at one thing within the bridge are one (control: at another thing, %.1f)" % float(apart[0]["t1"]))
	_part.free()
	_eased()
	print("attention_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _eased() -> void:
	var home := {"aim": Vector3.ZERO, "eye": Vector3(0, 1, 2), "fov": 40.0}
	var near := {"aim": Vector3(0.4, 0, 0), "eye": Vector3(0.4, 0.4, 0.6), "fov": 30.0}
	var far := {"aim": Vector3(-0.4, 0, 0), "eye": Vector3(-0.4, 0.4, 0.6), "fov": 30.0}
	var two := [{"t0": 1.0, "t1": 12.0, "spot": near, "linger": 1.0}, {"t0": 12.0, "t1": 20.0, "spot": far, "linger": 1.0}]
	var walked := _eased_part(two, home)
	for i in 420:
		walked.shot(float(i) / 30.0)
	var here := walked.shot(14.0)
	var there := _eased_part(two, home).shot(14.0)
	var springs := CameraFollow.new([1.0, 1.0, 1.0], 0, 0.1)
	springs.snap([home["aim"], home["eye"], home["fov"]])
	for i in 30:
		springs.step([near["aim"], near["eye"], near["fov"]], 1.0 / 30.0, springs.value(1))
	_ok(here.eye == there.eye and here.at == there.at and here.fov == there.fov
		and (springs.value(1) as Vector3).distance_to(near["eye"]) > 0.1,
		"eased, a moment has one shot however it is come to (control: springs are %.2f m short of it a second on)"
		% (springs.value(1) as Vector3).distance_to(near["eye"]))
	var back := 0.0
	for i in 60:
		back = maxf(back, walked.shot(12.0 + float(i) * 0.1).eye.z)
	_ok(walked.shot(11.9).eye.is_equal_approx(near["eye"]) and walked.shot(19.9).eye.is_equal_approx(far["eye"]) and back < 0.8
		and walked.shot(40.0).eye.is_equal_approx(home["eye"]),
		"it goes straight on from one look to the next (never past %.2f m back; home is 2 m), and home after the last" % back)
	var moves := near.duplicate()
	moves["frame"] = func(_w: EyeShot.Want, t: float) -> EyeShot: return EyeShot.of(Vector3(t * 0.01, 0.4, 0.6), Vector3.ZERO, 30.0)
	var follows := _eased_part([{"t0": 0.0, "t1": 90.0, "spot": moves}], home)
	var half := _eased_part([{"t0": 0.0, "t1": 90.0, "spot": near, "weight": 0.5}], home)
	_ok(is_equal_approx(follows.shot(60.0).eye.x, 0.6) and is_equal_approx(follows.shot(70.0).eye.x, 0.7)
		and is_equal_approx(half.shot(60.0).at.x, 0.2),
			"a spot that moves is followed, and a look of half the weight goes half way")
	for p: AttentionPart in _made:
		p.free()


var _made: Array[AttentionPart] = []


func _eased_part(looks: Array, home: Dictionary) -> AttentionPart:
	var p := AttentionPart.new()
	for k: Variant in AttentionPart.FIELDS:
		p.settings[k] = AttentionPart.FIELDS[k]["default"]
	p.settings["follows"] = "eased"
	p.look_at(looks, home)
	_made.append(p)
	return p

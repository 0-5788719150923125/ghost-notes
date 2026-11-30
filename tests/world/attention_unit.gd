extends "res://tests/unit_case.gd"

## attention_unit - what the eye turned to is seen ([AttentionPart]), held on plain looks with no format mounted:
##
## - a look held at least `look_least` from its start, then let go of after its linger (control: as handed, gone at its own end);
## - a glance the next cuts sooner than `glance_least` is not taken (control: a look of a kind read is taken however short);
## - the eye never leaves for the whole view for less than `away_least` (control: with the whole view next, it goes);
## - two looks at one thing within `same_bridge` are one, held between them (control: at another thing, not bridged).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=attention_unit`)

var _fails := 0
var _part: AttentionPart


func _init() -> void:
	_part = AttentionPart.new()
	for k in AttentionPart.FIELDS:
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
	print("attention_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1

extends "res://tests/unit_case.gd"

## Is a place worked over by a hand's own motion ([constant Motions.LAWS] `rub`, [method WorkLaws.rub_at])? Each item names its
## control, which must fail the assertion.
##
## - A rub is made safe with its place and its way, an unknown verb law left as strokes (control: a rub with no place is refused).
## - Its strokes go back and forth along its heading, a reach either way, on the surface (control: headed a quarter turn round,
##   the same rub goes the other way across).
## - Taps rise off the surface and land on it again (control: strokes, which stay on it, rise less).
## - It is a pure function of its act: the same rub at the same moment is the same place (control: a longer act is another rub).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=rub_unit`)

var _fails := 0


func _init() -> void:
	_made_safe()
	_strokes()
	_taps()
	_pure()
	print("rub_unit: %s (%d failures)" % ["ALL OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _made_safe() -> void:
	var notes := PackedStringArray()
	var law := Motions.sanitize_law({"law": "rub", "at": [0, 0, 0], "rub": {"law": "scrub", "pace": 2.0, "reach": 3.0}}, notes)
	_ok(law.get("rub") is Dictionary and String((law["rub"] as Dictionary)["law"]) == "strokes" and law.get("at") is Vector3
		and not notes.is_empty(), "a rub keeps its place and its way, an unknown law left as strokes and said (%s, %s)"
			% [law, notes])
	var none := Motions.sanitize_law({"law": "rub", "rub": {"law": "strokes"}}, PackedStringArray())
	_ok(none.is_empty(), "control: a rub with no place is refused (%s)" % none)


## How far it goes across x and z, and how high, over an act of [param d] seconds.
func _spread(rub: Dictionary, d: float) -> Dictionary:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var t := 0.0
	while t <= d:
		var p := WorkLaws.rub_at(rub, t, d, 1)
		lo = lo.min(p)
		hi = hi.max(p)
		t += 1.0 / 60.0
	return {"x": hi.x - lo.x, "z": hi.z - lo.z, "y": hi.y, "low": lo.y}


func _strokes() -> void:
	var along := _spread({"law": "strokes", "pace": 1.5, "reach": 3.0, "lift": 1.0, "dir": 0.0}, 8.0)
	_ok(along["x"] > 0.03 and along["x"] < 0.09 and along["z"] < along["x"] * 0.6 and float(along["low"]) > -1e-4,
		"strokes go back and forth along their heading, a reach either way, on the surface (%s)" % along)
	var turned := _spread({"law": "strokes", "pace": 1.5, "reach": 3.0, "lift": 1.0, "dir": 90.0}, 8.0)
	_ok(turned["z"] > turned["x"], "control: headed a quarter turn round, a rub goes across the other way (%s)" % turned)


func _taps() -> void:
	var taps := _spread({"law": "taps", "pace": 6.0, "reach": 0.4, "lift": 1.0, "dir": 0.0}, 8.0)
	var strokes := _spread({"law": "strokes", "pace": 1.5, "reach": 3.0, "lift": 1.0, "dir": 0.0}, 8.0)
	_ok(float(taps["y"]) > 0.002 and float(taps["low"]) < 0.0005, "taps rise off the surface and land on it again (%s)" % taps)
	_ok(float(strokes["y"]) < float(taps["y"]), "control: strokes, which stay on the surface, rise less than taps (%s)" % strokes)


func _pure() -> void:
	var rub := {"law": "circles", "pace": 1.2, "reach": 2.0, "lift": 1.0, "dir": 30.0}
	var a := WorkLaws.rub_at(rub, 2.37, 8.0, 3)
	var b := WorkLaws.rub_at(rub.duplicate(), 2.37, 8.0, 3)
	var c := WorkLaws.rub_at(rub, 2.37, 9.0, 3)
	_ok(a == b, "the same rub at the same moment is the same place (%s, %s)" % [a, b])
	_ok(not a.is_equal_approx(c), "control: a longer act is another rub (%s, %s)" % [a, c])

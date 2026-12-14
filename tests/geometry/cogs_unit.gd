extends "res://tests/unit_ok_case.gd"

## Toothed circles (src/geometry/cogs.gd): a unit of tests/geometry/geometry_units_check.gd (`-- --only=cogs_unit`)
##
## - two meshed wheels keep a tooth in a gap however far the first has turned, whatever their teeth and wherever they touch, and
##   turn opposite ways. Control: the same wheel a little round, or turning at another pace, has its teeth clash.
## - a wheel has teeth of the size told, and never too few; its rim is closed and goes out and in once a tooth.
## - another kind of thing, from the same form: a bottle's cap, a postmark's edge.


func _init() -> void:
	_mesh()
	_rim()
	_others()
	print("cogs_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## The worst a pair clashes as the first turns twice round, the second set [param off] its place and [param faster] than it goes.
func _worst(a_many: int, b_many: int, toward: float, off := 0.0, faster := 1.0) -> float:
	var b := Cogs.meshed(0.7, 1.0, a_many, toward, b_many)
	var out := 0.0
	for i in 200:
		var turned := TAU * 2.0 * float(i) / 199.0
		out = maxf(out, Cogs.clash(0.7 + turned, a_many, b[0] + off + b[1] * faster * turned, b_many, toward))
	return out


func _mesh() -> void:
	var worst := 0.0
	for pair: Array in [[9, 7], [32, 11], [12, 12], [7, 61]]:
		for k in 8:
			worst = maxf(worst, _worst(pair[0], pair[1], -PI + float(k) * 0.8))
	_ok(worst < 1e-6, "two meshed wheels stay interlocked as they turn (%.7f of a tooth)" % worst)
	_ok(_worst(32, 11, 1.0, TAU / 22.0) > 0.4, "control: half a tooth round, tooth stands on tooth")
	_ok(_worst(32, 11, 1.0, 0.0, 1.02) > 0.3, "control: at another pace they come to clash")
	var b := Cogs.meshed(0.0, 1.0, 30, 0.0, 10)
	_ok(absf(b[1] + 3.0) < 1e-9, "a wheel of a third the teeth turns three times as fast, the other way")


func _rim() -> void:
	_ok(Cogs.teeth(0.5, 0.05, 7) == 20 and Cogs.teeth(0.05, 0.05, 7) == 7, "as many teeth as fit, never under the least")
	var rim := Cogs.outline(12, 0.9, 1.1, 0.1, 0.4)
	_ok(rim.size() == 49 and rim[0] == rim[48], "the rim is closed")
	_ok(_outward(rim) == 12, "...and goes out once for each tooth (%d)" % _outward(rim))
	_ok(not Geometry2D.triangulate_polygon(rim).is_empty(), "...and never crosses itself")


func _outward(rim: PackedVector2Array) -> int:
	var n := 0
	for i in rim.size() - 1:
		n += 1 if rim[i + 1].length() > rim[i].length() + 0.05 else 0
	return n


func _others() -> void:
	var cap := Cogs.outline(21, 0.94, 1.0, 0.2, 0.45)
	var mark := Cogs.outline(40, 0.97, 1.0, 0.05, 0.1)
	_ok(_outward_by(cap, 0.03) == 21 and _outward_by(mark, 0.015) == 40,
		"a bottle's cap and a postmark's edge, from the same rim")


func _outward_by(rim: PackedVector2Array, by: float) -> int:
	var n := 0
	for i in rim.size() - 1:
		n += 1 if rim[i + 1].length() > rim[i].length() + by else 0
	return n

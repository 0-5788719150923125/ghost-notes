extends "res://tests/unit_ok_case.gd"

## An escape-time set (src/geometry/escape_time.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=escape_time_unit`)
##
## - a point inside never leaves and a point far off leaves at once; each family folds the plane its own way, so each has its own
##   landscape. Control: the plain set is its own mirror image, and the burning ship is not.
## - a point on the edge has both kinds about it, at the depth it was sought for. Control: the middle of the set has not.
## - the orbit kept of a point is the one it follows.
## - another kind of thing, from the same form: a coastline, as the ground that never leaves.

const CAP := 400


func _init() -> void:
	_families()
	_edge()
	_orbit()
	_coast()
	print("escape_time_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


## The steps over a patch of the plane, as one list.
func _land(of: EscapeTime, up := 1.0) -> PackedInt32Array:
	var out := PackedInt32Array()
	for j in 24:
		for i in 24:
			out.append(of.escape(-2.0 + 3.2 * float(i) / 23.0, up * (-1.3 + 2.6 * float(j) / 23.0), 60))
	return out


func _families() -> void:
	var plain := EscapeTime.new()
	_ok(plain.escape(0.0, 0.0, CAP) == CAP and plain.escape(-1.0, 0.0, CAP) == CAP, "a point inside never leaves")
	_ok(plain.escape(3.0, 3.0, CAP) == 0, "a point far off leaves at once")
	var seen := []
	for family: String in EscapeTime.FAMILIES:
		var of := EscapeTime.new(family)
		of.hold_by_cardioid(2.0, 0.01)
		var land := _land(of)
		_ok(not seen.has(land), "%s has a landscape of its own" % family)
		seen.append(land)
	_ok(_land(EscapeTime.new("mandelbrot", 4)) != _land(plain), "...and so has another power")
	_ok(_land(plain) == _land(plain, -1.0), "the plain set is its own mirror image")
	_ok(_land(EscapeTime.new("burning_ship")) != _land(EscapeTime.new("burning_ship"), -1.0), "control: the burning ship is not")
	_ok(plain.squared() and not EscapeTime.new("mandelbrot", 3).squared() and not EscapeTime.new("julia").squared(),
		"only the plain squared set can be followed by an orbit")


func _edge() -> void:
	for family: String in EscapeTime.FAMILIES:
		var of := EscapeTime.new(family)
		of.hold_by_cardioid(2.0, 0.001)
		var at := of.edge_point(_rng(5), 3.0e-4)
		_ok(_spread(of, at[0], at[1], 3.0e-3) > 20, "%s: the point found has quick and slow ones about it (%d steps apart)"
			% [family, _spread(of, at[0], at[1], 3.0e-3)])
	var plain := EscapeTime.new()
	var deep := plain.edge_point(_rng(6), 1.0e-7)
	_ok(_spread(plain, deep[0], deep[1], 1.0e-6) > 20, "...and so it has a ten millionth of the plane in (%d)"
		% _spread(plain, deep[0], deep[1], 1.0e-6))
	_ok(_spread(plain, -0.1, 0.0, 3.0e-3) == 0, "control: about a point well inside, all are alike")
	_ok(plain.edge_point(_rng(6), 1.0e-7) == deep and plain.edge_point(_rng(7), 1.0e-7) != deep,
		"the same dice find the same point, others another")


## How far apart the steps of the points within [param r] are.
func _spread(of: EscapeTime, x: float, y: float, r: float) -> int:
	var least := 3000
	var most := 0
	for i in 64:
		var a := TAU * float(i) / 64.0
		for k in 3:
			var n := of.escape(x + cos(a) * r * float(k + 1) / 3.0, y + sin(a) * r * float(k + 1) / 3.0, 3000)
			least = mini(least, n)
			most = maxi(most, n)
	return most - least


func _orbit() -> void:
	var plain := EscapeTime.new()
	var o := plain.orbit(0.3, 0.5, 5)
	_ok(o.size() == 10 and o[0] == 0.0 and absf(o[2] - 0.3) < 1e-6 and absf(o[4] - (0.09 - 0.25 + 0.3)) < 1e-6
		and absf(o[5] - 0.8) < 1e-6,
		"the orbit begins at 0 and goes by its own steps (%s)" % o)
	_ok(plain.orbit(2.0, 2.0, 100).size() == 4, "one that leaves ends there")


## An island of it: the land is what never leaves, and the longest stretch of sea between two capes is short.
func _coast() -> void:
	var of := EscapeTime.new("celtic", 3)
	var land := 0
	var shore := 0
	for j in 60:
		var was := false
		for i in 60:
			var dry := of.escape(-1.5 + 3.0 * float(i) / 59.0, -1.5 + 3.0 * float(j) / 59.0, 60) == 60
			land += 1 if dry else 0
			shore += 1 if dry != was else 0
			was = dry
	_ok(land > 200 and land < 2600 and shore > 60, "a map made of it has land, sea and a shore (%d of 3600 dry, %d shores)"
		% [land, shore])

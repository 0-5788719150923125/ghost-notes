extends "res://tests/unit_ok_case.gd"

## Points gathered in balls and rings (src/geometry/clumps.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=clumps_unit`)
##
## - each clump takes its share of the points left to it, and the last takes the rest. Control: a share of none takes none.
## - a ball strays from its middle by its size, a ring stands at its radius, and some of a ring at another when told.
## - the stretch takes each axis so much farther.
## - the same dice gather the same cloud, and others another.

const MANY := 4000


func _init() -> void:
	_shares()
	_shapes()
	_same()
	print("clumps_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _cloud(rows: Array, sv := 3, stretch := Vector3.ONE) -> PackedVector3Array:
	var clumps: Array[Clumps.Clump] = []
	for row: Dictionary in rows:
		clumps.append(Clumps.of(row))
	var dice := RandomNumberGenerator.new()
	dice.seed = sv
	return Clumps.cloud(clumps, MANY, stretch, dice)


## How many stand within [param r] of [param at].
func _near(cloud: PackedVector3Array, at: Vector3, r: float) -> int:
	var n := 0
	for p in cloud:
		n += 1 if p.distance_to(at) < r else 0
	return n


func _shares() -> void:
	var left := {"kind": "ball", "at": [-5.0, 0.0, 0.0], "size": 0.1}
	var up := {"kind": "ball", "at": [0.0, 5.0, 0.0], "size": 0.1}
	var right := {"kind": "ball", "at": [5.0, 0.0, 0.0], "size": 0.1}
	var cloud := _cloud([left.merged({"share": 0.5}), up.merged({"share": 0.5}), right])
	var got := [_near(cloud, Vector3(-5, 0, 0), 1.0), _near(cloud, Vector3(0, 5, 0), 1.0), _near(cloud, Vector3(5, 0, 0), 1.0)]
	_ok(absi(int(got[0]) - 2000) < 160 and absi(int(got[1]) - 1000) < 160 and absi(int(got[2]) - 1000) < 160,
		"each takes its share of what is left (%s of %d)" % [str(got), MANY])
	_ok(_near(_cloud([left.merged({"share": 0.0}), right]), Vector3(-5, 0, 0), 1.0) == 0, "control: a share of none takes none")
	_ok(_cloud([]).is_empty(), "no clumps, no points")


func _shapes() -> void:
	var ball := _cloud([{"kind": "ball", "size": 0.2}])
	var sum := 0.0
	for p in ball:
		sum += p.length_squared() / 3.0
	_ok(absf(sqrt(sum / MANY) - 0.2) < 0.01, "a ball strays by its size (%.3f)" % sqrt(sum / MANY))
	var ring := _cloud([{"kind": "ring", "radius": 2.0, "width": 0.0, "depth": 0.0, "other": [0.25, 1.0]}])
	var inner := 0
	var off := 0.0
	for p in ring:
		inner += 1 if p.length() < 1.5 else 0
		off = maxf(off, minf(absf(p.length() - 2.0), absf(p.length() - 1.0)))
	_ok(off < 0.001 and absi(inner - 1000) < 120, "a ring stands at its radius, a quarter of it at the other (%d)" % inner)
	var wide := _cloud([{"kind": "ring", "radius": 2.0, "width": 0.0, "depth": 0.0}], 3, Vector3(3.0, 1.0, 1.0))
	var most := Vector3.ZERO
	for p in wide:
		most = most.max(p.abs())
	_ok(absf(most.x - 6.0) < 0.01 and absf(most.y - 2.0) < 0.01, "the stretch takes one axis farther (%s)" % most)


func _same() -> void:
	var rows := [{"kind": "ball", "share": 0.4}, {"kind": "ring"}]
	_ok(_cloud(rows, 5) == _cloud(rows, 5) and _cloud(rows, 5) != _cloud(rows, 6),
		"the same dice gather the same cloud, others another")

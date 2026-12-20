extends "res://tests/unit_ok_case.gd"

## Rows that wind (src/geometry/flowing.gd): a unit of tests/geometry/geometry_units_check.gd (`-- --only=flowing_unit`)
##
## - The place is filled, inside its edge and outside its open middle, and no point of one row is on another's.
## - The rows bend (control: told to run straight out with no sway, they do not).
## - The same numbers and seed make the same rows, another seed others.

const SPEC := {"use": "flowing", "size": [400.0, 400.0], "inner": 60.0, "apart": 24.0, "spacing": 12.0, "turn": [90.0, 50.0],
	"sway": 30.0, "bend": 120.0, "side": 0.0, "shortest": 40.0, "at": [0.0, 0.0]}


func _init() -> void:
	var p := Layouts.points(SPEC, 5)
	_ok(p.count() > 200, "it fills the place (%d points)" % p.count())
	var out := 0
	var close := 0
	var line := p.named("line")
	for i in p.count():
		var r := p.at[i].length()
		out += 1 if r > 202.0 or r < 58.0 else 0
		for j in i:
			if absf(line[i] - line[j]) > 1e-5 and p.at[i].distance_to(p.at[j]) < 24.0 * 0.5:
				close += 1
	_ok(out == 0, "inside its edge and clear of its middle (%d out)" % out)
	_ok(close == 0, "no row runs into another (%d)" % close)
	var straight := SPEC.duplicate()
	straight.merge({"turn": [0.0, 0.0], "sway": 0.0}, true)
	var bent := _bends(p)
	var plain := _bends(Layouts.points(straight, 5))
	_ok(bent > 2.0 and plain < 0.5, "its rows bend, %.1f degrees a point (control: straight out, %.1f)" % [bent, plain])
	_ok(Layouts.points(SPEC, 5).at == p.at and Layouts.points(SPEC, 6).at != p.at, "one seed, one town")
	quit(0 if _fails == 0 else 1)


# How far the rows turn from a point to the next (degrees), on the whole.
func _bends(p: Layouts.Points) -> float:
	var line := p.named("line")
	var all := 0.0
	var many := 0
	for i in range(2, p.count()):
		if absf(line[i] - line[i - 2]) > 1e-5:
			continue
		var a := p.at[i - 1] - p.at[i - 2]
		var b := p.at[i] - p.at[i - 1]
		if a.length() < 0.01 or b.length() < 0.01:
			continue
		all += absf(rad_to_deg(a.angle_to(b)))
		many += 1
	return all / maxf(many, 1.0)

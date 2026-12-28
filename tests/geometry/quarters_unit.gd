extends "res://tests/unit_ok_case.gd"

## Several layouts side by side (src/geometry/quarters.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=quarters_unit`)
##
## - Two grids at two turns each stand on their own side of the line between them, their lots facing two ways (control: one alone
##   faces one way).
## - No lot stands over the line or its street, and no quarter's street runs onto another's ground (control: the same grids laid
##   whole do both).
## - The line is a street, as wide as it was told; a quarter with more `pull` has more ground.
## - Rings, lanes and a grid stand side by side in one place, each handing on its own names; what is written wrong in a quarter
##   is said by where it is.
## - The same numbers and seed make the same place.

const GRID := {"use": "blocks", "size": [400.0, 400.0], "block": [24.0, 40.0], "lots": [2, 3], "street": 5.0}
const WIDTH := 12.0


static func _two(pull := 0.0) -> Dictionary:
	return _filled({"use": "quarters", "size": [260.0, 260.0], "width": WIDTH, "quarters": [
		{"at": [-60.0, 0.0], "pull": pull, "lay": GRID.merged({"turn": 10.0})},
			{"at": [60.0, 0.0], "lay": GRID.merged({"turn": 40.0})}]})


static func _filled(spec: Dictionary) -> Dictionary:
	return Schema.filled(spec, Layouts.SHAPES)


func _init() -> void:
	var p := Layouts.points(_two(), 5)
	var which := p.named("quarter")
	var facing := {}
	var over := 0
	for i in p.count():
		var way := snappedf(fposmod(p.yaw[i], 90.0), 0.1)
		facing[Vector2(roundf(which[i]), way)] = true
		for c: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			var corner := p.at[i] + (c * p.lot[i] * 0.5).rotated(-deg_to_rad(p.yaw[i]))
			over += int((corner.x < 0.0) != (which[i] < 0.5) or absf(corner.x) < WIDTH * 0.5 - 0.01)
	_ok(p.count() > 60, "they stand (%d lots)" % p.count())
	var ways: Array = facing.keys()
	_ok(ways.size() == 2 and (ways[0] as Vector2).x != (ways[1] as Vector2).x and (ways[0] as Vector2).y
		!= (ways[1] as Vector2).y,
		"each faces its own way, and only that (%s)" % [ways])
	_ok(over == 0, "no corner of a lot over the line between or on its street (%d)" % over)
	var alone := Layouts.points(_filled(GRID), 5)
	_ok(range(alone.count()).any(func(i: int) -> bool: return absf(alone.at[i].x + 60.0) < 200.0 and alone.at[i].x - 60.0 > 0.0),
		"control: laid whole, one of them goes past the line")

	var across := 0
	var seams := 0
	for i in p.streets.size() / 2:
		var a := p.streets[i * 2]
		var b := p.streets[i * 2 + 1]
		if absf(a.x) < 0.01 and absf(b.x) < 0.01:
			seams += int(is_equal_approx(p.street_wide[i], WIDTH))
		else:
			across += int(a.x < -0.01 and b.x > 0.01 or a.x > 0.01 and b.x < -0.01)
	_ok(across == 0 and p.streets.size() > 20, "no street of one runs on into the other (%d of %d)"
		% [across, p.streets.size() / 2])
	_ok(seams == 1, "the line between is one street, %d wide (%d)" % [WIDTH, seams])
	_ok(p.street_wide.size() == p.streets.size() / 2, "every street has its width")

	var wide := Layouts.points(_two(80.0), 5)
	var first := func(q: Layouts.Points) -> int: return Array(q.named("quarter")).filter(func(k: float) -> bool: return k < 0.5).size()
	_ok(first.call(wide) > first.call(p) * 1.2, "more pull, more ground (%d lots, %d without)"
		% [first.call(wide), first.call(p)])

	var mixed := _filled({"use": "quarters", "size": [300.0, 300.0], "quarters": [
		{"at": [0.0, 0.0], "lay": {"use": "rings", "radius": 70.0, "inner": 16.0, "rings": 4, "spacing": 12.0}},
		{"at": [130.0, 20.0], "lay": GRID}, {"at": [-110.0, 80.0], "lay": {"use": "lanes", "size": [300.0, 300.0]}}]})
	_ok(Schema.problems(mixed, Layouts.SHAPES, "mixed").is_empty(), "rings, a grid and lanes may stand together")
	var m := Layouts.points(mixed, 9)
	var ones := {}
	for k in m.named("quarter"):
		ones[snappedf(k, 0.1)] = int(ones.get(snappedf(k, 0.1), 0)) + 1
	_ok(ones.size() == 3 and ones.values().min() > 5, "each has its lots (%s)" % [ones])
	_ok(m.names.has("ring") and m.names.has("block") and m.named("ring").size() == m.count(), "each its own names, for every lot")
	var wrong := mixed.duplicate(true)
	wrong["quarters"][1]["lay"]["block"] = "wide"
	var said := "".join(Schema.problems(wrong, Layouts.SHAPES, "mixed"))
	_ok(said.contains("quarters[1]") and said.contains("block"), "control: what is wrong in one is said, by where (%s)" % said)
	_ok(Layouts.points(mixed, 9).at == m.at and Layouts.points(mixed, 10).at != m.at, "one seed, one place")
	quit(0 if _fails == 0 else 1)

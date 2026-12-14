extends "res://tests/unit_ok_case.gd"

## edged_solid_unit - a solid of lit edges with light straining inside it ([EdgedSolid]), as two rows describe it: the shipped
## `prism` and the `crate` of tests/fixtures/bodies/, a cube unlike it in every part. No renderer.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=edged_solid_unit`)
##
## - Both rows hold to the schema of data/bodies/, and every edge joins two of its points. Control: a row with no points does not.
## - A seed is one solid; another seed is another (the control).
## - Roused, it has more branches, inside its row's counts, none longer than its reach, and its middle strains off its anchor, no
##   further than it may. Control: a row with no pull and no more branches does neither.
## - Made the same as another it moves as one with it, whatever it was; parted, it goes its own way (the control).

const DT := 1.0 / 60.0
const CRATE := "res://tests/fixtures/bodies/crate.json"


func _initialize() -> void:
	print("edged_solid_unit")
	for key: String in ["prism", CRATE]:
		var row := Data.read("bodies", key)
		var ends := ((row["strong"] as Array) + (row["faint"] as Array)).all(func(e: Array) -> bool:
			return e[0] != e[1] and int(e[0]) < (row["points"] as Array).size() and int(e[1]) < (row["points"] as Array).size())
		_ok(Schema.problems(row, Data.schema_of("bodies"), key).is_empty() and ends,
			"%s holds to its schema, its edges to its points" % key.get_file())
	var wrong: Dictionary = Data.read("bodies", "prism").duplicate(true)
	wrong.erase("points")
	_ok(Schema.problems(wrong, Data.schema_of("bodies"), "wrong").size() == 1, "control: a row with no points does not")
	_seeds()
	_roused()
	_one()
	quit(1 if _fails > 0 else 0)


func _solid(key: String, seed := 3) -> EdgedSolid:
	return EdgedSolid.new(Data.read("bodies", key), seed)


func _play(s: EdgedSolid, secs: float, drive: float) -> void:
	for i in roundi(secs / DT):
		s.update(DT, drive)


func _seeds() -> void:
	var a := _solid("prism")
	var same := _solid("prism")
	var other := _solid("prism", 4)
	for s: EdgedSolid in [a, same, other]:
		_play(s, 2.0, 0.5)
	_ok(a.rot == same.rot and a._branches.size() == same._branches.size(), "a seed is one solid")
	_ok(a.rot != other.rot, "control: another seed is another")


func _roused() -> void:
	var p := _solid("prism")
	var rest := p._branches.size()
	var furthest := 0.0
	var longest := 0.0
	for i in 600:
		p.update(DT, 1.0)
		furthest = maxf(furthest, p._off.length())
		for b in p._branches:
			longest = maxf(longest, b.length)
	_ok(rest >= 5 and rest <= 16 and p._branches.size() >= rest + 15 and p._branches.size() <= rest + 48,
		"a prism roused has more branches (%d, then %d)" % [rest, p._branches.size()])
	_ok(longest <= p._reach and furthest > 0.02 and furthest <= 0.42 + 1e-5,
		"...none past its reach, and its middle strains off its anchor (%.2f)" % furthest)
	var c := _solid(CRATE)
	_play(c, 10.0, 1.0)
	_ok(c.points.size() == 8 and c._ends.size() == 24 and c._strong == 0, "a crate is a cube of twelve like edges")
	_ok(c._branches.size() == 60 and c._off == Vector2.ZERO, "control: told no more branches and no pull, it has neither")
	_ok(c.spin.x == 0.0 and c.spin.z == 0.0 and c.spin.y >= 0.1, "...and turns about its upright alone")


func _one() -> void:
	var a := _solid("prism")
	_play(a, 1.0, 0.6)
	var b := _solid(CRATE, 9)
	b.become(a)
	_play(a, 1.0, 0.6)
	_play(b, 1.0, 0.6)
	_ok(b.points == a.points and b.rot == a.rot and b._off == a._off and b._branches.size() == a._branches.size(),
		"made the same, a crate is the prism and moves as one with it")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	b.part(rng)
	_play(a, 4.0, 0.6)
	_play(b, 4.0, 0.6)
	_ok(b.rot.distance_to(a.rot) > 0.05, "control: parted, it goes its own way")

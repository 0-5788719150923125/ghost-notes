extends "res://tests/unit_ok_case.gd"

## laser_show_unit - figures drawn on the ground by the buildings round it ([LaserShow]):
##
## - its score goes from one figure to another and never to itself, each held and then shifted out of, no two holds alike, the
##   same for the same seed (control: another seed, another score);
## - between a hold and the next a figure is part of the way, and in a hold it is not on its way at all;
## - figures lie as far apart as they are said to along the line, and their beams leave the fronts that face them (control: a
##   building far off sends none, and with nothing near there is no show);
## - they dance on one beat: every figure steps at once, each phrase begins and ends at rest, and none jumps (control: between two
##   beats it has moved);
## - scattered, no two are as large, nor in one line (control: with no scatter they are).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=laser_show_unit`)


func _init() -> void:
	var d: Dictionary = Schema.filled({"key": "a", "from": ["halls"], "along": [[0, 0], [0, 100]]}, LaserShow.SCHEMA["of"])
	var score := LaserShow.Score.of(d, 3)
	var same := true
	var holds := {}
	for i in 60:
		same = same and score.figures[i].x != score.figures[i + 1].x
		holds[snappedf(score.shifts[i] - score.at[i], 0.001)] = true
	_ok(same and holds.size() > 50, "each figure gives way to another, after a hold of its own: %d" % holds.size())
	_ok(score.at == LaserShow.Score.of(d, 3).at and score.at != LaserShow.Score.of(d, 4).at,
		"a seed's score is always the same; CONTROL: another's is not")
	var still := score.now((score.at[4] + score.shifts[4]) * 0.5)
	var going := score.now(score.shifts[4] + score.takes[4] * 0.5)
	_ok(still == Vector2(4, 0) and going.x == 4.0 and absf(going.y - 0.5) < 0.01, "it holds, then goes: %s %s" % [still, going])
	var mids := LaserShow.places([[0, 0], [0, 60], [40, 60]], 25.0)
	_ok(mids.size() == 4 and is_equal_approx(mids[1].y - mids[0].y, 25.0) and is_equal_approx(mids[3].x, 27.5),
		"along the line, round its corner: %s" % mids)
	var stands := {"halls": {"at": PackedVector2Array([Vector2(-20, 12), Vector2(900, 0)]), "bottom": PackedFloat32Array([0, 0]),
		"size": PackedVector3Array([Vector3(10, 30, 10), Vector3(10, 30, 10)]), "yaw": PackedFloat32Array([0, 0])}}
	var fronts := LaserShow.fronts_of(stands, ["halls"], PackedVector2Array([Vector2(0, 12)]), 10.0)
	_ok(fronts.size() == 1 and fronts[0].size() == 3 and Array(fronts[0]).all(func(p: Vector3) -> bool: return p.x > -16.0 and p.x < -10.0 and p.y > 3.0 and p.y < 20.0),
		"out of the front that faces it, and from nothing far off: %s" % [fronts])
	var world := {"lasers": [{"key": "a", "from": ["halls"], "along": [[0, 0], [0, 24]]}]}
	var shows := LaserShow.shows(world, {"placed": stands}, 1)
	_ok(shows.size() == 1 and (shows[0] as MeshInstance3D).mesh.get_surface_count() == 1, "one mesh is all of it")
	shows[0].call(&"tick", 3.0, 0.5)
	_ok(shows[0].visible, "it plays")
	shows[0].free()
	_ok(LaserShow.shows({"lasers": [{"key": "a", "from": ["none"], "along": [[0, 0], [0, 24]]}]}, {"placed": stands},
		1).is_empty(),
		"CONTROL: with nothing to come from there is none")
	var swell := PackedVector2Array([Vector2.ONE])
	var rests := true
	var most := 0.0
	var moved := 0.0
	var was := Vector3.ZERO
	for i in 3200:
		var t := i * 0.02
		var here := LaserShow.danced(t, 60.0, 1.0, 0, 5, swell)
		rests = rests and (i % 400 != 0 or here.is_zero_approx() and swell[0].is_equal_approx(Vector2.ONE))
		most = maxf(most, here.distance_to(was))
		moved = maxf(moved, here.length())
		was = here
	_ok(rests and most < 0.12, "each phrase begins at rest, and nothing jumps: %.3f" % most)
	_ok(moved > 0.5, "CONTROL: in between it moves: %.2f" % moved)
	var one := LaserShow.danced(9.4, 60.0, 1.0, 0, 5, swell)
	_ok(one.is_equal_approx(LaserShow.danced(9.4, 60.0, 1.0, 2, 5, swell)), "two of them step as one")
	var sizes := PackedFloat32Array()
	var line := LaserShow.places([[0, 0], [0, 120]], 24.0)
	d["scatter"] = 1.0
	var apart := LaserShow.scattered(line, d, 5, sizes)
	_ok(apart[0].x != 0.0 and sizes[0] != sizes[1], "scattered: %s %s" % [apart, sizes])
	d["scatter"] = 0.0
	_ok(LaserShow.scattered(line, d, 5, PackedFloat32Array()) == line, "CONTROL: not scattered, in one line")
	print("laser_show_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)

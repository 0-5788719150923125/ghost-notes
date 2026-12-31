extends "res://tests/unit_ok_case.gd"

## laser_show_unit - figures drawn on the ground from the windows round it ([LaserShow], [LaserFigures]):
##
## - every figure there is has as many strokes as are asked of it, each of as many points, all in a circle of radius 1, and
##   fills it (control: another figure is another drawing);
## - each layer goes in its own time: no two begin a step together, and a seed's score is always the same (control: another's is
##   not);
## - a step takes only a part of a figure's strokes on to the next one, each beginning after another as a wave does (control: with
##   all of it asked for, all go), and a stroke begins a step where the one before left it;
## - beams leave the faces toward the line from under the ceilings of their floors, some near and some far down it, and a figure
##   given a spot lies there (control: from nothing far
##   off, and with nothing near there is no show);
## - one mesh is all of it, and it plays only while it is told to.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=laser_show_unit`)


func _init() -> void:
	_figures()
	_scores()
	_windows()
	_plays()
	print("laser_show_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _figures() -> void:
	var wrong := PackedStringArray()
	var had := {}
	for name in LaserFigures.names():
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var of := LaserFigures.strokes(name, 12, 9, rng)
		var most := 0.0
		var sound := of.size() == 12 * 9
		for p in of:
			sound = sound and p.is_finite()
			most = maxf(most, p.length())
		if not sound or most > 1.001 or most < 0.6:
			wrong.append("%s (%d points, out to %.2f)" % [name, of.size(), most])
		had[hash(of)] = true
	_ok(wrong.is_empty() and LaserFigures.names().size() >= 15, "every figure is whole, in its circle and fills it %s" % [wrong])
	_ok(had.size() == LaserFigures.names().size(), "CONTROL: each is another drawing: %d" % had.size())


func _said(more := {}) -> Dictionary:
	return Schema.filled({"key": "a", "from": ["halls"], "along": [[0, 0], [0, 100]], "layers": 5, "beams": 16}.merged(more,
		true),
		LaserShow.SCHEMA["of"])


func _scores() -> void:
	var d := _said({"part": 0.6})
	var all: Array[LaserShow.Score] = []
	for l in 5:
		all.append(LaserShow.Score.of(d, l, 3))
	var begins := {}
	for s in all:
		for t in s.at:
			begins[snappedf(t, 0.02)] = int(begins.get(snappedf(t, 0.02), 0)) + 1
	var steps := LaserShow.STEPS * 5
	_ok(begins.size() > steps * 0.9, "no two layers step together: %d of %d begin alone" % [begins.size(), steps])
	_ok(all[1].steps == LaserShow.Score.of(d, 1, 3).steps and all[1].steps != LaserShow.Score.of(d, 1, 4).steps,
		"a seed's score is always the same; CONTROL: another's is not")
	var gone := 0
	var firsts := {}
	var joined := true
	var s := all[0]
	for k in LaserShow.STEPS:
		for b in 16:
			var r := s.steps[k * 16 + b]
			gone += int(r.x != r.y)
			firsts[snappedf(r.z - s.at[k], 0.01)] = true
			joined = joined and r.z >= s.at[k] - 0.001 and (k == 0 or r.x == s.steps[(k - 1) * 16 + b].y)
	var share := float(gone) / (LaserShow.STEPS * 16)
	_ok(share > 0.5 and share < 0.7, "a part of a figure goes on at a time: %.2f of it" % share)
	_ok(firsts.size() > 100, "...one stroke after another: %d beginnings" % firsts.size())
	_ok(joined, "...each from where it was")
	var whole := LaserShow.Score.of(_said({"part": 1.0}), 0, 3)
	var stayed := 0
	for r in whole.steps:
		stayed += int(r.x == r.y)
	_ok(stayed == 0, "CONTROL: told to go all at once, none stays")
	var here := s.now(s.at[7] + 0.01)
	_ok(int(here.x) == 7 and int(s.now(s.at[7] + 0.01 + s.lasts - s.at[0]).x) == 7, "past its last step it goes round again: %s"
		% here)


func _stands() -> Dictionary:
	var at := PackedVector2Array([Vector2(900, 0)])
	for i in 8:
		at.append(Vector2(-20, i * 13.0))
	var bottom := PackedFloat32Array()
	var size := PackedVector3Array()
	var yaw := PackedFloat32Array()
	for i in at.size():
		bottom.append(0.0)
		size.append(Vector3(10, 60, 10))
		yaw.append(0.0)
	return {"halls": {"at": at, "bottom": bottom, "size": size, "yaw": yaw}}


func _windows() -> void:
	var line := PackedVector2Array([Vector2(0, 0), Vector2(0, 100)])
	var from := LaserShow.windows(_stands(), ["halls"], line, 10.0, 200, 3)
	var low := INF
	var high := 0.0
	var near := INF
	var far := -INF
	var facing := true
	for p in from:
		low = minf(low, p.y)
		high = maxf(high, p.y)
		near = minf(near, p.z)
		far = maxf(far, p.z)
		facing = facing and absf(p.x + 15.0) < 0.01
	_ok(from.size() == 200 and absf(low - high) < 0.01 and low > 55.0, "of one floor, under its ceiling: %.0f of 60" % low)
	var floors := LaserShow.windows(_stands(), ["halls"], line, 10.0, 200, 3, {"halls": 7.0})
	var met := {}
	var off := 0.0
	for p in floors:
		var storey := p.y / 7.0 + LaserShow.HANGS
		met[roundi(storey)] = true
		off = maxf(off, absf(storey - roundf(storey)))
	_ok(off < 0.001 and met.size() > 5 and not met.has(0), "...of many, each just under where one meets the next: %d of them"
		% met.size())
	_ok(near < 5.0 and far > 85.0, "...up and down the street: %.0f to %.0f of 100" % [near, far])
	_ok(facing, "...out of the sides toward it; CONTROL: from nothing far off")
	var spots := LaserShow.lain(line, 10.0, [[-5, 25, 4], [0, 75, 8]])
	_ok(spots[0].is_equal_approx(Vector3(0.25, spots[0].y, 0.4)) and absf(spots[0].y) == 0.5
		and spots[1].is_equal_approx(Vector3(0.75, 0.0, 0.8)), "a figure lies where its spot is: %s" % [spots])
	_ok(LaserShow.windows(_stands(), ["none"], line, 10.0, 20, 3).is_empty(), "CONTROL: of what is not there, none")


func _plays() -> void:
	var world := {"lasers": [{"key": "a", "from": ["halls"], "along": [[0, 0], [0, 24]], "during": [0.2, 0.6]}]}
	var shows := LaserShow.shows(world, {"placed": _stands()}, 1)
	_ok(shows.size() == 1 and (shows[0] as MeshInstance3D).mesh.get_surface_count() == 1, "one mesh is all of it")
	shows[0].call(&"tick", 3.0, 0.5)
	_ok(shows[0].visible, "it plays")
	shows[0].call(&"tick", 3.0, 0.7)
	_ok(not shows[0].visible, "CONTROL: past its time it does not")
	shows[0].free()
	_ok(LaserShow.shows({"lasers": [{"key": "a", "from": ["none"], "along": [[0, 0], [0, 24]]}]}, {"placed": _stands()},
		1).is_empty(), "CONTROL: with nothing to come from there is none")

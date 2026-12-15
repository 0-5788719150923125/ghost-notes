extends "res://tests/unit_ok_case.gd"

## over_frame_unit - a book's pages over the frame ([OverFrame]): a game's (the `pages` of data/played/board.json) and a slow
## magic lantern's, pushed nowhere:
##
## - one comes up when it is reached and stays until the next; a call takes it away, but not before it has had its least (the
##   control: a call before it was up does nothing);
## - none comes up before the opening is over, and of two reached by then only the latest does;
## - a page covers the frame whatever its shape and its picture's, what it loses off its height from its foot;
## - it fades in and out, pushed in as it is looked at; one not painted yet shows nothing and still ends the last.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=over_frame_unit`)

const LANTERN := {"far": 1.0, "fade": 4.0, "least": 10.0, "push": 0.0, "drift": 0.0, "from_foot": 0.0}


func _init() -> void:
	_play(Data.read("played", "board")["pages"])
	_play(LANTERN)
	print("over_frame_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _play(row: Dictionary) -> void:
	var root := Node3D.new()
	var l := OverFrame.new(row)
	var wide := ImageTexture.create_from_image(Image.create(30, 20, false, Image.FORMAT_RGB8))
	var tall := ImageTexture.create_from_image(Image.create(20, 30, false, Image.FORMAT_RGB8))
	l.add(1, 1, wide, root)
	l.add(2, 2, tall, root)
	l.add(3, 3, null, root)
	var p := l.pages
	var least := float(l.row["least"])
	for k in 3:
		p[k].reached = [10.0, 100.0, 200.0][k]
	l.calls = PackedFloat64Array([5.0, 101.0])
	l.time(-INF)
	_ok(p[0].at == 10.0 and p[0].going == 100.0, "it stays until the next")
	_ok(is_equal_approx(p[1].going, 100.0 + least), "a call takes it away once it has had its least")
	_ok(p[2].at == 200.0 and p[2].going == INF, "the last stays; a call before it was up did nothing")
	l.time(INF)
	_ok(p[0].at == 10.0, "an opening not there yet holds no moment")
	l.time(120.0)
	_ok(p[0].going <= p[0].at and p[1].at == 120.0 and l.shown.size() == 2,
		"of two reached before the opening is over only the latest shows")
	l.time(-INF)
	for aspect: float in [16.0 / 9.0, 9.0 / 16.0]:
		var s := EyeShot.of(Vector3(0, 1, 1), Vector3.ZERO, 40.0)
		l.tick(9.0, s, 40.0, aspect)
		_ok(not p[0].node.visible, "nothing before it is reached")
		l.tick(10.0 + float(l.row["fade"]) * 0.5, s, 40.0, aspect)
		var half := (p[0].node.material_override as StandardMaterial3D).albedo_color.a
		_ok(half > 0.3 and half < 0.7, "it fades in")
		l.tick(60.0, s, 40.0, aspect)
		var at := s.transform().affine_inverse() * p[0].node.transform
		var f := Cameras.lens(40.0, aspect) * float(l.row["far"])
		var half_size := Vector2(at.basis.x.length(), at.basis.y.length()) * 0.5
		_ok(is_equal_approx(-at.origin.z, float(l.row["far"])) and at.origin.x - half_size.x < -f.x + 1e-5 and at.origin.x
			+ half_size.x > f.x - 1e-5
			and at.origin.y + half_size.y > f.y - 1e-5 and at.origin.y - half_size.y < -f.y + 1e-5, "it covers the frame (%.2f)"
				% aspect)
		l.tick(60.0, EyeShot.of(s.eye, s.at, 60.0), 40.0, aspect)
		_ok(p[0].node.basis.y.length() > half_size.y * 2.5, "...through a wider lens too")
		l.tick(150.0, s, 40.0, aspect)
		_ok(not p[0].node.visible and not p[1].node.visible, "the eye is back on the top")
	root.free()

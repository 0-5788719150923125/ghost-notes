extends "res://tests/unit_ok_case.gd"

## cut_blocks_unit - land in great cut blocks, and round hollows sunk in a land ([CutBlocks]).
##
## - Most of it is block tops, nearly level, and between them it falls sheer to the gullies (CONTROL: rolling hills of the same
##   size are nowhere as steep).
## - The one at the middle is level.
## - The same seed is the same land and another another.
## - `holes` sinks hollows no deeper than the land is high, more of them where it says more, none at 0, and none where the place
##   stands (CONTROL: past it there are).


func _init() -> void:
	var blocks := CutBlocks.of(7, 0.5)
	var tops := 0
	var low := 0
	var steepest := 0.0
	var rolling := 0.0
	var hills := Landform._shape("hills", 7, 0.5, 5)
	for i in 4000:
		var p := Vector2(float(i) * 0.0037, float(i % 61) * 0.113)
		var h := blocks.at(p)
		tops += int(h > 0.2)
		low += int(h < 0.05)
		steepest = maxf(steepest, absf(blocks.at(p + Vector2(0.01, 0.0)) - h) / 0.01)
		rolling = maxf(rolling, absf(hills.at(p + Vector2(0.01, 0.0)) - hills.at(p)) / 0.01)
	_ok(tops > 2800 and low > 40, "tops (%d of 4000) and gullies (%d)" % [tops, low])
	_ok(steepest > 8.0 and rolling < steepest * 0.5, "sheer (%.1f), CONTROL: hills are not (%.1f)" % [steepest, rolling])
	var level := true
	for i in 24:
		level = level and is_equal_approx(blocks.at(Vector2.from_angle(i * TAU / 24.0) * 0.2), CutBlocks.LEVEL)
	_ok(level, "the block at the middle is level, as high as a place stands")
	_ok(blocks.at(Vector2(3.3, 1.2)) == CutBlocks.of(7, 0.5).at(Vector2(3.3, 1.2))
		and blocks.at(Vector2(3.3, 1.2)) != CutBlocks.of(8, 0.5).at(Vector2(3.3, 1.2)), "a seed is a land")
	var sunk := PackedInt32Array()
	for many: float in [0.0, 0.4, 1.0]:
		var n := 0
		var deepest := 0.0
		for i in 4000:
			var d := CutBlocks.holed(Vector2(float(i) * 3.7, float(i % 61) * 11.3), 400.0, many, 60.0, 5)
			n += int(d > 0.0)
			deepest = maxf(deepest, d)
		sunk.append(n)
		_ok(deepest <= 60.0, "no deeper than it is told (%.1f)" % deepest)
	_ok(sunk[0] == 0 and sunk[1] > 200 and sunk[2] > sunk[1] * 1.6, "as many as it says: %s" % sunk)
	var said := {"shape": "blocks", "height": 90, "size": 900, "reach": 3000, "flat": 300, "rise": 0.0}
	var whole := Landform.of(said, 5, 300.0).shaped([] as Array[Courses.Line])
	var with := Landform.of(said.merged({"holes": 1.0}), 5, 300.0).shaped([] as Array[Courses.Line])
	var in_place := 0
	var past := 0
	for i in 60:
		for j in 60:
			var p := Vector2(i - 30, j - 30) * 40.0
			var cut := whole.at(p).x - with.at(p).x > 1.0
			in_place += int(cut and p.length() < 290.0)
			past += int(cut and p.length() > 600.0)
	_ok(in_place == 0 and past > 100, "none where the place stands (%d), CONTROL: past it there are (%d)" % [in_place, past])
	print("cut_blocks_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)

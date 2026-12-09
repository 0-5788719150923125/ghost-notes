extends "res://tests/unit_ok_case.gd"

## figure_compare_unit - a figure's renders measured against a turnaround ([method FigureCompare.measure]), on pictures drawn as
## blocks: a sheet of a front, a side and a back, renders on a studio ground from each side and the side's other.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=figure_compare_unit`)
##
## - THE SIDE IS THE ONE THE SHEET FACES: a sheet whose side view faces right is measured against the render from the figure's
##   right (CONTROL: facing left, from its left), though the two overlap it alike.
## - A BAND IS SAID BY JOINT AND SIDE: shoulders 4 cm broader in the front render are said at a joint of the plain body, the
##   picture's left edge the figure's right and its right edge its left; seen from its right, the picture's right is its front.
## - A SHEET'S VIEWS ARE NAMED BY HOW MANY (CONTROL: names not as many, or not a view's, are refused).
## - THE DESIGNER IS TOLD TO STOP when its last compares moved nothing (CONTROL: not while one of them moved), and the words for
##   a compare say each view, its band and its flip.

const CLOTH := Color(0.55, 0.65, 0.8)
const GROUND := Color(0.82, 0.8, 0.76)


func _initialize() -> void:
	print("figure_compare_unit")
	var rest := FigureBody.rest_of(FigureLibrary.plain()["joints"] as Dictionary)
	var names: Array[String] = ["front", "profile", "back"]
	var dirs: Array[Vector3] = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1)]
	# (from its left, +x, the figure faces the picture's left; from its right, the picture's right)
	var renders: Array[Image] = [_view(0, 0.0, GROUND), _view(-1, 0.0, GROUND), _view(1, 0.0, GROUND), _view(0, 0.0, GROUND)]
	var regions: Array[Rect2i] = [Rect2i(0, 0, 270, 600), Rect2i(300, 0, 270, 600), Rect2i(600, 0, 270, 600)]
	var cm_px := 1.0 / 3.0
	var got := FigureCompare.measure(_sheet(1), regions, names, dirs, renders, cm_px, rest)
	var views: Array = got.get("views", [])
	_ok(views.size() == 3 and bool((views[1] as Dictionary)["flipped"]), "a side view facing right is measured from its right")
	got = FigureCompare.measure(_sheet(-1), regions, names, dirs, renders, cm_px, rest)
	views = got.get("views", [])
	_ok(views.size() == 3 and not bool((views[1] as Dictionary)["flipped"]), "CONTROL: facing left, from its left")
	renders[0] = _view(0, 4.0, GROUND)
	renders[2] = _view(1, 0.0, GROUND, 4.0)
	got = FigureCompare.measure(_sheet(1), regions, names, dirs, renders, cm_px, rest)
	views = got.get("views", [])
	var front: Array = (views[0] as Dictionary)["worst"] if views.size() == 3 else []
	var top: Dictionary = front[0] if not front.is_empty() else {}
	_ok(not top.is_empty() and rest.has(String(top["joint"])) and top["left_side"] == "right" and top["right_side"] == "left",
		"shoulders broader are said at a joint, the picture's left its right: %s" % str(top))
	var side: Array = (views[1] as Dictionary)["worst"] if views.size() == 3 else []
	var s_top: Dictionary = side[0] if not side.is_empty() else {}
	_ok(not s_top.is_empty() and s_top["right_side"] == "front" and s_top["left_side"] == "back",
		"from its right, the picture's right is its front: %s" % str(s_top))
	_ok(got.get("picture") is Image and (got["picture"] as Image).get_width() == 270 * 3, "one overlay a view, side by side")
	_names()
	_told()
	print("figure_compare_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


func _names() -> void:
	var sheet := {"views": [Rect2i(), Rect2i(), Rect2i()]}
	var none: Array[String] = []
	_ok(FigureCompare.names_for(sheet, none).get("names") == ["front", "profile", "back"], "three views are named by how many")
	var few: Array[String] = ["front"]
	var odd: Array[String] = ["front", "side", "back"]
	_ok(String(FigureCompare.names_for(sheet, few).get("error", "")) == "count"
		and String(FigureCompare.names_for(sheet, odd).get("error", "")) == "name",
		"CONTROL: names not as many, or not a view's, are refused")


func _told() -> void:
	var tools := FigureTools.new()
	tools._scores = [0.6, 0.7, 0.701, 0.702, 0.7025]
	var still := tools._stalled()
	tools._scores = [0.6, 0.7, 0.75, 0.751, 0.752]
	_ok(still and not tools._stalled(), "told to stop when the last compares moved nothing (CONTROL: not while one moved)")
	var band := {"lo": 126.0, "hi": 133.0, "left": 2.0, "right": -0.2, "missing": 0.0, "joint": "shoulder_l",
		"left_side": "right", "right_side": "left", "sheet_color": Color(0.2, 0.3, 0.4), "model_color": Color(0.8, 0.3, 0.4)}
	var view := tools._view_said({"name": "profile", "flipped": true, "score": 0.81, "worst": [band], "colors": [band]})
	var said := tools.reply("compared", {"sheet": 1, "views": view, "score": "0.81", "was": "0.8", "stalled": true})
	_ok(said.contains("profile (its other side): 0.81") and said.contains("126-133 cm (shoulder_l) 2.0 cm out on its right")
		and not said.contains("on its left") and said.contains("#cc4d66 where the sheet is #334d66")
		and said.contains("MOVED NOTHING") and said.contains("was 0.8"), "a compare says each view, band, color and stop: %s"
			% said)


# A painted sheet: a front, a side whose foot points [param way] (1 the picture's right), a back, on white paper.
func _sheet(way: int) -> Image:
	var img := Image.create(870, 600, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for i in 3:
		var v := _view(way if i == 1 else 0, 0.0, Color.WHITE)
		img.blit_rect(v, Rect2i(0, 0, 270, 600), Vector2i(i * 300, 0))
	return img


# One view, 3 px a centimeter on [param ground]: a front or back ([param way] 0, shoulders [param broad] cm broader) or a side
# whose foot points the picture's right (1) or left (-1), its chest [param chest] cm deeper.
func _view(way: int, broad: float, ground: Color, chest := 0.0) -> Image:
	var img := Image.create(270, 600, false, Image.FORMAT_RGB8)
	img.fill(ground)
	var block := func(lo: float, hi: float, wide: float, dx: float, c: Color) -> void:
		img.fill_rect(Rect2i(int(135 + (dx - wide * 0.5) * 3.0), int(570 - hi * 3.0), int(wide * 3.0), int((hi - lo) * 3.0)), c)
	if way == 0:
		block.call(0.0, 80.0, 11.0, -7.0, CLOTH)
		block.call(0.0, 80.0, 11.0, 7.0, CLOTH)
		block.call(78.0, 136.0, 30.0, 0.0, CLOTH)
		block.call(122.0, 136.0, 40.0 + broad, 0.0, CLOTH)
	else:
		block.call(0.0, 6.0, 25.0, 6.0 * way, Color(0.5, 0.35, 0.2))
		block.call(4.0, 136.0, 16.0, 0.0, CLOTH)
		block.call(110.0, 130.0, 22.0 + chest, chest * 0.5 * way, CLOTH)
	block.call(134.0, 160.0, 16.0, 0.0, Color(0.85, 0.72, 0.62))
	return img

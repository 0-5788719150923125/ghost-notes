extends "res://tests/unit_ok_case.gd"

## turnaround_unit - a painted turnaround read and a model measured against it ([Turnaround]). No renderer: figures are drawn as
## blocks on paper.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=turnaround_unit`)
##
## - A sheet of five standing figures is five views, left to right, and a turnaround (CONTROL: a sheet of three wide blocks is
##   not); five views are named front to back.
## - A pale patch inside a figure stays ink (CONTROL: the same patch open to the paper is paper); a near-white block on a
##   render's ground stays ink (CONTROL: read as a painted sheet, it is paper).
## - A model drawn as the sheet's figure, at another scale, scores nearly whole and no band is said.
## - Its shoulders 4 cm broader are named in the shoulder band, about 2 cm out on each side (CONTROL: the bands below it are not).
## - A halo over the sheet's head that the model lacks, too large to be a speck, does not move the fit: the view's box is its
##   figure's and it still scores nearly whole (CONTROL: the halo's ink is kept).
## - A model too wide below the neck keeps the sheet's scale: its legs are said 3.75 cm out on each side, its head is not, and
##   the fit stays at the tops meeting - growing the sheet would lift its head over the model's, and that is paid for (CONTROL:
##   the model as the sheet's figure, its legs are not said).
## - A torso of another color is said in its bands, as hexes (CONTROL: the legs, the same color, are not).
## - A figure seen from the side faces the way its foot points, either way (CONTROL: seen from the front it cannot say).

const SKIN := Color(0.85, 0.72, 0.62)
const CLOTH := Color(0.55, 0.65, 0.8)


func _initialize() -> void:
	print("turnaround_unit")
	_views()
	_patch()
	_measured()
	_facing()
	print("turnaround_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


func _views() -> void:
	var sheet := Image.create(1500, 900, false, Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)
	for i in 5:
		_figure(sheet, 150 + i * 300, 860, 5.0, 0.0, CLOTH, false)
	var views := Turnaround.views_of(sheet)
	_ok(views.size() == 5 and views[0].position.x < views[1].position.x, "five figures are five views, left to right: %s"
		% str(views))
	_ok(Turnaround.is_turnaround(views), "five standing figures are a turnaround")
	_ok(Turnaround.order_of(5) == ["front", "three_quarter", "profile", "three_quarter_back", "back"]
		and Turnaround.direction("profile").is_equal_approx(Vector3(1, 0, 0)), "five views are named front to back")
	var wide := Image.create(1500, 600, false, Image.FORMAT_RGB8)
	wide.fill(Color.WHITE)
	for i in 3:
		wide.fill_rect(Rect2i(60 + i * 480, 250, 400, 120), CLOTH)
	_ok(not Turnaround.is_turnaround(Turnaround.views_of(wide)), "CONTROL: three wide blocks are not a turnaround")


func _patch() -> void:
	var img := Image.create(200, 200, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	img.fill_rect(Rect2i(50, 50, 100, 100), CLOTH)
	img.fill_rect(Rect2i(80, 80, 40, 40), Color.WHITE)
	var s := Turnaround.silhouette_of(img)
	var ink: PackedByteArray = s["ink"]
	_ok(ink[100 * 200 + 100] == 1, "a pale patch inside a figure stays ink")
	img.fill_rect(Rect2i(80, 80, 40, 75), Color.WHITE)
	s = Turnaround.silhouette_of(img)
	ink = s["ink"]
	_ok(ink[100 * 200 + 100] == 0, "CONTROL: the patch open to the paper is paper")
	var ground := Image.create(200, 200, false, Image.FORMAT_RGB8)
	ground.fill(Color(0.82, 0.8, 0.76))
	ground.fill_rect(Rect2i(0, 50, 100, 100), Color(0.88, 0.87, 0.84))
	var on_ground: PackedByteArray = Turnaround.silhouette_of(ground, true)["ink"]
	var as_paper: PackedByteArray = Turnaround.silhouette_of(ground)["ink"]
	_ok(on_ground[100 * 200 + 20] == 1 and as_paper[100 * 200 + 20] == 0,
		"a pale block on a render's ground stays ink (CONTROL: read as painted paper, it is paper)")


func _measured() -> void:
	var sheet := _picture(4.0, 0.0, CLOTH, true)
	var view := Turnaround.silhouette(sheet, Rect2i(), 480)
	var cm_px := 1.0 / 3.0
	var same := Turnaround.silhouette_of(_picture(3.0, 0.0, CLOTH, false))
	# (the view is 480 px for 200 cm: the head's top at 160 cm, the halo's at 169)
	var vb: Rect2i = view["box"]
	var halo_y := int(480.0 - 10.0 * 2.4 - 167.5 * 2.4)
	_ok(absf(float(vb.position.y) - (480.0 - 10.0 * 2.4 - 160.0 * 2.4)) <= 2.0,
		"the view's box is its figure's, from the head's top at row %d" % vb.position.y)
	_ok((view["ink"] as PackedByteArray)[halo_y * int(view["w"]) + int(view["w"]) / 2] == 1,
		"CONTROL: the halo's ink is kept, at row %d" % halo_y)
	var got := Turnaround.measured(view, same, cm_px)
	_ok(float(got.get("score", 0.0)) > 0.93 and Turnaround.worst(got).is_empty(),
		"a model drawn as the sheet's figure scores nearly whole with no band said, past a halo it lacks: %.3f %s"
			% [float(got.get("score", 0.0)), str(Turnaround.worst(got))])
	var heavy := Turnaround.silhouette_of(_picture(3.0, 0.0, CLOTH, false, 1.3))
	var k0 := float((view["box"] as Rect2i).size.y) / float((heavy["box"] as Rect2i).size.y)
	var held := float(Turnaround._fit(view, heavy)["k"]) / k0
	var wide := Turnaround.measured(view, heavy, cm_px)["bands"] as Array
	var legs := PackedStringArray()
	var legs_out := true
	var head_in := true
	for b: Dictionary in wide:
		if float(b["hi"]) <= 75.0 and float(b["lo"]) >= 5.0:
			legs.append("%.1f/%.1f" % [b["left"], b["right"]])
			legs_out = legs_out and absf(float(b["left"]) - 3.75) < 1.0 and absf(float(b["right"]) - 3.75) < 1.0
		elif float(b["lo"]) >= 145.0:
			head_in = head_in and absf(float(b["left"])) < 1.0 and absf(float(b["right"])) < 1.0
	_ok(absf(held - 1.0) < 0.03 and legs_out and head_in,
		"a model too wide below the neck keeps the scale (%.2f of the tops meeting), its legs said 3.75 cm out, its head not: %s"
			% [held, " ".join(legs)])
	var plain_legs := PackedStringArray()
	for b: Dictionary in Turnaround.measured(view, same, cm_px)["bands"]:
		if float(b["hi"]) <= 75.0 and float(b["lo"]) >= 5.0 and absf(float(b["left"])) > 1.5:
			plain_legs.append("%.1f" % b["left"])
	_ok(plain_legs.is_empty(), "CONTROL: the model as the sheet's figure, its legs are not said: %s" % " ".join(plain_legs))
	var broad := Turnaround.silhouette_of(_picture(3.0, 4.0, CLOTH, false))
	got = Turnaround.measured(view, broad, cm_px)
	var said := Turnaround.worst(got)
	var top: Dictionary = said[0] if not said.is_empty() else {}
	_ok(not top.is_empty() and float(top["lo"]) >= 118.0 and float(top["hi"]) <= 142.0
		and absf(float(top["left"]) - 2.0) < 1.0 and absf(float(top["right"]) - 2.0) < 1.0,
		"shoulders 4 cm broader are named in the shoulder band, 2 cm out each side: %s" % str(top))
	var low := said.filter(func(b: Dictionary) -> bool: return float(b["hi"]) < 115.0)
	_ok(low.is_empty(), "CONTROL: no band below the shoulders is said: %s" % str(low))
	var tinted := Turnaround.silhouette_of(_picture(3.0, 0.0, Color(0.45, 0.75, 0.4), false))
	var colors := Turnaround.off_colors(Turnaround.measured(view, tinted, cm_px))
	var in_torso := colors.filter(func(b: Dictionary) -> bool: return float(b["lo"]) >= 84.0 and float(b["hi"]) <= 132.0)
	var in_legs := colors.filter(func(b: Dictionary) -> bool: return float(b["hi"]) <= 76.0)
	_ok(not in_torso.is_empty() and in_legs.is_empty(),
		"a torso of another color is said in its bands (CONTROL: not the legs): %s"
		% str(colors.map(func(b: Dictionary) -> String: return "%d-%d" % [int(b["lo"]), int(b["hi"])])))


# A figure seen from the side, 3 px a centimeter, its foot pointing toward the picture's right ([param way] 1) or left (-1).
func _side_view(way: int) -> Image:
	var img := Image.create(270, 600, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	img.fill_rect(Rect2i(105, 90, 60, 480), CLOTH)
	img.fill_rect(Rect2i(105 if way > 0 else 90, 552, 75, 18), Color(0.5, 0.35, 0.2))
	return img


# One figure on paper [param px] pixels a centimeter, shoulders [param broad] centimeters broader, its torso [param torso], its
# body below the neck [param wide] times as wide.
func _picture(px: float, broad: float, torso: Color, halo: bool, wide := 1.0) -> Image:
	var img := Image.create(int(90 * px), int(200 * px), false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	_figure(img, int(45 * px), int(190 * px), px, broad, torso, halo, wide)
	return img


# A figure 160 cm tall standing on [param ground] at [param mid] (px), [param px] pixels a centimeter: legs, a torso, shoulders
# [param broad] centimeters broader than 40, a neck and a head - and, where [param halo], a thin ring over the head. What is below
# the neck is [param wide] times as wide.
func _figure(img: Image, mid: int, ground: int, px: float, broad: float, torso: Color, halo: bool, wide := 1.0) -> void:
	var block := func(lo: float, hi: float, wide: float, dx: float, c: Color) -> void:
		img.fill_rect(Rect2i(int(mid + (dx - wide * 0.5) * px), int(ground - hi * px), int(wide * px), int((hi - lo) * px)), c)
	block.call(0.0, 80.0, 11.0 * wide, -7.0 * wide, CLOTH)
	block.call(0.0, 80.0, 11.0 * wide, 7.0 * wide, CLOTH)
	block.call(78.0, 125.0, 30.0 * wide, 0.0, torso)
	block.call(122.0, 136.0, (40.0 + broad) * wide, 0.0, torso)
	block.call(134.0, 143.0, 8.0, 0.0, SKIN)
	block.call(142.0, 160.0, 16.0, 0.0, SKIN)
	if halo:
		block.call(166.0, 169.0, 24.0, 0.0, Color(0.8, 0.65, 0.2))


func _facing() -> void:
	var right := Turnaround.silhouette_of(_side_view(1))
	var left := Turnaround.silhouette_of(_side_view(-1))
	var front := Turnaround.silhouette_of(_picture(3.0, 0.0, CLOTH, false))
	_ok(Turnaround.facing(right) == 1 and Turnaround.facing(left) == -1,
		"a figure seen from the side faces where its foot points: %d %d" % [Turnaround.facing(right), Turnaround.facing(left)])
	_ok(Turnaround.facing(front) == 0, "CONTROL: seen from the front it cannot say: %d" % Turnaround.facing(front))

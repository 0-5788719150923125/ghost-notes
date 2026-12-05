extends Node2D
class_name PuppetLid

## PuppetLid - a lid over a puppet's eye ([PuppetCel]): the skin round it drawn down over the eye as far as it is shut
## ([method set_close]), its edge inked.

var radius := Vector2(10, 10)
var color := Color.GRAY
var _close := 0.0

func set_close(c: float) -> void:
	if not is_equal_approx(c, _close):
		_close = c
		queue_redraw()

func _draw() -> void:
	if _close <= 0.02:
		return
	var rx := radius.x * 1.08
	var ry := radius.y * 1.08
	var edge := -ry + 2.0 * ry * _close
	# the eye's outline above the lid's edge (round from its left, over its top, to its right and back), then the edge inked
	var poly := PackedVector2Array()
	for i in 49:
		var a := -PI + TAU * float(i) / 48.0
		var p := Vector2(cos(a) * rx, sin(a) * ry)
		if p.y <= edge:
			poly.append(p)
	if poly.size() >= 3:
		draw_colored_polygon(poly, color)
		var w := sqrt(maxf(0.0, 1.0 - (edge / ry) * (edge / ry))) * rx
		var curve := PackedVector2Array()
		for i in 13:
			var x := -w + 2.0 * w * float(i) / 12.0
			curve.append(Vector2(x, edge + 0.06 * ry * (1.0 - pow(x / maxf(1.0, w), 2.0))))
		draw_polyline(curve, Color(0.08, 0.1, 0.06), maxf(2.0, rx * 0.09), true)

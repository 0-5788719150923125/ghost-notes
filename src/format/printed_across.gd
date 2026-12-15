class_name PrintedAcross

## PrintedAcross - one picture printed across two leaves side by side, each drawing its own half of it: covering both, cropped
## evenly or to the part asked for, its foot fading into the paper. Test: tests/format/printed_across_unit.gd.

## In how many strips the foot's one gradient is drawn.
const STRIPS := 12


## The part of a picture [param size] large (px) that page [param side] (0 the left, 1 the right) of two, each showing it in
## [param rect], draws. [param place]: how far across and down what is left over it is taken from (-1 to 1 each), and how large it
## is printed (1 covers the pages).
static func half(size: Vector2, rect: Rect2, side: int, place := Vector3(0.0, 0.0, 1.0)) -> Rect2:
	var part := PictureFit.cover(size, Vector2(rect.size.x * 2.0, rect.size.y)).size / maxf(place.z, 1.0)
	var at := (size - part) * 0.5 * (Vector2.ONE + Vector2(place.x, place.y))
	return Rect2(at.x + part.x * 0.5 * float(side), at.y, part.x * 0.5, part.y)


## Page [param side]'s half of [param tex] drawn in [param rect] of [param ci], its last [param fade] px coming up into
## [param paper]: one gradient, each strip's corners colored where the eased fade is there, so no band shows.
static func draw(ci: CanvasItem, tex: Texture2D, rect: Rect2, side: int, place: Vector3, fade: float, paper: Color) -> void:
	ci.draw_texture_rect_region(tex, rect, half(Vector2(tex.get_size()), rect, side, place))
	for i in STRIPS:
		var a := float(i) / float(STRIPS)
		var b := float(i + 1) / float(STRIPS)
		var ya := rect.end.y - fade + fade * a
		var yb := rect.end.y - fade + fade * b
		var ca := Color(paper, smoothstep(0.0, 1.0, a))
		var cb := Color(paper, smoothstep(0.0, 1.0, b))
		ci.draw_polygon(PackedVector2Array([Vector2(rect.position.x, ya), Vector2(rect.end.x, ya), Vector2(rect.end.x, yb),
			Vector2(rect.position.x, yb)]), PackedColorArray([ca, ca, cb, cb]))

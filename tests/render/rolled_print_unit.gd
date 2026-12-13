extends "res://tests/unit_ok_case.gd"

## rolled_print_unit - a print held at an edge and rolled back from the other ([RolledPrint]): a poster coming off a wall by its
## side, over a wide roll, lit from below.
##
## - Its length is kept however far it is rolled; flat it lies along the wall, all the way over it comes back past where it is
##   held on by what is left of it, never through the wall (control: half way, its free end stands off it).
## - Its shadow can be filled from every side it may be held by, at every angle and however far up, though the lamp's own outline
##   cannot (the control).
## - The whole print is its picture, the part of it asked, inside its border, its paper round it; with no picture yet, blank.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=rolled_print_unit`)

const POSTER := {"radius": 120.0, "lamp": [-0.3, -0.5], "lies": [-4.0, -9.0], "paper": "#ffcc00"}


func _init() -> void:
	var poster := RolledPrint.new(POSTER)
	for lift: float in [0.0, 0.3, 0.5, 1.0]:
		var lay := poster.rolled(900.0, lift)
		var long := 0.0
		var lowest := INF
		for i in RolledPrint.STRIPS:
			long += Vector2(lay.on[i + 1] - lay.on[i], lay.high[i + 1] - lay.high[i]).length()
			lowest = minf(lowest, lay.high[i + 1])
		_ok(absf(long - 900.0) < 4.0 and lowest >= -1e-3, "rolled %.1f, it is as long as it was and not through the wall (%.1f)"
			% [lift, long])
	var flat := poster.rolled(900.0, 0.0)
	var half := poster.rolled(900.0, 0.5)
	var over := poster.rolled(900.0, 1.0)
	var last := RolledPrint.STRIPS
	_ok(flat.on[last] == 900.0 and flat.high[last] == 0.0 and half.high[last] > 500.0
		and absf(over.on[last] + (900.0 - PI * 120.0)) < 0.5 and absf(over.high[last] - 240.0) < 0.5,
		"all the way over it lies back past its edge (control: half way, it stands off)")
	var refused := 0
	var raw := 0
	for edge: String in ["top", "left", "right"]:
		var held := RolledPrint.Held.new(Vector2(600, 900), edge)
		for turned in range(-30, 31, 6):
			for k in 11:
				var lay := poster.rolled(held.long * 0.9, float(k) / 10.0)
				var fold := held.from + held.along * held.long * 0.1
				refused += int(Geometry2D.triangulate_polygon(poster.shadow(held, fold, lay, deg_to_rad(turned), 6.0)).is_empty())
				raw += int(Geometry2D.triangulate_polygon(poster.outline_of(held, fold, lay, deg_to_rad(turned))).is_empty())
	_ok(refused == 0 and raw > 0, "every shadow can be filled (%d refused; control: %d of the lamp's own outlines)"
		% [refused, raw])
	var red := Image.create(40, 10, false, Image.FORMAT_RGB8)
	red.fill(Color.RED)
	var whole := poster.print_of(ImageTexture.create_from_image(red), Rect2(10, 0, 5, 10), Vector2i(60, 80), 10, Color.BLUE)
	var blank := poster.print_of(null, Rect2(), Vector2i(60, 80), 10, Color.BLUE)
	_ok(whole.get_size() == Vector2i(60, 80) and whole.get_pixel(30, 12).is_equal_approx(Color.RED)
		and whole.get_pixel(5, 40).is_equal_approx(poster.paper) and blank.get_pixel(30, 40).is_equal_approx(Color.BLUE),
		"a print is its picture inside its border (control: none yet, blank)")
	quit(0 if _fails == 0 else 1)

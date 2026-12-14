extends "res://tests/unit_ok_case.gd"

## scrolled_unit - a long page moved under a window by whoever reads it ([Scrolled.OnePage]), on a score followed as it is played:
##
## - the stave being played is always inside the band, the page still while it is and dragged when it is not (the control: a page
##   never moved loses it);
## - a passage about to begin comes to the band's head, and one already in a good place moves nothing;
## - nothing read while a hand is at something moves the page;
## - a mark to be touched is left where it is on screen, and fetched from far down by more than one flick;
## - pictures are each stopped on, then what comes after them; turned, the page keeps its share of its length.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=scrolled_unit`)

const VIEW := 800.0
const TALL := 6000.0


func _init() -> void:
	var s := _page()
	var lost := 0
	var still := 0
	var moved := 0
	for k in 70:
		var line := Vector2(40.0, 100.0) + Vector2.ONE * 80.0 * float(k)
		var t := 4.0 * float(k)
		var had := s.moves.size()
		s.read(t, line)
		moved += 1 if s.moves.size() > had else 0
		still += 1 if s.moves.size() == had else 0
		var at := ScreenBrowsing.scroll_at(s.moves, t + 3.9)
		lost += 1 if line.x < at or line.y > at + VIEW else 0
	_ok(lost == 0 and moved > 5 and still > moved * 2, "the stave played stays on screen, the page moved now and then (%d moves, %d still; the control, never moved, loses it: %s)" % [moved, still, 80.0 * 69.0 > VIEW])
	s = _page()
	s.begin(10.0, Vector2(900.0, 1300.0))
	_ok(is_equal_approx(ScreenBrowsing.scroll_at(s.moves, 20.0), 900.0 - VIEW * 0.25),
		"a passage about to begin comes to the band's head")
	var n := s.moves.size()
	s.begin(30.0, Vector2(950.0, 1200.0))
	_ok(s.moves.size() == n, "one already in a good place moves nothing")
	s.begin(40.0, Vector2(2000.0, 2300.0))
	s.read(40.2, Vector2(100.0, 140.0))
	_ok(s.moves.size() == n + 1, "nothing read while a hand is at something moves it")
	s = _page()
	s.reach(1.0, 1.2, Vector2(400.0, 420.0))
	_ok(s.moves.is_empty(), "a mark on screen is touched where it is")
	s.reach(1.0, 1.2, Vector2(4000.0, 4020.0))
	var end := ScreenBrowsing.scroll_at(s.moves, 9.0)
	_ok(s.moves.size() > 1 and 4000.0 > end and 4020.0 < end + VIEW and String(s.moves[0]["law"]) == "fling",
		"one far down is fetched by %d flicks" % s.moves.size())
	s = _page()
	s.look(0.0, 9.0, PackedFloat32Array([1500.0, 2600.0]), Vector2(3400.0, 3700.0), 0.0, 1.4, 3.0)
	_ok(absf(1500.0 - ScreenBrowsing.scroll_at(s.moves, 2.5) - VIEW * 0.475) < 0.1
		and absf(2600.0 - ScreenBrowsing.scroll_at(s.moves, 5.5) - VIEW * 0.475) < 0.1
		and is_equal_approx(ScreenBrowsing.scroll_at(s.moves, 9.5), 3400.0 - VIEW * 0.25),
			"each picture is stopped on, then what comes after them")
	var share := ScreenBrowsing.scroll_at(s.moves, 20.0) / (TALL - VIEW)
	s.turned(20.0, 500.0, 4000.0, 1)
	_ok(is_equal_approx(ScreenBrowsing.scroll_at(s.moves, 20.0) / 3500.0, share) and int(s.moves.back()["o"]) == 1,
		"turned, it keeps its share of its length")
	print("scrolled_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _page() -> Scrolled.OnePage:
	var s := Scrolled.OnePage.new(Vector2(0.25, 0.7), 0.15, 0.06)
	s.open(VIEW, TALL, 0)
	return s

extends "res://tests/unit_ok_case.gd"

## page_state_unit - a page a pen writes on and the pen's plan ([PageState], [PenState]) on a wall calendar: two appointments
## written in October, one crossed out, then the sheet turned for November and one written there. No renderer, no pen part: its
## answers are the test's.
##
## - The month being written is the plan's, the one turning away beside it while it turns.
## - The pen rests and parks by the calendar's own sheet (control: the legal pad's are others).
## - A cross-out goes through the words it strikes, on their page.
## - How far a canvas is written counts its own writes, the one under way its share (control: the other month's do not count).
## - Where the pen's part says nothing is placed yet, the pick-up is by its guess; with no guess it is never.
## - A calendar is no open book: no leaf of one turns.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=page_state_unit`)

const CALENDAR := {"label": "Wall calendar", "blurb": "A month to a sheet, hung by its head.", "size": [0.3, 0.2],
	"px": [1500.0, 1000.0], "rule": 160.0, "first_rule": 200.0, "left": 40.0, "indent": 40.0, "right": 40.0, "thick": 0.002}

var _done := [1.0, 1.0, 0.5, 0.0]


func _init() -> void:
	var sheet := Pad.Page.of(CALENDAR)
	var page := PageState.new(sheet)
	page.actions = [_write("dentist", 0, 300.0), _write("rent", 0, 500.0),
		{"id": "x", "kind": "strike", "page": 0, "of": 0, "write": 0.5}, _write("vote", 1, 300.0)]
	(page.actions[3] as Dictionary)["turn"] = true
	for id: String in ["dentist", "rent", "vote"]:
		page.strokes[id] = {"length": 2.0,
			"strokes": [{"points": PackedVector2Array([Vector2.ZERO, Vector2(10.0, 0.0)]), "t0": 0.0, "t1": 2.0}]}
	var plan := PenState.new()
	plan.start = PackedFloat64Array([1.0, 4.0, 7.0, 12.0])
	plan.end = PackedFloat64Array([3.0, 6.0, 7.5, 14.0])
	plan.turn_at = PackedFloat64Array([INF, INF, INF, 9.0])
	plan.first = 0
	plan.written = func(i: int) -> float: return _done[i]
	plan.first_guess = func() -> float: return 20.0
	page.now = 5.0
	var early := page.pages(plan)
	page.now = 9.0 + PenPlan.TURN * 0.5
	var turning := page.pages(plan)
	page.now = 13.0
	var late := page.pages(plan)
	_ok(early == Vector2i(0, -1) and turning == Vector2i(1, 0) and late == Vector2i(1, -1),
		"the month written is the plan's, the one before beside it as it turns (%s, %s, %s)" % [early, turning, late])
	var legal := Pad.page("legal")
	_ok(page.park() == sheet.park() and page.head() == sheet.head() and sheet.park() != legal.park()
		and sheet.rest_room().grow(0.5).has_point(page.rest_near(Vector2(1499.0, 999.0))),
		"the pen waits and rests by its own sheet (control: the legal pad's is another)")
	var struck := page.struck_path(page.actions[2])
	var word: Dictionary = page.actions[0]
	_ok(struck.size() == 2 and struck[0].x < (word["at"] as Vector2).x and struck[1].x > (word["at"] as Vector2).x
		+ float(word["w"])
		and struck[0].y < (word["at"] as Vector2).y and struck[0].y > (word["at"] as Vector2).y - float(word["h"]),
		"a cross-out goes through the words it strikes (%s)" % struck)
	page.plan_ink()
	var half := page.written_of(0, plan)
	_ok(half > 2.0 and half < 3.0 and page.written_of(1, plan) == 0.0 and page.written_of(7, plan) == 0.0,
		"a month is written as far as its own writes are (%.2f of 3; control: the other's %.1f)"
			% [half, page.written_of(1, plan)])
	plan.start[0] = INF
	plan.way.src = self
	var guessed := page.pick_up(plan)
	plan.first_guess = func() -> float: return INF
	_ok(is_equal_approx(guessed.y - guessed.x, page.stick.take_secs) and guessed.y <= 20.0 and page.pick_up(plan).x == INF,
		"not placed yet, the pen is picked up by its part's guess (control: with none, never)")
	_ok(not page.on_book() and page.leaf_turn(plan) == null and page.turn_due(plan) == INF, "it is no open book")
	print("page_state_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _write(id: String, page: int, y: float) -> Dictionary:
	return {"id": id, "kind": "pad-text", "page": page, "at": Vector2(200.0, y), "w": 240.0, "h": 40.0, "d": 8.0, "k": 1.0,
		"write": 2.0}


# what the nib's way asks of a pen's part ([PenWay])
func way_point(_i: int, _first: bool) -> Vector2:
	return Vector2(200.0, 300.0)


func way_before() -> PenWay.Nib:
	return PenWay.Nib.new(Vector2(700.0, 100.0), 10.0)


func way_rest_near(p: Vector2) -> Vector2:
	return p


func way_travel(far: float) -> float:
	return far / 1000.0


func way_parks(_last: int, _next: int) -> bool:
	return false


func way_start(_i: int) -> float:
	return INF


func way_end(_i: int) -> float:
	return INF


func way_turn_at(_i: int) -> float:
	return INF

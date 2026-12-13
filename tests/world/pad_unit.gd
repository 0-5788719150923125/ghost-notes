extends "res://tests/unit_ok_case.gd"

## pad_unit - a pad of leaves bound at its head ([Pad]), with no tree, on a wall calendar: a wide sheet, few pages kept over it:
##
## - its sheet is laid out by its own row, never the legal pad's (control): where a line fits, the rule under a place, where the
##   pen waits;
## - alone, it is as big as its sheet, a point of the sheet where it is in the world;
## - its pages go round its head each outside the one before, the most its row keeps drawn, older ones closing up as one more
##   comes over; the newest page's root is the lowest and its end the farthest under;
## - its head is lifted as a page comes over and down again at the end.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=pad_unit`)

const CALENDAR := {"label": "Wall calendar", "blurb": "A month to a sheet, hung by its head.", "size": [0.3, 0.2],
	"px": [1500.0, 1000.0], "rule": 160.0,
	"first_rule": 200.0, "left": 40.0, "indent": 40.0, "right": 40.0, "thick": 0.002, "loop": 0.004, "gap": 0.001,
		"gap_spread": 0.2, "kept": 3,
	"lift": [0.1, 0.3, 0.5, 0.8], "lift_most": 0.2}


func _init() -> void:
	_ok(Schema.problems(CALENDAR, Pad.SCHEMA, "row").is_empty(), "the calendar's row reads")
	var on := Pad.Page.of(CALENDAR)
	var legal := Pad.page("legal")
	_ok(is_equal_approx(on.room(on.left), 1420.0) and is_equal_approx(on.snap(361.0), 520.0)
		and is_equal_approx(on.snap(10.0), 200.0) and on.park().x > on.px.x
		and not is_equal_approx(legal.snap(361.0), 520.0),
			"its sheet is laid out by its own row (control: the legal pad's rules are others)")
	var p := Pad.new(CALENDAR)
	p.build({}, null, null)
	var corner := p.world(Vector2(1500.0, 1000.0), 0.0)
	_ok(absf(corner.x - 0.15) < 1e-5 and absf(corner.z - 0.1) < 1e-5 and p.canvas() == Vector2(1500.0, 1000.0),
		"a point of the sheet is where it is in the world (%s)" % corner)
	var out := true
	for j in range(1, 3):
		out = out and p.loop_of(j, p.rank(j, 3, 0.0)) > p.loop_of(j - 1, p.rank(j - 1, 3, 0.0))
		out = out and p.root_of(float(j)) < p.root_of(float(j - 1)) and p.under_of(float(j)) < p.under_of(float(j - 1))
	_ok(out and p.rank(0, 3, 0.5) == -0.5 and p.rank(0, 2, 0.5) == 0.0,
		"its pages go each round the one before, closing up only past the ones kept")
	p.show_turned(5, -1.0)
	var drawn := p._over.filter(func(m: MeshInstance3D) -> bool: return m.visible).size()
	_ok(drawn == 3, "as many as its row keeps are drawn (%d of 5)" % drawn)
	_ok(p.tilt(0.0) == 0.0 and is_equal_approx(p.tilt(0.4), 0.2) and p.tilt(0.9) == 0.0,
		"its head is lifted as a page comes over, and set down again")
	p.free()
	print("pad_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)

extends "res://tests/unit_ok_case.gd"

## callout_unit - words written beside a mark that moves ([Callout]), on a map's pin. It holds:
##
## - they stand the row's gap to the right of it, a line under the next, and to its left past where the map turns them;
## - a name is held in its box, its foot where it is put however many lines it takes, parted at its commas;
## - words that would meet the box go to another side, with what is drawn round them (control: with no box in the way they stay).
##
##     a unit of tests/render/render_units_check.gd (`-- --only=callout_unit`)

const PIN := {"size": 12, "line": 16, "gap": 10, "held_size": 14, "held_line": 20, "held_wide": 100, "held_pad": 4}


func _init() -> void:
	_ok(Schema.problems(PIN, Callout.SCHEMA, "row").is_empty(), "the pin's row reads")
	var c := Callout.new(PIN)
	var words := PackedStringArray(["north gate", "open"])
	var right := c.beside(Vector2(100, 100), words, 200.0)
	var left := c.beside(Vector2(300, 100), words, 200.0)
	_ok(is_equal_approx(right[0].rect.position.x, 110.0)
		and is_equal_approx(right[1].rect.position.y - right[0].rect.position.y, 16.0)
		and is_equal_approx(left[0].rect.end.x, 290.0) and is_equal_approx(right[0].rect.position.y, 84.0),
		"its gap to the right, a line under the next, and to the left past the turn (%s, %s)" % [right[0].rect, left[0].rect])
	var short := c.held("QUAY", Vector2(200, 300))
	var long := c.held("THE OLD CUSTOMS HOUSE, EAST QUAY", Vector2(200, 300))
	_ok(short.lines.size() == 1 and long.lines.size() >= 3 and short.rect.end.y == 300.0 and long.rect.end.y == 300.0
		and is_equal_approx(long.rect.get_center().x, 200.0) and long.lines.any(func(l: Callout.Line) -> bool: return l.said.ends_with("HOUSE,"))
		and long.lines.all(func(l: Callout.Line) -> bool: return long.rect.encloses(l.rect)),
		"a name keeps its foot however long it is, parted at its comma (%d lines)" % long.lines.size())
	var box := Rect2(115, 60, 200, 80)
	var off := c.beside(Vector2(100, 100), words, 200.0, box)
	var near := c.beside(Vector2(100, 100), words, 200.0, Rect2(100, 110, 100, 30), Vector2(2, 6))
	_ok(off[0].rect.end.x <= 90.0
		and not near[0].rect.merge(near[1].rect).grow_individual(2, 6, 2, 6).intersects(Rect2(100, 110, 100, 30)),
		"it goes to another side where the box is in the way (%s; the control: none in the way, %s)"
			% [off[0].rect, right[0].rect])
	print("callout_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)

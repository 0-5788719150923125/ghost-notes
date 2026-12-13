extends "res://tests/unit_ok_case.gd"

## trim_unit - what is printed along an outline, as data ([Trim]), with no renderer:
##
## - every trim of data/trims/ is as its schema says, and one is offered for a sheet's edge or for a picture's window, never both;
## - its marks go a whole number of times round, evenly (control: their step is not what was asked, which would leave a gap);
## - marks that take turns stand to one side and the other, those on both sides twice as many; a mark that leans points where it
##   is told, one that stands upright the same way everywhere (control: one that does neither turns with the outline);
## - a tapered mark is smaller toward the end; one with no step stands once, where the trim starts;
## - a frame's reach is its outermost line's, its width in it (control: a trim of marks alone reaches nothing).
##
##     a unit of tests/geometry/geometry_units_check.gd (`-- --only=trim_unit`)


func _init() -> void:
	var wrong := PackedStringArray()
	for name: String in Data.keys("trims"):
		wrong.append_array(Schema.problems(JSON.parse_string(FileAccess.get_file_as_string("res://data/trims/%s.json" % name)),
			Trim.SCHEMA, name))
	var edge := Trim.offered("edge").keys()
	var window := Trim.offered("window").keys()
	_ok(wrong.is_empty() and edge.size() >= 7 and window.size() >= 4 and edge.filter(func(k: String) -> bool: return k in window).is_empty(),
		"the trims are as their schema says (%s), each for an edge or a window: %s; %s" % [", ".join(wrong), edge, window])
	var way := Outlines.Way.round_of(Outlines.of("rect", Rect2(0, 0, 100, 150)), Vector2(50, 0))
	var even := Trim.marks(_run({"every": 33.0}), way, 1.0)
	_ok(even.size() == 15 and is_equal_approx(way.length / even.size(), 100.0 / 3.0)
		and even[0].origin.is_equal_approx(Vector2(50, 0)),
		"marks go a whole number of times round (%d, %.2f apart; control: 33 was asked)"
			% [even.size(), way.length / even.size()])
	var turns := Trim.marks(_run({"every": 50.0, "side": "turns"}), way, 1.0)
	_ok(turns[0].y.y > 0.0 and turns[1].y.dot(way.at(50.0).y) < 0.0
		and Trim.marks(_run({"every": 50.0, "side": "both"}), way, 1.0).size() == 20,
		"marks take turns from side to side, or stand on both")
	var lean := Trim.marks(_run({"every": 50.0, "lean": [0.6, 0.8]}), way, 2.0)
	var up := Trim.marks(_run({"every": 50.0, "upright": true}), way, 2.0)
	var plain := Trim.marks(_run({"every": 50.0}), way, 2.0)
	_ok(lean[0].x.is_equal_approx(Vector2(1.2, 1.6)) and up.all(func(m: Transform2D) -> bool: return m.x == Vector2(2, 0))
		and not plain.all(func(m: Transform2D) -> bool: return m.x.is_equal_approx(plain[0].x)), "a mark leans as told, or stands upright (control: one that does neither turns with the outline)")
	var small := Trim.marks(_run({"every": 50.0, "taper": [4.0, 1.0, 1.0]}), way, 1.0)
	_ok(is_equal_approx(small[0].x.length(), 4.0) and small[small.size() - 1].x.length() < 1.5
		and Trim.marks(_run({}), way, 1.0).size() == 1,
		"a tapered mark is smaller toward the end, and one with no step stands once")
	_ok(is_equal_approx(Trim.reach(Trim.of("line")) * Trim.UNITS, 11.76) and Trim.reach(Trim.of("beads")) == 0.0
		and Trim.reach({}) == 0.0,
		"a frame reaches as far as its outermost line (control: beads reach nothing)")
	print("trim_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## A run of marks saying [param said].
static func _run(said: Dictionary) -> Dictionary:
	return Schema.filled({"draw": "disc"}.merged(said), Trim.RUN)

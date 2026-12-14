extends "res://tests/unit_ok_case.gd"

## laid_flat_unit - flat things laid out to be looked at ([LaidFlat]), as photographs pinned on a wide board: squares, laid in a
## line, a ring or two lines, seen from straight above.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=laid_flat_unit`)
##
## A drawn lay keeps to the board, the picture and off the kept corner, whatever it is drawn as; a ring is only for the counts it
## names; one too wide is laid in its fallback; the same number is the same lay. Piles: one on the one before, one squared, a
## sweep, one sideways. Given places are used whole or not at all. Controls: an untouched lay over the corner has a trouble, and
## one off the board, out of the picture or without a place is not used.

const BOARD := {"label": "Photographs on a board", "blurb": "Square photographs.", "size": [0.1, 0.1],
	"on": {"size": [1.6, 1.0], "middle": [0.0, 0.0], "hem": 0.01}, "clear": 0.02, "gap": [1.1, 1.2],
	"shapes": {"line": {"z": {"formula": "-0.1"}},
		"ring": {"counts": [6], "x": {"formula": "0.2 * cos(tau * i / n)"}, "z": {"formula": "0.2 * sin(tau * i / n)"},
			"turn": {"formula": "x"}},
		"two": {"least": 4, "row": {"formula": "mod(i, 2)"}, "z": {"formula": "-0.1 + row * deep * 1.2"}}},
	"fallback": "two", "widest": 0.8, "hand": {"off": 0.002, "turn": 1.0},
	"piles": {"gap": 0.02, "one": -0.1, "two": -0.2, "step": 0.03, "tight": 0.002, "lift": 0.001, "sweep": 0.04,
		"hand": {"off": 0.001, "turn": 1.0}}}

var _lays := LaidFlat.new(BOARD)
var _view := {"camera": Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 1.2, 0.0)), "fov": 50.0}


func _init() -> void:
	_drawn()
	_piled()
	_given()
	print("laid_flat_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(1 if _fails > 0 else 0)


static func _rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng


func _drawn() -> void:
	var keep := _lays.kept(Vector3(0.25, 0.0, -0.1), Vector2(0.1, 0.1))
	var troubled := 0
	var loose := 0
	var rings := {}
	for s in range(1, 121):
		for n: int in [3, 6, 9]:
			var lay := _lays.drawn(n, _rng(s), _view, keep)
			troubled += 0 if lay.size() == n and _lays.troubles(lay, _view, keep).is_empty() else 1
			loose += 0 if _lays.troubles(_lays.drawn(n, _rng(s), _view, Rect2()), _view, keep).is_empty() else 1
			if lay.any(func(sl: Dictionary) -> bool: return absf(float(sl["yaw"])) > 0.1):
				rings[n] = true
			if n == 9:
				var zs := {}
				for sl: Dictionary in lay:
					zs[snappedf((sl["pos"] as Vector3).z, 0.06)] = true
				troubled += 0 if zs.size() >= 2 else 1
	_ok(troubled == 0, "every lay is on the board, in the picture and off the kept corner, nine in two lines (%d not)" % troubled)
	_ok(loose > 0, "control: laid without minding the corner, some lie over it (%d)" % loose)
	_ok(rings.keys() == [6], "a ring is only for six")
	_ok(_lays.drawn(6, _rng(4), _view, keep) == _lays.drawn(6, _rng(4), _view, keep), "the same number is the same lay")


func _piled() -> void:
	var places := [{}, {"on": true}, {"comes": "swept"}, {"comes": "swept"}, {"lies": "sideways"},
		{"on": true, "destination": "stack"}]
	var kinds := LaidFlat.piles_of(places).map(func(p: LaidFlat.Heap) -> String: return "%s %d" % [p.kind, p.of.size()])
	_ok(kinds == ["stack 2", "sweep 2", "stack 2"], "the piles they make (%s)" % str(kinds))
	var lay := _lays.piled(places, _rng(3), _view, Rect2())
	var at := func(i: int) -> Vector3: return (lay[i] as Dictionary)["pos"]
	_ok(absf(((at.call(0) as Vector3).z - (at.call(1) as Vector3).z) - 0.03) < 0.003, "one laid on another lies a step behind it")
	_ok(absf(((at.call(3) as Vector3).x - (at.call(2) as Vector3).x) - 0.04) < 0.003,
		"a swept one lies along from the one before")
	_ok(absf(float((lay[4] as Dictionary)["yaw"]) - LaidFlat.SIDEWAYS) < 0.05, "a sideways one is a quarter turned")
	_ok((at.call(5) as Vector3).y - (at.call(4) as Vector3).y > 0.001, "one squared on another lies higher")
	_ok(FlatLay.overlaps(lay[0], lay[1], _lays.size) and not FlatLay.overlaps(lay[1], lay[4], _lays.size),
		"one pile's lie over each other; control: two piles' do not")
	var column := _lays.kept(Vector3(0.0, 0.0, 0.0), Vector2(0.2, 0.1))
	var front := _lays.piled([{}, {}, {}], _rng(3), _view, column, true, true)
	_ok(front.all(func(sl: Dictionary) -> bool: return (sl["pos"] as Vector3).z > column.end.y), "told to, they lie before what stands there")


func _given() -> void:
	var places := [{"x": -0.2, "z": 0.1, "yaw": 90.0}, {"x": 0.2, "z": 0.1, "face": "down"}]
	var got := _lays.given(places, _view, Rect2())
	_ok(got.size() == 2 and is_equal_approx(float((got[0] as Dictionary)["yaw"]), PI * 0.5) and (got[1] as Dictionary)["face"]
		== "down",
		"places of their own are used as they are")
	_ok(_lays.given([{"x": -0.2, "z": 0.1}, {"z": 0.1}], _view, Rect2()).is_empty(), "control: one without a place, and none is")
	_ok(_lays.given([{"x": 0.79, "z": 0.1}], _view, Rect2()).is_empty(), "control: nor one off the board")
	var past := _lays.troubles([{"pos": Vector3(0.0, 0.0, 0.62), "yaw": 0.0}], _view, Rect2())
	_ok(past.size() == 1 and past[0].contains("the front") and past[0].contains("picture"), "what is wrong is said (%s)"
		% str(past))
	var post := [Geo.of_rect(Rect2(-0.22, 0.08, 0.04, 0.04))]
	var aside := _lays.stepped_clear(got, post, _view, Rect2())
	_ok(not is_same(aside, got) and _lays.troubles(aside, _view, Rect2()).is_empty(),
		"something stood on one, and they all step aside")
	_ok(is_same(_lays.stepped_clear(got, [Geo.of_rect(Rect2(0.5, 0.3, 0.04, 0.04))], _view, Rect2()), got),
		"control: stood elsewhere, none move")

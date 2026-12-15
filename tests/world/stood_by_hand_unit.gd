extends "res://tests/unit_ok_case.gd"

## stood_by_hand_unit - pieces stood on a board by hand ([StoodByHand]): a game's figures (the `pieces` of data/played/board.json)
## and chessmen as tall as a person, moved slowly and never leaned:
##
## - one is on the board from when it is placed until the first of what ends it (the control: before and after, it is not);
## - over a map it hops, and lands on its square; over a model's ground it walks at a walker's pace, on the ground, facing where
##   it goes;
## - a fall lays a card on its back, its painting up, and tips a model over; a rise stands it up again;
## - a move begun before the last is done goes on from there, and the pieces are where they are however the moment is come to.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=stood_by_hand_unit`)

const WAYS := "res://tests/fixtures/ways/"
const CHESS := {"ways": {"placed": WAYS + "tall_let_down.json", "gone": WAYS + "tall_lifted.json", "moved": WAYS
	+ "tall_carried.json",
		"falls": WAYS + "tall_toppled.json", "rises": WAYS + "tall_raised.json"},
			"walk": {"speed": 1.0, "takes": [0.5, 60.0], "bob": 0.0},
	"card": {"lean": 0.0, "over": 0.0}}

var _when := {}


func _reached(id: int) -> float:
	return float(_when.get(id, INF))


func _slope(p: Vector2) -> float:
	return p.x * 0.1


func _init() -> void:
	_play(Data.read("played", "board")["pieces"], 0.05)
	_play(CHESS, 1.0)
	print("stood_by_hand_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _life(s: StoodByHand, name: String, walks: bool, cell: float) -> StoodByHand.Life:
	var l := StoodByHand.Life.new()
	l.name = name
	l.walks = walks
	l.cell = cell
	l.placed = 1
	l.ends = PackedInt32Array([8, 9])
	l.from = Vector2(1, 1)
	l.step(2, StoodByHand.MOVE, Vector2(1 + cell * 3.0, 1))
	l.step(3, StoodByHand.FALL)
	l.step(4, StoodByHand.RISE)
	s.lives.append(l)
	return l


func _play(row: Dictionary, cell: float) -> void:
	_when = {1: 10.0, 2: 20.0, 3: 100.0, 4: 110.0, 8: 200.0, 9: 150.0}
	var s := StoodByHand.new(row)
	var ways: Dictionary = s.row["ways"]
	s.when = _reached
	var card := _life(s, "Goat", false, cell)
	s.card(card, Vector2(0.03, 0.045), null, Color.RED)
	var model := _life(s, "Hen", true, cell)
	s.model(model, Node3D.new(), null)
	var to := Vector3(1 + cell * 3.0, 0, 1)
	s.tick(9.9)
	_ok(not card.node.visible and s.stood_at("Goat", 9.9) == null and s.standing(9.9).is_empty(), "none before it is placed")
	s.tick(10.01)
	_ok(card.node.visible and card.node.position.y > CarryWays.way(String(ways["placed"])).by[0].y * 0.8,
		"it is let down by hand")
	s.tick(19.9)
	_ok(card.node.position.distance_to(Vector3(1, 0, 1)) < 0.01, "onto its square")
	var hop := s.pose(card, 20.2).at
	_ok(hop.y > 0.001 and hop.x > 1.0 and hop.x < to.x, "over a map it hops")
	_ok(s.pose(card, 99.0).at.is_equal_approx(to) and s.pose(model, 99.0).at.is_equal_approx(to), "and lands on its square")
	var walk := s.walk_takes(cell * 3.0)
	var mid := s.pose(model, 20.0 + walk * 0.5)
	_ok(absf(mid.at.x - (1.0 + to.x) * 0.5) < 1e-3 and is_equal_approx(mid.heading, PI * 0.5),
		"a walk is half way at its half, facing where it goes")
	s.ground = _slope
	_ok(s.pose(model, 20.0 + walk * 0.5).at.y >= mid.at.x * 0.1 - 1e-4, "on the ground")
	s.ground = func(_p: Vector2) -> float: return 0.0
	s.tick(99.0)
	var up := (card.pivot.basis * Vector3.UP).y
	_ok(up > 0.85 and (model.pivot.basis * Vector3.UP).y > 0.999, "up, a card leaned as its row says (%.2f)" % up)
	s.tick(109.0)
	_ok((card.pivot.basis * Vector3.UP).y < 0.05 and (card.pivot.basis * Vector3.BACK).y > 0.9, "a fallen card is on its back")
	_ok((model.pivot.basis * Vector3.UP).y < 0.2, "a fallen model is on its side")
	s.tick(120.0)
	_ok((card.pivot.basis * Vector3.UP).y > 0.85, "and stood up again")
	_ok(s.standing(149.0).size() == 2 and s.standing(150.0).is_empty(), "gone with the first that ends it")
	s.tick(151.0 + CarryWays.way(String(ways["gone"])).secs)
	_ok(not card.node.visible, "control: and not seen after")
	card.node.free()
	model.node.free()

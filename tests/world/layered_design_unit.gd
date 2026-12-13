extends "res://tests/unit_ok_case.gd"

## layered_design_unit - scenes made in layers ([LayeredDesign]) as two rows have them: the pop-up book's, and a paper theater's
## made here - its own file and block, two cut-outs a scene, a meter standing tall, nothing smaller for standing farther back, and
## of a piece only its place set by hand.
##
## Held: each reads the same design its own way - how tall a person stands, how many cut-outs are painted, what a hand may set and
## how far; both keep what was written beside what a hand set. Control: asked of the other row, each answer is another.

const THEATER := {"label": "Paper theater", "blurb": "Flats on a small stage.", "file": "theater.json", "block": "theater",
	"most": 2, "scale": 0.4, "depth_fall": 0.0, "stands": {"front": 0.6, "reach": 0.6, "shut": [2.0, 2.0]},
	"hand": {"piece": {"x": {"label": "Across", "type": "number"}, "z": {"label": "Depth", "type": "number"}}}}
const DESIGN := {"sizes": {"person": 1.5}, "spreads": [{"pieces": [
	{"picture": "a man", "kind": "Person", "z": -0.3, "x": 0.0, "folds": [0.5], "turns": [-18, 18], "at": 1},
	{"picture": "a tree", "size": 3.0, "z": 0.0}, {"picture": "a cart", "size": 1.0, "z": 0.1}]}]}


func _init() -> void:
	_ok(Schema.problems(THEATER, LayeredDesign.SCHEMA, "theater").is_empty(), "the fixture is no row of the schema")
	var book := LayeredDesign.of("popup")
	var theater := LayeredDesign.new(THEATER)
	_ok(is_same(book, LayeredDesign.of("popup")) and book.cards.front < 0.2 and is_equal_approx(theater.cards.front, 0.6),
		"a row is made again at each ask, or its pieces do not stand back of the words printed on its spread")
	var entry := LayeredDesign.scene_of(DESIGN, 0)
	var man: Dictionary = entry["pieces"][0]
	_ok(is_equal_approx(theater.asked_height(DESIGN, entry, man), 0.6)
		and is_equal_approx(book.asked_height(DESIGN, entry, man), 1.5 * 0.25 * 0.88),
		"a person does not stand at its row's scale, smaller behind only where the row says")
	_ok(theater.pictures_of(DESIGN).size() == 2 and book.pictures_of(DESIGN).size() == 3,
		"a scene stands more than its row's most")
	var moved := theater.set_by_hand(DESIGN, 0, "piece 0", "x", 5.0)
	_ok(moved.has("design") and float(LayeredDesign.layer_of(moved["design"], 0, "piece 0")["hand"]["x"]) <= 0.56 + 1e-4
		and not (man.has("hand")) and theater.set_by_hand(DESIGN, 0, "piece 0", "size", 2.0).has("error")
		and not book.set_by_hand(DESIGN, 0, "piece 0", "size", 2.0).has("error"),
		"a hand moves a piece off the stage, changes what was written, or sets what its row does not name: %s" % str(moved))
	quit(0 if _fails == 0 else 1)

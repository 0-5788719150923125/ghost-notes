extends "res://tests/unit_ok_case.gd"

## resting_unit - where a set's things rest ([Resting]), on boxes and a cylinder made here, on a floor. It holds:
##
## - a box moved over a book rests on its cover, where it was moved (control: rested without the book among its things, it stands
##   through the cover);
## - a book moved onto a candle slides aside to the nearest spot clear of it, on the floor (control: where it was moved the candle
##   is through it), how far handed back on its entry (`slid`); one whose place `stays` stands where it was moved, through the
##   candle, and slid nothing (control: the same book without it, slid);
## - Up is a lift over what a thing rests on: one below it is none, on the floor or on a book's cover, though the place keeps it
##   (control: 5 cm up lifts it 5 cm over the cover); one stood in the air over a cover is lowered by Up below 0 as far as it
##   says, and no further than onto the cover, its entry saying how far over what Up asked it stands and how far lower it may go;
## - a pile of four moved one onto another stands each on the one below (control: unrested, the four stand through each other);
## - what stood on a thing moved goes with it, turned with it, and rests on it where it went (control: one never rested stays
##   where it stood);
## - a thing stood in the air keeps its height where it is moved (10 cm down, 10 cm lower), climbs onto a top it is moved over
##   that rises into its foot, and slides aside from one that rises through it;
## - a thing still to rest is in nobody's way: one resting first stands where it is moved (control: the same thing not moved, it
##   slides aside);
## - one with nowhere near to go stays where it is moved, on the floor, never lifted onto a thing through it, however low
##   (control: a narrower one slides aside, clear of it);
## - a thing beside another's top, its foot over none of it (a camera stood at a tripod's head), stays where it stood as that
##   moves (control: the same thing stood on the top goes with it);
## - of two things as low moved to one spot the wider rests first, so a pen lies on a journal whichever was handed first
##   (control: with no journal, on the floor); a thin thing moved over one its foot's points miss slides aside (control: moved
##   beside it, it stands where it was moved).
## - a thing's shape is read once for each way it is turned and sized and moved to where it stands, as it would be read there
##   (control: the same thing turned is another shape), so a set rested again with one thing moved reads that one alone.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=resting_unit`)

const BOOK := Vector3(0.24, 0.04, 0.17)

var FLOOR := [Resting.floor_at(0.0)]


func _init() -> void:
	_check_climb()
	_check_slide()
	_check_up()
	_check_pile()
	_check_riders()
	_check_air()
	_check_still_to_rest()
	_check_nowhere()
	_check_apart()
	_check_thin()
	_check_held()
	print("resting_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A box moved 50 cm across, over a book lying there: on its cover.
func _check_climb() -> void:
	var root := Node3D.new()
	var book := _box(root, BOOK, Vector3.ZERO)
	var box := _box(root, Vector3.ONE * 0.06, Vector3(0.5, 0.0, 0.0))
	Resting.rest_set([{"node": book}, {"node": box, "place": {"x": -50.0}}], root, FLOOR)
	var low := _low(box)
	_ok(absf(low - BOOK.y) < 0.001 and Vector2(box.position.x, box.position.z).length() < 0.001,
		"a box moved over a book rests on its cover (its foot at %.1f cm, the cover at %.1f cm), where it was moved"
			% [low * 100.0, BOOK.y * 100.0])
	root.free()
	# control: the book not among its things
	var bare := Node3D.new()
	_box(bare, BOOK, Vector3.ZERO)
	var lone := _box(bare, Vector3.ONE * 0.06, Vector3(0.5, 0.0, 0.0))
	Resting.rest_set([{"node": lone, "place": {"x": -50.0}}], bare, FLOOR)
	_ok(_low(lone) < BOOK.y - 0.01, "control: rested without the book among its things, it stands through the cover (%.1f cm)"
		% (_low(lone) * 100.0))
	bare.free()


## A book moved 50 cm across, onto a candle standing there: its cover would balance on the wick, so it slides aside.
func _check_slide() -> void:
	var root := Node3D.new()
	var candle := _candle(root, 0.02, 0.2, Vector3.ZERO)
	var book := _box(root, BOOK, Vector3(0.5, 0.0, 0.0))
	var entry := {"node": book, "place": {"x": -50.0}}
	Resting.rest_set([{"node": candle}, entry], root, FLOOR)
	var slid: Variant = entry.get("slid")
	_ok(slid is Vector2 and (slid as Vector2).is_equal_approx(Vector2(book.position.x, book.position.z)),
		"...how far handed back on its entry (%s, where it rests %s)" % [str(slid), str(book.position)])
	var clear := not Geo.within(_outline(book), _outline(candle), -Resting.TOUCH)
	var aside := Vector2(book.position.x, book.position.z).length()
	_ok(clear and absf(_low(book)) < 0.001 and aside < BOOK.z * 0.5 + 0.02 + 0.03,
		"a book moved onto a candle slides aside, clear of it on the floor (%.1f cm from where it was moved, its foot at %.1f cm)"
			% [aside * 100.0, _low(book) * 100.0])
	# control: where it was moved, the candle is through it
	book.position = Vector3.ZERO
	_ok(Geo.within(_outline(book), _outline(candle), -Resting.TOUCH) and _high(candle) > _low(book) + BOOK.y,
		"control: where it was moved, the candle stands through it")
	root.free()
	# one that stays put
	var kept := Node3D.new()
	var c2 := _candle(kept, 0.02, 0.2, Vector3.ZERO)
	var b2 := _box(kept, BOOK, Vector3(0.5, 0.0, 0.0))
	var put := {"node": b2, "place": {"x": -50.0, "stays": true}}
	Resting.rest_set([{"node": c2}, put], kept, FLOOR)
	_ok(Vector2(b2.position.x, b2.position.z).length() < 0.001 and not put.has("slid")
		and Geo.within(_outline(b2), _outline(c2), -Resting.TOUCH),
		"one whose place stays stands where it was moved, through the candle, and slid nothing (%s)" % str(b2.position))
	kept.free()


## Up below what a thing rests on is none; Up is a lift over it, and lowers one stood in the air no further than onto it.
func _check_up() -> void:
	_ok(float(SetPlaces.place_of({"y": -30.0}).get("y", 0.0)) == -30.0
		and float(SetPlaces.place_of({"y": 30.0}).get("y", 0.0)) == 30.0,
		"a place keeps Up below 0 (for what is hung) and above it: 30 cm down keeps -30, 30 cm up keeps 30")
	var root := Node3D.new()
	var book := _box(root, BOOK, Vector3.ZERO)
	var on := _box(root, Vector3.ONE * 0.05, Vector3(0.0, BOOK.y, 0.0))
	var by := _box(root, Vector3.ONE * 0.05, Vector3(0.4, 0.0, 0.0))
	Resting.rest_set([{"node": book}, {"node": on, "place": {"y": -3.0}}, {"node": by, "place": {"y": -10.0, "x": 1.0}}], root,
		FLOOR)
	_ok(absf(_low(on) - BOOK.y) < 0.001 and absf(_low(by)) < 0.001,
		"control: a box resting on a cover 3 cm down stays on it (%.1f cm); one on the floor 10 cm down stays on it (%.1f cm)"
			% [_low(on) * 100.0, _low(by) * 100.0])
	root.free()
	var lift := Node3D.new()
	var b2 := _box(lift, BOOK, Vector3.ZERO)
	var up := _box(lift, Vector3.ONE * 0.05, Vector3(0.0, BOOK.y, 0.0))
	Resting.rest_set([{"node": b2}, {"node": up, "place": {"y": 5.0}}], lift, FLOOR)
	_ok(absf(_low(up) - BOOK.y - 0.05) < 0.001, "control: 5 cm up lifts it 5 cm over the cover (%.1f cm)" % (_low(up) * 100.0))
	lift.free()
	# stood in the air over the cover: lowered by Up below 0, no further than onto it
	for want: Array in [[-10.0, BOOK.y + 0.20], [-50.0, BOOK.y]]:
		var air := Node3D.new()
		var b3 := _box(air, BOOK, Vector3.ZERO)
		var hover := _box(air, Vector3.ONE * 0.05, Vector3(0.0, BOOK.y + 0.30, 0.0))
		var things := [{"node": b3}, {"node": hover, "place": {"y": want[0]}}]
		Resting.rest_set(things, air, FLOOR)
		var e: Dictionary = things[1]
		_ok(absf(_low(hover) - float(want[1])) < 0.001
			and absf(float(e.get("raised", -1.0)) - maxf(0.0, (float(want[1]) - BOOK.y - 0.30) * 100.0 - float(want[0]))) < 0.1
			and absf(float(e.get("low", -1.0)) - (float(want[1]) - BOOK.y) * 100.0) < 0.1,
			"one stood 30 cm over a cover, %d cm down, stands %.1f cm over it (raised %.1f cm, %.1f cm lower it may go)"
				% [int(want[0]), (_low(hover) - BOOK.y) * 100.0, float(e.get("raised", -1.0)), float(e.get("low", -1.0))])
		air.free()


## Four flat boxes, each smaller than the last: the first lies where it is, each other moved from where it lay onto it.
func _check_pile() -> void:
	var sides := [0.2, 0.15, 0.1, 0.06]
	var root := Node3D.new()
	var things: Array = []
	var nodes: Array[Node3D] = []
	for k in sides.size():
		var at := Vector3(0.0, 0.0, 0.0) if k == 0 else Vector3(0.6, 0.0, 0.5 * float(k - 2))
		var n := _box(root, Vector3(sides[k], 0.04, sides[k]), at)
		nodes.append(n)
		things.append({"node": n} if k == 0 else {"node": n, "place": {"x": -at.x * 100.0, "z": -at.z * 100.0}})
	Resting.rest_set(things, root, FLOOR)
	_ok(_piled(nodes), "a pile of four each rests on the one below (feet at %s cm)" % _feet(nodes))
	# control: the same places laid on with no rest - each where it was moved, its foot where it lay
	for k in range(1, nodes.size()):
		nodes[k].position = Vector3.ZERO
	_ok(not _piled(nodes), "control: unrested, the four stand through each other (feet at %s cm)" % _feet(nodes))
	root.free()


## A candle standing on a book; the book moved onto a stand and turned a quarter: the candle on its cover where it went.
func _check_riders() -> void:
	var root := Node3D.new()
	var book := _box(root, BOOK, Vector3.ZERO)
	var candle := _candle(root, 0.025, 0.15, Vector3(0.03, BOOK.y, 0.02))
	var stand := _box(root, Vector3(0.3, 0.08, 0.3), Vector3(0.6, 0.0, 0.0))
	Resting.rest_set([{"node": stand}, {"node": book, "place": {"x": 60.0, "turn": 90.0}}, {"node": candle}], root, FLOOR)
	var cover := 0.08 + BOOK.y
	var off := Vector2(candle.position.x - book.position.x, candle.position.z - book.position.z)
	_ok(absf(_low(book) - 0.08) < 0.001 and absf(_low(candle) - cover) < 0.001 and off.is_equal_approx(Vector2(0.02, -0.03)),
		"a book moved onto a stand and turned: the candle on it goes with it, turned with it, on its cover (%.1f cm; the cover at %.1f cm, %s from its middle)"
			% [_low(candle) * 100.0, cover * 100.0, str(off)])
	root.free()
	# control: the candle handed as the ground itself is never rested, left where it stood
	var still := Node3D.new()
	var b2 := _box(still, BOOK, Vector3.ZERO)
	var c2 := _candle(still, 0.025, 0.15, Vector3(0.03, BOOK.y, 0.02))
	var s2 := _box(still, Vector3(0.3, 0.08, 0.3), Vector3(0.6, 0.0, 0.0))
	Resting.rest_set([{"node": s2}, {"node": b2, "place": {"x": 60.0}}, {"node": c2, "ground": true}], still, FLOOR)
	_ok(absf(_low(c2) - BOOK.y) < 0.001 and c2.position.x < 0.1,
		"control: one never rested stays where it stood, its book gone from under it (%.1f cm up)" % (_low(c2) * 100.0))
	still.free()


## Boxes stood 80 cm up in the air (a microphone on a stand nobody handed): one moved across and 10 cm down, 70 cm up; one
## moved over a column whose top is 2 cm over its foot, on that top; one moved into a column taller than it, aside from it.
func _check_air() -> void:
	var root := Node3D.new()
	var mic := _box(root, Vector3.ONE * 0.06, Vector3(0.0, 0.8, 0.0))
	var low_col := _box(root, Vector3(0.2, 0.82, 0.2), Vector3(0.6, 0.0, 0.0))
	var onto := _box(root, Vector3.ONE * 0.06, Vector3(0.0, 0.8, 0.4))
	var tall_col := _box(root, Vector3(0.2, 1.2, 0.2), Vector3(0.6, 0.0, 1.0))
	var into := _box(root, Vector3.ONE * 0.06, Vector3(0.0, 0.8, 1.0))
	Resting.rest_set([{"node": low_col}, {"node": tall_col}, {"node": mic, "place": {"x": -30.0, "y": -10.0}},
		{"node": onto, "place": {"x": 60.0, "z": -40.0}}, {"node": into, "place": {"x": 60.0}}], root, FLOOR)
	_ok(absf(_low(mic) - 0.7) < 0.001 and absf(mic.position.x + 0.3) < 0.001,
		"a thing in the air moved across and 10 cm down stands 10 cm lower (%.1f cm)" % (_low(mic) * 100.0))
	_ok(absf(_low(onto) - 0.82) < 0.001, "...climbs onto a top over its foot it is moved over (%.1f cm, the top at 82.0 cm)"
		% (_low(onto) * 100.0))
	_ok(absf(_low(into) - 0.8) < 0.001 and not Geo.within(_outline(into), _outline(tall_col), -Resting.TOUCH),
		"...and slides aside from one that rises through it, at its height (%.1f cm, at %s)"
			% [_low(into) * 100.0, str(into.position)])
	root.free()


## A wide box moved 5 cm across while a pole in its way is moved 2 m away after it: where it was moved.
func _check_still_to_rest() -> void:
	var root := Node3D.new()
	var wide := _box(root, Vector3(0.5, 0.3, 0.5), Vector3.ZERO)
	var pole := _box(root, Vector3(0.05, 1.5, 0.05), Vector3(0.0, 0.001, 0.0))
	Resting.rest_set([{"node": wide, "place": {"x": 5.0}}, {"node": pole, "place": {"x": 200.0}}], root, FLOOR)
	_ok(absf(wide.position.x - 0.05) < 0.001 and absf(wide.position.z) < 0.001 and absf(_low(wide)) < 0.001
		and absf(pole.position.x - 2.0) < 0.001,
		"a thing still to rest is in nobody's way: the box stands where it was moved (%s), the pole where it went (%s)"
			% [str(wide.position), str(pole.position)])
	root.free()
	# control: the pole not moved
	var still := Node3D.new()
	var w2 := _box(still, Vector3(0.5, 0.3, 0.5), Vector3.ZERO)
	var p2 := _box(still, Vector3(0.05, 1.5, 0.05), Vector3(0.0, 0.001, 0.0))
	Resting.rest_set([{"node": w2, "place": {"x": 5.0}}, {"node": p2}], still, FLOOR)
	_ok(Vector2(w2.position.x - 0.05, w2.position.z).length() > 0.1,
		"control: the pole not moved, the box slides aside from it (%s)" % str(w2.position))
	still.free()


## A box 1.6 m wide moved over a column, 1.5 m tall and then 30 cm, nowhere within reach clear of it: on the floor where moved.
func _check_nowhere() -> void:
	var root := Node3D.new()
	var slab := _box(root, Vector3(1.6, 0.1, 1.6), Vector3(3.0, 0.0, 0.0))
	var col := _box(root, Vector3(0.1, 1.5, 0.1), Vector3.ZERO)
	Resting.rest_set([{"node": col}, {"node": slab, "place": {"x": -300.0}}], root, FLOOR)
	_ok(absf(_low(slab)) < 0.001 and absf(slab.position.x) < 0.001,
		"a thing with nowhere near to go stays where it was moved, on the floor (%.1f cm up), never lifted onto the column"
			% (_low(slab) * 100.0))
	root.free()
	var low := Node3D.new()
	var s2 := _box(low, Vector3(1.6, 0.1, 1.6), Vector3(3.0, 0.0, 0.0))
	var c2 := _box(low, Vector3(0.1, 0.3, 0.1), Vector3.ZERO)
	Resting.rest_set([{"node": c2}, {"node": s2, "place": {"x": -300.0}}], low, FLOOR)
	_ok(absf(_low(s2)) < 0.001 and absf(s2.position.x) < 0.001,
		"...over a column 30 cm tall too, never climbing onto it (%.1f cm up)" % (_low(s2) * 100.0))
	low.free()
	# control: a narrower one slides aside, clear of it
	var narrow := Node3D.new()
	var s3 := _box(narrow, Vector3(0.3, 0.1, 0.3), Vector3(3.0, 0.0, 0.0))
	var c3 := _box(narrow, Vector3(0.1, 1.5, 0.1), Vector3.ZERO)
	Resting.rest_set([{"node": c3}, {"node": s3, "place": {"x": -300.0}}], narrow, FLOOR)
	_ok(Vector2(s3.position.x, s3.position.z).length() > 0.15 and absf(_low(s3)) < 0.001,
		"control: a narrower one slides aside, clear of the column (%s)" % str(s3.position))
	narrow.free()


## A camera 1.2 m up beside a tripod's head, its foot over none of it: the tripod moved 50 cm across, the camera where it stood.
func _check_apart() -> void:
	var root := Node3D.new()
	var tripod := _box(root, Vector3(0.1, 1.2, 0.1), Vector3.ZERO)
	var cam := _box(root, Vector3(0.4, 0.1, 0.1), Vector3(0.26, 1.2, 0.0))
	Resting.rest_set([{"node": tripod, "place": {"x": 50.0}}, {"node": cam}], root, FLOOR)
	_ok(cam.position.is_equal_approx(Vector3(0.26, 1.2, 0.0)) and absf(tripod.position.x - 0.5) < 0.001,
		"a camera beside a tripod's head stays where it stood as the tripod moves (%s)" % str(cam.position))
	root.free()
	# control: stood on the tripod's head, it goes with it
	var on := Node3D.new()
	var t2 := _box(on, Vector3(0.1, 1.2, 0.1), Vector3.ZERO)
	var c2 := _box(on, Vector3(0.06, 0.1, 0.06), Vector3(0.0, 1.2, 0.0))
	Resting.rest_set([{"node": t2, "place": {"x": 50.0}}, {"node": c2}], on, FLOOR)
	_ok(c2.position.is_equal_approx(Vector3(0.5, 1.2, 0.0)),
		"control: stood on the tripod's head, it goes with it (%s)" % str(c2.position))
	on.free()


## A pen and a journal moved to one spot, the pen handed first and a hair lower: the pen on the journal's cover. And a journal
## moved over a pen lying where none of its foot's points fall: aside, clear of it.
func _check_thin() -> void:
	var journal_size := Vector3(0.16, 0.02, 0.22)
	var pen_size := Vector3(0.14, 0.015, 0.012)
	var root := Node3D.new()
	var pen := _box(root, pen_size, Vector3(-0.4, -0.0001, 0.0))
	var journal := _box(root, journal_size, Vector3(0.4, 0.0, 0.0))
	Resting.rest_set([{"node": pen, "place": {"x": 40.0, "turn": 30.0}}, {"node": journal, "place": {"x": -40.0}}], root, FLOOR)
	_ok(absf(_low(pen) - journal_size.y) < 0.002 and absf(_low(journal)) < 0.001 and absf(pen.position.x) < 0.001
		and absf(journal.position.x) < 0.001,
		"of two things as low moved to one spot the wider rests first: the pen lies on the journal (%.1f cm up), not in it"
			% (_low(pen) * 100.0))
	root.free()
	var bare := Node3D.new()
	var lone := _box(bare, pen_size, Vector3(-0.4, -0.0001, 0.0))
	Resting.rest_set([{"node": lone, "place": {"x": 40.0, "turn": 30.0}}], bare, FLOOR)
	_ok(absf(_low(lone)) < 0.001, "control: with no journal there, the pen lies on the floor (%.1f cm up)" % (_low(lone) * 100.0))
	bare.free()
	var over := Node3D.new()
	var rod := _box(over, pen_size, Vector3(0.0, 0.0, 0.05))
	var j2 := _box(over, journal_size, Vector3(0.5, 0.0, 0.0))
	var put := {"node": j2, "place": {"x": -50.0}}
	Resting.rest_set([{"node": rod}, put], over, FLOOR)
	_ok(put.get("slid") is Vector2 and absf(_low(j2)) < 0.001 and not Geo.within(_outline(j2), _outline(rod), -Resting.TOUCH),
		"a thin thing moved over one its foot's points miss slides aside, clear of it (slid %s)" % str(put.get("slid", "-")))
	over.free()
	var beside := Node3D.new()
	_box(beside, pen_size, Vector3(0.0, 0.0, 0.3))
	var j3 := _box(beside, journal_size, Vector3(0.5, 0.0, 0.0))
	var by := {"node": j3, "place": {"x": -50.0}}
	Resting.rest_set([{"node": beside.get_child(0)}, by], beside, FLOOR)
	_ok(not by.has("slid") and absf(j3.position.x) < 0.001, "control: moved beside the pen, it stands where it was moved")
	beside.free()


## A shape held: read once, moved to where it stands, another once turned.
func _check_held() -> void:
	var root := Node3D.new()
	var candle := _candle(root, 0.03, 0.2, Vector3(0.1, 0.0, 0.0))
	var book := _box(root, BOOK, Vector3(0.5, 0.0, 0.0))
	Resting.rest_set([{"node": candle, "place": {"x": 1.0}}, {"node": book, "place": {"x": -20.0}}], root, FLOOR)
	var shapes := Resting._known.size()
	candle.position = Vector3(0.1, 0.0, 0.0)
	book.position = Vector3(0.5, 0.0, 0.0)
	Resting.rest_set([{"node": candle, "place": {"x": 1.0}}, {"node": book, "place": {"x": -24.0}}], root, FLOOR)
	var moved := Resting._known.size() - shapes
	var held := Resting.shape_of(book, book.transform)
	book.rotation.y = 0.6
	var turned := Resting.shape_of(book, book.transform)
	Resting._known.clear()
	Resting._known_points = 0
	var fresh := Resting.shape_of(book, book.transform)
	book.rotation.y = 0.0
	var straight := Resting.shape_of(book, book.transform)
	_ok(moved == 0 and _same_shape(held, straight) and _same_shape(turned, fresh) and not _same_shape(held, turned),
		"a set rested again reads no shape again (%d), each as it would be read where it stands (control: turned, another)"
			% moved)
	root.free()


static func _same_shape(a: Dictionary, b: Dictionary) -> bool:
	var ta: PackedVector3Array = a["tris"]
	var tb: PackedVector3Array = b["tris"]
	if ta.size() != tb.size() or not is_equal_approx(float(a["low"]), float(b["low"])):
		return false
	for i in ta.size():
		if ta[i].distance_to(tb[i]) > 1e-5:
			return false
	return true


# --- fixtures and measures -----------------------------------------------------------------------------------------------

## A box [param size] across as a thing under [param root], its foot's middle at [param at].
static func _box(root: Node3D, size: Vector3, at: Vector3) -> Node3D:
	var m := BoxMesh.new()
	m.size = size
	return _thing(root, m, size.y, at)


## A candle (a cylinder) [param r] round and [param h] tall under [param root], its foot's middle at [param at].
static func _candle(root: Node3D, r: float, h: float, at: Vector3) -> Node3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 16
	m.rings = 1
	return _thing(root, m, h, at)


static func _thing(root: Node3D, mesh: Mesh, h: float, at: Vector3) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(0.0, h * 0.5, 0.0)
	n.add_child(mi)
	n.position = at
	root.add_child(n)
	return n


static func _low(n: Node3D) -> float:
	return float(Resting.shape_of(n, n.transform)["low"])


static func _high(n: Node3D) -> float:
	return float(Resting.shape_of(n, n.transform)["high"])


static func _outline(n: Node3D) -> PackedVector2Array:
	return Resting.shape_of(n, n.transform)["outline"]


## Whether each of [param nodes] past the first stands on the one before it: its foot on that one's top, its outline within it.
static func _piled(nodes: Array[Node3D]) -> bool:
	for k in range(1, nodes.size()):
		if absf(_low(nodes[k]) - _high(nodes[k - 1])) > 0.001:
			return false
		for q in _outline(nodes[k]):
			if not Geo.has_point(Geo.grown(_outline(nodes[k - 1]), 0.001), q):
				return false
	return true


static func _feet(nodes: Array[Node3D]) -> String:
	return ", ".join(nodes.map(func(n: Node3D) -> String: return "%.1f" % (_low(n) * 100.0)))

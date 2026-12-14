extends "res://tests/unit_ok_case.gd"

## A sheet of threads that hangs and parts (src/motion/woven.gd): a unit of tests/motion/motion_units_check.gd (`--
## --only=woven_unit`)
##
## - hung, it comes to rest below its pins, no tie longer than it may be, and its pins where they were put.
## - threads strained past what they hold part, and not before they may. Control: the same sheet of threads that hold does not.
## - a rip runs along the threads: across where those down hold less, and down where those across do.
## - what parts takes with it what would bridge the rip, and the cells beside it; nothing is counted twice.
## - what comes away lies on the floor. Control: without one it falls on.
## - the same dice weave and tear the same sheet.
## - other kinds of thing: a net held by its corners under a weight, a paper streamer.

const DT := 1.0 / 60.0


func _init() -> void:
	_hangs()
	_tears()
	_runs()
	_parts()
	_floors()
	_same()
	_others()
	print("woven_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv := 3) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _still() -> Breeze:
	var air := Breeze.new(1)
	air.over(Rect2(-1.0, -1.0, 2.0, 2.0), Vector2i(4, 4))
	return air


func _sheet(holds := Vector2(0.15, 0.15), step := 3, sv := 3) -> Woven:
	var w := Woven.new()
	w.lay(16, 12, Vector2(1.0, 0.7), -0.4)
	w.ripple(0.03, 3.0, 0.0)
	for c in range(0, 16, step):
		w.pin(c, 0.1)
	w.tie(_rng(sv), Vector3(0.9, 0.4, 0.1), 0.0, holds, 0.1)
	w.passes = 8
	return w


func _run(w: Woven, seconds: float, air: Breeze, from := 0.0) -> void:
	for i in roundi(seconds / DT):
		w.step(from + float(i + 1) * DT, DT, air)


func _hangs() -> void:
	var w := _sheet()
	var hung := w.places[3]
	_run(w, 8.0, _still())
	var lowest := -9.0
	for p in w.places:
		lowest = maxf(lowest, p.y)
	_ok(lowest > 0.25 and lowest < 0.5 and w.places[3].is_equal_approx(hung),
		"hung, it comes to rest under its pins, which stay (its foot at %.2f)" % lowest)
	var longest := 0.0
	for k in w.ties():
		longest = maxf(longest, w.places[w._from[k]].distance_to(w.places[w._to[k]]) / w._length[k])
	_ok(longest < w.longest + 0.1, "no tie is longer than it may be (%.2f)" % longest)
	_ok(w.cells.size() == 15 * 11, "...and it is whole")


func _tears() -> void:
	var weak := _sheet(Vector2(0.01, 0.01), 5)
	weak.gravity = 6.0
	weak.tears_after = 1.0
	_run(weak, 0.9, _still())
	_ok(weak.cells.size() == 15 * 11, "it does not part before it may, however strained")
	_run(weak, 3.0, _still(), 0.9)
	_ok(weak.cells.size() < 15 * 11 - 3, "threads strained past what they hold part (%d of 165 cells left)" % weak.cells.size())
	var strong := _sheet(Vector2(10.0, 10.0), 5)
	strong.gravity = 6.0
	strong.tears_after = 1.0
	_run(strong, 4.0, _still())
	_ok(strong.cells.size() == 15 * 11, "control: threads that hold do not")


## How far what has parted reaches across and down, in threads.
func _reach(w: Woven) -> Vector2i:
	var rect := Rect2i()
	var any := false
	for r in w.rows - 1:
		for c in w.columns - 1:
			if not w.cells.has(r * (w.columns - 1) + c):
				rect = rect.expand(Vector2i(c, r)) if any else Rect2i(c, r, 0, 0)
				any = true
	return rect.size + Vector2i.ONE


func _runs() -> void:
	# one thread cut in the middle, and a load that strains only those of one way
	var wide := _cut(false)
	var tall := _cut(true)
	_ok(wide.x >= wide.y * 2 and wide.x > 4, "pulled down, a cut runs across (%s)" % wide)
	_ok(tall.y >= tall.x * 2 and tall.y > 4, "pulled to the sides, it runs down (%s)" % tall)


func _cut(sides: bool) -> Vector2i:
	var w := Woven.new()
	w.lay(16, 16, Vector2(1.0, 1.0), -0.5)
	for i in 16:
		w.pin(i * 16 if sides else i, 0.0)
		w.pin(i * 16 + 15 if sides else 240 + i, 0.0)
	w.tie(_rng(), Vector3(0.9, 0.4, 0.1), 0.0, Vector2(0.10, 0.10), 0.05)
	w.gravity = 0.0
	w.tears_after = 0.0
	w.damage_rate = 30.0
	w.runs_on = 0.9
	w.passes = 12
	for i in w.pins.size():       # drawn apart, to well under what the threads hold
		w._hung[i] *= Vector3(1.06, 1.0, 1.0) if sides else Vector3(1.0, 1.06, 1.0)
	w.part(w.across(7, 7) if sides else w.down(7, 7))
	_run(w, 1.0, _still())
	return _reach(w)


func _parts() -> void:
	var w := _sheet()
	var had := w.ties()
	w.part(w.across(5, 6))
	_ok(w.ties() == had - 4, "a thread takes with it the two diagonals and the long tie that would bridge the rip")
	w.part(w.across(5, 6))
	_ok(w.ties() == had - 4, "...once")
	_ok(not w.whole(w.across(5, 6)) and w.whole(w.across(5, 7)) and w.across(5, 15) == -1 and not w.whole(-1),
		"it is gone, its neighbor whole, and there is none off the sheet")
	w._find_cells()
	_ok(w.cells.size() == 15 * 11 - 2, "the cells on both sides of it are open")
	for thread in w._first_square:
		w.part(thread)
	var odd := 0
	for k in w.ties():
		odd += 0 if w._where[w._name[k]] == k else 1
	w._find_cells()
	_ok(w.ties() == 0 and odd == 0 and w.cells.is_empty(), "every thread parted, nothing is left of it")
	_run(w, 1.0, _still())
	_ok(is_finite(w.places[100].y), "...and its points fall")


func _floors() -> void:
	var lows := PackedFloat32Array()
	for at: float in [0.45, INF]:
		var w := _sheet()
		w.floor_at = at
		for c in 16:
			w.part(w.down(4, c))
		_run(w, 3.0, _still())
		var low := -9.0
		for p in w.places:
			low = maxf(low, p.y)
		lows.append(low)
	_ok(lows[0] < 0.46 and lows[1] > 1.0, "what comes away lies on the floor; control: without one it falls on (%s)" % lows)


func _same() -> void:
	var sheets: Array[Woven] = []
	for sv: int in [5, 5, 6]:
		var w := _sheet(Vector2(0.02, 0.02), 5, sv)
		w.gravity = 4.0
		w.tears_after = 0.2
		_run(w, 2.0, _still())
		sheets.append(w)
	_ok(sheets[0].places == sheets[1].places and sheets[0].cells == sheets[1].cells and sheets[0].places != sheets[2].places,
		"the same dice weave and tear the same sheet, others another")


func _others() -> void:
	# a net held by its corners, seen from under it, with a weight on its middle
	var net := Woven.new()
	net.lay(9, 9, Vector2(1.0, 1.0), -0.5)
	for node: int in [0, 8, 72, 80]:
		net.pin(node)
	net.tie(_rng(), Vector3(1.0, 0.1, 0.0), -0.1, Vector2(9.0, 9.0), 0.0)
	net.gravity = 0.0
	net.passes = 10
	var air := _still()
	for i in 240:
		net._was[40] -= Vector3(0.0, 0.0, 0.004)      # a weight on its middle point
		net.step(float(i) * DT, DT, air)
	_ok(net.places[40].z > 0.1 and net.places[40].z > net.places[4].z + 0.1 and net.cells.size() == 64,
		"a net held by its corners bellies under a weight (%.2f in the middle, %.2f at an edge)"
		% [net.places[40].z, net.places[4].z])
	# a paper streamer tied by one end, three points wide, in a wind from the left
	var streamer := Woven.new()
	streamer.lay(3, 24, Vector2(0.04, 0.9), -0.3)
	for c in 3:
		streamer.pin(c)
	streamer.tie(_rng(), Vector3(1.0, 0.6, 0.3), 0.0, Vector2(9.0, 9.0), 0.0)
	streamer.gravity = 0.1
	streamer.mass = 0.3
	streamer.keeps = 0.97
	var wind := Breeze.new(2, 1.0, 0.1)
	wind.over(Rect2(-1.0, -1.0, 2.0, 2.0), Vector2i(6, 6))
	wind.to_blow = 0.5
	wind.way = Vector2(2.0, 0.0)
	_run(streamer, 4.0, wind)
	_ok(streamer.places[70].x > 0.5, "a paper streamer tied by one end stands out downwind (its free end at %s)"
		% streamer.places[70])

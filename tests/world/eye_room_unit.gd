extends "res://tests/unit_ok_case.gd"

## A camera led round what stands ([EyeRoom]): a unit of tests/world/world_units_check.gd (`-- --only=eye_room_unit`)
##
## - a way straight through a row of houses and a tower is led clear of all of them, on one side of each, with no leap (controls:
##   as written it goes through them; put out of each by the shortest way, a frame at a time, it leaps).
## - a way with nothing near it is left exactly as it is, and so is one already led clear.
## - a wall too long to go round is gone over, land under it is kept off, and the shot a dissolve fades away goes on as it was
##   led.

const LONG := 12.0
const FPS := 24.0


func _init() -> void:
	var boxes := EyeRoom.Boxes.new()
	# (a lane of houses its way wanders into, first of the one side, then of the other; then a tower square across it)
	for i in 6:
		boxes.add(Vector3(-0.8 + i * 0.16, 0.0, 0.02), Vector3(-0.68 + i * 0.16, 0.1, 0.14))
		boxes.add(Vector3(-0.8 + i * 0.16, 0.0, -0.16), Vector3(-0.68 + i * 0.16, 0.1, -0.05))
	boxes.add(Vector3(0.5, 0.0, -0.05), Vector3(0.6, 0.6, 0.06))
	var way := func(t: float, _i: int) -> EyeShot:
		var x := lerpf(-1.7, 1.3, t / LONG)
		return EyeShot.of(Vector3(x, 0.06, 0.05 * sin(x * 7.0)), Vector3(3.0, 0.05, 0.0), 50.0, 0.0)
	var spans := PackedVector2Array([Vector2(0.0, LONG)])
	var room := EyeRoom.planned(spans, way, boxes)
	var as_written := _walked(way, func(_t: float) -> Vector3: return Vector3.ZERO, boxes)
	var led := _walked(way, room.at, boxes)
	_ok(led[0] == 0, "led, it is in nothing and close to nothing (%d frames)" % led[0])
	_ok(as_written[0] > 20, "control: as it is written it goes through them (%d frames)" % as_written[0])
	_ok(led[1] < as_written[1] * 2.5, "...with no leap: at most %.4f m a frame, %.4f as written" % [led[1], as_written[1]])
	var put_out := _walked(way, func(t: float) -> Vector3: return _shortest((way.call(t, 0) as EyeShot).eye, boxes), boxes)
	_ok(put_out[1] > as_written[1] * 4.0, "control: put out of each by the shortest way it leaps (%.4f m)" % put_out[1])
	_ok(room.at(0.0).length() < 1e-4 and room.at(LONG).length() < 0.02, "it sets out and ends where it is written (%s, %s)"
		% [room.at(0.0), room.at(LONG)])

	var high := func(t: float, i: int) -> EyeShot:
		var s: EyeShot = way.call(t, i)
		s.eye.y += 2.0
		return s
	_ok(EyeRoom.planned(spans, high, boxes).runs[0].by.is_empty(), "a way with nothing near it is left alone")
	var clear := func(t: float, i: int) -> EyeShot:
		var s: EyeShot = way.call(t, i)
		s.cleared = true
		return s
	_ok(EyeRoom.planned(spans, clear, boxes).runs[0].by.is_empty(), "...and one that was led clear already")

	var wall := EyeRoom.Boxes.of(PackedVector3Array([Vector3(-0.05, 0.0, -4.0)]), PackedVector3Array([Vector3(0.05, 0.2, 4.0)]))
	var over := EyeRoom.planned(spans, way, wall)
	var gone := _walked(way, over.at, wall)
	var top := 0.0
	for k in int(LONG * FPS):
		top = maxf(top, over.at(k / FPS).y)
	_ok(gone[0] == 0 and top > 0.14, "a wall with no end is gone over (%d frames in it, %.2f m up)" % [gone[0], top])

	# (cut at 6 s by a dissolve of 2 s: the first stretch goes on to 8 s under the second)
	var two := PackedVector2Array([Vector2(0.0, 8.0), Vector2(6.0, LONG)])
	var melt := EyeRoom.planned(two, func(t: float, i: int) -> EyeShot:
		return way.call(t, i) if i == 0 else high.call(t, i), boxes)
	_ok(melt.at(7.0) == Vector3.ZERO and melt.at(7.0, true) == melt.runs[0].at(7.0) and melt.at(3.0).length() > 0.005,
		"the shot fading away goes on as it was led, the one over it by its own way (%s, %s)"
			% [melt.at(7.0), melt.at(7.0, true)])

	var land := Landform.of({"shape": "hills", "height": 60.0, "size": 120.0, "rise": 0.0, "flat": 1.0, "reach": 300.0}, 5)
	var low := 0
	var under := 0
	var kept := EyeRoom.planned(spans, way, EyeRoom.Boxes.new(), land)
	for k in int(LONG * FPS):
		var p: Vector3 = (way.call(k / FPS, 0) as EyeShot).eye
		under += int(p.y < land.height_at(p.x * 100.0, p.z * 100.0) * 0.01)
		p += kept.at(k / FPS)
		low += int(p.y < land.height_at(p.x * 100.0, p.z * 100.0) * 0.01)
	_ok(low == 0 and under > 0, "a hill on its way is gone round or over (%d frames in it; control: %d as written)"
		% [low, under])
	quit(1 if _fails > 0 else 0)


# `[frames in or close to something, the farthest it goes in a frame (m)]` of `way` led aside by `by`.
func _walked(way: Callable, by: Callable, boxes: EyeRoom.Boxes) -> Array:
	var inside := 0
	var most := 0.0
	var was := Vector3.ZERO
	for k in int(LONG * FPS):
		var t := k / FPS
		var p := (way.call(t, 0) as EyeShot).eye + (by.call(t) as Vector3)
		inside += int(boxes.holds(p, EyeRoom.LEAST * 0.7))
		if k > 0:
			most = maxf(most, p.distance_to(was))
		was = p
	return [inside, most]


# The shortest way out of whatever box `p` is in.
func _shortest(p: Vector3, boxes: EyeRoom.Boxes) -> Vector3:
	var r := EyeRoom.LEAST
	for i in boxes.near(p, r, p.y - r):
		var lo := boxes.lows[i] - Vector3.ONE * r
		var hi := boxes.highs[i] + Vector3.ONE * r
		var best := Vector3(lo.x - p.x, 0, 0)
		for w: Vector3 in [Vector3(hi.x - p.x, 0, 0), Vector3(0, hi.y - p.y, 0), Vector3(0, 0, lo.z - p.z),
			Vector3(0, 0, hi.z - p.z)]:
			if w.length() < best.length():
				best = w
		return best
	return Vector3.ZERO

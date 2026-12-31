extends "res://tests/unit_ok_case.gd"

## What lives in a place heard from where its camera is (src/world/earshot.gd): a unit of tests/world/world_units_check.gd
## (`-- --only=earshot_unit`)
##
## - A body on the camera's right is louder in the right ear, and crosses to the left as the camera comes round it (control: the
##   same body ahead, the same in both).
## - Low among them insects are heard, high over them hardly, far up not at all; a bird carries further than a cricket.
## - Across a cut nothing jumps: from one moment to the next no body's loudness changes by more than a little, and the way gone
##   from is heard no more once it is over (control: with no hand-over it does jump).
## - Along a long way bodies are met all the way, each moved only where it is out of hearing.
## - A world whose camera is not known ahead, or a show of no known length, has none (control: one seen by its ways has).
## - A bed made with it is silent of insects high up and sounds low down, and is the same each time.

const LONG := 100.0


func _init() -> void:
	_sides()
	_heights()
	_cuts()
	_along()
	_none()
	_bed()
	print("earshot_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _way(key: String, from: float, path: Array, look: Array = [], glide := 2.5) -> Dictionary:
	return {"key": key, "from": from, "path": path, "look": look, "glide": glide}


func _file(ways: Array) -> Dictionary:
	return {"distributions": [], "world": {"passes": {"only": true, "ways": ways}}}


func _ear(ways: Array) -> Earshot:
	return Earshot.of(_file(ways), 7, LONG)


func _sum(e: Earshot, t: float, sort: String, many := 24) -> float:
	var p := 0.0
	for b in many:
		p += e.heard(t, sort, "them", b).ears.length_squared()
	return sqrt(p)


func _sides() -> void:
	var e := _ear([_way("one", 0.0, [[0, 2, 0], [0, 2, -60]])])
	var right := 0
	var told := 0
	for b in 24:
		var at := e.spot(0, 0.0, "insects", "them", b)
		var h := e.heard(0.0, "insects", "them", b)
		if at.z > -0.02 or h.ears.length() < 0.01:
			continue
		told += 1
		right += 1 if (at.x > 0.0) == (h.ears.y > h.ears.x) else 0
	_ok(told > 5 and right == told, "what is on the right is heard on the right (%d of %d)" % [right, told])
	var there := _ear([_way("there", 0.0, [[0, 2, 0], [0, 2, -60]], [0, 2, -900])])
	var back := _ear([_way("back", 0.0, [[0, 2, 0], [0, 2, -60]], [0, 2, 900])])
	var a := there.heard(0.0, "insects", "them", 1).ears
	var b := back.heard(0.0, "insects", "them", 1).ears
	_ok((a.x > a.y) != (b.x > b.y), "looking the other way it is in the other ear (%s, %s)" % [a, b])


func _heights() -> void:
	var at := func(y: float, sort: String) -> float: return _sum(_ear([_way("w", 0.0, [[0, y, 0], [0, y, -60]])]), 20.0, sort)
	var low: float = at.call(2.0, "insects")
	_ok(low > 0.5, "insects are heard among them (%.2f)" % low)
	_ok(at.call(130.0, "insects") < low * 0.4, "...hardly from a hundred and thirty meters up")
	_ok(at.call(240.0, "insects") == 0.0 and at.call(240.0, "small") > 0.0,
		"...not from two hundred and forty, where a bird still is")
	_ok(at.call(500.0, "small") == 0.0, "...which is not from five hundred")


func _cuts() -> void:
	var ways := func(glide: float) -> Array:
		return [_way("low", 0.0, [[0, 2, 0], [0, 2, -60]], [], glide), _way("high", 0.5, [[5000, 400, 0], [5000, 400, -60]])]
	var e := _ear(ways.call(0.0))
	var most := 0.0
	for i in 200:
		for b in 8:
			most = maxf(most, absf(e.heard(49.0 + i * 0.02, "insects", "them", b).ears.x
				- e.heard(49.02 + i * 0.02, "insects", "them", b).ears.x))
	_ok(most < 0.06, "a cut is crossed, never jumped (%.3f at most in a fiftieth of a second)" % most)
	var before := _sum(e, 49.9, "insects")
	_ok(before > 0.3 and _sum(e, 50.0 + Earshot.CUT, "insects") < 1e-6, "THE CONTROL: the two are not alike (%.2f and nothing)"
		% before)
	_ok(_sum(_ear(ways.call(4.0)), 52.0, "insects") > 0.1, "a slow dissolve takes as long to be heard")


func _along() -> void:
	var e := _ear([_way("long", 0.0, [[0, 3, 0], [0, 3, -2400]])])
	var least := INF
	var hops := 0
	var loud := 0
	for i in 1000:
		var t := i * 0.1
		least = minf(least, _sum(e, t, "insects"))
		for b in 24:
			var x := Passes.eased(t / LONG)
			if e.spot(0, x, "insects", "them", b).distance_to(e.spot(0, Passes.eased((t + 0.1) / LONG), "insects", "them", b)) \
				> 0.1:
				hops += 1
				loud += 1 if maxf(e.heard(t, "insects", "them", b).ears.x, e.heard(t + 0.1, "insects", "them", b).ears.x) \
					> 0.005 else 0
	_ok(least > 0.1, "a long way is never out of hearing of them all (%.2f at least)" % least)
	_ok(hops > 20 and loud == 0, "each is moved only where it is not heard (%d moves, %d heard)" % [hops, loud])


func _none() -> void:
	var ways := [_way("one", 0.0, [[0, 2, 0], [0, 2, -60]])]
	_ok(Earshot.of(_file(ways), 7, LONG) != null, "a world seen by its ways has it")
	_ok(Earshot.of(_file(ways), 7, 0.0) == null, "...and none in a show of no known length")
	var among := _file(ways)
	among["world"]["passes"]["only"] = false
	_ok(Earshot.of(among, 7, LONG) == null and Earshot.of({"distributions": []}, 7, LONG) == null,
		"none where other cameras take turns")
	var two := _file(ways + [_way("two", 0.5, [[0, 2, 0], [60, 2, 0]])])
	var as_set := Earshot.of(two, 7, LONG, {"two": {"over": 6.0}})
	_ok(is_equal_approx(as_set.ways[0].glide, 6.0) and is_equal_approx(Earshot.of(two, 7, LONG).ways[0].glide, 2.5)
		and as_set.key != Earshot.of(two, 7, LONG).key, "a shot a hand brings in more slowly is heard so")
	_ok(_ear([{"key": "s", "street": [0, 0]}]) == null, "none down a street, whose line is not known here")


func _bed() -> void:
	var sound := Soundscape.sanitize({"insects": {"kind": "crickets", "strength": 0.6, "amount": 0.8, "rests": 0.0},
		"creatures": [{"name": "birds", "size": 0.1, "calls": ["chirp"], "count": 4, "rate": 30, "near": 0.5,
			"awake": [0.8, 0.8]}]})
	var e := _ear([_way("low", 0.0, [[0, 2, 0], [0, 2, -60]]), _way("high", 0.5, [[0, 900, 0], [0, 900, -60]])])
	var said := func(t0: float, from: Earshot) -> PackedVector2Array:
		return Soundscape.new(sound, {}, 3, 16000, t0, {}, from).render(16000 * 4)
	var loud := func(s: PackedVector2Array) -> float:
		var p := 0.0
		for v in s:
			p += v.length_squared()
		return sqrt(p / s.size())
	var low: PackedVector2Array = said.call(20.0, e)
	_ok(loud.call(low) > 1e-4, "heard low down (%.5f)" % loud.call(low))
	_ok(loud.call(said.call(70.0, e)) < 1e-7 and loud.call(said.call(70.0, null)) > 1e-4,
		"nothing high up (control: without it, as ever)")
	_ok(low == said.call(20.0, e), "the same each time")

extends "res://tests/unit_ok_case.gd"

## Traffic on a road (src/world/traffic.gd): a unit of tests/world/world_units_check.gd (`-- --only=traffic_unit`)
##
## - One quicker than what is ahead comes up behind it, slows there, and passes it (control: one that never passes is behind it to
##   the end, and as slow).
## - Nobody is ever run through: no two overlap, along and across at once, whichever way each goes (control: the same with none
##   minding another do).
## - One passing over the middle of a road waits while others come the other way.
## - One that steers goes from side to side in long arcs, within the room it has, and still meets nobody (control: one that does
##   not keeps to its line).
## - Pure: the same numbers give the same ways (control: another seed others).
## - What is kept is gone between smoothly: no step's pace jumps.

const LONG := 900.0


func _goer(way: int, dir: float, from: float, pace: float, keeps: float, who: int, half := 0.5, long := 2.2) -> Traffic.Goer:
	var g := Traffic.Goer.new()
	g.way = way
	g.dir = dir
	g.from = from
	g.pace = pace
	g.keeps = keeps
	g.seed = who
	g.half = half
	g.long = long
	return g


func _busy(minds := true) -> Array[Traffic.Goer]:
	var out: Array[Traffic.Goer] = []
	for k in 24:
		var slow := k % 6 == 0
		var dir := 1.0 if k % 2 == 0 else -1.0
		out.append(_goer(0, dir, 30.0 * k + 4.0 * (k % 5), 1.1 if slow else 2.6 + 0.12 * (k % 7), 1.3 if slow else 0.7, k,
			0.8 if slow else 0.45, 3.0 if slow else 2.0))
		out[-1].passes = not slow
		if not minds:
			out[-1].way = k
	return out


# How many moments two of `all` are in one place.
func _meets(all: Array[Traffic.Goer]) -> int:
	var out := 0
	for n in int(Traffic.LASTS):
		var at: Array[Vector4] = []
		for g in all:
			at.append(Traffic.at(g, float(n)))
		for i in all.size():
			for j in range(i + 1, all.size()):
				var a := all[i]
				var b := all[j]
				var da := a.from + a.dir * at[i].x
				var db := b.from + b.dir * at[j].x
				var off := absf(fposmod(da - db + LONG * 0.5, LONG) - LONG * 0.5)
				if off < (a.long + b.long) * 0.5 - 0.1 and absf(at[i].z * a.dir - at[j].z * b.dir) < a.half + b.half - 0.05:
					out += 1
	return out


func _init() -> void:
	var lengths := PackedFloat32Array([LONG])
	var two: Array[Traffic.Goer] = [_goer(0, 1.0, 0.0, 3.2, 0.7, 1), _goer(0, 1.0, 25.0, 1.0, 1.3, 2, 0.8, 3.0)]
	Traffic.work(two, lengths, 7)
	var slowest := INF
	for p in two[0].told:
		slowest = minf(slowest, p.y)
	var ahead := two[0].told[-1].x - two[1].told[-1].x - 25.0
	_ok(slowest < 2.2, "it slows behind what is slower: %.2f" % slowest)
	_ok(ahead > 100.0, "and passes it: %.1f ahead at the end" % ahead)
	var kept: Array[Traffic.Goer] = [_goer(0, 1.0, 0.0, 3.2, 0.7, 1), _goer(0, 1.0, 25.0, 1.0, 1.3, 2, 0.8, 3.0)]
	kept[0].passes = false
	Traffic.work(kept, lengths, 7)
	_ok(kept[0].told[-1].x < kept[1].told[-1].x + 25.0 and kept[0].told[-1].y < 1.5,
		"CONTROL: one that never passes stays behind")

	var busy := _busy()
	Traffic.work(busy, lengths, 3)
	_ok(_meets(busy) == 0, "nobody is run through: %d moments" % _meets(busy))
	var blind := _busy(false)
	var each := PackedFloat32Array()
	each.resize(24)
	each.fill(LONG)
	Traffic.work(blind, each, 3)
	_ok(_meets(blind) > 0, "CONTROL: none minding another, they are")
	var passed := 0
	for g in busy:
		for p in g.told:
			passed += 1 if p.z < g.keeps - 0.5 else 0
	_ok(passed > 10, "some pull out to pass: %d moments" % passed)

	var again := _busy()
	Traffic.work(again, lengths, 3)
	var other := _busy()
	Traffic.work(other, lengths, 4)
	_ok(range(busy.size()).all(func(k: int) -> bool: return busy[k].told == again[k].told), "the same numbers, the same ways")
	_ok(not range(busy.size()).all(func(k: int) -> bool: return busy[k].told == other[k].told), "CONTROL: another seed, others")
	var jump := 0.0
	for g in busy:
		for n in 400:
			jump = maxf(jump,
				absf(Traffic.at(g, n * 0.1 + 0.1).x - 2.0 * Traffic.at(g, n * 0.1).x + Traffic.at(g, maxf(n * 0.1 - 0.1, 0.0)).x)
				if n > 0 else 0.0)
	_ok(jump < 0.09, "no pace jumps: %.3f cm" % jump)
	_steered(lengths)
	_wide_met(lengths)
	quit(1 if _fails > 0 else 0)


# Drivers who steer by points: to one side and the other, in long arcs, within their road, meeting nobody (controls: one that does
# not steer keeps to its line; one that takes back all of how far off it is changes sides oftener than one that takes back
# little).
func _steered(lengths: PackedFloat32Array) -> void:
	var how := {"ahead": Vector2(18.0, 45.0), "drifts": 0.5, "corrects": 0.45, "surges": 0.12}
	var all := _busy()
	for g in all:
		g.steers = how
		g.outer = g.keeps + 0.3
	Traffic.work(all, lengths, 3)
	_ok(_meets(all) == 0, "steered, nobody is run through: %d moments" % _meets(all))
	var line := _goer(0, 1.0, 0.0, 3.0, 0.7, 5)
	var by := _goer(0, 1.0, 0.0, 3.0, 0.7, 5)
	by.steers = how
	by.outer = 1.0
	var two: Array[Traffic.Goer] = [line]
	Traffic.work(two, lengths, 3)
	two = [by]
	Traffic.work(two, lengths, 3)
	var a := _span(line)
	var b := _span(by)
	_ok(b.y - b.x > 0.35 and b.y - b.x > (a.y - a.x) * 2.0, "one that steers drifts %.2f cm, one that does not %.2f"
		% [b.y - b.x, a.y - a.x])
	_ok(b.y <= 1.02 and b.x >= 0.7 - 0.52, "never out of its room (%.2f to %.2f)" % [b.x, b.y])
	var bend := 0.0
	for n in range(1, by.told.size()):
		bend = maxf(bend, absf(by.told[n].w - by.told[n - 1].w))
	_ok(bend < 0.12, "in long arcs, with no jerk of the wheel (%.3f)" % bend)
	var turns := PackedInt32Array()
	for back: float in [0.08, 1.0]:
		var g := _goer(0, 1.0, 0.0, 3.0, 0.7, 5)
		g.steers = how.merged({"corrects": back}, true)
		g.outer = 1.2
		g.minds = false
		two = [g]
		Traffic.work(two, lengths, 3)
		var crossed := 0
		for n in range(1, g.told.size()):
			crossed += 1 if (g.told[n].z - g.keeps) * (g.told[n - 1].z - g.keeps) < 0.0 else 0
		turns.append(crossed)
	_ok(turns[1] > turns[0], "the more it corrects the oftener it crosses its line (%s)" % [turns])


func _span(g: Traffic.Goer) -> Vector2:
	var out := Vector2(INF, -INF)
	for p in g.told:
		out = Vector2(minf(out.x, p.z), maxf(out.y, p.z))
	return out


# A walker wide enough to stand over the middle, steered from side to side, and cars coming at it the other way.
func _wide_met(lengths: PackedFloat32Array) -> void:
	var how := {"ahead": Vector2(18.0, 45.0), "drifts": 0.9, "corrects": 0.45, "surges": 0.12}
	var made := func(minds: bool) -> Array[Traffic.Goer]:
		var all: Array[Traffic.Goer] = []
		var walker := _goer(0, 1.0, 0.0, 1.4, 1.0, 1, 1.15, 2.6)
		walker.steers = how
		walker.outer = 2.2
		all.append(walker)
		for k in 6:
			var car := _goer(0, -1.0, 140.0 * k + 60.0, 2.8, 0.9, 10 + k, 0.5, 2.2)
			car.outer = 2.2
			all.append(car)
		for g in all:
			g.minds = minds
			if not minds:
				g.way = g.seed
		return all
	var blind: Array[Traffic.Goer] = made.call(false)
	var each := PackedFloat32Array()
	each.resize(20)
	each.fill(LONG)
	Traffic.work(blind, each, 3)
	for g in blind:
		g.way = 0
	_ok(_meets(blind) > 0, "control: minding nobody, the walker's legs go through the cars coming (%d moments)" % _meets(blind))
	var seeing: Array[Traffic.Goer] = made.call(true)
	Traffic.work(seeing, lengths, 3)
	_ok(_meets(seeing) == 0, "a walker over the middle and the cars coming at it each keep to their side, or wait: %d moments"
		% _meets(seeing))

extends "res://tests/unit_ok_case.gd"

## The `strands` layer (src/layers/strands.gd) and the [Filament]s it grows:
##   a unit of tests/layers/layers_units_check.gd (`-- --only=strands_unit`)
##
## - cycle: it opens with the strands it is told to start with, sprouts the rest, and each grows full, draws back and grows
##   again; told to branch, some start off another strand. Controls: told no laterals, every one starts at its own place; a
##   strand that stands never draws back.
## - strike: dark in silence, struck once the music plays, never longer than its gap with none lit, dark again after it but for
##   kept channels. Control: told to keep none, none is left.
## - aim: at a point, every strand sets off within its stray of it, one from far off starting outside the frame; along, every one
##   runs the one way. Control: round about, they do not.
## - pull: strands lean toward a light and away from a dark pool. Control: aimed round about, they do not turn.
## - a path: what it is revealed to is what a place on it is found within, and the same seed grows the same path.

const DT := 1.0 / 30.0
const Strands := preload("res://src/layers/strands.gd")


func _init() -> void:
	_cycle()
	_strike()
	_aim()
	_pull()
	_path()
	print("strands_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _layer(told: Dictionary, sv := 5) -> Strands:
	return Strands.new(_rng(sv), told)


func _music(loud: float, i: int) -> AudioFeatures:
	var f := AudioFeatures.new()
	f.energy = loud
	f.bass = loud
	f.beat = 1.0 if loud > 0.0 and i % 30 == 0 else 0.0
	return f


func _play(l: Strands, secs: float, loud: float, each := Callable()) -> void:
	for i in int(secs / DT):
		l.update(_music(loud, i), DT, Vector2(0.9, 0.55))
		if each.is_valid():
			each.call(l)


func _cycle() -> void:
	var told := {"count": 9, "start": 2, "every": 0.5, "pace": 1.0, "hold": [0.2, 0.4], "across": [0.0, 0.0], "down": [0.0, 0.0],
		"opened": [0.0, 0.2], "fades": 1.0, "lateral": 1.0}
	var l := _layer(told)
	_ok(l._strands.size() == 2, "it opens with the two it is told to start with (%d)" % l._strands.size())
	var seen := {}
	_play(l, 20.0, 0.5, func(x: Strands) -> void:
		for s in x._strands:
			seen[s.state] = true)
	_ok(l._strands.size() == 9, "...and sprouts the rest (%d of 9)" % l._strands.size())
	_ok(seen.has(Strands.FULL) and seen.has(Strands.FADE) and seen.has(Strands.GROW), "each grows full, fades and grows again")
	_ok(_away(l) > 0, "one that grows again starts off another (%d of 9)" % _away(l))
	var own := _layer(told.merged({"lateral": 0.0}, true))
	_play(own, 20.0, 0.5)
	_ok(_away(own) == 0, "control: told no laterals, each starts at its own place")
	var drawn := {}
	_play(_layer(told.merged({"fades": 0.0}, true)), 20.0, 0.5, func(x: Strands) -> void:
		for s in x._strands:
			drawn[s.state] = true)
	_ok(drawn.has(Strands.BACK) and not drawn.has(Strands.FADE), "told never to fade, it draws back instead")
	var stood := _layer(told.merged({"life": "stand"}, true))
	_play(stood, 20.0, 0.5)
	_ok(stood._strands.all(func(s: Variant) -> bool: return s.state == Strands.FULL and s.grown == 1.0),
		"control: one that stands stays full")


func _away(l: Strands) -> int:
	var n := 0
	for s in l._strands:
		n += 1 if s.root.length() > 0.001 else 0
	return n


func _lit(l: Strands) -> int:
	var n := 0
	for s in l._strands:
		n += 1 if s.state != Strands.DARK else 0
	return n


func _strike() -> void:
	var told := {"form": "lightning", "life": "strike", "count": 8, "pace": 2.0, "gap": 1.0, "kept": 0.5}
	var l := _layer(told, 0)
	_play(l, 6.0, 0.0)
	_ok(_lit(l) == 0, "silence strikes nothing")
	_play(l, 12.0, 0.5)
	_ok(_lit(l) > 0, "the music strikes")
	_play(l, 12.0, 0.0)
	var kept := 0
	for s in l._strands:
		kept += 1 if s.rest > 0.0 else 0
	_ok(kept > 0 and _lit(l) > 0 and _lit(l) <= kept, "after it only kept channels glow (%d lit, %d kept)" % [_lit(l), kept])
	_ok(kept < 8, "...which are some of them")
	var none := _layer(told.merged({"kept": 0.0}, true), 0)
	var dark := [0.0, 0.0]         # how long none has been lit, and the longest
	_play(none, 12.0, 0.5, func(x: Strands) -> void:
		dark[0] = dark[0] + DT if _lit(x) == 0 else 0.0
		dark[1] = maxf(dark[1], dark[0]))
	_ok(float(dark[1]) < 1.0, "while it plays none is lit for no longer than %.2f s" % dark[1])
	_play(none, 12.0, 0.0)
	_ok(_lit(none) == 0, "control: told to keep none, none is left")


func _aim() -> void:
	var at := Vector2(0.3, 0.2)
	var told := {"count": 30, "aim": "point", "at": [0.3, 0.2], "stray": 10.0, "far": 0.5, "far_out": [1.5, 2.0]}
	_ok(_most_off(_layer(told), at) <= deg_to_rad(10.01), "aimed at a point, every strand sets off toward it")
	_ok(_most_off(_layer(told.merged({"aim": "round", "far": 0.0}, true)), at) > 1.0, "control: round about, they do not")
	var far := 0
	var out := true
	for s in _layer(told)._strands:
		if s.reach > 1.0:
			far += 1
			var d := s.root.distance_to(at)
			out = out and d > 1.49 and d < 2.01
	_ok(far > 5 and far < 25 and out, "half start from far off (%d of 30)" % far)
	var one_way := true
	for s in _layer(told.merged({"aim": "along", "heading": 90.0}, true))._strands:
		one_way = one_way and absf(angle_difference(s.base, PI / 2.0)) <= deg_to_rad(10.01) \
			and (s.reach == 1.0 or s.root.y < -1.2)
	_ok(one_way, "along, each runs the one way, one from far off from behind it")


func _most_off(l: Strands, at: Vector2) -> float:
	var most := 0.0
	for s in l._strands:
		most = maxf(most, absf(angle_difference(s.base, (at - s.root).angle())))
	return most


func _pull() -> void:
	var told := {"form": "fur", "life": "stand", "count": 12, "aim": "pull", "stray": 0.0, "pulls": 1}
	_ok(_toward(_layer(told), 1.0) > 0.99, "strands lean toward a light moved to the other side")
	_ok(_toward(_layer({"form": "fur", "life": "stand", "count": 12, "aim": "pull", "pushes": 1}), -1.0) > 0.99,
		"...and away from a dark pool")
	_ok(_toward(_layer(told.merged({"aim": "round"}, true)), 1.0) < 0.9, "control: aimed round about, they do not turn")


## How well [param l]'s strands point at its light once it is moved, played on: the worst one's cosine, [param way] -1 away.
func _toward(l: Strands, way: float) -> float:
	l._lures[0].at = -l._lures[0].at + Vector2(0.9, 0.0)
	_play(l, 15.0, 0.2)
	var worst := 1.0
	for s in l._strands:
		worst = minf(worst, cos(angle_difference(s.lean, (l._lures[0].at - s.root).angle())) * way)
	return worst


func _path() -> void:
	var form := Filament.Form.named("root")
	var grown := func(sv: int) -> Filament:
		return Filament.grow(form, Vector2.ZERO, 0.0, 0.5, 6.0, 20, Flow2D.new(3), _rng(sv))
	var a: Filament = grown.call(1)
	_ok(a.size() >= 20 and a._a == (grown.call(1) as Filament)._a, "the same seed grows the same path")
	_ok(a._a != (grown.call(2) as Filament)._a, "control: another seed another")
	var near := 0.0
	var r := _rng(4)
	for i in 60:
		var p := a.point_on(0.2, r)
		if p.is_finite():
			near = maxf(near, Vector2(p.x, p.y).length())
	_ok(near > 0.0 and near <= 0.2 * a._total + 0.5 / 20.0, "a place is found within what is revealed (%.3f)" % near)
	_ok(not Filament.new().point_on(1.0, r).is_finite(), "control: nothing grown has no place")

extends "res://tests/unit_ok_case.gd"

## The `matter` layer (src/scene/matter.gd):
##   a unit of tests/scene/scene_units_check.gd (`-- --only=matter_unit`)
##
## - What can burn brings embers, ash and a spout of sparks, and steam where there is water. Control: sand and salt bring nothing.
## - What is poured gathers on the floor, and a beat lets it out by a hatch. Control: no hatch, no beat, it stays.
## - A beat opens no second hatch before its gap is over.
## - A change in the music leans it and it comes back. Control: told no lean, it never does.
## - The air keeps its distance in brightness from the matter, whatever is poured.
## - What is told in turn is drawn as it is when told at once; what is never told, from its own stream: the scene's dice do not
##   move.
## - A SECOND THING AS DATA: snow (salt) falling before the stars and lying where it lands, no chamber, is a declaration alone.

const DT := 1.0 / 30.0
const Matter := preload("res://src/scene/matter.gd")

const SNOW := {"label": "Snow", "blurb": "A unit's scene.", "framing": "field",
	"steps": [
		{"layer": "bed", "set": {"hue": 0.6, "val": 0.1, "pools": 1}},
		{"layer": "stars", "set": {"count": 60}},
		{"layer": "matter", "live": {"tonal": {"signal": "key"}},
			"set": {"matter": ["salt"], "cells": [160, 90], "rate": 12, "wall": 1, "open": true, "spouts": 3, "mouth": [25, 40],
				"pour": [60, 120], "running": [0.9, 1.0], "draft": 0.3, "age": 30, "fill": 0.1}}]}

var _scenes: Array[GhostScene] = []


func _init() -> void:
	# Built here and never on a worker, as an export builds: the cells are one thread's at a time.
	var known := FrameForge._sync_known
	var sync := FrameForge._sync
	FrameForge._sync_known = true
	FrameForge._sync = true
	_follows()
	_lets_out()
	_leans()
	_airs()
	_told()
	_second()
	FrameForge._sync_known = known
	FrameForge._sync = sync
	for s in _scenes:
		s.free()
	print("matter_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _layer(told: Dictionary, sv := 5) -> Matter:
	var scene := GhostScene.new()
	scene.size = Vector2(960, 540)
	scene.mod = ModBank.new(sv)
	_scenes.append(scene)
	var all := {"cells": [80, 50], "wall": 2}
	all.merge(told, true)
	var l := Matter.new(_rng(sv), all)
	l.scene = scene
	return l


## Played as an export plays it: each frame built as it is due.
func _play(l: Matter, secs: float, beats := false, change := 0.0, each := Callable()) -> void:
	for i in int(secs / DT):
		var f := AudioFeatures.new()
		f.energy = 0.5
		f.bands.resize(AudioFeatures.BAND_COUNT)
		f.bands.fill(0.6)
		f.beat = 1.0 if beats and i % 15 == 0 else 0.0
		f.movement = change
		l.update(f, DT, Vector2(0.9, 0.5))
		l._space.run({"now": l._now(f)})
		if each.is_valid():
			each.call()


func _count(l: Matter, name: String) -> int:
	var g := l._space.grains
	var id := g.id_of(name)
	var n := 0
	for y in g.h:
		for x in g.w:
			n += 1 if id > 0 and g.at(x, y) == id else 0
	return n


func _follows() -> void:
	var sparks := func(l: Matter) -> int: return l._space.spouts.filter(func(s: Variant) -> bool: return s.sparks).size()
	var oil := _layer({"matter": ["oil"], "spouts": 2})
	_ok(Array(oil._held) == ["oil", "ember", "ash"] and sparks.call(oil) == 1, "oil brings embers, ash and one spout of sparks %s"
		% [oil._held])
	var both := _layer({"matter": ["oil", "water"], "sorts": [2, 2], "spouts": 2})
	_ok(both._held.has("steam"), "...and steam where there is water %s" % [both._held])
	var dry := _layer({"matter": ["sand", "salt"], "sorts": [2, 2], "spouts": 2})
	_ok(dry._held.size() == 2 and sparks.call(dry) == 0, "control: sand and salt bring nothing %s" % [dry._held])
	var first := 0
	for sv in 40:
		first += 1 if _layer({"matter": ["water", "oil", "salt", "sand"], "usual": ["sand", 1.0]}, sv)._poured[0] == "sand" else 0
	_ok(first == 40, "the usual one, always told to be, comes first (%d of 40)" % first)


func _lets_out() -> void:
	var told := {"matter": ["sand"], "spouts": 2, "running": [1.0, 1.0], "hatch_width": [0.5, 0.5], "hatch_gap": 2.0,
		"hatch_open": 0.5}
	var shut := _layer(told)
	_play(shut, 12.0, true)
	var lies := _count(shut, "sand")
	_ok(lies > 100, "control: with no hatch what is poured stays (%d cells)" % lies)
	told["hatches"] = 2
	var still := _layer(told)
	_play(still, 12.0)
	_ok(still._next_hatch == 0 and _count(still, "sand") > 100, "control: with no beat no hatch opens")
	var l := _layer(told)
	var opened: Array[int] = []             # the frames a hatch opened at
	var at := [0, -1]
	_play(l, 12.0, true, 0.0, func() -> void:
		at[0] = int(at[0]) + 1
		if l._open >= 0 and int(at[1]) < 0:
			opened.append(int(at[0]))
		at[1] = l._open)
	_ok(_count(l, "sand") < lies * 0.6, "a beat lets it out (%d cells left of %d)" % [_count(l, "sand"), lies])
	var least := 100000
	for i in range(1, opened.size()):
		least = mini(least, opened[i] - opened[i - 1])
	_ok(opened.size() >= 4 and least >= 60, "...a hatch at most every two seconds (%d, %d frames apart at least)"
		% [opened.size(), least])


func _leans() -> void:
	var l := _layer({"lean": 15.0, "lean_at": 0.5, "lean_hold": 1.0, "lean_ease": 0.3})
	_play(l, 1.0, false, 0.8)
	_ok(absf(l._lean) > 0.2, "a change in the music leans it (%.3f)" % l._lean)
	_play(l, 4.0)
	_ok(absf(l._lean) < 0.01, "...and it comes back (%.3f)" % l._lean)
	var none := _layer({"lean_at": 0.5})
	_play(none, 1.0, false, 0.8)
	_ok(none._lean == 0.0, "control: told no lean, it never does")


func _airs() -> void:
	var least := INF
	var lit := 0
	for sv in 60:
		var l := _layer({"cells": [16, 12], "matter": ["sand", "water", "oil", "salt", "dust"], "sorts": [1, 5], "air": true,
			"air_lit": 0.5, "air_sat": 0.3}, sv)
		least = minf(least, absf(l._air.z - l._matter_value()))
		lit += 1 if l._air_lit else 0
	_ok(least >= Matter.APART - 0.0001 and lit > 0 and lit < 60,
		"the air stands off from the matter, darker or brighter (%.2f at least, %d lit of 60)" % [least, lit])


func _told() -> void:
	var mood := Scheme.of("teal", _rng(2))
	var all := {"mood": mood, "cells": [60, 40], "matter": ["oil", "sand"], "sorts": [2, 2], "ledges": 2, "strata": "earth",
		"spouts": 3,
		"hatches": 2, "lean": 10.0, "fill": 0.3}
	var dice := _rng(9)
	var once := Matter.new(dice, all)
	var by_turns := _rng(9)
	var turns := Matter.new(by_turns, {"mood": mood, "cells": [60, 40]})
	turns.tell({"matter": ["oil", "sand"], "sorts": [2, 2]})
	for k: String in ["ledges", "strata", "spouts", "hatches", "lean", "fill"]:
		turns.tell({k: all[k]})
	_ok(dice.state == by_turns.state and once._space.grains._cells == turns._space.grains._cells and once._ways == turns._ways,
		"told in turn, it is drawn as when told at once")
	var plain := _rng(9)
	var l := Matter.new(plain, {})
	l.update(AudioFeatures.new(), DT, Vector2.ZERO)
	_ok(plain.state == _rng(9).state and l._space.grains != null, "told nothing, it does not throw the scene's dice")


func _second() -> void:
	var scene := GhostScene.new()
	_scenes.append(scene)
	scene.declaration = SNOW
	scene.scene_name = "snow"
	scene.init_with_seed(3, "drift")
	scene.size = Vector2(960, 540)
	var l: Matter = scene.layers[2]
	_ok((scene._play as ScenePlay).error.is_empty(), "snow before the stars is a declaration alone (%s)"
		% (scene._play as ScenePlay).error)
	var lies := _count(l, "salt")
	for i in 240:
		var f := AudioFeatures.new()
		f.bands.resize(AudioFeatures.BAND_COUNT)
		f.bands.fill(0.5)
		scene.update(f, DT)
		l._space.run({"now": l._now(f)})
	_ok(_count(l, "salt") > lies and not l._aired and l._space.spouts.size() == 3,
		"...it lies and deepens, the sky behind it the stars' (%d cells, then %d)" % [lies, _count(l, "salt")])

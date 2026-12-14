extends "res://tests/unit_ok_case.gd"

## The `caustics` layer (src/scene/caustics.gd):
##   a unit of tests/scene/scene_units_check.gd (`-- --only=caustics_unit`)
##
## - All the light that goes in lands somewhere, and gathers in ribs. Control: a still surface lights its floor evenly.
## - A part of the sound raises its own waves: the low ones the long, the high ones the short.
## - A beat drops a ring at most every `drip_gap`, and never more than there may be at once. Control: told no drips, none.
## - A shelf rises out of the water at one side. Control: told none, it is wet throughout.
## - The grid costs as much with many waves as with few, to within a third.
## - What is told in turn is drawn as it is when told at once; what is never told, from its own stream: the scene's dice do not
##   move.
## - A SECOND THING AS DATA: light through an old pane on a bare wall, slow and clear and unflashing, is a declaration alone.

const DT := 1.0 / 30.0
const Caustics := preload("res://src/scene/caustics.gd")

const PANE := {"label": "Pane", "blurb": "A unit's scene.", "framing": "field",
	"steps": [
		{"layer": "caustics",
			"set": {"waves": 4, "speed": 0.02, "height": 0.02, "bends": 1.5, "depth": 0.6, "murk": 0.0, "glare": 0.0,
				"sun": [200, 70],
				"light": [1.0, 0.86, 0.62], "dim": 0.25, "floor": [0.08, 0.12, 0.6], "grain": 0.02, "floor_cells": 64}},
		{"layer": "dust", "set": {"count": 40}}]}

var _scenes: Array[GhostScene] = []


func _init() -> void:
	# Built here and never on a worker, as an export builds: the surface is one thread's at a time.
	var known := FrameForge._sync_known
	var sync := FrameForge._sync
	FrameForge._sync_known = true
	FrameForge._sync = true
	_gathers()
	_hears()
	_drips()
	_shelves()
	_grids()
	_told()
	_second()
	FrameForge._sync_known = known
	FrameForge._sync = sync
	for s in _scenes:
		s.free()
	print("caustics_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _layer(told: Dictionary, sv := 5) -> Caustics:
	var scene := GhostScene.new()
	scene.size = Vector2(960, 540)
	_scenes.append(scene)
	var all := {"floor_cells": 32}
	all.merge(told, true)
	var l := Caustics.new(_rng(sv), all)
	l.scene = scene
	return l


## [param low] and [param high] are how loud the two halves of the spectrum are.
func _play(l: Caustics, secs: float, low := 0.5, high := 0.5, beats := false, each := Callable()) -> void:
	for i in int(secs / DT):
		var f := AudioFeatures.new()
		f.bands.resize(AudioFeatures.BAND_COUNT)
		for b in AudioFeatures.BAND_COUNT:
			f.bands[b] = low if b < AudioFeatures.BAND_COUNT / 2 else high
		f.beat = 1.0 if beats and i % 6 == 0 else 0.0
		l.update(f, DT, Vector2(0.9, 0.5))
		if each.is_valid():
			each.call()


## The light on the floor now: how far it strays from its mean, and the share of what went in that is there.
func _light(l: Caustics) -> Vector2:
	l._bent.ripple(l._now())
	var thrown := l._bent.cast_light()
	l._bent.spread()
	var sum := 0.0
	for v in l._bent._lit:
		sum += v
	var mean := sum / l._bent._lit.size()
	var strays := 0.0
	for v in l._bent._lit:
		strays += (v - mean) * (v - mean)
	return Vector2(sqrt(strays / l._bent._lit.size()) / mean, sum / thrown)


func _gathers() -> void:
	var told := {"waves": 8, "height": 0.06, "depth": 0.2}
	var l := _layer(told)
	_play(l, 6.0, 0.6, 0.6)
	var rough := _light(l)
	_ok(rough.x > 0.2 and absf(rough.y - 1.0) < 0.001, "it gathers in ribs (%.2f of its mean) and none of it is lost (%.4f)"
		% [rough.x, rough.y])
	told["height"] = 0.0
	var still := _layer(told)
	_play(still, 6.0, 0.6, 0.6)
	_ok(_light(still).x < 0.001, "control: a still surface lights its floor evenly (%.5f)" % _light(still).x)


func _hears() -> void:
	var stands := func(l: Caustics, from: int, to: int) -> float:
		var sum := 0.0
		for i in range(from, to):
			sum += l._heights[i] / l._most[i]
		return sum / (to - from)
	var low := _layer({"waves": 10})
	_play(low, 10.0, 0.7, 0.0)
	var high := _layer({"waves": 10})
	_play(high, 10.0, 0.0, 0.7)
	_ok(stands.call(low, 0, 4) > 2.0 * stands.call(low, 6, 10), "low sound raises the long waves (%.2f, the short %.2f)"
		% [stands.call(low, 0, 4), stands.call(low, 6, 10)])
	_ok(stands.call(high, 6, 10) > 2.0 * stands.call(high, 0, 4), "high sound raises the short (%.2f, the long %.2f)"
		% [stands.call(high, 6, 10), stands.call(high, 0, 4)])
	_ok(low._bent.waves.wavelength_of(0) > low._bent.waves.wavelength_of(9) * 3.0, "...the first the longest")


func _drips() -> void:
	var l := _layer({"drips": 12, "drip_gap": 0.5})
	var most := [0, 0, 0, 100000]           # the most at once; the drips so far; the frame; the fewest frames between two
	var last := [-1]
	_play(l, 8.0, 0.5, 0.5, true, func() -> void:
		most[2] += 1
		most[0] = maxi(most[0], l._running.size())
		if l._next > most[1]:
			if last[0] >= 0:
				most[3] = mini(most[3], most[2] - last[0])
			last[0] = most[2]
			most[1] = l._next)
	_ok(most[1] >= 10 and most[3] >= 14, "a beat drops one in, and a gap goes by (%d, %d frames apart at least)"
		% [most[1], most[3]])
	_ok(most[0] >= 2 and most[0] <= Caustics.MOST_RINGS, "...never more than four at once (%d)" % most[0])
	var ring := l._now().rings[0]
	var flat := _layer({"height": 0.0})
	_play(flat, 0.1)
	flat._bent.ripple(flat._now())
	WaveField.sweep_ring(ring, flat._bent.corner, flat._bent.step, flat._bent.across, flat._bent.down, flat._bent._h,
		flat._bent._gx, flat._bent._gy, flat._bent._jz)
	var inside := true
	var stood := 0.0
	for i in flat._bent._h.size():
		var p := flat._bent.corner + Vector2(i % flat._bent.across, i / flat._bent.across) * flat._bent.step
		stood = maxf(stood, absf(flat._bent._h[i]))
		inside = inside and (is_zero_approx(flat._bent._h[i]) or absf(p.distance_to(ring.at) - ring.radius) <= ring.width + 0.001)
	_ok(stood > 0.0 and stood <= ring.height * 1.0001 and inside,
		"a ring stands no higher than it is told, and only about its front (%.5f of %.5f)" % [stood, ring.height])
	var none := _layer({})
	_play(none, 3.0, 0.5, 0.5, true)
	_ok(none._running.is_empty(), "control: told no drips, a beat drops none")


func _shelves() -> void:
	var dry := func(l: Caustics) -> float: return 1.0 - float(l._bent.wet) / l._bent.depths.size()
	var l := _layer({"shelf": [0.0, 0.5, 0.05]})
	_ok(dry.call(l) > 0.1 and dry.call(l) < 0.5 and l._bent.depths[0] < Caustics.DRY and l._bent.depths[l._bent.across - 1]
		> 0.15,
		"a shelf rises out of it at one side (%.2f dry)" % dry.call(l))
	_ok(is_zero_approx(dry.call(_layer({"shelf": []}))), "control: told none, it is wet throughout")


func _grids() -> void:
	var least := INF
	var most := 0.0
	for n: int in [6, 8, 10, 12, 14]:
		var l := _layer({"waves": n})
		var work := l._bent.across * l._bent.down * (n + Caustics.REST)
		least = minf(least, work)
		most = maxf(most, work)
	_ok(most / least < 1.33, "six waves or fourteen, a frame is as much work (%.0f to %.0f)" % [least, most])


func _told() -> void:
	var all := {"waves": 7, "across": 1.2, "drips": 5, "shelf": [40.0, 0.6, 0.04], "ramp": "ocean", "relief": [2.0, 3.0],
		"mottle": [5.0, 6.0], "floor": [0.1, 0.2, 0.7], "patches": 0.5, "lumps": 9, "floor_cells": 40}
	var dice := _rng(9)
	var once := Caustics.new(dice, all)
	var by_turns := _rng(9)
	var turns := Caustics.new(by_turns, {"floor_cells": 40, "patches": 0.5, "across": 1.2})
	for k: String in ["waves", "drips", "shelf", "ramp", "relief", "mottle", "floor", "lumps"]:
		turns.tell({k: all[k]})
	_ok(dice.state == by_turns.state and once._bent.floor_r == turns._bent.floor_r and once._bent.depths == turns._bent.depths
		and once._most == turns._most, "told in turn, it is drawn as when told at once")
	var before := turns._bent.floor_r.duplicate()
	turns.tell({"lumps": 4})
	_ok(before != turns._bent.floor_r, "told again, more lumps are strewn over them")
	var plain := _rng(9)
	var l := Caustics.new(plain, {})
	l.update(AudioFeatures.new(), DT, Vector2.ZERO)
	_ok(plain.state == _rng(9).state and l._floored and l._deepened, "told nothing, it does not throw the scene's dice")


func _second() -> void:
	var scene := GhostScene.new()
	_scenes.append(scene)
	scene.declaration = PANE
	scene.scene_name = "pane"
	scene.init_with_seed(3, "drift")
	scene.size = Vector2(960, 540)
	for i in 120:
		scene.update(AudioFeatures.new(), DT)
	var l: Caustics = scene.layers[0]
	_ok((scene._play as ScenePlay).error.is_empty(), "light through a pane is a declaration alone (%s)"
		% (scene._play as ScenePlay).error)
	var cols: PackedColorArray = l._bent.run({"now": l._now()})[0]["cols"]
	var least := INF
	var most := 0.0
	for c in cols:
		least = minf(least, c.v)
		most = maxf(most, c.v)
	_ok(most - least > 0.1 and l._drips.is_empty(), "...brighter where it gathers on the wall (%.2f to %.2f)" % [least, most])

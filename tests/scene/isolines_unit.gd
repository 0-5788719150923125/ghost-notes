extends "res://tests/unit_ok_case.gd"

## The `isolines` layer (src/scene/isolines.gd):
##   a unit of tests/scene/scene_units_check.gd (`-- --only=isolines_unit`)
##
## - A REDRAWING IS NOT SEEN: wherever the window is, the field is read at the same places of the ground; the uplift moves it by
##   no more between two drawings than its step allows. Control: told no waves, two drawings are one; told a larger step it moves
##   more.
## - The key's line climbs a heavier line at a time after the key. Control: no key, it holds the middle.
## - The window leaves for its next place at a change, and at its longest stay. Control: told no places it stays.
## - A beat marks a summit, never more than told, and the sweep clears them. Control: told none, none.
## - What is told in turn is drawn as it is when told at once; what is never told, from its own stream: the scene's dice do not
##   move.
## - A SECOND THING AS DATA: a chart of pressure over a night sky - no paper, no frame, no marks - is a declaration alone.

const DT := 1.0 / 30.0
const Isolines := preload("res://src/scene/isolines.gd")

## Bars of pressure on the dark, drifting quickly, the music's line among them.
const CHART := {"label": "Pressure chart", "blurb": "A unit's scene.", "framing": "field",
	"steps": [
		{"layer": "bed", "set": {"hue": 0.6, "val": 0.15, "pools": 2}},
		{"layer": "stars", "set": {"count": 40}},
		{"layer": "isolines", "live": {"tonal": {"signal": "key"}},
			"set": {"land": "billow", "grain": 0.8, "span": 1.4, "levels": 9,
			"ink": [0.55, 0.2, 0.9], "light_ink": true, "drift": 4, "drift_step": 0.002, "every": 0.2}}]}

var _scenes: Array[GhostScene] = []


func _init() -> void:
	FrameForge._sync_known = true
	FrameForge._sync = true
	_redrawn()
	_climbs()
	_travels()
	_marks()
	_told()
	_second()
	for s in _scenes:
		s.free()
	print("isolines_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _layer(told: Dictionary, sv := 5) -> Isolines:
	var scene := GhostScene.new()
	scene.size = Vector2(960, 540)
	_scenes.append(scene)
	var l := Isolines.new(_rng(sv), {"land": "fbm", "samples": 40}.merged(told, true))
	l.scene = scene
	return l


## [param secs] of music, a beat every half second, the music changing by [param change].
func _play(l: Isolines, secs: float, change := 0.0, each := Callable()) -> void:
	for i in int(secs / DT):
		var f := AudioFeatures.new()
		f.energy = 0.4
		f.beat_period = 0.5
		f.beat = 1.0 if i % 15 == 0 else 0.0
		f.movement = change
		l.update(f, DT, Vector2(0.9, 0.5))
		if each.is_valid():
			each.call()


func _most(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var most := 0.0
	for i in a.size():
		most = maxf(most, absf(a[i] - b[i]))
	return most


func _redrawn() -> void:
	var l := _layer({"places": 5, "move_secs": 4.0})
	_play(l, 0.2)
	_play(l, 2.0, 0.9)
	var job := l._next()
	var cell := job.across / Vector2(job.nx - 1, job.ny - 1)
	var steps := job.off / cell
	_ok(steps.length() > 0.5 and steps.distance_to(steps.round()) < 0.001,
		"a window on its way reads the field a whole number of cells along (%s)" % steps)
	var still := _layer({})
	_play(still, 1.0)
	var a := still._next().sample()
	_play(still, 1.0)
	_ok(a.size() > 800 and a == still._next().sample(), "control: told no waves, the ground holds still")
	var steps_up: Array[float] = []
	for by: float in [0.03, 0.12]:
		var up := _layer({"uplift": 6, "uplift_secs": 20.0, "uplift_step": by, "every": 0.5})
		_play(up, 3.0)
		var was := up._next().sample()
		_play(up, 0.5)
		steps_up.append(_most(was, up._next().sample()) / up._step_up)
	_ok(steps_up[0] > 0.0 and steps_up[0] <= 0.03 * 1.8 * 1.1,
		"between two drawings it rises by no more than told (%.4f of a level)" % steps_up[0])
	_ok(steps_up[1] > steps_up[0] * 2.0, "control: told a larger step, it rises further (%.4f)" % steps_up[1])


func _climbs() -> void:
	var l := _layer({"levels": 20, "index_every": 4})
	l.tonal = Vector2(0.05, 0.9)
	_play(l, 1.0)
	var from := l._pick
	l.tonal = Vector2(0.45, 0.9)
	var leaps := {}
	var was := [l._pick]
	_play(l, 30.0, 0.0, func() -> void:
		leaps[absi(l._pick - int(was[0]))] = true
		was[0] = l._pick)
	_ok(l._pick > from and leaps.keys().all(func(d: Variant) -> bool: return d == 0 or d == 4),
		"the key's line climbs a heavier line at a time (%d to %d, by %s)" % [from, l._pick, leaps.keys()])
	var none := _layer({"levels": 20, "index_every": 4})
	_play(none, 30.0)
	_ok(none._pick == 8 or none._pick == 12, "control: with no key it holds the middle (%d)" % none._pick)


func _travels() -> void:
	var l := _layer({"places": 4, "move_at": 0.5, "move_secs": 2.0, "move_gap": 300.0})
	_play(l, 2.0)
	var from := l._window()
	_play(l, 5.0)
	_ok(l._window() == from, "it stays while the music does")
	_play(l, 3.0, 0.8)
	_ok(l._window() != from and l._ring.has(l._window()), "...leaves for the next place at a change, and stops there")
	var slow := _layer({"places": 4, "move_secs": 1.0, "move_gap": 3.0})
	_play(slow, 5.0)
	_ok(slow._ring_at == 1, "...and at its longest stay, whatever the music does (%d)" % slow._ring_at)
	var none := _layer({"move_gap": 1.0})
	_play(none, 5.0, 0.9)
	_ok(none._window() == Vector2.ZERO, "control: told no places, it stays")


func _marks() -> void:
	var l := _layer({"marks": 3, "land": "ridged", "grain": 3.0, "signs": 12})
	var most := [0]
	_play(l, 6.0, 0.0, func() -> void: most[0] = maxi(int(most[0]), l._marks.size()))
	_ok(most[0] == 3 and l._sites.size() > 3, "beats mark summits, three at most (%d of %d)" % [most[0], l._sites.size()])
	var swept := _layer({"marks": 3, "land": "ridged", "grain": 3.0, "sweep": 8.0})
	_play(swept, 2.0)
	var first: Variant = swept._marks[0] if not swept._marks.is_empty() else null
	_play(swept, 8.0)
	_ok(first != null and not swept._marks.has(first), "the sweep clears a mark when it returns")
	var none := _layer({"land": "ridged", "grain": 3.0})
	_play(none, 6.0)
	_ok(none._marks.is_empty(), "control: told none, none")


func _told() -> void:
	var all := {"land": "ridged", "octaves": 3, "grain": 2.5, "eroded": 0.2, "signs": 10, "places": 3, "uplift_secs": 60.0,
		"uplift": 4,
		"drift_secs": 50.0, "drift": 3, "samples": 40}
	var once_dice := _rng(9)
	var once := Isolines.new(once_dice, all)
	var dice := _rng(9)
	var turns := Isolines.new(dice)
	var told := {}
	for k: String in all:
		told[k] = all[k]
		if ["grain", "eroded", "signs", "places", "uplift", "drift", "samples"].has(k):
			turns.tell(told)
			told = {}
	_ok(once_dice.state == dice.state and once._ring == turns._ring and once._uplift.kx == turns._uplift.kx
		and once._drift.way_x == turns._drift.way_x and once._field.at(Vector2(0.3, 0.7)) == turns._field.at(Vector2(0.3, 0.7)),
		"told in turn, it is drawn as when told at once")
	var plain := _rng(9)
	var after := _rng(9)
	after.randi()
	Isolines.new(plain)
	_ok(plain.state == after.state, "told nothing, it throws the scene's dice once, as any layer does")


func _second() -> void:
	var scene := GhostScene.new()
	_scenes.append(scene)
	scene.declaration = CHART
	scene.scene_name = "pressure_chart"
	scene.init_with_seed(3, "drift")
	scene.size = Vector2(960, 540)
	for i in 45:
		var f := AudioFeatures.new()
		f.energy = 0.4
		scene.update(f, DT)
	var l: Isolines = scene.layers[2]
	_ok((scene._play as ScenePlay).error.is_empty(), "a pressure chart is a declaration alone (%s)"
		% (scene._play as ScenePlay).error)
	l._forge.flush()
	var corners := 0
	for chunk: Dictionary in l._forge._packet:
		corners += (chunk["pts"] as PackedVector2Array).size()
	_ok(corners > 2000 and not l._on_paper and l._marks.is_empty(), "...of lines and nothing else (%d corners)" % corners)

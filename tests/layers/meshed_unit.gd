extends "res://tests/unit_ok_case.gd"

## The `meshed` layer (src/layers/meshed.gd): a unit of tests/layers/layers_units_check.gd (`-- --only=meshed_unit`)
##
## - wheels meshed on one another stand a tooth in a gap and touch, however long they have turned, in a chain and round a wheel.
## - a set that ticks moves a tooth at a time and rests between; on the beat, unless it keeps its own time. Control: one that runs
##   never rests.
## - a wall's wheels clear each other and stand within the room told, and where they tick, each has its own drive.
## - wheels are drawn far first, and a set told so many times stands each below the last.
## - things of other kinds, told as rows alone and played as a scene: extractor fans in a wall, a watch's movement, a windmill.

const DT := 1.0 / 60.0
const Meshed := preload("res://src/layers/meshed.gd")
const TRAIN := {"depth": 0.5, "drive": {}, "tooth": 0.025, "size": 0.2, "at": [0.0, 0.0],
	"mesh": {"chain": 4, "size": [0.07, 0.2]}}
const ONE := {"depth": 0.5, "tooth": 0.03, "size": 0.2, "at": [0.0, 0.0]}

const Fixture := preload("res://tests/scene_fixture.gd")

## Things no scene ships: the layer's settings, and its sets as rows.
const OTHERS: Array[String] = ["fans_in_a_wall", "watch", "windmill"]


func _init() -> void:
	_meshes()
	_ticks()
	_wall()
	_order()
	_others()
	print("meshed_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _made(row: Dictionary, sv := 4) -> Meshed:
	return Layer.make("meshed", _rng(sv), {"sets": [[row]]}) as Meshed


func _run(l: Meshed, seconds: float, beat := 0.0) -> void:
	var f := AudioFeatures.new()
	f.energy = 0.6
	for i in int(seconds / DT):
		f.beat = beat if i % 30 == 0 else 0.0
		l.update(f, DT, Vector2(0.9, 0.5))


## How far from interlocked two wheels are now, in teeth, and how far from touching.
func _apart(a: Meshed.Wheel, b: Meshed.Wheel) -> Vector2:
	return Vector2(Cogs.clash(a.angle + a.pace * a.drive.turned, a.teeth, b.angle + b.pace * b.drive.turned, b.teeth,
		(b.at - a.at).angle()),
		absf(a.at.distance_to(b.at) - a.radius - b.radius))


func _meshes() -> void:
	var l := _made(TRAIN)
	var made := l._wheels.duplicate()
	_run(l, 20.0)
	var worst := Vector2.ZERO
	# (the chain is sorted by depth, so each is found by the one it was meshed on: the nearest touching one)
	var touching := 0
	for a: Meshed.Wheel in made:
		for b: Meshed.Wheel in made:
			if a != b and a.pace * b.pace < 0.0 and _apart(a, b).y < 1e-4 \
				and absf(absf(a.pace / b.pace) - float(b.teeth) / float(a.teeth)) < 1e-6:
				touching += 1
				worst = worst.max(_apart(a, b))
	_ok(made.size() == 5 and touching >= 8 and worst.x < 1e-2,
		"a chain stays interlocked as it turns (%d touching, %.4f of a tooth)" % [touching, worst.x])
	_ok(absf((made[0] as Meshed.Wheel).drive.turned) > 0.5, "control: it has turned")
	var sun := _made({"depth": 0.5, "drive": {}, "tooth": 0.025, "size": 0.3, "at": [0.1, 0.0]})
	var first := sun._first
	sun.tell({"sets": [[["mesh", [["round", 6], {"size": [0.1, 0.15], "stray": 0.1}]]]]})
	_run(sun, 10.0)
	var off := Vector2.ZERO
	for w in sun._wheels:
		off = off.max(_apart(first, w)) if w != first else off
	_ok(sun._wheels.size() == 7 and off.x < 1e-2 and off.y < 1e-4, "...and so do six told after, round the one before (%.4f)"
		% off.x)


func _ticks() -> void:
	var l := _made(ONE.merged({"ticks": true, "drive": {"period": 1.0, "own_time": true}}))
	var tooth := l._drives[0].tooth
	_run(l, 1.9)
	_ok(absf(absf(l._drives[0].turned) - tooth) < tooth * 0.02, "one that ticks has gone one tooth, and rests (%.3f of one)"
		% absf(l._drives[0].turned / tooth))
	_run(l, 0.9, 1.0)
	_ok(absf(absf(l._drives[0].turned) - tooth * 2.0) < tooth * 0.2, "...by its own time, whatever the beat")
	var beaten := _made(ONE.merged({"ticks": true, "drive": {"period": 60.0}}))
	_run(beaten, 1.9, 1.0)
	_ok(absf(absf(beaten._drives[0].turned) - beaten._drives[0].tooth * 4.0) < beaten._drives[0].tooth * 0.2,
		"another goes a tooth on every beat")
	var runs := _made(ONE)
	_run(runs, 1.0)
	var was := runs._drives[0].turned
	_run(runs, 0.1)
	_ok(absf(runs._drives[0].turned - was) > 1e-3, "control: one that runs never rests")


func _wall() -> void:
	var row := {"depth": 0.5, "ticks": true, "drive": {"period": 0.8, "own_time": true}, "tooth": 0.03, "grid": [6, 4],
		"gap": 0.6, "size": 0.4, "within": [1.75, 1.25]}
	var l := _made(row)
	var near := 9.0
	var most := Vector2.ZERO
	for a in l._wheels:
		most = most.max(a.at.abs())
		for b in l._wheels:
			near = minf(near, a.at.distance_to(b.at) - a.radius - b.radius) if a != b else near
	_ok(l._wheels.size() == 24 and near > 0.0 and most.x < 0.876 and most.y < 0.626,
		"a wall of wheels clear each other, within the room (%.3f, %s)" % [near, most])
	_ok(l._drives.size() == 24 and _made(row.merged({"ticks": false}, true))._drives.size() == 1,
		"ticking, each has its own drive; running, one turns them all")


func _order() -> void:
	var l := _made(ONE.merged({"times": 20, "depth": [0.0, 1.0]}, true))
	var sorted := true
	for i in l._wheels.size() - 1:
		sorted = sorted and l._wheels[i].depth <= l._wheels[i + 1].depth
	_ok(l._wheels.size() == 20 and sorted, "the far ones are drawn first")
	var down := _made(ONE.merged({"times": 3, "down": 1.5}))
	var lowest := 0.0
	for w in down._wheels:
		lowest = maxf(lowest, w.at.y)
	_ok(absf(lowest - 0.6) < 1e-4, "the next stands as far below as told")


func _others() -> void:
	for name: String in OTHERS:
		var scene := GhostScene.new()
		scene.scene_name = "other"
		scene.declaration = Fixture.named(name)
		scene.init_with_seed(3)
		var l := scene.layers[0] as Meshed
		var f := AudioFeatures.new()
		f.energy = 0.5
		for i in 60:
			scene.update(f, DT)
		_ok(not l._wheels.is_empty() and absf(l._drives[0].turned) > 0.05 and (scene.get("_play") as ScenePlay).error.is_empty(),
			"%s, told as rows alone, stands and turns (%d wheels)" % [name, l._wheels.size()])
		scene.free()

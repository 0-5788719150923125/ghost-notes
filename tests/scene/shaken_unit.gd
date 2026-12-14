extends "res://tests/unit_ok_case.gd"

## The `shaken` layer (src/scene/shaken.gd):
##   a unit of tests/scene/scene_units_check.gd (`-- --only=shaken_unit`)
##
## - Grains strewn evenly gather where the wave is still, and stay on the shape. Control: told no creep, they do not gather.
## - The strongest notes choose the wave, and it turns only once `hold` is over. Control: a longer hold, the same notes, no turn.
## - The louder it is, the further a grain fresh strewn goes: where it heaves they are loose, and silent they only creep.
## - What is told in turn is drawn as it is when told at once; what is never told, from its own stream: but for its lamp's
##   phases the scene's dice do not move.
## - A SECOND THING AS DATA: motes gathering on nothing before the stars, no face under them, is a declaration alone.

const DT := 1.0 / 30.0
const Shaken := preload("res://src/scene/shaken.gd")

const MOTES := {"label": "Motes", "blurb": "A unit's scene.", "framing": "field",
	"steps": [
		{"layer": "bed", "set": {"hue": 0.7, "val": 0.06, "pools": 1}},
		{"layer": "stars", "set": {"count": 60}},
		{"layer": "shaken", "live": {"tonal": {"signal": "key"}},
			"set": {"shape": "circle", "size": 1.6, "ink": [0.55, 0.5], "shades": [0.6, 1.0], "modes": [[2, 4], [1, 2]],
				"grain": 0.004, "grains": 1200, "creep": 0.3}}]}


## A show that plays the notes it is given.
class Feed:
	extends ShowFeed
	var notes := PackedFloat32Array()

	func signature() -> PackedFloat32Array:
		return notes


var _scenes: Array[GhostScene] = []
var _feed := Feed.new()


func _init() -> void:
	# Built here and never on a worker, as an export builds: a walk is one thread's at a time.
	var known := FrameForge._sync_known
	var sync := FrameForge._sync
	FrameForge._sync_known = true
	FrameForge._sync = true
	_gather()
	_figures()
	_loud()
	_told()
	_second()
	FrameForge._sync_known = known
	FrameForge._sync = sync
	for s in _scenes:
		s.free()
	_feed.free()
	print("shaken_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _layer(told: Dictionary, sv := 5) -> Shaken:
	var scene := GhostScene.new()
	scene.size = Vector2(960, 540)
	scene.feed = _feed
	_scenes.append(scene)
	var all := {"grains": 700, "grid": 40}
	all.merge(told, true)
	var l := Shaken.new(_rng(sv), all)
	l.scene = scene
	return l


## Played as an export plays it: each frame built as it is due.
func _play(l: Shaken, secs: float, loud: float) -> void:
	for i in int(secs / DT):
		var f := AudioFeatures.new()
		f.energy = loud
		l.update(f, DT, Vector2(0.9, 0.5))
		l._walk.run({"now": l._now()})


## How much the places the grains lie in move, on the whole.
func _moving(l: Shaken) -> float:
	var sum := 0.0
	for i in l._walk.px.size():
		sum += l._walk.field.sample(l._walk.px[i], l._walk.py[i]).x
	return sum / l._walk.px.size()


func _gather() -> void:
	for shape: String in Shaken.SHAPES:
		var told := {"shape": shape, "modes": [[2, 3], [2, 3]], "hold": 1000.0}
		var l := _layer(told)
		var was := _moving(l)
		_play(l, 8.0, 0.5)
		var now := _moving(l)
		var inside := true
		for i in l._walk.px.size():
			inside = inside and l._walk.field.inside(l._walk.px[i], l._walk.py[i])
		_ok(now < was * 0.7 and inside, "on a %s they gather where it is still, and stay on it (%.2f, then %.2f)"
			% [shape, was, now])
	var idle := _layer({"shape": "square", "modes": [[2, 3], [2, 3]], "hold": 1000.0, "creep": 0.0})
	var from := _moving(idle)
	_play(idle, 8.0, 0.5)
	_ok(_moving(idle) > from * 0.7, "control: told no creep they do not (%.2f, then %.2f)" % [from, _moving(idle)])


func _figures() -> void:
	_feed.notes.resize(12)
	_feed.notes.fill(0.0)
	_feed.notes[4] = 1.0
	_feed.notes[9] = 0.8
	_feed.notes[11] = 0.6
	var turned := 0
	var held := 0
	for sv in 6:
		var quick := _layer({"modes": [[1, 6], [1, 6]], "hold": 1.0, "chroma_secs": 0.2}, sv)
		var was := quick._walk.mode
		_play(quick, 3.0, 0.4)
		turned += 1 if quick._walk.mode != was else 0
		var slow := _layer({"modes": [[1, 6], [1, 6]], "hold": 60.0, "chroma_secs": 0.2}, sv)
		_play(slow, 3.0, 0.4)
		held += 1 if slow._walk.mode == was else 0
		var w := quick._walk
		if w.field.shape == "square":
			turned -= 1 if w.mode.x == w.mode.y or w.mode.z == w.mode.w else 0
	_ok(turned >= 5, "the strongest notes choose another figure (%d of 6 seeds)" % turned)
	_ok(held == 6, "control: none turns before its hold is over (%d of 6)" % held)
	_feed.notes = PackedFloat32Array()


func _loud() -> void:
	var gone: Array[float] = []
	for loud: float in [0.0, 1.0]:
		var l := _layer({"modes": [[2, 3], [2, 3]], "hold": 1000.0})
		var x := l._walk.px.duplicate()
		var y := l._walk.py.duplicate()
		_play(l, 0.5, loud)
		var sum := 0.0
		for i in x.size():
			sum += Vector2(x[i], y[i]).distance_to(Vector2(l._walk.px[i], l._walk.py[i]))
		gone.append(sum / x.size())
	_ok(gone[1] > gone[0] * 1.5 and gone[0] > 0.0, "loud, fresh grains go further than silent (%.4f, %.4f)" % [gone[1], gone[0]])


func _told() -> void:
	var dice := _rng(9)
	var once := Shaken.new(dice, {"shape": "hex", "grid": 40, "scratches": 9, "grains": 300, "modes": [[1, 5], [1, 5]]})
	var by_turns := _rng(9)
	var turns := Shaken.new(by_turns, {})
	turns.tell({"shape": "hex", "grid": 40})
	turns.tell({"scratches": 9})
	turns.tell({"grains": 300})
	turns.tell({"modes": [[1, 5], [1, 5]]})
	_ok(dice.state == by_turns.state and once._walk.px == turns._walk.px and once._walk.mode == turns._walk.mode
		and once._scratch == turns._scratch, "told in turn, it is drawn as when told at once")
	var plain := _rng(9)
	var lit := _rng(9)
	var l := Shaken.new(plain, {})
	Lighting.new(lit, lit.randi_range(2, 3))
	l.update(AudioFeatures.new(), DT, Vector2.ZERO)
	_ok(plain.state == lit.state and l._walk.px.size() == 7000, "told nothing, it throws the scene's dice for its lamp alone")


func _second() -> void:
	var scene := GhostScene.new()
	_scenes.append(scene)
	scene.declaration = MOTES
	scene.scene_name = "motes"
	scene.init_with_seed(3, "drift")
	scene.size = Vector2(960, 540)
	for i in 30:
		scene.update(AudioFeatures.new(), DT)
	var l: Shaken = scene.layers[2]
	_ok((scene._play as ScenePlay).error.is_empty(), "motes before the stars are a declaration alone (%s)"
		% (scene._play as ScenePlay).error)
	var built := l._walk.run({"now": l._now()})
	var corners := 0
	for chunk: Dictionary in built:
		corners += (chunk["idx"] as PackedInt32Array).size()
	_ok(corners == 3600 and not l._faced, "...a triangle a mote, no face and no shadows (%d corners)" % corners)

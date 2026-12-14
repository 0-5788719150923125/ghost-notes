extends "res://tests/unit_ok_case.gd"

## The `relay` layer (src/scene/relay.gd): a unit of tests/scene/scene_units_check.gd (`-- --only=relay_unit`)
##
## - what fires is light, never size: the picture of a firing network has the corners of a still one, and more light. Control: a
##   packet adds a disc.
## - a link lights only while both its ends fire.
## - the eye turns slowly when the music changes, and never crosses the middle.
## - a large network has fewer links a cell, so that a frame holds no more parts than it is kept to, and never fewer than two.
##   Control: a small one has all it asked for.
## - a taper says how much of a whole sheet each has.
## - what is told after its making draws nothing.
## - things of other kinds, told as rows alone and played as a scene: a switchboard, lanterns down a street.

const DT := 1.0 / 30.0
const Net := preload("res://src/scene/relay.gd")

const OTHERS := {
	"a switchboard": {"sheets": 2, "rows": 5, "columns": 12, "strays": 0.0, "apart": 1.2, "links": 1, "cell_sides": 4,
		"yaws": [0.4], "pitch": 0.3, "distance": [1.5, 0.0]},
	"lanterns down a street": {"sheets": 9, "rows": 2, "columns": 2, "apart": 0.6, "links": 1, "among": 12, "link_width": 0.5,
		"faint": 0.05,
		"cell_size": 0.09, "packets": 1, "yaws": [0.25], "fov": 70.0},
}


func _init() -> void:
	var known := FrameForge._sync_known
	var sync := FrameForge._sync
	FrameForge._sync_known = true
	FrameForge._sync = true          # a build still on a worker as the test ends takes the engine down with it
	_light()
	_turns()
	_bounded()
	_tapers()
	_told_after()
	_others()
	FrameForge._sync_known = known
	FrameForge._sync = sync
	print("relay_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _made(told: Dictionary, dice: RandomNumberGenerator = null) -> Net:
	if dice == null:
		dice = RandomNumberGenerator.new()
		dice.seed = 4
	return Layer.make("relay", dice, told) as Net


func _music(loud: float, beat := 0.0, movement := 0.0) -> AudioFeatures:
	var f := AudioFeatures.new()
	var bands := PackedFloat32Array()
	for b in AudioFeatures.BAND_COUNT:
		bands.append(loud)
	f.bands = bands
	f.energy = loud
	f.beat = beat
	f.beat_period = 0.5
	f.movement = movement
	return f


func _run(l: Net, seconds: float, f: AudioFeatures) -> void:
	for i in int(seconds / DT):
		l.update(f, DT, Vector2(0.9, 0.5))


func _drawn(l: Net) -> Dictionary:
	return l._job(540.0).run({})[0]


func _bright(chunk: Dictionary) -> float:
	var sum := 0.0
	for c: Color in chunk["cols"]:
		sum += c.v
	return sum / float((chunk["cols"] as PackedColorArray).size())


func _light() -> void:
	var l := _made({"packets": 0})
	l.update(_music(0.0), DT, Vector2(0.9, 0.5))
	var still := _drawn(l)
	for i in l._net.level.size():
		l._net.level[i] = 0.4        # (under what feathers a link, which has corners of its own)
	var fires := _drawn(l)
	_ok((still["pts"] as PackedVector2Array) == (fires["pts"] as PackedVector2Array) and _bright(fires) > _bright(still) + 0.02,
		"what fires is light and never size (%.2f, %.2f)" % [_bright(still), _bright(fires)])
	l._net.launch(1, 1.0)
	l._net.packets[0].at = 0.5
	_ok((_drawn(l)["pts"] as PackedVector2Array).size() > (fires["pts"] as PackedVector2Array).size(),
		"control: a packet is one disc more")
	var job := l._job(540.0)
	for i in job.level.size():
		job.level[i] = 1.0 if l._net.sheet_of[i] == 0 else 0.0
	job.run({})
	var most := 0.0
	for lit in job._link_lit:
		most = maxf(most, lit)
	for i in job.level.size():
		job.level[i] = 1.0
	var both := job.like()
	both.lens = job.lens
	both.level = job.level
	both.run({})
	_ok(most < 1e-3 and both._link_lit[0] > 0.99, "a link lights only while both its ends fire (%.3f, %.3f)"
		% [most, both._link_lit[0]])


func _turns() -> void:
	var l := _made({"yaws": [0.6, 0.85, 0.55], "turn": [0.4, 2.0], "eases": 0.5, "sways": [0.0, 0.0, 0.0]})
	_run(l, 3.0, _music(0.4))
	_ok(absf(l._yaw - 0.6) < 1e-6, "control: where the music does not change, it stays")
	var least := 9.0
	var quickest := 0.0
	for i in 600:
		var was := l._yaw
		l.update(_music(0.4, 0.0, 0.9), DT, Vector2(0.9, 0.5))
		least = minf(least, l._yaw)
		quickest = maxf(quickest, absf(l._yaw - was) / DT)
	_ok(least > 0.5 and l._next_yaw > 4 and quickest < 0.2,
		"it turns slowly from angle to angle, on one side (%.2f radians a second at the most)" % quickest)


func _bounded() -> void:
	var small := _made({"sheets": 3, "rows": 4, "columns": 4, "links": 5, "parts": 5})
	_ok(_links(small) == 5, "control: a small network has all the links it asked for")
	var large := _made({"sheets": 4, "rows": 8, "columns": 8, "links": 5, "parts": 4})
	var parts := large._net.link_from.size() * large._build.parts
	_ok(_links(large) == 3 and parts <= Net.PARTS_MOST,
		"a large one has fewer, so that a frame holds what it is kept to (%d parts)" % parts)
	_ok(_links(_made({"sheets": 6, "rows": 9, "columns": 9, "links": 5, "parts": 5})) == 2, "...and never fewer than two")


## The most links a cell of it has.
func _links(l: Net) -> int:
	var most := 0
	for n in l._net.links_count:
		most = maxi(most, n)
	return most


func _tapers() -> void:
	var l := _made({"sheets": 5, "rows": 8, "columns": 8, "taper": [1.0, 0.5, 1.0]})
	_ok(l._net.count == PackedInt32Array([64, 36, 16, 36, 64]), "a taper pinches it in the middle (%s)" % l._net.count)
	_ok(_made({"sheets": 3, "rows": 5, "columns": 5})._net.count == PackedInt32Array([25, 25, 25]),
		"...and one share is every sheet's")


func _told_after() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var l := _made({}, dice)
	var state := dice.state
	var places := l._net.places.duplicate()
	l.tell({"yaws": [-0.7], "fov": 40.0, "bleach": 0.2})
	_ok(dice.state == state and l._net.places == places and l._yaw == -0.7 and l._lens.fov == 40.0,
		"what is told after its making is heard, and draws nothing")


func _others() -> void:
	for name: String in OTHERS:
		var scene := GhostScene.new()
		scene.scene_name = "other"
		scene.declaration = {"label": name, "framing": "plane", "view": false, "steps": [{"layer": "relay", "set": OTHERS[name]}]}
		scene.init_with_seed(3)
		var l := scene.layers[0] as Net
		for i in 60:
			scene.update(_music(0.4, 1.0 if i % 15 == 0 else 0.0), DT)
		_ok((_drawn(l)["idx"] as PackedInt32Array).size() > 300 and _bright(_drawn(l)) > 0.1
			and (scene.get("_play") as ScenePlay).error.is_empty(),
			"%s, told as rows alone, stands and fires (%d cells)" % [name, l._net.places.size()])
		scene.free()

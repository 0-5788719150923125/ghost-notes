extends "res://tests/unit_ok_case.gd"

## The `bore` layer (src/scene/bore.gd): a unit of tests/scene/scene_units_check.gd (`-- --only=bore_unit`)
##
## - the walls close round the eye: a ray out of it any way but along the path's far end meets one. Control: with no walls, none.
## - what is drawn is far first, and no corner of it falls nearer than the plane it is cut at.
## - ribs belong to the way: the same lengths of it are ribbed whatever window of it is held.
## - the specks are as many however long it goes, always ahead; the eye never stops, and goes faster in loud music.
## - what is told after its making is heard, and only specks draw.
## - things of other kinds, told as rows alone and played as a scene: a mine's square shaft, a vein, a still pipe.

const DT := 1.0 / 30.0
const Bore := preload("res://src/scene/bore.gd")
const WINDING := {"yaw": [[0.15, 40.0, 0.4], [0.06, 23.0, 1.0]], "pitch": [[0.12, 31.0, 2.0]], "roll": [[0.2, 50.0, 0.0]],
	"ribs": [7, 0.2]}

const OTHERS := {
	"a mine's shaft": {"sides": 4, "yaw": [[0.03, 60.0, 0.0]], "ribs": [4, 0.12], "radius": 1.4, "speed": 2.0, "motes": 40},
	"a vein": {"lobes": [[0.12, 3], [0.06, 5]], "twist": 0.1, "swell": [0.35, 12.0], "heard": [0.3, 0.0],
		"yaw": [[0.2, 25.0, 0.0]], "speed": 3.0},
	"a still pipe": {"yaw": [], "speed": 0.0, "seams": [2, 0]},
}


func _init() -> void:
	var known := FrameForge._sync_known
	var sync := FrameForge._sync
	FrameForge._sync_known = true
	FrameForge._sync = true          # a build still on a worker as the test ends takes the engine down with it
	_closed()
	_ribs()
	_goes_on()
	_told_after()
	_others()
	FrameForge._sync_known = known
	FrameForge._sync = sync
	print("bore_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _made(told: Dictionary, dice: RandomNumberGenerator = null) -> Bore:
	if dice == null:
		dice = RandomNumberGenerator.new()
		dice.seed = 4
	return Layer.make("bore", dice, told) as Bore


func _music(loud: float) -> AudioFeatures:
	var f := AudioFeatures.new()
	f.energy = loud
	return f


func _run(l: Bore, seconds: float, loud := 0.4) -> void:
	for i in int(seconds / DT):
		l.update(_music(loud), DT, Vector2(0.9, 0.5))


## Whether the triangles of [param chunk] cover the point [param at] of the picture.
func _covers(chunk: Dictionary, at: Vector2) -> bool:
	var pts: PackedVector2Array = chunk["pts"]
	var idx: PackedInt32Array = chunk["idx"]
	for i in range(0, idx.size(), 3):
		if Geometry2D.point_is_inside_triangle(at, pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]]):
			return true
	return false


func _closed() -> void:
	var l := _made(WINDING)
	_run(l, 4.0)
	var job := l._job(_music(0.4), 540.0)
	var chunk: Dictionary = job.run({})[0]
	var bare := 0
	for i in 60:
		var way := Vector2.from_angle(TAU * float(i) / 60.0)
		bare += 0 if _covers(chunk, way * 300.0) else 1
	_ok(bare == 0, "the walls close round the eye (%d of 60 ways bare)" % bare)
	var keys := job._keys
	var near := 9.0
	var sorted := true
	for k in keys.size() - 1:
		sorted = sorted and keys[k] <= keys[k + 1]
	for i in job._deep.size():
		near = minf(near, job._deep[i]) if job._deep[i] > Bore.Build.NEAR else near
	var most := 0.0
	for i: int in chunk["idx"]:
		most = maxf(most, (chunk["pts"] as PackedVector2Array)[i].length())
	_ok(sorted and most < 540.0 * 40.0, "far first, and no corner thrown past the plane it is cut at (%d px out)" % int(most))
	var none := _made(WINDING)
	none._course.places = PackedVector3Array()
	_ok(none._build.like().run({}).is_empty(), "control: with no way, no walls")


## The lengths of the way that stand in, of the window held.
func _ribbed(l: Bore) -> PackedInt32Array:
	var job := l._job(_music(0.0), 540.0)
	job.run({})
	var out := PackedInt32Array()
	for i in job._wide.size():
		if job._wide[i] < job.radius * 0.95:
			out.append(roundi((job.from + float(i) * Bore.STEP) / Bore.STEP))
	return out


func _ribs() -> void:
	var l := _made(WINDING)
	var was := _ribbed(l)
	_run(l, 1.5)
	var now := _ribbed(l)
	var both := 0
	for s in now:
		both += 1 if was.has(s) else 0
	_ok(l._course.from > 0.0 and was.size() > 5 and both > 4, "the ribs are the way's own (%d of the same as the window moved)"
		% both)
	var off := 0
	for s in now:
		off += 0 if s % 7 == 0 else 1
	_ok(off == 0, "...one to as many stations as told")


func _goes_on() -> void:
	var l := _made(WINDING.merged({"motes": 60, "speed": 10.0}))
	_run(l, 60.0)
	var behind := 0
	for at in l._mote_at:
		behind += 1 if at < l._way - Bore.STEP * 1.01 else 0
	_ok(l._mote_at.size() == 60 and behind == 0 and l._way > 400.0, "a minute on there are as many specks, all ahead (%d units)"
		% int(l._way))
	var quiet := _made(WINDING)
	var loud := _made(WINDING)
	_run(quiet, 5.0, 0.0)
	_run(loud, 5.0, 1.0)
	_ok(quiet._way - quiet._course.lead() > 10.0 and loud._way > quiet._way * 1.4,
		"silence never stops it and loud music takes it faster (%.0f, %.0f)" % [quiet._way, loud._way])


func _told_after() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var state := dice.state
	var l := _made({}, dice)
	l.tell({"twist": 0.1, "lobes": [[0.2, 5]], "lobe_turns": [1.0]})
	_ok(dice.state == state and l._build.twist == 0.1 and l._build.lobe_deep.size() == 1,
		"what is told after its making is heard, and draws nothing")
	l.tell({"motes": 12})
	_ok(dice.state != state and l._mote_at.size() == 12, "...but the specks, hung when they are told")


func _others() -> void:
	for name: String in OTHERS:
		var scene := GhostScene.new()
		scene.scene_name = "other"
		scene.declaration = {"label": name, "framing": "field", "view": false, "steps": [{"layer": "bore", "set": OTHERS[name]}]}
		scene.init_with_seed(3)
		var l := scene.layers[0] as Bore
		for i in 40:
			scene.update(_music(0.5), DT)
		var chunk: Dictionary = l._job(_music(0.5), 540.0).run({})[0]
		_ok((chunk["idx"] as PackedInt32Array).size() > 300 and _covers(chunk, Vector2(200, 120))
			and (scene.get("_play") as ScenePlay).error.is_empty(),
			"%s, told as rows alone, stands round the eye (%d triangles)" % [name, (chunk["idx"] as PackedInt32Array).size() / 3])
		scene.free()

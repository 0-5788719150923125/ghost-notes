extends "res://tests/unit_ok_case.gd"

## The `land` layer (src/layers/land.gd, src/layers/land_trees.gd), the land it stands on ([Terrain]) and how their faces are
## sorted:
##   a unit of tests/layers/layers_units_check.gd (`-- --only=land_unit`)
##
## - its kinds: each is made, its rows whole (a label, a type, a blurb, a default), told otherwise it is otherwise. Control: a
##   name that is none makes nothing.
## - a list of faces: drawn far to near, those at one depth in the order added, the land's cells and the rest in one order; the
##   land alone and the land with a face far behind it draw the same cells. Control: nearer, that face is drawn elsewhere.
## - a mix told as data: blocks, towers and trees with mist stand on one land in one frame, each adding faces to what is there and
##   the same land under them. Control: a land told of nothing has its cells alone.
## - what casts shades the rest: the ground is darker with towers on it, and no darker under the mist.
## - told later, it is the same: things told after the making draw what they draw told at it.
## - the eye: told a clearance it keeps it all the way round a range of mountains. Control: told none, it goes under them.
## - the builder's shadows: however many updates come between two builds, they step no more than the most a build takes.

const DT := 1.0 / 30.0
const Land := preload("res://src/layers/land.gd")
const CITY := [["kind", "blocks"], ["plots", 14], ["arms", [1.0, 1.0]], ["penalty", 0.2], ["born_tall", 0.5]]
const TOWN := [["kind", "lofts"], ["lots", 4], ["density", 1.0]]
const MIST := [["kind", "mist"], ["tries", 60]]

var _was_known := false
var _was_sync := false
var _scenes: Array[GhostScene] = []


func _init() -> void:
	# (the forge waits for a draw that never comes: a frame is built here by asking)
	_was_known = FrameForge._sync_known
	_was_sync = FrameForge._sync
	FrameForge._sync_known = true
	FrameForge._sync = true
	_kinds()
	_faces()
	_mix()
	_later()
	_eye()
	_steps()
	for s in _scenes:
		s.free()
	FrameForge._sync_known = _was_known
	FrameForge._sync = _was_sync
	print("land_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _wood() -> Array:
	var kind := {"size": [0.2, 0.2], "sides": 5}
	return [["kind", "trees"], ["mood", Scheme.of("verdant", _rng(1))], ["kinds", {"leaf": kind}], ["foliage", ["leaf"]],
		["trees", 60], ["stands", 4], ["tall", 0.3], ["tree_line", 0.95]]


func _music() -> AudioFeatures:
	var f := AudioFeatures.new()
	f.energy = 0.6
	f.bass = 0.6
	f.bands.resize(AudioFeatures.BAND_COUNT)
	f.bands.fill(0.6)
	return f


## A land told [param told] in a scene of its own, played [param secs].
func _land(told: Dictionary, secs := 0.0, sv := 5) -> Land:
	var l := Land.new(_rng(sv), told)
	var s := GhostScene.new()
	s.view = SceneView.new()
	s.size = Vector2(640, 360)
	_scenes.append(s)
	l.scene = s
	for i in int(secs / DT):
		l.update(_music(), DT, Vector2(0.9, 0.5))
	return l


func _frame(l: Land) -> Land.Frame:
	return l._frame(_music())


## The triangles of what [param l] shows now.
func _tris(l: Land) -> int:
	var n := 0
	for chunk: Dictionary in _frame(l).run({}):
		n += (chunk["idx"] as PackedInt32Array).size() / 3
	return n


func _kinds() -> void:
	for kind: String in Land.THINGS:
		var thing := Land.made(kind)
		_ok(thing != null, "%s is made" % kind)
		if thing == null:
			continue
		var whole := not thing.rows().is_empty()
		for k: String in thing.rows():
			var row: Dictionary = thing.rows()[k]
			whole = whole and row.has("default") and Types.known(String(row["type"])) \
				and not String(row["label"]).is_empty() and not String(row["blurb"]).is_empty()
		_ok(whole, "%s: its %d rows are whole" % [kind, thing.rows().size()])
	var plain := Land.made("blocks")
	var told := Land.made("blocks")
	told.told = Land.told_of([["plots", 12]])
	_ok(plain.amount("plots") == 30.0 and told.amount("plots") == 12.0, "a setting is what it is told, else its row's default")
	_ok(Land.made("castles") == null, "control: a kind that is none makes nothing")


func _faces() -> void:
	var sheet := PackedVector2Array()
	var cols := PackedColorArray()
	for y in 3:
		for x in 3:
			sheet.append(Vector2(x, y))
			cols.append(Color(0.1 * x, 0.1 * y, 0.0))
	var depths: Array[float] = [4.0, 2.0, 3.0, 2.0]
	var alone := _sorted(sheet, cols, depths, 0.0)
	var corner := PackedFloat32Array()
	for i in range(0, alone.size(), 6):
		corner.append(alone[i].x + 3.0 * alone[i].y)
	_ok(corner == PackedFloat32Array([0.0, 3.0, 1.0, 4.0]), "cells draw far to near, two at one depth in the order added: %s"
		% str(corner))
	var behind := _sorted(sheet, cols, depths, 9.0)
	_ok(behind.slice(6) == alone and behind[0] == Vector2(50, 50), "with a face far behind, the same cells after it")
	var amid := _sorted(sheet, cols, depths, 2.5)
	_ok(amid.find(Vector2(50, 50)) == 12 and amid.size() == alone.size() + 6, "control: one between them is drawn between them")


## The corners of four cells at [param depths] and, above 0, a quad at [param prop], in the order drawn.
func _sorted(sheet: PackedVector2Array, cols: PackedColorArray, depths: Array[float], prop: float) -> PackedVector2Array:
	var faces := Terrain.FaceList.new()
	faces.sheet(sheet, cols, sheet, 3)
	var cells: Array[int] = [0, 1, 3, 4]
	for i in 4:
		faces.cell(cells[i], depths[i])
	if prop > 0.0:
		var c := Color.RED
		faces.quad(Vector2(50, 50), Vector2(51, 50), Vector2(51, 51), Vector2(50, 51), c, c, c, c, prop)
	var batch := TriBatch.new()
	faces.into(batch, Terrain.detail_texture().get_rid())
	var out := PackedVector2Array()
	for chunk: Dictionary in batch.take_chunks():
		var pts: PackedVector2Array = chunk["pts"]
		for i: int in (chunk["idx"] as PackedInt32Array):
			out.append(pts[i])
	return out


func _mix() -> void:
	var bare := _land({}, 5.0)
	var cells := _tris(bare)
	_ok(cells > 4000 and cells <= 2 * (Terrain.RES - 1) * (Terrain.RES - 1),
		"control: a land of nothing is its cells, %d triangles" % cells)
	var things: Array = []
	var had := cells
	for row: Array in [CITY, TOWN, _wood(), MIST]:
		things.append(row)
		var l := _land({"things": things.duplicate()}, 5.0)
		var now := _tris(l)
		_ok(now > had and l._terrain.hgrid == bare._terrain.hgrid,
			"%s stands among what is there: %d triangles over %d, on the same land" % [row[0][1], now, had])
		had = now
	var lit := _ground_light(bare)
	var shaded := _ground_light(_land({"things": [TOWN]}, 8.0))
	var misty := _ground_light(_land({"things": [MIST]}, 8.0))
	_ok(shaded < lit * 0.99, "towers shade the ground: %.4f of a light of %.4f" % [shaded, lit])
	_ok(is_equal_approx(misty, _ground_light(_land({}, 8.0))), "control: mist casts nothing")


## How bright the ground of [param l] is, over all its vertices.
func _ground_light(l: Land) -> float:
	var job := _frame(l)
	job.run({})
	var total := 0.0
	for v in job.terrain._occ_c:
		total += v
	return total / float(job.terrain._occ_c.size())


func _later() -> void:
	var told := {"things": [TOWN], "distance": 9.0}
	var once := _land(told, 2.0)
	var l := Land.new(_rng(5), {})
	l.tell(told)
	l.scene = once.scene
	for i in int(2.0 / DT):
		l.update(_music(), DT, Vector2(0.9, 0.5))
	_ok(_tris(l) == _tris(once), "told after its making, the same towers through the same lens")
	var rng := _rng(5)
	var state := rng.state
	Layer.Base.new(rng, {})
	_ok(rng.state != state, "control: a layer takes a draw of the scene's as it is made")
	var dice := _rng(5)
	var terrain := Terrain.new()
	terrain.build(dice, "hills", 3.0, 1.4, null, "temperate")
	_ok(terrain.hgrid == l._terrain.hgrid, "the land is the scene's next draw")


func _eye() -> void:
	var told := {"landform": "mountains", "relief": 2.4, "distance": 2.2, "pitch": 0.1, "orbit_speed": 1.0}
	var kept := _lowest(told.merged({"clearance": 0.2}))
	var free := _lowest(told)
	_ok(kept >= 0.199, "the eye keeps its clearance all the way round: %.3f at the least" % kept)
	_ok(free < 0.0, "control: told none, it goes %.3f under" % free)


## The least the eye stands over the ground on one turn round the land told [param told].
func _lowest(told: Dictionary) -> float:
	var l := _land(told)
	var out := 1e9
	for i in 120:
		l._yaw = TAU * float(i) / 120.0
		l._aim(0.1)
		var eye := l._lens.eye
		out = minf(out, eye.y - l._terrain.height_at(eye.x, eye.z) * l._terrain.relief)
	return out


func _steps() -> void:
	var terrain := Terrain.new()
	terrain.build(_rng(5), "mountains", 3.0, 2.0, null, "temperate")
	var shade := Land.Shade.new()
	shade.follow(terrain, 0.5, 0.3, 1, DT)
	var a_step := terrain._shadow_row
	shade.follow(terrain, 0.5, 0.3, 2, 2.0 * DT)
	_ok(terrain._shadow_row == 2 * a_step and a_step > 0, "a build after one update steps the shadows once")
	shade.follow(terrain, 0.5, 0.3, 60, 60.0 * DT)
	_ok(terrain._shadow_row == (2 + Land.MOST_STEPS) * a_step, "after fifty-eight, as many times as the most a build takes")
	shade.follow(terrain, 0.5, 0.3, 60, 60.0 * DT)
	_ok(terrain._shadow_row == (2 + Land.MOST_STEPS) * a_step, "control: after none, not at all")

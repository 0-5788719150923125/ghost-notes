class_name GroundEyes
extends Node3D

## GroundEyes - what is drawn round whatever camera looks, in cells of the ground: each frame it tells its drawn children's
## materials where every camera in their world is (`eye_at`, m), where that lies over the ground (`eye_over`, cm: across, up,
## along) and which cells of theirs it can see (`window`: the first across and along, how many each way), draws no more copies of
## each than that takes, and none while no camera is near the ground.
##
##   var eyes := GroundEyes.over(ribbon, 1.2)     # ground bent onto a [Ribbon]; or on(land, 1.2), or flat(top, 1.2)
##   eyes.add_child(...)                          # a MultiMesh of `across` x `across` cells `step_cm` wide, whose ShaderMaterial
##                                                # override says both and reads the rest ([Undergrowth], [GroundLife]); one
##                                                # `across` 0 is told where the cameras are and drawn whole
##
## On a ribbon where a camera lies is looked for among the samples near it alone (`cells`), so a frame costs the same however long
## it is. Told after everything else has moved (its process priority): the frame's own cameras. Trap: a camera of another viewport
## than the one it stands in, or one of its own children, is not known, and sees what the nearest known one does.
##
## Test: tests/world/undergrowth_unit.gd, tests/world/undergrowth_check.gd (drawn).

## How far apart its samples are (cm), and the most cameras it tells of (the shader's arrays).
const EVERY := 25.0
const EYES := 4
const NONE := Vector3(INF, INF, INF)
## How wide the squares are that a level land's highest is kept by (cm).
const SQUARE := 100.0
## How far outside the frame something is still drawn (cm), and something that casts a shadow.
const PAST := 1.5
const PAST_CASTING := 8.0
## ...and on a ribbon, which bends away under a straight look, a share of how far off it is seen.
const PAST_BENT := 0.15

@export var ats := PackedVector3Array()
@export var acrosses := PackedVector3Array()
@export var ups := PackedVector3Array()
@export var from := 0.0
## Half the ribbon's width, and how far from its ground a camera is near (m).
@export var half := 1.0
@export var reach := 1.0
## How wide a cell is (m), and the samples in each.
@export var cell := 1.0
@export var cells := {}
## On level ground, how high it gets in each square (cm), `squares` to a side round the middle.
@export var tops := PackedFloat32Array()
@export var squares := 0

var _told: Array = []
# its children as they are drawn: how many cells to a side, how wide one is, and how far past the frame they are kept (cm)
var _drawn: Array[MultiMeshInstance3D] = []
var _across := PackedInt32Array()
var _step := PackedFloat32Array()
var _past := PackedFloat32Array()


## A camera of this frame: where it is (m), where over the ground (cm), and the corners of what it sees a centimeter in front
## of it, from there, as the ground has them.
class Eye:
	var at := Vector3.ZERO
	var over := NONE
	var roots := PackedVector3Array()
	var rays := PackedVector3Array()
	var above := 0.0


static func over(ribbon: Ribbon, near: float) -> GroundEyes:
	var out := GroundEyes.new()
	out.from = ribbon.from
	out.half = ribbon.width * 0.005
	out.reach = near
	out.cell = out.half + near
	var n := floori((ribbon.to - ribbon.from) / EVERY) + 1
	for i in n:
		var f := ribbon.frame(ribbon.from + float(i) * EVERY)
		out.ats.append(f.origin)
		out.acrosses.append(f.basis.x)
		out.ups.append(f.basis.y)
		var c := Vector3i((f.origin / out.cell).floor())
		var into: PackedInt32Array = out.cells.get(c, PackedInt32Array())
		into.append(i)
		out.cells[c] = into
	return out


## Over the level [param land]. A worker's: it goes through every height there is.
static func on(land: Landform, near: float) -> GroundEyes:
	var out := GroundEyes.new()
	out.reach = near
	var n := ceili(land.rect.size.x * 0.5 / SQUARE) * 2
	out.squares = n
	out.tops.resize(n * n)
	out.tops.fill(-INF)
	var lines := land.lines_along()
	var first := PackedInt32Array()
	for at in lines:
		first.append(clampi(floori(at / SQUARE) + n / 2, 0, n - 1))
	# (a piece of land between two lines is in every square it reaches into)
	for j in land.rows - 1:
		for i in land.grid - 1:
			var k := j * land.grid + i
			var high := maxf(maxf(land.heights[k], land.heights[k + 1]), maxf(land.heights[k + land.grid],
				land.heights[k + land.grid + 1]))
			for z in range(first[j], first[j + 1] + 1):
				for x in range(first[i], first[i + 1] + 1):
					if high > out.tops[z * n + x]:
						out.tops[z * n + x] = high
	return out


## Over level ground never higher than [param top] cm.
static func flat(top: float, near: float) -> GroundEyes:
	var out := GroundEyes.new()
	out.reach = near
	out.squares = 1
	out.tops = PackedFloat32Array([top])
	return out


func _init() -> void:
	process_priority = 1000


## Where [param p] (m) lies over the level ground (cm: across, up, along), by the stretch of ribbon whose ground is nearest it;
## [constant NONE] where none is within [member reach].
func lies(p: Vector3) -> Vector3:
	return _lies(p, _nearest(p))


func _lies(p: Vector3, found: int) -> Vector3:
	if found < 0:
		return NONE
	# (between that sample and the next the way it lies, so it goes along evenly)
	var a := _from(found, p)
	var next := clampi(found + (1 if a.z > 0.0 else -1), 0, ats.size() - 1)
	var b := _from(next, p)
	var u := clampf(a.z / (a.z - b.z), 0.0, 1.0) if next != found and absf(a.z - b.z) > 1e-6 else 0.0
	return Vector3(lerpf(a.x, b.x, u) * 100.0, lerpf(a.y, b.y, u) * 100.0, from + lerpf(found, next, u) * EVERY)


# The sample whose ground is nearest [param p] (m), -1 where none is within [member reach].
func _nearest(p: Vector3) -> int:
	var c := Vector3i((p / cell).floor())
	var best := reach * reach
	var found := -1
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for dz in range(-1, 2):
				var here: PackedInt32Array = cells.get(c + Vector3i(dx, dy, dz), PackedInt32Array())
				for i in here:
					var d := _from(i, p)
					var past := maxf(absf(d.x) - half, 0.0)
					var off := past * past + d.y * d.y + d.z * d.z
					if off < best:
						best = off
						found = i
	return found


## [param p] (m) as sample [param i] has it: across, up, along.
func _from(i: int, p: Vector3) -> Vector3:
	return _turned(i, p - ats[i])


func _turned(i: int, d: Vector3) -> Vector3:
	return Vector3(d.dot(acrosses[i]), d.dot(ups[i]), d.dot(acrosses[i].cross(ups[i])))


## How high level ground gets within [member reach] of [param p] (cm).
func top_by(p: Vector3) -> float:
	var out := -INF
	var r := reach * 100.0
	for z in range(_square(p.z - r), _square(p.z + r) + 1):
		for x in range(_square(p.x - r), _square(p.x + r) + 1):
			out = maxf(out, tops[z * squares + x])
	return out


func _square(at: float) -> int:
	return clampi(floori(at / SQUARE) + squares / 2, 0, squares - 1)


## [param cam] as the ground has it, what it sees in a picture [param size] large.
func eye_of(cam: Camera3D, size: Vector2) -> Eye:
	var out := Eye.new()
	out.at = cam.global_position
	var found := _nearest(out.at) if squares == 0 else -1
	if squares > 0:
		out.over = out.at * 100.0
		out.above = out.over.y - top_by(out.over)
	else:
		out.over = _lies(out.at, found)
		if out.over == NONE:
			return out
	var ahead := -cam.global_transform.basis.z.normalized()
	for c: Vector2 in [Vector2.ZERO, Vector2(size.x, 0.0), Vector2(0.0, size.y), size]:
		var ray := cam.project_ray_normal(c)
		ray /= maxf(ray.dot(ahead), 0.05)
		var root := (cam.project_ray_origin(c) - out.at) * 100.0
		out.roots.append(root if found < 0 else _turned(found, root))
		out.rays.append(ray if found < 0 else _turned(found, ray))
	return out


## The cells [param step] cm wide that [param eye] sees of [param across] to a side round it, [param past] cm past its frame
## with them: the first across and along, how many each way; none where the ground is too far off.
func window(eye: Eye, across: int, step: float, past: float) -> Vector4:
	var r := float(across) * 0.5 * step
	if eye.over == NONE or eye.above > r:
		return Vector4()
	var lo := Vector2.ZERO
	var hi := Vector2.ZERO
	for i in eye.rays.size():
		var root := Vector2(eye.roots[i].x, eye.roots[i].z)
		var far := root + Vector2(eye.rays[i].x, eye.rays[i].z) * r
		lo = lo.min(root).min(far)
		hi = hi.max(root).max(far)
	var give := Vector2.ONE * (past + step + (r * PAST_BENT if squares == 0 else 0.0))
	var mid := Vector2(eye.over.x, eye.over.z)
	var first := ((mid + (lo - give).max(Vector2.ONE * -r)) / step).floor()
	var last := ((mid + (hi + give).min(Vector2.ONE * r)) / step).floor()
	# (never more than there are copies)
	var many := (last - first + Vector2.ONE).min(Vector2.ONE * float(across))
	return Vector4(first.x, first.y, many.x, many.y)


# Its children as they say they are drawn, read as it first looks.
func _read() -> void:
	_drawn.clear()
	_across.clear()
	_step.clear()
	_past.clear()
	for child in get_children():
		var of := child as MultiMeshInstance3D
		var mat := of.material_override as ShaderMaterial if of != null else null
		if mat == null or of.multimesh == null:
			continue
		_drawn.append(of)
		_across.append(int(mat.get_shader_parameter("across")))
		_step.append(float(mat.get_shader_parameter("step_cm")))
		_past.append(PAST if of.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else PAST_CASTING)


func _notification(what: int) -> void:
	if what == NOTIFICATION_CHILD_ORDER_CHANGED:
		_told = []
		_drawn.clear()


func _process(_delta: float) -> void:
	if not is_inside_tree():
		return
	if _drawn.is_empty():
		_read()
	var seen := get_viewport()
	var eyes: Array[Eye] = []
	if seen.get_camera_3d() != null:
		eyes.append(eye_of(seen.get_camera_3d(), seen.get_visible_rect().size))
	# (a shot dissolving away is drawn by a viewport of its own in the same world)
	for other in seen.get_children():
		if other is SubViewport and eyes.size() < EYES and (other as SubViewport).render_target_update_mode \
				!= SubViewport.UPDATE_DISABLED and (other as SubViewport).get_camera_3d() != null \
				and (other as SubViewport).find_world_3d() == seen.find_world_3d():
			eyes.append(eye_of((other as SubViewport).get_camera_3d(), Vector2((other as SubViewport).size)))
	var at := PackedVector3Array()
	var where := PackedVector3Array()
	var near := false
	for e in eyes:
		at.append(e.at)
		# (a camera near no ground finds itself far over it)
		where.append(e.over if e.over != NONE else Vector3(0.0, 1e7, 0.0))
		near = near or e.over != NONE and e.above < reach * 100.0
	visible = near
	if not near:
		return
	while at.size() < EYES:
		at.append(Vector3.ONE * 1e6)
		where.append(Vector3(0.0, 1e7, 0.0))
	var windows := PackedVector4Array()
	for i in _drawn.size():
		for k in EYES:
			windows.append(window(eyes[k], _across[i], _step[i], _past[i]) if k < eyes.size() and _across[i] > 0 else Vector4())
	var told: Array = [at, where, windows]
	if told == _told:
		return
	_told = told
	for i in _drawn.size():
		var mine := windows.slice(i * EYES, (i + 1) * EYES)
		var most := 0
		for w in mine:
			most = maxi(most, int(w.z) * int(w.w))
		# (what is in no cells is drawn whole, wherever each of it is)
		_drawn[i].visible = most > 0 or _across[i] == 0
		if not _drawn[i].visible:
			continue
		if most > 0:
			_drawn[i].multimesh.visible_instance_count = most
		var mat := _drawn[i].material_override as ShaderMaterial
		mat.set_shader_parameter("eye_at", at)
		mat.set_shader_parameter("eye_over", where)
		mat.set_shader_parameter("window", mine)

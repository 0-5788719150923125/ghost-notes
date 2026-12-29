extends RefCounted
class_name EyeTrail

## EyeTrail - where a show's eye was over the last [constant SECONDS], handed to everything drawn one way near and another far
## ([TieredProps]), so that each copy fades from one drawing to the next over that long however fast the camera goes
## (shaders/handed_over.gdshaderinc). It is read off the shots as they are known ahead ([ShownShots]), never remembered, so a
## frame is the same played, sought or rendered. After a cut the eye was always where it begins: nothing fades in a shot that just
## began.
##
## A square of copies is there for as long as any of them may still be fading: its visibility range is wider by how far the eye
## went meanwhile, in steps ([constant STEP]), so that a frame seldom changes one.
##
## A thing whose copies hand over quicker ([constant TieredProps.STEPS]) is widened by how far the eye went in that time alone:
## over a heap of thousands, what the eye passed eight seconds ago is most of what is drawn.
##
## A LIGHTER LEVEL ([member WorldTiers.eased]) IS THE SAME RANGES DRAWN IN: each drawing's end, and the next one's beginning,
## brought nearer by the share its tiers say, on the nodes and in the shader alike. Nothing is built again.
##
## Use: [method of] once a city is built (a worker may), [method tick] each frame.
##
## Test: tests/world/eye_trail_unit.gd.

## How long a copy takes to go from one drawing to the next (s).
const SECONDS := 8.0
## How many places of the eye are told (the shader's `TRAIL`).
const PLACES := 9
## The least the ranges are widened (m), and how many times more each step is.
const LEAST := 0.00001
const STEP := 1.5
## Widened at once, and narrowed again only when this many steps fewer would do.
const SLACK := 2

var texture: ImageTexture = null
var _image: Image = null
var _told := PackedFloat32Array()
var _drawn: Array[GeometryInstance3D] = []
var _begins := PackedFloat32Array()
var _ends := PackedFloat32Array()
var _own := PackedFloat32Array()      # [begin, end, half its square's box, 0] of each node, at the full
var _which := PackedInt32Array()      # ...the drawing it is of, and whose ease it takes
var _eases: Array = []                # each thing's [method WorldTiers.eases]
var _mats: Array[Array] = []          # [material, its `handed` at the full, the drawing it is of, whose ease it takes]
var _level := 0
var _steps := PackedInt32Array()      # ...how many places back each hands over in
var _wide := {}                       # how many places back -> which step those ranges are widened by (-1: not at all)


## The trail all that is drawn in tiers under [param root] is told.
static func of(root: Node) -> EyeTrail:
	var e := EyeTrail.new()
	e._told.resize(PLACES * 2 * 4)
	e._image = Image.create_from_data(PLACES, 2, false, Image.FORMAT_RGBAF, e._told.to_byte_array())
	e.texture = ImageTexture.create_from_image(e._image)
	for holder in root.find_children("*", "Node3D", true, false):
		if not holder.has_meta(TieredProps.HANDS):
			continue
		for mat: ShaderMaterial in holder.get_meta("mats"):
			mat.set_shader_parameter("eye_trail", e.texture)
		var whose := e._eases.size()
		e._eases.append(holder.get_meta(TieredProps.EASES, []))
		var seen := {}
		for n in holder.get_children():
			var g := n as GeometryInstance3D
			if g != null:
				var d := int(g.get_meta(TieredProps.DRAWING, 0))
				e._drawn.append(g)
				e._begins.append(g.visibility_range_begin)
				e._ends.append(g.visibility_range_end)
				e._own.append_array([g.visibility_range_begin, g.visibility_range_end, g.custom_aabb.size.length() * 0.5, 0.0])
				e._which.append_array([d, whose])
				var steps := clampi(int(holder.get_meta(TieredProps.STEPS, PLACES - 1)), 1, PLACES - 1)
				e._steps.append(steps)
				e._wide[steps] = -1
				var mat := g.material_override as ShaderMaterial
				if mat != null and not seen.has(mat) and mat.get_shader_parameter("handed") is Vector4:
					seen[mat] = true
					e._mats.append([mat, mat.get_shader_parameter("handed"), d, whose])
	return e


# Every range as level [param level] has it.
func _ease(level: int) -> void:
	_level = level
	for i in _drawn.size():
		var by: PackedFloat32Array = _by(_which[i * 2 + 1], level)
		var d := _which[i * 2]
		var half := _own[i * 4 + 2]
		var begin := _own[i * 4]
		var end := _own[i * 4 + 1]
		_begins[i] = begin if by.is_empty() or d == 0 or begin <= 0.0 else maxf((begin + half) * by[d - 1] - half, 0.0)
		_ends[i] = end if by.is_empty() or end <= 0.0 else (end - half) * by[d] + half
	for row in _mats:
		var by: PackedFloat32Array = _by(int(row[3]), level)
		var d := int(row[2])
		var own: Vector4 = row[1]
		(row[0] as ShaderMaterial).set_shader_parameter("handed", own if by.is_empty() else Vector4(
			own.x * (by[d - 1] if d > 0 else 1.0), own.y * by[d], own.z, own.w))
	for k: int in _wide:
		_wide[k] = -2


func _by(whose: int, level: int) -> PackedFloat32Array:
	var some: Array = _eases[whose]
	return PackedFloat32Array() if level <= 0 or some.is_empty() else some[mini(level, some.size()) - 1]


## How many lighter levels there are of what is told.
func levels() -> int:
	var most := 0
	for some: Array in _eases:
		most = maxi(most, some.size())
	return most


## As at show time [param t] of the shots [param shots] (null: none known, and everything hands over at once).
func tick(t: float, shots: ShownShots) -> void:
	_tell(0, shots.trail(t, SECONDS, PLACES) if shots != null else PackedVector3Array())
	_tell(1, shots.trail(t, SECONDS, PLACES, true) if shots != null else PackedVector3Array())
	_image.set_data(PLACES, 2, false, Image.FORMAT_RGBAF, _told.to_byte_array())
	texture.update(_image)
	WorldTiers.shown_at = Engine.get_process_frames()
	WorldTiers.levels = levels()
	if WorldTiers.eased != _level:
		_ease(WorldTiers.eased)
	for k: int in _wide:
		_widen(k, maxf(_gone(0, k), _gone(1, k)))


func _tell(row: int, at: PackedVector3Array) -> void:
	var o := row * PLACES * 4
	var far := 0.0
	for i in at.size():
		_told[o + i * 4] = at[i].x
		_told[o + i * 4 + 1] = at[i].y
		_told[o + i * 4 + 2] = at[i].z
		far = maxf(far, at[i].distance_to(at[0]))
	_told[o + 3] = far
	_told[o + 7] = 1.0 if not at.is_empty() else 0.0


## Which step of widening covers an eye that went [param far] (m), -1 for one that stood still.
static func step_for(far: float) -> int:
	return -1 if far < 1e-7 else maxi(ceili(log(far / LEAST) / log(STEP)), 0)


# The farthest the eye was, over the last [param steps] places of row [param row], from where it is (m).
func _gone(row: int, steps: int) -> float:
	var o := row * PLACES * 4
	if _told[o + 7] < 0.5:
		return 0.0
	var at := Vector3(_told[o], _told[o + 1], _told[o + 2])
	var far := 0.0
	for i in range(1, steps + 1):
		far = maxf(far, at.distance_to(Vector3(_told[o + i * 4], _told[o + i * 4 + 1], _told[o + i * 4 + 2])))
	return far


func _widen(steps: int, far: float) -> void:
	var to := step_for(far)
	var was: int = _wide[steps]
	if to == was or (to < was and to > was - SLACK and was >= -1):
		return
	_wide[steps] = to
	var by := LEAST * pow(STEP, float(to)) if to >= 0 else 0.0
	for i in _drawn.size():
		if _steps[i] != steps or not is_instance_valid(_drawn[i]):
			continue
		_drawn[i].visibility_range_begin = maxf(_begins[i] - by, 0.0)
		if _ends[i] > 0.0:
			_drawn[i].visibility_range_end = _ends[i] + by

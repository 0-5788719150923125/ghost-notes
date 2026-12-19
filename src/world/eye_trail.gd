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
## Use: [method of] once a city is built (a worker may), [method tick] each frame.
##
## Test: tests/world/eye_trail_unit.gd.

## How long a copy takes to go from one drawing to the next (s).
const SECONDS := 8.0
## How many places of the eye are told (the shader's `TRAIL`).
const PLACES := 9
## The least the ranges are widened (m), and how many times more each step is.
const LEAST := 0.1
const STEP := 1.5
## Widened at once, and narrowed again only when this many steps fewer would do.
const SLACK := 2

var texture: ImageTexture = null
var _image: Image = null
var _told := PackedFloat32Array()
var _drawn: Array[GeometryInstance3D] = []
var _begins := PackedFloat32Array()
var _ends := PackedFloat32Array()
var _wide := -1                       # which step the ranges are widened by (-1: not at all)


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
		for n in holder.get_children():
			var g := n as GeometryInstance3D
			if g != null:
				e._drawn.append(g)
				e._begins.append(g.visibility_range_begin)
				e._ends.append(g.visibility_range_end)
	return e


## As at show time [param t] of the shots [param shots] (null: none known, and everything hands over at once).
func tick(t: float, shots: ShownShots) -> void:
	_tell(0, shots.trail(t, SECONDS, PLACES) if shots != null else PackedVector3Array())
	_tell(1, shots.trail(t, SECONDS, PLACES, true) if shots != null else PackedVector3Array())
	_image.set_data(PLACES, 2, false, Image.FORMAT_RGBAF, _told.to_byte_array())
	texture.update(_image)
	_widen(maxf(_told[3], _told[PLACES * 4 + 3]))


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
	return -1 if far < 1e-4 else maxi(ceili(log(far / LEAST) / log(STEP)), 0)


func _widen(far: float) -> void:
	var to := step_for(far)
	if to == _wide or (to < _wide and to > _wide - SLACK):
		return
	_wide = to
	var by := LEAST * pow(STEP, float(to)) if to >= 0 else 0.0
	for i in _drawn.size():
		if not is_instance_valid(_drawn[i]):
			continue
		_drawn[i].visibility_range_begin = maxf(_begins[i] - by, 0.0)
		if _ends[i] > 0.0:
			_drawn[i].visibility_range_end = _ends[i] + by

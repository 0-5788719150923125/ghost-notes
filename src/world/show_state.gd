extends RefCounted
class_name ShowState

## ShowState - what every material of a scene of copies is told of the moment: the show's clock, what moves by it ([Movers], the
## water), and the clouds whose shadows drift over the land, as its sky says ([SkyField] `cloud_shadow`, `clouds`, `cloud_drift`).
## One picture of three pixels that they all read (shaders/show_state.gdshaderinc), written once a frame ([method tick]), so a
## scene of hundreds of materials costs a frame one small write.
##
## Use: [method of] where the scene is built (a worker may), [method wear] its materials, [method tick] each frame.
##
## Test: tests/world/show_state_unit.gd.

## How far across a cloud's shadow is at `cloud_size` 1 (m), and how far a full `cloud_drift` carries it in a second (its own
## widths).
const ACROSS := 5.5
const DRIFT := 0.02
## No sun is so low that a shadow is carried farther aside than this for each meter of height.
const SLANT_MOST := 4.0

var texture: ImageTexture = null
var _image: Image = null
var _told := PackedFloat32Array()
var _drift := 0.0


static func of(sky: Dictionary, seed: int, water := 0.0) -> ShowState:
	var s := ShowState.new()
	s._told.resize(12)
	s._told[9] = float(absi(hash([seed, "cloud shade"])) % 65536)
	s._told[10] = water
	s.under(SkyLook.of(sky))
	s._image = Image.create_from_data(3, 1, false, Image.FORMAT_RGBAF, s._told.to_byte_array())
	s.texture = ImageTexture.create_from_image(s._image)
	return s


## The clouds of sky [param sky] (null: none) from now on.
func under(sky: SkyLook) -> void:
	if sky == null:
		_told[1] = 0.0
		return
	var toward := sky.toward_sun()
	var lean := Vector2(toward.x, toward.z) / maxf(toward.y, 0.05)
	lean = lean.limit_length(SLANT_MOST)
	_told[1] = sky.cloud_shadow if sky.clouds > 0.0 else 0.0
	_drift = sky.cloud_drift
	_told[2] = sky.clouds
	_told[3] = sky.cloud_soft
	_told[6] = lean.x
	_told[7] = lean.y
	_told[8] = ACROSS * sky.cloud_size


## As at show time [param t], [param share] of the show gone.
func tick(t: float, share := 0.0) -> void:
	_told[0] = t
	_told[11] = share
	var gone := DRIFT * t * _drift
	_told[4] = gone
	_told[5] = gone * 0.375
	_image.set_data(3, 1, false, Image.FORMAT_RGBAF, _told.to_byte_array())
	texture.update(_image)


## Every material drawn under [param root] handed it.
func wear(root: Node) -> void:
	var done := {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var mat := (n as GeometryInstance3D).material_override as ShaderMaterial
		if mat != null and not done.has(mat):
			done[mat] = true
			mat.set_shader_parameter("show_state", texture)
			mat.set_shader_parameter("told", true)

extends ColorRect
class_name GhostSides

## GhostSides - the black beside a portrait picture filled with a white ghost of what lies past its sides ([GhostEye] draws the
## view it is made of; shaders/ghost_sides.gdshader the ghost). Over the whole room, drawing nothing on the picture itself.
##
##   var sides := GhostSides.new()
##   add_child(sides)
##   sides.place(room_size, picture_rect)     # in this control's parent's pixels
##   sides.take(image)                        # each view as it comes; none for [constant FADE_S] and it fades out
##
## HOW MUCH MOVES DRIVES IT: the change between two views is a push, eased up over [constant RISE_S] and let go over [constant
## DECAY_S]; its strength is 1 - e^-push, so a little shows a little and much never fills the side. A still show has none.
##
## Test: tests/show/ghost_sides_check.gd.

const SHADER := preload("res://shaders/ghost_sides.gdshader")
## Seconds it fades in over as views come, and out over once they stop.
const FADE_S := 0.6
## Seconds with no view before it fades out.
const GONE_S := 1.0
## How a view's change from the last (its mean, 0 to 1) is a push, and how quickly the push eases up and lets go (seconds).
const GAIN := 14.0
const RISE_S := 0.5
const DECAY_S := 2.5
## Every so many bytes of a view are compared.
const STRIDE := 13

var _texture: ImageTexture = null
var _shown := 0.0
var _since := 1e9
var _last := PackedByteArray()
var _push := 0.0          # what the last views' change asks for
var _moved := 0.0         # ...eased
var _clock := 0.0         # its own time, the frames' (a render's are its film's)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	var look := ShaderMaterial.new()
	look.shader = SHADER
	material = look
	visible = false


## Shown over [param room], beside the picture at [param picture] (both in the parent's pixels, the room from its origin).
func place(room: Rect2, picture: Rect2) -> void:
	position = room.position
	size = room.size
	var look := material as ShaderMaterial
	look.set_shader_parameter(&"room", room.size)
	look.set_shader_parameter(&"frame", Vector4(picture.position.x - room.position.x, picture.position.y - room.position.y,
		picture.size.x, picture.size.y))


## A view of what lies past the sides (an L8 image, 16:9, the picture's middle in its middle).
func take(image: Image) -> void:
	if image == null or image.is_empty():
		return
	if _texture == null or Vector2i(_texture.get_size()) != image.get_size():
		_texture = ImageTexture.create_from_image(image)
		var look := material as ShaderMaterial
		look.set_shader_parameter(&"ghost", _texture)
		look.set_shader_parameter(&"texel", Vector2.ONE / Vector2(image.get_size()))
	else:
		_texture.update(image)
	_since = 0.0
	_push = changed(_last, image.get_data()) * GAIN
	_last = image.get_data()


## How much [param now] differs from [param before], 0 to 1 (a sample of their bytes; 0 where they differ in size).
static func changed(before: PackedByteArray, now: PackedByteArray) -> float:
	if before.size() != now.size() or now.is_empty():
		return 0.0
	var sum := 0
	var n := 0
	for i in range(0, now.size(), STRIDE):
		sum += absi(now[i] - before[i])
		n += 1
	return float(sum) / (255.0 * n)


func _process(delta: float) -> void:
	_since += delta
	_clock = fmod(_clock + delta, 2000.0)
	var to := 1.0 if _since < GONE_S else 0.0
	_shown = move_toward(_shown, to, delta / FADE_S)
	if _since >= GONE_S:
		_push = 0.0
	_moved += (_push - _moved) * (1.0 - exp(-delta / (RISE_S if _push > _moved else DECAY_S)))
	var strength := 1.0 - exp(-_moved)
	visible = _shown > 0.0 and strength > 0.002
	if visible:
		(material as ShaderMaterial).set_shader_parameter(&"shown", _shown)
		(material as ShaderMaterial).set_shader_parameter(&"strength", strength)
		(material as ShaderMaterial).set_shader_parameter(&"clock", _clock)

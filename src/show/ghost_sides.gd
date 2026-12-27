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
## HOW MUCH MOVES DRIVES IT: the change between two views [constant APART_S] apart is a push, however many come between them (a
## render has one a frame, the live viewer a few a second), eased up over [constant RISE_S] and let go over [constant DECAY_S].
## Its strength is 1 - e^-push, so a little shows a little and much never fills the side. A still show has none.
##
## IT GOES DOWN WITH THE PICTURE: [member light] is how lit the picture is ([member Director.picture_light]), told by whoever has
## the show, and the ghost is as dark at the show's ends.
##
## A view is put on the card in the next frame's [method _process], never as it is taken: a render takes it from [PictureReader]
## between two of the card's frames, where what is sent to the card is lost.
##
## Test: tests/show/ghost_sides_check.gd.

const SHADER := preload("res://shaders/ghost_sides.gdshader")
## Seconds it fades in over as views come, and out over once they stop.
const FADE_S := 0.6
## Seconds with no view before it fades out.
const GONE_S := 1.0
## How a view's change from the last (its mean, 0 to 1) is a push, and how quickly the push eases up and lets go (seconds).
const GAIN := 14.0
## Seconds between the two views compared, near enough ([constant NEAR_S]); a longer wait's change counts as this long's.
const APART_S := 0.13
const NEAR_S := 0.02
const RISE_S := 0.5
const DECAY_S := 2.5
## Every so many bytes of a view are compared.
const STRIDE := 13

## How quickly it follows [member light], a second: quicker than any fade, slow enough to smooth what is told a few times a
## second.
const LIT_RATE := 4.0

## How lit the picture beside it is, 0 (black) to 1.
var light := 1.0
var _lit := 0.0

var _texture: ImageTexture = null
var _shown := 0.0
var _since := 1e9
var _came: Image = null   # the last view taken, not yet on the card
var _last := PackedByteArray()
var _last_at := -1e9      # when that one came, by [member _clock]
var _push := 0.0          # what the last views' change asks for
var _moved := 0.0         # ...eased
var _clock := 0.0         # its own time, the frames' (a render's are its film's)

## How far it reaches and how bright it is, 0 to 1.
var strength: float:
	get:
		return 1.0 - exp(-_moved)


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
	_came = image
	_since = 0.0
	var apart := _clock - _last_at
	if apart < APART_S - NEAR_S:
		return
	var now := image.get_data()
	_push = changed(_last, now) * GAIN * APART_S / apart
	_last = now
	_last_at = _clock


# The last view taken, put on the card.
func _put() -> void:
	if _came == null:
		return
	if _texture == null or Vector2i(_texture.get_size()) != _came.get_size():
		_texture = ImageTexture.create_from_image(_came)
		var look := material as ShaderMaterial
		look.set_shader_parameter(&"ghost", _texture)
		look.set_shader_parameter(&"texel", Vector2.ONE / Vector2(_came.get_size()))
	else:
		_texture.update(_came)
	_came = null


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
	_clock += delta
	_put()
	_lit = move_toward(_lit, light, delta * LIT_RATE)
	var to := 1.0 if _since < GONE_S else 0.0
	_shown = move_toward(_shown, to, delta / FADE_S)
	if _since >= GONE_S:
		_push = 0.0
	_moved += (_push - _moved) * (1.0 - exp(-delta / (RISE_S if _push > _moved else DECAY_S)))
	var now := strength
	# (squared, as a picture under its black goes down)
	var shown := _shown * _lit * _lit
	visible = shown > 0.0 and now > 0.002
	if visible:
		(material as ShaderMaterial).set_shader_parameter(&"shown", shown)
		(material as ShaderMaterial).set_shader_parameter(&"strength", now)
		(material as ShaderMaterial).set_shader_parameter(&"clock", fmod(_clock, 2000.0))

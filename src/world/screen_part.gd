extends FormatPart
class_name ScreenPart

## ScreenPart - a recording camera's flip screen in a format's world (next/formats_as_data.md), a part a format with a camera
## among its things names: what the thing of role `role` sees from the point `point` of its make (a [FlipScreen]: mirrored, REC,
## the take's running timecode, the two audio meters), shown on its make's face `face` - built with each set and wherever a stop
## let it go, held until drawn ([ViewReady]: a render never records it blank), placed where the thing's sway has taken the point
## each frame as the parts are posed ([method pose]: so it goes after the parts that sway it, the work's layers among them). ITS
## METERS SHOW WHAT IS HEARD: live, the Master as the panel's [LevelMeter] reads it - the voice, the hands, the room, a song. An
## export's render plays nothing as it records, so there they show what the take says was heard: the voice as the take measured it
## at the capsule (the document's `mic_voice`, [member VoiceFX.meter]) at the recorder's input gain and the hands' sounds ([method
## HandsPart.peak_at]) - two peaks added as they could meet at worst, so a peak is never missed. Silence reads as silence: the
## voice's meter at its floor adds nothing, whatever the gain ([method VoiceFX.meter_at]), so what is shown is only what is heard
## - the hands' quiet room tone among it.
##
## Test: tests/studio/studio_screen_check.gd (its pixels), studio_live_check (bound to the stage's world, drawing every frame).

const FIELDS := {
	"role": {"label": "Camera", "type": "ref", "to": "roles", "default": "camera",
		"blurb": "The role of the thing whose screen it is."},
	"face": {"label": "Face", "type": "key", "default": "screen",
		"blurb": "The face of that thing's make the picture is shown on."},
	"point": {"label": "Lens", "type": "key", "default": "lens",
		"blurb": "The point of that thing's make it sees from, facing the make's front."},
	"hide_layer": {"label": "Its own layer", "type": "whole", "default": 2,
		"blurb": "The render layer its own things are on: what it never sees."},
}

var _screen: FlipScreen = null
var _ready_v: ViewReady = null
var _stood: Dictionary = {}
var _subs: Object = null


func bind_captions(subs: Variant) -> bool:
	_subs = subs
	return false


func advance(_features: Variant, delta: float, _bookend: float) -> void:
	var stood: Dictionary = format.world_set
	if stood.is_empty():
		return
	if stood != _stood or _screen == null:
		_stood = stood
		_mount()
	if _screen == null:
		return
	var t := heard_now(_subs, maxf(format.feed.show_time(), 0.0))
	_screen.set_time(t)
	var lv := _levels(t)
	_screen.set_levels(lv.x, lv.y, delta)


## Placed each frame as the parts are posed, where its thing's sway has taken the lens (after the parts that sway it).
func pose(_t: float) -> void:
	if _screen != null and not _stood.is_empty():
		_screen.place(_lens())


## Its pictures let go at a session's end; built again with the set still standing when the show comes back.
func release() -> void:
	_subs = null
	_let_go()
	if _ready_v != null:
		_ready_v.let_go()


func _exit_tree() -> void:
	_let_go()


func _mount() -> void:
	_let_go()
	var rigs: Dictionary = _stood.get("rigs", {})
	var role := String(setting("role"))
	if not rigs.has(role):
		return
	_lens_rig = rigs[role]
	_lens_point = String(setting("point"))
	_screen = FlipScreen.new()
	add_child(_screen)
	var world: World3D = format.stage.find_world_3d() if format.stage != null else format.world_root.get_world_3d()
	_screen.mount(self, world, _lens(), format.world_env, int(setting("hide_layer")))
	var face := (rigs[role] as PropRig).face(String(setting("face")))
	if face != null:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = _screen.texture()
		face.material_override = mat
	# (a render holds until the screen has drawn: it is part of the frame, never recorded blank)
	if _ready_v == null:
		_ready_v = ViewReady.new(format.feed, "the flip screen")
	_ready_v.bound()


func _let_go() -> void:
	if _screen != null:
		_screen.release()
		_screen.queue_free()
		_screen = null


## Where it sees from now: its thing's point, where the thing stands (and has swayed to), facing as the thing does.
func _lens() -> Transform3D:
	var p: Variant = _lens_rig.point_in_thing(_lens_point)
	var local: Vector3 = p if p is Vector3 else Vector3.ZERO
	return Transform3D(_lens_rig.node.transform.basis, _lens_rig.node.transform * local)


var _lens_rig: PropRig = null   # the thing it sees from and the point of it ([method _mount])
var _lens_point := ""


## What its meters show at [param t] (each ear, dBFS): live, everything heard as the panel's meter reads it (the Master,
## [method Mixer.peak]); in an export's render, whose sound is not played as it records, the take's voice at the capsule and the
## hands' sounds, together.
func _levels(t: float) -> Vector2:
	if not Graphics.exporting():
		return Mixer.peak(&"master")
	_read_document()
	var heard := format.heard_peak(t)
	if _voice.is_empty():
		return heard
	var gain := format.heard_gain()
	var voice := VoiceFX.meter_at(_voice, t) + Vector2(gain, gain)
	return Vector2(_added_db(heard.x, voice.x), _added_db(heard.y, voice.y))


## Two levels [param a] and [param b] (dB) as they could meet at worst, added.
static func _added_db(a: float, b: float) -> float:
	return linear_to_db(db_to_linear(a) + db_to_linear(b))


# the voice as the microphone received it, each ear a byte at a time ([member VoiceFX.meter])
var _voice := PackedByteArray()
var _voice_key := 0
var _seen := -2


## The take's voice at the capsule, as the document says, where it changed ([LiveDocument], counted; never a frame's work).
func _read_document() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	var v := LiveDocument.version(_subs)
	if v >= 0 and v == _seen:
		return
	_seen = v
	var d: Dictionary = _subs.get("document") if _subs.get("document") is Dictionary else {}
	var mv := String(d.get("mic_voice", ""))
	if mv.hash() != _voice_key:
		_voice_key = mv.hash()
		_voice = Marshalls.base64_to_raw(mv) if not mv.is_empty() else PackedByteArray()


## What the camera among format [param key]'s things sees through, its things stood as [param rigs]: `{xf, fov, aspect}`; {} where
## the format names no such part or its camera is not among them.
static func sees(key: String, rigs: Dictionary) -> Dictionary:
	var mine := Format.part_settings(key, "screen")
	var rig: PropRig = rigs.get(String(mine.get("role", FIELDS["role"]["default"]))) if not mine.is_empty() else null
	var at: Variant = rig.point_in_thing(String(mine.get("point", FIELDS["point"]["default"]))) if rig != null else null
	if not (at is Vector3):
		return {}
	var out := rig.node.transform.basis.z.normalized()
	return {"xf": Transform3D(Basis.looking_at(out, rig.node.transform.basis.y.normalized()),
		rig.node.transform * (at as Vector3) + out * FlipScreen.AHEAD), "fov": FlipScreen.FOV, "aspect": float(FlipScreen.SIZE.x)
			/ float(FlipScreen.SIZE.y)}

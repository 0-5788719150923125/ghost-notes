extends RefCounted
class_name MadeApart

## MadeApart - what the show makes beside its take ([Mixer]'s `made` track), kept in a file of its own as a render plays it, so
## the same video can be heard with another take ([DubFile]): every frame of the track from the render's first, as 32-bit floats
## at the mix rate, both ears, and beside it `{rate, take_from (the second of the file the take began at), heard (whether anything
## was)}`.
##
## Begun with the render (`--made-to FILE`), drained once a frame, told as the take starts, ended as the session does.

## How much of the track is held between two frames of a render (seconds).
const HELD := 1.0

var _path := ""
var _file: FileAccess = null
var _tap: AudioEffectCapture = null
var _from := -1
var _heard := false


func _init(path: String) -> void:
	_path = path
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null:
		push_warning("ghost: what the show makes could not be kept apart at %s" % path)
		return
	_tap = AudioEffectCapture.new()
	_tap.buffer_length = HELD
	AudioServer.add_bus_effect(AudioServer.get_bus_index(Mixer.bus(&"made")), _tap)


## What the track played since the last frame, written.
func drain() -> void:
	if _tap == null:
		return
	var n := _tap.get_frames_available()
	if n <= 0:
		return
	var got := _tap.get_buffer(n)
	if not _heard:
		_heard = got.count(Vector2.ZERO) < got.size()
	_file.store_buffer(got.to_byte_array())


## The take starts now: what is mixed next is its first sample.
func take_starts() -> void:
	if _tap != null and _from < 0:
		_from = _tap.get_pushed_frames()


## The last of it written, and what it is beside it.
func end() -> void:
	if _tap == null:
		return
	drain()
	_file.close()
	_tap = null
	var rate := int(AudioServer.get_mix_rate())
	Files.write_text(_path.get_basename() + ".json",
		JSON.stringify({"rate": rate, "take_from": maxf(float(_from), 0.0) / float(rate), "heard": _heard}))

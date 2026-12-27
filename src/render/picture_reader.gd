extends RefCounted
class_name PictureReader

## PictureReader - what a viewport draws, read off the graphics card a few frames later with nothing waiting for it: the frames go
## on while it is copied ([method RenderingDevice.texture_get_data_async]).
##
##   var reader := PictureReader.new(viewport, func(image: Image) -> void: ...)
##   reader.ask()                        # once a frame drawn; one too many on the way is not begun
##
## WHAT IS HANDED ON COMES BETWEEN TWO OF THE CARD'S FRAMES: a texture updated from inside the callable keeps its old picture,
## with no error. Keep the image and update in a [method Node._process] ([GhostSides]).
##
## A picture the same as the one before is not handed on ([member again] hands the next whatever it is). A renderer with no
## device of its own (the Compatibility one) is read the plain way, which waits.
##
## Test: tests/app/stage_process_check.gd.

## The most on their way at once.
const MOST := 3

## Hand on the next picture though it is the last one's twin.
var again := true

var _of: SubViewport
var _done: Callable
var _on_way := 0
var _last := PackedByteArray()


func _init(of: SubViewport, done: Callable) -> void:
	_of = of
	_done = done


func ask() -> void:
	if _on_way >= MOST:
		return
	var size := _of.size
	var device := RenderingServer.get_rendering_device()
	if device == null:
		var image := _of.get_texture().get_image()
		if image != null:
			image.convert(Image.FORMAT_RGBA8)
			_got(image.get_data(), image.get_size())
		return
	var rid := RenderingServer.texture_get_rd_texture(_of.get_texture().get_rid())
	if not rid.is_valid():
		return
	_on_way += 1
	if device.texture_get_data_async(rid, 0, _came.bind(size)) != OK:
		_on_way -= 1


func _came(data: PackedByteArray, size: Vector2i) -> void:
	_on_way -= 1
	_got(data, size)


func _got(data: PackedByteArray, size: Vector2i) -> void:
	# (asked for as the viewport changed its size: what came is of neither)
	if data.size() != size.x * size.y * 4:
		return
	if not again and data == _last:
		return
	again = false
	_last = data
	_done.call(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, data))

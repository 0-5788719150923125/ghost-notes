extends RefCounted
class_name PicturesRead

## PicturesRead - pictures read from their files away from the app's thread, by key: a book's, a screen's, those over a frame.
## Each is decoded on a worker, its mipmaps made ([PictureMips]: a cut-out's ground kept out of every size), and lands as a
## texture, a few a frame; its size is known before it, from its header, so nothing laid out waits for a picture. A drawing is
## also had as its ink alone ([method inked]). What a key's file is is the owner's to say ([member path_of]); a picture painted
## again is a new file, the old ones let go by [method forget].
##
## A picture asked for with [param wait] false is null until it has landed: what is drawn every frame asks so. With it true it is
## there, read here where it must be: a render, a test, a page drawn once.
##
## A file that may be painted again under its own name is asked for by its path ([method latest]): read again once its time is
## another, the picture there before shown until it lands. What its owner measures of one ([member measure]) is worked as it is
## read, on the worker, and kept beside it ([method measured]).
##
## Its owner calls [method release] as it goes; let go without it, what it was reading is let go too. Test:
## tests/render/pictures_read_unit.gd.

## How many decoded pictures become textures in one frame (each an upload to the graphics card).
const LAND_PER_FRAME := 3

## A key's file ("" for none): `func(key: String) -> String`.
var path_of: Callable
## The textures landed: a file -> its texture, null where it could not be read.
var textures := {}

## What else is worked of a picture as it is read, on the worker that reads it: `func(img: Image) -> Variant` (holding nothing of
## an owner that may go); none, nothing.
var measure := Callable()

var _times := {}                 # a file -> its time as it was read ([method latest])
var _measured := {}              # a file -> what its owner measured of it ([member measure])
var _loading := {}               # a file -> `{box, task}`, the task writing its decoded image into its box
var _sizes := {}                 # a file -> its size, as its header says it
var _inked := {}                 # a file and an ink -> the drawing as ink ([method inked])
var _landed_frame := -1
var _landed_n := 0


func _init(of_key: Callable) -> void:
	path_of = of_key


func _path(key: String) -> String:
	return String(path_of.call(key)) if not key.is_empty() else ""


## Picture [param key]'s size, from its file's header where it is not read yet (its reading begun): ZERO for none.
func size_of(key: String) -> Vector2:
	var path := _path(key)
	if path.is_empty():
		return Vector2.ZERO
	if textures.get(path) != null:
		return (textures[path] as Texture2D).get_size()
	if _sizes.has(path):
		return _sizes[path]
	var size := ImageHeader.size_of(path)
	if size != Vector2i.ZERO:
		_read_away(path)
		_sizes[path] = Vector2(size)
		return _sizes[path]
	var t := texture_for(key)
	return t.get_size() if t != null else Vector2.ZERO


## Picture [param key]'s texture, null for none - or, with [param wait] false, for one that has not landed yet, its reading begun.
func texture_for(key: String, wait := true) -> Texture2D:
	var path := _path(key)
	if path.is_empty():
		return null
	if not wait:
		land()
	if textures.has(path):
		return textures[path]
	if _loading.has(path):
		var done := _done(path)
		if done and (wait or _may_land()):
			_take(path)
			return textures[path]
		if not wait:
			return null
		# ...one asked for now whose read is still queued behind others is read here, never waited for (the queue may be long);
		# its worker's read is let go when it lands
	elif not wait:
		_read_away(path)
		return null
	_put(path, _read(path, measure))
	return textures[path]


## The picture at [param path] as it is now, null for none: read again where its file changed - here with [param wait] true, else
## on a worker, what was there before (null for nothing) given until it has landed ([method take]).
func latest(path: String, wait := true) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var at := FileAccess.get_modified_time(path)
	if textures.has(path) and int(_times.get(path, -1)) == at:
		return textures[path]
	if wait:
		_times[path] = at
		_put(path, _read(path, measure))
	elif not _loading.has(path) or int((_loading[path] as Dictionary).get("at", -1)) != at:
		if _loading.has(path):
			Workers.release(int((_loading[path] as Dictionary)["task"]))
			_loading.erase(path)
		_read_away(path)
		_loading[path]["at"] = at
	return textures.get(path)


## Those asked for by path and read since, put up: whether any was.
func take() -> bool:
	var any := false
	for path: String in _loading.keys():
		if (_loading[path] as Dictionary).has("at") and _done(path):
			_times[path] = int(_loading[path]["at"])
			textures.erase(path)
			_take(path)
			any = true
	return any


## Whether any asked for is still being read.
func reading() -> bool:
	return not _loading.is_empty()


## What was measured of the picture at [param path] as it was read ([member measure]), [param none] where it was not.
func measured(path: String, none: Variant = null) -> Variant:
	var got: Variant = _measured.get(path)
	return got if got != null else none


## Every picture whose file is not in folder [param dir] let go.
func keep_only(dir: String) -> void:
	for path: String in textures.keys():
		if not path.begins_with(dir + "/"):
			textures.erase(path)
			_times.erase(path)
			_measured.erase(path)


## Every picture [param other] has read, had here too: nothing is decoded twice.
func share(other: PicturesRead) -> void:
	textures.merge(other.textures, true)
	_times.merge(other._times, true)
	_measured.merge(other._measured, true)


## Pictures [param keys] started on a worker where they are not read yet, so they are there before they are shown.
func warm(keys: Array) -> void:
	for k: Variant in keys:
		var path := _path(String(k))
		if not path.is_empty() and not textures.has(path):
			_read_away(path)


## Pictures read away and done become textures, a few a frame, whether or not they are asked for yet: a decoded picture is never
## held waiting for whoever shows it.
func land() -> void:
	if _loading.is_empty() or Engine.get_process_frames() == _landed_frame and _landed_n >= LAND_PER_FRAME:
		return
	for path: String in _loading.keys():
		if not _done(path):
			continue
		if not textures.has(path) and not _may_land():
			return
		_take(path)


## [param key]'s drawing as ink of [param ink]: white taken out, what is left drawn in that ink ([method as_ink]).
## A drawing is generated black on white (an image model draws that reliably, not transparency), so a page needs only the lines;
## darkness becomes coverage, so a hatched gray is a lighter stroke.
func inked(key: String, ink: Color) -> Texture2D:
	var path := _path(key)
	if path.is_empty():
		return null
	var held := "%s|%s" % [path, ink.to_html()]
	if not _inked.has(held):
		var img := Image.load_from_file(path)
		var lines := as_ink(img, ink) if img != null and not img.is_empty() else null
		if lines != null:
			lines.generate_mipmaps()
		_inked[held] = ImageTexture.create_from_image(lines) if lines != null else null
	return _inked[held]


## [param img] as ink of color [param ink] on transparency: white (>= 235) is paper, black (<= 60) is full ink, between is a
## lighter stroke; shrunk first (a pass over every pixel; a page never shows it larger than half its width) and cropped to the
## ink with a hair of margin, as the white border an image model draws would make every sketch look small in its space.
static func as_ink(img: Image, ink: Color) -> Image:
	img = img.duplicate()
	var s := minf(1.0, 900.0 / float(maxi(img.get_width(), img.get_height())))
	if s < 1.0:
		img.resize(int(img.get_width() * s), int(img.get_height() * s), Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_L8)
	var lum := img.get_data()
	var out := PackedByteArray()
	out.resize(lum.size() * 4)
	var r := ink.r8
	var g := ink.g8
	var b := ink.b8
	for i in lum.size():
		out[i * 4] = r
		out[i * 4 + 1] = g
		out[i * 4 + 2] = b
		out[i * 4 + 3] = clampi((235 - int(lum[i])) * 255 / 175, 0, 255)
	var ink_img := Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, out)
	var used := ink_img.get_used_rect()
	if used.size.x > 8 and used.size.y > 8:
		ink_img = ink_img.get_region(used.grow(6).intersection(Rect2i(Vector2i.ZERO, ink_img.get_size())))
	return ink_img


## The pictures read and the drawings made let go: each is another file now.
func forget() -> void:
	textures = {}
	_times = {}
	_measured = {}
	_inked = {}


## The pictures still being read let go, never waited for ([Workers]).
func release() -> void:
	for path: String in _loading:
		Workers.release(int((_loading[path] as Dictionary)["task"]))
	_loading = {}


## The picture at [param path] decoded, with its mipmaps, and what [param by] measures of it: `{img, measured}`, {} for none.
static func _read(path: String, by: Callable) -> Dictionary:
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return {}
	var out := {"measured": by.call(img) if by.is_valid() else null}
	PictureMips.make(img)
	out["img"] = img
	return out


func _put(path: String, got: Dictionary) -> void:
	textures[path] = ImageTexture.create_from_image(got["img"]) if got.has("img") else null
	if got.get("measured") != null:
		_measured[path] = got["measured"]
	else:
		_measured.erase(path)


func _read_away(path: String) -> void:
	if _loading.has(path):
		return
	var box := {}
	var by := measure
	var task := WorkerThreadPool.add_task(func() -> void: box["got"] = _read(path, by), false, "a picture")
	_loading[path] = {"box": box, "task": task}


func _done(path: String) -> bool:
	return WorkerThreadPool.is_task_completed(int((_loading[path] as Dictionary)["task"]))


## The read of [param path], done, taken: its texture made, unless it was read here meanwhile.
func _take(path: String) -> void:
	var l: Dictionary = _loading[path]
	WorkerThreadPool.wait_for_task_completion(int(l["task"]))
	_loading.erase(path)
	if not textures.has(path):
		_put(path, (l["box"] as Dictionary).get("got", {}))


## Whether another decoded picture may become a texture this frame ([constant LAND_PER_FRAME]).
func _may_land() -> bool:
	var f := Engine.get_process_frames()
	if f != _landed_frame:
		_landed_frame = f
		_landed_n = 0
	_landed_n += 1
	return _landed_n <= LAND_PER_FRAME


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:          # (no method of its own is called as it goes: [method release], inline)
		for path: String in _loading:
			Workers.release(int((_loading[path] as Dictionary)["task"]))

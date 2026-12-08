class_name BookPictures
extends RefCounted

## BookPictures - the pictures a book's pages print, by key ([TypesetPages]'s `pictures`): each read on a worker and landed as a
## texture a few a frame, a sketch as ink alone ([method sketch_of]), and each one's size as the page lays it ([method size_of]).
## Its pages hold it ([BookPagesPart]); the bound book's cover, the page drawn and a book's other parts draw from it.

## How many decoded pictures become textures in one frame (each an upload to the graphics card).
const LAND_PER_FRAME := 3

var textures := {}                       # path -> Texture2D, null where it could not be read
## Pictures read on a worker ([method texture_for] with `wait` false, [method warm]): path -> `{box, task}`, the task writing its
## decoded image (mipmaps made) into its box; each lands as a texture where it is next asked for, a few a frame.
var _loading := {}
var _sizes := {}                         # path -> its picture's size as its header says it ([method size_of])
var _sketches := {}                      # path and ink -> the sketch as ink ([method sketch_of])
var _landed_frame := -1
var _landed_n := 0


## Picture [param key]'s size as the page lays it: a sketch at the size of its ink in [param ink] (what is drawn), a picture at
## its file's own size, read from its header - the layout never waits for every picture to be decoded.
func size_of(key: String, ink: Color) -> Vector2:
	if String(Illustrations.entry(key).get("placement", "")) == "sketch":
		var st := sketch_of(key, ink)
		return Vector2(st.get_size()) if st != null else Vector2.ZERO
	var path := Illustrations.path_for(key) if not key.is_empty() else ""
	if path.is_empty():
		return Vector2.ZERO
	if textures.get(path) != null:
		return Vector2((textures[path] as Texture2D).get_size())
	if _sizes.has(path):
		return _sizes[path]
	var size := ImageHeader.size_of(path)
	if size != Vector2i.ZERO:
		warm([key])
		_sizes[path] = Vector2(size)
		return _sizes[path]
	var t := texture_for(key)
	return Vector2(t.get_size()) if t != null else Vector2.ZERO


## Picture [param key]'s texture, null for none, a cut-out's ground kept out of every size of it ([PictureMips]). With [param
## wait] false it is never read here: a picture not yet read is started on a worker and null comes back until it has landed (what
## is drawn each frame asks so, and draws it once it is there); with it true one not read yet is read now, one on its way waited
## for.
func texture_for(key: String, wait := true) -> Texture2D:
	if key.is_empty():
		return null
	var path := Illustrations.path_for(key)
	if path.is_empty():
		return null
	if not wait:
		_land_some()
	if textures.has(path):
		return textures[path]
	if _loading.has(path):
		var l: Dictionary = _loading[path]
		var done := WorkerThreadPool.is_task_completed(int(l["task"]))
		if not wait and (not done or not _may_land()):
			return null
		if done:
			WorkerThreadPool.wait_for_task_completion(int(l["task"]))
			_loading.erase(path)
			var got: Variant = (l["box"] as Dictionary).get("img")
			textures[path] = ImageTexture.create_from_image(got) if got is Image else null
			return textures[path]
		# ...one asked for now whose read is still queued behind others is read here, never waited for (the queue may be long);
		# its worker's read is let go when it lands
	elif not wait:
		_read_away(path)
		return null
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		textures[path] = null
		return null
	PictureMips.make(img)
	var tex := ImageTexture.create_from_image(img)
	textures[path] = tex
	return tex


## Pictures [param keys] started on a worker where they are not read yet, so they are there before they are shown.
func warm(keys: Array) -> void:
	for k: Variant in keys:
		var path := Illustrations.path_for(String(k)) if not String(k).is_empty() else ""
		if not path.is_empty() and not textures.has(path):
			_read_away(path)


func _read_away(path: String) -> void:
	if _loading.has(path):
		return
	var box := {}
	var task := WorkerThreadPool.add_task(func() -> void:
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			PictureMips.make(img)
			box["img"] = img, false, "a book's picture")
	_loading[path] = {"box": box, "task": task}


## Pictures read away and done become textures, a few a frame, whether or not they are asked for yet: a decoded picture is
## never held waiting for its spread.
func _land_some() -> void:
	if _loading.is_empty() or Engine.get_process_frames() == _landed_frame and _landed_n >= LAND_PER_FRAME:
		return
	for path: Variant in _loading.keys():
		var l: Dictionary = _loading[path]
		if not WorkerThreadPool.is_task_completed(int(l["task"])):
			continue
		if textures.has(path):
			WorkerThreadPool.wait_for_task_completion(int(l["task"]))
			_loading.erase(path)           # read here meanwhile: the worker's copy is let go
			continue
		if not _may_land():
			return
		WorkerThreadPool.wait_for_task_completion(int(l["task"]))
		_loading.erase(path)
		var got: Variant = (l["box"] as Dictionary).get("img")
		textures[path] = ImageTexture.create_from_image(got) if got is Image else null


## Whether another decoded picture may become a texture this frame ([constant LAND_PER_FRAME]).
func _may_land() -> bool:
	var f := Engine.get_process_frames()
	if f != _landed_frame:
		_landed_frame = f
		_landed_n = 0
	_landed_n += 1
	return _landed_n <= LAND_PER_FRAME


## [param key]'s picture as ink of [param ink]: white taken out, what is left drawn in that ink. A sketch is generated black on
## white (an image model draws that reliably, not transparency), so the page needs only the lines. Darkness becomes coverage, so
## a hatched gray is a lighter stroke. Kept per file and ink; shrunk first (a GDScript pass over every pixel; the page never shows
## it larger than half its width).
func sketch_of(key: String, ink: Color) -> Texture2D:
	var path := Illustrations.path_for(key) if not key.is_empty() else ""
	if path.is_empty():
		return null
	var ck := "%s|%s" % [path, ink.to_html()]
	if _sketches.has(ck):
		return _sketches[ck]
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		_sketches[ck] = null
		return null
	_sketches[ck] = ink_texture(img, ink)
	return _sketches[ck]


## [param img] as ink of color [param ink] on transparency, cropped to the ink ([method BookKit.ink_image]).
static func ink_texture(img: Image, ink: Color) -> ImageTexture:
	var ink_img := BookKit.ink_image(img, ink)
	ink_img.generate_mipmaps()
	return ImageTexture.create_from_image(ink_img)


## A reroll is a new file: the pictures read and the sketches made let go.
func forget() -> void:
	textures = {}
	_sketches = {}


## The pictures still being read let go, never waited for ([Workers]).
func release() -> void:
	for path: Variant in _loading:
		Workers.release(int((_loading[path] as Dictionary)["task"]))
	_loading = {}


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:          # (no method of its own is called as it goes: [method release], inline)
		for path: Variant in _loading:
			Workers.release(int((_loading[path] as Dictionary)["task"]))

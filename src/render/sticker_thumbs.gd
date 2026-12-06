extends RefCounted
class_name StickerThumbs

## StickerThumbs - small pictures of picture files for a card's rows and tiles (a sticker book's drawings and sets on the Dex's
## shelf, [StickerShelf], and a game episode's Props card; the Reference card's sheets; what an episode's agents painted, on the
## Pictures card): each file read and made small on a worker (a cut-out's ground kept out of its edge, [PictureMips]), once for
## each time it is written, and held. Null until it is read.

## The longest side of a picture made small (pixels).
const SIDE := 256

var side := SIDE          # the longest side of each made small, set before the first is asked for
var _held := {}          # "path|modified" -> Image, or null while it is read
var _lock := Mutex.new()
var _tasks: Array = []   # the readings under way, each waited for once done ([method settle])


## The small picture of the file at [param path], or null while it is read (its reading begun on a worker, once).
func of(path: String) -> Variant:
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	var key := "%s|%d" % [path, FileAccess.get_modified_time(path)]
	_lock.lock()
	var known := _held.has(key)
	var img: Variant = _held.get(key)
	if not known:
		_held[key] = null
	_lock.unlock()
	_reap()
	if not known:
		_tasks.append(WorkerThreadPool.add_task(_read.bind(path, key, side)))
	return img


## The readings that are done, waited for (at once: they are done) and let go.
func _reap() -> void:
	for id: Variant in _tasks.duplicate():
		if WorkerThreadPool.is_task_completed(int(id)):
			WorkerThreadPool.wait_for_task_completion(int(id))
			_tasks.erase(id)


## Every reading under way handed to [Workers] as its owner goes ([method Workers.release]), never waited for here.
func release() -> void:
	for id: Variant in _tasks:
		Workers.release(int(id))
	_tasks.clear()


## Every reading under way waited for: before what it reads goes, or the process ends.
func settle() -> void:
	for id: Variant in _tasks:
		WorkerThreadPool.wait_for_task_completion(int(id))
	_tasks.clear()


func _read(path: String, key: String, px: int) -> void:
	var img := Image.load_from_file(path)
	if img != null and not img.is_empty():
		PictureMips.small(img, px)
	_lock.lock()
	_held[key] = img
	_lock.unlock()

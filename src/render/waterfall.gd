extends RefCounted
class_name Waterfall

## Waterfall - a picture rolling down a row at a time, as data (data/waterfalls/, [constant SCHEMA]): a radio's band, a room's
## sound, any levels over time. What a row shows is its maker's (`func(t: float, heard: Variant) -> PackedFloat32Array`: a level 0
## to 1 a column at show time [param t], from what was [param heard] then, null for nothing); it is called on a worker too, so it
## reads only what it captured.
##
## The rows made are kept in a ring ([member image], the newest at row [method top]: a face draws it rolled there), each in the
## palette's colors, and what each was heard with where its caller says so; where the show jumps (a scrub, a reading begun
## mid-way, its first frame) the rows before are made again on a worker ([method _refill]), with what was heard there before, so
## the picture is always full. [member trace] is the newest rows eased into: a line over it.
##
## Test: tests/render/waterfall_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"columns": {"type": "count", "min": 1, "max": 2048, "default": 200, "blurb": "How many levels a row has."},
	"rows": {"type": "count", "min": 2, "max": 2048, "default": 120, "blurb": "How many rows it shows."},
	"rate": {"type": "number", "min": 0.1, "max": 60.0, "default": 24.0, "blurb": "How many rows a second it makes."},
	"ease": {"type": "fraction", "default": 0.5, "blurb": "How far its line goes toward each newest row."},
	"keeps": {"type": "count", "max": 1000000, "default": 30000,
		"blurb": "How many rows' heard is kept, the nearest the show's place."},
	"palette": {"type": "list", "required": true, "of": {"type": "record", "fields": {
		"at": {"type": "fraction", "required": true, "blurb": "The level."},
		"color": {"type": "color", "required": true, "blurb": "Its color."}}},
			"blurb": "Its colors, low to high, eased between."}}}
## The most rows one frame makes itself, past which the picture is made again on a worker.
const MOST_A_FRAME := 8

## The rows up to `to` to be made again on a worker: what makes a row, what was kept of them, the ring's size, its pace and
## palette, and the picture handed back.
class Refill extends RefCounted:
	var to := 0
	var make := Callable()
	var heard := {}
	var size := Vector2i.ZERO
	var pace := 1.0
	var lut := PackedByteArray()
	var image: Image = null


var image: Image                  # the rows, a ring: row r at image row [method row_y]
var texture: ImageTexture
var head := -1                    # the newest row made: its moment times the rate
var trace := PackedFloat32Array() # the newest rows eased into, each column 0 to 1
var columns := 0
var rows := 0
var rate := 1.0
var _ease := 0.5
var _keeps := 0
var _lut := PackedByteArray()     # the palette, 256 colors RGBA8
var _line: Image                  # one row's colors, laid into the ring
var _heard := {}                  # a row -> what it was made with, where kept
var _task := -1                   # the picture being made again on a worker ([method _refill]), and what it hands back
var _box: Refill = null
var _next: Refill = null                   # a refill asked for while one runs: started once that one is in, which is then stale


func _init(row: Dictionary) -> void:
	columns = int(row["columns"])
	rows = int(row["rows"])
	rate = float(row["rate"])
	_ease = float(row["ease"])
	_keeps = int(row["keeps"])
	_lut = palette(row["palette"])
	image = Image.create_empty(columns, rows, false, Image.FORMAT_RGBA8)
	_line = Image.create_empty(columns, 1, false, Image.FORMAT_RGBA8)
	image.fill(Color8(_lut[0], _lut[1], _lut[2]))
	texture = ImageTexture.create_from_image(image)
	trace.resize(columns)


## The rows due by show time [param t] made by [param make] with what is [param heard] now and laid in; [param keep]: what is
## heard is kept with them. True when anything changed. A jump back, or on by more than a frame makes, is made again on a worker.
func tick(t: float, make: Callable, heard: Variant = null, keep := false) -> bool:
	var changed := _land()
	var now := int(floor(t * rate))
	if now == head:
		return changed
	var jumped := head < 0 or now < head or now - head > MOST_A_FRAME
	if jumped:
		_refill(now - 1, make)
		head = now - 1
	for r in range(head + 1, now + 1):
		if keep:
			_keep(r, heard)
		var row: PackedFloat32Array = make.call(float(r) / rate, heard)
		_lay(r, row)
		for c in columns:
			trace[c] = row[c] if jumped else lerpf(trace[c], row[c], _ease)
		jumped = false
	head = now
	texture.update(image)
	return true


## Where its newest row lies, a share of its height: the picture is drawn from there down, then from its top.
func newest() -> float:
	return float(top()) / float(rows)


## A picture being made again on a worker waited for and laid in (a test's).
func settle() -> void:
	while _task >= 0:
		_land(true)


## The worker let go, never waited for, as this goes: it writes only into its box ([Workers]).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		Workers.release(_task)


## The image row the newest row is in: the picture is drawn from there down, then from the image's top.
func top() -> int:
	return row_y(head)


## The image row row [param r] is laid in: each newer row one up, round the ring.
func row_y(r: int) -> int:
	return posmod(-1 - r, rows)


## Rows of a palette [param stops] (`at`, `color`, in order) as 256 colors, RGBA8.
static func palette(stops: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(256 * 4)
	for i in 256:
		var x := float(i) / 255.0
		var col := Color.html(String((stops[0] as Dictionary)["color"]))
		for k in range(1, stops.size()):
			var lo: Dictionary = stops[k - 1]
			var hi: Dictionary = stops[k]
			col = Color.html(String(hi["color"]))
			if x <= float(hi["at"]):
				col = Color.html(String(lo["color"])).lerp(col,
					clampf(inverse_lerp(float(lo["at"]), float(hi["at"]), x), 0.0, 1.0))
				break
		out[i * 4] = col.r8
		out[i * 4 + 1] = col.g8
		out[i * 4 + 2] = col.b8
		out[i * 4 + 3] = 255
	return out


## The rows up to row [param to] made again on a worker ([method _made]), with what was kept of them, where the show jumps; asked
## while one runs, it waits for that one, which is then stale.
func _refill(to: int, make: Callable) -> void:
	var heard := {}
	for r in range(to - rows + 1, to + 1):
		if _heard.has(r):
			heard[r] = _heard[r]
	var job := Refill.new()
	job.to = to
	job.make = make
	job.heard = heard
	job.size = Vector2i(columns, rows)
	job.pace = rate
	job.lut = _lut
	if _task >= 0:
		_next = job
		return
	_start(job)


func _start(job: Refill) -> void:
	_box = job
	# (a function that holds the job: its own method would not, and the waterfall may go while the worker runs)
	if _task < 0:
		_task = WorkerThreadPool.add_task(func() -> void: Waterfall._made(job), false, "a waterfall")


## The refill in, where it is done (or waited for, [param wait]): laid under the rows made here since it was asked for,
## unless a newer one waits, which is started. True where the picture changed.
func _land(wait := false) -> bool:
	if _task < 0:
		return false
	if not wait and not WorkerThreadPool.is_task_completed(_task):
		return false
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var made := _box.image
	var landed := false
	if made != null and _next == null:
		for r in range(maxi(_box.to + 1, head - rows + 1), head + 1):
			made.blit_rect(image, Rect2i(0, row_y(r), columns, 1), Vector2i(0, row_y(r)))
		image = made
		texture.update(image)
		landed = true
	if _next != null:
		var job := _next
		_next = null
		_start(job)
	return landed


## Job [param job]'s rows up to its `to`, each in its place round the ring, in its palette's colors: a worker's, touching nothing
## but what it is handed.
static func _made(job: Refill) -> void:
	var size := job.size
	var px := PackedByteArray()
	px.resize(size.x * size.y * 4)
	for r in range(job.to - size.y + 1, job.to + 1):
		var levels: PackedFloat32Array = job.make.call(float(r) / job.pace, job.heard.get(r))
		_colored(levels, job.lut, px, posmod(-1 - r, size.y) * size.x * 4)
	job.image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, px)


## What row [param r] was [param heard] with kept, so it is made again with it; the farthest from it let go past `keeps`.
func _keep(r: int, heard: Variant) -> void:
	_heard[r] = heard
	if _heard.size() > _keeps:
		for k: int in _heard.keys():
			if absi(k - r) > _keeps / 2:
				_heard.erase(k)


## Row [param r]'s [param levels] in the palette's colors, laid into the ring.
func _lay(r: int, levels: PackedFloat32Array) -> void:
	var px := PackedByteArray()
	px.resize(columns * 4)
	_colored(levels, _lut, px, 0)
	_line.set_data(columns, 1, false, Image.FORMAT_RGBA8, px)
	image.blit_rect(_line, Rect2i(0, 0, columns, 1), Vector2i(0, row_y(r)))


static func _colored(levels: PackedFloat32Array, lut: PackedByteArray, px: PackedByteArray, base: int) -> void:
	for c in levels.size():
		var k := int(clampf(levels[c], 0.0, 1.0) * 255.0) * 4
		for j in 4:
			px[base + c * 4 + j] = lut[k + j]

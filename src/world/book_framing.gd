extends FormatPart
class_name BookFramingPart

## BookFramingPart - what of a book its page camera frames ([PageCameraPart], answering its `page_shot`; its pages and bound book
## before it in its definition, `the_pages`, `the_bound_book`): a wide look at the spread most of the time, closing in on the
## lines being read as the reading gets under way and pulling back before the leaf turns, as a pure function of the reading
## position, so a render frames what the live reading framed. A book a pen writes is framed on the line the pen writes
## (`book_writing_at`), looked for as far ahead as the camera looks ([method PageCameraPart.lead]); a pop-up book's bare spread is
## seen from its own wide look (`book_spread_bare`). It frames after the book has turned and laid out, through the book's own
## eye; the page camera moves it.
##
## A book framed by its pages (`close_on: page`, the pop-up book's) is a reading camera: close on the page being read - the left
## page from its first words, the right from as far ahead of its first word as the camera looks - and wide on the whole spread
## before each turn (from the camera row's `out_before` before the leaf lifts, timed by the next spread's first word and the
## book's turn lead, or by the last word read where nothing follows), held while the leaf turns and until the row's `in_after`
## after it lies still, then close on the new left page. Every look is fitted to the frame it is shown in ([method PageShot.fit],
## the lens on the frame's short side, [method Cameras.keep]): close, the page and what stands on it (`rise`) at the row's
## `page_fill` - across a portrait frame's width, up a landscape frame's height, some of the facing page beside it - and wide,
## the closed cover and the bare spread, the whole of it at its `spread_fill`.
##
## A book of frames (the part that answers `book_reading_at`: the frame read, [FramedScenesPart]) is framed by its camera's row
## of [Cameras] (the comic's `panels`): each cut a shot of the frame read, fitted to it - near enough that it fills between the
## row's `open` and `close` of the frame's height, all of it in shot where it must be seen whole - from an angle that walks a
## little each shot (its `swing`), through the row's `lens`; wide on the spread while the leaf turns.
##
## Test: tests/format/comic_camera_check.gd (a book of frames), tests/format/book_look_probe.gd (pictures).

## How the book is framed - its settings, a definition's to set ([FormatPart]): the wide look at one spread, the close look on
## the text being read, how much of a spread's words it spends closing in and pulling back (the spring does the easing).
const FIELDS := {
	"wide_dist": {"label": "Wide", "type": "num", "default": 5.3,
		"blurb": "How far the wide view of the spread stands (the book's units: a page is 1 wide)."},
	"wide_pitch": {"label": "Wide pitch", "type": "num", "default": 66.0,
		"blurb": "How steeply the wide view looks down (degrees above the desk)."},
	"local_dist": {"label": "Close", "type": "num", "default": 3.3,
		"blurb": "How near the close view comes at full Camera (a hand smaller on the page than type comes nearer)."},
	"local_pitch": {"label": "Close pitch", "type": "num", "default": 71.0,
		"blurb": "How steeply the close view looks down (degrees above the desk)."},
	"arc_in": {"label": "Closing in", "type": "num", "default": 0.12,
		"blurb": "The share of a spread's words the camera spends closing in on the text."},
	"arc_out": {"label": "Pulling back", "type": "num", "default": 0.12,
		"blurb": "The share of a spread's words it spends pulling back to wide before the turn."},
	"wide_aim": {"label": "Wide aim", "type": "vec3", "default": [0.0, 0.0, 0.06],
		"blurb": "Where the wide view aims (the book's units, from the spread's middle)."},
	"bare_view": {"label": "Bare spread", "type": "map", "default": {},
		"blurb": "The wide view of a spread with nothing standing on it (the book's `book_spread_bare`), `{dist, pitch, aim: [x, y, z]}` (none: as any spread; `close_on: page`, from its pitch, fitted to the frame)."},
	"local_aim": {"label": "Close aim", "type": "map",
		"default": {"across": 0.9, "up": 0.0, "lines": [-0.45, 0.5], "mid": 0.0, "scale": 1.0, "add": 0.05},
		"blurb": "Where the close view aims: `across` the share of the page out from the spine, `up` off the paper, and along the page `add + scale * (the line read, kept within `lines`, - mid)`."},
	"cover_view": {"label": "Cover shot", "type": "map", "default": {},
		"blurb": "A shot of the closed cover eased from as it opens, `{dist, pitch, aim: [x, y, z]}` (none: the spread framed half as wide on the closed half; `close_on: page`, from its pitch, fitted to the frame)."},
	"close_on": {"label": "Close on", "type": "text", "default": "line",
		"blurb": "What the close view frames: `line`, the line read; `page`, the page read, every view fitted to the frame and wide on the spread before each turn."},
	"tall_pitch": {"label": "Wide pitch, tall", "type": "num", "default": 0.0,
		"blurb": "How steeply the wide view looks down in a frame taller than it is wide (degrees; 0: as `wide_pitch`), so the spread fitted to its width stands on the desk rather than under the room past it (`close_on: page`)."},
	"rise": {"label": "Rise", "type": "num", "default": 0.0,
		"blurb": "How high what stands on a page reaches (the book's units), kept in a view fitted to the frame (`close_on: page`)."},
	"rise_at": {"label": "Rise at", "type": "num", "default": 0.0,
		"blurb": "Where on the page that height stands, toward the reader (the book's z, from the page's middle)."},
}

## How far past a page's paper its boards reach (the book's units): kept in a view fitted to the frame.
const BOARD := 0.03
## The closed cover shown at least this open (0 shut, 1 open) is open: the framing's still time counts from it.
const OPEN := 0.999
## A jump in the words' clock past this (seconds) is a seek: the spread it lands on has lain still a while.
const JUMP := 1.0

## How slowly the line read is followed down the page (seconds): the close aim's along-the-page part, heavily smoothed.
const LINE_TAU := 4.0

## The shot it hands the page camera ([method page_shot]), framed each frame once the pages are laid out.
var _shot := PageShot.new()
var _framed := false
var _reading_z := 0.0            # the line being read, as world z, heavily smoothed
var _shot_i := -1                # the frame read's shot this framing last drew for, and what it drew
var _fill := 1.0
var _walk := 0.0
var _vary := 0.0
var _seed := 0                   # the session's, for each frame's own draws


## The pages it frames (the part that answers `the_pages`): what is laid out and where the reading is.
var typeset: Object:
	get:
		if _typeset == null and format != null:
			_typeset = format.answerer("the_pages")
		return _typeset
var _typeset: Object = null

## The bound book it frames (the part that answers `the_bound_book`): the open spread, the turn, the opening and its eye.
var bound: Object:
	get:
		if _bound == null and format != null:
			_bound = format.answerer("the_bound_book")
		return _bound
var _bound: Object = null

## The part that answers `book_reading_at` (a book of frames': the frame read), null for a book read by its words - asked of the
## format once and kept.
var reading_by: Object:
	get:
		if not _reading_asked:
			_reading_asked = true
			_reading_by = format.answerer("book_reading_at") if format != null else null
		return _reading_by
var _reading_by: Object = null
var _reading_asked := false

## The camera that moves it (the format's `page_camera`, [PageCameraPart], reached by its key): how far ahead it looks, and its
## row.
var camera: Object:
	get:
		if (_camera == null or not is_instance_valid(_camera)) and format != null:
			_camera = format.part_by("page_camera")
		return _camera
var _camera: Object = null

## The views its settings say ([method _take_views]), made once they are known and again as a note changes them: the wide view,
## the wide view of a bare spread (null: as any spread), the close view and the closed cover's shot (null: none), and the close
## view's aim and the arc's shares, read off their settings.
var _wide: BookKit.View = null
var _bare: BookKit.View = null
var _close: BookKit.View = null
var _cover: BookKit.View = null
var _aim_across := 0.9
var _aim_up := 0.0
var _aim_lines := Vector2(-0.45, 0.5)
var _aim_mid := 0.0
var _aim_scale := 1.0
var _aim_add := 0.05
var _arc_in := 0.12
var _arc_out := 0.12

## A book of frames' row of [Cameras] (its camera's `camera`) and its lens, read as the Camera card's list changes.
var _row := {}
var _lens := 0.0
var _rows_seen: Array = []

## A book framed by its pages (`close_on: page`): what stands on a page (`rise`, `rise_at`); its camera row's fills and timing,
## read as the Camera card's list changes ([method _page_row]); the views fitted to the frame, made again as its shape or lens
## changes ([method _take_fits]): the close view of the left page (the right's its mirror), the wide view, the bare spread's and
## the closed cover's (null: none).
var _by_page := false
var _rise := 0.0
var _rise_at := 0.0
var _tall_pitch := 0.0
var _page_fill := 0.94
var _spread_fill := 0.84
var _out_before := 3.0
var _in_after := 0.5
var _page_rows_seen: Array = []
var _page_row_read := false
var _aspect_seen := 0.0
var _fov_seen := 0.0
var _paged_close: BookKit.View = null
var _paged_wide: BookKit.View = null
var _paged_bare: BookKit.View = null
var _paged_cover: BookKit.View = null
## Each page's first and last word (layout indices, -1 for none), taken as the pages are laid out again.
var _pages_seen: Object = null
var _page_first := PackedInt32Array()
var _page_last := PackedInt32Array()
## The page the reading camera is on (-1 the whole spread, 0 left, 1 right), the side its close view was last on, when the
## open spread came to lie still (the words' clock; INF while a leaf turns or the cover is shut) and the clock last framed at.
var _want := -1
var _side := 0
var _still_at := INF
var _last_now := -INF


## The show it is handed: the book's.
var feed: ShowFeed:
	get:
		return format.feed


func begin_session() -> void:
	_seed = format.feed.session_seed()
	_framed = false
	_shot_i = -1
	_walk = 0.0
	_vary = 0.0
	_want = -1
	_side = 0
	_still_at = INF
	_last_now = -INF


func settings_changed() -> void:
	_wide = null
	_aspect_seen = 0.0
	_page_row_read = false


func advance(_features, delta: float, _bookend: float) -> void:
	if typeset == null or typeset._layout == null:
		return
	_views()
	_frame(delta)


## What the page camera frames now: null until the pages are laid out.
func page_shot() -> PageShot:
	return _shot if _framed else null


## How far into the arc of the open spread the reading is, for a probe's line.
func book_arc() -> float:
	return _arc()


func _sev() -> float:
	return clampf(feed.camera, ShowFeed.CAMERA_MIN, ShowFeed.CAMERA_MAX)


## How far into the arc of the open spread the reading is: 0 wide, 1 local. A pure function of the
## reading position, so a render frames what the live reading framed.
func _arc() -> float:
	if bound._turn_t >= 0.0:
		return 0.0                  # the leaf is turning: the whole spread is the subject
	var r: Dictionary = typeset._reading()
	if r.is_empty():
		return 0.0
	var lo := -1
	var hi := -1
	for pg_i in [bound._spread * 2, bound._spread * 2 + 1]:
		if pg_i < 0 or pg_i >= typeset._layout.pages.size():
			continue
		var ws: Array = (typeset._layout.pages[pg_i] as Dictionary)["words"]
		if ws.is_empty():
			continue
		lo = int(ws[0]) if lo < 0 else mini(lo, int(ws[0]))
		hi = maxi(hi, int(ws[ws.size() - 1]))
	if lo < 0 or hi <= lo:
		return 0.0                  # a spread of pictures has no text to close in on
	var at := float(int(r["layout"]) - lo) + float(r["frac"])
	var p := clampf(at / float(hi - lo + 1), 0.0, 1.0)
	return smoothstep(0.0, _arc_in, p) * (1.0 - smoothstep(1.0 - _arc_out, 1.0, p))


## The word the framing aims at: the one the voice will reach as far ahead as the camera looks ([method PageCameraPart.lead]), as
## a reader's eyes run ahead of the words they say - the springs that keep every move gentle also make it late, and the lead pays
## for them. Kept on the open spread: the next spread is the page turn's.
func _camera_word(ahead_s: float) -> int:
	var r: Dictionary = typeset._reading()
	if r.is_empty():
		return -1
	var li := int(r["layout"])
	if typeset._subs == null or not is_instance_valid(typeset._subs):
		return li
	var ahead: float = typeset._subs.now() + ahead_s
	var words: Array = typeset._subs.words
	var spread: int = bound._spread_of_word(li)
	for i in range(int(r["sub"]) + 1, mini(typeset._map.size(), words.size())):
		if float((words[i] as Dictionary).get("t0", INF)) > ahead:
			break
		var m := int(typeset._map[i])
		if m < 0:
			continue
		if bound._spread_of_word(m) != spread:
			break
		li = m
	return li


## The wide view of the spread: the whole spread, from well above (a bare spread's own where its settings give one).
func _wide_view() -> BookKit.View:
	var bare := _bare != null and bool(format.asked("book_spread_bare", [], false))
	if _by_page and _paged_wide != null:
		return _paged_bare if bare and _paged_bare != null else _paged_wide
	return _bare if bare else _wide


## The wide view as it stands now, for a part that frames by it (the pop-up book's desk, lit for it): `{dist, pitch, aim}`.
func framing_wide() -> Dictionary:
	_views()
	if _by_page:
		_fits(_frame_aspect())
	var v := _wide_view()
	return {"dist": v.dist, "pitch": v.pitch, "aim": v.aim}


## The views its settings say, made where they are not yet ([method _take_views]).
func _views() -> void:
	if _wide == null:
		_take_views()


## The views its settings say: wide (`wide_dist`, `wide_pitch`, `wide_aim`), a bare spread's (`bare_view`), close (`local_dist`,
## `local_pitch`) and the cover's (`cover_view`); the close view's aim (`local_aim`) and the arc's shares (`arc_in`, `arc_out`).
func _take_views() -> void:
	_wide = BookKit.View.new(float(setting("wide_dist")), float(setting("wide_pitch")), vec3("wide_aim"))
	_bare = _view_of(setting("bare_view"))
	_close = BookKit.View.new(float(setting("local_dist")), float(setting("local_pitch")))
	_cover = _view_of(setting("cover_view"))
	var a: Dictionary = setting("local_aim")
	_aim_across = float(a["across"])
	_aim_up = float(a["up"])
	_aim_lines = Vector2(float(a["lines"][0]), float(a["lines"][1]))
	_aim_mid = float(a["mid"])
	_aim_scale = float(a["scale"])
	_aim_add = float(a["add"])
	_arc_in = float(setting("arc_in"))
	_arc_out = float(setting("arc_out"))
	_by_page = String(setting("close_on")) == "page"
	_rise = float(setting("rise"))
	_rise_at = float(setting("rise_at"))
	_tall_pitch = float(setting("tall_pitch"))


## A view written `{dist, pitch, aim: [x, y, z]}`, null for none.
static func _view_of(v: Dictionary) -> BookKit.View:
	return null if v.is_empty() else BookKit.View.new(float(v["dist"]), float(v["pitch"]),
		Vector3(float(v["aim"][0]), float(v["aim"][1]), float(v["aim"][2])))


## Where the close view aims, given the page the reading is on ([param page_x]: -0.5 left, 0.5 right) and its line
## ([param line_z], the book's z, smoothed): at that line on its own page.
func _local_aim(page_x: float, line_z: float) -> Vector3:
	return Vector3(page_x * _aim_across, _aim_up, _aim_add + _aim_scale * (clampf(line_z, _aim_lines.x, _aim_lines.y) - _aim_mid))


## This frame's shot: a book of frames' ([method _frame_frames]), else a book of words' - wide on the spread, close on the line
## read (or written), a closed book framed on its cover.
func _frame(delta: float) -> void:
	var t := maxf(feed.show_time(), 0.0)
	_shot.now = t
	_shot.wander_at = t
	_shot.eye = bound._cam
	_shot.page = bound._spread
	_shot.turn = 0.0
	_shot.heading = 0.0
	_shot.pace = 1.0
	_shot.setup = 1.0
	_shot.calm = 1.0
	_framed = true
	if reading_by != null:
		_frame_frames()
		return
	if _by_page:
		_fits(_frame_aspect())
	var wide := _wide_view()
	var opened: float = bound._open_now()
	var close_aim := Vector3.ZERO
	var close_dist := _close.dist
	var close_pitch := _close.pitch
	var k := 0.0
	if _by_page:
		# a reading camera: the page read, fitted to the frame, or the whole spread about a turn
		_want = _page_now(opened)
		if _want >= 0:
			_side = _want
		var c := _paged_close
		close_aim = Vector3(c.aim.x * (1.0 if _side == 0 else -1.0), c.aim.y, c.aim.z)
		close_dist = c.dist
		close_pitch = c.pitch
		k = 1.0 if _want >= 0 else 0.0
	else:
		# Where the reading is on the spread: its page and its line, in the book's units.
		var page_x := 0.0
		var line_z := 0.0
		var lead := float(camera.lead()) if camera != null else 0.0
		# a book a pen writes: on the line it writes, looked for as far ahead as the camera looks (`book_writing_at`)
		var writing: BookKit.WritingAt = format.asked("book_writing_at", [lead], null)
		if writing != null:
			page_x = -0.5 if writing.page % 2 == 0 else 0.5
			line_z = (writing.y / BookLayout.PAGE.y - 0.5) * BookKit.PAGE_H
		else:
			var li := _camera_word(lead)
			if li >= 0:
				var w: Dictionary = typeset._layout.words[li]
				var rect: Rect2 = w["rect"]
				page_x = -0.5 if int(w["page"]) % 2 == 0 else 0.5
				line_z = (rect.get_center().y / BookLayout.PAGE.y - 0.5) * BookKit.PAGE_H
		_reading_z = lerpf(_reading_z, line_z, 1.0 - exp(-maxf(delta, 0.0) / LINE_TAU))
		close_aim = _local_aim(page_x, _reading_z)
		k = _arc()
	var wide_aim := wide.aim
	var wide_dist := wide.dist
	var wide_pitch := wide.pitch
	var cover := _paged_cover if _by_page and _paged_cover != null else _cover
	if cover == null:
		# A closed book is half as wide and sits on the right: frame IT, then widen as it opens.
		var shift := Vector3(0.5 * (1.0 - opened), 0.0, 0.0)
		var farther := lerpf(1.02, 1.0, opened)
		wide_aim += shift
		close_aim += shift
		wide_dist *= farther
		close_dist *= farther
	else:
		# ...or, where the format has a shot of its cover, eased from it to the spread, square on and still
		var shut := smoothstep(0.0, 1.0, 1.0 - opened)
		wide_aim = wide_aim.lerp(cover.aim, shut)
		close_aim = close_aim.lerp(cover.aim, shut)
		wide_dist = lerpf(wide_dist, cover.dist, shut)
		close_dist = lerpf(close_dist, cover.dist, shut)
		wide_pitch = lerpf(wide_pitch, cover.pitch, shut)
		close_pitch = lerpf(close_pitch, cover.pitch, shut)
		_shot.setup = 1.0 - shut
		_shot.calm = 1.0 - shut
	# no closing-in on text that is still under a cover
	_shot.k = k * opened
	_place_views(wide_aim, close_aim, wide_dist, close_dist, wide_pitch, close_pitch)


## The frame the book is shown in, width over height: its eye's stage, sized to the show's frame, else as the show says it.
func _frame_aspect() -> float:
	var cam: Camera3D = bound._cam
	if cam != null and cam.is_inside_tree():
		var size := cam.get_viewport().get_visible_rect().size
		if size.y > 0.0:
			return size.x / size.y
	return feed.frame_aspect()


## The views fitted to a frame [param aspect] wide for its height, made again only as its shape or the eye's lens changes.
func _fits(aspect: float) -> void:
	if not _page_row_read or feed.cameras != _page_rows_seen:
		_page_row()
		_aspect_seen = 0.0
	if not is_equal_approx(aspect, _aspect_seen) or not is_equal_approx(bound._cam.fov, _fov_seen):
		_aspect_seen = aspect
		_fov_seen = bound._cam.fov
		_take_fits(aspect, _fov_seen)


## Every view fitted to a frame [param aspect] wide for its height through a lens of [param fov] degrees on its short side
## ([method Cameras.keep]): the left page and what stands on it at the row's `page_fill`, the spread (from the wide pitch, a
## tall frame's own where it has one, and a bare spread's), and the closed cover (the right half) at its `spread_fill`.
func _take_fits(aspect: float, fov: float) -> void:
	bound._cam.keep_aspect = Cameras.keep(aspect)
	var half := Cameras.lens(fov, aspect)
	var close := PageShot.fit(_region(-1.0, 0.0), _close.pitch, half, _page_fill)
	_paged_close = BookKit.View.new(close.dist, _close.pitch, close.aim)
	var spread := _region(-1.0 - BOARD, 1.0 + BOARD)
	var pitch := _tall_pitch if aspect < 1.0 and _tall_pitch > 0.0 else _wide.pitch
	var wide := PageShot.fit(spread, pitch, half, _spread_fill)
	_paged_wide = BookKit.View.new(wide.dist, pitch, wide.aim)
	_paged_bare = null
	if _bare != null:
		var bare := PageShot.fit(spread, _bare.pitch, half, _spread_fill)
		_paged_bare = BookKit.View.new(bare.dist, _bare.pitch, bare.aim)
	_paged_cover = null
	if _cover != null:
		var shut := PageShot.fit(_region(0.0, 1.0 + BOARD, false), _cover.pitch, half, _spread_fill)
		_paged_cover = BookKit.View.new(shut.dist, _cover.pitch, shut.aim)


## The points a view of the pages from [param from] to [param to] across (the book's units, the spine at 0) must hold: the
## paper's corners and, where [param standing], the top of what stands on it (`rise` at `rise_at`) across the same width.
func _region(from: float, to: float, standing := true) -> PackedVector3Array:
	var z := BookKit.PAGE_H * 0.5 + BOARD
	var out := PackedVector3Array([Vector3(from, 0.0, -z), Vector3(to, 0.0, -z), Vector3(from, 0.0, z), Vector3(to, 0.0, z)])
	if standing and _rise > 0.0:
		out.append_array([Vector3(from, _rise, _rise_at), Vector3(to, _rise, _rise_at)])
	return out


## The camera row's fills and timing (`page_fill`, `spread_fill`, `out_before`, `in_after`), read again only as the Camera card's
## list changes.
func _page_row() -> void:
	var cams: Array = feed.cameras
	_page_rows_seen = cams.duplicate(true)
	_page_row_read = true
	var sort := String(camera.setting("camera")) if camera != null else ""
	var row := Cameras.entry_of(Cameras.sanitize(cams.duplicate(true), true, format.key), sort)
	if row.is_empty():
		row = {"sort": sort}
	_page_fill = Cameras.value(row, "page_fill")
	_spread_fill = Cameras.value(row, "spread_fill")
	_out_before = Cameras.value(row, "out_before")
	_in_after = Cameras.value(row, "in_after")


## Each page's first and last word, taken where the pages were laid out again.
func _take_pages(lay: BookLayout) -> void:
	_pages_seen = lay
	_page_first = PackedInt32Array()
	_page_last = PackedInt32Array()
	for pg in lay.pages:
		var ws: Array = (pg as Dictionary)["words"]
		_page_first.append(int(ws[0]) if not ws.is_empty() else -1)
		_page_last.append(int(ws[ws.size() - 1]) if not ws.is_empty() else -1)


## The page the reading camera is on now, [param opened] how far the cover is open: -1 the whole spread, 0 the left page, 1 the
## right ([method page_wanted]), timed in the words' clock by the open spread's words, the next spread's first word and when
## the spread came to lie still.
func _page_now(opened: float) -> int:
	var lay: BookLayout = typeset._layout
	if lay != _pages_seen:
		_take_pages(lay)
	if typeset._subs == null or not is_instance_valid(typeset._subs):
		return -1
	var now: float = typeset._subs.now()
	var still: bool = opened >= OPEN and bound._turn_t < 0.0
	if not still:
		_still_at = INF
	elif absf(now - _last_now) > JUMP:
		_still_at = -INF              # a seek, or the first frame, lands on a spread already lying still
	elif _still_at == INF:
		_still_at = now
	_last_now = now
	var s: int = bound._spread
	var lead := float(camera.lead()) if camera != null else 0.0
	var lift := INF
	var next := _first_of(2 * s + 2)
	if next < 0:
		next = _first_of(2 * s + 3)
	var t_next := _said_from(next)
	if t_next < INF:
		lift = t_next - float(bound._turn_lead())
	else:
		# nothing more read after this spread (a book's end, or pages the voice never reads): out by its last word's end
		var last := maxi(_last_of(2 * s), _last_of(2 * s + 1))
		if last >= 0 and _last_said() <= last and typeset._lay_t.has(last):
			lift = float(typeset._lay_t[last])
	return page_wanted(now, _said_from(_first_of(2 * s)), _said_from(_first_of(2 * s + 1)), lift, _still_at + _in_after, lead,
		_out_before)


## Page [param pg]'s first word (a layout index), -1 for none.
func _first_of(pg: int) -> int:
	return _page_first[pg] if pg >= 0 and pg < _page_first.size() else -1


## Page [param pg]'s last word (a layout index), -1 for none.
func _last_of(pg: int) -> int:
	return _page_last[pg] if pg >= 0 and pg < _page_last.size() else -1


## When the voice begins the first word it says at or after layout word [param li] (the words' clock), among the next few; INF
## where none is known yet.
func _said_from(li: int) -> float:
	if li < 0:
		return INF
	for k in range(li, li + SAID_LOOK):
		if typeset._lay_t0.has(k):
			return float(typeset._lay_t0[k])
	return INF


## The last layout word the voice is known to say: the last of the spoken words with a printed one.
func _last_said() -> int:
	var map: Array = typeset._map
	for i in range(map.size() - 1, maxi(map.size() - 1 - SAID_LOOK, -1), -1):
		if int(map[i]) >= 0:
			return int(map[i])
	return -1


## The least time (s) a page is seen close: a reading camera that would come away sooner stays on the whole spread.
const CLOSE_LEAST := 4.0

## How many words on [method _said_from] and [method _last_said] look for one the voice says (a printed word it says
## differently is passed over).
const SAID_LOOK := 6


## The page a reading camera frames at [param now] (the words' clock): the whole spread (-1) from [param out_before] before the
## leaf lifts ([param lift]) and until the spread lies still and has been seen whole ([param in_at]), and all the while where
## that leaves less than [constant CLOSE_LEAST] close (a scene of a line or two is seen whole); else the right page (1) from
## [param lead] before its first word ([param right_t0]), the left (0) before it. INF for a time not known. Pure.
static func page_wanted(now: float, left_t0: float, right_t0: float, lift: float, in_at: float, lead: float,
		out_before: float) -> int:
	var out := lift - out_before
	if now >= out or now < in_at or out - maxf(in_at, minf(left_t0, right_t0) - lead) < CLOSE_LEAST:
		return -1
	if right_t0 < INF and now >= right_t0 - lead:
		return 1
	if left_t0 < INF:
		return 0
	return 1 if right_t0 < INF else -1


## Where the framing is, for a probe's line.
func framing_line() -> String:
	if not _by_page:
		return "arc %.1f" % _arc()
	return ["spread", "left page", "right page"][_want + 1]


## The two looks, in the book's units, handed the camera where the book stands in the world.
func _place_views(wide_aim: Vector3, close_aim: Vector3, wide_dist: float, close_dist: float, wide_pitch: float,
		close_pitch: float) -> void:
	var w: float = bound._book.scale.x
	var at: Vector3 = bound._book.position
	_shot.wide_aim = at + wide_aim * w
	_shot.close_aim = at + close_aim * w
	_shot.wide_dist = wide_dist * w
	_shot.close_dist = close_dist * w
	_shot.wide_pitch = wide_pitch
	_shot.close_pitch = close_pitch


# --- a book of frames ---------------------------------------------------------------------------------------------------

## The row of [Cameras] a book of frames is framed by (its camera's `camera`), read again only as the Camera card's list changes.
func _camera_row() -> Dictionary:
	var cams: Array = feed.cameras if feed != null else []
	if _row.is_empty() or cams != _rows_seen:
		_rows_seen = cams.duplicate(true)
		var sort := String(camera.setting("camera")) if camera != null else ""
		_row = Cameras.entry_of(Cameras.sanitize(_rows_seen, true, format.key), sort)
		if _row.is_empty():
			_row = {"sort": sort}
		_lens = Cameras.value(_row, "lens")
	return _row


## A book of frames, a frame: wide on the spread while the leaf turns (and before the book is open), else on the frame read - its
## middle a little toward its page's, near enough to fit it as the shot drew - from the spread's own angle walked by the shots.
func _frame_frames() -> void:
	var row := _camera_row()
	var at: BookKit.FrameRead = reading_by.call("book_reading_at")
	if _lens > 0.0 and not is_equal_approx(bound._cam.fov, _lens):
		bound._cam.fov = _lens
	var wide := _wide_view()
	var close_aim := wide.aim
	var close_dist := wide.dist
	var close_pitch := wide.pitch
	var k: float = bound._open_now() * (0.0 if at == null or bound._turn_t >= 0.0 else 1.0)
	if at != null:
		if at.shot != _shot_i:
			_draw_shot(at.shot, row, _sev())
		var rect: Rect2 = at.rect
		var mid := rect.get_center().lerp(BookLayout.PAGE * 0.5, AIM_PULL)
		close_aim = Vector3(mid.x / BookLayout.PAGE.x - (0.0 if at.page % 2 == 1 else 1.0), 0.0,
			(mid.y / BookLayout.PAGE.y - 0.5) * BookKit.PAGE_H)
		close_pitch = _close.pitch + _vary
		close_dist = _fit(rect.size / BookLayout.PAGE.x, close_pitch, at.contain)
	_shot.k = k
	_shot.turn = _walk * k
	_place_views(wide.aim, close_aim, wide.dist, close_dist, wide.pitch, close_pitch)


## How far a frame's aim is pulled from its middle toward its page's: a frame at the trim framed dead on puts the desk in shot.
const AIM_PULL := 0.12
## The most of the frame's height a frame that must be seen whole fills, on either axis.
const CONTAIN := 0.96

## Shot [param shot]'s own draws, off the session and the shot: how much of the frame's height the frame fills (between the
## row's `open` and `close`, the middle at Camera 0), how far the angle walks from the last shot's (within twice the row's
## `swing`, none at Camera 0) and how much higher or lower it looks.
func _draw_shot(shot: int, row: Dictionary, sev: float) -> void:
	_shot_i = shot
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "frame-shot", shot])
	var spread := clampf(sev * 0.5, 0.0, 1.0)
	_fill = lerpf(Cameras.value(row, "open"), Cameras.value(row, "close"), 0.5 + (r.randf() - 0.5) * spread)
	var swing := Cameras.value(row, "swing") * sev
	_walk = clampf(_walk + r.randf_range(-1.0, 1.0) * swing, -2.0 * swing, 2.0 * swing)
	_vary = r.randf_range(-1.0, 1.0) * 5.0 * sev


## How far the eye stands from a frame [param size] (the book's units) seen from [param pitch] degrees over the page to fill the
## shot's share of the frame's height - and, [param whole], near enough no more than [constant CONTAIN] of either axis.
func _fit(size: Vector2, pitch: float, whole: bool) -> float:
	var cam: Camera3D = bound._cam
	var half := tan(deg_to_rad(cam.fov) * 0.5)
	var view: Vector2 = cam.get_viewport().get_visible_rect().size if cam.is_inside_tree() else Vector2(16.0, 9.0)
	var aspect: float = view.x / maxf(view.y, 1.0)
	var deep := size.y * sin(deg_to_rad(pitch))
	if not whole:
		return deep / (maxf(_fill, 0.05) * 2.0 * half)
	# (measured to its near edge, which stands nearer the eye than its middle and so looks larger)
	var fill := minf(_fill, CONTAIN)
	return maxf(deep / (fill * 2.0 * half), size.x / (CONTAIN * 2.0 * half * aspect)) + size.y * 0.5 * cos(deg_to_rad(pitch))

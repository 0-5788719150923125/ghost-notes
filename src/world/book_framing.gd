extends FormatPart
class_name BookFramingPart

## BookFramingPart - what of a book its page camera frames ([PageCameraPart], answering its `page_shot`; its pages and bound book
## before it in its definition, `the_pages`, `the_bound_book`): a wide look at the spread most of the time, closing in on the
## lines being read as the reading gets under way and pulling back before the leaf turns, as a pure function of the reading
## position, so a render frames what the live reading framed. A book a pen writes is framed on the line the pen writes ([method
## PageState.writing_at]), looked for as far ahead as the camera looks ([method PageCameraPart.lead]); a pop-up book's bare spread
## is seen from its own wide look (`book_spread_bare`). It frames after the book has turned and laid out, through the book's own
## eye; the page camera moves it.
##
## A book framed by its pages (`close_on: page`, the pop-up book's) is a reading camera that floats: wide on the whole spread,
## centered, about each turn (from the camera row's `out_before` before the leaf lifts, timed by the next spread's first word and
## the book's turn lead, or by the last word read where nothing follows, until the row's `in_after` after it lies still), and
## between, one continuous move over the spread's reading ([PageDrift]): pushed in on its left end as the left page begins, then
## drifting across toward the right as the words are read - the drift begun while the left page is still read and carried through
## the right's (`drift`; how much of it waits for the reading to cross, `firm`, a portrait frame's `tall_firm`) - and down with
## the line read, the page further than `below` under it let go. Each end of the move holds a stretch of the spread (`window` page
## widths, a portrait frame's `tall_window`), moved across in a wide frame so no bare desk stands beside the book where the book
## can fill the frame's side. The entrance sweeps in from far and high over the dressed desk (`enter_far`, `enter_pitch`) to the
## closed cover through its hold, arriving `enter_end` after it starts to open (`book_opens_at`). Every look is fitted to the
## frame it is shown in ([method PageShot.fit], the lens on the frame's short side, [method Cameras.keep]): close at the row's
## `page_fill`, wide - the closed cover and the bare spread, the whole of it with what stands on it and on the spread a turn goes
## to - at its `spread_fill`. What stands is each scene's own (the part that answers `book_standing`: every panel's top edge, the
## scenery's included; `rise` where none does), and a scene standing taller than `tall_from` is seen less steeply (`tall_ease`,
## down to `least_pitch`, and never so low the frame's top edge looks past the desk: its reach as what stands says, else
## `room_from`). Each look is held from all its camera's set-up, wander and breath may make of it ([method
## PageCameraPart.setup_of]). The fits are made again only as the frame, the lens, the camera row, the Camera dial, the spread or
## what stands changes.
##
## A book of frames (the part that answers `book_reading_at`: the frame read, [FramedScenesPart]) is framed by its camera's row
## of [Cameras] (the comic's `panels`): each cut a shot of the frame read, fitted to it - near enough that it fills between the
## row's `open` and `close` of the frame's height, all of it in shot where it must be seen whole - from an angle that walks a
## little each shot (its `swing`), through the row's `lens`; wide on the spread while the leaf turns.
##
## Test: tests/format/popup_camera_check.gd (a book framed by its pages), tests/format/comic_camera_check.gd (a book of frames),
## tests/format/book_look_probe.gd (pictures).

## How the book is framed - its settings, a definition's to set ([FormatPart]): the wide look at one spread, the close look on
## the text being read, how much of a spread's words it spends closing in and pulling back (the spring does the easing).
const FIELDS := {
	"wide_dist": {"label": "Wide", "type": "number", "default": 5.3,
		"blurb": "How far the wide view of the spread stands (the book's units: a page is 1 wide)."},
	"wide_pitch": {"label": "Wide pitch", "type": "degrees", "default": 66.0,
		"blurb": "How steeply the wide view looks down (degrees above the desk)."},
	"local_dist": {"label": "Close", "type": "number", "default": 3.3,
		"blurb": "How near the close view comes at full Camera (a hand smaller on the page than type comes nearer)."},
	"local_pitch": {"label": "Close pitch", "type": "degrees", "default": 71.0,
		"blurb": "How steeply the close view looks down (degrees above the desk)."},
	"arc_in": {"label": "Closing in", "type": "fraction", "default": 0.12,
		"blurb": "The share of a spread's words the camera spends closing in on the text."},
	"arc_out": {"label": "Pulling back", "type": "fraction", "default": 0.12,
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
	"tall_pitch": {"label": "Wide pitch, tall", "type": "degrees", "default": 0.0,
		"blurb": "How steeply the wide view looks down in a frame taller than it is wide (degrees; 0: as `wide_pitch`), so the spread fitted to its width stands on the desk rather than under the room past it (`close_on: page`)."},
	"rise": {"label": "Rise", "type": "number", "default": 0.0,
		"blurb": "How high what stands on a page reaches where no part says what stands on it (`book_standing`; the book's units), kept in a view fitted to the frame (`close_on: page`)."},
	"rise_at": {"label": "Rise at", "type": "number", "default": 0.0,
		"blurb": "Where on the page that height stands, toward the reader (the book's z, from the page's middle)."},
	"tall_from": {"label": "Tall from", "type": "number", "default": 0.0,
		"blurb": "How tall a scene stands before its looks ease off their pitch (the book's units; `close_on: page`)."},
	"tall_ease": {"label": "Tall ease", "type": "number", "default": 0.0,
		"blurb": "How many degrees less steeply each look looks down for each unit its scene stands taller than `tall_from`, so a tall scenery is seen face on rather than from above (0: never)."},
	"least_pitch": {"label": "Least pitch", "type": "degrees", "default": 30.0,
		"blurb": "The least pitch a tall scene eases a look to (degrees; a look set lower keeps its own)."},
	"window": {"label": "Window", "type": "number", "default": 1.3,
		"blurb": "How wide a stretch of the spread each end of the close look's drift holds, in a frame as wide as it is tall or wider (page widths: 1 a page, 2 the spread; `close_on: page`)."},
	"tall_window": {"label": "Window, tall", "type": "number", "default": 1.0,
		"blurb": "How wide a stretch of the spread each end of the close look's drift holds in a frame taller than it is wide (page widths)."},
	"below": {"label": "Below", "type": "number", "default": 0.22,
		"blurb": "How much of the page below the line read the close look keeps in frame (the book's units: a page is 1.5 deep)."},
	"turn_near": {"label": "Turn near", "type": "fraction", "default": 1.0,
		"blurb": "How near the look pulled back for a turn comes, as a share of the distance that holds the whole spread (1: whole; less, nearer, its outer edges past the frame's; in a frame as wide as it is tall or wider; `close_on: page`)."},
	"read_near": {"label": "Reading near", "type": "fraction", "default": 1.0,
		"blurb": "How near the reading look comes, as a share of the distance that holds a page and what stands over it whole (1: whole; less, nearer, the book running past the frame's edges as it pans; `close_on: page`)."},
	"drift": {"label": "Drift", "type": "fraction", "default": 1.0,
		"blurb": "How much the close look floats with the reading, across the spread and down its words (0: it holds the page read whole, crossing as the reading crosses to the right page)."},
	"firm": {"label": "Firm", "type": "fraction", "default": 0.0,
		"blurb": "How much of the drift across waits for the reading to cross to the right page, in a frame as wide as it is tall or wider (0: one steady drift across the spread's reading)."},
	"tall_firm": {"label": "Firm, tall", "type": "fraction", "default": 0.9,
		"blurb": "How much of the drift across waits for the reading to cross to the right page in a frame taller than it is wide, where a page fills the frame and an early drift would carry the words read out of it."},
	"enter_far": {"label": "Enter from", "type": "times", "default": 2.0,
		"blurb": "How much farther than the closed cover's shot the entrance starts, the dressed desk round the book (1: no sweep)."},
	"enter_pitch": {"label": "Enter pitch", "type": "degrees", "default": 58.0,
		"blurb": "How steeply the entrance's first look looks down (degrees; steeper where the frame's top edge would see past the desk)."},
	"enter_end": {"label": "Enter end (s)", "type": "seconds", "default": 2.0,
		"blurb": "How long after the closed book starts to open the entrance's sweep arrives, so it carries on into the opening."},
	"room_from": {"label": "Room from", "type": "number", "default": 0.0,
		"blurb": "How far behind the spine the desk ends and the room past it begins where what stands does not say (`book_standing`; the book's units): no look is so low that the frame's top edge looks past it (0: no such bound)."},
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


## The pages it frames (what the part that answers `the_pages` shares): what is laid out and where the reading is.
var pages: TypesetPages

## The bound book it frames (what the part that answers `the_bound_book` shares): the open spread, the turn, the opening and its
## eye.
var book: OpenBook
## A page a pen writes in the book and the pen's plan ([PageState], [PenState]): where it writes; null where no pen writes it.
var page_st: PageState
var pen_st: PenState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	pages = format.asked("the_pages")
	book = format.asked("the_bound_book")
	page_st = PageState.of(format)
	pen_st = PenState.of(format)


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
var camera: FormatPart:
	get:
		if (_camera == null or not is_instance_valid(_camera)) and format != null:
			_camera = format.part_by("page_camera")
		return _camera

var _camera: FormatPart = null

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

## A book framed by its pages (`close_on: page`): what stands on a page where no part says (`rise`, `rise_at`) and how a tall
## scene eases the pitch (`tall_from`, `tall_ease`, `least_pitch`, never past the desk: `room_from`); its camera row's fills and
## timing, read as the Camera card's list changes ([method _page_row]); the views fitted to the frame, made again as its shape,
## its lens or what stands changes ([method _take_fits]): the close view of the left page and of the right, the wide view, the
## bare spread's and the closed cover's (null: none).
var _by_page := false
var _rise := 0.0
var _rise_at := 0.0
var _tall_from := 0.0
var _tall_ease := 0.0
var _least_pitch := 30.0
var _room_from := 0.0
var _tall_pitch := 0.0
var _page_fill := 0.94
var _spread_fill := 0.84
## The Camera dial the views were last fitted at (its camera's wander grows with it).
var _sev_seen := -1.0
var _out_before := 3.0
var _in_after := 0.5
var _page_rows_seen: Array = []
var _page_row_read := false
var _aspect_seen := 0.0
var _fov_seen := 0.0
var _drift := PageDrift.new()
var _paged_wide: BookKit.View = null
var _paged_bare: BookKit.View = null
var _paged_cover: BookKit.View = null
var _paged_enter: BookKit.View = null
## The drift's settings ([method _take_views]): each end's stretch in a wide and a tall frame, the page kept below the line
## read, how much it floats and how much of it waits for the crossing, wide and tall, and the entrance's start and end.
var _window := 1.3
var _tall_window := 1.0
var _below := 0.22
var _drift_share := 1.0
var _read_near := 1.0
var _turn_near := 1.0
var _firm := 0.0
var _tall_firm := 0.9
var _enter_far := 2.0
var _enter_pitch := 58.0
var _enter_end := 2.0
## How much of the drift waits for the crossing in the frame last fitted to.
var _firm_now := 0.0
## How far across the spread and down its words the drift is ([method _page_now]).
var _across := 0.0
var _down := 1.0
## The part that answers `book_opens_at` (asked of the format once).
var _opens_by: Object = null
var _opens_asked := false
## The part that answers `book_standing` (asked of the format once), and what stood on the open spread and on the one a turn
## goes to, and which spread was open, when the views were last fitted.
var _standing_by: Object = null
var _standing_asked := false
var _fit_standing: BookKit.Standing = null
var _fit_next: BookKit.Standing = null
var _fit_spread := -1
## Each page's first and last word (layout indices, -1 for none), taken as the pages are laid out again.
var _pages_seen: Object = null
var _page_first := PackedInt32Array()
var _page_last := PackedInt32Array()
## The page the reading camera is on (-1 the whole spread, 0 left, 1 right), when the open spread came to lie still (the words'
## clock; INF while a leaf turns or the cover is shut) and the clock last framed at.
var _want := -1
var _k_target := 0.0                # how close the reading look is, eased ([method page_k])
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
	_still_at = INF
	_last_now = -INF
	_aspect_seen = 0.0                # each page's set-up is the session's: fitted again


func settings_changed() -> void:
	_wide = null
	_aspect_seen = 0.0
	_standing_asked = false
	_opens_asked = false
	_page_row_read = false


func advance(_features: Variant, delta: float, _bookend: float) -> void:
	if pages == null or pages.layout == null:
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
	if book.turn_t >= 0.0:
		return 0.0                  # the leaf is turning: the whole spread is the subject
	var r := pages.reading()
	if r.is_empty():
		return 0.0
	var lo := -1
	var hi := -1
	for pg_i: Variant in [book.spread * 2, book.spread * 2 + 1]:
		if pg_i < 0 or pg_i >= pages.layout.pages.size():
			continue
		var ws: Array = (pages.layout.pages[pg_i] as Dictionary)["words"]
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
	var r := pages.reading()
	if r.is_empty():
		return -1
	var li := int(r["layout"])
	if pages.subs == null or not is_instance_valid(pages.subs):
		return li
	var ahead: float = heard_now(pages.subs, 0.0) + ahead_s
	var words := heard_words(pages.subs)
	var spread := pages.spread_of(li, book.spread)
	for i in range(int(r["sub"]) + 1, mini(pages.map.size(), words.size())):
		if float((words[i] as Dictionary).get("t0", INF)) > ahead:
			break
		var m := pages.map[i]
		if m < 0:
			continue
		if pages.spread_of(m, book.spread) != spread:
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
	_tall_from = float(setting("tall_from"))
	_tall_ease = float(setting("tall_ease"))
	_least_pitch = float(setting("least_pitch"))
	_room_from = float(setting("room_from"))
	_tall_pitch = float(setting("tall_pitch"))
	_window = clampf(float(setting("window")), 0.5, 2.0)
	_tall_window = clampf(float(setting("tall_window")), 0.5, 2.0)
	_below = float(setting("below"))
	_drift_share = clampf(float(setting("drift")), 0.0, 1.0)
	_read_near = clampf(float(setting("read_near")), 0.5, 1.0)
	_turn_near = clampf(float(setting("turn_near")), 0.5, 1.0)
	_firm = clampf(float(setting("firm")), 0.0, 1.0)
	_tall_firm = clampf(float(setting("tall_firm")), 0.0, 1.0)
	_enter_far = maxf(float(setting("enter_far")), 1.0)
	_enter_pitch = float(setting("enter_pitch"))
	_enter_end = float(setting("enter_end"))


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
	_shot.eye = book.cam
	_shot.page = book.spread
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
	var opened := book.open
	var close_aim := Vector3.ZERO
	var close_dist := _close.dist
	var close_pitch := _close.pitch
	var k := 0.0
	if _by_page:
		# a reading camera: one floating move over the spread's reading, or the whole spread about a turn
		_want = _page_now(opened)
		var c := _drift.mix(_across, _down)
		close_aim = c.aim
		close_dist = c.dist
		close_pitch = c.pitch
		k = _k_target
	else:
		# Where the reading is on the spread: its page and its line, in the book's units.
		var page_x := 0.0
		var line_z := 0.0
		var lead := float(camera.call(&"lead")) if camera != null else 0.0
		# a book a pen writes: on the line it writes, looked for as far ahead as the camera looks ([method PageState.writing_at])
		var writing: BookKit.WritingAt = page_st.writing_at(lead, pen_st) if page_st != null and pen_st != null else null
		if writing != null:
			page_x = -0.5 if writing.page % 2 == 0 else 0.5
			line_z = (writing.y / BookLayout.PAGE.y - 0.5) * BookKit.PAGE_H
		else:
			var li := _camera_word(lead)
			if li >= 0:
				var w: Dictionary = pages.layout.words[li]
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
	if _by_page and _paged_enter != null and cover != null:
		cover = _entering(cover, t)
	# (shut over its back it lies on the left, [method BoundBookPart.shut_back]: the same look, mirrored across the spine)
	var back := opened < 1.0 and bool(format.asked("book_shut_back", [], false))
	if back and cover != null:
		_shot_back.aim = Vector3(-cover.aim.x, cover.aim.y, cover.aim.z)
		_shot_back.dist = cover.dist
		_shot_back.pitch = cover.pitch
		cover = _shot_back
		# ...and the eye goes over with the board, its springs quickened: on the shut book as it shuts, never seconds after
		_shot.pace = SHUT_PACE
	if cover == null:
		# A closed book is half as wide and sits on the right: frame IT, then widen as it opens.
		var shift := Vector3(0.5 * (1.0 - opened) * (-1.0 if back else 1.0), 0.0, 0.0)
		var farther := lerpf(1.02, 1.0, opened)
		wide_aim += shift
		close_aim += shift
		wide_dist *= farther
		close_dist *= farther
	else:
		# ...or, where the format has a shot of its cover, eased from it to the spread, square on and still
		var shut := smoothstep(0.0, 1.0, minf((1.0 - opened) * (SHUT_LEAD if back else 1.0), 1.0))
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


## The closed cover's shot [param cover] as the entrance has come to it at show time [param t]: from the first look, far and
## high over the dressed desk, eased in to the cover's own through its hold, arriving [member _enter_end] after the book starts
## to open (`book_opens_at`); the cover's own where nothing says when it opens or it opened before the first frame.
func _entering(cover: BookKit.View, t: float) -> BookKit.View:
	if not _opens_asked:
		_opens_asked = true
		_opens_by = format.answerer("book_opens_at") if format != null else null
	var arrives := float(_opens_by.call(&"book_opens_at")) + _enter_end if _opens_by != null else 0.0
	if arrives <= 0.0:
		return cover                 # nothing says when it opens, or it opened before the show's first frame (a scrub)
	var e := smoothstep(0.0, 1.0, clampf(t / maxf(arrives, 0.5), 0.0, 1.0))
	_shot_enter.aim = _paged_enter.aim.lerp(cover.aim, e)
	_shot_enter.dist = lerpf(_paged_enter.dist, cover.dist, e)
	_shot_enter.pitch = lerpf(_paged_enter.pitch, cover.pitch, e)
	return _shot_enter


var _shot_enter := BookKit.View.new()
var _shot_back := BookKit.View.new()
## A book shut over its back: the pace the eye follows it at (its springs' times multiplied, [method CameraFollow.step]), and
## how far ahead of the board its look goes (2: on the shut book's look when the board is half over).
const SHUT_PACE := 0.35
const SHUT_LEAD := 2.0


## The frame the book is shown in, width over height: its eye's stage, sized to the show's frame, else as the show says it.
func _frame_aspect() -> float:
	var cam := book.cam
	if cam != null and cam.is_inside_tree():
		var size := cam.get_viewport().get_visible_rect().size
		if size.y > 0.0:
			return size.x / size.y
	return feed.frame_aspect()


## The views fitted to a frame [param aspect] wide for its height, made again only as its shape, the eye's lens, the camera row,
## the Camera dial or what stands on the open spread or the one a turn goes to changes.
func _fits(aspect: float) -> void:
	if not _page_row_read or feed.cameras != _page_rows_seen:
		_page_row()
		_aspect_seen = 0.0
	var on := _standing_of(book.spread)
	var next := _standing_of(book.turn_to if book.turn_t >= 0.0 else book.spread + 1)
	if not is_equal_approx(aspect, _aspect_seen) or not is_equal_approx(book.cam.fov, _fov_seen) or on != _fit_standing \
			or next != _fit_next or not is_equal_approx(_sev(), _sev_seen) or book.spread != _fit_spread:
		_fit_spread = book.spread
		_sev_seen = _sev()
		_aspect_seen = aspect
		_fov_seen = book.cam.fov
		_fit_standing = on
		_fit_next = next
		_take_fits(aspect, _fov_seen, on, next)


## What stands on spread [param s] lying open, as the part that answers `book_standing` says: null where none answers (the
## framing's own `rise` then).
func _standing_of(s: int) -> BookKit.Standing:
	if not _standing_asked:
		_standing_asked = true
		_standing_by = format.answerer("book_standing") if format != null else null
	return _standing_by.call(&"book_standing", s) if _standing_by != null else null


## Every view fitted to a frame [param aspect] wide for its height through a lens of [param fov] degrees on its short side
## ([method Cameras.keep]), [param on] what stands on the open spread and [param next] on the one a turn goes to: each page and
## what stands over it at the row's `page_fill`, the spread with both (from the wide pitch, a tall frame's own where it has one,
## and a bare spread's), and the closed cover (the right half) at its `spread_fill`; each pitch eased for how tall its scene
## stands ([method eased]), and every open look held from all its camera may make of it (the closed cover is seen still): the
## open spread's set-up and the last one's (its angles still settling from it), and as far either way as its wander and breath
## reach ([method PageCameraPart.setup_of], [method PageCameraPart.wander_reach]).
func _take_fits(aspect: float, fov: float, on: BookKit.Standing, next: BookKit.Standing) -> void:
	book.cam.keep_aspect = Cameras.keep(aspect)
	var half := Cameras.lens(fov, aspect)
	var lo := Vector3.ZERO
	var hi := Vector3.ZERO
	var breath := 0.0
	if camera != null:
		var here: Vector3 = camera.call(&"setup_of", book.spread)
		var last: Vector3 = camera.call(&"setup_of", maxi(book.spread - 1, 0))
		var reach: Vector4 = camera.call(&"wander_reach", _sev_seen)
		var w := Vector3(reach.x, reach.y, reach.z)
		lo = here.min(last) - w
		hi = here.max(last) + w
		breath = reach.w
	var tall := on.tallest if on != null else _rise
	var both := maxf(tall, next.tallest if next != null else _rise)
	# the desk's own reach where what stands says it, else the definition's
	var room := on.desk_reach if on != null and on.desk_reach < INF else _room_from
	_take_drift(aspect, half, on, tall, lo, hi, breath, room)
	var spread := _region(-1.0 - BOARD, 1.0 + BOARD, [on, next])
	# (pulled back for a turn the camera rises a little, never sinking toward the table below the reading's look)
	var pitch := maxf(_on_desk(spread, _tall_pitch if aspect < 1.0 and _tall_pitch > 0.0 else _wide.pitch, both, half,
		_spread_fill, lo, hi, breath, room), _read_pitch + TURN_LIFT)
	var wide := PageShot.fit(spread, pitch, half, _spread_fill, lo, hi, breath)
	# (pulled back for a turn nearer than the whole spread where the frame is as wide as it is tall or wider: its outer edges may
	# run past the frame's, the turn and the pages beside the spine in it)
	var turn_near := _turn_near if aspect >= 1.0 else 1.0
	_paged_wide = BookKit.View.new(wide.dist * turn_near, pitch, wide.aim)
	_paged_bare = null
	# (a bare spread's look only where nothing stands: `book_spread_bare` asks the same)
	if _bare != null and (on == null or on.edges.is_empty()):
		var bare_pitch := maxf(_on_desk(spread, _bare.pitch, both, half, _spread_fill, lo, hi, breath, room),
			_read_pitch + TURN_LIFT)
		var bare := PageShot.fit(spread, bare_pitch, half, _spread_fill, lo, hi, breath)
		_paged_bare = BookKit.View.new(bare.dist, bare_pitch, bare.aim)
	_paged_cover = null
	_paged_enter = null
	if _cover != null:
		var shut := PageShot.fit(_region(0.0, 1.0 + BOARD, []), _cover.pitch, half, _spread_fill)
		_paged_cover = BookKit.View.new(shut.dist, _cover.pitch, shut.aim)
		_paged_enter = _enter_view(_paged_cover, half, room)


## The drift's four looks over the open spread ([PageDrift]), fitted to a frame [param aspect] wide through [param half], [param
## on] what stands on the spread [param tall] high, swayed [param lo] to [param hi] and [param breath] nearer, the desk reaching
## [param room]: each end's stretch of the spread (`window`, `tall_window`) with what stands over it, down to the line read plus
## `below` - its page's first line, then its foot - at one pitch for all four (the largest's, kept off the room past the desk)
## and one distance (the nearer end's first look's): the foot's looks the first's moved down the page, never farther off.
func _take_drift(aspect: float, half: Vector2, on: BookKit.Standing, tall: float, lo: Vector3, hi: Vector3, breath: float,
		room: float) -> void:
	var lay := pages.layout
	if lay != _pages_seen:
		_take_pages(lay)
	var s := book.spread
	var w := _tall_window if aspect < 1.0 else _window
	_firm_now = _tall_firm if aspect < 1.0 else _firm
	var deep := BookKit.PAGE_H * 0.5 + BOARD
	# each page's first line (the book's z): where its end's look begins, held down to it and `below` more
	var first := Vector2(_line_z(_first_of(2 * s), deep), _line_z(_first_of(2 * s + 1), deep))
	var ends := [Vector2(-1.0, -1.0 + w), Vector2(1.0 - w, 1.0)]
	var feet := [minf(first.x + _below, deep), deep, minf(first.y + _below, deep), deep]
	var regions: Array[PackedVector3Array] = []
	for i in 4:
		var end: Vector2 = ends[i / 2]
		regions.append(_region(end.x, end.y, [on], float(feet[i])))
	var pitch := _on_desk(regions[1], _close.pitch, tall, half, _page_fill, lo, hi, breath, room)
	_read_pitch = pitch
	_drift.looks.clear()
	for i in 4:
		var f := PageShot.fit(regions[i], pitch, half, _page_fill, lo, hi, breath)
		_drift.looks.append(BookKit.View.new(f.dist, pitch, f.aim))
	# one distance for the whole reading of the spread, its nearer end's: the camera pans across and down the page as it is read,
	# never pulling back as the reading goes down a page nor closing in again at the next page's top; what is past the frame's
	# edges is let go (the book overflows it where it is near)
	# (nearer still where the frame is as wide as it is tall or wider; a taller frame's page already fills it)
	var d := maxf(_drift.looks[0].dist, _drift.looks[2].dist) * (_read_near if aspect >= 1.0 else 1.0)
	for i in 4:
		var v: BookKit.View = _drift.looks[i]
		if i % 2 == 1:
			v.aim = Vector3(_drift.looks[i - 1].aim.x, _drift.looks[i - 1].aim.y, v.aim.z)
		v.dist = d


## How much more steeply the spread is looked down on, pulled back for a turn, than the reading's look ([member _read_pitch])
## (degrees): the camera rises a little as it pulls back, never sinking toward the table.
const TURN_LIFT := 4.0
## How far down a page the reading's look holds, between its first lines' look (0) and its foot's (1): one height for the whole
## spread, so the camera pans across it without rising and falling with the line read.
const DOWN_HELD := 0.5
## The pitch the reading's looks share ([method _take_drift]), what a turn's pull-back never looks lower than.
var _read_pitch := 0.0


## Where layout word [param li]'s line lies down its page (the book's z), within [param deep]; the foot for none.
func _line_z(li: int, deep: float) -> float:
	if li < 0 or li >= pages.layout.words.size():
		return deep
	var rect: Rect2 = (pages.layout.words[li] as Dictionary)["rect"]
	return clampf((rect.get_center().y / BookLayout.PAGE.y - 0.5) * BookKit.PAGE_H, -deep, deep)


## The entrance's first look at the closed cover's shot [param cover]: [member _enter_far] times as far, from [member
## _enter_pitch]
## - steeper where its frame's top edge (through [param half]) would look past the desk, [param room] behind the spine.
func _enter_view(cover: BookKit.View, half: Vector2, room: float) -> BookKit.View:
	var f := PageShot.Fit.new()
	f.aim = cover.aim
	f.dist = cover.dist * _enter_far
	var low := _enter_pitch
	if room <= 0.0 or room + top_reach(f, low, 0.0, half.y) >= 0.0:
		return BookKit.View.new(f.dist, low, f.aim)
	var high := STEEPEST
	for _i in DESK_STEPS + 2:
		var mid := (low + high) * 0.5
		if room + top_reach(f, mid, 0.0, half.y) >= 0.0:
			high = mid
		else:
			low = mid
	return BookKit.View.new(f.dist, high, f.aim)


## The pitch of a look set at [param pitch] degrees on a scene standing [param tall] high, fitted to [param pts] as [method
## PageShot.fit] fits it (through [param half] at [param fill], swayed [param lo] to [param hi], [param breath] nearer): eased for
## the scene ([method eased]), but never so low that the frame's top edge, its camera tilted as low as its sway goes, looks past
## the desk into the room ([param room] behind the spine; 0: as it eases) - steeper than set where even that would, as far as
## [constant STEEPEST]. Found by false position over the pitch, the top edge's reach changing smoothly with it.
func _on_desk(pts: PackedVector3Array, pitch: float, tall: float, half: Vector2, fill: float, lo: Vector3, hi: Vector3,
		breath: float, room: float) -> float:
	var a := eased(pitch, tall, _tall_from, _tall_ease, _least_pitch)
	if room <= 0.0:
		return a
	var ga := room + top_reach(PageShot.fit(pts, a, half, fill, lo, hi, breath), a, lo.z, half.y)
	if ga >= 0.0:
		return a
	var b := pitch
	var gb := room + top_reach(PageShot.fit(pts, b, half, fill, lo, hi, breath), b, lo.z, half.y) if b > a else ga
	if gb < 0.0:
		a = maxf(a, b)
		ga = gb
		b = STEEPEST
		gb = room + top_reach(PageShot.fit(pts, b, half, fill, lo, hi, breath), b, lo.z, half.y)
		if gb < 0.0:
			return b
	for _i in DESK_STEPS:
		var m := (a + b) * 0.5
		if ga > -OVER:
			m = clampf(a + (b - a) * -ga / (gb - ga), lerpf(a, b, 0.1), lerpf(a, b, 0.9))
		var gm := room + top_reach(PageShot.fit(pts, m, half, fill, lo, hi, breath), m, lo.z, half.y)
		if gm >= 0.0:
			b = m
			gb = gm
		else:
			a = m
			ga = gm
	return b


## How many steps [method _on_desk] takes toward the lowest pitch that sees only the desk in, the steepest it looks to, and how
## far a top edge that looks over the page counts as reaching (the book's units).
const DESK_STEPS := 3
const STEEPEST := 80.0
const OVER := 1000.0


## How far toward the reader (the book's z; behind the spine below 0) the look [param f] from [param pitch] degrees, tilted
## [param tilt] more, meets the page's plane at the top edge of a frame [param up] high (its lens's tangent up from the middle):
## -[constant OVER] where that edge looks over it. Pure.
static func top_reach(f: PageShot.Fit, pitch: float, tilt: float, up: float) -> float:
	var eye := PageShot.eye_at(f.aim, f.dist, pitch, tilt, 0.0)
	var fwd := (f.aim - eye).normalized()
	var top := (fwd + fwd.cross(Vector3.UP).normalized().cross(fwd) * up).normalized()
	if top.y >= -1e-4:
		return -OVER
	return maxf(eye.z - top.z * eye.y / top.y, -OVER)


## A look's pitch, [param pitch] degrees as set, for a scene standing [param tall] high (the book's units): less steep by
## [param per] degrees for each unit past [param from], never under [param least] (a pitch set lower keeps its own). Pure.
static func eased(pitch: float, tall: float, from: float, per: float, least: float) -> float:
	if tall <= from or per <= 0.0:
		return pitch
	return maxf(minf(pitch, least), pitch - per * (tall - from))


## The points a view of the pages from [param from] to [param to] across (the book's units, the spine at 0) must hold: the
## paper's corners and what stands over that width on each of [param standing] - every panel's top edge cut to it, or, for a
## null (no part says what stands), `rise` at `rise_at` across it. The paper is held down to [param near] toward the reader (the
## book's z; INF its edge).
func _region(from: float, to: float, standing: Array, near := INF) -> PackedVector3Array:
	var z := BookKit.PAGE_H * 0.5 + BOARD
	var n := minf(near, z)
	var out := PackedVector3Array([Vector3(from, 0.0, -z), Vector3(to, 0.0, -z), Vector3(from, 0.0, n), Vector3(to, 0.0, n)])
	for st: Variant in standing:
		if st == null:
			if _rise > 0.0:
				out.append_array([Vector3(from, _rise, _rise_at), Vector3(to, _rise, _rise_at)])
			continue
		var edges: PackedVector3Array = (st as BookKit.Standing).edges
		var cut := PackedVector3Array()
		for i in range(0, edges.size() - 1, 2):
			cut_to(edges[i], edges[i + 1], from, to, cut)
		# (a panel's edge ends where the next begins: each point once)
		for q in cut:
			if not q.is_equal_approx(out[out.size() - 1]):
				out.append(q)
	return out


## The part of the edge from [param a] to [param b] between [param from] and [param to] across (x), its two ends appended to
## [param out]; nothing where it lies wholly outside. Pure.
static func cut_to(a: Vector3, b: Vector3, from: float, to: float, out: PackedVector3Array) -> void:
	if maxf(a.x, b.x) < from or minf(a.x, b.x) > to:
		return
	if absf(b.x - a.x) < 1e-6:
		out.append_array([a, b])
		return
	out.append(a.lerp(b, clampf((from - a.x) / (b.x - a.x), 0.0, 1.0)))
	out.append(a.lerp(b, clampf((to - a.x) / (b.x - a.x), 0.0, 1.0)))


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
	for pg: Variant in lay.pages:
		var ws: Array = (pg as Dictionary)["words"]
		_page_first.append(int(ws[0]) if not ws.is_empty() else -1)
		_page_last.append(int(ws[ws.size() - 1]) if not ws.is_empty() else -1)


## The page the reading camera is on now, [param opened] how far the cover is open: -1 the whole spread, 0 the left page, 1 the
## right ([method page_wanted]), timed in the words' clock by the open spread's words, the next spread's first word and when
## the spread came to lie still.
func _page_now(opened: float) -> int:
	var lay := pages.layout
	if lay != _pages_seen:
		_take_pages(lay)
	if pages.subs == null or not is_instance_valid(pages.subs):
		return -1
	var now := heard_now(pages.subs, 0.0)
	var still: bool = opened >= OPEN and book.turn_t < 0.0
	if not still:
		_still_at = INF
	elif absf(now - _last_now) > JUMP:
		_still_at = -INF              # a seek, or the first frame, lands on a spread already lying still
	elif _still_at == INF:
		_still_at = now
	_last_now = now
	var s := book.spread
	var lead := float(camera.call(&"lead")) if camera != null else 0.0
	var lift := INF
	var next := _first_of(2 * s + 2)
	if next < 0:
		next = _first_of(2 * s + 3)
	var t_next := _said_from(next)
	if t_next < INF:
		lift = t_next - float(format.asked("book_turn_lead", [], BookKit.TURN_LEAD))
	else:
		# nothing more read after this spread (a book's end, or pages the voice never reads): out by its last word's end
		var last := maxi(_last_of(2 * s), _last_of(2 * s + 1))
		if last >= 0 and _last_said() <= last and pages.lay_t.has(last):
			lift = float(pages.lay_t[last])
	var left_t0 := _said_from(_first_of(2 * s))
	var right_t0 := _said_from(_first_of(2 * s + 1))
	# the drift counted in the spread's words, the camera's word as far ahead as it looks: every spread pans alike, its later
	# words' times unknown to a streaming voice or not
	var last_w := maxi(_last_of(2 * s), _last_of(2 * s + 1))
	_across = PageDrift.across_words(_camera_word(lead), _first_of(2 * s), last_w, _first_of(2 * s + 1), _firm_now, _drift_share)
	# held at the page's middle, never following the line read down it: the spread is read in one pan across, with no climb
	# back to the top as the reading reaches the right page
	_down = DOWN_HELD
	var want := page_wanted(now, left_t0, right_t0, lift, _still_at + _in_after, lead, _out_before)
	_k_target = page_k(now, minf(left_t0, right_t0), lift, _still_at + _in_after, lead, _out_before)
	return want


## How close the reading camera's look is at [param now] (the words' clock; 0 the whole spread, 1 close), as [method page_wanted]
## chooses but eased: in from the spread lying still and seen whole ([param in_at]) over [constant IN_EASE], out over the first
## [constant OUT_SHARE] of the [param out_before] before the leaf lifts ([param lift]), held wide through the turn - each a
## smoothstep, its speed none at either end, so pulling out, the turn and closing in again join without a corner for the camera's
## springs to round. A spread that would be seen close less than [constant CLOSE_LEAST] (from its first word [param first], [param
## lead] early) stays wide. INF for a time not known. Pure.
static func page_k(now: float, first: float, lift: float, in_at: float, lead: float, out_before: float) -> float:
	var out := lift - out_before
	if out - maxf(in_at, first - lead) < CLOSE_LEAST:
		return 0.0
	var k_in := smoothstep(in_at, in_at + IN_EASE, now) if in_at > -INF else 1.0
	var k_out := smoothstep(out, out + out_before * OUT_SHARE, now) if lift < INF else 0.0
	return k_in * (1.0 - k_out)


## How long the look takes to close in on a spread once it lies still (s), eased.
const IN_EASE := 3.0
## How much of the time before the leaf lifts the look takes to ease out to the whole spread: wide well before the turn, the
## lazy camera on its way out with it.
const OUT_SHARE := 0.3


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
		if pages.lay_t0.has(k):
			return float(pages.lay_t0[k])
	return INF


## The last layout word the voice is known to say: the last of the spoken words with a printed one.
func _last_said() -> int:
	var map := pages.map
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
	var w := book.node.scale.x
	var at := book.node.position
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
	if _lens > 0.0 and not is_equal_approx(book.cam.fov, _lens):
		book.cam.fov = _lens
	var wide := _wide_view()
	var close_aim := wide.aim
	var close_dist := wide.dist
	var close_pitch := wide.pitch
	var k := book.open * (0.0 if at == null or book.turn_t >= 0.0 else 1.0)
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
	var cam := book.cam
	var half := tan(deg_to_rad(cam.fov) * 0.5)
	var view: Vector2 = cam.get_viewport().get_visible_rect().size if cam.is_inside_tree() else Vector2(16.0, 9.0)
	var aspect: float = view.x / maxf(view.y, 1.0)
	var deep := size.y * sin(deg_to_rad(pitch))
	if not whole:
		return deep / (maxf(_fill, 0.05) * 2.0 * half)
	# (measured to its near edge, which stands nearer the eye than its middle and so looks larger)
	var fill := minf(_fill, CONTAIN)
	return maxf(deep / (fill * 2.0 * half), size.x / (CONTAIN * 2.0 * half * aspect)) + size.y * 0.5 * cos(deg_to_rad(pitch))

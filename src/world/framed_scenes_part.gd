extends FormatPart
class_name FramedScenesPart

## FramedScenesPart - the show's scenes cast into the frames of a book's pages: a part of a book's definition (a comic's,
## data/formats/comic.json), after its pages, bound book and page drawn, whose questions it answers. It lays the pages out itself
## ([PanelsLayout] by its `layout` recipe) and hands them to the book's pages as theirs (`book_layout`); each frame of the spread
## open is a scene the show mints in a viewport of its own, drawn onto its page (`book_draw_image`, `book_page_state`), and one
## frame a spread may hold a clip of the library instead ([FilmPanel], [Films]).
##
## The show's cast is this part's ([method take_over]): a cut moves the reading to the next frame of the spread's plan, or, the
## plan read, turns to the next spread - the book turns its leaf to the spread being read (`book_spread_wanted`), and its camera
## frames the frame read (`book_reading_at`). The frame read is cast at once, the rest of a spread one a frame.
##
## Every frame in shot runs (off the frame read, at half the rate live; an export runs every one every frame); a frame out of
## shot, and every frame of a spread turning away, holds its last picture - its viewport stopped, never cleared, which costs
## nothing - until the leaf is down and its viewport is given back. A frame's viewport is sized by how large it stands in shot,
## opened larger as the camera comes to it, and drawn only once it has drawn (an unopened target is whatever was in its memory).
##
## Test: tests/format/comic_motion_check.gd, tests/format/comic_camera_check.gd, tests/format/film_clock_check.gd; its pixels
## tests/format/comic_look_probe.gd.

## What it frames scenes on - its settings, a definition's to set ([FormatPart]).
const FIELDS := {
	"layout": {"label": "Layout", "type": "text", "default": "panels",
		"blurb": "The recipe of data/layouts/ the pages' frames are laid out by (its `grid`, its `plan` and its `spreads`)."},
}

## A frame's viewport height, as a share of the stage's shorter side, and its bounds (px): sharp at the tight shot, never huge.
const FRAME_SCALE := 1.0
const FRAME_MIN := 224
const FRAME_MOST := 1400
## What a viewport given back is sized to (px).
const IDLE := 64
## Viewport pixels a frame gets per pixel it covers in shot: above 1, so a frame the camera drifts to is sharp already; and how
## much larger it must want to be before it is opened larger (a target chasing the shot pixel for pixel opens every frame).
const OVERSAMPLE := 1.35
const REOPEN := 1.5
## Live frames off the one read repaint every this many frames, handed the whole time between.
const OFF_PERIOD := 2
## Frames a frame must render before it may be held (held unrendered, it holds an empty picture), and before it may be drawn.
const WARM := 24
const FIRST_DRAW := 2
## Segments of a rounded corner; the frame's ink line (page px).
const CORNER_SEGS := 5
const INK_WIDTH := 4.0

var _lay: PanelsLayout = null
var _vp_of: Array = []            # per frame of the spread open: its viewport
var _cast: Array = []             # ...its scene (null until cast)
var _to_cast: Array = []          # frames still to cast, one a frame
var _held := {}                   # page -> its frames' viewports, in order on the page (what its image `at` indexes)
var _warm := {}                   # viewport -> frames it has rendered
var _free: Array = []             # viewports given back
var _live: Array = []             # frames running this frame
var _frame := 0
var _shot := 0                    # cuts this session: the camera's shot
var _film_prev := ""              # the clip the last spread played, so two in a row differ
var _px := 512
var _stage := Vector2(1280, 720)
var _ink := Color(0.07, 0.065, 0.075)


## The bound book (what the part that answers `the_bound_book` shares): where it stands and the pages its leaves show.
var book: OpenBook


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	book = format.asked("the_bound_book")


## The page drawn (the part that answers `the_page`): what any other picture on a page is drawn by.
var drawn: FormatPart:
	get:
		if _drawn == null and format != null:
			_drawn = format.answerer("the_page")
		return _drawn

var _drawn: FormatPart = null

## The show it is handed: the format's.
var feed: ShowFeed:
	get:
		return format.feed


func mount(st: SubViewport) -> void:
	super.mount(st)
	_size_to(Vector2(st.size))


## The pages, laid out here: the book's pages keep them as theirs.
func book_layout() -> BookLayout:
	if _lay == null:
		_lay = PanelsLayout.new()
		_lay.open(String(setting("layout")), 0)
	return _lay


func begin_session() -> void:
	super.begin_session()
	_let_go()
	_ink = BookKit.roll(feed.session_seed())["ink"]
	(book_layout() as PanelsLayout).open(String(setting("layout")), feed.session_seed())
	_turn(0)


## The session is over: every frame let go, nothing cast, nothing running.
func release() -> void:
	super.release()
	_let_go()
	if _lay != null:
		_lay.open(String(setting("layout")), 0)


func on_stage_resized(size: Vector2) -> void:
	_size_to(size)


func _size_to(size: Vector2) -> void:
	_stage = size
	_px = clampi(int(minf(size.x, size.y) * FRAME_SCALE), FRAME_MIN, FRAME_MOST)


# --- the cast --------------------------------------------------------------------------------------------------------------

func owns_cast() -> bool:
	return true


## A cut: the reading on to the next frame of the plan, or to the next spread once the plan is read; the frame read cast if it
## is still owed, and its scene handed back. The session's first ask opens on the frame the spread starts at.
func take_over(outgoing: GhostScene) -> GhostScene:
	if _lay == null or _lay.spread_i < 0:
		return null
	if outgoing != null:
		if _lay.plan_done():
			_turn(_lay.spread_i + 1)
		else:
			_lay.step_on()
		_shot += 1
	_cast_frame(_lay.read)
	return _focal()


func _focal() -> GhostScene:
	if _lay == null or _lay.read < 0 or _lay.read >= _cast.size():
		return null
	var sc: Variant = _cast[_lay.read]
	return sc if sc != null and is_instance_valid(sc) else null


## The leaf turned to spread [param idx] (or the book opened on it): the spread turning away keeps its pictures (each viewport
## held, its scene freed) until the leaf is down; the new one is rolled, its footage chosen, its plan made and its frames given
## viewports, the frame read cast now and the rest queued.
func _turn(idx: int) -> void:
	for vp: Variant in _vp_of:
		_blank(vp)
	_lay.turn(idx)
	var film := _film_for()
	_lay.plan_spread(int(film.get("at", -1)), film.get("clip", {}))
	var n := _lay.frames.size()
	_vp_of = []
	_cast = []
	_cast.resize(n)
	for p: Variant in [idx * 2, idx * 2 + 1]:
		_give_back(p)
		_held[p] = []
	for i in n:
		var vp := _viewport()
		_vp_of.append(vp)
		(_held[_lay.page_of(i)] as Array).append(vp)
	_to_cast = []
	for i in n:
		if i != _lay.read:
			_to_cast.append(i)
	_cast_frame(_lay.read)


func _cast_frame(i: int) -> void:
	if i < 0 or i >= _cast.size() or (_cast[i] != null and is_instance_valid(_cast[i])):
		return
	var vp: SubViewport = _vp_of[i]
	_open(i, _px_for(i))
	if i == _lay.film_at and not _lay.film_clip.is_empty():
		var film := FilmPanel.new()
		film.feed = feed
		film.set_clip(_lay.film_clip, maxf(feed.show_time(), 0.0))
		film.init_with_seed(hash([_lay.spread_i, i, "film"]), "static")
		film.scene_name = "film"
		vp.add_child(film)
		_cast[i] = film
		return
	# each frame its own draw off the show (the salt), quiet but for the one read: a spread cast is one change of scene
	var sc := feed.mint_scene(hash([_lay.spread_i, i]) & 0xFFFF, i != _lay.read)
	vp.add_child(sc)
	_cast[i] = sc


## Whether the spread just rolled gets footage, and in which frame (`{at, clip}`, {} none): drawn off the spread as often as the
## library's frequency says, a clip other than the last spread's, in the frame nearest its shape, and only where the window of
## it this moment needs is cut already (asking starts the cut; a spread without it plays scenes).
func _film_for() -> Dictionary:
	if Films.frequency() <= 0.0 or _lay.frames.is_empty():
		return {}
	var r := RandomNumberGenerator.new()
	r.seed = hash([feed.session_seed(), "film-spread", _lay.spread_i])
	if r.randf() > Films.frequency():
		return {}
	var list := Films.clips()
	if list.is_empty():
		return {}
	var at := r.randi() % list.size()
	if list.size() > 1 and String((list[at] as Dictionary).get("source", "")) == _film_prev:
		at = (at + 1) % list.size()
	var clip: Dictionary = list[at]
	var want := Films.aspect_of(clip)
	var frame := _lay.nearest_aspect(want) if want > 0.0 else r.randi() % _lay.frames.size()
	if not Films.warm(clip, maxf(feed.show_time(), 0.0)):
		return {}
	_film_prev = String(clip.get("source", ""))
	return {"at": frame, "clip": clip}


# --- viewports -------------------------------------------------------------------------------------------------------------

func _viewport() -> SubViewport:
	if not _free.is_empty():
		return _free.pop_back()
	var vp := SubViewport.new()
	vp.size = Vector2i(IDLE, IDLE)
	vp.transparent_bg = false
	vp.disable_3d = true                    # every scene rasterizes to the 2D canvas
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(vp)
	return vp


## Frame [param i]'s viewport at [param px] tall and its shape, running: only ever larger within a spread (a target shrunk while
## drawn throws its picture away).
func _open(i: int, px: int) -> void:
	var vp: SubViewport = _vp_of[i]
	var want := Vector2i(maxi(IDLE, int(round(float(px) * _lay.aspect_of(i)))), maxi(IDLE, px))
	if want.x > vp.size.x or want.y > vp.size.y:
		vp.size = Vector2i(maxi(want.x, vp.size.x), maxi(want.y, vp.size.y))
	_resume(vp)


## How tall frame [param i] earns to be (px): as tall as it stands in shot, oversampled, at least [constant IDLE]; the frame
## read and the footage up to [constant FRAME_MOST], the rest to the stage's own share, and never past what its page shows.
func _px_for(i: int) -> int:
	var r := _on_screen(i)
	var tall := maxf(r.size.y, r.size.x / maxf(_lay.aspect_of(i), 0.01))
	var most := FRAME_MOST if (i == _lay.read or i == _lay.film_at) else _px
	var rect := _lay.rects[i]
	var page_px := int(rect.size.y * float(drawn.setting("scale")) * OVERSAMPLE) if drawn != null else most
	return clampi(int(round(tall * OVERSAMPLE)), IDLE, maxi(IDLE, mini(most, page_px)))


## Stopped without clearing: the target keeps its last picture. Stopped first, freed second, or it repaints empty between.
func _freeze(vp: SubViewport) -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.process_mode = Node.PROCESS_MODE_DISABLED


func _resume(vp: SubViewport) -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.process_mode = Node.PROCESS_MODE_INHERIT


func _blank(vp: SubViewport) -> void:
	_freeze(vp)
	for c in vp.get_children():
		c.queue_free()


## Page [param p]'s viewports given back: blanked, made small, free for the next spread.
func _give_back(p: int) -> void:
	for vp: Variant in _held.get(p, []):
		_blank(vp)
		vp.size = Vector2i(IDLE, IDLE)
		_warm.erase(vp)
		_free.append(vp)
	_held.erase(p)


## Nothing cast or held: every viewport blanked and free.
func _let_go() -> void:
	for p: Variant in _held.keys():
		_give_back(p)
	_vp_of = []
	_cast = []
	_to_cast = []
	_live = []
	_frame = 0
	_shot = 0
	_film_prev = ""


# --- every frame ----------------------------------------------------------------------------------------------------------

## One queued frame cast a frame, before the book turns and is framed.
func before_advance(features: Variant, delta: float, bookend: float) -> void:
	super.before_advance(features, delta, bookend)
	if not _to_cast.is_empty():
		_cast_frame(int(_to_cast.pop_front()))


func advance(features: Variant, delta: float, bookend: float) -> void:
	super.advance(features, delta, bookend)
	if _lay == null or _lay.spread_i < 0:
		return
	# the pages of a spread turned away are given back once its leaf is down
	var need: Array = book.needed_pages() if book != null else []
	need.append_array([_lay.spread_i * 2, _lay.spread_i * 2 + 1])
	for p: Variant in _held.keys():
		if not need.has(int(p)):
			_give_back(int(p))
	_run(need)
	_tick(features, delta)


## Which frames run this frame: the one read and the footage always, a frame not yet warm wherever it is, the rest where they
## stand in shot on a page the book shows; off the one read and the footage, every [constant OFF_PERIOD] frames live.
func _run(shown: Array) -> void:
	_frame += 1
	var every := _export()
	var screen := Rect2(Vector2.ZERO, _stage).grow(_stage.x * 0.06)
	var in_book: Array = book.needed_pages() if book != null else []
	var keep: Array = []
	for i in _cast.size():
		if _cast[i] == null or not is_instance_valid(_cast[i]):
			continue
		var vp: SubViewport = _vp_of[i]
		var cold := int(_warm.get(vp, 0)) < WARM
		var seen := in_book.has(_lay.page_of(i)) and _on_screen(i).intersects(screen)
		var mine := i == _lay.read or i == _lay.film_at
		if not (mine or cold or seen) or not shown.has(_lay.page_of(i)):
			_freeze(vp)
			continue
		keep.append(i)
		if not (every or mine or cold or (_frame + i) % OFF_PERIOD == 0):
			_freeze(vp)
			continue
		_warm[vp] = int(_warm.get(vp, 0)) + 1
		var px := _px_for(i)
		if px > vp.size.y and (mine or float(px) > float(vp.size.y) * REOPEN):
			_open(i, px)
		_resume(vp)
	_live = keep


## Every live frame but the one read (the show runs that one as its scene now), each on its own turn handed the time since.
func _tick(features: Variant, delta: float) -> void:
	var focal := _focal()
	var dt := minf(delta, 1.0 / 30.0)
	for i: Variant in _live:
		var sc: Variant = _cast[i]
		if sc == null or not is_instance_valid(sc) or sc == focal:
			continue
		var vp: SubViewport = _vp_of[i]
		var period := 1 if (_export() or i == _lay.film_at or int(_warm.get(vp, 0)) < WARM) else OFF_PERIOD
		if (_frame + i) % period != 0:
			continue
		(sc as GhostScene).update(features, dt * period)
		(sc as GhostScene).view.commit(dt * period)


## An export renders offline, a frame at a time: nothing to save by holding a frame there.
func _export() -> bool:
	return _exporting


static var _exporting := OS.get_cmdline_user_args().has("--export")     # whether this process renders an export


## Where frame [param i] of the spread open stands on the stage (px), flat on its page; far off where it is behind the eye.
func _on_screen(i: int) -> Rect2:
	var cam: Camera3D = format.world_camera
	if cam == null or not cam.is_inside_tree() or book == null:
		return Rect2(-1e6, -1e6, 1.0, 1.0)
	var rect := _lay.rects[i]
	var p := _lay.page_of(i)
	var xf := book.node.global_transform
	var out := Rect2()
	var first := true
	for q: Variant in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var w := xf * page_point(p, q)
		if cam.is_position_behind(w):
			return Rect2(-1e6, -1e6, 1.0, 1.0)
		var s := cam.unproject_position(w)
		out = Rect2(s, Vector2.ZERO) if first else out.expand(s)
		first = false
	return out


## Point [param q] (page px) of page [param p] in the book's own units, flat on the paper: the spine along z at x = 0, the
## left page to -x.
static func page_point(p: int, q: Vector2) -> Vector3:
	var x := q.x / BookLayout.PAGE.x
	return Vector3(x if p % 2 == 1 else x - 1.0, 0.0, (q.y / BookLayout.PAGE.y - 0.5) * BookKit.PAGE_H)


# --- what the book asks ---------------------------------------------------------------------------------------------------

## The spread the book turns to: the one being read.
func book_spread_wanted(want: int) -> int:
	return _lay.spread_i if _lay != null and _lay.spread_i >= 0 else want


## What page [param page]'s picture depends on beyond its frames' places: each frame's picture while it runs (so the page is
## drawn again every frame), whether it has drawn yet while it is held.
func book_page_state(page: int) -> String:
	var out := ""
	for vp: Variant in _held.get(page, []):
		var v: SubViewport = vp
		if v.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
			out += "%d," % _frame
		else:
			out += "h%d," % (1 if int(_warm.get(v, 0)) >= FIRST_DRAW else 0)
	return out


## Image [param im] drawn on a page's canvas [param ci]: a frame's picture inside its rounded corners and its ink line, or the
## empty ruled frame of one not yet drawn; any other picture the page's own way.
func book_draw_image(ci: CanvasItem, im: Dictionary) -> void:
	if not im.has("frame"):
		drawn.call(&"_draw_image_own", ci, im)
		return
	var rect: Rect2 = im["rect"]
	var vps: Array = _held.get(int(im["page"]), [])
	var outline := _rounded(rect, float(im.get("radius", 0.0)))
	var vp: SubViewport = vps[int(im["at"])] if int(im["at"]) < vps.size() else null
	if vp != null and int(_warm.get(vp, 0)) >= FIRST_DRAW:
		var uvs := PackedVector2Array()
		for q in outline:
			uvs.append((q - rect.position) / rect.size)
		ci.draw_polygon(outline, PackedColorArray([Color.WHITE]), uvs, vp.get_texture())
	else:
		ci.draw_colored_polygon(outline, Color(_ink, 0.06))
	var ring := outline.duplicate()
	ring.append(outline[0])
	ci.draw_polyline(ring, _ink, INK_WIDTH, true)


## [param rect]'s outline with corners of [param radius] (px), clockwise from its top-left.
static func _rounded(rect: Rect2, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	if r < 0.5:
		return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])
	var centers := [rect.position + Vector2(r, r), Vector2(rect.end.x - r, rect.position.y + r), rect.end - Vector2(r, r),
		Vector2(rect.position.x + r, rect.end.y - r)]
	for c in 4:
		var from := PI + float(c) * PI * 0.5
		for s in CORNER_SEGS + 1:
			var a := from + PI * 0.5 * float(s) / float(CORNER_SEGS)
			out.append((centers[c] as Vector2) + Vector2(cos(a), sin(a)) * r)
	return out


## The frame being read, for the book's camera ([BookKit.FrameRead]): its page, its rect (page px), which shot this is (one a
## cut) and whether it must be seen whole (footage has edges a scene has not); null before the book opens. The one made last
## where it says the same.
func book_reading_at() -> BookKit.FrameRead:
	if _lay == null or _lay.spread_i < 0 or _lay.read >= _lay.frames.size():
		return null
	var page := _lay.page_of(_lay.read)
	var rect := _lay.rects[_lay.read]
	var whole := _lay.read == _lay.film_at
	if _reading_at == null or not _reading_at.says(page, rect, _shot, whole):
		_reading_at = BookKit.FrameRead.new(page, rect, _shot, whole)
	return _reading_at


var _reading_at: BookKit.FrameRead = null


## A probe's line: the frames running and those cast.
func debug_line() -> String:
	return "spread %d read %d plan %s live %s film %d" % [_lay.spread_i if _lay != null else -1,
		_lay.read if _lay != null else -1, str(_lay.plan if _lay != null else []), str(_live),
		_lay.film_at if _lay != null else -1]

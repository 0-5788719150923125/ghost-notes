extends FormatPart
class_name BookCameraPart

## BookCameraPart - how a book is seen (its pages and bound book before it in its definition, `the_pages`, `the_bound_book`): a
## gentle camera, unlike the comic's. A wide view of the spread most of the time, drifting toward the page and then the lines
## being read, changing framing on a slow schedule drawn from the session seed and the show clock (so an export frames the same
## shots). Every channel follows by the one follow every flown camera has ([CameraFollow]: the Camera card's over the format's
## own), so nothing is a jump; the Camera dial scales how far and how often it moves. A book in another hand (one written in a
## hand, a pop-up book) answers its `book_*` questions of where to look. It ticks after the book has turned and laid out, through
## the book's own eye.
##
## A book of frames (the part that answers `book_reading_at`: the frame read, [FramedScenesPart]) is framed by its `camera`, a
## row of [Cameras]: each cut a shot of the frame read, fitted to it - near enough that it fills between the row's `open` and
## `close` of the frame's height, all of it in shot where it must be seen whole - from an angle that walks a little each shot
## (its `swing`), through the row's `lens`; wide on the spread while the leaf turns.

## How the book is seen - its settings, a definition's to set ([FormatPart]): the camera's arc over one spread opens wide on both
## pages, closes in on the text being read as the reading gets under way and pulls back to wide before the leaf turns (the spring
## does the easing).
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
	"tilt": {"label": "Spread angle", "type": "num", "default": 1.0,
		"blurb": "How much of its own hashed angle each spread is seen at (its yaw, roll and tilt): words read across both pages want less."},
	"wide_aim": {"label": "Wide aim", "type": "vec3", "default": [0.0, 0.0, 0.06],
		"blurb": "Where the wide view aims (the book's units, from the spread's middle)."},
	"bare_view": {"label": "Bare spread", "type": "map", "default": {},
		"blurb": "The wide view of a spread with nothing standing on it (the book's `book_spread_bare`), `{dist, pitch, aim: [x, y, z]}` (none: as any spread)."},
	"local_aim": {"label": "Close aim", "type": "map",
		"default": {"across": 0.9, "up": 0.0, "lines": [-0.45, 0.5], "mid": 0.0, "scale": 1.0, "add": 0.05},
		"blurb": "Where the close view aims: `across` the share of the page out from the spine, `up` off the paper, and along the page `add + scale * (the line read, kept within `lines`, - mid)`."},
	"cover_view": {"label": "Cover shot", "type": "map", "default": {},
		"blurb": "A shot of the closed cover eased from as it opens, `{dist, pitch, aim: [x, y, z]}` (none: the spread framed half as wide on the closed half)."},
	"camera": {"label": "Camera", "type": "text", "default": "",
		"blurb": "The row of the Camera card's cameras (`Cameras`) a book of frames is framed by (none: a book of words, framed by the reading)."},
}

## The slow angle: each spread's own yaw (+/- degrees), a wander over minutes on top, a whisper of roll,
## and how many times slower than the framing the yaw settles.
const YAW_SPREAD := 9.0
const YAW_WANDER := 3.0
## Roll and forward/back tilt, the same way: an offset per spread plus a slow wander. Degrees, through the
## slow spring.
const ROLL_SPREAD := 2.5
const ROLL_WANDER := 1.5
const TILT_SPREAD := 2.5
const TILT_WANDER := 1.8
const ANGLE_SLOW := 3.0

# the camera: where each channel is, as its follow has it ([CameraFollow]: aim, distance, pitch; yaw and roll slower)
var _follow := CameraFollow.new([1.0, 1.0, 1.0, ANGLE_SLOW, ANGLE_SLOW])
var _c_aim := Vector3.ZERO
var _c_dist := 5.3
var _c_pitch := 60.0
var _c_yaw := 0.0
var _c_roll := 0.0
var _snap := true
var _reading_z := 0.0            # the line being read, as world z, heavily smoothed
var _shot := -1                  # the frame read's shot this camera last drew for, and what it drew
var _fill := 1.0
var _walk := 0.0
var _vary := 0.0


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

var _seed := 0                   # the session's, for each spread's own angle


## The part that answers book question [param q] (a hand's, a pop-up book's: its method of that name), null where none does
## and the camera's own stands - asked of the format once and kept.
func _answer(q: String) -> Object:
	if not _answers.has(q):
		_answers[q] = format.answerer(q) if format != null else null
	return _answers[q]


var _answers := {}


## The show it is handed: the book's.
var feed: ShowFeed:
	get:
		return format.feed


func begin_session() -> void:
	_snap = true
	_seed = format.feed.session_seed()
	_shot = -1
	_walk = 0.0
	_vary = 0.0


func advance(_features, delta: float, _bookend: float) -> void:
	if typeset == null or typeset._layout == null:
		return
	_tick(delta)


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
	var arc := _arc_shares()
	return smoothstep(0.0, arc.x, p) * (1.0 - smoothstep(1.0 - arc.y, 1.0, p))


func _hash01(i: int, salt: int) -> float:
	return float(hash([_seed, i, salt]) & 0xFFFFFF) / float(0xFFFFFF)


## The camera reads ahead: it aims at the word the voice will reach [constant CAM_LEAD] seconds from now,
## as a reader's eyes run ahead of the words they say. The springs that keep every move gentle also make
## it late, so the lead pays for them (measured on a left-to-right crossing: with no lead the aim crossed
## the spine 3.8 s after the voice, at 5 s 1.3 s before it). Kept on the open spread: the next spread is
## the page turn's.
const CAM_LEAD := 5.0

func _camera_word() -> int:
	var r: Dictionary = typeset._reading()
	if r.is_empty():
		return -1
	var li := int(r["layout"])
	if typeset._subs == null or not is_instance_valid(typeset._subs):
		return li
	var ahead: float = typeset._subs.now() + CAM_LEAD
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


## (asked of the part that answers `book_local_dist`, else the book's own, [method _local_dist_own])
func _local_dist() -> float:
	var by: Object = _answer("book_local_dist")
	return by.call("book_local_dist") if by != null else _local_dist_own()


## How close the camera comes at full "local" (before the Camera dial scales it). A format whose
## writing is smaller on the page than type overrides it.
func _local_dist_own() -> float:
	return float(setting("local_dist"))


## (asked of the part that answers `book_wide_view`, else the book's own, [method _wide_view_own])
func _wide_view() -> Dictionary:
	var by: Object = _answer("book_wide_view")
	return by.call("book_wide_view") if by != null else _wide_view_own()


## The wide view of the spread: `{dist, pitch}` and where it aims (`aim`, world). The whole spread, from well above.
func _wide_view_own() -> Dictionary:
	var bare: Dictionary = setting("bare_view")
	if not bare.is_empty() and bool(format.asked("book_spread_bare", [], false)):
		return {"dist": float(bare["dist"]), "pitch": float(bare["pitch"]),
			"aim": Vector3(float(bare["aim"][0]), float(bare["aim"][1]), float(bare["aim"][2]))}
	return {"dist": float(setting("wide_dist")), "pitch": float(setting("wide_pitch")), "aim": vec3("wide_aim")}


## The wide view as it stands now, for a part that frames by it (the pop-up book's desk, lit for it).
func framing_wide() -> Dictionary:
	return _wide_view()


## (asked of the part that answers `book_local_view`, else the book's own, [method _local_view_own])
func _local_view() -> Dictionary:
	var by: Object = _answer("book_local_view")
	return by.call("book_local_view") if by != null else _local_view_own()


## The close view's `{pitch}` (its distance is [method _local_dist]).
func _local_view_own() -> Dictionary:
	return {"dist": float(setting("local_dist")), "pitch": float(setting("local_pitch"))}


## (asked of the part that answers `book_local_aim`, else the book's own, [method _local_aim_own])
func _local_aim(page_x: float, line_z: float) -> Vector3:
	var by: Object = _answer("book_local_aim")
	return by.call("book_local_aim", page_x, line_z) if by != null else _local_aim_own(page_x, line_z)


## Where the close view aims, given the page the reading is on ([param page_x]: -0.5 left, 0.5 right) and its line
## ([param line_z], world z, smoothed): at that line on its own page.
func _local_aim_own(page_x: float, line_z: float) -> Vector3:
	var a: Dictionary = setting("local_aim")
	var lines: Array = a["lines"]
	return Vector3(page_x * float(a["across"]), float(a["up"]),
		float(a["add"]) + float(a["scale"]) * (clampf(line_z, float(lines[0]), float(lines[1])) - float(a["mid"])))


## (asked of the part that answers `book_spread_tilt`, else the book's own, [method _spread_tilt_own])
func _spread_tilt() -> float:
	var by: Object = _answer("book_spread_tilt")
	return by.call("book_spread_tilt") if by != null else _spread_tilt_own()


## How much of its own angle each spread is seen at (its yaw, roll and tilt, [constant YAW_SPREAD]): all of it, in print.
func _spread_tilt_own() -> float:
	return float(setting("tilt"))


## (asked of the part that answers `book_arc_shares`, else the book's own, [method _arc_shares_own])
func _arc_shares() -> Vector2:
	var by: Object = _answer("book_arc_shares")
	return by.call("book_arc_shares") if by != null else _arc_shares_own()


## The shares of a spread's words the camera spends closing in and pulling back: `(in, out)`.
func _arc_shares_own() -> Vector2:
	return Vector2(float(setting("arc_in")), float(setting("arc_out")))


func _tick(delta: float) -> void:
	if _answer("book_reading_at") != null:
		_tick_frames(delta)
		return
	var t := maxf(feed.show_time(), 0.0)
	var sev := _sev()
	var k := _arc()
	var wide := _wide_view()
	var close := _local_view()
	# Where the reading is on the spread: its page and its line, as world coordinates.
	var aim: Vector3 = wide.get("aim", Vector3(0.0, 0.0, 0.06))
	var li := _camera_word()
	var page_x := 0.0
	var line_z := 0.0
	if li >= 0:
		var w: Dictionary = typeset._layout.words[li]
		var rect: Rect2 = w["rect"]
		var side := int(w["page"]) % 2
		page_x = -0.5 if side == 0 else 0.5
		line_z = (rect.get_center().y / BookLayout.PAGE.y - 0.5) * BookKit.PAGE_H
	var zk := 1.0 - exp(-maxf(delta, 0.0) / 4.0)
	_reading_z = lerpf(_reading_z, line_z, zk)
	# Wide aims at the middle of the spread; local at the line being read on its own page.
	var local := _local_aim(page_x, _reading_z)
	var opened: float = bound._open_now()
	k *= opened                      # no closing-in on text that is still under a cover
	aim = aim.lerp(local, k)
	# A closed book is half as wide and sits on the right: frame IT, then widen as it opens (or, where the format has
	# a shot of its cover, ease from that to the spread: below).
	var cover := _cover_view()
	if cover.is_empty():
		aim.x += 0.5 * (1.0 - opened)
	# The book's place is never constant and never noticeably moving: each spread sits at its own angle
	# (hashed, so a render matches), reached through a spring several times slower than the framing, plus
	# a wander with a period of minutes.
	var tilted := _spread_tilt()
	var yaw := (_hash01(bound._spread, 41) - 0.5) * 2.0 * YAW_SPREAD * tilted \
		+ sin(t * 0.021 + float(_seed % 97)) * YAW_WANDER * sev
	# How close "local" is scales with the Camera dial; wide is always the whole spread.
	var near := lerpf(float(wide["dist"]), _local_dist(), clampf(0.55 + 0.3 * sev, 0.0, 1.0))
	var pitch := lerpf(float(wide["pitch"]), float(close["pitch"]), k) + sin(t * 0.029 + 1.3) * 1.5 * sev
	var dist := lerpf(float(wide["dist"]), near, k) * (1.0 + 0.015 * sin(t * 0.033 + 2.1) * sev)
	if cover.is_empty():
		dist *= lerpf(1.02, 1.0, opened)
	var roll := (_hash01(bound._spread, 53) - 0.5) * 2.0 * ROLL_SPREAD * tilted \
		+ sin(t * 0.047 + 0.7) * ROLL_WANDER * sev
	pitch += (_hash01(bound._spread, 67) - 0.5) * 2.0 * TILT_SPREAD * tilted + sin(t * 0.037 + 2.4) * TILT_WANDER * sev
	if not cover.is_empty():
		var shut := smoothstep(0.0, 1.0, 1.0 - opened)
		aim = aim.lerp(cover["aim"] as Vector3, shut)
		dist = lerpf(dist, float(cover["dist"]), shut)
		pitch = lerpf(pitch, float(cover["pitch"]), shut)
		yaw = lerpf(yaw, 0.0, shut)
		roll = lerpf(roll, 0.0, shut)
	_place([aim, dist, pitch, yaw, roll], delta, sev)


## The eye stepped [param delta] toward [param to] (`[aim, dist, pitch, yaw, roll]`, the book's units and degrees) by the follow
## and placed where the book stands; a severe camera's springs quicker, a gentle one's slower.
func _place(to: Array, delta: float, sev: float) -> void:
	_follow.configure(format.camera_follow())
	if _snap:
		_snap = false
		_follow.snap(to)
	var c := _follow.step(to, delta, bound._cam.position, 1.0 / lerpf(0.6, 1.4, sev * 0.5))
	_c_aim = c[0]
	_c_dist = c[1]
	_c_pitch = c[2]
	_c_yaw = c[3]
	_c_roll = c[4]
	var p := deg_to_rad(_c_pitch)
	var y := deg_to_rad(_c_yaw)
	var dir := Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p))
	# the camera is worked out in the book's own units and placed where the book stands in the world
	var w: float = bound._book.scale.x
	bound._cam.position = bound._book.position + (_c_aim + dir * _c_dist) * w
	bound._cam.look_at(bound._book.position + _c_aim * w, Vector3.UP)
	bound._cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(_c_roll))
	if not bound._cam.current:
		bound._cam.make_current()


## (asked of the part that answers `book_cover_view`, else the book's own, [method _cover_view_own])
func _cover_view() -> Dictionary:
	var by: Object = _answer("book_cover_view")
	return by.call("book_cover_view") if by != null else _cover_view_own()


## A shot of the closed book's cover, eased from as it opens (and back to, if it closes): `{aim, dist, pitch}`, or {}
## for the novel's own (the spread framed half as wide and shifted onto the closed half).
func _cover_view_own() -> Dictionary:
	var v: Dictionary = setting("cover_view")
	return {} if v.is_empty() else {"dist": float(v["dist"]), "pitch": float(v["pitch"]),
		"aim": Vector3(float(v["aim"][0]), float(v["aim"][1]), float(v["aim"][2]))}


# --- a book of frames ---------------------------------------------------------------------------------------------------

## The row of [Cameras] a book of frames is framed by (its `camera`).
func _camera_row() -> Dictionary:
	var list := Cameras.sanitize(feed.cameras if feed != null else [], true, format.key)
	return Cameras.entry_of(list, String(setting("camera")))


## A book of frames, a frame: wide on the spread while the leaf turns (and before the book is open), else on the frame read - its
## middle a little toward its page's, near enough to fit it as the shot drew - from the spread's own angle walked by the shots.
func _tick_frames(delta: float) -> void:
	var t := maxf(feed.show_time(), 0.0)
	var sev := _sev()
	var row := _camera_row()
	var at: Dictionary = _answer("book_reading_at").call("book_reading_at")
	var lens := Cameras.value(row, "lens")
	if lens > 0.0 and not is_equal_approx(bound._cam.fov, lens):
		bound._cam.fov = lens
	var wide := _wide_view()
	var aim: Vector3 = wide["aim"]
	var dist := float(wide["dist"])
	var pitch := float(wide["pitch"])
	var k: float = bound._open_now() * (0.0 if at.is_empty() or bound._turn_t >= 0.0 else 1.0)
	if not at.is_empty():
		if int(at["shot"]) != _shot:
			_draw_shot(int(at["shot"]), row, sev)
		var rect: Rect2 = at["rect"]
		var page := int(at["page"])
		var mid := rect.get_center().lerp(BookLayout.PAGE * 0.5, AIM_PULL)
		var c := Vector3(mid.x / BookLayout.PAGE.x - (0.0 if page % 2 == 1 else 1.0), 0.0,
			(mid.y / BookLayout.PAGE.y - 0.5) * BookKit.PAGE_H)
		var close_pitch := float(_local_view()["pitch"]) + _vary
		aim = aim.lerp(c, k)
		dist = lerpf(dist, _fit(rect.size / BookLayout.PAGE.x, close_pitch, bool(at["contain"])), k)
		pitch = lerpf(pitch, close_pitch, k)
	var tilted := _spread_tilt()
	var yaw := (_hash01(bound._spread, 41) - 0.5) * 2.0 * YAW_SPREAD * tilted + _walk * k \
		+ sin(t * 0.021 + float(_seed % 97)) * YAW_WANDER * sev
	var roll := (_hash01(bound._spread, 53) - 0.5) * 2.0 * ROLL_SPREAD * tilted + sin(t * 0.047 + 0.7) * ROLL_WANDER * sev
	pitch += (_hash01(bound._spread, 67) - 0.5) * 2.0 * TILT_SPREAD * tilted + sin(t * 0.037 + 2.4) * TILT_WANDER * sev
	_place([aim, dist, pitch, yaw, roll], delta, sev)


## How far a frame's aim is pulled from its middle toward its page's: a frame at the trim framed dead on puts the desk in shot.
const AIM_PULL := 0.12
## The most of the frame's height a frame that must be seen whole fills, on either axis.
const CONTAIN := 0.96

## Shot [param shot]'s own draws, off the session and the shot: how much of the frame's height the frame fills (between the
## row's `open` and `close`, the middle at Camera 0), how far the angle walks from the last shot's (within twice the row's
## `swing`, none at Camera 0) and how much higher or lower it looks.
func _draw_shot(shot: int, row: Dictionary, sev: float) -> void:
	_shot = shot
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

extends FormatPart
class_name WritingFramingPart

## WritingFramingPart - what the camera over it ([FlatCameraPart]) frames of a sheet written on: the whole of it, wide, and the
## place being written, close ([WritingWatch], its `watch`), between two looks (`wide`, `close`: how far the eye stands and how
## steeply it looks down). A format with a pen, a page and a page camera names `page_framing` beside them; what the page lies on
## is dressed for the wide look ([TopPart], asking `top_seen`).
##
## It answers `page_shot` (the shot, framed after the page has shown the moment), `opening_held_at` (when the page is first seen
## sharp), `close_held_at` (when the pen has done its last, where the close waits for it), `camera_lead` (how far ahead it looks,
## as far as its page camera does) and `top_seen`. Of a pen's gestures it asks `lens_near` (a pen held up to the lens, now or
## soon).
##
## Test: tests/world/writing_watch_unit.gd, tests/world/letter_check.gd, tests/world/episode_desk_check.gd.

const LOOK := {"dist": {"label": "Distance", "type": "meters"}, "pitch": {"label": "Pitch", "type": "degrees"}}
const FIELDS := {
	"wide": {"label": "Wide", "type": "map", "fields": LOOK, "default": {"dist": 1.45, "pitch": 74.0},
		"blurb": "The whole page with what is round it: `{dist, pitch}` (meters from it, degrees above what it lies on)."},
	"close": {"label": "Close", "type": "map", "fields": LOOK, "default": {"dist": 0.82, "pitch": 79.0},
		"blurb": "On the line being written: `{dist, pitch}`."},
	"watch": {"label": "Watches", "type": "map", "fields": WritingWatch.SCHEMA["fields"], "default": {},
		"blurb": "What it looks at and when it comes close ([WritingWatch])."},
}

## What it looks at ([WritingWatch]), made from its `watch` as its parts are taken and again as a note sets one.
var watch := WritingWatch.new()
var _shot := FlatShot.new()
var _framed := false
var _wide_far := 1.45
var _wide_pitch := 74.0
var _close_far := 0.82
var _close_pitch := 79.0
var _page: PageState
var _pen: PenState
var _cam: FormatPart = null


func took_parts() -> void:
	_page = PageState.of(format)
	_pen = PenState.of(format)
	_cam = format.part_by("page_camera")
	_take_settings()


func settings_changed() -> void:
	_take_settings()


func _take_settings() -> void:
	var wide: Dictionary = setting("wide")
	var close: Dictionary = setting("close")
	_wide_far = float(wide["dist"])
	_wide_pitch = float(wide["pitch"])
	_close_far = float(close["dist"])
	_close_pitch = float(close["pitch"])
	watch = WritingWatch.new(setting("watch"))
	watch.page = _page
	watch.pen = _pen
	watch.words = SpineState.of(format)
	var by := format.answerer("lens_near")
	if by != null:
		watch.lens_near = Callable(by, "lens_near")


## The page framed once it has shown the moment: wide on the whole of it - as it turns, on its head, where the page goes round -
## and close on what is watched, never off the paper.
func after_advance(_delta: float) -> void:
	watch.held_for = format.feed.intro_hold
	var f := watch.framing(camera_lead())
	var px := _page.sheet.px
	_shot.eye = format.world_camera
	_shot.k = f.k
	_shot.wide_aim = _page.world(Vector2(px.x * 0.5, px.y * (watch.turn_whole if f.turn else watch.whole)), 0.0)
	_shot.close_aim = _page.world(Vector2(clampf(f.line.x, px.x * watch.side_from, px.x * watch.side_to),
		clampf(f.line.y + watch.under, px.y * f.top, px.y * watch.down_to)), 0.0)
	_shot.wide_dist = _wide_far
	_shot.wide_pitch = _wide_pitch
	_shot.close_dist = _close_far
	_shot.close_pitch = _close_pitch
	_shot.page = _page.pages(_pen).x
	_shot.now = _page.now
	_shot.wander_at = watch.wander_at()
	_shot.pace = watch.pace()
	_framed = true


## What its page camera frames now: null before the first frame.
func page_shot() -> FlatShot:
	return _shot if _framed else null


func opening_held_at() -> float:
	return watch.opening()


func close_held_at() -> float:
	return watch.closes()


## How long the framing looks ahead of what it frames (as far as its page camera looks, [method FlatCameraPart.lead]): the page's
## pen is picked up once it has had it.
func camera_lead() -> float:
	return float(_cam.call(&"lead")) if _cam != null else 0.0


## Where the eye stands in the wide look, unturned.
func top_seen() -> Transform3D:
	var px := _page.sheet.px
	var aim := _page.world(Vector2(px.x * 0.5, px.y * watch.whole), 0.0)
	var p := deg_to_rad(_wide_pitch)
	var eye := aim + Vector3(0.0, sin(p), cos(p)) * _wide_far
	return Transform3D(Basis.looking_at(aim - eye, Vector3.UP), eye)

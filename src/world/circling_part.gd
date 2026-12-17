extends FormatPart
class_name CirclingPart

## CirclingPart - the world's eye circling what stands, lazily, from high above: round the middle of the box the format's
## distributions fill (`stood_box`, [DistributedPart]), as high and as far out as shares of its width, rising and falling and
## drawing nearer and farther a little as it goes so it never feels like a turntable, and seen as a tilt-shift photograph of a
## model ([MiniatureSheet]). Its numbers are its Camera card row's (its `camera`, [constant Cameras.REGISTRY] `circle`).
##
## A pure function of show time ([method shot]): a render, a scrub and the live show see one shot at one moment.
##
## Test: tests/world/circling_unit.gd.

const FIELDS := {
	"camera": {"label": "Camera", "type": "key", "default": "circle",
		"blurb": "Its row of the Camera card's cameras ([Cameras]), whose numbers it flies by."},
	"band": {"label": "Sharp band", "type": "vec2", "default": [0.22, 0.06],
		"blurb": "How much of the frame's height either side of where it looks is sharp, at no miniature and at the most."},
	"width": {"label": "Width", "type": "meters", "default": 2.6,
		"blurb": "The width it circles before anything stands (m)."},
}

## How far in front of the lens the tilt-shift sheet hangs (m).
const SHEET := 0.05

var _mini: MiniatureSheet = null
var _aspect := 9.0 / 16.0
var _force := Cameras.InForce.new()
## Its settings, read where they change ([method settings_changed]).
var _sort := "circle"
var _width := 2.6
## The answer to `stood_box` (the box what stands fills, [DistributedPart]), found once the parts are made; none, an empty box.
var _stood := Callable()


## The shot at show time [param t] of what fills [param box] (meters; empty: a city [param width] wide at the middle), flown by
## Camera card entry [param entry] (`circle`'s numbers, a field unset its row's default).
static func shot(t: float, entry: Dictionary, box: AABB, width := 2.6) -> EyeShot:
	var e := entry if not entry.is_empty() else {"sort": "circle"}
	var w := maxf(box.size.x, box.size.z) if box.size.length() > 0.0 else width
	var mid := box.get_center() if box.size.length() > 0.0 else Vector3.ZERO
	var floor_y := box.position.y if box.size.length() > 0.0 else 0.0
	var at := Vector3(mid.x, floor_y + (box.size.y * 0.15 if box.size.length() > 0.0 else 0.0), mid.z)
	var wander := Cameras.value(e, "wander")
	var turn := deg_to_rad(Cameras.value(e, "start") + Cameras.value(e, "speed") * t)
	var high := Cameras.value(e, "height") * w * (1.0 + wander * 0.18 * sin(TAU * t / 71.0 + 0.7))
	var out := Cameras.value(e, "reach") * w * (1.0 + wander * 0.14 * sin(TAU * t / 53.0 + 2.1))
	var s := EyeShot.new()
	s.eye = at + Vector3(cos(turn) * out, high, sin(turn) * out)
	s.at = at
	s.fov = Cameras.value(e, "lens")
	s.mini = Cameras.value(e, "miniature")
	return s


func took_parts() -> void:
	var who: Object = format.answerer("stood_box")
	_stood = Callable(who, "stood_box") if who != null else Callable()


func settings_changed() -> void:
	_sort = String(setting("camera"))
	_width = float(setting("width"))


func mount(_st: SubViewport) -> void:
	settings_changed()
	var band := vec2("band")
	_mini = MiniatureSheet.new(band, SHEET)
	_mini.name = "Miniature"
	if format.world_root != null:
		format.world_root.add_child(_mini)


func on_stage_resized(size: Vector2) -> void:
	if size.y > 0.0:
		_aspect = size.x / size.y


func after_advance(_delta: float) -> void:
	var cam := format.world_camera
	if cam == null:
		return
	var box: AABB = _stood.call() if _stood.is_valid() else AABB()
	var entry := _force.entry(format.feed.cameras if format.feed != null else [], format.key, _sort)
	var s := shot(format.now(), entry, box, _width)
	cam.global_transform = s.transform()
	cam.keep_aspect = Cameras.keep(_aspect)
	cam.fov = s.fov
	# (the tilt-shift sheet hangs inside the near plane's reach: nearer than it, the sheet is clipped away)
	cam.near = SHEET * 0.4
	cam.far = maxf(s.eye.distance_to(s.at) * 6.0, 10.0)
	if _mini != null:
		_mini.before(s, _aspect)


func release() -> void:
	if _mini != null and is_instance_valid(_mini):
		_mini.queue_free()
	_mini = null

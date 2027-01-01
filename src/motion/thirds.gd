extends RefCounted
class_name Thirds

## Thirds - where in the picture what a shot looks at stands, in a frame wider than it is tall: on a third, with room left on the
## side it faces, in place of the middle. An upright frame has no room beside it and keeps it in the middle.
##
## It is a hand's own of a shot ([constant KEYS], beside [Cuts]' in an episode's rows), set on the Camera card. The eye is turned,
## never moved ([method turned]), once all else of the shot is settled: what it is led round, and how it flies, are as they were.
##
## Nothing a city's stages are made by may name this ([CityStages]): they would all be made again with it.
##
## Test: tests/motion/thirds_unit.gd.

const KEYS := {
	"aside": {"label": "Framed across", "type": "number", "min": -0.8, "max": 0.8, "step": 0.01, "default": 0.0,
		"blurb": "In a wide video, where across it stands what this shot looks at: 0 the middle, -0.33 the left third, 0.33 the right. Leave the room on the side it faces. An upright video keeps it in the middle."},
	"raised": {"label": "Framed up", "type": "number", "min": -0.8, "max": 0.8, "step": 0.01, "default": 0.0,
		"blurb": "In a wide video, how high in it that stands: 0 the middle, 0.33 the upper third, -0.33 the lower."}}
## Looking this near straight up or down (the sine of it) a shot is left as it is: there is no level to keep.
const STEEP := 0.995


## [param list] with a hand's own framing of its shots laid over it ([param how], shot key -> its row); the very list where that
## says nothing of it.
static func over(list: Array, how: Dictionary) -> Array:
	var says := func(e: Dictionary) -> bool:
		var mine := DataPath.record(how.get(String(e.get("key", ""))))
		return KEYS.keys().any(func(k: String) -> bool: return mine.has(k))
	if not list.any(says):
		return list
	return list.map(func(e: Dictionary) -> Dictionary:
		if not says.call(e):
			return e
		var out := e.duplicate()
		var mine: Dictionary = how[String(e["key"])]
		for k: String in KEYS:
			if mine.has(k):
				out[k] = float(mine[k])
		return out)


## Where entry [param e]'s subject stands in a frame [param aspect] wide for its height: across and up, 0 the middle and 1 an
## edge.
static func of(e: Dictionary, aspect: float) -> Vector2:
	return Vector2(float(e.get("aside", 0.0)), float(e.get("raised", 0.0))) if aspect > 1.0 else Vector2.ZERO


## Turns [param s] so that what it looks at stands [param to] aside of the middle of a frame [param aspect] wide for its height,
## its horizon level; it looks as far off as it did.
static func turned(s: EyeShot, to: Vector2, aspect: float) -> void:
	var d := (s.at - s.eye).normalized()
	if to == Vector2.ZERO or s.up != Vector3.UP or absf(d.y) > STEEP:
		return
	var t := to * Cameras.lens(s.fov, aspect)
	var pitch := asin(clampf(d.y * sqrt(1.0 + t.length_squared()) / sqrt(1.0 + t.y * t.y), -1.0, 1.0)) - atan(t.y)
	var yaw := atan2(-d.x, -d.z) + atan2(t.x, cos(pitch) - t.y * sin(pitch))
	s.at = s.eye - Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3.BACK * s.eye.distance_to(s.at)

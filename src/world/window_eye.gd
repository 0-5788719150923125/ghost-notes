extends RefCounted
class_name WindowEye

## WindowEye - the eye that stands in a world seen through another's back ([ThroughPart]): held at one place in it, in a street,
## drifting along that street over the whole show, and turning as far as the show's own camera has turned since its shot began
## ([Looks]) - so what is behind the bars is a place looked into through a window, wherever the window itself has got to.
##
## Its street is one of those that world's rows cut, the one nearest its `at` that is long and, on a [Ribbon], runs along it: down
## one that does, the band is seen climbing ahead and passing overhead.
##
## A pure function of show time. Test: tests/world/window_eye_unit.gd.

const SCHEMA := {"type": "record",
	"blurb": "Where the eye stands in a world seen through another's back ([WindowEye]): in a street of it, drifting along.",
	"fields": {
		"at": {"type": "vec2", "length": true, "default": [0.0, 0.0],
			"blurb": "The place whose nearest long street it stands in (x, z; m)."},
		"height": {"type": "centimeters", "min": 0.5, "max": 400.0, "default": 3.0,
			"blurb": "How high over the street it is (m): under the roofs, or they are all it sees."},
		"speed": {"type": "number", "length": true, "min": -20.0, "max": 20.0, "default": 1.2,
			"blurb": "How fast it drifts along the street (m/s; below 0 the other way), slower where the street is too short for the show."},
		"rise": {"type": "number", "min": -60.0, "max": 60.0, "default": 10.0,
			"blurb": "How far up it looks (degrees): up the street, and at the band climbing beyond it."},
		"lens": {"type": "number", "min": 15.0, "max": 100.0, "default": 62.0,
			"blurb": "How much it takes in, across the frame's short side (degrees): wide, for a window is a small part of the frame."}}}
## How far from its `at` a street counts half as much (m), and how far ahead of it along the street it looks (m).
const NEAR := 0.6
const AHEAD := 0.3
## The share of its street kept clear at either end.
const ENDS := 0.05
## The farthest up or down it looks (radians).
const PITCH_MOST := 1.2


## How the show's eye has turned since its shot began (radians: round, then up), and the same of the shot a dissolve still shows,
## with the camera that draws that one (null: none shows). What flies the show's eye keeps one and writes it each frame
## (`eye_looks`).
class Looks:
	var turned := Vector2.ZERO
	var away: Camera3D = null
	var away_turned := Vector2.ZERO


var fov := 62.0
var _height := 0.03
var _speed := 0.012
var _rise := 0.0
var _line := PackedVector3Array()       # its street, on level ground (m)
var _lengths := PackedFloat32Array()
var _nearest := 0.0
var _ribbon: Ribbon = null


## The eye [param raw] says ([constant SCHEMA]) in a world whose streets are [param lanes] (lines on level ground, m), bent onto
## [param ribbon] (null: level). With no street it holds still over its `at`.
static func of(raw: Variant, lanes: Array, ribbon: Ribbon) -> WindowEye:
	var spec: Dictionary = Schema.filled(raw as Dictionary if raw is Dictionary else {}, SCHEMA)
	var e := WindowEye.new()
	e._height = float(spec["height"]) * 0.01
	e._speed = float(spec["speed"]) * 0.01
	e._rise = deg_to_rad(float(spec["rise"]))
	e.fov = float(spec["lens"])
	e._ribbon = ribbon
	var at := Layouts._v2(spec, "at", Vector2.ZERO) * 0.01
	e._line = _street(lanes, at, ribbon != null)
	if e._line.size() < 2:
		e._line = PackedVector3Array([Vector3(at.x, 0.0, at.y), Vector3(at.x, 0.0, at.y + 0.01)])
		e._speed = 0.0
	e._lengths.append(0.0)
	var best := INF
	for i in e._line.size():
		if i > 0:
			e._lengths.append(e._lengths[i - 1] + _flat(e._line[i]).distance_to(_flat(e._line[i - 1])))
		var off := _flat(e._line[i]).distance_to(at)
		if off < best:
			best = off
			e._nearest = e._lengths[i]
	return e


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## The street of [param lanes] it stands in: the longest near [param at], one along the band before one across it where it is
## [param banded].
static func _street(lanes: Array, at: Vector2, banded: bool) -> PackedVector3Array:
	var out := PackedVector3Array()
	var best := 0.0
	for line: PackedVector3Array in lanes:
		if line.size() < 2:
			continue
		var long := 0.0
		var along := 0.0
		var off := INF
		for i in line.size() - 1:
			var a := _flat(line[i])
			var b := _flat(line[i + 1])
			long += a.distance_to(b)
			along += absf(b.y - a.y)
			off = minf(off, Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at))
		if long <= 0.0:
			continue
		var worth := minf(long, 4.0) / (1.0 + pow(off / NEAR, 2.0))
		if banded:
			worth *= 0.1 + pow(along / long, 4.0)
		if worth > best:
			best = worth
			out = line
	return out


## Where it is and how it looks at show time [param t] of a show [param length] seconds long (0: not known), the show's eye turned
## by [param turned] ([Looks]).
func seen(t: float, length: float, turned: Vector2) -> Transform3D:
	var total := _lengths[_lengths.size() - 1]
	var least := total * ENDS
	var most := total * (1.0 - ENDS)
	var run := _speed * t
	var from := _nearest
	if length > 0.0:
		# (its `at` is passed halfway through the show, the whole of its way kept inside its street)
		var whole := clampf(_speed * length, least - most, most - least)
		from = clampf(_nearest - whole * 0.5, least - minf(whole, 0.0), most - maxf(whole, 0.0))
		run = whole * clampf(t / length, 0.0, 1.0)
	var along := clampf(from + run, least, most)
	var way := -1.0 if _speed < 0.0 else 1.0
	var here := _smooth(along)
	var ahead := _smooth(along + way * AHEAD) - here
	var yaw := atan2(-ahead.x, -ahead.z) + turned.x
	var pitch := clampf(_rise + atan2(ahead.y, maxf(_flat(ahead).length(), 0.0001)) + turned.y, -PITCH_MOST, PITCH_MOST)
	var flat := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), here + Vector3.UP * _height)
	return _ribbon.bent(flat) if _ribbon != null else flat


## The place [param d] (m) along its street, averaged over a little of it either side, so it turns smoothly round a bend.
func _smooth(d: float) -> Vector3:
	var out := Vector3.ZERO
	var all := 0.0
	for i in range(-4, 5):
		var w := 1.0 - absf(float(i)) / 5.0
		out += _on(d + float(i) * 0.03) * w
		all += w
	return out / all


func _on(d: float) -> Vector3:
	var i := clampi(_lengths.bsearch(d), 1, _line.size() - 1)
	var span := maxf(_lengths[i] - _lengths[i - 1], 0.000001)
	return _line[i - 1] + (_line[i] - _line[i - 1]) * ((d - _lengths[i - 1]) / span)


## Which way [param shot] faces over the ground it goes over, as [member Looks.turned] counts it (round, then up).
static func facing(shot: EyeShot) -> Vector2:
	var b := (shot.level as Transform3D).basis if shot.level is Transform3D else shot.transform().basis
	var f := -b.z
	return Vector2(atan2(-f.x, -f.z), asin(clampf(f.y, -1.0, 1.0)))


## How far round and up a shot facing [param now] has turned from [param was].
static func turn(was: Vector2, now: Vector2) -> Vector2:
	return Vector2(angle_difference(was.x, now.x), now.y - was.y)

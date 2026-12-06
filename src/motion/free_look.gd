extends RefCounted
class_name FreeLook

## FreeLook - a paused show looked over ([StageLook]): the eye turned about what it looks at and drawn in or out, until a lift
## breaks it free to be flown, turned where it stands and moved along where it looks. Held while paused; once the show plays it
## eases back to the show's own ([constant SETTLE]), its roll kept, bound to the camera again. Never rendered.

const SETTLE := 0.9
const PIVOT := 0.9
const RISE_MOST := 3.0

var _orbit := Vector3(0.0, 0.0, 1.0)   # bound to the camera: turned, tipped (rad) and drawn (times as far)
var _fly := Vector3.ZERO               # flown: turned and tipped where it stands (rad), and z 1 once a lift broke it free
var _moved := Vector3.ZERO             # ...and moved (m)
var _ahead := Vector3.FORWARD * PIVOT  # where the eye looked as last shown, as far as it turns about


## Turned, tipped (rad), drawn [param k] times as far (0.25 to 12 in all), lifted [param d_rise] m; flown, drawn is moved.
func look_by(d_yaw: float, d_pitch: float, k := 1.0, d_rise := 0.0) -> void:
	if _fly.z == 0.0 and d_rise == 0.0:
		_orbit = Vector3(wrapf(_orbit.x + d_yaw, -PI, PI), clampf(_orbit.y + d_pitch, -1.3, 1.3), clampf(_orbit.z * k, 0.25, 12))
		return
	_fly = Vector3(wrapf(_fly.x + d_yaw, -PI, PI), clampf(_fly.y + d_pitch, -1.3, 1.3), 1.0)
	_moved += _ahead * (1.0 - k)
	_moved.y = clampf(_moved.y + d_rise, -RISE_MOST, RISE_MOST)


## Whether the eye is let go of at all.
func active() -> bool:
	return _orbit.distance_to(Vector3(0.0, 0.0, 1.0)) > 1e-4 or Vector2(_fly.x, _fly.y).length() > 1e-4 or _moved.length() > 1e-4


## The show's own eye at once, bound to its camera.
func reset() -> void:
	_orbit = Vector3(0.0, 0.0, 1.0)
	_fly = Vector3.ZERO
	_moved = Vector3.ZERO


## Eye [param base] turned about [param pivot_dist] m ahead, drawn, flown; held while [param held], else eased back.
func eye(base: Transform3D, delta: float, held: bool, pivot_dist := PIVOT) -> Transform3D:
	if not held and active():
		var k := exp(-maxf(delta, 0.0) / SETTLE)
		_orbit = Vector3(_orbit.x * k, _orbit.y * k, 1.0 + (_orbit.z - 1.0) * k)
		_fly = Vector3(_fly.x * k, _fly.y * k, 0.0)
		_moved *= k
	var out := base
	if active():
		var pivot := base.origin - base.basis.z.normalized() * pivot_dist
		var turn := Basis(Vector3.UP, _orbit.x) * Basis(base.basis.x.normalized(), _orbit.y)
		out = Transform3D(turn * base.basis, pivot + turn * (base.origin - pivot) * _orbit.z)
		var fly := Basis(Vector3.UP, _fly.x) * Basis(out.basis.x.normalized(), _fly.y)
		out = Transform3D(fly * out.basis, out.origin + _moved)
	_ahead = -out.basis.z.normalized() * pivot_dist
	return out

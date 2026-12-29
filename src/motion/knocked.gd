extends RefCounted
class_name Knocked

## Knocked - a camera's aim snapping faster than a camera turns, played as a knock it rides out: what it looks at dips at once,
## swings the way it snapped and past it, and settles back with a spring's decay, as a drone hit by a clod of earth does.
##
## [method found] finds the snaps in a run of shots (the aim's turn between two samples [constant STEP] apart quicker than
## [constant SNAP]; a run of such samples is one snap), skipping what is hidden under a fade or black. [method over] lays them on
## a shot at a moment: until the snap the shot is its own, through it the aim is held and let go along the spring, after it the
## spring's lag is all that is left. Each snap two Vector4s: (from, to, its turn about the vertical, its pitch) and (the aim's
## turn and pitch as it began, when its shot is cut from, 0); radians.
##
## A CUT IS NO SNAP: the camera did not turn, another shot began. [method found] is told the cuts and looks between them, and what
## is still felt of a snap ends with its shot.
##
## Pure: a render, a scrub and the live show see one shot at one moment. Test: tests/motion/knocked_unit.gd.

## The sampling step (s) and the aim's turn (radians a second) past which it is a snap.
const STEP := 1.0 / 60.0
const COARSE := 0.1
const SNAP := 2.6
## The spring it settles by: its ring (Hz) and damping (under 1, it swings past where it goes first), and how long after a snap
## it is still felt (s).
const RING := 0.9
const DAMP := 0.32
const FELT := 3.0
## How far the aim dips at the knock (radians, at the most) and how soon after the knock that most is (s).
const DIP := 0.07
const DIP_AT := 0.1
## How far from a cut the shots on either side of it are looked at (s).
const AT_CUT := 1e-3


## The snaps in [param shots] (time -> [EyeShot], or null where none shows or it is hidden) from [param t0] to [param t1]: looked
## through [constant COARSE] apart, and closely only round a step that turns quicker than a snap; each shot between two of
## [param cuts] (when another begins at once, in order) by itself.
static func found(shots: Callable, t0: float, t1: float, cuts := PackedFloat32Array()) -> PackedVector4Array:
	var out := PackedVector4Array()
	var from := t0
	for c in cuts:
		if c > from and c < t1:
			out.append_array(_in_shot(shots, from, c - AT_CUT))
			from = c + AT_CUT
	out.append_array(_in_shot(shots, from, t1))
	return out


static func _in_shot(shots: Callable, t0: float, t1: float) -> PackedVector4Array:
	var out := PackedVector4Array()
	if t1 <= t0:
		return out
	var was: EyeShot = shots.call(t0)
	var t := t0
	var looked := t0
	while t < t1:
		var now: EyeShot = shots.call(minf(t + COARSE, t1))
		if was != null and now != null and _turn(was, now) / COARSE > SNAP and t + COARSE > looked:
			var from := maxf(t - COARSE, looked)
			looked = minf(t + 2.0 * COARSE, t1)
			out.append_array(_closely(shots, from, looked, t1))
		was = now
		t += COARSE
	return out


# The snaps in `shots` from `t0` to `t1`, looked through STEP apart, in a shot that lasts until `ends`.
static func _closely(shots: Callable, t0: float, t1: float, ends: float) -> PackedVector4Array:
	var out := PackedVector4Array()
	var t := t0
	var was: EyeShot = shots.call(t)
	var from := -1.0
	var turned := Vector2.ZERO
	var began := Vector2.ZERO
	while t < t1:
		var next := minf(t + STEP, t1)
		var now: EyeShot = shots.call(next)
		var step := Vector2.ZERO
		var snapped := false
		if was != null and now != null:
			step = _aim(now) - _aim(was)
			step.x = wrapf(step.x, -PI, PI)
			snapped = step.length() / STEP > SNAP
		if snapped:
			if from < 0.0:
				from = t
				turned = Vector2.ZERO
				began = _aim(was)
			turned += step
		elif from >= 0.0:
			out.append_array([Vector4(from, t, turned.x, turned.y), Vector4(began.x, began.y, ends, 0.0)])
			from = -1.0
		was = now
		t = next
	if from >= 0.0:
		out.append_array([Vector4(from, t, turned.x, turned.y), Vector4(began.x, began.y, ends, 0.0)])
	return out


## [param s] at show time [param t] with [param snaps] laid on it, a new shot ([param s] itself where none is felt), [param hard]
## of the way (the Camera card's Knocks).
static func over(s: EyeShot, t: float, snaps: PackedVector4Array, hard := 1.0) -> EyeShot:
	var off := Vector2.ZERO
	var own := _aim(s)
	for i in range(0, snaps.size() - 1, 2):
		var k := snaps[i]
		if t < k.x or t > minf(k.y + FELT, snaps[i + 1].z):
			continue
		var turn := Vector2(k.z, k.w)
		if t <= k.y:
			# (through the snap the aim is held where it began, the spring setting off from there)
			var held := Vector2(snaps[i + 1].x, snaps[i + 1].y) + turn * spring(t - k.x) - own
			held.x = wrapf(held.x, -PI, PI)
			off += held * hard
		else:
			off += turn * (spring(t - k.x) - 1.0) * hard
		var d := (t - k.x) / DIP_AT
		off.y -= DIP * hard * d * exp(1.0 - d) * clampf(turn.length() / 0.3, 0.3, 1.0)
	if off == Vector2.ZERO:
		return s
	var out := EyeShot.of(s.eye, s.at, s.fov, s.mini)
	out.up = s.up
	out.roll = s.roll
	out.level = s.level
	var aim := own + off
	aim.y = clampf(aim.y, -1.5, 1.5)
	var far := s.eye.distance_to(s.at)
	out.at = s.eye + Vector3(sin(aim.x) * cos(aim.y), sin(aim.y), cos(aim.x) * cos(aim.y)) * far
	return out


## How far along a snap the spring is [param secs] after it: 0 at once, eased off rest, past 1 as it swings beyond, settling on 1.
static func spring(secs: float) -> float:
	if secs <= 0.0:
		return 0.0
	var w := TAU * RING
	var wd := w * sqrt(1.0 - DAMP * DAMP)
	return 1.0 - exp(-DAMP * w * secs) * (cos(wd * secs) + DAMP * w / wd * sin(wd * secs))


# How far the aim turns from shot `a` to `b` (radians).
static func _turn(a: EyeShot, b: EyeShot) -> float:
	var step := _aim(b) - _aim(a)
	step.x = wrapf(step.x, -PI, PI)
	return step.length()


# Which way shot `s` looks: its turn about the vertical and its pitch (radians).
static func _aim(s: EyeShot) -> Vector2:
	var d := (s.at - s.eye).normalized()
	return Vector2(atan2(d.x, d.z), asin(clampf(d.y, -1.0, 1.0)))

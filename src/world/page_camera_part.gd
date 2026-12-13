extends FormatPart
class_name PageCameraPart

## PageCameraPart - the camera that looks down at something flat someone is reading or writing: a book's spread, a pad on a desk,
## a tablet's screen, a map. What it frames is the page's owner's to say, each frame, as a [PageShot] (the part that answers
## `page_shot`: a book's framing, the desk, the tablet's browsing): how close it is (0 the wide look, 1 the close one), where each
## look aims and how far and steeply it stands, which page is up, a turn no spring follows (a tablet turned to landscape), the
## clock its wander is read at and what the moment makes of its pace. The camera does the rest: the page's own small set-up (each
## page seen from its own turn, roll and tilt, hashed from the session and the page), a slow wander over minutes, a breath nearer
## and farther, and every channel followed by the one follow every flown camera has ([CameraFollow]: the Camera card's over the
## format's own), the angles several times slower than the framing. Tilt is paid for in distance, so a page keeps its size in the
## frame however steeply it is seen. A jump in the shot's clock of more than [constant CUT] is a cut.
##
## How it moves is the format's row of [Cameras] its `camera` names - each format's feel as data, set on the Camera card - and the
## Camera dial reaches it as far as that row's `dial` says. How far ahead its framing looks is the definition's (`lead`): a pen's
## plan waits for it, so no note changes it. It moves after every part has advanced, so the page's owner frames first. It answers
## where it aims (`camera_aim`); a part that frames by how far ahead the camera looks reads its [method lead].
##
## Test: tests/world/page_camera_unit.gd.

const FIELDS := {
	"camera": {"label": "Camera", "type": "ref", "to": "cameras", "default": "",
		"blurb": "The row of the Camera card's cameras ([Cameras]) it moves by: its set-up, wander, breath and how close it comes."},
	"lead": {"label": "Looks ahead (s)", "type": "number", "default": 2.0,
		"blurb": "How far ahead of what is read or written its framing looks (its springs make every move late): a page's pen is picked up once the camera has had it."},
}

## How many times slower than the framing the angles settle.
const ANGLE_SLOW := 3.0
## How fast the turn's, the roll's and the tilt's wanders go round (radians a second of their clock), and where the roll's and
## the tilt's start (the turn's starts at the session's own).
const WANDER_RATE := Vector3(0.021, 0.047, 0.031)
const WANDER_PHASE := Vector2(0.7, 2.4)
## ...and the breath nearer and farther.
const BREATH_RATE := 0.033
const BREATH_PHASE := 2.1
## A jump in the shot's clock past this (seconds) is a cut: the camera lands at once.
const CUT := 1.0


## How it moves: its row of [Cameras], read once as the row changes ([method _take_feel]).
class Feel:
	extends RefCounted
	var turn := 0.0
	var roll := 0.0
	var tilt := 0.0
	var wander := 0.0
	var wander_roll := 0.0
	var wander_tilt := 0.0
	var breathe := 0.0
	var near := 1.0
	var near_dial := 0.0
	var pace := 0.0
	var dial := 0.0
	var lead := 0.0


# the channels, as its follow has them: aim, distance, pitch, and the angles slower - turn, roll, tilt
var _follow := CameraFollow.new([1.0, 1.0, 1.0, ANGLE_SLOW, ANGLE_SLOW, ANGLE_SLOW])
var _aim := Vector3.ZERO
var _dist := 1.0
var _pitch := 70.0
var _yaw := 0.0
var _roll := 0.0
var _tilt := 0.0
var _snap := true
var _last_now := 0.0
var _seed := 0
var _feel: Feel = null
var _cameras_seen: Array = []
var _owner: Object = null         # the part that answers `page_shot`, asked of the format once


func begin_session() -> void:
	_snap = true
	_seed = format.feed.session_seed() if format != null and format.feed != null else 0


func settings_changed() -> void:
	_feel = null


## The next frame lands where it is meant to be, at once: a cut.
func snap() -> void:
	_snap = true


## After every part has advanced (the page's owner has framed its shot): the eye stepped toward what the shot says.
func after_advance(delta: float) -> void:
	if _owner == null or not is_instance_valid(_owner):
		_owner = format.answerer("page_shot") if format != null else null
		if _owner == null:
			return
	var s: PageShot = _owner.call(&"page_shot")
	if s == null or s.eye == null:
		return
	_ensure_feel()
	var f := _feel
	var sev := clampf(format.feed.camera, ShowFeed.CAMERA_MIN, ShowFeed.CAMERA_MAX)
	var sv := lerpf(1.0, sev, f.dial)
	var near := PageShot.share_of(f.near, f.near_dial, f.dial, sev)
	var w := s.wander_at
	var moves := sv * s.calm
	var aim := s.wide_aim.lerp(s.close_aim, s.k)
	var dist := lerpf(s.wide_dist, lerpf(s.wide_dist, s.close_dist, near), s.k) \
		* (1.0 + f.breathe * sin(w * BREATH_RATE + BREATH_PHASE) * moves)
	var pitch := lerpf(s.wide_pitch, s.close_pitch, s.k)
	var own := setup_of(s.page) * s.setup
	var yaw := own.x + sin(w * WANDER_RATE.x + float(_seed % 97)) * f.wander * moves + s.turn
	var roll := own.y + sin(w * WANDER_RATE.y + WANDER_PHASE.x) * f.wander_roll * moves
	var tilt := own.z + sin(w * WANDER_RATE.z + WANDER_PHASE.y) * f.wander_tilt * moves
	_follow.configure(format.camera_follow())
	var to := [aim, dist, pitch, yaw, roll, tilt]
	# (and held on its look until the show's clock starts: the first frames come before the framing is laid out)
	if _snap or absf(s.now - _last_now) > CUT or s.now <= 0.0:
		_snap = false
		_follow.snap(to)
	_last_now = s.now
	# a severe camera's springs quicker, a gentle one's slower, as far as its row's `pace` says
	var c := _follow.step(to, delta, s.eye.position, s.pace / maxf(1.0 + f.pace * (sv - 1.0), 0.05))
	_aim = c[0]
	_dist = c[1]
	_pitch = c[2]
	_yaw = c[3]
	_roll = c[4]
	_tilt = c[5]
	_place(s.eye, s.heading)


## [param eye] placed where the channels have it, seen from [param heading] degrees round besides its own turn ([method eye_at]).
func _place(eye: Camera3D, heading: float) -> void:
	eye.position = eye_at(_aim, _dist, _pitch, _tilt, heading + _yaw)
	eye.basis = Basis.looking_at(_aim - eye.position, Vector3.UP)
	eye.rotate_object_local(Vector3.FORWARD, deg_to_rad(_roll))
	if not eye.current:
		eye.make_current()


## Where the eye stands looking at [param aim] from [param dist] away, [param pitch] degrees over the page and [param tilt] more,
## turned [param yaw] degrees round it ([method PageShot.eye_at], where a fit holds a page from every eye the sway may put it).
static func eye_at(aim: Vector3, dist: float, pitch: float, tilt: float, yaw: float) -> Vector3:
	return PageShot.eye_at(aim, dist, pitch, tilt, yaw)


## Where it aims now, in the world: what a pen pointed at the lens is held over.
func camera_aim() -> Vector3:
	return _aim


## How far it stands from where it aims now (meters, before tilt is paid for).
func distance() -> float:
	return _dist


## How far ahead of the eye what it looks at is (m): what a paused show looked over turns about ([method Format.look_over]).
func look_reach() -> float:
	return _dist


## How far ahead of what is read or written it looks (seconds, its `lead`): its springs make every move late, so a framing looks
## for what comes that long from now.
func lead() -> float:
	_ensure_feel()
	return _feel.lead


## Page [param page]'s own set-up, hashed from the session and the page (degrees): its turn, roll and tilt.
func setup_of(page: int) -> Vector3:
	_ensure_feel()
	return Vector3((_hash01(page, 41) - 0.5) * 2.0 * _feel.turn, (_hash01(page, 53) - 0.5) * 2.0 * _feel.roll,
		(_hash01(page, 67) - 0.5) * 2.0 * _feel.tilt)


## How far its wander may take it off a page's set-up at Camera dial [param sev]: its turn, roll and tilt (degrees) and how much
## nearer its breath brings it (a share of its distance). What a framing leaves room for ([method PageShot.fit]).
func wander_reach(sev: float) -> Vector4:
	_ensure_feel()
	var moves := lerpf(1.0, clampf(sev, ShowFeed.CAMERA_MIN, ShowFeed.CAMERA_MAX), _feel.dial)
	return Vector4(_feel.wander, _feel.wander_roll, _feel.wander_tilt, _feel.breathe) * moves


## For a probe's line.
func debug_line() -> String:
	return "cam d %.3f p %.2f yaw %.2f roll %.2f tilt %.2f aim %.3f,%.3f,%.3f" % [_dist, _pitch, _yaw, _roll, _tilt, _aim.x,
		_aim.y, _aim.z]


## Its row read where it is not yet, or the Camera card changed the list.
func _ensure_feel() -> void:
	if _feel == null or format.feed.cameras != _cameras_seen:
		_take_feel()


## Its row of [Cameras] (its `camera`, among the format's) and its `lead`, read into [member _feel].
func _take_feel() -> void:
	_cameras_seen = format.feed.cameras.duplicate(true)
	var sort := String(setting("camera"))
	var e := Cameras.entry_of(Cameras.sanitize(_cameras_seen, true, format.key), sort)
	if e.is_empty():
		e = {"sort": sort}
	var f := Feel.new()
	f.turn = Cameras.value(e, "turn")
	f.roll = Cameras.value(e, "roll")
	f.tilt = Cameras.value(e, "tilt")
	f.wander = Cameras.value(e, "wander")
	f.wander_roll = Cameras.value(e, "wander_roll")
	f.wander_tilt = Cameras.value(e, "wander_tilt")
	f.breathe = Cameras.value(e, "breathe")
	f.near = Cameras.value(e, "near")
	f.near_dial = Cameras.value(e, "near_dial")
	f.pace = Cameras.value(e, "pace")
	f.dial = Cameras.value(e, "dial")
	f.lead = float(setting("lead"))
	_feel = f


func _hash01(page: int, salt: int) -> float:
	return float(hash([_seed, "page-camera", page, salt]) & 0xFFFFFF) / float(0xFFFFFF)

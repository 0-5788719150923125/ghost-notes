extends RefCounted
class_name PageSight

## PageSight - how a page read off something flat is looked at ([PageShot], moved by [PageCameraPart]): wide on the whole thing as
## a page comes up and while the hand works, closing in as the reading gets under way and letting go over its last words ([method
## arc]), a page with little on it barely closed in on, one that is looked at and not read held part way. THE EYES STAY PUT AND
## THE PAGE MOVES: it looks at the middle of the band the line is kept in, never at the line. A change of what is up quickens the
## camera for a few seconds ([method step]).
##
## Its numbers are a row ([constant SCHEMA]), its distances for a page `tall` high, scaled to the one it is told ([member sized]):
## each pair is for the thing upright and turned on its side. Pure. Test: tests/format/browsing_unit.gd,
## tests/format/tablet_camera_check.gd.

const SCHEMA := {"type": "record", "fields": {
	"tall": {"type": "meters", "default": 0.2, "blurb": "How tall the page its distances are for is."},
	"wide": {"type": "list", "of": {"type": "meters"}, "default": [0.64, 0.48],
		"blurb": "How far the eye stands for the whole of it, upright and turned..."},
	"near": {"type": "list", "of": {"type": "meters"}, "default": [0.39, 0.31], "blurb": "...and for the line being read."},
	"pitch_wide": {"type": "degrees", "default": 66.0, "blurb": "How steeply it looks down, wide..."},
	"pitch_near": {"type": "degrees", "default": 74.0, "blurb": "...and near."},
	"wide_aim": {"type": "number", "default": 0.02,
		"blurb": "Where the wide view looks, toward the eye from the page's middle (a share of its height)."},
	"arc_in": {"type": "fraction", "default": 0.15, "blurb": "The share of a page's words spent closing in..."},
	"arc_out": {"type": "fraction", "default": 0.15, "blurb": "...and letting go."},
	"arc_words": {"type": "number", "default": 40.0, "blurb": "How many words a page has before it is settled into fully."},
	"arrive_wide": {"type": "seconds", "default": 14.0, "blurb": "A page that has just come up keeps the wide view this long..."},
	"arrive_ease": {"type": "seconds", "default": 5.0, "blurb": "...and is closed in on over this."},
	"looked": {"type": "fraction", "default": 0.5, "blurb": "How far in it comes to a page looked at, not read..."},
	"looked_at": {"type": "fraction", "default": 0.35, "blurb": "...and where down the view it looks at one."},
	"quick": {"type": "number", "default": 0.43, "blurb": "What is up changing quickens the camera to this much of its time..."},
	"quick_secs": {"type": "seconds", "default": 3.0, "blurb": "...for about this long."},
	"settle": {"type": "seconds", "default": 3.0, "blurb": "How long where it looks takes to follow a change of layout."}}}


## What is up as [method step] is told it.
class Up extends RefCounted:
	var page := -3                 # which page (under 0: none to read)
	var what := ""                 # what is up, whole: another is a change
	var turned := 0.0              # how far the thing is turned on its side (0 to 1), and the layout it holds
	var orient := 0
	var busy := false              # the hand at work
	var looked := false            # a page looked at, not read
	var since := 0.0               # how long the page has been up
	var arc := 0.0                 # how far into its arc the reading is ([method arc])


## How much bigger the page read is than the one the distances are for.
var sized := 1.0
var k := 0.0                     # how close it is, and the line down the view it looks at (px)...
var line := 0.0
var pace := 1.0                  # ...and the camera's pace

var _row: Dictionary
var _wide := Vector2.ZERO
var _near := Vector2.ZERO
var _pitch := Vector2.ZERO
var _wide_aim := 0.0
var _tall := 1.0
var _arrive := Vector2.ZERO
var _arc := Vector3.ZERO
var _looked := Vector2.ZERO
var _quicks := Vector2.ONE
var _settle := 1.0
var _what := ""
var _quick := 0.0
var _snap := true


func _init(row: Dictionary) -> void:
	_row = Schema.filled(row, SCHEMA)
	_wide = Vector2(float(_row["wide"][0]), float(_row["wide"][1]))
	_near = Vector2(float(_row["near"][0]), float(_row["near"][1]))
	_pitch = Vector2(float(_row["pitch_wide"]), float(_row["pitch_near"]))
	_wide_aim = float(_row["wide_aim"])
	_tall = float(_row["tall"])
	_arrive = Vector2(float(_row["arrive_wide"]), float(_row["arrive_ease"]))
	_arc = Vector3(float(_row["arc_in"]), float(_row["arc_out"]), float(_row["arc_words"]))
	_looked = Vector2(float(_row["looked"]), float(_row["looked_at"]))
	_quicks = Vector2(float(_row["quick"]), float(_row["quick_secs"]))
	_settle = float(_row["settle"])


## The next frame lands where it is meant to be, at once: a cut.
func snap() -> void:
	_snap = true


## For a page [param high] tall (meters).
func fit(high: float) -> void:
	sized = high / _tall if high > 0.0 else 1.0


## How far into a page's arc a reading is [param through] its words: 0 wide, 1 close, less for a page of few [param words].
func arc(through: float, words: int) -> float:
	return PageShot.arc(through, 0.0, 1.0, _arc.x, _arc.y) * clampf(float(words) / _arc.z, 0.25, 1.0)


## A frame on, [param delta] seconds: [param up] up, the line kept within [param band] (shares of the view).
func step(up: Up, band: Vector2, delta: float) -> void:
	if up.what != _what:
		_what = up.what
		_quick = 1.0
	_quick = maxf(0.0, _quick - delta / _quicks.y)
	k = 0.0 if up.busy or up.page < 0 else up.arc
	if up.looked and not up.busy:
		k = _looked.x
	if up.page >= 0:
		k *= smoothstep(_arrive.x, _arrive.x + _arrive.y, up.since)
	# Low-passed, for the changes of layout (a turn, a page looked at) that move the band itself.
	var want := ScreenBrowsing.TOP + ScreenBrowsing.view(up.orient) * ((band.x + band.y) * 0.5 if not up.looked else _looked.y)
	if _snap or _quick > 0.98:
		line = want
		_snap = false
	line = lerpf(line, want, 1.0 - exp(-maxf(delta, 0.0) / _settle))
	pace = lerpf(1.0, _quicks.x, _quick)


## [param shot]'s looks at the page on [param face], as it stands: [param up] up, [param aim] where the line it looks at is in the
## world.
func frame(shot: PageShot, face: FaceLaid, up: Up, aim: Vector3) -> void:
	shot.k = k
	shot.wide_aim = face.xf * Vector3(0.0, -_wide_aim * face.size.y, 0.0)
	shot.close_aim = aim
	shot.wide_dist = wide_of(up.turned) * sized
	shot.close_dist = lerpf(_near.x, _near.y, up.turned) * sized
	shot.wide_pitch = _pitch.x
	shot.close_pitch = _pitch.y
	shot.page = up.page
	# (from the page's foot, whichever way the thing lies)
	shot.heading = up.turned * 90.0 + face.heading()
	shot.pace = pace


## Where the eye stands for the wide view of something upright, looking at [param aim] (the world).
func seen_from(aim: Vector3) -> Transform3D:
	var p := deg_to_rad(_pitch.x)
	var at := aim + Vector3(0.0, sin(p), cos(p)) * _wide.x * sized
	return Transform3D(Basis.IDENTITY, at).looking_at(aim, Vector3.UP)


## How far the eye stands for the wide view, [param turned] on its side, for a page `tall` high.
func wide_of(turned: float) -> float:
	return lerpf(_wide.x, _wide.y, turned)


## ...and at its closest, at Camera setting [param dial], moved by [param camera]'s row of [Cameras].
func near_of(turned: float, camera: String, dial: float) -> float:
	return lerpf(wide_of(turned), lerpf(_near.x, _near.y, turned), PageShot.close_share(camera, dial))


## What it sees of the page at its closest through a lens [param fov] degrees (the frame's short side), in the page's pixels
## above and below where it looks: `Vector2(above, below)`. The page lies oblique to the view, so its far side (the top) shows
## more; tilt does not change it, since tilt is paid for in distance.
func close_view(orient: int, camera: String, dial: float, fov: float) -> Vector2:
	var d := near_of(float(orient), camera, dial) * (1.0 - 0.012 * dial)
	var h := deg_to_rad(fov * 0.5)
	var p := deg_to_rad(_pitch.y)
	return Vector2(d * sin(h) / sin(p - h), d * sin(h) / sin(p + h)) * (ScreenBrowsing.SIZE.y / _tall)

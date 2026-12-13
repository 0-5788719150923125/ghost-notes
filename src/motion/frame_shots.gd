extends RefCounted
class_name FrameShots

## FrameShots - a run of framed pictures on a surface, each a shot of its own: a comic's panels, photographs on a wall, slides on
## a light table. Each shot draws how much of the frame's height its picture fills, how far the angle has walked since the last
## and how much higher or lower it looks ([method draw]), by its camera's row ([Cameras]: `open`, `close`, `swing`) and how much
## the camera may do; [method far] is how far off the eye then stands, and [method aim] where it looks. What the numbers do not
## come from the camera's row is the shots' own ([constant SCHEMA]).
##
## A shot's draws are its own, off the session's seed and which it is; the walk carries on from the shot before. Test:
## tests/motion/frame_shots_unit.gd, tests/format/comic_camera_check.gd (a comic's).

const SCHEMA := {"type": "record", "fields": {
	"pull": {"type": "fraction", "default": 0.12,
		"blurb": "How far a picture's aim is pulled from its middle toward its page's: one at the edge framed dead on puts what is past the page in shot."},
	"contain": {"type": "fraction", "default": 0.96,
		"blurb": "The most of the frame a picture that must be seen whole fills, on either axis."},
	"nod": {"type": "number", "min": 0.0, "max": 45.0, "default": 5.0,
		"blurb": "How much higher or lower a shot looks at most, for each of the camera's dial (degrees)."}}}

## Which shot was drawn last (-1 none), and what it drew: the share of the frame's height its picture fills, how far the angle has
## walked (degrees) and how much higher it looks.
var shot := -1
var fill := 1.0
var walk := 0.0
var nod := 0.0
var _seed := 0
var _pull := 0.12
var _contain := 0.96
var _nod_most := 5.0


func _init(row: Dictionary = {}) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	_pull = float(r["pull"])
	_contain = float(r["contain"])
	_nod_most = float(r["nod"])


## A session begun, of [param seed]: no shot drawn, the angle where it starts.
func begin(seed: int) -> void:
	_seed = seed
	shot = -1
	walk = 0.0
	nod = 0.0


## Shot [param n] by [param row] with the camera at [param sev]: its fill between the row's `open` and `close` (the middle at 0),
## the angle walked on within twice its `swing` (none at 0).
func draw(n: int, row: Dictionary, sev: float) -> void:
	shot = n
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "frame-shot", n])
	var spread := clampf(sev * 0.5, 0.0, 1.0)
	fill = lerpf(Cameras.value(row, "open"), Cameras.value(row, "close"), 0.5 + (r.randf() - 0.5) * spread)
	var swing := Cameras.value(row, "swing") * sev
	walk = clampf(walk + r.randf_range(-1.0, 1.0) * swing, -2.0 * swing, 2.0 * swing)
	nod = r.randf_range(-1.0, 1.0) * _nod_most * sev


## Where a shot of picture [param rect] looks, the middle of what it lies on at [param middle].
func aim(rect: Rect2, middle: Vector2) -> Vector2:
	return rect.get_center().lerp(middle, _pull)


## How far the eye stands from a picture [param size] seen from [param pitch] degrees over what it lies on, through a lens
## [param fov] degrees high and a frame [param aspect] wide for its height, to fill the shot's share of the frame's height - and,
## [param whole], near enough no more than `contain` of either axis.
func far(size: Vector2, pitch: float, whole: bool, fov: float, aspect: float) -> float:
	var half := tan(deg_to_rad(fov) * 0.5)
	var deep := size.y * sin(deg_to_rad(pitch))
	if not whole:
		return deep / (maxf(fill, 0.05) * 2.0 * half)
	# (measured to its near edge, which stands nearer the eye than its middle and so looks larger)
	var most := minf(fill, _contain)
	return maxf(deep / (most * 2.0 * half), size.x / (_contain * 2.0 * half * aspect)) + size.y * 0.5 * cos(deg_to_rad(pitch))

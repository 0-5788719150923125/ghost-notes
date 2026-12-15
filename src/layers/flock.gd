extends Layer.Base

## flock - many like bodies that decide together, each steering by the few nearest it, seen through a lens ([constant
## Layer.REGISTRY] names it by path).
##
## [Boids] is who steers and why; here are the lens, how a body is drawn, what the music does, and what chases them. Nothing gives
## them a shape: they draw out, fold through one another, darken where they turn broadside to the eye and thin where they turn
## edge on.
##
## Between two ways of keeping together, a `ball` and a `ribbon`, they wander as fast as the music changes; low sound draws them
## in and high sound lines them up, and either takes its time (`settles`), or they would snap from one to the other at every hit.
## They hang about a `home` that drifts on a wind of its own and rises with the bass. How bright one is comes of how it is turned,
## never of the music.
##
## Where they are `chased`, a beat sends one through them by the next of a few `passes`, `chase_gap` apart at least. They open
## round it, and the alarm goes from each to its neighbors, so it runs on as a wave after the beat is gone.
##
## They are stepped `rate` times a second off the app's thread ([FrameForge]) and drawn between their last two places, so they
## move as smoothly as the screen does. Their space is widened as far as the camera sees, and never narrowed: one turns back out
## of sight.
##
## It is made of the scene's own dice, and told in turn (`tell`) by a declaration whose other draws come between: the `rolls`,
## the `ball` and `ribbon`, the `home`, the `passes`, and last how `many`, who are made then of all that was told before. Told at
## once, it takes them in that order.
##
## Test: tests/layers/flock_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"wanders_by": {"label": "Wanders by", "type": "data", "moves": true,
		"default": {"mix": [{"signal": "movement"}, {"signal": "flux", "times": 14.0}]},
		"blurb": "What turns the ball to the ribbon and back."},
	"gathers_by": {"label": "Gathers by", "type": "data", "moves": true,
		"default": {"signal": "bass", "times": 1.5, "min": 0.0, "max": 1.0},
		"blurb": "What draws it together."},
	"aligns_by": {"label": "Aligns by", "type": "data", "moves": true,
		"default": {"mix": [{"signal": "high"}, {"signal": "treble"}], "times": 1.7, "min": 0.0, "max": 1.0},
		"blurb": "What turns it all one way."},
	"lifts_by": {"label": "Lifts by", "type": "data", "moves": true,
		"default": {"signal": "bass", "times": 1.4, "min": 0.0, "max": 1.0},
		"blurb": "What lifts it."},
	"strikes": {"label": "Strikes", "type": "data", "moves": true, "default": {"signal": "beat"},
		"blurb": "What strikes it: each time it rises past `strikes_at`."},
	"strikes_at": {"label": "Strikes at", "type": "number", "default": 0.55, "blurb": "How loud a strike is."},
	"many": {"label": "How many", "type": "whole", "min": 1, "max": 4000, "default": null,
		"blurb": "How many there are. Over about 2400 they fall behind. Unset, 1200."},
	"box": {"label": "Space", "type": "list", "default": [0.78, 0.44, 0.60],
		"blurb": "How far they go from the middle, [across, up and down, in depth], in units of the frame's shorter side."},
	"size": {"label": "Size", "type": "number", "min": 0.001, "max": 0.2, "step": 0.001, "default": 0.01,
		"blurb": "How long one is."},
	"wings": {"label": "Wings", "type": "number", "min": 0.0, "max": 0.4, "step": 0.001, "default": 0.02,
		"blurb": "How far a wing or a fin reaches from its side."},
	"flap": {"label": "Flap", "type": "number", "min": 0.0, "max": 1.6, "default": 0.8,
		"blurb": "How far a wing beats up and down, in radians; 0 holds it out."},
	"beats": {"label": "Beats", "type": "list", "default": [7.0, 12.0],
		"blurb": "How fast the wings beat, the slowest one's and the fastest's, in radians a second."},
	"speed": {"label": "Speed", "type": "list", "default": [0.13, 0.30],
		"blurb": "How fast they go, slowest and fastest, in units of the frame's shorter side a second."},
	"agility": {"label": "Agility", "type": "number", "min": 0.05, "max": 10.0, "default": 1.5,
		"blurb": "How hard one can turn."},
	"sees": {"label": "Sees", "type": "number", "min": 0.005, "max": 0.3, "step": 0.001, "default": 0.035,
		"blurb": "How near another must be to be steered by."},
	"elbow": {"label": "Elbow room", "type": "fraction", "default": 0.4,
		"blurb": "How near is too near, as a share of how far it sees."},
	"heeds": {"label": "Heeds", "type": "whole", "min": 1, "max": 40, "default": 9,
		"blurb": "How many of the nearest one steers by."},
	"looks": {"label": "Looks", "type": "whole", "min": 1, "max": 80, "default": 22,
		"blurb": "How many it looks over to find them; well over the number it heeds, or a thick knot is blind."},
	"resteers": {"label": "Looks every", "type": "whole", "min": 1, "max": 8, "default": 1,
		"blurb": "How many ticks go by before one looks round again."},
	"apart": {"label": "Apart", "type": "number", "min": 0.0, "max": 6.0, "default": 1.5,
		"blurb": "How hard they keep out of each other's way."},
	"ball": {"label": "Ball", "type": "list", "default": null,
		"blurb": "How hard they draw together and how hard they line up at one end of their wandering, as a ball. Unset, [1.3, 0.5]."},
	"ribbon": {"label": "Ribbon", "type": "list", "default": [0.35, 1.5],
		"blurb": "The same two at the other, as a ribbon."},
	"wander": {"label": "Wanders", "type": "number", "min": 0.0, "max": 4.0, "default": 0.5,
		"blurb": "How fast a change in the music moves them between the two."},
	"wander_most": {"label": "Wanders at most", "type": "number", "min": 0.0, "max": 4.0, "default": 0.9,
		"blurb": "The fastest that may be, in crossings a second."},
	"settles": {"label": "Changes", "type": "number", "min": 0.05, "max": 10.0, "default": 1.1,
		"blurb": "How quickly they take to drawing in or lining up; low, they change in long arcs."},
	"home": {"label": "Home", "type": "list", "default": null,
		"blurb": "What they hang about, from the middle of their space; up is under 0. Unset, the middle."},
	"strays": {"label": "Home strays", "type": "list", "default": [0.33, 0.26, 0.28],
		"blurb": "How far the wind carries it, as a share of their space each way."},
	"pull": {"label": "Pull", "type": "number", "min": 0.0, "max": 4.0, "default": 0.45,
		"blurb": "How hard they are drawn to it."},
	"lift": {"label": "Lift", "type": "number", "min": 0.0, "max": 2.0, "default": 0.16,
		"blurb": "How hard the bass lifts them."},
	"rolls": {"label": "Rolls", "type": "list", "default": null,
		"blurb": "The wave of rolling that runs through them: [how long it is, how many seconds it takes to cross them, how far it tips one, in degrees]. Unset, [0.38, 0.6, 28]."},
	"banks": {"label": "Banks", "type": "number", "min": 0.0, "max": 10.0, "default": 2.6,
		"blurb": "How far one tips into a turn."},
	"bank_rate": {"label": "Bank rate", "type": "number", "min": 0.1, "max": 30.0, "default": 7.0,
		"blurb": "How quickly it tips."},
	"chased": {"label": "Chased", "type": "toggle", "default": false,
		"blurb": "Whether a beat sends one through them that they open round."},
	"chase_gap": {"label": "Chase gap", "type": "seconds", "default": 9.0,
		"blurb": "The fewest seconds between one chase and the next."},
	"chase_speed": {"label": "Chase speed", "type": "number", "min": 0.05, "max": 4.0, "default": 0.6,
		"blurb": "How fast it goes, in units of the frame's shorter side a second."},
	"chase_reach": {"label": "Chase reach", "type": "number", "min": 0.01, "max": 1.0, "default": 0.11,
		"blurb": "How near it comes before one flees."},
	"chase_push": {"label": "Chase push", "type": "number", "min": 0.0, "max": 30.0, "default": 7.0,
		"blurb": "How hard it flees."},
	"passes": {"label": "Passes", "type": "list", "default": [],
		"blurb": "The ways it may come, five drawn among them: rows of `from` and `way`, each [across, down, in depth] a number or a range (`from` in shares of their space), `fast` the range its speed is multiplied by, and `either` the axis it may take from either side, x or z."},
	"alarm_secs": {"label": "Alarm", "type": "number", "min": 0.05, "max": 20.0, "default": 1.1, "suffix": " s",
		"blurb": "How long one stays alarmed."},
	"alarm_passes": {"label": "Alarm passes", "type": "fraction", "default": 0.87,
		"blurb": "How much of its neighbor's alarm one takes on; the nearer to 1 the further the wave runs."},
	"alarm_speed": {"label": "Alarm speed", "type": "number", "min": 0.0, "max": 3.0, "default": 0.4,
		"blurb": "How much faster an alarmed one goes."},
	"lens": {"label": "Lens", "type": "degrees", "default": 46.0,
		"blurb": "How wide the lens is; a narrow one flattens them."},
	"away": {"label": "Away", "type": "number", "min": 0.2, "max": 10.0, "default": 1.9,
		"blurb": "How far off the eye is."},
	"above": {"label": "Eye height", "type": "number", "min": -2.0, "max": 2.0, "default": 0.1,
		"blurb": "How far under the middle of them the eye is, looking up; under 0, over it."},
	"ink": {"label": "Color", "type": "list", "default": [0.58, 0.2],
		"blurb": "What color they are, [hue, saturation] from 0 to 1."},
	"shades": {"label": "Shades", "type": "list", "default": [0.09, 0.34],
		"blurb": "How bright one is broadside to the eye, and how bright edge on."},
	"alarm_ink": {"label": "Alarm color", "type": "list", "default": [0.1, 0.2, 0.95],
		"blurb": "What an alarmed one turns, [hue, saturation, brightness] from 0 to 1."},
	"solid": {"label": "Solid", "type": "list", "default": [0.30, 0.90],
		"blurb": "How solid one is edge on, and how solid broadside."},
	"haze": {"label": "Haze", "type": "fraction", "default": 0.65,
		"blurb": "How far the farthest of them pale into the air."},
	"rate": {"label": "Rate", "type": "number", "min": 5.0, "max": 60.0, "default": 26.0, "suffix": " /s",
		"blurb": "How many times a second they steer."},
}

## How far past what the camera sees the walls of their space are, so one turns back out of sight.
const WALL_OUT := 1.18
## The widest a camera sees, in units of the frame's shorter side: the space may grow to that, and its grid is laid for it.
const SEEN_MOST := Vector2(1.75, 0.80)
## The most ticks one build runs.
const MOST_TICKS := 5
## How many passes are drawn beforehand.
const PASSES := 5
## How much larger the one that chases is.
const CHASER := 2.4


## One way the chaser comes.
class Pass:
	extends RefCounted
	var from := Vector3.ZERO
	var way := Vector3.FORWARD
	var fast := 1.0


## What a build reads of its frame.
class Now:
	extends RefCounted
	var space := Vector3.ONE
	var together := 1.0
	var aligned := 1.0
	var home := Vector3.ZERO
	var lift := 0.0
	var chased := false
	var chaser := Vector3.ZERO
	var chaser_goes := Vector3.ZERO
	var eye := Vector3(0.0, 0.0, 2.0)
	var look := Vector3.ZERO
	var between := 0.0                      # how far it is from their last place but one to their last
	var unit := 720.0


## All of them, stepped and drawn by whichever thread builds: three triangles each, farthest first, at places in the arrays that
## never change, so one index serves every frame.
class Flight:
	extends RefCounted
	var boids := Boids.new()
	var dt := 0.04
	var lens := Lens3D.new()
	var fov := 46.0
	var size := 0.01
	var wings := 0.02
	var flap := 0.8
	var ink := Vector2(0.58, 0.2)
	var dark := 0.09
	var pale := 0.34
	var alarm_ink := Vector3(0.1, 0.2, 0.95)
	var solid := Vector2(0.3, 0.9)
	var haze := 0.65
	var haze_from := 1.0
	var haze_to := 3.0

	var _lock := Mutex.new()
	var _owed := 0
	var _idx := PackedInt32Array()
	var _x := PackedFloat32Array()          # where each is seen, where its head is, and how far off
	var _y := PackedFloat32Array()
	var _hx := PackedFloat32Array()
	var _hy := PackedFloat32Array()
	var _far := PackedFloat32Array()
	var _order := PackedInt64Array()


	func owe(ticks: int) -> void:
		_lock.lock()
		_owed = mini(_owed + ticks, MOST_TICKS)
		_lock.unlock()


	## Room for them all, and for the one that chases.
	func ready() -> void:
		var n := boids.n
		_idx = PackedInt32Array(range((n + 1) * 9))
		_x.resize(n)
		_y.resize(n)
		_hx.resize(n)
		_hy.resize(n)
		_far.resize(n)
		_order.resize(n)


	func run(s: Dictionary) -> Array:
		var now: Now = s["now"]
		_lock.lock()
		var ticks := _owed
		_owed = 0
		_lock.unlock()
		step(now, ticks)
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		pts.resize(_idx.size())
		cols.resize(_idx.size())
		cols.fill(Color(0.0, 0.0, 0.0, 0.0))
		lens.eye = now.eye
		lens.look = now.look
		lens.fov = fov
		lens.prepare()
		_see(now.between)
		_draw_all(now, pts, cols)
		if now.chased:
			_draw_chaser(now, pts, cols)
		return [{"pts": pts, "cols": cols, "idx": _idx}]


	func step(now: Now, ticks: int) -> void:
		boids.ext = now.space
		boids.w_coh = now.together
		boids.w_ali = now.aligned
		boids.roost = now.home
		boids.thermal = now.lift
		boids.hawk_on = now.chased
		for k in ticks:
			# It flies on between the ticks of one build, or two at once would set it back.
			boids.hawk = now.chaser + now.chaser_goes * dt * float(k)
			boids.step(dt)


	## Where each is seen and where its head is, and the order to paint them in: how far off each is in the high bits and which it
	## is in the low, so one sort of whole numbers does.
	func _see(between: float) -> void:
		var px := boids.px
		var py := boids.py
		var pz := boids.pz
		var qx := boids.qx
		var qy := boids.qy
		var qz := boids.qz
		var vx := boids.vx
		var vy := boids.vy
		var vz := boids.vz
		for i in boids.n:
			var x := lerpf(qx[i], px[i], between)
			var y := lerpf(qy[i], py[i], between)
			var z := lerpf(qz[i], pz[i], between)
			var by := size / maxf(1e-9, sqrt(vx[i] * vx[i] + vy[i] * vy[i] + vz[i] * vz[i]))
			var at := lens.project(Vector3(x, y, z))
			var head := lens.project(Vector3(x + vx[i] * by, y + vy[i] * by, z + vz[i] * by))
			_x[i] = at.x
			_y[i] = at.y
			_far[i] = at.z
			_hx[i] = head.x
			_hy[i] = head.y
			_order[i] = (-int(clampf(at.z, -100.0, 100.0) * 16384.0) << 22) | i
		_order.sort()


	func _draw_all(now: Now, pts: PackedVector2Array, cols: PackedColorArray) -> void:
		var ahead := (now.look - now.eye).normalized()
		var focal := now.unit / tan(deg_to_rad(fov) * 0.5)
		var u := now.unit
		var vx := boids.vx
		var vy := boids.vy
		var vz := boids.vz
		var rolled := boids.bank
		var beat := boids.flap
		var alarmed := boids.alarm
		var deep := maxf(0.001, haze_to - haze_from)
		var o := -9
		for key in _order:
			var i := int(key & 0x3FFFFF)
			o += 9
			var far := _far[i]
			if far <= lens.near or absf(_x[i]) > 1.8 or absf(_y[i]) > 1.8:
				continue                    # out of sight: nothing, at no place
			var at := Vector2(_x[i] * u, _y[i] * u)
			var fore := Vector2(_hx[i] * u, _hy[i] * u) - at
			var long := fore.length()
			fore = fore / long if long > 1e-6 else Vector2.RIGHT
			long = maxf(long, 1.4)
			var side := Vector2(-fore.y, fore.x)
			# How far it heads along the eye's own way, which is how much of a wing's sweep fore and aft is seen.
			var along := absf((vx[i] * ahead.x + vy[i] * ahead.y + vz[i] * ahead.z)
				/ maxf(1e-9, sqrt(vx[i] * vx[i] + vy[i] * vy[i] + vz[i] * vz[i])))
			var roll := rolled[i]
			var up := flap * sin(beat[i])
			var reach := wings * focal / far
			var left := at + side * (reach * cos(roll + up)) + fore * (reach * along * sin(roll + up))
			var right := at - side * (reach * cos(roll - up)) - fore * (reach * along * sin(roll - up))

			# How much of a wing the eye sees: many broadside are a dark sheet, many edge on a pale haze.
			var seen := sqrt(cos(roll) * cos(roll) + along * along * sin(roll) * sin(roll))
			var hazed := clampf((far - haze_from) / deep, 0.0, 1.0)
			var hue := ink.x
			var sat := ink.y
			var val := lerpf(lerpf(pale, dark, seen), 1.0, hazed * haze)
			var a := lerpf(solid.x, solid.y, seen) * (1.0 - 0.72 * hazed)
			var al := alarmed[i]
			if al > 0.01:
				var off := alarm_ink.x - hue
				hue += (off - round(off)) * al
				sat = lerpf(sat, alarm_ink.y, al)
				val = lerpf(val, alarm_ink.z, al)
				a += 0.30 * al
			var col := Color.from_hsv(fposmod(hue, 1.0), clampf(sat, 0.0, 1.0), clampf(val, 0.0, 1.0), clampf(a, 0.0, 1.0))

			var tail := at - fore * (long * 0.38)
			var wide := side * maxf(long * 0.16, 0.6)
			var root := fore * (long * 0.16)
			pts[o] = at + fore * (long * 0.62)
			pts[o + 1] = tail + wide
			pts[o + 2] = tail - wide
			pts[o + 3] = at + root
			pts[o + 4] = at - root
			pts[o + 5] = left
			pts[o + 6] = at + root
			pts[o + 7] = at - root
			pts[o + 8] = right
			for k in 9:
				cols[o + k] = col


	## The one that chases, over them all: made as they are, larger, its wings held and swept back.
	func _draw_chaser(now: Now, pts: PackedVector2Array, cols: PackedColorArray) -> void:
		var c := lens.project(now.chaser)
		if c.z <= lens.near or absf(c.x) >= 1.8 or absf(c.y) >= 1.8:
			return
		var h := lens.project(now.chaser + now.chaser_goes.normalized() * size * 3.0)
		var at := Vector2(c.x, c.y) * now.unit
		var fore := Vector2(h.x, h.y) * now.unit - at
		var long := fore.length()
		fore = fore / long if long > 1e-6 else Vector2.RIGHT
		long = maxf(long, 3.0)
		var side := Vector2(-fore.y, fore.x)
		var reach := side * (wings * CHASER * now.unit / tan(deg_to_rad(fov) * 0.5) / c.z)
		var tail := at - fore * (long * 0.42)
		var wide := side * (long * 0.20)
		var root := fore * (long * 0.20)
		var swept := at - fore * (long * 0.32)
		var o := boids.n * 9
		pts[o] = at + fore * (long * 0.68)
		pts[o + 1] = tail + wide
		pts[o + 2] = tail - wide
		pts[o + 3] = at + root
		pts[o + 4] = at - root
		pts[o + 5] = swept + reach
		pts[o + 6] = at + root
		pts[o + 7] = at - root
		pts[o + 8] = swept - reach
		var col := Color.from_hsv(fposmod(ink.x, 1.0), clampf(ink.y * 1.3, 0.0, 1.0), clampf(dark * 0.55, 0.0, 1.0), 0.96)
		for k in 9:
			cols[o + k] = col


var _dice: RandomNumberGenerator            # the scene's own, which what it is told is drawn from
var _clock := SimClock.new(26.0, 2)
var _forge := FrameForge.new()
var _flight := Flight.new()
var _rolled := false
var _walking := false
var _built := false

var _space := Vector3(0.78, 0.44, 0.60)     # what it is told, read for a frame
var _space_most := Vector3.ONE
var _ball := Vector2(1.3, 0.5)
var _ribbon := Vector2(0.35, 1.5)
var _wander := 0.5
var _wander_most := 0.9
var _settles := 1.1
var _home := Vector3.ZERO
var _strays := Vector3(0.26, 0.11, 0.17)     # in units, of the space as told and never as the camera widens it
var _lift := 0.16
var _chased := false
var _chase_gap := 9.0
var _chase_speed := 0.6
var _away := 1.9
var _above := 0.1
var _wind: Flow2D
var _passes: Array[Pass] = []

var _walked := 0.0                          # how far it is from the ball to the ribbon, and which way they go
var _walks := 1.0
var _together := 0.9
var _aligned := 1.0
var _since := 0.0                           # the last chase
var _left := 0.0                            # of this one
var _next := 0
var _chaser := Vector3.ZERO
var _chaser_goes := Vector3.ZERO
var _since_tick := 0.0


## What it hears ([method Layer.Base.listen]).
var _wanders_by: Layer.Heard
var _gathers_by: Layer.Heard
var _aligns_by: Layer.Heard
var _strikes: Layer.Heard
var _lifts_by: Layer.Heard
var _strikes_at := 0.55


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	# Its own stream is seeded off the scene's without moving it: what it is told is the next draw.
	var state := seed_rng.state
	super(seed_rng, c)
	seed_rng.state = state
	_dice = seed_rng
	_settle(c)


## More settings, after its making: what each asks to be drawn is drawn now.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle(more)


func _settle(more: Dictionary) -> void:
	_wanders_by = listen("wanders_by")
	_gathers_by = listen("gathers_by")
	_aligns_by = listen("aligns_by")
	_strikes = listen("strikes")
	_lifts_by = listen("lifts_by")
	_strikes_at = num("strikes_at", 0.55)
	_read()
	if more.get("rolls") != null:
		_roll(_dice)
	if more.get("ball") != null:
		_set_off(_dice)
	if more.get("home") != null:
		_blow(_dice)
	if more.has("passes"):
		_plan(_dice)
	if more.get("many") != null:
		_build(_dice)


func _read() -> void:
	_space = _three(cfg.get("box", [0.78, 0.44, 0.60]))
	_away = num("away", 1.9)
	_above = num("above", 0.1)
	_ball = _pair(_or(cfg.get("ball", null), [1.3, 0.5]))
	_ribbon = _pair(cfg.get("ribbon", [0.35, 1.5]))
	_wander = num("wander", 0.5)
	_wander_most = num("wander_most", 0.9)
	_settles = num("settles", 1.1)
	_home = _three(_or(cfg.get("home", null), [0.0, 0.0, 0.0]))
	_strays = _three(cfg.get("strays", [0.33, 0.26, 0.28])) * _space
	_lift = num("lift", 0.16)
	_chased = flag("chased", false)
	_chase_gap = num("chase_gap", 9.0)
	_chase_speed = num("chase_speed", 0.6)
	var rate := num("rate", 26.0)
	if not is_equal_approx(rate, _clock.rate):
		_clock = SimClock.new(rate, 2)
	_read_look()
	var b := _flight.boids
	b.radius = num("sees", 0.035)
	b.sep_radius = b.radius * num("elbow", 0.4)
	b.k_cap = int(num("heeds", 9))
	b.scan_cap = int(num("looks", 22))
	b.query_stride = int(num("resteers", 1))
	b.w_sep = num("apart", 1.5)
	b.w_roost = num("pull", 0.45)
	var speed := _pair(cfg.get("speed", [0.13, 0.30]))
	b.speed_min = speed.x
	b.speed_max = speed.y
	b.accel_max = num("agility", 1.5)
	var beats := _pair(cfg.get("beats", [7.0, 12.0]))
	b.flap_lo = beats.x
	b.flap_hi = beats.y
	b.bank_gain = num("banks", 2.6)
	b.bank_rate = num("bank_rate", 7.0)
	b.alarm_tau = num("alarm_secs", 1.1)
	b.alarm_transfer = num("alarm_passes", 0.87)
	b.alarm_speed = num("alarm_speed", 0.4)
	b.hawk_radius = num("chase_reach", 0.11)
	b.hawk_push = num("chase_push", 7.0)


func _read_look() -> void:
	_flight.dt = _clock.dt
	_flight.fov = clampf(num("lens", 46.0), 10.0, 170.0)
	_flight.size = num("size", 0.01)
	_flight.wings = num("wings", 0.02)
	_flight.flap = num("flap", 0.8)
	_flight.ink = _pair(cfg.get("ink", [0.58, 0.2]))
	var shades := _pair(cfg.get("shades", [0.09, 0.34]))
	_flight.dark = shades.x
	_flight.pale = shades.y
	_flight.alarm_ink = _three(cfg.get("alarm_ink", [0.1, 0.2, 0.95]))
	_flight.solid = _pair(cfg.get("solid", [0.30, 0.90]))
	_flight.haze = num("haze", 0.65)
	_flight.haze_from = _away - _space.z * 0.9
	_flight.haze_to = _away + _space.z * 1.5


## [param v], or [param unset] where nothing was told.
static func _or(v: Variant, unset: Variant) -> Variant:
	return unset if v == null else v


static func _pair(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


static func _three(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


# ---------------------------------------------------------------------------
# What is drawn from the dice
# ---------------------------------------------------------------------------

## The wave of rolling, told by how long it takes to cross them: how fast it runs follows from how wide they are.
func _roll(dice: RandomNumberGenerator) -> void:
	_rolled = true
	var rolls := _three(_or(cfg.get("rolls", null), [0.38, 0.6, 28.0]))
	var b := _flight.boids
	b.wave_k = TAU / maxf(0.01, rolls.x)
	b.wave_w = b.wave_k * (2.0 * _space.x / maxf(0.05, rolls.y))
	b.wave_amp = deg_to_rad(rolls.z)
	b.wave_phase = dice.randf() * TAU
	var way := dice.randf() * TAU
	b.wave_dir = Vector3(cos(way), dice.randf_range(-0.35, 0.35), sin(way)).normalized()


## Where between the ball and the ribbon they begin, and which way they go from there.
func _set_off(dice: RandomNumberGenerator) -> void:
	_walking = true
	_walked = dice.randf()
	_walks = 1.0 if dice.randf() < 0.5 else -1.0
	_together = lerpf(_ball.x, _ribbon.x, _walked)
	_aligned = lerpf(_ball.y, _ribbon.y, _walked)


func _blow(dice: RandomNumberGenerator) -> void:
	var seed_value := dice.randi()
	var across := dice.randf_range(1.2, 2.6)
	_wind = Flow2D.new(seed_value, across, dice.randf_range(0.02, 0.07))


## The passes, drawn beforehand so a beat moves no dice.
func _plan(dice: RandomNumberGenerator) -> void:
	_passes.clear()
	var rows: Array = cfg.get("passes", [])
	if rows.is_empty():
		return
	for i in PASSES:
		var row: Dictionary = rows[dice.randi() % rows.size()]
		var side := 1.0 if dice.randf() < 0.5 else -1.0
		var either := String(row.get("either", ""))
		var p := Pass.new()
		p.from = _drawn(row["from"], either, side, dice) * _space
		p.way = _drawn(row["way"], either, side, dice).normalized()
		var fast := _pair(row["fast"])
		p.fast = dice.randf_range(fast.x, fast.y)
		_passes.append(p)


## Three numbers, each as told or drawn in its range, the one along [param either] taken from side [param side].
static func _drawn(v: Array, either: String, side: float, dice: RandomNumberGenerator) -> Vector3:
	var out := Vector3.ZERO
	for k in 3:
		var x: Variant = v[k]
		out[k] = dice.randf_range(float(x[0]), float(x[1])) if x is Array else float(x)
		if either == "xyz"[k]:
			out[k] *= side
	return out


## All of them, in a space laid as wide as it may yet grow.
func _build(dice: RandomNumberGenerator) -> void:
	_built = true
	var by := _wall()
	_space_most = Vector3(maxf(_space.x, SEEN_MOST.x * by), maxf(_space.y, SEEN_MOST.y * by), _space.z)
	_flight.boids.ext = _space
	_flight.boids.ext_max = _space_most
	_flight.boids.build(int(_or(cfg.get("many", null), 1200)), dice)
	_flight.ready()


## How far out a wall must be for each unit the camera sees, so that the nearest of them turn back out of sight.
func _wall() -> float:
	return WALL_OUT * maxf(0.25, _away - _space.z) * tan(deg_to_rad(_flight.fov) * 0.5)


# ---------------------------------------------------------------------------
# Playing
# ---------------------------------------------------------------------------

func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	if not _rolled:
		_roll(rng)
	if not _walking:
		_set_off(rng)
	if _wind == null:
		_blow(rng)
	if not _built:
		_build(rng)
	_walk(f, dt)
	_wind.advance(dt)
	_chase(f, dt)
	var ticks := _clock.ticks(dt)
	_since_tick = 0.0 if ticks > 0 else _since_tick + dt
	_flight.owe(ticks)
	if scene != null:
		_forge.kick(_flight.run, {"now": _now(f)}, scene, _flight)


## Between the ball and the ribbon as fast as the music changes, and back at either end: turned and never drawn again, for what
## is heard must not move the dice.
func _walk(f: AudioFeatures, dt: float) -> void:
	hear(f, dt)
	_walked += clampf(_wander * _wanders_by.now(), 0.0, _wander_most) * _walks * dt
	if _walked >= 1.0:
		_walks = -1.0
	elif _walked <= 0.0:
		_walks = 1.0
	_walked = clampf(_walked, 0.0, 1.0)
	_together = move_toward(_together, lerpf(_ball.x, _ribbon.x, _walked) * (0.45 + 1.25 * _gathers_by.now()),
		_settles * dt)
	_aligned = move_toward(_aligned, lerpf(_ball.y, _ribbon.y, _walked)
		* (0.40 + 1.30 * _aligns_by.now()), _settles * dt)


func _chase(f: AudioFeatures, dt: float) -> void:
	_since += dt
	var startled := _strikes.rises(_strikes_at)
	if _left > 0.0:
		_left -= dt
		_chaser += _chaser_goes * dt
	elif _chased and startled and _since >= _chase_gap and not _passes.is_empty():
		var p := _passes[_next % _passes.size()]
		_next += 1
		_since = 0.0
		_chaser = p.from
		_chaser_goes = p.way * (_chase_speed * p.fast)
		# As far again past the middle as it came, and a little over.
		_left = p.from.length() * 2.2 / maxf(0.05, _chaser_goes.length())


func _now(f: AudioFeatures) -> Now:
	var now := Now.new()
	# Out to what the camera sees now and never in again, or a wall would pass over some of them.
	var by := _wall()
	var sees := scene.view_half()
	_space.x = minf(maxf(_space.x, sees.x * by), _space_most.x)
	_space.y = minf(maxf(_space.y, sees.y * by), _space_most.y)
	now.space = _space
	now.together = _together
	now.aligned = _aligned
	var a := _wind.at(Vector2(_home.x + 0.3, _home.y))
	var b := _wind.at(Vector2(_home.z - 0.25, _home.y - 0.1))
	now.home = _home + Vector3(a.x, a.y, b.x) * _strays
	now.lift = -_lift * (0.25 + 1.4 * _lifts_by.now())     # up is under 0
	now.chased = _left > 0.0
	now.chaser = _chaser
	now.chaser_goes = _chaser_goes
	now.eye = Vector3(0.10 * scene.mod.value("panx"), _above + 0.05 * scene.mod.value("pany"), _away)
	now.look = Vector3(0.04 * scene.mod.value("look"), 0.02 * scene.mod.value("tiltc"), 0.0)
	now.between = clampf(_since_tick / _clock.dt, 0.0, 1.0)
	now.unit = scene.unit()
	return now


func draw(ci: CanvasItem, _u: float) -> void:
	_forge.submit(ci)

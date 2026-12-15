extends Layer.Base

## shaken - grains thrown about where a standing wave heaves and lying where it is still ([constant Layer.REGISTRY] names it by
## path).
##
## A [PlateField] holds the wave: where it heaves, and which way it is quieter. Every grain creeps that way and is knocked about
## as hard as the place it is in moves, so what was strewn evenly gathers into the wave's still lines and never quite rests there:
## a grain that only crept would end in stillness, one that was only knocked about would never arrive.
##
## The music is heard as what shakes it. The strongest of its twelve notes choose the wave (`modes`: a table drawn once, so a
## chord means one figure as long as the scene lasts), smoothed over `chroma_secs`, and a figure holds for at least `hold`.
## Loudness and a beat drive it harder: the figure tightens and then scatters. Nothing is ever larger for being louder.
##
## The grains are lit by a low lamp to the side, each shaded by the side of the heap it lies on, and may throw a speck of shadow.
## What they lie on is nothing unless told: a `face` with its sheen, scratches, rim and own shadow.
##
## The wave, the walk and the triangles are one job off the app's thread ([FrameForge]): a tick moves a third of the grains by
## three ticks' worth, and a new wave is worked out a few rows a frame while the last one still stands.
##
## It is made of the scene's own dice, and a declaration whose other draws come between its parts tells them in turn (`tell`): the
## `scratches`, the `grains` strewn over the shape told before them, and the `modes`. What is never told is drawn from the layer's
## own stream. A declaration sets `tonal` as the show plays (`live`): the music's key, its hue and how tonal.
##
## Test: tests/layers/shaken_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"taps_by": {"label": "Tapped by", "type": "data", "moves": true, "default": {"signal": "beat", "min": 0.0, "max": 1.0},
		"blurb": "What taps it: up at once and slow to fall."},
	"drives_by": {"label": "Driven by", "type": "data", "moves": true, "default": {"signal": "energy", "times": 1.3, "plus": 0.3},
		"blurb": "What shakes it, beside its taps."},
	"scatters_by": {"label": "Scattered by", "type": "data", "moves": true,
		"default": {"signal": "flux", "times": 10.0, "plus": 0.55},
		"blurb": "How fast the grains find their lines."},
	"shape": {"label": "Shape", "type": "text", "default": "square",
		"blurb": "The shape that is shaken, each with its own family of figures: square, circle or hex."},
	"held": {"label": "Rim held", "type": "toggle", "default": false,
		"blurb": "Whether the rim is held still, so a still line runs round it, or free, so it heaves the most."},
	"grid": {"label": "Grid", "type": "whole", "min": 24, "max": 160, "default": 72,
		"blurb": "How many places across the wave is worked out at; more draws finer figures, and a new one takes longer."},
	"turned": {"label": "Turned", "type": "degrees", "default": 0.0,
		"blurb": "Which way the figures of a circle or a hexagon are turned."},
	"size": {"label": "Size", "type": "number", "min": 0.1, "max": 3.0, "default": 0.8,
		"blurb": "How wide the shape is, in units of the frame's shorter side."},
	"grains": {"label": "Grains", "type": "whole", "min": 1, "max": 20000, "default": null,
		"blurb": "How many grains are strewn over it. Unset, 7000."},
	"grain": {"label": "Grain size", "type": "number", "min": 0.0002, "max": 0.05, "step": 0.0001, "default": 0.0025,
		"blurb": "How large a grain is where there are 7000, in units of the frame's shorter side; more are smaller, so they cover as much."},
	"drive": {"label": "Drive", "type": "number", "min": 0.0, "max": 4.0, "default": 1.0,
		"blurb": "How hard it is shaken for how loud the music is."},
	"settle": {"label": "Settles under", "type": "fraction", "default": 0.06,
		"blurb": "How little a place must move for a grain to lie still there: how broad the lines are."},
	"ramp": {"label": "Loosens over", "type": "number", "min": 0.01, "max": 4.0, "default": 0.45,
		"blurb": "How much more it must move before a grain goes as fast as it can."},
	"creep": {"label": "Creep", "type": "number", "min": 0.0, "max": 4.0, "default": 0.24,
		"blurb": "How fast a loose grain goes toward the quiet, in half widths of the shape a second."},
	"twitch": {"label": "Twitch", "type": "number", "min": 0.0, "max": 4.0, "default": 0.14,
		"blurb": "How fast a loose grain is thrown aside."},
	"tremor": {"label": "Tremor", "type": "number", "min": 0.0, "max": 4.0, "default": 0.18,
		"blurb": "How fast every grain is knocked about, loose or not."},
	"still_creep": {"label": "Creep at rest", "type": "fraction", "default": 0.16,
		"blurb": "How much of its creep a grain keeps where it lies."},
	"still_tremor": {"label": "Tremor at rest", "type": "fraction", "default": 0.28,
		"blurb": "How much of the tremor there is where nothing heaves."},
	"weight": {"label": "Weight", "type": "number", "min": 0.1, "max": 6.0, "default": 1.0,
		"blurb": "Under 1 the grains are loose and all of them twitch; over 1 they are heavy and only the wildest places move them."},
	"second": {"label": "Second wave", "type": "number", "min": 0.0, "max": 0.6, "default": 0.2,
		"blurb": "How much of a second wave is laid over the first."},
	"modes": {"label": "Waves", "type": "list", "default": null,
		"blurb": "How many times it bends each way, fewest and most, along it and across; round a circle, the spokes (from 0) and the rings (1 to 4). Unset, 1 to 6 each way."},
	"chroma_secs": {"label": "Follows over", "type": "number", "min": 0.05, "max": 30.0, "default": 1.0, "suffix": " s",
		"blurb": "How long the music's notes take to be heard, and one figure to turn into the next."},
	"hold": {"label": "Figure hold", "type": "seconds", "default": 8.0,
		"blurb": "The fewest seconds one figure holds."},
	"ink": {"label": "Grain color", "type": "list", "default": [0.1, 0.12],
		"blurb": "The grains' color, [hue, saturation] from 0 to 1."},
	"shades": {"label": "Shades", "type": "list", "default": [0.3, 0.95],
		"blurb": "How bright a grain is on the dark side of a heap and on the lit side."},
	"blur": {"label": "Blur", "type": "fraction", "default": 0.5,
		"blurb": "How far a grain thins out while it is thrown about."},
	"tint": {"label": "Tint", "type": "fraction", "default": 0.35,
		"blurb": "How far the grains' hue is taken toward the music's key, as far again as the moment is tonal."},
	"lamp": {"label": "Lamp", "type": "list", "default": [0.0, 0.3],
		"blurb": "Where the light is: [which way, in degrees, how high, from 0]. A low one rakes the heaps and throws long shadows."},
	"shadows": {"label": "Shadows", "type": "toggle", "default": false,
		"blurb": "Whether every grain throws a speck of shadow."},
	"face": {"label": "Face", "type": "list", "default": [],
		"blurb": "The color of what they lie on, [hue, saturation, brightness] from 0 to 1; empty, they lie on nothing."},
	"sheen": {"label": "Sheen", "type": "fraction", "default": 0.0,
		"blurb": "How much brighter the face is toward the lamp, and darker away from it."},
	"drop": {"label": "Drop", "type": "fraction", "default": 0.0,
		"blurb": "How far off the face's own shadow falls, in units of the frame's shorter side; 0 for none."},
	"rim": {"label": "Rim", "type": "fraction", "default": 0.0,
		"blurb": "How clearly a thin line round the shape shows."},
	"scratches": {"label": "Scratches", "type": "count", "default": 0,
		"blurb": "How many fine straight lines cross the face, all one way."},
	"scratch_angle": {"label": "Scratch angle", "type": "degrees", "default": 0.0,
		"blurb": "Which way they run."},
	"dark_marks": {"label": "Dark marks", "type": "toggle", "default": false,
		"blurb": "Whether the rim and the scratches are dark, as on a pale face, or catch the light."},
}

## The shapes a [PlateField] has.
const SHAPES := ["square", "circle", "hex"]
## How many grains `grain` is the size for.
const NOMINAL := 7000.0
## The most ticks one build runs: the pre-warm's, whole.
const MOST_TICKS := 48
## How faint a scratch is, faintest and clearest.
const SCRATCHED := Vector2(0.015, 0.075)
## How many times a grain is thrown before it is brought in toward the middle.
const TRIES := 12
const CORNER := 0.8660254


## What a build reads of its frame.
class Now:
	extends RefCounted
	var half := 0.0                         # half the shape, in pixels
	var grain := 1.0                        # a grain of the middle size, in pixels
	var drive := 0.4
	var chroma := PackedFloat32Array()
	var tint := Color.WHITE
	var light := 0.95                       # the brighter shade
	var shade := Color(0, 0, 0, 0.4)        # a speck of shadow
	var cast := Vector2.ZERO                # ...and where it falls, in pixels


## The wave, the grains and the triangles they are drawn as: one job, owned by whichever thread builds. What the app's thread
## hands it between builds goes through [method owe].
class Walk:
	extends RefCounted
	var field: PlateField
	var rows := 10                          # how much of a new wave is worked out a frame
	var second := 0.2
	var hold := 8.0
	var dt := 1.0 / 60.0

	var px := PackedFloat32Array()          # each grain's place, -1..1
	var py := PackedFloat32Array()
	var size := PackedFloat32Array()        # its own size and how easily it settles, about 1
	var sense := PackedFloat32Array()
	var lit := PackedFloat32Array()         # how lit it is, and how much its place moves, as last stepped
	var moves := PackedFloat32Array()
	var chunk := 900

	var settle := 0.06
	var ramp := 0.45
	var creep := 0.24
	var twitch := 0.14
	var tremor := 0.18
	var still_creep := 0.16
	var still_tremor := 0.28
	var weight := 1.0
	var lamp := Vector2(1.0, 0.0)
	var rake := 0.9
	var dark := 0.3                         # the darker shade
	var blur := 0.5
	var shadows := false

	var place := PackedInt32Array()         # a note's row of the two tables of waves
	var along := PackedInt32Array()
	var across := PackedInt32Array()
	var fewest := 1                         # what `across` is drawn between, for the nudge of a pair that cancels
	var most := 6
	var mode := Vector4i(1, 2, 1, 2)

	var _dwell := 0.0
	var _cursor := 0
	var _tick := 0
	var _lock := Mutex.new()
	var _ticks_owed := 0
	var _frames_owed := 0
	var _secs_owed := 0.0
	var _fade_owed := 0.0


	## A frame has passed on the app's thread: [param ticks] of the walk, [param secs] and [param fade] of a turning figure.
	func owe(ticks: int, secs: float, fade: float) -> void:
		_lock.lock()
		_ticks_owed = mini(_ticks_owed + ticks, MOST_TICKS)
		_frames_owed = mini(_frames_owed + 1, MOST_TICKS)
		_secs_owed += secs
		_fade_owed += fade
		_lock.unlock()


	func run(s: Dictionary) -> Array:
		var now: Now = s["now"]
		_lock.lock()
		var ticks := _ticks_owed
		var frames := _frames_owed
		var secs := _secs_owed
		var fade := _fade_owed
		_ticks_owed = 0
		_frames_owed = 0
		_secs_owed = 0.0
		_fade_owed = 0.0
		_lock.unlock()
		for i in frames:
			_turn(now.chroma, secs / float(frames), fade / float(frames))
		for i in ticks:
			_tick += 1
			_step(now.drive)
		return _built(now)


	## The wave's own progress: worked out, then turned into, then held until the music asks for another.
	func _turn(chroma: PackedFloat32Array, secs: float, fade: float) -> void:
		_dwell += secs
		if field.baking():
			field.advance(rows)
		elif field.blend < 1.0:
			field.blend = minf(1.0, field.blend + fade)
		elif _dwell >= hold:
			_ask(chroma)


	## The wave the three strongest notes name, begun if it is another. The strongest and never a mean: a dozen waves added up are
	## a gray mush.
	func _ask(chroma: PackedFloat32Array) -> void:
		var first := _loudest(chroma, -1, -1)
		var next := _loudest(chroma, first, -1)
		var was := mode
		choose(first, next, _loudest(chroma, first, next))
		if mode != was:
			field.begin(mode.x, mode.y, mode.z, mode.w, second)
			_dwell = 0.0


	static func _loudest(chroma: PackedFloat32Array, but: int, nor: int) -> int:
		var best := -1
		for k in 12:
			if k != but and k != nor and (best < 0 or chroma[k] > chroma[best]):
				best = k
		return best


	## The two waves notes [param a], [param b] and [param c] stand for. On a square a pair bent alike both ways cancels to
	## nothing, so it is nudged on by one.
	func choose(a: int, b: int, c: int) -> void:
		mode = Vector4i(along[place[a]], across[place[b]], along[place[b]], across[place[c]])
		if field.shape == "square":
			var span := most - fewest + 1
			if mode.x == mode.y:
				mode.y = fewest + (mode.y - fewest + 1) % span
			if mode.z == mode.w:
				mode.w = fewest + (mode.w - fewest + 1) % span


	## One tick, for the next share of the grains. A grain has a place and no speed: sand creeps.
	func _step(drive: float) -> void:
		var count := px.size()
		var n := mini(count, chunk)
		if n <= 0:
			return
		var by := dt * float(count) / float(n)
		for c in n:
			var i := (_cursor + c) % count
			var x: float = px[i]
			var y: float = py[i]
			var s := field.sample(x, y)
			var a: float = s.x
			var steep := sqrt(s.y * s.y + s.z * s.z) + 1e-5
			var ux := -s.y / steep
			var uy := -s.z / steep
			# The heap stands where it is still, so its uphill is the way the grain creeps, and it is as deep as the place is
			# quiet.
			lit[i] = clampf(0.5 + rake * (ux * lamp.x + uy * lamp.y) * (1.0 - a), 0.0, 1.0)
			moves[i] = a
			var loose := clampf((a * drive - settle * sense[i]) / ramp, 0.0, 1.0)
			if loose > 0.0:
				loose = pow(loose, weight)
			var pull := creep * maxf(loose, still_creep)
			var knock := twitch * loose + tremor * (still_tremor + a * drive)
			# A hash of the grain and the tick, never a die: how many ticks there are is the clock's.
			var h := _hash(i, _tick)
			var nx := x + (ux * pull + (float(h & 2047) * 0.00097704 - 1.0) * knock) * by
			var ny := y + (uy * pull + (float((h >> 11) & 2047) * 0.00097704 - 1.0) * knock) * by
			if field.inside(nx, ny):
				px[i] = nx
				py[i] = ny
		_cursor = (_cursor + n) % count


	static func _hash(a: int, b: int) -> int:
		var x := a * 374761393 + b * 668265263
		x = (x ^ (x >> 13)) * 1274126177
		return x ^ (x >> 16)


	## Every grain a triangle, all the shadows under all the grains.
	func _built(now: Now) -> Array:
		var count := px.size()
		var tb := TriBatch.new()
		if shadows:
			for i in count:
				var at := Vector2(px[i] * now.half, py[i] * now.half) + now.cast
				var r := size[i] * now.grain * 1.2
				tb.tri(Vector2(at.x, at.y - r), Vector2(at.x + 0.866 * r, at.y + 0.5 * r),
					Vector2(at.x - 0.866 * r, at.y + 0.5 * r),
					now.shade)
		var span := now.light - dark
		var col := now.tint
		for i in count:
			var x := px[i] * now.half
			var y := py[i] * now.half
			var r := size[i] * now.grain
			var v := dark + span * lit[i]
			tb.tri(Vector2(x, y - r), Vector2(x + 0.866 * r, y + 0.5 * r), Vector2(x - 0.866 * r, y + 0.5 * r),
				Color(col.r * v, col.g * v, col.b * v, clampf(1.0 - blur * moves[i], 0.22, 1.0)))
		return tb.take_chunks()


## The music's key now, its hue and how tonal, where a declaration sets it.
var tonal := Vector2.ZERO

var _dice: RandomNumberGenerator            # the scene's own, which what it is told is drawn from
var _light: Lighting
var _sim := SimClock.new(60.0)
var _forge := FrameForge.new()
var _walk := Walk.new()
var _tb := TriBatch.new()
var _strewn := false
var _tabled := false
var _kicked := false

var _size := 0.8                            # what it is told, read for a frame
var _grain := 0.0025
var _drive_by := 1.0
var _chroma_secs := 1.0
var _ink := Vector2(0.1, 0.12)
var _bright := 0.95
var _tint := 0.35
var _lamp := Vector2(1.0, 0.0)
var _throw := 1.0                           # how long a speck's shadow is, in grains
var _faced := false
var _face := Vector3.ZERO
var _sheen := 0.0
var _drop := 0.0
var _rim := 0.0
var _scratch := PackedFloat32Array()        # how clear each is
var _scratch_way := Vector2.RIGHT
var _mark := Color.WHITE
var _outline := PackedVector2Array()

var _chroma := PackedFloat32Array()
var _tap := 0.0
var _drive := 0.4


## What it hears ([method Layer.Base.listen]).
var _taps_by: Layer.Heard
var _drives_by: Layer.Heard
var _scatters_by: Layer.Heard


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	# Its own stream is seeded off the scene's without moving it: what it is told is the next draw.
	var state := seed_rng.state
	super(seed_rng, c)
	seed_rng.state = state
	_dice = seed_rng
	_light = Lighting.new(_dice, _dice.randi_range(2, 3))
	_chroma.resize(12)
	_walk.dt = _sim.dt
	_settle(c)


## More settings, after its making: what each asks to be drawn is drawn now.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle(more)


func _settle(more: Dictionary) -> void:
	_taps_by = listen("taps_by")
	_drives_by = listen("drives_by")
	_scatters_by = listen("scatters_by")
	if _walk.field == null or more.has("shape") or more.has("held") or more.has("grid") or more.has("turned"):
		_stretch()
	_size = num("size", 0.8)
	_drive_by = num("drive", 1.0)
	_chroma_secs = maxf(0.05, num("chroma_secs", 1.0))
	_walk.settle = num("settle", 0.06)
	_walk.ramp = maxf(0.001, num("ramp", 0.45))
	_walk.creep = num("creep", 0.24)
	_walk.twitch = num("twitch", 0.14)
	_walk.tremor = num("tremor", 0.18)
	_walk.still_creep = num("still_creep", 0.16)
	_walk.still_tremor = num("still_tremor", 0.28)
	_walk.weight = num("weight", 1.0)
	_walk.second = num("second", 0.2)
	_walk.hold = num("hold", 8.0)
	_settle_look()
	if more.has("scratches"):
		_scratch.clear()
		for i in int(num("scratches", 0)):
			_scratch.append(_dice.randf_range(SCRATCHED.x, SCRATCHED.y))
	if more.get("grains") != null:
		_strew(_dice)
	if more.get("modes") != null:
		_table(_dice)
	_grain = num("grain", 0.0025) * sqrt(NOMINAL / float(maxi(1, _walk.px.size())))


func _settle_look() -> void:
	_ink = _pair(cfg.get("ink", [0.1, 0.12]))
	var shades := _pair(cfg.get("shades", [0.3, 0.95]))
	_walk.dark = shades.x
	_bright = shades.y
	_walk.blur = num("blur", 0.5)
	_tint = num("tint", 0.35)
	var lamp := _pair(cfg.get("lamp", [0.0, 0.3]))
	_lamp = Vector2.from_angle(deg_to_rad(lamp.x))
	_throw = maxf(0.0, 0.8 + 2.4 * (0.45 - lamp.y) / 0.35)
	_walk.lamp = _lamp
	_walk.rake = 0.38 / (0.16 + lamp.y)
	_walk.shadows = flag("shadows", false)
	var face: Array = cfg.get("face", [])
	_faced = face.size() >= 3
	if _faced:
		_face = Vector3(float(face[0]), float(face[1]), float(face[2]))
	_sheen = num("sheen", 0.0)
	_drop = num("drop", 0.0)
	_rim = num("rim", 0.0)
	_scratch_way = Vector2.from_angle(deg_to_rad(num("scratch_angle", 0.0)))
	_mark = Color.BLACK if flag("dark_marks", false) else Color.WHITE


## [param v], or [param unset] where nothing was told.
static func _or(v: Variant, unset: Variant) -> Variant:
	return unset if v == null else v


static func _pair(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


## The wave's shape and grid, and so a grid with no wave on it yet.
func _stretch() -> void:
	var shape := txt("shape", "square")
	if not SHAPES.has(shape):
		push_error("ghost: shaken - no shape named '%s' (%s)" % [shape, ", ".join(SHAPES)])
		shape = "square"
	var grid := int(num("grid", 72))
	_walk.field = PlateField.new(shape, "clamped" if flag("held", false) else "free", grid, deg_to_rad(num("turned", 0.0)))
	# A whole wave over about a quarter of a second, so a new one costs a sliver of each frame.
	_walk.rows = maxi(4, int(ceil(float(grid) * 2.0 / 14.0)))
	_outline = _walk.field.outline(72)
	if _tabled:
		_open()


# ---------------------------------------------------------------------------
# What is drawn from the dice
# ---------------------------------------------------------------------------

## The grains over the whole shape, each of its own size and as quick to settle as it is: fine ones lift on nothing, coarse ones
## sit through a lot, and a line of both has a soft edge.
func _strew(dice: RandomNumberGenerator) -> void:
	_strewn = true
	var n := int(_or(cfg.get("grains", null), 7000))
	_walk.chunk = clampi(n / 3, 600, 3000)
	_walk.px.resize(n)
	_walk.py.resize(n)
	_walk.size.resize(n)
	_walk.sense.resize(n)
	_walk.lit.resize(n)
	_walk.moves.resize(n)
	var field := _walk.field
	for i in n:
		var x := 0.0
		var y := 0.0
		for _try in TRIES:
			x = dice.randf_range(-1.0, 1.0)
			y = dice.randf_range(-1.0, 1.0)
			if field.inside(x, y):
				break
		if not field.inside(x, y):
			x *= 0.4
			y *= 0.4
		_walk.px[i] = x
		_walk.py[i] = y
		_walk.size[i] = dice.randf_range(0.62, 1.48)
		_walk.sense[i] = dice.randf_range(0.55, 1.60)


## What each note stands for: a row of two tables of waves, shuffled. The figure it opens on is the dice's too, so there is a
## picture before anything is heard.
func _table(dice: RandomNumberGenerator) -> void:
	_tabled = true
	var modes: Array = _or(cfg.get("modes", null), [[1, 6], [1, 6]])
	var along := _pair(modes[0])
	var across := _pair(modes[1])
	_walk.fewest = int(across.x)
	_walk.most = int(across.y)
	_walk.place = PackedInt32Array(range(12))
	for k in range(11, 0, -1):
		var s := dice.randi_range(0, k)
		var held := _walk.place[k]
		_walk.place[k] = _walk.place[s]
		_walk.place[s] = held
	_walk.along.resize(12)
	_walk.across.resize(12)
	for k in 12:
		_walk.along[k] = dice.randi_range(int(along.x), int(along.y))
		_walk.across[k] = dice.randi_range(_walk.fewest, _walk.most)
	_open()


func _open() -> void:
	_walk.choose(0, 1, 2)
	var m := _walk.mode
	_walk.field.begin(m.x, m.y, m.z, m.w, _walk.second)
	_walk.field.complete()


# ---------------------------------------------------------------------------
# Playing
# ---------------------------------------------------------------------------

func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	if not _strewn or not _tabled:
		_finish()
	_light.update(f, dt)
	var heard := signature()
	if heard.size() >= 12:
		var k := 1.0 - exp(-dt / _chroma_secs)
		for c in 12:
			_chroma[c] = lerpf(_chroma[c], heard[c], k)
	# A tap: up at once and slow to fall, so the grains take a moment to find the lines again.
	hear(f, dt)
	_tap = Nonlinear.flare(_tap, _taps_by.now(), dt, 12.0, 2.2)
	_drive = clampf(_drive_by * (_drives_by.now() + 0.85 * _tap), 0.0, 1.8)
	var ticks := _sim.ticks(dt)
	_walk.owe(ticks, dt, dt * _scatters_by.now() / _chroma_secs)
	if scene == null or (ticks <= 0 and _kicked):
		return
	_kicked = true
	_forge.kick(_walk.run, {"now": _now()}, scene, _walk)


## What was never told, from its own stream.
func _finish() -> void:
	if not _strewn:
		_strew(rng)
		_grain = num("grain", 0.0025) * sqrt(NOMINAL / float(maxi(1, _walk.px.size())))
	if not _tabled:
		_table(rng)


func _now() -> Now:
	var u := scene.unit()
	var glow := _light.glow()
	var now := Now.new()
	now.half = u * _size * 0.5
	now.grain = u * _grain
	now.drive = _drive
	now.chroma = _chroma.duplicate()
	var off := tonal.x - _ink.x
	now.tint = Color.from_hsv(fposmod(_ink.x + (off - round(off)) * _tint * tonal.y, 1.0), _ink.y, 1.0)
	now.light = clampf(_bright + 0.22 * glow, 0.0, 1.0)
	now.cast = -_lamp * now.grain * _throw
	var under := _face_color() if _faced else Color.BLACK
	now.shade = Color(under.r * 0.30, under.g * 0.30, under.b * 0.30, clampf(0.42 - 0.12 * glow, 0.10, 0.55))
	return now


func _face_color() -> Color:
	return Color.from_hsv(fposmod(_face.x + 0.05 * _light.hue_shift(), 1.0), _face.y,
		clampf(_face.z * (0.92 + 0.22 * _light.glow()), 0.0, 1.0))


func draw(ci: CanvasItem, u: float) -> void:
	var by := u * _size * 0.5
	if _faced:
		_draw_face(ci, u, by)
	if not _scratch.is_empty():
		_draw_scratches(ci, u, by)
	if _rim > 0.0:
		var ring := PackedVector2Array()
		for p in _outline:
			ring.append(p * by)
		ring.append(ring[0])
		ci.draw_polyline(ring, Color(_mark, _rim), maxf(1.0, u * 0.0022), true)
	_forge.submit(ci)


## The shape filled, lit from the lamp's side, over its own shadow.
func _draw_face(ci: CanvasItem, u: float, by: float) -> void:
	var n := _outline.size()
	if _drop > 0.0:
		var off := -_lamp * u * _drop
		var shadow := PackedVector2Array()
		for p in _outline:
			shadow.append(p * by + off)
		ci.draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.34))
	var col := _face_color()
	for i in n:
		var a := _outline[i]
		var b := _outline[(i + 1) % n]
		_tb.tri_colored(Vector2.ZERO, a * by, b * by, _lit(col, 0.0), _lit(col, a.normalized().dot(_lamp)),
			_lit(col, b.normalized().dot(_lamp)))
	_tb.flush(ci)


func _lit(col: Color, toward: float) -> Color:
	var k := clampf(1.0 + _sheen * toward, 0.25, 1.75)
	return Color(col.r * k, col.g * k, col.b * k, 1.0)


func _draw_scratches(ci: CanvasItem, u: float, by: float) -> void:
	var side := _scratch_way.orthogonal() * -1.0
	var wide := maxf(1.0, u * 0.0012)
	var n := _scratch.size()
	for i in n:
		var t := (float(i) + 0.5) / float(n) * 2.0 - 1.0
		var long := _chord(t)
		if long <= 0.002:
			continue
		var at := side * t * (CORNER if _walk.field.shape == "hex" else 1.0)
		ci.draw_line((at - _scratch_way * long) * by, (at + _scratch_way * long) * by, Color(_mark, _scratch[i]), wide, true)


## How far a scratch [param t] of the way out from the middle runs either way without leaving the shape: a square is crossed
## along an edge, and a hexagon's are the circle's inside it.
func _chord(t: float) -> float:
	if _walk.field.shape == "square":
		return 1.0
	var k := sqrt(maxf(0.0, 1.0 - t * t))
	return k if _walk.field.shape == "circle" else CORNER * k

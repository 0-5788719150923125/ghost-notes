extends Layer.Base

## meshed - toothed wheels in the dark: trains of them interlocked and turning together, loose ones, walls of them, stacked by
## depth, each a spoked frame or a solid plate, worn or not ([constant Layer.REGISTRY] names it by path).
##
## The motion is true ([Cogs]): wheels that mesh have teeth of one size, turn opposite ways at paces inverse to their teeth, and
## keep a tooth in a gap. What turns a set is a [Drive]: it runs on, quicker in loud music, or it
## ticks, a tooth at a time, landing on a spring with the recoil of a clock.
##
## The wheels are told as `sets`, in order, now or later (`tell`: each time more are added). A set is a list of [name, value] and
## of rows that hold several, and WHAT IT GIVES AS A RANGE IS DRAWN IN THE ORDER THE SET WRITES IT, from the scene's own dice:
##
##   times    how many such sets
##   depth    how near it stands, 0 to 1: a far one is dim, hazy and behind
##   ticks    whether it ticks, or how often one does
##   drive    what turns it, drawn here as the layer's `drive` says, and then what this one is told instead: `speed`, `forward`,
##            `period` (drawn only for one that ticks), `own_time` (never on the beat)
##   tooth    the size of its teeth, `least` how few a wheel may have
##   size     the first wheel's radius; a set without one adds only what it meshes, on the set before
##   at       where that stands, [x, y]; `down` how many of its sizes the next of `times` stands below it
##   grid     [columns, rows] of wheels alike in place of one, `gap` apart and no wider than `within`, each strayed by `stray` and
##            `wander` before or behind the rest; one drive turns them all, but where they tick each has its own, a little after
##            the one before
##   mesh     what is meshed on it: `chain` (so many, each on the one before) or `round` (so many round the first, each strayed by
##            `stray`), with a `size`, a `least`, and a `depth` beside the set's
##
## Each wheel's own build (its teeth, arms, hub and wear) is drawn from the layer's private dice.
##
## Test: tests/layers/meshed_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"glows_by": {"label": "Glows by", "type": "data", "moves": true,
		"default": {"mix": [{"signal": "energy", "times": 0.3}, {"signal": "beat", "times": 0.7}], "min": 0.0, "max": 1.0},
		"blurb": "What lights it."},
	"strikes": {"label": "Strikes", "type": "data", "moves": true, "default": {"signal": "beat"},
		"blurb": "What strikes it: each time it rises past `strikes_at`."},
	"strikes_at": {"label": "Strikes at", "type": "number", "default": 0.55, "blurb": "How loud a strike is."},
	"pushes_by": {"label": "Pushed by", "type": "data", "moves": true, "default": {"signal": "energy", "plus": 0.3},
		"blurb": "What drives it, beside its glow."},
	"sets": {"label": "Sets", "type": "list", "default": [],
		"blurb": "The wheels to add, set by set, each a list of [name, value] and of rows holding several: times, depth, ticks, drive, tooth, least, size, at, down, grid, gap, within, stray, wander, mesh."},
	"drive": {"label": "Drive", "type": "map",
		"default": {"speed": [0.12, 0.55], "forward": 0.5, "period": [0.55, 1.30], "stiff": [150.0, 320.0], "damp": [14.0, 24.0],
		"sway": [0.0, 0.03]},
		"blurb": "What a drive is drawn in: its speed in radians a second, how often it turns forward, the seconds between ticks, how stiff and how damped the spring they land on is, and how far it sways."},
	"tooth_scale": {"label": "Tooth size", "type": "times", "default": 1.0,
		"blurb": "How much larger every tooth is, the whole machine over."},
	"hue": {"label": "Hue", "type": "fraction", "default": 0.58,
		"blurb": "The color of the metal, 0 to 1 around the wheel."},
	"sat": {"label": "Saturation", "type": "fraction", "default": 0.18,
		"blurb": "Color saturation of the metal."},
	"spark_hue": {"label": "Hub hue", "type": "fraction", "default": 0.08,
		"blurb": "The color of the light at each hub, which flares on a beat."},
	"spark_sat": {"label": "Hub saturation", "type": "fraction", "default": 0.1,
		"blurb": "Color saturation of that light."},
	"plate": {"label": "Plates", "type": "fraction", "default": 0.4,
		"blurb": "How many of the wheels are solid plates, the rest spoked frames."},
	"drilled": {"label": "Drilled", "type": "fraction", "default": 0.0,
		"blurb": "How many of the plates are drilled with holes."},
	"arms": {"label": "Arms", "type": "list", "default": [4],
		"blurb": "How many arms a wheel may have: each takes one of these."},
	"arm_weight": {"label": "Arm weight", "type": "fraction", "default": 0.3,
		"blurb": "How much of the rim the arms take up together, whatever their number."},
	"arm_range": {"label": "Arm weights", "type": "list", "default": [0.12, 0.78],
		"blurb": "The least and the most a wheel's arms may take up, each straying from the weight told."},
	"worn": {"label": "Worn", "type": "fraction", "default": 0.0,
		"blurb": "How many of the wheels are worn, and how many marks each has."},
	"patina": {"label": "Patina", "type": "map", "default": {},
		"blurb": "What they are worn with: the `mark` each leaves (blotch, streak, pits or arc) and the ranges its color is drawn in, `h`, `s` and `v`."},
}

const MARKS := ["blotch", "streak", "pits", "arc"]
## How near two wheels of a grid may come, as a share of the gap between their middles.
const CLEAR := 0.46


## What turns wheels together: [member turned] is how far, in radians of the wheel it drives first.
class Drive:
	extends RefCounted
	var ticks := false
	var on_beat := true
	var speed := 0.3
	var way := 1.0
	var period := 1.0
	var stiff := 200.0
	var damp := 18.0
	var sway := Vector2.ZERO
	var depth := 0.5
	var tooth := 0.2               # a tick: one tooth of the wheel it drives
	var turned := 0.0
	var swayed := Vector2.ZERO

	var _since := 0.0              # the last tick
	var _goal := 0.0
	var _pace := 0.0

	## Begin [param of] the way to its next tick.
	func begin(of: float) -> void:
		_since = period * of

	func step(dt: float, beat: bool, push: float) -> void:
		if not ticks:
			turned += way * speed * dt * push
			return
		_since += dt
		if (on_beat and beat) or _since >= period:
			_since = 0.0
			_goal += way * tooth
		_pace += (stiff * (_goal - turned) - damp * _pace) * dt
		turned += _pace * dt


## A mark of wear, pinned to its wheel and turning with it.
class Mark:
	extends RefCounted
	var angle := 0.0
	var out := 0.0
	var size := 0.1
	var alpha := 0.3
	var hue := 0.0
	var sat := 0.0
	var val := 0.0
	var run := 0.1                 # how far a streak runs
	var span := 0.5                # how far round an arc goes, and which way


class Wheel:
	extends RefCounted
	var drive: Drive
	var at := Vector2.ZERO
	var radius := 0.1
	var teeth := 8
	var angle := 0.0
	var pace := 1.0                # how far it turns for a radian of its drive
	var depth := 0.5
	var plate := false
	var drilled := false
	var rim := PackedVector2Array()
	var body := 0.9                # in shares of its radius: the body, where the rim begins, the hub and its bore
	var band := 0.8
	var hub := 0.3
	var bore := 0.1
	var arms := PackedFloat64Array()
	var arm_half := 0.1
	var mark := ""
	var marks: Array[Mark] = []


var _dice: RandomNumberGenerator
var _wheels: Array[Wheel] = []             # far first
var _drives: Array[Drive] = []
var _first: Wheel                          # of the set made last, how deep that set stands and how large its teeth are
var _set_depth := 0.5
var _set_tooth := 0.025

var _hue := 0.58
var _sat := 0.18
var _spark := Color.WHITE
var _glow := 0.0


## What it hears ([method Layer.Base.listen]).
var _glows_by: Layer.Heard
var _strikes: Layer.Heard
var _pushes_by: Layer.Heard
var _strikes_at := 0.55


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	super(seed_rng, c)
	rng.seed = rng.seed      # its own stream from the start
	t = 0.0
	_dice = seed_rng
	_settle(cfg)


## More settings, after its making; `sets` adds those wheels, built as the settings say by then.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle(more)


func _settle(told: Dictionary) -> void:
	_glows_by = listen("glows_by")
	_strikes = listen("strikes")
	_pushes_by = listen("pushes_by")
	_strikes_at = num("strikes_at", 0.55)
	_hue = num("hue", 0.58)
	_sat = num("sat", 0.18)
	_spark = Color.from_hsv(num("spark_hue", 0.08), num("spark_sat", 0.1), 1.0)
	if not told.has("sets"):
		return
	for said: Array in cfg.get("sets", []):
		var row := _gathered(said)
		var down := 0.0
		for i in _whole(row.get("times", 1)):
			down += _add_set(row, down)
	_wheels.sort_custom(func(a: Wheel, b: Wheel) -> bool: return a.depth < b.depth)


# ---------------------------------------------------------------------------------
# The sets
# ---------------------------------------------------------------------------------

## A row told as one, or as a list of [name, value] pairs, of rows and of such lists: one row, in the order written.
static func _gathered(said: Variant) -> Dictionary:
	if said is Dictionary:
		return said
	var out := {}
	var items: Array = said
	if items.size() == 2 and items[0] is String:
		out[items[0]] = items[1]
		return out
	for item: Variant in items:
		out.merge(_gathered(item), true)
	return out


func _number(v: Variant) -> float:
	return _dice.randf_range(float((v as Array)[0]), float((v as Array)[1])) if v is Array else float(v)


func _whole(v: Variant) -> int:
	return _dice.randi_range(int((v as Array)[0]), int((v as Array)[1])) if v is Array else int(v)


func _happens(v: Variant) -> bool:
	return bool(v) if v is bool else _dice.randf() < float(v)


## One set, [param down] below where its row stands it; how far below that the next stands.
func _add_set(row: Dictionary, down: float) -> float:
	var depth := _set_depth
	var ticks := false
	var size := 0.0
	var tooth := _set_tooth
	var at := Vector2.ZERO
	var drive: Drive = null
	var its_own := {}
	for key: String in row:
		var v: Variant = row[key]
		match key:
			"depth": depth = _number(v)
			"ticks": ticks = _happens(v)
			"drive":
				its_own = _gathered(v)
				drive = null if ticks and row.has("grid") else _new_drive(ticks, depth, its_own)
			"tooth": tooth = _number(v) * num("tooth_scale", 1.0)
			"size": size = _number(v)
			"at": at = Vector2(_number((v as Array)[0]), _number((v as Array)[1]))
			"times", "least", "down", "grid", "gap", "within", "stray", "wander", "mesh": pass
			_: push_error("ghost: meshed - a set has no '%s'" % key)
	if size > 0.0:
		_set_depth = depth
		_set_tooth = tooth
		var least := int(row.get("least", 7))
		if drive == null and not row.has("grid"):
			drive = _new_drive(ticks, depth, {})
		if row.has("grid"):
			_add_grid(row, size, least, drive, its_own)
		else:
			var many := Cogs.teeth(size, tooth, least)
			drive.tooth = TAU / float(many)
			_first = _add_wheel(drive, at + Vector2(0.0, down), size, many, _dice.randf_range(-PI, PI), 1.0, depth)
	if row.has("mesh") and _first != null:
		_mesh(_first, _gathered(row["mesh"]), tooth)
	return size * float(row.get("down", 0.0))


## Wheels alike in columns and rows, as near each other as it takes to stand within the room there is, all turned by [param one],
## or each by its own, ticking, where that is null.
func _add_grid(row: Dictionary, size: float, least: int, one: Drive, its_own: Dictionary) -> void:
	var columns := int((row["grid"] as Array)[0])
	var rows := int((row["grid"] as Array)[1])
	var within: Array = row.get("within", [1.75, 1.25])
	var stray := float(row.get("stray", 0.0))
	var across := minf(_number(row.get("gap", 0.4)), float(within[0]) / maxf(1.0, float(columns - 1)))
	var down := minf(across, float(within[1]) / maxf(1.0, float(rows - 1)))
	var radius := minf(size, minf(across, down) * CLEAR)
	var many := Cogs.teeth(radius, _set_tooth, least)
	for i in rows * columns:
		var at := Vector2(-across * float(columns - 1) / 2.0 + float(i % columns) * across, -down * float(rows - 1) / 2.0
			+ float(i / columns) * down) \
			+ Vector2(_dice.randf_range(-stray, stray), _dice.randf_range(-stray, stray))
		var drive := one if one != null else _new_drive(true, _set_depth, its_own)
		drive.tooth = TAU / float(many)
		if one == null:
			drive.begin(float(i) / float(rows * columns))
		var angle := _dice.randf_range(-PI, PI)
		var w := _add_wheel(drive, at, radius, many, angle, 1.0, clampf(_set_depth + _number(row.get("wander", 0.0)), 0.0, 1.0))
		if i == 0:
			_first = w


## The wheels of [param row] meshed on [param on], with teeth of its size.
func _mesh(on: Wheel, row: Dictionary, tooth: float) -> void:
	var round_it := row.has("round")
	var n := _whole(row["round"] if round_it else row.get("chain", 1))
	for i in n:
		var size := _number(row.get("size", 0.1))
		var many := Cogs.teeth(size, tooth, int(row.get("least", 7)))
		var stray := float(row.get("stray", PI))
		var toward := _dice.randf_range(-stray, stray)
		if round_it:
			toward = TAU * float(i) / float(n) + toward
		var stands := Cogs.meshed(on.angle, on.pace, on.teeth, toward, many)
		var w := _add_wheel(on.drive, on.at + Vector2(cos(toward), sin(toward)) * (on.radius + size), size, many, stands[0],
			stands[1],
			clampf(_set_depth + _number(row.get("depth", 0.0)), 0.0, 1.0))
		if not round_it:
			on = w


## A drive as the layer says, then as [param its_own] does, in the order that writes it.
func _new_drive(ticks: bool, depth: float, its_own: Dictionary) -> Drive:
	var row: Dictionary = cfg.get("drive",
		{"speed": [0.12, 0.55], "forward": 0.5, "period": [0.55, 1.30], "stiff": [150.0, 320.0], "damp": [14.0, 24.0],
		"sway": [0.0, 0.03]})
	var d := Drive.new()
	d.ticks = ticks
	d.depth = depth
	d.speed = _number(row.get("speed", 0.3))
	d.way = 1.0 if _happens(row.get("forward", 0.5)) else -1.0
	d.period = _number(row.get("period", 1.0))
	d.stiff = _number(row.get("stiff", 200.0))
	d.damp = _number(row.get("damp", 18.0))
	d.sway = Vector2(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.0, 1.0)).normalized() * _number(row.get("sway", 0.0))
	for key: String in its_own:
		var v: Variant = its_own[key]
		match key:
			"speed": d.speed = _number(v)
			"forward": d.way = 1.0 if _happens(v) else -1.0
			"period": d.period = _number(v) if ticks else d.period
			"own_time": d.on_beat = not bool(v)
			_: push_error("ghost: meshed - a drive has no '%s'" % key)
	_drives.append(d)
	return d


# ---------------------------------------------------------------------------------
# A wheel
# ---------------------------------------------------------------------------------

## A wheel and its build, drawn from the layer's own dice.
func _add_wheel(drive: Drive, at: Vector2, radius: float, teeth: int, angle: float, pace: float, depth: float) -> Wheel:
	var w := Wheel.new()
	w.drive = drive
	w.at = at
	w.radius = radius
	w.teeth = teeth
	w.angle = angle
	w.pace = pace
	w.depth = depth
	var out := clampf(2.2 / float(teeth), 0.05, 0.20) * rng.randf_range(0.6, 1.6)
	var root := 1.0 - out * rng.randf_range(1.0, 1.4)
	var tip := rng.randf_range(0.08, 0.26)
	w.rim = Cogs.outline(teeth, root, 1.0 + out, tip, rng.randf_range(0.30, 0.46))
	w.plate = rng.randf() < num("plate", 0.4)
	var pool: Array = cfg.get("arms", [4])
	var arms := int(pool[rng.randi() % pool.size()])
	var first := rng.randf_range(-PI, PI)
	for i in arms:
		w.arms.append(first + TAU * float(i) / float(arms))
	w.body = root * 0.99
	w.band = root * rng.randf_range(0.55, 0.94)
	w.hub = root * rng.randf_range(0.16, 0.42)
	# An arm's half width is a share of half the gap between two arms at the rim: they never overlap, and one weight looks the
	# same in three arms as in eight.
	var weights: Array = cfg.get("arm_range", [0.12, 0.78])
	var weight := clampf(num("arm_weight", 0.3) * rng.randf_range(0.75, 1.3), float(weights[0]), float(weights[1]))
	w.arm_half = w.band * sin(PI / float(arms)) * weight
	w.drilled = rng.randf() < num("drilled", 0.0)
	var worn := num("worn", 0.0)
	if rng.randf() < worn:
		_wear(w, root, worn)
	w.bore = w.hub * rng.randf_range(0.24, 0.45)
	_wheels.append(w)
	return w


func _wear(w: Wheel, root: float, worn: float) -> void:
	var patina: Dictionary = cfg.get("patina", {})
	w.mark = String(patina.get("mark", "blotch"))
	if not MARKS.has(w.mark):
		push_error("ghost: meshed - no mark named '%s' (%s)" % [w.mark, ", ".join(MARKS)])
	var h: Array = patina.get("h", [0.02, 0.07])
	var s: Array = patina.get("s", [0.4, 0.8])
	var v: Array = patina.get("v", [0.15, 0.4])
	var many := roundi(rng.randf_range(3.0, 7.0) + worn * 6.0)
	var most := 0.34
	if w.mark == "pits":                  # many small ones
		many *= 3
		most = 0.10
	for i in many:
		var m := Mark.new()
		m.angle = rng.randf_range(-PI, PI)
		m.out = rng.randf_range(w.hub * 0.6, root * 0.95)
		m.size = root * rng.randf_range(most * 0.35, most)
		m.alpha = rng.randf_range(0.14, 0.50)
		m.hue = rng.randf_range(float(h[0]), float(h[1]))
		m.sat = rng.randf_range(float(s[0]), float(s[1]))
		m.val = rng.randf_range(float(v[0]), float(v[1]))
		m.run = rng.randf_range(0.10, 0.34) * root
		m.span = rng.randf_range(0.35, 1.5) * (1.0 if rng.randf() < 0.5 else -1.0)
		w.marks.append(m)


# ---------------------------------------------------------------------------------
# A frame
# ---------------------------------------------------------------------------------

func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	hear(f, dt)
	_glow = Nonlinear.flare(_glow, _glows_by.now(), dt, 9.0, 1.6)
	var beat := _strikes.rises(_strikes_at)
	var push := _pushes_by.now() + 0.6 * _glow
	for d in _drives:
		d.swayed = d.sway * sin(t * 0.25) * (1.0 - d.depth)
		d.step(dt, beat, push)


func draw(ci: CanvasItem, u: float) -> void:
	for w in _wheels:
		_draw_wheel(ci, w, u)


func _draw_wheel(ci: CanvasItem, w: Wheel, u: float) -> void:
	var angle := w.angle + w.pace * w.drive.turned
	var r := w.radius * u
	var mid := (w.at + w.drive.swayed) * u
	var near := 0.35 + 0.65 * w.depth                     # a near wheel is brighter, a far one hazier
	var solid := 0.5 + 0.5 * w.depth
	var line := maxf(1.5, 0.010 * r)
	var rim := Transform2D(Vector2(cos(angle), sin(angle)) * r, Vector2(-sin(angle), cos(angle)) * r, mid) * w.rim
	if w.plate:
		ci.draw_colored_polygon(rim,
			Color.from_hsv(_hue, _sat, clampf(0.16 * near + 0.26 + 0.30 * _glow, 0.0, 1.0), 0.95 * solid))
		ci.draw_polyline(rim, Color.from_hsv(_hue, _sat, 0.05, 0.6 * solid), maxf(1.0, line * 0.7), true)
		if w.drilled:
			_draw_holes(ci, w, mid, r, angle, Color.from_hsv(_hue, _sat * 0.7, 0.045 * near + 0.012, 0.85 * solid))
	else:
		ci.draw_circle(mid, w.body * r, Color.from_hsv(_hue, _sat * 0.55, 0.05 * near + 0.015, 0.6 * solid))
		_draw_arms(ci, w, mid, r, angle,
			Color.from_hsv(_hue, _sat * 0.85, clampf(0.22 * near + 0.20 + 0.30 * _glow, 0.0, 1.0), 0.85 * solid))
		ci.draw_polyline(rim, Color.from_hsv(_hue, _sat, clampf(0.26 * near + 0.28 + 0.35 * _glow, 0.0, 1.0), 0.92 * solid), line,
			true)
	for m in w.marks:
		_draw_mark(ci, w.mark, m, mid, r, angle + m.angle,
			Color.from_hsv(m.hue, m.sat, m.val * (0.55 + 0.45 * near), m.alpha * solid))
	ci.draw_circle(mid, w.hub * r, Color.from_hsv(_hue, _sat, clampf(0.30 * near + 0.18 + 0.30 * _glow, 0.0, 1.0), 0.95 * solid))
	ci.draw_circle(mid, w.bore * r, Color(0.015, 0.02, 0.03, solid))
	Layer.glow(ci, mid, w.hub * r * (1.3 + 1.4 * _glow), Color(_spark, 0.5 * clampf(0.12 + 0.7 * _glow, 0.0, 1.0) * solid), 4)


## A hole in each gap between a plate's arms, as large as the gap and the band it stands in allow.
func _draw_holes(ci: CanvasItem, w: Wheel, mid: Vector2, r: float, angle: float, col: Color) -> void:
	var out := (w.hub + w.band) * 0.5
	var gap := TAU / float(w.arms.size())
	var size := minf(out * sin(gap * 0.5) * 0.72, (w.band - w.hub) * 0.42)
	if size <= 0.01:
		return
	for arm in w.arms:
		var a := angle + arm + gap * 0.5
		ci.draw_circle(mid + Vector2(cos(a), sin(a)) * out * r, size * r, col)


## The band the arms stop against, the arms, wider at the hub as a fillet is, and the bolt at each one's end.
func _draw_arms(ci: CanvasItem, w: Wheel, mid: Vector2, r: float, angle: float, col: Color) -> void:
	var band := (w.body - w.band) * r
	if band > 1.0:
		ci.draw_arc(mid, (w.band + w.body) * 0.5 * r, 0.0, TAU, 48, col, band, true)
	var half_wide := maxf(w.arm_half * r, 1.0)
	var foot := half_wide * (1.0 + 0.9 * minf(1.0, 3.0 / maxf(1.0, half_wide)))
	var bolt := clampf(0.022 * r, 1.2, half_wide * 0.7)
	for arm in w.arms:
		var out := Vector2(cos(angle + arm), sin(angle + arm))
		var side := Vector2(-out.y, out.x)
		var from := mid + out * (w.hub * 0.85) * r
		var to := mid + out * w.band * r
		ci.draw_colored_polygon(PackedVector2Array([from - side * foot, from + side * foot, to + side * half_wide, to - side
			* half_wide]), col)
		ci.draw_circle(mid + out * (w.band * r - bolt * 1.6), bolt, col)


func _draw_mark(ci: CanvasItem, kind: String, m: Mark, mid: Vector2, r: float, angle: float, col: Color) -> void:
	var out := Vector2(cos(angle), sin(angle))
	var at := mid + out * m.out * r
	match kind:
		"streak":
			for k in 5:
				Layer.puff(ci, at + out * m.run * r / 4.0 * float(k), m.size * 0.55 * r, Color(col, col.a * 0.55))
		"pits":
			Layer.puff(ci, at, m.size * r, col)
		"arc":
			ci.draw_arc(mid, m.out * r, angle, angle + m.span, 20, col, maxf(m.size * 0.8 * r, 1.5), true)
		_:
			Layer.soft_blob(ci, at, m.size * r, col, 5)

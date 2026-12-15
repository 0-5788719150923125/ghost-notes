extends Layer.Base

## woven - a sheet of threads that hangs, or is held by an edge, in moving air, and may tear ([Woven] is the sheet, [Breeze] the
## air; [constant Layer.REGISTRY] names it by path).
##
## The music is the air, and nothing is ever made larger by it: a change in the music raises the wind, its restlessness tightens
## the eddies, and a beat sends a gust across, which gets to the far side late. When the sheet tears is nobody's choice.
##
## It is thin: each point is lit from in front and through the back, a fold's edge is more solid than its face, and a side turned
## away has a hue of its own. [Lighting]'s bright places pass over it, and high notes lift its sheen.
##
## A frame is built away from the main thread ([FrameForge]), far first; the sheet itself is moved on it, a fixed number of steps
## a second ([SimClock]).
##
## The sheet is drawn from the scene's own dice as the layer is made, and the lights and the gusts as they are told, then or later
## (`tell`); the rest of what is told draws nothing.
##
## Test: tests/layers/woven_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"highs": {"label": "Highs", "type": "data", "moves": true, "default": {"signal": "treble"},
		"blurb": "What is heard as its highs."},
	"blows_by": {"label": "Blown by", "type": "data", "moves": true,
		"default": {"mix": [{"signal": "movement", "times": 2.2}, {"signal": "energy", "times": 0.5}], "min": 0.0, "max": 1.4},
		"blurb": "What the wind rises by."},
	"eddies_by": {"label": "Eddies by", "type": "data", "moves": true, "default": {"signal": "flux"},
		"blurb": "What stirs the air."},
	"strikes": {"label": "Strikes", "type": "data", "moves": true, "default": {"signal": "beat"},
		"blurb": "What strikes it: each time it rises past `strikes_at`."},
	"strikes_at": {"label": "Strikes at", "type": "number", "default": 0.5, "blurb": "How loud a strike is."},
	"gusts_by": {"label": "Gusts by", "type": "data", "moves": true, "default": {"signal": "beat", "times": 0.9, "plus": 0.5},
		"blurb": "How strong a gust a strike sends."},
	"columns": {"label": "Columns", "type": "whole", "min": 3, "max": 48, "default": 24,
		"blurb": "How many points the sheet has across. More make it finer, and softer."},
	"rows": {"label": "Rows", "type": "whole", "min": 3, "max": 48, "default": 16,
		"blurb": "How many it has down."},
	"width": {"label": "Width", "type": "number", "min": 0.02, "max": 4.0, "default": 1.2,
		"blurb": "How wide it is, in shares of the frame's shorter side."},
	"length": {"label": "Length", "type": "number", "min": 0.02, "max": 4.0, "default": 0.8,
		"blurb": "How long it is."},
	"top": {"label": "Top", "type": "number", "min": -2.0, "max": 2.0, "default": -0.4,
		"blurb": "Where its top edge is: 0 is the middle of the frame, -0.5 its top."},
	"ripple": {"label": "Ripple", "type": "list", "default": [0.03, 3, 0.0],
		"blurb": "The folds it starts with: how deep, how many, and where in one the left edge is, in radians."},
	"pin_from": {"label": "Pinned from", "type": "list", "default": [0.0, 0.0],
		"blurb": "Where the first pin is, in shares of the sheet across and down."},
	"pin_by": {"label": "Pinned by", "type": "list", "default": [4, 0],
		"blurb": "How many points across and down each next pin is, to the sheet's edge; 0 both ways for one pin alone."},
	"pin_end": {"label": "Pinned at the end", "type": "toggle", "default": true,
		"blurb": "Whether the far end of the first pin's row is pinned as well."},
	"gather": {"label": "Gather", "type": "fraction", "default": 0.1,
		"blurb": "How far the pins are drawn in toward the middle: the more, the deeper it folds between them."},
	"slack": {"label": "Shrink", "type": "fraction", "default": 0.04,
		"blurb": "How much shorter its threads are than they were laid: the more, the tighter it is."},
	"stiff": {"label": "Stiffness", "type": "list", "default": [0.85, 0.4, 0.1],
		"blurb": "How stiff its threads are, how well its cells keep square, and how hard it is to fold sharp, each 0 to 1."},
	"mass": {"label": "Mass", "type": "number", "min": 0.05, "max": 20.0, "default": 1.2,
		"blurb": "How heavy it is: how little the air moves it."},
	"gravity": {"label": "Gravity", "type": "number", "min": -5.0, "max": 5.0, "default": 0.8,
		"blurb": "How hard it is pulled down."},
	"keeps": {"label": "Keeps moving", "type": "fraction", "default": 0.985,
		"blurb": "How much of its speed it keeps from one step to the next, sixty a second."},
	"passes": {"label": "Passes", "type": "whole", "min": 1, "max": 24, "default": 5,
		"blurb": "How many times a step every thread is set right: more make it stiffer, up to what a frame can pay for a fine sheet."},
	"tears": {"label": "Tears", "type": "toggle", "default": true,
		"blurb": "Whether it can tear."},
	"tears_after": {"label": "Tears after", "type": "seconds", "max": 600.0, "default": 2.0,
		"blurb": "How long it hangs whole before it may."},
	"holds": {"label": "Holds", "type": "list", "default": [0.12, 0.12],
		"blurb": "How far the threads across and those down can be stretched before they give, in shares of their length. Where those across hold less it tears into ribbons, where those down do a strip comes away."},
	"uneven": {"label": "Uneven", "type": "fraction", "default": 0.2,
		"blurb": "How far apart the threads are in what they hold."},
	"longest": {"label": "Longest", "type": "number", "min": 1.0, "max": 4.0, "default": 1.35,
		"blurb": "How long a thread can be stretched at all, in its own lengths."},
	"damage": {"label": "Damage", "type": "number", "min": 0.0, "max": 100.0, "default": 6.0,
		"blurb": "How quickly a strained thread gives."},
	"runs_on": {"label": "Runs on", "type": "fraction", "default": 0.55,
		"blurb": "How much a torn thread weakens the next along the rip."},
	"spreads": {"label": "Spreads", "type": "fraction", "default": 0.14,
		"blurb": "What share of that weakens the threads to either side."},
	"weak_stays": {"label": "Stays weak", "type": "fraction", "default": 0.994,
		"blurb": "How much of the weakening is left from one step to the next: a rip that meets no strain stops."},
	"part_most": {"label": "At once", "type": "whole", "min": 1, "max": 20, "default": 2,
		"blurb": "How many threads may tear in one step."},
	"floor": {"label": "Floor", "type": "list", "default": null,
		"blurb": "The floor what comes away falls on: how far down the frame, and how it grips, 0 to 1. Unset, it falls out of the frame."},
	"air": {"label": "Air", "type": "list", "default": [1, 2.3, 0.08],
		"blurb": "The air's eddies: the seed they are drawn from, how many there are to a width, and how quickly they change."},
	"probes": {"label": "Probes", "type": "list", "default": [8, 6],
		"blurb": "At how many points across and down the air is worked out, and read between."},
	"blows": {"label": "Blows", "type": "list", "default": [0.1, 0.55],
		"blurb": "How hard the wind blows over quiet music, and how much harder where the music changes most."},
	"from": {"label": "Blows toward", "type": "number", "min": -7.0, "max": 7.0, "default": 0.0,
		"blurb": "Which way it goes, in radians: 0 is to the right, half a turn to the left."},
	"steady": {"label": "Steady", "type": "number", "min": 0.0, "max": 20.0, "default": 1.0,
		"blurb": "How strong its steady way is beside its eddies, which at 1 turn it about: a flag needs more to stand out."},
	"stirs": {"label": "Stirs", "type": "number", "min": 0.0, "max": 200.0, "default": 14.0,
		"blurb": "How much tighter restless music makes the eddies."},
	"sways": {"label": "Sways", "type": "number", "min": 0.0, "max": 0.5, "default": 0.01,
		"blurb": "How far what it is pinned to moves with the wind."},
	"gusts": {"label": "Gusts", "type": "list", "default": [0, 0],
		"blurb": "How many gusts are drawn for the beats to send in turn: the least and the most."},
	"gust": {"label": "A gust", "type": "data",
		"default": {"at": [0.15, 1.05], "wide": [0.10, 0.30], "push": [0.6, 2.4], "pace": [0.7, 2.2], "left": 0.72},
		"blurb": "What one is drawn between: how far down the sheet it crosses, how wide it is, how hard it pushes, how quickly it goes, and how many of them come from the left."},
	"hue": {"label": "Hue", "type": "fraction", "default": 0.1,
		"blurb": "Its color, 0 to 1 around the wheel."},
	"mood": {"label": "Mood", "type": "data", "default": null,
		"blurb": "The scene's mood (a Scheme): the side turned away takes the hue that answers the sheet's own."},
	"sat": {"label": "Saturation", "type": "fraction", "default": 0.5,
		"blurb": "How strong its color is."},
	"val": {"label": "Brightness", "type": "number", "min": 0.0, "max": 2.0, "default": 0.9,
		"blurb": "How bright it is in full light."},
	"fold_hue": {"label": "Fold hue", "type": "number", "min": -0.5, "max": 0.5, "default": 0.04,
		"blurb": "How far its hue turns where it is seen edge on."},
	"opacity": {"label": "Opacity", "type": "fraction", "default": 0.5,
		"blurb": "How solid it is, from sheer to whole."},
	"light": {"label": "Light", "type": "list", "default": [0.3, 0.45],
		"blurb": "Where the light stands, in radians: how far to the right of the viewer, and how far up."},
	"lit": {"label": "Lit", "type": "list", "default": [0.28, 0.75, 0.4],
		"blurb": "How bright it is in shade, how much the light adds, and how much of it comes through from behind."},
	"sheen": {"label": "Sheen", "type": "list", "default": [0.28, 0.9, 24.0],
		"blurb": "How bright its sheen is, how much high notes add, and how small it is."},
	"lights": {"label": "Bright places", "type": "whole", "min": 0, "max": 6, "default": 0,
		"blurb": "How many bright places pass over it."},
	"spot": {"label": "Their light", "type": "fraction", "default": 0.3,
		"blurb": "How bright they are."},
	"near": {"label": "Nearness", "type": "number", "min": 0.0, "max": 2.0, "default": 0.3,
		"blurb": "How much larger what billows toward the viewer is seen."},
	"cord": {"label": "Cord", "type": "toggle", "default": true,
		"blurb": "Whether a cord runs across the frame along its top edge."},
	"pin_val": {"label": "Pins", "type": "fraction", "default": 0.2,
		"blurb": "How bright the cord is, and the pins a little more."},
}

## The ties a step may go over, which is what a frame costs: a fine sheet has fewer passes, and is softer for it.
const TIES_MOST := 7000
const PASSES_LEAST := 2
## How far past the sheet its air goes: to either side in shares of its width, and over and under it.
const AIR_WIDE := 1.5
const AIR_OVER := 0.15
const AIR_UNDER := 0.45
## The points the passing lights are asked at: they are half a frame wide.
const SPOTS := Vector2i(6, 5)

## The music's key as Vector2(hue, how tonal), which its color leans toward: a declaration's `live`.
var tonal := Vector2.ZERO

var _sheet := Woven.new()
var _air: Breeze
var _lights: Lighting
var _clock := SimClock.new(60.0, 2)
var _build := Build.new()                 # what every frame's build takes as it is
var _forge := FrameForge.new()

var _dice: RandomNumberGenerator          # the scene's own, which its lights and gusts are drawn from
var _patch := Rect2()
var _vocabulary: Array[Breeze.Gust] = []
var _sent := 0
var _high := 0.0
var _blows := Vector2.ZERO
var _stirs := 14.0


## What it hears ([method Layer.Base.listen]).
var _highs: Layer.Heard
var _blows_by: Layer.Heard
var _eddies_by: Layer.Heard
var _strikes: Layer.Heard
var _gusts_by: Layer.Heard
var _strikes_at := 0.5


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	var state := seed_rng.state
	super(seed_rng, c)
	seed_rng.state = state
	_dice = seed_rng
	_hang()
	_settle(cfg)


## More settings, after its making: the sheet stays as it was woven.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle(more)


func _hang() -> void:
	var size := Vector2(num("width", 1.2), num("length", 0.8))
	var top := num("top", -0.4)
	var ripple: Array = cfg.get("ripple", [0.03, 3, 0.0])
	_sheet.lay(maxi(3, int(num("columns", 24))), maxi(3, int(num("rows", 16))), size, top)
	_sheet.ripple(float(ripple[0]), float(ripple[1]), float(ripple[2]))
	_pin()
	var stiff: Array = cfg.get("stiff", [0.85, 0.4, 0.1])
	var holds: Array = cfg.get("holds", [0.12, 0.12])
	_sheet.tie(_dice, Vector3(float(stiff[0]), float(stiff[1]), float(stiff[2])), num("slack", 0.04),
		Vector2(float(holds[0]), float(holds[1])), num("uneven", 0.2))
	_patch = Rect2(-size.x * 0.5 * AIR_WIDE, top - AIR_OVER, size.x * AIR_WIDE, size.y + AIR_OVER + AIR_UNDER)
	_build.columns = _sheet.columns
	_build.rows = _sheet.rows
	_build.pins = _sheet.pins
	_build.top = top
	_build.patch = _patch


func _pin() -> void:
	var from: Array = cfg.get("pin_from", [0.0, 0.0])
	var by: Array = cfg.get("pin_by", [4, 0])
	var gather := num("gather", 0.1)
	var last := _sheet.columns - 1
	var c := roundi(float(from[0]) * float(last))
	var r := roundi(float(from[1]) * float(_sheet.rows - 1))
	var row := r
	var across := maxi(0, int(by[0]))
	var down := maxi(0, int(by[1]))
	var ended := false
	while c <= last and r < _sheet.rows:
		_sheet.pin(r * _sheet.columns + c, gather)
		ended = ended or (c == last and r == row)
		if across + down == 0:
			break
		c += across
		r += down
	if flag("pin_end", true) and not ended:
		_sheet.pin(row * _sheet.columns + last, gather)


func _settle(told: Dictionary) -> void:
	_highs = listen("highs")
	_blows_by = listen("blows_by")
	_eddies_by = listen("eddies_by")
	_strikes = listen("strikes")
	_gusts_by = listen("gusts_by")
	_strikes_at = num("strikes_at", 0.5)
	_sheet.mass = maxf(0.05, num("mass", 1.2))
	_sheet.gravity = num("gravity", 0.8)
	_sheet.keeps = num("keeps", 0.985)
	_sheet.passes = clampi(int(num("passes", 5)), 1, maxi(PASSES_LEAST, TIES_MOST / maxi(1, _sheet.ties())))
	_sheet.sways = num("sways", 0.01)
	_sheet.longest = num("longest", 1.35)
	_sheet.tears = flag("tears", true)
	_sheet.tears_after = num("tears_after", 2.0)
	_sheet.damage_rate = num("damage", 6.0)
	_sheet.runs_on = num("runs_on", 0.55)
	_sheet.spreads = num("spreads", 0.14)
	_sheet.weak_stays = num("weak_stays", 0.994)
	_sheet.part_most = int(num("part_most", 2))
	var ground: Variant = cfg.get("floor", null)
	if ground is Array:
		_sheet.floor_at = float((ground as Array)[0])
		_sheet.grips = float((ground as Array)[1])
	if told.has("air") or _air == null:
		var air: Array = cfg.get("air", [1, 2.3, 0.08])
		_air = Breeze.new(int(air[0]), float(air[1]), float(air[2]))
	var probes: Array = cfg.get("probes", [8, 6])
	_air.over(_patch, Vector2i(int(probes[0]), int(probes[1])))
	var toward := num("from", 0.0)
	_air.way = Vector2(cos(toward), sin(toward) * 0.35) * num("steady", 1.0)
	var blows: Array = cfg.get("blows", [0.1, 0.55])
	_blows = Vector2(float(blows[0]), float(blows[1]))
	_stirs = num("stirs", 14.0)
	if told.has("lights"):
		_lights = Lighting.new(_dice, int(num("lights", 0))) if num("lights", 0) > 0.0 else null
	if told.has("gusts"):
		_draw_gusts()
	_color()


## The gusts the beats send in turn, drawn once: a beat draws nothing.
func _draw_gusts() -> void:
	_vocabulary = []
	var many: Array = cfg.get("gusts", [0, 0])
	if int(many[1]) <= 0:
		return
	var like: Dictionary = cfg.get("gust",
		{"at": [0.15, 1.05], "wide": [0.1, 0.3], "push": [0.6, 2.4], "pace": [0.7, 2.2], "left": 0.72})
	var top := num("top", -0.4)
	var length := num("length", 0.8)
	for i in _dice.randi_range(int(many[0]), int(many[1])):
		var g := Breeze.Gust.new()
		var at: Array = like["at"]
		g.at.y = _dice.randf_range(top + length * float(at[0]), top + length * float(at[1]))
		g.wide = _between(like["wide"])
		g.push = _between(like["push"])
		g.pace = _between(like["pace"])
		g.way = 1.0 if _dice.randf() < float(like["left"]) else -1.0
		_vocabulary.append(g)


func _between(two: Array) -> float:
	return _dice.randf_range(float(two[0]), float(two[1]))


func _color() -> void:
	_build.hue = num("hue", 0.1)
	var mood := cfg.get("mood", null) as Scheme
	_build.back_hue = mood.opposed(_build.hue, 0.14) if mood != null else _build.hue + 0.14
	_build.sat = num("sat", 0.5)
	_build.val = num("val", 0.9)
	_build.fold_hue = num("fold_hue", 0.04)
	_build.opacity = num("opacity", 0.5)
	var light: Array = cfg.get("light", [0.3, 0.45])
	var up := float(light[1])
	_build.toward_light = Vector3(sin(float(light[0])) * cos(up), -sin(up), cos(float(light[0])) * cos(up)).normalized()
	var lit: Array = cfg.get("lit", [0.28, 0.75, 0.4])
	_build.lit = Vector3(float(lit[0]), float(lit[1]), float(lit[2]))
	var sheen: Array = cfg.get("sheen", [0.28, 0.9, 24.0])
	_build.sheen = Vector3(float(sheen[0]), float(sheen[1]), float(sheen[2]))
	_build.spot = num("spot", 0.3)
	_build.near = num("near", 0.3)
	_build.cord = flag("cord", true)
	_build.pin_val = num("pin_val", 0.2)


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	if _lights != null:
		_lights.update(f, dt)
	hear(f, dt)
	_high = _highs.now()
	# A change in the music is the wind; it is low through a steady passage, so the level keeps a little moving.
	_air.to_blow = _blows.x + _blows.y * _blows_by.now()
	_air.to_eddy = 1.0 + _stirs * _eddies_by.now()
	var gust := _strikes.rises(_strikes_at)
	if gust and not _vocabulary.is_empty() and _air.gusts.size() < Breeze.GUSTS_MOST:
		_air.send(_vocabulary[_sent % _vocabulary.size()], _gusts_by.now())
		_sent += 1
	for _i in _clock.ticks(dt):
		_sheet.step(_clock.elapsed(), _clock.dt, _air)
	if scene != null:
		var job := _job(scene.unit())
		_forge.kick(job.run, {}, scene, job)


## This frame's build: the settings shared, and what moves copied.
func _job(u: float) -> Build:
	var job := _build.like()
	job.u = u
	job.half = half
	job.places = _sheet.places.duplicate()
	job.cells = _sheet.cells
	job.tonal = tonal
	job.high = _high
	job.spots.resize(SPOTS.x * SPOTS.y)
	if _lights != null:
		job.glow = _lights.glow()
		job.turned = _lights.hue_shift() * 0.5
		for i in job.spots.size():
			job.spots[i] = _lights.at(_patch.position + _patch.size
				* Vector2(float(i % SPOTS.x) / float(SPOTS.x - 1), float(i / SPOTS.x) / float(SPOTS.y - 1)))
	return job


func draw(ci: CanvasItem, _u: float) -> void:
	_forge.submit(ci)


# ---------------------------------------------------------------------------------
# The build
# ---------------------------------------------------------------------------------

## One frame's triangles, worked out away from the main thread: it reads only its own members. Every point of the sheet is lit, a
## finer sheet is laid through them on a curve, so that a few hundred points read as cloth, and its cells are put far first.
class Build:
	extends RefCounted

	## How many to a side each cell is cut into.
	const FINER := 2
	## How far the color is taken toward the music's key, as far again as the moment is tonal.
	const TONAL := 0.35

	# The settings, the same in every build.
	var columns := 0
	var rows := 0
	var pins := PackedInt32Array()
	var top := 0.0
	var patch := Rect2()
	var hue := 0.1
	var back_hue := 0.5
	var sat := 0.5
	var val := 0.9
	var fold_hue := 0.04
	var opacity := 0.5
	var toward_light := Vector3.BACK
	var lit := Vector3.ONE
	var sheen := Vector3.ZERO
	var spot := 0.3
	var near := 0.3
	var cord := true
	var pin_val := 0.2

	# This frame's.
	var u := 1.0
	var half := Vector2.ONE
	var places := PackedVector3Array()
	var cells := PackedInt32Array()
	var tonal := Vector2.ZERO
	var high := 0.0
	var glow := 0.0
	var turned := 0.0
	var spots := PackedFloat32Array()

	var _seen := PackedVector2Array()         # the sheet's points as they are seen, and their colors
	var _lit := PackedColorArray()
	var _half_way := Vector3.BACK
	var _pts := PackedVector2Array()          # the finer sheet's
	var _cols := PackedColorArray()
	var _idx := PackedInt32Array()
	var _at := 0

	## Another with the same settings.
	func like() -> Build:
		var b := Build.new()
		b.columns = columns
		b.rows = rows
		b.pins = pins
		b.top = top
		b.patch = patch
		b.hue = hue
		b.back_hue = back_hue
		b.sat = sat
		b.val = val
		b.fold_hue = fold_hue
		b.opacity = opacity
		b.toward_light = toward_light
		b.lit = lit
		b.sheen = sheen
		b.spot = spot
		b.near = near
		b.cord = cord
		b.pin_val = pin_val
		return b

	func run(_snapshot: Dictionary) -> Array:
		_half_way = (toward_light + Vector3.BACK).normalized()
		_seen.resize(places.size())
		_lit.resize(places.size())
		for i in places.size():
			_light(i)
			_seen[i] = Vector2(places[i].x, places[i].y) * ((1.0 + places[i].z * near) * u)
		var out := _hold()
		if not cells.is_empty():
			_refine()
			_put_cells()
			out.append({"pts": _pts, "cols": _cols, "idx": _idx})
		return out

	## What it hangs from: the cord, behind it, and the pins.
	func _hold() -> Array:
		var tb := TriBatch.new()
		if cord:
			var far := half.x * u * 1.5
			tb.line(Vector2(-far, top * u), Vector2(far, top * u), Color.from_hsv(fposmod(hue + 0.5, 1.0), 0.25, pin_val, 0.85),
				maxf(1.0, u * 0.004))
		var r := maxf(1.5, u * 0.006)
		for node in pins:
			var p := _seen[node]
			tb.quad(p + Vector2(-r, -r), p + Vector2(r, -r), p + Vector2(r, r), p + Vector2(-r, r),
				Color.from_hsv(fposmod(hue + 0.5, 1.0), 0.3, pin_val * 1.6, 0.9))
		return tb.take_chunks()

	func _light(i: int) -> void:
		var r := i / columns
		var c := i % columns
		var across := places[r * columns + mini(c + 1, columns - 1)] - places[r * columns + maxi(c - 1, 0)]
		var down := places[mini(r + 1, rows - 1) * columns + c] - places[maxi(r - 1, 0) * columns + c]
		var out := across.cross(down)
		out = out.normalized() if out.length() > 1e-9 else Vector3.BACK
		# A thin sheet has no outside: it is lit on the side that is seen, which colors it.
		var back := out.z < 0.0
		if back:
			out = -out
		var faces := out.dot(toward_light)
		var shine := pow(maxf(0.0, out.dot(_half_way)), sheen.z) * (sheen.x + sheen.y * high)
		var bright := _spot_at(places[i]) * spot
		var v := val * (lit.x + lit.y * maxf(0.0, faces) + lit.z * maxf(0.0, -faces)) + shine + bright * 0.5 + glow * 0.10
		var h := hue + fold_hue * (1.0 - out.z) + turned
		if back:
			h = back_hue
			v *= 0.78
		var off := tonal.x - h
		h = fposmod(h + (off - roundf(off)) * TONAL * tonal.y, 1.0)
		_lit[i] = Color.from_hsv(h, clampf(sat * (1.0 - 0.45 * shine) - 0.10 * bright, 0.0, 1.0), clampf(v, 0.0, 1.0),
			clampf(opacity * (0.72 + 0.55 * (1.0 - out.z)), 0.04, 0.96))

	## How bright the passing lights are at [param p].
	func _spot_at(p: Vector3) -> float:
		var x := clampf((p.x - patch.position.x) / patch.size.x, 0.0, 1.0) * float(SPOTS.x - 1)
		var y := clampf((p.y - patch.position.y) / patch.size.y, 0.0, 1.0) * float(SPOTS.y - 1)
		var i := mini(int(x), SPOTS.x - 2)
		var j := mini(int(y), SPOTS.y - 2)
		var k := j * SPOTS.x + i
		return lerpf(lerpf(spots[k], spots[k + 1], x - float(i)), lerpf(spots[k + SPOTS.x], spots[k + SPOTS.x + 1], x - float(i)),
			y - float(j))

	## The finer sheet: its points on a curve through the sheet's own, first along each row and then down, and its colors straight
	## between theirs, which a curve would carry past white at a fold.
	func _refine() -> void:
		var wide := (columns - 1) * FINER + 1
		var along := PackedVector2Array()
		var along_col := PackedColorArray()
		for r in rows:
			var at := r * columns
			for x in wide:
				var c := mini(x / FINER, columns - 2)
				var t := float(x - c * FINER) / float(FINER)
				along.append(_seen[at + c].cubic_interpolate(_seen[at + c + 1], _seen[at + maxi(c - 1, 0)],
					_seen[at + mini(c + 2, columns - 1)], t))
				along_col.append(_lit[at + c].lerp(_lit[at + c + 1], t))
		for y in (rows - 1) * FINER + 1:
			var r := mini(y / FINER, rows - 2)
			var t := float(y - r * FINER) / float(FINER)
			var over := maxi(r - 1, 0) * wide
			var under := mini(r + 2, rows - 1) * wide
			var at := r * wide
			for x in wide:
				_pts.append(along[at + x].cubic_interpolate(along[at + wide + x], along[over + x], along[under + x], t))
				_cols.append(along_col[at + x].lerp(along_col[at + wide + x], t))

	func _put_cells() -> void:
		var keys := PackedInt64Array()
		var wide := columns - 1
		for cell in cells:
			var i := cell / wide * columns + cell % wide
			keys.append(Terrain.FaceList.key(-0.25
				* (places[i].z + places[i + 1].z + places[i + columns].z + places[i + columns + 1].z), cell))
		keys.sort()
		var fine := wide * FINER + 1
		_idx.resize(cells.size() * FINER * FINER * 6)
		for key in keys:
			var cell := Terrain.FaceList.place(key)
			for j in FINER:
				for i in FINER:
					var a := (cell / wide * FINER + j) * fine + cell % wide * FINER + i
					_put(a, a + 1, a + fine + 1)
					_put(a, a + fine + 1, a + fine)

	func _put(a: int, b: int, c: int) -> void:
		_idx[_at] = a
		_idx[_at + 1] = b
		_idx[_at + 2] = c
		_at += 3

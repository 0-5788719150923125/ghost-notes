extends Layer.Base

## isolines - a field read from above and drawn as its lines of equal height ([constant Layer.REGISTRY] names it by path).
##
## A [Field] is sampled over a window a little wider than the frame, and [Contour] draws a line wherever it passes a level, every
## few levels a heavier one. The levels are solved once from the field's own range and never move. The music's key inks one of
## the heavier lines, which climbs or descends a line at a time after it. What else there is, each nothing unless told:
##
##   hatching   a ruling over the band above the inked line, its ink darker as the music moves
##   `sunk`     the ground below a level filled
##   `uplift`, `drift`   the field itself moving, unevenly everywhere: waves that raise it and waves that displace it
##   `places`   the window traveling to another place in a ring of them, when the music changes or it has stood long enough
##   `paper`    a ground of its own, and with a `margin` a frame on it: ticks along its edges, a scale bar, a clean border
##   `sweep` a line crossing the window and returning; `marks` planted at the summit nearest it on a beat, each with a leader to
##              a label in an invented script (`signs`, [GlyphSet]), and cleared when the line comes round again
##
## A REDRAWING MUST NOT BE SEEN. The lines are built a few times a second off the app's thread ([FrameForge]), so: the window is
## snapped to its own sampling lattice and what is drawn is only moved between builds; the hatching's pitch never changes and
## its rules belong to the ground ([method Contour.hatch]); how far the field may move between two builds is a budget in levels
## (`uplift_step`) and in widths (`drift_step`); and the key and the flux are eased over seconds, for what they color is in the
## build. Nothing is drawn from the dice on an audio event.
##
## It is made of the scene's own dice, and a declaration whose other draws come between its parts tells them in turn (`tell`):
## the field is drawn as `land` is told, its erosion as `eroded` is, and so the labels' script (`signs`), the window's `places`,
## the `uplift` and the `drift`. A field never told is drawn from the layer's own stream.
##
## A declaration sets `tonal` as the show plays (`live`): the music's key, its hue and how tonal.
##
## Test: tests/layers/isolines_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"strikes": {"label": "Strikes", "type": "data", "moves": true, "default": {"signal": "beat"},
		"blurb": "What strikes it: each time it rises past `strikes_at`."},
	"strikes_at": {"label": "Strikes at", "type": "number", "default": 0.55, "blurb": "How loud a strike is."},
	"moves_on": {"label": "Moves on", "type": "data", "moves": true, "default": {"signal": "movement"},
		"blurb": "What moves it on, each time it rises past its mark."},
	"stirs_by": {"label": "Stirred by", "type": "data", "moves": true, "default": {"signal": "flux"},
		"blurb": "What fills in its hatching, eased."},
	"fine_by": {"label": "Finer by", "type": "data", "moves": true,
		"default": {"signal": "high", "times": 2.2, "min": 0.0, "max": 1.0},
		"blurb": "What brings its fine lines out."},
	"land": {"label": "Land", "type": "text", "default": null,
		"blurb": "The field read, a kind of Field: fbm (rolling), ridged (a chain of crests), billow (dunes) or cells (a plateau of scarps). Unset, fbm."},
	"octaves": {"label": "Octaves", "type": "whole", "min": 1, "max": 8, "default": 4,
		"blurb": "How many sizes of detail the field has, each finer than the last."},
	"grain": {"label": "Grain", "type": "number", "min": 0.1, "max": 10.0, "default": 2.0,
		"blurb": "How fine its features are: higher has more of them in the same stretch."},
	"eroded": {"label": "Eroded", "type": "fraction", "default": 0.0,
		"blurb": "How far the field is warped by another, which makes it look worn. Above 0 it costs three times as much to read."},
	"span": {"label": "Span", "type": "number", "min": 0.1, "max": 10.0, "default": 2.0,
		"blurb": "How wide a stretch of the field the frame's shorter side shows."},
	"samples": {"label": "Samples across", "type": "whole", "min": 24, "max": 256, "default": 128,
		"blurb": "How many places across its longer side the field is read at; more draws finer turns, and costs more."},
	"levels": {"label": "Levels", "type": "whole", "min": 1, "max": 60, "default": 14,
		"blurb": "How many heights a line is drawn at, spread evenly over the field's range."},
	"index_every": {"label": "Heavier lines", "type": "whole", "min": 1, "max": 20, "default": 5,
		"blurb": "How many levels apart the heavier lines are."},
	"index_phase": {"label": "First heavier line", "type": "whole", "min": 0, "max": 19, "default": 0,
		"blurb": "How many levels the count of heavier lines is already along at the lowest."},
	"width": {"label": "Line width", "type": "number", "min": 0.2, "max": 12.0, "default": 1.1,
		"blurb": "How thick a line is, in pixels."},
	"index_width": {"label": "Heavier width", "type": "number", "min": 0.2, "max": 12.0, "default": 2.4,
		"blurb": "How thick a heavier line is, in pixels."},
	"pick_width": {"label": "Inked width", "type": "number", "min": 0.0, "max": 12.0, "default": 3.2,
		"blurb": "How thick the heavier line the music's key inks is, in pixels; 0 inks none."},
	"rounds": {"label": "Smoothing", "type": "whole", "min": 0, "max": 4, "default": 2,
		"blurb": "How many times the corners of the lines are cut."},
	"every": {"label": "Redrawn every", "type": "seconds", "default": 0.5,
		"blurb": "How long between one drawing of the lines and the next."},
	"ink": {"label": "Ink", "type": "list", "default": [0.08, 0.3, 0.16],
		"blurb": "The lines' color, [hue, saturation, brightness] from 0 to 1."},
	"light_ink": {"label": "Light ink", "type": "toggle", "default": false,
		"blurb": "Whether the ink is lighter than its ground, as on a blueprint: the inked line and the sunk ground are then bright too."},
	"mood": {"label": "Mood", "type": "data", "default": null,
		"blurb": "The scene's mood (a Scheme), whose second hue the inked line, the sunk ground and the second printing take. Unset, hues that stand off from the ink's."},
	"paper": {"label": "Paper", "type": "list", "default": [],
		"blurb": "A flat ground of its own, [hue, saturation, brightness]; empty, the lines lie over what is behind them, and no border covers them."},
	"tint": {"label": "Paper tint", "type": "fraction", "default": 0.0,
		"blurb": "How far the paper's hue is taken toward the music's key."},
	"plate": {"label": "Second printing", "type": "number", "min": 0.0, "max": 10.0, "default": 0.0,
		"blurb": "How far out of register the heavier lines are printed a second time in another color, in pixels; 0 not at all."},
	"hatch": {"label": "Hatch spacing", "type": "number", "min": 0.0, "max": 60.0, "default": 0.0,
		"blurb": "How far apart the rules of the band above the inked line are, in pixels; 0 for none."},
	"hatch_angle": {"label": "Hatch angle", "type": "angle", "default": 45.0,
		"blurb": "Which way the rules run."},
	"sunk": {"label": "Sunk", "type": "fraction", "default": 0.0,
		"blurb": "How far up the field's range the ground lies under water; 0 for dry."},
	"uplift": {"label": "Uplift", "type": "whole", "min": 0, "max": 16, "default": 0,
		"blurb": "How many waves raise and sink the field as it plays, so rings open and close; 0 holds it still."},
	"uplift_secs": {"label": "Uplift time", "type": "number", "min": 1.0, "max": 600.0, "default": 90.0, "suffix": " s",
		"blurb": "How long one of those waves as long as the frame takes to pass, in seconds; a shorter one is quicker."},
	"uplift_step": {"label": "Uplift step", "type": "fraction", "default": 0.03,
		"blurb": "The most the field may rise between two drawings, in levels: above about 0.05 the lines are seen to jump."},
	"drift": {"label": "Drift", "type": "whole", "min": 0, "max": 16, "default": 0,
		"blurb": "How many waves push the field about sideways, so its ridges wander and its lines crowd; 0 for none."},
	"drift_secs": {"label": "Drift time", "type": "number", "min": 1.0, "max": 600.0, "default": 70.0, "suffix": " s",
		"blurb": "How long one of those waves as long as the frame takes to pass, in seconds."},
	"drift_step": {"label": "Drift step", "type": "number", "min": 0.0, "max": 0.02, "step": 0.0001, "default": 0.0004,
		"blurb": "The most the field may be pushed between two drawings, in widths of the window."},
	"places": {"label": "Places", "type": "count", "default": 0,
		"blurb": "How many places the window goes round, one after another; 0 keeps it where it opens."},
	"roam": {"label": "Roam", "type": "fraction", "default": 0.16,
		"blurb": "How far from the middle those places may be, in widths of the window."},
	"move_at": {"label": "Move at", "type": "fraction", "default": 0.35,
		"blurb": "How great a change in the music sends the window to the next place."},
	"move_secs": {"label": "Move time", "type": "seconds", "default": 22.0,
		"blurb": "How long it takes to get there."},
	"move_gap": {"label": "Longest stay", "type": "number", "min": 1.0, "max": 600.0, "default": 55.0, "suffix": " s",
		"blurb": "The longest it stays at one place, whatever the music does, in seconds."},
	"margin": {"label": "Margin", "type": "number", "min": 0.0, "max": 0.4, "default": 0.0,
		"blurb": "How wide the clean border of paper round the window is, in units of the frame's shorter side, its edge ruled; 0 for no frame."},
	"ticks": {"label": "Ticks", "type": "count", "default": 0,
		"blurb": "How many divisions are ticked along the frame's top and bottom, and as far apart down its sides; 0 for none."},
	"tick_every": {"label": "Longer ticks", "type": "whole", "min": 1, "max": 20, "default": 5,
		"blurb": "How many ticks apart the longer ones are."},
	"bar": {"label": "Scale bar", "type": "fraction", "default": 0.0,
		"blurb": "How long the scale bar in the frame's corner is, as a share of its width; 0 for none."},
	"bar_cells": {"label": "Bar cells", "type": "whole", "min": 1, "max": 20, "default": 4,
		"blurb": "How many cells the scale bar is divided into."},
	"fine_ink": {"label": "Fine print", "type": "list", "default": [0.35, 0.75],
		"blurb": "How solid the ticks, the bar, the marks and their labels are, in a dull passage and in a bright one."},
	"sweep": {"label": "Sweep", "type": "number", "min": 0.0, "max": 256.0, "default": 0.0,
		"blurb": "How many beats a line takes to cross the window, again and again; 0 for no line."},
	"sweep_trail": {"label": "Sweep trail", "type": "fraction", "default": 0.1,
		"blurb": "How far the wash behind that line reaches, as a share of the window's width."},
	"marks": {"label": "Marks", "type": "count", "default": 0,
		"blurb": "How many summits may be marked at once, one planted a beat; 0 for none."},
	"mark_size": {"label": "Mark size", "type": "fraction", "default": 0.01,
		"blurb": "How far a mark's cross reaches, in units of the frame's shorter side."},
	"leader": {"label": "Leader", "type": "fraction", "default": 0.03,
		"blurb": "How long the slanted line from a mark to its label is, in units of the frame's shorter side."},
	"shelf": {"label": "Shelf", "type": "fraction", "default": 0.028,
		"blurb": "How long the level line under the label is, in units of the frame's shorter side."},
	"signs": {"label": "Signs", "type": "whole", "min": 0, "max": 60, "default": 0,
		"blurb": "How many characters the invented script of its labels has; 0 for no labels."},
	"sign_advance": {"label": "Sign width", "type": "fraction", "default": 0.015,
		"blurb": "How far apart a label's characters are, in units of the frame's shorter side."},
	"sign_aspect": {"label": "Sign height", "type": "number", "min": 0.5, "max": 4.0, "default": 1.4,
		"blurb": "How tall they are for how far apart they are."},
	"sign_weight": {"label": "Sign weight", "type": "number", "min": 0.2, "max": 12.0, "default": 1.5,
		"blurb": "How thick their strokes are, in pixels of a frame 1080 high."},
}

## The land untold.
const LAND := "fbm"
## How far past the frame the sampled window extends, for the camera's drift.
const SHEET := 1.22
## The hatching's march, in grid cells ([method Contour.hatch]).
const HATCH_MARCH := 0.5
## Simplify tolerance in pixels, after smoothing; a third of a pixel is below what a line's feather can show.
const SIMPLIFY_PX := 0.35
## Seconds for the key and the flux to close most of the way onto a new value: the inked line's color is in the build, so a key
## that moved faster would be seen to step.
const EASE_SECS := 4.0
## Heavier lines a second the inked one may travel: slow, so a passing chord never completes the trip.
const PICK_RATE := 0.25
## The most summits that may be marked.
const MOST_SITES := 48
## The lengths of the waves that raise the field and of those that push it, shortest and longest, in widths of the window. The
## second are shorter, so they shear it.
const UPLIFT_LONG := Vector2(0.34, 1.55)
const DRIFT_LONG := Vector2(0.26, 0.80)


## A summit of the field: where, in widths of the window from the field's middle; its height; its label.
class Site:
	extends RefCounted
	var at := Vector2.ZERO
	var height := 0.0
	var name := PackedInt32Array()

	static func higher(a: Site, b: Site) -> bool:
		return a.height > b.height


## A summit marked: which, for how long, and whether its leader rises (-1) or falls (1).
class Mark:
	extends RefCounted
	var site := 0
	var age := 0.0
	var side := 1.0


## A label to write: where its baseline starts, what it says, its ink.
class Tag:
	extends RefCounted
	var at := Vector2.ZERO
	var says := PackedInt32Array()
	var col := Color.BLACK


## Traveling waves over the field, lengths in widths of the window, their sum a function of place and time alone: so two builds at
## one moment are one drawing, however it was reached. Flat arrays, because a build reads them off the app's thread. The weights
## are scaled so the fastest their sum can change is 1 a second: times a rate, the waves move at that rate at most.
class Waves:
	extends RefCounted
	var kx := PackedFloat32Array()      # radians a width
	var ky := PackedFloat32Array()
	var speed := PackedFloat32Array()   # radians a second, either way
	var phase := PackedFloat32Array()
	var weight := PackedFloat32Array()
	var way_x := PackedFloat32Array()   # which way each pushes, where they push
	var way_y := PackedFloat32Array()

	func size() -> int:
		return weight.size()

	## [param n] waves drawn from [param dice], [param long] the shortest and longest, one as long as the window passing in about
	## [param secs]. The longer the stronger; their times stray, so they never come round together.
	static func drawn(dice: RandomNumberGenerator, n: int, long: Vector2, secs: float) -> Waves:
		var w := Waves.new()
		var fastest := 0.0
		for i in n:
			var length := dice.randf_range(long.x, long.y)
			var heading := dice.randf_range(0.0, TAU)
			var k := TAU / maxf(0.05, length)
			w.kx.append(cos(heading) * k)
			w.ky.append(sin(heading) * k)
			var turn := TAU / maxf(6.0, secs * length * dice.randf_range(0.72, 1.38))
			w.speed.append(turn if dice.randf() < 0.5 else -turn)
			w.phase.append(dice.randf_range(0.0, TAU))
			w.weight.append(length)
			fastest += length * turn
		if fastest > 1e-9:
			for i in n:
				w.weight[i] = w.weight[i] / fastest
		return w

	## ...and each given a way to push, at any angle to the way it runs: along it, it gathers the ground; across it, it shears.
	func pushing(dice: RandomNumberGenerator) -> Waves:
		for i in size():
			var off := dice.randf_range(0.0, TAU)
			var run := Vector2(kx[i], ky[i]).normalized()
			way_x.append(run.x * cos(off) - run.y * sin(off))
			way_y.append(run.x * sin(off) + run.y * cos(off))
		return self


## The music's key now, its hue and how tonal, where a declaration sets it.
var tonal := Vector2.ZERO

var _dice: RandomNumberGenerator            # the scene's own, which what it is told is drawn from
var _field: Field
var _script: GlyphSet                       # its labels' hand; null for no labels
var _mood: Scheme
var _f := AudioFeatures.new()
var _forge := FrameForge.new()
var _sim := SimClock.new(60.0)
var _tb := TriBatch.new()
var _ink_batch := GlyphSet.Inked.new()

var _span := 2.0                            # what it is told, read for a frame
var _samples := 128
var _levels := 14
var _index_every := 5
var _index_phase := 0
var _width := 1.1
var _index_width := 2.4
var _pick_width := 3.2
var _rounds := 2
var _every := 0.5
var _ink := Vector3(0.08, 0.3, 0.16)
var _light_ink := false
var _on_paper := false
var _paper := Vector3.ZERO
var _tint := 0.0
var _plate := 0.0
var _hatch := 0.0
var _hatch_angle := 45.0
var _sunk := 0.0
var _uplift_step := 0.03
var _drift_step := 0.0004
var _move_at := 0.35
var _move_secs := 22.0
var _move_gap := 55.0
var _margin := 0.0
var _ticks := 0
var _tick_every := 5
var _bar := 0.0
var _bar_cells := 4
var _fine := Vector2(0.35, 0.75)
var _sweep_beats := 0.0
var _sweep_trail := 0.1
var _marks_most := 0
var _mark_size := 0.01
var _leader := 0.03
var _shelf := 0.028

var _low := 0.1                             # the lowest level, the step between two, and the water's: solved once from the field
var _step_up := 0.06
var _sea := 0.2
var _relief := 0.01                         # the field's mean rise across one grid cell ([member Drawing.relief])
var _surveyed := Vector2.ZERO               # the frame that was solved for; zero before
var _sites: Array[Site] = []

var _key := Vector2.ZERO                    # the key eased, as a hue and how tonal, and as a vector (a hue is circular)
var _key_vec := Vector2.ZERO
var _heard := false
var _flux := 0.0
var _pick := 0                              # the level inked, and where on the way between two heavier lines it is
var _pick_line := 0
var _pick_at := 0.0
var _picked := false

var _uplift := Waves.new()
var _drift := Waves.new()
var _clock := 0.0                           # what the waves run on
var _since := 999.0                         # seconds since the last build was asked for

var _ring := PackedVector2Array()           # the window's places, in widths of it
var _ring_at := 0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _moved := 1.0                           # how far between them, 0..1
var _stood := 0.0
var _swept := 0.0                           # where the sweep is, 0..1, and where it was a step ago
var _swept_was := 0.0
var _marks: Array[Mark] = []
var _labels: Array[Tag] = []


## What it hears ([method Layer.Base.listen]).
var _stirs_by: Layer.Heard
var _strikes: Layer.Heard
var _moves_on: Layer.Heard
var _fine_by: Layer.Heard
var _strikes_at := 0.55


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	super(seed_rng, c)
	rng.seed = rng.seed      # its own stream from the start
	_dice = seed_rng
	_settle(c)


## More settings, after its making: what each asks to be drawn is drawn now.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle(more)


func _settle(more: Dictionary) -> void:
	_stirs_by = listen("stirs_by")
	_strikes = listen("strikes")
	_moves_on = listen("moves_on")
	_fine_by = listen("fine_by")
	_strikes_at = num("strikes_at", 0.55)
	_draw_parts(more)
	_span = num("span", 2.0)
	_samples = maxi(24, int(num("samples", 128)))
	_levels = maxi(1, int(num("levels", 14)))
	_index_every = maxi(1, int(num("index_every", 5)))
	_index_phase = int(num("index_phase", 0))
	_width = num("width", 1.1)
	_index_width = num("index_width", 2.4)
	_pick_width = num("pick_width", 3.2)
	_rounds = int(num("rounds", 2))
	_every = maxf(0.05, num("every", 0.5))
	_ink = _hsv(cfg.get("ink", [0.08, 0.3, 0.16]))
	_light_ink = flag("light_ink", false)
	_mood = cfg.get("mood", null) as Scheme
	var paper: Array = cfg.get("paper", [])
	_on_paper = paper.size() >= 3
	_paper = _hsv(paper)
	_tint = num("tint", 0.0)
	_plate = num("plate", 0.0)
	_hatch = num("hatch", 0.0)
	_hatch_angle = num("hatch_angle", 45.0)
	_sunk = num("sunk", 0.0)
	_uplift_step = num("uplift_step", 0.03)
	_drift_step = num("drift_step", 0.0004)
	_move_at = num("move_at", 0.35)
	_move_secs = maxf(0.5, num("move_secs", 22.0))
	_move_gap = num("move_gap", 55.0)
	_margin = num("margin", 0.0)
	_ticks = int(num("ticks", 0))
	_tick_every = int(num("tick_every", 5))
	_bar = num("bar", 0.0)
	_bar_cells = int(num("bar_cells", 4))
	var fine: Array = cfg.get("fine_ink", [0.35, 0.75])
	_fine = Vector2(float(fine[0]), float(fine[1]))
	_sweep_beats = num("sweep", 0.0)
	_sweep_trail = num("sweep_trail", 0.1)
	_marks_most = int(num("marks", 0))
	_mark_size = num("mark_size", 0.01)
	_leader = num("leader", 0.03)
	_shelf = num("shelf", 0.028)


## What [param more] asks to be drawn from the scene's dice, in this order.
func _draw_parts(more: Dictionary) -> void:
	var grain := num("grain", 2.0)
	if more.has("land"):
		_field = Field.make(txt("land", LAND), _dice.randi(), grain, int(num("octaves", 4)))
	var eroded := num("eroded", 0.0)
	if more.has("eroded") and eroded > 0.0:
		_have_field()
		_field.warp(Field.make("fbm", _dice.randi(), grain * 0.45, 2), eroded)
	var signs := int(num("signs", 0))
	if more.has("signs") and signs > 0:
		_script = GlyphSet.new(_dice, {"advance": num("sign_advance", 0.015), "aspect": num("sign_aspect", 1.4),
			"weight": num("sign_weight", 1.5), "count": signs})
	var places := int(num("places", 0))
	if more.has("places") and places > 0:
		# Places and not steps from one to the next, so the window wanders within a bound and the summits found once stay good.
		var roam := num("roam", 0.16)
		_ring.clear()
		for i in places:
			_ring.append(Vector2(_dice.randf_range(-roam, roam), _dice.randf_range(-roam, roam)))
		_from = _ring[0]
		_to = _ring[0]
	if more.has("uplift"):
		_uplift = Waves.drawn(_dice, int(num("uplift", 0)), UPLIFT_LONG, num("uplift_secs", 90.0))
	if more.has("drift"):
		_drift = Waves.drawn(_dice, int(num("drift", 0)), DRIFT_LONG, num("drift_secs", 70.0)).pushing(_dice)


func _have_field() -> void:
	if _field == null:
		_field = Field.make(txt("land", LAND), rng.randi(), num("grain", 2.0), int(num("octaves", 4)))


static func _hsv(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2])) if v.size() >= 3 else Vector3.ZERO


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	_f = f
	if scene == null or scene.size.x < 4.0:
		return
	if _surveyed.distance_to(scene.size) >= 8.0:
		_survey()
	hear(f, dt)
	if not _heard:
		_heard = true
		_key = tonal
		_key_vec = Vector2(cos(tonal.x * TAU), sin(tonal.x * TAU)) * tonal.y
		_flux = _stirs_by.now()
	# Events, not integration: an edge stays one edge however many times the Director substeps.
	if _strikes.rises(_strikes_at):
		_plant()
	if _moves_on.rises(_move_at):
		_move_on()
	for _i in _sim.ticks(dt):
		_step(_sim.dt)


## Everything that integrates time runs on the fixed clock: the Director substeps, warms and fast-forwards.
func _step(dt: float) -> void:
	_ease_heard(dt)
	_climb(dt)
	if _moved < 1.0:
		_moved = minf(1.0, _moved + dt / _move_secs)
		_stood = 0.0
	else:
		_stood += dt
		if _stood >= _move_gap:
			_move_on()
	_clock += dt
	if _sweep_beats > 0.0:
		_swept_was = _swept
		_swept = fposmod(_swept + dt / maxf(2.0, clampf(_f.beat_period, 0.25, 1.6) * _sweep_beats), 1.0)
	_age(dt)
	_since += dt
	if _since >= _every:
		_since = 0.0
		var next := _next()
		_forge.kick(next.run, {}, scene, next)


func _ease_heard(dt: float) -> void:
	var k := 1.0 - exp(-dt / EASE_SECS)
	# On the wheel: a key with no answer shrinks toward the middle instead of racing round the rim.
	_key_vec = _key_vec.lerp(Vector2(cos(tonal.x * TAU), sin(tonal.x * TAU)) * tonal.y, k)
	if _key_vec.length() > 0.0001:
		_key = Vector2(fposmod(_key_vec.angle() / TAU, 1.0), clampf(_key_vec.length(), 0.0, 1.0))
	else:
		_key = Vector2(_key.x, 0.0)
	_flux = lerpf(_flux, _stirs_by.now(), k)


# ---------------------------------------------------------------------------
# The field: its levels, its summits and where the window is over it
# ---------------------------------------------------------------------------

## Read the field coarsely over all the window may reach and take what then never changes: the levels and the summits. Here and
## not at the making, because both need the frame's shape.
func _survey() -> void:
	_surveyed = scene.size
	_have_field()
	_sites.clear()
	_marks.clear()
	var across := _across()
	var reach := 1.20
	var nx := 56
	var ny := 36
	var h := PackedFloat32Array()
	h.resize(nx * ny)
	var least := 1.0
	var most := 0.0
	for y in ny:
		var qy := (float(y) / float(ny - 1) - 0.5) * 2.0 * reach * across.y
		for x in nx:
			var qx := (float(x) / float(nx - 1) - 0.5) * 2.0 * reach * across.x
			var v := _field.at(Vector2(qx, qy))
			h[y * nx + x] = v
			least = minf(least, v)
			most = maxf(most, v)
	# A little inside what was found, so the lowest and highest levels are more than specks.
	var pad := (most - least) * 0.06
	var lo := least + pad
	var hi := maxf(lo + 0.02, most - pad)
	_step_up = (hi - lo) / float(_levels + 1)
	_low = lo + _step_up
	_sea = lo + _sunk * (hi - lo)
	_measure_relief(across)
	var found: Array[Site] = []
	for y in range(1, ny - 1):
		for x in range(1, nx - 1):
			var v := h[y * nx + x]
			if v < lo + (hi - lo) * 0.45 or not _tops(h, nx, x, y):
				continue
			var site := Site.new()
			site.at = Vector2(float(x) / float(nx - 1) - 0.5, float(y) / float(ny - 1) - 0.5) * 2.0 * reach
			site.height = v
			found.append(site)
	found.sort_custom(Site.higher)
	for i in mini(found.size(), MOST_SITES):
		# Named once, so a summit carries the same two characters every time.
		for k in 2:
			found[i].name.append(rng.randi() % maxi(1, _script.count() if _script != null else 1))
		_sites.append(found[i])


## Whether the sample at [param x], [param y] stands over the eight round it.
static func _tops(h: PackedFloat32Array, nx: int, x: int, y: int) -> bool:
	var v := h[y * nx + x]
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if (dx != 0 or dy != 0) and h[(y + dy) * nx + x + dx] >= v:
				return false
	return true


## The field's mean rise across one grid cell, over sixteen patches at the window's own pitch (relief is a fractal): the same rise
## that is nothing on a scarp sends a line across a basin, so the uplift is held against it. Measured once: a limit that changed
## with the window would stir every sample.
func _measure_relief(across: Vector2) -> void:
	var cell := across.x / float(_samples - 1)
	var n := 10
	var h := PackedFloat32Array()
	h.resize(n * n)
	var sum := 0.0
	var count := 0
	for py in 4:
		for px in 4:
			var o := Vector2(float(px) - 1.5, float(py) - 1.5) * 0.62 * across
			for y in n:
				for x in n:
					h[y * n + x] = _field.at(o + Vector2(float(x) - 4.5, float(y) - 4.5) * cell)
			for y in range(1, n - 1):
				for x in range(1, n - 1):
					var i := y * n + x
					sum += Vector2((h[i + 1] - h[i - 1]) * 0.5, (h[i + n] - h[i - n]) * 0.5).length()
					count += 1
	_relief = maxf(1e-6, sum / float(maxi(1, count)))


## The window's extent in the field's own units.
func _across() -> Vector2:
	return scene.size * (SHEET * _span / maxf(1.0, scene.unit()))


## Where the window is, in widths of it.
func _window() -> Vector2:
	return _from.lerp(_to, _moved * _moved * (3.0 - 2.0 * _moved))


## Set off for the next place; a change that comes on the way is let go by.
func _move_on() -> void:
	if _moved < 1.0 or _ring.is_empty():
		return
	_from = _to
	_ring_at = (_ring_at + 1) % _ring.size()
	_to = _ring[_ring_at]
	_moved = 0.0
	_stood = 0.0


func _site_pos(i: int) -> Vector2:
	return (_sites[i].at - _window()) * scene.size * SHEET


# ---------------------------------------------------------------------------
# The music: which line is inked, and the marks
# ---------------------------------------------------------------------------

## The key picks a height and the ink goes there a heavier line at a time: picked afresh, every ring at that height would light at
## once, and a hue is circular where heights are not.
func _climb(dt: float) -> void:
	var first := posmod(-_index_phase, _index_every)
	var n := (_levels - first + _index_every - 1) / _index_every
	if n <= 0:
		_pick = _levels / 2
		return
	var target := clampf((_key.x if _key.y > 0.02 else 0.5) * float(n), 0.0, float(n - 1))
	if _picked:
		_pick_at = move_toward(_pick_at, target, PICK_RATE * dt)
	else:
		_pick_at = target
		_pick_line = clampi(int(round(target)), 0, n - 1)
		_picked = true
	# Past three quarters of the way to the next, never at a half: a target that alternates would flip it at every crossing.
	if absf(_pick_at - float(_pick_line)) > 0.75:
		_pick_line = clampi(_pick_line + (1 if _pick_at > float(_pick_line) else -1), 0, n - 1)
	_pick = first + _pick_line * _index_every


## Mark the summit nearest the sweep that has none.
func _plant() -> void:
	if _sites.is_empty() or _marks_most <= 0:
		return
	var frame := _frame()
	var at := lerpf(-frame.x, frame.x, _swept)
	var best := -1
	var near := INF
	for i in _sites.size():
		var p := _site_pos(i)
		if absf(p.x) > frame.x * 0.92 or absf(p.y) > frame.y * 0.86 or _marked(i):
			continue
		if absf(p.x - at) < near:
			near = absf(p.x - at)
			best = i
	if best < 0:
		return
	var m := Mark.new()
	m.site = best
	# The leader leaves on the side with more room, so a label never runs off.
	m.side = -1.0 if _site_pos(best).y > 0.0 else 1.0
	_marks.append(m)
	while _marks.size() > _marks_most:
		_marks.remove_at(0)


func _marked(site: int) -> bool:
	for m in _marks:
		if m.site == site:
			return true
	return false


## Marks come in behind the sweep and go when it returns, or when the window leaves them.
func _age(dt: float) -> void:
	var frame := _frame()
	for i in range(_marks.size() - 1, -1, -1):
		var m := _marks[i]
		m.age += dt
		var p := _site_pos(m.site)
		var x := clampf((p.x + frame.x) / maxf(1.0, frame.x * 2.0), 0.0, 1.0)
		var crossed := false
		if _sweep_beats > 0.0:
			crossed = x > _swept_was and x <= _swept if _swept >= _swept_was else x > _swept_was or x <= _swept
		# The age keeps a mark planted on the line from being cleared by the pass that planted it.
		if (crossed and m.age > 0.75) or absf(p.x) > frame.x or absf(p.y) > frame.y:
			_marks.remove_at(i)


# ---------------------------------------------------------------------------
# Color
# ---------------------------------------------------------------------------

## The paper, by the shift [method Layer.ground] makes, so a border laid over the lines is the ground's own color.
func _paper_color() -> Color:
	return Color.from_hsv(GhostScene.blend_hue(_paper.x, _key.x, clampf(_tint * _key.y, 0.0, 1.0) * 0.5), _paper.y, _paper.z)


func _ink_color(a: float) -> Color:
	return Color.from_hsv(fposmod(_ink.x, 1.0), _ink.y, _ink.z, clampf(a, 0.0, 1.0))


## A hue at least [param apart] from the ink's, the mood's second where that is.
func _apart(apart: float) -> float:
	return _mood.opposed(_ink.x, apart) if _mood != null else fposmod(_ink.x + apart, 1.0)


func _pick_color() -> Color:
	var h := _apart(0.22)
	var d := _key.x - h
	h = fposmod(h + (d - round(d)) * _key.y * 0.5, 1.0)
	if _light_ink:
		return Color.from_hsv(h, clampf(_ink.y + 0.35, 0.0, 1.0), 1.0, 0.80)
	return Color.from_hsv(h, clampf(_ink.y + 0.40, 0.0, 1.0), clampf(_ink.z + 0.28, 0.0, 0.8), 0.80)


func _water_color() -> Color:
	var h := _apart(0.26)
	if _light_ink:
		return Color.from_hsv(h, clampf(_paper.y * 0.6, 0.0, 1.0), clampf(_paper.z + 0.12, 0.0, 1.0), 0.45)
	return Color.from_hsv(h, clampf(_ink.y * 0.9 + 0.10, 0.0, 1.0), 0.90, 0.36)


func _plate_color() -> Color:
	var h := _apart(0.30)
	var c := _mood.color(h, 0.9, 1.0) if _mood != null else Color.from_hsv(h, 0.6, 0.9)
	return Color(c.r, c.g, c.b, 0.30)


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

## Half the window's frame, in pixels.
func _frame() -> Vector2:
	var m := _margin * maxf(1.0, scene.unit())
	return (scene.size * 0.5 - Vector2(m, m)).max(Vector2(20.0, 20.0))


func draw(ci: CanvasItem, u: float) -> void:
	if _on_paper:
		Layer.ground(ci, half * u, _paper.x, _paper.y, _paper.z, _tint * _key.y, _key.x)
	if scene == null or scene.size.x < 4.0:
		return
	# An export builds here, inside the draw, and what is drawn is placed against the window of the build on show.
	_forge.flush()
	var base := scene.view.matrix(scene.size)
	var shown := _forge.packet_source() as Drawing
	var off := (_window() - shown.window) * scene.size * SHEET if shown != null else Vector2.ZERO
	if off != Vector2.ZERO:
		ci.draw_set_transform_matrix(base * Transform2D(0.0, -off))
	_forge.submit(ci)
	if off != Vector2.ZERO:
		ci.draw_set_transform_matrix(base)
	_fine_print(ci, maxf(1.0, u))


## All that is drawn every frame over the lines: the sweep, the border and its frame, the marks, their labels.
func _fine_print(ci: CanvasItem, u: float) -> void:
	_labels.clear()
	var frame := _frame()
	var a := lerpf(_fine.x, _fine.y, _fine_by.now())
	if _sweep_beats > 0.0:
		_draw_sweep(frame)
	if _margin > 0.0:
		_draw_frame(frame, u, a)
	for m in _marks:
		_draw_mark(m, u, _ink_color(minf(1.0, a + 0.15) * clampf(m.age / 0.45, 0.0, 1.0)))
	_tb.flush(ci)
	if _script != null:
		_write(ci, u)


func _draw_sweep(frame: Vector2) -> void:
	var x := lerpf(-frame.x, frame.x, _swept)
	var col := _pick_color()
	var from := maxf(-frame.x, x - maxf(4.0, frame.x * 2.0 * _sweep_trail))
	if x > -frame.x:
		var none := Color(col.r, col.g, col.b, 0.0)
		var wash := Color(col.r, col.g, col.b, 0.10)
		_tb.quad_colored(PackedVector2Array([Vector2(from, -frame.y), Vector2(x, -frame.y), Vector2(x, frame.y),
			Vector2(from, frame.y)]),
			PackedColorArray([none, wash, wash, none]))
	_tb.line(Vector2(x, -frame.y), Vector2(x, frame.y), Color(col.r, col.g, col.b, 0.55), maxf(1.0, _index_width * 0.7), true)


func _draw_frame(frame: Vector2, u: float, a: float) -> void:
	var ink := _ink_color(a)
	var hard := _ink_color(minf(1.0, a + 0.15))
	var paper := _paper_color()
	if _on_paper:
		# The border, painted back over the lines, and past the frame as far as the camera sees.
		var o := scene.size * 0.5 * SHEET / maxf(0.001, scene.view.zoom_actual())
		_tb.quad(Vector2(-o.x, -o.y), Vector2(o.x, -o.y), Vector2(o.x, -frame.y), Vector2(-o.x, -frame.y), paper)
		_tb.quad(Vector2(-o.x, frame.y), Vector2(o.x, frame.y), Vector2(o.x, o.y), Vector2(-o.x, o.y), paper)
		_tb.quad(Vector2(-o.x, -frame.y), Vector2(-frame.x, -frame.y), Vector2(-frame.x, frame.y), Vector2(-o.x, frame.y), paper)
		_tb.quad(Vector2(frame.x, -frame.y), Vector2(o.x, -frame.y), Vector2(o.x, frame.y), Vector2(frame.x, frame.y), paper)
	Contour.box(_tb, -frame, frame, hard, _index_width * 0.8)
	var w := maxf(0.8, _width)
	if _ticks > 0:
		var down := maxi(3, int(round(float(_ticks) * scene.size.y / maxf(1.0, scene.size.x))))
		var short := u * 0.008
		var long := u * 0.016
		Contour.graticule(_tb, -frame, Vector2(frame.x, -frame.y), Vector2.UP, _ticks, short, long, _tick_every, ink, w)
		Contour.graticule(_tb, Vector2(-frame.x, frame.y), frame, Vector2.DOWN, _ticks, short, long, _tick_every, ink, w)
		Contour.graticule(_tb, -frame, Vector2(-frame.x, frame.y), Vector2.LEFT, down, short, long, _tick_every, ink, w)
		Contour.graticule(_tb, Vector2(frame.x, -frame.y), frame, Vector2.RIGHT, down, short, long, _tick_every, ink, w)
	if _bar <= 0.0:
		return
	# On a patch of paper of its own, so it reads over hatching.
	var long_bar := frame.x * 2.0 * _bar
	var tall := u * 0.010
	var at := Vector2(-frame.x + u * 0.030, frame.y - u * 0.040)
	var pad := u * 0.016
	if _on_paper:
		_tb.quad(at + Vector2(-pad, -pad * 1.6), at + Vector2(long_bar + pad, -pad * 1.6),
			at + Vector2(long_bar + pad, tall + pad), at + Vector2(-pad, tall + pad), Color(paper.r, paper.g, paper.b, 0.88))
	Contour.scale_bar(_tb, at, long_bar, _bar_cells, tall, hard, paper, w)
	if _script != null:
		_label(at + Vector2(long_bar + pad * 1.6, tall), PackedInt32Array([0, mini(1, _script.count() - 1)]), hard)


func _draw_mark(m: Mark, u: float, col: Color) -> void:
	var p := _site_pos(m.site)
	var r := _mark_size * u
	Contour.cross(_tb, p, r, r * 0.42, col, maxf(1.0, _index_width * 0.7))
	var out := 1.0 if p.x < 0.0 else -1.0
	var end := Contour.leader(_tb, p + Vector2(out * r, m.side * r * 0.3), Vector2(out, m.side * 0.85), _leader * u, _shelf * u,
		col,
		maxf(0.8, _width))
	if _script == null:
		return
	var at := end + Vector2(0.0, -u * 0.004)
	if out < 0.0:
		at.x -= _script.em * u * 2.0 / maxf(0.2, _script.aspect)
	_label(at, _sites[m.site].name, col)


func _label(at: Vector2, says: PackedInt32Array, col: Color) -> void:
	var l := Tag.new()
	l.at = at
	l.says = says
	l.col = col
	_labels.append(l)


func _write(ci: CanvasItem, u: float) -> void:
	_ink_batch.clear()
	var tall := _script.em * u
	for l in _labels:
		var x := l.at.x
		for i in l.says:
			var g := _script.glyphs[clampi(i, 0, _script.count() - 1)]
			_ink_batch.add(Transform2D(0.0, Vector2(tall, tall), 0.0, Vector2(x, l.at.y)) * g.verts, g.uvs, l.col)
			x += tall / maxf(0.2, _script.aspect)
	_ink_batch.flush(ci)


# ---------------------------------------------------------------------------
# One drawing of the lines, built off the app's thread
# ---------------------------------------------------------------------------

## The next drawing, told all it reads.
func _next() -> Drawing:
	var job := Drawing.new()
	job.field = _field
	# About square cells: a square grid over a wide frame would sample far finer down than across.
	var size := scene.size
	job.nx = _samples if size.x >= size.y else maxi(24, int(round(float(_samples) * size.x / maxf(1.0, size.y))))
	job.ny = _samples if size.x < size.y else maxi(24, int(round(float(_samples) * size.y / maxf(1.0, size.x))))
	job.half = size * 0.5 * SHEET
	job.across = _across()
	# Snapped to the lattice it is sampled on, so two drawings of a still field read the same points and differ only by a move,
	# which `draw` makes exactly. Off it, half a cell's shift wobbles every line by pixels. What is left goes into `window`.
	var cell := job.across / Vector2(float(job.nx - 1), float(job.ny - 1))
	job.off = (_window() * job.across / cell).round() * cell
	job.window = job.off / job.across
	# The waves' rates are their budgets between two drawings spread over the time between them.
	job.up.read(_uplift, job.across.x, _clock, _uplift_step * _step_up / _every)
	job.push.read(_drift, job.across.x, _clock, _drift_step * job.across.x / _every)
	job.relief = _relief
	job.low = _low
	job.step = _step_up
	job.count = _levels
	job.index_every = _index_every
	job.index_phase = _index_phase
	job.pick = _pick if _pick_width > 0.0 else -1
	job.rounds = _rounds
	var ink := _ink_color(1.0)
	job.col = Color(ink.r, ink.g, ink.b, 0.72)
	job.index_col = ink
	job.pick_col = _pick_color()
	job.width = _width
	job.index_width = _index_width
	job.pick_width = _pick_width
	job.plate = _plate
	job.plate_col = _plate_color()
	job.sunk = _sunk > 0.0
	job.sea = _sea
	job.water_col = _water_color()
	job.hatch = _hatch
	job.hatch_angle = deg_to_rad(_hatch_angle)
	# The music is in the ruling's ink and never its pitch. The flux runs 0.01 to 0.05, hence the gain.
	job.hatch_col = Color(ink.r, ink.g, ink.b, lerpf(0.22, 0.46, clampf(_flux * 12.0, 0.0, 1.0)))
	job.hatch_width = maxf(0.7, _width * 0.8)
	job.band_lo = _low + float(_pick) * _step_up
	job.band_hi = job.band_lo + float(_index_every) * _step_up
	return job


## [Waves] as one drawing reads them: in the field's own units, the clock folded into the phase, each weight times the rate.
class Still:
	extends RefCounted
	var kx := PackedFloat32Array()
	var ky := PackedFloat32Array()
	var phase := PackedFloat32Array()
	var ax := PackedFloat32Array()
	var ay := PackedFloat32Array()
	# sin and cos along each side of the grid, wave by wave: sin(a + b) parts, so a sample costs two multiplies a wave
	var _sx := PackedFloat32Array()
	var _cx := PackedFloat32Array()
	var _sy := PackedFloat32Array()
	var _cy := PackedFloat32Array()
	var _nx := 0
	var _ny := 0

	func read(w: Waves, across: float, clock: float, rate: float) -> void:
		var pushes := not w.way_x.is_empty()
		for i in w.size():
			kx.append(w.kx[i] / across)
			ky.append(w.ky[i] / across)
			phase.append(w.phase[i] + w.speed[i] * clock)
			ax.append(w.weight[i] * rate * (w.way_x[i] if pushes else 1.0))
			ay.append(w.weight[i] * rate * (w.way_y[i] if pushes else 1.0))

	func over(qx: PackedFloat32Array, qy: PackedFloat32Array) -> void:
		_nx = qx.size()
		_ny = qy.size()
		for k in kx.size():
			for q in qx:
				_sx.append(sin(kx[k] * q))
				_cx.append(cos(kx[k] * q))
			for q in qy:
				_sy.append(sin(ky[k] * q + phase[k]))
				_cy.append(cos(ky[k] * q + phase[k]))

	## The waves' sum at grid place [param x], [param y]: both ways for waves that push, else the one height twice.
	func at(x: int, y: int) -> Vector2:
		var out := Vector2.ZERO
		for k in kx.size():
			var v := _sx[k * _nx + x] * _cy[k * _ny + y] + _cx[k * _nx + x] * _sy[k * _ny + y]
			out.x += ax[k] * v
			out.y += ay[k] * v
		return out


## One drawing: the field sampled, every level's lines found, smoothed and drawn. In the order it lies: what is sunk, the
## hatching, the second printing, the lines, the heavier ones, the inked one.
class Drawing:
	extends RefCounted

	## How far the uplift may carry a line from where the still field has it, in grid cells.
	const MOST_SHIFT := 1.0
	## How far below the mean rise the limit stops tightening: without a floor every summit and basin floor would be frozen.
	const LEAST_RISE := 0.35
	## The most the uplift is strengthened where the ground is steep.
	const STEEP := 1.8

	var field: Field
	var nx := 128
	var ny := 72
	var half := Vector2.ZERO            # the window's half extent in pixels
	var across := Vector2.ONE           # its extent in the field's units, and where its middle is
	var off := Vector2.ZERO
	var window := Vector2.ZERO          # the same, in widths of it
	var up := Still.new()
	var push := Still.new()
	var relief := 0.01
	var low := 0.1
	var step := 0.06
	var count := 14
	var index_every := 5
	var index_phase := 0
	var pick := 5
	var rounds := 2
	var col := Color.BLACK
	var index_col := Color.BLACK
	var pick_col := Color.BLACK
	var width := 1.1
	var index_width := 2.4
	var pick_width := 3.2
	var plate := 0.0
	var plate_col := Color.TRANSPARENT
	var sunk := false
	var sea := 0.2
	var water_col := Color.TRANSPARENT
	var hatch := 0.0
	var hatch_angle := 0.8
	var hatch_col := Color.TRANSPARENT
	var hatch_width := 1.0
	var band_lo := 0.0
	var band_hi := 0.0

	## The drawing's triangles ([FrameForge]).
	func run(_s: Dictionary) -> Array:
		return _drawn(sample())

	## The field at the grid's places, moved as its waves have it now.
	func sample() -> PackedFloat32Array:
		var h := PackedFloat32Array()
		h.resize(nx * ny)
		var qx := PackedFloat32Array()
		var qy := PackedFloat32Array()
		for x in nx:
			qx.append((float(x) / float(nx - 1) - 0.5) * across.x + off.x)
		for y in ny:
			qy.append((float(y) / float(ny - 1) - 0.5) * across.y + off.y)
		# Pushed: the field is read a little away, by a different amount everywhere. A line goes exactly as far as its ground.
		push.over(qx, qy)
		var pushed := not push.kx.is_empty()
		for y in ny:
			for x in nx:
				var q := Vector2(qx[x], qy[y])
				h[y * nx + x] = field.at(q + push.at(x, y) if pushed else q)
		if not up.kx.is_empty():
			_raise(h, qx, qy)
		return h

	## Raised and sunk: what may open a saddle or close a ring. A line moves by the rise over the slope, so the rise is held
	## against the slope of the ground before it was raised, softly, so no seam shows; and it follows the slope at its square
	## root: held to it exactly, flat ground, where a new hill is worth seeing, would never move.
	func _raise(h: PackedFloat32Array, qx: PackedFloat32Array, qy: PackedFloat32Array) -> void:
		up.over(qx, qy)
		var by := PackedFloat32Array()
		by.resize(nx * ny)
		for y in ny:
			var row := y * nx
			var above := maxi(0, y - 1) * nx
			var below := mini(ny - 1, y + 1) * nx
			for x in nx:
				var gx := (h[row + mini(nx - 1, x + 1)] - h[row + maxi(0, x - 1)]) * 0.5
				var gy := (h[below + x] - h[above + x]) * 0.5
				var g := maxf(sqrt(gx * gx + gy * gy), LEAST_RISE * relief)
				var rise := up.at(x, y).x * minf(sqrt(g / relief), STEEP)
				var r := rise / (MOST_SHIFT * g)
				by[row + x] = rise / sqrt(1.0 + r * r)
		for i in by.size():
			h[i] += by[i]

	func _drawn(h: PackedFloat32Array) -> Array:
		var tb := TriBatch.new()
		var org := -half
		var cell := half * 2.0 / Vector2(float(nx - 1), float(ny - 1))
		var cell_px := maxf(0.5, (cell.x + cell.y) * 0.5)
		if sunk:
			Contour.fill_below(tb, h, nx, ny, sea, water_col, org, cell)
		if hatch > 0.0 and band_hi > band_lo:
			# Where the grid's corner is on the ground, in cells, which the ruling is laid out from: whole, for the window is
			# snapped.
			var land := off / (across / Vector2(float(nx - 1), float(ny - 1)))
			Contour.hatch(tb, h, nx, ny, band_lo, band_hi, hatch_angle, maxf(1.0, hatch) / cell_px, HATCH_MARCH, hatch_col,
				hatch_width,
				org, cell, land)
		var found := Contour.new().extract(h, nx, ny, low, step, count)
		for level in found:
			level.lines = Contour.simplify(Contour.smooth(level.lines, rounds), SIMPLIFY_PX / cell_px)
		if plate > 0.0:
			for k in count:
				if _heavy(k):
					Contour.stroke(tb, found[k].lines, plate_col, index_width, org + Vector2(plate, -plate * 0.6), cell, false)
		for k in count:
			if not _heavy(k):
				Contour.stroke(tb, found[k].lines, col, width, org, cell, true)
		for k in count:
			if _heavy(k) and k != pick:
				Contour.stroke(tb, found[k].lines, index_col, index_width, org, cell, true)
		if pick >= 0 and pick < count:
			Contour.stroke(tb, found[pick].lines, pick_col, pick_width, org, cell, true)
		return tb.take_chunks()

	func _heavy(k: int) -> bool:
		return (k + index_phase) % index_every == 0

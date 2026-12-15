extends Layer.Base

## binned - points in space, counted: a cloud of them turns under the eye and what is drawn is how many fall in each cell of a
## grid over the frame, the sparse cells in one hue and the dense ones in another ([constant Layer.REGISTRY] names it by path).
##
## The cloud is [Clumps]: balls and rings told as rows. It turns at a pace of its own, quicker in loud music, and a beat throws it
## round to another angle; the bass stretches it sideways and a loud beat spreads it. The count of a cell is colored by its log
## against the fullest cell's, so one dense clump leaves the rest to be seen.
##
## A cell keeps its size whatever the frame's shape: a wide frame has more of them, never larger ones, and the grid runs a little
## past every edge, since the camera moves over it. Nothing is drawn where nothing falls.
##
## The cloud is drawn from the scene's own dice when the layer is told its clumps, at its making or after (`tell`).
##
## Test: tests/layers/binned_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"turns_by": {"label": "Turns by", "type": "data", "moves": true, "default": {"signal": "energy", "times": 0.9, "plus": 0.6},
		"blurb": "How fast it turns, times its spin."},
	"strikes": {"label": "Strikes", "type": "data", "moves": true, "default": {"signal": "beat"},
		"blurb": "What strikes it: each time it rises past `strikes_at`."},
	"strikes_at": {"label": "Strikes at", "type": "number", "default": 0.6, "blurb": "How loud a strike is."},
	"snaps_by": {"label": "Snaps by", "type": "data", "moves": true, "default": {"signal": "energy", "times": 0.6, "plus": 0.4},
		"blurb": "How far a strike turns it, times its snap."},
	"spreads_by": {"label": "Spreads by", "type": "data", "moves": true,
		"default": {"mix": [{"signal": "energy", "times": 0.8}, {"signal": "beat"}], "min": 0.0, "max": 1.0},
		"blurb": "What spreads it."},
	"widens_by": {"label": "Widens by", "type": "data", "moves": true, "default": {"signal": "bass", "times": 1.6},
		"blurb": "What widens it, times its widening."},
	"lit_by": {"label": "Lit by", "type": "data", "moves": true, "default": {"signal": "energy", "times": 0.42, "plus": 0.73},
		"blurb": "How bright it is, times its brightness."},
	"points": {"label": "Points", "type": "whole", "min": 1, "max": 20000, "default": 2600,
		"blurb": "How many points are counted."},
	"clumps": {"label": "Clumps", "type": "list", "default": [],
		"blurb": "Where the points gather, in order, each a list of [name, value] with a `kind`: a ball (`size`) or a ring (`radius`, `width`, `depth`, `other`), with its `share` of the points left to it and where it stands (`at`)."},
	"stretch": {"label": "Stretch", "type": "list", "default": [1.0, 1.0, 1.0],
		"blurb": "How many times as far the cloud reaches along each of its own axes."},
	"cells": {"label": "Cells", "type": "whole", "min": 4, "max": 256, "default": 64,
		"blurb": "How finely it is counted: how many cells stand across the frame's shorter side and an eighth past it either way."},
	"reach": {"label": "Reach", "type": "number", "min": 0.1, "max": 20.0, "default": 2.4,
		"blurb": "How far from the middle those cells reach, in the cloud's own units: more shows it smaller."},
	"pose": {"label": "Pose", "type": "list", "default": [0.0, 0.0, 0.0],
		"blurb": "The angle it opens at, about each axis, in radians."},
	"spin": {"label": "Spin", "type": "list", "default": [0.0, 0.2, 0.0],
		"blurb": "How fast it turns about each axis, in radians a second."},
	"snap": {"label": "Snap", "type": "list", "default": [0.0, 0.0, 0.0],
		"blurb": "How far a beat may throw it round about each axis, in radians; a loud one throws it the whole way."},
	"widen": {"label": "Widen", "type": "number", "min": 0.0, "max": 4.0, "default": 0.5,
		"blurb": "How much wider the bass stretches it."},
	"dilate": {"label": "Dilate", "type": "number", "min": 0.0, "max": 4.0, "default": 0.25,
		"blurb": "How much larger loud music and a beat spread it."},
	"hue": {"label": "Dense hue", "type": "fraction", "default": 0.6,
		"blurb": "The hue of the fullest cells, 0 to 1 around the wheel."},
	"sparse_hue": {"label": "Sparse hue", "type": "fraction", "default": 0.75,
		"blurb": "The hue of the emptiest cells; those between walk the short way round from one to the other."},
	"sat": {"label": "Saturation", "type": "fraction", "default": 0.6,
		"blurb": "Color saturation of the sparse cells; the fullest are nearly white."},
	"bright": {"label": "Brightness", "type": "number", "min": 0.0, "max": 2.0, "default": 1.0,
		"blurb": "How bright it is all over."},
}

## How much of the frame's shorter side the cells across it cover: the grid runs past the edges.
const PAST := 1.25
## How much of a cell is laid over the next, so that no seam shows between them.
const LAP := 1.04

var _dice: RandomNumberGenerator            # the scene's own, which the cloud is drawn from
var _cloud := PackedVector3Array()
var _cells := 64
var _reach := 2.4
var _spin := Vector3.ZERO
var _snap := Vector3.ZERO
var _widen := 0.5
var _dilate := 0.25
var _hue := 0.6
var _hue_far := 0.15                        # from the dense hue to the sparse one, the short way round
var _sat := 0.6
var _bright := 1.0

var _pose := Vector3.ZERO
var _spread := 0.0                          # how far loud music spreads it now
var _wide := 1.0                            # how far the bass stretches it now
var _energy := 0.0

var _grid := PackedInt32Array()
var _across := 0                            # the grid's columns and rows
var _down := 0
var _filled := Rect2i()                     # the cells written last: the only ones to read, and to clear
var _tb := TriBatch.new()


## What it hears ([method Layer.Base.listen]).
var _lit_by: Layer.Heard
var _turns_by: Layer.Heard
var _strikes: Layer.Heard
var _snaps_by: Layer.Heard
var _spreads_by: Layer.Heard
var _widens_by: Layer.Heard
var _strikes_at := 0.6


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	super(seed_rng, c)
	rng.seed = rng.seed      # its own stream from the start
	_dice = seed_rng
	_settle(cfg)


## More settings, after its making; `clumps` draws the cloud anew.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle(more)


func _settle(told: Dictionary) -> void:
	_lit_by = listen("lit_by")
	_turns_by = listen("turns_by")
	_strikes = listen("strikes")
	_snaps_by = listen("snaps_by")
	_spreads_by = listen("spreads_by")
	_widens_by = listen("widens_by")
	_strikes_at = num("strikes_at", 0.6)
	_cells = maxi(1, int(num("cells", 64)))
	_reach = maxf(0.001, num("reach", 2.4))
	_spin = _three(cfg.get("spin", [0.0, 0.2, 0.0]))
	_snap = _three(cfg.get("snap", [0.0, 0.0, 0.0]))
	_widen = num("widen", 0.5)
	_dilate = num("dilate", 0.25)
	_hue = num("hue", 0.6)
	_hue_far = fposmod(num("sparse_hue", 0.75) - _hue + 0.5, 1.0) - 0.5
	_sat = num("sat", 0.6)
	_bright = num("bright", 1.0)
	if told.has("pose"):
		_pose = _three(cfg.get("pose", [0.0, 0.0, 0.0]))
	if told.has("clumps"):
		var clumps: Array[Clumps.Clump] = []
		for said: Array in cfg.get("clumps", []):
			var row := {}
			for pair: Array in said:
				row[String(pair[0])] = pair[1]
			clumps.append(Clumps.of(row))
		_cloud = Clumps.cloud(clumps, int(num("points", 2600)), _three(cfg.get("stretch", [1.0, 1.0, 1.0])), _dice)


static func _three(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	hear(f, dt)
	_energy = _lit_by.now()
	_pose += _spin * dt * _turns_by.now()
	if _strikes.rises(_strikes_at):
		_pose += Vector3(rng.randf_range(-_snap.x, _snap.x), rng.randf_range(-_snap.y, _snap.y),
			rng.randf_range(-_snap.z, _snap.z)) \
			* _snaps_by.now()
	var loud := Nonlinear.apply("spike", _spreads_by.now(), 2.0)
	_spread = lerpf(_spread, loud, 1.0 - exp(-4.0 * dt))
	_wide = lerpf(_wide, 1.0 + _widen * Nonlinear.apply("tanh", _widens_by.now(), 1.0), 1.0 - exp(-3.0 * dt))


## Count the cloud, as it is posed now, into cells over a frame of [param size]; how many the fullest holds, 0 where none fell in.
func count(size: Vector2) -> int:
	var cell := _cell_of(size)
	var across := maxi(2, ceili(size.x * PAST / cell))
	var down := maxi(2, ceili(size.y * PAST / cell))
	if across != _across or down != _down:
		_across = across
		_down = down
		_grid.resize(across * down)
		_grid.fill(0)
	else:
		for y in range(_filled.position.y, _filled.end.y):
			for i in range(y * across + _filled.position.x, y * across + _filled.end.x):
				_grid[i] = 0
	var per := 2.0 * _reach / float(_cells)
	var grown := 1.0 + _dilate * _spread
	var turned := Basis.from_euler(_pose) * Basis.from_scale(Vector3(_wide * grown, grown, grown) / per)
	var middle := Vector3(float(across) * 0.5, float(down) * 0.5, 0.0)
	var least := Vector2i(across, down)
	var most := Vector2i(-1, -1)
	var fullest := 0
	for p in Transform3D(turned, middle) * _cloud:
		# (floored: cut toward zero, a point just off the left or the top would be counted in the first cell)
		var x := floori(p.x)
		var y := floori(p.y)
		if x < 0 or x >= across or y < 0 or y >= down:
			continue
		var i := y * across + x
		_grid[i] += 1
		fullest = maxi(fullest, _grid[i])
		least = Vector2i(mini(least.x, x), mini(least.y, y))
		most = Vector2i(maxi(most.x, x), maxi(most.y, y))
	_filled = Rect2i(least, most - least + Vector2i.ONE) if fullest > 0 else Rect2i()
	return fullest


## A cell's side on a frame of [param size], in pixels.
func _cell_of(size: Vector2) -> float:
	return maxf(1.0, minf(size.x, size.y)) * PAST / float(_cells)


func draw(ci: CanvasItem, _u: float) -> void:
	if scene == null or _cloud.is_empty():
		return
	var fullest := count(scene.size)
	if fullest == 0:
		return
	var side := _cell_of(scene.size)
	var top := -float(_down) * side * 0.5
	var left := -float(_across) * side * 0.5
	var tones := PackedColorArray()           # a cell's color, by how many fell in it
	tones.resize(fullest + 1)
	for k in range(1, fullest + 1):
		tones[k] = _tone(log(1.0 + float(k)) / log(1.0 + float(fullest)))
	var lap := side * LAP
	for y in range(_filled.position.y, _filled.end.y):
		for x in range(_filled.position.x, _filled.end.x):
			var k := _grid[y * _across + x]
			if k == 0:
				continue
			var a := Vector2(left + float(x) * side, top + float(y) * side)
			_tb.quad(a, a + Vector2(lap, 0.0), a + Vector2(lap, lap), a + Vector2(0.0, lap), tones[k])
	_tb.flush(ci)


## The color of a cell as full as [param full], the log of its count for the fullest one's.
func _tone(full: float) -> Color:
	return Color.from_hsv(fposmod(_hue + _hue_far * (1.0 - full), 1.0),
		lerpf(clampf(_sat * 1.2, 0.0, 1.0), _sat * 0.15, full),
		clampf(clampf(0.10 + 1.15 * full, 0.0, 1.0) * _energy * _bright, 0.0, 1.0),
		clampf(0.14 + 0.95 * full, 0.0, 1.0))

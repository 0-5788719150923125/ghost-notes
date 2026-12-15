extends Layer.Base

## tiling - a few shapes copied over the whole plane by a symmetry ([constant Layer.REGISTRY] names it by path).
##
## The shapes are drawn once, close together in one corner of a cell, and a [WallpaperGroup] turns, mirrors and slides them into
## every place it has, so its mirrors, glides and centers are real. They are flat inks with an outline, no glow and no soft edge.
##
## Nothing in it is a particle. Each shape is bound to one of the twelve notes: a few times a second the music's chroma is ranked
## and a shape takes the ink its note's rank points at, so a chord repaints every copy at once. Every few beats the whole plane
## slides by exactly one cell and lands on itself: a step, never a scroll. A change in the music bends the shapes between two
## outlines of as many corners, and loudness moves the outline's solidity a little. Nothing is drawn from the dice as it plays.
##
## How large a cell is, is worked out: `copies` shapes over the frame, by how many the symmetry and the shapes put in a cell,
## held to [constant ACROSS] cells. Every cell is the same, so it is built once a frame and submitted once a cell.
##
## It is made of the scene's own dice, and a declaration whose other draws come between its parts tells them in turn (`tell`):
## how many shapes as `shapes` is told, the inks as `inks` is, the shapes as `at` is, the ways it slides as `ways` is. What is
## never told is drawn from the layer's own stream. It paints no ground.
##
## Test: tests/layers/tiling_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"strikes": {"label": "Strikes", "type": "data", "moves": true, "default": {"signal": "beat"},
		"blurb": "What strikes it: each time it rises past `strikes_at`."},
	"bends_by": {"label": "Bent by", "type": "data", "moves": true, "default": {"signal": "movement"},
		"blurb": "What bends it, times how far it follows."},
	"outlined_by": {"label": "Outlined by", "type": "data", "moves": true,
		"default": {"signal": "energy", "times": 2.2, "min": 0.0, "max": 1.0},
		"blurb": "What brings its outline out."},
	"group": {"label": "Symmetry", "type": "text", "default": "p4m",
		"blurb": "Which of the seventeen plane symmetries copies the shapes, by its name (WallpaperGroup.GROUPS): p1 is a plain repeat, p6m has six turns and mirrors."},
	"ratio": {"label": "Cell ratio", "type": "number", "min": 0.2, "max": 5.0, "default": 1.0,
		"blurb": "How tall a cell is for its width, where the symmetry leaves that free."},
	"angle": {"label": "Cell angle", "type": "angle", "default": 90.0,
		"blurb": "The angle between a cell's sides, where the symmetry leaves that free."},
	"copies": {"label": "Copies", "type": "particles", "default": 1000,
		"blurb": "About how many shapes there are over the frame, which decides how large a cell is."},
	"shapes": {"label": "Shapes", "type": "list", "default": null,
		"blurb": "How many shapes are copied, fewest and most. Unset, 2 to 5."},
	"crowd": {"label": "Most in a cell", "type": "count", "default": 30,
		"blurb": "The most copies one cell may hold: a symmetry of many copies then has fewer shapes, never under two."},
	"kinds": {"label": "Kinds", "type": "list", "default": ["bar", "wedge", "disc", "arc"],
		"blurb": "What the shapes are drawn among: bar, wedge, disc or arc, one written twice drawn twice as often."},
	"corners": {"label": "Corners", "type": "list", "default": [3, 8],
		"blurb": "How many corners a shape has, fewest and most; an arc has as many along each side."},
	"size": {"label": "Size", "type": "list", "default": [0.07, 0.20],
		"blurb": "How far a shape reaches from its middle, least and most, in widths of a cell; a bar is half as long again."},
	"at": {"label": "Place", "type": "list", "default": null,
		"blurb": "Where the shapes gather in the part of a cell the symmetry does not fill with their copies, along and down it, from 0 to 1. Unset, anywhere in it."},
	"cluster": {"label": "Cluster", "type": "fraction", "default": 0.12,
		"blurb": "How far from there each shape may stray, in widths of a cell."},
	"bend": {"label": "Bend", "type": "fraction", "default": 0.3,
		"blurb": "How far a change in the music may move a shape's corners, for how far they reach."},
	"follow": {"label": "Bend follows", "type": "number", "min": 0.0, "max": 8.0, "default": 1.2,
		"blurb": "How strongly a change in the music bends the shapes."},
	"mood": {"label": "Mood", "type": "data", "default": null,
		"blurb": "The scene's mood (a Scheme), whose hues the inks run between. Unset, one drawn."},
	"inks": {"label": "Inks", "type": "whole", "min": 1, "max": 12, "default": null,
		"blurb": "How many inks there are, beside one nearly black on a light ground or nearly white on a dark one. Unset, 3."},
	"light": {"label": "Light ground", "type": "toggle", "default": false,
		"blurb": "Whether what is behind it is light: the inks are then kept dark enough to stand on it, else bright enough."},
	"ink_alpha": {"label": "Ink solidity", "type": "fraction", "default": 1.0,
		"blurb": "How solid the shapes are filled; 0 leaves their outlines alone."},
	"outline": {"label": "Outline", "type": "list", "default": [0.0, 0.08, 0.92],
		"blurb": "The outline's color, [hue, saturation, brightness] from 0 to 1."},
	"outline_width": {"label": "Outline width", "type": "number", "min": 0.0, "max": 12.0, "default": 1.5,
		"blurb": "How thick the outline round each shape is, in pixels; 0 for none."},
	"outline_ink": {"label": "Outline solidity", "type": "list", "default": [0.5, 0.7],
		"blurb": "How solid the outline is, in silence and when it is loud."},
	"reink": {"label": "Re-inked every", "type": "seconds", "default": 0.2,
		"blurb": "How long between one look at the music's notes and the next."},
	"ways": {"label": "Ways", "type": "list", "default": null,
		"blurb": "How many ways it slides, one after another, fewest and most of five; [0, 0] holds it still. Unset, 2 to 4."},
	"slide_every": {"label": "Slides every", "type": "whole", "min": 1, "max": 64, "default": 2,
		"blurb": "How many beats pass between one slide and the next."},
	"slide_beats": {"label": "Slide time", "type": "number", "min": 0.05, "max": 8.0, "default": 0.6,
		"blurb": "How many beats a slide takes."},
	"beat_at": {"label": "Beat at", "type": "fraction", "default": 0.45,
		"blurb": "How strong a beat must be to count."},
}

const KINDS := ["bar", "wedge", "disc", "arc"]
## How far past the frame it is drawn, for the camera's drift.
const OVER := 1.35
## How far past its cell's corner a shape may reach, the slide included, in cells.
const REACH := 2.0
## The fewest and most cells across the frame's shorter side.
const ACROSS := Vector2(5.0, 18.0)
## Past this many shapes the outline's edge is hard: a soft one is three times the triangles.
const SOFT_MOST := 800
## How fast the shapes bend after the music, a second: a transient does not twitch the plane.
const BEND_RATE := 1.6
## The part of a cell the shapes may gather in, by the lattice, in widths of the cell along and down it: near enough to the part
## a symmetry leaves free that the copies interleave and do not pile on a center. A six-sided cell's lies close to its edge.
const FREE := {
	"oblique": Rect2(0.08, 0.08, 0.36, 0.36),
	"rect": Rect2(0.08, 0.08, 0.36, 0.36),
	"square": Rect2(0.10, 0.10, 0.32, 0.32),
	"hex": Rect2(0.12, 0.04, 0.34, 0.22),
}


## One shape: its middle, its corners as drawn and as bent, in widths of a cell; the note it answers and the ink it rests in. A
## band's corners run along its outer side and back along its inner one.
class Shape:
	extends RefCounted
	var band := false
	var middle := Vector2.ZERO
	var corners := PackedVector2Array()
	var bent := PackedVector2Array()
	var note := 0
	var rests := 0
	var ink := 0


## One copy of a shape as this frame's cell holds it, in pixels from the cell's corner.
class Copy:
	extends RefCounted
	var shape: Shape
	var middle := Vector2.ZERO
	var corners := PackedVector2Array()


var _dice: RandomNumberGenerator        # the scene's own, which what it is told is drawn from
var _sim := SimClock.new(60.0)
var _tb := TriBatch.new()
var _f := AudioFeatures.new()

var _name := "p4m"                      # what it is told, read for a frame
var _ratio := 1.0
var _angle := 90.0
var _copies := 1000.0
var _crowd := 30
var _follow := 1.2
var _ink_alpha := 1.0
var _outline := Color.WHITE
var _outline_width := 1.5
var _outline_ink := Vector2(0.5, 0.7)
var _reink_every := 0.2
var _slide_every := 2
var _slide_beats := 0.6
var _beat_at := 0.45

var _many := 0                          # how many shapes, 0 before that is drawn
var _order := 1                         # how many copies of one the symmetry puts in a cell
var _shapes: Array[Shape] = []
var _inks := PackedColorArray()
var _ways: Array[Vector2i] = []
var _ways_drawn := false

var _group: WallpaperGroup              # at the size drawn
var _cell := 0.0
var _cells := PackedVector2Array()
var _bend := 0.0
var _beats := 0
var _way := 0
var _sliding := false
var _slid := 0.0
var _slide_secs := 0.5
var _since_ink := 0.0


## What it hears ([method Layer.Base.listen]).
var _strikes: Layer.Heard
var _bends_by: Layer.Heard
var _outlined_by: Layer.Heard


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	# Its own stream is seeded off the scene's without moving it: how many shapes there are is the next draw.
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
	_strikes = listen("strikes")
	_bends_by = listen("bends_by")
	_outlined_by = listen("outlined_by")
	_name = txt("group", "p4m")
	if not WallpaperGroup.GROUPS.has(_name):
		push_error("ghost: tiling - no symmetry named '%s' (WallpaperGroup.GROUPS)" % _name)
		_name = "p4m"
	_ratio = num("ratio", 1.0)
	_angle = num("angle", 90.0)
	_order = WallpaperGroup.make(_name, 1.0, _ratio, _angle).order()
	_copies = maxf(1.0, num("copies", 1000))
	_crowd = int(num("crowd", 30))
	_follow = num("follow", 1.2)
	_ink_alpha = num("ink_alpha", 1.0)
	var line: Array = cfg.get("outline", [0.0, 0.08, 0.92])
	_outline = Color.from_hsv(fposmod(float(line[0]), 1.0), float(line[1]), float(line[2]))
	_outline_width = num("outline_width", 1.5)
	_outline_ink = _span(cfg.get("outline_ink", [0.5, 0.7]))
	_reink_every = num("reink", 0.2)
	_slide_every = maxi(1, int(num("slide_every", 2)))
	_slide_beats = num("slide_beats", 0.6)
	_beat_at = num("beat_at", 0.45)
	if more.get("shapes") != null:
		_count_shapes(_dice)
	if more.get("inks") != null:
		_mix_inks(_dice)
	if more.get("at") != null:
		_draw_shapes(_dice)
	if more.get("ways") != null:
		_draw_ways(_dice)


## Two numbers told as a list; [param untold] where there is none.
static func _span(v: Variant, untold := Vector2.ZERO) -> Vector2:
	return Vector2(float(v[0]), float(v[1])) if v is Array and (v as Array).size() == 2 else untold


# ---------------------------------------------------------------------------
# What is drawn from the dice
# ---------------------------------------------------------------------------

func _count_shapes(dice: RandomNumberGenerator) -> void:
	var span := _span(cfg.get("shapes", null), Vector2(2, 5))
	_many = dice.randi_range(int(span.x), clampi(_crowd / _order, mini(2, int(span.y)), int(span.y)))


## Inks between the mood's first hue and its second, held apart from it: some moods keep the two so close that inks run between
## them read as one. Each is kept off the ground's own brightness, and the last is nearly black or nearly white.
func _mix_inks(dice: RandomNumberGenerator) -> void:
	var told: Variant = cfg.get("inks", null)
	var n := int(told) if told != null else 3
	var light := flag("light", false)
	var mood := cfg.get("mood", null) as Scheme
	if mood == null:
		mood = Scheme.pick(dice)
	_inks.clear()
	var d := fposmod(mood.opposed(mood.hue, dice.randf_range(0.18, 0.34)) - mood.hue + 0.5, 1.0) - 0.5
	for i in n:
		var c := mood.color(fposmod(mood.hue + d * float(i) / float(maxi(1, n - 1)), 1.0), dice.randf_range(0.85, 1.25),
			dice.randf_range(0.85, 1.15))
		_inks.append(Color.from_hsv(c.h, maxf(c.s, 0.42), minf(c.v, 0.80)) if light \
			else Color.from_hsv(c.h, maxf(c.s, 0.30), maxf(c.v, 0.48)))
	if light:
		_inks.append(Color.from_hsv(mood.hue, dice.randf_range(0.10, 0.24), dice.randf_range(0.06, 0.14)))
	else:
		_inks.append(Color.from_hsv(mood.hue, dice.randf_range(0.03, 0.12), dice.randf_range(0.90, 0.98)))


func _draw_shapes(dice: RandomNumberGenerator) -> void:
	if _many == 0:
		_count_shapes(dice)
	if _inks.is_empty():
		_mix_inks(dice)
	var at := _span(cfg.get("at", null), Vector2(-1, -1))
	if at.x < 0.0:
		at = Vector2(dice.randf(), dice.randf())
	var free: Rect2 = FREE[WallpaperGroup.lattice_of(_name)]
	var cell := WallpaperGroup.make(_name, 1.0, _ratio, _angle)
	var place := free.position + at * free.size
	var middle := cell.a1 * place.x + cell.a2 * place.y
	var cluster := num("cluster", 0.12)
	var kinds: Array = cfg.get("kinds", ["bar", "wedge", "disc", "arc"])
	var corners := _span(cfg.get("corners", [3, 8]))
	var size := _span(cfg.get("size", [0.07, 0.20]))
	var bend := num("bend", 0.3)
	_shapes.clear()
	for i in _many:
		var kind := String(kinds[dice.randi() % kinds.size()])
		if not KINDS.has(kind):
			push_error("ghost: tiling - no kind of shape named '%s' (%s)" % [kind, ", ".join(KINDS)])
		var n := maxi(3, dice.randi_range(int(corners.x), int(corners.y)))
		var r := dice.randf_range(size.x, size.y)
		var turned := dice.randf_range(0.0, TAU)
		var s := Shape.new()
		s.middle = middle + Vector2(dice.randf_range(-1.0, 1.0), dice.randf_range(-1.0, 1.0)) * cluster
		s.band = kind == "arc"
		for p in _outlined(kind, n, r, turned, size, dice):
			s.corners.append(s.middle + p)
		# One share an angle, so a band's two sides move together, and toward or from the middle, so every corner is still seen
		# from it and the fill is exact.
		var many := s.corners.size()
		var moved := PackedFloat32Array()
		for k in (many / 2 if s.band else many):
			moved.append(dice.randf_range(-bend, bend))
		for k in many:
			s.bent.append(s.middle + (s.corners[k] - s.middle) * (1.0 + moved[k if k < moved.size() else many - 1 - k]))
		s.note = dice.randi_range(0, 11)
		s.rests = dice.randi_range(0, _inks.size() - 1)
		s.ink = s.rests
		_shapes.append(s)


## A shape of [param n] corners reaching [param r], turned [param turned], about its middle.
static func _outlined(kind: String, n: int, r: float, turned: float, size: Vector2,
	dice: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	match kind:
		"bar":
			# Four corners make a plain one; more round its ends.
			var long := dice.randf_range(size.x / 0.7, size.y * 1.4)
			var wide := maxf(0.012, long / dice.randf_range(2.0, 6.0))
			for k in n:
				var a := TAU * (float(k) + 0.5) / float(n)
				out.append(Vector2(cos(a) * long, sin(a) * wide).rotated(turned))
		"wedge":
			# Its point is its middle.
			var open := dice.randf_range(0.5, 1.8)
			out.append(Vector2.ZERO)
			for k in n - 1:
				out.append(Vector2.from_angle(turned - open * 0.5 + open * float(k) / float(n - 2)) * r)
		"arc":
			var open := dice.randf_range(0.9, 2.8)
			var inner := r * dice.randf_range(0.45, 0.80)
			for k in n:
				out.append(Vector2.from_angle(turned - open * 0.5 + open * float(k) / float(n - 1)) * r)
			for k in range(n - 1, -1, -1):
				out.append(Vector2.from_angle(turned - open * 0.5 + open * float(k) / float(n - 1)) * inner)
		_:
			var squash := dice.randf_range(0.80, 1.20)
			for k in n:
				var a := TAU * (float(k) + 0.5) / float(n)
				out.append(Vector2(cos(a) * r, sin(a) * r * squash).rotated(turned))
	return out


## The ways it slides, a ring of cells drawn now: live and offline hear the beats a little differently, and a die thrown on one
## would make an export another show.
func _draw_ways(dice: RandomNumberGenerator) -> void:
	_ways_drawn = true
	_ways = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1)]
	for i in range(_ways.size() - 1, 0, -1):
		var j := dice.randi_range(0, i)
		var held := _ways[i]
		_ways[i] = _ways[j]
		_ways[j] = held
	var span := _span(cfg.get("ways", null), Vector2(2, 4))
	_ways.resize(clampi(dice.randi_range(int(span.x), int(span.y)), 0, _ways.size()))


# ---------------------------------------------------------------------------
# Playing
# ---------------------------------------------------------------------------

func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	_f = f
	if _shapes.is_empty():
		_draw_shapes(rng)
	if not _ways_drawn:
		_draw_ways(rng)
	hear(f, dt)
	if _strikes.rises(_beat_at):
		_beat()
	_size_cells()
	for _i in _sim.ticks(dt):
		_step(_sim.dt)


## Everything that integrates time runs on the fixed clock: the Director substeps, warms and fast-forwards.
func _step(dt: float) -> void:
	if _sliding:
		_slid += dt / _slide_secs
		if _slid >= 1.0:
			_slid = 0.0                 # a whole cell along, which is where it began
			_sliding = false
	_bend = lerpf(_bend, clampf(_bends_by.now() * _follow, 0.0, 1.0), 1.0 - exp(-BEND_RATE * dt))
	_since_ink += dt
	if _since_ink >= _reink_every:
		_since_ink = 0.0
		_reink()


func _beat() -> void:
	_beats += 1
	if _sliding or _ways.is_empty() or _beats % _slide_every != 0:
		return
	_sliding = true
	_slid = 0.0
	_slide_secs = maxf(0.12, _f.beat_period * _slide_beats)
	_way = (_way + 1) % _ways.size()


## Each shape's ink from where its note ranks among the twelve, counted on from the ink it rests in: so a chord change permutes
## the inks, and with nothing heard there are still several.
func _reink() -> void:
	var heard := signature()
	var most := 0.0
	if heard.size() >= 12:
		for k in 12:
			most = maxf(most, heard[k])
	for s in _shapes:
		var rank := 0
		if most >= 1e-4:
			for k in 12:
				# A tie goes to the lower note, so the twelve divide evenly however flat the music is.
				if heard[k] > heard[s.note] or (heard[k] == heard[s.note] and k < s.note):
					rank += 1
		s.ink = (s.rests + rank * _inks.size() / 12) % _inks.size()


func _size_cells() -> void:
	if scene == null or scene.size.x < 4.0 or scene.size.y < 4.0:
		return
	var field := scene.size * OVER
	var cells := maxf(1.0, _copies / float(_order * _shapes.size()))
	var cell := sqrt(field.x * field.y / (cells * WallpaperGroup.unit_cell_area(_name, _ratio, _angle)))
	var short := minf(field.x, field.y)
	cell = short / clampf(short / maxf(1.0, cell), ACROSS.x, ACROSS.y)
	if _group != null and absf(cell - _cell) < 0.5:
		return
	_cell = cell
	_group = WallpaperGroup.make(_name, cell, _ratio, _angle)
	_cells = _group.cell_offsets(field * 0.5, cell * REACH)


func draw(ci: CanvasItem, _u: float) -> void:
	if _group == null or _cells.is_empty():
		return
	_build_cell()
	var slide := Vector2.ZERO
	if _sliding:
		var way := _ways[_way]
		slide = _group.lattice_vector(way.x, way.y) * (_slid * _slid * _slid * (_slid * (_slid * 6.0 - 15.0) + 10.0))
	# What TriBatch.flush submits, without emptying it, so one cell's triangles serve them all.
	var base := scene.view.matrix(scene.size)
	var item := ci.get_canvas_item()
	for at in _cells:
		ci.draw_set_transform_matrix(base.translated_local(at + slide))
		RenderingServer.canvas_item_add_triangle_array(item, _tb.idx, _tb.pts, _tb.cols)
	ci.draw_set_transform_matrix(base)
	_tb.pts.clear()
	_tb.cols.clear()
	_tb.idx.clear()


## One cell: every copy of every shape, all the fills and then all the outlines, so no outline is under a neighbor's fill.
func _build_cell() -> void:
	var copies: Array[Copy] = []
	for place in _group.cosets:
		for s in _shapes:
			var c := Copy.new()
			c.shape = s
			c.middle = place.xf * (s.middle * _cell)
			var from := s.corners
			var to := s.bent
			var at := PackedVector2Array()
			at.resize(from.size())
			for k in from.size():
				at[k] = place.xf * (from[k].lerp(to[k], _bend) * _cell)
			c.corners = at
			copies.append(c)
	if _ink_alpha > 0.0:
		for c in copies:
			_fill(c)
	if _outline_width <= 0.0:
		return
	var line := _outline
	line.a = lerpf(_outline_ink.x, _outline_ink.y, _outlined_by.now())
	var soft := _cells.size() * copies.size() <= SOFT_MOST
	for c in copies:
		var p := c.corners
		var n := p.size()
		for k in n:
			_tb.line(p[k], p[(k + 1) % n], line, _outline_width, soft)


func _fill(c: Copy) -> void:
	var col := _inks[c.shape.ink]
	col.a *= _ink_alpha
	var p := c.corners
	var n := p.size()
	if c.shape.band:
		for k in n / 2 - 1:
			_tb.quad(p[k], p[k + 1], p[n - 2 - k], p[n - 1 - k], col)
	else:
		for k in n:
			_tb.tri(c.middle, p[k], p[(k + 1) % n], col)

extends Layer.Base

## ridges - filled profiles one before another, the farthest first: the layer kind `ridges` ([constant Layer.REGISTRY] names
## it by path). Each row stands on a line across the frame, its edge rising and falling, filled down to the `foot`, so a near
## row hides or tints the far ones. What an edge is made of adds up, and each part is nothing unless told:
##
##   `waves`   swells along the edge, each traveling with `flow`, through one `law`: smooth, ridge (straight flanks) or terrace
##             (flat treads)
##   `heard`   the spectrum laid along the edge, low on the left
##   `hills`   round hills standing on one ground seen from the side, each row a cut through them at its own depth, each hill
##             as tall as its own band is loud
##
## A row hears the music at its own place (`bands`): `level` is a value that moves ([ShowValue]), each row's own where its source
## is `{"signal": "band", "at": "place"}`. `grow` and `adds` make it the size of the row's waves, and `light_by` its brightness,
## a list of [what, how much] ([constant WEIGHED]).
##
## The hills are drawn from the scene's own dice as the layer is made, and nothing else is: what they do not need may be told
## after (`tell`), once a declaration has made the draws it makes between.
##
## A row is a strip of quads, one a column, never one polygon: an edge with straight runs cannot always be cut into triangles,
## and a row that failed would vanish for a frame.
##
## Test: tests/layers/ridges_unit.gd

const LAWS := ["smooth", "ridge", "terrace"]
## What `light_by` may weigh: how near the row is (0 the farthest, 1 the nearest), its level, the two multiplied, and how high
## its edge reaches (held to 1).
const WEIGHED := ["near", "level", "near_level", "crest"]

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"rows": {"label": "Rows", "type": "count", "min": 1, "max": 80, "default": 8,
		"blurb": "How many profiles stand one before another."},
	"cols": {"label": "Points across", "type": "count", "min": 2, "max": 400, "default": 64,
		"blurb": "How many points trace each edge; more are crisper."},
	"over": {"label": "Overflow", "type": "number", "min": 0.1, "max": 4.0, "default": 1.3,
		"blurb": "How wide a row is, in widths of the frame: past 1 its ends are out of sight."},
	"down": {"label": "Lines", "type": "vec2", "default": [-0.2, 0.4],
		"blurb": "Where the farthest row's line stands and where the nearest's, in heights of the frame from its middle, down positive."},
	"foot": {"label": "Foot", "type": "number", "min": -1.0, "max": 2.0, "default": 0.5,
		"blurb": "How far down the rows are filled, in heights of the frame from its middle: 0.5 is the bottom edge. Over a row's line, the row hangs from it."},
	"relief": {"label": "Relief", "type": "fraction", "default": 0.1,
		"blurb": "How high an edge stands over its line where what it is made of comes to 1, in units of the frame's shorter side."},
	"law": {"label": "Law", "type": "text", "default": "smooth",
		"blurb": "What a wave looks like: smooth (a swell), ridge (a hard peak between straight flanks) or terrace (flat treads)."},
	"steps": {"label": "Treads", "type": "count", "min": 1, "max": 60, "default": 6,
		"blurb": "How many treads a terraced wave climbs from its middle to its top."},
	"waves": {"label": "Waves", "type": "list", "default": [],
		"blurb": "The waves along each edge, added up, each [how many across the row, how high, how much of the flow the farthest row takes, how much the nearest, how far each row is set on from the last, in waves]."},
	"flow": {"label": "Flow", "type": "data", "moves": true, "default": 0.0,
		"blurb": "How far the waves have traveled, in waves: a value that moves (a sum is a steady wind)."},
	"heard": {"label": "Spectrum along it", "type": "number", "min": -4.0, "max": 4.0, "default": 0.0,
		"blurb": "How much the spectrum itself shapes an edge, low on the left and high on the right, about its middle."},
	"hills": {"label": "Hills", "type": "count", "max": 60, "default": 0,
		"blurb": "How many round hills stand on the ground the rows cut through."},
	"hill_width": {"label": "Hill width", "type": "vec2", "default": [0.12, 0.28],
		"blurb": "How broad a hill is, narrowest and broadest, a share of the ground."},
	"hill_grow": {"label": "Hill by band", "type": "vec2", "default": [0.35, 1.0],
		"blurb": "How much of its height a hill has in silence, and how much its band adds at its loudest."},
	"bands": {"label": "Bands", "type": "vec2", "default": [1.0, 0.0],
		"blurb": "Where along the spectrum the farthest row listens and where the nearest, 0 the lowest band and 1 the highest."},
	"level": {"label": "Level", "type": "data", "moves": true, "default": 0.0,
		"blurb": "Each row's level each frame: a value that moves, its source the band at the row's place."},
	"adds": {"label": "Added height", "type": "data", "moves": true, "default": 0.0,
		"blurb": "What the waves of every row gain in height, whatever it hears: a value that moves."},
	"grow": {"label": "Height by level", "type": "vec2", "default": [1.0, 0.0],
		"blurb": "How high a row's waves are at level 0, and how much a full level adds."},
	"lean": {"label": "Lean", "type": "data", "moves": true, "default": null,
		"blurb": "How far the whole scene's view is skewed, so the rows read as planes going back: a value that moves. Unset, the view is left alone."},
	"hue": {"label": "Hue", "type": "fraction", "default": 0.6,
		"blurb": "The farthest row's hue, 0 to 1 around the wheel."},
	"hue_near": {"label": "Hue to the near", "type": "signed", "default": 0.0,
		"blurb": "How far the hue walks from the farthest row to the nearest."},
	"sat": {"label": "Saturation", "type": "fraction", "default": 0.5, "blurb": "How colored the rows are."},
	"val": {"label": "Brightness", "type": "number", "min": 0.0, "max": 2.0, "default": 0.9,
		"blurb": "The mood's brightness, which every row scales."},
	"dark": {"label": "Brightness at rest", "type": "fraction", "default": 1.0,
		"blurb": "How bright the farthest row is in silence, a share of the mood's."},
	"light_by": {"label": "Light by", "type": "list", "default": [],
		"blurb": "What brightens a row and how much, each [what, how much]: near, level, near_level, crest."},
	"alpha": {"label": "Opacity", "type": "data", "moves": true, "default": 1.0,
		"blurb": "How opaque a row is: a value that moves. Under 1 the rows behind show through."},
	"line": {"label": "Edge line", "type": "vec2", "default": [0.0, 0.0],
		"blurb": "How thick a bright line along the edge is, the farthest row's and the nearest's, in pixels; 0 and 0, none."},
	"line_sat": {"label": "Line saturation", "type": "fraction", "default": 0.3, "blurb": "How colored that line is."},
	"line_light": {"label": "Line brightness", "type": "vec2", "default": [0.7, 0.3],
		"blurb": "How bright the line is at level 0, a share of the mood's, and how much a full level adds."},
	"line_alpha": {"label": "Line opacity", "type": "fraction", "default": 0.7, "blurb": "How opaque the line is."},
}

enum { SMOOTH, RIDGE, TERRACE }


## One wave along every edge.
class Wave:
	extends RefCounted
	var across := 1.0
	var high := 1.0
	var far := 1.0
	var near := 1.0
	var each := 0.0


## What a frame reads its values at: the player's, handed when it makes the layer, else the layer's own.
var now := ShowValue.Now.new():
	set(v):
		now = v
		_own_now = false

var _own_now := true
var _settled := false

# the hills, drawn as it is made
var _hill_x := PackedFloat64Array()
var _hill_near := PackedFloat64Array()
var _hill_high := PackedFloat64Array()
var _hill_wide := PackedFloat64Array()
var _hill_band := PackedFloat64Array()
var _hill_across := PackedFloat64Array()   # how much of each hill stands over each column, hill by hill
var _hill_deep := PackedFloat64Array()     # ...and is left at each row
var _hill_now := PackedFloat32Array()      # how tall each is this frame

var _level := ShowValue.constant(0.0)
var _level_place := false                  # whether its source is the band at the row's place
var _adds := ShowValue.constant(0.0)
var _flow_value := ShowValue.constant(0.0)
var _alpha_value := ShowValue.constant(1.0)
var _lean: ShowValue                       # null: the view is left alone
var _flow := 0.0                           # the moving values this frame
var _alpha := 1.0
var _added := 0.0
var _levels := PackedFloat64Array()        # each row's
var _along := PackedFloat64Array()         # the spectrum at each column, about its middle

var _rows := 8
var _cols := 64
var _over := 1.3
var _down := Vector2(-0.2, 0.4)
var _foot := 0.5
var _relief := 0.1
var _law := SMOOTH
var _steps := 6.0
var _waves: Array[Wave] = []
var _heard := 0.0
var _hill_grow := Vector2(0.35, 1.0)
var _bands := Vector2(1.0, 0.0)
var _grow := Vector2(1.0, 0.0)
var _hue := 0.6
var _hue_near := 0.0
var _sat := 0.5
var _val := 0.9
var _dark := 1.0
var _by_near := 0.0
var _by_level := 0.0
var _by_near_level := 0.0
var _by_crest := 0.0
var _line := Vector2.ZERO
var _line_sat := 0.3
var _line_light := Vector2(0.7, 0.3)
var _line_alpha := 0.7
var _batch := TriBatch.new()


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	var none := RandomNumberGenerator.new()
	none.seed = 0
	super(none, c)
	var wide := _pair(cfg.get("hill_width", [0.12, 0.28]))
	for i in int(num("hills", 0)):
		_hill_x.append(seed_rng.randf_range(-0.5, 0.5))
		_hill_near.append(seed_rng.randf_range(0.0, 1.0))
		_hill_high.append(seed_rng.randf_range(0.5, 1.0))
		_hill_wide.append(seed_rng.randf_range(wide.x, wide.y))
		_hill_band.append(seed_rng.randf())


## More settings, after its making: what a declared scene draws after what this one does.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settled = false


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	if not _settled:
		_settle()
	if _own_now:
		now.frame += 1
		now.dt = dt
		now.features = f
	_flow = float(_flow_value.at(now))
	_alpha = float(_alpha_value.at(now))
	_added = float(_adds.at(now))
	if _lean != null and scene != null:
		scene.view.skew = float(_lean.at(now))
	var all := 0.0 if _level_place else float(_level.at(now))
	for r in _rows:
		_levels[r] = float(_level.map(f.sample(lerpf(_bands.x, _bands.y, _nearness(r))))) if _level_place else all
	if _heard != 0.0:
		for c in _cols:
			_along[c] = (f.sample(float(c) / float(_cols - 1)) - 0.5) * _heard
	for i in _hill_now.size():
		_hill_now[i] = _hill_high[i] * (_hill_grow.x + _hill_grow.y * f.sample(_hill_band[i]))


func draw(ci: CanvasItem, u: float) -> void:
	if not _settled:
		return
	var frame := (ci as GhostScene).size if ci is GhostScene else half * 2.0 * u
	var foot := _foot * frame.y
	for r in _rows:
		var near := _nearness(r)
		var level := _levels[r]
		var high := edge(r)
		var line := lerpf(_down.x, _down.y, near) * frame.y
		var pts := PackedVector2Array()
		pts.resize(_cols)
		for c in _cols:
			# held to its own side of the foot, so no column's quad folds over
			var y := line - high[c] * _relief * u
			pts[c] = Vector2((float(c) / float(_cols - 1) - 0.5) * frame.x * _over, minf(y, foot - 1.0) if foot > line
				else maxf(y, foot + 1.0))
		var lit := _dark + _by_near * near + _by_level * level + _by_near_level * near * level
		if _by_crest != 0.0:
			lit += _by_crest * clampf(_highest(high), 0.0, 1.0)
		var hue := fposmod(_hue + _hue_near * near, 1.0)
		var col := Color.from_hsv(hue, _sat, clampf(lit * _val, 0.0, 1.0), _alpha)
		for c in _cols - 1:
			_batch.quad(pts[c], pts[c + 1], Vector2(pts[c + 1].x, foot), Vector2(pts[c].x, foot), col)
		if _line != Vector2.ZERO:
			_batch.flush(ci)                 # its line goes over its own fill and under the next row's
			ci.draw_polyline(pts, Color.from_hsv(hue, _line_sat, clampf((_line_light.x + _line_light.y * level) * _val, 0.0, 1.0),
				_line_alpha), lerpf(_line.x, _line.y, near), true)
	_batch.flush(ci)


## How high row [param r]'s edge stands over its line at each column, 1 being `relief`.
func edge(r: int) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(_cols)
	var near := _nearness(r)
	var swell := _grow.x + _grow.y * _levels[r] + _added
	for w in _waves:
		var on := _flow * lerpf(w.far, w.near, near) + w.each * float(r)
		for c in _cols:
			out[c] += _swung(w.across * float(c) / float(_cols - 1) + on) * w.high * swell
	if _heard != 0.0:
		for c in _cols:
			out[c] += _along[c] * swell
	for i in _hill_now.size():
		var tall := _hill_now[i] * _hill_deep[i * _rows + r]
		for c in _cols:
			out[c] += tall * _hill_across[i * _cols + c]
	return out


## How near row [param r] is: 0 the farthest, 1 the nearest.
func _nearness(r: int) -> float:
	return float(r) / float(maxi(1, _rows - 1))


## A wave in -1..1 at [param s], in whole waves.
func _swung(s: float) -> float:
	match _law:
		RIDGE:
			return 4.0 * absf(s - floorf(s) - 0.5) - 1.0
		TERRACE:
			return roundf(sin(s * TAU) * _steps) / _steps
	return sin(s * TAU)


static func _highest(of: PackedFloat64Array) -> float:
	var most := of[0]
	for v in of:
		most = maxf(most, v)
	return most


# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------

func _settle() -> void:
	_settled = true
	_rows = maxi(1, int(num("rows", 8)))
	_cols = maxi(2, int(num("cols", 64)))
	_over = num("over", 1.3)
	_down = _pair(cfg.get("down", [-0.2, 0.4]))
	_foot = num("foot", 0.5)
	_relief = num("relief", 0.1)
	_law = LAWS.find(txt("law", "smooth"))
	if _law < 0:
		push_error("ghost: ridges - no law named '%s' (%s)" % [txt("law", "smooth"), ", ".join(LAWS)])
		_law = SMOOTH
	_steps = maxf(1.0, num("steps", 6))
	_waves.clear()
	for row: Array in (cfg.get("waves", []) as Array):
		_waves.append(_wave(row))
	_heard = num("heard", 0.0)
	_hill_grow = _pair(cfg.get("hill_grow", [0.35, 1.0]))
	_bands = _pair(cfg.get("bands", [1.0, 0.0]))
	_grow = _pair(cfg.get("grow", [1.0, 0.0]))
	_settle_color()
	var level: Variant = cfg.get("level", 0.0)
	_level = _moving(level)
	_level_place = level is Dictionary and String((level as Dictionary).get("at", "")) == "place"
	_adds = _moving(cfg.get("adds", 0.0))
	_flow_value = _moving(cfg.get("flow", 0.0))
	_alpha_value = _moving(cfg.get("alpha", 1.0))
	var lean: Variant = cfg.get("lean", null)
	_lean = _moving(lean) if lean != null else null
	_levels.resize(_rows)
	_along.resize(_cols)
	_stand_hills()


func _settle_color() -> void:
	_hue = num("hue", 0.6)
	_hue_near = num("hue_near", 0.0)
	_sat = clampf(num("sat", 0.5), 0.0, 1.0)
	_val = num("val", 0.9)
	_dark = num("dark", 1.0)
	_by_near = 0.0
	_by_level = 0.0
	_by_near_level = 0.0
	_by_crest = 0.0
	for row: Array in (cfg.get("light_by", []) as Array):
		if WEIGHED.has(row[0]):
			set("_by_%s" % row[0], float(row[1]))
		else:
			push_error("ghost: ridges - nothing named '%s' to weigh (%s)" % [row[0], ", ".join(WEIGHED)])
	_line = _pair(cfg.get("line", [0.0, 0.0]))
	_line_sat = clampf(num("line_sat", 0.3), 0.0, 1.0)
	_line_light = _pair(cfg.get("line_light", [0.7, 0.3]))
	_line_alpha = num("line_alpha", 0.7)


## How much of each hill, a round one, stands over each column and is left at each row: the two multiplied are the hill there.
func _stand_hills() -> void:
	var n := _hill_x.size()
	_hill_now.resize(n)
	_hill_across.resize(n * _cols)
	_hill_deep.resize(n * _rows)
	for i in n:
		var by := -0.5 / (_hill_wide[i] * _hill_wide[i])
		for c in _cols:
			var dx := float(c) / float(_cols - 1) - 0.5 - _hill_x[i]
			_hill_across[i * _cols + c] = exp(dx * dx * by)
		for r in _rows:
			var dy := _nearness(r) - _hill_near[i]
			_hill_deep[i * _rows + r] = exp(dy * dy * by)


static func _wave(row: Array) -> Wave:
	var w := Wave.new()
	w.across = float(row[0])
	w.high = float(row[1])
	w.far = float(row[2])
	w.near = float(row[3])
	w.each = float(row[4])
	return w


static func _moving(row: Variant) -> ShowValue:
	var s := ShowValue.of(row)
	if not s.error.is_empty():
		push_error("ghost: ridges - %s" % s.error)
	return s


static func _pair(v: Variant) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))

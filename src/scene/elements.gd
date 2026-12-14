extends Layer.Base

## elements - many like things laid out and drawn, each hearing the music at its own place: the layer kind `elements`
## ([constant Layer.REGISTRY] names it by path). A `layout` says where they stand, a `shape` what each is drawn as, and any
## layout takes any shape but where a row says otherwise:
##
##   center    one inside another about the middle, each `shrink` smaller and `twist` further round
##   grid      columns and rows over the frame (`over`) or a box (`across`, `down`)
##   row       side by side along a line: over the frame at its `foot`, or from one end of `across` and `down` to the other
##   ring      round the middle, `radii` from it, each facing outward
##   scatter   anywhere in the box
##   iso       a square field seen isometrically, of cubes or of blocks on ground of its own
##
##   harmonograph (center: one pen to each of `items`: `f`, `ph` and `w`, four each, x's two terms then y's, `span`, `damp`,
##   `amp`, `width`, `hue`, `alpha`, and `lead`, y's first phase as x's plus it), contour (one closed curve by the superformula),
##   polygon, bar, glow, puff, ball, cube and block (iso: iso_field.gd)
##
## THE LEVEL is what moves an element, 0 where it hears nothing: `level`, a value that moves ([ShowValue]), each element's own
## where its source is `{"signal": "band", "at": "place"}`, the band at the element's place along the spectrum (`spread`).
## Beside the value's mapping it may say `gate` [lo, span], which scales it by lo + span x how far the element is open (its
## gate, or what has grown there) before `plus`, and `follow`, that fraction of the way to it each frame. `adds`, waves and the
## harmony add to it, and it is then held to the value's `max`, 1 where it names none.
##
## COLOR IS ADDED UP: an element's hue and brightness are each a base and what `hue_by` and `light_by` weigh, a list of [what,
## how much] ([constant WEIGHED]). `hotspots` are soft lights that sweep the field ([Lighting]).
##
## A setting whose row `moves` is a value that moves. What is drawn per element (gates, hotspots, sizes, places, windows, the
## ground and what grows on it) is drawn from the scene's own dice as the layer is made, in that order, and only what is told by
## then: a declaration tells it the rest after (`tell`), once the draws it makes between are made.
##
## A declaration may set `lift` and `shift` as the show plays (`live`): brightness and hue added to every element.
##
## An iso field is built into one batch off the app's thread ([FrameForge]).
##
## Test: tests/scene/elements_unit.gd; the scenes declared on it, tests/legacy/scenes/scene_smoke.gd.

const IsoField := preload("res://src/scene/iso_field.gd")

const LAYOUTS := ["center", "iso", "grid", "ring", "row", "scatter"]
const SHAPES := ["harmonograph", "cube", "block", "contour", "polygon", "bar", "glow", "puff", "ball"]
const SPREADS := ["linear", "radial", "across", "ground", "own"]
const FORMS := ["spoke", "wedge", "tick", "block"]
const GROWTHS := ["out", "in", "both"]
## What `hue_by` and `light_by` may weigh: the element's place (across and down the layout, 0 to 1), what its field has there
## (the ground's height, its zone, its grain), its level, how lit it is by the hotspots, their common glow, how far the colors
## have flowed (`flow`), the band it stands at, how grown it is and the front passing through it.
const WEIGHED := ["across", "down", "ground", "zone", "grain", "level", "spot", "glow", "flow", "band", "growth", "front"]

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"layout": {"label": "Layout", "type": "text", "default": "center",
		"blurb": "How the elements are laid out: center (one inside another about the middle), iso (a square isometric field), grid (columns and rows), ring (round the middle, facing out), row (side by side) or scatter (anywhere in a box)."},
	"shape": {"label": "Shape", "type": "text", "default": "harmonograph",
		"blurb": "What each element is drawn as: a harmonograph curve, a cube or a block (in an iso field), a contour (a star, a flower, a cog), a polygon, a bar, a glow, a puff or a ball."},
	"items": {"label": "Items", "type": "list", "default": [],
		"blurb": "The elements' own seeded rows, one each, as the shape reads them (a harmonograph's frequencies and phases)."},
	"count": {"label": "Count", "type": "particles", "default": 0,
		"blurb": "How many elements stand in a ring, a row, a scatter or about the middle; 0 is one to each band of the spectrum, and one alone about the middle."},
	"mirror": {"label": "Runs", "type": "count", "min": 1, "max": 8, "default": 1,
		"blurb": "How many times a ring or a row goes through its elements, every other time backward."},
	"grid": {"label": "Grid", "type": "count", "min": 2, "default": 8,
		"blurb": "How many elements along each side of an iso field."},
	"cols": {"label": "Columns", "type": "count", "min": 1, "default": 8, "blurb": "How many columns a grid has."},
	"rows": {"label": "Rows", "type": "count", "min": 1, "default": 5, "blurb": "How many rows a grid has."},
	"across": {"label": "Across", "type": "list", "default": [-0.5, 0.5],
		"blurb": "The box a grid or a scatter fills and the line a row stands on, left to right, in units of the frame's shorter side from its middle."},
	"down": {"label": "Down", "type": "list", "default": [-0.5, 0.5],
		"blurb": "The same, top to bottom; a row runs from the first to the second."},
	"radii": {"label": "Radii", "type": "vec2", "default": [0.3, 0.3],
		"blurb": "How far a ring stands from the middle, across and down, in units of the frame's shorter side."},
	"start": {"label": "Start", "type": "fraction", "default": 0.0,
		"blurb": "Where a ring's first element stands, as a share of a whole turn."},
	"stray": {"label": "Stray", "type": "vec2", "default": [0.0, 0.0],
		"blurb": "How far each element of a ring or a row is set from its place, across and down."},
	"foot": {"label": "Foot", "type": "number", "min": -2.0, "max": 2.0, "default": 1.0,
		"blurb": "Where a row laid over the frame stands, in halves of its height: 0 the middle, 1 the bottom edge, past it out of sight."},
	"shrink": {"label": "Shrink", "type": "fraction", "default": 0.0,
		"blurb": "How much smaller each element about the middle is than the one round it."},
	"twist": {"label": "Twist", "type": "number", "min": -3.2, "max": 3.2, "default": 0.0,
		"blurb": "How much further round each is turned than the one round it, in radians."},
	"turn": {"label": "Turn", "type": "data", "moves": true, "default": 0.0,
		"blurb": "How far the whole layout is turned about the middle, in radians: a value that moves (a sum is a spin)."},
	"sway": {"label": "Sway", "type": "fraction", "default": 0.0,
		"blurb": "How far each element drifts about its own place, in units of the frame's shorter side."},
	"loose": {"label": "Looseness", "type": "fraction", "default": 0.0,
		"blurb": "How far each element strays by itself where the scene's behavior frees its elements, a share of its radius in a ring and of its place elsewhere."},
	"size": {"label": "Size", "type": "list", "default": [1.0, 1.0],
		"blurb": "How large each element is, lowest and highest, one drawn for each: in units of the frame's shorter side, or for a bar and anything in a grid or a row over the frame a share of the room its place has."},
	"grow": {"label": "Growth by level", "type": "vec2", "default": [1.0, 0.0],
		"blurb": "How much of its size (a bar's length) an element has at level 0, and how much a full level adds."},
	"gate": {"label": "Stillness", "type": "number", "min": -1.0, "max": 1.0, "default": -1.0,
		"blurb": "How many elements stay rooted while the rest rise and fall: each element's activation gate is drawn at its making. Below 0, none: no gates are drawn and every element moves as told."},
	"gate_drive": {"label": "Gate drive", "type": "data", "moves": true, "default": 0.0,
		"blurb": "What opens the gates each frame, and what speeds what grows: a value that moves (the energy, a mix with the beat)."},
	"level": {"label": "Level", "type": "data", "moves": true, "default": 0.0,
		"blurb": "Each element's level each frame: a value that moves, its source the band at the element's place, gated and followed as the header says."},
	"flare": {"label": "Flare", "type": "vec2", "default": [0.0, 0.0],
		"blurb": "How fast every element's level comes up and how fast it goes down again, in shares of the way a second; 0 and 0, at once or as `level` says."},
	"spread": {"label": "Spread", "type": "text", "default": "linear",
		"blurb": "How the spectrum is laid over the elements: linear (low to high in order), radial (out from an iso field's middle), across (low on the left, high on the right), ground (by the height it stands at) or own (each a place drawn for it)."},
	"adds": {"label": "Added level", "type": "data", "moves": true, "default": 0.0,
		"blurb": "What every element's level gains whatever its place hears: a value that moves."},
	"waves": {"label": "Waves", "type": "number", "min": 0.0, "max": 20.0, "default": 2.0,
		"blurb": "How many waves of level cross a grid at once, when `wave` lifts them."},
	"wave": {"label": "Wave", "type": "data", "moves": true, "default": 0.0,
		"blurb": "How much a wave's crest adds to the level: a value that moves. The waves travel with `phase`."},
	"chroma": {"label": "Harmony", "type": "number", "min": 0.0, "max": 4.0, "default": 0.0,
		"blurb": "How much the note an element's place stands for adds to its level, the twelve laid from low to high."},
	"over": {"label": "Overflow", "type": "number", "min": 0.0, "max": 4.0, "default": 0.0,
		"blurb": "How far an iso field, a grid or a row spills past the frame, 1 filling it; 0 keeps an iso field a plot of tiles `tile` wide, and a grid or a row in its box."},
	"tile": {"label": "Tile", "type": "fraction", "default": 0.07,
		"blurb": "Half a tile's width in an iso field that does not overflow, in units of the frame's shorter side."},
	"pitch": {"label": "Pitch", "type": "fraction", "default": 0.5,
		"blurb": "How steeply an iso field is looked down on: a tile's height over its width."},
	"height": {"label": "Height", "type": "fraction", "default": 0.2,
		"blurb": "How tall a cube or a block at full level stands and how long a bar reaches, in units of the frame's shorter side; in a row over the frame, of its height."},
	"hue": {"label": "Hue", "type": "fraction", "default": 0.0,
		"blurb": "The field's base hue, 0 to 1 around the wheel."},
	"hue_stray": {"label": "Hue stray", "type": "fraction", "default": 0.0,
		"blurb": "How far each element's own hue strays from that, either way."},
	"hue_across": {"label": "Hue across", "type": "signed", "default": 0.0,
		"blurb": "How far the hue walks across the layout: an iso field's back corner to its front, a grid's left to right, a ring's and a row's first to last."},
	"hue_rise": {"label": "Hue rise", "type": "signed", "default": 0.0,
		"blurb": "How far an element's hue walks as its level rises."},
	"hue_by": {"label": "Hue by", "type": "list", "default": [],
		"blurb": "What else moves an element's hue and how far, each [what, how much]: across, down, ground, zone, grain, level, spot, glow, flow, band, growth, front."},
	"hue_wave": {"label": "Hue wave", "type": "signed", "default": 0.0,
		"blurb": "How far the hue swings in one wave across the layout, corner to corner, traveling with `flow`."},
	"hue_up": {"label": "Hue of what stands", "type": "list", "default": [],
		"blurb": "The hue a block takes once it stands above its ground, and the least part of the wheel it keeps from the ground's: [hue, how far]. Empty, the ground's own."},
	"flow": {"label": "Color flow", "type": "data", "moves": true, "default": 0.0,
		"blurb": "How far the waves of hue and saturation have traveled: a value that moves (a sum)."},
	"sat": {"label": "Saturation", "type": "fraction", "default": 0.7,
		"blurb": "The mood's saturation, which every color scales."},
	"sat_wave": {"label": "Saturation wave", "type": "signed", "default": 0.0,
		"blurb": "How far the saturation swings across the layout, the other way from the hue's wave."},
	"pale": {"label": "Pale in light", "type": "fraction", "default": 0.0,
		"blurb": "How much saturation an element loses under a hotspot."},
	"val": {"label": "Brightness", "type": "number", "min": 0.0, "max": 2.0, "default": 0.9,
		"blurb": "The mood's brightness, which every color scales."},
	"dark": {"label": "Brightness at rest", "type": "fraction", "default": 0.3058823529411765,
		"blurb": "How bright an element is in silence, a share of the mood's."},
	"light_by": {"label": "Light by", "type": "list", "default": [["level", 0.7058823529411765]],
		"blurb": "What brightens an element and how much, each [what, how much], as `hue_by` names them."},
	"top": {"label": "Brightest", "type": "number", "min": 0.05, "max": 4.0, "default": 4.0,
		"blurb": "The brightest an element gets, a share of the mood's."},
	"hotspots": {"label": "Hotspots", "type": "count", "max": 12, "default": 0,
		"blurb": "How many soft lights drift over the field, lighting what they pass, with a glow that flares on the beat and a slow walk of the hue."},
	"solid": {"label": "Opacity", "type": "vec2", "default": [1.0, 0.0],
		"blurb": "How opaque an element is at level 0, and how much a full level adds."},
	"tonal": {"label": "Tonal pull", "type": "fraction", "default": 0.0,
		"blurb": "How far each element's hue is pulled toward the music's tonal hue, as far again as the moment is tonal."},
	"phase": {"label": "Phase", "type": "data", "moves": true, "default": 0.0,
		"blurb": "What turns a harmonograph through itself, makes a contour breathe and carries the waves across a grid: a value that moves (a sum is a phase)."},
	"swell": {"label": "Swell", "type": "data", "moves": true, "default": 1.0,
		"blurb": "How much larger than its own size each harmonograph is drawn: a value that moves."},
	"reach_x": {"label": "Reach across", "type": "data", "moves": true, "default": 1.0,
		"blurb": "How far a harmonograph reaches across, a share of its size: a value that moves."},
	"reach_y": {"label": "Reach up", "type": "data", "moves": true, "default": 1.0,
		"blurb": "How far a harmonograph reaches up and down, a share of its size: a value that moves."},
	"bright": {"label": "Line brightness", "type": "data", "moves": true, "default": 1.0,
		"blurb": "How bright a harmonograph's line is, a share of the mood's brightness: a value that moves."},
	"samples": {"label": "Samples", "type": "count", "min": 2, "max": 4000, "default": 480,
		"blurb": "How many points trace each harmonograph or contour."},
	"width": {"label": "Line width", "type": "number", "min": 0.5, "max": 40.0, "default": 2.0,
		"blurb": "How thick a contour's line and a bar drawn as a line are, in pixels."},
	"lobes": {"label": "Lobes", "type": "count", "min": 1, "default": 5,
		"blurb": "How many points, petals or sides a contour has."},
	"lobe_step": {"label": "Lobes inward", "type": "count", "max": 20, "default": 0,
		"blurb": "How many more each contour has than the one round it."},
	"pinch": {"label": "Pinch", "type": "list", "default": [0.3, 0.6, 0.6],
		"blurb": "The superformula's three exponents: small ones pinch a contour into a star, three alike well above 1 flatten its sides into a cog or a polygon."},
	"sharpen": {"label": "Sharpen", "type": "fraction", "default": 0.0,
		"blurb": "How much a full level pinches a contour further."},
	"breathe": {"label": "Breathe", "type": "fraction", "default": 0.0,
		"blurb": "How far a contour's other two exponents swing against each other as `phase` goes round."},
	"sides": {"label": "Sides", "type": "count", "min": 3, "max": 48, "default": 4,
		"blurb": "How many sides a polygon has; 14 and more read as a disc."},
	"rest": {"label": "Standing turn", "type": "fraction", "default": 0.0,
		"blurb": "How a polygon stands, as a share of a whole turn: 0 a square on its point, an eighth on its edge."},
	"stretch": {"label": "Stretch", "type": "number", "min": 0.2, "max": 5.0, "default": 1.0,
		"blurb": "How much wider than tall a polygon is."},
	"spin": {"label": "Spin by level", "type": "number", "min": -4.0, "max": 4.0, "default": 0.0,
		"blurb": "How far a polygon turns as its level rises, in half turns."},
	"form": {"label": "Bar", "type": "text", "default": "spoke",
		"blurb": "How a bar is drawn: spoke (a line), wedge (narrowing to its tip), tick (a dashed line) or block (as wide as its size, with windows where told)."},
	"growth": {"label": "Way", "type": "text", "default": "out",
		"blurb": "Which way a bar grows from its foot: out (up, or away from a ring's middle), in, or both."},
	"panes": {"label": "Windows", "type": "list", "default": [],
		"blurb": "The windows on a block's face, [[fewest columns, most], [fewest rows, most]], drawn for each; clusters of them listen to bands of their own and light together. Empty for none."},
	"pane_hue": {"label": "Window hue", "type": "fraction", "default": 0.12,
		"blurb": "What color lit windows are, 0 to 1 around the wheel."},
	"pane_sat": {"label": "Window saturation", "type": "fraction", "default": 0.4, "blurb": "How colored lit windows are."},
	"pane_val": {"label": "Window brightness", "type": "number", "min": 0.0, "max": 2.0, "default": 1.0,
		"blurb": "How bright lit windows are."},
	"hills": {"label": "Hills", "type": "list", "default": [],
		"blurb": "How many hills raise an iso field of blocks, fewest and most; empty for flat ground."},
	"hill_width": {"label": "Hill width", "type": "list", "default": [0.18, 0.3],
		"blurb": "How broad each hill is, narrowest and broadest, a share of the field."},
	"relief": {"label": "Relief", "type": "fraction", "default": 0.15,
		"blurb": "How tall a hill stands, in units of the frame's shorter side."},
	"zones": {"label": "Zones", "type": "list", "default": [],
		"blurb": "How finely an iso field is divided into broad zones, coarsest and finest, which `hue_by` may color apart; empty for none."},
	"seeds": {"label": "Seeds", "type": "list", "default": [],
		"blurb": "How many places growth spreads from over an iso field, fewest and most: a block opens as it reaches it. Empty, nothing grows and every block is open."},
	"grown": {"label": "Grown", "type": "toggle", "default": false,
		"blurb": "Whether what grows has grown over the whole field as the scene opens."},
	"fronts": {"label": "Fronts", "type": "list", "default": [],
		"blurb": "How many places a front spreads from over an iso field, fewest and most: each beat sends one out from the next of them, for `hue_by` and `light_by` to show. Empty for none."},
}

enum { CENTER, ISO, GRID, RING, ROW, SCATTER }
enum { HARMONOGRAPH, CUBE, BLOCK, CONTOUR, POLYGON, BAR, GLOW, PUFF, BALL }
enum { SPOKE, WEDGE, TICK, WALL }
enum { OUT, IN, BOTH }

const INWARD := 0.28           # how much of a ring's radius its bars may grow inward
const THINNEST := 0.05         # the darkest an element is drawn, a share of the mood
const GRAIN := 9.0             # how fine the grain of an iso field is
const FADES := 0.02            # how fast growth dies back, a second
const FRONT_FADES := 1.1       # ...and a front


## What a hue or a brightness is made up of: how much each of [constant WEIGHED] adds.
class Weights:
	extends RefCounted
	var across := 0.0
	var down := 0.0
	var ground := 0.0
	var zone := 0.0
	var grain := 0.0
	var level := 0.0
	var spot := 0.0
	var glow := 0.0
	var flow := 0.0
	var band := 0.0
	var growth := 0.0
	var front := 0.0

	static func of(rows: Array) -> Weights:
		var out := Weights.new()
		for row: Array in rows:
			if not WEIGHED.has(row[0]):
				push_error("ghost: elements - nothing named '%s' to weigh (%s)" % [row[0], ", ".join(WEIGHED)])
				continue
			out.set(String(row[0]), float(row[1]))
		return out


## One harmonograph's pen.
class PenTrace:
	extends RefCounted
	var f := PackedFloat32Array()
	var ph := PackedFloat32Array()
	var w := PackedFloat32Array()
	var span := 0.0
	var damp := 0.0
	var amp := 0.0
	var width := 1.0
	var hue := 0.0
	var alpha := 1.0


## The windows of one block's face: `cols` by `rows`, the first at `from` in the layer's arrays.
class Panes:
	extends RefCounted
	var cols := 1
	var rows := 1
	var band := PackedFloat64Array()      # each window's: the band its cluster listens to
	var phase := PackedFloat64Array()     # ...its cluster's place in its slow breath
	var need := PackedFloat64Array()      # ...how active its cluster has to be before it lights

	## Windows in clusters of about half the columns and a third of the rows, each drawn from [param salt].
	func _init(c: int, r: int, salt: float) -> void:
		cols = c
		rows = r
		var wide := maxi(1, c >> 1)
		var tall := maxi(2, r / 3)
		for y in r:
			for x in c:
				var cx := x / wide
				var cy := y / tall
				band.append(_scattered(cx + 3, cy + 5, salt))
				phase.append(_scattered(cx, cy, salt) * TAU)
				need.append(_scattered(x * 2 + 1, y * 2 + 7, salt))

	static func _scattered(a: int, b: int, salt: float) -> float:
		var v := sin(float(a) * 127.1 + float(b) * 311.7 + salt * 7.13) * 43758.5453
		return v - floor(v)


## The music now: the levels of the elements that follow it, where the hotspots are.
var lift := 0.0
var shift := 0.0
## What a frame reads its values at: the player's, handed when it makes the layer, else the layer's own.
var now := ShowValue.Now.new():
	set(v):
		now = v
		_own_now = false

var _own_now := true
var _settled := false
var _layout := CENTER
var _shape := HARMONOGRAPH
var _scheme := Scheme.new()
var _told_val := 0.9
var _curves: Array[PenTrace] = []

# drawn as it is made, for each element of one run
var _gate: Activation                   # null: every element moves as told
var _light: Lighting                    # null: no hotspots
var _sizes := PackedFloat32Array()      # empty: every one the size told
var _own_places := PackedFloat64Array()
var _panes: Array[Panes] = []
var _strays := PackedFloat64Array()
var _off := PackedVector2Array()        # a scatter's places in its box; how far a ring's or a row's stand from theirs
var _ground := PackedFloat32Array()     # an iso field's, cell by cell, row by row
var _grain := PackedFloat32Array()
var _zone := PackedFloat32Array()
var _growth: Swarm
var _whole := false                     # whether it has grown over all of it
var _fronts: Swarm
var _from: Array[Vector2i] = []         # where fronts spread from, in turn
var _next := 0
var _beat := 0.0

# laid out, element by element
var _of := PackedInt32Array()           # which element of one run each is
var _at := PackedVector2Array()         # its place: a share of the box, or in units about the middle
var _places := PackedFloat64Array()     # its place along the spectrum, 0..1
var _across := PackedFloat64Array()
var _down := PackedFloat64Array()
var _crest := PackedFloat64Array()      # where a wave finds it
var _hue_at := PackedFloat64Array()     # the hue and the light that never move
var _lit_at := PackedFloat64Array()
var _levels := PackedFloat32Array()

var _level := ShowValue.constant(0.0)   # the mapping of each element's level
var _level_place := false               # whether its source is the band at the element's place
var _gate_lo := 0.0                     # its gate: lo + span x how open the element is; no span, none
var _gate_span := 0.0
var _level_follow := 0.0
var _level_flare := Vector2.ZERO
var _level_top := 1.0
var _mixed := false                     # whether anything adds to it
var _gate_drive := ShowValue.constant(0.0)
var _adds := ShowValue.constant(0.0)
var _wave := ShowValue.constant(0.0)
var _phase_value := ShowValue.constant(0.0)
var _swell_value := ShowValue.constant(1.0)
var _reach_x_value := ShowValue.constant(1.0)
var _reach_y_value := ShowValue.constant(1.0)
var _bright_value := ShowValue.constant(1.0)
var _turn_value := ShowValue.constant(0.0)
var _flow_value := ShowValue.constant(0.0)
var _phase := 0.0                       # the moving values this frame
var _swell := 1.0
var _reach_x := 1.0
var _reach_y := 1.0
var _bright := 1.0
var _turn := 0.0
var _flow := 0.0
var _added := 0.0

var _grid := 0
var _cols := 8
var _rows := 5
var _run := 1                           # how many elements one run has
var _over := 0.0
var _box := Rect2(-0.5, -0.5, 1.0, 1.0)
var _radii := Vector2(0.3, 0.3)
var _foot := 1.0
var _shrink := 0.0
var _twist := 0.0
var _sway := 0.0
var _sway_keys := PackedStringArray()   # two to an element: its drift across and down
var _loose := 0.0
var _size := 1.0
var _grow := Vector2(1.0, 0.0)
var _waves := 2.0
var _chroma := 0.0
var _tile := 0.07
var _pitch := 0.5
var _height := 0.2
var _hue := 0.0
var _hue_wave := 0.0
var _hue_by := Weights.new()
var _light_by := Weights.new()
var _up := 0.0
var _sat := 0.7
var _sat_wave := 0.0
var _pale := 0.0
var _dark := 0.3
var _top := 4.0
var _solid := Vector2(1.0, 0.0)
var _tonal := 0.0
var _samples := 480
var _width := 2.0
var _lobes := 5
var _lobe_step := 0
var _pinch := Vector3(0.3, 0.6, 0.6)
var _sharpen := 0.0
var _breathe := 0.0
var _sides := 4
var _rest := 0.0
var _stretch := 1.0
var _spin := 0.0
var _form := SPOKE
var _way := OUT
var _pane_hue := 0.12
var _pane_sat := 0.4
var _pane_val := 1.0
var _relief := 0.15
var _shades: IsoField.Shades
var _forge := FrameForge.new()
var _batch := TriBatch.new()


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	var none := RandomNumberGenerator.new()
	none.seed = 0
	super(none, c)
	_layout = _one_of(LAYOUTS, txt("layout", "center"), "layout")
	_run = _counted()
	var still := num("gate", -1.0)
	if still >= 0.0:
		_gate = Activation.new(_run, seed_rng, still)
	var lights := int(num("hotspots", 0))
	if lights > 0:
		_light = Lighting.new(seed_rng, lights)
	_roll(seed_rng)
	if _layout == ISO:
		_lay_ground(seed_rng)


## More settings, after its making: what a declared scene draws after what this one does.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settled = false


## How many elements one run of the layout has.
func _counted() -> int:
	if _layout == ISO:
		return int(num("grid", 8)) ** 2
	if _layout == GRID:
		return int(num("cols", 8)) * int(num("rows", 5))
	var items: Array = cfg.get("items", [])
	if not items.is_empty():
		return items.size()
	var said := int(num("count", 0))
	if said > 0:
		return said
	return AudioFeatures.BAND_COUNT if _layout == RING or _layout == ROW else 1


## What each element is of its own: only what is told to differ is drawn.
func _roll(dice: RandomNumberGenerator) -> void:
	var size := _pair(cfg.get("size", [1.0, 1.0]))
	var own := txt("spread", "linear") == "own"
	var panes: Array = cfg.get("panes", [])
	var stray := num("hue_stray", 0.0)
	var off := _pair(cfg.get("stray", [0.0, 0.0]))
	for i in _run if size.y > size.x or own or not panes.is_empty() or stray > 0.0 or off != Vector2.ZERO \
			or _layout == SCATTER else 0:
		if size.y > size.x:
			_sizes.append(dice.randf_range(size.x, size.y))
		if own:
			_own_places.append(dice.randf())
		if not panes.is_empty():
			var cols := _pair(panes[0])
			var rows := _pair(panes[1])
			var c := dice.randi_range(int(cols.x), int(cols.y))
			var r := dice.randi_range(int(rows.x), int(rows.y))
			_panes.append(Panes.new(c, r, dice.randf() * TAU))
		if stray > 0.0:
			_strays.append(dice.randf_range(-stray, stray))
		if _layout == SCATTER:
			var x := dice.randf()
			_off.append(Vector2(x, dice.randf()))
		elif off != Vector2.ZERO:
			var x := dice.randf_range(-off.x, off.x)
			_off.append(Vector2(x, dice.randf_range(-off.y, off.y)))


## An iso field's own ground, what grows on it and where fronts spread from.
func _lay_ground(dice: RandomNumberGenerator) -> void:
	var g := int(num("grid", 8))
	var hills: Array = cfg.get("hills", [])
	if not hills.is_empty():
		_raise(dice, g, _pair(hills))
	var zones: Array = cfg.get("zones", [])
	if not zones.is_empty():
		var fine := Field.make("fbm", dice.randi(), GRAIN, 4)
		var zone_seed := dice.randi()
		var freq := _pair(zones)
		var broad := Field.make("fbm", zone_seed, dice.randf_range(freq.x, freq.y), 3)
		for y in g:
			for x in g:
				var p := Vector2(float(x) / float(g), float(y) / float(g)) * 2.0 - Vector2.ONE
				_grain.append(fine.at(p))
				_zone.append(broad.at(p))
	var seeds: Array = cfg.get("seeds", [])
	if not seeds.is_empty():
		_growth = Swarm.new(g, g, Swarm.GROW, dice, dice.randi_range(int(seeds[0]), int(seeds[1])))
		if flag("grown", false):
			_growth.f.fill(1.0)
	var fronts: Array = cfg.get("fronts", [])
	if not fronts.is_empty():
		_fronts = Swarm.new(g, g, Swarm.WAVE, dice, 0)
		var edge := mini(4, g >> 1)
		for _k in dice.randi_range(int(fronts[0]), int(fronts[1])):
			var x := dice.randi_range(edge, g - edge)
			_from.append(Vector2i(x, dice.randi_range(edge, g - edge)))


## Soft round hills, [param many] of them, over a field [param g] to a side.
func _raise(dice: RandomNumberGenerator, g: int, many: Vector2) -> void:
	var wide := _pair(cfg.get("hill_width", [0.18, 0.3]))
	_ground.resize(g * g)
	for _k in dice.randi_range(int(many.x), int(many.y)):
		var cx := dice.randf()
		var cy := dice.randf()
		var s := dice.randf_range(wide.x, wide.y)
		var a := dice.randf_range(0.4, 1.0)
		for y in g:
			for x in g:
				var dx := float(x) / g - cx
				var dy := float(y) / g - cy
				_ground[y * g + x] += a * exp(-(dx * dx + dy * dy) / (2.0 * s * s))


# ---------------------------------------------------------------------------
# A frame
# ---------------------------------------------------------------------------

func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	if not _settled:
		_settle()
	if _own_now:
		now.frame += 1
		now.dt = dt
		now.features = f
	var drive := float(_gate_drive.at(now))
	if _gate != null:
		_gate.update(drive, dt)
	if _light != null:
		_light.update(f, dt)
	_phase = float(_phase_value.at(now))
	_swell = float(_swell_value.at(now))
	_reach_x = float(_reach_x_value.at(now))
	_reach_y = float(_reach_y_value.at(now))
	_bright = float(_bright_value.at(now))
	_turn = float(_turn_value.at(now))
	_flow = float(_flow_value.at(now))
	_added = float(_adds.at(now))
	if _growth != null and not _whole:
		_growth.step(drive, dt, FADES)
	if _fronts != null:
		if f.beat > 0.5 and _beat <= 0.5 and not _from.is_empty():
			var at := _from[_next % _from.size()]
			_fronts.inject(at.x, at.y, 1.0)
			_next += 1
		_fronts.step(0.0, dt, FRONT_FADES)
	_beat = f.beat
	if _growth == null:
		_hear(f, dt)
	if _layout == ISO and scene != null and scene.size.x >= 1.0:
		var job := _iso_now(f, scene.size.x, scene.unit())
		_forge.kick(job.run, {}, scene, job)


## Every element's level.
func _hear(f: AudioFeatures, dt: float) -> void:
	if _levels.is_empty():
		return
	var gated := _gate != null and _gate_span != 0.0
	var heard := 0.0 if _level_place else float(_level.at(now))
	var crest := float(_wave.at(now))
	var notes := signature() if _chroma > 0.0 else PackedFloat32Array()
	for i in _levels.size():
		var by := _gate_lo + _gate_span * _gate.level(_of[i]) if gated else 1.0
		var target := float(_level.map(f.sample(_places[i]), by)) if _level_place else heard * by
		if _mixed:
			var more := _added
			if crest != 0.0:
				more += crest * (0.5 + 0.5 * sin(_waves * _crest[i] * TAU - _phase))
			if not notes.is_empty():
				more += _chroma * notes[int(_places[i] * 12.0) % 12]
			target = clampf(target + more * by, 0.0, _level_top)
		if _level_flare != Vector2.ZERO:
			_levels[i] = Nonlinear.flare(_levels[i], target, dt, _level_flare.x, _level_flare.y)
		else:
			_levels[i] = lerpf(_levels[i], target, _level_follow) if _level_follow > 0.0 else target


func draw(ci: CanvasItem, u: float) -> void:
	if not _settled:
		return
	if _layout == ISO:
		_draw_iso(ci, u)
	elif _shape == HARMONOGRAPH:
		_draw_pens(ci, u)
	else:
		_draw_spots(ci, u)


# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------

func _settle() -> void:
	_settled = true
	_shape = _one_of(SHAPES, txt("shape", "harmonograph"), "shape")
	if (_layout == ISO) != (_shape == CUBE or _shape == BLOCK):
		push_error("ghost: elements - an iso field is of cubes or blocks, and they stand nowhere else")
		_shape = CUBE if _layout == ISO else POLYGON
	_grid = int(num("grid", 8))
	_cols = int(num("cols", 8))
	_rows = int(num("rows", 5))
	_over = num("over", 0.0)
	var across := _pair(cfg.get("across", [-0.5, 0.5]))
	var down := _pair(cfg.get("down", [-0.5, 0.5]))
	_box = Rect2(across.x, down.x, across.y - across.x, down.y - down.x)
	_radii = _pair(cfg.get("radii", [0.3, 0.3]))
	_foot = num("foot", 1.0)
	_shrink = num("shrink", 0.0)
	_twist = num("twist", 0.0)
	_sway = num("sway", 0.0)
	_loose = num("loose", 0.0)
	_size = _pair(cfg.get("size", [1.0, 1.0])).x
	_grow = _pair(cfg.get("grow", [1.0, 0.0]))
	_waves = num("waves", 2.0)
	_chroma = num("chroma", 0.0)
	_tile = num("tile", 0.07)
	_pitch = num("pitch", 0.5)
	_height = num("height", 0.2)
	_relief = num("relief", 0.15)
	_samples = int(num("samples", 480))
	_width = num("width", 2.0)
	_lobes = int(num("lobes", 5))
	_lobe_step = int(num("lobe_step", 0))
	var pinch: Array = cfg.get("pinch", [0.3, 0.6, 0.6])
	_pinch = Vector3(float(pinch[0]), float(pinch[1]), float(pinch[2]))
	_sharpen = num("sharpen", 0.0)
	_breathe = num("breathe", 0.0)
	_sides = int(num("sides", 4))
	_rest = num("rest", 0.0)
	_stretch = num("stretch", 1.0)
	_spin = num("spin", 0.0)
	_form = _one_of(FORMS, txt("form", "spoke"), "form")
	_way = _one_of(GROWTHS, txt("growth", "out"), "growth")
	_whole = flag("grown", false)
	_settle_color()
	_settle_values()
	_curves.clear()
	for item: Variant in (cfg.get("items", []) as Array):
		if item is Dictionary:
			_curves.append(_curve(item))
	_lay()


func _settle_color() -> void:
	_sat = num("sat", 0.7)
	_told_val = num("val", 0.9)
	_scheme.sat = _sat
	_scheme.val = _told_val
	_hue = num("hue", 0.0)
	_hue_wave = num("hue_wave", 0.0)
	_sat_wave = num("sat_wave", 0.0)
	_pale = num("pale", 0.0)
	_tonal = num("tonal", 0.0)
	_dark = num("dark", 0.3058823529411765)
	_top = num("top", 4.0)
	_solid = _pair(cfg.get("solid", [1.0, 0.0]))
	_hue_by = Weights.of(cfg.get("hue_by", []))
	_hue_by.across += num("hue_across", 0.0)
	_hue_by.level += num("hue_rise", 0.0)
	_light_by = Weights.of(cfg.get("light_by", [["level", 0.7058823529411765]]))
	_pane_hue = num("pane_hue", 0.12)
	_pane_sat = num("pane_sat", 0.4)
	_pane_val = num("pane_val", 1.0)
	_up = 0.0
	var up: Array = cfg.get("hue_up", [])
	if up.size() == 2:
		_scheme.accent = float(up[0])
		_up = _scheme.opposed(_hue, float(up[1])) - _hue
	_shades = IsoField.Shades.of(_shape == BLOCK)


func _settle_values() -> void:
	_gate_drive = _moving(cfg.get("gate_drive", 0.0))
	_phase_value = _moving(cfg.get("phase", 0.0))
	_swell_value = _moving(cfg.get("swell", 1.0))
	_reach_x_value = _moving(cfg.get("reach_x", 1.0))
	_reach_y_value = _moving(cfg.get("reach_y", 1.0))
	_bright_value = _moving(cfg.get("bright", 1.0))
	_turn_value = _moving(cfg.get("turn", 0.0))
	_flow_value = _moving(cfg.get("flow", 0.0))
	_adds = _moving(cfg.get("adds", 0.0))
	_wave = _moving(cfg.get("wave", 0.0))
	_mixed = _says(cfg.get("adds", 0.0)) or _says(cfg.get("wave", 0.0)) or _chroma > 0.0
	var row: Variant = cfg.get("level", 0.0)
	_level = _moving(row)
	_level_place = false
	_gate_lo = 0.0
	_gate_span = 0.0
	_level_follow = 0.0
	_level_flare = _pair(cfg.get("flare", [0.0, 0.0]))
	_level_top = 1.0
	if row is Dictionary:
		var d: Dictionary = row
		_level_place = String(d.get("signal", "")) == "band" and String(d.get("at", "")) == "place"
		var gate: Array = d.get("gate", [0.0, 0.0])
		_gate_lo = float(gate[0])
		_gate_span = float(gate[1])
		_level_follow = float(d.get("follow", 0.0))
		_level_top = float(d.get("max", 1.0))


## Where each element stands, what it hears there, and what of its color never moves.
func _lay() -> void:
	var n := _run * (maxi(1, int(num("mirror", 1))) if _layout == RING or _layout == ROW else 1)
	if _shape == HARMONOGRAPH:
		n = 0
	_of.resize(n)
	_at.resize(n)
	_places.resize(n)
	_across.resize(n)
	_down.resize(n)
	_crest.resize(n)
	_hue_at.resize(n)
	_lit_at.resize(n)
	_levels.resize(n)
	_levels.fill(0.0)
	var start := num("start", 0.0) * TAU
	var spread := _one_of(SPREADS, txt("spread", "linear"), "spread")
	for i in n:
		var k := i % _run
		_of[i] = k if (i / _run) % 2 == 0 else _run - 1 - k
		_at[i] = Vector2.ZERO
		_across[i] = float(_of[i]) / float(maxi(1, _run - 1))
		_down[i] = 0.0
		match _layout:
			ISO:
				_across[i] = float(i / _grid + i % _grid) / float(2 * _grid)
			GRID:
				var col := i % _cols
				var row := i / _cols
				_at[i] = Vector2((float(col) + 0.5) / float(_cols), (float(row) + 0.5) / float(_rows))
				_across[i] = float(col) / float(maxi(1, _cols - 1))
				_down[i] = float(row) / float(maxi(1, _rows - 1))
				_crest[i] = _across[i] + float(row) / float(_rows)
			RING:
				_at[i] = Vector2.from_angle(start + TAU * float(i) / float(n)) * _radii
				if not _off.is_empty():
					_at[i] += _off[_of[i]]
			ROW:
				_at[i] = Vector2.ONE * ((float(i) + 0.5) / float(n))
			SCATTER:
				_at[i] = _off[i]
		if _layout != GRID:
			_crest[i] = _across[i]
		_places[i] = clampf(_place_of(i, spread), 0.0, 1.0)
		var cell := (i % _grid) * _grid + i / _grid if _layout == ISO else 0
		var into := cell if _layout == ISO else i
		var stood := 0.0 if _ground.is_empty() else _ground[cell]
		var zone := 0.0 if _zone.is_empty() else _zone[cell] - 0.5
		var grain := 0.0 if _grain.is_empty() else _grain[cell] - 0.5
		_hue_at[into] = _hue + _hue_by.across * _across[i] + _hue_by.down * _down[i] + _hue_by.ground * stood \
			+ _hue_by.zone * zone + _hue_by.grain * grain + (_strays[_of[i]] if not _strays.is_empty() else 0.0)
		_lit_at[into] = _dark + _light_by.across * _across[i] + _light_by.down * _down[i] + _light_by.ground * stood \
			+ _light_by.zone * zone + _light_by.grain * grain
	_sway_keys.clear()


## Element [param i]'s place along the spectrum.
func _place_of(i: int, spread: int) -> float:
	match spread:
		1:
			var dx := float(i / _grid) - (_grid - 1) * 0.5
			var dy := float(i % _grid) - (_grid - 1) * 0.5
			return sqrt(dx * dx + dy * dy) / (_grid * 0.7)
		2:
			return _across[i]
		3:
			return _ground[(i % _grid) * _grid + i / _grid] * 0.85 if not _ground.is_empty() else 0.0
		4:
			return _own_places[_of[i]] if not _own_places.is_empty() else 0.0
	return float(_of[i]) / float(maxi(1, _run - 1))


func _curve(item: Dictionary) -> PenTrace:
	var c := PenTrace.new()
	c.f = PackedFloat32Array(item.get("f", [1.0, 1.0, 1.0, 1.0]))
	c.ph = PackedFloat32Array(item.get("ph", [0.0, 0.0, 0.0, 0.0]))
	c.w = PackedFloat32Array(item.get("w", [1.0, 1.0, 1.0, 1.0]))
	if item.get("lead") != null and c.ph.size() > 2:
		c.ph[2] = c.ph[0] + float(item["lead"])
	c.span = float(item.get("span", 1.0))
	c.damp = float(item.get("damp", 0.0))
	c.amp = float(item.get("amp", 0.3))
	c.width = float(item.get("width", 1.0))
	c.hue = float(item.get("hue", 0.0))
	c.alpha = float(item.get("alpha", 1.0))
	return c


static func _moving(row: Variant) -> ShowValue:
	var s := ShowValue.of(row)
	if not s.error.is_empty():
		push_error("ghost: elements - %s" % s.error)
	return s


## Whether a moving value is more than a plain none.
static func _says(row: Variant) -> bool:
	return row is Dictionary or float(row) != 0.0


static func _pair(v: Variant) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


## Where [param said] is in [param names]; the first, and an error, for none of them.
static func _one_of(names: Array, said: String, what: String) -> int:
	var at := names.find(said)
	if at < 0:
		push_error("ghost: elements - no %s named '%s' (%s)" % [what, said, ", ".join(names)])
	return maxi(at, 0)


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

## Each pen's curve about the middle, its hue pulled toward the music's tonal hue.
func _draw_pens(ci: CanvasItem, u: float) -> void:
	var tonal := now.tonal
	for c in _curves:
		var scale := u * c.amp * _swell
		var ax := scale * _reach_x
		var ay := scale * _reach_y
		var pts := PackedVector2Array()
		pts.resize(_samples)
		for k in _samples:
			var s := float(k) / float(_samples - 1) * c.span
			var d := exp(-s * c.damp)
			var x := (c.w[0] * sin(c.f[0] * s + c.ph[0] + _phase) + c.w[1] * sin(c.f[1] * s + c.ph[1])) * d
			var y := (c.w[2] * sin(c.f[2] * s + c.ph[2] + _phase) + c.w[3] * sin(c.f[3] * s + c.ph[3])) * d
			pts[k] = Vector2(x * ax, y * ay)
		var dh: float = tonal.x - c.hue
		dh = dh - round(dh)                              # the shortest way round the wheel
		var hue := fposmod(c.hue + dh * _tonal * tonal.y, 1.0)
		ci.draw_polyline(pts, _scheme.color(hue, 1.0, _bright, c.alpha), c.width, true)


## An iso field from the batch its worker built; until there is one, and where no scene holds the layer, built here.
func _draw_iso(ci: CanvasItem, u: float) -> void:
	_forge.flush()
	if _forge.packet_source() != null:
		_forge.submit(ci)
		return
	_iso_now(now.features, (ci as GhostScene).size.x if ci is GhostScene else u, u).fill(_batch)
	_batch.flush(ci)


## This frame of an iso field, for the builder: tiles overflowing [param wide] by `over`, or `tile` wide.
func _iso_now(f: AudioFeatures, wide: float, u: float) -> IsoField:
	var job := IsoField.new()
	job.f = f
	job.places = _places
	job.side = _grid
	var across := (wide * _over) / float(_grid) * 0.5 if _over > 0.0 else _tile * u
	job.half = Vector2(across, across * _pitch)
	job.tall = _height * u
	job.relief = _relief * u
	job.block = _shape == BLOCK
	job.shades = _shades
	if _growth != null:
		job.open = _growth.f.duplicate()
		job.value = _level
		job.gate_lo = _gate_lo
		job.gate_span = _gate_span if _gate_span != 0.0 else 1.0
		job.added = _added
		job.top_level = _level_top
	else:
		job.levels = _levels.duplicate()
	if _fronts != null:
		job.front = _fronts.f.duplicate()
	job.ground = _ground
	job.grain = _grain
	job.hue_at = _hue_at
	job.lit_at = _lit_at
	job.hue_level = _hue_by.level
	job.hue_band = _hue_by.band
	job.hue_growth = _hue_by.growth
	job.hue_front = _hue_by.front
	job.light_level = _light_by.level
	job.light_band = _light_by.band
	job.light_growth = _light_by.growth
	job.light_front = _light_by.front
	job.up = _up
	job.shift = shift
	job.lift = lift
	job.sat = _sat
	job.val = _told_val
	job.top = _top
	return job


## Every element where it stands, as its shape is drawn.
func _draw_spots(ci: CanvasItem, u: float) -> void:
	var n := _levels.size()
	var frame := (ci as GhostScene).size if ci is GhostScene else half * 2.0 * u
	var box := Rect2(_box.position * u, _box.size * u)
	if _over > 0.0 and (_layout == GRID or _layout == ROW):
		box = Rect2(-frame * _over * 0.5, frame * _over)
	var room := _room(box, n, u)
	var unit := room if _shape == BAR or _layout == GRID or (_layout == ROW and _over > 0.0) else u
	var tall := _height * (frame.y if _layout == ROW and _over > 0.0 else u)
	if _sway > 0.0 and _sway_keys.is_empty():
		_name_sways(n)
	for i in n:
		var e := _levels[i]
		var at := _spot(i, box, frame, u, room)
		var size := (_sizes[_of[i]] if not _sizes.is_empty() else _size) * unit
		var grown := _grow.x + _grow.y * e
		var col := _color(i, e, at / u)
		match _shape:
			POLYGON:
				_polygon(ci, at, size * grown, e, col)
			BAR:
				_bar(ci, i, at, at.normalized() if _layout == RING else Vector2.UP.rotated(_turn), tall * grown, size, u, col)
			CONTOUR:
				_contour(ci, i, e, size * grown, col)
			GLOW:
				Layer.glow(ci, at, size * grown, col, 7)
			PUFF:
				Layer.puff(ci, at, size * grown, col)
			BALL:
				_ball(ci, at, size * grown, e)
	_batch.flush(ci)


## How much room one element's place has, in pixels.
func _room(box: Rect2, n: int, u: float) -> float:
	match _layout:
		GRID:
			return minf(box.size.x / float(_cols), box.size.y / float(_rows))
		ROW:
			return box.size.x / float(n)
		RING:
			return TAU * minf(_radii.x, _radii.y) * u / float(n)
	return u


## Where element [param i] stands now, in pixels about the middle.
func _spot(i: int, box: Rect2, frame: Vector2, u: float, room: float) -> Vector2:
	var at := _at[i] * u if _layout == RING or _layout == CENTER else box.position + _at[i] * box.size
	if _layout == ROW:
		if _over > 0.0:
			at.y = _foot * frame.y * 0.5
		if not _off.is_empty():
			at += _off[_of[i]] * u
	if _sway > 0.0 and scene != null:
		at += Vector2(scene.mod.value(_sway_keys[i * 2]), scene.mod.value(_sway_keys[i * 2 + 1])) * _sway * u
	var turn := _turn
	if _loose > 0.0:
		if _layout == RING:
			at *= 1.0 + _loose * wobble("bar", i)
			turn += _loose * 0.5 * wobble("ang", i)
		else:
			at += Vector2(wobble("cx", i), wobble("cy", i)) * room * _loose
	return at.rotated(turn) if turn != 0.0 else at


## The scene's organic channels its elements drift by, apart from those of any other layer of the scene.
func _name_sways(n: int) -> void:
	var own := scene.layers.find(self) if scene != null else 0
	for i in n:
		_sway_keys.append("sway%dx%d" % [own, i])
		_sway_keys.append("sway%dy%d" % [own, i])


## Element [param i]'s color at level [param e], standing at [param at] (units about the middle).
func _color(i: int, e: float, at: Vector2) -> Color:
	var spot := 0.0
	var glow := 0.0
	var hue := _hue_at[i] + shift + _hue_by.level * e + _hue_by.flow * _flow
	if _light != null:
		spot = _light.at(at)
		glow = _light.glow()
		hue += _hue_by.spot * spot + _hue_by.glow * glow + _light.hue_shift()
	if _hue_wave != 0.0:
		hue += _hue_wave * sin((_across[i] + _down[i] - _flow) * TAU)
	hue = fposmod(hue, 1.0)
	if _tonal > 0.0:
		var dh := now.tonal.x - hue
		hue = fposmod(hue + (dh - round(dh)) * _tonal * now.tonal.y, 1.0)
	var sat := _sat - _pale * spot
	if _sat_wave != 0.0:
		sat += _sat_wave * sin((_across[i] - _down[i]) * PI + _flow * 1.3)
	var lit := _lit_at[i] + lift + _light_by.level * e + _light_by.spot * spot + _light_by.glow * glow
	return Color.from_hsv(hue, clampf(sat, 0.0, 1.0), clampf(clampf(lit, THINNEST, _top) * _told_val, 0.0, 1.0),
		clampf(_solid.x + _solid.y * e, 0.0, 1.0))


## A regular polygon [param across] wide across its flats whatever its corners, stretched on one axis. Its corners are held
## in, or a triangle's would spill into its neighbors.
func _polygon(ci: CanvasItem, at: Vector2, across: float, e: float, col: Color) -> void:
	var r := across * 0.5 * minf(1.3, 1.0 / cos(PI / float(_sides)))
	var turned := e * _spin * PI + _rest * TAU + _turn
	var pts := PackedVector2Array()
	for k in _sides:
		var a := TAU * float(k) / float(_sides)
		pts.append(at + Vector2(cos(a) * r * _stretch, sin(a) * r / _stretch).rotated(turned))
	GhostScene.fill_aa_on(ci, pts, col)


## The closed curve r(a) = (|cos(m a / 4)|^n2 + |sin(m a / 4)|^n3)^(-1 / n1), its farthest point [param reach] from the middle:
## the superformula, which a handful of numbers take from a star through a flower to a cog.
func _contour(ci: CanvasItem, i: int, e: float, reach: float, col: Color) -> void:
	var m := float(_lobes + i * _lobe_step)
	var n1 := maxf(0.12, _pinch.x * (1.0 - _sharpen * e))
	var swing := _breathe * sin(_phase)
	var n2 := maxf(0.05, _pinch.y + swing)
	var n3 := maxf(0.05, _pinch.z - swing)
	var turned := _turn + float(i) * _twist + (0.1 * sin(_phase + i) if _breathe > 0.0 else 0.0)
	var far := PackedFloat64Array()
	far.resize(_samples)
	var most := 0.0
	for k in _samples:
		var a := m * TAU * float(k) / float(_samples) / 4.0
		var part := pow(absf(cos(a)), n2) + pow(absf(sin(a)), n3)
		far[k] = pow(part, -1.0 / n1) if part > 1e-6 else 0.0
		most = maxf(most, far[k])
	var scale := reach * (1.0 - _shrink * i) / (most if most > 0.0 else 1.0)
	var pts := PackedVector2Array()
	pts.resize(_samples + 1)
	for k in _samples:
		pts[k] = Vector2.from_angle(TAU * float(k) / float(_samples) + turned) * far[k] * scale
	pts[_samples] = pts[0]
	ci.draw_polyline(pts, col, _width, true)


## A bar from its foot [param at], [param long] along [param dir], the way it grows; one growing both ways has less of each, and
## one growing into a ring stops short of its middle.
func _bar(ci: CanvasItem, i: int, at: Vector2, dir: Vector2, long: float, wide: float, u: float, col: Color) -> void:
	var each := long * (0.6 if _way == BOTH else 1.0)
	if _way != IN:
		_reach(ci, i, at, dir, each, wide, col)
	if _way != OUT:
		_reach(ci, i, at, -dir, minf(each, _radii.x * u * INWARD) if _layout == RING else each, wide, col)


func _reach(ci: CanvasItem, i: int, at: Vector2, dir: Vector2, long: float, wide: float, col: Color) -> void:
	if long < 0.5:
		return
	var tip := at + dir * long
	var side := Vector2(-dir.y, dir.x)
	match _form:
		WALL:
			var corner := tip - side * wide * 0.5
			_batch.quad(corner, corner + side * wide, at + side * wide * 0.5, at - side * wide * 0.5, col)
			if not _panes.is_empty():
				_light_panes(_panes[_of[i]], corner, side, -dir, wide, long, _levels[i])
		WEDGE:
			var w := side * _width * 0.9
			GhostScene.fill_aa_on(ci, PackedVector2Array([at - w, at + w, tip + w * 0.18, tip - w * 0.18]), col)
		TICK:
			# A long bar has longer dashes, not hundreds of them.
			var dashes := clampi(int(long / maxf(6.0, _width * 2.6)), 1, 18)
			var step := dir * (long / float(dashes))
			for k in dashes:
				ci.draw_line(at + step * k, at + step * (float(k) + 0.6), col, _width, true)
		_:
			ci.draw_line(at, tip, col, _width, true)


## The lit windows of a face [param wide] by [param tall], from its [param corner] along [param side] and [param fall]: a
## cluster glows with its band and breathes slowly, and within it only the windows that need little light. [param loud] is the
## level of the block itself.
func _light_panes(panes: Panes, corner: Vector2, side: Vector2, fall: Vector2, wide: float, tall: float, loud: float) -> void:
	var f := now.features
	var pad := wide * 0.16
	var w := (wide - pad * 2.0) / float(panes.cols)
	var h := minf(w, tall / float(panes.rows + 1))
	var a := side * 0.3 * w                              # half a window, along and down
	var d := fall * 0.3 * h
	for y in panes.rows:
		var down := pad + (float(y) + 0.3) * h
		if down + h * 0.3 > tall:
			break
		for x in panes.cols:
			var k := y * panes.cols + x
			var band := panes.band[k]
			var heard := f.sample(band)
			var breath := 0.5 + 0.5 * sin(f.time * (0.20 + 0.5 * band) + panes.phase[k])
			var active := (0.30 + 0.70 * heard) * (0.35 + 0.65 * breath) + 0.30 * f.beat * heard + 0.12 * loud
			if active <= 0.12 + 0.7 * panes.need[k]:
				continue
			var at := corner + side * (pad + (float(x) + 0.3) * w) + fall * down
			_batch.quad(at - a - d, at + a - d, at + a + d, at - a + d, Color.from_hsv(fposmod(_pane_hue + 0.05 * band, 1.0),
				_pane_sat, clampf(_pane_val * clampf(0.55 + 0.5 * active, 0.0, 1.0), 0.0, 1.0), 0.9))


## A shaded ball in a soft halo, lit from the upper left: discs from a dark rim to a bright spot, each nearer the light.
func _ball(ci: CanvasItem, at: Vector2, radius: float, glow: float) -> void:
	for k in 3:
		ci.draw_circle(at, radius * (1.4 + 0.5 * k), Color.from_hsv(_hue, clampf(0.57 * _sat, 0.0, 1.0), 1.0,
			(0.05 + 0.10 * glow) * (1.0 - k / 3.0)))
	for k in 16:
		var t_in := float(k) / 15.0
		ci.draw_circle(at + Vector2(-0.36, -0.42) * radius * 0.5 * t_in, radius * (1.0 - 0.9 * t_in),
			Color.from_hsv(_hue, clampf(0.79 * _sat * (1.0 - 0.85 * t_in), 0.0, 1.0),
				clampf(0.12 + 0.95 * t_in * (0.55 + 0.55 * glow), 0.0, 1.0)))

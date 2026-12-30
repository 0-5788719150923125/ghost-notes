extends RefCounted
class_name Layouts

## Layouts - where the things of a distribution go ([Distribution]): a named primitive told its numbers, making points, each
## with the names the layout says of it. Centimeters throughout, in the place's own space: x right, z toward the viewer, the
## middle of the place at 0.
##
## Each layout is a row of [constant REGISTRY] (`use`), its numbers the row's `fields` (a distribution's schema is them,
## [constant SHAPES]). What every layout hands each point is [Points]: where it is, the lot it stands on (width and depth; 0 where
## a layout has none), which way it faces, and its own names (a lot's distance from the street, which block or arm it is in...);
## a layout with streets hands them too, the lines `along` follows. A region it fills is a rectangle or a disc (`shape`), less
## the `holes` written for it, where no point stands.
##
## A layout laid over a land's tiles ([Tiles]; a distribution's `tiles`, handed as `rings`) runs from tile to tile with nothing
## repeated and no seam: `scatter` and `fields`. Every other lies where its numbers put it, however far that is.
##
## `walls` and `across` are on the walls of what another distribution stood ([WallSpots]).
##
## `on` (points on the things another distribution stood), `along` a distribution's streets or a course ([Courses]), `spans`
## ([Spans]), `crossing` and `rounds` are worked by [Distribution], which has what they are laid on; [method points] makes every
## other.
##
## Pure, and the same points from the same numbers and seed on any machine ([method Roll.rng]).
##
## Test: tests/geometry/layouts_unit.gd.


## What a layout hands its distribution.
class Points:
	extends RefCounted
	## Where each point is (cm).
	var at := PackedVector2Array()
	## The lot each stands on, width and depth (cm; 0, 0 where the layout has no lots).
	var lot := PackedVector2Array()
	## The way each faces (degrees about the upright, 0 toward +z).
	var yaw := PackedFloat32Array()
	## How high each stands (cm: 0 on the floor; on another thing, its height there).
	var base := PackedFloat32Array()
	## What the layout says of each point, by name: one number a point ([constant REGISTRY]'s `names`).
	var names := {}
	## The streets a layout cuts, each a pair of points in [member streets] (from, to): what `along` follows.
	var streets := PackedVector2Array()
	## ...and how wide each of them is (cm), a pair a number, where they are not all as wide as the layout says.
	var street_wide := PackedFloat32Array()
	## The lines its points were laid along, where they were: what a copy that moves follows ([Movers]) - and how high over the
	## ground each runs (cm).
	var ways: Array[PackedVector2Array] = []
	var way_up := PackedFloat32Array()
	## ...and how wide each is (cm; 0 where nothing says).
	var way_wide := PackedFloat32Array()
	## The box the layout fills (cm).
	var extent := Rect2()
	## Whether [member streets] wind: a pair beginning where the one before it ends is the same street going on.
	var winding := false
	## How much wider each point's thing is made, for those left out round it far off ([method Tiles.scattered]); none: as it is.
	var bulk := PackedFloat32Array()
	## How each stands in space (cm), where the layout is on a form and not over the ground ([RoundForm]): one a point, or none.
	var frames: Array[Transform3D] = []
	## Whether those of [member frames] stand with their backs to what they are on, and so come forward by half their depth.
	var backed := false
	## Which stretch of street, junction to junction, each point lies on ([method cut_at_crossings]); -1 none. Kept only while
	## [member tying] is set as the points are laid; empty otherwise.
	var link := PackedInt32Array()
	var tying := false
	var _next_link := 0

	## The points from [param from] on lie on a new stretch of street.
	func tie(from: int) -> void:
		if not tying:
			return
		while link.size() < from:
			link.append(-1)
		while link.size() < at.size():
			link.append(_next_link)
		_next_link += 1

	func count() -> int:
		return at.size()

	## A name's numbers, all 0 where the layout says nothing of it.
	func named(name: String) -> PackedFloat32Array:
		if names.has(name):
			return names[name]
		var out := PackedFloat32Array()
		out.resize(at.size())
		return out

	## A point added, with what the layout says of it (a name it leaves out is 0 for it). A packed array taken out of a
	## dictionary is a copy once written, so each is put back.
	func add(p: Vector2, lot_of: Vector2, yaw_of: float, said: Dictionary, base_of := 0.0) -> void:
		at.append(p)
		lot.append(lot_of)
		yaw.append(yaw_of)
		base.append(base_of)
		for k: Variant in said:
			if not names.has(k):
				var fresh := PackedFloat32Array()
				fresh.resize(at.size() - 1)
				names[k] = fresh
		for k: Variant in names:
			var col: PackedFloat32Array = names[k]
			col.append(float(said.get(k, 0.0)))
			names[k] = col


## Places kept by the square they are in, to ask what is near a place without asking them all.
class Buckets:
	extends RefCounted
	var _cell := 1.0
	var _in := {}

	func _init(cell: float) -> void:
		_cell = maxf(cell, 0.01)

	## [param who] put at [param p]; [param mid] is kept beside it (where the whole of it is).
	func put(p: Vector2, who: int, mid := Vector2.INF) -> void:
		var c := Vector2i(floori(p.x / _cell), floori(p.y / _cell))
		if not _in.has(c):
			_in[c] = []
		(_in[c] as Array).append([p, who, mid])

	## What is in each square [param r] squares out from the one [param p] is in (0: it alone) that holds anything: an Array a
	## square, each thing in it `[where, who, mid]`.
	func ring(p: Vector2, r: int) -> Array[Array]:
		var c := Vector2i(floori(p.x / _cell), floori(p.y / _cell))
		var out: Array[Array] = []
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1, 1 if absi(dy) == r or r == 0 else 2 * r):
				var got: Variant = _in.get(c + Vector2i(dx, dy))
				if got != null:
					out.append(got as Array)
		return out

	## How far the nearest place to [param p] is, within [param most] cm (INF: none), leaving out those put as [param but].
	func nearest(p: Vector2, most: float, but := -1) -> float:
		var r := ceili(most / _cell)
		var c := Vector2i(floori(p.x / _cell), floori(p.y / _cell))
		var best := most * most
		var found := false
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				for e: Array in _in.get(c + Vector2i(dx, dy), []):
					var d := (e[0] as Vector2).distance_squared_to(p)
					if int(e[1]) != but and d < best:
						best = d
						found = true
		return sqrt(best) if found else INF


## The most points one layout makes: past it the layout stops, saying so.
const MOST := 60000
## The most points across a patch scattered closer than half a millimeter.
const FINEST := 300.0
## Not laid over tiles ([method points]); and the layouts that can be.
const NOT_TILED := Vector2i(-1, -1)
const TILED := ["scatter", "fields", "along", "crossing"]
## The layouts worked round the middle, then moved whole to their `at`.
const MOVED := ["grid", "blocks", "scatter", "spiral", "rings", "quarters"]
## The layouts whose streets run straight, and are worn into the ground where its paint asks (`streets`).
const STRAIGHT := ["blocks", "quarters"]

## A region a layout fills, or a hole in it.
const REGION := {"type": "record", "fields": {
	"shape": {"type": "choice", "options": ["rect", "disc"], "default": "rect",
		"blurb": "A rectangle `size` wide and deep, or a disc as wide as `size`'s first number."},
	"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Its middle (m)."},
	"size": {"type": "vec2", "length": true, "required": true, "blurb": "How wide (x) and deep (z) it is (m)."}}}

## Which of the names layouts hand a law are lengths ([TrueLengths]), in every layout that has them.
const LENGTHS := ["edge", "step", "wide", "over", "span", "road_from", "road_to", "bridge_long", "bridge_x", "bridge_z",
	"steps_from", "steps_to", "water_wide", "water_bed", "room", "on_h", "long", "high", "thick", "open"]
## Every layout's rows: its fields (each typed, centimeters where a length), and the names it hands each point.
const REGISTRY := {
	"one": {"label": "One",
		"blurb": "One thing, at the middle or where `at` says: the ground a place stands on, a landmark.",
		"fields": {"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Where it stands (m)."},
			"lot": {"type": "vec2", "length": true, "default": [0.0, 0.0],
				"blurb": "How wide and deep it stands (m), handed to the law as `lot_w` and `lot_d` (0: its own size)."}},
		"names": {}},
	"places": {"label": "Places",
		"blurb": "One thing at each place written: a few landmarks wherever they belong, the gates of a town, wells.",
		"fields": {"at": {"type": "list", "length": true, "of": {"type": "vec2"}, "required": true,
			"blurb": "Where each stands, [[x, z], ...] (m)."}},
		"names": {}},
	"grid": {"label": "Grid",
		"blurb": "Rows and columns at an even step, over the region: a board's chips, a field's plants, a parade.",
		"fields": {"size": {"type": "vec2", "length": true, "required": true, "blurb": "How wide and deep the grid is (m)."},
			"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Where its middle is (m)."},
			"step": {"type": "vec2", "length": true, "required": true,
				"blurb": "How far apart two columns and two rows are (m)."},
			"jitter": {"type": "fraction", "default": 0.0,
				"blurb": "How far each point strays from its place, a share of a step."},
			"shape": {"type": "choice", "options": ["rect", "disc"], "default": "rect",
				"blurb": "Whether the grid fills a rectangle or the disc inside it."},
			"turn": {"type": "angle", "default": 0.0, "blurb": "How far the whole grid is turned (degrees)."}},
		"names": {"col": "Which column, 0 at the left to 1 at the right.", "row": "Which row, 0 at the back to 1 at the front."}},
	"blocks": {"label": "Blocks",
		"blurb": "A city's grid: blocks of different sizes between streets, each block cut into lots, avenues cut across on the diagonal. A point is a lot's middle, its lot its size.",
		"fields": {"size": {"type": "vec2", "length": true, "required": true, "blurb": "How wide and deep the city is (m)."},
			"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Where its middle is (m)."},
			"block": {"type": "vec2", "length": true, "required": true,
				"blurb": "The least and most a block measures along a side (m), drawn for each row and column of blocks."},
			"street": {"type": "centimeters", "max": 40.0, "default": 1.5, "blurb": "How wide a street is (m)."},
			"lots": {"type": "vec2", "default": [1.0, 3.0],
				"blurb": "The least and most lots along a side of a block, drawn for each block."},
			"gap": {"type": "centimeters", "max": 10.0, "default": 0.15,
				"blurb": "How far apart two lots of a block stand (m)."},
			"avenues": {"type": "whole", "min": 0, "max": 8, "default": 0,
				"blurb": "How many avenues cut across the grid on a slant, no lot standing on them."},
			"avenue": {"type": "centimeters", "max": 60.0, "default": 0.0,
				"blurb": "How wide an avenue is (m; 0: twice a street)."},
			"shape": {"type": "choice", "options": ["rect", "disc"], "default": "rect",
				"blurb": "Whether the city fills a rectangle or the disc inside it."},
			"squares": {"type": "number", "min": 0.0, "max": 3.0, "default": 1.0,
				"blurb": "How large the open ground is where its streets meet, beside what their widths ask (0: they cross as they lie)."},
			"turn": {"type": "angle", "default": 0.0, "blurb": "How far the whole grid is turned (degrees)."}},
		"names": {"edge": "How far the lot's middle is from the nearest street or avenue (m).",
			"block": "The block's own number, 0 to 1: every lot of one block has the same.",
			"corner": "1 for a lot at a corner of its block, else 0."}},
	"scatter": {"label": "Scatter",
		"blurb": "Points as close as `spacing` and no closer, everywhere in the region, in no order and each turned any way: a village, a wood, a field of stones. What must face one way (its back to a cliff, its door to a road) is a `grid` with `jitter`, its law's `turn` the way it faces.",
		"fields": {"size": {"type": "vec2", "length": true, "required": true, "blurb": "How wide and deep the region is (m)."},
			"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Where its middle is (m)."},
			"spacing": {"type": "centimeters", "min": 0.05, "required": true,
				"blurb": "How close two points may stand (m)."},
			"shape": {"type": "choice", "options": ["rect", "disc"], "default": "rect",
				"blurb": "A rectangle, or the disc inside it."}},
		"names": {}},
	"lanes": {"label": "Lanes",
		"blurb": "Lanes winding out from a middle where they meet - a green, a market, a gate - side lanes leaving them, and plots along both sides of each, every plot facing its lane: a village, a hamlet, a town that grew by itself. A point is a plot's middle, its lot its size.",
		"fields": {"size": {"type": "vec2", "length": true, "required": true,
			"blurb": "How wide and deep the place is (m): its lanes end there."},
			"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Where its lanes meet (m)."},
			"lanes": {"type": "whole", "min": 0, "max": 12, "default": 4, "blurb": "How many lanes leave the middle."},
			"branches": {"type": "whole", "min": 0, "max": 8, "default": 2, "blurb": "How many side lanes leave each of them."},
			"wander": {"type": "fraction", "default": 0.5, "blurb": "How much a lane winds: 0 straight."},
			"width": {"type": "centimeters", "min": 0.1, "max": 40.0, "default": 2.0, "blurb": "How wide a lane is (m)."},
			"plot": {"type": "vec2", "length": true, "default": [7.0, 8.0],
				"blurb": "How wide along its lane and how deep back from it a plot is (m)."},
			"gap": {"type": "centimeters", "max": 60.0, "default": 1.0,
				"blurb": "How far apart two plots along a lane stand (m)."},
			"green": {"type": "centimeters", "max": 200.0, "default": 8.0,
				"blurb": "How far from the middle the first plots stand (m): the open ground where the lanes meet."},
			"lines": {"type": "list", "length": true, "of": {"type": "list", "of": {"type": "vec2"}}, "default": [],
				"blurb": "Lanes drawn by hand beside those that wind out, each a few points [[x, z], ...] (m) it bends through: a road up to a gate, out over a pass. Past `size` it goes on as open road, no plot along it."}},
		"names": {"out": "How far along its lane, 0 where it begins to 1 at its end.", "line": "Which lane, 0 to 1.",
			"edge": "How far the plot's middle is from its lane's edge (m)."}},
	"fields": {"label": "Fields",
		"blurb": "A patchwork of fields, no two alike, and points along the lines between them - hedges, walls, fences, the trees of a hedgerow. The land painted with `fields` as large is painted in the same patchwork.",
		"fields": {"size": {"type": "vec2", "length": true, "default": [250.0, 250.0],
				"blurb": "How wide and deep the patchwork is (m); the tiles it is laid over, where its row has `tiles`."},
			"field": {"type": "centimeters", "min": 4.0, "max": 400.0, "default": 40.0,
				"blurb": "How far across a field is (m)."},
			"spacing": {"type": "centimeters", "min": 0.05, "required": true,
				"blurb": "How far apart two points stand along a line (m)."}},
		"names": {"out": "How far along its line, 0 to 1.",
			"line": "The line's own number, 0 to 1: every point of one line has the same.",
			"step": "How far it is to the next point along the line (m): a piece this deep meets the next."}},
	"grown": {"label": "Grown city",
		"blurb": "A city as it grows by itself over hundreds of years: high streets out from its hearts and round them, lanes between, close together in the middle and farther apart the farther out, hugging the wall, the river or the slope they come to, and plots shoulder to shoulder along both sides of every one, each facing its street. A point is a plot's middle, its lot its size. What lies behind the plots is open: yards, gardens.",
		"fields": {"size": {"type": "vec2", "length": true, "required": true,
			"blurb": "How wide and deep the ground it may grow over is (m)."},
			"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Where the middle of that ground is (m)."},
			"where": {"type": "text", "default": "",
				"blurb": "Where a street may run: a formula over `x`, `z`, `away`, `ground`, `slope`, `wet`, `seed` and the courses' names, above 0.5 where one may (`step(wall, -5) * step(slope, 0.6)`)."},
			"hearts": {"type": "list", "length": true, "of": {"type": "vec2"}, "default": [],
				"blurb": "The places it grew from, [[x, z], ...] (m): a castle, a market, a gate. Its streets run out from them and round them, and stand closest there."},
			"reach": {"type": "centimeters", "max": 4000.0, "default": 0.0,
				"blurb": "How far out a heart is felt (m; 0: a third of the ground)."},
			"roads": {"type": "list", "of": {"type": "key"}, "default": [],
				"blurb": "The courses that were its high streets from the first: the road in by the gate."},
			"follow": {"type": "list", "of": {"type": "key"}, "default": [],
				"blurb": "The courses its streets run along beside: the wall, the river."},
			"mains": {"type": "centimeters", "min": 10.0, "max": 1000.0, "default": 70.0,
				"blurb": "How far apart its high streets are (m)."},
			"block": {"type": "vec2", "length": true, "default": [13.0, 34.0],
				"blurb": "How far apart its lanes are, and how far it is along one to the next that crosses it (m): two plots deep and a lane, for no yards."},
			"sparse": {"type": "number", "min": 1.0, "max": 6.0, "default": 2.0,
				"blurb": "How many times farther apart its streets are where no heart is near."},
			"wander": {"type": "fraction", "default": 0.5, "blurb": "How crooked it is: 0 as ordered as its ground lets it be."},
			"bend": {"type": "centimeters", "min": 10.0, "max": 2000.0, "default": 160.0,
				"blurb": "How far it is from one bend to the next (m)."},
			"turn": {"type": "angle", "default": 0.0, "blurb": "The way its streets run where nothing else says (degrees)."},
			"width": {"type": "centimeters", "min": 0.1, "max": 40.0, "default": 1.2, "blurb": "How wide a lane is (m)."},
			"main_width": {"type": "centimeters", "min": 0.1, "max": 60.0, "default": 2.2,
				"blurb": "How wide a high street is (m)."},
			"squares": {"type": "number", "min": 0.0, "max": 3.0, "default": 1.0,
				"blurb": "How large the open squares are where three or more of its ways meet, beside what the ways that come in ask by their number and width (0: none, the ways crossing as they lie). Nothing is built on one; a row of your own may stand a well, a tree or a stall there."},
			"plot": {"type": "vec2", "length": true, "default": [4.0, 5.0],
				"blurb": "How wide along its street and how deep back from it a plot is (m)."},
			"vary": {"type": "fraction", "default": 0.3, "blurb": "How much one plot differs from the next in size."},
			"gap": {"type": "centimeters", "max": 60.0, "default": 0.1,
				"blurb": "How far apart two plots along a street stand (m)."}},
		"names": {"out": "How far along its street, 0 to 1.", "line": "Which street, 0 to 1.",
			"edge": "How far the plot's middle is from its street's edge (m).", "main": "1 on a high street, 0 on a lane.",
			"heart": "How near a heart it is, 1 in one to 0 as far out as it is felt."}},
	"crossing": {"label": "Crossings",
		"blurb": "A point wherever two lines meet: a gate where a road goes through the wall, a bridge where one goes over the river. Each faces across the line `of` names, toward its right side. Over water, a thing about as long as the water is wide is a bridge and is set by itself, whatever its law says of `w`, `d`, `h`, `lift` and `turn`: along its road from the top of one bank to the top of the other - in a gorge, high over the water - its deck level, or at the road's level at both ends (`uneven`), its feet on the bed, as wide as the road; its law says only which are kept and how they are colored. Short crossings and long ones may have bridges of different kinds: several members, and a `pick` in its law that reads `bridge_long`. None stands where no road comes to both banks, or none could go on from the top of one.",
		"fields": {"of": {"type": "key", "required": true, "blurb": "The course that is crossed."},
			"with": {"type": "list", "of": {"type": "key"}, "required": true,
				"blurb": "What crosses it: courses, or rows written before this one whose streets do."},
			"apart": {"type": "centimeters", "max": 2000.0, "default": 0.0,
				"blurb": "How far apart two of them are at the least (m): the first written is kept."},
			"uneven": {"type": "choice", "options": ["steps", "slope"], "default": "steps",
				"blurb": "How a bridge goes over where one bank is higher: `steps` lays it level at the higher bank, its legs straight under it, with a flight of steps down to the road on the other side, for a place walked or ridden through; `slope` slants its deck from one to the other, for a road with traffic."}},
		"names": {"with": "Which of what crosses it, 0 the first to 1 the last.",
			"wide": "How wide the road that crosses it there is (m).",
			"skew": "How far off square the two meet (degrees): a `turn` of as much sets a thing along its road.",
			"over": "`span` straight across what is crossed, whatever the road's way.",
			"span": "How long a thing set there along what crosses must be to reach dry ground at both ends (m; 0 where it is dry, 999 where the water has no near shore): kept by `step(span, 90)` no bridge is built out over a lake.",
			"bridged": "1 where a road goes over water there from bank to bank, -1 where it meets water and does not come to both banks, 0 on dry ground.",
			"road_from": "How high the road is where it comes to the bridge (m).",
			"road_to": "...and where it leaves it.", "bridge_long": "How far that is, along the road (m).",
			"bridge_x": "Where the bridge's own middle is (m): the point itself is over the middle of the water, which is elsewhere where one bank is wider.",
			"bridge_z": "...along z.",
			"steps_from": "How far its steps run where the road comes to it (m, part of `bridge_long`; 0 none).",
			"steps_to": "...and where it leaves it.",
			"water_wide": "How wide the water is under it, along the road (m).",
				"water_bed": "How high the bed under it lies (m)."}},
	"rounds": {"label": "Rounds",
		"blurb": "Points along wandering loops in the air or on the ground, round a place or round each thing another row stood: what birds fly, where a patrol walks. For a row that `moves`.",
		"fields": {"of": {"type": "key", "default": "",
			"blurb": "The distribution whose things are gone round, written before this one."},
			"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Where they go round, with none named (m)."},
			"count": {"type": "vec2", "default": [1.0, 1.0],
				"blurb": "The least and most loops round each (a fraction is a chance of one more)."},
			"radius": {"type": "vec2", "length": true, "default": [20.0, 60.0],
				"blurb": "How far out they go, the least and the most (m)."},
			"up": {"type": "vec2", "length": true, "default": [15.0, 40.0],
				"blurb": "How high over the ground there, the least and the most (m)."},
			"spacing": {"type": "centimeters", "min": 0.05, "required": true,
				"blurb": "How far apart two points of a loop are (m)."}},
		"names": {"out": "How far round its loop, 0 to 1.", "line": "Which loop, 0 to 1."}},
	"spiral": {"label": "Spiral",
		"blurb": "Arms winding out from a middle with open ground between them - water, a park, nothing - like a vortex or a galaxy. Each point faces along its arm.",
		"fields": {"radius": {"type": "centimeters", "min": 1.0, "required": true,
				"blurb": "How far out the arms reach (m)."},
			"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Where its middle is (m)."},
			"inner": {"type": "centimeters", "default": 0.0,
				"blurb": "How far out the arms begin (m): inside it, the middle is open."},
			"arms": {"type": "whole", "min": 1, "max": 12, "default": 3, "blurb": "How many arms."},
			"turns": {"type": "number", "min": 0.0, "max": 4.0, "default": 0.75,
				"blurb": "How far round an arm winds from its start to its end (turns)."},
			"width": {"type": "fraction", "default": 0.5,
				"blurb": "How much of the way round from one arm to the next an arm takes; the rest is open."},
			"spacing": {"type": "centimeters", "min": 0.05, "required": true,
				"blurb": "How close two points may stand (m)."}},
		"names": {"arm": "Which arm, 0 to 1.", "out": "How far out along its arm, 0 at its start to 1 at its end.",
			"edge": "How far the point is from its arm's nearer side (m)."}},
	"rings": {"label": "Rings",
		"blurb": "Rings of lots round a middle with ring roads between them: a city round a hill, a castle's walls, a target.",
		"fields": {"radius": {"type": "centimeters", "min": 1.0, "required": true,
				"blurb": "How far out the outermost ring reaches (m)."},
			"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Where its middle is (m)."},
			"inner": {"type": "centimeters", "default": 0.0, "blurb": "How far out the first ring begins (m)."},
			"rings": {"type": "whole", "min": 1, "max": 40, "default": 4, "blurb": "How many rings."},
			"road": {"type": "centimeters", "max": 40.0, "default": 1.5,
				"blurb": "How wide the road between two rings is (m)."},
			"spacing": {"type": "centimeters", "min": 0.05, "required": true,
				"blurb": "How far apart two lots of a ring stand along it (m)."}},
		"names": {"ring": "Which ring, 0 the innermost to 1 the outermost.",
			"edge": "How far the point is from the nearer road (m)."}},
	"form": RoundForm.LAYOUT,
	"flowing": Flowing.LAYOUT,
	"quarters": Quarters.LAYOUT,
	"spans": Spans.LAYOUT,
	"shelves": {"label": "Shelves of a crater",
		"blurb": "Places along the shelves of a crater's walls (the land's `torn`), each facing the crater's middle: houses with their backs to the rock, a rail or lamps along the edge. Each shelf has a lane along its edge that `along` follows.",
		"fields": {"which": {"type": "whole", "min": 0, "max": TornLand.MOST - 1, "default": 0,
				"blurb": "Which crater, 0 the first the land tells."},
			"shelf": {"type": "vec2", "default": [0.0, 13.0],
				"blurb": "The first and the last shelf, 0 the highest; the last one there is runs round the floor."},
			"spacing": {"type": "centimeters", "min": 0.05, "required": true,
				"blurb": "How far apart two places are along a shelf (m)."},
			"gap": {"type": "centimeters", "max": 60.0, "default": 0.1,
				"blurb": "How far apart two plots stand (m): what is left is the lot's width."},
			"lane": {"type": "centimeters", "max": 60.0, "default": 2.0,
				"blurb": "How wide the lane along the edge is (m): a plot is as deep as the shelf is wide, less this."},
			"deep": {"type": "centimeters", "max": 200.0, "default": 0.0,
				"blurb": "How deep a plot is at the most (m; 0: all the shelf has room for)."},
			"side": {"type": "choice", "options": ["back", "front"], "default": "back",
				"blurb": "`back` against the wall behind the shelf, `front` along its edge, over the drop."},
			"off": {"type": "centimeters", "max": 200.0, "default": 0.0,
				"blurb": "How far off the wall behind it a plot's back stands (m): what is built before something else along the same wall."},
			"storeys": {"type": "whole", "min": 1, "max": 40, "default": 1,
				"blurb": "How many places stand straight over one another at each, so a sheer wall (a crater of one shelf, its `floor` 0.9) is faced from its foot to its rim and leans nowhere: the law lifts each by its `storey`, `lift` = `storey * 27` with an `h` of 27."}},
		"names": {"shelf": "Which shelf, 0 the highest to 1 the lowest.",
			"storey": "Which storey it is, 0 the one that stands on the shelf.", "out": "How far round the crater, 0 to 1.",
			"room": "How wide the shelf is there (m)."}},
	"along": {"label": "Along",
		"blurb": "Points at an even step along lines: the `points` written, or the streets of the distribution `of` names - lamps down a road, trees along a river. Each faces along its line; on either side a `turn` of 90 faces it toward the line, of -90 away - a stall to its street.",
		"fields": {"points": {"type": "list", "length": true, "of": {"type": "vec2"}, "default": [],
				"blurb": "A line's points, [[x, z], ...] (m); none where `of` names a distribution whose streets it follows."},
			"of": {"type": "key", "default": "", "blurb": "What it follows: a distribution written before this one, by its streets - or a course, as far out as its row's `tiles` say (none: from horizon to horizon)."},
			"spacing": {"type": "centimeters", "min": 0.05, "required": true,
				"blurb": "How far apart two points stand along a line (m)."},
			"side": {"type": "centimeters", "min": -100.0, "max": 100.0, "default": 0.0,
				"blurb": "How far to each side of the line the points stand (m; 0: on it). With `edge`, below 0 is inside the edge: -0.5 a car parked along the kerb."},
			"edge": {"type": "toggle", "default": false,
				"blurb": "Whether `side` is measured from the edge of the street or road, however wide it is, and not from its middle: lamps, trees and walls that never stand in the way."},
			"at": {"type": "choice", "options": ["steps", "between", "corners"], "default": "steps",
				"blurb": "`steps` a point at each step and both ends; `between` one in the middle of each step, so pieces as deep as `step` meet end to end all along it - a wall, a fence; `corners` one at each point the line bends at - a wall's towers."},
			"gaps": {"type": "fraction", "default": 0.0,
				"blurb": "How many of its points are left out, here and there and each side by itself: 0.6 the lamps of an old street, 0 a runway's."},
			"stray": {"type": "vec2", "length": true, "default": [0.0, 0.0],
				"blurb": "How far a point may stray from its place, [along the line, away from it] (m): most a little, a few far, nearer the wall beside them."},
			"bunches": {"type": "vec2", "length": true, "default": [0.0, 0.0],
				"blurb": "Points only in bunches, [how far apart two are, how wide one is] (m), each drawn anew, and the line bare between: rocks off a coast, boulders under a cliff, reeds in stands - whatever nobody set out. [0, 0]: all along it."},
			"closed": {"type": "toggle", "default": false,
				"blurb": "Whether the line written comes back to its first point: a wall all round."}},
		"names": {"out": "How far along its line, 0 to 1.", "line": "Which line, 0 to 1.",
			"step": "How far it is to the next point along the line (m).",
			"wide": "How wide the street or road it is laid on is (m; 0 where nothing says): `step(2, wide)` in `keep` leaves out the narrow lanes.",
			"bunch": "With `bunches`: which bunch it is in, a draw 0 to 1 the same for all of one: how far out they lie, how large they are.",
			"amid": "With `bunches`: how near its bunch's middle, 0 its edge to 1: the tallest stand there."}},
	"on": {"label": "On",
		"blurb": "Points on the things another distribution stood: on their tops, up their sides, at their feet - the lights on a city's roofs and ledges, birds on the trees.",
		"fields": {"of": {"type": "key", "required": true, "blurb": "The distribution they stand on, written before this one."},
			"where": {"type": "choice", "options": ["top", "over", "ridge", "side", "foot", "middle", "round", "rim"],
				"default": "top",
				"blurb": "On top of each; `over` it anywhere, on its own surface there and on the highest of them where they run together - what lies on heaps, dunes and boulders; along the highest line of its roof (`ridge`: birds in a row there, snow, finials), somewhere up its sides, or on the ground at its foot; `middle` at its own middle, its foot where the thing's is, for a part of it drawn apart - a mill's sails; `round` all round it on the ground, `out` from its sides, a point every `spacing`, each facing along its side - a garden's fence, a hedge; `rim` the same round the edge of its top - battlements."},
			"count": {"type": "vec2", "default": [1.0, 1.0],
				"blurb": "The least and most points on each thing, drawn for each (a fraction is a chance of one more); `round` and `rim`: a chance, 0 to 1, that a thing has them at all, drawn between the two."},
			"room": {"type": "centimeters", "max": 100.0, "default": 0.0,
				"blurb": "`top`: how wide a level stretch of roof it needs (m): what stands there, its widest way. It is then set on the roof under it, a terrace or within a parapet, clear of every edge, and left out where there is no such place; 0 sets it at the thing's full height, anywhere over it."},
			"spacing": {"type": "centimeters", "min": 0.05, "default": 1.0,
				"blurb": "How far apart two points stand, `round` and `rim` (m)."},
			"out": {"type": "centimeters", "min": -20.0, "max": 100.0, "default": 1.0,
				"blurb": "How far out from its sides they stand, `round` (m); `rim` from the edge of its top, below 0 in from it."},
			"gate": {"type": "fraction", "default": 0.0,
				"blurb": "`round`: how much of the side it faces is left open in the middle, a way in."}},
		"names": {"on_h": "How tall the thing it stands on is (m).", "up": "How far up the thing, 0 its foot to 1 its top.",
			"step": "How far it is to the next point round it (m): a piece this deep meets the next.",
			"on_own": "The number of the thing it stands on, 0 to 1: every point on one thing has the same."}},
	"walls": {"label": "On walls",
		"blurb": "Places on the walls of the things another distribution stood, each facing out of its wall: at a wall's foot, where `up` is [0, 0] - a bench, barrels, a stall's back to a house - or hung up it - a sign, a banner, an awning over a door, a flower box. A thing is set with its back to the wall by itself, and hangs only where there is wall behind it.",
		"fields": {"of": {"type": "key", "required": true,
			"blurb": "The distribution whose walls they are, written before this one."},
			"side": {"type": "choice", "options": ["front", "any", "back"], "default": "front",
				"blurb": "`front` the side a thing faces (its street's, where its layout turns it to one), `back` the other, `any` one of its four."},
			"count": {"type": "vec2", "default": [1.0, 1.0],
				"blurb": "The least and most on each thing, drawn for each (a fraction is a chance of one more)."},
			"up": {"type": "vec2", "length": true, "default": [0.0, 0.0],
				"blurb": "How high over the thing's foot its own foot hangs, the least and the most (m); [0, 0] stands it on the ground there."},
			"along": {"type": "vec2", "default": [-0.8, 0.8],
				"blurb": "Where along the wall, from and to: -1 its left end as it is faced, 0 its middle, 1 its right."},
			"room": {"type": "vec2", "length": true, "default": [0.0, 0.0],
				"blurb": "How wide and tall a stretch of even wall it needs (m): its own width and height, so it never bridges a step or hangs past a corner."},
			"open": {"type": "centimeters", "max": 200.0, "default": 0.0,
				"blurb": "How far ahead of the wall no other thing of that distribution stands (m; 0: not asked): a wall on a street or a square, never one against its neighbor."}},
		"names": {"on_h": "How tall the thing it stands on is (m).", "up": "How far up the thing, 0 its foot to 1 its top.",
			"on_own": "The number of the thing it stands on, 0 to 1: every point on one thing has the same."}},
	"across": {"label": "Across",
		"blurb": "Lines from the wall of a thing another distribution stood straight across to the wall it looks at, over a street: bunting, a washing line, a cable, lanterns on a wire. Each point is the middle of one; a thing's width is stretched along it from wall to wall by itself.",
		"fields": {"of": {"type": "key", "required": true,
			"blurb": "The distribution whose walls they hang between, written before this one."},
			"side": {"type": "choice", "options": ["front", "any"], "default": "front",
				"blurb": "`front` from the side a thing faces, `any` from any of its four."},
			"count": {"type": "vec2", "default": [0.0, 1.0],
				"blurb": "The least and most from each thing, drawn for each (a fraction is a chance of one more)."},
			"up": {"type": "vec2", "length": true, "default": [2.0, 3.0],
				"blurb": "How high over the thing's foot its own foot hangs, the least and the most (m): clear of what goes by under it."},
			"span": {"type": "vec2", "length": true, "default": [1.0, 12.0], "blurb": "The narrowest and widest it crosses (m)."},
			"along": {"type": "vec2", "default": [-0.8, 0.8],
				"blurb": "Where along the wall, from and to: -1 its left end, 1 its right."},
			"apart": {"type": "centimeters", "max": 500.0, "default": 0.0,
				"blurb": "How far apart two of them are at the least (m)."}},
		"names": {"on_h": "How tall the thing it stands on is (m).", "up": "How far up the thing, 0 its foot to 1 its top.",
			"on_own": "The number of the thing it stands on, 0 to 1.", "span": "How far it is from wall to wall (m)."}},
	"strung": {"label": "Strung",
		"blurb": "A NET OF LINES hung between things: wires from pole to pole and to the houses, cables along the walls, strings over the streets - or none. Its members are the poles it stands itself where no support is near; its law is not worked, and its `colors` may name a set for `line`.",
		"fields": {"of": {"type": "key", "default": "",
			"blurb": "The distribution of houses its lines go to, written before it."},
			"with": {"type": "list", "of": {"type": "key"}, "default": [],
				"blurb": "The distributions whose things hold its lines: poles, written before it."},
			"clear": {"type": "list", "of": {"type": "key"}, "default": [],
				"blurb": "Other distributions its lines keep clear of: trees, towers."},
			"kind": {"type": "key", "default": "", "blurb": "The kind of net it is; none hangs nothing."},
			"how": {"type": "data", "blurb": "Any of a net's numbers set over its kind's."}},
		"names": {}},
	"on_lines": {"label": "On lines",
		"blurb": "Places along the lines another distribution of `strung` hung, each turned along its line and hanging from it: little flags, lanterns, lamps, whatever is hung on a line.",
		"fields": {"of": {"type": "key", "required": true,
			"blurb": "The distribution whose lines they are, written before this one."},
			"which": {"type": "choice", "options": ["any", "trunk", "drop", "over", "mess", "wall"], "default": "any",
				"blurb": "Only lines of one use: `trunk` from support to support, `over` over a crossing or a street, `drop` to a house, `mess` needless ones, `wall` along a wall."},
			"share": {"type": "fraction", "default": 1.0, "blurb": "The share of those lines that carry any."},
			"longer": {"type": "centimeters", "max": 400.0, "default": 0.0, "blurb": "Only lines at least so long (m)."},
			"spacing": {"type": "centimeters", "min": 0.05, "max": 400.0, "default": 1.0,
				"blurb": "How far apart they hang along a line (m)."}},
		"names": {"line": "The number of the line it hangs on, 0 to 1: every point on one line has the same.",
			"along": "How far along its line it is, 0 to 1.", "long": "How long its line is (m)."}},
}

## Each layout as the shape a distribution's `layout` is checked by ([Schema] `one_of`, by `use`).
static var SHAPES := _shapes()


static func _shapes() -> Dictionary:
	var shapes := {}
	for k: Variant in REGISTRY:
		var fields: Dictionary = (REGISTRY[k] as Dictionary)["fields"]
		var f := fields.duplicate()
		f["use"] = {"type": "key", "required": true, "blurb": "Which layout."}
		f["holes"] = {"type": "list", "of": REGION, "default": [], "blurb": "Where no point stands."}
		shapes[k] = {"type": "record", "fields": f}
	# (a quarter is laid by any of these, checked as it would be alone)
	var laid := {}
	for k: String in Quarters.LAID:
		laid[k] = shapes[k]
	var quarter := Quarters.QUARTER.duplicate()
	quarter["lay"] = {"type": "one_of", "by": "use", "required": true, "shapes": laid}
	var fields: Dictionary = (shapes["quarters"] as Dictionary)["fields"]
	var of := (fields["quarters"] as Dictionary).duplicate()
	of["of"] = {"type": "record", "fields": quarter}
	fields["quarters"] = of
	return {"type": "one_of", "by": "use", "shapes": shapes}


## The points layout [param spec] makes (its `use` and its numbers, as its row's fields say, every default laid in), drawn from
## [param seed]. `on` and `along` a distribution are [Distribution]'s; asked here, they make none.
##
## Over a land's tiles where [param rings] (the nearest and farthest tiles out, x to y) is handed: fewer far off as [param thin]
## says ([method Tiles.kept]), [param share] of them all.
##
## [param site] is the ground a `grown` city grows on ([StreetGrowth.Site]; none: open and level).
static func points(spec: Dictionary, seed: int, rings := NOT_TILED, thin: Array = [], share := 1.0,
		site: StreetGrowth.Site = null) -> Points:
	var use := String(spec.get("use", ""))
	var out := Points.new()
	match use:
		"one":
			var lot := _v2(spec, "lot", Vector2.ZERO)
			out.add(_v2(spec, "at", Vector2.ZERO), lot, 0.0, {})
			out.extent = Rect2(_v2(spec, "at", Vector2.ZERO) - lot * 0.5, lot)
		"places":
			for p: Variant in spec.get("at", []):
				var at := _v2({"p": p}, "p", Vector2.ZERO)
				out.extent = out.extent.expand(at) if out.count() > 0 else Rect2(at, Vector2.ZERO)
				out.add(at, Vector2.ZERO, 0.0, {})
		"grid":
			_grid(spec, seed, out)
		"blocks":
			_blocks(spec, seed, out)
		"lanes":
			_lanes(spec, seed, out)
		"grown":
			StreetGrowth.lay(spec, seed, site, out)
		"fields":
			_fields(spec, seed, rings, thin, share, out)
		"scatter" when rings != NOT_TILED:
			Tiles.scattered(rings.x, rings.y, float(spec.get("spacing", 1.0)), seed, thin, share, out)
		"scatter":
			var size := _v2(spec, "size", Vector2.ONE)
			var disc := String(spec.get("shape", "rect")) == "disc"
			out.extent = Rect2(-size * 0.5, size)
			for p in poisson(out.extent, float(spec.get("spacing", 1.0)), seed, "scatter"):
				if not disc or _in_disc(p, Vector2.ZERO, size.x * 0.5):
					out.add(p, Vector2.ZERO, Roll.rng(seed, "scatter yaw %d" % out.count()).randf() * 360.0, {})
		"spiral":
			_spiral(spec, seed, out)
		"rings":
			_rings(spec, seed, out)
		"flowing":
			Flowing.lay(spec, seed, out)
		"quarters":
			Quarters.lay(spec, seed, out)
		"along":
			var pts := PackedVector2Array()
			for p: Variant in spec.get("points", []):
				pts.append(Vector2(float((p as Array)[0]), float((p as Array)[1])))
			if pts.size() >= 2 and bool(spec.get("closed", false)):
				pts.append(pts[0])
			if pts.size() >= 2:
				out.ways.append(pts)
			if pts.size() > 2 or pts.size() == 2 and String(spec.get("at", "steps")) != "steps":
				along_chain(pts, spec, 0.0, out)
			elif pts.size() >= 2:
				var lines := PackedVector2Array()
				for i in pts.size() - 1:
					lines.append(pts[i])
					lines.append(pts[i + 1])
				along(lines, float(spec.get("spacing", 1.0)), float(spec.get("side", 0.0)), out)
		_:
			pass
	if MOVED.has(use) and rings == NOT_TILED:
		var by := _v2(spec, "at", Vector2.ZERO)
		if by != Vector2.ZERO:
			for i in out.at.size():
				out.at[i] += by
			for i in out.streets.size():
				out.streets[i] += by
			out.extent.position += by
	if use == "along":
		out = strayed(out, spec, seed)
	return without_holes(out, spec.get("holes", []) as Array)


## [param from] less every point in one of [param holes] (each a [constant REGION]).
static func without_holes(from: Points, holes: Array) -> Points:
	if holes.is_empty():
		return from
	var kept := PackedInt32Array()
	for i in from.count():
		var hit := false
		for h: Variant in holes:
			hit = hit or in_region(from.at[i], h as Dictionary)
		if not hit:
			kept.append(i)
	return _only(from, kept)


## [param from]'s points within [param rect] (cm) alone.
static func within(from: Points, rect: Rect2) -> Points:
	var kept := PackedInt32Array()
	for i in from.count():
		if rect.has_point(from.at[i]):
			kept.append(i)
	return from if kept.size() == from.count() else _only(from, kept)


static func _only(from: Points, kept: PackedInt32Array) -> Points:
	var out := Points.new()
	out.streets = from.streets
	out.street_wide = from.street_wide
	out.ways = from.ways
	out.way_up = from.way_up
	out.way_wide = from.way_wide
	out.winding = from.winding
	out.extent = from.extent
	for i in kept:
		if not from.link.is_empty():
			out.link.append(from.link[i] if i < from.link.size() else -1)
		var said := {}
		for k: Variant in from.names:
			said[k] = (from.names[k] as PackedFloat32Array)[i]
		out.add(from.at[i], from.lot[i], from.yaw[i], said, from.base[i] if i < from.base.size() else 0.0)
		if i < from.bulk.size():
			out.bulk.append(from.bulk[i])
		if i < from.frames.size():
			out.frames.append(from.frames[i])
	out.backed = from.backed
	return out


## Points [param from] along lines, those kept that lie in bunches as [param spec] says (`along`'s `bunches`), by [param seed]:
## each side of each line has its own, and each point is told which it is in and how near its middle.
static func bunched(from: Points, spec: Dictionary, seed: int) -> Points:
	var apart := _v2(spec, "bunches", Vector2.ZERO)
	if apart.x <= 0.0 or apart.y <= 0.0 or from.count() == 0:
		return from
	var out_by := from.named("out")
	var which := from.named("line")
	# (a point each side of the line, one after the other, or one on it)
	var sides := 2 if from.count() > 1 and out_by[0] == out_by[1] and which[0] == which[1] else 1
	var kept := PackedInt32Array()
	var bunch := PackedFloat32Array()
	var amid := PackedFloat32Array()
	bunch.resize(from.count())
	amid.resize(from.count())
	for side in sides:
		var dice := RandomNumberGenerator.new()
		dice.seed = hash([seed, "bunched", side])
		var gone := 0.0
		var middle := 0.0
		var half := 0.0
		var own := 0.0
		for i in range(side, from.count(), sides):
			var begins := i < sides or which[i] != which[i - sides] or out_by[i] < out_by[i - sides]
			gone = 0.0 if begins else gone + from.at[i].distance_to(from.at[i - sides])
			while begins or gone > middle + half:
				middle = dice.randf() * apart.x if begins else middle + half + dice.randf_range(0.35, 1.65) * apart.x
				half = apart.y * dice.randf_range(0.2, 0.8)
				middle += 0.0 if begins else half
				own = dice.randf()
				begins = false
			if absf(gone - middle) <= half:
				kept.append(i)
				bunch[i] = own
				amid[i] = 1.0 - absf(gone - middle) / half
	kept.sort()
	from.names["bunch"] = bunch
	from.names["amid"] = amid
	return _only(from, kept)


## Points [param from] along a line, some left out and the rest strayed as [param spec] says (`along`'s `bunches`, `gaps` and
## `stray`), by [param seed].
static func strayed(from: Points, spec: Dictionary, seed: int) -> Points:
	from = bunched(from, spec, seed)
	var gaps := float(spec.get("gaps", 0.0))
	var stray := _v2(spec, "stray", Vector2.ZERO)
	if gaps <= 0.0 and stray == Vector2.ZERO:
		return from
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([seed, "strayed"])
	var kept := PackedInt32Array()
	for i in from.count():
		var there := dice.randf() >= gaps
		var on := dice.randf_range(-1.0, 1.0)
		var off := dice.randf()
		if not there:
			continue
		var yaw := deg_to_rad(from.yaw[i])
		var dir := Vector2(sin(yaw), cos(yaw))
		from.at[i] += dir * on * stray.x + Vector2(-dir.y, dir.x) * off * off * stray.y
		kept.append(i)
	return _only(from, kept)


## Whether [param p] is in region [param r] ([constant REGION]).
static func in_region(p: Vector2, r: Dictionary) -> bool:
	var at := _v2(r, "at", Vector2.ZERO)
	var size := _v2(r, "size", Vector2.ZERO)
	if String(r.get("shape", "rect")) == "disc":
		return _in_disc(p, at, size.x * 0.5)
	return absf(p.x - at.x) <= size.x * 0.5 and absf(p.y - at.y) <= size.y * 0.5


## Points along [param lines] (pairs of ends, each a line), [param spacing] apart along each, [param side] to each side of it
## (0: on it), each facing along its line, added to [param out].
static func along(lines: PackedVector2Array, spacing: float, side: float, out: Points) -> void:
	var n_lines := lines.size() / 2
	var step := maxf(spacing, 0.05)
	for li in n_lines:
		var a := lines[li * 2]
		var b := lines[li * 2 + 1]
		var length := a.distance_to(b)
		if length < 0.001:
			continue
		var dir := (b - a) / length
		var across := Vector2(-dir.y, dir.x)
		var yaw := rad_to_deg(atan2(dir.x, dir.y))
		var n := maxi(1, int(floor(length / step)))
		for k in n + 1:
			if out.count() >= MOST:
				return
			var f := float(k) / float(n)
			var p := a.lerp(b, f)
			var said := {"out": f, "line": float(li) / float(maxi(n_lines - 1, 1))}
			if side > 0.0:
				out.add(p + across * side, Vector2.ZERO, yaw, said)
				out.add(p - across * side, Vector2.ZERO, yaw + 180.0, said)
			else:
				out.add(p, Vector2.ZERO, yaw, said)
		out.extent = (out.extent if out.extent.has_area() else Rect2(a, Vector2.ZERO)).expand(a).expand(b)


## Points along the streets [param lines] (pairs of ends) that wind ([member Points.winding]): each street followed whole round
## its bends ([method along_chain], as [param spec] says).
##
## Each street is as wide as its first pair in [param wide], or [param width] where it has none.
static func along_winding(lines: PackedVector2Array, spec: Dictionary, out: Points, wide := PackedFloat32Array(), width := 0.0) \
		-> void:
	var widths := PackedFloat32Array()
	var at := 0
	var ways := chains(lines)
	for way in ways:
		widths.append(wide[at] if at < wide.size() else width)
		at += way.size() - 1
	along_ways(ways, spec, out, widths)


## Points along each of [param ways], as [param spec] (`along`'s numbers) says, each as wide as [param widths] has it, or [param
## width] (cm).
static func along_ways(ways: Array[PackedVector2Array], spec: Dictionary, out: Points, widths := PackedFloat32Array(),
		width := 0.0) -> void:
	out.ways = ways
	out.way_wide = PackedFloat32Array()
	var edge := bool(spec.get("edge", false))
	for i in ways.size():
		var wide := widths[i] if i < widths.size() else width
		out.way_wide.append(wide)
		var lay := spec
		if edge:
			lay = spec.duplicate()
			lay["side"] = maxf(float(spec.get("side", 0.0)) + wide * 0.5, 0.01)
		along_chain(ways[i], lay, float(i) / float(maxi(ways.size() - 1, 1)), out, wide)


## The streets [param lines] (pairs of ends) cut where any other crosses or meets them, each in order from its start: every
## junction is the end of a pair, so pieces laid `between` end at it and a stretch from junction to junction is one pair.
static func cut_at_crossings(lines: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := lines.size() / 2
	for i in n:
		var a := lines[i * 2]
		var b := lines[i * 2 + 1]
		var ab := b - a
		var length := ab.length()
		if length < 0.001:
			continue
		var cuts: Array[float] = [0.0, 1.0]
		for j in n:
			if j == i:
				continue
			var c := lines[j * 2]
			var cd := lines[j * 2 + 1] - c
			var den := ab.cross(cd)
			if absf(den) < 0.000001:
				continue
			var t := (c - a).cross(cd) / den
			var u := (c - a).cross(ab) / den
			var slack := 0.01 / length
			if t > slack and t < 1.0 - slack and u >= -0.01 / maxf(cd.length(), 0.001) and u <= 1.0 + 0.01 \
				/ maxf(cd.length(), 0.001):
				cuts.append(t)
		cuts.sort()
		for k in cuts.size() - 1:
			if cuts[k + 1] - cuts[k] > 0.001 / length:
				out.append(a + ab * cuts[k])
				out.append(a + ab * cuts[k + 1])
	return out


## The streets [param lines] (pairs of ends) as whole lines: a pair beginning where the one before it ends goes on with it.
static func chains(lines: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var cur := PackedVector2Array()
	for k in lines.size() / 2:
		if cur.is_empty() or not cur[cur.size() - 1].is_equal_approx(lines[k * 2]):
			if cur.size() >= 2:
				out.append(cur)
			cur = PackedVector2Array([lines[k * 2]])
		cur.append(lines[k * 2 + 1])
	if cur.size() >= 2:
		out.append(cur)
	return out


## Points along the one line [param pts], round its bends, numbered [param line] (0 to 1), as [param spec] (`along`'s numbers)
## says: its `spacing`, `side` and `at`.
static func along_chain(pts: PackedVector2Array, spec: Dictionary, line: float, out: Points, wide := 0.0) -> void:
	var spacing := maxf(float(spec.get("spacing", 1.0)), 0.05)
	var side := float(spec.get("side", 0.0))
	var at := String(spec.get("at", "steps"))
	if at == "corners":
		var shut := pts[0].is_equal_approx(pts[pts.size() - 1])
		for i in pts.size() - (1 if shut else 0):
			var next := pts[mini(i + 1, pts.size() - 1)] - pts[mini(i, pts.size() - 2)]
			_put(pts[i], next.normalized(), side,
				{"out": float(i) / float(maxi(pts.size() - 1, 1)), "line": line, "step": spacing, "wide": wide}, out)
		return
	if at == "between":
		# each straight of it in whole pieces, so a piece never cuts a corner
		for i in pts.size() - 1:
			var length := pts[i].distance_to(pts[i + 1])
			if length < 0.001:
				continue
			var n := maxi(1, roundi(length / spacing))
			var first := out.count()
			for k in n:
				var f := (float(k) + 0.5) / float(n)
				_put(pts[i].lerp(pts[i + 1], f), (pts[i + 1] - pts[i]) / length, side,
					{"out": (float(i) + f) / float(pts.size() - 1), "line": line, "step": length / n, "wide": wide}, out)
			out.tie(first)
		return
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var steps := maxi(1, int(floor(total / spacing)))
	var gone := 0.0
	var seg := 0
	var first := out.count()
	for k in steps + 1:
		var want := total * float(k) / float(steps)
		while seg < pts.size() - 2 and gone + pts[seg].distance_to(pts[seg + 1]) < want:
			gone += pts[seg].distance_to(pts[seg + 1])
			seg += 1
			out.tie(first)
			first = out.count()
		var length := maxf(pts[seg].distance_to(pts[seg + 1]), 0.0001)
		_put(pts[seg].lerp(pts[seg + 1], clampf((want - gone) / length, 0.0, 1.0)), (pts[seg + 1] - pts[seg]) / length, side,
			{"out": float(k) / float(steps), "line": line, "step": total / steps, "wide": wide}, out)
	out.tie(first)


## A point at [param p] of a line running [param dir], or one [param side] to each side of it, facing along it.
static func _put(p: Vector2, dir: Vector2, side: float, said: Dictionary, out: Points) -> void:
	if out.count() >= MOST:
		return
	var yaw := rad_to_deg(atan2(dir.x, dir.y))
	out.extent = (out.extent if out.extent.has_area() else Rect2(p - Vector2.ONE * 0.01, Vector2.ONE * 0.02)).expand(p)
	if side > 0.0:
		var across := Vector2(-dir.y, dir.x)
		out.add(p + across * side, Vector2.ZERO, yaw, said)
		out.add(p - across * side, Vector2.ZERO, yaw + 180.0, said)
	else:
		out.add(p, Vector2.ZERO, yaw, said)


## Points no closer than [param spacing] filling [param box], in no order (Bridson's sampling): the same box, spacing, seed and
## salt give the same points.
static func poisson(box: Rect2, spacing: float, seed: int, salt: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	# (no closer than there is room to count them in: a small patch may be as fine as it is small)
	var r := maxf(spacing, minf(0.05, maxf(box.size.x, box.size.y) / FINEST))
	var cell := r / sqrt(2.0)
	var nx := maxi(1, int(ceil(box.size.x / cell)))
	var nz := maxi(1, int(ceil(box.size.y / cell)))
	if nx * nz > MOST * 4:
		push_error("ghost: Layouts - %d by %d cells for spacing %.2f m over %s: past the most a layout fills" % [nx, nz, r, box])
		return out
	var grid := PackedInt32Array()
	grid.resize(nx * nz)
	grid.fill(-1)
	var dice := Roll.rng(seed, "poisson " + salt)
	var active := PackedInt32Array()
	var first := box.position + Vector2(dice.randf() * box.size.x, dice.randf() * box.size.y)
	out.append(first)
	grid[_cell_of(first, box, cell, nx, nz)] = 0
	active.append(0)
	var r2 := r * r
	while not active.is_empty() and out.size() < MOST:
		var ai := dice.randi_range(0, active.size() - 1)
		var base := out[active[ai]]
		var placed := false
		for _t in 24:
			var ang := dice.randf() * TAU
			var dist := r * (1.0 + dice.randf())
			var q := base + Vector2(cos(ang), sin(ang)) * dist
			if not box.has_point(q):
				continue
			var cx := int((q.x - box.position.x) / cell)
			var cz := int((q.y - box.position.y) / cell)
			var clear := true
			for dz in range(maxi(cz - 2, 0), mini(cz + 3, nz)):
				for dx in range(maxi(cx - 2, 0), mini(cx + 3, nx)):
					var j := grid[dz * nx + dx]
					if j >= 0 and out[j].distance_squared_to(q) < r2:
						clear = false
						break
				if not clear:
					break
			if clear:
				out.append(q)
				grid[clampi(cz, 0, nz - 1) * nx + clampi(cx, 0, nx - 1)] = out.size() - 1
				active.append(out.size() - 1)
				placed = true
				break
		if not placed:
			active.remove_at(ai)
	return out


# --- the layouts -------------------------------------------------------------------------------

static func _grid(spec: Dictionary, seed: int, out: Points) -> void:
	var size := _v2(spec, "size", Vector2.ONE)
	var step := _v2(spec, "step", Vector2.ONE).max(Vector2(0.05, 0.05))
	var jitter := float(spec.get("jitter", 0.0))
	var disc := String(spec.get("shape", "rect")) == "disc"
	var turn := deg_to_rad(float(spec.get("turn", 0.0)))
	var cols := maxi(1, int(floor(size.x / step.x)) + 1)
	var rows := maxi(1, int(floor(size.y / step.y)) + 1)
	if cols * rows > MOST:
		push_error("ghost: Layouts - a grid of %d by %d: past the most a layout makes (%d)" % [cols, rows, MOST])
		return
	out.extent = Rect2(-size * 0.5, size)
	var dice := Roll.rng(seed, "grid")
	var span := Vector2(step.x * (cols - 1), step.y * (rows - 1))
	for r in rows:
		for c in cols:
			var p := Vector2(c * step.x, r * step.y) - span * 0.5
			if jitter > 0.0:
				p += Vector2(dice.randf() - 0.5, dice.randf() - 0.5) * step * jitter
			if disc and not _in_disc(p, Vector2.ZERO, size.x * 0.5):
				continue
			out.add(p.rotated(-turn), step, rad_to_deg(turn),
				{"col": float(c) / float(maxi(cols - 1, 1)), "row": float(r) / float(maxi(rows - 1, 1))})


## Spans along one side: each `[from, to]` of a block, a street between two, drawn from [param lo] to [param hi] wide.
static func _spans(length: float, lo: float, hi: float, street: float, dice: RandomNumberGenerator) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var at := -length * 0.5 + street * 0.5
	var end := length * 0.5 - street * 0.5
	while at < end - lo * 0.5:
		var w := minf(lerpf(lo, hi, dice.randf()), end - at)
		out.append(Vector2(at, at + w))
		at += w + street
	return out


static func _blocks(spec: Dictionary, seed: int, out: Points) -> void:
	var size := _v2(spec, "size", Vector2(100.0, 100.0))
	var block := _v2(spec, "block", Vector2(10.0, 20.0))
	var street := float(spec.get("street", 1.5))
	var lots := _v2(spec, "lots", Vector2(1.0, 3.0))
	var gap := float(spec.get("gap", 0.15))
	var disc := String(spec.get("shape", "rect")) == "disc"
	var turn := deg_to_rad(float(spec.get("turn", 0.0)))
	var dice := Roll.rng(seed, "blocks")
	var lo := maxf(minf(block.x, block.y), 0.5)
	var hi := maxf(block.x, block.y)
	var cols := _spans(size.x, lo, hi, street, dice)
	var rows := _spans(size.y, lo, hi, street, dice)
	out.extent = Rect2(-size * 0.5, size)
	# the streets: between every two spans, and round the outside
	var streets := PackedVector2Array()
	var xs: Array[float] = [-size.x * 0.5]
	for c in cols:
		xs.append(c.y + street * 0.5)
	var zs: Array[float] = [-size.y * 0.5]
	for r in rows:
		zs.append(r.y + street * 0.5)
	for x in xs:
		streets.append(Vector2(x, -size.y * 0.5))
		streets.append(Vector2(x, size.y * 0.5))
	for z in zs:
		streets.append(Vector2(-size.x * 0.5, z))
		streets.append(Vector2(size.x * 0.5, z))
	# the avenues: straight across on a slant, each through a point near the middle
	var avenues := PackedVector2Array()
	var wide := float(spec.get("avenue", 0.0))
	wide = wide if wide > 0.0 else street * 2.0
	var reach := size.length()
	for k in int(spec.get("avenues", 0)):
		var ang := deg_to_rad(lerpf(25.0, 65.0, dice.randf())) * (1.0 if k % 2 == 0 else -1.0)
		var through := Vector2((dice.randf() - 0.5) * size.x * 0.6, (dice.randf() - 0.5) * size.y * 0.6)
		var dir := Vector2(cos(ang), sin(ang))
		avenues.append(through - dir * reach)
		avenues.append(through + dir * reach)
	for i in avenues.size() / 2:
		var a := _clipped(avenues[i * 2], avenues[i * 2 + 1], out.extent)
		if a.size() == 2:
			streets.append(a[0])
			streets.append(a[1])
	for ci in cols.size():
		for ri in rows.size():
			var cx := cols[ci]
			var rz := rows[ri]
			var own := dice.randf()
			var nx := clampi(int(round(lerpf(lots.x, lots.y, dice.randf()))), 1, 64)
			var nz := clampi(int(round(lerpf(lots.x, lots.y, dice.randf()))), 1, 64)
			var lw := (cx.y - cx.x) / nx
			var ld := (rz.y - rz.x) / nz
			for i in nx:
				for j in nz:
					if out.count() >= MOST:
						push_error("ghost: Layouts - blocks past the most a layout makes (%d)" % MOST)
						return
					var p := Vector2(cx.x + (i + 0.5) * lw, rz.x + (j + 0.5) * ld)
					if disc and not _in_disc(p, Vector2.ZERO, minf(size.x, size.y) * 0.5):
						continue
					var lot := Vector2(maxf(lw - gap, lw * 0.3), maxf(ld - gap, ld * 0.3))
					var edge := minf(minf(p.x - cx.x, cx.y - p.x), minf(p.y - rz.x, rz.y - p.y)) + street * 0.5
					var off_avenue := true
					for k in avenues.size() / 2:
						var d := _to_line(p, avenues[k * 2], avenues[k * 2 + 1])
						off_avenue = off_avenue and d > wide * 0.5 + lot.length() * 0.5
						edge = minf(edge, d - wide * 0.5)
					if not off_avenue:
						continue
					var corner := 1.0 if (i == 0 or i == nx - 1) and (j == 0 or j == nz - 1) else 0.0
					out.add(p.rotated(-turn), lot, rad_to_deg(turn), {"edge": maxf(edge, 0.0), "block": own, "corner": corner})
	if turn != 0.0:
		for i in streets.size():
			streets[i] = streets[i].rotated(-turn)
	out.streets = streets


## How long a piece of a winding lane is (cm), and how far it turns from one to the next at the most (radians).
const LANE_PIECE := 3.0
const LANE_TURN := 0.16


static func _lanes(spec: Dictionary, seed: int, out: Points) -> void:
	var size := _v2(spec, "size", Vector2(100.0, 100.0))
	var at := _v2(spec, "at", Vector2.ZERO)
	var width := float(spec.get("width", 2.0))
	var plot := _v2(spec, "plot", Vector2(7.0, 8.0)).max(Vector2(0.2, 0.2))
	var gap := float(spec.get("gap", 1.0))
	var green := float(spec.get("green", 8.0))
	var wander := float(spec.get("wander", 0.5))
	var dice := Roll.rng(seed, "lanes")
	out.winding = true
	out.extent = Rect2(at - size * 0.5, size)
	var ways: Array[PackedVector2Array] = []
	for l: Variant in spec.get("lines", []):
		var pts := PackedVector2Array()
		for p: Variant in l as Array:
			pts.append(Vector2(float((p as Array)[0]), float((p as Array)[1])))
		if pts.size() >= 2:
			ways.append(smoothed(pts, LANE_PIECE))
	var n := int(spec.get("lanes", 4))
	var first := dice.randf() * TAU
	for i in n:
		var ang := first + TAU * (float(i) + (dice.randf() - 0.5) * 0.45) / float(maxi(n, 1))
		var main := _wound(at, ang, INF, wander, at, size, ways, width + plot.y, dice)
		if main.size() < 3:
			continue
		ways.append(main)
		for _b in int(spec.get("branches", 2)):
			var from := dice.randi_range(main.size() / 5, main.size() - 2)
			if main[from].distance_to(at) < green + plot.x:
				continue
			var dir := (main[from + 1] - main[from]).angle()
			var turn := lerpf(0.9, 1.7, dice.randf()) * (1.0 if dice.randf() < 0.5 else -1.0)
			var side := _wound(main[from], dir + turn, size.length() * lerpf(0.12, 0.3, dice.randf()), wander, at, size, ways,
				width + plot.y, dice)
			if side.size() >= 4:
				ways.append(side)
	for w in ways:
		for k in w.size() - 1:
			out.streets.append(w[k])
			out.streets.append(w[k + 1])
	# the plots: down each lane on both sides, none on another lane or on a plot already there
	var near := Buckets.new(maxf(plot.length(), 4.0))
	var lanes := Buckets.new(maxf(plot.length(), 4.0))
	for wi in ways.size():
		for q in ways[wi]:
			lanes.put(q, wi)
	var half := plot.length() * 0.5
	for wi in ways.size():
		var way := ways[wi]
		var total := 0.0
		for k in way.size() - 1:
			total += way[k].distance_to(way[k + 1])
		for s: float in [1.0, -1.0]:
			var want := (plot.x + gap) * lerpf(0.5, 1.0, dice.randf())
			var gone := 0.0
			var seg := 0
			while want < total:
				while seg < way.size() - 2 and gone + way[seg].distance_to(way[seg + 1]) < want:
					gone += way[seg].distance_to(way[seg + 1])
					seg += 1
				var length := maxf(way[seg].distance_to(way[seg + 1]), 0.0001)
				var dir := (way[seg + 1] - way[seg]) / length
				var on := way[seg] + dir * (want - gone)
				var across := Vector2(-dir.y, dir.x) * s
				var p := on + across * (width * 0.5 + plot.y * 0.5)
				want += plot.x + gap
				if out.count() >= MOST:
					push_error("ghost: Layouts - lanes past the most a layout makes (%d)" % MOST)
					return
				if p.distance_to(at) < green + plot.y * 0.5 or not out.extent.has_point(p) \
					or near.nearest(p, plot.x * 0.5 + minf(plot.x, plot.y) * 0.45) < INF \
					or lanes.nearest(p, minf(width * 0.5 + plot.y * 0.42, half), wi) < INF:
					continue
				near.put(p, 0)
				out.add(p, plot, rad_to_deg(atan2(-across.x, -across.y)), {"out": want / total, "line":
					float(wi) / float(maxi(ways.size() - 1, 1)), "edge": plot.y * 0.5})


## A lane wound from [param from] the way [param ang] (radians) says, at most [param longest] cm long, till it leaves the place
## [param size] wide round [param at] or comes within [param clear] of another of [param ways] once it is off its own start.
static func _wound(from: Vector2, ang: float, longest: float, wander: float, at: Vector2, size: Vector2,
		ways: Array[PackedVector2Array], clear: float, dice: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array([from])
	var p := from
	var bend := 0.0
	var home := ang
	var gone := 0.0
	while gone < longest and out.size() < 4000:
		bend = clampf(bend * 0.86 + (dice.randf() - 0.5) * LANE_TURN * wander * 1.3, -LANE_TURN, LANE_TURN)
		# it winds, and still gets where it was going
		ang += bend + angle_difference(ang, home) * 0.05
		p += Vector2(cos(ang), sin(ang)) * LANE_PIECE
		gone += LANE_PIECE
		var off := (p - at).abs()
		if off.x > size.x * 0.5 or off.y > size.y * 0.5:
			break
		if gone > clear * 2.0:
			for w in ways:
				for q in w:
					if q.distance_squared_to(p) < clear * clear and q.distance_to(from) > clear:
						return out
		out.append(p)
	return out


## The line through [param pts] as a curve bending through each, a point about every [param piece] cm.
static func smoothed(pts: PackedVector2Array, piece: float) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for i in pts.size() - 1:
		var a := pts[maxi(i - 1, 0)]
		var b := pts[i]
		var c := pts[i + 1]
		var d := pts[mini(i + 2, pts.size() - 1)]
		var n := maxi(1, ceili(b.distance_to(c) / piece))
		for k in range(1, n + 1):
			out.append(b.cubic_interpolate(c, a, d, float(k) / float(n)))
	return out


static func _fields(spec: Dictionary, seed: int, rings: Vector2i, thin: Array, share: float, out: Points) -> void:
	var field := float(spec.get("field", 40.0))
	var spacing := maxf(float(spec.get("spacing", 1.0)), 0.05)
	var size := _v2(spec, "size", Vector2(Tiles.ACROSS, Tiles.ACROSS))
	var tiled := rings != NOT_TILED
	var to := rings.y if tiled else ceili(maxf(size.x, size.y) / Tiles.ACROSS)
	out.extent = Rect2(-Tiles.reach(to), -Tiles.reach(to), Tiles.reach(to) * 2.0, Tiles.reach(to) * 2.0) if tiled \
		else Rect2(-size * 0.5, size)
	for l: Array in Tiles.parcel_lines(maxi(rings.x, 0), to, field, parcel_salt(seed)):
		var a: Vector2 = l[0]
		var b: Vector2 = l[1]
		var length := a.distance_to(b)
		if length < spacing * 0.5:
			continue
		# far off a line is a few long pieces
		var keep := clampf((Tiles.kept(((a + b) * 0.5).length() / Tiles.ACROSS, thin) if tiled else 1.0) * share, 0.02, 1.0)
		var n := maxi(1, roundi(length * keep / spacing))
		var own := WholeHash.cell(int(l[2]) * 7 + int(a.x), int(l[3]) * 13 + int(a.y), 0x77)
		var dir := (b - a) / length
		for k in n:
			var f := (float(k) + 0.5) / float(n)
			var p := a.lerp(b, f)
			if not out.extent.has_point(p):
				continue
			out.add(p, Vector2.ZERO, rad_to_deg(atan2(dir.x, dir.y)), {"out": f, "line": own, "step": length / n})
			out.bulk.append(1.0)


## What the patchwork of fields of the episode numbered [param seed] is salted with: one for the episode, so every row's fields
## and the ground's paint are the same patchwork.
static func parcel_salt(seed: int) -> int:
	return WholeHash.mixed((seed * 31 + 0x5EED) & 0xFFFFFFFF) & 0x7FFFFFFF


## Wandering loops round each of [param round] (x, z and how high the ground is, cm), as [param spec] (`rounds`' numbers) says.
static func rounds(spec: Dictionary, round: PackedVector3Array, seed: int) -> Points:
	var out := Points.new()
	var count := _v2(spec, "count", Vector2.ONE)
	var radius := _v2(spec, "radius", Vector2(20.0, 60.0))
	var up := _v2(spec, "up", Vector2(15.0, 40.0))
	var dice := Roll.rng(seed, "rounds")
	for c in round:
		var many := lerpf(count.x, count.y, dice.randf())
		for _k in int(many) + (1 if dice.randf() < many - floorf(many) else 0):
			var r := lerpf(radius.x, radius.y, dice.randf())
			var flat := lerpf(0.55, 1.0, dice.randf())
			var turn := dice.randf() * TAU
			var p1 := dice.randf() * TAU
			var p2 := dice.randf() * TAU
			var way := PackedVector2Array()
			var n := maxi(24, int(TAU * r / 6.0))
			for i in n + 1:
				var a := TAU * float(i % n) / float(n)
				var far := r * (1.0 + 0.16 * sin(2.0 * a + p1) + 0.1 * sin(3.0 * a + p2))
				way.append(Vector2(c.x, c.y) + Vector2(cos(a) * far, sin(a) * far * flat).rotated(turn))
			out.ways.append(way)
			out.way_up.append(c.z + lerpf(up.x, up.y, dice.randf()))
	var steps := {"spacing": spec.get("spacing", 10.0)}
	for i in out.ways.size():
		along_chain(out.ways[i], steps, float(i) / float(maxi(out.ways.size() - 1, 1)), out)
	return out


static func _spiral(spec: Dictionary, seed: int, out: Points) -> void:
	var radius := float(spec.get("radius", 100.0))
	var inner := clampf(float(spec.get("inner", 0.0)), 0.0, radius * 0.95)
	var arms := maxi(1, int(spec.get("arms", 3)))
	var turns := float(spec.get("turns", 0.75))
	var width := clampf(float(spec.get("width", 0.5)), 0.02, 1.0)
	out.extent = Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	for p in poisson(out.extent, float(spec.get("spacing", 1.0)), seed, "spiral"):
		var r := p.length()
		if r > radius or r < inner:
			continue
		var out_f := (r - inner) / maxf(radius - inner, 0.001)
		# the angle an arm's middle line is at this far out, and how far round from it the point is, in arms
		var ang := fposmod(atan2(p.y, p.x) / TAU - out_f * turns, 1.0) * arms
		var arm := floori(ang)
		var off := ang - arm - 0.5
		if absf(off) > width * 0.5:
			continue
		var side := (width * 0.5 - absf(off)) / arms * TAU * r
		var tangent_ang := atan2(p.y, p.x) + PI * 0.5
		out.add(p, Vector2.ZERO, rad_to_deg(atan2(cos(tangent_ang), sin(tangent_ang))),
			{"arm": float(arm % arms) / float(maxi(arms - 1, 1)), "out": out_f, "edge": side})


static func _rings(spec: Dictionary, seed: int, out: Points) -> void:
	var radius := float(spec.get("radius", 100.0))
	var inner := clampf(float(spec.get("inner", 0.0)), 0.0, radius * 0.95)
	var n := maxi(1, int(spec.get("rings", 4)))
	var road := float(spec.get("road", 1.5))
	var spacing := maxf(float(spec.get("spacing", 2.0)), 0.05)
	var band := (radius - inner) / n
	var dice := Roll.rng(seed, "rings")
	out.extent = Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	var streets := PackedVector2Array()
	for k in n:
		var mid := inner + band * (k + 0.5)
		var deep := maxf(band - road, band * 0.3)
		var count := maxi(3, int(floor(TAU * mid / spacing)))
		var start := dice.randf() * TAU
		for i in count:
			if out.count() >= MOST:
				return
			var ang := start + TAU * i / count
			var p := Vector2(cos(ang), sin(ang)) * mid
			var face := rad_to_deg(atan2(-p.x, -p.y))
			out.add(p, Vector2(TAU * mid / count - 0.15, deep), face,
				{"ring": float(k) / float(maxi(n - 1, 1)), "edge": deep * 0.5})
		# the ring road outside this ring, as a polygon of short lines
		var rr := inner + band * (k + 1) - road * 0.5
		var segs := maxi(12, int(TAU * rr / 4.0))
		for s in segs:
			streets.append(Vector2(cos(TAU * s / segs), sin(TAU * s / segs)) * rr)
			streets.append(Vector2(cos(TAU * (s + 1) / segs), sin(TAU * (s + 1) / segs)) * rr)
	out.streets = streets


## The places along the shelves of crater [param torn] as layout `shelves` [param spec] says, and the lane of each.
static func shelves(spec: Dictionary, torn: TornLand) -> Points:
	const IN := 0.3
	var out := Points.new()
	if torn == null:
		return out
	var some := _v2(spec, "shelf", Vector2(0.0, 13.0))
	var last := torn.shelves() - 1
	var spacing := maxf(float(spec.get("spacing", 4.0)), 0.05)
	var lane := float(spec.get("lane", 2.0))
	var most := float(spec.get("deep", 0.0))
	var front := String(spec.get("side", "back")) == "front"
	var off := float(spec.get("off", 0.0))
	var storeys := maxi(int(spec.get("storeys", 1)), 1)
	var half := float(torn.spec["size"]) * 0.5 * (1.0 + TornLand.STRAYS)
	out.extent = Rect2(torn.middle - Vector2.ONE * half, Vector2.ONE * half * 2.0)
	out.winding = true
	for k in range(clampi(roundi(some.x), 0, last), clampi(roundi(some.y), 0, last) + 1):
		var round := 0.0
		var way := PackedVector2Array()
		const CUT := 360
		for i in CUT + 1:
			var a := TAU * float(i % CUT) / float(CUT)
			way.append(torn.middle + Vector2(cos(a), sin(a)) * (torn.shelf(k, a).x + IN + lane * 0.5))
			round += way[i].distance_to(way[i - 1]) if i > 0 else 0.0
		for i in CUT:
			out.streets.append(way[i])
			out.streets.append(way[i + 1])
			out.street_wide.append(lane)
		var n := maxi(roundi(round / spacing), 1)
		for i in n:
			if out.count() + storeys > MOST:
				return out
			var a := TAU * (float(i) + 0.5 * float(k % 2)) / float(n)
			var lies := torn.shelf(k, a)
			var room := lies.y - lies.x
			var deep := maxf(room - lane - off - IN * 2.0, 0.1)
			deep = minf(deep, most) if most > 0.0 else deep
			var d := Vector2(cos(a), sin(a))
			var at := d * (lies.x + IN if front else lies.y - IN - off - deep * 0.5)
			for storey in storeys:
				out.add(torn.middle + at, Vector2(maxf(spacing - float(spec.get("gap", 0.1)), 0.05), deep),
					rad_to_deg(atan2(-d.x, -d.y)),
						{"shelf": float(k) / float(maxi(last, 1)), "out": float(i) / float(n), "room": room,
							"storey": float(storey)})
	return out


# --- helpers ----------------------------------------------------------------------------------

static func _v2(spec: Dictionary, key: String, otherwise: Vector2) -> Vector2:
	var v: Variant = spec.get(key)
	if v is Array and (v as Array).size() >= 2:
		return Vector2(float((v as Array)[0]), float((v as Array)[1]))
	if v is Vector2:
		return v
	return otherwise


static func _in_disc(p: Vector2, at: Vector2, r: float) -> bool:
	return p.distance_squared_to(at) <= r * r


static func _cell_of(p: Vector2, box: Rect2, cell: float, nx: int, nz: int) -> int:
	var cx := clampi(int((p.x - box.position.x) / cell), 0, nx - 1)
	var cz := clampi(int((p.y - box.position.y) / cell), 0, nz - 1)
	return cz * nx + cx


## How far [param p] is from the line through [param a] and [param b].
static func _to_line(p: Vector2, a: Vector2, b: Vector2) -> float:
	var d := b - a
	var l := d.length()
	if l < 0.0001:
		return p.distance_to(a)
	return absf(d.cross(p - a)) / l


## The part of the line from [param a] to [param b] inside [param box]: its two ends, or none.
static func _clipped(a: Vector2, b: Vector2, box: Rect2) -> PackedVector2Array:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	var lo := box.position
	var hi := box.end
	for axis in 2:
		var p0 := a[axis]
		var dd := d[axis]
		if absf(dd) < 1e-9:
			if p0 < lo[axis] or p0 > hi[axis]:
				return PackedVector2Array()
			continue
		var ta := (lo[axis] - p0) / dd
		var tb := (hi[axis] - p0) / dd
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	if t0 >= t1:
		return PackedVector2Array()
	return PackedVector2Array([a + d * t0, a + d * t1])

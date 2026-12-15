extends "res://src/layers/land.gd".Thing

## land_trees - a wood standing on a land, through one season: the kind `trees` of the layer `land` (src/layers/land.gd).
##
## Every tree is one of a handful of grown models ([Branch3D]), turned, scaled and bent as it is drawn. The wood has a canopy and,
## mostly, an understory: a second stand of trees, shorter, with its own crown, leaf and tint. A tree is a small share of the
## land's relief, so the wood is hundreds of trees.
##
## Where they stand: clumps first, each on ground the wood likes ([method _likes]: under the tree line, by its leaning to valleys
## or ridges, on damp ground, in groves, off the steep flanks), then trees scattered about each with a ragged edge, then a few
## stragglers between. Spacing trees by a least distance alone would make an orchard.
##
## Wind is a front that crosses: a gust has a place and a width, so far trees answer late. The bass sways trunks, bent from the
## foot and never scaled, and the treble flutters leaves alone. The season runs on: the wood grows in, and leaves fall where the
## running peak of the beat passes each leaf's own threshold, so what has fallen is the same however the beats were counted.
##
## Detail is by rank and by depth into the wood from its nearest tree: a few with round limbs and every leaf mass, a band of
## ribbons with a third of the leaves, and the rest a trunk and a few soft masses. Every tree casts, seen or not: shadows that
## came and went with what the camera sees would blink.
##
## Test: tests/layers/land_unit.gd

const Land := preload("res://src/layers/land.gd")

const ROWS := {
	"mood": {"label": "Mood", "type": "data", "default": null,
		"blurb": "The [Scheme] it is colored from: bark its base, worn toward brown; leaves in the band their kind allows."},
	"hue": {"label": "Leaf hue", "type": "fraction", "default": 0.32,
		"blurb": "The leaves' color, 0 to 1 around the wheel."},
	"sat": {"label": "Saturation", "type": "number", "min": 0.0, "max": 2.0, "default": 1.0,
		"blurb": "How colored the season leaves them, over the mood's own."},
	"val": {"label": "Brightness", "type": "number", "min": 0.0, "max": 2.0, "default": 1.0,
		"blurb": "How bright the season leaves them and the bark."},
	"kinds": {"label": "Leaf kinds", "type": "map", "default": {},
		"blurb": "The kinds of leaf there are, by name: `size` a mass's radius to its crown's, `sides` and `ragged` its outline, `hard` how crisp its edge is, `sat` and `val` the band the mood moves it in, `turn` how much of the hue walk it takes, `acc` how many masses take the second hue, `stride` how many sites to a mass."},
	"foliage": {"label": "Foliage", "type": "list", "default": [],
		"blurb": "The kinds a stand of it draws among, by name; one written twice is drawn twice as often."},
	"leaf": {"label": "Leaves", "type": "fraction", "default": 1.0,
		"blurb": "How thick the foliage is; near 0 is bare wood."},
	"falling": {"label": "Falling", "type": "fraction", "default": 0.08,
		"blurb": "How many of the leaves may fall."},
	"turn": {"label": "Hue walk", "type": "list", "default": [0.05, 0.16],
		"blurb": "How far the leaves' hue walks toward the mood's other color from the inmost to the outermost, a range drawn between."},
	"tall": {"label": "Height", "type": "number", "min": 0.02, "max": 3.0, "default": 0.17,
		"blurb": "How tall the tallest models are, in world units."},
	"trees": {"label": "Trees", "type": "whole", "default": 440,
		"blurb": "How many trees it tries to grow."},
	"stands": {"label": "Stands", "type": "whole", "default": 9,
		"blurb": "How many clumps it is gathered in."},
	"ridges": {"label": "Ridges or valleys", "type": "signed", "default": -0.2,
		"blurb": "Whether it gathers in the valleys, below 0, or along the ridges."},
	"tree_line": {"label": "Tree line", "type": "fraction", "default": 0.75,
		"blurb": "How high up the hills it grows before it gives out."},
	"gust": {"label": "Gust", "type": "fraction", "default": 0.18,
		"blurb": "How far a gust bends a tree as it crosses."},
}

## The tries a clump and the whole wood take to find ground that will have a tree, for each one wanted.
const CLUMP_TRIES := 14
const WOOD_TRIES := 45
## The least ground, over the water, a tree roots in.
const SHORE := 0.015
## The trees the camera's eye is drawn by are voted on by this many of them.
const VOTERS := 96


## How one stand's leaves look.
class Foliage:
	extends RefCounted
	var dh := 0.0                   # how far its hue stands from the wood's
	var sat := 0.6
	var val := 0.8
	var sides := 7
	var ragged := 0.25
	var hard := 0.6
	var turn := 1.0                 # how much of the wood's hue walk it takes
	var second := 0.0               # how many of its masses take the second hue, and how far off that is
	var second_dh := 0.2
	var stride := 1
	var least := 0.78               # a tree's scale, from and to
	var most := 1.22
	var models: Array[Branch3D.Model] = []


## One tree where it stands.
class Stem:
	extends RefCounted
	var at := Vector3.ZERO
	var model: Branch3D.Model
	var leaves: Foliage
	var s := 1.0                    # its scale, and the turn of it
	var cy := 1.0
	var sy := 0.0
	var h := 0.1                    # as it stands: how tall, how thick at the foot, how wide its crown
	var trunk := 0.004
	var crown_r := 0.03
	var phase := 0.0                # its own place in a sway, and how fast it sways
	var rate := 3.0
	var late := 0.0                 # how far into the season it begins to grow
	var sheds := 1.0                # how readily its leaves fall
	var hue := 0.0
	var band := 0.0                 # the band that plays it: the bass in the valleys, the treble on the ridges


## The ground a tree is tried on: how high, how steep, and what stands there already.
class Ground:
	extends RefCounted
	var terrain: Terrain
	var highest := 1.0              # the land's highest ground over its water
	var steepest := 0.0             # the least upright a root plate holds to, as the normal's own height
	var margin := 2.8
	var cell := 10.0                # cells to a world unit of `taken`
	var taken := {}                 # a cell -> the places in it, a PackedVector2Array
	var sunk := 0.03                # how far a foot is sunk
	var line_soft := 0.2
	var damp := 1.4                 # how hard the valleys' damp draws it
	var grove := 0.5                # where a grove's edge is in the field of them, and how soft
	var grove_soft := 0.1
	var groves: Field
	var moisture: Field


var trees: Array[Stem] = []
var leaf := 1.0                     # how thick the foliage is
var hue := 0.32
var turn := 0.1                     # the hue walk, signed
var bark_hue := 0.08
var bark_sat := 0.34
var bark_val := 0.62
var wind := Vector3.RIGHT
var gust_width := 0.9
var gust_reach := 0.18
# how deep into the wood detail reaches, and how many trees at most have it
var near_reach := 1.3
var mid_reach := 2.5
var near_most := 10
var mid_most := 34

var _stands: Array[Foliage] = []
var _species: Branch3D.Species
var _focus := Vector3.INF
var _gap := 0.0
var _understory := 0.0              # how many of the trees are of the second stand
var _sim := SimClock.new(60.0)
var _front := 0.0                   # where the gust is along the wind, how fast it crosses and how far out it turns back
var _gust_speed := 1.6
var _span := 5.4
var _gust := 0.0
var _breeze := 0.0
var _flutter := 0.0
var _season := 0.0                  # how far the season has run: past 1, so the latest trees finish
var _beat := 0.0
var _shed := 0.0
var _rim := 0.0


func rows() -> Dictionary:
	return ROWS


func gap() -> float:
	return _gap


func tall() -> float:
	return amount("tall")


func focus() -> Vector3:
	return _focus


func build(dice: RandomNumberGenerator, terrain: Terrain) -> void:
	var mood: Scheme = said("mood")
	if mood == null:
		push_error("ghost: land - the trees are told no mood to be colored from")
		mood = Scheme.of("verdant", dice)
	leaf = amount("leaf")
	hue = amount("hue")
	gust_reach = amount("gust")
	_grow(dice, mood, terrain.light_dir())
	_plant(dice, terrain)
	var a := dice.randf() * TAU
	wind = Vector3(cos(a), 0.0, sin(a))
	_gust_speed = dice.randf_range(0.9, 2.6)
	gust_width = dice.randf_range(0.5, 1.4)
	_span = terrain.half * 1.8          # wider than the land, so a gust comes in and leaves
	_front = -_span
	_tint(dice, mood)
	near_reach = dice.randf_range(0.9, 1.7)
	mid_reach = near_reach + dice.randf_range(0.8, 1.6)
	near_most = dice.randi_range(8, 12)
	mid_most = near_most + dice.randi_range(18, 30)


# ---------------------------------------------------------------------------
# Growing it
# ---------------------------------------------------------------------------

## The stands and their models: one species for the wood, the understory's forked and crowned otherwise. The lean to
## [param sun] is grown in and turned with each tree, which a low sun hides.
func _grow(dice: RandomNumberGenerator, mood: Scheme, sun: Vector3) -> void:
	_species = Branch3D.sample_species(dice)
	var kinds: Dictionary = said("kinds")
	var foliage: Array = said("foliage")
	for name: String in foliage:
		if not kinds.has(name):
			push_error("ghost: land - the trees have no leaf kind '%s'" % name)
	if foliage.is_empty():
		foliage = [""]                  # a plain broad leaf: what each number of a kind is where it is not written
	var stands := 1 if dice.randf() < 0.18 else 2
	var budget := dice.randi_range(140, 230)
	for si in stands:
		var kind: Dictionary = kinds.get(foliage[dice.randi() % foliage.size()], {})
		var sp := _species
		var band := 1.0
		if si > 0:
			band = dice.randf_range(0.45, 0.72)
			sp = _species.copy()
			sp.angle = clampf(sp.angle * dice.randf_range(0.75, 1.30), 14.0, 62.0)
			sp.crown = clampf(sp.crown * dice.randf_range(0.7, 1.35), 0.18, 0.78)
			sp.droop = clampf(sp.droop + dice.randf_range(-0.1, 0.18), 0.0, 0.5)
		var many := dice.randi_range(3, 5)
		var look := _foliage(kind, dice, mood)
		look.least = 0.78 * band
		look.most = 1.22 * band
		if si > 0:
			look.dh = dice.randf_range(-0.09, 0.09)
			_understory = dice.randf_range(0.18, 0.45)
		_stands.append(look)
		var size := _pair(kind, "size", 0.15, 0.24)
		for _m in many:
			var h := tall() * band * dice.randf_range(0.72, 1.0)
			# A trunk's true share of the height, about 2%, is two pixels here.
			var model := Branch3D.grow(sp, dice, h, h * dice.randf_range(0.032, 0.052), sun, budget)
			_leave(model, look, model.crown_r * dice.randf_range(size.x, size.y), dice)
			look.models.append(model)


## The look of a stand whose leaves are of [param kind]: its color where the mood stands in the band the kind allows. (A
## multiplier in place of a band turns a pale mood's leaves to cream.)
func _foliage(kind: Dictionary, dice: RandomNumberGenerator, mood: Scheme) -> Foliage:
	var out := Foliage.new()
	var sats := _pair(kind, "sat", 0.42, 0.78)
	var vals := _pair(kind, "val", 0.52, 0.86)
	var ragged := _pair(kind, "ragged", 0.26, 0.44)
	var hard := _pair(kind, "hard", 0.55, 0.78)
	var second := _pair(kind, "acc", 0.0, 0.12)
	out.sat = lerpf(sats.x, sats.y, clampf(mood.sat * dice.randf_range(0.8, 1.2), 0.0, 1.0)) * amount("sat")
	out.val = lerpf(vals.x, vals.y, clampf(mood.val * dice.randf_range(0.8, 1.15), 0.0, 1.0)) * amount("val")
	out.sides = int(kind.get("sides", 8))
	out.ragged = dice.randf_range(ragged.x, ragged.y)
	out.hard = dice.randf_range(hard.x, hard.y)
	out.turn = float(kind.get("turn", 1.0))
	out.second = dice.randf_range(second.x, second.y)
	# The second hue lies on the way from the leaves' to the mood's base: any other way gives cyan blossom on a green wood.
	out.second_dh = (fposmod(mood.hue - mood.accent + 0.5, 1.0) - 0.5) * dice.randf_range(0.45, 1.0)
	out.stride = int(kind.get("stride", 1))
	return out


static func _pair(row: Dictionary, k: String, lo: float, hi: float) -> Vector2:
	var r: Array = row.get(k, [lo, hi])
	return Vector2(float(r[0]), float(r[1]))


## Give [param model]'s leaves their stand's: how large, whether and when each falls, which are in the second hue, and how bright
## each is for good beside its neighbors.
func _leave(model: Branch3D.Model, look: Foliage, size: float, dice: RandomNumberGenerator) -> void:
	var falling := amount("falling")
	for l in model.leaves:
		l.size = size * dice.randf_range(0.72, 1.28)
		l.release = dice.randf_range(0.03, 0.45) if dice.randf() < falling else 99.0
		l.second = dice.randf() < look.second
		l.dapple = dice.randf_range(0.74, 1.26)


## The wood's own colors: bark brown, worn toward the mood and as drained and as dark as a plausible wood allows, and how far the
## leaves' hue walks.
func _tint(dice: RandomNumberGenerator, mood: Scheme) -> void:
	bark_hue = _toward(dice.randf_range(0.045, 0.10), mood.hue, dice.randf_range(0.12, 0.30))
	bark_sat = clampf(lerpf(0.30, 0.58, clampf(mood.sat, 0.0, 1.0)) * dice.randf_range(0.85, 1.15), 0.12, 0.8)
	bark_val = clampf(lerpf(0.34, 0.58, clampf(mood.val, 0.0, 1.0)) * amount("val") * dice.randf_range(0.9, 1.12), 0.14, 0.72)
	var walk := span("turn")
	turn = (fposmod(mood.opposed(hue, 0.18) - hue + 0.5, 1.0) - 0.5) * dice.randf_range(walk.x, walk.y) * 1.6


## Hue [param h] walked [param amount_] of the way to [param to], the short way round.
static func _toward(h: float, to: float, amount_: float) -> float:
	var d := to - h
	return fposmod(h + (d - roundf(d)) * clampf(amount_, 0.0, 1.0), 1.0)


# ---------------------------------------------------------------------------
# Planting it
# ---------------------------------------------------------------------------

func _plant(dice: RandomNumberGenerator, terrain: Terrain) -> void:
	var want := maxi(1, int(amount("trees")))
	var clumps := maxi(1, int(amount("stands")))
	var g := _ground(dice, terrain)
	_gap = terrain.half * 2.0 / sqrt(float(want))
	# The least apart two trees stand only keeps them off one trunk: near the wood's own spacing it would make a lattice.
	var apart := _gap * dice.randf_range(0.07, 0.16)
	g.cell = 1.0 / maxf(0.001, apart * 3.0)
	# The clumps together claim a share of the ground whatever their number, so there are gaps between.
	var share := dice.randf_range(0.09, 0.26)
	var wide := sqrt(share * 4.0 * g.margin * g.margin / (PI * float(clumps)))
	var stray := dice.randf_range(0.06, 0.18)
	var middles := PackedVector2Array()
	for _t in clumps * 60:
		if middles.size() >= clumps:
			break
		var p := Vector2(dice.randf_range(-g.margin, g.margin), dice.randf_range(-g.margin, g.margin))
		var up := terrain.height_at(p.x, p.y)
		var flat := terrain.normal_world(p.x, p.y).y
		if up <= 0.02 or flat < g.steepest:
			continue
		# A clump's middle is held to a higher bar than a tree.
		var likes := _likes(g, p, clampf(up / g.highest, 0.0, 1.0), flat)
		if dice.randf() <= likes * likes:
			middles.append(p)
	# Some are thick and some a handful: each filled alike would be a lattice.
	var weights := PackedFloat32Array()
	var all := 0.0
	for _m in middles.size():
		var w := dice.randf()
		w = w * w * dice.randf_range(0.5, 1.5) + 0.05
		weights.append(w)
		all += w
	var clumped := roundf(float(want) * (1.0 - stray))
	var tries := 0
	for i in middles.size():
		var quota := roundi(clumped * weights[i] / maxf(0.0001, all))
		var near := apart * dice.randf_range(0.7, 1.7)
		var spread := wide * dice.randf_range(0.45, 1.85)
		var got := 0
		var left := quota * CLUMP_TRIES + 40
		while got < quota and left > 0:
			left -= 1
			tries += 1
			# Three draws summed are a dense heart and a ragged edge.
			var off := Vector2(dice.randf() + dice.randf() + dice.randf() - 1.5,
				dice.randf() + dice.randf() + dice.randf() - 1.5) * spread
			var p := middles[i] + off
			if _try(dice, g, p.clamp(Vector2(-g.margin, -g.margin), Vector2(g.margin, g.margin)), near, true):
				got += 1
	# The strays take their own share and never make up for a clump that found no ground: that too is a lattice.
	var strays := roundi(float(want) * stray)
	while strays > 0 and tries < want * WOOD_TRIES:
		tries += 1
		if _try(dice, g, Vector2(dice.randf_range(-g.margin, g.margin), dice.randf_range(-g.margin, g.margin)), apart, false):
			strays -= 1
	_focus = _thickest(wide)


## What the wood makes of [param terrain].
func _ground(dice: RandomNumberGenerator, terrain: Terrain) -> Ground:
	var g := Ground.new()
	g.terrain = terrain
	g.margin = terrain.half * 0.94
	g.sunk = terrain.relief * dice.randf_range(0.03, 0.10)
	g.line_soft = dice.randf_range(0.10, 0.30)
	g.damp = dice.randf_range(0.8, 2.2)
	g.groves = Field.make("fbm", dice.randi(), dice.randf_range(0.55, 1.15), 3)
	g.moisture = Field.make("fbm", dice.randi(), dice.randf_range(0.30, 0.70), 2)
	g.grove = dice.randf_range(0.40, 0.56)
	g.grove_soft = dice.randf_range(0.06, 0.16)
	# How steep is too steep is a share of this land's own slopes: one angle for every landform bars all of one and none of
	# another.
	var slopes := PackedFloat32Array()
	for _i in 256:
		slopes.append(terrain.normal_world(dice.randf_range(-g.margin, g.margin), dice.randf_range(-g.margin, g.margin)).y)
	slopes.sort()
	g.steepest = slopes[clampi(int(dice.randf_range(0.08, 0.40) * 256.0), 0, 255)]
	var highest := 0.001
	for h in terrain.hgrid:
		highest = maxf(highest, h)
	g.highest = maxf(0.05, highest - terrain.water)
	return g


## How dense the wood would be at [param p], 0..1, on ground [param up] of the land's height and [param flat] upright: nothing
## over the tree line, which is soft so the wood thins first; more where it leans, to the damp low ground or the ridges; in groves
## with gaps between; less on a steep flank.
func _likes(g: Ground, p: Vector2, up: float, flat: float) -> float:
	var ridges := amount("ridges")
	var line := amount("tree_line")
	var under := 1.0 - smoothstep(line - g.line_soft, line + g.line_soft, up)
	var leans := pow(clampf(1.0 - up, 0.0, 1.0), g.damp) if ridges <= 0.0 else pow(up, g.damp)
	var moist := clampf(g.moisture.at(p) * 1.15, 0.0, 1.0)
	var wet := lerpf(0.55 + 0.45 * moist, leans * (0.45 + 0.75 * moist), absf(ridges))
	var grove := smoothstep(g.grove - g.grove_soft, g.grove + g.grove_soft, g.groves.at(p))
	var gentle := smoothstep(0.0, 0.35, flat - 0.45)
	return clampf(under * wet * (0.10 + 0.95 * grove) * (0.45 + 0.65 * gentle), 0.0, 1.0)


## Plant one tree at [param p] if the ground will have it and none stands within [param apart]: whether it took. One in a clump
## is held to a gentler bar, which still bars what the wood will not have at all.
func _try(dice: RandomNumberGenerator, g: Ground, p: Vector2, apart: float, clumped: bool) -> bool:
	var up := g.terrain.height_at(p.x, p.y)
	var flat := g.terrain.normal_world(p.x, p.y).y
	if up <= SHORE or flat < g.steepest:
		return false
	var share := clampf(up / g.highest, 0.0, 1.0)
	var likes := _likes(g, p, share, flat)
	if dice.randf() > (pow(likes, 0.45) if clumped else likes):
		return false
	var cell := Vector2i((p * g.cell).floor())
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var there: PackedVector2Array = g.taken.get(cell + Vector2i(dx, dy), PackedVector2Array())
			for q in there:
				if q.distance_to(p) < apart:
					return false
	var here: PackedVector2Array = g.taken.get(cell, PackedVector2Array())
	here.append(p)
	g.taken[cell] = here
	var look := _stands[1 if _stands.size() > 1 and dice.randf() <= _understory else 0]
	var model := look.models[dice.randi() % look.models.size()]
	var t := Stem.new()
	t.model = model
	t.leaves = look
	t.at = Vector3(p.x, up * g.terrain.relief - g.sunk, p.y)
	t.s = dice.randf_range(look.least, look.most)
	var yaw := dice.randf() * TAU
	t.cy = cos(yaw)
	t.sy = sin(yaw)
	t.h = model.height * t.s
	t.trunk = model.radius * t.s * _species.flare
	t.crown_r = model.crown_r * t.s
	t.phase = dice.randf() * TAU
	t.rate = dice.randf_range(2.6, 4.6)
	t.late = dice.randf_range(0.0, 0.55)
	t.sheds = dice.randf_range(0.7, 1.35)
	t.hue = dice.randf_range(-0.04, 0.04)
	t.band = share
	trees.append(t)
	return true


## Where the wood is thickest, so the camera looks into a stand and not a gap between two: the voter with the most trees within
## [param wide] of it.
func _thickest(wide: float) -> Vector3:
	var best := Vector3.INF
	var most := -1
	for k in mini(trees.size(), VOTERS):
		var p := trees[(k * 7 + 3) % trees.size()].at
		var near := 0
		for t in trees:
			if absf(t.at.x - p.x) < wide and absf(t.at.z - p.z) < wide:
				near += 1
		if near > most:
			most = near
			best = Vector3(p.x, 0.0, p.z)
	return best


# ---------------------------------------------------------------------------
# Its weather
# ---------------------------------------------------------------------------

func step(f: AudioFeatures, dt: float, _life: float) -> void:
	_rim = Nonlinear.flare(_rim, clampf(0.8 * f.energy + 0.7 * f.beat, 0.0, 1.0), dt, 8.0, 1.5)
	for _i in _sim.ticks(dt):
		_tick(f, _sim.dt)


## One step of the wind and the season.
func _tick(f: AudioFeatures, dt: float) -> void:
	_front = wrapf(_front + _gust_speed * dt, -_span, _span)
	# A change of section raises a gust and a beat only ruffles one; the floor keeps a steady passage breezy.
	_gust = Nonlinear.flare(_gust, clampf(0.16 + 1.7 * f.movement + 0.45 * f.beat, 0.0, 1.0), dt, 8.0, 1.5)
	_breeze = Nonlinear.flare(_breeze, clampf(0.95 * f.bass, 0.0, 1.0), dt, 3.0, 1.0)
	_flutter = Nonlinear.flare(_flutter, clampf(0.6 * f.high + 0.7 * f.treble, 0.0, 1.0), dt, 12.0, 4.0)
	_season = minf(1.7, _season + dt * 0.055 * (0.25 + 1.6 * Nonlinear.apply("spike", f.energy, 2.2)))
	_beat = lerpf(_beat, f.beat, 1.0 - exp(-0.7 * dt))
	_shed = maxf(_shed, _beat)


func shot() -> Land.Shot:
	var out := TreesShot.new()
	out.wood = self
	out.clock = _sim.elapsed()
	out.front = _front
	out.gust = _gust
	out.breeze = _breeze
	out.flutter = _flutter
	out.season = _season
	out.shed = _shed
	out.rim = _rim
	return out


# ---------------------------------------------------------------------------
# Drawing it
# ---------------------------------------------------------------------------

## One tree as a frame places it: where, how it bends now, and the light on it.
class Stood:
	extends RefCounted
	var at := Vector3.ZERO
	var s := 1.0
	var cy := 1.0
	var sy := 0.0
	var lean := Vector3.ZERO        # how far its top is blown
	var inv_h := 1.0                # 1 to its height
	var grown := 1.0
	var band := 0.0                 # how loud its band is
	var shade := 1.0
	var haze := 0.0

	## Where [param p] of its model stands: turned, scaled, and blown by the square of how high it is.
	func place(p: Vector3) -> Vector3:
		var y := p.y * s
		var up := clampf(y * inv_h, 0.0, 1.0)
		var k := up * up
		return Vector3(at.x + (p.x * cy - p.z * sy) * s + lean.x * k, at.y + y, at.z + (p.x * sy + p.z * cy) * s + lean.z * k)

	## How far [param off], from its crown's middle, faces the sun at [param to_sun], 0..1: what gives the crown its roundness.
	func faces(off: Vector3, to_sun: Vector3) -> float:
		var x := off.x * cy - off.z * sy
		var z := off.x * sy + off.z * cy
		return clampf((x * to_sun.x + off.y * to_sun.y + z * to_sun.z) / maxf(0.0001, off.length()) * 0.5 + 0.5, 0.0, 1.0)


class TreesShot:
	extends Land.Shot

	const Wood := preload("res://src/layers/land_trees.gd")
	## The sides of a round limb.
	const SIDES := 6

	var wood: Wood
	var clock := 0.0
	var front := 0.0
	var gust := 0.0
	var breeze := 0.0
	var flutter := 0.0
	var season := 0.0
	var shed := 0.0
	var rim := 0.0

	func reach() -> float:
		return 1.4

	# The map is read at the land's vertices: a texel wider than the gap between two of them keeps an edge soft, and a finer
	# one shimmers.
	func cells() -> int:
		return 128

	func cast(_frame: Land.Frame, shadow: ShadowField) -> void:
		for t in wood.trees:
			var g := _grown(t)
			if g < 0.1:
				continue
			var h := t.h * g
			shadow.add_box(t.at, Vector3.UP, Vector3.RIGHT, Vector3.BACK, t.trunk, h * 0.7, true)
			if wood.leaf > 0.25:
				# Under the crown's own width: at all of it hundreds of them merge into one blanket.
				shadow.add_box(t.at + Vector3.UP * (h * 0.6), Vector3.UP, Vector3.RIGHT, Vector3.BACK,
					t.crown_r * g * wood.leaf * 0.72, h * 0.34, true)

	func emit(frame: Land.Frame, faces: Terrain.FaceList, _shadow: ShadowField) -> void:
		var keys := _seen(frame)
		if keys.is_empty():
			return
		var nearest := (wood.trees[Terrain.FaceList.place(keys[0])].at - frame.lens.eye).length()
		for rank in keys.size():
			var t := wood.trees[Terrain.FaceList.place(keys[rank])]
			var far := (t.at - frame.lens.eye).length()
			var detail := 2
			if far < nearest + wood.near_reach and rank < wood.near_most:
				detail = 0
			elif far < nearest + wood.mid_reach and rank < wood.mid_most:
				detail = 1
			_tree(frame, faces, t, detail, far)

	## How far [param t] has grown this season, 0..1.
	func _grown(t: Stem) -> float:
		return clampf((season - t.late) / 0.45, 0.0, 1.0)

	## The trees in the frame, nearest first, each a key its place is read from: the camera stands in the wood, so most are
	## beside or behind it.
	func _seen(frame: Land.Frame) -> PackedInt64Array:
		var lens := frame.lens
		var out := PackedInt64Array()
		for i in wood.trees.size():
			var t := wood.trees[i]
			var o := lens.project(t.at + Vector3.UP * (t.h * 0.6))
			if o.z <= lens.near:
				continue
			var r := (t.crown_r + t.h * 0.5) * 2.4 / o.z
			if absf(o.x) > frame.half.x + r or absf(o.y) > frame.half.y + r or r * frame.u < 0.8:
				continue
			out.append(Terrain.FaceList.key(-(t.at - lens.eye).length(), i))
		out.sort()
		return out

	## One tree: [param detail] 0 with round limbs and every leaf mass, 1 ribbons without the finest wood and a third of the
	## leaves, 2 a trunk and the masses of its crown.
	func _tree(frame: Land.Frame, faces: Terrain.FaceList, t: Stem, detail: int, far: float) -> void:
		var g := _grown(t)
		if g <= 0.02:
			return
		var p := Stood.new()
		p.at = t.at
		p.s = t.s
		p.cy = t.cy
		p.sy = t.sy
		p.inv_h = 1.0 / maxf(0.001, t.h)
		p.grown = g
		# The gust is here as far as its front is: a bell that travels along the wind.
		var off := (wood.wind.x * t.at.x + wood.wind.z * t.at.z - front) / maxf(0.05, wood.gust_width)
		var swing := sin(clock * t.rate + t.phase)
		var ripple := sin(clock * t.rate * 1.7 + t.phase * 1.3)
		p.lean = wood.wind * (t.h * wood.gust_reach * ((0.16 + 0.30 * breeze) * swing
			+ 1.5 * gust * exp(-off * off) * (0.65 + 0.35 * ripple)))
		p.shade = 0.42 + 0.58 * frame.terrain.shadow_at(t.at.x, t.at.z)
		p.band = clampf(frame.f.sample(t.band), 0.0, 1.0)
		p.haze = frame.haze_at(far)
		_limbs(frame, faces, t, p, detail)
		if detail == 2:
			_crown(frame, faces, t, p)
		elif wood.leaf > 0.02:
			_leaves(frame, faces, t, p, 3 if detail == 1 else 1)

	func _limbs(frame: Land.Frame, faces: Terrain.FaceList, t: Stem, p: Stood, detail: int) -> void:
		var model := t.model
		var orders := model.level_end.size()
		# Segments lie order by order, so one number is how much of the tree is walked.
		var walked := model.segs.size()
		if detail == 2:
			walked = model.level_end[0] if orders > 0 else 0
		elif detail == 1 and orders > 1:
			walked = model.level_end[clampi(orders - 3, 1, orders - 1)]
		var val := clampf(wood.bark_val * p.shade * (0.72 + 0.30 * p.band) * frame.lit, 0.05, 1.4)
		var h := fposmod(wood.bark_hue + t.hue * 0.5, 1.0)
		for i in walked:
			var sg := model.segs[i]
			if sg.born0 > p.grown:
				continue
			# The length the growth has reached is drawn as far as it has.
			var grown := clampf((p.grown - sg.born0) / maxf(1e-4, sg.born - sg.born0), 0.0, 1.0)
			var a := p.place(sg.a)
			var b := p.place(sg.b if grown >= 0.999 else sg.a.lerp(sg.b, grown))
			# Finer wood is paler and less colored.
			var fine := clampf(float(sg.depth) / 4.0, 0.0, 1.0)
			var col := frame.hazed(Color.from_hsv(h, clampf(wood.bark_sat * (1.0 - 0.3 * fine), 0.02, 0.95),
				clampf(val * (1.0 + 0.22 * fine), 0.03, 1.4), frame.reveal), p.haze * 0.85)
			if detail == 0 and sg.depth <= 1:
				# Only the heavy wood is worth a tube: a twig's would be three slivers.
				Branch3D.loft_tube(faces, frame.lens, frame.u, a, b, sg.w0 * t.s, sg.w1 * t.s, SIDES, col, frame.to_sun,
					0.42, rim * 0.55)
			else:
				Branch3D.loft_ribbon(faces, frame.lens, frame.u, a, b, sg.w0 * t.s, sg.w1 * t.s,
					Color(col.r * 0.78, col.g * 0.78, col.b * 0.78, col.a), col)

	## The leaf masses, one in every [param thin] of the sites its foliage takes.
	func _leaves(frame: Land.Frame, faces: Terrain.FaceList, t: Stem, p: Stood, thin: int) -> void:
		var look := t.leaves
		var sat := clampf(look.sat * (0.85 + 0.3 * p.band), 0.03, 0.98)
		var val := look.val * p.shade * (0.68 + 0.36 * p.band + 0.22 * frame.glow) * frame.lit
		var h := _leaf_hue(frame) + look.dh + t.hue
		var stride := maxi(1, roundi(float(look.stride) / maxf(0.05, wood.leaf))) * thin
		for i in range(0, t.model.leaves.size(), stride):
			var l := t.model.leaves[i]
			if l.born > p.grown:
				continue
			var held := 1.0 - smoothstep(l.release, l.release + 0.07, shed * t.sheds)
			if held <= 0.02:
				continue
			var beat := clock * 9.0 + l.phase
			var blown := flutter * l.size * t.s * 1.4
			var at := p.place(l.p) + frame.right * (sin(beat) * blown) + frame.up * (cos(beat * 1.3) * blown * 0.6)
			var col := Color.from_hsv(
				fposmod(h + l.hue + wood.turn * look.turn * l.along + (look.second_dh if l.second else 0.0), 1.0), sat,
				clampf(val * (0.62 + 0.62 * p.faces(l.p - t.model.crown, frame.to_sun)) * l.dapple, 0.05, 1.35),
				frame.reveal * held * 0.92)
			Branch3D.billboard_fan(faces, frame.lens, frame.u, at, frame.right, frame.up, l.size * t.s,
				frame.hazed(col, p.haze * 0.8), look.sides, look.ragged, l.ragged, look.hard)

	## A distant tree's crown: a few masses shaded as the near ones' leaves are, so the light does not change where detail does.
	func _crown(frame: Land.Frame, faces: Terrain.FaceList, t: Stem, p: Stood) -> void:
		if wood.leaf <= 0.05 or p.grown < 0.5:
			return
		var look := t.leaves
		var open := smoothstep(0.45, 1.0, p.grown) * clampf(wood.leaf * 1.2, 0.0, 1.0)
		var held := 1.0 - smoothstep(0.35, 0.85, shed * t.sheds)
		var a := frame.reveal * (0.35 + 0.5 * held) * open
		if a <= 0.02:
			return
		var col := frame.hazed(Color.from_hsv(fposmod(_leaf_hue(frame) + look.dh + t.hue + wood.turn * look.turn, 1.0),
			clampf(look.sat * 0.9, 0.03, 0.95),
			clampf(look.val * p.shade * (0.62 + 0.3 * p.band) * frame.lit, 0.05, 1.3), a), p.haze * 0.9)
		for puff in t.model.puffs:
			var k := 0.66 + 0.58 * p.faces(puff.p - t.model.crown, frame.to_sun)
			# Rounder than a leaf mass and as hard as the stand's: softer, the far half of the wood reads as cotton wool.
			Branch3D.billboard_fan(faces, frame.lens, frame.u, p.place(puff.p), frame.right, frame.up, puff.r * t.s * open,
				Color(col.r * k, col.g * k, col.b * k, col.a), 8, 0.42, puff.ragged, 0.82 * look.hard)

	## The wood's leaf hue, a quarter of the way to the music's key as far as it is tonal.
	func _leaf_hue(frame: Land.Frame) -> float:
		return Wood._toward(wood.hue, frame.tonal.x, 0.25 * frame.tonal.y)

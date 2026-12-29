extends RefCounted
class_name Landform

## Landform - the ground a distribution stands on: a height at every point (cm) from a few numbers - rolling hills, ridged
## mountains, mesas, terraces, a valley the city lies along or a basin it lies in - level where the city stands and rising (or
## falling) away from it out to its reach. Its shapes are [Field]s; worked once into a grid ([method of]), then stood on ([method
## height_at], [method under] the lowest under a footprint, [method slope_at]), drawn ([method mesh]) and handed to fog as an
## image of its heights ([method image]).
##
## A land as written is made sure of by [method sanitize] ([constant FIELDS]; a shape it does not know is the plain); `flat` unset
## is the city's core, a share of its reach its maker hands in: its outskirts climb the land. Its heights never fall below the
## level the city stands at but where `rise` is below 0 (the land falling away from a city on a rise) or it is in blocks, so what
## lies low between hills is round the city.
##
## A WIDE LAND (a world of [Tiles]: [method of] told how far its tiles go) is worked on a grid that widens outward ([member
## wind]): a few centimeters between its points where the camera goes, a meter far off, so it runs to a horizon a hundred meters
## away for the cost of a small one. `beyond` is a second land risen past the first - mountains behind a plain - and `paint` what
## its ground is colored with ([constant PAINT], shaders/land.gdshader): all of it read by where a place is in the world, so none
## of it ends or repeats at a tile's edge.
##
## ON A RIBBON ([Ribbon]: [method of] told the strip it is) it is as long as the strip and no wider, its grid even, its ground
## risen toward both edges as its `rims` say ([constant RIMS]).
##
## WATER (`water`, [constant WATER]) lies at one level over all of it, wherever the land is lower; a course may cut its bed, and
## one that is a coast (its `sea`) has the land fall away under it on that side, in cliffs and coves ([method _coast]).
##
## TORN (`torn`, [TornLand]): where a piece of it was lifted out of the ground, the crater it left and the piece that hangs over
## it. What stands in a crater stands on its shelves and its floor; [method aboard] is the land as one standing on the piece has
## it.
##
## MOUNDS (`mounds`, [constant MOUND]) are ground raised or sunk where its maker says, over all of it: a castle's hill, a dell.
##
## A pure function of its numbers and the seed, with no tree: safe on a worker.
##
## Test: tests/geometry/landform_unit.gd.

## The shapes a land takes.
const SHAPES := {
	"plain": {"label": "Plain", "blurb": "Nearly level, gentle swells far apart."},
	"hills": {"label": "Rolling hills", "blurb": "Rounded hills running into one another, soft valleys between."},
	"ridges": {"label": "Ridges", "blurb": "Mountains with sharp ridges and deep folds between them."},
	"massifs": {"label": "Great mountains", "blurb": "A few great peaks standing far apart, each climbing steeply out of sweeping foothills many times as wide as it is high; most modest, one or two giants. For what lies `beyond`, its `size` several times its `height`."},
	"mesas": {"label": "Mesas", "blurb": "Flat-topped hills with steep sides, standing apart on a low floor."},
	"terraces": {"label": "Terraces", "blurb": "Hills in steps, each a level shelf with a short rise to the next."},
	"blocks": {"label": "Cut blocks", "blurb": "Great blocks standing close, each flat on top at a height and a tilt of its own, sheer-sided, narrow gullies between, the place on top of the one at the middle: `size` at least twice as far across as the place. Broken pavement, a country of cut cheese."},
	"valley": {"label": "A valley", "blurb": "Two ranges with a long valley between them, the city on its floor."},
	"basin": {"label": "A basin", "blurb": "The land rising all round the city, a bowl among hills."},
}
## What a land is told: `[least, most, default, what]` each, but its shape and color.
const FIELDS := {
	"height": [0.0, 800.0, 60.0, "how high its hills rise at the most (cm)"],
	"size": [20.0, 3000.0, 300.0, "how far across a hill is (cm)"],
	"rough": [0.0, 1.0, 0.4, "how broken it is: 0 smooth swells, 1 crags and gullies"],
	"flat": [0.0, 3000.0, 0.0,
		"how far from the middle it is kept level (cm; 0 the city's core, its outskirts climbing the land)"],
	"rise": [-1.0, 1.0, 0.5, "how much it rises away from the city: 1 low near it and full height far off, 0 as high everywhere, below 0 falling away from a city on a rise"],
	"turn": [-180.0, 180.0, 0.0, "which way a valley runs (degrees round from left to right)"],
	"steps": [2.0, 12.0, 5.0, "how many shelves terraces have"],
	"holes": [0.0, 1.0, 0.0, "how full of round hollows it is, from a tenth of `size` across to half of it: 0 none, 0.5 a cratered land, 1 a hole wherever there is room for one (cheese)"],
	"crags": [0.05, 1.0, 1.0,
		"how finely its cliffs and great mountains are cut, a share of the finest there is: less stands sooner and costs less to draw"],
	"reach": [200.0, 24000.0, 2000.0,
		"how far the land goes from the middle (cm); a world of tiles carries it past them to the horizon"],
}
## What the land risen past the first (`beyond`) is told beside its shape.
const BEYOND := {
	"height": [0.0, 9000.0, 900.0, "how high it rises at the most (cm)"],
	"size": [50.0, 40000.0, 1600.0,
		"how far across one of its hills or mountains is (cm); for `massifs`, how far apart they stand"],
	"rough": [0.0, 1.0, 0.6, "how broken it is"],
	"from": [0.0, 24000.0, 1500.0, "how far from the middle it begins to rise (cm)"],
	"full": [0.0, 24000.0, 4500.0, "how far from the middle it stands at its full height (cm)"],
	"steps": [2.0, 12.0, 5.0, "how many shelves terraces have"],
	"share": [0.0, 1.0, 0.45, "for `massifs`: how many of the places for a mountain hold one"],
}
## The most mounds a land has, and what each is told beside `at` ([x, z], cm: its middle).
const MOUNDS_MOST := 12
const MOUND := {
	"size": [4.0, 4000.0, 60.0, "how far across it is at its foot (cm)"],
	"height": [-400.0, 800.0, 15.0, "how high it rises (cm); below 0 a hollow"],
	"top": [0.0, 0.9, 0.35, "how much of it is level at the top: 0 a round hill, 0.6 a table to build on"],
}
## What the ground is painted with (`paint`): the colors, then the numbers.
const PAINT_COLORS := {
	"ground": "the ground's own color: grass, sand, snow", "ground2": "another it is mottled with in broad patches",
	"rock": "bare rock, where it is steep", "high": "its color high up: snow, heather, scree",
	"path": "the lanes' color: earth, cobbles, sand", "field": "fields, the first of three kinds", "field2": "the second",
	"field3": "the third", "growth": "the clumps that stand on ground left wild (`lush`)",
	"litter": "what lies under trees and between houses (`shade_under`): old leaves, trodden earth",
	"shore": "the ground where water meets it",
}
const PAINT := {
	"broad": [10.0, 3000.0, 160.0,
		"how far across the patches of `ground2` are (cm): 160 mottled grass, 1200 whole countries of it"],
	"gather": [5.0, 3000.0, 90.0,
		"how far apart the hearts are that what grows is gathered round (cm; `gather` and `stand` in a law): the ground is greener and rougher there, and opens to short turf between"],
	"steep": [0.0, 3.0, 0.75, "how steep the ground is where rock shows (its rise over its run)"],
	"high_from": [0.0, 4000.0, 4000.0, "how high the ground is where `high` begins (cm)"],
	"path_width": [0.0, 60.0, 0.0, "how wide the lanes are worn (cm; 0: as wide as the lanes the layouts cut)"],
	"streets": [0.0, 2.0, 0.0,
		"how wide a city's straight streets are worn into the ground too, times how wide its `blocks` cut them (0 not at all: grass between the houses; 1 a street of trodden earth or paving from wall to wall)"],
	"worn": [0.0, 1.0, 0.4, "how ragged and grassed over the lanes' edges are"],
	"field_size": [0.0, 400.0, 0.0,
		"how far across a field is (cm; 0 no fields): as `fields` is laid, for its hedges to stand on the lines between"],
	"field_from": [0.0, 12000.0, 120.0, "how far from the middle the fields begin (cm)"],
	"field_to": [0.0, 12000.0, 1500.0, "how far from the middle the last of them are (cm)"],
	"field_share": [0.0, 1.0, 0.7, "how much of the ground between is fields: the rest is left as the ground"],
	"furrows": [0.0, 1.0, 0.5, "how plainly the fields show their rows"],
	"lush": [0.0, 1.0, 0.0, "how rough with growth the open ground is: 0 mown, 0.4 grazed, 0.8 wild"],
	"flowers": [0.0, 1.0, 1.0, "how many of the weeds in it are in flower: 0 none, gone to seed, as in winter or a dead place"],
	"grain": [0.0, 1.0, 0.0, "how grainy the ground is from close by - crumbs and grit, down to what an eye a finger off can see: 0 smooth, 0.5 earth, 1 coarse crumbs"],
	"pores": [0.0, 1.0, 0.0, "how full of round holes its `rock`, wherever it is cut steep, is: 0 cracked and bedded as rock is, 1 smooth and holed as cheese or pumice"],
	"shade_under": [0.0, 1.0, 0.0,
		"how dark and littered the ground is under what stands close - trees, houses shoulder to shoulder: 0 not at all, 0.8 a forest's floor"],
}
## The ground risen toward both edges of a ribbon (`rims`): mountains under its walls.
const RIMS := {
	"height": [0.0, 400.0, 30.0, "how high it stands at the edge (cm)"],
	"wide": [1.0, 600.0, 40.0, "how far in from the edge it begins to rise (cm)"],
	"size": [5.0, 1000.0, 60.0, "how far across one of its mountains is (cm)"],
	"rough": [0.0, 1.0, 0.7, "how broken they are"],
	"long": [50.0, 20000.0, 1200.0,
		"how far along the band a range runs before it is another: high country, a pass, high country again (cm)"],
	"wild": [0.0, 1.0, 0.35,
		"how far its peaks outgrow each other: 0 all much alike, 1 a few towering up to four times `height`"],
	"arch": [0.0, 1.0, 0.0,
		"how far its heights lean in over the land, the tallest most: 0 upright, 0.5 curling over like a wave"],
	"grows": [0.0, 1.0, 0.75,
		"how far they grow into a band's wall: 0 they stand apart from it, 0.5 their slopes bank halfway up it, 1 to its top here and there"],
}
## What its water is told (`water`): a lake, a river, a sea - everywhere the land lies lower than it.
const WATER := {
	"level": [-400.0, 400.0, 0.0, "how high it lies (cm): the land under it is its bed"],
	"murk": [0.5, 200.0, 12.0, "how deep one sees into it (cm)"],
	"waves": [0.0, 1.0, 0.35, "how rough it is: 0 a mirror, 1 a windy sea"],
	"swell": [0.0, 12.0, 0.0, "how tall the long waves are that run in from the open sea (cm; 0: none): they bend round headlands, spill on beaches and break on cliffs ([Swell]). 2 a fair day on an ocean's coast, 5 a storm's"],
	"swell_seconds": [3.0, 20.0, 9.0, "how long from one of them to the next (s): 6 a small sea's, 10 to 14 an ocean's"],
	"swell_from": [-180.0, 180.0, 0.0, "which way they run (degrees): 0 toward +x, from the west; 90 toward +z"],
}
const WATER_COLORS := {"color": "its color where it is shallow", "deep": "its color where it is deep"}
## How deep [method wet_at] says a land with no water is everywhere (cm).
const DRY := -999.0
## How far apart the water's shores are looked for, how closely (cm), and what is answered where they are farther.
const SPAN_MOST := 400.0
const SPAN_STEP := 2.0
const NO_SHORE := 999.0
## How far to either side the ground's slope is felt where it is torn (cm).
const TORN_STEP := 1.0
## Its grid's points along a side; how much of the city's reach is level where `flat` is unset (its core: the outskirts climb the
## land); and how far past its level ground it eases into hills (a share of `flat`, at least a share of a hill's size).
const GRID := 193
const CORE := 0.55
const EASE := 0.6
const EASE_SIZE := 0.4
## A wide land's grid: its points along a side, and how much more closely they stand at the middle than at its edge (an
## exponent: e to it times as close).
const WIDE_GRID := 449
const WIND := 3.4
## How far a wide land goes at the most with its points as close at the middle as [constant WIND] has them (cm): one that goes
## farther opens out the more, and is as close there.
const WIND_FAR := 12000.0
## How far apart a strip's grid lines are at its middle (cm), and the most points it has: its lines along open out from there as
## far as that asks ([method _open]).
const STRIP_CELL := 5.5
const STRIP_MOST := 200000
## How far past its tiles a world's land goes, a share of their reach, and the least it goes (cm): what is seen of it there is its
## shape through the haze.
const PAST_TILES := 3.0
const HORIZON := 5000.0
## How far from the middle of a wide land fog is handed its heights, at the least (cm).
const NEAR_LEAST := 1500.0

## The land, made sure of ([method sanitize]).
var spec := {}
## Its grid's points along a side, and how much it widens outward (0 evenly spaced, [constant WIND]).
var grid := GRID
var wind := 0.0
## How far from the middle its heights are handed to fog ([method image]; 0: all of it), and its lowest and highest there.
var near := 0.0
var near_low := 0.0
var near_high := 0.0
## Its heights (cm), [member grid] to a side, x fastest, over [member rect].
var heights := PackedFloat32Array()
## Where its grid lies (cm, x then z, the middle 0).
var rect := Rect2()
## Its lowest and highest heights (cm).
var low := 0.0
var high := 0.0
## Whether it is a ribbon's strip: [member grid] points across and [member rows] along.
var strip := false
var rows := GRID
var _cell := 1.0
## How a strip's lines along open out: how far from its middle they are twice as far apart (cm), how much farther apart each is
## than the one before, and which line lies at the middle.
var open := Vector3(1.0, 1.0, 0.0)
## The seed it was drawn by, and how far its level core reaches (cm).
var drawn_by := Vector2.ZERO
## Where it was torn; its heights as they were before ([member heights] with none); and whether it is the pieces' turf that is
## stood on ([method aboard]).
var torn: Array[TornLand] = []
var _whole := PackedFloat32Array()
var _aboard := false
## The mountains along a strip's edges, and its land without them: its own heights, and how much of the ground there is not a
## course's (a river through them cuts them).
var ranges: Ranges = null
var _plain := PackedFloat32Array()
var _own := PackedFloat32Array()
var _lines := PackedFloat32Array()   # where each of its grid's lines lies (cm), across and along
var _lines_z := PackedFloat32Array()


## A land as written ([param raw]), every number in its range and its shape one it knows; its color a color (else [param color]).
static func sanitize(raw: Variant, color := "#0b0d12") -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	var out := {"shape": String(d["shape"]) if SHAPES.has(String(d.get("shape", ""))) else "plain",
		"color": String(d["color"]) if d.get("color") is String and Color.html_is_valid(String(d["color"])) else color}
	for k: String in FIELDS:
		var f: Array = FIELDS[k]
		var v: Variant = d.get(k)
		out[k] = clampf(float(v), float(f[0]), float(f[1])) if v is float or v is int else float(f[2])
	if d.get("beyond") is Dictionary:
		var b: Dictionary = d["beyond"]
		var safe := _numbers(b, BEYOND)
		safe["shape"] = String(b["shape"]) if SHAPES.has(String(b.get("shape", ""))) else "ridges"
		if _a_place(b.get("summit")):
			safe["summit"] = Vector2(float(b["summit"][0]), float(b["summit"][1]))
		safe["full"] = maxf(float(safe["full"]), float(safe["from"]) + 1.0)
		out["beyond"] = safe
	if d.get("paint") is Dictionary:
		var p: Dictionary = d["paint"]
		var safe := _numbers(p, PAINT)
		for k: String in PAINT_COLORS:
			if p.get(k) is String and Color.html_is_valid(String(p[k])):
				safe[k] = String(p[k])
		out["paint"] = safe
	if d.get("rims") is Dictionary:
		out["rims"] = _numbers(d["rims"], RIMS)
	if d.get("water") is Dictionary:
		var w: Dictionary = d["water"]
		var safe := _numbers(w, WATER)
		for k: String in WATER_COLORS:
			if w.get(k) is String and Color.html_is_valid(String(w[k])):
				safe[k] = String(w[k])
		out["water"] = safe
	if d.get("mounds") is Array:
		var list: Array = []
		for m: Variant in (d["mounds"] as Array).slice(0, MOUNDS_MOST):
			if m is Dictionary and _a_place((m as Dictionary).get("at")):
				var safe := _numbers(m, MOUND)
				safe["at"] = Vector2(float(m["at"][0]), float(m["at"][1]))
				list.append(safe)
		out["mounds"] = list
	if d.get("grounds") is Array:
		out["grounds"] = (d["grounds"] as Array).duplicate(true)
	if d.get("torn") is Array and TornLand.problems(d["torn"], "torn").is_empty() and not (d["torn"] as Array).is_empty():
		out["torn"] = (d["torn"] as Array).map(func(t: Dictionary) -> Dictionary: return TornLand.sanitize(t))
	return out


# (written as a list, or a place already: a land made sure of twice is the land it was)
static func _a_place(v: Variant) -> bool:
	return v is Vector2 or v is Array and (v as Array).size() == 2 and Schema.is_number(v[0]) and Schema.is_number(v[1])


## The numbers [param fields] names of [param raw], each in its range, its default where it says none.
static func _numbers(raw: Dictionary, fields: Dictionary) -> Dictionary:
	var out := {}
	for k: String in fields:
		var f: Array = fields[k]
		var v: Variant = raw.get(k)
		out[k] = clampf(float(v), float(f[0]), float(f[1])) if v is float or v is int else float(f[2])
	return out


## What is wrong with [param raw] as a land, a line each: a shape it does not know, a number that is not one.
static func problems(raw: Variant, at := "land") -> PackedStringArray:
	var out := PackedStringArray()
	if not (raw is Dictionary):
		out.append("%s: a land is a record ({shape, height, size, ...})" % at)
		return out
	var d: Dictionary = raw
	if d.has("shape") and not SHAPES.has(String(d["shape"])):
		out.append("%s.shape: \"%s\" is no shape (%s)" % [at, String(d["shape"]), ", ".join(PackedStringArray(SHAPES.keys()))])
	for k: Variant in d:
		if FIELDS.has(k) and not (d[k] is float or d[k] is int):
			out.append("%s.%s: a number" % [at, k])
		elif k == "beyond" or k == "paint" or k == "water" or k == "rims":
			if not (d[k] is Dictionary):
				out.append("%s.%s: a record" % [at, k])
				continue
			var fields: Dictionary = {"beyond": BEYOND, "paint": PAINT, "water": WATER, "rims": RIMS}[k]
			var hues: Dictionary = {"beyond": {}, "paint": PAINT_COLORS, "water": WATER_COLORS, "rims": {}}[k]
			for f: Variant in d[k]:
				var v: Variant = (d[k] as Dictionary)[f]
				if fields.has(f):
					if not (v is float or v is int):
						out.append("%s.%s.%s: a number" % [at, k, f])
				elif hues.has(f):
					if not (v is String and Color.html_is_valid(String(v))):
						out.append("%s.%s.%s: a color, \"#rrggbb\"" % [at, k, f])
				elif k == "beyond" and f == "summit":
					if not _a_place(v):
						out.append("%s.beyond.summit: [x, z], where the greatest of its mountains stands" % at)
				elif k == "beyond" and f == "shape":
					if not SHAPES.has(String(v)):
						out.append("%s.beyond.shape: \"%s\" is no shape (%s)"
							% [at, v, ", ".join(PackedStringArray(SHAPES.keys()))])
				else:
					out.append("%s.%s: \"%s\" is not what it is told (%s)" % [at, k, f, ", ".join(PackedStringArray(
						(["shape", "summit"] if k == "beyond" else hues.keys()) + fields.keys()))])
		elif k == "grounds":
			if not d[k] is Array:
				out.append("%s.grounds: a list" % at)
		elif k == "torn":
			out.append_array(TornLand.problems(d[k], "%s.torn" % at))
		elif k == "mounds":
			if not (d[k] is Array) or (d[k] as Array).size() > MOUNDS_MOST:
				out.append("%s.mounds: a list, at most %d" % [at, MOUNDS_MOST])
				continue
			for m: Variant in d[k]:
				if not (m is Dictionary) or not _a_place((m as Dictionary).get("at")):
					out.append("%s.mounds: each is {at: [x, z], size, height, top}" % at)
					continue
				for f: Variant in m:
					if f != "at" and not (MOUND.has(f) and Schema.is_number(m[f])):
						out.append("%s.mounds: \"%s\" is not a number a mound is told (at, %s)" % [at, f,
							", ".join(PackedStringArray(MOUND.keys()))])
		elif not FIELDS.has(k) and k != "shape" and k != "color":
			out.append("%s: \"%s\" is not what a land is told (shape, color, beyond, paint, water, rims, mounds, torn, grounds, %s)"
				% [at, k, ", ".join(PackedStringArray(FIELDS.keys()))])
	return out


## What a land is told, a line a name, for whoever writes one: its own numbers, then those of `beyond` and `paint`.
static func told() -> Dictionary:
	var row := func(fields: Dictionary, k: String) -> Dictionary:
		var f: Array = fields[k]
		return {"name": k, "least": f[0], "most": f[1], "default": f[2], "what": f[3]}
	return {"shapes": SHAPES.keys().map(func(k: String) -> Dictionary: return {"name": k, "what": (SHAPES[k] as Dictionary)["blurb"]}),
		"own": FIELDS.keys().map(func(k: String) -> Dictionary: return row.call(FIELDS, k)),
		"mounds": MOUND.keys().map(func(k: String) -> Dictionary: return row.call(MOUND, k)), "mounds_most": MOUNDS_MOST,
		"torn": TornLand.FIELDS.keys().map(func(k: String) -> Dictionary: return row.call(TornLand.FIELDS, k)),
		"torn_colors": TornLand.COLORS.keys().map(func(k: String) -> Dictionary: return {"name": k, "what": TornLand.COLORS[k]}),
		"torn_most": TornLand.MOST,
		"beyond": BEYOND.keys().map(func(k: String) -> Dictionary: return row.call(BEYOND, k)),
		"colors": PAINT_COLORS.keys().map(func(k: String) -> Dictionary: return {"name": k, "what": PAINT_COLORS[k]}),
		"paint": PAINT.keys().map(func(k: String) -> Dictionary: return row.call(PAINT, k)),
		"water_colors": WATER_COLORS.keys().map(func(k: String) -> Dictionary: return {"name": k, "what": WATER_COLORS[k]}),
		"rims": RIMS.keys().map(func(k: String) -> Dictionary: return row.call(RIMS, k)),
		"water": WATER.keys().map(func(k: String) -> Dictionary: return row.call(WATER, k))}


## The land [param raw] worked with [param seed] round a city reaching [param city] (cm) from its middle: level over its core
## where its own `flat` is unset. Under a world whose tiles reach [param tiles] cm (0: none) it is a wide land, out past them to
## the horizon.
##
## The ground is raised and cut along [param courses] ([constant Courses.ROW]'s `rise`, `cut`, `wide`, `ease`).
##
## On a ribbon it is [param on] (cm, x then z) and nothing past it, sunk nowhere below [param least] (cm): through the band.
static func of(raw: Variant, seed: int, city := 300.0, tiles := 0.0, courses: Array[Courses.Line] = [],
	on := Rect2(), least := -INF) -> Landform:
	var l := Landform.new()
	l.spec = sanitize(raw)
	if on.has_area():
		l.strip = true
		l.rect = on
		l.grid = maxi(ceili(on.size.x / STRIP_CELL) + 1, 3)
		l._open()
	elif tiles > 0.0:
		l.spec["reach"] = minf(maxf(maxf(float(l.spec["reach"]), tiles * PAST_TILES), HORIZON),
			float((FIELDS["reach"] as Array)[1]))
		l.near = minf(maxf(tiles, NEAR_LEAST), float(l.spec["reach"]))
		l.grid = WIDE_GRID
		l.wind = _wound(float(l.spec["reach"]))
	l._work(seed, city, shaping(courses), least)
	l._tear(seed)
	return l


# How much closer a wide land's points stand at its middle where it goes `reach` (cm).
static func _wound(reach: float) -> float:
	if reach <= WIND_FAR:
		return WIND
	var want := WIND / (exp(WIND) - 1.0) * WIND_FAR / reach
	var a := WIND
	var b := WIND * 3.0
	for _k in 24:
		var m := (a + b) * 0.5
		if m / (exp(m) - 1.0) > want:
			a = m
		else:
			b = m
	return a


# Its torn places opened: a band has none.
func _tear(seed: int) -> void:
	if strip or not spec.has("torn"):
		return
	var said: Array = spec["torn"]
	_whole = heights.duplicate()
	var opened: Array[TornLand] = []
	for k in said.size():
		opened.append(TornLand.of(said[k] as Dictionary, hash([seed, "torn", k]), height_at))
	torn = opened
	for j in rows:
		for i in grid:
			var h := _level_in(_lines[i], _lines_z[j])
			if not is_nan(h):
				heights[j * grid + i] = h
				low = minf(low, h)
				near_low = minf(near_low, h)


# How high the ground is in the crater at a place (cm), NAN in none.
func _level_in(x: float, z: float) -> float:
	for t in torn:
		if t.holds(x, z):
			return t.level_at(x, z)
	return NAN


## The crater a place is in, null in none.
func torn_at(x: float, z: float) -> TornLand:
	for t in torn:
		if t.holds(x, z):
			return t
	return null


## How far a place is outside the nearest crater's rim (cm; below 0 in it, [constant NO_SHORE] with none).
func off_rim(x: float, z: float) -> float:
	var out := NO_SHORE
	for t in torn:
		out = minf(out, -t.inside(x, z))
	return out


## Its heights as they were before it was torn, by its grid: what water lies on.
func whole() -> PackedFloat32Array:
	return heights if _whole.is_empty() else _whole


## The land as what stands on its torn pieces has it: their turf where they are ([method misplaced] elsewhere).
func aboard() -> Landform:
	var l := Landform.new()
	for k: String in ["spec", "grid", "wind", "heights", "rect", "low", "high", "rows", "torn", "_cell", "_lines", "_lines_z",
		"_whole"]:
		l.set(k, get(k))
	l._aboard = true
	return l


## Whether a thing with a footprint [param w] by [param d] (cm) at [param at], turned [param yaw] degrees, has no ground of its
## own: across a crater's rim or the edge of one of its shelves; on a torn piece, out past its edge.
func misplaced(at: Vector2, w: float, d: float, yaw: float) -> bool:
	if torn.is_empty():
		return false
	var b := Vector2(w * 0.45, 0.0).rotated(deg_to_rad(-yaw))
	var c := Vector2(0.0, d * 0.45).rotated(deg_to_rad(-yaw))
	for t in torn:
		var here := t.shelf_at(at.x, at.y)
		for s: Vector2 in [Vector2.ZERO, b + c, b - c, -b + c, -b - c]:
			if _aboard:
				if t.on_piece(at.x + s.x, at.y + s.y) < 0.0:
					return true
			elif t.shelf_at(at.x + s.x, at.y + s.y) != here:
				return true
	return false


func _work(seed: int, city: float, courses: Array[Courses.Line] = [], least := -INF) -> void:
	var reach := float(spec["reach"])
	var flat := float(spec["flat"]) if float(spec["flat"]) > 0.0 else city * CORE
	flat = minf(flat, reach * 0.8)
	drawn_by = Vector2(seed, flat)
	var shaped := Shaped.new(spec, seed, flat, courses, least)
	if not strip:
		rect = Rect2(-reach, -reach, reach * 2.0, reach * 2.0)
		rows = grid
	_cell = rect.size.x / float(grid - 1)
	_lines.resize(grid)
	for i in grid:
		_lines[i] = _line(i)
	_lines_z = _lines
	if strip:
		_lines_z = PackedFloat32Array()
		for j in rows:
			var k := float(j) - open.z
			_lines_z.append(clampf(signf(k) * open.x * (exp(absf(k) * open.y) - 1.0), rect.position.y, rect.end.y))
	var rims: Dictionary = spec.get("rims", {}) if strip else {}
	heights.resize(grid * rows)
	if not rims.is_empty() and float(rims["height"]) > 0.0:
		ranges = Ranges.of(rims, rect.size.x, seed)
		_plain.resize(grid * rows)
		_own.resize(grid * rows)
	low = INF
	high = -INF
	near_low = INF
	near_high = -INF
	for j in rows:
		for i in grid:
			var p := Vector2(_lines[i], _lines_z[j])
			var told := shaped.at(p)
			var h := told.x
			if ranges != null:
				_plain[j * grid + i] = h
				_own[j * grid + i] = told.y
				h += ranges.at(p.x, p.y) * told.y
			heights[j * grid + i] = h
			low = minf(low, h)
			high = maxf(high, h)
			if near <= 0.0 or maxf(absf(p.x), absf(p.y)) <= near:
				near_low = minf(near_low, h)
				near_high = maxf(near_high, h)


## The land's shape as it was drawn, at any place and not at its grid's points alone: for what is meshed finer ([Crags]). It is
## drawn along [param courses], those that raise or cut it.
func shaped(courses: Array[Courses.Line]) -> Shaped:
	return Shaped.new(spec, int(drawn_by.x), drawn_by.y, shaping(courses), -INF)


## Those of [param courses] that raise or cut the ground.
static func shaping(courses: Array[Courses.Line]) -> Array[Courses.Line]:
	var out: Array[Courses.Line] = []
	for c in courses:
		if float(c.spec.get("rise", 0.0)) != 0.0 or float(c.spec.get("cut", 0.0)) > 0.0 or c.is_coast():
			out.append(c)
	return out


## Where a river comes from: it is cut to the water as far out as what lies `beyond` stands no higher over it than the first
## along its line (cm), its gorge closing until the second, and is a ravine as deep as the third from there up, gone
## [constant RAVINE_RUN] further on - so it comes down off a mountain and never through one.
const HEAD := Vector3(45.0, 170.0, 16.0)
const RAVINE_RUN := 2600.0
## How narrow the ravine is beside the river (a share), and how far apart the places its head is looked for are (cm).
const RAVINE := 0.4
const HEAD_STEP := 50.0

## How high a land stands before its mountains and its roads: worked from what it is told, a place at a time ([method at]).
class Shaped:
	extends RefCounted
	var _spec := {}
	var _shape: Field = null
	var _past: Field = null
	var _flat := 0.0
	var _ease := 0.0
	var _level := 0.0
	var _hole_salt := 0
	var _least := -INF
	var _along := Vector2.RIGHT
	var _coasts: Array[Courses.Line] = []
	var _told: Array = []
	var _ragged := FastNoiseLite.new()

	func _init(spec: Dictionary, seed: int, flat: float, courses: Array[Courses.Line], least: float) -> void:
		_spec = spec
		_flat = flat
		_least = least
		_ease = maxf(flat * EASE, float(spec["size"]) * EASE_SIZE)
		_hole_salt = seed + 211
		_shape = Landform._shape(String(spec["shape"]), seed, float(spec["rough"]), int(spec["steps"]))
		var a := deg_to_rad(float(spec["turn"]))
		_along = Vector2(cos(a), sin(a))
		var beyond: Dictionary = spec.get("beyond", {})
		if not beyond.is_empty():
			_past = Landform._shape(String(beyond["shape"]), seed + 101, float(beyond["rough"]), int(beyond["steps"]),
				float(beyond["share"]), (beyond["summit"] as Vector2) / float(beyond["size"]) if beyond.has("summit")
					else Vector2.INF)
		_level = float((spec["water"] as Dictionary)["level"]) if spec.has("water") else 0.0
		_ragged.seed = (seed + 907) & 0x7FFFFFFF
		_ragged.fractal_octaves = 4
		_ragged.frequency = 1.0
		for c in courses:
			if c.is_coast():
				_coasts.append(c)
			else:
				_told.append([c, float(c.spec["wide"]) * 0.5, float(c.spec["ease"]), float(c.spec["rise"]), float(c.spec["cut"]),
					_heads(c) if _past != null and float(c.spec["cut"]) > 0.0 else []])

	# How high what lies beyond stands at `p` (cm).
	func _beyond_at(p: Vector2) -> float:
		var beyond: Dictionary = _spec["beyond"]
		var up := smoothstep(float(beyond["from"]), float(beyond["full"]), p.length())
		return _past.at(p / float(beyond["size"])) * float(beyond["height"]) * up if up > 0.0 else 0.0

	# Where river `c` begins to close and is closed, each way along it from its middle (cm): [Vector2 back, Vector2 on].
	func _heads(c: Courses.Line) -> Array:
		var out: Array = []
		for dir: float in [-1.0, 1.0]:
			var head := Vector2(INF, INF)
			var s := 0.0
			while s < Courses.REACH:
				var tall := _beyond_at(c.point(s * dir)) - _level
				if tall > HEAD.x and head.x == INF:
					head.x = s
				if tall > HEAD.y:
					head.y = maxf(s, head.x + 200.0)
					break
				s += HEAD_STEP
			out.append(head)
		return out

	# How much of river `c` there is at `p`, its heads `heads`: 1 the river, 0 its ravine; and how deep the ravine is there (cm).
	static func _running(c: Courses.Line, heads: Array, p: Vector2) -> Vector2:
		var s := c.along(p)
		var head: Vector2 = heads[0 if s < 0.0 else 1]
		if head.y == INF:
			return Vector2(1.0, 0.0)
		return Vector2(1.0 - smoothstep(head.x, head.y, absf(s)),
			HEAD.z * (1.0 - smoothstep(head.y, head.y + RAVINE_RUN, absf(s))))

	## How high it stands at [param p] (cm), and how much of its own ground is left there by the courses through it (0 to 1).
	func at(p: Vector2) -> Vector2:
		var size := float(_spec["size"])
		var height := float(_spec["height"])
		var rise := float(_spec["rise"])
		var reach := float(_spec["reach"])
		var r := p.length()
		var raw := _shape.at(p / size)
		match String(_spec["shape"]):
			"valley":
				# low along a line through the middle, rising to either side
				var off := absf(p.dot(Vector2(-_along.y, _along.x)))
				raw *= 1.0 - exp(-pow(off / maxf(_flat + size * 0.5, 1.0), 2.0))
			"basin":
				raw = raw * 0.45 + 0.55 * smoothstep(_flat, reach, r)
		var far := smoothstep(_flat, reach, r)
		var h := raw * height
		if rise >= 0.0:
			h *= lerpf(1.0 - rise, 1.0, far)
		else:
			h = h * (1.0 + rise * 0.5) + rise * height * far
		var stood := smoothstep(_flat, _flat + _ease, r)
		h *= stood
		if _spec["shape"] == "blocks":
			h = (raw - CutBlocks.LEVEL) * height
		if _past != null:
			h += _beyond_at(p)
		if float(_spec["holes"]) > 0.0:
			var least := -CutBlocks.LEVEL * height if _spec["shape"] == "blocks" else 0.0
			h -= CutBlocks.holed(p, size, float(_spec["holes"]), maxf(h - least, 0.0), _hole_salt) * stood
		for m: Dictionary in _spec.get("mounds", []):
			var off := p.distance_to(m["at"]) / (float(m["size"]) * 0.5)
			if off < 1.0:
				h += float(m["height"]) * (1.0 - smoothstep(float(m["top"]), 1.0, off))
		var left := 1.0
		for c: Array in _told:
			var line: Courses.Line = c[0]
			var half: float = c[1]
			var ease_out: float = c[2]
			var aside := absf(line.aside(p))
			if aside > half + ease_out:
				continue
			var runs := _running(line, c[5], p) if not (c[5] as Array).is_empty() else Vector2(1.0, 0.0)
			if runs.x < 1.0:
				half *= lerpf(RAVINE, 1.0, runs.x)
			# (how much of its own ground is left there)
			var own := smoothstep(half, half + ease_out, aside)
			if runs.x < 1.0:
				var bed := minf(h, _level - float(c[4]))
				h -= lerpf(minf(runs.y, h - bed), h - bed, runs.x) * (1.0 - own)
				left = minf(left, lerpf(1.0, own, maxf(runs.x, runs.y / HEAD.z * 0.5)))
				continue
			left = minf(left, own)
			h += float(c[3]) * (1.0 - own)
			if float(c[4]) > 0.0:
				h = lerpf(minf(h, _level - float(c[4]) * (1.0 - 0.6 * pow(minf(aside / maxf(half, 0.1), 1.0), 2.0))), h, own)
		for c in _coasts:
			h = Landform._coast(h, p, c, _level, _ragged)
		return Vector2(maxf(h, _least), left)


# How high ground `h` at `p` is with the sea of coast `c` at its foot, the water at `level`: raised to its brink on the land's
# side, fallen to the sea's bed on the other, its line broken into headlands and coves by `ragged`.
static func _coast(h: float, p: Vector2, c: Courses.Line, level: float, ragged: FastNoiseLite) -> float:
	var out := c.out_to_sea(p)
	var ease := float(c.spec["ease"])
	if out < -ease - 60.0:
		return h
	# (the noise lies within -0.5 and 0.5 for nearly all of it)
	var cove := smoothstep(-0.16, 0.16, ragged.get_noise_2d(p.x / 210.0, p.y / 210.0) + (float(c.spec["beach"]) - 0.5) * 0.7)
	for b: Dictionary in c.spec.get("bays", []):
		cove = maxf(cove, 1.0
			- smoothstep(0.55, 1.0, p.distance_to(Layouts._v2(b, "at", Vector2.ZERO)) / (float(b["size"]) * 0.5)))
	out += ragged.get_noise_2d(p.x / 70.0 + 40.0, p.y / 70.0) * 52.0 + cove * 18.0
	var brink := level + lerpf(float(c.spec["cliff"]) * (1.0 + ragged.get_noise_2d(p.x / 120.0, p.y / 120.0 + 90.0)), 1.5, cove)
	var ashore := lerpf(brink, h, smoothstep(0.0, ease, -out))
	# (a cliff goes down into deep water, and the sea comes to it whole; a beach shoals, and it spills)
	var bed := level - lerpf(lerpf(minf(float(c.spec["cut"]) * 0.3, 11.0), 2.0, cove), maxf(float(c.spec["cut"]), 3.0),
		smoothstep(0.0, 240.0, out))
	var face := lerpf(float(c.spec["face"]), 46.0, cove)
	return lerpf(ashore, bed, smoothstep(0.0, face, out))


## The [Field] shape [param name] takes at a hill's size 1, its noise seeded by [param seed], as broken as [param rough].
static func _shape(name: String, seed: int, rough: float, steps: int, share := 0.45, summit := Vector2.INF) -> Field:
	var octaves := 2 + roundi(rough * 4.0)
	match name:
		"massifs":
			return Massifs.of(seed, rough, share, summit)
		"ridges":
			var peaks := Field.make("ridged", seed, 1.0, octaves).curve("smoothstep")
			var where := Field.make("fbm", seed + 1, 0.4).curve("sigmoid", 4.0)
			return Field.combine(peaks, "mask", where, 0.6)
		"mesas":
			return Field.make("fbm", seed, 0.8, octaves).curve("sigmoid", 14.0)
		"blocks":
			return CutBlocks.of(seed, rough)
		"terraces":
			return _Stepped.new(Field.make("fbm", seed, 0.8, octaves).warp(Field.make("fbm", seed + 2, 0.5), 0.5), steps)
		"plain":
			return Field.make("fbm", seed, 0.6, octaves).scale(0.35)
		_:
			return Field.make("fbm", seed, 1.0, octaves).warp(Field.make("fbm", seed + 3, 0.5), 0.4 + 0.4 * rough)


## A field in steps: each a level shelf, rising to the next over a short way.
class _Stepped:
	extends Field
	var _of: Field
	var _n := 5

	func _init(of: Field, n: int) -> void:
		_of = of
		_n = maxi(n, 2)

	func at(p: Vector2) -> float:
		var v := _of.at(p) * float(_n)
		var shelf := floorf(v)
		return clampf((shelf + smoothstep(0.75, 1.0, v - shelf)) / float(_n), 0.0, 1.0)


## Where its grid's line [param i] lies (cm from the middle): evenly, or closer toward the middle ([member wind]).
func _line(i: int) -> float:
	var reach := rect.size.x * 0.5
	if wind <= 0.0:
		return rect.position.x + float(i) * _cell
	var half := float(grid - 1) * 0.5
	var u := (float(i) - half) / half
	return signf(u) * reach * (exp(wind * absf(u)) - 1.0) / (exp(wind) - 1.0)


## Between which of its grid's lines [param at] (cm from the middle) lies: the line before it and the share of the way to the
## next.
func _between(at: float) -> float:
	var reach := rect.size.x * 0.5
	if wind <= 0.0:
		return clampf((at + reach) / _cell, 0.0, float(grid - 1))
	var half := float(grid - 1) * 0.5
	var u := signf(at) * log(1.0 + minf(absf(at) / reach, 1.0) * (exp(wind) - 1.0)) / wind
	var i := clampi(floori(half + u * half + 1e-4), 0, grid - 2)
	return float(i) + clampf((at - _lines[i]) / (_lines[i + 1] - _lines[i]), 0.0, 1.0)


## How far apart its grid's lines are round [param at] (cm).
func _step_at(at: float) -> float:
	if wind <= 0.0:
		return _cell
	var i := mini(int(_between(at)), grid - 2)
	return _lines[i + 1] - _lines[i]


## [method _between] of its lines along.
func _between_z(at: float) -> float:
	if not strip:
		return _between(at)
	var f := open.z + signf(at) * log(1.0 + absf(at) / open.x) / open.y
	var j := clampi(floori(f + 1e-4), 0, rows - 2)
	return float(j) + clampf((at - _lines_z[j]) / maxf(_lines_z[j + 1] - _lines_z[j], 1e-6), 0.0, 1.0)


## A strip's lines along: [constant STRIP_CELL] apart at its middle and opening out from there by no more than keeps them to
## [constant STRIP_MOST] points.
func _open() -> void:
	var most := float(STRIP_MOST) / float(grid)
	var sides := Vector2(maxf(-rect.position.y, 0.0), maxf(rect.end.y, 0.0))
	var lines := func(by: float) -> Vector2:
		var far := STRIP_CELL / by
		return Vector2(log(1.0 + sides.x / far), log(1.0 + sides.y / far)) / by
	var a := 1e-4
	var b := 0.1
	if (lines.call(a) as Vector2).x + (lines.call(a) as Vector2).y > most:
		for _k in 30:
			var m := sqrt(a * b)
			var n: Vector2 = lines.call(m)
			if n.x + n.y > most:
				a = m
			else:
				b = m
		a = b
	var got: Vector2 = lines.call(a)
	open = Vector3(STRIP_CELL / a, a, float(ceili(got.x)))
	rows = ceili(got.x) + ceili(got.y) + 1


## How far from a strip's middle its ranges' own mesh begins (cm): a line of its grid at their foot or just within it, 0 with
## none.
func ranges_from() -> float:
	if ranges == null:
		return 0.0
	var foot := rect.size.x * 0.5 - float((spec["rims"] as Dictionary)["wide"])
	var out := 0.0
	for x in _lines:
		if x > 0.0 and x <= foot:
			out = x
	return out


## Where its grid's lines along lie (cm).
func lines_along() -> PackedFloat32Array:
	return _lines_z


## Point [param k] of its grid brought to [param level] (cm), [param left] of it left as it was (0 to 1): a road cut into it or
## banked up, before anything stands on it. Its ranges go with it, their own mesh too.
func graded(k: int, level: float, left: float) -> void:
	heights[k] = lerpf(level, heights[k], left)
	if not _whole.is_empty():
		_whole[k] = lerpf(level, _whole[k], left)
	if ranges != null:
		_plain[k] = lerpf(level, _plain[k], left)
		_own[k] *= left


## Its height at a place without its ranges (cm), and how much of the ground there is no course's (0 to 1).
func plain_at(x: float, z: float) -> float:
	return _read(_plain, x, z)


func own_at(x: float, z: float) -> float:
	return _read(_own, x, z)


## ...both at each of places [param xs] along one line across at [param z]: its height, then how much is its own.
func beds_at(xs: PackedFloat32Array, z: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var fz := _between_z(z)
	var j := clampi(int(fz), 0, rows - 2)
	var v := fz - float(j)
	for x in xs:
		var fx := _between(x)
		var i := clampi(int(fx), 0, grid - 2)
		var u := fx - float(i)
		var k := j * grid + i
		out.append(Vector2(lerpf(lerpf(_plain[k], _plain[k + 1], u), lerpf(_plain[k + grid], _plain[k + grid + 1], u), v),
			lerpf(lerpf(_own[k], _own[k + 1], u), lerpf(_own[k + grid], _own[k + grid + 1], u), v)))
	return out


func _read(of: PackedFloat32Array, x: float, z: float) -> float:
	var fx := _between(x)
	var fz := _between_z(z)
	var i := clampi(int(fx), 0, grid - 2)
	var j := clampi(int(fz), 0, rows - 2)
	var u := fx - float(i)
	var k := j * grid + i
	return lerpf(lerpf(of[k], of[k + 1], u), lerpf(of[k + grid], of[k + grid + 1], u), fz - float(j))


## The land's height at [param x], [param z] (cm, the middle 0): its edge's past its reach.
func height_at(x: float, z: float) -> float:
	if heights.is_empty():
		return 0.0
	if _aboard:
		return _turf(x, z)
	if not torn.is_empty():
		var within := _level_in(x, z)
		if not is_nan(within):
			return within
	var fx := _between(x)
	var fz := _between_z(z)
	var i := mini(int(fx), grid - 2)
	var j := mini(int(fz), rows - 2)
	var u := fx - float(i)
	var v := fz - float(j)
	var lies := heights if _whole.is_empty() else _whole
	# (on the very triangle [method mesh] draws there: what is laid on the land lies on what is seen of it)
	var across := lies[j * grid + i + 1]
	var along := lies[(j + 1) * grid + i]
	if u + v <= 1.0:
		var near := lies[j * grid + i]
		return near + (across - near) * u + (along - near) * v
	var far := lies[(j + 1) * grid + i + 1]
	return far + (along - far) * (1.0 - u) + (across - far) * (1.0 - v)


# How high the turf of the piece nearest a place is there (cm).
func _turf(x: float, z: float) -> float:
	var best: TornLand = null
	for t in torn:
		if best == null or t.on_piece(x, z) > best.on_piece(x, z):
			best = t
	return best.top_at(x, z) if best != null else 0.0


## How high its ranges reach over each [param piece] cm from [param from] to [param to] along it (cm); none where it has none.
func sides(from: float, to: float, piece: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if ranges == null:
		return out
	var s := from
	while s < to:
		var tallest := 0.0
		for z in 4:
			for x: float in [0.97, 0.9, 0.82]:
				for side: float in [-1.0, 1.0]:
					tallest = maxf(tallest, ranges.at(ranges.half * x * side, s + piece * float(z) * 0.25))
		out.append(tallest)
		s += piece
	return out


## How deep under its water the land is at [param x], [param z] (cm; below 0 dry, [constant DRY] with no water).
func wet_at(x: float, z: float) -> float:
	if not spec.has("water") or _aboard or not torn.is_empty() and torn_at(x, z) != null:
		return DRY
	return float((spec["water"] as Dictionary)["level"]) - height_at(x, z)


## How long a thing with its middle at [param at], lying along [param way], is that reaches dry ground at both its ends (cm): 0
## where it is dry there, [constant NO_SHORE] where the water has no shore that near.
func span_at(at: Vector2, way: Vector2) -> float:
	if wet_at(at.x, at.y) <= 0.0:
		return 0.0
	var out := 0.0
	for side: float in [-1.0, 1.0]:
		var far := SPAN_STEP
		while wet_at(at.x + way.x * side * far, at.y + way.y * side * far) > 0.0:
			far += SPAN_STEP
			if far * 2.0 > SPAN_MOST:
				return NO_SHORE
		out = maxf(out, far * 2.0)
	return out


## The lowest the land is under a footprint [param w] by [param d] (cm) at [param at], turned [param yaw] degrees: where a thing
## stands that never floats off a slope (its uphill side sinks in).
func under(at: Vector2, w: float, d: float, yaw: float) -> float:
	var b := Vector2(w * 0.5, 0.0).rotated(deg_to_rad(-yaw))
	var c := Vector2(0.0, d * 0.5).rotated(deg_to_rad(-yaw))
	var out := height_at(at.x, at.y)
	for s: Vector2 in [b + c, b - c, -b + c, -b - c]:
		out = minf(out, height_at(at.x + s.x, at.y + s.y))
	return out


## The lowest and the highest the land is under a footprint [param w] by [param d] (cm) at [param at], turned [param yaw] degrees:
## at its middle, its corners and the middle of each side.
func lies(at: Vector2, w: float, d: float, yaw: float) -> Vector2:
	var b := Vector2(w * 0.5, 0.0).rotated(deg_to_rad(-yaw))
	var c := Vector2(0.0, d * 0.5).rotated(deg_to_rad(-yaw))
	var h := height_at(at.x, at.y)
	var out := Vector2(h, h)
	for s: Vector2 in [b + c, b - c, -b + c, -b - c, b, -b, c, -c]:
		h = height_at(at.x + s.x, at.y + s.y)
		out = Vector2(minf(out.x, h), maxf(out.y, h))
	return out


## The land at the front of a footprint [param w] by [param d] (cm) at [param at], turned [param yaw] degrees - the side it faces
## by - where it is highest along it: where a thing stands whose door is neither buried nor hung in the air.
func before(at: Vector2, w: float, d: float, yaw: float) -> float:
	var b := Vector2(w * 0.5, 0.0).rotated(deg_to_rad(-yaw))
	var front := at + Vector2(0.0, d * 0.5 + 0.2).rotated(deg_to_rad(-yaw))
	return maxf(height_at(front.x, front.y),
		maxf(height_at(front.x + b.x, front.y + b.y), height_at(front.x - b.x, front.y - b.y)))


## How far apart the hearts are that what grows on it is gathered round (cm; [Gathered]).
func gather() -> float:
	return float((spec.get("paint", {}) as Dictionary).get("gather", Gathered.SIZE))


## How steep the land is at [param x], [param z]: its rise over its run (0 level, 1 at 45 degrees).
func slope_at(x: float, z: float) -> float:
	var e := maxf(_step_at(x), _step_at(z)) if torn.is_empty() or not _aboard and torn_at(x, z) == null else TORN_STEP
	var gx := (height_at(x + e, z) - height_at(x - e, z)) / (2.0 * e)
	var gz := (height_at(x, z + e) - height_at(x, z - e)) / (2.0 * e)
	return Vector2(gx, gz).length()


## The land's heights as an image (meters, one float a pixel, [constant GRID] to a side, evenly spaced), for fog to lie on: what
## [method rect_m] covers.
##
## Where water lies it is the water's height: fog lies on a river, never down in its bed. A crater is dry however deep it goes
## ([method wet_at]), and is its own floor's.
func image() -> Image:
	var data := PackedFloat32Array()
	var water := float((spec["water"] as Dictionary)["level"]) if spec.has("water") else -INF
	if wind <= 0.0:
		data.resize(heights.size())
		for i in heights.size():
			var wet := heights[i] < water and (torn.is_empty() or torn_at(_lines[i % grid], _lines_z[i / grid]) == null)
			data[i] = (water if wet else heights[i]) * 0.01
	else:
		data.resize(GRID * GRID)
		for j in GRID:
			for i in GRID:
				var x := near * (2.0 * float(i) / float(GRID - 1) - 1.0)
				var z := near * (2.0 * float(j) / float(GRID - 1) - 1.0)
				var h := height_at(x, z)
				data[j * GRID + i] = (water if h < water and torn_at(x, z) == null else h) * 0.01
	return Image.create_from_data(GRID, GRID, false, Image.FORMAT_RF, data.to_byte_array())


## Where [method image] lies (meters, x then z).
func rect_m() -> Rect2:
	if near > 0.0:
		return Rect2(-near * 0.01, -near * 0.01, near * 0.02, near * 0.02)
	return Rect2(rect.position * 0.01, rect.size * 0.01)


## What is drawn of where it was torn: each crater's ground, then its piece's turf and what hangs under it (null with none).
func torn_meshes() -> Array[Mesh]:
	var out: Array[Mesh] = []
	for t in torn:
		out.append(t.hole())
		out.append(t.piece_top() if t.has_piece() else null)
		out.append(t.piece_under() if t.has_piece() else null)
	return out


# Point [param p] (cm) of the land's own mesh, out at the rim of the crater it is in.
func _to_rim(p: Vector3) -> Vector3:
	var t := torn_at(p.x, p.z)
	if t == null:
		return p
	var d := Vector2(p.x, p.z) - t.middle
	var at := t.middle + d.normalized() * (t.rim(d.angle()) + 0.01)
	return Vector3(at.x, height_at(at.x, at.y), at.y)


## The land as a mesh (meters), its points [param every] grid points apart, its color darker in its hollows and paler on its
## heights: one surface, lit as the scene is. Where the ground is one of [param crags] it is left open: theirs to stand ([method
## Crags.meshes]).
func mesh(every := 1, crags: Crags = null) -> ArrayMesh:
	var step := maxi(every, 1) if not strip and crags == null else 1
	var n := (grid - 1) / step + 1
	var m := (rows - 1) / step + 1
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var foot := ranges_from()
	verts.resize(n * m)
	normals.resize(n * m)
	colors.resize(n * m)
	var base := Color.html(String(spec["color"]))
	var span := maxf(high - low, 1.0)
	var lies := whole()
	var open := PackedByteArray()
	if not torn.is_empty():
		open.resize(n * m)
	for j in m:
		for i in n:
			var gi := mini(i * step, grid - 1)
			var gj := mini(j * step, rows - 1)
			var x := _lines[gi]
			var z := _lines_z[gj]
			var h := lies[gj * grid + gi]
			var k := j * n + i
			verts[k] = Vector3(x, h, z) * 0.01
			if not open.is_empty():
				open[k] = 1 if torn_at(x, z) != null else 0
			# (from its neighbors, which stand no farther apart on one side than on the other by much)
			var il := maxi(gi - step, 0)
			var ir := mini(gi + step, grid - 1)
			var jl := maxi(gj - step, 0)
			var jr := mini(gj + step, rows - 1)
			normals[k] = Vector3((lies[gj * grid + il] - lies[gj * grid + ir]) / (_lines[ir] - _lines[il]), 1.0,
				(lies[jl * grid + gi] - lies[jr * grid + gi]) / (_lines_z[jr] - _lines_z[jl])).normalized()
			var up := (h - low) / span
			colors[k] = base.darkened(0.25 * (1.0 - up)).lightened(0.12 * up)
	idx.resize((n - 1) * (m - 1) * 6)
	var at := 0
	for j in m - 1:
		for i in n - 1:
			# (what its ranges stand on is theirs: [method Ranges.meshes])
			if foot > 0.0 and minf(absf(_lines[i]), absf(_lines[i + 1])) > foot - 0.01:
				continue
			if crags != null and crags.has(i, j, grid):
				continue
			var k := j * n + i
			var corners: Array[int] = [k, k + 1, k + n, k + 1, k + n + 1, k + n]
			for half: int in [0, 3]:
				# (nothing over a crater: what reaches into one is drawn out to its rim)
				if not open.is_empty() and open[corners[half]] + open[corners[half + 1]] + open[corners[half + 2]] == 3:
					continue
				for c in 3:
					idx[at] = corners[half + c]
					at += 1
	idx.resize(at)
	for k in open.size():
		if open[k] != 0:
			verts[k] = _to_rim(verts[k] * 100.0) * 0.01
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, 0])
	return out

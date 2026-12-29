extends RefCounted
class_name WorldTiers

## WorldTiers - how much of a wide world is drawn, by how small it is seen: rows of numbers (a file of data/tiers/) that every
## part of it is drawn by, so a world that draws too slowly is made quicker by a number here and never by another way of drawing.
##
##   draws   what a copy is drawn as while it is seen at least `until` of the frame's height ([TieredProps]), the nearest first:
##           `close` the prop with its curves cut finer than it was made ([Rounded]); `whole` as it was made, every surface
##           worked; `half` as few of its faces as keep its outline, its surfaces still worked; `plain` its own faces joined in
##           one mesh, each in its material's color; `shape` a few colored faces about its outline. Past the last row's `until` it
##           is not drawn at all. A prop goes from one to the next of those that are any different for it. `shadows` whether it
##           casts them then (and its row says so).
##   thin    how many of a row laid over tiles are kept that many tiles out, the rest covered by widening them ([method
##           Tiles.kept])
##   chunks  how many tiles to a side are drawn together that many tiles out ([method Tiles.chunk]): a square behind the camera
##           costs nothing, and far off a few large squares cost less than many small ones
##   band    how much of the way to a hand-over its copies are spread over, each at a distance of its own, so none shows as a line
##   eased how much sooner each drawing is handed over, a row a level, while the machine cannot draw it all live ([member eased]);
##           what is seen larger than `kept` of the frame is as it was at every level, so what a shot is of is never given up
##   budget  how many triangles at a moment are drawn easily, which a world is told by ([WorldBill]) and none is refused for
##   roam    how far from the middle a camera goes (m): what is never seen near is never made to be
##
## Measured by how tall a thing is in the frame and never by how far off it is, so a mountain of a castle stays whole where a
## cottage has become a shape; and by the camera alone, with nothing remembered, so a render and a scrub draw one frame alike. The
## live show does too, but for its lighter levels: those are for a machine that cannot keep up, and a render has none.
##
## Test: tests/world/tiered_props_unit.gd.

const DRAWS := ["close", "whole", "half", "plain", "shape"]
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "default": "", "blurb": "What it suits."},
	"lens": {"type": "degrees", "min": 8.0, "max": 90.0, "default": 38.0,
		"blurb": "The lens how tall a thing is seen is reckoned for (degrees, the frame's short side)."},
	"draws": {"type": "list", "required": true, "blurb": "What a copy is drawn as, the nearest first.",
		"of": {"type": "record", "fields": {
			"draw": {"type": "choice", "options": DRAWS, "required": true, "blurb": "What it is drawn as."},
			"until": {"type": "fraction", "required": true,
				"blurb": "The least of the frame's height it is seen at and still drawn so."},
			"shadows": {"type": "toggle", "default": true, "blurb": "Whether it casts shadows then."},
			"casts": {"type": "choice", "options": [""] + DRAWS, "default": "",
				"blurb": "What its shadow is cast by, if not by itself: a simpler drawing of it, whose shadow looks the same."}}}},
	"thin": {"type": "list", "default": [], "blurb": "How much of what is laid over tiles is kept, the nearest first.",
		"of": {"type": "record", "fields": {
			"from": {"type": "number", "min": 0.0, "required": true, "blurb": "How many tiles out."},
			"keep": {"type": "fraction", "required": true, "blurb": "How much is kept there."}}}},
	"chunks": {"type": "list", "default": [], "blurb": "How many tiles are drawn together, the nearest first.",
		"of": {"type": "record", "fields": {
			"from": {"type": "whole", "min": 0, "required": true, "blurb": "How many tiles out."},
			"across": {"type": "whole", "min": 1, "max": 16, "required": true, "blurb": "How many tiles to a side."}}}},
	"band": {"type": "fraction", "max": 0.9, "default": 0.4,
		"blurb": "How much of the way to a hand-over its copies are spread over, each handed over at a distance of its own: 0 all at once, along a line."},
	"crowd": {"type": "whole", "min": 0, "default": 0,
		"blurb": "How many copies of one prop a square holds before it is cut in four, and each of those again (0: never): a crowded square is handed over a part at a time, not whole because one copy in it is near."},
	"eased": {"type": "list", "default": [],
		"blurb": "How far each drawing reaches at each lighter level, a share of how far it does.",
		"of": {"type": "record", "fields": {
			"close": {"type": "fraction", "default": 1.0, "blurb": "Its curves cut finer."},
			"whole": {"type": "fraction", "default": 1.0, "blurb": "The thing as it was made."},
			"half": {"type": "fraction", "default": 1.0, "blurb": "Fewer faces, the same outline."},
			"plain": {"type": "fraction", "default": 1.0, "blurb": "Its faces joined."},
			"shape": {"type": "fraction", "default": 1.0, "blurb": "Its far shape, before it is gone."}}}},
	"rich": {"type": "fraction", "default": 0.0,
		"blurb": "How much color wanders over a thing, darker at its foot and in its hollows, and how much finer grain it shows the nearer it is seen: 0 none."},
	"kept": {"type": "fraction", "default": 0.2,
		"blurb": "How much of the frame's height a thing is seen at and drawn as it was made at every level."},
	"budget": {"type": "whole", "min": 0, "default": 0,
		"blurb": "How many triangles of a world, its shadows' too, are drawn easily at one moment ([WorldBill]): 0 not said."},
	"roam": {"type": "meters", "max": 80.0, "default": 5.0,
		"blurb": "How far from the middle a camera goes (m), besides where a place's passes fly."}}}
## How far apart the places an eye passes are told (m), and how far aside of its path's corners it may go.
const EYES_APART := 1.0
const EYES_STRAY := 1.0
## How high over a place a camera stands that is near nothing of it (m).
const LOOKS_DOWN := 2.0
## How much nearer than over level ground a spiral may come to what stands on it: a share.
const NEARER := 0.8

## The level all that is drawn in tiers is drawn at, live: 0 as the tiers say, then a row of their `eased` each ([EyeTrail]
## follows it). Whoever plays the show sets it; a render only where it is told to (`--graphics detail=3`).
static var eased := 0
## How many levels what stands now has, and the engine's count of frames when it was last shown.
static var levels := 0
## The bill of what plays now ([method WorldBill.Moment.told]), {} for none: whoever plays it sets it, and a process beside it is
## sent it. Kept here, by the levels it is eased at, for the window keeps it and names none of a world.
static var bill := {}
static var shown_at := -SHOWN_FOR
## Frames it still counts as shown after: a stage may sit some of them out ([StageGovernor]).
const SHOWN_FOR := 30
## The triangles past which all of one thing's copies are a crowd that gives way first ([method eases]).
const CROWD_WEIGHS := 2e6


## The tiers of file [param key] of data/tiers/.
static func of(key: String) -> Dictionary:
	return Data.read("tiers", key, SCHEMA)


## ...for a place whose `world` is [param world]: they are told where its own passes take the eye (`eyes`: x and z, m; `round`:
## the middle of each spiral and how near it comes to what is a meter from that, for it is always as high over the ground as its
## steepness says), and that it goes nowhere else where they are all it is seen by.
static func for_place(key: String, world: Dictionary) -> Dictionary:
	var out := of(key)
	var passes: Variant = world.get("passes")
	var ways: Variant = (passes as Dictionary).get("ways") if passes is Dictionary else null
	if not ways is Array or (ways as Array).is_empty():
		return out
	out = out.duplicate(true)
	if (passes as Dictionary).get("only") == true:
		out["roam"] = -INF
	var eyes := PackedVector2Array()
	var round := PackedVector3Array()
	for w: Dictionary in ways:
		var path: Array = w.get("path", [])
		if w.get("spiral") is Dictionary:
			var mid: Array = DataPath.at(w, ["spiral", "at"], [0, 0, 0])
			var steep := 90.0
			for u: Variant in DataPath.at(w, ["spiral", "up"], [35.0]):
				steep = minf(steep, float(u))
			if mid.size() == 3:
				round.append(Vector3(float(mid[0]) * 0.01, float(mid[2]) * 0.01, sin(deg_to_rad(steep)) * NEARER))
			continue
		if path.is_empty():
			out["roam"] = INF          # (it flies along something of the place's: anywhere)
		# (a creature's own way: the eye is where its camera stands, or beside it)
		var beside := 0.0
		if w.get("led") is Dictionary:
			var led: Dictionary = w["led"]
			var stands: Variant = led.get("stands")
			if stands is Array and not (stands as Array).is_empty():
				path = stands
				if (stands as Array).all(func(p: Variant) -> bool: return float(p[1]) * 0.01 > LOOKS_DOWN):
					continue
			else:
				for p: Variant in led.get("camera", []):
					beside = maxf(beside, Vector2(float(p[0]), float(p[2])).length() * 0.01)
		for i in path.size():
			var to := Vector2(float(path[i][0]), float(path[i][2])) * 0.01
			var from := Vector2(float(path[maxi(i - 1, 0)][0]), float(path[maxi(i - 1, 0)][2])) * 0.01
			var n := maxi(ceili(from.distance_to(to) / EYES_APART), 1)
			for k in n:
				var on := from.lerp(to, float(k + 1) / float(n))
				eyes.append(on)
				if beside > EYES_STRAY:
					for a in 6:
						eyes.append(on + Vector2.from_angle(a * TAU / 6.0) * beside)
	out["eyes"] = eyes
	out["round"] = round
	return out


## How near the eye ever comes to [param at] (x and z, m) over a place drawn by [param tiers].
static func nearest(tiers: Dictionary, at: Vector2) -> float:
	var out := at.length() - float(tiers["roam"])
	for e: Vector2 in tiers.get("eyes", PackedVector2Array()):
		out = minf(out, at.distance_to(e) - EYES_STRAY)
	for r: Vector3 in tiers.get("round", PackedVector3Array()):
		out = minf(out, at.distance_to(Vector2(r.x, r.y)) * r.z)
	return maxf(out, 0.0)


## How far off (m) a thing [param size] m across its longest side is seen at [param share] of the frame's height through a lens of
## [param lens] degrees; INF at none.
static func distance(size: float, share: float, lens: float) -> float:
	return size / (share * 2.0 * tan(deg_to_rad(lens * 0.5))) if share > 0.0 else INF


## Whether anything drawn in tiers is being shown.
static func shown() -> bool:
	return Engine.get_process_frames() - shown_at < SHOWN_FOR


## How far each drawing of tiers [param tiers] reaches at each lighter level, as a share of how far it does: a list of a number
## for each of its `draws`. A thing that is [param triangles] in all its copies gives way the sooner the more it is past [constant
## CROWD_WEIGHS], up to twice over: a world's faces are mostly one or two heavy things strewn by the thousand, and no shot is of
## those.
static func eases(tiers: Dictionary, triangles := 0) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	var twice := clampf(sqrt(triangles / CROWD_WEIGHS), 1.0, 2.0)
	for row: Dictionary in tiers.get("eased", []):
		var by := PackedFloat32Array()
		for d: Dictionary in tiers["draws"]:
			by.append(minf(maxf(pow(float(row[String(d["draw"])]), twice),
				float(d["until"]) / maxf(float(tiers["kept"]) * twice, 1e-6)), 1.0))
		out.append(by)
	return out

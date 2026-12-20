extends RefCounted
class_name WorldTiers

## WorldTiers - how much of a wide world is drawn, by how small it is seen: rows of numbers (a file of data/tiers/) that every
## part of it is drawn by, so a world that draws too slowly is made quicker by a number here and never by another way of drawing.
##
##   draws   what a copy is drawn as while it is seen at least `until` of the frame's height ([TieredProps]), the nearest first:
##           `whole` the prop as it was made, every surface worked; `plain` its own faces joined in one mesh, each in its
##           material's color; `shape` a few colored faces about its outline. Past the last row's `until` it is not drawn at all.
##           `shadows` whether it casts them then (and its row says so).
##   thin    how many of a row laid over tiles are kept that many tiles out, the rest covered by widening them ([method
##           Tiles.kept])
##   chunks  how many tiles to a side are drawn together that many tiles out ([method Tiles.chunk]): a square behind the camera
##           costs nothing, and far off a few large squares cost less than many small ones
##   band    how much of the way to a hand-over its copies are spread over, each at a distance of its own, so none shows as a line
##   roam    how far from the middle a camera goes (m): what is never seen near is never made to be
##
## Measured by how tall a thing is in the frame and never by how far off it is, so a mountain of a castle stays whole where a
## cottage has become a shape; and by the camera alone, with nothing remembered, so a render, a scrub and the live show draw one
## frame alike.
##
## Test: tests/world/tiered_props_unit.gd.

const DRAWS := ["whole", "plain", "shape"]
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
	"roam": {"type": "meters", "max": 80.0, "default": 5.0,
		"blurb": "How far from the middle a camera goes (m), besides where a place's passes fly."}}}
## How far apart the places an eye passes are told (m), and how far aside of its path's corners it may go.
const EYES_APART := 1.0
const EYES_STRAY := 1.0


## The tiers of file [param key] of data/tiers/.
static func of(key: String) -> Dictionary:
	return Data.read("tiers", key, SCHEMA)


## ...for a place whose `world` is [param world]: they are told where its own passes take the eye (`eyes`: x and z, m).
static func for_place(key: String, world: Dictionary) -> Dictionary:
	var out := of(key)
	var passes: Variant = world.get("passes")
	var ways: Variant = (passes as Dictionary).get("ways") if passes is Dictionary else null
	if not ways is Array or (ways as Array).is_empty():
		return out
	out = out.duplicate(true)
	var eyes := PackedVector2Array()
	for w: Dictionary in ways:
		var path: Array = w.get("path", [])
		if path.is_empty():
			out["roam"] = INF          # (it flies along something of the place's: anywhere)
		for i in path.size():
			var to := Vector2(float(path[i][0]), float(path[i][2])) * 0.01
			var from := Vector2(float(path[maxi(i - 1, 0)][0]), float(path[maxi(i - 1, 0)][2])) * 0.01
			var n := maxi(ceili(from.distance_to(to) / EYES_APART), 1)
			for k in n:
				eyes.append(from.lerp(to, float(k + 1) / float(n)))
	out["eyes"] = eyes
	return out


## How near the eye ever comes to [param at] (x and z, m) over a place drawn by [param tiers].
static func nearest(tiers: Dictionary, at: Vector2) -> float:
	var out := at.length() - float(tiers["roam"])
	for e: Vector2 in tiers.get("eyes", PackedVector2Array()):
		out = minf(out, at.distance_to(e) - EYES_STRAY)
	return maxf(out, 0.0)


## How far off (m) a thing [param size] m across its longest side is seen at [param share] of the frame's height through a lens of
## [param lens] degrees; INF at none.
static func distance(size: float, share: float, lens: float) -> float:
	return size / (share * 2.0 * tan(deg_to_rad(lens * 0.5))) if share > 0.0 else INF

extends RefCounted
class_name Carved

## Carved - a faceted solid ([Mesh3D]) worked from a plain one, as a row says ([constant ROWS]): its base is cut finer, swollen
## by coherent noise, shaved by planes, stretched and mottled, in that order, each step only where the row tells it. A boulder, a
## cut gem, a cube crusted over in patches and a bare cage are rows.
##
## A row's value is a number, or a draw of one ([method Draws.drawn]: `{"roll": [lo, hi]}`), drawn from the dice handed where the
## work reaches it, so one seed is one solid; a row with nothing drawn and no noise draws nothing. A row may carry its `name`.
##
##   var mesh := Carved.mesh({"base": "cube", "cuts": 2, "facets": {"roll": [3, 6], "whole": true}}, dice)
##
## Test: tests/geometry/carved_unit.gd

const BASES := ["cube", "octahedron", "tetrahedron", "icosahedron"]

## What a row may say, in the order it is worked.
const ROWS := {
	"base": {"label": "Base", "type": "data", "default": "icosahedron",
		"blurb": "The plain solid it begins as: cube, octahedron, tetrahedron or icosahedron, or a list of them one is drawn from."},
	"cuts": {"label": "Cuts", "type": "count", "max": 4, "default": 0,
		"blurb": "How many times each face is cut into four."},
	"round": {"label": "Round", "type": "toggle", "default": false,
		"blurb": "Whether the corners the cuts make are pushed out onto the sphere, or lie in the face they cut."},
	"swell": {"label": "Swell", "type": "list", "default": [],
		"blurb": "Smooth lumps and hollows: [how far, a share of its radius; how many sizes of them; how much each finer size has of the last; how many to a span]."},
	"patches": {"label": "Patches", "type": "data", "default": null,
		"blurb": "How fine the patches it swells in are, the rest left as it was cut. Unset, it swells all over."},
	"facets": {"label": "Facets", "type": "data", "default": 0,
		"blurb": "How many planes shave it, each leaving a flat."},
	"facet_depth": {"label": "Facet depth", "type": "fraction", "default": 0.6,
		"blurb": "The nearest a plane comes to its middle, a share of its radius: less is blockier."},
	"stretch": {"label": "Stretch", "type": "list", "default": [],
		"blurb": "How far it is stretched or pressed along its three axes."},
	"mottle": {"label": "Mottle", "type": "data", "default": 0.0,
		"blurb": "How much lighter and darker its faces are than each other, in patches."},
	"mottle_grain": {"label": "Mottle grain", "type": "data", "default": 3.0,
		"blurb": "How fine those patches are."},
}


## The solid [param row] describes, what it leaves to chance drawn from [param dice].
static func mesh(row: Dictionary, dice: RandomNumberGenerator) -> Mesh3D:
	for k: String in row:
		if k != "name" and not ROWS.has(k):
			push_error("ghost: Carved - no setting '%s' (%s)" % [k, ", ".join(ROWS.keys())])
	var m := _based(row.get("base", "icosahedron"), dice)
	for _i in int(row.get("cuts", 0)):
		m._subdivide(bool(row.get("round", false)))
	var swell: Array = row.get("swell", [])
	if swell.size() == 4:
		var far := _drawn(swell[0], dice)
		var sizes := int(_drawn(swell[1], dice))
		var gain := _drawn(swell[2], dice)
		var grain := _drawn(swell[3], dice)
		if row.get("patches") != null:
			m.warp_masked(far, sizes, gain, grain, _drawn(row["patches"], dice), dice)
		else:
			m.warp(far, sizes, gain, grain, dice)
	var facets := int(_drawn(row.get("facets", 0), dice))
	if facets > 0:
		m.facet(facets, _drawn(row.get("facet_depth", 0.6), dice), dice)
	var stretch: Array = row.get("stretch", [])
	if stretch.size() == 3:
		var x := _drawn(stretch[0], dice)
		var y := _drawn(stretch[1], dice)
		m.stretch(Vector3(x, y, _drawn(stretch[2], dice)))
	if row.has("mottle"):
		var deep := _drawn(row["mottle"], dice)
		m.texturize(deep, _drawn(row.get("mottle_grain", 3.0), dice), dice)
	return m


static func _based(said: Variant, dice: RandomNumberGenerator) -> Mesh3D:
	var name := String(said[dice.randi() % (said as Array).size()]) if said is Array else String(said)
	match name:
		"cube":
			return Mesh3D.cube()
		"octahedron":
			return Mesh3D.octahedron()
		"tetrahedron":
			return Mesh3D.tetrahedron()
		"icosahedron":
			return Mesh3D.icosphere(0)
	push_error("ghost: Carved - no base named '%s' (%s)" % [name, ", ".join(BASES)])
	return Mesh3D.icosphere(0)


static func _drawn(v: Variant, dice: RandomNumberGenerator) -> float:
	return float(Draws.drawn(v, dice))

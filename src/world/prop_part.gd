extends RefCounted
class_name PropPart

## PropPart - a part of a prop made safe ([method Props._sanitize_part]), or a group of them ([member parts] not empty: placed,
## turned, sized and repeated as one). Every shape's fields are here; a shape reads its own ([constant Props.SHAPES]), and a field
## another shape writes stays at its default. A field that is a number for one shape and a pair for another (`size`, `length`)
## is a [Variant]; a field written only where the agent wrote it is null until then (`flame`, `caps`, the lettering's numbers).
## [method of] makes one from a made-safe dictionary and fails a key it has no field for; [method to_dict] writes one back out.

# --- every part --------------------------------------------------------------------------------------------------------------
var shape := ""
var at := Vector3.ZERO
var turn := Vector3.ZERO
var material := ""
var materials: Array = []          # the copies' materials in turn, where more than one is written
var ornament: Dictionary = {}
var copies: Dictionary = {}
var warp: Dictionary = {}
var move: Dictionary = {}
var work: Dictionary = {}          # how it works at the table ([method Motions.sanitize_work]), {} for none
var light: Dictionary = {}
var cloth: Dictionary = {}         # how it hangs, for what the wind moves ([method HungCloth.sanitize]), {} for none
var fur: Dictionary = {}
var skin := false
var edge := false
var gives := false                 # of a material that gives, cut finely so it can bend where pressed ([method Props.build])
# --- a group ------------------------------------------------------------------------------------------------------------------
var parts: Array[PropPart] = []
var scale := 1.0
# --- a flame ------------------------------------------------------------------------------------------------------------------
var wick := false
var wicks := 0
var wick_spots: Array = []
var flame: Variant = null          # how tall each burns (cm), where written
# --- the shapes' own ----------------------------------------------------------------------------------------------------------
var profile: Array = []
var rounds := PackedFloat32Array()
var smooth := false
var sides := 0
var lobes := 0
var lobe_depth := 0.15
var twist := 0.0
var drips := 0.0
var size: Variant = null           # Vector3 (a box, a ball, a mask), Vector2 (an outline's), a number (a scroll's)
var round := 0.0
var taper := 0.0
var lumpy := 0.0
var facets := false
var radius := 0.0
var radius2 := 0.0
var length: Variant = null         # a number, or a cluster's least and most
var tip := 0.0
var count := 0
var spread := 0.0
var thickness := 0.0
var thick := 0.0
var base := ""
var rind := 0.0
var outline := ""
var points: Array = []
var height := 0.0
var bevel := 0.0
var wall := 0.0
var arc := 360.0
var width := 0.0
var path: Array = []
var radii := PackedFloat32Array()
var sections: Array = []
var turns := 0.0
var kind := ""
var curl := 0.0
var tightness := 0.0
var depth := 0.0
var section := ""
var bud := 0.0
var bend := 0.0
var flip := false
var fold := 0.0
var lay := ""
var loose := 0.0                   # how unkempt a strand lies
var ground: Dictionary = {}        # what a draped strand falls over ([method LayoutPlacer.grounded]), {} for none
var sag := 0.0
var bulbs: Dictionary = {}
var cut := ""                      # a cloth's free end ([constant HungCloth.CUTS])
var leaf := 0.0
var leaves := ""
var strokes: Array = []
var mirror := false
var fine := 0.0                    # a sculpt's cell asked (cm), 0 chosen from its thinnest stroke
# a sculpt held as a skin off its strokes: {ease, thickness, rim, cuts} ([method Props._shell_of])
var shell := {}
var horns := ""
var relief := 0.0
var hairs := 0
var grain := 0.0
var fill: Variant = null           # grains' share of their vessel, or the lettering's share of its face where written
var amount := 0
var petals := 0
# a crown: its form, how many sprays and how long each is, how broken its outline
var form := ""
var sprays := 0
var spray := 0.0
var ragged := 0.0
var layers := 0
var cup := 0.0
# a solid's printing: a text a face, and where on it ([CutSolid])
var printed: Array = []
var marks := ""
var printing := ""                 # the material it is in
# --- a face's -------------------------------------------------------------------------------------------------------------------
var lit := 0.0
var glass: Dictionary = {}
var wrap: Variant = null           # laid round a curved surface: as it stands (null), always or never
var text := ""
var hand := ""
var family := ""
var caps: Variant = null
var page: Variant = null
var tall: Variant = null
var ink := ""
var rim := ""
var foil := ""
var weight: Variant = null
var spacing: Variant = null
var lines: Variant = null
var rim_width: Variant = null
var raised: Variant = null


## A part from made-safe [param d], each key a field, a group's parts made the same way: a key with no field is an error
## naming it.
static func of(d: Dictionary) -> PropPart:
	var out := PropPart.new()
	for k: Variant in d:
		var key := String(k)
		if key == "parts":
			out.parts = PropPart.list(d[k])
		elif key == "_gives":
			out.gives = bool(d[k])
		elif key in out:
			out.set(key, d[k])
		else:
			push_error("PropPart: a part has no field `%s`" % key)
	return out


## A copy of its own, its group's parts the same ones.
func copy() -> PropPart:
	var out := PropPart.new()
	for p: Dictionary in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.set(String(p["name"]), get(String(p["name"])))
	return out


## Every part of [param raw] (made-safe dictionaries, or parts already) as parts.
static func list(raw: Variant) -> Array[PropPart]:
	var out: Array[PropPart] = []
	for q: Variant in (raw if raw is Array else []):
		if q is PropPart:
			out.append(q)
		elif q is Dictionary:
			out.append(PropPart.of(q))
	return out


## Whether it is a group: parts placed, turned, sized and repeated as one.
func is_group() -> bool:
	return not parts.is_empty()


## The part written out (for a test, an agent's words or a hash): every field that differs from a new part's.
func to_dict() -> Dictionary:
	var plain := PropPart.new()
	var out := {}
	for p: Dictionary in get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var key := String(p["name"])
		if key == "parts":
			if not parts.is_empty():
				out["parts"] = parts.map(func(q: PropPart) -> Dictionary: return q.to_dict())
		elif get(key) != plain.get(key):
			out[key] = get(key)
	return out

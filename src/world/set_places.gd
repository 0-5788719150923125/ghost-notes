extends RefCounted
class_name SetPlaces

## SetPlaces - what any part may ask of where a set's things stand (next/formats_as_data.md): a place as a note writes it
## ([constant PLACE_FIELDS], [method place_of]), the places a Format block gives ([method places_of]) by the names its things are
## placed as ([method place_names]), a set's things with their copies ([method each_thing]) and what a node draws as a box
## ([method box_of]). Pure, so a part reads it without naming another part ([SetPart] stands the set by it).
##
## Test: tests/world/set_unit.gd.

## Where a thing is moved from where its set stands it, as a note places it (a thing's entry on the Props card, a refine that
## places it): centimeters, degrees and a size, each its range and default - and what the agent placing it is told of each.
const PLACE_FIELDS := {
	"x": {"label": "Across", "blurb": "Centimeters toward the viewer's right (left, less than 0).", "type": "float",
		"min": -150.0, "max": 150.0, "step": 0.5, "default": 0.0},
	"y": {"label": "Up", "blurb": "Centimeters up (down, less than 0).", "type": "float", "min": -150.0, "max": 150.0,
		"step": 0.5, "default": 0.0},
	"z": {"label": "Toward you", "blurb": "Centimeters toward the viewer (away, toward the camera, less than 0).",
		"type": "float", "min": -150.0, "max": 150.0, "step": 0.5, "default": 0.0},
	"turn": {"label": "Turn", "blurb": "Degrees turned about its upright, to its own left (to its right, less than 0).",
		"type": "float", "min": -180.0, "max": 180.0, "step": 1.0, "default": 0.0},
	"tilt": {"label": "Tip", "blurb": "Degrees tipped back (forward, less than 0).", "type": "float", "min": -90.0, "max": 90.0,
		"step": 1.0, "default": 0.0},
	"roll": {"label": "Lean", "blurb": "Degrees leaned toward its own left (its right, less than 0).", "type": "float",
		"min": -90.0, "max": 90.0, "step": 1.0, "default": 0.0},
	"scale": {"label": "Size", "blurb": "How much bigger it is made here (1 its own size).", "type": "float", "min": 0.25,
		"max": 4.0, "step": 0.01, "default": 1.0},
}


## A place as written made safe ([constant PLACE_FIELDS]): each field in its range, those at their default left out.
static func place_of(d: Variant) -> Dictionary:
	var out := {}
	if not (d is Dictionary):
		return out
	for k: Variant in PLACE_FIELDS:
		var v: Variant = (d as Dictionary).get(k)
		if not (v is float or v is int):
			continue
		var row: Dictionary = PLACE_FIELDS[k]
		var x := clampf(float(v), float(row["min"]), float(row["max"]))
		if not is_equal_approx(x, float(row["default"])):
			out[k] = x
	return out


## The places a Format block [param block] gives the things named [param names] ([method place_of] each), those placing nothing
## left out.
static func places_of(block: Dictionary, names: Array) -> Dictionary:
	var out := {}
	var src: Dictionary = block.get("places", {}) if block.get("places") is Dictionary else {}
	for name: Variant in src:
		if names.has(String(name)):
			var p := place_of(src[name])
			if not p.is_empty():
				out[String(name)] = p
	return out


## The names a note places the things of [param spec] by (each thing's `placed_as`, else its role), in order.
static func place_names(spec: Dictionary) -> Array:
	var out: Array = []
	for t: Variant in spec.get("things", []):
		var th: Dictionary = t
		var n := String(th.get("placed_as", th.get("role", th.get("key", ""))))
		if not out.has(n):
			out.append(n)
	return out


## What [param n] draws, as a box in its own space (its meshes' and multimeshes' boxes, each carried up to it).
static func box_of(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "VisualInstance3D", true, false):
		if not (mi is MeshInstance3D or mi is MultiMeshInstance3D):
			continue
		var xf := Transform3D.IDENTITY
		var at: Node = mi
		while at != null and at is Node3D:
			xf = (at as Node3D).transform * xf
			if at == n:
				break
			at = at.get_parent()
		var b := xf * (mi as VisualInstance3D).get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out


## The set's things and their copies, each as written (a copy over its thing).
static func each_thing(things: Array) -> Array:
	var out: Array = []
	for t: Variant in things:
		if not (t is Dictionary):
			continue
		out.append(t)
		for c: Variant in (t as Dictionary).get("copies", []):
			var own: Dictionary = (t as Dictionary).duplicate()
			own.erase("copies")
			own.merge(c if c is Dictionary else {"key": String(c)}, true)
			out.append(own)
	return out

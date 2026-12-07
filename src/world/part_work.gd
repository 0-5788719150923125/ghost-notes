extends RefCounted
class_name PartWork

## PartWork - how a part of a thing works at the table ([Motions] `sanitize_work`), as the work takes it from the built thing
## ([method Props._worker]): its name, its joint (a hinge, a slide, or free to be picked up), the points it names, what it is in
## before anything acts on it (`start`), what it runs all the time, what it gives off, whether it lies loose or cuts - and, in
## its parent's space (meters), its box, its middle, the middle of its foot and, for a sheet, the sheet's top. Made once by
## [method of] as [method Work.take] takes the thing; read, never written, after.

var name := ""
var joint := ""                   # "hinge", "slide", "free" - or "" for none
var pivot := Vector3.ZERO         # the joint's (its parent's space), the part's middle where none was written
var axis := Vector3.UP
var has_range := false
var range := Vector2.ZERO         # a hinge's degrees, a slide's centimeters
var points: Dictionary = {}       # name -> Vector3, meters in its parent's space
var start: Dictionary = {}        # state -> value ([constant Motions.STATES])
var runs: Array[ActTrack] = []
var emits: Dictionary = {}        # {kind, at, rate, color, hot, kept_hot} ([constant Motions.EMITS]), {} for none
var loose := false
var edge := false
var box := AABB()
var middle := Vector3.ZERO
var base := Vector3.ZERO
var sheet: Dictionary = {}        # a sheet's top ([method Props.sheet_top]), {} for none


## A part's work [param w] ([method Props._worker]'s `work`) as a record. A key with no field is an error naming it.
static func of(w: Dictionary) -> PartWork:
	var out := PartWork.new()
	for k: Variant in w:
		if not String(k) in KEYS:
			push_error("PartWork: \"%s\" is no field of a part's work" % String(k))
	out.name = String(w.get("name", ""))
	if w.get("joint") is Dictionary:
		var j: Dictionary = w["joint"]
		out.joint = String(j.get("kind", ""))
		out.pivot = j.get("pivot", w.get("middle", Vector3.ZERO))
		out.axis = j.get("axis", Vector3.UP)
		out.has_range = j.get("range") is Vector2
		out.range = j["range"] if out.has_range else Vector2.ZERO
	out.points = w.get("points", {})
	out.start = w.get("start", {})
	for r: Variant in w.get("runs", []):
		out.runs.append(ActTrack.of(r as Dictionary))
	out.emits = w.get("emits", {})
	out.loose = w.get("loose") == true
	out.edge = w.get("edge") == true
	out.box = w.get("box", AABB())
	out.middle = w.get("middle", Vector3.ZERO)
	out.base = w.get("base", Vector3.ZERO)
	out.sheet = w.get("sheet", {})
	return out


## The keys a part's work is written with.
const KEYS := ["name", "joint", "points", "start", "runs", "emits", "loose", "edge", "box", "middle", "base", "sheet"]

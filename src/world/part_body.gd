extends RefCounted
class_name PartBody

## PartBody - a free part as a rigid body of its own ([RigidParts]): its work, its solids and each one's pose as built, its mass,
## inverse inertia, middle and surface's points as built and how far apart they lie, its friction - and, as it moves, its middle,
## turn and velocities, whether a hand holds it (`held`: its pose in the hand, or null) and from where, whether it sleeps and on
## what (`host`, `hrel`, `hup`), what it touched last, what it is welded into, the faces it met. Made by [method RigidParts.add];
## written on the bake's thread, kept whole by [method RigidParts.snapshot].

var bi := -1
var wi := -1
var solids := PackedInt32Array()
var rests: Array = []             # each solid's pose as built (Transform3D)
var m := 0.0
var ii := Basis.IDENTITY          # its inertia's inverse, as built
var c0 := Vector3.ZERO
var pts := PackedVector3Array()
var rad := 0.0
var mu := Vector2.ZERO
var gap := 0.001
var clear := 0.0
var clear_from := Transform3D.IDENTITY
var stir := 0.0
var was_moved := true
var faces: Dictionary = {}
var hits: Array = []
var c := Vector3.ZERO
var q := Quaternion.IDENTITY
var v := Vector3.ZERO
var w := Vector3.ZERO
var held: Variant = null          # its pose in the hand (Transform3D), null when nothing holds it
var held_from: Variant = null
var asleep := true
var still := 0.0
var anchor := Transform3D.IDENTITY
var host := -1
var hrel := Transform3D.IDENTITY
var hup := Vector3.UP
var touch := -1
var moved := false
var weld := -1
var weld_rel := Transform3D.IDENTITY
var weld_in := 1.0
var guide := 0.0
var dormant := true
var by := -1
var seat := PackedInt32Array()       # what of its own thing holds it up as built ([method WorkPhysics._seat])
var seat_skip := PackedInt32Array()  # what it never meets: its own thing's parts it stands through as built
var through := PackedInt32Array()


## A copy of its own to step ([method RigidParts.trial]): what a frame writes into (the faces it met, its hits) copied too.
func copy() -> PartBody:
	var out := PartBody.new()
	for p: Dictionary in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.set(String(p["name"]), get(String(p["name"])))
	out.rests = rests.duplicate(true)
	out.faces = faces.duplicate(true)
	out.hits = hits.duplicate(true)
	return out

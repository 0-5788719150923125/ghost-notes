extends RefCounted
class_name LoosePart

## LoosePart - a free part that lies loose ([WorkPhysics]): picked up and set down by a hand, and let fall, roll and come to
## rest as a body of its own ([RigidParts]) when nothing holds it. Its part and thing, its name, the spheres it is met by and
## their radius, its box, its matter's look, where it stood as built (`built`) and now (`n0`), whether it bends (`soft`, its
## `surface`) - and, as the bake wakes it and lays it to rest, its body (-1 asleep), how long it has been calm, where it came to
## rest and on what (`rest`, `rest_host`, `rest_hxf`, `rest_hrel`, `rest_up`, `rest_off`: null until it has), and its mass.

var wi := -1
var thing := -1
var name := ""
var body := -1
var n0 := Transform3D.IDENTITY
var built := Transform3D.IDENTITY
var spheres := PackedVector3Array()
var rad := 0.0
var box := AABB()
var mi := -1                     # its matter row ([method WorkPhysics._matter_of])
var mm: MultiMeshInstance3D = null
var full := false
var contact := 0.0
var wakes := true
var soft := false
var surface: Dictionary = {}
var bo_at := 0
var calm := 0.0
var rest: Variant = null          # Transform3D once at rest
var rest_host := -1
var rest_hxf: Variant = null
var rest_hrel: Variant = null
var rest_up: Variant = null
var rest_off: Variant = null
var mass := 0.0

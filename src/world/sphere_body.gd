extends RefCounted
class_name SphereBody

## SphereBody - a loose thing as the sim holds it ([Particles]): the spheres it is made of and where each lay as made, its
## middle as made and now, its turn, whether it is whole, the hand that holds it (`held`: where, or null) and where it rests in
## what holds it - and, where it bends, its links and their lengths and how far each sphere is bent off its rest; where it
## shows a surface, that surface and the turn it was last swept at. Made by [method Particles.add_body], kept whole by a bake's
## snapshot.

var ids := PackedInt32Array()
var rest := PackedVector3Array()
var c0 := Vector3.ZERO
var c := Vector3.ZERO
var q := Quaternion.IDENTITY
var intact := true
var cut := false
var held: Variant = null           # where a hand holds it (Transform3D), null when nothing does
var held_from: Variant = null
var hrel := Transform3D.IDENTITY
var made_by := -1
var piece_of := -1                 # the body it broke from, -1 for none (its own)
var through := PackedInt32Array()
var share := 0.0
var has_share := false
var has_links := false
var links := PackedInt32Array()
var lens := PackedFloat32Array()
var across := PackedInt32Array()
var across_lens := PackedFloat32Array()
var off := PackedVector3Array()
var has_surface := false
var surface: Dictionary = {}
var has_sweep := false
var sweep_q := Quaternion.IDENTITY
var span := -1.0                   # how far its furthest sphere reaches from its middle, -1 until found
var has_anchor := false
var anchor_c := Vector3.ZERO
var anchor_q := Quaternion.IDENTITY


## A copy of its own (a bake begun again from a snapshot): its arrays and surface copied too.
func copy() -> SphereBody:
	var out := SphereBody.new()
	for p: Dictionary in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.set(String(p["name"]), get(String(p["name"])))
	out.surface = surface.duplicate(true)
	return out


## Written out, every field by name (a bake's snapshot, and the number a table's physics is: no object in it, whose hash would be
## its own).
func to_dict() -> Dictionary:
	var out := {}
	for p: Dictionary in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out[String(p["name"])] = get(String(p["name"]))
	out["surface"] = surface.duplicate(true)
	return out


## A body from [param d] as [method to_dict] wrote it: a key with no field is an error naming it.
static func of(d: Dictionary) -> SphereBody:
	var out := SphereBody.new()
	for k: Variant in d:
		if String(k) in out:
			out.set(String(k), d[k])
		else:
			push_error("SphereBody: \"%s\" is no field of a body" % String(k))
	out.surface = out.surface.duplicate(true)
	return out

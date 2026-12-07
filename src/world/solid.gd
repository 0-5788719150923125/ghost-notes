extends RefCounted
class_name Solid

## Solid - a part of a thing that liquids, grains and bodies meet ([WorkPhysics], handed to [Particles] and [RigidParts] as the
## world's `solids`): the part as made safe, what poses it (`owner` "t" a thing, "w" a work; `oi` which) and where in it
## (`local`), its box and its shape's field - and, as the bake moves it, where it is this frame, a frame ago and two (`xf`,
## `xf0`, `xf00`), its inverse and box in the world, whether it moves, how hard it was jolted, and whether it is there at all
## (`on`). Made once as a thing is taken; written by the bake's thread, never a frame's.

var part: PropPart = null
var owner := "t"
var oi := -1
var local := Transform3D.IDENTITY
var box := AABB()
var thing := -1
var wi := -1
var loose := -1                 # the loose entry it is part of, -1 for none
var meshes: Array = []
var holder: Node3D = null
var xform := Transform3D.IDENTITY
var liquid_part := false
var edge := false
var field: ShapeField = null
var mu := RigidParts.TABLE_MU    # its friction: static, sliding
var rest := Transform3D.IDENTITY
var thin := false
var shown_ch := ""
var xf := Transform3D.IDENTITY
var xf0 := Transform3D.IDENTITY
var xf00 := Transform3D.IDENTITY
var inv := Transform3D.IDENTITY
var wbox := AABB()
var moving := false
var jolt := 0.0
var dt := 1.0 / 60.0
var on := true
var wpts: Variant = null        # its surface points in the world as last posed (PackedVector3Array), null until asked
var wpts_xf := Transform3D()
var matter_pts: Variant = null
var mass: Variant = null        # {m, c, i} once asked
var body := -1                  # the rigid body it is part of, -1 for none
var bodies: Array = []          # the rigid bodies that carry it: of a part it hangs in, or of its thing
var swings: Array = []          # the swinging hinges that carry it
var has_stirs := false          # whether `stirs` is said; a solid that never says stirs as it moves
var stirs := false
var presses := false


## A copy of this solid: its own fields, the part, meshes, field and points shared.
func copy() -> Solid:
	var out := Solid.new()
	for p: Dictionary in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.set(String(p["name"]), get(String(p["name"])))
	return out


## A solid from [param d], each key a field (a test's fixture): a key with no field is an error naming it.
static func of(d: Dictionary) -> Solid:
	var out := Solid.new()
	for k: Variant in d:
		if not String(k) in out:
			push_error("Solid: \"%s\" is no field of a solid" % String(k))
			continue
		out.set(String(k), d[k])
	return out

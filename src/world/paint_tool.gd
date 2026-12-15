extends RefCounted
class_name PaintTool

## PaintTool - a tool the painter works with, as [method WorkPaint.tool_of] finds it on its node: what kind it is (`brush`,
## `sponge` or `tool`), how wide and how long its hairs, its tip and grip in its node's space, the ways it is held (`contacts`,
## each a held way's tip, grip, give and bend), its points (a brush's handle and ferrule first, `stiff` of them), what of it
## touches the face (`touch`, a brush's hairs with how far up each is) and its hairs' and sponges' materials. Where no channel
## holds a tool there is none: null.

var ch := ""                                 # its channel
var node: Node3D = null
var kind := "tool"
var mm := 6.0                                # how wide it paints (millimeters)
var len := 0.0                               # a brush's hairs' length (meters)
var bends := 1.0                             # how far its hairs bend ([method Bristles.bends_of])
var flat := false                            # pressed with its face: a pad
var box := AABB()                            # its bounds in its node's space
var tip := Vector3.ZERO
var grip := Vector3.ZERO
var center := Vector3.ZERO
var x0 := Transform3D.IDENTITY               # where its node stands as built
var contact := ""                            # its own way of being held
var contacts := {}                           # way -> {tip, grip, give, bend}
var points := PackedVector3Array()
var stiff := 0                               # how many of its points are its handle and ferrule
var has_stiff_dense := false
var stiff_dense := PackedVector3Array()      # its handle and ferrule, dense ([constant WorkPaint.KEEP_EVERY]), from its tip up
var stiff_balls := PackedVector4Array()      # ...the ball (middle, radius) round each [constant WorkPaint.BALL_OF] of them
var has_touch := false
var touch := PackedVector3Array()            # what of it touches the face
var touch_n := PackedVector3Array()          # ...and each point's normal, for a pad
var has_hairs := false                       # whether its touch is a brush's hairs, with each one's place up its hair
var touch_s := PackedFloat32Array()
var touch_core := PackedByteArray()
var hair_root := Vector3.ZERO
var hair_axis := Vector3.ZERO
var has_across := false
var across := Vector3.ZERO                   # a flat brush's broad way
var tufts: Array = []                        # {mat, mesh, tuft} of each tuft of hairs
var sponges: Array = []                      # {mat, mesh} of each sponge


## A copy of its own, every field (its arrays and ways copied too): a tool to change without changing the one it is of.
func copy() -> PaintTool:
	var out := PaintTool.new()
	out.ch = ch
	out.node = node
	out.kind = kind
	out.mm = mm
	out.len = len
	out.bends = bends
	out.flat = flat
	out.box = box
	out.tip = tip
	out.grip = grip
	out.center = center
	out.x0 = x0
	out.contact = contact
	out.contacts = contacts.duplicate(true)
	out.points = points.duplicate()
	out.stiff = stiff
	out.has_stiff_dense = has_stiff_dense
	out.stiff_dense = stiff_dense.duplicate()
	out.stiff_balls = stiff_balls.duplicate()
	out.has_touch = has_touch
	out.touch = touch.duplicate()
	out.touch_n = touch_n.duplicate()
	out.has_hairs = has_hairs
	out.touch_s = touch_s.duplicate()
	out.touch_core = touch_core.duplicate()
	out.hair_root = hair_root
	out.hair_axis = hair_axis
	out.has_across = has_across
	out.across = across
	out.tufts = tufts.duplicate()
	out.sponges = sponges.duplicate()
	return out

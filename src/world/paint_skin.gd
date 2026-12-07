extends RefCounted
class_name PaintSkin

## PaintSkin - a surface the painter works ([WorkPaint]): the part it is of (built by [method Props.build]: its holder, meshes,
## place and box, its shape and a mask's outline), the thing it is on and its frame (millimeters), the design laid on it and
## what each element made of it, its canvases and the stones set in it, where it stands in the set (found once), its surface for
## a tool to meet, what stands over it held clear, and the field it is pressed into.

var part := ""
var holder: Node3D = null
var meshes: Array = []
var xform := Transform3D.IDENTITY
var box := AABB()
var shape := ""
var outline := ""
var ti := -1
var name := ""
var frame := Vector2.ZERO
var design: Dictionary = {}
var items: Dictionary = {}
var canvas: Array = []
var stone_nodes: Array = []
var stones: Array = []
var clear: Dictionary = {}
var held: Dictionary = {}
var surface: Variant = null        # its surface for a tool to meet ([method WorkPaint._surface_of]), null until found
var rest_world: Variant = null     # where its holder stands in the set (Transform3D), null until found
var press_field: Dictionary = {}


## A skin of thing [param ti] (named [param thing]) from what [method Props.build] made, [param b] one of its `skins`.
static func of(b: Dictionary, ti: int, thing: String) -> PaintSkin:
	var out := PaintSkin.new()
	out.part = String(b.get("part", ""))
	out.holder = b.get("holder")
	out.meshes = b.get("meshes", [])
	out.xform = b.get("xform", Transform3D.IDENTITY)
	out.box = b.get("box", AABB())
	out.shape = String(b.get("shape", ""))
	out.outline = String(b.get("outline", ""))
	out.ti = ti
	out.name = thing
	out.frame = Vector2(out.box.size.x, out.box.size.y) * 1000.0
	return out

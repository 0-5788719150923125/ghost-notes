extends RefCounted
class_name WorkedPart

## WorkedPart - a part of a thing that works ([method Work.take]): the thing it is part of (an index into [member Work.things]),
## its name and node, how it works ([PartWork]), its joint's kind, its materials and color - and, once first asked, its own
## surface as built for a ray to meet ([method Work._part_mesh_of]).

var thing := -1
var name := ""
var node: Node3D = null
var w: PartWork = null
var kind := ""                    # its joint's: "hinge", "slide", "free" or ""
var mats: Array = []              # its ShaderMaterials
var color := Color(0.5, 0.5, 0.5)
var has_mesh := false
var mesh: TriangleMesh = null
var mesh_box := AABB()

extends RefCounted
class_name WorkThing

## WorkThing - a thing the work moves ([method Work.take]): its name, its node and where it stood, the parts it works
## (indices into [member Work.works]), whether it is lit, its box as built, its meshes and the shade it casts on the cloth - and,
## worked out once when first asked, its surface for a ray to meet ([method Work._mesh_of]), its body and where it stands in
## the set.

var name := ""
var node: Node3D = null
var rest := Transform3D.IDENTITY
var works := PackedInt32Array()
var lit := false
var box := AABB()
var meshes: Array = []
var shades: Array = []            # [{node, at, xf}]: its contact shade and the slab that casts its foot's
var shade_laid := false           # its shades as last laid ([method Work._tick_shades]: laid again only when they move)
var shade_shown := false
var shade_flat := Transform3D.IDENTITY
var mesh: TriangleMesh = null     # its surface, once asked (null: not yet, or none - [member meshless])
var meshless := false
var mesh_box := AABB()
var face_work := PackedInt32Array()   # each face's part, or -1 for the thing's own
var has_body := false
var body := AABB()
var has_rest_world := false
var rest_world := Transform3D.IDENTITY

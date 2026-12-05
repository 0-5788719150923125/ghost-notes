extends RefCounted
class_name PuppetCel

## PuppetCel - one drawing of a puppet as nodes (next/cartoon.md): its rig's skeleton (a [Skeleton2D], a [Bone2D] per bone at
## its rest), its layers' meshes weighted to it (a [Polygon2D] each, as [member PuppetRig.meshes] packed them) and a lid over
## each eye ([PuppetLid]), built when it is first shown ([method build]). What moves it is its owner's: a puppet on springs
## ([PuppetBody]) or on keys ([KeyPuppet]).

var key := ""
var view := "front"
var rig: PuppetRig = null
var root: Node2D = null
var skel: Skeleton2D = null
var bones := {}                  # name -> Bone2D
var rest := {}                   # name -> rest offset from its parent (rig px)
var order: Array = []
var lids: Array = []
## Whether its talking is drawings of its own (the sheet has its mouths), so its jaw stays shut.
var talks := false
## Whether it walks on its own skeleton: a profile with two leg bones or more.
var walks := false


## Its nodes made, under [member root], hidden by none: placed by its owner.
func build() -> void:
	bones = {}
	lids = []
	root = Node2D.new()
	root.name = "Rig_" + key
	root.position = -rig.anchor()
	skel = Skeleton2D.new()
	skel.name = "Skeleton"
	root.add_child(skel)
	var paths := {}
	for n: Variant in order:
		var bone := Bone2D.new()
		bone.name = String(n)
		bone.set_autocalculate_length_and_angle(false)
		bone.set_length(8.0)
		var xf := Transform2D(0.0, rest[n])
		bone.rest = xf
		bone.transform = xf
		var parent := String(rig.bone(String(n)).get("parent", ""))
		if parent.is_empty():
			skel.add_child(bone)
			paths[n] = NodePath(String(n))
		else:
			(bones[parent] as Bone2D).add_child(bone)
			paths[n] = NodePath(String(paths[parent]) + "/" + String(n))
		bones[n] = bone
	# each layer's mesh and weights as the rig's reading packed them ([member PuppetRig.meshes])
	for layer: Variant in rig.data.get("layers", []):
		var ln := String((layer as Dictionary)["name"])
		var mesh: Dictionary = rig.meshes[ln]
		var poly := Polygon2D.new()
		poly.name = ln
		poly.polygon = mesh["points"]
		poly.uv = mesh["points"]
		poly.polygons = mesh["polygons"]
		poly.texture = rig.texture(ln)
		root.add_child(poly)
		poly.skeleton = poly.get_path_to(skel)
		for bw: Variant in mesh["bones"]:
			poly.add_bone(paths[order[int(bw[0])]], bw[1])
	for e: Variant in rig.data.get("eyes", []):
		var ed: Dictionary = e
		var bone: Bone2D = bones.get(String(ed.get("bone", "")))
		if bone == null:
			continue
		var lid := PuppetLid.new()
		lid.radius = v2(ed["radius"])
		lid.color = Color(String(ed.get("lid", "#808080")))
		bone.add_child(lid)
		lids.append(lid)


## Drawing [param drawing] of a puppet, read from its rig [param r]: its view, and each bone's rest offset from its parent's
## head, parents first.
static func of(drawing: String, r: PuppetRig) -> PuppetCel:
	var cel := PuppetCel.new()
	cel.key = drawing
	cel.rig = r
	cel.view = PuppetSheet.view_of(drawing)
	for b: Variant in r.data.get("bones", []):
		var d: Dictionary = b
		var n := String(d["name"])
		var parent := String(d.get("parent", ""))
		cel.rest[n] = v2(d["head"]) - (v2(r.bone(parent)["head"]) if not parent.is_empty() else Vector2.ZERO)
		cel.order.append(n)
	cel.walks = cel.view == "side" and r.bones_of("leg").size() >= 2
	return cel


## [param a] (`[x, y]`) as a Vector2; zero where it is not one.
static func v2(a: Variant) -> Vector2:
	return Vector2(float(a[0]), float(a[1])) if a is Array and (a as Array).size() >= 2 else Vector2.ZERO

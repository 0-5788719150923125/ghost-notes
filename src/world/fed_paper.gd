extends RefCounted
class_name FedPaper

## FedPaper - one long folded sheet fed out of a thing's slot: up out of it, back over whatever is behind, past the top's end and
## fold over fold onto its own heap on the floor, by a recipe's row of way `fold` ([CordLay], [Fanfold]). What it does as it feeds
## is worked out once ([method build]); [method feed] makes its strip again for how much has come out, and [method wear] hands its
## printed side a picture.
##
## Everywhere it goes is told the top it hangs past ([member StoodOn.parts], of the thing it comes from) and [member fills], so
## nothing is stood, laid or grown through it.
##
## Test: tests/world/fed_paper_unit.gd.

var row: Dictionary
var strip: MeshInstance3D
var heap: Node3D                  # the pile already on the floor
var heap_top: MeshInstance3D
var from := 0.0                   # how much is out as the set begins (m): where along a fold it starts
var fills: Array[AABB] = []       # the air it hangs through, and its heap
var picture: Material             # what its printed side wears; its back is plain

var _baked := {}
var _at := -1.0
var _per_meter := 1.0
var _plain: Material


## The paper of [param by] fed out of thing [param key] standing on [param on] (its make [param rig]), its heap under [param
## root], drawn from [param seed]; its picture [param panels] panels long.
func _init(by: Dictionary, on: StoodOn, key: String, rig: PropRig, root: Node3D, seed: int, panels: float) -> void:
	row = by
	_plain = Wires.plain(Color.html(String(by.get("color", "#e0ded1"))), 0.9)
	var size := CordLay.sheet(row)
	_per_meter = 1.0 / (panels * size.y)
	var named: Variant = rig.point(String((row["from"] as Dictionary)["point"]))
	var slot: Vector3 = named if named is Vector3 else Vector3(0, 0.125, -0.06)
	var xf := on.place_of(rig.node)
	var out := xf * slot
	var end := CordLay.end_of(row, float(on.top["w"]) * 0.5, out.x)
	_baked = CordLay.folded(row, rig.node, slot, out.y, end, float(on.top["y"]))
	var r := RandomNumberGenerator.new()
	r.seed = seed
	from = snappedf(r.randf() * 2.0 * size.y, 0.001)
	strip = MeshInstance3D.new()
	strip.name = "Paper"
	strip.mesh = ArrayMesh.new()
	strip.mesh.set_meta(Layout.THIN, true)
	strip.position = slot
	rig.node.add_child(strip)
	feed(0.0)
	var made := CordLay.heap(row, r, _plain)
	heap = made["node"]
	heap_top = made["top"]
	heap.position = CordLay.heap_at(row, xf, slot, end)
	root.add_child(heap)
	# over the top it is a part of its thing (high over it, so a cord goes under); what hangs past the end and drapes over it is
	# another
	for pts: PackedVector3Array in CordLay.swept(row, _baked, xf, slot, end):
		if pts.size() >= 3:
			on.reach(key, pts)
			fills.append(Layout.part_of(pts)["box"])
	fills.append(on.bounds(heap))


## Its printed side dressed in [param m].
func wear(m: Material) -> void:
	picture = m
	if strip.mesh.get_surface_count() > 0:
		strip.mesh.surface_set_material(0, m)


## The paper with [param fed] meters more of it out than the set began with ([method Fanfold.profile]): its strip made again where
## that has changed, each crease further along it and the panel coming down on the heap further over. Returns all of it that is
## out: a picture of it has its perforations a panel apart from there.
func feed(fed: float) -> float:
	var at := snappedf(from + fed, 0.0002)
	if _baked.is_empty() or is_equal_approx(at, _at):
		return at
	_at = at
	var mesh := strip.mesh as ArrayMesh
	var front: Array = Fanfold.arrays(Fanfold.profile(_baked, at), CordLay.sheet(row).x, _per_meter)
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, front)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Fanfold.turned(front))
	mesh.surface_set_material(0, picture if picture != null else _plain)
	mesh.surface_set_material(1, _plain)
	return at

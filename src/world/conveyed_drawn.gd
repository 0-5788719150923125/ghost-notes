extends RefCounted
class_name ConveyedDrawn

## ConveyedDrawn - an assembly line ([Conveyed]) drawn: its carriers, its belt, each step's loads and each step's arm's parts (its
## base, two links stretched to their length, its hand, the feeder) and the ground it comes to stand on, coming in a pixel at a
## time (the props' `faded_in`), each one of the set's things, built once and drawn by instancing ([InstancedProps]), every copy
## put where the show's clock has it each frame ([method posed]). Hung under what stands ([DistributedPart]) and held still in the
## world however what stands moves, so it goes when what stands does.
##
## Use: [method built] on a worker, [member holder] added with what stands; [method posed] on the app's thread each frame.
##
## Test: tests/world/world_moves_unit.gd (where each thing is); drawn, looked at with tests/world/city_look_probe.gd.

## Where a copy not yet let go waits: nowhere to be seen, and no size.
const AWAY := Transform3D(Vector3(1e-6, 0, 0), Vector3(0, 1e-6, 0), Vector3(0, 0, 1e-6), Vector3(0.0, -1.0e6, 0.0))

var plan: Conveyed.Plan = null
## Everything it draws, held still in the world: hung under what stands, posed against it ([method posed]).
var holder: Node3D = null
# Each thing drawn: `{nodes: Array[MultiMeshInstance3D], inners: Array[Transform3D], box: AABB, size: Vector3, which:
# PackedInt32Array, kind, step, mats: Array (the ground's, faded in)}` - kind "carrier", "load", "belt", "ground" or one of the
# arm's ([constant ARM_PARTS]), step the line's step whose load or arm it is.
var _drawn: Array[Dictionary] = []
## The arm's parts drawn: each a key of [method Conveyed.arm_at] but the feeder.
const ARM_PARTS := ["base", "upper", "fore", "hand", "feeder"]


## [param p]'s line built of the things of the set: each its make among [param makes] for the plan's [param adds], in role
## [param role]; with [param seed] for what a make draws. A thing not made is left out, the rest drawn.
static func built(p: Conveyed.Plan, makes: Dictionary, adds: Array, role: String, seed: int) -> ConveyedDrawn:
	var out := ConveyedDrawn.new()
	out.plan = p
	out.holder = Node3D.new()
	out.holder.name = "Conveyed"
	var reach := float(p.before + p.loads + p.after + 3) * p.pitch + p.height
	var aabb := AABB(p.at - Vector3.ONE * reach, Vector3.ONE * reach * 2.0)
	var kinds: Array = [["carrier", 0], ["belt", 0]]
	if not p.ground.is_empty():
		kinds.append(["ground", 0])
	for st in p.steps.size():
		kinds.append(["load", st])
		if not (p.steps[st]["arm"] as Dictionary).is_empty():
			for k: String in ARM_PARTS:
				kinds.append([k, st])
	for ks: Array in kinds:
		var kind := String(ks[0])
		var st := int(ks[1])
		var thing: Dictionary = p.steps[st]["arm"][kind] if kind in ARM_PARTS else p.steps[st]["load"] if kind == "load" \
			else p.ground if kind == "ground" else p.get(kind)
		var b := PropMakes.built_for(String(thing["thing"]), makes, adds, role, seed, "conveyed")
		if b.is_empty():
			continue
		var which := Conveyed.carriers(p) if kind == "carrier" else Conveyed.loads(p, st) if kind == "load" \
			else PackedInt32Array([0])
		var copies := InstancedProps.Copies.new()
		for j in which:
			copies.add(AWAY)
		var node := InstancedProps.drawn(b, copies, true)
		var d := {"kind": kind, "step": st, "which": which, "box": b["size"], "size": thing["size"], "nodes": [], "inners": [],
			"mats": []}
		var meshes := InstancedProps.meshes_of(b)
		var wide := (thing["size"] as Vector3).length() + (b["size"] as AABB).size.length()
		for i in node.get_child_count():
			var mmi := node.get_child(i) as MultiMeshInstance3D
			mmi.multimesh.custom_aabb = aabb if kind != "ground" else AABB(p.at - Vector3.ONE * wide, Vector3.ONE * wide * 2.0)
			if kind == "ground" and mmi.material_override is ShaderMaterial:
				(d["mats"] as Array).append(mmi.material_override)
			(d["nodes"] as Array).append(mmi)
			(d["inners"] as Array).append(meshes[i]["xform"] if i < meshes.size() else Transform3D.IDENTITY)
		(b["node"] as Node).free()
		node.name = kind.capitalize() + (" %d" % st if st > 0 else "")
		out.holder.add_child(node)
		out._drawn.append(d)
	return out


## Every copy where the show's clock has it at [param t] of a show [param length] seconds long, held still in the world while what
## it hangs under stands at [param stands].
func posed(t: float, length: float, stands: Transform3D) -> void:
	holder.transform = stands.affine_inverse()
	holder.visible = t >= plan.shows * length
	if not holder.visible:
		return
	var ground := Conveyed.ground_seen(plan, t, length)
	var arms: Array[Dictionary] = []
	for st in plan.steps.size():
		arms.append(Conveyed.arm_at(plan, t, length, st) if not (plan.steps[st]["arm"] as Dictionary).is_empty() else {})
	for d in _drawn:
		var which: PackedInt32Array = d["which"]
		var nodes: Array = d["nodes"]
		var inners: Array = d["inners"]
		var st := int(d["step"])
		for m: ShaderMaterial in d["mats"]:
			m.set_shader_parameter("faded_in", ground)
		for c in which.size():
			var at: Variant = _at(String(d["kind"]), which[c], t, length, arms[st], st)
			var xf := Conveyed.fitted(d["box"], _size(d, String(d["kind"]), arms[st]), at) if at is Transform3D else AWAY
			for i in nodes.size():
				(nodes[i] as MultiMeshInstance3D).multimesh.set_instance_transform(c, xf * (inners[i] as Transform3D))


# Where copy `j` of a thing of kind `kind` of step `st` is at `t`, its arm posed as `arm` has it then: the middle of its foot, and
# how it is turned; null where it is not yet let go.
func _at(kind: String, j: int, t: float, length: float, arm: Dictionary, st: int) -> Variant:
	match kind:
		"carrier":
			return Conveyed.carrier_at(plan, j, t, length)
		"load":
			return Conveyed.load_at(plan, j, t, length, st)
		"belt":
			return (Conveyed.belt_at(plan)[0] as Transform3D)
		"feeder":
			return Conveyed.feeder_at(plan, st)
		"ground":
			return Conveyed.ground_at(plan) if Conveyed.ground_seen(plan, t, length) > 0.0 else null
	return arm[kind]


# The size a thing of kind `kind` is drawn at: the belt as long as the line, a link of the arm (posed as `arm`) as long as it is
# between its joints, the rest as written.
func _size(d: Dictionary, kind: String, arm: Dictionary) -> Vector3:
	var size: Vector3 = d["size"]
	var box: AABB = d["box"]
	var long := -1.0
	if kind == "belt":
		long = float(Conveyed.belt_at(plan)[1])
	elif kind == "upper" or kind == "fore":
		long = (arm["long"] as Vector2).x if kind == "upper" else (arm["long"] as Vector2).y
	if long < 0.0:
		return size
	return Vector3(long, size.y if size.y > 0.0 else box.size.y, size.z if size.z > 0.0 else box.size.z)


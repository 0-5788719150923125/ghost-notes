extends FormatPart
class_name WorkPart

## WorkPart - what a hand carries in a world, moved by the one act engine (next/formats_as_data.md; [Work]): the set's things a
## hand carries (`things`, by role; each standing in the node its generator's `work_nodes` names, else its rig's) and each part's
## (its `work_things()`), carried by every part's acts along the ways and to the places the parts lay ([method Format.part_work],
## their `work_paths()` and `work_places()`) or by the laws of the members a part brings (its `work_members()`, [WorkMember]),
## placed at their times once the eye's looks are laid ([method looked]) and posed each
## frame, told where the eye is ([method pose]). Built as the set stands; bound again only where the acts themselves change, else
## told their times.
##
## Test: tests/dispatch/dispatch_check.gd (what a hand carries on the desk), tests/studio/studio_track_check.gd (the studio's
## things).

const FIELDS := {
	"things": {"label": "Carried", "type": "list", "default": [],
		"blurb": "The set's things a hand carries, by role (each part adds its own)."},
}

## The work, and each thing's index in it by its name (null before the set stands).
var work: Work = null
var things := {}
var _root: Node3D = null
var _acts_key := ""
var _seed := 1


func took(_parsed: Dictionary, seed: int, _fresh: bool) -> void:
	_seed = seed


func reseed(seed: int) -> void:
	_seed = seed


## The set stood: the work built on it, its things taken in, its places the parts'.
func stood(on: Dictionary) -> void:
	var made: Dictionary = on.get("generated", {})
	_root = made.get("desk_root", on.get("root"))
	work = Work.new()
	work.set_root = _root
	work.seed = _seed
	# (what each part brings to the work: the members that pose its own laws, [WorkMember])
	for p in format.parts:
		if p != self and p.has_method("work_members"):
			for m in p.call("work_members"):
				work.join(m)
	things = {}
	for p in format.parts:
		if p != self and p.has_method("work_things"):
			for th in p.call("work_things"):
				_take(String((th as Dictionary)["name"]), (th as Dictionary)["rig"], (th as Dictionary)["node"])
	var nodes: Dictionary = made.get("work_nodes", {})
	var rigs: Dictionary = on.get("rigs", {})
	for role in setting("things"):
		var rig: Variant = rigs.get(String(role))
		if rig is PropRig:
			var node: Variant = nodes.get(String(role), (rig as PropRig).node)
			if node is Node3D:
				_take(String(role), rig, node)
	var places := {}
	for p in format.parts:
		if p != self and p.has_method("work_places"):
			places.merge(p.call("work_places"))
	work.places = places
	work.build({"acts": [], "notes": [], "found": true}, 0)
	_acts_key = ""
	# (acts that do not wait for the plan, a thing's whole-show way, bound at once)
	looked()


func _take(name: String, rig: PropRig, node: Node3D) -> void:
	if rig == null or node == null:
		return
	var b := rig.built
	things[name] = work.things.size()
	work.take({"name": name}, {"size": b.get("size", AABB()), "meshes": b.get("meshes", []), "works": [], "wicks": []}, node)


## The acts placed and the eye's looks laid ([method SpinePart.plan_after]): every part's acts made the work's, each placed at
## its time, along the ways the parts lay.
func looked() -> void:
	if work == null:
		return
	var acts: Array = []
	var out: Array = []
	for x in format.part_work(func(name: String) -> int: return int(things.get(name, -1))):
		var t0 := float(x["t0"])
		var t1 := float(x["t1"])
		if t0 == INF or not (t1 > t0):
			continue
		out.append({"i": acts.size(), "t0": t0, "t1": t1})
		acts.append({"name": String(x["name"]), "tracks": x["tracks"]})
	var paths := {}
	for p in format.parts:
		if p.has_method("work_paths"):
			paths.merge(p.call("work_paths"))
	work.paths = paths
	var key := str(acts)
	if key != _acts_key:
		_acts_key = key
		work.rebind({"acts": acts, "notes": [], "found": true}, 0)
	work.place_runs(out, format.now())


## What a hand carries at [param t], told where the eye is (in the set's own space).
func pose(t: float) -> void:
	if work == null:
		return
	var cam := format.world_camera
	if cam != null:
		var inv := _root.global_transform.affine_inverse() if _root != null and _root.is_inside_tree() else Transform3D.IDENTITY
		work.eye = inv * cam.global_transform
		work.eye_fov = cam.fov
	work.tick(t)

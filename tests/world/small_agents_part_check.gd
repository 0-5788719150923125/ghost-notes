extends Node

## small_agents_part_check - the note's small agents flying in a show ([SmallAgentsPart]): the City format's part, reading the
## document's `agents` / `small`. It holds:
##
## - the City flies small agents (control: the Letter has no such part);
## - three agents in the document are three bodies, each its maker's mesh built from its numbers, hidden before anything flies and
##   shown along their spines once an appearance is under way (control: before the first, none shows);
## - one set aside flies none, and a list changed while it plays is built again (control: the same list is never built again);
## - a document with none builds none.
##
##   tests/run_boot_probe.sh tests/world/small_agents_part_check.gd 60

var _fails: Array = []


## A show's clock, set by hand.
class HandClock:
	extends ShowFeed
	var t := 0.0

	func show_time() -> float:
		return t

	func show_length() -> float:
		return 600.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var city := Format.make("city")
	var part := city.part_by("small_agents") as SmallAgentsPart
	_ok(part != null, "the City flies small agents")
	_ok(Format.make("letter").part_by("small_agents") == null, "control: the Letter has no such part")
	if part == null:
		return _finish()
	var clock := HandClock.new()
	add_child(clock)
	city.feed = clock
	var world := Node3D.new()
	add_child(world)
	city.world_root = world
	var stage := SubViewport.new()
	add_child(stage)
	part.took_parts()
	var three := [{"name": "Dragon", "seed": 11}, {"name": "Dragon 2", "seed": 12, "horns": 0.0},
		{"name": "Dragon 3", "seed": 13}]
	part.took_document({"agents": {"small": three}, "table": {"seed": 5}}, PackedStringArray(["agents", "table"]))
	part.mount(stage)
	clock.t = 0.0
	part.after_advance(0.0)
	var bodies := _bodies(part)
	var early := bodies.filter(func(b: MeshInstance3D) -> bool: return b.visible).size()
	var a: Routines.Appearance = part._plan[0]
	clock.t = lerpf(a.start, a.end, 0.4)
	part.after_advance(0.016)
	var up := bodies.filter(func(b: MeshInstance3D) -> bool: return b.visible)
	var bent := up.all(func(b: MeshInstance3D) -> bool:
		var spine: PackedVector4Array = (b.material_override as ShaderMaterial).get_shader_parameter("spine")
		return spine.size() == Routines.POINTS and b.custom_aabb.size.length() > 0.0)
	var faces := bodies.map(func(b: MeshInstance3D) -> int:
		return (b.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() / 3)
	_ok(bodies.size() == 3 and up.size() == a.flights.size() and bent and faces[1] < faces[0],
		"three agents are three bodies, each built from its numbers (%s faces), shown along their spines as %s flies (%d up)"
		% [str(faces), a.routine, up.size()])
	_ok(early == 0, "control: before the first appearance none shows")
	var off := three.duplicate(true)
	off[1]["off"] = true
	part.took_document({"agents": {"small": off}, "table": {"seed": 5}}, PackedStringArray(["agents"]))
	await get_tree().process_frame
	var two := _bodies(part)
	var kept := two.duplicate()
	part.took_document({"agents": {"small": off}, "table": {"seed": 5}}, PackedStringArray(["agents"]))
	await get_tree().process_frame
	_ok(two.size() == 2, "one set aside flies none, the list built again as it changes")
	_ok(_bodies(part) == kept, "control: the same list is never built again")
	part.took_document({"agents": {}, "table": {"seed": 5}}, PackedStringArray(["agents"]))
	await get_tree().process_frame
	_ok(_bodies(part).is_empty(), "a document with none builds none")
	part.release()
	_finish()


## The bodies [param part] keeps now, alive.
func _bodies(part: SmallAgentsPart) -> Array:
	return part._bodies.filter(func(b: MeshInstance3D) -> bool: return is_instance_valid(b) and not b.is_queued_for_deletion())


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails.append(what)


func _finish() -> void:
	print("small_agents_part_check: %s" % ("ALL OK" if _fails.is_empty() else "%d FAILED" % _fails.size()))
	get_tree().quit(0 if _fails.is_empty() else 1)

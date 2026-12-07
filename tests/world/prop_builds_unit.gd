extends "res://tests/unit_ok_case.gd"

## Test for props built once and handed out as copies ([PropBuilds], [method PropMakes.made]), with no renderer.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=prop_builds_unit`)
##
## - A PROP IS BUILT ONCE: asked twice under one key, it is built once; asked under another key, built again (the control). A
##   role's own make asked twice with one number is built once ([method PropMakes.made]); with another number, again.
## - EACH COPY IS ITS CALLER'S OWN: every node its record names, at any depth, is its own node or under it - its faces, lights,
##   working parts, meshes, solids, its holder - and none of it in a tree. The control: the node duplicated with the record left
##   as it was names nodes that are not the copy's.
## - A COPY SHARES ONLY ITS MESHES: each copy's meshes are the same geometry, and every material a node of it overrides is its
##   own - a fur's among them - one copy for what shared one (the control: the meshes are shared).
## - A COPY WORKS AS A BUILT PROP DOES: a rig of it finds its face and its light and turns its hinge as fed, and a rig of another
##   copy stays where it was (the control: that rig fed the same turns too).
## - A COPY IS MADE ON A WORKER: copying the record there finishes (a shader material copied by the uniforms its code names,
##   never `duplicate()`, which waits on the rendering server), each shader material keeping its metadata (a brush's `tuft`)
##   and every uniform's value, a global one left out of the names (the control: a uniform set on the source after the copy is
##   not the copy's); a shader whose uniforms are all in its `#include` (a liquid's) copied with every one (its color - the
##   control: its own code names none).
## - AT MOST [constant PropBuilds.MOST] ARE HELD: one more frees the least recently used, and clearing frees all.

const THING := {"name": "a gauge", "parts": [
	{"shape": "box", "size": [20, 12, 8], "material": "case"},
	{"shape": "face", "name": "screen", "size": [12, 9], "at": [0, 6, 4.1], "text": "GOOD", "material": "glass"},
	{"shape": "box", "name": "needle", "size": [0.2, 4, 0.2], "at": [6, 2, 4.2], "material": "case",
		"joint": {"kind": "hinge", "at": [6, 2, 4.2], "axis": [0, 0, 1], "range": [-60, 60]},
		"runs": {"law": "follow", "feed": "level", "value": "48 - 96 * v"}},
	{"shape": "ball", "name": "puff", "size": [4, 4, 4], "at": [-6, 8, 0], "material": "fluff",
		"fur": {"length": 1.0, "density": 4.0}},
	{"shape": "lathe", "name": "bulb", "profile": [[0, 0], [1, 0], [1, 2], [0, 2]], "at": [0, 12, 0], "material": "case",
		"light": {"kind": "point", "strength": 1.5, "reach": 100}}]}
const MATERIALS := {"case": {"kind": "painted", "color": "#c8bba0"}, "glass": {"kind": "glass", "color": "#101410"},
	"fluff": {"kind": "fabric", "color": "#806040"}}


func _init() -> void:
	_run.call_deferred()


## Every node [param v] names, at any depth, as a value or a key, into [param out].
func _nodes_in(v: Variant, out: Array) -> void:
	if v is Node:
		out.append(v)
	elif v is Dictionary:
		for k: Variant in v:
			_nodes_in(k, out)
			_nodes_in((v as Dictionary)[k], out)
	elif v is Array:
		for x: Variant in v:
			_nodes_in(x, out)


## Whether every node record [param b] names is its node or under it.
func _all_own(b: Dictionary) -> bool:
	var root: Node = b["node"]
	var found: Array = []
	_nodes_in(b, found)
	return found.size() > 1 and found.all(func(n: Variant) -> bool: return n == root or root.is_ancestor_of(n as Node))


## Every material an instance under [param n] overrides.
func _overrides(n: Node) -> Array:
	var out: Array = []
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		if (g as GeometryInstance3D).material_override != null:
			out.append((g as GeometryInstance3D).material_override)
	return out


func _run() -> void:
	PropBuilds.clear()
	var safe := Props.sanitize({"things": [THING], "materials": MATERIALS}, [])
	var thing: Dictionary = (safe["things"] as Array)[0]
	var mats: Dictionary = safe["materials"]
	var make := func() -> Dictionary: return Props.build(thing, mats, 7)
	var key := PropBuilds.key_of([thing, mats, 7])

	# built once
	var n0 := PropBuilds.builds
	var a := PropBuilds.built(key, make)
	var b := PropBuilds.built(key, make)
	_ok(PropBuilds.builds - n0 == 1, "asked twice under one key, it is built once (%d)" % (PropBuilds.builds - n0))
	var other := PropBuilds.built(PropBuilds.key_of([thing, mats, 8]), func() -> Dictionary: return Props.build(thing, mats, 8))
	_ok(PropBuilds.builds - n0 == 2, "the control: under another key it is built again")
	(other["node"] as Node).free()
	var m0 := PropBuilds.builds
	var mug_a := PropMakes.made("mug", {}, 3)
	var mug_b := PropMakes.made("mug", {}, 3)
	_ok(not mug_a.is_empty() and PropBuilds.builds - m0 == 1 and mug_a["node"] != mug_b["node"],
		"a role's own make asked twice with one number is built once, each its caller's own")
	var mug_c := PropMakes.made("mug", {}, 4)
	_ok(PropBuilds.builds - m0 == 2, "...and with another number, built again")
	for x: Dictionary in [mug_a, mug_b, mug_c]:
		(x["node"] as Node).free()

	# each copy its own
	_ok(a["node"] != b["node"] and not (a["node"] as Node).is_inside_tree() and not (b["node"] as Node).is_inside_tree(),
		"each copy is a node of its own, in no tree")
	_ok(_all_own(a) and _all_own(b), "every node a copy's record names is its own node or under it")
	var named: Array = []
	_nodes_in(b, named)
	_ok((b["faces"] as Array).size() == 1 and (b["lights"] as Array).size() == 1 and not (b["meshes"] as Array).is_empty()
		and not (b["works"] as Array).is_empty() and named.size() > 8,
		"...its faces, lights, working parts and meshes among them (%d nodes named)" % named.size())
	var held: Dictionary = PropBuilds._held[key]
	var naive := held.duplicate()
	naive["node"] = (held["node"] as Node).duplicate()
	_ok(not _all_own(naive), "the control: the node duplicated with the record left as it was names nodes not the copy's")
	(naive["node"] as Node).free()

	# only meshes shared
	var mesh_a := ((a["meshes"] as Array)[0] as MeshInstance3D).mesh
	var mesh_b := ((b["meshes"] as Array)[0] as MeshInstance3D).mesh
	_ok(mesh_a != null and mesh_a == mesh_b, "the control: each copy's meshes are the same geometry")
	var mats_a := _overrides(a["node"] as Node)
	var mats_b := _overrides(b["node"] as Node)
	var mats_held := _overrides(held["node"] as Node)
	_ok(not mats_b.is_empty() and mats_b.all(func(m: Variant) -> bool: return not mats_a.has(m) and not mats_held.has(m)),
		"every material a copy overrides is its own (%d)" % mats_b.size())
	var furs := (b["node"] as Node).find_children("*", "MultiMeshInstance3D", true, false)
	_ok(not furs.is_empty() and furs.all(func(f: Node) -> bool:
			return not mats_a.has((f as GeometryInstance3D).material_override)),
		"...a fur's among them")
	var shared_held := 0
	for m: Variant in mats_held:
		if mats_held.count(m) > 1:
			shared_held += 1
	var shared_b := 0
	for m: Variant in mats_b:
		if mats_b.count(m) > 1:
			shared_b += 1
	_ok(shared_b == shared_held, "one copy for what shared one (%d shared, as built %d)" % [shared_b, shared_held])

	# a copy made on a worker
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nglobal uniform vec4 sky;\nuniform vec4 tint : source_color = vec4(1.0);\n" \
		+ "uniform float bands[3];\nuniform sampler2D grain : hint_default_white;\nvoid fragment() { ALBEDO = tint.rgb; }"
	var sm := ShaderMaterial.new()
	sm.shader = shader
	sm.set_shader_parameter("tint", Color(0.2, 0.4, 0.6))
	sm.set_shader_parameter("bands", PackedFloat32Array([1.0, 2.0, 3.0]))
	sm.set_meta(&"tuft", true)
	var box := {}
	var task := WorkerThreadPool.add_task(func() -> void:
		box["copy"] = PropBuilds.copied(held)
		box["sm"] = PropBuilds._material_copy(sm))
	var waited := 0
	while not WorkerThreadPool.is_task_completed(task) and waited < 1000:
		OS.delay_msec(10)
		waited += 1
	var done := WorkerThreadPool.is_task_completed(task)
	_ok(done, "copying the record on a worker finishes (%d ms)" % (waited * 10))
	if done:
		WorkerThreadPool.wait_for_task_completion(task)
		var away: Dictionary = box["copy"]
		var furs_away := (away["node"] as Node).find_children("*", "MultiMeshInstance3D", true, false)
		var same := true
		for f: Variant in furs_away:
			var mine := (f as GeometryInstance3D).material_override as ShaderMaterial
			same = same and mine != null and not mats_held.has(mine)
		var c := box["sm"] as ShaderMaterial
		_ok(not furs_away.is_empty() and same and c != sm and c.shader == shader
			and c.get_shader_parameter("tint") == Color(0.2, 0.4, 0.6)
			and c.get_shader_parameter("bands") == PackedFloat32Array([1.0, 2.0, 3.0]) and bool(c.get_meta(&"tuft", false))
			and PropBuilds._uniforms_of(shader.code) == PackedStringArray(["tint", "bands", "grain"]),
			"...a shader material copied there by its uniforms and metadata, each value kept, a global one left out (%s)"
				% ", ".join(PropBuilds._uniforms_of(shader.code)))
		sm.set_shader_parameter("tint", Color.RED)
		_ok(c.get_shader_parameter("tint") != Color.RED, "the control: a uniform set on the source after is not the copy's")
		(away["node"] as Node).free()
	var wet := Props.material({"kind": "liquid", "color": "#a85a14", "clarity": 0.85}, {}, 5.0, 5.0, 1)
	PropLiquids.shader(wet)
	var wet_copy := PropBuilds._material_copy(wet) as ShaderMaterial
	_ok(wet.shader.code.find("uniform ") < 0 and wet.shader.code.contains("#include"),
		"the control: a liquid's own shader code names no uniform, only its include")
	_ok(wet_copy.get_shader_parameter("color") == wet.get_shader_parameter("color")
		and wet_copy.get_shader_parameter("clarity") == wet.get_shader_parameter("clarity"),
		"a liquid copied keeps the uniforms its include names: its color %s, as made %s"
			% [wet_copy.get_shader_parameter("color"), wet.get_shader_parameter("color")])

	# a copy works
	var rig_a := PropRig.new(a)
	var rig_b := PropRig.new(b)
	_ok(rig_b.face("screen") != null and not (b["lights"] as Array).is_empty(), "a rig of a copy finds its face and its light")
	var needle_a := _needle(a)
	var needle_b := _needle(b)
	var turn_a := needle_a.rotation if needle_a != null else Vector3.ZERO
	rig_b.pose(0.0, {"level": 1.0})
	_ok(needle_b != null and not needle_b.rotation.is_equal_approx(turn_a) and needle_a.rotation.is_equal_approx(turn_a),
		"its hinge turns as fed, and a rig of another copy stays where it was")
	rig_a.pose(0.0, {"level": 1.0})
	_ok(needle_a.rotation.is_equal_approx(needle_b.rotation), "the control: that rig fed the same turns too")
	(a["node"] as Node).free()
	(b["node"] as Node).free()

	# at most MOST held
	PropBuilds.clear()
	var tiny := {"name": "a block", "parts": [{"shape": "box", "size": [2, 2, 2], "material": "case"}]}
	var tsafe := Props.sanitize({"things": [tiny], "materials": MATERIALS}, [])
	var tthing: Dictionary = (tsafe["things"] as Array)[0]
	var first_key := PropBuilds.key_of([tthing, 0])
	var first_node: Variant = null
	for i in PropBuilds.MOST + 1:
		var got := PropBuilds.built(PropBuilds.key_of([tthing, i]), func() -> Dictionary:
			return Props.build(tthing, tsafe["materials"], i))
		(got["node"] as Node).free()
		if i == 0:
			first_node = (PropBuilds._held[first_key] as Dictionary)["node"]
	_ok(PropBuilds._held.size() == PropBuilds.MOST and not PropBuilds._held.has(first_key)
		and not is_instance_valid(first_node),
		"one more than MOST frees the least recently used (%d held)" % PropBuilds._held.size())
	PropBuilds.clear()
	_ok(PropBuilds._held.is_empty(), "clearing frees all")
	print("prop_builds_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## The needle's node in built record [param b]: the working part named so.
func _needle(b: Dictionary) -> Node3D:
	for w: Variant in b["works"]:
		var n: Variant = (w as Dictionary).get("node")
		if n is Node3D and String((w as Dictionary).get("work", {}).get("name", "")) == "needle":
			return n as Node3D
	return null

extends "res://tests/check_case.gd"

## A prop's liquid drawn as a work draws it wherever no work holds the thing ([PropLiquids]). A rocks glass with a pour of
## whiskey in it (made here: a hollow lathe, and a liquid lathe on its floor), built as every view and scene builds it:
##
##   - its whiskey is the glass's inside, cut at a surface by the liquid's shader: the clear one from [constant
##     PropLiquids.CLEAR], the opaque body below it (control); a glass with nothing in it brings none (control);
##   - turned 50 degrees, the surface stays level and keeps the share of the inside it was built with (control: the surface as
##     built, never levelled, tips with the glass);
##   - pushed sideways, the surface tips toward the push, rising behind it, and rings back level once the glass stands still
##     (control: a glass standing still never tips);
##   - told how it leans by a scene that works it out at show time, it leans exactly so, and steps nothing of its own as the glass
##     moves; a tap it is told of rings it from the wall struck while the ring runs (control: one run out rings nothing), and its
##     shader is told which way is level (its surface bent as a liquid's, climbing the wall);
##   - a copy of the glass (a rig's copy) brings its own liquid, drawn in the copy's meshes;
##   - a held piece's slosh lane ([method HeldPiece.sloshed]) tips the same way: toward a push, away from it as the glass stops
##     (the control).
##
##   godot --headless --path . --script tests/legacy/bespoke/prop_liquids_check.gd

## A frame (seconds), and how far a surface may be off level and still be level (degrees).
const STEP := 1.0 / 60.0
const LEVEL := 1.0

const GLASS := {"name": "glass", "shape": "lathe", "material": "clear_glass", "at": [0.0, 0.0, 0.0],
	"profile": [[0.0, 0.0], [3.6, 0.0], [3.9, 0.4], [4.0, 9.0], [3.66, 9.0], [3.56, 2.0], [3.0, 1.5], [0.0, 1.5]]}
const WHISKEY := {"name": "whiskey", "shape": "lathe", "material": "whiskey", "at": [0.0, 1.5, 0.0],
	"profile": [[0.0, 0.0], [3.3, 0.0], [3.4, 0.3], [3.4, 1.5], [0.0, 1.5]]}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var b := _built(0.84, [GLASS, WHISKEY])
	var pl: PropLiquids = b.get("liquids")
	var mesh := _mesh(b, "whiskey")
	var mat := mesh.material_override as ShaderMaterial if mesh != null else null
	var murky := _built(0.3, [GLASS, WHISKEY])
	var murky_mat := _mesh(murky, "whiskey").material_override as ShaderMaterial
	var empty := _built(0.84, [GLASS])
	_ok(pl != null and pl.any() and mat != null and mat.shader.resource_path.ends_with("prop_liquid_clear.gdshader")
		and mesh.get_aabb().end.y > 0.08 and murky_mat.shader.resource_path.ends_with("prop_liquid.gdshader")
		and empty.get("liquids") == null,
		"the whiskey is the glass's inside (up to %.1f cm) cut by the clear liquid's shader; a murky one the opaque body; an empty glass none"
			% (mesh.get_aabb().end.y * 100.0 if mesh != null else -1.0))
	if pl == null or mat == null:
		quit(1)
		return

	# ...stood in a tree, levelled by hand a frame at a time
	var stage := Node3D.new()
	root.add_child(stage)
	var node: Node3D = b["node"]
	stage.add_child(node)
	pl.set_process(false)
	var built_up: Vector3 = mat.get_shader_parameter("surface_up")
	pl._process(STEP)
	var share0 := _share(b, mesh, mat)
	# (turned at once, it sloshes as it would in a hand: let it settle)
	node.rotation = Vector3(0.0, 0.0, deg_to_rad(50.0))
	for i in 600:
		pl._process(STEP)
	var off := rad_to_deg(_up(mesh, mat).angle_to(Vector3.UP))
	var share := _share(b, mesh, mat)
	var unlevelled := rad_to_deg((mesh.global_basis * built_up).normalized().angle_to(Vector3.UP))
	_ok(off < LEVEL and absf(share - share0) < 0.01 and unlevelled > 45.0,
		"turned 50 degrees, its surface is level (%.2f degrees off) and fills %.3f of the inside, as upright %.3f (control: as built, %.1f degrees off)"
			% [off, share, share0, unlevelled])

	# pushed sideways: tips toward the push, rings back level
	node.rotation = Vector3.ZERO
	node.position = Vector3.ZERO
	for i in 600:
		pl._process(STEP)
	var still := 0.0
	for i in 60:
		pl._process(STEP)
		still = maxf(still, rad_to_deg(_up(mesh, mat).angle_to(Vector3.UP)))
	var t := 0.0
	for i in 12:
		t += STEP
		node.position.x = 0.5 * 3.0 * t * t
		pl._process(STEP)
	var pushed := _up(mesh, mat)
	for i in 360:
		pl._process(STEP)
	var after := rad_to_deg(_up(mesh, mat).angle_to(Vector3.UP))
	_ok(still < 0.01 and pushed.x > 0.05 and after < 0.2,
		"pushed toward +x, its surface tips toward the push (its up %.3f along x) and is level again once it stands (%.2f degrees; control: standing still, %.2f)"
			% [pushed.x, after, still])

	# told how it leans by a scene: exactly so, nothing of its own
	pl.hold(Vector2(0.1, -0.05), 3.0)
	for i in 5:
		node.position.x += 0.01 * float(i)
		pl._process(STEP)
	var told := (Vector3.UP + Vector3(0.1, 0.0, -0.05)).normalized()
	_ok(rad_to_deg(_up(mesh, mat).angle_to(told)) < 0.05 and is_equal_approx(float(mat.get_shader_parameter("show_time")), 3.0),
		"told how it leans at show time 3, it leans so (%.3f degrees off) as the glass moves, its time the show's"
			% rad_to_deg(_up(mesh, mat).angle_to(told)))

	# a tap rings it from the wall struck, while its ring runs; and its shader is told which way is level
	pl.hold(Vector2.ZERO, 3.0, [[2.8, Vector3(1.0, 0.0, 0.0), 0.4]], 0.5)
	pl._process(STEP)
	var rung := int(mat.get_shader_parameter("ring_count"))
	var ring: Vector4 = (mat.get_shader_parameter("ring_at") as PackedVector4Array)[0]
	var ring_w := mesh.global_transform * Vector3(ring.x, ring.y, ring.z)
	var centre := mesh.global_transform * (mat.get_shader_parameter("surface_at") as Vector3)
	var level_w := (mesh.global_basis * (mat.get_shader_parameter("level_up") as Vector3)).normalized()
	pl.hold(Vector2.ZERO, 3.0 + PropLiquids.RING_LIFE + 0.5, [[2.8, Vector3(1.0, 0.0, 0.0), 0.4]], 0.0)
	pl._process(STEP)
	var gone := int(mat.get_shader_parameter("ring_count"))
	_ok(rung == 1 and ring_w.x - centre.x > 0.025 and is_equal_approx(ring.w, 2.8) and gone == 0
		and level_w.angle_to(Vector3.UP) < 0.01 and float(mat.get_shader_parameter("chop")) == 0.0,
		"a tap rings it from the wall struck (%.1f cm toward it, at the tap's time), and the ring is gone once run (the control, %d left); its shader knows which way is level"
			% [(ring_w.x - centre.x) * 100.0, gone])

	# a rig's copy brings its own
	var rig := PropRig.new(b)
	var twin := rig.copy()
	var twin_pl: Variant = twin.built.get("liquids")
	var twin_mesh := _mesh_in(twin.node)
	_ok(twin_pl is PropLiquids and twin_pl != pl and (twin_pl as PropLiquids).any() and (twin_pl as PropLiquids).holds(twin.node)
		and not (twin_pl as PropLiquids).holds(node) and twin_mesh != null and twin_mesh.material_override != mat,
		"a copy of the glass brings its own liquid, drawn in the copy's meshes and materials")
	twin.node.free()

	# a held piece's lane: toward a push, away from it as it stops
	var track: Array = []
	var x := 0.0
	var v := 0.0
	var at_push := -1
	for i in int(Gesture.RATE * 3.0):
		var s := float(i) / Gesture.RATE
		var a := 2.0 if s >= 0.5 and s < 0.8 else 0.0
		if s >= 1.5 and v > 0.0:
			v = 0.0
		v += a / Gesture.RATE
		x += v / Gesture.RATE
		if s >= 0.8 and at_push < 0:
			at_push = i
		track.append(Transform3D(Basis.IDENTITY, Vector3(x, 1.0, 0.0)))
	var lane := HeldPiece.sloshed(track, [], AABB(Vector3(-0.04, 0.0, -0.04), Vector3(0.08, 0.09, 0.08)))
	var at_stop := int(Gesture.RATE * 1.5) + 2
	_ok(lane[at_push].x > 0.02 and lane[at_stop].x < -0.02,
		"a held piece's slosh tips toward a push (%.3f) and away from it as the glass stops (the control, %.3f)"
			% [lane[at_push].x, lane[at_stop].x])

	stage.free()
	(murky["node"] as Node).free()
	(empty["node"] as Node).free()
	quit(0 if _fails == 0 else 1)


## The glass built of [param parts], its whiskey as clear as [param clarity], with its liquids made as a view's and a scene's are.
func _built(clarity: float, parts: Array) -> Dictionary:
	var mats := {"clear_glass": {"kind": "glass", "color": "#dfe8ec", "clarity": 0.9},
		"whiskey": {"kind": "liquid", "color": "#9a520f", "clarity": clarity}}
	var safe := Props.sanitize({"things": [{"name": "rocks glass", "parts": parts}], "materials": mats}, [])
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], 7)
	PropLiquids.of(b, safe["materials"])
	return b


## The first mesh of the part of material [param material] in built thing [param b].
func _mesh(b: Dictionary, material: String) -> MeshInstance3D:
	for sd: Variant in b.get("solids", []):
		if ((sd as Dictionary)["part"] as PropPart).material == material \
			and not ((sd as Dictionary)["meshes"] as Array).is_empty():
			return ((sd as Dictionary)["meshes"] as Array)[0]
	return null


## The mesh in [param n] drawn by a liquid's shader.
func _mesh_in(n: Node) -> MeshInstance3D:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override as ShaderMaterial
		if m != null and m.shader != null and m.shader.resource_path.contains("prop_liquid"):
			return mi
	return null


## The surface's up in the world, as [param mat] draws it in [param mesh].
func _up(mesh: MeshInstance3D, mat: ShaderMaterial) -> Vector3:
	return (mesh.global_basis * (mat.get_shader_parameter("surface_up") as Vector3)).normalized()


## The share of the glass's inside under the surface [param mat] draws in [param mesh].
func _share(b: Dictionary, mesh: MeshInstance3D, mat: ShaderMaterial) -> float:
	for sd: Variant in b.get("solids", []):
		var d: Dictionary = sd
		if (d["part"] as PropPart).material != "clear_glass":
			continue
		var vs := Vessel.of(ShapeField.of(d["part"], d["box"]))
		var xf := (d["holder"] as Node3D).global_transform * (d["xform"] as Transform3D)
		var up := (xf.basis.inverse() * Vector3.UP).normalized()
		var c := xf.affine_inverse() * (mesh.global_transform * (mat.get_shader_parameter("surface_at") as Vector3))
		return vs.share_under(up, c.dot(up))
	return -1.0

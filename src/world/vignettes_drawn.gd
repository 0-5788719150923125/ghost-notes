extends RefCounted
class_name VignettesDrawn

## VignettesDrawn - a world's vignettes ([Vignettes]) drawn: each thing of each one built once from the set's things, every copy
## of it in one draw ([InstancedProps]), each rising at a moment of its own; its strings' bulbs one draw more
## (shaders/strung_bulbs.gdshader), lit from where they hang down to their ends as it comes; the snow over it and its storm each
## falling in a box of its own (shaders/snow_box.gdshader): each thing grows up out of its foot as much as [method Vignettes.seen]
## says (the props' `faded_in` with `rises`), whole all the while, as what stands round it goes down, the snow thickening and its
## lights coming up, and none of it drawn where it is gone. Hung under what stands ([DistributedPart]), so each moves with the
## world; its own things never give way.
##
## Use: [method built] on a worker, [member holder] added with what stands; [method posed] on the app's thread each frame, and
## [member way] handed to the show's [method ShowState.give_way].
##
## Test: tests/world/vignettes_unit.gd (when each shows); drawn, looked at with tests/world/city_look_probe.gd.

const BULBS := preload("res://shaders/strung_bulbs.gdshader")
const SNOW := preload("res://shaders/snow_box.gdshader")
## How many flakes a vignette's snow has at the most, as wide as [constant FLAKES_WIDE] (m; a wider box more, up to
## [constant FLAKES_MORE] times as many), and how fast they come down (its box's height a second at the most).
const FLAKES := 6000
const FLAKES_WIDE := 6.0
const FLAKES_MORE := 8.0
const FALLS := 0.04

## Everything it draws, a node for each vignette.
var holder: Node3D = null
## Where what stands gives way at the moment last posed: x and z in the world, how far round, how far given way (w 0: nowhere).
var way := Vector4.ZERO
# Each vignette drawn: `{v: Vignettes.Vignette, node: Node3D, mats: Array[ShaderMaterial], falls: Array[ShaderMaterial],
# lights: Array[Light3D], energy: PackedFloat32Array (each as written)}`.
var _drawn: Array[Dictionary] = []


## Vignettes [param list] built of the set's things: each its make among [param makes] for the plan's [param adds], in role
## [param role], with [param seed] for what a make draws. A thing not made is left out.
static func built(list: Array[Vignettes.Vignette], makes: Dictionary, adds: Array, role: String, seed: int) -> VignettesDrawn:
	var out := VignettesDrawn.new()
	out.holder = Node3D.new()
	out.holder.name = "Vignettes"
	var made := {}
	for i in list.size():
		var v := list[i]
		var node := Node3D.new()
		node.name = "Vignette %d" % (i + 1)
		node.transform = v.place()
		node.visible = false
		var mats: Array[ShaderMaterial] = []
		# (every thing of one kind one draw, each copy its own number, so each rises at a moment of its own)
		var placed := {}
		for th: Dictionary in v.things:
			var key := String(th["thing"])
			if not made.has(key):
				made[key] = PropMakes.built_for(key, makes, adds, role, seed, "vignette")
			var b: Dictionary = made[key]
			if b.is_empty():
				continue
			var turned := Basis(Vector3.UP, deg_to_rad(float(th["turn"]))) * Basis(Vector3.RIGHT, deg_to_rad(float(th["tilt"])))
			if not placed.has(key):
				placed[key] = InstancedProps.Copies.new()
			(placed[key] as InstancedProps.Copies).add(Conveyed.fitted(b["size"], th["size"], Transform3D(turned, th["at"])),
				Color.WHITE, 0.0, fposmod(float(placed.size()) * 0.618 + (th["at"] as Vector3).length() * 0.013, 1.0))
		for key: String in placed:
			var drawn := InstancedProps.drawn(made[key], placed[key], true)
			for c in drawn.get_children():
				if c is MultiMeshInstance3D and (c as MultiMeshInstance3D).material_override is ShaderMaterial:
					var m := (c as MultiMeshInstance3D).material_override as ShaderMaterial
					m.set_shader_parameter("gives_way", false)
					m.set_shader_parameter("rises", true)
					mats.append(m)
			node.add_child(drawn)
		if not v.bulbs.is_empty():
			var strung := _strung(v.bulbs)
			node.add_child(strung)
			mats.append(strung.material_override as ShaderMaterial)
		var lights: Array[Light3D] = []
		var energy := PackedFloat32Array()
		for row: Dictionary in v.lights:
			var l := LitRow.stand(node, row)
			l.light_energy = 0.0
			lights.append(l)
			energy.append(float(row.get("energy", 1.0)))
		var falls: Array[ShaderMaterial] = []
		for k: String in ["snow", "storm"]:
			var fall: Dictionary = v.get(k)
			if fall.is_empty():
				continue
			var snow := _snow(fall, i, seed, k)
			node.add_child(_flakes(fall, snow, k.capitalize()))
			falls.append(snow)
		out.holder.add_child(node)
		out._drawn.append({"v": v, "node": node, "mats": mats, "falls": falls, "lights": lights, "energy": energy})
	for b: Dictionary in made.values():
		if not b.is_empty() and b.get("node") is Node:
			(b["node"] as Node).free()
	return out


## Each vignette as much as it shows at [param t] of a show [param length] seconds long ([method Vignettes.seen]), and where what
## stands gives way for the one that clears the most ([member way]).
func posed(t: float, length: float) -> void:
	way = Vector4.ZERO
	for d in _drawn:
		var v: Vignettes.Vignette = d["v"]
		var k := Vignettes.seen(v, t, length)
		var node: Node3D = d["node"]
		node.visible = k > 0.0
		if k <= 0.0:
			continue
		if v.clears > 0.0 and k > way.w and node.is_inside_tree():
			var at := node.global_position
			way = Vector4(at.x, at.z, v.clears * node.global_transform.basis.x.length(), k)
		for m: ShaderMaterial in d["mats"]:
			m.set_shader_parameter("faded_in", k)
			m.set_shader_parameter("clock", t)
		for snow: ShaderMaterial in d["falls"]:
			snow.set_shader_parameter("clock", t)
			snow.set_shader_parameter("shows", k)
		var energy: PackedFloat32Array = d["energy"]
		var lights: Array[Light3D] = d["lights"]
		for i in lights.size():
			lights[i].light_energy = energy[i] * k * k * (3.0 - 2.0 * k)


# The bulbs `bulbs` ([member Vignettes.Vignette.bulbs]) as one draw: a small ball each, its color its own, its place along its
# string handed to the shader (shaders/strung_bulbs.gdshader), which lights them from the top as the vignette comes.
static func _strung(bulbs: Dictionary) -> MultiMeshInstance3D:
	var at: PackedVector3Array = bulbs["at"]
	var along: PackedFloat32Array = bulbs["along"]
	var colors: PackedColorArray = bulbs["colors"]
	var size := maxf(float(bulbs["bulb"]), 1e-4)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 8
	ball.rings = 4
	mm.mesh = ball
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), at[i]))
		mm.set_instance_color(i, colors[i])
		mm.set_instance_custom_data(i, Color(along[i], 0.0, 0.0, 0.0))
	var out := MultiMeshInstance3D.new()
	out.name = "Strings"
	out.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = BULBS
	out.material_override = m
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


# Flakes of fall `fall`, drawn by `snow`: a card for each, placed by the shader.
static func _flakes(fall: Dictionary, snow: ShaderMaterial, name: String) -> MultiMeshInstance3D:
	var flakes := MultiMeshInstance3D.new()
	flakes.name = name
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	mm.mesh = card
	var wider := clampf(pow(float(fall["wide"]) / FLAKES_WIDE, 2.0), 1.0, FLAKES_MORE)
	mm.instance_count = int(FLAKES * clampf(float(fall["amount"]), 0.05, 1.0) * wider)
	# (the shader places each flake: its own transform only has to be whole)
	for f in mm.instance_count:
		mm.set_instance_transform(f, Transform3D.IDENTITY)
	var wide := float(fall["wide"])
	var high := float(fall["high"])
	mm.custom_aabb = AABB(Vector3(-wide, -high * 0.1, -wide), Vector3(wide * 2.0, high * 1.2, wide * 2.0))
	flakes.multimesh = mm
	flakes.material_override = snow
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return flakes


# Fall `fall` of vignette number `i` (its `kind`, snow or storm): its box as wide and high as it says, its flakes as large.
static func _snow(fall: Dictionary, i: int, seed: int, kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SNOW
	var wide := float(fall["wide"])
	var high := float(fall["high"])
	m.set_shader_parameter("box", Vector3(wide, high, wide))
	m.set_shader_parameter("size", float(fall["flake"]))
	m.set_shader_parameter("falls", high * FALLS)
	m.set_shader_parameter("salt", absi(hash([seed, "vignette " + kind, i])) % 100000)
	return m

extends Object
class_name GroundLife

## GroundLife - the small creatures of the ground a note keeps ([SmallAgent], a kind that flies no routine), about the ground what
## stands is on: each kind a mesh or two drawn many times, which the card places in what each camera sees ([GroundEyes]), a
## creature or none to a cell of the ground, and moves in bursts (shaders/ground_ways.gdshaderinc). What one is, and how far out
## it is seen, is its maker's ([CritterBody], [SparkBody]: its `SHADER`, its `CELLS`, `drawn` and `paint`); a frame tells it the
## clock alone.
##
##   var ground := GroundLife.ground_of(stood)          # what stands, as [method DistributedPart.built] answers it
##   root.add_child(ground.holds)
##   GroundLife.put(ground, body, values, proportions)  # -> the nodes whose materials are told `clock`
##
## The ground is a painted land, level or bent onto a [Ribbon] (placed over the level ground it was bent from, where each camera
## is over it: [GroundEyes]), or the top of the slab a city with no land stands on ([SlabGround]); none on a land with no paint.
## Which of it one lives on is its value `keeps` ([constant KEEPS]), read from the pictures the ground has: off the lanes by their
## verge and off what stands, or along the lanes; dry, always.
##
## EACH SIZE OF THING HAS ITS OWN DISTANCES (`shy`, `seen_to`): a camera drawing out from a grain of dirt passes germs, then what
## eats them, then a mite, then beetles, each out only while it is a size to be looked at.
##
## Trap: every copy's own place is the same one, so a node's box is the whole ground's and it is never culled.
##
## Test: tests/world/small_life_check.gd, tests/world/slab_ground_unit.gd.

## The ground one may live on, as its shader counts them.
const KEEPS := ["off the lanes", "the lanes", "anywhere"]
## How far from a lane's edge they keep where nothing tells how wide its footway is (cm).
const VERGE := 1.0
## How near the ground a camera sees any of them (m): the farthest a maker's cells reach.
const NEAR := 1.8
## What the land's own material is told that this is told too.
const SHARED := ["steep", "wet", "lanes", "lanes_rect", "lanes_far", "lanes_far_rect", "cover", "cover_rect", "show_state"]
## ...and what grows on it.
const GROWN := ["heights", "verge", "lines"]


## The ground they are put about on: what each material is told of it, the box it fills (m) and the node they hang from.
class Ground:
	extends RefCounted
	var told := {}
	var box := AABB()
	var holds: GroundEyes = null


## The ground of [param stood] (as [method DistributedPart.built] answers it); null where it has none to live on.
static func ground_of(stood: Dictionary) -> Ground:
	var ribbon := stood.get("ribbon") as Ribbon
	var land := stood.get("bent" if ribbon != null else "landform") as Landform
	if land != null:
		return on_land(land, stood.get("root") as Node, ribbon, stood.get("box", AABB()))
	if ribbon == null and stood.get("slab") is Dictionary and not (stood["slab"] as Dictionary).is_empty():
		return on_slab(stood["slab"], stood.get("state") as ShowState)
	return null


## [param land] (bent onto [param ribbon], filling [param fills] m, where there is one) as what [param root] holds of it is
## drawn; null where it has no paint.
static func on_land(land: Landform, root: Node, ribbon: Ribbon = null, fills := AABB()) -> Ground:
	var drawn := root.get_node_or_null(^"Land") as GeometryInstance3D if root != null else null
	var painted := drawn.material_override as ShaderMaterial if drawn != null else null
	if painted == null:
		return null
	var out := Ground.new()
	_told(out.told, painted, SHARED)
	# (what grows on it has read the same heights, and knows how wide the footways are)
	var grown := root.get_node_or_null(^"Undergrowth")
	var plant := grown.get_child(0) as GeometryInstance3D if grown != null and grown.get_child_count() > 0 else null
	if plant != null and plant.material_override is ShaderMaterial:
		_told(out.told, plant.material_override as ShaderMaterial, GROWN)
	if not out.told.has("heights"):
		out.told["heights"] = ImageTexture.create_from_image(
			Image.create_from_data(land.grid, land.rows, false, Image.FORMAT_RF, land.heights.to_byte_array()))
	var reach := land.rect.size.x * 0.005
	out.told["reach"] = reach
	out.told["wind"] = land.wind
	if ribbon == null:
		out.box = AABB(Vector3(-reach, land.low * 0.01 - 0.1, -reach),
			Vector3(reach * 2.0, (land.high - land.low) * 0.01 + 0.2, reach * 2.0))
		# (how high it is where is known to what grows on it; worked out anew it would hold the app up)
		out.holds = GroundEyes.flat(land.high, NEAR)
		if grown is GroundEyes and (grown as GroundEyes).squares > 0:
			out.holds.tops = (grown as GroundEyes).tops
			out.holds.squares = (grown as GroundEyes).squares
		return out
	out.holds = GroundEyes.over(ribbon, NEAR)
	if not out.told.has("lines"):
		out.told["lines"] = ImageTexture.create_from_image(Undergrowth.lines_of(land, ribbon))
	out.told["bent"] = true
	out.told["strip"] = Vector4(land.rect.position.x, land.rect.position.y, land.rect.size.x, land.rect.size.y)
	out.told["open"] = land.open
	# (none past the foot of the ranges, whose ground is a mesh of their own)
	var foot := land.ranges_from() if land.ranges != null else land.rect.size.x * 0.5
	out.told["ends"] = Vector4(-foot, land.rect.position.y, foot, land.rect.end.y)
	out.box = fills.grow(maxf(land.high, 0.0) * 0.01 + 0.2)
	return out


## The top of [param slab] ([method SlabGround.of]), in the moment [param state] tells.
static func on_slab(slab: Dictionary, state: ShowState = null) -> Ground:
	var out := Ground.new()
	var ends: Vector4 = slab["ends"]
	out.holds = GroundEyes.flat(float(slab["top"]), NEAR)
	out.told = {"slab": true, "slab_top": slab["top"], "ends": ends}
	for k: String in ["lanes", "cover"]:
		if slab.has(k):
			var r: Rect2 = slab[k + "_rect"]
			out.told[k] = ImageTexture.create_from_image(slab[k] as Image)
			out.told[k + "_rect"] = Vector4(r.position.x, r.position.y, r.size.x, r.size.y)
	if state != null:
		out.told["show_state"] = state.texture
	out.box = AABB(Vector3(ends.x * 0.01, float(slab["top"]) * 0.01 - 0.1, ends.y * 0.01),
		Vector3((ends.z - ends.x) * 0.01, 0.3, (ends.w - ends.y) * 0.01))
	return out


static func _told(into: Dictionary, mat: ShaderMaterial, names: Array) -> void:
	for named: String in names:
		var v: Variant = mat.get_shader_parameter(named)
		if v != null:
			into[named] = v


## The creatures [param body] (a maker, [constant SmallAgent.MAKERS]) makes of [param values] in [param proportions], put about
## [param ground]: the nodes it now holds, whose materials a frame tells `clock`.
static func put(ground: Ground, body: GDScript, values: Dictionary, proportions: Dictionary) -> Array[MultiMeshInstance3D]:
	var made := body.get_script_constant_map()
	# (one that says how far off it is seen has its cells as wide as that takes: a microbe's a hair across, a beetle's a hand)
	var seen_to := float(values.get("seen_to", 0.0))
	if seen_to > 0.0 and ground.holds.squares > 0:
		ground.holds.reach = maxf(ground.holds.reach, seen_to * 0.01)
	var out: Array[MultiMeshInstance3D] = []
	for layer: Array in body.call(&"drawn", values, proportions):
		var across := int(layer[1])
		var step := seen_to * 2.0 / across if seen_to > 0.0 else float((made["CELLS"] as Array)[1])
		var mat := ShaderMaterial.new()
		mat.shader = made["SHADER"]
		mat.set_shader_parameter("verge", VERGE)
		for named: String in ground.told:
			mat.set_shader_parameter(named, ground.told[named])
		mat.set_shader_parameter("across", across)
		mat.set_shader_parameter("step_cm", step)
		mat.set_shader_parameter("out_to", across * 0.5 * step if seen_to > 0.0 else float((made["CELLS"] as Array)[0]) * 0.5
			* step)
		mat.set_shader_parameter("shy", float(values.get("shy", 0.0)))
		mat.set_shader_parameter("salt", int(values.get("seed", 1)) % 1000000 + 1)
		mat.set_shader_parameter("share", share(values, step))
		mat.set_shader_parameter("keeps", maxi(KEEPS.find(String(values["keeps"])), 0))
		mat.set_shader_parameter("meets", float(values.get("meets", 0.0)))
		mat.set_shader_parameter("long_cm", float(values["length"]))
		mat.set_shader_parameter("pace", float(values["speed"]))
		mat.set_shader_parameter("rest", float(values["rest"]))
		mat.set_shader_parameter("out_share", float(values["out"]))
		body.call(&"paint", mat, values, proportions)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = layer[0]
		many.instance_count = across * across
		var one := PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0])
		var all := one.duplicate()
		while all.size() < across * across * 12:
			all.append_array(all.duplicate())
		all.resize(across * across * 12)
		many.buffer = all
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = mat
		node.custom_aabb = ground.box
		ground.holds.add_child(node)
		out.append(node)
	return out


## The share of the land's cells, [param step] cm wide, that have one of [param values]: its `many` live on a square meter.
static func share(values: Dictionary, step: float) -> float:
	return clampf(float(values["many"]) * step * step * 0.0001, 0.0, 1.0)


## A mesh of [param arrays] (triangles, each with corners of its own), what corners are alike told once: what one costs is worked
## out for every corner there is.
static func shared(arrays: Array) -> ArrayMesh:
	var of := SurfaceTool.new()
	of.create_from_arrays(arrays)
	of.index()
	return of.commit()

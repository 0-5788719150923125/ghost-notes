extends Object
class_name GroundLife

## GroundLife - the small creatures of the ground a note keeps ([SmallAgent], a kind that flies no routine), about the ground what
## stands is on. A KIND THERE ARE FEW ENOUGH OF where the show's cameras look goes a way walked ahead of time over the place as it
## stands, to food and round what is in its way ([Foraging], [method trip]): the card only plays it. One there are too many of, or
## on ground not told of (a ribbon, a town's lanes), is a mesh or two drawn many times, which the card places in what each camera
## sees ([GroundEyes]), a creature or none to a cell of the ground, and moves in bursts (shaders/ground_ways.gdshaderinc). What
## one is, and how far out it is seen, is its maker's ([CritterBody], [SparkBody]: its `SHADER`, its `CELLS`, `drawn` and
## `paint`); a frame tells it the clock alone.
##
##   var ground := GroundLife.ground_of(stood)          # what stands, as [method DistributedPart.built] answers it
##   root.add_child(ground.holds)
##   var trip := GroundLife.trip(stood, body, values, shots, length)     # null: too many, or nowhere to walk
##   GroundLife.put(ground, body, values, proportions)  # -> the nodes whose materials are told `clock`
##   GroundLife.put(ground, body, values, proportions, trip.walked())    # ...their ways walked (`walked` is a worker's)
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


## What is told a kind's ways walked ahead of time: what the cameras see of the ground, what stands there and who walks. [method
## walked] is a worker's.
class Trip:
	extends RefCounted
	var ask := Foraging.Asked.new()
	var land: Landform = null
	var placed := {}
	var seeks := PackedStringArray()
	var level := -INF                  # the water's (cm)
	var most := 0.0                    # how many live on a square meter
	var seen: Array[Vector4] = []      # each look at the ground: where (cm), how far round it, when

	## Everyone's way; null where the ground seen has none on it.
	func walked() -> Foraging.Ways:
		_ground()
		if ask.many < 1:
			return null
		_solids()
		if land != null:
			ask.height = land.height_at
			if level > -INF:
				ask.dry = func(x: float, z: float) -> bool: return land.height_at(x, z) > level + 0.6
		return Foraging.walked(ask)

	func _ground() -> void:
		var wide := ask.long * 6.0
		for s in seen:
			wide = maxf(wide, s.z)
		ask.side = wide / SQUARES
		var is_in := {}
		for s in seen:
			var r := s.z + ask.long * 3.0
			var a := Vector2i(((Vector2(s.x, s.y) - Vector2(r, r)) / ask.side).floor())
			var b := Vector2i(((Vector2(s.x, s.y) + Vector2(r, r)) / ask.side).floor())
			for z in range(a.y, b.y + 1):
				for x in range(a.x, b.x + 1):
					var mid := (Vector2(x, z) + Vector2(0.5, 0.5)) * ask.side
					if mid.distance_to(Vector2(s.x, s.y)) < r + ask.side * 0.5:
						is_in[Vector2i(x, z)] = mid
		for c: Vector2i in is_in:
			ask.ground.append(is_in[c])
		for s in seen:
			ask.looks.append(Vector3(s.x, s.y, s.z))
		ask.there = roundi(most * is_in.size() * ask.side * ask.side * 0.0001)
		ask.many = mini(ask.there, Foraging.MOST)

	# What stands on that ground: whatever is too high to step over and too low to walk under.
	func _solids() -> void:
		var box := Rect2(ask.ground[0], Vector2.ZERO)
		for p in ask.ground:
			box = box.expand(p)
		box = box.grow(ask.side + ask.long * 3.0)
		ask.solid = Footprints.new(maxf(ask.long * 4.0, maxf(box.size.x, box.size.y) / 120.0), box)
		for key: String in placed:
			var row: Dictionary = placed[key]
			var at: PackedVector2Array = row["at"]
			var size: PackedVector3Array = row["size"]
			var bottom: PackedFloat32Array = row["bottom"]
			var yaw: PackedFloat32Array = row["yaw"]
			for j in at.size():
				var half := Vector2(size[j].x, size[j].z) * 0.5
				if not box.grow(half.length()).has_point(at[j]):
					continue
				var on := land.height_at(at[j].x, at[j].y) if land != null else 0.0
				var top := bottom[j] + size[j].y
				if top < on + ask.long * Foraging.OVER or (ask.flies <= 0.0 and bottom[j] > on + ask.long * Foraging.UNDER):
					continue
				var i := ask.solid.add(at[j], half, deg_to_rad(yaw[j]), bottom[j], top)
				if seeks.has(key):
					ask.food.append(i)


## How many squares across the widest look at the ground is told in.
const SQUARES := 12.0
## How often the show's cameras are asked where they look (s), at the least, and at the most how many times.
const LOOKS := 0.5
const LOOKS_MOST := 420
## ...and how much more of the ground than their frames see is walked, and how long before they come and after they go (s).
const ROUND_IT := 1.2
const BEFORE := 1.0
## A kind there would be this many times the most of ([constant Foraging.MOST]) is not walked.
const TOO_MANY := 24.0


## What [param body]'s creatures of [param values] are walked from over what stands ([param stood]) where the show's cameras
## [param shots] look in its [param length] s: null where they are too many or too often seen, or the ground is not one told of.
## The app's thread's.
static func trip(stood: Dictionary, body: GDScript, values: Dictionary, shots: ShownShots, length: float) -> Trip:
	var land := stood.get("landform") as Landform
	if shots == null or length <= 0.0 or body != CritterBody or stood.get("ribbon") != null or not stood.has("placed") \
			or (land == null and (stood.get("slab", {}) as Dictionary).is_empty()) or String(values["keeps"]) != KEEPS[2] \
				and not (stood.get("lanes", []) as Array).is_empty():
		return null
	var out := Trip.new()
	var ask := out.ask
	ask.long = float(values["length"])
	ask.pace = float(values["speed"])
	ask.rest = float(values["rest"])
	ask.flies = float(values.get("flies", 0.0))
	ask.seed = int(values.get("seed", 1))
	out.land = land
	out.placed = stood["placed"]
	for k in String(values.get("seeks", "")).split(",", false):
		out.seeks.append(k.strip_edges())
	if land != null and land.spec.has("water"):
		out.level = float((land.spec["water"] as Dictionary)["level"])
	out.most = float(values["many"]) * float(values["out"])
	var seen_to := float(values.get("seen_to", 0.0))
	if seen_to <= 0.0:
		seen_to = float(CritterBody.CELLS[0]) * float(CritterBody.CELLS[1]) * 0.5
	var shy := float(values.get("shy", 0.0))
	var level := (stood["slab"] as Dictionary).get("top", 0.0) as float if land == null else 0.0
	var every := maxf(LOOKS, length / LOOKS_MOST)
	ask.from = INF
	ask.to = -INF
	var ground := 0.0
	for i in ceili(length / every) + 1:
		var t := minf(i * every, length)
		var eye := shots.eye.call(t) as EyeShot
		if eye == null:
			continue
		var way := (eye.at - eye.eye).normalized()
		if way.y > -0.05:
			continue
		var hit := eye.at
		for _again in 3:
			var high := (land.height_at(hit.x * 100.0, hit.z * 100.0) if land != null else level) * 0.01
			hit = eye.eye + way * maxf((eye.eye.y - high) / -way.y, 0.0)
		var far := eye.eye.distance_to(hit) * 100.0
		var open := tan(deg_to_rad(eye.fov * 0.5)) * sqrt(1.0 + pow(maxf(shots.aspect, 1.0 / shots.aspect), 2.0))
		var r := far * open * minf(1.0 / -way.y, 2.5) * ROUND_IT
		# (the nearest ground its frame shows is within sight of them, the farthest past where they hide)
		if far * -way.y / sin(minf(asin(minf(-way.y, 1.0)) + atan(open), PI * 0.5)) > seen_to or far + r < shy:
			continue
		r = minf(r, seen_to)
		ground = maxf(ground, r * r * PI)
		out.seen.append(Vector4(hit.x * 100.0, hit.z * 100.0, r, t))
		ask.from = minf(ask.from, t - BEFORE)
		ask.to = maxf(ask.to, t + every + BEFORE)
	if out.seen.is_empty():
		return out
	ask.from = maxf(ask.from, 0.0)
	var there := out.most * ground * 0.0001
	if there > Foraging.MOST * TOO_MANY:
		print("ghost: %s placed by its shader: %d on the ground seen at once" % [String(values.get("name", "a kind")), there])
		return null
	return out


## The creatures [param body] (a maker, [constant SmallAgent.MAKERS]) makes of [param values] in [param proportions], put about
## [param ground]: the nodes it now holds, whose materials a frame tells `clock`. [param ways]: where each goes ([method trip]),
## null where the card is to place them.
static func put(ground: Ground, body: GDScript, values: Dictionary, proportions: Dictionary, ways: Foraging.Ways = null) \
		-> Array[MultiMeshInstance3D]:
	var made := body.get_script_constant_map()
	# (one that says how far off it is seen has its cells as wide as that takes: a microbe's a hair across, a beetle's a hand)
	var seen_to := float(values.get("seen_to", 0.0))
	if seen_to > 0.0 and ground.holds.squares > 0:
		ground.holds.reach = maxf(ground.holds.reach, seen_to * 0.01)
	var out: Array[MultiMeshInstance3D] = []
	for layer: Array in body.call(&"drawn", values, proportions):
		var across := int(layer[1]) if ways == null else 0
		var step := seen_to * 2.0 / maxi(across, 1) if seen_to > 0.0 else float((made["CELLS"] as Array)[1])
		var mat := ShaderMaterial.new()
		mat.shader = made["SHADER"]
		mat.set_shader_parameter("verge", VERGE)
		for named: String in ground.told:
			mat.set_shader_parameter(named, ground.told[named])
		mat.set_shader_parameter("across", across)
		mat.set_shader_parameter("step_cm", step)
		mat.set_shader_parameter("out_to", seen_to if seen_to > 0.0 else float((made["CELLS"] as Array)[0]) * 0.5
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
		if ways != null:
			mat.set_shader_parameter("tracked", true)
			mat.set_shader_parameter("tracks", ImageTexture.create_from_image(ways.image))
			mat.set_shader_parameter("track_time", Vector2(ways.from, ways.rate))
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = layer[0]
		var copies := across * across if ways == null else ways.many
		many.instance_count = copies
		var one := PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0])
		var all := one.duplicate()
		while all.size() < copies * 12:
			all.append_array(all.duplicate())
		all.resize(copies * 12)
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

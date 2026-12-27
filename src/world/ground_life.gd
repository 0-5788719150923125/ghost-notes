extends Object
class_name GroundLife

## GroundLife - the small creatures of the ground a note keeps ([SmallAgent], a kind that flies no routine), about the ground what
## stands is on. A KIND THERE ARE FEW ENOUGH OF where the show's cameras look goes a way walked ahead of time over the place as it
## stands, to food and round what is in its way ([Foraging], [method trip]): the card only plays it. One there are too many of, or
## on ground not told of (a ribbon, a town's lanes), is a mesh or two drawn many times, which the card places in what each camera
## sees ([GroundEyes]), a creature or none to a cell of the ground, and moves in bursts (shaders/ground_ways.gdshaderinc), each
## in a circle clear of what stands: how far off the nearest solid is, is pictured for it where the cameras look ([class Room]).
## What
## one is, and how far out it is seen, is its maker's ([CritterBody], [SparkBody]: its `SHADER`, its `CELLS`, `drawn` and
## `paint`); a frame tells it the clock alone.
##
##   var ground := GroundLife.ground_of(stood)          # what stands, as [method DistributedPart.built] answers it
##   root.add_child(ground.holds)
##   var trip := GroundLife.trip(stood, body, values, shots, length)     # null: on ground not told of
##   GroundLife.put(ground, body, values, proportions)  # -> the nodes whose materials are told `clock`
##   GroundLife.put(ground, body, values, proportions, trip.walked())    # ...their ways walked (`walked` is a worker's)
##   GroundLife.put(ground, body, values, proportions, null, trip.room())   # ...`crowded`: too many to walk (a worker's too)
##
## The ground is a painted land, level or bent onto a [Ribbon] (placed over the level ground it was bent from, where each camera
## is over it: [GroundEyes]), or the top of the slab a city with no land stands on ([SlabGround]); none on a land with no paint.
## Which of it one lives on is its value `keeps` ([constant KEEPS]), read from the pictures the ground has: off the lanes by their
## verge and off what stands, or along the lanes; dry, always.
##
## EACH SIZE OF THING HAS ITS OWN DISTANCES (`shy`, `seen_to`): a camera drawing out from a grain of dirt passes germs, then what
## eats them, then a mite, then beetles. NONE GROWS, SHRINKS OR COMES FROM NOWHERE: one walked comes into the picture past its
## edge, no nearer the camera than its kind is shy ([LookedAt]), and is there until it is too small to be made out ([constant
## LookedAt.FAR]); one the card places is there all along.
##
## Trap: every copy's own place is the same one, so a node's box is the whole ground's and it is never culled.
##
## Test: tests/world/small_life_check.gd, tests/world/slab_ground_unit.gd.

## The ground one may live on, as its shader counts them.
## How much nearer each finer grid of a crowded kind reaches ([method grids]), the nearest any does (its lengths), and what tells
## their numbers apart.
const GRID_FINER := 2.6
const GRID_NEAREST := 100.0
const GRID_SALT := 7411
const KEEPS := ["off the lanes", "the lanes", "anywhere"]
## How far from a lane's edge they keep where nothing tells how wide its footway is (cm).
const VERGE := 1.0
## How near the ground a camera sees any of them (m): the farthest a maker's cells reach.
const NEAR := 1.8
## What the land's own material is told that this is told too.
const SHARED := ["steep", "wet", "lanes", "lanes_rect", "lanes_far", "lanes_far_rect", "cover", "cover_rect", "cover_near",
	"cover_near_rect", "show_state"]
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
	for k: String in ["lanes", "cover", "cover_near"]:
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
	var crowded := false               # too many to walk: placed by their shader, in the room there is
	var opened := false                # whether the ways were opened, not walked
	## Where ways are kept, and the code that walks them.
	static var KEPT := KeptStages.new("user://cache/walks", "walks")
	static var WALKED_BY := CodeStamp.new("res://src/world/foraging.gd", ["Footprints", "LookedAt"], ["Registry", "Files"])

	## How far off what stands is, where the cameras look; null where nothing does.
	func room() -> Room:
		var box := Rect2()
		for s in seen:
			var look := Rect2(s.x - s.z, s.y - s.z, s.z * 2.0, s.z * 2.0)
			box = look if box.size == Vector2.ZERO else box.merge(look)
		_ground()
		_solids()
		return Room.of(ask.solid, box, ask.long) if not ask.solid.at.is_empty() else null

	## Everyone's way; null where the ground seen has none on it. Opened where it was walked before from the same ([method key]),
	## and with [param keeps] kept once it is walked ([method KeptStages.writable], the app's thread's to ask).
	func walked(keeps := false) -> Foraging.Ways:
		_ground()
		# (one that comes by the eye may have none of its kind on the ground)
		if ask.many < 1 and (ask.visits <= 0.0 or ask.flies <= 0.0):
			return null
		_solids()
		if land != null:
			ask.height = land.height_at
			if level > -INF:
				ask.dry = func(x: float, z: float) -> bool: return land.height_at(x, z) > level + 0.6
		var from := key()
		var before: Variant = KEPT.open(from) if not from.is_empty() else null
		if before is Dictionary:
			opened = true
			return Foraging.Ways.again(before)
		var out := Foraging.walked(ask)
		if keeps and out != null and not from.is_empty():
			KEPT.write(from, out.plain())
			KEPT.prune(KEPT.most)
		return out

	## What it is walked from, in a word, once the ground and what stands on it are told: all [Foraging] is asked, the eye at
	## every moment, how high the ground lies all over it, and the code that walks it. "" where that cannot be told.
	func key() -> String:
		var code := WALKED_BY.now()
		if code.is_empty():
			return ""
		var said: Array = [code, level]
		for p in ask.get_property_list():
			var v: Variant = ask.get(p["name"])
			if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not v is Object and not v is Callable:
				said.append([p["name"], v])
		var solid := ask.solid
		said.append([solid.at, solid.half, solid.turn, solid.low, solid.high] if solid != null else [])
		var eyes := ask.eyes
		said.append([eyes.times, eyes.eyes, eyes.wide, eyes.cuts] if eyes != null else [])
		if land != null:
			var high := PackedFloat32Array()
			for mid in ask.ground:
				for i in 25:
					var at := mid + (Vector2(i % 5, i / 5) - Vector2(2.0, 2.0)) * ask.side * 0.25
					high.append(land.height_at(at.x, at.y))
			said.append(high)
		return KeptStages.digest(said)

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


## How far off the nearest solid is from each place of some ground, as a picture (cm, a pixel's width less than it is, so what is
## read between two pixels is never too much).
class Room:
	extends RefCounted
	## Its pixels along a side at the most, how many to a creature's length where they suffice, and how far off it tells
	## (lengths).
	const PX := 1024
	const FINE := 4.0
	const TELLS := 7.0
	var image: Image = null
	var rect := Rect2()                # cm

	static func of(solid: Footprints, over: Rect2, long: float) -> Room:
		var out := Room.new()
		var side := maxf(over.size.x, over.size.y)
		var px := maxf(side / PX, long / FINE)
		var n := clampi(ceili(side / px), 1, PX)
		var tells := long * TELLS
		out.rect = Rect2(over.get_center() - Vector2.ONE * n * px * 0.5, Vector2.ONE * n * px)
		var far := PackedFloat32Array()
		far.resize(n * n)
		far.fill(tells)
		for i in solid.at.size():
			var c := solid.turn[i].abs()
			var h := solid.half[i]
			var reach := Vector2(h.x * c.x + h.y * c.y, h.x * c.y + h.y * c.x) + Vector2.ONE * tells
			var a := Vector2i(((solid.at[i] - reach - out.rect.position) / px).floor()).clampi(0, n)
			var b := Vector2i(((solid.at[i] + reach - out.rect.position) / px).ceil()).clampi(0, n)
			for y in range(a.y, b.y):
				for x in range(a.x, b.x):
					var k := y * n + x
					if far[k] > -px:
						far[k] = minf(far[k], solid.off(i, out.rect.position + Vector2(x + 0.5, y + 0.5) * px).z - px)
		out.image = Image.create_from_data(n, n, false, Image.FORMAT_RF, far.to_byte_array())
		out.image.convert(Image.FORMAT_RH)
		return out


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
## [param shots] look in its [param length] s ([member Trip.crowded] where they are too many to walk, or keep off lanes); null
## where the ground is not one told of.
## The app's thread's.
static func trip(stood: Dictionary, body: GDScript, values: Dictionary, shots: ShownShots, length: float) -> Trip:
	var land := stood.get("landform") as Landform
	if shots == null or length <= 0.0 or body != CritterBody or stood.get("ribbon") != null or not stood.has("placed") \
			or (land == null and (stood.get("slab", {}) as Dictionary).is_empty()):
		return null
	var by_lanes := String(values["keeps"]) != KEEPS[2] and not (stood.get("lanes", []) as Array).is_empty()
	if by_lanes and String(values["keeps"]) == KEEPS[1]:
		return null
	var out := Trip.new()
	out.crowded = by_lanes
	var ask := out.ask
	ask.long = float(values["length"])
	ask.pace = float(values["speed"])
	ask.rest = float(values["rest"])
	ask.flies = float(values.get("flies", 0.0))
	ask.soft = clampf(float(values.get("soft", 0.0)), 0.0, 1.0)
	ask.seed = int(values.get("seed", 1))
	out.land = land
	out.placed = stood["placed"]
	for k in String(values.get("seeks", "")).split(",", false):
		out.seeks.append(k.strip_edges())
	if land != null and land.spec.has("water"):
		out.level = float((land.spec["water"] as Dictionary)["level"])
	out.most = float(values["many"]) * float(values["out"])
	var own := float(values.get("seen_to", 0.0))
	if own <= 0.0:
		own = float(CritterBody.CELLS[0]) * float(CritterBody.CELLS[1]) * 0.5
	var seen_to := maxf(own, ask.long * LookedAt.FAR)
	var walks_to := own if float(values.get("seen_to", 0.0)) <= 0.0 else seen_to
	var shy := float(values.get("shy", 0.0))
	ask.shy = shy
	ask.out_to = seen_to
	ask.visits = float(values.get("visits", 0.0))
	var close := float(values.get("close", 0.0))
	if close > 0.0:
		ask.by_size = Vector2(close * 0.6, close)
	ask.kicks = String(values.get("comes_in", "")) == "kicks"
	ask.by_depth = clampf(float(values.get("depth", 0.0)), 0.0, 0.95)
	ask.first_at = float(values.get("first_at", 0.0))
	ask.eyes = LookedAt.of(shots, length)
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
		r = minf(r, walks_to)
		ground = maxf(ground, pow(minf(r, own), 2.0) * PI)
		out.seen.append(Vector4(hit.x * 100.0, hit.z * 100.0, r, t))
		ask.from = minf(ask.from, t - BEFORE)
		ask.to = maxf(ask.to, t + every + BEFORE)
	if out.seen.is_empty():
		return null if by_lanes else out
	ask.from = maxf(ask.from, 0.0)
	var there := out.most * ground * 0.0001
	if there > Foraging.MOST * TOO_MANY:
		print("ghost: %s placed by its shader: %d on the ground seen at once" % [String(values.get("name", "a kind")), there])
		out.crowded = true
	return out


## The creatures [param body] (a maker, [constant SmallAgent.MAKERS]) makes of [param values] in [param proportions], put about
## [param ground]: the nodes it now holds, whose materials a frame tells `clock`. [param ways]: where each goes ([method trip]),
## null where the card is to place them, in the [param room] there is where that is known.
static func put(ground: Ground, body: GDScript, values: Dictionary, proportions: Dictionary, ways: Foraging.Ways = null,
		room: Room = null) -> Array[MultiMeshInstance3D]:
	var made := body.get_script_constant_map()
	# (one that says how far off it is seen has its cells as wide as that takes: a microbe's a hair across, a beetle's a hand)
	var seen_to := seen_to_of(values) if ways == null else ways.out_to
	if seen_to > 0.0 and ground.holds.squares > 0:
		ground.holds.reach = maxf(ground.holds.reach, seen_to * 0.01)
	var out: Array[MultiMeshInstance3D] = []
	var layers: Array = []
	# (the room is not told the shader: a crowd placed by it left none on the ground)
	var clear: ImageTexture = null
	var widest := 0.0                  # how far any of it reaches from its middle (its lengths)
	for layer: Array in body.call(&"drawn", values, proportions):
		var fills := (layer[0] as Mesh).get_aabb()
		widest = maxf(widest, maxf(fills.end.z, -fills.position.z))
		if ways != null or seen_to <= 0.0:
			layers.append([layer[0], layer[1], seen_to, 1.0, 0])
			continue
		var laid := grids(values, seen_to, int(layer[1]))
		for i in laid.size():
			layers.append([layer[0], layer[1], laid[i].x, laid[i].y, i])
	for layer: Array in layers:
		var across := int(layer[1]) if ways == null else 0
		var reach := float(layer[2])
		var step := reach * 2.0 / maxi(across, 1) if reach > 0.0 else float((made["CELLS"] as Array)[1])
		var mat := ShaderMaterial.new()
		mat.shader = made["SHADER"]
		mat.set_shader_parameter("verge", VERGE)
		for named: String in ground.told:
			mat.set_shader_parameter(named, ground.told[named])
		mat.set_shader_parameter("across", across)
		mat.set_shader_parameter("step_cm", step)
		mat.set_shader_parameter("out_to", reach if reach > 0.0 else float((made["CELLS"] as Array)[0]) * 0.5
			* step)
		mat.set_shader_parameter("salt", (int(values.get("seed", 1)) + int(layer[4]) * GRID_SALT) % 1000000 + 1)
		mat.set_shader_parameter("share", share(values, step) if reach <= 0.0 or ways != null else float(layer[3]))
		mat.set_shader_parameter("keeps", maxi(KEEPS.find(String(values["keeps"])), 0))
		mat.set_shader_parameter("meets", float(values.get("meets", 0.0)))
		mat.set_shader_parameter("long_cm", float(values["length"]))
		mat.set_shader_parameter("pace", float(values["speed"]))
		mat.set_shader_parameter("rest", float(values["rest"]))
		mat.set_shader_parameter("out_share", float(values["out"]))
		body.call(&"paint", mat, values, proportions)
		mat.set_shader_parameter("flows", clampf(float(values.get("soft", 0.0)), 0.0, 1.0))
		if clear != null:
			mat.set_shader_parameter("clear_room", clear)
			mat.set_shader_parameter("clear_rect", Vector4(room.rect.position.x, room.rect.position.y, room.rect.size.x,
				room.rect.size.y))
			mat.set_shader_parameter("reaches", widest)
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


## How far off (cm) one of [param values] is seen that says so: until it is too small to be made out, or as far as it says; 0 for
## one that is seen near the ground alone.
static func seen_to_of(values: Dictionary) -> float:
	var said := float(values.get("seen_to", 0.0))
	return maxf(said, float(values["length"]) * LookedAt.FAR) if said > 0.0 else 0.0


## The grids of [param across] cells a side a kind placed by its shader is laid out in, seen as far as [param seen_to] (cm): each
## how far it reaches and the share of its cells with one. A cell has one at the most, so where as many as its `many` do not fit
## in the first, a finer grid lies near the camera with the rest, and again, none reaching nearer than [constant GRID_NEAREST]
## lengths: there one would be large in the picture as its grid ends.
static func grids(values: Dictionary, seen_to: float, across: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var left := float(values["many"]) * 0.0001
	var reach := seen_to
	while left > 0.0 and (out.is_empty() or reach >= float(values["length"]) * GRID_NEAREST):
		var cell := pow(reach * 2.0 / maxi(across, 1), 2.0)
		var has := minf(left * cell, 1.0)
		out.append(Vector2(reach, has))
		if left * cell <= 1.0:
			break
		left -= has / cell
		reach /= GRID_FINER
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

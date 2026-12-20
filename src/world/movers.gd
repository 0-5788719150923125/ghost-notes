extends RefCounted
class_name Movers

## Movers - the copies of a distribution's row that go about: carts and people down the streets another row cut, boats down a
## river, birds round a tower, smoke up off a chimney, a mill's sails. A routine run on the row says how ([Routines], [constant
## SHAPES]); its layout says where each begins - `along` a row's streets or a course, or `rounds`, for what travels; any layout
## for what rises or turns where it stands.
##
## Drawn by instancing, every copy's place worked by its shader from the show's clock ([ShowState], shaders/mover.gdshaderinc): a
## thousand of them are one draw and cost a frame's script nothing, and a render, a scrub and the live show see one moment.
## What is long bends with its way. A copy come to the end of a street that is no ring goes out there and comes in again at its
## other end.
##
## Use: [method drawn] on a worker with the prop built, its faces ([method TieredProps.faces_of]), its copies, the row's ways.
##
## Test: tests/world/movers_unit.gd.

const SHADER := preload("res://shaders/mover.gdshader")
const SOFT := preload("res://shaders/mover_soft.gdshader")
const GHOST := preload("res://shaders/mover_ghost.gdshader")
const HOWS := {
	"travel": {"code": 0, "blurb": "Along the lines its layout is laid on (`along`, `rounds`), facing the way it goes."},
	"rise": {"code": 1, "blurb": "Up from where it stands, growing and thinning out, over and over: smoke, steam, spray."},
	"turn": {"code": 2, "blurb": "Round and round about its own middle, facing as it stands: a mill's sails, a wheel."},
}
## What a routine of each way of going says ([constant Routines.SCHEMA]).
const SHAPES := {
	"travel": {"type": "record", "fields": {
		"speed": {"type": "vec2", "length": true, "label": "Speed", "default": [0.8, 1.4],
			"blurb": "The least and most it goes in a second (m): a person 0.8, a cart 1.5, a boat 3, a bird 12."},
		"side": {"type": "vec2", "length": true, "label": "To its right", "default": [0.0, 0.0],
			"blurb": "How far to its right of the middle of its way it keeps, the least and the most (m): never past the edge of the street it goes down."},
		"lane": {"type": "centimeters", "label": "Lanes", "max": 20.0, "default": 0.0,
			"blurb": "How wide a lane is (m): each keeps to the middle of a lane of its own, as many as its road has room for (0: it keeps `side` instead)."},
		"park": {"type": "centimeters", "label": "Left to park in", "max": 20.0, "default": 0.0,
			"blurb": "How much is left clear along each side of the road for what stands there (m)."},
		"both": {"type": "toggle", "label": "Both ways", "default": true, "blurb": "Whether half of them go the other way."},
		"bob": {"type": "centimeters", "label": "Bobs", "max": 20.0, "default": 0.0,
			"blurb": "How far it rises and falls as it goes (m): a boat, a bird."},
		"flap": {"type": "number", "label": "Wingbeats", "min": 0.0, "max": 12.0, "default": 0.0,
			"blurb": "How often it beats its wings in a second, gliding now and then (0: it has none)."}}},
	"rise": {"type": "record", "fields": {
		"height": {"type": "centimeters", "label": "Height", "max": 400.0, "default": 7.0, "blurb": "How high it goes (m)."},
		"seconds": {"type": "number", "label": "Takes", "min": 0.5, "max": 120.0, "default": 9.0,
			"blurb": "How many seconds it takes to get there."},
		"grow": {"type": "number", "label": "Grows", "min": 0.1, "max": 12.0, "default": 3.0,
			"blurb": "How many times as large it ends."},
		"drift": {"type": "vec2", "length": true, "label": "Drifts", "default": [3.0, 1.0],
			"blurb": "How far the wind has carried it by then, across and toward the viewer (m)."}}},
	"turn": {"type": "record", "fields": {
		"rate": {"type": "number", "label": "Turns a minute", "min": -600.0, "max": 600.0, "default": 6.0,
			"blurb": "How many turns it makes in a minute, below 0 the other way."}}}}
## How far apart the places of a way are handed (m), the picture's width that holds them, and the most of them.
const PACE := 0.03
const ROW := 2048
const PLACES_MOST := ROW * 1024
## How many triangles a row that goes about may draw altogether, and one copy of it at the most: a few carts are drawn whole, a
## thousand birds plainly.
const FACES_ALL := 400000
const FACES_MOST := 8000
## ...and the fewest a figure walking in a crowd is drawn with.
const WALKER_LEAST := 1400


## What is wrong with a row laid as [param lay] going as [param how] says (a key of [constant HOWS]), a line each.
static func problems(how: String, lay: Dictionary, at: String) -> PackedStringArray:
	var out := PackedStringArray()
	if how == "travel" and not ["along", "rounds"].has(String(lay.get("use", ""))):
		out.append("%s: what travels is laid `along` a row's streets or a course, or by `rounds`, not by `%s`" % [at,
			lay.get("use", "")])
	return out


## Ways [param ways] (cm; each [param up] cm over the ground) as their places one after another, [constant PACE] apart, on [param
## land] - over its water - or level where there is none: `{places, first, count, length, round}`, what each way's are from, how
## many, how long it is (m) and whether it comes back to where it began.
##
## A way on the ground is as high as the road there ([method Grades.bench]), each [param wide] cm wide, and goes over bridges and
## under hills as [param carried] says.
static func laid(ways: Array[PackedVector2Array], up: PackedFloat32Array, land: Landform, wide := PackedFloat32Array(),
		carried: Grades.Carried = null) -> Dictionary:
	var places := PackedVector3Array()
	var first := PackedInt32Array()
	var count := PackedInt32Array()
	var length := PackedFloat32Array()
	var round := PackedByteArray()
	var water := float((land.spec["water"] as Dictionary)["level"]) if land != null and land.spec.has("water") else -INF
	for k in ways.size():
		var way := ways[k]
		var closed := way.size() > 3 and way[0].distance_to(way[way.size() - 1]) < 0.01
		var total := 0.0
		for i in way.size() - 1:
			total += way[i].distance_to(way[i + 1])
		var n := maxi(2, roundi(total * 0.01 / PACE) + 1)
		if places.size() + n > PLACES_MOST:
			n = 0
		first.append(places.size())
		count.append(n)
		length.append(float(n - 1) * PACE)
		round.append(1 if closed else 0)
		# (a loop in the air is level; a line on the ground lies on it)
		var air := k < up.size() and up.size() > 0
		var seg := 0
		var gone := 0.0
		for i in n:
			var want := total * float(i) / float(n - 1)
			while seg < way.size() - 2 and gone + way[seg].distance_to(way[seg + 1]) < want:
				gone += way[seg].distance_to(way[seg + 1])
				seg += 1
			var p := way[seg].lerp(way[seg + 1],
				clampf((want - gone) / maxf(way[seg].distance_to(way[seg + 1]), 0.0001), 0.0, 1.0))
			var y := up[k] if air else (maxf(Grades.bench(land, p, wide[k] * 0.5 if k < wide.size() else 0.0), water)
				if land != null else 0.0)
			if not air:
				var on := carried.level(p, (way[seg + 1] - way[seg]).normalized()) if carried != null else NAN
				y = on if not is_nan(on) else y
			places.append(Vector3(p.x, y, p.y) * 0.01)
	return {"places": places, "first": first, "count": count, "length": length, "round": round}


## The places of [method laid] as the picture a shader reads them from.
static func picture(places: PackedVector3Array) -> Image:
	var rows := maxi(1, ceili(float(places.size()) / float(ROW)))
	var data := PackedFloat32Array()
	data.resize(ROW * rows * 4)
	for i in places.size():
		data[i * 4] = places[i].x
		data[i * 4 + 1] = places[i].y
		data[i * 4 + 2] = places[i].z
	return Image.create_from_data(ROW, rows, false, Image.FORMAT_RGBAF, data.to_byte_array())


## The numbers a copy that travels is handed where others are handed where they stand: its size (times the prop's own), how far to
## its right it keeps, its speed and whether its way is a ring, how far over it it goes, the way's length, places and first, where
## it begins.
static func travelling(size: Vector3, side: float, speed: float, round: bool, lift: float, length: float, count: int, first: int,
		from: float) -> Transform3D:
	return Transform3D(Basis(size, Vector3(side, speed, 1.0 if round else 0.0), Vector3(lift, length, float(count))),
		Vector3(float(first), from, 0.0))


## Where a copy handed [param told] ([method travelling]) is at show time [param t] among [param places]: what the shader works.
static func place_at(told: Transform3D, places: PackedVector3Array, t: float) -> Vector3:
	var total := maxf(told.basis.z.y, 0.001)
	var d := fposmod(told.origin.y + told.basis.y.y * t, total)
	var f := clampf(d / PACE, 0.0, told.basis.z.z - 1.001)
	var i := int(told.origin.x) + int(f)
	return places[i].lerp(places[i + 1], f - floorf(f)) + Vector3.UP * told.basis.z.x


## Copies [param copies] of a prop whose faces are [param faces] and box [param box], moving as [param moves] says (a routine's
## numbers and what it `does`): along [param ways] ([method laid]'s answer and their [method picture]) where they travel. [param
## shadows] whether they cast them, [param far] (m; 0: a distance its size earns) past which they are not drawn. Its materials are
## its `mats` metadata. With a [param gait] they are figures walking, [param ghost] how much of a ghost each is.
static func drawn(faces: Dictionary, box: AABB, copies: InstancedProps.Copies, moves: Dictionary, ways: Dictionary, seed: int,
		shadows := true, far := 0.0, gait: LivingFigures.Gait = null, ghost := 0.0) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Moving"
	var how := String(moves["does"])
	var told := Schema.filled(moves, SHAPES[how]) as Dictionary
	if copies.count() == 0 or how == "travel" and (ways.get("count", PackedInt32Array()) as PackedInt32Array).is_empty():
		return holder
	var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var pivot := foot if how == "travel" else box.get_center()
	var shifted := faces.duplicate()
	var verts := PackedVector3Array()
	for v: Vector3 in faces["verts"]:
		verts.append(v - pivot)
	shifted["verts"] = verts
	var here := InstancedProps.Copies.new()
	here.parts = copies.parts
	here.tint = copies.tint
	here.glow = copies.glow
	here.own = copies.own
	here.lit = copies.lit
	var fills := AABB()
	if how == "travel":
		var first: PackedInt32Array = ways["first"]
		var count: PackedInt32Array = ways["count"]
		var length: PackedFloat32Array = ways["length"]
		var round: PackedByteArray = ways["round"]
		var wide: PackedFloat32Array = ways.get("wide", PackedFloat32Array())
		var speed: Vector2 = Layouts._v2(told, "speed", Vector2.ONE)
		var side: Vector2 = Layouts._v2(told, "side", Vector2.ZERO)
		for i in copies.count():
			var w := clampi(roundi(copies.on[i].x), 0, count.size() - 1)
			var b := copies.xforms[i].basis
			var size := Vector3(b.x.length(), b.y.length(), b.z.length())
			var dice := absi(hash([seed, copies.own[i], i]))
			var back := bool(told["both"]) and dice % 2 == 1
			# (all that go one way down one lane go at one pace, one behind another: none is run through)
			var right := lerpf(side.x, side.y, float(dice / 2 % 997) / 997.0)
			var lane := _num(told, "lane")
			var which := 0
			if lane > 0.0 and w < wide.size():
				which = dice / 2 % RoadStrips.lanes_in(wide[w], lane, _num(told, "park"))
				right = (float(which) + 0.5) * lane
			var pace := float(absi(hash([seed, w, back, which])) % 991) / 991.0
			if w < wide.size() and wide[w] > 0.0:
				right = minf(right, maxf(wide[w] * 0.5 - box.size.x * size.x * 50.0, 0.0))
			here.xforms.append(travelling(size if count[w] >= 2 else Vector3.ZERO,
				right * 0.01, lerpf(speed.x, speed.y, pace) * 0.01 * (-1.0 if back else 1.0), round[w] != 0,
				copies.lift[i] * 0.01, length[w], count[w], first[w], copies.on[i].y * length[w]))
		var places: PackedVector3Array = ways["places"]
		for i in range(0, places.size(), 7):
			fills = AABB(places[i], Vector3.ZERO) if i == 0 else fills.expand(places[i])
		fills = fills.grow(1.0)
	else:
		for i in copies.count():
			here.xforms.append(copies.xforms[i] * Transform3D(Basis.IDENTITY, pivot))
			var b := copies.xforms[i] * box
			fills = b if i == 0 else fills.merge(b)
		fills = fills.grow(_num(told, "height") * 0.01 + 0.2)
	var asked := copies.parts.keys().slice(0, TieredProps.PARTS_MOST)
	var mat := ShaderMaterial.new()
	mat.shader = SOFT if how == "rise" else GHOST if gait != null and ghost > 0.0 else SHADER
	if gait != null:
		mat.set_shader_parameter("gait", gait.picture)
		mat.set_shader_parameter("gait_frames", gait.frames)
		mat.set_shader_parameter("gait_goes", gait.goes)
		mat.set_shader_parameter("gait_tall", gait.tall)
		if ghost > 0.0:
			mat.set_shader_parameter("how_ghostly", ghost)
	mat.set_shader_parameter("how", int((HOWS[how] as Dictionary)["code"]))
	mat.set_shader_parameter("pace", PACE)
	mat.set_shader_parameter("bob", _num(told, "bob") * 0.01)
	mat.set_shader_parameter("flap", _num(told, "flap"))
	mat.set_shader_parameter("height", _num(told, "height") * 0.01)
	mat.set_shader_parameter("seconds", _num(told, "seconds"))
	mat.set_shader_parameter("grow", _num(told, "grow"))
	mat.set_shader_parameter("drift", Layouts._v2(told, "drift", Vector2.ZERO) * 0.01)
	mat.set_shader_parameter("rate", _num(told, "rate") / 60.0)
	var most := 0.0
	for x in copies.xforms:
		most = maxf(most,
			maxf(x.basis.x.length() * box.size.x, maxf(x.basis.y.length() * box.size.y, x.basis.z.length() * box.size.z)))
	mat.set_shader_parameter("far", far if far > 0.0
		else WorldTiers.distance(most * (_num(told, "grow") if how == "rise" else 1.0), SEEN, 38.0))
	if ways.has("picture"):
		mat.set_shader_parameter("ways", ways["picture"])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = not asked.is_empty()
	mm.mesh = gait.fewer(clampi(FACES_ALL / copies.count(), WALKER_LEAST, FACES_MOST)) if gait != null \
		else TieredProps.reduced(TieredProps.joined(shifted), clampi(FACES_ALL / copies.count(), TieredProps.PLAIN_MOST,
		FACES_MOST))
	mm.instance_count = here.count()
	mm.buffer = TieredProps.buffer(here, asked)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.custom_aabb = fills
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows and how != "rise" and ghost <= 0.0 \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mmi)
	var mats: Array[ShaderMaterial] = [mat]
	holder.set_meta("mats", mats)
	return holder


# A number its way of going has, else one that does nothing to it.
static func _num(told: Dictionary, k: String) -> float:
	return float(told.get(k, 1.0 if k in ["seconds", "grow"] else 0.0))


## The least of the frame's height a mover is seen at and still drawn.
const SEEN := 0.0016

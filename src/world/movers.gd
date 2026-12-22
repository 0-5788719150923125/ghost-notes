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
	"roost": {"code": 3, "blurb": "At rest where it stands, its wings folded; now and then all of one patch fly up together, wheel round and come down, each in its own time: birds on a roof, on a wire, in a field."},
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
		"passes": {"type": "toggle", "label": "Minds the others", "default": false,
			"blurb": "Whether each drives among the rest as people do ([Traffic]): its pace wandering, slowing behind whoever is slower (a member's `goes`), waiting there, and passing where the way is clear."},
		"edge": {"type": "toggle", "label": "From the edge", "default": false,
			"blurb": "Whether `side` is from the edge of the road and not from its middle, above 0 out beyond it: people on the pavement."},
		"both": {"type": "toggle", "label": "Both ways", "default": true, "blurb": "Whether half of them go the other way."},
		"bob": {"type": "centimeters", "label": "Bobs", "max": 20.0, "default": 0.0,
			"blurb": "How far it rises and falls as it goes (m): a boat, a bird."},
		"flap": {"type": "number", "label": "Wingbeats", "min": 0.0, "max": 12.0, "default": 0.0,
			"blurb": "How often it beats its wings in a second, gliding now and then (0: it has none)."}}},
	"rise": {"type": "record", "fields": {
		"height": {"type": "centimeters", "label": "Height", "min": -400.0, "max": 400.0, "default": 7.0,
			"blurb": "How high it goes (m), below 0 how far it falls: the spray of a waterfall."},
		"seconds": {"type": "number", "label": "Takes", "min": 0.5, "max": 120.0, "default": 9.0,
			"blurb": "How many seconds it takes to get there."},
		"grow": {"type": "number", "label": "Grows", "min": 0.1, "max": 12.0, "default": 3.0,
			"blurb": "How many times as large it ends."},
		"drift": {"type": "vec2", "length": true, "label": "Drifts", "default": [3.0, 1.0],
			"blurb": "How far the wind has carried it by then, across and toward the viewer (m)."}}},
	"roost": {"type": "record", "fields": {
		"patch": {"type": "centimeters", "label": "Patch", "min": 0.5, "max": 400.0, "default": 60.0,
			"blurb": "How wide the ground is whose birds go up together (m)."},
		"every": {"type": "number", "label": "Every", "min": 6.0, "max": 600.0, "default": 45.0,
			"blurb": "About how long from one time a patch flies up to the next (seconds)."},
		"aloft": {"type": "number", "label": "Aloft", "min": 3.0, "max": 60.0, "default": 15.0,
			"blurb": "How long the last of them are up (seconds): the first are down after little more than half of it."},
		"height": {"type": "centimeters", "label": "Height", "min": 0.1, "max": 400.0, "default": 18.0,
			"blurb": "How high over where they sat they go (m)."},
		"wheel": {"type": "centimeters", "label": "Wheels", "min": 0.1, "max": 400.0, "default": 20.0,
			"blurb": "How far from the middle of its round the flock wheels (m)."},
		"spread": {"type": "centimeters", "label": "Spread", "min": 0.05, "max": 200.0, "default": 7.0,
			"blurb": "How far from one another they keep in the air: half as wide as the flock is then (m)."},
		"flap": {"type": "number", "label": "Wingbeats", "min": 0.5, "max": 12.0, "default": 5.0,
			"blurb": "How often each beats its wings in a second."},
		"pecks": {"type": "fraction", "label": "Pecks", "default": 0.0,
			"blurb": "How many of those at rest are pecking about, as in a field; the rest sit and look round."}}},
	"turn": {"type": "record", "fields": {
		"rate": {"type": "number", "label": "Turns a minute", "min": -600.0, "max": 600.0, "default": 6.0,
			"blurb": "How many turns it makes in a minute, below 0 the other way."}}}}
## Who walks beside another ([method peopled]): how far to the side of them and how far ahead (m, times how many are between).
const BESIDE := Vector2(0.72, 0.14)
## ...and how far out of step with them, of a cycle.
const OUT_OF_STEP := 0.21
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
## its right it keeps (of one with a line: past where the line has it), its speed and whether its way is a ring, how far over it
## it goes, the way's length, places and first, where it begins - and, of one that minds the others, its line of their picture
## ([method among]).
static func travelling(size: Vector3, side: float, speed: float, round: bool, lift: float, length: float, count: int, first: int,
		from: float, line := -1) -> Transform3D:
	return Transform3D(Basis(size, Vector3(side, speed, 1.0 if round else 0.0), Vector3(lift, length, float(count))),
		Vector3(float(first), from, float(line + 1)))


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
## its `mats` metadata. With a [param gait] they are figures walking, [param ghost] how much of a ghost each is. [param others]:
## how each goes among the rest of its row ([method among]), `lines` its own copies'. [param beside] draws who goes beside each of
## them instead: how far to its left and ahead (m, of one its own size) and what share have such company.
static func drawn(faces: Dictionary, box: AABB, copies: InstancedProps.Copies, moves: Dictionary, ways: Dictionary, seed: int,
		shadows := true, far := 0.0, gait: LivingFigures.Gait = null, ghost := 0.0, others := {},
		beside := Vector3.ZERO) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Moving"
	var how := String(moves["does"])
	var told := Schema.filled(moves, SHAPES[how]) as Dictionary
	if copies.count() == 0 or how == "travel" and (ways.get("count", PackedInt32Array()) as PackedInt32Array).is_empty():
		return holder
	var pivot := foot_of(box) if how in ["travel", "roost"] else box.get_center()
	var shifted := faces.duplicate()
	var verts := PackedVector3Array()
	for v: Vector3 in faces["verts"]:
		verts.append(v - pivot)
	shifted["verts"] = verts
	var here := InstancedProps.Copies.new()
	here.parts = copies.parts
	here.tint = copies.tint
	here.glow = copies.glow
	here.own = copies.own.duplicate()
	here.lit = copies.lit
	var fills := AABB()
	if how == "travel":
		here.xforms = going(copies, box, told, ways, seed, others.get("lines", []), beside)
		var places: PackedVector3Array = ways["places"]
		for i in range(0, places.size(), 7):
			fills = AABB(places[i], Vector3.ZERO) if i == 0 else fills.expand(places[i])
		fills = fills.grow(1.0)
	else:
		for i in copies.count():
			here.xforms.append(copies.xforms[i] * Transform3D(Basis.IDENTITY, pivot))
			var b := copies.xforms[i] * box
			fills = b if i == 0 else fills.merge(b)
		fills = fills.grow((absf(_num(told, "height")) + _num(told, "wheel") * 2.0 + _num(told, "spread")) * 0.01 + 0.2)
	var asked := copies.parts.keys().slice(0, TieredProps.PARTS_MOST)
	var mat := ShaderMaterial.new()
	mat.shader = SOFT if how == "rise" else GHOST if gait != null and ghost > 0.0 else SHADER
	if gait != null:
		mat.set_shader_parameter("gait", gait.picture)
		mat.set_shader_parameter("gait_frames", gait.frames)
		mat.set_shader_parameter("gait_goes", gait.goes)
		mat.set_shader_parameter("gait_tall", gait.tall)
		mat.set_shader_parameter("gait_from", 0.0 if beside == Vector3.ZERO else OUT_OF_STEP * (1.0 + beside.x / BESIDE.x))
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
	if how == "roost":
		mat.set_shader_parameter("patch_wide", _num(told, "patch") * 0.01)
		mat.set_shader_parameter("every", _num(told, "every"))
		mat.set_shader_parameter("aloft", _num(told, "aloft"))
		mat.set_shader_parameter("wheel", _num(told, "wheel") * 0.01)
		mat.set_shader_parameter("spread", _num(told, "spread") * 0.01)
		mat.set_shader_parameter("pecks", _num(told, "pecks"))
		mat.set_shader_parameter("half_span", box.size.x * 0.5)
	var most := 0.0
	for x in copies.xforms:
		most = maxf(most,
			maxf(x.basis.x.length() * box.size.x, maxf(x.basis.y.length() * box.size.y, x.basis.z.length() * box.size.z)))
	mat.set_shader_parameter("far", far if far > 0.0
		else WorldTiers.distance(most * (_num(told, "grow") if how == "rise" else 1.0), SEEN, 38.0))
	if ways.has("picture"):
		mat.set_shader_parameter("ways", ways["picture"])
	if others.has("picture"):
		mat.set_shader_parameter("others", others["picture"])
		mat.set_shader_parameter("others_every", Traffic.EVERY)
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


## The numbers each of [param copies] of a prop whose box is [param box] is handed ([method travelling]), going as [param told]
## says along [param ways]; [param lines] are theirs among the others, [param beside] as in [method drawn].
static func going(copies: InstancedProps.Copies, box: AABB, told: Dictionary, ways: Dictionary, seed: int, lines: Array,
		beside := Vector3.ZERO) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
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
		if i < lines.size():
			var g: Traffic.Goer = lines[i][1]
			var big := Vector3(b.x.length(), b.y.length(), b.z.length()) if int(lines[i][0]) >= 0 and count[w] >= 2 \
				else Vector3.ZERO
			var at := copies.on[i].y * length[w]
			var off := 0.0
			if beside != Vector3.ZERO:
				if float(g.seed / 7 % 983) / 983.0 >= beside.z:
					big = Vector3.ZERO
				off = -beside.x * b.y.length()
				at += beside.y * b.y.length() * g.dir
			out.append(travelling(big, off, g.pace * g.dir * 0.01, round[w] != 0, copies.lift[i] * 0.01, length[w],
				count[w], first[w], at, int(lines[i][0])))
			continue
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
			right = wide[w] * 0.5 + right if bool(told["edge"]) \
				else minf(right, maxf(wide[w] * 0.5 - box.size.x * size.x * 50.0, 0.0))
		var from := copies.on[i].y * length[w]
		var alone := false
		if beside != Vector3.ZERO:
			alone = float(dice / 7 % 983) / 983.0 >= beside.z
			right -= beside.x * size.y * 100.0
			from += beside.y * size.y * (-1.0 if back else 1.0)
		out.append(travelling(size if count[w] >= 2 and not alone else Vector3.ZERO,
			right * 0.01, lerpf(speed.x, speed.y, pace) * 0.01 * (-1.0 if back else 1.0), round[w] != 0,
			copies.lift[i] * 0.01, length[w], count[w], first[w], from))
	return out


## Who walks beside the figures of [param lead] ([method drawn] of the row's own, with the same [param copies], [param moves],
## [param ways] and [param others]), put under it: a drawing of each of `with` in the row's [param acts], as many as `company`
## says.
static func peopled(lead: Node3D, faces: Dictionary, box: AABB, copies: InstancedProps.Copies, moves: Dictionary,
	ways: Dictionary,
		seed: int, shadows: bool, far: float, acts: Dictionary, others := {}) -> void:
	var told: Dictionary = Schema.filled(acts, LivingFigures.SCHEMA)
	var mats: Array[ShaderMaterial] = []
	mats.assign(lead.get_meta("mats", []) as Array)
	for k in (told["with"] as Array).size():
		var gait := LivingFigures.gait(String(told["with"][k]))
		if gait == null:
			continue
		var off := BESIDE * float(k + 1)
		var one := drawn(faces, box, copies, moves, ways, seed, shadows, far, gait, float(told["ghost"]), others,
			Vector3(off.x, off.y, float(told["company"])))
		mats.append_array(one.get_meta("mats", []) as Array)
		lead.add_child(one)
	lead.set_meta("mats", mats)


## The middle of the foot of a prop whose box is [param box]: what goes along a way is carried by it.
static func foot_of(box: AABB) -> Vector3:
	return Vector3(box.get_center().x, box.position.y, box.get_center().z)


## How the copies of a row [param p] that mind one another, or are steered, go ([Traffic]), all its members together: `{picture,
## by}`, the picture of it and, a built member, each copy's line of that and its [Traffic.Goer] (a line below 0: the road has no
## room for it). [param moves] its routine's numbers, [param ways] its ways ([method laid]), [param boxes] each member's box,
## [param goes] how fast each thing goes beside the routine's speed. {} where it goes by itself. A row alone: [method among_all]
## works every row on the same streets together.
static func among(p: Distribution.Placed, moves: Dictionary, ways: Dictionary, boxes: Dictionary, goes: Dictionary,
	seed: int) -> Dictionary:
	return among_all([{"key": "", "placed": p, "moves": moves, "ways": ways, "boxes": boxes, "goes": goes, "seed": seed}],
		seed).get("", {})


## [method among] for each row of [param rows] (`{key, placed, moves, ways, boxes, goes, seed}`), worked together: every way two
## rows go down - the same line of points, either way along it - is one way, so what goes down it in one row minds what goes
## down it in another, a walker over the middle of the street the cars coming at it. `{key: {picture, by}}`, a row going by
## itself left out; [param seed] draws them together.
static func among_all(rows: Array, seed: int) -> Dictionary:
	var all: Array[Traffic.Goer] = []
	var lengths := PackedFloat32Array()
	var canon := {}
	var mine := {}
	# (each goer's own way, direction and start, given back once worked: its row draws it along its own ways)
	var own: Array[Vector3] = []
	for row: Dictionary in rows:
		var p: Distribution.Placed = row["placed"]
		var got := _goers(p, row["moves"], row["ways"], row["boxes"], row["goes"], int(row["seed"]))
		if got.is_empty():
			continue
		var length: PackedFloat32Array = (row["ways"] as Dictionary)["length"]
		# each of its ways as the one way all rows share, and whether it runs the other way along it
		var as_one := PackedInt32Array()
		var turned := PackedByteArray()
		for w in length.size():
			var line: PackedVector2Array = p.ways[w] if w < p.ways.size() else PackedVector2Array()
			var there := _way_key(line, false)
			var back := _way_key(line, true)
			if not line.is_empty() and canon.has(back) and not canon.has(there):
				as_one.append(int(canon[back]))
				turned.append(1)
				continue
			if line.is_empty() or not canon.has(there):
				canon[there if not line.is_empty() else "%s %d" % [String(row["key"]), w]] = lengths.size()
				lengths.append(length[w] * 100.0)
				as_one.append(lengths.size() - 1)
			else:
				as_one.append(int(canon[there]))
			turned.append(0)
		var by: Dictionary = got[1]
		var lines := {}
		for vk: String in by:
			var each: Array = []
			for pair: Array in by[vk]:
				var g: Traffic.Goer = pair[1]
				var at := -1
				if int(pair[0]) >= 0 and all.size() < Traffic.MOST:
					var w := g.way
					own.append(Vector3(g.way, g.dir, g.from))
					g.way = as_one[w]
					if turned[w] == 1:
						g.dir = -g.dir
						g.from = length[w] * 100.0 - g.from
					at = all.size()
					all.append(g)
				each.append([at, g])
			lines[vk] = each
		mine[String(row["key"])] = lines
	if all.is_empty():
		return {}
	Traffic.work(all, lengths, seed)
	for k in all.size():
		all[k].way = int(own[k].x)
		all[k].dir = own[k].y
		all[k].from = own[k].z
	var image := Traffic.picture(all)
	var picture := ImageTexture.create_from_image(image)
	MadeOf.tell(picture, image)
	var out := {}
	for key: String in mine:
		out[key] = {"picture": picture, "by": mine[key]}
	return out


# A way's line as a key: its ends and how many points, taken from the end it is gone down from or ([param back]) the other.
static func _way_key(line: PackedVector2Array, back: bool) -> String:
	if line.is_empty():
		return ""
	var a := line[line.size() - 1 if back else 0].snappedf(0.01)
	var b := line[0 if back else line.size() - 1].snappedf(0.01)
	return "%s %s %d" % [a, b, line.size()]


# The goers of row [param p] ([method among]'s numbers): `[all, by]`, each member's `[line in all or -1, goer]`; [] where it goes
# by itself.
static func _goers(p: Distribution.Placed, moves: Dictionary, ways: Dictionary, boxes: Dictionary, goes: Dictionary,
	seed: int) -> Array:
	var minds := bool(moves.get("passes", false))
	if String(moves["does"]) != "travel" or not minds and not moves.has("steers"):
		return []
	var steers := {}
	if moves.has("steers"):
		steers = (moves["steers"] as Dictionary).duplicate()
		steers["ahead"] = Layouts._v2(steers, "ahead", Vector2(18.0, 45.0))
	var told := Schema.filled(moves, SHAPES["travel"]) as Dictionary
	var length: PackedFloat32Array = ways["length"]
	var wide: PackedFloat32Array = ways.get("wide", PackedFloat32Array())
	var speed := Layouts._v2(told, "speed", Vector2.ONE)
	var side := Layouts._v2(told, "side", Vector2.ZERO)
	var lane := _num(told, "lane")
	var park := _num(told, "park")
	var all: Array[Traffic.Goer] = []
	var by := {}
	for vk: String in p.copies:
		var copies: InstancedProps.Copies = p.copies[vk]
		var box: AABB = boxes[vk]
		var share := float(goes.get(vk.get_slice("#", 1), 1.0))
		var mine: Array = []
		for i in copies.count():
			var g := Traffic.Goer.new()
			var dice := absi(hash([seed, vk, copies.own[i], i]))
			var b := copies.xforms[i].basis
			g.way = clampi(roundi(copies.on[i].x), 0, length.size() - 1)
			g.dir = -1.0 if bool(told["both"]) and dice % 2 == 1 else 1.0
			g.from = copies.on[i].y * length[g.way] * 100.0
			g.pace = lerpf(speed.x, speed.y, float(dice / 2 % 991) / 991.0) * share
			g.half = box.size.x * b.x.length() * 50.0
			g.long = box.size.z * b.z.length() * 100.0
			g.seed = dice
			g.passes = share > 0.7
			g.minds = minds
			g.steers = steers
			g.keeps = lerpf(side.x, side.y, float(dice / 3 % 997) / 997.0)
			var room := wide[g.way] * 0.5 - park if g.way < wide.size() and wide[g.way] > 0.0 else INF
			if lane > 0.0 and is_finite(room):
				# (the lane by the edge is for those who are in no hurry, and most are not)
				var lanes := RoadStrips.lanes_in(wide[g.way], lane, park)
				g.keeps = (float(lanes - 1 if dice / 5 % 4 > 0 or not g.passes else 0) + 0.5) * lane
			if bool(told["edge"]) and g.way < wide.size() and wide[g.way] > 0.0:
				g.keeps += wide[g.way] * 0.5
			else:
				g.keeps = minf(g.keeps, room - g.half)
				g.outer = maxf(room - g.half, g.keeps)
			# (one as wide as the middle of the street is worked too, where the street has room for it: it minds and is minded)
			var fits := (g.keeps > g.half * 0.5 or not minds or room > g.half * 1.5) and all.size() < Traffic.MOST
			mine.append([all.size() if fits else -1, g])
			if fits:
				all.append(g)
		by[vk] = mine
	return [all, by]


static func _num(told: Dictionary, k: String) -> float:
	return float(told.get(k, 1.0 if k in ["seconds", "grow"] else 0.0))


## The least of the frame's height a mover is seen at and still drawn.
const SEEN := 0.0016

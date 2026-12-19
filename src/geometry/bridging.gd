extends RefCounted
class_name Bridging

## Bridging - how a bridge stands where a road goes over water ([Layouts] `crossing`): its deck meets the road at both ends, its
## feet go down to the bed, and it goes from bank to bank and a short way past each, never ending in water.
##
## [method across] walks the road itself out to both banks from where it meets the water; with no bank there, or nothing a road
## climbs by, no bridge stands. [method stood] shapes a prop to that: as long as the crossing, as wide as the road, as tall as
## from the bed to the road - so a shallow stream gets a low plain one.
##
## WHERE ONE BANK IS HIGHER it lies level at the higher one's height and steps go down from its other end, along the road, to
## where they meet the ground ([method levelled], [method flight]): its legs stand straight under a flat deck. It is slanted
## instead (its uprights upright) where its row asks for that, as what drives needs, and where steps would end in water, off the
## road, in a hill or too far on.
##
## WHERE A BANK IS STEEP it goes on to the top of it, where the ground is gentle enough for a road, however far over the water
## that is; where the road comes out of a hill there ([Grades]) it goes to the portal. With no such ground the road has nowhere to
## go on to, and none stands.
##
## What it needs to know of a prop is where its deck is: the prop says so (`bridge`, [constant SCHEMA]), or it is measured off its
## meshes ([method told_of]). Only a thing as long as the water is wide, as its law sizes it, is taken for a bridge ([method
## is_one]): a lamp or a post at a crossing stands as its law says.
##
## Pure, for a worker. Test: tests/world/bridging_unit.gd.

## What a prop made to be a bridge says of itself, as built (cm).
const SCHEMA := {"type": "record", "blurb": "Where the road goes over a thing that is a bridge.", "fields": {
	"deck": {"type": "centimeters", "min": 0.1, "max": 60.0, "required": true,
		"blurb": "how high the road's surface is at the bridge's two ends, over the lowest point of its feet"},
	"way": {"type": "centimeters", "min": 0.2, "max": 60.0, "default": 0.0,
		"blurb": "how wide the road over it is between its parapets (0: measured)"}}}
## How far past the water's edge the land is taken for dry (cm under it), how far apart the road is looked at, and the widest dry
## ground in mid-water it goes over without coming down.
const DRY := 0.4
const PACE := 0.5
const ISLE := 7.0
## How far past each bank it goes on (cm): at least, at most, and more the wider the water; it ends where the road is so far over
## it.
const PAST := Vector2(1.0, 6.0)
const PAST_SHARE := 0.08
const CLEAR := 1.2
## The longest there is (cm), and the steepest a road comes to one (its rise over its run).
const LONGEST := 400.0
## The top of a bank: ground that rises or falls no more than so much (its rise over its run) for so far along the road (cm), and
## how far from the water it is looked for.
const GENTLE := 0.45
const LEVEL := 4.0
const TOP := 60.0
## How near a portal the road passes to have come to it (cm).
const PORTAL := 2.0
const STEEP := 0.22
## How far its feet go into the bed and its deck lies over the road's own ground (cm); the least from foot to deck.
const IN_BED := 0.3
const OVER := 0.2
const LEAST := 0.9
## The least its banks differ for steps (cm), how far these run for each cm they go down, at most, and how high one is.
const UNEVEN := 0.25
const STEPS_RUN := 1.5
const STEPS_MOST := 16.0
const STEP := 0.4
## The key a variant's deck is told under beside its box: where its deck is, a share of its height, and how wide its way is, a
## share of its width; which is longer is asked of the box where `z` is over 0 (it said it is a bridge).
const TOLD := "deck:"


## A crossing: the road's two places past the banks (cm; y the road's level there), the water it goes over and the bed under it.
## Where it is levelled its steps are part of it, from the lower of the two up to its deck.
class Span:
	extends RefCounted
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var wide := 0.0
	var water := 0.0
	var bed := 0.0
	## The middle of the water, on the road.
	var over := Vector2.ZERO
	## How long its steps are at `from` and at `to` (cm), 0 none.
	var steps := Vector2.ZERO

	## The two ends of its deck.
	func deck() -> PackedVector3Array:
		if steps == Vector2.ZERO:
			return PackedVector3Array([from, to])
		var w := way()
		var up := maxf(from.y, to.y)
		return PackedVector3Array([Vector3(from.x + w.x * steps.x, up, from.z + w.y * steps.x),
			Vector3(to.x - w.x * steps.y, up, to.z - w.y * steps.y)])

	func long() -> float:
		return Vector2(to.x - from.x, to.z - from.z).length()

	func middle() -> Vector2:
		return Vector2(from.x + to.x, from.z + to.z) * 0.5

	func way() -> Vector2:
		return Vector2(to.x - from.x, to.z - from.z).normalized()

	## Whether [param other] goes over the same water beside it, or meets it.
	func beside(other: Span) -> bool:
		var got := Geometry2D.get_closest_points_between_segments(Vector2(from.x, from.z), Vector2(to.x, to.z),
			Vector2(other.from.x, other.from.z), Vector2(other.to.x, other.to.z))
		return got[0].distance_to(got[1]) < (wide + other.wide) * 0.6 + 1.0


## What a prop may say of itself, `{name, what}` each, for whoever designs one.
static func told_fields() -> Array:
	var out: Array = []
	for k: String in SCHEMA["fields"]:
		out.append({"name": k, "what": (SCHEMA["fields"][k] as Dictionary)["blurb"]})
	return out


## The crossing of the water in [param land] by the road [param line], [param wide] cm wide, at [param p] on it: null where the
## road does not come to both banks. Nothing is past [param strip], where it has an area. The road's ways under hills are [param
## bores].
static func across(line: PackedVector2Array, p: Vector2, wide: float, land: Landform, strip := Rect2(),
		bores: Array[PackedVector3Array] = []) -> Span:
	var at := 0
	var near := INF
	for i in line.size() - 1:
		var d := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]).distance_squared_to(p)
		if d < near:
			near = d
			at = i
	var back := _bank(line, at, -1, p, land, strip, bores)
	var on := _bank(line, at + 1, 1, p, land, strip, bores)
	if back.is_empty() or on.is_empty():
		return null
	var out := Span.new()
	out.wide = wide
	out.water = float(back[1]) + float(on[1])
	out.from = back[0]
	out.to = on[0]
	out.over = ((back[3] as Vector2) + (on[3] as Vector2)) * 0.5
	out.bed = minf(float(back[2]), float(on[2]))
	var long := out.long()
	if long < 0.5 or long > LONGEST or absf(out.to.y - out.from.y) > long * STEEP:
		return null
	return out


## Crossing [param span] of road [param line] made level, with steps down from its higher end's height to the ground past the
## other; as it is where its banks are as high, or steps find no place ([param strip], [param bores] as [method across] has them).
static func levelled(span: Span, line: PackedVector2Array, land: Landform, strip := Rect2(),
		bores: Array[PackedVector3Array] = []) -> void:
	var down := span.from.y - span.to.y
	if absf(down) < UNEVEN:
		return
	var low := span.to if down > 0.0 else span.from
	var up := maxf(span.from.y, span.to.y)
	var out := span.way() * signf(down)
	for bore in bores:
		for at: Vector3 in [bore[0], bore[bore.size() - 1]]:
			if Vector2(at.x - low.x, at.z - low.z).length() < PORTAL:
				return
	var gone := PACE
	while gone <= STEPS_MOST:
		var q := Vector2(low.x, low.z) + out * gone
		if strip.has_area() and not strip.has_point(q) or land.wet_at(q.x, q.y) > -DRY or _aside(line, q) > span.wide * 0.35:
			return
		var here := _level(q, land)
		if up - here.y <= gone / STEPS_RUN:
			if up - here.y < UNEVEN:
				return          # (the ground comes up to it by itself)
			if down > 0.0:
				span.to = here
				span.steps.y = gone
			else:
				span.from = here
				span.steps.x = gone
			return
		gone += PACE


static func _aside(line: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in line.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]).distance_squared_to(p))
	return sqrt(best)


## The steps of [param span], the highest first, each the middle of its top (cm); each is [method tread] long.
static func flight(span: Span) -> PackedVector3Array:
	var out := PackedVector3Array()
	var run := span.steps.x + span.steps.y
	if run <= 0.0:
		return out
	var ends := span.deck()
	var top := ends[1] if span.steps.y > 0.0 else ends[0]
	var foot := span.to if span.steps.y > 0.0 else span.from
	var n := _many(span)
	for k in n:
		var at := top.lerp(foot, (float(k) + 0.5) / float(n))
		at.y = lerpf(top.y, foot.y, float(k + 1) / float(n + 1))
		out.append(at)
	return out


static func tread(span: Span) -> float:
	return (span.steps.x + span.steps.y) / float(_many(span))


static func _many(span: Span) -> int:
	return maxi(ceili(absf(span.from.y - span.to.y) / STEP) - 1, 1)


static func _level(p: Vector2, land: Landform) -> Vector3:
	return Vector3(p.x, land.height_at(p.x, p.y) + OVER, p.y)


# The road followed from [param p] to its points from [param i] on, [param step] at a time: `[where the bridge ends, how far the
# water goes, the bed's lowest, the water's edge]`, [] where the road ends or the land does before the bank's top.
static func _bank(line: PackedVector2Array, i: int, step: int, p: Vector2, land: Landform, strip: Rect2,
		bores: Array[PackedVector3Array]) -> Array:
	var here := p
	var gone := 0.0
	var shore := 0.0
	var bed := land.height_at(p.x, p.y)
	var level := bed + land.wet_at(p.x, p.y)
	var dry := PackedVector2Array()        # the road from the water's edge on, PACE apart
	while i >= 0 and i < line.size() and gone < LONGEST + TOP:
		var was := here
		here = here.move_toward(line[i], PACE)
		if here == line[i]:
			i += step
		if here.distance_to(was) < PACE * 0.2:
			continue
		gone += here.distance_to(was)
		if strip.has_area() and not strip.has_point(here):
			break
		var mouth := _mouth(here, (here - was).normalized(), bores)
		if mouth != Vector3.INF:
			return [mouth, shore if not dry.is_empty() else gone, bed, dry[0] if not dry.is_empty() else here]
		var up := land.height_at(here.x, here.y)
		if level - up <= -DRY:
			if dry.is_empty():
				shore = gone
			dry.append(here)
		elif not dry.is_empty() and gone - shore > ISLE:
			break
		else:
			dry.clear()
			bed = minf(bed, up)
		if not dry.is_empty() and gone - shore > TOP + LEVEL:
			break
	var top := _top(dry, land)
	if top < 0:
		return []
	var end := dry[top]
	if top == 0:
		# (a low bank: a short way past it)
		for k in dry.size():
			var past := float(k) * PACE
			if past > PAST.x and (past > minf(PAST.x + shore * 2.0 * PAST_SHARE, PAST.y)
					or land.height_at(end.x, end.y) >= level + CLEAR):
				break
			end = dry[k]
	return [_level(end, land), shore, bed, dry[0]]


# The first of places [param dry] along a road from which it goes on over gentle ground; -1 with none.
static func _top(dry: PackedVector2Array, land: Landform) -> int:
	var ahead := roundi(LEVEL / PACE)
	var high := PackedFloat32Array()
	for q in dry:
		# (nothing of a road is among mountains)
		high.append(NAN if land.ranges != null and land.ranges.at(q.x, q.y) * land.own_at(q.x, q.y) > CLEAR
			else land.height_at(q.x, q.y))
	for i in dry.size() - ahead:
		var gentle := true
		for k in range(1, ahead + 1):
			gentle = gentle and absf(high[i + k] - high[i]) <= GENTLE * maxf(float(k) * PACE, 1.0)
		if gentle:
			return i
	return -1


# The portal a road at [param p] going [param dir] has come to; INF at none.
static func _mouth(p: Vector2, dir: Vector2, bores: Array[PackedVector3Array]) -> Vector3:
	for line in bores:
		for last: bool in [false, true]:
			var at := line[line.size() - 1] if last else line[0]
			if Vector2(at.x, at.z).distance_to(p) < PORTAL:
				var on := line[line.size() - 2] if last else line[1]
				if Vector2(on.x - at.x, on.z - at.z).normalized().dot(dir) > 0.6:
					return at
	return Vector3.INF


## What is told of a prop that may be a bridge, built in box [param box] (m) of meshes [param meshes] ([method
## InstancedProps.meshes_of]): `x` how high its deck is at its ends, a share of its height, `y` how wide its way, a share of its
## width, `z` 1 where the prop says it is a bridge ([param says], its `bridge`).
static func told_of(box: AABB, meshes: Array[Dictionary], says: Variant = null) -> Vector3:
	var size := box.size * 100.0
	var along := 0 if size.x > size.z else 2
	var side := 2 - along
	var out := Vector3(1.0, 1.0, 0.0)
	var said: Dictionary = {}
	if says is Dictionary and Schema.problems(says, SCHEMA, "bridge").is_empty():
		said = Schema.filled(says, SCHEMA)
		out.z = 1.0
	var tops := _tops(box, meshes, along)
	var middle := tops[tops.size() / 2]
	out.x = middle / maxf(size.y, 0.01)
	if not said.is_empty() and float(said["deck"]) < size.y * 1.02:
		out.x = float(said["deck"]) / maxf(size.y, 0.01)
	var n := 0
	while n < LOOKS and absf(tops[LOOKS + n + 1] - middle) < size.y * 0.05 and absf(tops[LOOKS - n - 1] - middle) < size.y * 0.05:
		n += 1
	out.y = (float(n) + 0.5) / (float(LOOKS) + 0.5)
	if not said.is_empty() and float(said["way"]) > 0.0:
		out.y = float(said["way"]) / maxf(size[side], 0.01)
	return Vector3(clampf(out.x, 0.1, 1.0), clampf(out.y, 0.4, 1.0), out.z)


## How many places to either side of its middle its ends are looked at.
const LOOKS := 8
const AT_END := 0.95

# How high its top is (cm over its foot) across both its ends, the higher of the two, from one side to the other.
static func _tops(box: AABB, meshes: Array[Dictionary], along: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(LOOKS * 2 + 1)
	var side := 2 - along
	var mid := box.get_center()
	for m in meshes:
		var xf: Transform3D = m["xform"]
		var v := MeshFaces.held(m["mesh"])
		for t in v.size() / 3:
			var a := xf * v[t * 3]
			var b := xf * v[t * 3 + 1]
			var c := xf * v[t * 3 + 2]
			for e: float in [-1.0, 1.0]:
				var s := mid[along] + e * box.size[along] * 0.5 * AT_END
				if s < minf(a[along], minf(b[along], c[along])) or s > maxf(a[along], maxf(b[along], c[along])):
					continue
				for k in out.size():
					var q := Vector3.ZERO
					q[along] = s
					q[side] = mid[side] + box.size[side] * 0.5 * float(k - LOOKS) / (float(LOOKS) + 0.5)
					q.y = box.end.y + 1.0
					var hit: Variant = Geometry3D.ray_intersects_triangle(q, Vector3.DOWN, a, b, c)
					if hit is Vector3:
						out[k] = maxf(out[k], ((hit as Vector3).y - box.position.y) * 100.0)
	return out


## Whether what its law sizes [param w] by [param d] (cm) is a bridge over [param water] cm of it, [param told] its deck ([method
## told_of]).
static func is_one(w: float, d: float, water: float, told: Vector3) -> bool:
	return told.z > 0.0 or maxf(w, d) >= water * 0.6 and maxf(w, d) > minf(w, d) * 1.2


## Where a prop in box [param box] (m) stands as the bridge of [param span], its deck as [param told]; its length is its own x
## where [param along_x], else its z.
static func stood(span: Span, box: AABB, told: Vector3, along_x: bool) -> Transform3D:
	var size := size_of(span, told)
	var way := span.way()
	var ahead := Vector3(way.x, 0.0, way.y)
	var right := Vector3.UP.cross(ahead)
	# (slanted along its way where its deck is: what is upright in it stays so)
	var ends := span.deck()
	var run := ahead * size.z + Vector3.UP * (ends[1].y - ends[0].y)
	var own := box.size * 100.0
	var basis := Basis()
	basis.y = Vector3.UP * size.y / maxf(own.y, 0.001)
	if along_x:
		basis.x = run / maxf(own.x, 0.001)
		basis.z = -right * size.x / maxf(own.z, 0.001)
	else:
		basis.x = right * size.x / maxf(own.x, 0.001)
		basis.z = run / maxf(own.z, 0.001)
	var deck := (ends[0] + ends[1]) * 0.5 * 0.01
	var centre := box.get_center()
	return Transform3D(basis, deck - basis * Vector3(centre.x, box.position.y + box.size.y * told.x, centre.z))


## How wide, how tall and how long that is (cm).
static func size_of(span: Span, told: Vector3) -> Vector3:
	var tall := maxf((span.from.y + span.to.y) * 0.5 + absf(span.to.y - span.from.y) * 0.5 - span.bed + IN_BED, LEAST)
	return Vector3(span.wide / maxf(told.y, 0.4), tall / maxf(told.x, 0.1), span.long() - span.steps.x - span.steps.y)

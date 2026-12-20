extends RefCounted
class_name Cumulus

## Cumulus - billowing clouds heaped over what stands, as the Environment card's Billowing clouds say ([constant
## Surroundings.CUMULUS_FIELDS]) and the kind of cloud they name (`shape`, a file of data/billows/, [constant SCHEMA]): each a
## cluster of gaussian puffs on one flat base laid in the kind's rings, the clouds strewn over and round the city by a scatter
## ([Layouts]) with a hole kept clear in its middle, all drifting on one wind. A new kind of cloud is a file, never code. Pure:
## where each cloud is and how far it has faded at a moment are functions of show time, so a render, a scrub and the live show
## see one sky.
##
## A cloud drifting past the far edge of its deck comes in again at the near edge: it fades out as it nears the edge and in as it
## leaves it ([method fade_at]), so none is ever seen to jump. [CumulusPart] draws them (`cumulus.gdshader`).
##
## Test: tests/world/cumulus_unit.gd.

## A kind of cloud (data/billows/): how the deck strews them, the rings of puffs a cloud is heaped from, and how they look and
## shade the city.
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "default": "", "blurb": "What it looks like."},
	"deck": {"type": "record", "required": true, "fields": {
		"reach": {"type": "fraction", "default": 0.3,
			"blurb": "How far past the city the deck reaches on each side, a share of its width."},
		"spacing": {"type": "number", "min": 0.1, "max": 4.0, "default": 0.8,
			"blurb": "How near two clouds' middles may stand, a share of their size."},
		"lift": {"type": "fraction", "default": 0.06,
			"blurb": "How far a cloud's base strays up or down from the deck's height (m)."},
		"sizes": {"type": "vec2", "default": [0.7, 1.35],
			"blurb": "The least and most a cloud's width is of the element's Size."},
		"heaps": {"type": "vec2", "default": [0.7, 1.3], "blurb": "The least and most a cloud heaps of the element's Heaped."},
		"stretch": {"type": "vec2", "default": [1.0, 1.45], "blurb": "The least and most a heap is drawn out one way."},
		"aloft": {"type": "number", "min": 0.0, "max": 10.0, "default": 2.0,
			"blurb": "How much farther than the air at the ground the city's wind carries them (where an Environment Wind blows)."}}},
	"rings": {"type": "list", "required": true,
		"blurb": "The rings of puffs a cloud is heaped from, the lowest first: at most 12 puffs in all.",
		"of": {"type": "record", "fields": {
			"count": {"type": "count", "min": 1, "max": 12, "required": true, "blurb": "How many puffs round the ring."},
			"out": {"type": "fraction", "required": true,
				"blurb": "How far out from the middle the ring stands, a share of the cloud's width."},
			"radius": {"type": "vec2", "required": true,
				"blurb": "The least and most a puff's radius is, a share of the cloud's width."},
			"up": {"type": "vec2", "default": [0.0, 0.0],
				"blurb": "The least and most a puff is heaped over the base, a share of the cloud's heap."}}}},
	"forms": {"type": "list", "default": [],
		"blurb": "What else a cloud may be than a heap of rings: puffs laid down a line - a bank, a roll, a broken strip.",
		"of": {"type": "record", "fields": {
			"share": {"type": "fraction", "required": true, "blurb": "How many of the clouds are this, a share of them all."},
			"long": {"type": "vec2", "required": true, "blurb": "The least and most its line is long, in the cloud's width."},
			"radius": {"type": "vec2", "required": true,
				"blurb": "The least and most a puff's radius is where it swells, a share of the cloud's width."},
			"thin": {"type": "fraction", "default": 0.5,
				"blurb": "How thick it is between its swells, a share of where it swells."},
			"swells": {"type": "vec2", "default": [2, 3], "blurb": "The fewest and most swells down it."},
			"drawn": {"type": "number", "min": 1.0, "max": 6.0, "default": 2.4,
				"blurb": "How many times longer than wide each of its puffs is drawn, along the line."},
			"flat": {"type": "fraction", "default": 0.75, "blurb": "How tall its puffs are, a share of how wide."},
			"bend": {"type": "fraction", "default": 0.12, "blurb": "How far its line wanders aside, a share of its length."},
			"up": {"type": "fraction", "default": 0.3, "blurb": "How high it heaps at a swell, a share of the cloud's heap."}}}},
	"strew": {"type": "record", "default": {}, "fields": {
		"angle": {"type": "number", "min": 0.0, "max": 3.2, "default": 0.35,
			"blurb": "How far a puff strays round its ring from its even place (rad)."},
		"out": {"type": "vec2", "default": [0.75, 1.15], "blurb": "The least and most a puff's distance out is of its ring's."}}},
	"look": {"type": "record", "default": {}, "fields": {
		"edge": {"type": "fraction", "default": 0.3, "blurb": "How soft a cloud's edge is."},
		"sharp": {"type": "number", "min": 0.5, "max": 10.0, "default": 3.2,
			"blurb": "How sharply the inside of a cloud turns solid."},
		"grain": {"type": "number", "min": 1.0, "max": 60.0, "default": 13.0,
			"blurb": "How fine its billows are (a cycle a meter)."},
		"octaves": {"type": "vec3", "default": [0.72, 0.22, 0.06],
			"blurb": "How much of each of three scales of billow it shows, the coarsest first."},
		"forward": {"type": "fraction", "default": 0.55,
			"blurb": "How much its light scatters on toward the eye rather than back."},
		"moonlit": {"type": "number", "min": 0.0, "max": 8.0, "default": 2.4, "blurb": "How bright the moon lights it."},
		"skylit": {"type": "number", "min": 0.0, "max": 4.0, "default": 0.6, "blurb": "How bright the sky lights it."},
		"glow": {"type": "number", "min": 0.0, "max": 6.0, "default": 1.6,
			"blurb": "How bright the city's lights color its belly."},
		"soft_far": {"type": "fraction", "default": 0.7,
			"blurb": "How much softer it is toward the top and bottom of the frame."},
		"veil": {"type": "vec3", "default": [0.15, 0.12, 0.7],
			"blurb": "How much shows of a cloud at the eye, and from what distance to what it is whole (m)."}}},
	"shade": {"type": "record", "default": {}, "fields": {
		"spread": {"type": "number", "min": 0.2, "max": 3.0, "default": 1.1,
			"blurb": "How wide its shadow on the city is, a share of the cloud's."},
		"core": {"type": "fraction", "default": 0.45,
			"blurb": "How much of the shadow is dark before it softens to its edge."}}}}}
## The kind of cloud the element shows until it names another.
const SHAPE := "cumulus"
## The most clouds, and the puffs each is heaped from (the shader's array: MOST * PUFFS).
const MOST := 16
const PUFFS := 12
## The city's width before anything stands (m).
const WIDTH := 2.4
## How far a puff's look reaches past its radius (the shader's soft edge and billows), a share of the radius.
const SOFT := 1.4


## One cloud: where its base's middle stands at show time 0 (m), how wide it is, its puffs about that point (`xyz`, radius `w`)
## and the box that holds what they show, both before it is drawn out (`drawn`, times along each of its own ways) and turned
## (`turn`, rad).
class Cloud:
	var at := Vector3.ZERO
	var size := 0.0
	var puffs := PackedVector4Array()
	var bounds := AABB()
	var drawn := Vector3.ONE
	var turn := 0.0

	## Its own ways as it lies, each as long as it is drawn out.
	func lies() -> Basis:
		return Basis(Vector3.UP, turn) * Basis.from_scale(drawn)

	## The box over the ground holding it as it lies, about its base's middle.
	func whole() -> AABB:
		return Transform3D(lies(), Vector3.ZERO) * bounds


## The kind of cloud [param values] name (`shape`), read from data/billows/; the default kind where it names none there.
static func shape_of(values: Dictionary) -> Dictionary:
	var key := String(values.get("shape", SHAPE))
	return Data.read("billows", key if Data.keys("billows").has(key) else SHAPE)


## What an episode says of its clouds (`seen.clouds`): what [method told] names of [constant Surroundings.CUMULUS_FIELDS], each
## within its range; {} where [param raw] says nothing that reads.
static func said(raw: Variant) -> Dictionary:
	var out := {}
	if not (raw is Dictionary) or not problems(raw).is_empty():
		return out
	for k: String in raw:
		var f: Dictionary = Surroundings.fields_of("cumulus")[k]
		if String(f["type"]) == "choice":
			out[k] = raw[k]
		else:
			var held: Array = Surroundings.STAGE["cumulus"].get(k,
				[f.get("min", 0.0), 1.0 if String(f["type"]) == "fraction" else float(f.get("max", 1.0))])
			out[k] = clampf(float(raw[k]), float(held[0]), float(held[1]))
	return out


## What is wrong with `seen.clouds` [param raw], a line each.
static func problems(raw: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if raw == null:
		return out
	if not (raw is Dictionary):
		out.append("seen.clouds: {%s}, each left out as it is" % ", ".join(SAID))
		return out
	var fields := Surroundings.fields_of("cumulus")
	for k: Variant in raw:
		if not SAID.has(String(k)):
			out.append("seen.clouds: \"%s\" is not what clouds are told (%s)" % [k, ", ".join(SAID)])
		elif String((fields[k] as Dictionary)["type"]) == "choice":
			if not ((fields[k] as Dictionary)["options"] as Array).has(raw[k]):
				out.append("seen.clouds.%s: one of %s"
					% [k, ", ".join(PackedStringArray((fields[k] as Dictionary)["options"] as Array))])
		elif not typeof(raw[k]) in [TYPE_INT, TYPE_FLOAT]:
			out.append("seen.clouds.%s: a number" % k)
	return out


## What an episode may say of its clouds, as its agent is told: `[{name, what}]`.
static func told() -> Array:
	var fields := Surroundings.fields_of("cumulus")
	var out: Array = []
	for k in SAID:
		var f: Dictionary = fields[k]
		var kinds := PackedStringArray()
		if String(f["type"]) == "choice":
			for o: Variant in f["options"]:
				kinds.append("\"%s\" %s" % [o, (f["labels"] as Dictionary)[o]])
		out.append({"name": k, "what": String(f["blurb"]) + ("" if kinds.is_empty() else " " + ", ".join(kinds) + ".")})
	return out


const SAID: PackedStringArray = ["shape", "count", "height", "size", "heap", "density", "drift", "shade", "falls", "cold"]


## How far past the city's edge the deck over [param box] reaches, each side from its middle (m).
static func half_of(box: AABB, values: Dictionary) -> float:
	var deck: Dictionary = shape_of(values)["deck"]
	return width_of(box) * (0.5 + float(deck["reach"]))


## The clouds [param values] say over [param box] (empty: a city [constant WIDTH] wide at the middle), drawn with [param seed]:
## strewn over the deck by a scatter as far apart as the kind says, none in the hole kept clear round the middle (`clear`),
## [code]count[/code] of them drawn from the places it makes.
static func clouds(seed: int, values: Dictionary, box: AABB) -> Array[Cloud]:
	var out: Array[Cloud] = []
	var kind := shape_of(values)
	var deck: Dictionary = kind["deck"]
	var w := width_of(box)
	var mid := middle_of(box)
	var half := half_of(box, values)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "cumulus"])
	var n := clampi(int(values.get("count", 9)), 0, MOST)
	var size := float(values.get("size", 45.0)) * 0.01
	var heap := float(values.get("heap", 0.5))
	var base := mid.y + float(values.get("height", 45.0)) * 0.01
	var clear := float(values.get("clear", 0.33)) * w
	var spec := {"use": "scatter", "size": [half * 200.0, half * 200.0], "spacing": float(deck["spacing"]) * size * 100.0}
	if clear > 0.0:
		spec["holes"] = [{"shape": "disc", "at": [0.0, 0.0], "size": [clear * 200.0, clear * 200.0]}]
	var places := Layouts.points(spec, hash([seed, "cumulus deck"]))
	var order: Array[int] = []
	for k in places.count():
		order.append(k)
	for k in range(order.size() - 1, 0, -1):
		var o := rng.randi_range(0, k)
		var was := order[k]
		order[k] = order[o]
		order[o] = was
	var sizes: Vector2 = _v2(deck["sizes"])
	var heaps: Vector2 = _v2(deck["heaps"])
	var lift := float(deck["lift"])
	for k in mini(n, order.size()):
		var xz := places.at[order[k]] * 0.01
		var wide := size * rng.randf_range(sizes.x, sizes.y)
		var c := shaped(rng, wide, heap * rng.randf_range(heaps.x, heaps.y), kind)
		c.at = Vector3(mid.x + xz.x, base + rng.randf_range(-lift, lift), mid.z + xz.y)
		out.append(c)
	return out


## One cloud [param size] wide, heaped [param heap] of its width over its base, drawn from [param rng]: heaped in [param kind]'s
## rings ([constant SCHEMA]) or laid down a line as one of its `forms`, at most [constant PUFFS] puffs, with how it is drawn out
## and which way it lies; it stands nowhere yet.
static func shaped(rng: RandomNumberGenerator, size: float, heap: float, kind: Dictionary) -> Cloud:
	var c := Cloud.new()
	c.size = size
	c.turn = rng.randf() * TAU
	var form := form_of(rng.randf(), kind)
	if form.is_empty():
		var stretch := _v2((kind["deck"] as Dictionary)["stretch"])
		c.drawn = Vector3(1.0, 1.0, rng.randf_range(stretch.x, stretch.y))
		c.puffs = _heaped(rng, size, heap, kind)
	else:
		c.drawn = Vector3(1.0, float(form["flat"]), float(form["drawn"]))
		c.puffs = _line(rng, size, heap, form)
	c.bounds = bounds_of(c.puffs)
	return c


# The puffs of a heap: [param kind]'s rings about its base's middle.
static func _heaped(rng: RandomNumberGenerator, size: float, heap: float, kind: Dictionary) -> PackedVector4Array:
	var out := PackedVector4Array()
	var strew: Dictionary = kind["strew"]
	var stray := float(strew["angle"])
	var far := _v2(strew["out"])
	for row: Variant in kind["rings"]:
		var ring: Dictionary = row
		var m := int(ring["count"])
		var radius := _v2(ring["radius"])
		var up := _v2(ring["up"])
		var start := rng.randf() * TAU
		for i in m:
			var r := size * rng.randf_range(radius.x, radius.y)
			var a := start + TAU * float(i) / float(m) + rng.randf_range(-stray, stray)
			var d := float(ring["out"]) * size * rng.randf_range(far.x, far.y)
			var y := r * 0.4 + heap * size * rng.randf_range(up.x, up.y)
			if out.size() < PUFFS:
				out.append(Vector4(cos(a) * d, y, sin(a) * d, r))
	return out


## Which of [param kind]'s `forms` a cloud is by [param pick] (0-1), as many of each as its share; {} for a heap of rings.
static func form_of(pick: float, kind: Dictionary) -> Dictionary:
	var left := pick
	for f: Variant in kind.get("forms", []):
		var form: Dictionary = f
		left -= float(form["share"])
		if left < 0.0:
			return form
	return {}


# The puffs down one line of [param form], along z before it is drawn out: as thick at each place as a few gaussian swells along
# it make it, thin at both ends, the line wandering as it goes.
static func _line(rng: RandomNumberGenerator, size: float, heap: float, form: Dictionary) -> PackedVector4Array:
	var out := PackedVector4Array()
	var between := _v2(form["long"])
	var radius := _v2(form["radius"])
	var many := _v2(form["swells"])
	var long := size * rng.randf_range(between.x, between.y) / float(form["drawn"])
	var thin := float(form["thin"])
	var bend := float(form["bend"]) * long * float(form["drawn"])
	var phase := rng.randf() * TAU
	var waves := rng.randf_range(0.5, 1.1) * TAU
	var swells := PackedVector3Array()   # where, how wide, how strong
	for i in rng.randi_range(int(many.x), int(many.y)):
		swells.append(Vector3(rng.randf_range(0.15, 0.85), rng.randf_range(0.07, 0.18), rng.randf_range(0.6, 1.0)))
	for i in PUFFS:
		var u := (float(i) + 0.5 + rng.randf_range(-0.4, 0.4)) / float(PUFFS)
		var swell := 0.0
		for s in swells:
			swell = maxf(swell, s.z * exp(-0.5 * pow((u - s.x) / s.y, 2.0)))
		var ends := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.75, 1.0, u))
		var r := size * rng.randf_range(radius.x, radius.y) * lerpf(thin, 1.0, swell) * lerpf(0.5, 1.0, ends)
		var aside := bend * sin(phase + u * waves) + r * rng.randf_range(-0.8, 0.8)
		out.append(Vector4(aside, r * 0.4 + heap * size * float(form["up"]) * swell * rng.randf(), (u - 0.5) * long, r))
	return out


static func _v2(v: Variant) -> Vector2:
	if v is Vector2:
		return v
	var a: Array = v if v is Array else [0.0, 0.0]
	return Vector2(float(a[0]), float(a[1])) if a.size() >= 2 else Vector2.ZERO


## The box holding what [param puffs] show, its soft edge and billows with it: none of it under the base.
static func bounds_of(puffs: PackedVector4Array) -> AABB:
	var box := AABB()
	for i in puffs.size():
		var p := puffs[i]
		var reach := p.w * SOFT
		var b := AABB(Vector3(p.x, p.y, p.z) - Vector3.ONE * reach, Vector3.ONE * reach * 2.0)
		box = b if i == 0 else box.merge(b)
	box.size.y = box.end.y
	box.position.y = 0.0
	return box


## The band the clouds fill over [param box] as [param values] say (m): the deck's breadth, from its lowest base to its highest
## top; empty with none.
static func deck(list: Array[Cloud], values: Dictionary, box: AABB) -> AABB:
	if list.is_empty():
		return AABB()
	var mid := middle_of(box)
	var half := half_of(box, values)
	var low := INF
	var high := -INF
	for c in list:
		low = minf(low, c.at.y)
		high = maxf(high, c.at.y + c.whole().end.y / SOFT)
	return AABB(Vector3(mid.x - half, low, mid.z - half), Vector3(half * 2.0, high - low, half * 2.0))


## Where cloud [param c] stands at show time [param t] on the wind [param wind] (m a second), carried round the deck [param half]
## m each side of the middle of [param box] ([method half_of]): past its far edge it comes in at the near one.
static func at_time(c: Cloud, t: float, wind: Vector2, box: AABB, half: float) -> Vector3:
	return carried(c, wind * t, box, half)


## Where cloud [param c] stands carried [param run] m from where it stood, round the deck [param half] m each side of the middle
## of [param box]: past its far edge it comes in at the near one.
static func carried(c: Cloud, run: Vector2, box: AABB, half: float) -> Vector3:
	var mid := middle_of(box)
	var x := fposmod(c.at.x - mid.x + run.x + half, half * 2.0) - half
	var z := fposmod(c.at.z - mid.z + run.y + half, half * 2.0) - half
	return Vector3(mid.x + x, c.at.y, mid.z + z)


## How much of a cloud whose base's middle is at [param at] shows (0-1): faded out as it nears the edge of the deck [param half]
## m each side of the middle of [param box] and in as it leaves it, over [param margin] meters.
static func fade_at(at: Vector3, box: AABB, half: float, margin: float) -> float:
	var mid := middle_of(box)
	var edge := minf(half - absf(at.x - mid.x), half - absf(at.z - mid.z))
	return smoothstep(0.0, maxf(margin, 0.001), edge)


## The wind the clouds drift on (m a second): [param values]' `drift` (cm a second) one way drawn with [param seed].
static func wind_of(seed: int, values: Dictionary) -> Vector2:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "cumulus wind"])
	return Vector2.from_angle(rng.randf() * TAU) * float(values.get("drift", 0.8)) * 0.01


## The width of what fills [param box] (m), [constant WIDTH] with nothing in it.
static func width_of(box: AABB) -> float:
	return maxf(box.size.x, box.size.z) if box.size.x > 0.0 and box.size.z > 0.0 else WIDTH


## The middle of the bottom of [param box], the origin with nothing in it.
static func middle_of(box: AABB) -> Vector3:
	if box.size.x <= 0.0 or box.size.z <= 0.0:
		return Vector3.ZERO
	var c := box.get_center()
	return Vector3(c.x, box.position.y, c.z)

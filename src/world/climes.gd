extends RefCounted
class_name Climes

## Climes - stretches of a world with a season and an hour of their own (a world's `climes`, [constant SCHEMA]): night where the
## rest has day, snow lying on what stands and on the ground, more clouds over it, rain or snow falling. Each eases in over its
## ends.
##
## On a [Ribbon] a clime lies along the band; on level ground it is round, about its place. What is drawn reads them from one
## small volume over the world ([method volume]; shaders/climes.gdshaderinc), handed to a scene's materials by [method
## ShowState.wear], so a world with none costs nothing and one with some a look a pixel. [method at] is the same asked of one
## place.
##
## Its clouds and what falls from them are stood by [CumulusBand]. Pure. Test: tests/world/climes_unit.gd.

const MOST := 6
const ROW := {"type": "record", "fields": {
	"at": {"type": "vec2", "length": true, "required": true,
		"blurb": "Its middle, `[x, z]` (m); on a ribbon z is how far along the band and x is not read."},
	"long": {"type": "centimeters", "min": 50.0, "max": 40000.0, "required": true,
		"blurb": "How far it goes from end to end (m)."},
	"ease": {"type": "centimeters", "min": 1.0, "max": 10000.0, "default": 900.0,
		"blurb": "Over how far at each end it gives way to what is round it (m), within its length."},
	"night": {"type": "fraction", "default": 0.0,
		"blurb": "How dark it is there: 0 as light as the rest, 1 the middle of the night."},
	"snow": {"type": "fraction", "default": 0.0,
		"blurb": "How much snow lies on it: 0 none, 0.4 a dusting in patches, 0.8 roofs and ground white, 1 deep."},
	"clouds": {"type": "number", "min": 0.0, "max": 4.0, "default": 0.0,
		"blurb": "How many more clouds stand over it, in how many the sky has: 0 no more, 2 heavy."},
	"after": {"type": "fraction", "default": 0.0,
		"blurb": "From what share of the show its snow lies, settling over a few seconds: 0 all through, 0.7 for a place seen bare first and white later. Its night and its clouds are there all through."},
	"falls": {"type": "fraction", "default": 0.0,
		"blurb": "How hard it comes down there: snow where `snow` is over 0, else rain. 0 none, 0.5 steadily, 1 thick."}}}
const SCHEMA := {"type": "list", "most": MOST, "default": [], "of": ROW,
	"blurb": "Stretches with an hour and a weather of their own."}
## How large a piece of the volume is (m), the most of them each way, and how far past the band's edges and over its ground it is
## told (m).
const CELL := 0.8
const CELLS_MOST := 96
const PAST := 1.5


## One clime, its numbers in meters.
class Clime:
	var at := Vector2.ZERO
	var half := 1.0
	var ease := 1.0
	var night := 0.0
	var snow := 0.0
	var clouds := 0.0
	var falls := 0.0
	var after := 0.0

	## How much of it there is [param off] meters from its middle, 0 to 1.
	func there(off: float) -> float:
		return 1.0 - smoothstep(maxf(half - ease, 0.0), half, absf(off))


## What they are over a place: each the most any of them makes it.
class Here:
	var night := 0.0
	var snow := 0.0
	var falls := 0.0
	var later := 0.0      # the snow that comes to lie there, and from what share of the show
	var after := 0.0


## A world's climes as they are handed on ([method stood]): the list, the ribbon they lie along (null: level ground) and their
## volume.
class Stood:
	var list: Array[Clime] = []
	var ribbon: Ribbon = null
	var seen := {}
	var falls := false        # whether anything comes down in any of them


## The climes of world [param raw] on [param ribbon] (null: level), ready for what draws them. A worker's.
static func stood(raw: Variant, ribbon: Ribbon) -> Stood:
	var s := Stood.new()
	s.list = of(raw)
	s.ribbon = ribbon
	s.seen = volume(s.list, ribbon)
	s.falls = s.list.any(func(c: Clime) -> bool: return c.falls > 0.0)
	return s


## The climes world [param raw] says; none where it says none.
static func of(raw: Variant) -> Array[Clime]:
	var out: Array[Clime] = []
	if not raw is Dictionary or not (raw as Dictionary).get("climes") is Array:
		return out
	for r: Variant in (raw as Dictionary)["climes"]:
		if not r is Dictionary or out.size() >= MOST:
			continue
		var row: Dictionary = Schema.filled(r as Dictionary, ROW)
		var c := Clime.new()
		var at: Array = row["at"]
		c.at = Vector2(float(at[0]), float(at[1])) * 0.01
		c.half = float(row["long"]) * 0.005
		c.ease = minf(float(row["ease"]) * 0.01, c.half)
		c.night = float(row["night"])
		c.snow = float(row["snow"])
		c.clouds = float(row["clouds"])
		c.falls = float(row["falls"])
		c.after = float(row["after"])
		out.append(c)
	return out


## What [param list] make of the place [param p] (m, over level ground: x across, z along), along a band where [param on_band].
static func at(list: Array[Clime], p: Vector2, on_band: bool) -> Here:
	var out := Here.new()
	for c in list:
		var k := c.there(p.y - c.at.y if on_band else p.distance_to(c.at))
		out.night = maxf(out.night, c.night * k)
		if c.after <= 0.0:
			out.snow = maxf(out.snow, c.snow * k)
		elif c.snow * k > out.later:
			out.later = c.snow * k
			out.after = c.after
		out.falls = maxf(out.falls, c.falls * k)
	return out


## The volume the shaders read: `{texture, from, size, slices}` (m; the slices the pictures it is made of), its red how dark, its
## green how much snow, its blue how much comes to lie there and its alpha from what share of the show, nothing past it; {} with
## no clime that shows on the ground. On [param ribbon] each piece says what the band nearest it has; on level ground (null) it is
## one piece deep. A worker's.
static func volume(list: Array[Clime], ribbon: Ribbon) -> Dictionary:
	var shown := list.filter(func(c: Clime) -> bool: return c.night > 0.0 or c.snow > 0.0)
	if shown.is_empty():
		return {}
	return _along(list, shown, ribbon) if ribbon != null else _level(list, shown)


static func _level(list: Array[Clime], shown: Array) -> Dictionary:
	var box := Rect2((shown[0] as Clime).at, Vector2.ZERO)
	for c: Clime in shown:
		box = box.merge(Rect2(c.at - Vector2.ONE * c.half, Vector2.ONE * c.half * 2.0))
	# (a piece of nothing all round)
	var n := CELLS_MOST
	box = box.grow(maxf(box.size.x, box.size.y) / float(n - 2))
	var data := PackedByteArray()
	data.resize(n * n * 4)
	for j in n:
		for i in n:
			var h := at(list, box.position + (Vector2(i, j) + Vector2.ONE * 0.5) / float(n) * box.size, false)
			data[(j * n + i) * 4] = roundi(h.night * 255.0)
			data[(j * n + i) * 4 + 1] = roundi(h.snow * 255.0)
			data[(j * n + i) * 4 + 2] = roundi(h.later * 255.0)
			data[(j * n + i) * 4 + 3] = roundi(h.after * 255.0)
	# (x across, y deep, z along: the picture stood up in slices)
	return _made(data, Vector3i(n, 1, n), AABB(Vector3(box.position.x, -500.0, box.position.y),
		Vector3(box.size.x, 1000.0, box.size.y)))


static func _along(list: Array[Clime], shown: Array, ribbon: Ribbon) -> Dictionary:
	var out_to := ribbon.width * 0.005 + PAST
	var box := AABB()
	for c: Clime in shown:
		var z := maxf((c.at.y - c.half) * 100.0, ribbon.from)
		while z <= minf((c.at.y + c.half) * 100.0, ribbon.to):
			var p := ribbon.frame(z).origin
			box = box.expand(p) if box.has_surface() or box.position != Vector3.ZERO else AABB(p, Vector3.ONE * 0.001)
			z += CELL * 50.0
	if not box.has_volume():
		return {}
	box = box.grow(out_to + PAST)
	var long := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var cell := maxf(CELL, long / float(CELLS_MOST - 2))
	var n := Vector3i((box.size / cell).ceil()) + Vector3i.ONE * 2
	var from := box.position - Vector3.ONE * cell
	var data := PackedByteArray()
	data.resize(n.x * n.y * n.z * 4)
	var off := PackedFloat32Array()
	off.resize(n.x * n.y * n.z)
	off.fill(INF)
	# every place along the band tells the pieces round it what it is there, and a piece keeps the nearest's word
	var reach := ceili(out_to / cell) + 1
	var s := ribbon.from
	var whole := AABB(from, Vector3(n) * cell).grow(out_to)
	while s <= ribbon.to:
		var f := ribbon.frame(s)
		if whole.has_point(f.origin):
			var h := at(list, Vector2(0.0, s * 0.01), true)
			var night := roundi(h.night * 255.0)
			var snow := roundi(h.snow * 255.0)
			var later := roundi(h.later * 255.0)
			var after := roundi(h.after * 255.0)
			var half := ribbon.width * 0.005
			var mid := Vector3i(((f.origin - from) / cell).floor())
			for z in range(maxi(mid.z - reach, 0), mini(mid.z + reach + 1, n.z)):
				for y in range(maxi(mid.y - reach, 0), mini(mid.y + reach + 1, n.y)):
					for x in range(maxi(mid.x - reach, 0), mini(mid.x + reach + 1, n.x)):
						var q := (from + (Vector3(x, y, z) + Vector3.ONE * 0.5) * cell - f.origin) * f.basis
						q.x = maxf(absf(q.x) - half, 0.0)
						var k := (z * n.y + y) * n.x + x
						var d := q.length_squared()
						if d < off[k]:
							off[k] = d
							data[k * 4] = night
							data[k * 4 + 1] = snow
							data[k * 4 + 2] = later
							data[k * 4 + 3] = after
		s += cell * 50.0
	return _made(data, n, AABB(from, Vector3(n) * cell))


static func _made(data: PackedByteArray, n: Vector3i, box: AABB) -> Dictionary:
	var slices: Array[Image] = []
	var each := n.x * n.y * 4
	for z in n.z:
		slices.append(Image.create_from_data(n.x, n.y, false, Image.FORMAT_RGBA8, data.slice(z * each, (z + 1) * each)))
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGBA8, n.x, n.y, n.z, false, slices)
	return {"texture": tex, "from": box.position, "size": box.size, "slices": slices}


## [param mat] told [param said] ([method volume]); nothing where it is {}.
static func tell(mat: ShaderMaterial, said: Dictionary) -> void:
	if said.is_empty():
		return
	mat.set_shader_parameter("climes", said["texture"])
	mat.set_shader_parameter("climes_from", said["from"])
	mat.set_shader_parameter("climes_size", said["size"])


## A line for each of a clime's numbers, as the words for who writes a world take them: `{name, what}`.
static func told() -> Array:
	var fields: Dictionary = ROW["fields"]
	return fields.keys().map(func(k: String) -> Dictionary: return {"name": k, "what": String((fields[k] as Dictionary)["blurb"])})

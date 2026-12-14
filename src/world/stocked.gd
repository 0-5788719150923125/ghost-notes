extends RefCounted
class_name Stocked

## Stocked - flat things of one size kept in a hollow one ([Filed]) while some are taken out and some of those put back, as a row
## of `data/stocks/` ([constant SCHEMA]) says they are kept: how they lie there ([method way_for]), how many fill it ([method
## wanted]), and where each waits ([method kept], a [Stocked.Kept]).
##
## Those to be taken wait where they come out without going through another: on edge, apart from one another and off the leaning
## end; in piles, on the tops, the first to be taken uppermost. One put back goes into the place it came from in a file, and on a
## pile none is taken from (`back_at`): NOTHING PUT BACK LIES ON ONE STILL TO BE TAKEN - where the other piles cannot hold every
## one to be taken, the returns' pile gives up its top ones too, but only to those taken before the first goes back, and the
## smallest pile takes the returns when the one drawn by lot would leave the rest too few. A hollow with room for one pile, with
## one put back before another is taken, is filed on edge instead.
##
## Some are looked at where they are (`looked`, [DrawnOut]): in a file, drawn up out of their own places; in piles, the tops of
## those nothing is taken from.
##
## Pure, any thread: places only. Test: tests/world/stocked_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is kept."},
	"blurb": {"type": "text", "required": true, "blurb": "How, in a sentence."},
	"needs": {"type": "number", "min": 1.0, "max": 2.0, "default": 1.03,
		"blurb": "The room one needs to stand, its own size times this; under a lid, its height too."},
	"shows": {"type": "fraction", "default": 0.6,
		"blurb": "How much of one's height the walls must reach for it to stand in an open one."},
	"neat": {"type": "fraction", "default": 0.4, "blurb": "How untidy its piles are, where 1 is things left as they fell."},
	"looked_at": {"type": "count", "max": 64, "default": 9,
		"blurb": "The most that may be looked at, each in a place of its own."},
	"most": {"type": "count", "default": 1000, "blurb": "The most it is ever filled with."},
	"handled": {"type": "record", "default": {}, "fields": DrawnOut.FIELDS,
		"blurb": "How one is taken out, put back and looked at ([DrawnOut])."},
	"open": {"type": "record", "required": true, "blurb": "Kept with no lid.", "fields": {
		"file": {"type": "record", "required": true, "blurb": "On edge.", "fields": {
			"pitch": {"type": "number", "min": 0.0001, "max": 1.0, "required": true, "blurb": "From one to the next (meters)."},
			"fills": {"type": "fraction", "default": 0.5, "blurb": "The least of the depth they fill."},
			"loose": {"type": "fraction", "default": 1.0, "blurb": "How far off true they stand."},
			"leans": {"type": "count", "default": 6, "blurb": "How many at the end lean back into the room left..."},
			"lean": {"type": "number", "min": 0.0, "max": 1.5, "default": 0.35, "blurb": "...the last by this (radians)."},
			"leans_under": {"type": "fraction", "default": 0.96, "blurb": "Fuller than this, none do."}}},
		"rise": {"type": "number", "min": 0.0, "max": 0.1, "default": 0.0, "blurb": "The air between two in a pile (meters)."}}},
	"lidded": {"type": "record", "required": true, "blurb": "Kept under a lid.", "fields": {
		"file": {"type": "record", "required": true, "blurb": "On edge, in rows side by side.", "fields": {
			"rows_gap": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.006, "blurb": "Between two rows (meters)."},
			"thick": {"type": "number", "min": 1.0, "max": 10.0, "default": 1.02,
				"blurb": "From one to the next at most, its thicknesses."},
			"front": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0,
				"blurb": "The first stands clear of the front wall by this (meters)."},
			"tip": {"type": "fraction", "default": 0.1,
				"blurb": "The room left at the end to tip one forward, a share of its width."},
			"near": {"type": "list", "of": {"type": "count"}, "default": [4, 24],
				"blurb": "Those taken come from this many places a piece at the far end, and at least the second."}}},
		"thick": {"type": "number", "min": 1.0, "max": 10.0, "default": 1.02,
			"blurb": "From one to the next in a pile, its thicknesses."}}},
	"piles": {"type": "record", "required": true, "blurb": "In piles.", "fields": {
		"full": {"type": "fraction", "default": 0.6, "blurb": "How much of what the piles could hold is there."},
		"over": {"type": "number", "min": 0.0, "max": 0.1, "default": 0.004, "blurb": "Left clear under the rim (meters)."},
		"spare": {"type": "list", "of": {"type": "count"}, "default": [2, 1],
			"blurb": "How many piles are kept for taking from where there are more than that, and where there are not."}}},
	"put_back": {"type": "record", "default": {}, "blurb": "One put back.", "fields": {
		"pitch": {"type": "number", "min": 1.0, "max": 10.0, "default": 1.1,
			"blurb": "On a pile: from one to the next, its thicknesses..."},
		"turned": {"type": "number", "min": 0.0, "max": 3.2, "default": 0.14, "blurb": "...and turned between these (radians)."},
		"over": {"type": "number", "min": 0.0, "max": 100.0, "default": 2.0,
			"blurb": "Among piles none is put back on: this much over where it waited, its thicknesses."}}},
	"beside": {"type": "record", "default": {}, "blurb": "Where the small things kept with them lie, shares of the room inside.",
		"fields": {
		"across": {"type": "fraction", "default": 0.28, "blurb": "This far either side of its middle."},
		"back": {"type": "pair", "min": 0.0, "max": 1.0, "default": [0.07, 0.13], "blurb": "Between these, from its back."},
		"turned": {"type": "number", "min": 0.0, "max": 3.2, "default": 0.25, "blurb": "Turned at most this (radians)."}}}}}

## The ways things are kept: on edge, upright or on their long side; in piles; and flat on the floor of a hollow too shallow for
## either.
const WAYS := ["upright", "sideways", "piles", "flat"]


## Where everything is, once kept.
class Kept extends RefCounted:
	var way := ""
	## Where each of those taken waits, in the order they are taken.
	var taken: Array[Transform3D] = []
	## Where those looked at are, and whether each has one of its own there (else a place just over a pile's top).
	var looked: Array[Transform3D] = []
	var looked_kept := false
	## Everything else there.
	var rest: Array[Transform3D] = []
	## Where one put back comes to lie, and how far it is turned, kept in piles; one in a file goes back to its own place.
	var piled := false
	var back_at := Vector3.ZERO
	var back_turn := 0.0

	## The highest point of any of them, each [param size] and [param thick]: what one taken out, put back or turned over passes
	## over.
	func top(size: Vector2, thick: float) -> float:
		var out := -INF
		for list: Array[Transform3D] in [rest, taken, looked]:
			for xf in list:
				out = maxf(out, Stocked.top_of(xf, size, thick))
		return out


var row := {}
var size := Vector2.ONE
var thick := 0.0
var lidded := false
var inner := AABB()


## Things [param of_size] (across, and how long) and [param of_thick], kept as row [param of_row] says in the room [param room]
## ([method Filed.room_in]), [param under_lid] or open.
func _init(of_row: Dictionary, room: AABB, of_size: Vector2, of_thick: float, under_lid := false) -> void:
	row = Schema.whole(of_row, SCHEMA)
	inner = room
	size = of_size
	thick = of_thick
	lidded = under_lid


static func of(key: String, room: AABB, of_size: Vector2, of_thick: float, under_lid := false) -> Stocked:
	return Stocked.new(Data.read("stocks", key), room, of_size, of_thick, under_lid)


## The highest point of a thing [param size] and [param thick] lying at [param xf].
static func top_of(xf: Transform3D, size: Vector2, thick: float) -> float:
	var b := xf.basis
	return xf.origin.y + (size.x * absf(b.x.y) + size.y * absf(b.z.y) + thick * absf(b.y.y)) * 0.5


## How they are kept (one of [constant WAYS]) where they are wanted in piles ([param heaped]) or on edge: [param backs] as [method
## kept] has it.
func way_for(heaped: bool, backs: PackedByteArray) -> String:
	var needs := float(row["needs"])
	var high := needs if lidded else float(row["shows"])
	var upright := inner.size.x >= size.x * needs and inner.size.y >= size.y * high
	var sideways := inner.size.x >= size.y * needs and inner.size.y >= size.x * high
	var plots := Filed.plots(inner, size)
	if heaped and not (plots.x * plots.y == 1 and _late(backs) > 0 and (upright or sideways)):
		return "piles"
	return "upright" if upright else ("sideways" if sideways else "flat")


## How many fill it, kept [param way], of which [param takes] are taken: 0 where nothing but what there is fills it.
func wanted(way: String, takes: int) -> int:
	var most := int(row["most"])
	if way == "piles":
		var plots := Filed.plots(inner, size)
		var of: Dictionary = row["piles"]
		return clampi(int(float(plots.x * plots.y) * (inner.size.y - float(of["over"])) / _rise() * float(of["full"])), takes,
			most)
	if lidded:
		return most
	var file: Dictionary = row["open"]["file"]
	return int(inner.size.z * float(file["fills"]) / float(file["pitch"])) if way != "flat" else 0


func _rise() -> float:
	return thick * float(row["lidded"]["thick"]) if lidded else thick + float(row["open"]["rise"])


## [param count] of them kept [param way]: [param backs] has an entry for each that is taken, in order, 1 where it is put back.
## [param stand] turns one lying flat to how it stands upright, its face to the front; [param fallen]: the piles are as they fell.
func kept(way: String, count: int, backs: PackedByteArray, stand: Basis, rng: RandomNumberGenerator, fallen := false) -> Kept:
	var out := Kept.new()
	out.way = way
	if way == "piles":
		_heaped(out, count, backs, rng, 1.0 if fallen else float(row["neat"]))
	elif way != "flat":
		_filed(out, count, backs.size(), stand if way == "upright" else stand * Basis(Vector3.UP, PI * 0.5), rng)
	return out


## Things as [param mesh] (wearing its own materials) at [param places], drawn as one.
static func drawn(mesh: Mesh, places: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
	var out := MultiMeshInstance3D.new()
	out.multimesh = mm
	return out


# --- put back, and with them


## Where the [param k]-th taken of those [param kept] goes when it is put back: where it waited - or, off a pile, on the one the
## returns go to, the [param before]-th of them, a little off true by [param off] (-0.5 to 0.5).
func back_for(kept: Kept, k: int, before: int, off: float) -> Transform3D:
	var of: Dictionary = row["put_back"]
	if kept.piled:
		return Transform3D(Basis(Vector3.UP, kept.back_turn + off * float(of["turned"])),
			kept.back_at + Vector3(0.0, float(before) * thick * float(of["pitch"]), 0.0))
	var at := kept.taken[k]
	if kept.way == "piles":
		at.origin.y = minf(inner.end.y - thick, at.origin.y + thick * float(of["over"]))
	return at


## Where a small thing kept with them lies, in the open room at the back.
func beside(rng: RandomNumberGenerator) -> Transform3D:
	var of: Dictionary = row["beside"]
	var x := inner.get_center().x + rng.randf_range(-float(of["across"]), float(of["across"])) * inner.size.x
	var z := inner.position.z + inner.size.z * rng.randf_range(float(of["back"][0]), float(of["back"][1]))
	return Transform3D(Basis(Vector3.UP, rng.randf_range(-float(of["turned"]), float(of["turned"]))),
		Vector3(x, inner.position.y + 0.001, z))


# --- on edge


func _filed(out: Kept, count: int, takes: int, stand: Basis, rng: RandomNumberGenerator) -> void:
	var stands := size if out.way == "upright" else Vector2(size.y, size.x)
	var file: Dictionary = row["lidded" if lidded else "open"]["file"]
	var places: Array = []
	var free: Array = []
	if lidded:
		var rows := maxi(1, int(floor(inner.size.x / (size.x + float(file["rows_gap"])))))
		var deep := inner.size.z - size.x * float(file["tip"])
		var pitch := minf(thick * float(file["thick"]), deep / float(maxi(ceili(float(count) / rows), 1)))
		places = Filed.on_edge(inner, stands, thick, count, pitch, stand, rng, rows, float(file["front"]))
		free = range(maxi(0, count - maxi(takes * int(file["near"][0]), int(file["near"][1]))), count)
	else:
		var pitch := float(file["pitch"])
		var fill := minf(1.0, float(count) * pitch / maxf(inner.size.z, pitch))
		var tail := mini(int(file["leans"]), count / 4)
		# (one drawn up out of the file does not scrape through the ones beside it)
		places = Filed.on_edge(inner, stands, thick, count, pitch, stand, rng, 1, 0.0, float(file["loose"]), tail,
			float(file["lean"]) if fill < float(file["leans_under"]) else 0.0)
		free = range(0, count - tail)
	for k in takes:
		out.taken.append(_take(places, int(free.pop_at(rng.randi_range(0, free.size() - 1)))))
	for n in mini(int(row["looked_at"]), free.size() / 4):
		# toward the back of the file, where the front wall hides none of one coming up
		out.looked.append(_take(places, int(free.pop_at(rng.randi_range(free.size() / 3, free.size() - 1)))))
	out.looked.sort_custom(func(a: Transform3D, b: Transform3D) -> bool: return a.origin.z > b.origin.z)
	out.looked_kept = true
	for xf: Variant in places:
		if xf != null:
			out.rest.append(xf)


static func _take(places: Array, i: int) -> Transform3D:
	var xf: Transform3D = places[i]
	places[i] = null
	return xf


# --- in piles


func _heaped(out: Kept, count: int, backs: PackedByteArray, rng: RandomNumberGenerator, mess: float) -> void:
	var rise := _rise()
	var takes := backs.size()
	var piles := Filed.piled(inner, size, count, rise, mess, rng)
	var things := func(i: int) -> Array: return (piles[i] as Dictionary)["things"]
	var fewer := func(a: int, b: int) -> bool: return (things.call(a) as Array).size() < (things.call(b) as Array).size()
	var stocked: Array = range(piles.size()).filter(func(i: int) -> bool: return not (things.call(i) as Array).is_empty())
	# the pile the returns go on
	var back := -1
	if stocked.size() > 1:
		back = int(stocked.pop_at(rng.randi_range(0, stocked.size() - 1)))
		if _held(piles, stocked) < _late(backs):
			stocked.append(back)
			stocked.sort_custom(fewer)
			back = int(stocked.pop_front())
		if _held(piles, stocked) < takes:
			stocked.append(back)
	elif stocked.size() == 1:
		back = int(stocked[0])
	for i in range(stocked.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: int = stocked[i]
		stocked[i] = stocked[j]
		stocked[j] = swap
	# Looked at: the tops of the tallest piles that can be spared - one turned over off a low pile beside a tall one must be held
	# over that one. With none to spare, a place just over each pile as it stands, and nothing kept for it
	var keeps: Array = row["piles"]["spare"]
	var spare := clampi(stocked.size() - int(keeps[0] if stocked.size() > int(keeps[0]) else keeps[1]), 0, int(row["looked_at"]))
	if stocked.has(back):
		spare = 0
	var tall := stocked.duplicate()
	tall.sort_custom(func(a: int, b: int) -> bool: return fewer.call(b, a))
	while spare > 0 and _held(piles, stocked.filter(func(i: int) -> bool: return not tall.slice(0, spare).has(i))) < takes:
		spare -= 1
	for n in spare:
		stocked.erase(tall[n])
		out.looked.append((things.call(tall[n]) as Array).pop_back())
	out.looked_kept = not out.looked.is_empty()
	if out.looked.is_empty():
		for i: int in stocked:
			if i != back or stocked.size() == 1:
				out.looked.append(((things.call(i) as Array)[-1] as Transform3D).translated(Vector3(0.0, rise, 0.0)))
	var first := _first_back(backs)
	var turn := 0
	for k in takes:
		var from: Array = []
		# one taken after another has gone back comes from under it only where no other pile holds one
		for under: bool in [false, true]:
			for tries in stocked.size():
				var i := int(stocked[(turn + tries) % stocked.size()])
				if (i != back or k <= first or under) and not (things.call(i) as Array).is_empty():
					from = things.call(i)
					turn += tries + 1
					break
			if not from.is_empty():
				break
		out.taken.append(from.pop_back() if not from.is_empty() else Transform3D(Basis.IDENTITY, inner.get_center()))
	# the returns go on the top their pile has once those before them are taken
	if back >= 0:
		var left: Array = things.call(back)
		var plot: Vector2 = ((piles[back] as Dictionary)["rect"] as Rect2).get_center()
		var top: Transform3D = left[-1] if not left.is_empty() \
			else Transform3D(Basis.IDENTITY, Vector3(plot.x, inner.position.y + 0.001 - rise * 0.5, plot.y))
		out.piled = true
		out.back_at = top.origin + Vector3(0.0, rise, 0.0)
		out.back_turn = atan2(-top.basis.x.z, top.basis.x.x)
	for i in piles.size():
		out.rest.append_array(things.call(i))


## The first of those taken that is put back, or how many are taken where none is.
static func _first_back(backs: PackedByteArray) -> int:
	var at := backs.find(1)
	return at if at >= 0 else backs.size()


## How many are taken after the first one goes back: none of them may wait under it.
static func _late(backs: PackedByteArray) -> int:
	return maxi(0, backs.size() - _first_back(backs) - 1)


## How many the piles numbered [param which] hold between them.
static func _held(piles: Array, which: Array) -> int:
	var n := 0
	for i: int in which:
		n += ((piles[i] as Dictionary)["things"] as Array).size()
	return n

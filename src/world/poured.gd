extends RefCounted
class_name Poured

## Poured - a row whose copies lie loose in heaps ([constant Distribution.ROW] `poured`): its layout and law say where the mounds
## are and how large, as they would for a thing that is one, and its members are what they are heaped of. A hoard, a coal yard, a
## scree, a beach of shells: real things lying as they fell, every way there is, as deep as anybody sees into them, and nothing
## under that.
##
## HOW THEY LIE IS WORKED OUT ONCE, for a few squares of it, as real bodies poured and let settle ([PouredBake], a stage of the
## city's, [method settled]). Those squares are laid side by side over the ground of the mounds ([Heaps]), each turned its own way
## and tipped as the slope is ([method laid]): only as far off as a piece can be told from the next (`near`) and only where one of
## the place's cameras ever looks ([class Seen]); what lies deeper is left out, and what lies far off is the ground itself,
## wearing the same squares seen from above ([method ground], shaders/poured.gdshader), so the one becomes the other where it
## lies.
##
## LARGE MEMBERS - longer than [constant LARGE] pieces - are laid first, half sunk and leaning, and what is small is poured over
## them; each is drawn farther off the larger it is.
##
## WHAT PASSES THROUGH WHAT STANDS AMONG THEM IS LEFT OUT ([method crossed]): squares settled apart, and what is set down on them
## after, never met each other.
##
## Test: tests/world/poured_unit.gd, tests/world/poured_check.gd (the pour itself).

const SCHEMA := {"type": "record", "blurb": "Its copies lie loose in heaps: the layout and the law say where the mounds are and how wide, deep and tall (`w`, `d`, `h`: about a third as tall as wide, for loose stuff lies no steeper), and the members are what they are heaped of, each `long` as it says, `share` how common each is among those lying on top: a hoard is a hundred coins of three or four makes for every goblet. Mounds that overlap run into one another. One row is worth more than any thing modeled as a heap.", "fields": {
	"near": {"type": "centimeters", "min": 0.0, "default": 0.0,
		"blurb": "How far from the camera each piece is a thing of its own (m); past it they are drawn as ground of the same (0: as far as one can be told from the next)."},
	"deep": {"type": "whole", "min": 1, "max": 4, "default": 3, "blurb": "How many pieces down from the top are there."},
	"limp": {"type": "list", "of": {"type": "text"}, "default": [],
		"blurb": "Which of its members (`thing`) lie slack where they fell, never on edge or standing: a rope, a chain, a string of pearls, a cloth, each modeled lying flat."},
	"rough": {"type": "fraction", "default": 0.6, "blurb": "How broken the mounds are: 0 smooth, 1 slides and lumps all over."}}}
const LONG := {"type": "list", "default": [], "length": true, "of": {"type": "number"},
	"blurb": "Where its row is `poured`, how long one of it is, [least, most] (m)."}

## How many pieces a square is across, and how many squares there are.
const ACROSS := 22.0
const SQUARES := 4
## How many are poured for each square piece of ground, and how many of those lie on top.
const FILL := 4.7
const ON_TOP := 1.3
## The size past which a member is laid and not poured (pieces), how high the poured then stand, how far one is sunk in them (a
## share of its height), and how many tries it has to lie clear of the rest.
const LARGE := 2.2
const LEVEL := 1.2
const SUNK := Vector2(0.18, 0.5)
const TRIES := 24
## How far off level a limp one lies (degrees).
const SLACK := 7.0
## `near`, where a row does not say (pieces), how much of it is as deep as asked, and how much farther a large one is drawn.
const NEAR := 190.0
const DEEP_IN := 0.24
const FARTHER := 4.0
## How many times as many of them are drawn together as of other things: they lie so close that cut as small, a square is a step
## across and there are tens of thousands of them.
const TOGETHER := 7
## How many places of the eye's trail one takes from a drawing to the next ([constant TieredProps.STEPS]): two seconds.
const STEPS := 2
## The most corners a body has.
const CORNERS := 36
## A patch of the ground: how many cells across, how wide the finest cell is (pieces), and how near a camera is to one, in its own
## widths, before it is cut in four.
const CELLS := 24
const FINEST := 1.4
const CUT_NEAR := 1.6
## How far under what lies on it the ground is (pieces), and how far its edges hang (cells).
const UNDER := 0.35
const HEM := 1.0
## How often each way's camera is looked through, and how long the show is taken to be (s): where a camera goes is the same
## however long it takes over it.
const LOOKS := 16
const SHOW := 120.0
const VERSION := 1
## How a piece is felt for in what stands among the pieces ([method crossed]): along how many of its edges and out to how many of
## its corners, how much of each about its own middle (what only touches is left), how wide the squares it is looked for in are
## and how long a piece the others may not pass through (pieces: more than any of what the heap is mostly of), and how large a
## thing is made to feel through it, the engine finding nothing in faces under a hundredth.
const FELT := 12
const FELT_OUT := 14
const FELT_IN := 0.94
const FELT_CELL := 3.0
const SOLID := 1.2
const FELT_AS := 20.0
## How many squares are poured at once, where the squares poured are kept, and how much of them (bytes).
const AT_ONCE := 2
const KEPT := "user://cache/poured"
const KEPT_MOST := 512 * 1024 * 1024
static var _bake_code := CodeStamp.new("res://src/world/poured_bake.gd", ["PouredBake"], ["Files"],
	[["PouredBake", "_initialize"]])

const SHADER := preload("res://shaders/poured.gdshader")


## Where a place's cameras look from, all through its ways.
class Seen:
	var eyes := PackedVector3Array()
	var ways := PackedVector3Array()
	var half := PackedFloat32Array()       # half of how wide each sees, corner to corner (radians)

	## How near one of the views [param of] that sees any of a ball [param r] round [param at] is to it; INF where none does.
	func near(at: Vector3, r: float, of: PackedInt32Array) -> float:
		var out := INF
		for i in of:
			var to := at - eyes[i]
			var far := to.length()
			if far - r >= out:
				continue
			if far <= r * 1.5 or ways[i].angle_to(to) - asin(minf(r / far, 1.0)) < half[i]:
				out = maxf(far - r, 0.0)
		return out

	func all() -> PackedInt32Array:
		return PackedInt32Array(range(eyes.size()))

	## Those of the views [param of] that see any of that ball.
	func seeing(at: Vector3, r: float, of: PackedInt32Array) -> PackedInt32Array:
		var out := PackedInt32Array()
		for i in of:
			var to := at - eyes[i]
			var far := to.length()
			if far <= r * 1.5 or ways[i].angle_to(to) - asin(minf(r / far, 1.0)) < half[i]:
				out.append(i)
		return out


## The views of the ways through place [param file] (its `distributions.json`, drawn); null where it is not seen by those alone.
static func seen_of(file: Variant, seed: int) -> Seen:
	var ear := Earshot.of(file, seed, SHOW)
	if ear == null:
		return null
	var out := Seen.new()
	for w in ear.ways:
		for k in LOOKS:
			var s := ear.shot_of(w, w.from + w.lasts * k / (LOOKS - 1.0))
			out.eyes.append(s.eye)
			out.ways.append((s.at - s.eye).normalized())
			# (the frame's short side is the lens; an upright one sees nearly twice as far up as across)
			out.half.append(atan(tan(deg_to_rad(s.fov) * 0.5) * 2.05))
	return out


## Tiers [param tiers] as its pieces are drawn by.
static func tiers_for(tiers: Dictionary) -> Dictionary:
	var out := tiers.duplicate()
	out["crowd"] = int(tiers["crowd"]) * TOGETHER
	out["steps"] = STEPS
	return out


## What of row [param row] its pour is worked from, beside its members.
static func pour_from(row: Dictionary) -> Array:
	return [VERSION, row["key"], row["members"], (row["poured"] as Dictionary).get("deep", 3), row.get("colors", {})] \
		+ ([row["poured"]["limp"]] if (row["poured"] as Dictionary).has("limp") else [])


## What of place [param file] those are worked from.
static func views_from(file: Variant) -> Variant:
	return DataPath.at(file, ["world", "passes"], null)


## Whether row [param row] is one.
static func is_one(row: Dictionary) -> bool:
	return row.get("poured") is Dictionary


## What is wrong with row [param row], each line after [param at].
static func problems(row: Dictionary, at: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not is_one(row):
		return out
	for m: Dictionary in row["members"]:
		if (m.get("long", []) as Array).size() != 2:
			out.append("%s: it is poured, and \"%s\" does not say how `long` one is, [least, most]" % [at, m["thing"]])
	if row.get("moves") is Dictionary or row.get("cycle") is Dictionary or row.get("acts") is Dictionary:
		out.append("%s: what is poured lies still: no `moves`, `cycle` or `acts`" % at)
	return out


## How long a piece of [param row] is (cm): the middling one of its commonest member.
static func piece(row: Dictionary) -> float:
	var most := -1.0
	var out := 1.0
	for m: Dictionary in row["members"]:
		if float(m.get("share", 1.0)) > most:
			most = float(m.get("share", 1.0))
			out = (float(m["long"][0]) + float(m["long"][1])) * 0.5
	return maxf(out, 1e-6)


## Whether member [param m] of [param row] throws a shadow: a large one, which stands up out of the rest. What is small lies in
## the lee of its own kind, and there is far too much of it.
static func casts(row: Dictionary, m: Dictionary) -> bool:
	return (float(m["long"][0]) + float(m["long"][1])) * 0.5 > LARGE * piece(row)


# --- how they lie ----------------------------------------------------------------------------------------

## A member as it is poured: its faces about its middle, its longest side 1, each face's color and whose tint it takes.
static func thing_of(built: Dictionary, asked: Array) -> Dictionary:
	var f := TieredProps.faces_of(built, asked)
	var box: AABB = built["size"]
	var by := 1.0 / maxf(maxf(box.size.x, maxf(box.size.y, box.size.z)), 1e-9)
	var mid := box.get_center()
	var verts := PackedVector3Array()
	var tones := PackedColorArray()
	var slots := PackedByteArray()
	var v: PackedVector3Array = f["verts"]
	verts.resize(v.size())
	for i in v.size():
		verts[i] = (v[i] - mid) * by
	for i in range(0, v.size(), 3):
		tones.append((f["colors"] as PackedColorArray)[i])
		slots.append(int((f["parts"] as PackedFloat32Array)[i]))
	return {"points": corners(verts), "verts": verts, "tones": tones, "slots": slots}


## The corners of [param verts] farthest out every way there is, [constant CORNERS] at most.
static func corners(verts: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var had := {}
	for k in CORNERS:
		var y := 1.0 - 2.0 * (k + 0.5) / CORNERS
		var a := k * 2.39996323
		var way := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var best := -INF
		var at := Vector3.ZERO
		for p in verts:
			var d := p.dot(way)
			if d > best:
				best = d
				at = p
		var key := Vector3i((at * 4000.0).round())
		if not had.has(key):
			had[key] = true
			out.append(at)
	return out


## What [PouredBake] is asked for: row [param row]'s members as [method thing_of] has them, [param things], drawn by [param seed].
static func request(row: Dictionary, things: Array, seed: int) -> Dictionary:
	var grain := piece(row)
	var small: Array = []
	var large: Array = []
	var all := 0.0
	for i in (row["members"] as Array).size():
		var m: Dictionary = row["members"][i]
		var share := float(m.get("share", 1.0))
		if share <= 0.0 or (things[i] as Dictionary).is_empty():
			continue
		all += share
		var one := [i, share, float(m["long"][0]) / grain, float(m["long"][1]) / grain]
		(large if (float(one[2]) + float(one[3])) * 0.5 > LARGE else small).append(one)
	var squares: Array = []
	var wide := ACROSS + PouredBake.ROUND * 2.0
	var limp: Array = (row["poured"] as Dictionary).get("limp", [])
	var shares := 0.0
	for s: Array in small:
		shares += float(s[1])
	for k in SQUARES:
		var r := RandomNumberGenerator.new()
		r.seed = hash([seed, "poured", k])
		var laid: Array = []
		var spots: Array[Vector3] = []
		for one: Array in large:
			var many := float(one[1]) / all * ACROSS * ACROSS * ON_TOP
			for _n in int(floorf(many)) + int(r.randf() < many - floorf(many)):
				var size := lerpf(float(one[2]), float(one[3]), r.randf())
				var room := maxf(ACROSS * 0.5 - size * 0.35, 0.0)
				for _t in TRIES:
					var at := Vector2(r.randf_range(-room, room), r.randf_range(-room, room))
					if spots.any(func(s: Vector3) -> bool: return Vector2(s.x, s.y).distance_to(at) < (s.z + size) * 0.42):
						continue
					spots.append(Vector3(at.x, at.y, size))
					laid.append([int(one[0]), size, _leaning(things[int(one[0])], size, at, r,
						limp.has(row["members"][int(one[0])]["thing"]))])
					break
		var falls: Array = []
		if shares > 0.0:
			for _n in int(FILL * wide * wide):
				var f := r.randf() * shares
				for one: Array in small:
					f -= float(one[1])
					if f < 0.0 or one == small[-1]:
						# (a few makes of each size: a body's shape is its size's)
						falls.append([int(one[0]), lerpf(float(one[2]), float(one[3]), r.randi_range(0, 5) / 5.0)])
						break
		squares.append({"set": laid, "poured": falls, "seed": r.randi()})
	var told: Array = []
	for t: Dictionary in things:
		told.append(t if not t.is_empty() else {"points": PackedVector3Array(), "verts": PackedVector3Array(),
			"tones": PackedColorArray(), "slots": PackedByteArray()})
	return {"side": ACROSS, "deep": int((row["poured"] as Dictionary).get("deep", 3)), "things": told, "squares": squares}


# A large one as it came to lie: upright and leaning, or toppled, let into what it lies in; a [param limp] one down along it.
static func _leaning(thing: Dictionary, size: float, at: Vector2, r: RandomNumberGenerator, limp := false) -> Transform3D:
	var tilt := deg_to_rad(r.randf_range(4.0, 34.0) if r.randf() < 0.45 else r.randf_range(62.0, 112.0))
	if limp:
		tilt = fmod(tilt, deg_to_rad(SLACK))
	var a := r.randf() * TAU
	var turn := Basis(Vector3(cos(a), 0.0, sin(a)), tilt) * Basis(Vector3.UP, r.randf() * TAU)
	var lo := INF
	var hi := -INF
	for p: Vector3 in thing["points"]:
		var y := (turn * p).y * size
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return Transform3D(turn, Vector3(at.x, LEVEL - lerpf(lo, hi, lerpf(SUNK.x, SUNK.y, r.randf())), at.y))


## Row [param row]'s squares as they settled ([PouredBake]'s `squares`), its members [param things], each `{size, copied}` as a
## city's stage has them ({} for one there is none of): empty where they could not be poured. A worker's: it waits for other
## Godots, [constant AT_ONCE] at once.
##
## A SQUARE IS A MINUTE OF BODIES FALLING, so each is kept under exactly what is poured and the code that pours it, as soon as it
## has settled: whatever else of the place or of ghost's code changes, it is opened.
static func settled(row: Dictionary, things: Array, seed: int) -> Array:
	var asked := (row.get("colors", {}) as Dictionary).keys()
	var told: Array = things.map(func(b: Dictionary) -> Dictionary: return thing_of(b, asked) if not b.is_empty() else {})
	var req := request(row, told, seed)
	var squares: Array = req["squares"]
	var keys := keys_of(req)
	var kept := _kept()
	var out: Array = []
	var left: Array[int] = []
	for i in squares.size():
		out.append(kept.open(keys[i]) if not keys[i].is_empty() else null)
		if not out[i] is Dictionary:
			left.append(i)
	_swept(kept.folder())
	var going := {}                        # a square -> its process and its file
	while (not left.is_empty() or not going.is_empty()) and not Workers.quitting:
		while not left.is_empty() and going.size() < AT_ONCE:
			var i: int = left.pop_front()
			var of := req.duplicate()
			of["squares"] = [squares[i]]
			going[i] = _begun(of, kept.folder(), hash([seed, row["key"], i, Time.get_ticks_usec()]))
		OS.delay_msec(40)
		for i: int in going.keys():
			if int(going[i][0]) > 0 and Subprocess.alive(int(going[i][0])):
				continue
			var got: Array = _landed(String(going[i][1]))
			out[i] = got[0] if got.size() == 1 else null
			going.erase(i)
			if out[i] is Dictionary and not keys[i].is_empty() and KeptStages.writable():
				kept.write(keys[i], out[i])
				kept.prune(kept.most)
	if Workers.quitting or not out.all(func(sq: Variant) -> bool: return sq is Dictionary):
		if not Workers.quitting:
			push_warning("poured: %s could not be poured" % row["key"])
		return []
	return out


## What each square of [param req] ([method request]) is kept under: "" where nothing kept is to be trusted.
static func keys_of(req: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var code := _bake_code.now()
	for sq: Dictionary in req["squares"]:
		out.append(KeptStages.digest(["poured", code, req["side"], req["deep"], req["things"], sq]) if not code.is_empty()
			else "")
	return out


static func _kept() -> KeptStages:
	var out := KeptStages.new(KEPT)
	out.most = KEPT_MOST
	return out


# Squares [param req] being poured by a Godot of their own: its process, and what its files in [param dir] begin with.
static func _begun(req: Dictionary, dir: String, number: int) -> Array:
	DirAccess.make_dir_recursive_absolute(dir)
	var name := dir.path_join("%d_%x" % [OS.get_process_id(), number])
	req["out"] = name + ".bin"
	if not Files.write_bytes(name + ".request", var_to_bytes(req)).is_empty():
		return [0, name]
	return [Subprocess.start(OS.get_executable_path(), Subprocess.own_log("poured_bake_%d" % (number & 1))
		+ WorkAssembly._project_args()
		+ PackedStringArray(["--headless", "--audio-driver", "Dummy", "--fixed-fps", str(PouredBake.TICKS), "--script",
			"res://src/world/poured_bake.gd", "--", name + ".request"]), "poured"), name]


# What it wrote, its files taken away.
static func _landed(name: String) -> Array:
	var f := FileAccess.open(name + ".bin", FileAccess.READ)
	var got: Variant = bytes_to_var(f.get_buffer(f.get_length())) if f != null else null
	f = null
	for tail: String in [".request", ".bin"]:
		if FileAccess.file_exists(name + tail):
			DirAccess.remove_absolute(name + tail)
	return (got as Dictionary).get("squares", []) if got is Dictionary else []


# What a process ended in the middle of a pour left in [param dir], a day old, taken away.
static func _swept(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		var path := dir.path_join(f)
		if f.get_extension() in ["request", "bin"] and Time.get_unix_time_from_system() - FileAccess.get_modified_time(path) \
			> 86400:
			DirAccess.remove_absolute(path)


# --- laying them -----------------------------------------------------------------------------------------

## The numbers a square is chosen and turned by at [param i], [param j]: which of [param many], and how many quarters round
## (shaders/poured.gdshader has the same).
static func chosen(i: int, j: int, many: int) -> Vector2i:
	var h := _whole(_whole(i & 0xffffffff) ^ (j & 0xffffffff))
	return Vector2i(h % maxi(many, 1), (h >> 9) & 3)


static func _whole(x: int) -> int:
	x ^= x >> 15
	x = (x * 739982445) & 0xffffffff
	x ^= x >> 12
	x = (x * 695872825) & 0xffffffff
	return x ^ (x >> 15)


## The mounds of what row [param row] placed, [param placed]: the ground they are.
static func heaps_of(row: Dictionary, placed: Distribution.Placed, seed: int) -> Heaps:
	return Heaps.of(placed.at, placed.bottom, placed.size, placed.yaw, piece(row),
		float((row["poured"] as Dictionary).get("rough", 0.6)), hash([seed, placed.key]) & 0x7fffffff)


## The color of each part colored apart of thing [param i] of square [param k]: [param sets] by the row's `colors`.
static func _paints(row: Dictionary, sets: Dictionary, k: int, i: int, seed: int) -> PackedColorArray:
	var out := PackedColorArray()
	for part: Variant in row.get("colors", {}):
		var cs: ColorSets.ColorSet = sets.get(String((row["colors"] as Dictionary)[part]))
		var salt := hash([seed, part])
		out.append(cs.drawn(_dice(salt, k, i, 0), _dice(salt, k, i, 1), _dice(salt, k, i, 2), _dice(salt, k, i, 3))
			if cs != null else Color.WHITE)
	return out


static func _dice(salt: int, k: int, i: int, n: int) -> float:
	return float(_whole(_whole((salt & 0xffffffff) ^ (k * 7919 + n)) ^ i) & 0xffff) / 65535.0


static func _shaded(c: Color, by: float) -> Color:
	return Color(c.r * by, c.g * by, c.b * by)


## What row [param row] stood, [param placed], in place of its mounds: the pieces lying on them. [param squares] are [method
## settled]'s, [param boxes] each member's box, [param seen] its place's views (null: all of it is near), [param land] what is
## under it, for what lies inside that.
static func laid(row: Dictionary, placed: Distribution.Placed, squares: Array, boxes: Dictionary, sets: Dictionary, seed: int,
		seen: Seen, land: Landform) -> void:
	placed.copies = {}
	placed.heaps = heaps_of(row, placed, seed)
	if squares.is_empty() or placed.at.is_empty():
		return
	var said: Dictionary = row["poured"]
	var grain := piece(row)
	var near := float(said.get("near", 0.0))
	near = near if near > 0.0 else NEAR * grain
	var side := ACROSS * grain
	var keys: Array[String] = []
	var holds: Array[Transform3D] = []     # a member's own model, about its middle, its longest side 1 (m)
	for m: Dictionary in row["members"]:
		var vk := Distribution.variant_key(String(m["thing"]), 0, String(row["key"]))
		keys.append(vk)
		var box: AABB = boxes.get(vk, AABB(Vector3.ZERO, Vector3.ONE))
		var by := 1.0 / maxf(maxf(box.size.x, maxf(box.size.y, box.size.z)), 1e-9)
		holds.append(Transform3D(Basis.from_scale(Vector3.ONE * by), -box.get_center() * by))
	var lists: Array[InstancedProps.Copies] = []
	for vk in keys:
		if not placed.copies.has(vk) and boxes.has(vk):
			placed.copies[vk] = InstancedProps.Copies.new()
		lists.append(placed.copies.get(vk, InstancedProps.Copies.new()))
	var parts: Array = (row.get("colors", {}) as Dictionary).keys()
	var paints: Array = []
	for k in squares.size():
		var of: Array[PackedColorArray] = []
		for i in ((squares[k] as Dictionary)["of"] as PackedInt32Array).size():
			of.append(_paints(row, sets, k, i, seed))
		paints.append(of)
	for c: Array in _cells(placed.heaps, side, near * FARTHER, seen):
		var i: int = (c[0] as Vector2i).x
		var j: int = (c[0] as Vector2i).y
		var off := float(c[1])
		var pick := chosen(i, j, squares.size())
		var sq: Dictionary = squares[pick.x]
		var turn := Basis(Vector3.UP, pick.y * PI * 0.5)
		var mid := Vector2(i + 0.5, j + 0.5) * side
		var of: PackedInt32Array = sq["of"]
		var xf: PackedFloat32Array = sq["xf"]
		var top: PackedByteArray = sq["top"]
		var size: PackedFloat32Array = sq["size"]
		var shade: PackedFloat32Array = sq["shade"]
		for n in of.size():
			if off > near * clampf(size[n] / LARGE, 1.0, FARTHER) or off > near * DEEP_IN and top[n] == 0:
				continue
			var o := n * 12
			var at := turn * Vector3(xf[o + 9], 0.0, xf[o + 11]) * grain
			var x := mid.x + at.x
			var z := mid.y + at.z
			var up := placed.heaps.height_at(x, z)
			if is_nan(up) or land != null and land.height_at(x, z) > up + grain:
				continue
			var faces := placed.heaps.faces_at(x, z)
			var tip := _tipped(faces)
			var lies := tip * turn * Basis(Vector3(xf[o], xf[o + 1], xf[o + 2]), Vector3(xf[o + 3], xf[o + 4], xf[o + 5]),
				Vector3(xf[o + 6], xf[o + 7], xf[o + 8]))
			var where := Vector3(x, up, z) + faces * xf[o + 10] * grain
			var to := lists[of[n]]
			to.add(Transform3D(lies * Basis.from_scale(Vector3.ONE * size[n] * grain * 0.01), where * 0.01) * holds[of[n]],
				_shaded(Color.WHITE, shade[n]), 0.0, float(_whole(hash([i, j, n]) & 0xffffffff) & 0xffff) / 65535.0, 1.0)
			for p in parts.size():
				to.paint(String(parts[p]), _shaded((paints[pick.x] as Array[PackedColorArray])[n][p], shade[n]))
	for vk: String in placed.copies.keys():
		if (placed.copies[vk] as InstancedProps.Copies).count() == 0:
			placed.copies.erase(vk)


## Which of poured pieces [param copies] (a member's variant -> [InstancedProps.Copies]) pass through what stands among them - the
## things of [param stands], each `[its key in param faces, Transform3D]`, and the large ones poured, the larger first - by
## variant, their places in its list: each square settled by itself, and what a later row stood on them they never met. [param
## faces] is each one's faces as it is built, three points each (m), and [param grain] a piece (m).
static func crossed(copies: Dictionary, stands: Array, faces: Dictionary, grain: float) -> Dictionary:
	var edges := {}
	var spans := {}                        # a key -> its box
	var solids := {}
	for key: String in faces:
		spans[key] = _box_of(faces[key])
		edges[key] = _edges_of(faces[key])
	var by := {}                           # a square -> the pieces in it, [variant's number, which] one after the other
	var boxes: Array = []                  # a variant's number -> each piece's box
	var keys: Array = copies.keys()
	var cell := FELT_CELL * grain
	var large: Array = []                  # [key, xf, how large, variant's number, which]
	for k in keys.size():
		var of: InstancedProps.Copies = copies[keys[k]]
		var mid: Vector3 = (spans[keys[k]] as AABB).get_center()
		var longest: float = (spans[keys[k]] as AABB).get_longest_axis_size()
		var held: Array[AABB] = []
		for i in of.count():
			held.append(of.xforms[i] * (spans[keys[k]] as AABB))
			var at := ((of.xforms[i] * mid) / cell).floor()
			var here := Vector3i(at)
			var had: PackedInt32Array = by.get(here, PackedInt32Array())
			had.append(k)
			had.append(i)
			by[here] = had
			var size := longest * of.xforms[i].basis.x.length()
			if size > SOLID * grain:
				large.append([keys[k], of.xforms[i], size, k, i])
		boxes.append(held)
	large.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	var gone := {}                         # Vector2i(variant's number, which) -> true
	var all: Array = stands.map(func(s: Array) -> Array: return [s[0], s[1], INF, -1, -1]) + large
	for s: Array in all:
		if gone.has(Vector2i(s[3], s[4])):
			continue
		var into := (s[1] as Transform3D).affine_inverse()
		var grown := FELT_AS / maxf((spans[s[0]] as AABB).get_longest_axis_size(), 1e-9)
		var box := (s[1] as Transform3D) * (spans[s[0]] as AABB)
		var lo := Vector3i((box.position / cell).floor()) - Vector3i.ONE
		var hi := Vector3i((box.end / cell).floor()) + Vector3i.ONE
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				for z in range(lo.z, hi.z + 1):
					var had: Variant = by.get(Vector3i(x, y, z))
					if had == null:
						continue
					var here: PackedInt32Array = had
					for n in range(0, here.size(), 2):
						var who := Vector2i(here[n], here[n + 1])
						if not box.intersects((boxes[who.x] as Array[AABB])[who.y]) or gone.has(who) or who \
							== Vector2i(s[3], s[4]):
							continue
						var xf := (copies[keys[who.x]] as InstancedProps.Copies).xforms[who.y]
						if (spans[keys[who.x]] as AABB).get_longest_axis_size() * xf.basis.x.length() > float(s[2]):
							continue
						if not solids.has(s[0]):
							var made := TriangleMesh.new()
							made.create_from_faces(Transform3D(Basis().scaled(Vector3.ONE * grown), Vector3.ZERO)
								* (faces[s[0]] as PackedVector3Array))
							solids[s[0]] = made
						if _passes(solids[s[0]], (Transform3D(Basis().scaled(Vector3.ONE * grown), Vector3.ZERO) * into * xf)
							* (edges[keys[who.x]] as PackedVector3Array)):
							gone[who] = true
	var out := {}
	for k in keys.size():
		var which := PackedInt32Array()
		for who: Vector2i in gone:
			if who.x == k:
				which.append(who.y)
		out[keys[k]] = which
	return out


## [param copies] without those at [param gone].
static func without(copies: InstancedProps.Copies, gone: PackedInt32Array) -> InstancedProps.Copies:
	if gone.is_empty():
		return copies
	var left := {}
	for i in gone:
		left[i] = true
	var out := InstancedProps.Copies.new()
	for i in copies.count():
		if not left.has(i):
			out.take(copies, i)
	return out


static func _passes(solid: TriangleMesh, edges: PackedVector3Array) -> bool:
	for i in range(0, edges.size(), 2):
		if not solid.intersect_segment(edges[i], edges[i + 1]).is_empty():
			return true
	return false


static func _box_of(verts: PackedVector3Array) -> AABB:
	var out := AABB(verts[0], Vector3.ZERO) if not verts.is_empty() else AABB()
	for p in verts:
		out = out.expand(p)
	return out


# Some of the edges of `verts`, from its longest down to half as long, and the ways from its middle to its farthest corners all
# round, drawn in about its middle: two points each.
static func _edges_of(verts: PackedVector3Array) -> PackedVector3Array:
	var mid := _box_of(verts).get_center()
	var all: Array = []
	for i in range(0, verts.size() - 2, 3):
		for k in 3:
			var a := verts[i + k]
			var b := verts[i + (k + 1) % 3]
			all.append([a.distance_squared_to(b), a, b])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var many := 0
	while many < all.size() and float(all[many][0]) > float(all[0][0]) * 0.25:
		many += 1
	var out := PackedVector3Array()
	for i in mini(FELT, many):
		var e: Array = all[i * many / mini(FELT, many)]
		out.append(mid + ((e[1] as Vector3) - mid) * FELT_IN)
		out.append(mid + ((e[2] as Vector3) - mid) * FELT_IN)
	var took: Array[Vector3] = []
	for n in FELT_OUT:
		var best := mid
		var most := 0.0
		for v in verts:
			var apart := v.distance_to(mid)
			for t in took:
				apart = minf(apart, v.distance_to(t) * 1.6)
			if apart > most:
				most = apart
				best = v
		if most <= 1e-9:
			break
		took.append(best)
		out.append(mid)
		out.append(mid + (best - mid) * FELT_IN)
	return out


# Up turned to `faces`, the shortest way.
static func _tipped(faces: Vector3) -> Basis:
	var axis := Vector3.UP.cross(faces)
	return Basis(axis.normalized(), Vector3.UP.angle_to(faces)) if axis.length() > 1e-6 else Basis.IDENTITY


# The squares `side` wide that come within `near` of a view, each with how near: `[[Vector2i, distance], ...]` (cm).
static func _cells(heaps: Heaps, side: float, near: float, seen: Seen) -> Array:
	var over := heaps.covers()
	var out: Array = []
	var lo := Vector2i((over.position / side).floor())
	var hi := Vector2i((over.end / side).floor())
	if seen == null:
		for i in range(lo.x, hi.x + 1):
			for j in range(lo.y, hi.y + 1):
				out.append([Vector2i(i, j), 0.0])
		return out
	var by := {}                           # a square -> the views near enough to it
	var reach := int(ceilf(near / side)) + 1
	for v in seen.eyes.size():
		var eye := seen.eyes[v] * 100.0
		var c := Vector2i((Vector2(eye.x, eye.z) / side).floor())
		var ground := heaps.height_at(eye.x, eye.z)
		if not is_nan(ground) and absf(eye.y - ground) > near + 40.0 * heaps.grain:
			continue
		for i in range(maxi(c.x - reach, lo.x), mini(c.x + reach, hi.x) + 1):
			for j in range(maxi(c.y - reach, lo.y), mini(c.y + reach, hi.y) + 1):
				var at := Vector2i(i, j)
				var had: PackedInt32Array = by.get(at, PackedInt32Array())
				had.append(v)
				by[at] = had
	for at: Vector2i in by:
		var mid := (Vector2(at) + Vector2(0.5, 0.5)) * side
		var up := heaps.height_at(mid.x, mid.y)
		if is_nan(up):
			up = heaps.height_at(mid.x + side * 0.4, mid.y + side * 0.4)
			if is_nan(up):
				up = heaps.height_at(mid.x - side * 0.4, mid.y - side * 0.4)
			if is_nan(up):
				continue
		var off := seen.near(Vector3(mid.x, up, mid.y) * 0.01, side * 0.0085, by[at]) * 100.0
		if off < near:
			out.append([at, off])
	return out


## How far off copies of a member of [param row] whose longest are [param long] cm are drawn (m).
static func far_of(row: Dictionary, long: float) -> float:
	var grain := piece(row)
	var near := float((row["poured"] as Dictionary).get("near", 0.0))
	return (near if near > 0.0 else NEAR * grain) * clampf(long / grain / LARGE, 1.0, FARTHER) * 0.01


# --- the ground of them -----------------------------------------------------------------------------------

## The ground row [param row]'s pieces lie on, and all there is of them far off: a node of patches, the finer the nearer a view
## of [param seen] comes to each, wearing [param squares] looked down on. Null where nothing was poured.
static func ground(row: Dictionary, placed: Distribution.Placed, squares: Array, sets: Dictionary, seed: int, seen: Seen,
		land: Landform) -> Node3D:
	if squares.is_empty() or placed.heaps == null or placed.at.is_empty():
		return null
	var holder := Node3D.new()
	holder.name = "%s ground" % row["key"]
	var mat := material(row, squares, sets, seed)
	var grain := piece(row)
	var over := placed.heaps.covers()
	var finest := grain * FINEST * CELLS
	var wide := finest
	while wide < maxf(over.size.x, over.size.y) and wide < finest * 256.0:
		wide *= 2.0
	var lo := Vector2i((over.position / wide).floor())
	var hi := Vector2i((over.end / wide).floor())
	for i in range(lo.x, hi.x + 1):
		for j in range(lo.y, hi.y + 1):
			_patched(holder, mat, placed.heaps, land, Vector2(i, j) * wide, wide, finest, seen, seen.all() if seen != null
				else PackedInt32Array())
	return holder


static func _patched(holder: Node3D, mat: Material, heaps: Heaps, land: Landform, at: Vector2, wide: float, finest: float,
		seen: Seen, views: PackedInt32Array) -> void:
	if not heaps.covers().intersects(Rect2(at, Vector2(wide, wide))):
		return
	var off := 0.0
	if seen != null:
		# (how high it stands is asked only of what is near: a tall box holds the rest)
		var lowest := INF
		var highest := -INF
		for k in 9:
			var up := heaps.height_at(at.x + wide * (0.1 + 0.4 * (k % 3)), at.y + wide * (0.1 + 0.4 * (k / 3)))
			if not is_nan(up):
				lowest = minf(lowest, up)
				highest = maxf(highest, up)
		if lowest == INF and wide <= finest * 1.01:
			return
		var mid := Vector3(at.x + wide * 0.5, (lowest + highest) * 0.5 if lowest < INF else 0.0, at.y + wide * 0.5) * 0.01
		var r := (wide * 0.72 + (highest - lowest if lowest < INF else wide)) * 0.01
		if lowest < INF:
			views = seen.seeing(mid, r, views)
			if views.is_empty():
				return
			off = seen.near(mid, r, views) * 100.0
	if wide > finest * 1.01 and off < wide * CUT_NEAR:
		for k in 4:
			_patched(holder, mat, heaps, land, at + Vector2(k & 1, k >> 1) * wide * 0.5, wide * 0.5, finest, seen, views)
		return
	var mesh := _patch(heaps, land, at, wide)
	if mesh == null:
		return
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	holder.add_child(node)


# One patch, its edges hanging, so no gap shows beside a coarser one. Null where there is none of it.
static func _patch(heaps: Heaps, land: Landform, at: Vector2, wide: float) -> ArrayMesh:
	var n := CELLS + 3
	var cell := wide / CELLS
	# (one more all round, for the slope at the edge)
	var ups := PackedFloat32Array()
	for j in n:
		for i in n:
			ups.append(heaps.height_at(at.x + (i - 1) * cell, at.y + (j - 1) * cell))
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var there := PackedByteArray()
	for j in n:
		for i in n:
			var hem := i == 0 or j == 0 or i == n - 1 or j == n - 1
			var ci := clampi(i, 1, n - 2)
			var cj := clampi(j, 1, n - 2)
			var k := cj * n + ci
			var x := at.x + (ci - 1) * cell
			var z := at.y + (cj - 1) * cell
			var up := ups[k]
			var none := is_nan(up) or land != null and land.height_at(x, z) > up + cell * 2.0 + heaps.grain
			there.append(0 if none else 1)
			var l := ups[k - 1]
			var r := ups[k + 1]
			var b := ups[k - n]
			var f := ups[k + n]
			l = up if is_nan(l) else l
			r = up if is_nan(r) else r
			b = up if is_nan(b) else b
			f = up if is_nan(f) else f
			normals.append(Vector3(l - r, 2.0 * cell, b - f).normalized() if not none else Vector3.UP)
			up = 0.0 if none else up - heaps.grain * UNDER - (cell * HEM if hem else 0.0)
			verts.append(Vector3(x, up, z) * 0.01)
	var idx := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			if there[a] + there[a + 1] + there[a + n] + there[a + n + 1] == 4:
				idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	if idx.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, 0])
	return out


## What that ground wears: the squares looked down on, each piece in the color it is drawn in near by, side by side in one
## picture, and beside it the way each faces and how high it lies.
static func material(row: Dictionary, squares: Array, sets: Dictionary, seed: int) -> ShaderMaterial:
	var px := PouredBake.PX
	var tones := PackedByteArray()
	var faces := PackedByteArray()
	for k in squares.size():
		var sq: Dictionary = squares[k]
		var ids: PackedInt32Array = sq["ids"]
		var own: PackedByteArray = sq["tones"]
		var slots: PackedByteArray = sq["slots"]
		var way: PackedByteArray = sq["faces"]
		var high: PackedFloat32Array = sq["high"]
		var shade: PackedFloat32Array = sq["shade"]
		var paints := {}
		for i in px * px:
			var c := Color8(own[i * 3], own[i * 3 + 1], own[i * 3 + 2])
			var id := ids[i]
			if id >= 0:
				if not paints.has(id):
					paints[id] = _paints(row, sets, k, id, seed)
				var slot := int(slots[i])
				if slot > 0 and slot <= (paints[id] as PackedColorArray).size():
					c = c * (paints[id] as PackedColorArray)[slot - 1]
				c = _shaded(c, shade[id])
			tones.append_array([c.r8, c.g8, c.b8, 255])
			# (in the hollows between the pieces it is dark)
			faces.append_array([way[i * 3], way[i * 3 + 1], way[i * 3 + 2],
				int(clampf(0.5 + high[i] * 0.5, 0.0, 1.0) * 255.0)])
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	for told: Array in [["tones", tones], ["faces", faces]]:
		var img := Image.create_from_data(px, px * squares.size(), false, Image.FORMAT_RGBA8, told[1])
		img.generate_mipmaps()
		var tex := ImageTexture.create_from_image(img)
		MadeOf.tell(tex, img)
		mat.set_shader_parameter(told[0], tex)
	mat.set_shader_parameter("many", squares.size())
	mat.set_shader_parameter("side", ACROSS * piece(row) * 0.01)
	mat.set_shader_parameter("own", px)
	mat.set_shader_parameter("piece", piece(row) * 0.01)
	return mat

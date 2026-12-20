extends RefCounted
class_name Aprons

## Aprons - the ground people have made round what they built: worn earth, gravel, concrete round a building's foot, and a path of
## the same from its front to the nearest lane (a row's `apron`, [constant SCHEMA]); and whole places of it, a yard, a square, an
## arena (a land's `grounds`, [constant PATCH]). Each is one of [constant GROUNDS], drawn by the land's own shader
## (shaders/land.gdshader) from one picture from above ([method of]: which ground, and how surely), its edge broken as that
## ground's is. Nothing grows on it ([Undergrowth]).
##
##   var worn := Aprons.of(placed, land.spec.get("grounds", []), Aprons.lines_of(placed, courses))
##
## Pure. Test: tests/world/aprons_unit.gd.

## The kinds of ground, by the number the shader knows each by.
const GROUNDS := {
	"dirt": {"code": 1, "label": "Worn earth", "blurb": "Bare earth trodden hard, its edge ragged with grass."},
	"gravel": {"code": 2, "label": "Gravel", "blurb": "Pea gravel: small pale stones, scattered thin at its edge."},
	"concrete": {"code": 3, "label": "Concrete", "blurb": "Poured slabs with joints between them, stained, its edge straight."},
	"blacktop": {"code": 4, "label": "Blacktop", "blurb": "Tarmac, patched and cracked."},
	"flagstones": {"code": 5, "label": "Flagstones", "blurb": "Flat stones of many shapes with earth between them."},
	"sand": {"code": 6, "label": "Packed sand",
		"blurb": "Flat brown sand, beaten hard and raked: an arena's floor, a drill yard's."},
	"lawn": {"code": 7, "label": "Lawn",
		"blurb": "Grass kept short and green, the stripes of its mowing in it, its edge cut clean."},
}
## How far apart two kinds' codes are in the picture's red.
const APART := 30
const SCHEMA := {"type": "record", "blurb": "The ground people have made round each copy, where nothing grows: worn, graveled or paved, and a path of it from its front to the nearest lane. For whatever is lived or worked in.", "fields": {
	"ground": {"type": "choice", "options": ["dirt", "gravel", "concrete", "blacktop", "flagstones", "sand", "lawn"],
		"default": "dirt",
		"blurb": "What it is: `dirt` round a cottage or a barn, `gravel` a villa's, `concrete` a works', a prison's or a quay's, `blacktop` a garage's, `flagstones` a church's or an inn's, `sand` a drill yard's, `lawn` a great house's."},
	"wide": {"type": "centimeters", "max": 40.0, "default": 1.6, "blurb": "How far out from its walls it reaches (m)."},
	"path": {"type": "centimeters", "max": 12.0, "default": 1.4,
		"blurb": "How wide the path from its front to the nearest lane is (m); 0 none."},
	"far": {"type": "centimeters", "max": 200.0, "default": 40.0,
		"blurb": "The farthest a lane may be for a path to lead to it (m)."}}}
const PATCH := {"type": "record", "fields": {
	"at": {"type": "vec2", "length": true, "required": true, "blurb": "Its middle, [x, z] (m)."},
	"size": {"type": "vec2", "length": true, "required": true, "blurb": "How wide and how deep it is (m)."},
	"shape": {"type": "choice", "options": ["round", "square"], "default": "round", "blurb": "An oval, or a rectangle."},
	"turn": {"type": "degrees", "min": -360.0, "default": 0.0, "blurb": "How far it is turned."},
	"inner": {"type": "fraction", "max": 0.98, "default": 0.0,
		"blurb": "How much of it is left as it was in the middle, a share of its size: 0.8 a ring, a border round a court."},
	"aboard": {"type": "toggle", "default": false,
		"blurb": "Where the land is `torn`, whether it is on the piece that hangs over the crater and not on the ground under it."},
	"ground": {"type": "choice", "options": ["dirt", "gravel", "concrete", "blacktop", "flagstones", "sand", "lawn"],
		"default": "dirt",
		"blurb": "What it is."}}}
const PATCHES := {"type": "list", "of": PATCH}
const PATCHES_MOST := 24

## The picture's pixels along a side at most, the finest one is (cm), and how far from the middle it may reach (cm).
const PX := 3072
const FINE := 0.35
const REACH := 1100.0
## How far past a ground's edge the picture tells of it (cm): the shader breaks the edge up within this.
const SOFT := 1.6
## The squares lanes are found by (cm), and how far apart two points of one are kept.
const CELL := 12.0
## The most yards laid on one thread.
const FEW := 400


## What is wrong with a land's [param said] `grounds`, a line each.
static func problems(said: Variant, at: String) -> PackedStringArray:
	var out := Schema.problems(said, PATCHES, at)
	if out.is_empty() and (said as Array).size() > PATCHES_MOST:
		out.append("%s: at most %d" % [at, PATCHES_MOST])
	return out


## The lanes of [param placed] and the roads along [param courses], as [method Distribution._lane_near] finds them.
static func lines_of(placed: Array[Distribution.Placed], courses: Array[Courses.Line]) -> Array:
	var lanes := Layouts.Buckets.new(CELL)
	var widths: Array[float] = []
	for c in courses:
		if float(c.spec.get("road", 0.0)) > 0.0:
			Distribution._road_in(c, lanes, widths, REACH)
	for p in placed:
		Distribution._lanes_in(p, lanes, widths)
	return [lanes, widths]


## Those of a land's patches [param said] that are `aboard` a torn piece of it, or those that are not.
static func patches(said: Array, aboard: bool) -> Array:
	return said.filter(func(p: Variant) -> bool: return p is Dictionary and bool((p as Dictionary).get("aboard", false)) == aboard)


## The grounds of [param placed] and the [param laid] of them written for the land, as a picture from above: `{image, rect}`
## (two bytes a pixel, which ground and how surely it is there, half at its edge; meters), {} with none. [param lines] are the
## lanes paths lead to ([method lines_of]).
static func of(placed: Array[Distribution.Placed], laid: Array, lines: Array) -> Dictionary:
	# each a rectangle or an oval: its middle, its half sizes, its turn, its ground, and whether it is round
	var at := PackedVector2Array()
	var half := PackedVector2Array()
	var turned := PackedFloat32Array()
	var code := PackedInt32Array()
	var hollow := PackedFloat32Array()
	var put := func(where: Vector2, halves: Vector2, yaw: float, ground: int, inner := 0.0) -> void:
		if maxf(absf(where.x), absf(where.y)) < REACH:
			at.append(where)
			half.append(halves)
			turned.append(yaw)
			code.append(ground)
			hollow.append(inner)
	for patch: Dictionary in laid:
		var f: Dictionary = Schema.filled(patch, PATCH)
		var sort := int(GROUNDS[f["ground"]]["code"])
		put.call(Vector2(float(f["at"][0]), float(f["at"][1])), Vector2(float(f["size"][0]), float(f["size"][1])) * 0.5,
			deg_to_rad(float(f["turn"])), -sort if String(f["shape"]) == "round" else sort, float(f["inner"]))
	var written := at.size()
	for p in placed:
		if p.apron.is_empty() or p.moving or p.aboard:
			continue
		var f: Dictionary = p.apron
		var sort := int(GROUNDS[f["ground"]]["code"])
		var wide := float(f["wide"])
		var path := float(f["path"])
		for j in p.count():
			var yaw := deg_to_rad(p.yaw[j])
			var walls := Vector2(p.size[j].x, p.size[j].z) * 0.5
			put.call(p.at[j], walls + Vector2.ONE * wide, yaw, sort)
			if path <= 0.0 or lines.is_empty():
				continue
			var front := p.at[j] + Vector2(0.0, walls.y).rotated(-yaw)
			var to := nearest(front, lines[0], float(f["far"]))
			if to.is_finite() and to.distance_to(front) > wide:
				var way := to - front
				put.call(front + way * 0.5, Vector2(path * 0.5, way.length() * 0.5 + wide * 0.5), way.angle_to(Vector2.DOWN),
					sort)
	if at.is_empty():
		return {}
	var box := Rect2(at[0], Vector2.ZERO)
	for k in at.size():
		box = box.merge(Rect2(at[k], Vector2.ZERO).grow(half[k].length() + SOFT * 2.0))
	var px := maxf(maxf(box.size.x, box.size.y) / float(PX), FINE)
	var nx := ceili(box.size.x / px)
	var nz := ceili(box.size.y / px)
	# (the surest wins, and of two as sure the first: the last is laid first, and what comes after may take its place)
	var yards: Array[Laid] = []
	for k in range(at.size() - 1, written - 1, -1):
		yards.append(Laid.new(at[k], half[k], turned[k], code[k], hollow[k], box.position, px))
	# (thousands of yards: a band of the picture to each of several threads)
	var many := clampi(OS.get_processor_count() - 3, 1, 5) if yards.size() > FEW else 1
	var bands: Array[Thread] = []
	for b in range(1, many):
		bands.append(Thread.new())
		bands[-1].start(_band.bind(yards, nx, nz * b / many, nz * (b + 1) / many))
	var data := _band(yards, nx, 0, nz / many)
	for band in bands:
		data.append_array(band.wait_to_finish() as PackedByteArray)
	var image := Image.create_from_data(nx, nz, false, Image.FORMAT_RG8, data)
	for k in range(written - 1, -1, -1):
		Laid.new(at[k], half[k], turned[k], code[k], hollow[k], box.position, px).onto(image)
	return {"image": image, "rect": Rect2(box.position * 0.01, Vector2(nx, nz) * px * 0.01)}


# The rows from [param y0] to [param y1] of a picture [param nx] wide with [param yards] laid on it, two bytes a pixel.
static func _band(yards: Array[Laid], nx: int, y0: int, y1: int) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(nx * (y1 - y0) * 2)
	for one in yards:
		var over := one.over(nx, y1)
		if over.end.y <= y0 or over.size.x <= 0:
			continue
		# ([method Laid.off_at], a yard a whole rectangle, worked here: threads that ask one thing over and over wait for each
		# other)
		var mid := one.mid
		var half := one.half
		var turn := one.turn
		var soft := one.soft
		var red := one.red
		var from := over.position.x
		var to := over.end.x
		for y in range(maxi(over.position.y, y0), over.end.y):
			var dy := y + 0.5 - mid.y
			var i := ((y - y0) * nx + from) * 2
			for x in range(from, to):
				var dx := x + 0.5 - mid.x
				var off := maxf(absf(dx * turn.x - dy * turn.y) - half.x, absf(dx * turn.y + dy * turn.x) - half.y)
				var sure := int(clampf(0.5 - off / soft * 0.5, 0.0, 1.0) * 255.0)
				if sure > 0 and sure >= data[i + 1]:
					data[i] = red
					data[i + 1] = sure
				i += 2
	return data


## One ground laid in the picture: a rectangle or an oval, whole or a ring.
class Laid:
	## A written one may be a whole park: what is all inside it or all out is told a square of so many pixels at a time.
	const SQUARE := 24

	var mid := Vector2.ZERO
	var half := Vector2.ONE
	var turn := Vector2.RIGHT
	var soft := 1.0
	var oval := false
	var hollow := 0.0
	var red := 0

	func _init(at: Vector2, halves: Vector2, turned: float, code: int, inner: float, from: Vector2, px: float) -> void:
		mid = (at - from) / px
		half = halves / px
		turn = Vector2.from_angle(turned)
		soft = maxf(SOFT / px, 0.75)
		oval = code < 0
		hollow = inner
		red = absi(code) * APART

	## The pixels of a picture [param nx] by [param nz] it may touch.
	func over(nx: int, nz: int) -> Rect2i:
		var ext := Vector2(absf(turn.x) * half.x + absf(turn.y) * half.y, absf(turn.y) * half.x + absf(turn.x) * half.y) \
			+ Vector2.ONE * soft
		var lo := Vector2i(maxi(floori(mid.x - ext.x), 0), maxi(floori(mid.y - ext.y), 0))
		return Rect2i(lo, Vector2i(mini(ceili(mid.x + ext.x) + 1, nx), mini(ceili(mid.y + ext.y) + 1, nz)) - lo)

	## How far outside its edge a place [param dx], [param dy] from its middle is (pixels; inside, below 0), never more than it
	## is.
	func off_at(dx: float, dy: float) -> float:
		var qx := absf(dx * turn.x - dy * turn.y)
		var qy := absf(dx * turn.y + dy * turn.x)
		var off := (sqrt(qx * qx / (half.x * half.x) + qy * qy / (half.y * half.y)) - 1.0) * minf(half.x, half.y) if oval \
			else maxf(qx - half.x, qy - half.y)
		if hollow > 0.0:
			var g := half * hollow
			off = maxf(off, (1.0 - sqrt(qx * qx / (g.x * g.x) + qy * qy / (g.y * g.y))) * minf(g.x, g.y) if oval \
				else -maxf(qx - g.x, qy - g.y))
		return off

	## How surely it is at pixel [param x], [param y] (0 to 255).
	func sure_at(x: int, y: int) -> int:
		return int(clampf(0.5 - off_at(x + 0.5 - mid.x, y + 0.5 - mid.y) / soft * 0.5, 0.0, 1.0) * 255.0)

	## It laid on [param image], a square at a time: filled where it is all inside, passed over where none of it is, and pixel by
	## pixel along its edge.
	func onto(image: Image) -> void:
		var all := over(image.get_width(), image.get_height())
		var ground := Color8(red, 255, 0)
		for y0 in range(all.position.y, all.end.y, SQUARE):
			for x0 in range(all.position.x, all.end.x, SQUARE):
				var square := Rect2i(x0, y0, SQUARE, SQUARE).intersection(all)
				var far := square.size.length() * 0.5 + soft + 0.01
				var off := off_at(x0 + square.size.x * 0.5 - mid.x, y0 + square.size.y * 0.5 - mid.y)
				if off > far:
					continue
				if off < -far:
					image.fill_rect(square, ground)
					continue
				for y in range(square.position.y, square.end.y):
					for x in range(square.position.x, square.end.x):
						var sure := sure_at(x, y)
						if sure > 0 and sure >= image.get_pixel(x, y).g8:
							image.set_pixel(x, y, Color8(red, sure, 0))


## The place on a lane of [param lanes] nearest [param p], no farther than [param far] cm; infinite where there is none.
static func nearest(p: Vector2, lanes: Layouts.Buckets, far: float) -> Vector2:
	var best := far
	var out := Vector2.INF
	for r in ceili(far / CELL) + 1:
		if best < float(r - 1) * CELL:
			break
		for cell in lanes.ring(p, r):
			for e: Array in cell:
				var from: Vector2 = e[2]
				var q := Geometry2D.get_closest_point_to_segment(p, from, (e[0] as Vector2) * 2.0 - from)
				if q.distance_to(p) < best:
					best = q.distance_to(p)
					out = q
	return out

extends RefCounted
class_name LineNet

## LineNet - a net of lines hung between supports: power lines down a street from pole to pole, a drop to every house, a tangle
## put up by hand, cables run along walls, lines of flags over a street - or none. How it is hung is a KIND, a file of
## data/draws/ `lines_*` whose `lines` draws [constant FIELDS] ([method how_of]), and any of them may be set by whoever uses it.
## Centimeters, x and z over the ground and heights between; the distribution layout `strung` ([Distribution]) hangs one, drawn by
## [HungLines].
##
## What holds a line is a SUPPORT: a thing stood for it (a pole: its prop's `holds`, points in its own space, or the middle of its
## top) and a house's wall, at the middle of the side that looks where the line goes ([method WallSpots.wall_at]), or its ridge
## where no wall has a way out. The net ([method strung]):
##
## - TRUNKS join supports into runs, nearest first, two a support, along the way its things face first; then runs are joined to
##   each other over the crossings between them (`cross`).
## - each house served joins the nearest support with room for it, else a house served already. With `served` 1 none is left out:
##   a house none of these reach has a pole stood for it on the way, and what is still apart is joined, so all of it is one net.
## - needless lines (`mess`), ends left hanging (`loose`), and lines from a wall to the wall it faces (`across`).
##
## A line is clear of what stands - the tops of it laid on a grid once ([class Tops]) - and of the ground by `over`; one with no
## clear way is hung tighter, then another way, and only `touch` lets it lie on a roof. Near things are found in squares, never
## by asking every other: the whole is about linear in the houses.
##
## Test: tests/world/line_net_unit.gd.

const PREFIX := "lines_"
## What a line is for, as [member Net.sort] says it.
enum {TRUNK, DROP, OVER, MESS, LOOSE, WALL}
const SORTS := ["trunk", "drop", "over", "mess", "loose", "wall"]

const FIELDS := {"type": "record", "fields": {
	"through": {"type": "choice", "options": ["none", "air", "walls"], "default": "none",
		"blurb": "`air` hung from support to support, `walls` run along the houses' walls from corner to corner, `none` no lines at all."},
	"span": {"type": "centimeters", "min": 0.5, "max": 400.0, "default": 26.0,
		"blurb": "The longest line between two supports (m)."},
	"drop": {"type": "centimeters", "min": 0.5, "max": 400.0, "default": 14.0, "blurb": "The longest line to a house (m)."},
	"trunks": {"type": "fraction", "default": 1.0, "blurb": "How many of the runs from support to support are hung."},
	"cross": {"type": "fraction", "default": 1.0, "blurb": "How many of the runs that could be joined over a crossing are."},
	"served": {"type": "fraction", "default": 0.0,
		"blurb": "The share of the houses a line goes to. At 1 every one, all in one net: a pole is stood wherever none is near."},
	"room": {"type": "whole", "min": 1, "max": 64, "default": 6, "blurb": "The most houses one support serves."},
	"side": {"type": "vec2", "default": [1.0, 1.0],
		"blurb": "How many lines run side by side between two supports, least and most."},
	"slack": {"type": "vec2", "default": [0.004, 0.012],
		"blurb": "How much longer than its span a line is, least and most, a share of it: 0.002 tight, 0.01 an even sag, 0.08 dangling; below 0 it arches up as much instead."},
	"uneven": {"type": "fraction", "default": 0.1, "blurb": "How differently lines side by side hang: 0 all alike."},
	"mess": {"type": "fraction", "default": 0.0, "blurb": "Needless lines beside the rest, a share of them."},
	"touch": {"type": "fraction", "default": 0.0,
		"blurb": "How many of the lines with no clear way are hung all the same, over a roof or through a tree."},
	"over": {"type": "centimeters", "max": 60.0, "default": 2.4, "blurb": "How high over the ground a line keeps (m)."},
	"thick": {"type": "centimeters", "min": 0.002, "max": 2.0, "default": 0.035, "blurb": "How thick a line is (m)."},
	"loose": {"type": "vec2", "default": [0.0, 0.0], "blurb": "Ends left hanging at a support, least and most."},
	"loose_long": {"type": "vec2", "length": true, "default": [0.8, 2.5], "blurb": "How long those are (m)."},
	"across": {"type": "fraction", "default": 0.0,
		"blurb": "The share of the houses with a line straight over the street to the wall they face."},
	"across_span": {"type": "vec2", "length": true, "default": [3.0, 14.0],
		"blurb": "The narrowest and widest street those cross (m): the wide ones are high streets and squares."},
	"apart": {"type": "centimeters", "max": 200.0, "default": 8.0, "blurb": "How far apart those are at the least (m)."},
	"pole": {"type": "centimeters", "min": 0.5, "max": 100.0, "default": 8.0,
		"blurb": "How tall the poles it stands itself are (m)."}}}

## The most lines a net has, and the most poles it stands itself.
const MOST := 60000
const POLES_MOST := 4000
## How many squares the grid of tops has at the most, and the smallest of them (cm).
const TOPS_MOST := 2400000
const TOPS_LEAST := 0.6
## How far over what stands a line passes, and how far from its own ends it is not asked (cm).
const CLEARS := 0.08
const AT_END := 0.95
## Where up a wall a line is made fast, shares of the house's height tried in turn.
const MADE_FAST := [0.86, 0.74, 0.62, 0.5, 0.4]
## How far over a ridge a line held there is (cm), and how far out of a wall (cm).
const MAST := 0.35
const OUT := 0.05


## How high what stands reaches over each place, in squares.
class Tops:
	extends RefCounted
	var _cell := 1.0
	var _from := Vector2.ZERO
	var _n := Vector2i.ZERO
	var _top := PackedFloat32Array()

	func _init(over: Rect2) -> void:
		_cell = maxf(LineNet.TOPS_LEAST, sqrt(over.get_area() / LineNet.TOPS_MOST))
		_from = over.position
		_n = Vector2i((over.size / _cell).ceil()) + Vector2i.ONE
		_top.resize(_n.x * _n.y)
		_top.fill(-INF)

	## A thing standing at [param at] filled in: its half width and depth, its turn (radians) and its top.
	func stand(at: Vector2, half: Vector2, yaw: float, top: float) -> void:
		var c := cos(yaw)
		var s := sin(yaw)
		var reach := Vector2(absf(c) * half.x + absf(s) * half.y, absf(s) * half.x + absf(c) * half.y)
		var lo := Vector2i(((at - reach - _from) / _cell).floor()).max(Vector2i.ZERO)
		var hi := Vector2i(((at + reach - _from) / _cell).floor()).min(_n - Vector2i.ONE)
		# (each row of squares: the stretch of it between both pairs of sides)
		var off := at.x - _from.x
		for y in range(lo.y, hi.y + 1):
			var dz := _from.y + (y + 0.5) * _cell - at.y
			var a := -reach.x
			var b := reach.x
			if absf(c) > 1e-4:
				var m := dz * s / c
				var w := half.x / absf(c)
				a = maxf(a, m - w)
				b = minf(b, m + w)
			elif absf(dz * s) > half.x:
				continue
			if absf(s) > 1e-4:
				var m := -dz * c / s
				var w := half.y / absf(s)
				a = maxf(a, m - w)
				b = minf(b, m + w)
			elif absf(dz * c) > half.y:
				continue
			for i in range(y * _n.x + maxi(ceili((a + off) / _cell - 0.5), lo.x), y * _n.x
				+ mini(floori((b + off) / _cell - 0.5), hi.x) + 1):
				if _top[i] < top:
					_top[i] = top

	func over(x: float, z: float) -> float:
		var i := int((x - _from.x) / _cell)
		var j := int((z - _from.y) / _cell)
		return _top[j * _n.x + i] if i >= 0 and j >= 0 and i < _n.x and j < _n.y else -INF


## What was hung: each line's two ends (x, height, z), how far its middle hangs under the line between them (below 0: over it),
## what it is for and its own number.
class Net:
	extends RefCounted
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var sag := PackedFloat32Array()
	var sort := PackedByteArray()
	var own := PackedFloat32Array()
	var thick := 0.03
	## The poles it stood itself: where each is, its foot's height and the way its run goes (degrees).
	var poles := PackedVector3Array()
	var pole_yaw := PackedFloat32Array()
	## Which houses were to be served, and the part of the net each is in (the same number: joined; -1 in none).
	var asked := PackedByteArray()
	var part := PackedInt32Array()
	## How many lines lie on something.
	var touching := 0

	func count() -> int:
		return a.size()

	## How many houses that were to be served are in no net, or in another than the most of them.
	func unserved() -> int:
		var many := {}
		for j in asked.size():
			if asked[j] == 1 and part[j] >= 0:
				many[part[j]] = int(many.get(part[j], 0)) + 1
		var most := 0
		for k: int in many:
			most = maxi(most, int(many[k]))
		return asked.count(1) - most

	## The place [param f] (0 to 1) along line [param i].
	func at(i: int, f: float) -> Vector3:
		return a[i].lerp(b[i], f) + Vector3.DOWN * sag[i] * 4.0 * f * (1.0 - f)


## A thing lines may hold to, other than a house: where it stands, its foot's height, the way it faces (radians) and its holds.
class Support:
	extends RefCounted
	var at := Vector2.ZERO
	var foot := 0.0
	var yaw := 0.0
	var holds := PackedVector3Array()
	var runs: Array[Vector2] = []      # the ways its trunks go
	var serves := 0


## Every kind of net there is, as its chooser is told: `[{key, label, blurb}]`.
static func told() -> Array:
	return AirField.told(PREFIX)


## What is wrong with kind [param kind] and what is set over it [param how], a line each.
static func problems(kind: String, how: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if not kind.is_empty() and not AirField.files(PREFIX).has(PREFIX + kind.trim_prefix(PREFIX)):
		out.append("kind: \"%s\" is no kind of lines (%s)" % [kind, ", ".join(PackedStringArray(AirField.files(PREFIX).keys()))])
	if how != null:
		out.append_array(Schema.problems(how, FIELDS, "how"))
	return out


## Kind [param kind] as number [param seed] draws it, [param how] set over it, every field filled.
static func how_of(kind: String, how: Variant, seed: int) -> Dictionary:
	var said := {}
	var key := PREFIX + kind.trim_prefix(PREFIX)
	if not kind.is_empty() and AirField.files(PREFIX).has(key):
		said = Draws.of(key, "lines", seed) as Dictionary
	if how is Dictionary:
		said.merge(how as Dictionary, true)
	return Schema.filled(said, FIELDS)


# --- a distribution's ------------------------------------------------------------------------------

## A prop's own holds [param said] (`[[x, y, z], ...]`, cm, in the space its parts are written in) as shares of its box as built
## [param b] ([method Props.build]): from its middle across and deep, from its foot up. Empty for none.
static func holds_of(said: Variant, b: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	var box: AABB = b["size"]
	var inner := b["inner"] as Node3D
	for p: Variant in said if said is Array else []:
		if p is Array and (p as Array).size() == 3 and out.size() < 16:
			var q := inner.transform * (Vector3(float(p[0]), float(p[1]), float(p[2])) * 0.01)
			out.append(Vector3(q.x - box.get_center().x, q.y - box.position.y, q.z - box.get_center().z)
				/ box.size.max(Vector3.ONE * 1e-4))
	return out


## The key of a variant's holds among the boxes a row is worked from.
const HOLDS := "holds:"


## Row [param row] of layout `strung`, hung between what the rows before it stood ([param by_key]): its net and its lines into
## [param placed], and the poles it stood itself as copies of its members in turn.
static func place(row: Dictionary, by_key: Dictionary, boxes: Dictionary, seed: int, land: Landform, sets: Dictionary,
		placed: Distribution.Placed) -> void:
	var lay: Dictionary = row["layout"]
	var tune: Dictionary = row.get("tuned", {})
	if not bool(tune.get("shown", true)):
		return
	var how := how_of(String(lay.get("kind", "")), lay.get("how"), seed)
	var served: Distribution.Placed = by_key.get(String(lay.get("of", "")))
	var supports: Array[Support] = []
	for k: Variant in lay.get("with", []):
		if by_key.has(String(k)):
			supports.append_array(_stood(by_key[String(k)]))
	var standing: Array[WallSpots.Stood] = []
	for k: Variant in lay.get("clear", []):
		if by_key.has(String(k)):
			standing.append((by_key[String(k)] as Distribution.Placed).walls())
	var poles := Distribution.variants_of([row]).keys().filter(func(vk: String) -> bool: return boxes.has(vk))
	var net := strung(how, served.walls() if served != null else WallSpots.Stood.new(), supports, standing, land, seed,
		not poles.is_empty())
	placed.net = net
	if net.unserved() > 0 and float(how["served"]) >= 1.0:
		placed.problems.append("%d of its houses are out of reach" % net.unserved())
	var colors: Dictionary = row.get("colors", {})
	var dice := Roll.rng(seed, "line colors")
	var cords := PackedColorArray()
	var cs: ColorSets.ColorSet = sets.get(String(colors.get("line", "")))
	for _i in 32 if cs != null else 0:
		cords.append(cs.drawn(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	placed.lines = HungLines.copies_of(net, cords)
	for i in net.poles.size():
		var vk := String(poles[i % poles.size()])
		var box: AABB = boxes[vk]
		var k := float(how["pole"]) / maxf(box.size.y * 100.0, 0.001)
		var basis := Basis(Vector3.UP, deg_to_rad(net.pole_yaw[i])) * Basis.from_scale(Vector3.ONE * k)
		var centre := box.get_center()
		if not placed.copies.has(vk):
			placed.copies[vk] = InstancedProps.Copies.new()
		var copies: InstancedProps.Copies = placed.copies[vk]
		copies.add(Transform3D(basis, net.poles[i] * 0.01 - basis * Vector3(centre.x, box.position.y, centre.z)), Color.WHITE,
			0.0,
			dice.randf())
		for part: Variant in colors:
			var set_of: ColorSets.ColorSet = sets.get(String(colors[part]))
			if String(part) != "line" and set_of != null:
				copies.paint(String(part), set_of.drawn(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
		placed.glow.append(0.0)
		placed.tint.append(Color.WHITE)
		placed.at.append(Vector2(net.poles[i].x, net.poles[i].z))
		placed.bottom.append(net.poles[i].y)
		placed.size.append(box.size * 100.0 * k)
		placed.yaw.append(net.pole_yaw[i])


# What row [param p] stood, as supports: each with its prop's holds, else the middle of its top.
static func _stood(p: Distribution.Placed) -> Array[Support]:
	var out: Array[Support] = []
	for j in p.count():
		var s := Support.new()
		s.at = p.at[j]
		s.foot = p.bottom[j]
		s.yaw = deg_to_rad(p.yaw[j])
		var told: PackedVector3Array = p.holds[p.hold[j]] if j < p.hold.size() else PackedVector3Array([Vector3(0, 1, 0)])
		for h in told if not told.is_empty() else PackedVector3Array([Vector3(0, 1, 0)]):
			var q := h * p.size[j]
			var flat := Vector2(q.x, q.z).rotated(-s.yaw)
			s.holds.append(Vector3(s.at.x + flat.x, s.foot + q.y, s.at.y + flat.y))
		out.append(s)
	return out


## The points along the lines of [param net] layout `on_lines` [param spec] (filled) makes: each on its line, turned along it, its
## `base` the line's own height there.
static func points(spec: Dictionary, net: Net, seed: int) -> Layouts.Points:
	var out := Layouts.Points.new()
	if net == null:
		return out
	var dice := Roll.rng(seed, "on lines")
	var which := String(spec.get("which", "any"))
	var spacing := maxf(float(spec.get("spacing", 1.0)), 0.05)
	var least := float(spec.get("longer", 0.0))
	for i in net.count():
		if which != "any" and String(SORTS[net.sort[i]]) != which or net.sort[i] == LOOSE:
			continue
		var own := dice.randf()
		var long := net.a[i].distance_to(net.b[i])
		if dice.randf() >= float(spec.get("share", 1.0)) or long < least:
			continue
		var n := maxi(floori(long / spacing), 1)
		var way := net.b[i] - net.a[i]
		for k in n:
			if out.count() >= Layouts.MOST:
				return out
			var f := (k + 0.5) / n
			var p := net.at(i, f)
			out.add(Vector2(p.x, p.z), Vector2.ZERO, rad_to_deg(atan2(-way.z, way.x)), {"line": own, "along": f, "long": long},
				p.y)
			WallSpots._took(out, Vector2(p.x, p.z))
	return out


# --- hanging ---------------------------------------------------------------------------------------

var _how := {}
var _net := Net.new()
var _houses: WallSpots.Stood = null
var _sup: Array[Support] = []
var _tops: Tops = null
var _land: Landform = null
var _dice: RandomNumberGenerator = null
var _up := PackedInt32Array()          # union-find: the houses first, then the supports
var _linked := PackedByteArray()       # the houses in some part of the net
var _of_houses: Layouts.Buckets = null
var _of_left: Layouts.Buckets = null   # the houses nothing reached yet, and how many are still left
var _left := 0
var _of_sup: Layouts.Buckets = null
var _girds: Array[PackedFloat32Array] = []   # each fronts' [method _gird]
var _walls: Array = []                 # each fronts' four sides: how far up it a line is made fast and how far in (shares)
var _can_stand := false


## The net [param how] ([method how_of]) over houses [param houses] (none: an empty one) and supports [param supports], clear of
## what [param standing] stood, on [param land] (null: level at 0). [param stands]: it may stand poles of its own.
static func strung(how: Dictionary, houses: WallSpots.Stood, supports: Array[Support], standing: Array[WallSpots.Stood],
		land: Landform, seed: int, stands := true) -> Net:
	var n := LineNet.new()
	n._how = how
	n._net.thick = float(how["thick"])
	n._houses = houses
	n._sup = supports
	n._land = land
	n._can_stand = stands
	n._dice = Roll.rng(seed, "lines")
	if String(how["through"]) == "none":
		return n._net
	n._lay(standing)
	if String(how["through"]) == "walls":
		n._along_walls()
	else:
		n._trunks()
		n._serve()
		n._needless()
	n._over_streets()
	n._parted()
	return n._net


func _lay(standing: Array[WallSpots.Stood]) -> void:
	var over := Rect2()
	var first := true
	for s: WallSpots.Stood in [_houses] + standing:
		for j in s.at.size():
			over = Rect2(s.at[j], Vector2.ZERO) if first else over.expand(s.at[j])
			first = false
	for s in _sup:
		over = Rect2(s.at, Vector2.ZERO) if first else over.expand(s.at)
		first = false
	_tops = Tops.new(over.grow(30.0))
	for s: WallSpots.Stood in [_houses] + standing:
		for j in s.at.size():
			_tops.stand(s.at[j], Vector2(s.size[j].x, s.size[j].z) * 0.5, deg_to_rad(s.yaw[j]), s.bottom[j] + s.size[j].y)
	var many := _houses.at.size()
	_of_houses = Layouts.Buckets.new(maxf(float(_how["drop"]) * 0.5, 1.0))
	_net.asked.resize(many)
	_linked.resize(many)
	for j in many:
		_of_houses.put(_houses.at[j], j)
		_net.asked[j] = 1 if _dice.randf() < float(_how["served"]) else 0
	_of_sup = Layouts.Buckets.new(maxf(minf(float(_how["drop"]), float(_how["span"])) * 0.6, 1.0))
	for i in many + _sup.size():
		_up.append(i)
	for i in _sup.size():
		_of_sup.put(_sup[i].at, i)
	for f: PackedFloat32Array in _houses.fronts:
		var sides: Array = []
		for s in WallSpots.SIDES:
			var found := Vector2(-1.0, 0.0)
			for up: float in MADE_FAST:
				var told := f[(s * WallSpots.UP + int(up * WallSpots.UP)) * WallSpots.ALONG + WallSpots.ALONG / 2]
				if told != WallSpots.NONE:
					found = Vector2(up, told)
					break
			sides.append(found)
		_walls.append(sides)
		_girds.append(_gird(f))


# Where lines go round a house of walls [param f] told as [method WallSpots.fronts]: how far up it (a share), then how far in each
# side is there (shares): the highest place the most of its sides have a wall.
static func _gird(f: PackedFloat32Array) -> PackedFloat32Array:
	var best := PackedFloat32Array([MADE_FAST[2], 0.0, 0.0, 0.0, 0.0])
	var most := 0
	for v in range(int(float(MADE_FAST[0]) * WallSpots.UP), 2, -1):
		var now := PackedFloat32Array([(v + 0.5) / WallSpots.UP])
		var met := 0
		for s in WallSpots.SIDES:
			var told := f[(s * WallSpots.UP + v) * WallSpots.ALONG + WallSpots.ALONG / 2]
			met += 0 if told == WallSpots.NONE else 1
			now.append(maxf(told, 0.0))
		if met > most:
			most = met
			best = now
	return best


func _root(i: int) -> int:
	while _up[i] != i:
		_up[i] = _up[_up[i]]
		i = _up[i]
	return i


# [param i] and [param j] (a house's number, or a support's past the houses) in one part of the net.
func _join(i: int, j: int) -> void:
	_up[_root(i)] = _root(j)
	for k: int in [i, j]:
		if k < _linked.size():
			_linked[k] = 1


func _node(i: int) -> int:
	return _houses.at.size() + i


func _ground(x: float, z: float) -> float:
	return _land.height_at(x, z) if _land != null else 0.0


# How far a line [param slack] longer than its span [param long] hangs.
static func _sagged(slack: float, long: float) -> float:
	return long * sqrt(0.375 * absf(slack)) * signf(slack)


# Whether a line from [param a] to [param b] hanging [param sag] is clear of all that stands.
func _clear(a: Vector3, b: Vector3, sag: float) -> bool:
	var long := Vector2(b.x - a.x, b.z - a.z).length()
	if long <= AT_END * 2.0:
		return true
	var n := clampi(ceili(long / 1.2), 3, 40)
	var t := AT_END / long
	var step := (1.0 - t * 2.0) / float(n - 1)
	var top := _tops._top
	var wide := _tops._n.x
	var x := (a.x - _tops._from.x) / _tops._cell
	var z := (a.z - _tops._from.y) / _tops._cell
	var dx := (b.x - a.x) / _tops._cell
	var dz := (b.z - a.z) / _tops._cell
	var y := a.y - CLEARS
	var dy := b.y - a.y
	# (every place is on the grid: it is laid wider than all that holds a line)
	for _k in n:
		if top[int(z + dz * t) * wide + int(x + dx * t)] > y + dy * t - sag * 4.0 * t * (1.0 - t):
			return false
		t += step
	return true


# How far a line from [param a] to [param b] may hang with slack [param slack]: as far, or less, so it is clear of the ground and
# of what stands; NAN where it has no clear way.
func _hangs(a: Vector3, b: Vector3, slack: float) -> float:
	var sag := _sagged(slack, a.distance_to(b))
	if sag > 0.0:
		var mid := (a + b) * 0.5
		sag = minf(sag, maxf(mid.y - _ground(mid.x, mid.z) - float(_how["over"]), 0.0))
	if _clear(a, b, sag):
		return sag
	if sag > 0.0 and _clear(a, b, sag * 0.2):
		return sag * 0.2
	return NAN


func _slack() -> float:
	var r: Array = _how["slack"]
	return lerpf(float(r[0]), float(r[1]), _dice.randf())


func _add(a: Vector3, b: Vector3, sag: float, sort: int) -> void:
	if _net.a.size() >= MOST:
		return
	_net.a.append(a)
	_net.b.append(b)
	_net.sag.append(sag)
	_net.sort.append(sort)
	_net.own.append(_dice.randf())


# Lines side by side from holds [param from] to [param to], the first hanging [param sag] with slack [param slack], the others
# each its own way by `uneven`.
func _side_by_side(from: PackedVector3Array, to: PackedVector3Array, sag: float, sort: int) -> void:
	var r: Array = _how["side"]
	var n := maxi(1, roundi(lerpf(float(r[0]), float(r[1]), _dice.randf())))
	var way := Vector3(to[0].x - from[0].x, 0.0, to[0].z - from[0].z).normalized()
	var out := Vector3(-way.z, 0.0, way.x)
	for k in n:
		var a := _hold(from, k, n, out)
		var b := _hold(to, k, n, out)
		var by := 1.0 + float(_how["uneven"]) * (_dice.randf() * 2.0 - 1.0) * (1.0 if k == 0 else 2.0)
		_add(a, b, sag * maxf(by, 0.1), sort)


# The [param k]th of [param n] holds among [param holds], told across the line ([param out]), so lines side by side never cross.
static func _hold(holds: PackedVector3Array, k: int, n: int, out: Vector3) -> Vector3:
	if holds.size() == 1:
		return holds[0] + out * (float(k) - float(n - 1) * 0.5) * 0.12 + Vector3.DOWN * 0.1 * float(k % 2)
	var order := range(holds.size())
	order.sort_custom(func(i: int, j: int) -> bool: return holds[i].dot(out) < holds[j].dot(out))
	var at := k * (holds.size() - 1) / maxi(n - 1, 1) if n > 1 else holds.size() / 2
	var extra := k / holds.size() if n > holds.size() else 0
	return holds[order[clampi(at, 0, holds.size() - 1)]] + Vector3.DOWN * 0.1 * float(extra)


# Where a line toward [param to] is made fast to house [param j]: side [param s] of it (0 its front), or its ridge (-1).
func _fast(j: int, s: int) -> Vector3:
	var at := _houses.at[j]
	var size := _houses.size[j]
	if s < 0:
		return Vector3(at.x, _houses.bottom[j] + size.y + MAST, at.y)
	var told: Vector2 = (_walls[_houses.front[j]] as Array)[s] if j < _houses.front.size() else Vector2(MADE_FAST[1], 0.0)
	if told.x < 0.0:
		return Vector3(at.x, _houses.bottom[j] + size.y + MAST, at.y)
	var deep := size.z if s % 2 == 0 else size.x
	var a := deg_to_rad(_houses.yaw[j] + 90.0 * s)
	var out := deep * (0.5 - told.y) + OUT
	return Vector3(at.x + sin(a) * out, _houses.bottom[j] + size.y * told.x, at.y + cos(a) * out)


# The sides of house [param j] to make a line toward [param to] fast to, the best first, its ridge last.
func _sides(j: int, to: Vector2) -> PackedInt32Array:
	var d := (to - _houses.at[j]).rotated(deg_to_rad(_houses.yaw[j]))
	var half := Vector2(_houses.size[j].x, _houses.size[j].z) * 0.5
	var along := (0 if d.y > 0.0 else 2)
	var aside := (1 if d.x > 0.0 else 3)
	return PackedInt32Array([aside, along, -1] if absf(d.x) * half.y > absf(d.y) * half.x else [along, aside, -1])


# --- the runs --------------------------------------------------------------------------------------

func _trunks() -> void:
	var span := float(_how["span"])
	var pairs: Array[Vector3] = []          # how dear it is, the one, the other
	var reach := ceili(span / _of_sup._cell)
	for i in _sup.size():
		var at := _sup[i].at
		var way := Vector2(sin(_sup[i].yaw), cos(_sup[i].yaw))
		for r in reach + 1:
			for sq in _of_sup.ring(at, r):
				for e: Array in sq:
					var k := int(e[1])
					var d := at.distance_to(e[0] as Vector2)
					if k > i and d <= span and d > 0.01:
						var along := absf(way.dot(((e[0] as Vector2) - at) / d))
						pairs.append(Vector3(d * (2.2 - 1.2 * along), i, k))
	pairs.sort()
	for p in pairs:
		var i := int(p.y)
		var k := int(p.z)
		if _sup[i].runs.size() < 2 and _sup[k].runs.size() < 2 and _root(_node(i)) != _root(_node(k)) \
				and _dice.randf() < float(_how["trunks"]):
			_run(i, k, TRUNK, true)
	for p in pairs:
		var i := int(p.y)
		var k := int(p.z)
		if _root(_node(i)) != _root(_node(k)) and _dice.randf() < float(_how["cross"]):
			_run(i, k, OVER, false)


# Support [param i] joined to [param k], [param straight]: only where it goes on from the run either has. Whether it was.
func _run(i: int, k: int, sort: int, straight: bool, must := false) -> bool:
	var way := (_sup[k].at - _sup[i].at).normalized()
	if straight and (_sup[i].runs.any(func(w: Vector2) -> bool: return w.dot(way) > 0.2)
			or _sup[k].runs.any(func(w: Vector2) -> bool: return w.dot(way) < -0.2)):
		return false
	var a := _sup[i].holds[0]
	var b := _sup[k].holds[0]
	var sag := _hangs(a, b, _slack())
	if is_nan(sag):
		if not must and _dice.randf() >= float(_how["touch"]):
			return false
		_net.touching += 1
		sag = 0.0
	_sup[i].runs.append(way)
	_sup[k].runs.append(-way)
	_side_by_side(_sup[i].holds, _sup[k].holds, sag, sort)
	_join(_node(i), _node(k))
	return true


# --- the houses ------------------------------------------------------------------------------------

func _serve() -> void:
	var all := _houses.at.size()
	if all == 0 or float(_how["served"]) <= 0.0:
		return
	var left := PackedInt32Array()
	var queue := PackedInt32Array()
	if _sup.is_empty():
		_held_at_ridge(_net.asked.find(1))
	for j in all:
		if _net.asked[j] == 1:
			if _dropped(j):
				queue.append(j)
			else:
				left.append(j)
	var done := PackedByteArray()
	done.resize(all)
	for j in queue:
		done[j] = 1
	_of_left = Layouts.Buckets.new(_of_houses._cell)
	_left = left.size()
	for j in left:
		_of_left.put(_houses.at[j], j)
	_from_house_to_house(queue, done)
	var whole := float(_how["served"]) >= 1.0 and _can_stand
	for j in left:
		if done[j] == 0 and whole:
			_reached_for(j)
			done[j] = 1
			_left -= 1
			_from_house_to_house(PackedInt32Array([j]), done)
	if whole:
		_made_one()


# A house's ridge as the first support there is, where nothing else holds a line.
func _held_at_ridge(j: int) -> void:
	if j < 0:
		return
	var s := Support.new()
	s.at = _houses.at[j]
	s.foot = _houses.bottom[j]
	s.holds.append(_fast(j, -1))
	_put(s)
	_join(j, _node(_sup.size() - 1))


func _put(s: Support) -> int:
	_sup.append(s)
	_of_sup.put(s.at, _sup.size() - 1)
	_up.append(_up.size())
	return _sup.size() - 1


# House [param j] joined to the nearest support with room for it that it has a clear way to.
func _dropped(j: int) -> bool:
	var most := float(_how["drop"])
	var at := _houses.at[j]
	var near: Array[Vector2] = []
	for r in ceili(most / _of_sup._cell) + 1:
		for sq in _of_sup.ring(at, r):
			for e: Array in sq:
				var d := at.distance_to(e[0] as Vector2)
				if d <= most and _sup[int(e[1])].serves < int(_how["room"]):
					near.append(Vector2(d, int(e[1])))
		# (nothing farther out is nearer than what this ring could hold)
		if near.size() >= 3:
			break
	near.sort()
	for k in mini(near.size(), 4):
		var i := int(near[k].y)
		if _drop(j, i, false):
			return true
	return false


func _drop(j: int, i: int, must: bool) -> bool:
	var s := _sup[i]
	var hold := s.holds[_dice.randi_range(0, s.holds.size() - 1)]
	var slack := _slack()
	for side in _sides(j, s.at):
		var a := _fast(j, side)
		var sag := _hangs(a, hold, slack)
		if is_nan(sag):
			if not (side < 0 and (must or _dice.randf() < float(_how["touch"]))):
				continue
			_net.touching += 1
			sag = 0.0
		_add(a, hold, sag, DROP)
		s.serves += 1
		_join(j, _node(i))
		return true
	return false


# Every house asked for and not [param done] joined to one that is, on from the ones in [param queue].
func _from_house_to_house(queue: PackedInt32Array, done: PackedByteArray) -> void:
	var most := float(_how["drop"])
	var reach := ceili(most / _of_left._cell)
	var at := 0
	while at < queue.size() and _left > 0:
		var j := queue[at]
		at += 1
		for r in reach + 1:
			for sq in _of_left.ring(_houses.at[j], r):
				for e: Array in sq:
					var k := int(e[1])
					if done[k] == 1 or (e[0] as Vector2).distance_to(_houses.at[j]) > most:
						continue
					if _between(j, k):
						done[k] = 1
						_left -= 1
						queue.append(k)


# House [param j] joined to house [param k] by a clear way, wall to wall or ridge to ridge.
func _between(j: int, k: int) -> bool:
	var slack := _slack()
	var from := _sides(j, _houses.at[k])
	var to := _sides(k, _houses.at[j])
	for n in 3:
		var a := _fast(j, from[n])
		var b := _fast(k, to[n])
		var sag := _hangs(a, b, slack)
		if not is_nan(sag):
			_add(a, b, sag, DROP)
			_join(j, k)
			return true
	return false


# House [param j], which nothing reaches, served by poles stood from the nearest support to it.
func _reached_for(j: int) -> void:
	var at := _houses.at[j]
	var i := _nearest(at, -1)
	if i < 0:
		return
	var end := _stood_near(at.move_toward(_sup[i].at, float(_how["drop"]) * 0.35), _sup[i].at - at)
	if end < 0:
		_drop(j, i, true)
		return
	_on_the_way(i, end)
	_drop(j, end, true)


# The nearest support to [param at] of another part of the net than [param but] (-1: any), -1 for none.
func _nearest(at: Vector2, but: int) -> int:
	var best := INF
	var who := -1
	for r in 400:
		if who >= 0 and float(r - 1) * _of_sup._cell > best:
			break
		for sq in _of_sup.ring(at, r):
			for e: Array in sq:
				var d := at.distance_to(e[0] as Vector2)
				if d < best and (but < 0 or _root(_node(int(e[1]))) != but):
					best = d
					who = int(e[1])
	return who


# Supports [param i] and [param k] joined, poles stood on the way where they are farther apart than a span.
func _on_the_way(i: int, k: int) -> void:
	var from := _sup[i].at
	var to := _sup[k].at
	var n := ceili(from.distance_to(to) / (float(_how["span"]) * 0.8))
	var last := i
	for s in range(1, n):
		var p := _stood_near(from.lerp(to, float(s) / float(n)), to - from)
		if p >= 0:
			_run(last, p, TRUNK, false, true)
			last = p
	if last != k:
		_run(last, k, TRUNK, false, true)


# A pole of its own stood at [param at] or the nearest open, dry place by it, its run going [param way]; -1 where there is none.
func _stood_near(at: Vector2, way: Vector2) -> int:
	if _net.poles.size() >= POLES_MOST:
		return -1
	for r in 10:
		for k in maxi(r * 6, 1):
			var p := at + Vector2.from_angle(TAU * k / maxi(r * 6, 1)) * float(r) * 0.9
			if _tops.over(p.x, p.y) > -INF or _land != null and _land.wet_at(p.x, p.y) > -0.2:
				continue
			var s := Support.new()
			s.at = p
			s.foot = _ground(p.x, p.y)
			s.yaw = atan2(way.x, way.y)
			s.holds.append(Vector3(p.x, s.foot + float(_how["pole"]) * 0.96, p.y))
			_net.poles.append(Vector3(p.x, s.foot, p.y))
			_net.pole_yaw.append(rad_to_deg(s.yaw))
			return _put(s)
	return -1


# Every part of the net joined into one.
func _made_one() -> void:
	for _turn in 24:
		var parts := {}
		for i in _sup.size():
			var r := _root(_node(i))
			if not parts.has(r):
				parts[r] = PackedInt32Array()
			var list: PackedInt32Array = parts[r]
			list.append(i)
			parts[r] = list
		if parts.size() <= 1:
			return
		var most := 0
		for r: int in parts:
			most = maxi(most, (parts[r] as PackedInt32Array).size())
		var left_one := false
		for r: int in parts:
			var list: PackedInt32Array = parts[r]
			# (the largest is gone to, never from)
			if list.size() == most and not left_one:
				left_one = true
				continue
			var best := Vector3(INF, -1, -1)
			for s in mini(list.size(), 24):
				var i := list[s * list.size() / mini(list.size(), 24)]
				var k := _nearest(_sup[i].at, _root(_node(i)))
				if k >= 0 and _sup[i].at.distance_to(_sup[k].at) < best.x:
					best = Vector3(_sup[i].at.distance_to(_sup[k].at), i, k)
			if best.y >= 0.0:
				_on_the_way(int(best.y), int(best.z))


func _parted() -> void:
	_net.part.resize(_houses.at.size())
	for j in _houses.at.size():
		_net.part[j] = _root(j) if _net.asked[j] == 1 and _linked[j] == 1 else -1


# --- what nobody needs, and over the streets -------------------------------------------------------

func _needless() -> void:
	var many := roundi(float(_how["mess"]) * _net.count())
	for _n in many if not _sup.is_empty() else 0:
		var i := _dice.randi_range(0, _sup.size() - 1)
		var from := _sup[i]
		var a := from.holds[_dice.randi_range(0, from.holds.size() - 1)]
		var near: Array = []
		for sq in _of_houses.ring(from.at, 1) if _dice.randf() < 0.6 else _of_sup.ring(from.at, 1):
			near.append_array(sq)
		if near.is_empty():
			continue
		var e: Array = near[_dice.randi_range(0, near.size() - 1)]
		var b := _fast(int(e[1]), _sides(int(e[1]), from.at)[_dice.randi_range(0, 2)]) if int(e[1]) < _houses.at.size() \
			and _houses.at[int(e[1])] == e[0] \
				else Vector3((e[0] as Vector2).x, a.y + _dice.randf_range(-0.6, 0.1), (e[0] as Vector2).y)
		if a.distance_to(b) < 1.0:
			continue
		var sag := _hangs(a, b, _slack())
		if is_nan(sag):
			if _dice.randf() >= float(_how["touch"]):
				continue
			_net.touching += 1
			sag = 0.0
		_add(a, b, sag, MESS)
	var ends: Array = _how["loose"]
	var long: Array = _how["loose_long"]
	if float(ends[1]) <= 0.0:
		return
	for s in _sup:
		for _k in floori(lerpf(float(ends[0]), float(ends[1]), _dice.randf()) + _dice.randf()):
			var a := s.holds[_dice.randi_range(0, s.holds.size() - 1)]
			var down := minf(lerpf(float(long[0]), float(long[1]), _dice.randf()), maxf(a.y - s.foot - 0.3, 0.1))
			var aside := Vector2.from_angle(_dice.randf() * TAU) * down * _dice.randf_range(0.05, 0.3)
			_add(a, a + Vector3(aside.x, -down, aside.y), 0.0, LOOSE)


func _over_streets() -> void:
	if float(_how["across"]) <= 0.0 or _houses.at.is_empty():
		return
	var over := float(_how["over"])
	var pts := WallSpots.across({"side": "front", "count": [0.0, float(_how["across"]) * 2.0], "up": [over, over * 1.5],
		"span": _how["across_span"], "along": [-0.7, 0.7], "apart": _how["apart"]}, _houses, _dice.randi())
	for i in pts.count():
		var a := deg_to_rad(pts.yaw[i])
		var half := Vector2(cos(a), -sin(a)) * pts.lot[i].x * 0.5
		var from := Vector3(pts.at[i].x - half.x, pts.base[i], pts.at[i].y - half.y)
		var to := Vector3(pts.at[i].x + half.x, pts.base[i], pts.at[i].y + half.y)
		var sag := _sagged(_slack(), pts.lot[i].x)
		if _clear(from, to, sag):
			_add(from, to, sag, OVER)


# --- along the walls -------------------------------------------------------------------------------

# Each house's lines go round its walls from corner to corner, and over the gap to the next house between their nearest corners.
func _along_walls() -> void:
	var all := _houses.at.size()
	var used: Array[PackedInt32Array] = []
	for j in all:
		used.append(PackedInt32Array())
	var most := float(_how["drop"])
	var pairs: Array[Vector3] = []
	var widest := 0.0
	for s in _houses.size:
		widest = maxf(widest, Vector2(s.x, s.z).length())
	var reach := ceili((most + minf(widest, 40.0)) / _of_houses._cell)
	for j in all:
		if _net.asked[j] == 0:
			continue
		for r in reach + 1:
			for sq in _of_houses.ring(_houses.at[j], r):
				for e: Array in sq:
					var k := int(e[1])
					if k > j and _net.asked[k] == 1:
						var d := _houses.at[j].distance_to(e[0] as Vector2)
						if d <= most + (Vector2(_houses.size[j].x, _houses.size[j].z).length() + Vector2(_houses.size[k].x,
								_houses.size[k].z).length()) * 0.5:
							pairs.append(Vector3(d, j, k))
	pairs.sort()
	for p in pairs:
		var j := int(p.y)
		var k := int(p.z)
		if _root(j) == _root(k):
			continue
		var best := Vector3(INF, 0, 0)
		for c in 4:
			for d in 4:
				var long := _corner(j, c).distance_to(_corner(k, d))
				if long < best.x:
					best = Vector3(long, c, d)
		var a := _corner(j, int(best.y))
		var b := _corner(k, int(best.z))
		var sag := _hangs(a, b, _slack())
		if best.x > most or is_nan(sag):
			continue
		_side_by_side(PackedVector3Array([a]), PackedVector3Array([b]), sag, WALL)
		_join(j, k)
		if not used[j].has(int(best.y)):
			used[j].append(int(best.y))
		if not used[k].has(int(best.z)):
			used[k].append(int(best.z))
	for j in all:
		var on := used[j]
		if _net.asked[j] == 0:
			continue
		if on.size() < 2:
			on.append(((on[0] if not on.is_empty() else 0) + 1) % 4)
			if on.size() < 2:
				on.append(0)
		on.sort()
		# (all the way round but for the longest way between two)
		var skip := 0
		for n in on.size():
			if (on[(n + 1) % on.size()] - on[n] + 4) % 4 > (on[(skip + 1) % on.size()] - on[skip] + 4) % 4:
				skip = n
		for n in on.size():
			if n == skip:
				continue
			var c := on[n]
			while c != on[(n + 1) % on.size()]:
				var next := (c + 1) % 4
				_side_by_side(PackedVector3Array([_corner(j, c)]), PackedVector3Array([_corner(j, next)]), 0.02, WALL)
				c = next


# Corner [param c] of house [param j]'s walls where its lines go round it, a hair out of them.
func _corner(j: int, c: int) -> Vector3:
	var size := _houses.size[j]
	var gird := _girds[_houses.front[j]] if j < _houses.front.size() else PackedFloat32Array([MADE_FAST[2], 0.0, 0.0, 0.0, 0.0])
	var right := c == 1 or c == 2
	var front := c < 2
	var local := Vector2((size.x * (0.5 - gird[2 if right else 4]) + OUT) * (1.0 if right else -1.0),
		(size.z * (0.5 - gird[1 if front else 3]) + OUT) * (1.0 if front else -1.0)).rotated(-deg_to_rad(_houses.yaw[j]))
	return Vector3(_houses.at[j].x + local.x, _houses.bottom[j] + size.y * gird[0], _houses.at[j].y + local.y)

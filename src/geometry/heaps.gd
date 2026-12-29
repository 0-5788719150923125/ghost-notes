extends RefCounted
class_name Heaps

## Heaps - ground made of loose stuff in heaps: mounds run into one another, each as steep as what it is made of will lie, their
## feet drawn out, their crests rounded off and broken, small slides and lumps all over them. A height at every point (cm) under
## which it is solid ([method height_at], NAN where no mound reaches), and the way it faces ([method faces_at]).
##
## A mound is an oval at a place, as wide, deep and tall as whoever lays it says; where several meet, the highest is what is
## there, a little filled in between them as loose stuff fills a gully. [member grain] is how large one piece of it is: nothing
## of the ground's own is finer.
##
## Pure, and safe on a worker. Test: tests/geometry/heaps_unit.gd.

## How far a mound's outline strays from its oval, a share of its half; how round its crest is and how drawn out its foot.
const STRAYS := 0.2
const CREST := 0.16
const FOOT := 1.18
## How deep the gully between two is filled, in pieces.
const FILLS := 2.5
## Its own unevenness at the full: how far across a lump is and how high, in pieces.
const LUMPS: Array[Vector2] = [Vector2(34.0, 3.6), Vector2(11.0, 1.25), Vector2(4.5, 0.42)]
## How far apart the two places its facing is told from are, in pieces.
const APART := 1.6

var at := PackedVector2Array()
var half := PackedVector2Array()
var way := PackedVector2Array()        # the cosine and sine of how each is turned
var bottom := PackedFloat32Array()
var tall := PackedFloat32Array()
var grain := 1.0
var rough := 0.5
var seed := 0
var _cell := 1.0
var _near := {}                        # a cell -> the mounds that reach into it
var _noise: FastNoiseLite = null


## Mounds at [param places] (x and z, cm), each [param sizes] (width, height, depth, cm) from [param bottoms], turned [param
## yaws] (degrees), of pieces [param piece] cm long.
static func of(places: PackedVector2Array, bottoms: PackedFloat32Array, sizes: PackedVector3Array, yaws: PackedFloat32Array,
		piece: float, roughness := 0.5, from := 0) -> Heaps:
	var h := Heaps.new()
	h.at = places
	h.bottom = bottoms
	h.grain = maxf(piece, 1e-6)
	h.rough = roughness
	h.seed = from
	var widest := 0.0
	for i in places.size():
		var s := sizes[i]
		h.half.append(Vector2(maxf(s.x, 1e-6), maxf(s.z, 1e-6)) * 0.5)
		h.tall.append(s.y)
		var a := deg_to_rad(yaws[i])
		h.way.append(Vector2(cos(a), sin(a)))
		widest = maxf(widest, maxf(s.x, s.z))
	h._cell = maxf(widest * 0.5, h.grain)
	for i in places.size():
		var reach := maxf(h.half[i].x, h.half[i].y) * (1.0 + STRAYS)
		var lo := Vector2i(((places[i] - Vector2(reach, reach)) / h._cell).floor())
		var hi := Vector2i(((places[i] + Vector2(reach, reach)) / h._cell).floor())
		for x in range(lo.x, hi.x + 1):
			for z in range(lo.y, hi.y + 1):
				var c := Vector2i(x, z)
				var had: PackedInt32Array = h._near.get(c, PackedInt32Array())
				had.append(i)
				h._near[c] = had
	return h


func _of(p: Vector2) -> PackedInt32Array:
	return _near.get(Vector2i((p / _cell).floor()), PackedInt32Array())


func _even() -> FastNoiseLite:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.seed = seed
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.frequency = 1.0
		_noise = n
	return _noise


## How high it stands at [param x], [param z] (cm); NAN where there is none of it.
func height_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var n := _even()
	var best := NAN
	var next := -INF
	for i in _of(p):
		var off := p - at[i]
		var w := way[i]
		var on := Vector2(off.x * w.x - off.y * w.y, off.x * w.y + off.y * w.x) / half[i]
		var q := on.length()
		if q > 1.0 + STRAYS:
			continue
		var across := maxf(half[i].x, half[i].y)
		q *= 1.0 + STRAYS * (0.7 * n.get_noise_2d(x / across * 0.9 + i * 7.3, z / across * 0.9)
			+ 0.3 * n.get_noise_2d(x / across * 2.6, z / across * 2.6 + i * 3.1))
		if q >= 1.0:
			continue
		var up := bottom[i] + tall[i] * pow(clampf(1.0 + CREST - sqrt(q * q + CREST * CREST), 0.0, 1.0), FOOT)
		if is_nan(best) or up > best:
			next = maxf(next, best) if not is_nan(best) else next
			best = up
		else:
			next = maxf(next, up)
	if is_nan(best):
		return NAN
	var fill := FILLS * grain
	best += fill * 0.25 * pow(maxf(1.0 - (best - next) / fill, 0.0), 2.0)
	for l in LUMPS:
		var a := n.get_noise_2d(x / (l.x * grain) * 0.7, z / (l.x * grain) * 0.7 + l.x)
		# (sharp above and broad below, as a slide leaves it)
		best += rough * l.y * grain * (0.6 - absf(a) * 1.7)
	return best


## The way it faces there (up where there is none of it).
func faces_at(x: float, z: float) -> Vector3:
	var e := grain * APART
	var l := height_at(x - e, z)
	var r := height_at(x + e, z)
	var b := height_at(x, z - e)
	var f := height_at(x, z + e)
	if is_nan(l) or is_nan(r) or is_nan(b) or is_nan(f):
		return Vector3.UP
	return Vector3(l - r, 2.0 * e, b - f).normalized()


## The box of the ground it covers (cm, x and z).
func covers() -> Rect2:
	var out := Rect2()
	for i in at.size():
		var reach := Vector2.ONE * maxf(half[i].x, half[i].y) * (1.0 + STRAYS)
		var one := Rect2(at[i] - reach, reach * 2.0)
		out = one if i == 0 else out.merge(one)
	return out

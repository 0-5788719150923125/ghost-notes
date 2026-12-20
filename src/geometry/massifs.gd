class_name Massifs
extends Field
## Massifs - a few great mountains standing far apart, as a [Field]: the land shape `massifs` ([Landform], most often what lies
## `beyond`). Each is a peak climbing steeply out of a foot many times as wide as it is high, so from far off the land sweeps up
## to it; most are modest and a few are giants. Spurs run down from each, more of them the lower they go, and its rock is broken
## the more the higher it stands: the foothills are left smooth. Between them lie long low swells.
##
## One may be placed (`summit`): the greatest there is, with room round it. The rest are drawn one to a square of the land, a
## `share` of the squares holding one.
##
## Read at a place in spacings of the mountains (a land's `size`), 0 to 1. Pure, safe on a worker.
##
## Test: tests/geometry/massifs_unit.gd.

## How wide a mountain's foot is, the least and the most (its radius, in spacings); how its side climbs (an exponent: 1 a plain
## cone, more a longer foot under a steeper peak); and how many are modest (an exponent on its draw).
const FOOT := Vector2(0.5, 0.82)
const CLIMBS := 2.3
const MODEST := 2.4
## How high the least of them stands, and the swells between (shares of the greatest).
const LEAST := 0.16
const SWELL := 0.035
## How many spurs run down from a peak, and how many more at its foot.
const SPURS := Vector2(1.5, 3.2)

var _share := 0.5
var _summit := Vector2.INF
var _salt := 0
var _rough := 0.5
var _bend: FastNoiseLite
var _spur: FastNoiseLite
var _rock: FastNoiseLite
var _swell: FastNoiseLite


## The mountains [param seed] draws, as broken as [param rough] (0 to 1), a [param share] of the places for one holding one, the
## greatest at [param summit] (in spacings; none where it is not finite).
static func of(seed: int, rough: float, share := 0.5, summit := Vector2.INF) -> Massifs:
	var m := Massifs.new()
	m._salt = seed
	m._share = share
	m._summit = summit
	m._rough = rough
	m._bend = _noise_of(seed + 11, 3, FastNoiseLite.FRACTAL_FBM)
	m._spur = _noise_of(seed + 13, 2 + roundi(rough * 2.0), FastNoiseLite.FRACTAL_RIDGED)
	m._rock = _noise_of(seed + 17, 4 + roundi(rough * 3.0), FastNoiseLite.FRACTAL_RIDGED)
	m._rock.fractal_weighted_strength = 0.6
	m._swell = _noise_of(seed + 19, 3, FastNoiseLite.FRACTAL_FBM)
	return m


static func _noise_of(seed: int, octaves: int, kind: FastNoiseLite.FractalType) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed & 0x7FFFFFFF
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 1.0
	n.fractal_type = kind
	n.fractal_octaves = octaves
	return n


func at(p: Vector2) -> float:
	var low := 0.5 + 0.5 * _swell.get_noise_2dv(p * 2.2)
	var h := 0.0
	if _summit != Vector2.INF:
		h = _peak(p, _summit, 1.0, FOOT.y, 0.37)
	var cell := Vector2i(floori(p.x), floori(p.y))
	for b in range(cell.y - 1, cell.y + 2):
		for a in range(cell.x - 1, cell.x + 2):
			if _draw(a, b, 1) >= _share:
				continue
			var at_ := Vector2(a, b) + Vector2(0.2 + 0.6 * _draw(a, b, 2), 0.2 + 0.6 * _draw(a, b, 3))
			var tall := lerpf(LEAST, 0.9, pow(_draw(a, b, 4), MODEST))
			if _summit != Vector2.INF:
				# (none crowds the greatest)
				tall *= smoothstep(0.45, 1.25, at_.distance_to(_summit))
			if tall > 0.01:
				h = _together(h, _peak(p, at_, tall, lerpf(FOOT.x, FOOT.y, tall), _draw(a, b, 5)))
	return clampf(h + low * low * SWELL, 0.0, 1.0)


# How high the mountain with its peak at `top`, `tall` high and its foot `foot` from it, stands at `p`.
func _peak(p: Vector2, top: Vector2, tall: float, foot: float, own: float) -> float:
	var off := p - top
	# (its foot is no circle: drawn out and bent)
	var way := Vector2.from_angle(own * TAU)
	off += way * off.dot(way) * -0.28
	off += Vector2(_bend.get_noise_2dv(p * 1.7), _bend.get_noise_2dv(p * 1.7 + Vector2(31.0, 7.0))) * 0.2 \
		* minf(off.length() / foot * 2.5, 1.0)
	var d := off.length() / foot
	if d >= 1.0:
		return 0.0
	var side := pow(1.0 - d, CLIMBS)
	var round := off / maxf(off.length(), 1e-6)
	# its spurs, more of them the lower they run, bent as they go, gone at the peak and on its foot
	var many := lerpf(SPURS.x, SPURS.y, smoothstep(0.1, 0.7, d))
	var spur := _spur.get_noise_3d(round.x * many * 0.5 + own * 40.0 + off.x * 1.3, round.y * many * 0.5 + off.y * 1.3, d * 0.7)
	var spurs := spur * smoothstep(0.0, 0.16, d) * lerpf(0.2, 0.36, _rough)
	var rock := _rock.get_noise_2dv(p * 4.6) * lerpf(0.08, 0.2, _rough) * smoothstep(0.02, 0.35, side)
	return tall * maxf(side * (1.0 + spurs) + rock * side, 0.0)


# Two heights run into one another: the higher, a little more where they are alike.
static func _together(a: float, b: float) -> float:
	if a <= 0.0 or b <= 0.0:
		return maxf(a, b)
	return pow(a * a * a + b * b * b, 1.0 / 3.0)


func _draw(a: int, b: int, what: int) -> float:
	return float(hash(Vector4i(a, b, what, _salt)) & 0xFFFFFF) / float(0x1000000)

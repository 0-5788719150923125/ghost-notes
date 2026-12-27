extends Field
class_name CutBlocks

## CutBlocks - land in great cut blocks: the ground in pieces of no one outline, each with a flat top at a height and a slight
## tilt of its own, sheer at its sides, narrow gullies between them - and [method holed], round hollows sunk in any land.
##
##   CutBlocks.of(seed, rough)      # a [Field], a block about 1 across; `rough`: how far their heights and tilts differ
##
## The block at the middle is level, its top at [constant LEVEL]: what a place is laid on, the country round it standing higher
## and lower.
##
## Pure. Test: tests/geometry/cut_blocks_unit.gd.

## How far from the middle of its own cell a block's heart may lie, how wide the gully between two is and how far in from it the
## side has risen (both of a block's size).
const STRAY := 0.36
const LEVEL := 0.7
const GULLY := 0.02
const SIDE := 0.05
## The three sizes holes come in: how far apart their places are, a share of the hills' size, and how many of them hold one.
const HOLES := [[0.62, 0.75], [0.27, 0.6], [0.11, 0.5]]
## A hole's least and greatest radius, a share of how far apart its size's places are: it never leaves its own place.
const ROUND := Vector2(0.16, 0.4)

var _salt := 0
var _rough := 0.5
# The hearts of the cells round the one last asked of, NEAR each way: a land is asked of along its lines, many points to a cell.
# One thread's at a time.
const NEAR := 3
const ACROSS := NEAR * 2 + 1
var _hearts := PackedVector2Array()
var _hearts_of := Vector2i.ZERO


static func of(seed: int, rough: float) -> CutBlocks:
	var out := CutBlocks.new()
	out._salt = seed
	out._rough = rough
	return out


static func _roll(i: int, j: int, salt: int) -> float:
	return float(posmod(hash(Vector3i(i, j, salt)), 100003)) / 100003.0


func at(place: Vector2) -> float:
	var p := place + Vector2(0.5, 0.5)
	var own := Vector2i(floori(p.x), floori(p.y))
	if own != _hearts_of or _hearts.is_empty():
		_round(own)
	var best := INF
	var who := own
	var heart := Vector2.ZERO
	for j in range(-1, 2):
		for i in range(-1, 2):
			var c := _hearts[(j + NEAR) * ACROSS + i + NEAR]
			var d := p.distance_squared_to(c)
			if d < best:
				best = d
				who = Vector2i(own.x + i, own.y + j)
				heart = c
	# (how far in from the nearest side: the line half way to each neighbor)
	var side := INF
	var mid := (who.y - own.y + NEAR) * ACROSS + who.x - own.x + NEAR
	for j in range(-2, 3):
		for i in range(-2, 3):
			if i == 0 and j == 0:
				continue
			var c := _hearts[mid + j * ACROSS + i]
			side = minf(side, ((heart + c) * 0.5 - p).dot((c - heart).normalized()))
	var tilt := Vector2(_roll(who.x, who.y, _salt + 3) - 0.5, _roll(who.x, who.y, _salt + 4) - 0.5) * 0.5 * _rough
	var top := lerpf(LEVEL, lerpf(0.18, 1.0, _roll(who.x, who.y, _salt + 2)), 0.35 + 0.65 * _rough)
	if who == Vector2i.ZERO:
		top = LEVEL
		tilt = Vector2.ZERO
	return clampf((top + (p - heart).dot(tilt)) * smoothstep(GULLY, SIDE + GULLY, side), 0.0, 1.0)


func _round(own: Vector2i) -> void:
	_hearts_of = own
	_hearts.resize(ACROSS * ACROSS)
	for j in ACROSS:
		for i in ACROSS:
			_hearts[j * ACROSS + i] = _heart(own.x + i - NEAR, own.y + j - NEAR)


func _heart(i: int, j: int) -> Vector2:
	if i == 0 and j == 0:
		return Vector2(0.5, 0.5)
	return Vector2(i + 0.5 + (_roll(i, j, _salt) - 0.5) * 2.0 * STRAY, j + 0.5 + (_roll(i, j, _salt + 1) - 0.5) * 2.0 * STRAY)


## How deep the holes of a land of hills [param size] across are at [param p] (all in one unit), [param many] of them (0 none, 1
## all there is room for): round bowls, the greatest as deep as [param deepest], one never over the lip of another its size.
static func holed(p: Vector2, size: float, many: float, deepest: float, salt: int) -> float:
	var deep := 0.0
	for k in HOLES.size():
		var apart := size * float(HOLES[k][0])
		var q := p / apart + Vector2(k * 7.31, k * 3.17)
		var c := Vector2i(floori(q.x), floori(q.y))
		var own := salt + 31 * (k + 1)
		if _roll(c.x, c.y, own) >= many * float(HOLES[k][1]):
			continue
		var r := lerpf(ROUND.x, ROUND.y, pow(_roll(c.x, c.y, own + 1), 1.5))
		var give := 0.5 - r
		var mid := Vector2(c) + Vector2(0.5, 0.5) + Vector2(_roll(c.x, c.y, own + 2) - 0.5, _roll(c.x, c.y, own + 3) - 0.5) \
			* 2.0 * give
		var off := q.distance_to(mid) / r
		if off < 1.0:
			deep = maxf(deep, minf(sqrt(1.0 - off * off) * r * apart * 1.15, deepest))
	return deep

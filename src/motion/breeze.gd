extends RefCounted
class_name Breeze

## Breeze - moving air over a patch of a flat space, felt wherever one asks ([method at]): a steady way with eddies curling in it,
## and gusts, each a soft blob of pressure that crosses the patch from one side.
##
## A gust pushes mostly toward the viewer and a little along its way, and it travels: what it was sent on reaches the far side
## late. It rides on the wind, so it crosses a still patch slowly.
##
## The eddies are a curl field ([Flow2D]) probed on a coarse grid once a step and read between the probes: air turns on a far
## larger scale than what it moves, and a probe costs a hundred times what reading one does.
##
## It rises faster than it dies ([method Nonlinear.flare]). Nothing is drawn by chance after its making.
##
## Test: tests/motion/breeze_unit.gd


class Gust:
	extends RefCounted
	var at := Vector2.ZERO
	var wide := 0.2
	var push := 1.0
	var pace := 1.0
	var way := 1.0                   # 1 from the left, -1 from the right


const GUSTS_MOST := 3
## How far outside the patch a gust sets out, and how far outside it is over.
const SETS_OUT := 0.12
const IS_OVER := 0.4

## How hard it blows now, and how hard it is to; how tight its eddies are, and how tight they are to be.
var blows := 0.0
var to_blow := 0.0
var eddies := 1.0
var to_eddy := 1.0
## The steady way it goes, beside which the eddies turn at about 1.
var way := Vector2.RIGHT
var gusts: Array[Gust] = []

var _flow: Flow2D
var _patch := Rect2()
var _probes := Vector2i(8, 6)
var _air := PackedVector3Array()


## Air whose eddies are as many to a width as [param size] says, changing at [param changes].
func _init(seed_value: int, size := 2.0, changes := 0.08) -> void:
	_flow = Flow2D.new(seed_value, size, changes)


## Over [param patch], probed at so many points across and down.
func over(patch: Rect2, probes: Vector2i) -> void:
	_patch = patch
	_probes = probes.max(Vector2i(2, 2))
	_air.resize(_probes.x * _probes.y)


## Send a gust like [param like] across from its own side, [param hard] times as hard; none where enough are on their way.
func send(like: Gust, hard := 1.0) -> void:
	if gusts.size() >= GUSTS_MOST:
		return
	var g := Gust.new()
	g.at = Vector2(_patch.position.x - SETS_OUT if like.way > 0.0 else _patch.end.x + SETS_OUT, like.at.y)
	g.wide = like.wide
	g.push = like.push * hard
	g.pace = like.pace
	g.way = like.way
	gusts.append(g)


func step(dt: float) -> void:
	_flow.advance(dt)
	blows = Nonlinear.flare(blows, to_blow, dt, 1.6, 0.5)
	eddies = lerpf(eddies, to_eddy, 1.0 - exp(-1.2 * dt))
	_probe()
	for i in range(gusts.size() - 1, -1, -1):
		var g := gusts[i]
		g.at.x += g.way * g.pace * (blows * 6.0 + 0.25) * dt
		if g.at.x < _patch.position.x - IS_OVER or g.at.x > _patch.end.x + IS_OVER:
			gusts.remove_at(i)


## The push on a thing at [param p] now.
func at(p: Vector3) -> Vector3:
	var x := clampf((p.x - _patch.position.x) / _patch.size.x, 0.0, 1.0) * float(_probes.x - 1)
	var y := clampf((p.y - _patch.position.y) / _patch.size.y, 0.0, 1.0) * float(_probes.y - 1)
	var i := mini(int(x), _probes.x - 2)
	var j := mini(int(y), _probes.y - 2)
	var k := j * _probes.x + i
	var along := x - float(i)
	var push := _air[k].lerp(_air[k + 1], along).lerp(_air[k + _probes.x].lerp(_air[k + _probes.x + 1], along), y - float(j)) \
		* blows
	for g in gusts:
		var off := Vector2(p.x - g.at.x, p.y - g.at.y).length_squared() / (2.0 * g.wide * g.wide)
		if off < 6.0:
			var hard := exp(-off) * g.push
			push.x += hard * 0.35 * g.way
			push.z += hard
	return push


func _probe() -> void:
	var apart := _patch.size / Vector2(float(_probes.x - 1), float(_probes.y - 1))
	for j in _probes.y:
		for i in _probes.x:
			var p := _patch.position + apart * Vector2(float(i), float(j))
			var v := _flow.at(p * eddies)
			# out of the plane it is the same field, elsewhere and larger
			var out := _flow.at(Vector2(p.x * 0.7 + 3.7, p.y * 0.7 - 2.9) * eddies)
			_air[j * _probes.x + i] = Vector3(clampf(v.x, -3.0, 3.0) + way.x, clampf(v.y, -3.0, 3.0) + way.y,
				clampf(out.x, -3.0, 3.0))

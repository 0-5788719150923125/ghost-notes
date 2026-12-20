extends RefCounted
class_name BodyPicture

## BodyPicture - a body drawn small from its own triangles on the processor, for its picture on a card: seen from a side and a
## height, lit from over its shoulder, what is near over what is far. It asks the graphics card for nothing, so any thread may
## draw one.
##
## Use: [method add] each triangle in its color, then [method draw]. Test: tests/world/wyvern_body_unit.gd.

## How many times finer than the picture it is drawn, and the share of the picture it fills.
const FINER := 3
const FILLS := 0.9
## Where its light comes from, as it is seen: from the left, over it and toward the eye.
const LIGHT := Vector3(-0.35, 0.75, 0.55)
const SHADE := 0.38

var _at := PackedVector3Array()
var _colors := PackedColorArray()


func add(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_at.append(a)
	_at.append(b)
	_at.append(c)
	_colors.append(color)


func count() -> int:
	return _colors.size()


## The body drawn over [param img], turned [param turn] about the upright and looked down on by [param down] (radians).
func draw(img: Image, turn: float, down: float) -> void:
	if _colors.is_empty():
		return
	var look := Basis(Vector3.RIGHT, down) * Basis(Vector3.UP, turn)
	var p := PackedVector3Array()
	p.resize(_at.size())
	var lo := Vector2(INF, INF)
	var hi := -lo
	for i in _at.size():
		var q := look * _at[i]
		p[i] = q
		lo = lo.min(Vector2(q.x, q.y))
		hi = hi.max(Vector2(q.x, q.y))
	var w := img.get_width() * FINER
	var h := img.get_height() * FINER
	var by := minf(w * FILLS / maxf(hi.x - lo.x, 1e-6), h * FILLS / maxf(hi.y - lo.y, 1e-6))
	var off := Vector2(w, h) * 0.5 - Vector2(lo.x + hi.x, -(lo.y + hi.y)) * 0.5 * by
	var deep := PackedFloat32Array()
	deep.resize(w * h)
	deep.fill(-INF)
	var on := PackedInt32Array()
	on.resize(w * h)
	on.fill(-1)
	var light := LIGHT.normalized()
	var lit := PackedColorArray()
	lit.resize(_colors.size())
	for t in _colors.size():
		var a := p[t * 3]
		var b := p[t * 3 + 1]
		var c := p[t * 3 + 2]
		var n := (b - a).cross(c - a).normalized()
		if n.z < 0.0:
			n = -n
		lit[t] = _colors[t] * (SHADE + (1.35 - SHADE) * maxf(n.dot(light), 0.0))
		_fill(Vector3(a.x * by + off.x, off.y - a.y * by, a.z), Vector3(b.x * by + off.x, off.y - b.y * by, b.z),
			Vector3(c.x * by + off.x, off.y - c.y * by, c.z), t, w, h, deep, on)
	for y in img.get_height():
		for x in img.get_width():
			var sum := Color(0, 0, 0, 0)
			for j in FINER:
				for i in FINER:
					var t := on[(y * FINER + j) * w + x * FINER + i]
					if t >= 0:
						var c := lit[t]
						sum += Color(c.r, c.g, c.b, 1.0)
			if sum.a > 0.0:
				var share := sum.a / float(FINER * FINER)
				var c := Color(sum.r, sum.g, sum.b) / sum.a
				c.a = 1.0
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(c.clamp(), share))


static func _fill(a: Vector3, b: Vector3, c: Vector3, t: int, w: int, h: int, deep: PackedFloat32Array,
		on: PackedInt32Array) -> void:
	var area := (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
	if absf(area) < 1e-6:
		return
	var x0 := maxi(0, floori(minf(a.x, minf(b.x, c.x))))
	var x1 := mini(w - 1, ceili(maxf(a.x, maxf(b.x, c.x))))
	var y0 := maxi(0, floori(minf(a.y, minf(b.y, c.y))))
	var y1 := mini(h - 1, ceili(maxf(a.y, maxf(b.y, c.y))))
	for y in range(y0, y1 + 1):
		var py := float(y) + 0.5
		for x in range(x0, x1 + 1):
			var px := float(x) + 0.5
			var u := ((b.x - px) * (c.y - py) - (c.x - px) * (b.y - py)) / area
			var v := ((c.x - px) * (a.y - py) - (a.x - px) * (c.y - py)) / area
			if u < 0.0 or v < 0.0 or u + v > 1.0:
				continue
			var z := a.z * u + b.z * v + c.z * (1.0 - u - v)
			var k := y * w + x
			if z > deep[k]:
				deep[k] = z
				on[k] = t

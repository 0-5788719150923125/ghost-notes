extends RefCounted
class_name PanelArm

## PanelArm - a flat panel held on a monitor arm clamped to a surface's back edge, a primitive a layout recipe sets (its `arm`
## row, [Layout]): where the arm holds the panel ([method place]) and how it bends to it ([method fold]): its clamp on the back
## edge where it is free nearest behind the panel, a short post, two segments bent up at the elbow and a head behind the panel,
## turned to the eye. Of the places it may hold the panel's middle (`x` out from the middle on its side, `z` back, `h` over the
## top) it takes the one where most of its glass is seen - from the eye and from its own close-up - hiding none of the faces round
## it, clamp, arm and panel clear of everything standing and the arm short ([method misfit]).
##
## The row's numbers: `reach` the most each segment reaches, `drop` how far below the head its post stops, `clamp_from` and
## `clamp_step` where along the back edge a clamp is looked for, `clamp_in` how far in from the edge it grips, `margin` the room
## kept round clamp, arm and panel, `clear` how far past the panel's outline and behind its back the arm keeps, `behind` how far
## past the back edge the elbow may lean, `leans` the elbow's leans tried in turn (away from the eye where more than nought),
## `reach_cost` what a meter of the arm's reach costs, `aspect` the picture's width and height.

var panel := Vector3.ZERO         # the panel's size, and its glass's: what the arm is reckoned by
var glass := Vector2.ZERO
var _w := 0.0
var _far := 0.0
var _y := 0.0
var _eye := Vector3.ZERO
var _standing := {}
var _xs: Array = []
var _zs: Array = []
var _hs: Array = []
var _reach := 0.0
var _drop := 0.0
var _clamp_from := 0.0
var _clamp_step := 0.0
var _clamp_in := 0.0
var _margin := 0.0
var _clear := 0.0
var _behind := 0.0
var _leans: Array = []
var _reach_cost := 0.0
var _aspect := 0.0


## An arm by the recipe's `arm` row [param rule] over [param surface] (`{w, far, y}`) holding a panel of [param panel_size] and
## [param glass_size], among [param standing] (`{bodies, parts, blocks}` by thing, as they stand, kept as they grow) seen from
## [param eye].
func _init(rule: Dictionary, surface: Dictionary, panel_size: Vector3, glass_size: Vector2, standing: Dictionary,
	eye: Vector3) -> void:
	panel = panel_size
	glass = glass_size
	_w = float(surface["w"])
	_far = float(surface["far"])
	_y = float(surface["y"])
	_standing = standing
	_eye = eye
	_xs = rule["places"]["x"]
	_zs = rule["places"]["z"]
	_hs = rule["places"]["h"]
	_reach = float(rule["reach"])
	_drop = float(rule["drop"])
	_clamp_from = float(rule["clamp_from"])
	_clamp_step = float(rule["clamp_step"])
	_clamp_in = float(rule["clamp_in"])
	_margin = float(rule["margin"])
	_clear = float(rule["clear"])
	_behind = float(rule["behind"])
	_leans = rule["leans"]
	_reach_cost = float(rule["reach_cost"])
	_aspect = float(rule["aspect"][0]) / float(rule["aspect"][1])


## Where the panel is held on side [param side] (1 or -1, x), drawn from [param r]: `{xf, clamp}` - the panel's middle, turned
## to the eye and off it by up to [param jitter_turn] degrees, and the clamp's place (x, z) - the least bad by [method misfit]
## against [param sights], its close-up's eye [param glass_eye] (`(glass, normal) -> Vector3`), the whole surface seen from
## [param home] (`{aim, eye, fov}`).
func place(side: float, r: RandomNumberGenerator, jitter_turn: float, sights: Array, glass_eye: Callable,
	home: Dictionary) -> Dictionary:
	var free: Array = []
	var cx := _clamp_from
	while cx < _w * 0.5 - 0.04:
		var at_edge := Vector2(side * cx, _far + _clamp_in)
		if not clamp_in(at_edge):
			free.append(at_edge)
		cx += _clamp_step
	var best := INF
	var best_xf := Transform3D()
	var best_clamp := Vector2(side * 0.3, _far + _clamp_in)
	for x: Variant in _xs:
		for z: Variant in _zs:
			for h: Variant in _hs:
				var c := Vector3(side * float(x), _y + float(h), float(z))
				var b := Basis.looking_at(c - _eye, Vector3.UP).rotated(Vector3.UP,
					deg_to_rad(r.randf_range(-jitter_turn, jitter_turn)))
				var xf := Transform3D(b, c)
				var head := xf * Vector3(0, 0, -panel.z * 0.5 - 0.05)
				var clamp := best_clamp
				var near := INF
				for f: Variant in free:
					var dd := (f as Vector2).distance_to(Vector2(head.x, head.z))
					if dd < near:
						near = dd
						clamp = f
				var bad := misfit(xf, clamp, sights, glass_eye, home, best) + r.randf() * 0.01
				if bad < best:
					best = bad
					best_xf = xf
					best_clamp = clamp
	return {"xf": best_xf, "clamp": best_clamp}


## Where the arm bends to hold the panel standing as [param xf] from its clamp at [param clamp]: the post's top (a little below
## the head), the elbow and the head behind the panel - or [] where it does not reach. Its segments are long enough that the
## elbow always bends: up over the line between them, as a monitor arm's does, leaning [param lean] to the side (away from the
## eye where it is more than nought, toward it where less).
func joints(xf: Transform3D, clamp: Vector2, lean: float) -> Array:
	var head := xf * Vector3(0, 0, -panel.z * 0.5 - 0.05)
	var top := Vector3(clamp.x, head.y - _drop, clamp.y)
	var span := head - top
	var d := span.length()
	if d > _reach * 2.0 or d < 0.05:
		return []
	var len := maxf(_reach * 0.4, d * 0.62)
	var dir := span / d
	var up := (Vector3.UP - dir * dir.y).normalized()
	var across := Vector3(span.z, 0.0, -span.x).normalized()
	if across.z > 0.0:
		across = -across
	var bend := (up * 0.8 + across * lean).normalized()
	bend = (bend - dir * bend.dot(dir)).normalized()
	var elbow := (top + head) * 0.5 + bend * sqrt(maxf(len * len - d * d * 0.25, 0.0))
	return [top, elbow, head]


## The arm's [param arm] joints meeting anything standing or off the surface's top: how many points along it do, a point every
## few centimeters.
func meets(arm: Array) -> int:
	var bodies: Dictionary = _standing["bodies"]
	var n := 0
	for i in 2:
		var a: Vector3 = arm[i]
		var b: Vector3 = arm[i + 1]
		for k in 9:
			var p := a.lerp(b, float(k) / 8.0)
			if p.z < _far - _behind or absf(p.x) > _w * 0.5:
				n += 1
				continue
			var sq := PackedVector2Array([Vector2(p.x - 0.02, p.z - 0.02), Vector2(p.x + 0.02, p.z - 0.02),
				Vector2(p.x + 0.02, p.z + 0.02),
				Vector2(p.x - 0.02, p.z + 0.02)])
			for o: Variant in bodies:
				if (bodies[o] as AABB).grow(0.02).has_point(p) \
					and Layout.meets(sq, p.y - 0.02, p.y + 0.02, _standing["parts"][o]):
					n += 1
	return n


## How many points along the arm's [param arm] joints are within the outline of the panel standing as [param xf] (and `clear`
## round it) but not behind its back by that much: in it, or across its glass. None, and the arm holds it from behind.
func through(arm: Array, xf: Transform3D) -> int:
	if arm.is_empty():
		return 0
	var to_panel := xf.affine_inverse()
	var half := panel * 0.5
	var n := 0
	for i in 2:
		for k in 17:
			var p: Vector3 = to_panel * (arm[i] as Vector3).lerp(arm[i + 1] as Vector3, float(k) / 16.0)
			if absf(p.x) < half.x + _clear and absf(p.y) < half.y + _clear and p.z > -half.z - _clear:
				n += 1
	return n


## Whether a clamp at [param clamp] (and its post) meets anything standing.
func clamp_in(clamp: Vector2) -> bool:
	var sq := PackedVector2Array([clamp + Vector2(-0.03 - _margin, -0.04), clamp + Vector2(0.03 + _margin, -0.04),
		clamp + Vector2(0.03 + _margin, 0.035 + _margin), clamp + Vector2(-0.03 - _margin, 0.035 + _margin)])
	for o: Variant in _standing["bodies"]:
		if Layout.meets(sq, _y, _y + 0.5, _standing["parts"][o]):
			return true
	return false


## The arm's joints for the panel standing as [param xf]: the elbow leaning each way of `leans` in turn, the first clear of what
## stands there and of the panel itself ([method meets], [method through]) - with none, the one that meets least; [] where it
## does not reach.
func fold(xf: Transform3D, clamp: Vector2) -> Array:
	var best: Array = []
	var least := 1 << 30
	for lean: Variant in _leans:
		var arm := joints(xf, clamp, float(lean))
		if arm.is_empty():
			return arm
		var n := meets(arm) + through(arm, xf)
		if n == 0:
			return arm
		if n < least:
			least = n
			best = arm
	return best


## How badly the panel stands as [param xf] on its arm from [param clamp]: out of the arm's reach, or panel or arm in something
## standing, outweigh the share of its glass hidden - from the eye and from its close-up ([param glass_eye]) - or out of the
## picture from [param home] ([method in_frame]), what it hides of each face in [param sights] past what that face allows, and
## how far the arm reaches (`reach_cost`). Past [param beat] it stops counting.
func misfit(xf: Transform3D, clamp: Vector2, sights: Array, glass_eye: Callable, home: Dictionary, beat := INF) -> float:
	var arm := fold(xf, clamp)
	if arm.is_empty():
		return 10000.0
	var bodies: Dictionary = _standing["bodies"]
	var bad := 0.0
	var block := Layout.block(AABB(-panel * 0.5, panel), xf)
	var corners := PackedVector3Array()
	var flat := PackedVector2Array()
	for i in 8:
		var w: Vector3 = xf * (block["box"] as AABB).get_endpoint(i)
		corners.append(w)
		flat.append(Vector2(w.x, w.z))
	var lo := INF
	var hi := -INF
	for w in corners:
		lo = minf(lo, w.y)
		hi = maxf(hi, w.y)
	var grown := Geometry2D.offset_polygon(Geometry2D.convex_hull(flat), _margin)
	var room := (block["world"] as AABB).grow(_margin)
	for o: Variant in bodies:
		if room.intersects(bodies[o]) and Layout.meets(grown[0], lo - _margin, hi + _margin, _standing["parts"][o]):
			bad += 1000.0
	bad += 1000.0 * (meets(arm) + through(arm, xf))
	# a short arm, low behind the panel
	bad += ((arm[2] as Vector3) - (arm[0] as Vector3)).length() * _reach_cost
	if bad >= beat:
		return bad
	var pts := PackedVector3Array()
	for i in 5:
		for j in 3:
			pts.append(xf * Vector3((0.2 * i - 0.4) * glass.x, (0.35 * j - 0.35) * glass.y, panel.z * 0.5 + 0.001))
	for eye: Variant in [_eye, glass_eye.call(xf * Vector3(0, 0, panel.z * 0.5), xf.basis.z)]:
		var mine := Layout.sight(pts, eye, "panel", 0.0)
		for o: Variant in bodies:
			bad += Layout.hidden(_standing["blocks"][o], mine)
	bad += 1.0 - in_frame(pts, home, _aspect)
	for sg: Variant in sights:
		bad += maxf(Layout.hidden([block], sg) - float(sg["most"]), 0.0)
	return bad


## The share of [param points] inside the picture a camera at [param spot] (`{aim, eye, fov}`) takes, its lens [param aspect]
## wide for its height.
static func in_frame(points: PackedVector3Array, spot: Dictionary, aspect: float) -> float:
	var eye: Vector3 = spot["eye"]
	var f := ((spot["aim"] as Vector3) - eye).normalized()
	var right := f.cross(Vector3.UP).normalized()
	var up := right.cross(f)
	var t := tan(deg_to_rad(float(spot["fov"]) * 0.5))
	var n := 0
	for p in points:
		var v := p - eye
		var z := v.dot(f)
		if z > 0.0 and absf(v.dot(up)) <= t * z and absf(v.dot(right)) <= t * aspect * z:
			n += 1
	return float(n) / maxf(float(points.size()), 1.0)

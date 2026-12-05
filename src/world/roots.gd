extends RefCounted
class_name Roots

## Roots - the roots of a hollow round a desk, a primitive a layout recipe sets (its `roots` row, [Layout]): large roots crawling
## down from the ceiling like neurons, some past the desk, some onto it and across it toward the chair.
##
## Grown from the seed: each root is a walk from the ceiling, drawn down and wandering, splitting now and then into thinner roots
## (a swelling at each split), thinning to its tip; at the floor it crawls a little way and ends. The hanging ones stand behind
## the desk and at its ends, never in the row's `keep_out` (over it and in front of it) nor its `keep_out_high` above the floor
## (the column before what the chair looks at); some come down past its edge to the floor. Systems of their own stand beside the
## desk on both sides, `beside_out` and further from its middle, coming down to the floor and crawling a long way along it; at
## each end one clings under the desk's edge, runs down its front corner and out across the floor toward the chair. The ones on
## the desk come down behind it, over its far edge or its ends where there is a gap, and crawl across its top toward the chair
## through the open room between the things standing on it ([method build]'s footprints), meandering, each as thick as its way
## lets it be, and after a moderate reach go over the near edge and hang down the desk's front ([method _desk_root]); how much of
## each is grown is a pure function of show time and its Growth ([method grow]: all of it from the start unless told otherwise),
## its tip a taper moving on along it. No root goes through what fills the air beside the desk ([method build]'s `clear`): it goes
## round ([method _cleared]).
##
## A prop on its desk's Props card: how many hang, cross the desk and stand beside it, how thick they are, how much they wander,
## how often they split and how fast the desk's grow are its properties ([constant FIELDS]), each set by a person or drawn by its
## own number ([Roll]); kept unrolled, they are the hollow's own, grown from the desk's number.

## What the roots can be told: how many hang from the ceiling, cross the desk and stand beside it on each side, how thick they are
## (over their own), how much they wander, how often they split, and how fast the ones on the desk grow to their full length.
## Their defaults are the hollow's own; Growth is never rolled.
const FIELDS := {
	"hanging": {"label": "Hanging", "blurb": "How many systems of roots hang from the ceiling.", "type": "whole", "min": 0,
		"max": 48, "default": 24, "roll": [12, 36]},
	"on_desk": {"label": "On the desk", "blurb": "How many crawl across the desk toward the chair.", "type": "whole", "min": 0,
		"max": 8,
		"default": 4, "roll": [2, 6]},
	"beside": {"label": "Beside", "blurb": "How many stand beside the desk on each side.", "type": "whole", "min": 0, "max": 16,
		"default": 8, "roll": [4, 12]},
	"thick": {"label": "Thickness", "blurb": "How thick they are, over the hollow's own.", "type": "number", "min": 0.4,
		"max": 2.0,
		"default": 1.0, "roll": [0.7, 1.35, 0.05]},
	"wander": {"label": "Wander", "blurb": "How much they wander as they come down.", "type": "number", "min": 0.05, "max": 0.9,
		"default": 0.42, "roll": [0.26, 0.6]},
	"split": {"label": "Splits", "blurb": "How often they split into thinner roots.", "type": "number", "min": 0.0, "max": 0.15,
		"default": 0.05, "roll": [0.025, 0.085, 0.005]},
	"growth": {"label": "Growth", "blurb": "How fast the roots on the desk reach their full length: 1 there from the start, 0 never past where they begin, faster the higher between.",
		"type": "fraction", "default": 1.0},
}
## How many roots run along under each end.
const UNDER := 1
## A walk's step (m) and how hard it is drawn down (how much it wanders a step and how likely it is to split, [constant FIELDS]).
const STEP := 0.055
const DOWN := 0.32
## Radii (m): a hanging root's at the ceiling, least and most; its tip; a root on the desk's at the edge.
const THICK := Vector2(0.035, 0.11)
const TIP := 0.004
const DESK_THICK := Vector2(0.018, 0.03)
## The desk's grid for the roots' way across it (m a cell), and how near a thing a root's middle may be (m): it comes on and
## goes only where there is room for a root this thick and more, never squeezed between two things.
const CELL := 0.02
const GRID_MARGIN := 0.04
## A root on the desk (m): the least and most it reaches across the top before it goes over the near edge; a way to the edge up to
## this much longer than its reach is still taken, a longer one left for an end on the top; a way shorter than the least of all is
## no root on the desk. How far down the desk's front it hangs once over. How thick it is where it comes over the far edge (over
## its own), and how much of that goes over the near one.
const DESK_REACH := Vector2(0.45, 0.85)
const REACH_OVER := 1.25
const REACH_LEAST := 0.2
const HANG := Vector2(0.14, 0.34)
const EDGE_THICK := 1.5
const OVER_THICK := 0.5
## The ground as a root finds it ([method _weigh]): the room it likes round it (m) and how much dearer its way is hard against a
## thing; how much dearer the hard patches that make it meander are, and how many of them a meter; how much dearer where another
## root lies. Where it may go over the near edge: every this many cells along it.
const ROOM_WIDE := 0.12
const ROOM_DEAR := 3.0
const MEANDER := 2.2
const MEANDER_GRAIN := 4.5
const ROOT_DEAR := 6.0
const EDGE_EVERY := 3
## How near a thing a root's skin comes (m); how fast it thins toward a narrow place (m of radius a m along it); how many times
## its way is eased ([method _eased]).
const SKIN_GAP := 0.008
const THIN_RATE := 0.14
const EASE_PASSES := 24
## How far a root sways off its way to either side (m), the lengths of its two waves (m), how far along it the sway comes in
## from each end, and how far inside the desk's ends and far edge its middle keeps.
const SWAY := 0.03
const SWAY_WAVES := Vector2(0.26, 0.61)
const SWAY_EASE := 0.07
const SWAY_IN := 0.015
## Sides round a root (more for a thick one).
const SIDES := 9
## The share of the desk's roots grown at the start of the night where they grow at all, and how long they take to grow the rest
## at a Growth of one half (s; [method grown]).
const GROWN_AT_START := 0.62
const GROWN_BY := 1500.0
## How far a root keeps from what it goes round, past its own thickness (m).
const CLEAR_GAP := 0.04
## The longest step along a hanging root's line before it is filled in (m, [method _dense]).
const DENSE_STEP := 0.05
## How many times a root's line is smoothed and cleared again before it is drawn ([method _kept_clear]).
const CLEAR_PASSES := 4

var _seed := 1
var _ceiling := 0.0              # the hollow ([method _init]): its ceiling's height, its half width and depth (x, z)
var _hollow := Vector3.ZERO
var _w := 0.0                    # the desk: its width and depth, its top's height, its far and near edges
var _d := 0.0
var _y := 0.0
var _far := 0.0
var _near := 0.0
var _keep_desk := Rect2()        # where no hanging root goes (x, z), and where none goes above the floor
var _keep_high := Rect2()
var _beside_out := 0.0           # how far out from the middle the systems beside the desk keep (m)
var _v := {}                     # what the roots are told ([constant FIELDS]), as this build has it
var _desk_mat: ShaderMaterial
var _growth := 1.0               # how fast the desk's roots grow ([constant FIELDS] `growth`)
var _feet: Array = []
var _held := Rect2()
var _clear: Array = []           # what no root goes through (AABBs, the set's space)
var _room := PackedFloat32Array()    # each cell of the desk's grid: how far it is from the nearest thing (m)
var _taken := PackedByteArray()      # ...and whether a root lies over it
## Every root off the desk's top as made, `{points, radii}`: the hanging ones, those beside the desk and under its ends.
var hanging: Array = []
## The roots on the desk as made: each `{from, to, leaves, reach}` - where it came onto the desk and where it goes over the
## near edge (`leaves`) or its tip is grown to (x, z, m), and how far that is along it.
var on_desk: Array = []
## What lies on the desk's top, every root and tendril there: `{points, radii, from, off}` - its points from `from` on are on
## the top, up to `off` where it goes over the near edge and hangs (-1: it ends on the top). A gate holds that none comes
## nearer what stands there than it is thick.
var lying: Array = []


## Roots by the recipe's `roots` row [param rule] (`keep_out`, `keep_out_high`: rects `[x, z, width, depth]`; `beside_out`) round
## [param desk] (`{ceiling, hollow, w, d, y, far, near}`: the ceiling's height, the hollow's half width and depth as a Vector3's x
## and z, the desk's width, depth, top, far and near edges).
func _init(rule: Dictionary, desk: Dictionary) -> void:
	_ceiling = float(desk["ceiling"])
	_hollow = desk["hollow"]
	_w = float(desk["w"])
	_d = float(desk["d"])
	_y = float(desk["y"])
	_far = float(desk["far"])
	_near = float(desk["near"])
	_keep_desk = Layout.rect(rule["keep_out"], {})
	_keep_high = Layout.rect(rule["keep_out_high"], {})
	_beside_out = float(rule["beside_out"])


## What roots kept as [param spec] (`{seed, <its fields set>}`, [method Roll.own_or_drawn]) are told, every field.
static func values_of(spec: Dictionary) -> Dictionary:
	return Roll.own_or_drawn(FIELDS, spec)


## What roots told [param v] ([method values_of]) are, in a line.
static func line_of(v: Dictionary) -> String:
	return "%d hanging, %d across the desk, %d beside it each side" % [int(v["hanging"]), int(v["on_desk"]), int(v["beside"])]


## Build them for [param seed], keeping clear of [param footprints] on the desk (Rect2s in x, z) and of [param held], where a
## phone laid open lies: its way, its tendrils and its wander all avoid them - and going round
## [param clear] (AABBs: what fills the air by the desk) - as [param spec] keeps them (`{seed, <its fields set>}`, [method
## Roll.own_or_drawn]: rolled, grown from its own number instead).
func build(seed: int, footprints: Array, held := Rect2(), clear: Array = [], spec := {}) -> Node3D:
	_v = Roll.own_or_drawn(FIELDS, spec)
	_seed = int(spec["seed"]) if typeof(spec.get("seed")) in [TYPE_INT, TYPE_FLOAT] else seed
	seed = _seed
	var hanging_n := int(_v["hanging"])
	var beside_n := int(_v["beside"])
	var thick: Vector2 = THICK * float(_v["thick"])
	_feet = footprints + ([held] if held.has_area() else [])
	_held = held
	_clear = _merged(clear)
	var root := Node3D.new()
	root.name = "Roots"
	var hang_mat := _material(1.0)
	_growth = float(_v["growth"])
	_desk_mat = _material(grown(0.0, _growth))
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, "roots"])
	var paths: Array = []
	var tries := 0
	while paths.size() < hanging_n * 3 and tries < hanging_n * 6:
		tries += 1
		var near := r.randf() < 0.6
		var at := Vector3(r.randf_range(-2.4, 2.4), _ceiling, r.randf_range(-1.5, -0.62) if near
			else r.randf_range(-2.4, 0.6))
		if _kept_out(at):
			continue
		var made: Array = []
		_walk(r, at, Vector3(r.randf_range(-0.4, 0.4), -1.0, r.randf_range(-0.3, 0.3)).normalized(),
			r.randf_range(thick.x, thick.y),
			r.randf_range(2.6, 5.0), 0, made)
		paths.append_array(made)
		if paths.size() >= hanging_n * 3:
			break
	for side: Variant in [-1.0, 1.0]:
		var n := 0
		var tries_side := 0
		while n < beside_n and tries_side < beside_n * 4:
			tries_side += 1
			var at := Vector3(side * r.randf_range(_beside_out, _hollow.x - 0.3), _ceiling,
				r.randf_range(-1.8, 0.7))
			var made: Array = []
			_walk(r, at, Vector3(r.randf_range(-0.3, 0.3), -1.0, r.randf_range(-0.3, 0.3)).normalized(),
				r.randf_range(thick.x, thick.y * 0.85),
				r.randf_range(3.2, 5.6), 1, made, 0.55, _beside_out * side)
			paths.append_array(made)
			n += 1
		for k in UNDER:
			_under_root(r, side, paths)
	for i in paths.size():
		paths[i] = _drawn_clear(paths[i])
	hanging = paths
	var hang := MeshInstance3D.new()
	hang.name = "Hanging"
	hang.mesh = _mesh(paths)
	hang.material_override = hang_mat
	root.add_child(hang)
	var desk: Array = []
	var grid := _desk_grid()
	var used: Array = []
	for k in int(_v["on_desk"]):
		_desk_root(r, k, grid, desk, used)
	var on := MeshInstance3D.new()
	on.name = "OnTheDesk"
	on.mesh = _mesh(desk)
	on.material_override = _desk_mat
	root.add_child(on)
	return root


## How much of the desk's roots is grown at show time [param t] at Growth [param growth]: all of it at 1; [constant
## GROWN_AT_START] for ever at 0; between, from that at the start to all of it, easing out, after [constant GROWN_BY] seconds at
## one half (sooner the higher).
static func grown(t: float, growth: float) -> float:
	if growth >= 1.0:
		return 1.0
	if growth <= 0.0:
		return GROWN_AT_START
	var u := clampf(t / (GROWN_BY * (1.0 - growth) / growth), 0.0, 1.0)
	return lerpf(GROWN_AT_START, 1.0, 1.0 - pow(1.0 - u, 1.6))


## The desk's roots as grown at [param t].
func grow(t: float) -> void:
	if _desk_mat != null:
		_desk_mat.set_shader_parameter("growth", grown(t, _growth))


func _material(growth: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/dispatch_root.gdshader")
	m.set_shader_parameter("growth", growth)
	return m


## Is [param p] where no hanging root may be?
func _kept_out(p: Vector3) -> bool:
	var xz := Vector2(p.x, p.z)
	return _keep_desk.has_point(xz) or (_keep_high.has_point(xz) and p.y > 0.3)


## One root's walk from [param at] going [param dir], [param r0] thick, [param budget] meters long at most: a path
## `{points, radii}` into [param out], and the roots it splits into after it (at most [param depth] 3 deep). At the floor it
## crawls [param crawl] of its length at most; with [param outer] it keeps at least that far out to its side (x, signed).
func _walk(r: RandomNumberGenerator, at: Vector3, dir: Vector3, r0: float, budget: float, depth: int, out: Array, crawl := 0.25,
		outer := 0.0) -> void:
	var pts := PackedVector3Array([at])
	var rad := PackedFloat32Array([r0])
	var p := at
	var d := dir
	var gone := 0.0
	var on_floor := 0.0
	while gone < budget:
		d = (d + Vector3(r.randf_range(-1, 1), r.randf_range(-0.6, 0.6), r.randf_range(-1, 1)) * float(_v["wander"])
			+ Vector3.DOWN * DOWN).normalized()
		var next := p + d * STEP
		if _kept_out(next):
			var away := _away(next)
			d = (d + away * 1.4).normalized()
			next = p + d * STEP
			if _kept_out(next):
				next = p + away * STEP
		if outer != 0.0:
			next.x = signf(outer) * maxf(absf(next.x), absf(outer))
		next.x = clampf(next.x, -_hollow.x + 0.1, _hollow.x - 0.1)
		next.z = clampf(next.z, -0.6 - _hollow.z + 0.1, 0.9)
		var thick := _radius(r0, gone / budget)
		if next.y < thick:
			next.y = thick
			d.y = 0.0
			on_floor += STEP
			if on_floor > budget * crawl:
				break
		p = next
		gone += STEP
		pts.append(p)
		rad.append(_radius(r0, gone / budget))
		if depth < 3 and r.randf() < float(_v["split"]) and rad[rad.size() - 1] > 0.012 and gone > 0.4:
			rad[rad.size() - 1] *= 1.35
			var axis := d.cross(Vector3(r.randf(), r.randf(), r.randf()).normalized()).normalized()
			var cd := d.rotated(axis, deg_to_rad(r.randf_range(35.0, 70.0)))
			_walk(r, p, cd, rad[rad.size() - 1] * 0.62, (budget - gone) * r.randf_range(0.4, 0.85), depth + 1, out, crawl, outer)
	if pts.size() >= 3:
		out.append({"points": pts, "radii": rad})


## [param boxes] with any two nearer than a root is thick made one, the box round both: a root pushed out of one never lands in
## another, nor squeezes between them.
static func _merged(boxes: Array) -> Array:
	var out: Array = boxes.duplicate()
	var joined := true
	while joined:
		joined = false
		for i in out.size():
			for j in range(i + 1, out.size()):
				if (out[i] as AABB).grow(THICK.y + CLEAR_GAP).intersects(out[j] as AABB):
					out[i] = (out[i] as AABB).merge(out[j] as AABB)
					out.remove_at(j)
					joined = true
					break
			if joined:
				break
	return out


## [param pts] (each [param rad] thick) kept out of what no root goes through ([member _clear]) - the first [param upto] of them,
## all for -1: each run of points inside one box pushed out together through the side (x or z, never up or down) that moves the
## run least in all - so a root passing through goes round the box's side, one only grazing it out by the face it touched -
## [constant CLEAR_GAP] off.
func _cleared(pts: PackedVector3Array, rad: PackedFloat32Array, upto := -1) -> PackedVector3Array:
	if _clear.is_empty():
		return pts
	var out := pts.duplicate()
	var n := pts.size() if upto < 0 else mini(upto, pts.size())
	var i := 0
	while i < n:
		var box := -1
		for b in _clear.size():
			if (_clear[b] as AABB).grow(rad[i] + CLEAR_GAP).has_point(out[i]):
				box = b
				break
		if box < 0:
			i += 1
			continue
		var j := i
		while j < n and (_clear[box] as AABB).grow(rad[j] + CLEAR_GAP).has_point(out[j]):
			j += 1
		var best := 0
		var least := INF
		for face in 4:
			var cost := 0.0
			for k in range(i, j):
				cost += out[k].distance_to(_to_face(out[k], (_clear[box] as AABB).grow(rad[k] + CLEAR_GAP), face))
			if cost < least:
				least = cost
				best = face
		for k in range(i, j):
			out[k] = _to_face(out[k], (_clear[box] as AABB).grow(rad[k] + CLEAR_GAP), best)
		i = j
	return out


## [param p] moved out to side [param face] of [param g] (0 its low x, 1 high x, 2 low z, 3 high z).
static func _to_face(p: Vector3, g: AABB, face: int) -> Vector3:
	match face:
		0:
			p.x = g.position.x
		1:
			p.x = g.end.x
		2:
			p.z = g.position.z
		_:
			p.z = g.end.z
	return p


## [param path] (`{points, radii}`) with each step longer than [constant DENSE_STEP] filled in along a smooth curve through its
## own points (Catmull-Rom; its radii between): the line its tube is drawn along ([method _mesh]), so what is kept clear ([method
## _cleared]) is what is drawn - a long step's chord never cuts through what its ends go round.
static func _dense(path: Dictionary) -> Dictionary:
	var pts: PackedVector3Array = path["points"]
	var rad: PackedFloat32Array = path["radii"]
	var n := pts.size()
	if n < 2:
		return path
	var out_p := PackedVector3Array()
	var out_r := PackedFloat32Array()
	for i in n - 1:
		out_p.append(pts[i])
		out_r.append(rad[i])
		var steps := ceili(pts[i].distance_to(pts[i + 1]) / DENSE_STEP)
		var a := pts[maxi(i - 1, 0)]
		var b := pts[i]
		var c := pts[i + 1]
		var d := pts[mini(i + 2, n - 1)]
		for k in range(1, steps):
			var u := float(k) / float(steps)
			var u2 := u * u
			out_p.append(0.5
				* (2.0 * b + (c - a) * u + (2.0 * a - 5.0 * b + 4.0 * c - d) * u2 + (3.0 * b - a - 3.0 * c + d) * u2 * u))
			out_r.append(lerpf(rad[i], rad[i + 1], u))
	out_p.append(pts[n - 1])
	out_r.append(rad[n - 1])
	var out := path.duplicate()
	out["points"] = out_p
	out["radii"] = out_r
	return out


## [param pts] kept out of what no root goes through ([method _cleared]) as it will be drawn: cleared, smoothed as its tube is
## ([method _smoothed]) and cleared again, [constant CLEAR_PASSES] times - so where a run of it was moved out to a face, the
## stretch between that and the rest is drawn outside too. The first [param upto] of them, all for -1.
func _kept_clear(pts: PackedVector3Array, rad: PackedFloat32Array, upto := -1) -> PackedVector3Array:
	var out := _cleared(pts, rad, upto)
	if _clear.is_empty():
		return out
	for _k in CLEAR_PASSES:
		out = _cleared(_smoothed(out, upto), rad, upto)
	return out


## Hanging root [param path] (`{points, radii}`) as it is drawn, kept out of what no root goes through ([member _clear]): filled
## in ([method _dense]), cleared, then [constant CLEAR_PASSES] times filled in where clearing left a jump, smoothed and cleared
## again, and filled in and cleared a last time - kept `drawn`, so its tube is drawn on just these points ([method _mesh]).
func _drawn_clear(path: Dictionary) -> Dictionary:
	var out := _dense(path)
	if _clear.is_empty():
		return out
	out["points"] = _cleared(out["points"], out["radii"])
	for _k in CLEAR_PASSES:
		out = _dense(out)
		out["points"] = _cleared(_smoothed(out["points"]), out["radii"])
	out = _dense(out)
	out["points"] = _cleared(out["points"], out["radii"])
	out["drawn"] = true
	return out


## [param pts] smoothed once as a root's tube is drawn ([method _mesh]): each point a quarter of the way to its neighbours'
## middle, its ends kept; the first [param upto] of them, all for -1.
static func _smoothed(pts: PackedVector3Array, upto := -1) -> PackedVector3Array:
	var n := pts.size()
	var m := n if upto < 0 else mini(upto, n)
	var out := pts.duplicate()
	for i in range(1, mini(m, n - 1)):
		out[i] = (pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25
	return out


static func _radius(r0: float, u: float) -> float:
	return TIP + (r0 - TIP) * pow(clampf(1.0 - u, 0.0, 1.0), 0.75)


## The way out of the kept-out region nearest [param p] (in x and z).
func _away(p: Vector3) -> Vector3:
	var box: Rect2 = _keep_desk if _keep_desk.has_point(Vector2(p.x, p.z)) else _keep_high
	var dl := p.x - box.position.x
	var dr := box.end.x - p.x
	var db := p.z - box.position.y
	var m := minf(dl, minf(dr, db))
	if m == dl:
		return Vector3.LEFT
	if m == dr:
		return Vector3.RIGHT
	return Vector3.FORWARD


## A root under the desk's end at [param side] (-1 left, 1 right): down from the ceiling beside the end, along under its
## edge toward the chair, down its front corner to the floor and out across it a way. Just outside the top's own edge, so
## it clings to the desk and never goes into it; where what fills the air by the desk stands against that end (the printer's
## paper hanging down it), it comes down in front of that and clings from there ([method _in_front]).
func _under_root(r: RandomNumberGenerator, side: float, out: Array) -> void:
	var y := _y
	var x := side * (_w * 0.5 + 0.035)
	var r0 := r.randf_range(0.022, 0.034)
	var pts := PackedVector3Array()
	var top := Vector3(side * r.randf_range(1.4, 1.9), _ceiling, r.randf_range(-0.9, -0.35))
	var a := Vector3(x, y - 0.055, r.randf_range(-0.5, -0.25))
	var front := _in_front(Vector2(a.x, a.y), r0)
	if front > a.z:
		a.z = front
		top.z = maxf(top.z, front - 0.1)
	for i in 26:
		var u := float(i) / 25.0
		var p := top.lerp(a, u)
		p.x += side * sin(u * PI) * 0.12
		p.z += sin(u * PI * 2.0) * 0.05
		pts.append(p)
	var b := Vector3(x, y - 0.06, _near - 0.05)
	for i in range(1, 18):
		var u := float(i) / 17.0
		var p := a.lerp(b, u)
		p.y -= absf(sin(u * PI * 3.0)) * 0.012
		p.x += side * sin(u * PI * 2.0 + 0.7) * 0.008
		pts.append(p)
	var c := Vector3(x + side * 0.01, r0, _near - 0.03)
	for i in range(1, 16):
		var u := float(i) / 15.0
		var p := b.lerp(c, u)
		p.x += side * sin(u * PI) * 0.03
		pts.append(p)
	var d := c + Vector3(-side * r.randf_range(0.0, 0.25), 0.0, r.randf_range(0.2, 0.45))
	for i in range(1, 12):
		var u := float(i) / 11.0
		var p := c.lerp(d, u)
		p.x += sin(u * PI * 2.0) * 0.03
		p.y = r0 * (1.0 - u * 0.6)
		pts.append(p)
	var rad := PackedFloat32Array()
	for i in pts.size():
		rad.append(lerpf(r0, TIP, pow(float(i) / float(pts.size() - 1), 0.85)))
	out.append({"points": pts, "radii": rad})


## How far toward the chair (z) a root [param r] thick running along z at [param at] (x, y) keeps clear of what fills the air by
## the desk ([member _clear]); -INF where none of it is there.
func _in_front(at: Vector2, r: float) -> float:
	var most := -INF
	for b: Variant in _clear:
		var box := (b as AABB).grow(r + CLEAR_GAP)
		if at.x >= box.position.x and at.x <= box.end.x and at.y >= box.position.y and at.y <= box.end.y:
			most = maxf(most, box.end.z)
	return most


## The [param k]th root on the desk: down from the ceiling behind the desk to its far edge (or an end) at a gap between
## the things standing there, over the edge, and across the top toward the chair - not by the shortest way, but as a root
## goes: through the open room, where the ground is soft for it ([method _weigh]), a moderate reach ([constant DESK_REACH]),
## and then over the near edge and down the desk's front ([method _leaving]); with no way to the edge that short, it ends
## on the top at its reach. It is as thick as the room it passes through lets it be ([method _fitted]), so its skin never
## meets what stands there. Now and then a fine tendril goes off its side. Into [param out]: the root, then its tendrils.
func _desk_root(r: RandomNumberGenerator, k: int, grid: AStarGrid2D, out: Array, used: Array) -> void:
	var gaps := _gaps()
	if gaps.is_empty():
		return
	_weigh(grid, r.randi())
	# its own way in, and a way from it toward the chair: each gap in turn from its own, the first that has one
	var entry := Vector2.INF
	var got := {}
	for g in gaps.size():
		var e: Vector2 = gaps[(k * 2 + g) % gaps.size()]
		if used.has(e) or grid.is_point_solid(_cell(e)):
			continue
		got = _leaving(r, e, grid)
		if not got.is_empty():
			entry = e
			break
	if entry == Vector2.INF:
		return
	used.append(entry)
	var y := _y
	var r0 := r.randf_range(DESK_THICK.x, DESK_THICK.y) * float(_v["thick"])
	var flat := _eased(r, got["way"])
	var leaves: bool = got["leaves"]
	# how thick: its own at the edge it comes over, thinning along the top - to a tip there, or to what goes over the near edge
	var lens := PackedFloat32Array([0.0])
	for i in range(1, flat.size()):
		lens.append(lens[i - 1] + flat[i].distance_to(flat[i - 1]))
	var reach := maxf(lens[lens.size() - 1], 0.001)
	var at_edge := r0 * EDGE_THICK
	var at_end := at_edge * OVER_THICK if leaves else TIP
	var flat_r := PackedFloat32Array()
	for i in flat.size():
		flat_r.append(lerpf(at_edge, at_end, pow(lens[i] / reach, 0.9)))
	flat_r = _fitted(flat, flat_r, lens)
	# its way down: from the ceiling to the edge, as thick there as the top lets it begin
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	var behind := entry + (Vector2(0, -0.08) if absf(entry.y - _far) < 0.03 else Vector2(signf(entry.x) * 0.08, 0))
	var top := Vector3(behind.x + r.randf_range(-0.5, 0.5), _ceiling, behind.y - r.randf_range(0.2, 0.6))
	var drop := Vector3(behind.x, y + 0.03, behind.y)
	var thin := flat_r[0] / at_edge
	for i in 30:
		var u := float(i) / 29.0
		var p := top.lerp(drop, u)
		p.x += sin(u * PI * 2.0 + float(k)) * 0.06 * (1.0 - u)
		p.z += sin(u * PI) * -0.12
		pts.append(p)
		rad.append(lerpf(r0 * 1.8, at_edge, u) * thin)
	# filled in to the line it is drawn on, as far as the first point of its way across the top
	pts.append(Vector3(flat[0].x, y + flat_r[0] * 0.85, flat[0].y))
	rad.append(flat_r[0])
	var head := _dense({"points": pts, "radii": rad})
	pts = head["points"]
	rad = head["radii"]
	var edge := pts.size() - 1
	for i in range(1, flat.size()):
		pts.append(Vector3(flat[i].x, y + flat_r[i] * 0.85, flat[i].y))
		rad.append(flat_r[i])
	var off := -1
	if leaves:
		off = pts.size()
		var hung := _hang(r, pts[pts.size() - 1], rad[rad.size() - 1])
		pts.append_array(hung["points"])
		rad.append_array(hung["radii"])
	# its way down goes round what fills the air by the desk
	pts = _kept_clear(pts, rad, edge)
	out.append({"points": pts, "radii": rad, "grow_at": edge})
	lying.append({"points": pts, "radii": rad, "from": edge, "off": off})
	on_desk.append({"from": entry, "to": flat[flat.size() - 1], "leaves": leaves, "reach": reach})
	_take(flat, flat_r)
	var lens_all := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		lens_all.append(lens_all[i - 1] + pts[i].distance_to(pts[i - 1]))
	var grown_len := maxf(lens_all[lens_all.size() - 1] - lens_all[edge], 1e-4)
	# Tendrils: fine roots off its side on the desk, each short and wandering until something stands in its way, and growing
	# only once the root has grown to where it leaves it (`grow_from`: how much of the root is grown there)
	for t in r.randi_range(1, 3):
		var at := r.randi_range(int(flat.size() * 0.25), maxi(int(flat.size() * 0.8), int(flat.size() * 0.25) + 1))
		at = clampi(at, 1, flat.size() - 2)
		var grow_from := clampf((lens_all[edge + at] - lens_all[edge]) / grown_len, 0.0, 1.0)
		var dir := (flat[at + 1] - flat[at - 1]).normalized().rotated(r.randf_range(0.7, 1.3)
			* (1.0 if r.randf() < 0.5 else -1.0))
		var tp := PackedVector3Array()
		var p := flat[at]
		var tr := maxf(flat_r[at] * 0.45, TIP)
		for _i in r.randi_range(10, 22):
			tp.append(Vector3(p.x, y + tr * 0.8, p.y))
			dir = dir.rotated(r.randf_range(-0.45, 0.45))
			var next := p + dir * 0.012
			if _blocked(next, tr + 0.008) or absf(next.x) > _w * 0.5 - 0.02 or next.y > _near - 0.02 \
				or next.y < _far + 0.01:
				break
			p = next
		if tp.size() >= 5:
			var trad := PackedFloat32Array()
			for i in tp.size():
				trad.append(lerpf(tr, TIP * 0.6, float(i) / float(tp.size() - 1)))
			out.append({"points": tp, "radii": trad, "grow_at": 0, "grow_from": grow_from, "tendril": true})
			lying.append({"points": tp, "radii": trad, "from": 0, "off": -1})


## The desk's top as a grid for the roots' way across it: a cell [constant CELL] across, solid where something stands (and
## a margin round it), and where a phone laid open will lie. How much room each cell has round it is kept ([member _room]).
func _desk_grid() -> AStarGrid2D:
	var g := AStarGrid2D.new()
	var w := int(ceil(_w / CELL))
	var d := int(ceil(_d / CELL))
	g.region = Rect2i(0, 0, w, d)
	g.cell_size = Vector2(1, 1)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	g.update()
	_room = PackedFloat32Array()
	_room.resize(w * d)
	_taken = PackedByteArray()
	_taken.resize(w * d)
	for i in w:
		for j in d:
			var p := _point(Vector2i(i, j))
			_room[j * w + i] = room_at(p)
			if _blocked(p, GRID_MARGIN):
				g.set_point_solid(Vector2i(i, j), true)
	return g


## How far [param p] (x, z) is from the nearest thing standing on the desk (m; 0 inside one).
func room_at(p: Vector2) -> float:
	var least := INF
	for f: Variant in _feet:
		var rect: Rect2 = f
		var d := Vector2(maxf(maxf(rect.position.x - p.x, p.x - rect.end.x), 0.0),
			maxf(maxf(rect.position.y - p.y, p.y - rect.end.y), 0.0)).length()
		least = minf(least, d)
	return least


## The ground as one root finds it ([param grid]'s weights, from [param seed]): dearer the nearer a thing it is (within
## [constant ROOM_WIDE]), dearer where another root already lies, and hard in patches of its own - so its cheapest way keeps to
## the open room and meanders, no two roots the same way.
func _weigh(grid: AStarGrid2D, seed: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = MEANDER_GRAIN
	var w := grid.region.size.x
	var d := grid.region.size.y
	for i in w:
		for j in d:
			var c := Vector2i(i, j)
			if grid.is_point_solid(c):
				continue
			var p := _point(c)
			var cost := 1.0 + ROOM_DEAR * clampf(1.0 - _room[j * w + i] / ROOM_WIDE, 0.0, 1.0) \
				+ MEANDER * (0.5 + 0.5 * noise.get_noise_2d(p.x, p.y))
			if _taken[j * w + i] != 0:
				cost += ROOT_DEAR
			grid.set_point_weight_scale(c, cost)


## The cells a root lying along [param flat] ([param rad] thick) covers, kept for the roots after it ([member _taken]).
func _take(flat: PackedVector2Array, rad: PackedFloat32Array) -> void:
	var w := int(ceil(_w / CELL))
	var d := int(ceil(_d / CELL))
	for i in flat.size():
		var reach := ceili((rad[i] + CELL) / CELL)
		var c := _cell(flat[i])
		for dx in range(-reach, reach + 1):
			for dz in range(-reach, reach + 1):
				var n := c + Vector2i(dx, dz)
				if n.x >= 0 and n.x < w and n.y >= 0 and n.y < d:
					_taken[n.y * w + n.x] = 1


## Where a root come onto the desk at [param entry] goes: `{way (cells), leaves}`, {} for no way worth one. It wants a reach
## of its own across the top ([constant DESK_REACH]). Of the ways to the near edge no longer than it reaches ([constant
## REACH_OVER]) it takes the one nearest that, a little at random and apart from where the roots before it went, and leaves
## over the edge there. With none that short, it ends on the top at its reach: along the shortest way to the edge, or - shut in
## among the things, no way to the edge at all - toward as near the chair's side as it can get ([method _deepest]).
func _leaving(r: RandomNumberGenerator, entry: Vector2, grid: AStarGrid2D) -> Dictionary:
	var start := _cell(entry)
	var want := r.randf_range(DESK_REACH.x, DESK_REACH.y)
	var row := grid.region.size.y - 1
	var best := PackedVector2Array()
	var best_score := INF
	var short := PackedVector2Array()
	var short_len := INF
	for i in range(1, grid.region.size.x - 1, EDGE_EVERY):
		var c := Vector2i(i, row)
		if grid.is_point_solid(c):
			continue
		var way := grid.get_point_path(start, c, false)
		if way.size() < 6:
			continue
		var length := _way_length(way)
		if length < short_len:
			short_len = length
			short = way
		if length > want * REACH_OVER:
			continue
		var score := absf(length - want) + r.randf_range(0.0, 0.08)
		var at := _point(c)
		for o: Variant in on_desk:
			score += maxf(0.0, 0.25 - at.distance_to((o as Dictionary)["to"])) * 2.0
		if score < best_score:
			best_score = score
			best = way
	if not best.is_empty():
		return {"way": best, "leaves": true}
	if short.is_empty():
		var deep := _deepest(r, start, grid)
		short = grid.get_point_path(start, deep, false) if deep != start else PackedVector2Array()
	# as far along it as it reaches
	var cut := PackedVector2Array()
	var gone := 0.0
	for n in short.size():
		if n > 0:
			gone += short[n].distance_to(short[n - 1]) * CELL
		if gone > want:
			break
		cut.append(short[n])
	return {"way": cut, "leaves": false} if _way_length(cut) >= REACH_LEAST else {}


## How long [param way] (cells) is (m).
static func _way_length(way: PackedVector2Array) -> float:
	var length := 0.0
	for n in range(1, way.size()):
		length += way[n].distance_to(way[n - 1]) * CELL
	return length


## Of every free cell a root can get to from [param start] (a flood over the grid), the one nearest the chair's side of the
## desk, a little at random and apart from where the roots before it went.
func _deepest(r: RandomNumberGenerator, start: Vector2i, grid: AStarGrid2D) -> Vector2i:
	var seen := {start: true}
	var front: Array = [start]
	var best := start
	var best_score := -INF
	while not front.is_empty():
		var c: Vector2i = front.pop_back()
		var p := _point(c)
		var score := p.y + r.randf_range(0.0, 0.06)
		for o: Variant in on_desk:
			score -= maxf(0.0, 0.18 - p.distance_to((o as Dictionary)["to"])) * 4.0
		if score > best_score:
			best_score = score
			best = c
		for d: Variant in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if grid.is_in_boundsv(n) and not seen.has(n) and not grid.is_point_solid(n):
				seen[n] = true
				front.append(n)
	return best


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int((p.x + _w * 0.5) / CELL), 0, int(ceil(_w / CELL)) - 1),
		clampi(int((p.y - _far) / CELL), 0, int(ceil(_d / CELL)) - 1))


func _point(c: Vector2i) -> Vector2:
	return Vector2((float(c.x) + 0.5) * CELL - _w * 0.5, (float(c.y) + 0.5) * CELL + _far)


## A grid's way in meters as a root lies along it: its corners cut twice, then eased [constant EASE_PASSES] times - each point
## toward the middle of its neighbours, kept where that would bring it nearer a thing than the grid lets a root's middle be -
## and swaying off it to either side as it goes ([constant SWAY], two waves of its own from [param r]), by no more than half
## the room it has to spare there, never past the desk's own edges, and not at all at its two ends.
func _eased(r: RandomNumberGenerator, way: PackedVector2Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for c in way:
		pts.append(_point(Vector2i(int(c.x), int(c.y))))
	for _k in 2:
		var sm := PackedVector2Array([pts[0]])
		for i in pts.size() - 1:
			sm.append(pts[i].lerp(pts[i + 1], 0.25))
			sm.append(pts[i].lerp(pts[i + 1], 0.75))
		sm.append(pts[pts.size() - 1])
		pts = sm
	for _k in EASE_PASSES:
		var next := pts.duplicate()
		for i in range(1, pts.size() - 1):
			var q := (pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25
			if not _blocked(q, GRID_MARGIN):
				next[i] = q
		pts = next
	var ph := Vector2(r.randf() * TAU, r.randf() * TAU)
	var along := 0.0
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	var out := pts.duplicate()
	var half := Vector2(_w * 0.5 - SWAY_IN, 0.0)
	for i in range(1, pts.size() - 1):
		along += pts[i].distance_to(pts[i - 1])
		var side := (pts[i + 1] - pts[i - 1]).normalized().orthogonal()
		var spare := maxf(room_at(pts[i]) - GRID_MARGIN, 0.0) * 0.5
		var ends := minf(smoothstep(0.0, SWAY_EASE, along), smoothstep(0.0, SWAY_EASE, total - along))
		var by := minf(SWAY, spare) * ends \
			* (0.65 * sin(along * TAU / SWAY_WAVES.x + ph.x) + 0.35 * sin(along * TAU / SWAY_WAVES.y + ph.y))
		var q := pts[i] + side * by
		q.x = clampf(q.x, -half.x, half.x)
		q.y = clampf(q.y, _far + SWAY_IN, _near)
		if not _blocked(q, GRID_MARGIN):
			out[i] = q
	return out


## [param rad] along [param flat] (each point [param lens] m along it) as the room lets a root be: nowhere thicker than the
## room round it less [constant SKIN_GAP], never thicker again past a narrow place, and thinning toward one over a length
## ([constant THIN_RATE]) rather than at once.
func _fitted(flat: PackedVector2Array, rad: PackedFloat32Array, lens: PackedFloat32Array) -> PackedFloat32Array:
	var out := rad.duplicate()
	for i in flat.size():
		out[i] = clampf(room_at(flat[i]) - SKIN_GAP, TIP, out[i])
		if i > 0:
			out[i] = minf(out[i], out[i - 1])
	for i in range(flat.size() - 2, -1, -1):
		out[i] = minf(out[i], out[i + 1] + THIN_RATE * (lens[i + 1] - lens[i]))
	return out


## A root's way over the desk's near edge and down its front, on from [param last] ([param r1] thick there): `{points, radii}`
## - round the edge, then hanging a way down ([constant HANG]) clear of the front, swaying a little, thinning to its tip.
func _hang(r: RandomNumberGenerator, last: Vector3, r1: float) -> Dictionary:
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	var out_by := r1 * 0.85 + 0.006
	var over := 6
	var down := r.randf_range(HANG.x, HANG.y)
	var steps := ceili(down / 0.02)
	var sway := r.randf_range(-1.0, 1.0)
	var ph := r.randf() * TAU
	var total := float(over + steps)
	for i in range(1, over + 1):
		var a := PI * 0.5 * float(i) / float(over)
		pts.append(Vector3(last.x, _y + cos(a) * out_by, _near + sin(a) * out_by))
		rad.append(lerpf(r1, TIP, pow(float(i) / total, 1.3)))
	for i in range(1, steps + 1):
		var u := float(i) / float(steps)
		var thick := lerpf(r1, TIP, pow(float(over + i) / total, 1.3))
		pts.append(Vector3(last.x + sway * 0.05 * u + sin(u * 5.0 + ph) * 0.012 * u, _y - down * u,
			_near + thick * 0.85 + 0.006))
		rad.append(thick)
	return {"points": pts, "radii": rad}


## Where a root can come onto the desk: points along its far edge, and down its ends, with nothing standing there and nothing it
## must not go through ([member _clear]: the printer's paper falling past the end, its heap) where it comes down to it.
func _gaps() -> Array:
	var out: Array = []
	var x := -_w * 0.5 + 0.06
	while x < _w * 0.5 - 0.06:
		var p := Vector2(x, _far + 0.015)
		if not _blocked(p, GRID_MARGIN) and not _blocked(p + Vector2(0, 0.06), GRID_MARGIN) \
			and not _drops_through(p + Vector2(0, -0.08)):
			out.append(p)
			x += 0.16
		x += 0.02
	for side: Variant in [-1.0, 1.0]:
		var z := _far + 0.1
		while z < 0.1:
			var p := Vector2(side * (_w * 0.5 - 0.015), z)
			if not _blocked(p, GRID_MARGIN) and not _drops_through(p + Vector2(side * 0.08, 0)):
				out.append(p)
				z += 0.2
			z += 0.03
	return out


## Whether a root coming down at [param p] (x, z) would come down through what it must not go through ([member _clear]), as thick
## as a root on the desk at its thickest, and far enough round for its drop's wander.
func _drops_through(p: Vector2) -> bool:
	for b: Variant in _clear:
		var box: AABB = b
		if Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(DESK_THICK.y * 1.8 + CLEAR_GAP + 0.06).has_point(p):
			return true
	return false


func _blocked(p: Vector2, margin: float) -> bool:
	for f: Variant in _feet:
		if (f as Rect2).grow(margin).has_point(p):
			return true
	return false


## The roots' mesh: a tube along each path, its radius as the path says; UV.x is how far along its root (0-1; a tendril's from
## its `grow_from`, so it grows only after the root it leaves has grown there), UV2 meters
## along and round it, CUSTOM0 the point of its line it is drawn in onto past the growth.
func _mesh(paths: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for pa: Dictionary in paths:
		var pts: PackedVector3Array = pa["points"]
		var rad: PackedFloat32Array = pa["radii"]
		var n := pts.size()
		if n < 2:
			continue
		# smoothed once, so the walk's steps are curves (a path kept as drawn already is: [method _drawn_clear])
		var sm := PackedVector3Array()
		for i in n:
			var a := pts[maxi(i - 1, 0)]
			var b := pts[i]
			var c := pts[mini(i + 1, n - 1)]
			sm.append(b if i == 0 or i == n - 1 or pa.get("drawn", false) else (a + b * 2.0 + c) * 0.25)
		var lens := PackedFloat32Array([0.0])
		for i in range(1, n):
			lens.append(lens[i - 1] + sm[i].distance_to(sm[i - 1]))
		# How far along it has grown is measured from where it begins to grow (a root on the desk: its edge)
		var g0 := lens[clampi(int(pa.get("grow_at", 0)), 0, n - 1)]
		var total := maxf(lens[n - 1] - g0, 1e-4)
		var gf := float(pa.get("grow_from", 0.0))
		var sides := SIDES if rad[0] > 0.03 else 6
		var up := Vector3.RIGHT
		var rings: Array = []
		for i in n:
			var t := (sm[mini(i + 1, n - 1)] - sm[maxi(i - 1, 0)]).normalized()
			if absf(t.dot(up)) > 0.9:
				up = Vector3.FORWARD if absf(t.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
			var bx := t.cross(up).normalized()
			var by := bx.cross(t).normalized()
			up = by
			var ring: Array = []
			for k in sides + 1:
				var a := TAU * float(k) / float(sides)
				var dd := bx * cos(a) + by * sin(a)
				# the last of a ring is its first again: the same lump, or the tube opens along that seam
				var lump := 1.0 + 0.12 * sin(lens[i] * 23.0 + float(k % sides) * 1.7) * sin(lens[i] * 7.0)
				ring.append([sm[i] + dd * rad[i] * lump, dd, float(k) / float(sides)])
			rings.append(ring)
		for i in n - 1:
			for k in sides:
				var q: Array = [[i, k], [i + 1, k + 1], [i + 1, k], [i, k], [i, k + 1], [i + 1, k + 1]]
				for qq: Variant in q:
					var ii := int(qq[0])
					var e: Array = rings[ii][int(qq[1])]
					st.set_normal(e[1])
					st.set_uv(Vector2(lerpf(gf, 1.0, maxf(lens[ii] - g0, 0.0) / total), float(e[2])))
					st.set_uv2(Vector2(lens[ii], float(e[2]) * TAU * rad[ii]))
					var c: Vector3 = sm[ii]
					st.set_custom(0, Color(c.x, c.y, c.z, 0.0))
					st.add_vertex(e[0])
	st.generate_tangents()
	return st.commit()

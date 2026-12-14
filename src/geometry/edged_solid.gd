extends RefCounted
class_name EdgedSolid

## EdgedSolid - a solid drawn by its edges alone, with light at its middle that branches out and strains inside it.
##
## Nothing of it is filled: its edges glow, brighter where a branch comes near. The branches leave the middle, wave, grow and
## fade, more of them as the music rises, and a pulse of a few waves drives edges, branches and core as one. Above a floor of
## energy the branches pull the middle off its anchor the way most of them point, and a spring brings it home. It turns slowly
## by itself, faster when roused.
##
## What one is like is a row of data/bodies/ whose `form` is `solid` ([constant SCHEMA]), handed to it with a seed: every range
## in the row is drawn once for each solid, in the order of the members here, so one seed is one solid. Its points are given about
## its middle with y down, so the one it leads with is at the least y.
##
## It is projected with a weak perspective of its own and its height drawn at [constant SQUASH], about the place it is handed.
##
## Test: tests/geometry/edged_solid_unit.gd.

const _V := {"type": "value", "required": true}
const _N := {"type": "number", "required": true}
const _COUNT := {"type": "vec2", "required": true, "blurb": "The fewest and the most."}
const _PAIRS := {"type": "list", "required": true, "of": {"type": "vec2"}}
const _TWO := {"type": "vec2", "required": true, "blurb": "A strong edge's, a faint edge's."}

## A row of data/bodies/ whose `form` is `solid`, beside what every body says. Lengths are shares of its size.
const SCHEMA := {"fields": {
	"points": {"type": "list", "required": true, "of": {"type": "vec3"},
		"blurb": "Its corners about its middle: right, down, toward the viewer."},
	"strong": _PAIRS,
	"faint": _PAIRS,
	"strays": {"type": "value", "required": true, "blurb": "How far each one's hue is from the hue it is given, in turns."},
	"spin": {"type": "record", "required": true, "blurb": "How fast it turns about each axis (radians a second): `least` of that at rest, and `roused` more at full energy.",
		"fields": {"x": _V, "y": _V, "z": _V, "least": _N, "roused": _N}},
	"edges": {"type": "record", "required": true, "blurb": "How bright an edge is at `rest`, more by the `breath` of the pulse, and more again where a branch's end is as `near` as that (`lit`); `rich`, its saturation, and `glow`, the light round it.",
		"fields": {"rest": _N, "breath": _N, "near": _N, "lit": _N, "rich": _TWO, "glow": _TWO}},
	"branches": {"type": "record", "required": true, "blurb": "The branches: how far they `reach`, how many at rest (`fewest`) and how many `more` at full energy; the share aimed at a corner (`to_points`, off it by up to `about`); the `shortest`, a share of the reach; each one's `life` in seconds, `wave` and `width`; its opacity (`shows`), and how fast it `grows`, `comes` and `goes`.",
		"fields": {"reach": _V, "fewest": _COUNT, "more": _COUNT, "to_points": _N, "about": _N, "shortest": _N, "life": _V,
			"wave": _V, "width": _V, "shows": _N, "grows": _N, "comes": _N, "goes": _N}},
	"pulse": {"type": "list", "required": true,
		"blurb": "The waves its light breathes by, each its `rate`, its `phase` and its `share`.",
		"of": {"type": "record", "fields": {"rate": _N, "phase": _N, "share": _N}}},
	"roused": {"type": "record", "required": true,
		"blurb": "How strong the pulse is at `rest`, and how much `more` at full energy.",
		"fields": {"rest": _N, "more": _N}},
	"core": {"type": "record", "required": true,
		"blurb": "The light at its middle: its `size`, how much that `sways`, and how much the `breath` of the pulse adds.",
		"fields": {"size": _N, "sways": _N, "breath": _N}},
	"pull": {"type": "record", "required": true, "blurb": "The branches' pull on the middle: above the energy `from`, growing by its `power` up to `push`, held by `drag`, brought `home`, never further than `most`.",
		"fields": {"from": _N, "power": _N, "push": _N, "drag": _N, "home": _N, "most": _N}},
}}

## How much of its height is drawn.
const SQUASH := 0.8


## One branch: the way it goes, its length, how long it lives, and where it is in that.
class Branch extends RefCounted:
	var way := Vector3.UP
	var length := 0.0
	var life := 1.0
	var wave := 0.0
	var phase := 0.0
	var width := 1.0
	var age := 0.0
	var shows := 0.0
	var growing := true
	var grown := 0.0

	func copy() -> Branch:
		var b := Branch.new()
		b.way = way
		b.length = length
		b.life = life
		b.wave = wave
		b.phase = phase
		b.width = width
		b.age = age
		b.shows = shows
		b.growing = growing
		b.grown = grown
		return b


var row := {}                     # the row it was made from, read-only
var points := PackedVector3Array()
## Added to whatever hue it is drawn in, in turns. It stays with it where it is handed from one stage to the next.
var hue_shift := 0.0
var rot := Vector3.ZERO           # its turn, as Euler angles
var spin := Vector3.ZERO          # ...and how fast it turns, at full rate

var _rng := RandomNumberGenerator.new()
var _ends := PackedInt32Array()   # each edge's two corners, the strong ones first
var _strong := 0                  # how many edges are strong
var _reach := 0.0
var _fewest := 0
var _most := 0
var _branches: Array[Branch] = []
var _energy := 0.0
var _breath := 0.0                # the pulse, with the energy in it
var _t := 0.0
var _off := Vector2.ZERO          # the middle off its anchor, in its size
var _off_vel := Vector2.ZERO

# The row's numbers, as they are read every frame.
var _spin_least := 0.0
var _spin_roused := 0.0
var _edge_rest := 0.0
var _edge_breath := 0.0
var _edge_near := 1.0
var _edge_lit := 0.0
var _rich_strong := 0.0
var _rich_faint := 0.0
var _glow_strong := 0.0
var _glow_faint := 0.0
var _shows := 0.0
var _grows := 0.0
var _comes := 0.0
var _goes := 0.0
var _rates := PackedFloat64Array()
var _phases := PackedFloat64Array()
var _shares := PackedFloat64Array()
var _pulse_rest := 0.0
var _pulse_more := 0.0
var _core_size := 0.0
var _core_sways := 0.0
var _core_breath := 0.0
var _pull_from := 0.0
var _pull_power := 1.0
var _pull_push := 0.0
var _pull_drag := 0.0
var _pull_home := 0.0
var _pull_most := 0.0


## A solid as [param said] describes one ([constant SCHEMA]), drawn from [param seed_value].
func _init(said: Dictionary, seed_value := 0) -> void:
	_rng.seed = seed_value
	_read(said)
	spin = _drawn_spin(_rng)
	rot = Vector3(_rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU)
	var of: Dictionary = said["branches"]
	_reach = float(Draws.drawn(of["reach"], _rng))
	_fewest = _rng.randi_range(int(of["fewest"][0]), int(of["fewest"][1]))
	_most = _fewest + _rng.randi_range(int(of["more"][0]), int(of["more"][1]))
	hue_shift = float(Draws.drawn(said["strays"], _rng))
	for i in _fewest:
		_branches.append(_new_branch())


func _drawn_spin(rng: RandomNumberGenerator) -> Vector3:
	var of: Dictionary = row["spin"]
	return Vector3(float(Draws.drawn(of["x"], rng)), float(Draws.drawn(of["y"], rng)), float(Draws.drawn(of["z"], rng)))


# The row's plain numbers into their members.
func _read(said: Dictionary) -> void:
	row = said
	points.clear()
	for p: Array in said["points"]:
		points.append(Vector3(p[0], p[1], p[2]))
	_ends.clear()
	for e: Array in (said["strong"] as Array) + (said["faint"] as Array):
		_ends.append(int(e[0]))
		_ends.append(int(e[1]))
	_strong = (said["strong"] as Array).size()
	var d: Dictionary = said["spin"]
	_spin_least = d["least"]
	_spin_roused = d["roused"]
	d = said["edges"]
	_edge_rest = d["rest"]
	_edge_breath = d["breath"]
	_edge_near = d["near"]
	_edge_lit = d["lit"]
	_rich_strong = d["rich"][0]
	_rich_faint = d["rich"][1]
	_glow_strong = d["glow"][0]
	_glow_faint = d["glow"][1]
	d = said["branches"]
	_shows = d["shows"]
	_grows = d["grows"]
	_comes = d["comes"]
	_goes = d["goes"]
	_rates.clear()
	_phases.clear()
	_shares.clear()
	for w: Dictionary in said["pulse"]:
		_rates.append(w["rate"])
		_phases.append(w["phase"])
		_shares.append(w["share"])
	_pulse_rest = said["roused"]["rest"]
	_pulse_more = said["roused"]["more"]
	d = said["core"]
	_core_size = d["size"]
	_core_sways = d["sways"]
	_core_breath = d["breath"]
	d = said["pull"]
	_pull_from = d["from"]
	_pull_power = d["power"]
	_pull_push = d["push"]
	_pull_drag = d["drag"]
	_pull_home = d["home"]
	_pull_most = d["most"]


func _new_branch() -> Branch:
	var of: Dictionary = row["branches"]
	var b := Branch.new()
	var way: Vector3
	if _rng.randf() < float(of["to_points"]):
		var about := float(of["about"])
		way = (points[_rng.randi() % points.size()]
			+ Vector3(_rng.randf_range(-about, about), _rng.randf_range(-about, about), _rng.randf_range(-about, about)))
	else:
		var phi := _rng.randf() * TAU
		var theta := (_rng.randf() - 0.5) * PI
		way = Vector3(cos(theta) * cos(phi), sin(theta), cos(theta) * sin(phi))
	b.way = way.normalized() if way.length() >= 1e-4 else Vector3.UP
	b.length = _rng.randf_range(_reach * float(of["shortest"]), _reach)
	b.life = float(Draws.drawn(of["life"], _rng))
	b.wave = float(Draws.drawn(of["wave"], _rng))
	b.phase = _rng.randf() * TAU
	b.width = float(Draws.drawn(of["width"], _rng))
	return b


## Advance it by [param dt] seconds; [param drive] (0..1) is the energy it is roused by.
func update(dt: float, drive: float) -> void:
	_t += dt
	_energy = lerpf(_energy, clampf(drive, 0.0, 1.0), 1.0 - exp(-5.0 * dt))
	var bw := 0.0
	for i in _rates.size():
		bw += (0.5 + 0.5 * sin(_t * _rates[i] + _phases[i])) * _shares[i]
	_breath = clampf(bw * (_pulse_rest + _pulse_more * _energy), 0.0, 1.3)
	rot += turning(dt)
	var want := int(lerpf(float(_fewest), float(_most), _energy))
	while _branches.size() < want:
		_branches.append(_new_branch())
	for b in _branches:
		b.age += dt
		b.grown = minf(1.0, b.grown + dt * _grows)
		if b.growing:
			b.shows = minf(_shows, b.shows + dt * _comes)
			if b.age > b.life * 0.6:
				b.growing = false
		else:
			b.shows = maxf(0.0, b.shows - dt * _goes)
	for i in range(_branches.size() - 1, -1, -1):
		if _branches[i].shows <= 0.0 and not _branches[i].growing:
			if _branches.size() > want:
				_branches.remove_at(i)
			else:
				_branches[i] = _new_branch()
	_pull(dt)


## How far it turns by itself in [param dt] seconds, as it is roused now.
func turning(dt: float) -> Vector3:
	return spin * dt * (_spin_least + _spin_roused * _energy)


# The branches pull the middle the way most of them point; a spring brings it home.
func _pull(dt: float) -> void:
	var thrust := Vector2.ZERO
	for b in _branches:
		thrust += Vector2(b.way.x, b.way.y * SQUASH) * b.shows
	if thrust.length() > 1e-4:
		thrust = thrust.normalized()
	var over := clampf((_energy - _pull_from) / (1.0 - _pull_from), 0.0, 1.0)
	_off_vel += thrust * (pow(over, _pull_power) * _pull_push) * dt
	_off_vel *= exp(-_pull_drag * dt)
	_off += _off_vel * dt
	_off -= _off * (1.0 - exp(-_pull_home * dt))
	if _off.length() > _pull_most:
		_off = _off.normalized() * _pull_most
		_off_vel *= 0.5


## Turned and strained as [param src] is: two held as one.
func lock_pose_to(src: EdgedSolid) -> void:
	rot = src.rot
	_off = src._off
	_off_vel = src._off_vel


## Made the same as [param src], its branches, pose and clock with it, so the two move as one until something parts them.
func become(src: EdgedSolid) -> void:
	_read(src.row)
	lock_pose_to(src)
	spin = src.spin
	_reach = src._reach
	_fewest = src._fewest
	_most = src._most
	hue_shift = src.hue_shift
	_energy = src._energy
	_breath = src._breath
	_t = src._t
	_branches.clear()
	for b in src._branches:
		_branches.append(b.copy())
	_rng.seed = src._rng.seed
	_rng.state = src._rng.state


## A life of its own again after [method become]: a new spin, either way, and new branches, from [param rng].
func part(rng: RandomNumberGenerator) -> void:
	spin = _drawn_spin(rng) * (-1.0 if rng.randf() < 0.5 else 1.0)
	_rng.seed = rng.randi()


# A corner on the screen: a weak perspective, the height squashed.
func _project(p: Vector3, center: Vector2, scale: float) -> Vector2:
	return center + flat(p) * scale


## Where the turned point [param p] of one is drawn from its middle, in its size.
static func flat(p: Vector3) -> Vector2:
	var persp := 2.0 / (2.0 - p.z * 0.3)
	return Vector2(p.x * persp, p.y * persp * SQUASH)


## Draw it on [param ci] about [param center], [param scale] pixels large, in the hue [param hue].
func draw(ci: CanvasItem, center: Vector2, scale: float, hue: float, fade := 1.0) -> void:
	hue = fposmod(hue + hue_shift, 1.0)
	var basis := Basis.from_euler(rot)
	var c := center + _off * scale
	var tips := PackedVector3Array()
	for b in _branches:
		tips.append(basis * (b.way * (b.length * b.grown)))

	for e in _ends.size() / 2:
		var strong := e < _strong
		var a: Vector3 = basis * points[_ends[e * 2]]
		var b: Vector3 = basis * points[_ends[e * 2 + 1]]
		var lit := 0.0
		for j in tips.size():
			var d := _off_edge(tips[j], a, b)
			if d < _edge_near:
				lit += (1.0 - d / _edge_near) * _branches[j].shows * _edge_lit
		lit = clampf(_edge_rest + _edge_breath * clampf(_breath, 0.0, 1.0) + lit, 0.0, 1.0)
		var col := Color.from_hsv(hue, _rich_strong if strong else _rich_faint, 1.0, lit * fade)
		_glow_line(ci, _project(a, c, scale), _project(b, c, scale), col, (1.0 + lit * 2.0),
			(_glow_strong if strong else _glow_faint) * fade)

	# A branch: white where it leaves the middle, through the hue, brighter again at its end.
	var body := Color.from_hsv(hue, 0.55, 1.0)
	var glow := 0.5 + 0.55 * clampf(_breath, 0.0, 1.0)
	for b in _branches:
		if b.shows <= 0.01:
			continue
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var segs := 9
		var op := b.shows * fade * glow
		for i in segs + 1:
			var t := float(i) / float(segs)
			var w := sin(_t * 4.0 + t * 5.0 + b.phase) * b.wave * (1.0 - t * 0.4)
			var local := b.way * (t * b.length * b.grown) + Vector3(w, w * 0.6, w * 0.3)
			pts.append(_project(basis * local, c, scale))
			var col: Color
			if t < 0.3:
				col = Color(1, 1, 1).lerp(body, t / 0.3)
			elif t > 0.82:
				col = body.lerp(Color(1, 1, 1), (t - 0.82) / 0.18 * 0.7)
			else:
				col = body
			cols.append(Color(col.r, col.g, col.b, clampf(op * (1.0 - 0.3 * t), 0.0, 1.0)))
		ci.draw_polyline_colors(pts, cols, b.width, true)
		if b.grown > 0.85:
			ci.draw_circle(pts[pts.size() - 1], b.width * 0.9, Color(1, 1, 1, clampf(op * 0.6, 0.0, 1.0)))

	# The light at its middle: white inside, the hue, a faint rim, breathing with the pulse.
	var breath := clampf(_breath, 0.0, 1.2)
	var cr := scale * (_core_size + _core_sways * sin(_t * 2.0) + _core_breath * breath)
	var cg := (0.4 + 0.6 * clampf(breath, 0.0, 1.0)) * fade
	var rings := 7
	for k in rings:
		var fr := 1.0 - float(k) / float(rings - 1)       # 1 the rim .. 0 the center
		ci.draw_circle(c, cr * (0.1 + 1.5 * fr),
			Color.from_hsv(hue, lerpf(0.0, 0.6, fr), 1.0, clampf(cg * (1.0 - 0.92 * fr), 0.0, 1.0)))


# A line and the light round it: drawn wide and faint, then thin and bright.
func _glow_line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, width: float, glow: float) -> void:
	ci.draw_line(a, b, Color(col.r, col.g, col.b, col.a * 0.25 * glow), width * 3.0, true)
	ci.draw_line(a, b, col, width, true)


# How far the point p is from the line a to b.
func _off_edge(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 1e-9:
		return p.distance_to(a)
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / len2, 0.0, 1.0))

extends RefCounted
class_name DiscBall

## DiscBall - a lit ball with a patterned disc on its front, which turns to face a point in space.
##
## The ball is real 3D, drawn through a [Lens3D] ([Mesh3D], smooth-shaded). The disc is placed by the way the ball faces, so it
## foreshortens as the ball turns, and drawn in 2D: rings of color from its rim in, strands across them, pits, a ridge, and a
## hole at its middle that opens as the light on it falls. Veins run out over the ball; a glint and a glaze sit on the lit side;
## two shutters close over the whole.
##
## It turns on a spring inside a cone, so a turn carries past and settles, some more loosely than others. [method look_at_point]
## aims it from where it stands, so two that share a point converge on a near one. Left [member autonomous], it picks a way to
## face by itself, most often near the front, and rests there a while.
##
## What one is like is a row of data/bodies/ whose `form` is `ball` ([constant SCHEMA]), handed to it with a seed: every range in
## the row is drawn once for each ball, in the order the row's parts are named here, so one seed is one ball. A part whose count
## or opacity is 0 is not there.
##
## Test: tests/geometry/disc_ball_unit.gd.

const _V := {"type": "value", "required": true}
const _N := {"type": "number", "required": true}
const _C := {"type": "color", "required": true}
const _COUNT := {"type": "vec2", "required": true, "blurb": "The fewest and the most."}
const _ENDS := {"type": "vec2", "required": true}

## A row of data/bodies/ whose `form` is `ball`, beside what every body says. Lengths on the disc are shares of its radius.
const SCHEMA := {"fields": {
	"ball": {"type": "record", "required": true, "blurb": "The ball's own color and shine.",
		"fields": {"hue": _N, "sat": _N, "gloss": _N, "rough": _N}},
	"turn": {"type": "record", "required": true, "blurb": "How it turns: no further than `across` and `up` (radians), no faster than `fastest` (radians a second), at the spring's `pace`, its damping `tight` most times and now and then as `loose`; left to itself it faces the front `home` of the time, else a way up to `reach` off it, and `rests` there (seconds; `first`, its first rest).",
		"fields": {"across": _N, "up": _N, "fastest": _N, "pace": _N, "tight": _N, "loose": _N, "home": _N, "reach": _N,
			"first": _V, "rests": _V}},
	"light": {"type": "record", "required": true, "blurb": "The light on it, 0 to 1: about `mid`, swaying by `sways` at `rate`, up with the music by `hears`, never under `least`, followed at `pace`.",
		"fields": {"mid": _N, "sways": _N, "rate": _N, "hears": _N, "least": _N, "pace": _N}},
	"disc": {"type": "record", "required": true, "blurb": "The disc: its `size` and how far forward it sits (`at`), shares of the ball's radius; `rings` of color from the rim in to `inner`, each end's `bright` and share of `sat` (`rich`), the hue `shift`ing inward; `rim`, the dark round it.",
		"fields": {"size": _N, "at": _N, "sat": _V, "rings": {"type": "count", "required": true}, "inner": _N, "bright": _ENDS,
			"rich": _ENDS, "shift": _N, "rim": _C}},
	"strands": {"type": "record", "required": true, "blurb": "Lines from near its middle (`from`) out (`to`), evenly round but for what each `strays`, each `shade` lighter or darker than `bright`, bowed by `bends`.",
		"fields": {"count": _COUNT, "strays": _V, "from": _V, "to": _V, "shade": _V, "bends": _V, "width": _V, "bright": _N}},
	"pits": {"type": "record", "required": true, "blurb": "Small dark spots `at` that far out, each as opaque as `dark`.",
		"fields": {"count": _COUNT, "at": _V, "size": _V, "dark": _V, "color": _C}},
	"ridge": {"type": "record", "required": true, "blurb": "One bright ring `at` that far out; `shows`, its opacity.",
		"fields": {"at": _N, "bright": _N, "rich": _N, "shows": _N}},
	"veins": {"type": "record", "required": true, "blurb": "Faint lines over the ball, `from` outside the disc.",
		"fields": {"count": _COUNT, "from": _N, "length": _V, "bends": _V, "color": _C, "shows": _N}},
	"hole": {"type": "record", "required": true, "blurb": "The hole at its middle, as a share of the disc: how open it is facing a `near` point and a `far` one, how much wider in the dark (`dim`), between `least` and `most`, at `pace`; drawn no smaller or larger than `drawn`.",
		"fields": {"near": _N, "far": _N, "dim": _N, "least": _N, "most": _N, "pace": _N, "drawn": _ENDS, "color": _C}},
	"shutters": {"type": "record", "required": true, "blurb": "What closes over it: in `secs` seconds down and up again, shut from the share `closing` to the share `shut`; `upper` and `lower`, how much of the ball each covers (0 for none).",
		"fields": {"secs": _N, "closing": _N, "shut": _N, "upper": _N, "lower": _N, "color": _C, "edge": _C}},
	"glint": {"type": "record", "required": true, "blurb": "The light's reflection: its `size` by the disc's, and how `bright` it is and how it `swells`, each at rest and how much more in full light.",
		"fields": {"size": _N, "bright": _ENDS, "swells": _ENDS}},
	"tie": {"type": "record", "required": true,
		"blurb": "The colors of what joins it to another as one divides into two, and of what is left when that tears.",
		"fields": {"sheet": _C, "core": _C, "wet": _C, "vein": _C, "strand": _C, "stub": _C, "shine": _C, "rest": _C}},
}}

## The near and far distances its hole opens between.
const NEAR := 1.2
const DEPTH := 18.0


## One line across the disc.
class Strand extends RefCounted:
	var angle := 0.0
	var from := 0.0
	var to := 0.0
	var shade := 0.0
	var bend := 0.0
	var width := 1.0


## One spot on the disc.
class Pit extends RefCounted:
	var angle := 0.0
	var at := 0.0
	var size := 0.0
	var dark := 0.0


## One line over the ball.
class Vein extends RefCounted:
	var angle := 0.0
	var length := 0.0
	var bend := 0.0


var row := {}                  # the row it was made from, read-only
var aim := Vector2.ZERO        # yaw (x), pitch (y), radians: the way it faces
var aim_vel := Vector2.ZERO    # ...and how fast that turns
var target := Vector2.ZERO     # where it is turning to (set from outside where it is not autonomous)
var autonomous := true         # true: picks its own way to face; false: the owner aims it
var hue := 0.55                # the disc's hue (a ball grown out of another may copy it)
var focus_dist := 6.0          # how far off what it faces is
var shut := 0.0                # the shutters: 0 open .. 1 closed
var open_bias := 0.0           # added to how open the hole is
var disc_fade := 1.0           # 0 a blank ball, its glint alone .. 1 the whole disc
var droop := 0.0               # pitch of the whole ball past its turn's limits (radians, positive down)

var _zeta := 0.85              # this turn's damping
var _last_target := Vector2.ZERO
var _shut_t := -1.0            # the clock of a closing under way (under 0: none)
var _shut_dur := 0.32
var _sat := 0.65
var _rest := 0.0
var _open := 0.35
var _t := 0.0
var _light := 0.6
var _rng := RandomNumberGenerator.new()
var _mesh: Mesh3D
var _strands: Array[Strand] = []
var _pits: Array[Pit] = []
var _veins: Array[Vein] = []

# The row's numbers, as they are read every frame.
var _ball_hue := 0.0
var _ball_sat := 0.0
var _gloss := 0.0
var _rough := 0.0
var _cone := Vector2.ZERO
var _fastest := 0.0
var _pace := 0.0
var _tight := 0.0
var _loose := 0.0
var _light_mid := 0.0
var _light_sways := 0.0
var _light_rate := 0.0
var _light_hears := 0.0
var _light_least := 0.0
var _light_pace := 0.0
var _disc_size := 0.0
var _disc_at := 0.0
var _rings := 0
var _inner := 0.0
var _bright_rim := 0.0
var _bright_in := 0.0
var _rich_rim := 0.0
var _rich_in := 0.0
var _shift := 0.0
var _rim := Color.BLACK
var _strand_bright := 0.0
var _pit_color := Color.BLACK
var _ridge_at := 0.0
var _ridge_bright := 0.0
var _ridge_rich := 0.0
var _ridge_shows := 0.0
var _vein_from := 0.0
var _vein_color := Color.BLACK
var _hole_near := 0.0
var _hole_far := 0.0
var _hole_dim := 0.0
var _hole_least := 0.0
var _hole_most := 0.0
var _hole_pace := 0.0
var _drawn_least := 0.0
var _drawn_most := 0.0
var _hole_color := Color.BLACK
var _closing := 0.0
var _closed := 0.0
var _upper := 0.0
var _lower := 0.0
var _shutter_color := Color.BLACK
var _shutter_edge := Color.BLACK
var _glint_size := 0.0
var _glint_bright := 0.0
var _glint_brighter := 0.0
var _glint_swell := 0.0
var _glint_swells := 0.0


## A ball as [param said] describes one ([constant SCHEMA]), drawn from [param seed_value]; [param hue_given] its disc's hue,
## below 0 the row's own.
func _init(said: Dictionary, seed_value := 0, hue_given := -1.0) -> void:
	row = said
	_rng.seed = seed_value
	_read()
	hue = hue_given if hue_given >= 0.0 else float(Draws.drawn(said["hue"], _rng))
	_sat = float(Draws.drawn(said["disc"]["sat"], _rng))
	_rest = float(Draws.drawn(said["turn"]["first"], _rng))
	_mesh = Mesh3D.icosphere(3)            # finer: a rounder silhouette, smooth-shaded
	_mesh.compute_normals()
	var of: Dictionary = said["strands"]
	var n := _count(of["count"])
	for i in n:
		var s := Strand.new()
		s.angle = TAU * float(i) / float(n) + float(Draws.drawn(of["strays"], _rng))
		s.from = float(Draws.drawn(of["from"], _rng))
		s.to = float(Draws.drawn(of["to"], _rng))
		s.shade = float(Draws.drawn(of["shade"], _rng))
		s.bend = float(Draws.drawn(of["bends"], _rng))
		s.width = float(Draws.drawn(of["width"], _rng))
		_strands.append(s)
	of = said["pits"]
	for i in _count(of["count"]):
		var p := Pit.new()
		p.angle = _rng.randf() * TAU
		p.at = float(Draws.drawn(of["at"], _rng))
		p.size = float(Draws.drawn(of["size"], _rng))
		p.dark = float(Draws.drawn(of["dark"], _rng))
		_pits.append(p)
	of = said["veins"]
	for i in _count(of["count"]):
		var v := Vein.new()
		v.angle = _rng.randf() * TAU
		v.length = float(Draws.drawn(of["length"], _rng))
		v.bend = float(Draws.drawn(of["bends"], _rng))
		_veins.append(v)


func _count(ends: Array) -> int:
	return _rng.randi_range(int(ends[0]), int(ends[1]))


# The row's plain numbers into their members.
func _read() -> void:
	var d: Dictionary = row["ball"]
	_ball_hue = d["hue"]
	_ball_sat = d["sat"]
	_gloss = d["gloss"]
	_rough = d["rough"]
	d = row["turn"]
	_cone = Vector2(d["across"], d["up"])
	_fastest = d["fastest"]
	_pace = d["pace"]
	_tight = d["tight"]
	_loose = d["loose"]
	d = row["light"]
	_light_mid = d["mid"]
	_light_sways = d["sways"]
	_light_rate = d["rate"]
	_light_hears = d["hears"]
	_light_least = d["least"]
	_light_pace = d["pace"]
	d = row["disc"]
	_disc_size = d["size"]
	_disc_at = d["at"]
	_rings = int(d["rings"])
	_inner = d["inner"]
	_bright_rim = d["bright"][0]
	_bright_in = d["bright"][1]
	_rich_rim = d["rich"][0]
	_rich_in = d["rich"][1]
	_shift = d["shift"]
	_rim = Color(String(d["rim"]))
	_strand_bright = row["strands"]["bright"]
	_pit_color = Color(String(row["pits"]["color"]))
	d = row["ridge"]
	_ridge_at = d["at"]
	_ridge_bright = d["bright"]
	_ridge_rich = d["rich"]
	_ridge_shows = d["shows"]
	d = row["veins"]
	_vein_from = d["from"]
	_vein_color = Color(Color(String(d["color"])), float(d["shows"]))
	d = row["hole"]
	_hole_near = d["near"]
	_hole_far = d["far"]
	_hole_dim = d["dim"]
	_hole_least = d["least"]
	_hole_most = d["most"]
	_hole_pace = d["pace"]
	_drawn_least = d["drawn"][0]
	_drawn_most = d["drawn"][1]
	_hole_color = Color(String(d["color"]))
	d = row["shutters"]
	_shut_dur = d["secs"]
	_closing = d["closing"]
	_closed = d["shut"]
	_upper = d["upper"]
	_lower = d["lower"]
	_shutter_color = Color(String(d["color"]))
	_shutter_edge = Color(String(d["edge"]))
	d = row["glint"]
	_glint_size = d["size"]
	_glint_bright = d["bright"][0]
	_glint_brighter = d["bright"][1]
	_glint_swell = d["swells"][0]
	_glint_swells = d["swells"][1]


## Aim it from [param from], where it stands, at the point [param focus]. Two that share one converge; how far off it is opens
## or closes the hole.
func look_at_point(from: Vector3, focus: Vector3) -> void:
	var d := focus - from
	var dist := d.length()
	if dist < 1e-4:
		return
	focus_dist = dist
	d /= dist
	target = Vector2(atan2(d.x, d.z), -asin(clampf(d.y, -1.0, 1.0)))


func update(dt: float, energy: float) -> void:
	# The light drifts, nudged by the music; the glint swells with it and the hole closes against it.
	_t += dt
	var light_t := clampf(_light_mid + _light_sways * sin(_t * _light_rate) + _light_hears * (energy - 0.35), _light_least, 1.0)
	_light = lerpf(_light, light_t, 1.0 - exp(-_light_pace * dt))
	var far := clampf((focus_dist - NEAR) / DEPTH, 0.0, 1.0)
	var open_t := clampf(lerpf(_hole_near, _hole_far, far) + _hole_dim * (1.0 - _light) + open_bias, _hole_least, _hole_most)
	_open = lerpf(_open, open_t, 1.0 - exp(-_hole_pace * dt))
	if _shut_t >= 0.0:
		_shut_t += dt
		var ph := _shut_t / _shut_dur
		if ph >= 1.0:
			shut = 0.0
			_shut_t = -1.0
		elif ph < _closing:
			shut = smoothstep(0.0, 1.0, ph / _closing)
		elif ph < _closed:
			shut = 1.0
		else:
			shut = 1.0 - smoothstep(0.0, 1.0, (ph - _closed) / (1.0 - _closed))
	if autonomous:
		_rest -= dt
		if _rest <= 0.0:
			target = glance(_rng, float(row["turn"]["home"]), float(row["turn"]["reach"]))
			_rest = float(Draws.drawn(row["turn"]["rests"], _rng))
	# A new turn draws its damping: cubed, so most settle at once and one now and then swings.
	if target.distance_to(_last_target) > 0.02:
		_zeta = lerpf(_tight, _loose, pow(_rng.randf(), 3.0))
	_last_target = target
	target.x = clampf(target.x, -_cone.x, _cone.x)
	target.y = clampf(target.y, -_cone.y, _cone.y)
	var sdt := minf(dt, 0.04)                          # a long frame cannot throw the spring
	aim_vel += ((target - aim) * (_pace * _pace) - aim_vel * (2.0 * _zeta * _pace)) * sdt
	if aim_vel.length() > _fastest:
		aim_vel = aim_vel.normalized() * _fastest
	aim += aim_vel * sdt
	# At the cone's edge it stops.
	if aim.x < -_cone.x or aim.x > _cone.x:
		aim_vel.x = 0.0
	if aim.y < -_cone.y or aim.y > _cone.y:
		aim_vel.y = 0.0
	aim.x = clampf(aim.x, -_cone.x, _cone.x)
	aim.y = clampf(aim.y, -_cone.y, _cone.y)


## Close the shutters once and open them again over [param secs] seconds, under 0 the row's own. One under way starts over.
func close_once(secs := -1.0) -> void:
	_shut_dur = maxf(0.08, secs if secs >= 0.0 else float(row["shutters"]["secs"]))
	_shut_t = 0.0


## A way to face (radians): the front, [param home] of the time, else one up to [param reach] off it, nearer ones likelier.
static func glance(rng: RandomNumberGenerator, home: float, reach: float) -> Vector2:
	if rng.randf() < home:
		return Vector2.ZERO
	var a := rng.randf() * TAU
	var r := rng.randf()
	r = r * r * reach
	return Vector2(cos(a), sin(a)) * r


## Draw it on [param ci] at the point [param pos], [param radius] large, through [param lens] at [param u] pixels a unit.
func draw(ci: CanvasItem, lens: Lens3D, u: float, pos: Vector3, radius: float, fade := 1.0) -> void:
	var front: Vector3 = Basis.from_euler(Vector3(aim.y + droop, aim.x, 0.0)) * Vector3(0, 0, 1)
	_mesh.draw_through(ci, lens, u, Basis.IDENTITY, pos, radius, _ball_hue, _ball_sat, 0, fade,
		0.0, 0.0, _gloss, _rough, Color(0, 0, 0, 0), true)

	# The disc's frame on the screen: its middle, and what each of its two axes comes to there.
	var disc3 := pos + front * radius * _disc_at
	var view := (lens.eye - disc3).normalized()
	var facing := front.dot(view)
	var pc := lens.project(disc3)
	if facing < 0.04 or pc.z <= lens.near:
		_draw_shutters(ci, lens, u, pos, radius, fade)      # turned away: the ball alone
		return
	var e1 := _across(front)
	var e2 := front.cross(e1).normalized()
	var size := radius * _disc_size
	var center := Vector2(pc.x, pc.y) * u
	var ua := _axis(lens, u, disc3, e1, size, center)
	var va := _axis(lens, u, disc3, e2, size, center)
	var px: float = maxf(ua.length(), va.length())
	var a := fade * clampf(disc_fade, 0.0, 1.0)

	_draw_veins(ci, center, ua, va, fade * 0.5)
	if a > 0.004:
		_ring(ci, center, ua, va, 1.06, Color(_rim, 0.5 * a), 44)
		_ring(ci, center, ua, va, 1.0, Color(_rim, 0.35 * a), 44)
		_draw_disc(ci, center, ua, va, px, a)
		var open: float = clampf(_open, _drawn_least, _drawn_most) * 0.92
		if open > 0.0:
			_ring(ci, center, ua, va, open + 0.06, Color(0, 0, 0, 0.5 * a), 36)
			ci.draw_colored_polygon(_round(center, ua, va, open, 36), Color(_hole_color, a))
	_draw_glint(ci, lens, u, pos, radius, front, view, center, ua, va, px, fade)
	_draw_shutters(ci, lens, u, pos, radius, fade)           # over everything


# Two curved shutters over the ball, each a cap whose edge bows toward the middle, with a soft dark edge.
func _draw_shutters(ci: CanvasItem, lens: Lens3D, u: float, pos: Vector3, radius: float, fade: float) -> void:
	if shut <= 0.005:
		return
	var pc := lens.project(pos)
	if pc.z <= lens.near:
		return
	var c := Vector2(pc.x, pc.y) * u
	var r := radius * lens._focal / maxf(0.1, pc.z) * u * 1.03
	_shutter(ci, c, r, clampf(shut, 0.0, 1.0) * _upper, true, fade)
	_shutter(ci, c, r, clampf(shut, 0.0, 1.0) * _lower, false, fade)


# One shutter: the cap of the ball covered from the top or the bottom by `cover` (0..1 of the diameter).
func _shutter(ci: CanvasItem, c: Vector2, r: float, cover: float, upper: bool, fade: float) -> void:
	if cover <= 0.004:
		return
	cover = minf(cover, 1.0)
	var sgn := -1.0 if upper else 1.0                 # screen y grows downward
	var y_edge := sgn * r * (1.0 - 2.0 * cover)       # the chord it has closed to
	var s := clampf(y_edge / r, -1.0, 1.0)
	var x_w := r * sqrt(maxf(0.0, 1.0 - s * s))       # half the chord
	var bow := -sgn * r * 0.10 * minf(cover * 2.0, 1.0)
	var segs := 26
	# The arc from one end of the chord round the pole to the other.
	var t1 := asin(s)
	var ta := PI - t1 if upper else t1
	var tb := TAU + t1 if upper else PI - t1
	var pts := PackedVector2Array()
	for i in segs + 1:
		var th := lerpf(ta, tb, float(i) / float(segs))
		pts.append(c + Vector2(cos(th), sin(th)) * r)
	# And back along the bowed edge. Its ends are the arc's: they are left out, as points twice there break the triangulation.
	var x_end := cos(tb) * r
	var x_start := cos(ta) * r
	var edge := PackedVector2Array()
	for i in segs + 1:
		var x := lerpf(x_end, x_start, float(i) / float(segs))
		var k := 1.0 - pow(absf(x) / maxf(1e-3, x_w), 2.0)
		edge.append(c + Vector2(x, y_edge - bow * maxf(0.0, k)))
	pts.append_array(edge.slice(1, segs))
	if pts.size() >= 3:
		ci.draw_colored_polygon(pts, Color(_shutter_color, fade))
	ci.draw_polyline(edge, Color(_shutter_edge, (0.85 if upper else 0.5) * fade), maxf(1.0, r * 0.035), true)


# What the disc's axis `e` comes to on the screen, from its center.
func _axis(lens: Lens3D, u: float, c3: Vector3, e: Vector3, world_r: float, center: Vector2) -> Vector2:
	var p := lens.project(c3 + e * world_r)
	return Vector2(p.x, p.y) * u - center


# A circle in the disc's frame, `r` of its radius.
func _round(center: Vector2, ua: Vector2, va: Vector2, r: float, segs: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segs:
		var th := TAU * float(i) / float(segs)
		pts.append(center + ua * (cos(th) * r) + va * (sin(th) * r))
	return pts


func _ring(ci: CanvasItem, center: Vector2, ua: Vector2, va: Vector2, r: float, col: Color, segs: int) -> void:
	var pts := _round(center, ua, va, r, segs)
	pts.append(pts[0])
	ci.draw_polyline(pts, col, maxf(1.0, (ua.length() + va.length()) * 0.5 * 0.04), true)


# The disc: its rings from the rim in, then strands, pits and the ridge.
func _draw_disc(ci: CanvasItem, center: Vector2, ua: Vector2, va: Vector2, px: float, a: float) -> void:
	for i in _rings:
		var t := float(i) / float(maxi(1, _rings - 1))        # 0 the rim .. 1 the innermost
		var r := lerpf(1.0, _inner, t)
		var val := lerpf(_bright_rim, _bright_in, smoothstep(0.0, 1.0, t))
		var sat := clampf(_sat * lerpf(_rich_rim, _rich_in, t), 0.0, 1.0)
		ci.draw_colored_polygon(_round(center, ua, va, r, 44), Color.from_hsv(fposmod(hue + _shift * t, 1.0), sat, val, a))
	var lw: float = maxf(0.8, px * 0.014)
	for s in _strands:
		var ca := cos(s.angle)
		var sa := sin(s.angle)
		var square := s.angle + PI * 0.5
		var mid := (s.from + s.to) * 0.5
		var p_in := center + ua * (ca * s.from) + va * (sa * s.from)
		var p_mid := center + ua * (ca * mid + cos(square) * s.bend) + va * (sa * mid + sin(square) * s.bend)
		var p_out := center + ua * (ca * s.to) + va * (sa * s.to)
		var v := clampf(_strand_bright + s.shade, 0.08, 0.96)
		var col := Color.from_hsv(fposmod(hue + 0.02, 1.0), clampf(_sat * 0.85, 0.0, 1.0), v, (0.30 + 0.4 * absf(s.shade)) * a)
		ci.draw_polyline(PackedVector2Array([p_in, p_mid, p_out]), col, lw * s.width, true)
	for p in _pits:
		var at := center + ua * (cos(p.angle) * p.at) + va * (sin(p.angle) * p.at)
		ci.draw_colored_polygon(_round(at, ua * p.size, va * p.size, 1.0, 12), Color(_pit_color, p.dark * a))
	if _ridge_shows > 0.0:
		_ring(ci, center, ua, va, _ridge_at,
			Color.from_hsv(hue, clampf(_sat * _ridge_rich, 0, 1), _ridge_bright, _ridge_shows * a), 40)


func _draw_veins(ci: CanvasItem, center: Vector2, ua: Vector2, va: Vector2, a: float) -> void:
	for v in _veins:
		var r0 := _vein_from
		var r1 := _vein_from + v.length
		var p0 := center + ua * (cos(v.angle) * r0) + va * (sin(v.angle) * r0)
		var pm := center + ua * (cos(v.angle + 0.1) * (r0 + r1) * 0.5 + v.bend) + va * (sin(v.angle + 0.1) * (r0 + r1) * 0.5)
		var p1 := center + ua * (cos(v.angle) * r1) + va * (sin(v.angle) * r1)
		ci.draw_polyline(PackedVector2Array([p0, pm, p1]), Color(_vein_color, _vein_color.a * a),
			maxf(1.0, (ua.length() + va.length()) * 0.012), true)


# A faint glaze on the lit side and the light's reflection, both by the light on it.
func _draw_glint(ci: CanvasItem, lens: Lens3D, u: float, pos: Vector3, radius: float, front: Vector3, view: Vector3,
		center: Vector2, ua: Vector2, va: Vector2, px: float, fade: float) -> void:
	var facing := front.dot(view)
	var light := Mesh3D.LIGHT.normalized()
	var lit := light - light.project(front)             # the light's way in the disc's plane
	var glow := _glint_bright + _glint_brighter * _light
	var swell := _glint_swell + _glint_swells * _light
	if lit.length() > 1e-3:
		var e1 := _across(front)
		var gc := center + (ua * lit.dot(e1) + va * lit.dot(front.cross(e1).normalized())) * 0.5
		ci.draw_colored_polygon(_round(gc, ua * 0.5, va * 0.5, 1.0, 20),
			Color(1, 1, 1, 0.06 * glow * fade * clampf(facing, 0, 1)))
	if facing < 0.12:
		return
	var pr := lens.project(pos + front * radius * 0.66 + (light + view).normalized() * radius * 0.42)
	if pr.z <= lens.near:
		return
	var sp := Vector2(pr.x, pr.y) * u
	var cs: float = maxf(1.5, px * _glint_size) * swell
	var a := fade * clampf(facing, 0.0, 1.0)
	ci.draw_circle(sp, cs * 2.4, Color(1, 1, 1, clampf(0.10 * glow, 0.0, 0.3) * a))
	ci.draw_circle(sp, cs * 1.2, Color(1, 1, 1, clampf(0.45 * glow, 0.0, 0.8) * a))
	ci.draw_circle(sp, cs * 0.55, Color(1, 1, 1, clampf(0.95 * glow, 0.0, 1.0) * a))
	ci.draw_circle(sp + Vector2(cs * 1.5, cs * 1.1), cs * 0.4, Color(1, 1, 1, 0.4 * glow * a))


# The first of the disc's two axes, for a ball that faces `front`.
func _across(front: Vector3) -> Vector3:
	var e1 := front.cross(Vector3.UP)
	if e1.length() < 1e-4:
		e1 = front.cross(Vector3.RIGHT)
	return e1.normalized()

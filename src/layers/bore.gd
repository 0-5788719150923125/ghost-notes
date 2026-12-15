extends Layer.Base

## bore - a hollow way seen from inside, the eye carried down it without an end: a tube, a duct, a shaft, its walls a shape in
## section that twists, swells and is ribbed along a path that bends, loops and rolls ([Course]); specks hang in it and haze
## closes its far end ([constant Layer.REGISTRY] names it by path).
##
## LITTLE ELSE MAY MOVE THE VIEW: it is only a way through while its vanishing point holds still, so a scene of it drifts hardly
## at all. The eye looks a few stations up the path, not along it, so that a bend is seen as one being taken.
##
## What the music moves is how fast it goes (never to a stop), the walls, each angle of them standing in by as much as its own
## part of the spectrum is loud, wound along the path so that it is no bar chart, and the ribs, which light on a beat. The path
## itself never hears it.
##
## RIBS, HUES AND SPECKS BELONG TO THE WAY, NOT TO THE WINDOW OF IT HELD: each is placed by its length along the path.
##
## A frame is some three thousand triangles, built away from the main thread ([FrameForge]) from a copy of what moves.
##
## Test: tests/layers/bore_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"quickens_by": {"label": "Quickened by", "type": "data", "moves": true,
		"default": {"signal": "energy", "min": 0.0, "max": 1.0},
		"blurb": "What it goes faster and is brighter by, eased."},
	"glows_by": {"label": "Glows by", "type": "data", "moves": true, "default": {"signal": "beat", "min": 0.0, "max": 1.0},
		"blurb": "What makes it glow, at once, dying away after."},
	"yaw": {"label": "Yaw", "type": "list", "default": [[0.06, 80.0, 0.0]],
		"blurb": "How the path bends to its sides: waves added together, each [radians to a unit of length, the length of one round, the phase it begins at]."},
	"pitch": {"label": "Pitch", "type": "list", "default": [],
		"blurb": "How it bends up and down, as `yaw`: about 0.2 held over a quarter of a wave is most of a loop."},
	"roll": {"label": "Roll", "type": "list", "default": [],
		"blurb": "How it rolls over, as `yaw`."},
	"radius": {"label": "Radius", "type": "number", "min": 0.1, "max": 20.0, "default": 1.25,
		"blurb": "How wide it is, from its middle to its wall."},
	"sides": {"label": "Sides", "type": "whole", "min": 3, "max": 64, "default": 28,
		"blurb": "How many sides its section has: four is a shaft, and with a lens this wide a round one needs near thirty."},
	"lobes": {"label": "Lobes", "type": "list", "default": [],
		"blurb": "What its section adds to a circle, each [how deep, how many round]: two make an oval, many shallow ones flutes."},
	"lobe_turns": {"label": "Lobe turns", "type": "list", "default": [],
		"blurb": "How far round each of the lobes stands, in radians."},
	"twist": {"label": "Twist", "type": "number", "min": -2.0, "max": 2.0, "default": 0.0,
		"blurb": "How far the section turns along a unit of length, in radians: none, and a shaped one reads as a still pipe."},
	"swell": {"label": "Swell", "type": "list", "default": [0.0, 40.0],
		"blurb": "How much it opens into chambers and closes between them, and how long one is."},
	"ribs": {"label": "Ribs", "type": "list", "default": [0, 0.15],
		"blurb": "How many stations stand from one rib to the next, 0 for none, and how far a rib stands in."},
	"seams": {"label": "Seams", "type": "list", "default": [0, 0],
		"blurb": "How many pale seams run its length, evenly round it, and the side the first is on. They make its roll seen."},
	"heard": {"label": "Heard", "type": "list", "default": [0.0, 0.05],
		"blurb": "How far the walls move by the spectrum, and how many times it winds round for a unit of length."},
	"speed": {"label": "Speed", "type": "number", "min": 0.0, "max": 60.0, "default": 6.0,
		"blurb": "How fast the eye goes, in units a second, in middling music."},
	"fov": {"label": "Field of view", "type": "number", "min": 20.0, "max": 120.0, "default": 80.0,
		"blurb": "How wide the lens is, in degrees: the wider, the more the walls rush past."},
	"mood": {"label": "Mood", "type": "data", "default": null,
		"blurb": "The scene's mood (a Scheme): the walls walk between `hue` and its accent, and the haze stands opposed to them."},
	"hue": {"label": "Hue", "type": "fraction", "default": 0.6,
		"blurb": "The hue of the walls, 0 to 1 around the wheel."},
	"hue_rounds": {"label": "Hue rounds", "type": "number", "min": 0.0, "max": 1.0, "default": 0.01,
		"blurb": "How many times the walls walk to the accent and back for a unit of length."},
	"light": {"label": "Light", "type": "list", "default": [1.0, 1.2],
		"blurb": "How bright it is, and where round the section the light falls, in radians."},
	"haze": {"label": "Haze", "type": "list", "default": [0.22, 0.55, 0.1],
		"blurb": "What its far end goes to: how far round the wheel from the walls at the least, and how much of the mood's saturation and value."},
	"motes": {"label": "Specks", "type": "particles", "default": 0,
		"blurb": "How many specks hang in the way ahead, drawn when this is told."},
	"mote_size": {"label": "Speck size", "type": "list", "default": [0.012, 0.045],
		"blurb": "The smallest and the largest speck."},
	"mote_out": {"label": "Speck places", "type": "list", "default": [0.10, 0.86],
		"blurb": "How near the middle and how near the wall a speck may hang, as shares of the way across."},
}

## How far apart the stations are, and how many are held ahead of the eye and behind it: behind as well, for on a bend it sees
## back over what it has passed.
const STEP := 0.55
const AHEAD := 56
const BEHIND := 16
## How many stations up the path the eye looks.
const LOOK := 5.0
## How far past the frame's edge the haze behind it all is painted: the camera moves over it.
const PAST := 1.25

## The music's key as Vector2(hue, how tonal), which the walls lean toward: a declaration's `live`.
var tonal := Vector2.ZERO

var _dice: RandomNumberGenerator            # the scene's own, which the specks are drawn from
var _course := Course.new(STEP, BEHIND, AHEAD)
var _way := 0.0                             # how far along the eye is
var _mood: Scheme
var _build := Build.new()                   # what every frame's build takes as it is
var _speed := 6.0
var _fov := 80.0
var _hue := 0.6
var _lit := 1.0
var _haze := Color.BLACK

var _mote_at := PackedFloat32Array()        # how far along each speck hangs
var _energy := 0.0
var _glow := 0.0
var _forge := FrameForge.new()


## What it hears ([method Layer.Base.listen]).
var _quickens_by: Layer.Heard
var _glows_by: Layer.Heard


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	var state := seed_rng.state
	super(seed_rng, c)
	seed_rng.state = state
	_dice = seed_rng
	_settle(cfg)


## More settings, after its making: a bend lays the path anew from its beginning, `motes` draws the specks.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle(more)


func _settle(told: Dictionary) -> void:
	_quickens_by = listen("quickens_by")
	_glows_by = listen("glows_by")
	_speed = num("speed", 6.0)
	_fov = num("fov", 80.0)
	_hue = num("hue", 0.6)
	_mood = cfg.get("mood", null) as Scheme
	var light: Array = cfg.get("light", [1.0, 1.2])
	_lit = float(light[0])
	var b := Build.new()
	b.radius = num("radius", 1.25)
	b.sides = maxi(3, int(num("sides", 28)))
	var turns: Array = cfg.get("lobe_turns", [])
	var lobes: Array = cfg.get("lobes", [])
	for i in lobes.size():
		var lobe: Array = lobes[i]
		b.lobe_deep.append(float(lobe[0]))
		b.lobe_many.append(float(lobe[1]))
		b.lobe_turn.append(float(turns[i]) if i < turns.size() else 0.0)
	b.twist = num("twist", 0.0)
	var swell: Array = cfg.get("swell", [0.0, 40.0])
	b.swell = float(swell[0])
	b.swell_long = maxf(4.0, float(swell[1]))
	var ribs: Array = cfg.get("ribs", [0, 0.15])
	b.rib_every = int(ribs[0])
	b.rib_deep = float(ribs[1])
	var seams: Array = cfg.get("seams", [0, 0])
	var many := int(seams[0])
	b.seamed.resize(b.sides)
	for i in many:
		b.seamed[(int(seams[1]) + i * (b.sides / many)) % b.sides] = 1
	var heard: Array = cfg.get("heard", [0.0, 0.05])
	b.heard = float(heard[0])
	b.heard_wind = float(heard[1])
	b.hue_rounds = num("hue_rounds", 0.01)
	b.light = float(light[1])
	b.accent = _mood.accent if _mood != null else _hue
	b.sat = _mood.sat if _mood != null else 0.6
	var haze: Array = cfg.get("haze", [0.22, 0.55, 0.1])
	var far := _mood.opposed(_hue, float(haze[0])) if _mood != null else _hue
	_haze = Color.from_hsv(fposmod(far, 1.0), clampf(b.sat * float(haze[1]), 0.0, 1.0),
		clampf((_mood.val if _mood != null else 1.0) * float(haze[2]), 0.0, 1.0))
	b.haze = _haze
	b.mote_round = _build.mote_round
	b.mote_out = _build.mote_out
	b.mote_size = _build.mote_size
	b.mote_hue = _build.mote_hue
	_build = b
	if told.has("yaw") or told.has("pitch") or told.has("roll") or _course.size() == 0:
		_course.yaw = _bend(cfg.get("yaw", [[0.06, 80.0, 0.0]]))
		_course.pitch = _bend(cfg.get("pitch", []))
		_course.roll = _bend(cfg.get("roll", []))
		_course.begin()
		_way = _course.lead()
	if told.has("motes"):
		_hang(int(num("motes", 0)))


static func _bend(waves: Array) -> Course.Bend:
	var out := Course.Bend.new()
	for wave: Array in waves:
		out.wave(float(wave[0]), float(wave[1]), float(wave[2]))
	return out


## Hang [param many] specks along the way ahead.
func _hang(many: int) -> void:
	_mote_at = PackedFloat32Array()
	var out: Array = cfg.get("mote_out", [0.1, 0.86])
	var size: Array = cfg.get("mote_size", [0.012, 0.045])
	_build.mote_round = PackedFloat32Array()
	_build.mote_out = PackedFloat32Array()
	_build.mote_size = PackedFloat32Array()
	_build.mote_hue = PackedFloat32Array()
	for i in many:
		_mote_at.append(_dice.randf() * STEP * float(AHEAD))
		_build.mote_round.append(_dice.randf() * TAU)
		_build.mote_out.append(_dice.randf_range(float(out[0]), float(out[1])))
		_build.mote_size.append(_dice.randf_range(float(size[0]), float(size[1])))
		_build.mote_hue.append(fposmod(_hue + _dice.randf_range(-0.12, 0.12), 1.0))


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	hear(f, dt)
	_energy = lerpf(_energy, _quickens_by.now(), 1.0 - exp(-2.5 * dt))
	_glow = maxf(_glow * exp(-3.6 * dt), _glows_by.now())
	_way += _speed * (0.55 + 0.95 * _energy) * dt
	_course.follow(_way)
	for i in _mote_at.size():
		if _mote_at[i] < _way - STEP:       # gone by: it hangs again as far ahead as is seen
			_mote_at[i] += STEP * float(AHEAD)
	if scene != null:
		var job := _job(f, scene.unit())
		_forge.kick(job.run, {}, scene, job)


## This frame's build: the settings shared, and what moves copied.
func _job(f: AudioFeatures, u: float) -> Build:
	var job := _build.like()
	job.f = f
	job.u = u
	job.way = _way
	job.from = _course.from
	job.places = _course.places.duplicate()
	for b in _course.frames:
		job.rights.append(b.x)
		job.ups.append(b.y)
	var here := _course.at(_way)
	job.lens = Lens3D.new()
	job.lens.eye = here.origin
	job.lens.look = _course.at(_way + STEP * LOOK).origin
	job.lens.up = here.basis.y
	job.lens.fov = _fov
	job.hue = GhostScene.blend_hue(_hue, tonal.x, clampf(tonal.y, 0.0, 1.0) * 0.35)
	job.lit = _lit * (0.8 + 0.45 * _energy)
	job.glow = _glow
	job.mote_at = _mote_at.duplicate()
	return job


func draw(ci: CanvasItem, _u: float) -> void:
	if scene == null:
		return
	# The haze behind it all: its far end goes into it, and so does what lies past the near wall on a hard bend.
	var reach := scene.size * 0.5 * PAST / maxf(0.001, scene.view.zoom_actual())
	ci.draw_colored_polygon(PackedVector2Array([-reach, Vector2(reach.x, -reach.y), reach, Vector2(-reach.x, reach.y)]), _haze)
	_forge.submit(ci)


# ---------------------------------------------------------------------------------
# The build
# ---------------------------------------------------------------------------------

## One frame's triangles, far first, worked out away from the main thread: it reads only its own members.
##
## A color belongs to a corner, shared by the sides that meet there, so the shading runs on across them. A side is two triangles,
## each sorted by its own depth: a groove makes it a saddle whose halves face apart. It is drawn whole or not at all, since half
## of one would come and go at a glance along it.
class Build:
	extends RefCounted

	## The plane before the eye the walls are cut at: a corner any nearer would fall tens of thousands of pixels away.
	const NEAR := 0.12
	## How much of the way ahead it takes for the haze to be whole: the last rings are nothing else.
	const HAZED := 0.72
	## How near the eye a speck is still drawn.
	const MOTE_NEAR := 0.35

	# The settings, the same in every build.
	var radius := 1.25
	var sides := 28
	var lobe_deep := PackedFloat64Array()
	var lobe_many := PackedFloat64Array()
	var lobe_turn := PackedFloat64Array()
	var twist := 0.0
	var swell := 0.0
	var swell_long := 40.0
	var rib_every := 0
	var rib_deep := 0.0
	var seamed := PackedByteArray()
	var heard := 0.0
	var heard_wind := 0.05
	var hue_rounds := 0.01
	var light := 1.2
	var accent := 0.5
	var sat := 0.6
	var haze := Color.BLACK
	var mote_round := PackedFloat32Array()
	var mote_out := PackedFloat32Array()
	var mote_size := PackedFloat32Array()
	var mote_hue := PackedFloat32Array()

	# This frame's.
	var f: AudioFeatures
	var lens: Lens3D
	var u := 1.0
	var way := 0.0
	var from := 0.0
	var places := PackedVector3Array()
	var rights := PackedVector3Array()
	var ups := PackedVector3Array()
	var hue := 0.0
	var lit := 1.0
	var glow := 0.0
	var mote_at := PackedFloat32Array()

	var _reach := 1.0
	var _wide := PackedFloat32Array()         # the way's radius at each station
	var _world := PackedVector3Array()        # the walls' corners, station by station
	var _deep := PackedFloat32Array()
	var _pts := PackedVector2Array()          # the picture's: the walls' corners first, then what is cut and the specks
	var _cols := PackedColorArray()
	var _tris := PackedInt32Array()
	var _keys := PackedInt64Array()           # each triangle's depth and its place in _tris ([method Terrain.FaceList.key])

	## Another with the same settings.
	func like() -> Build:
		var b := Build.new()
		b.radius = radius
		b.sides = sides
		b.lobe_deep = lobe_deep
		b.lobe_many = lobe_many
		b.lobe_turn = lobe_turn
		b.twist = twist
		b.swell = swell
		b.swell_long = swell_long
		b.rib_every = rib_every
		b.rib_deep = rib_deep
		b.seamed = seamed
		b.heard = heard
		b.heard_wind = heard_wind
		b.hue_rounds = hue_rounds
		b.light = light
		b.accent = accent
		b.sat = sat
		b.haze = haze
		b.mote_round = mote_round
		b.mote_out = mote_out
		b.mote_size = mote_size
		b.mote_hue = mote_hue
		return b

	func run(_snapshot: Dictionary) -> Array:
		if places.size() < 3 or lens == null:
			return []
		lens.prepare()
		_reach = STEP * float(places.size() - 1)
		_corners()
		for i in places.size() - 1:
			for k in sides:
				_side(i * sides + k, i * sides + (k + 1) % sides)
		_specks()
		_keys.sort()
		var idx := PackedInt32Array()
		idx.resize(_keys.size() * 3)
		var n := 0
		for key in _keys:
			var at := Terrain.FaceList.place(key) * 3
			idx[n] = _tris[at]
			idx[n + 1] = _tris[at + 1]
			idx[n + 2] = _tris[at + 2]
			n += 3
		return [{"pts": _pts, "cols": _cols, "idx": idx}]

	## Every station's ring of corners: where each stands, where it is seen and its color.
	func _corners() -> void:
		var n := places.size()
		_wide.resize(n)
		_world.resize(n * sides)
		_deep.resize(n * sides)
		_pts.resize(n * sides)
		_cols.resize(n * sides)
		for i in n:
			var s := from + float(i) * STEP
			var wide := radius * (1.0 + swell * sin(TAU * s / swell_long))
			var rib := rib_every > 0 and roundi(s / STEP) % rib_every == 0
			if rib:
				wide *= 1.0 - rib_deep
			_wide[i] = wide
			var ring_hue := GhostScene.blend_hue(hue, accent, 0.5 - 0.5 * cos(TAU * s * hue_rounds))
			var rib_hue := GhostScene.blend_hue(ring_hue, accent, 0.65)
			# A fine banding along it: the near wall is most of the frame, and would else be bare.
			var panel := 0.90 + 0.10 * sin(s * 2.7)
			for k in sides:
				var a := TAU * float(k) / float(sides) + twist * s
				var r := wide * _section(a) * (1.0 + heard * f.sample(fposmod(a / TAU + s * heard_wind, 1.0)))
				var at := places[i] + rights[i] * (cos(a) * r) + ups[i] * (sin(a) * r)
				var seen := lens.project(at)
				var c := i * sides + k
				_world[c] = at
				_deep[c] = seen.z
				_pts[c] = Vector2(seen.x * u, seen.y * u)
				# The light rolls with the walls, and goes all the way round: cut off, half the frame would be dark.
				var val := (0.20 + 0.80 * pow(0.5 + 0.5 * cos(a - light), 1.35)) * panel * lit
				var col := Color.from_hsv(ring_hue, sat, clampf(val, 0.0, 1.35))
				if rib:
					col = Color.from_hsv(rib_hue, clampf(sat * 1.1, 0.0, 1.0), clampf(val * 0.9 + 0.22 + 0.30 * glow, 0.0, 1.35))
				elif seamed[k] == 1:
					col = Color.from_hsv(ring_hue, clampf(sat * 0.55, 0.0, 1.0), clampf(val * 0.85 + 0.30, 0.0, 1.35))
				_cols[c] = _hazed(col, s - way)

	## The section's radius at the angle [param a], for a circle's 1.
	func _section(a: float) -> float:
		var r := 1.0
		for i in lobe_deep.size():
			r += lobe_deep[i] * cos(lobe_many[i] * a + lobe_turn[i])
		return maxf(0.35, r)

	## Into the haze by how far along the path it is, never by how far from the eye: round a hard bend the far end stands near,
	## and its last ring would hang in the air.
	func _hazed(c: Color, along: float) -> Color:
		return c.lerp(haze, smoothstep(0.04, HAZED, along / maxf(0.01, _reach)))

	## The side between two neighboring corners of a station, [param a] and [param b], and the two they meet at the next.
	func _side(a: int, b: int) -> void:
		var c := b + sides
		var d := a + sides
		var one := (_world[b] - _world[a]).cross(_world[c] - _world[a])
		var two := (_world[c] - _world[a]).cross(_world[d] - _world[a])
		var bare := one.length_squared() < 1e-12
		var bare_too := two.length_squared() < 1e-12
		if bare and bare_too:
			return
		var toward := lens.eye - (_world[a] + _world[b] + _world[c] + _world[d]) * 0.25
		if one.dot(toward) <= 0.0 and two.dot(toward) <= 0.0:
			return
		if not bare:
			_triangle(a, b, c)
		if not bare_too:
			_triangle(a, c, d)

	func _triangle(a: int, b: int, c: int) -> void:
		var near := int(_deep[a] <= NEAR) + int(_deep[b] <= NEAR) + int(_deep[c] <= NEAR)
		if near == 0:
			_put(a, b, c, (_deep[a] + _deep[b] + _deep[c]) / 3.0)
		elif near < 3:
			_cut(PackedInt32Array([a, b, c]))

	## A triangle across the plane before the eye, cut at it: left out, it would be a black wedge, for the nearest ring is
	## enormous.
	func _cut(of: PackedInt32Array) -> void:
		var first := _pts.size()
		var sum := 0.0
		for k in 3:
			var p := of[k]
			var q := of[(k + 1) % 3]
			if _deep[p] > NEAR:
				sum += _corner(_world[p], _cols[p])
			if (_deep[p] > NEAR) != (_deep[q] > NEAR):
				var at := clampf((NEAR - _deep[p]) / (_deep[q] - _deep[p]), 0.0, 1.0)
				sum += _corner(_world[p].lerp(_world[q], at), _cols[p].lerp(_cols[q], at))
		var many := _pts.size() - first
		for k in range(1, many - 1):
			_put(first, first + k, first + k + 1, sum / float(many))

	## One more corner of the picture; how deep it lies.
	func _corner(at: Vector3, col: Color) -> float:
		var seen := lens.project(at)
		_pts.append(Vector2(seen.x * u, seen.y * u))
		_cols.append(col)
		return seen.z

	func _put(a: int, b: int, c: int, depth: float) -> void:
		_keys.append(Terrain.FaceList.key(depth, _keys.size()))
		_tris.append(a)
		_tris.append(b)
		_tris.append(c)

	## The specks, each between its stations and never at one: it would go by a station at a time.
	func _specks() -> void:
		for k in mote_at.size():
			var along := (mote_at[k] - from) / STEP
			var i := floori(along)
			if i < 0 or i >= places.size() - 1:
				continue
			var part := clampf(along - float(i), 0.0, 1.0)
			var r := lerpf(_wide[i], _wide[i + 1], part) * mote_out[k]
			var a := mote_round[k] + twist * mote_at[k]
			var seen := lens.project(places[i].lerp(places[i + 1], part)
				+ rights[i].lerp(rights[i + 1], part) * (cos(a) * r) + ups[i].lerp(ups[i + 1], part) * (sin(a) * r))
			if seen.z <= MOTE_NEAR:
				continue
			var size := clampf(mote_size[k] * u / seen.z, 1.0, u * 0.008)       # a near one would else be a plate
			var col := _hazed(Color.from_hsv(mote_hue[k], clampf(sat * 0.7, 0.0, 1.0), clampf(0.75 + 0.5 * glow, 0.0, 1.0)),
				mote_at[k] - way)
			col.a = clampf((seen.z - MOTE_NEAR) * 1.6, 0.0, 1.0)
			var mid := Vector2(seen.x * u, seen.y * u)
			var first := _pts.size()
			_pts.append(mid + Vector2(-size, -size))
			_pts.append(mid + Vector2(size, -size))
			_pts.append(mid + Vector2(size, size))
			_pts.append(mid + Vector2(-size, size))
			for n in 4:
				_cols.append(col)
			_put(first, first + 1, first + 2, seen.z)
			_put(first, first + 2, first + 3, seen.z)

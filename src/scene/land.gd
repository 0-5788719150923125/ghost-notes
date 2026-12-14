extends Layer.Base

## land - a landscape under an orbiting lens, with what stands on it: the layer of [Terrain] ([constant Layer.REGISTRY] names it
## by path).
##
## The land is a heightfield built once from the seed, colored by a climate or a palette and lit by a low sun that drifts, so its
## shadows sweep. `things` is what stands on it, in order, each a list of [name, value] with a `kind` ([constant THINGS]) and the
## settings of that kind (its `ROWS`):
##
##   mist     haze pooled in the low ground and a broken cloud layer above the peaks
##   blocks   a city of plumb blocks that spreads from a few seeds along a ridged plan, its skyline played by the spectrum
##   lofts    towers lofted from one shared profile the spectrum plays, rising from the middle outward
##   trees    a wood of grown trees in stands, under wind, through a season
##
## Any of them stand together: one builder merges the land and every thing on it into one list of faces, sorted as one, so a hill
## hides what is behind it and one thing hides and shades another; what they cast is one shadow map, and the sun, the haze and the
## lens are the land's. A kind is a [Thing], built once, and the [Shot] of it a frame hands the builder.
##
## The land is drawn from the scene's own dice as it is made, so nothing else this layer holds comes before it; a declaration
## whose other draws come between the land and what stands on it tells it the rest after (`tell`): each `tell` adds its things.
##
## The builder runs off the app's thread ([FrameForge]) and owns what changes of the land: where its sun stands and the shadows
## that follow it. Everything else it reads is built once or copied for the frame.
##
## A declaration may set `tonal` as the show plays (`live`): the music's key, its hue and how tonal, which leaves lean toward.
##
## Test: tests/scene/land_unit.gd

## What may stand on it: an inner class here, or a script of its own.
const THINGS := {
	"mist": "Mist",
	"blocks": "Blocks",
	"lofts": "Lofts",
	"trees": "res://src/scene/land_trees.gd",
}

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"landform": {"label": "Landform", "type": "text", "default": "hills",
		"blurb": "The land built: hills, mountains, valleys, canyon, islands or mesa."},
	"extent": {"label": "Extent", "type": "number", "min": 1.0, "max": 10.0, "default": 3.0,
		"blurb": "How far the land runs from its middle to an edge, in world units."},
	"relief": {"label": "Relief", "type": "number", "min": 0.0, "max": 6.0, "default": 1.4,
		"blurb": "How tall the land stands, in world units; mountains and a canyon keep a least of their own."},
	"ground": {"label": "Ground", "type": "text", "default": "temperate",
		"blurb": "What it is colored as: a climate (temperate, arid, tundra, verdant) or a palette by name (volcanic, alien, ocean)."},
	"fov": {"label": "Lens", "type": "number", "min": 10.0, "max": 120.0, "default": 55.0,
		"blurb": "How wide the lens is, in degrees; wide and near is forced perspective."},
	"distance": {"label": "Camera distance", "type": "number", "min": 0.1, "max": 40.0, "default": 7.0,
		"blurb": "How far the camera orbits from what it looks at, in world units."},
	"gaps": {"label": "Gaps across", "type": "number", "min": 0.0, "max": 60.0, "default": 0.0,
		"blurb": "Above 0, the camera stands this many of the gaps between what stands on the land away, in place of its distance: so a thin wood and a thick one fill the frame alike."},
	"pitch": {"label": "Camera pitch", "type": "number", "min": -1.5, "max": 1.5, "default": 0.45,
		"blurb": "How steeply the camera looks down, in radians."},
	"yaw": {"label": "Camera side", "type": "fraction", "default": 0.0,
		"blurb": "Which side it starts from, as a share of a whole turn."},
	"way": {"label": "Orbit way", "type": "signed", "default": 1.0,
		"blurb": "Which way it circles: 1 one way, -1 the other."},
	"orbit_speed": {"label": "Orbit speed", "type": "number", "min": 0.0, "max": 2.0, "default": 0.08,
		"blurb": "How fast the camera circles the land, in radians a second."},
	"rush": {"label": "Rush", "type": "number", "min": 0.0, "max": 2.0, "default": 0.15,
		"blurb": "How much faster it circles at the music's loudest."},
	"nod": {"label": "Nod", "type": "number", "min": 0.0, "max": 1.0, "default": 0.04,
		"blurb": "How far its pitch rocks up and down, in radians."},
	"nod_rate": {"label": "Nod rate", "type": "number", "min": 0.0, "max": 4.0, "default": 0.13,
		"blurb": "How fast that rocks."},
	"look_height": {"label": "Look height", "type": "number", "min": -5.0, "max": 10.0, "default": 0.0,
		"blurb": "How far up the camera looks, in world units: over the ground of what it looks at, where something standing there draws its eye, else over the land's floor."},
	"look_relief": {"label": "Look up the hills", "type": "number", "min": 0.0, "max": 2.0, "default": 0.0,
		"blurb": "How much further up it looks, as a share of the land's own height."},
	"clearance": {"label": "Clearance", "type": "number", "min": 0.0, "max": 5.0, "default": 0.0,
		"blurb": "Above 0, how far over the ground the eye is kept, in world units, rising where a hill would stand between it and what it looks at."},
	"sun": {"label": "Sun side", "type": "fraction", "default": 0.0,
		"blurb": "Which side the sun stands on, as a share of a whole turn."},
	"sun_way": {"label": "Sun way", "type": "signed", "default": 1.0,
		"blurb": "Which way it drifts round: 1 one way, -1 the other."},
	"sun_height": {"label": "Sun height", "type": "number", "min": 0.02, "max": 1.57, "default": 0.42,
		"blurb": "How high the sun stands, in radians; a low sun casts long shadows."},
	"sun_drift": {"label": "Sun drift", "type": "number", "min": 0.0, "max": 1.0, "default": 0.035,
		"blurb": "How fast it moves round, in radians a second, its shadows sweeping after it."},
	"light": {"label": "Light", "type": "number", "min": 0.0, "max": 1.5, "default": 0.7,
		"blurb": "How bright the land is in silence; loudness and the beat raise it."},
	"flare": {"label": "Beat flare", "type": "fraction", "default": 0.5,
		"blurb": "How much of that a beat raises."},
	"flare_rise": {"label": "Flare rise", "type": "number", "min": 0.1, "max": 30.0, "default": 5.0,
		"blurb": "How fast the light comes up."},
	"flare_fall": {"label": "Flare fall", "type": "number", "min": 0.1, "max": 30.0, "default": 5.0,
		"blurb": "How fast it goes down again."},
	"haze": {"label": "Haze", "type": "list", "default": [],
		"blurb": "The color distance fades what stands on the land toward, [hue, saturation, brightness] from 0 to 1; empty for clear air."},
	"haze_near": {"label": "Haze begins", "type": "number", "min": -20.0, "max": 40.0, "default": 0.0,
		"blurb": "Where the haze begins, in world units past what the camera looks at; below 0, nearer the eye."},
	"haze_far": {"label": "Haze is full", "type": "number", "min": -20.0, "max": 60.0, "default": 8.0,
		"blurb": "Where it is as thick as it gets, in world units past what the camera looks at."},
	"things": {"label": "Things", "type": "list", "default": [],
		"blurb": "What stands on it, in order, each a list of [name, value] with a `kind`: mist, blocks, lofts or trees."},
}

## The palettes a `ground` may name beside the climates ([method Palette.named]).
const PALETTES := ["earth", "desert", "alpine", "volcanic", "alien", "ocean"]
## How much of a thing's own reveal it takes before it is drawn at all.
const SHOWN := 0.02
## The most shadow steps one build takes, where updates came faster than builds.
const MOST_STEPS := 4
## How far back `gaps` may stand the camera, in the land's extents, and the least it stands off, in the heights of what stands there.
const GAPS_OUT := 1.45
const GAPS_IN := 7.0

## The music's key now, its hue and how tonal, where a declaration sets it.
var tonal := Vector2.ZERO

var _dice: RandomNumberGenerator            # the scene's own, which the land and its things are drawn from
var _terrain := Terrain.new()
var _things: Array[Thing] = []
var _lens := Lens3D.new()
var _forge := FrameForge.new()
var _life := 0.0                            # seconds it has played, from 0
var _glow := 0.0
var _focus := Vector3.INF                   # what the camera looks at, where a thing draws it

var _distance := 7.0
var _pitch := 0.45
var _yaw := 0.0
var _orbit := 0.08                          # radians a second, signed by its way
var _rush := 0.15
var _nod := 0.04
var _nod_rate := 0.13
var _look := 0.0
var _clearance := 0.0
var _sun := 0.0
var _sun_height := 0.42
var _sun_drift := 0.035
var _light := 0.7
var _flare := 0.5
var _flare_rise := 5.0
var _flare_fall := 5.0
var _haze := Color(0.0, 0.0, 0.0, 0.0)      # its alpha 0 for clear air
var _haze_near := 0.0
var _haze_far := 8.0

var _steps := 0                             # the shadow steps its updates have asked for so far, and the seconds they cover
var _seconds := 0.0
var _shade := Shade.new()


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	# The layer's own stream is seeded off the scene's without moving it: the land's is the next draw.
	var state := seed_rng.state
	super(seed_rng, c)
	seed_rng.state = state
	_dice = seed_rng
	repeats = true
	var ground := txt("ground", "temperate")
	var climate := Terrain.CLIMATES.has(ground)
	if not climate and not PALETTES.has(ground):
		push_error("ghost: land - no ground named '%s': a climate (%s) or a palette (%s)"
			% [ground, ", ".join(Terrain.CLIMATES.keys()), ", ".join(PALETTES)])
	_terrain.build(seed_rng, txt("landform", "hills"), num("extent", 3.0), num("relief", 1.4),
		null if climate else Palette.named(ground, seed_rng), ground if climate else "")
	_settle()
	_stand(cfg.get("things", []))


## More settings, after its making; `things` adds to what stands on it.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle()
	if more.has("things"):
		_stand(more["things"])


## What it is told, read for a frame.
func _settle() -> void:
	_lens.fov = num("fov", 55.0)
	_distance = num("distance", 7.0)
	_pitch = num("pitch", 0.45)
	_yaw = num("yaw", 0.0) * TAU
	var way := num("way", 1.0)
	_orbit = num("orbit_speed", 0.08) * way
	_rush = num("rush", 0.15) * way
	_nod = num("nod", 0.04)
	_nod_rate = num("nod_rate", 0.13)
	_look = num("look_height", 0.0) + _terrain.relief * num("look_relief", 0.0)
	_clearance = num("clearance", 0.0)
	_sun = num("sun", 0.0) * TAU
	_sun_height = num("sun_height", 0.42)
	_sun_drift = num("sun_drift", 0.035) * num("sun_way", 1.0)
	_light = num("light", 0.7)
	_flare = num("flare", 0.5)
	_flare_rise = num("flare_rise", 5.0)
	_flare_fall = num("flare_fall", 5.0)
	var haze: Array = cfg.get("haze", [])
	_haze = Color.from_hsv(float(haze[0]), float(haze[1]), float(haze[2])) if haze.size() >= 3 else Color(0.0, 0.0, 0.0, 0.0)
	_haze_near = num("haze_near", 0.0)
	_haze_far = num("haze_far", 8.0)
	_terrain.set_light(_sun, _sun_height)
	_stand_off()


## Set [param rows] on the land: each built now, in order.
func _stand(rows: Array) -> void:
	for row: Variant in rows:
		var told := told_of(row)
		var kind := String(told.get("kind", ""))
		var thing := made(kind)
		if thing == null:
			push_error("ghost: land - nothing named '%s' stands on it (%s)" % [kind, ", ".join(THINGS.keys())])
			continue
		thing.told = told
		for k: String in told:
			if k != "kind" and not thing.rows().has(k):
				push_error("ghost: land - %s has no setting '%s'" % [kind, k])
		thing.build(_dice, _terrain)
		_things.append(thing)
		if not _focus.is_finite():
			_focus = thing.focus()
	_stand_off()


## Where `gaps` puts the camera, by the first thing that says how far apart it stands.
func _stand_off() -> void:
	var gaps := num("gaps", 0.0)
	if gaps <= 0.0:
		return
	for thing in _things:
		if thing.gap() > 0.0:
			_distance = clampf(gaps * thing.gap(), maxf(0.9, thing.tall() * GAPS_IN), _terrain.half * GAPS_OUT)
			return


## A thing of [param kind], told nothing; null for a name that is none.
static func made(kind: String) -> Thing:
	match kind:
		"mist":
			return Mist.new()
		"blocks":
			return Blocks.new()
		"lofts":
			return Lofts.new()
	if not THINGS.has(kind):
		return null
	return (load(String(THINGS[kind])) as GDScript).new()


## A thing's row as a dictionary: it is written as one, or as a list of [name, value].
static func told_of(row: Variant) -> Dictionary:
	if row is Dictionary:
		return row
	var out := {}
	for pair: Array in row:
		out[String(pair[0])] = pair[1]
	return out


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	_life += dt
	_glow = Nonlinear.flare(_glow, clampf(0.3 * f.energy + _flare * f.beat, 0.0, 1.0), dt, _flare_rise, _flare_fall)
	for thing in _things:
		thing.step(f, dt, _life)
	_yaw += dt * (_orbit + _rush * f.energy)
	_aim(_pitch + _nod * sin(_life * _nod_rate))
	_sun += dt * _sun_drift
	_steps += 1
	_seconds += dt
	if scene == null:
		return
	if scene.size.x < 1.0 or scene.size.y < 1.0:
		# Warmed before it is in the tree: there is no frame to build for, and the first is to open on settled shadows.
		_shade.follow(_terrain, _sun, _sun_height, _steps, _seconds)
		return
	var job := _frame(f)
	_forge.kick(job.run, {}, scene, job)    # (kept by the forge: a Callable alone does not hold it)


## This frame, copied for the builder.
func _frame(f: AudioFeatures) -> Frame:
	var job := Frame.new()
	job.f = f
	job.terrain = _terrain
	job.shade = _shade
	job.sun = _sun
	job.sun_height = _sun_height
	job.steps = _steps
	job.seconds = _seconds
	job.lens.eye = _lens.eye
	job.lens.look = _lens.look
	job.lens.up = _lens.up
	job.lens.fov = _lens.fov
	job.lens.near = _lens.near
	job.u = scene.unit()
	job.half = scene.size * 0.5 / maxf(1.0, job.u)
	job.life = _life
	job.glow = _glow
	job.lit = clampf(_light + 0.4 * _glow + 0.3 * f.energy, 0.4, 1.5)
	job.reveal = reveal()
	job.tonal = tonal
	job.haze = _haze
	job.haze_near = _distance + _haze_near
	job.haze_far = _distance + _haze_far
	job.grain = Terrain.detail_texture().get_rid()
	job.puff = Layer.puff_texture().get_rid()
	for thing in _things:
		job.shots.append(thing.shot())
	return job


func draw(ci: CanvasItem, _u: float) -> void:
	_forge.submit(ci)


## The lens on its orbit at [param pitch], lifted where the ground would be in its way.
func _aim(pitch: float) -> void:
	var at := Vector3(0.0, _look, 0.0)
	if _focus.is_finite():
		at = Vector3(_focus.x, _terrain.height_at(_focus.x, _focus.z) * _terrain.relief + _look, _focus.z)
	_lens.orbit(at, _distance, _yaw, pitch)
	if _clearance <= 0.0:
		return
	var eye := _lens.eye
	var floor_y := _terrain.height_at(eye.x, eye.z) * _terrain.relief + _clearance
	if eye.y < floor_y:
		# What it looks at rises with the eye, half of the lift and capped: lifting the eye alone turns a shallow shot top-down,
		# and lifting both alike aims over what stands there.
		var lift := minf(floor_y - eye.y, _distance * 0.35)
		_lens.eye.y = floor_y
		_lens.look.y += lift * 0.5
	# Circling through hill country puts a hill before the camera for part of every turn: the ground is sampled along the line of
	# sight, and the eye lifted until that clears it.
	var need := 0.0
	for k in range(1, 9):
		var along := float(k) / 9.0
		var p := _lens.eye.lerp(_lens.look, along)
		var ground := _terrain.height_at(p.x, p.z) * _terrain.relief + _clearance * 0.6
		if ground > p.y:
			need = maxf(need, (ground - p.y) / maxf(0.12, 1.0 - along))
	if need > 0.001:
		_lens.eye.y += minf(need, _distance * 1.1)


# ---------------------------------------------------------------------------
# A frame, built off the app's thread
# ---------------------------------------------------------------------------

## How far the land's shadows have followed its sun: the builder's, so no two builds step them.
class Shade:
	extends RefCounted
	var _steps := 0
	var _seconds := 0.0

	## Set [param terrain]'s sun where it stands now and step its shadows after it, as many times as updates have asked since
	## the last, up to [constant MOST_STEPS].
	func follow(terrain: Terrain, az: float, height: float, steps: int, seconds: float) -> void:
		terrain.set_light(az, height)
		var n := mini(steps - _steps, MOST_STEPS)
		for i in n:
			terrain.step_light((seconds - _seconds) / float(n))
		_steps = steps
		_seconds = seconds


## One frame as the builder has it: the land, the lens and the light, and each thing's [Shot].
class Frame:
	extends RefCounted
	var f: AudioFeatures
	var terrain: Terrain
	var shade: Shade
	var sun := 0.0
	var sun_height := 0.4
	var steps := 0
	var seconds := 0.0
	var lens := Lens3D.new()
	var u := 1.0                        # pixels to the frame's shorter side
	var half := Vector2(0.9, 0.5)       # the frame's half extent, in shorter sides
	var life := 0.0
	var glow := 0.0
	var lit := 1.0
	var reveal := 1.0
	var tonal := Vector2.ZERO
	var haze := Color(0.0, 0.0, 0.0, 0.0)
	var haze_near := 0.0
	var haze_far := 8.0
	var grain := RID()
	var puff := RID()
	var shots: Array[Shot] = []
	# worked out as it is built
	var to_sun := Vector3.UP
	var right := Vector3.RIGHT          # the camera's own right and up, for what faces it
	var up := Vector3.UP

	## The frame's triangles ([FrameForge]).
	func run(_s: Dictionary) -> Array:
		lens.prepare()
		var axes := Branch3D.cam_axes(lens)
		right = axes[0]
		up = axes[1]
		shade.follow(terrain, sun, sun_height, steps, seconds)
		to_sun = terrain.light_dir()
		var shown := reveal >= SHOWN
		var shadow := _shadow(shown)
		var faces := Terrain.FaceList.new()
		terrain.surface_into(faces, lens, u, lit, life, shadow)
		if shown:
			for shot in shots:
				shot.emit(self, faces, shadow)
		var batch := TriBatch.new()
		faces.into(batch, grain)
		for shot in shots:
			shot.over(self, batch)
		return batch.take_chunks()

	## What the things cast, one map for the land and for each other; null where none casts.
	func _shadow(shown: bool) -> ShadowField:
		var reach := 0.0
		var cells := 0
		for shot in shots:
			reach = maxf(reach, shot.reach())
			cells = maxi(cells, shot.cells())
		if cells == 0:
			return null
		var out := ShadowField.new()
		out.build(to_sun, Vector3(-terrain.half, -terrain.relief, -terrain.half),
			Vector3(terrain.half, terrain.relief + reach, terrain.half), cells)
		if shown:
			for shot in shots:
				shot.cast(self, out)
		return out

	## How thick the haze is at [param depth] from the eye, 0..1: 0 in clear air.
	func haze_at(depth: float) -> float:
		return smoothstep(haze_near, haze_far, depth) if haze.a > 0.0 else 0.0

	## [param c] with [param t] of it gone to the haze, as solid as it was.
	func hazed(c: Color, t: float) -> Color:
		if t <= 0.0:
			return c
		return Color(lerpf(c.r, haze.r, t), lerpf(c.g, haze.g, t), lerpf(c.b, haze.b, t), c.a)


## One thing in one frame: what a builder draws of it. It holds what changes from frame to frame, copied, and reads the rest off
## its [Thing], which is built once.
class Shot:
	extends RefCounted

	## How far over the land's own height what it casts may stand, and how fine a map its shadows take, in cells to a side; 0 for
	## one that casts none.
	func reach() -> float:
		return 0.0

	func cells() -> int:
		return 0

	## Cast what it casts.
	func cast(_frame: Frame, _shadow: ShadowField) -> void:
		pass

	## Its faces, sorted with the land's.
	func emit(_frame: Frame, _faces: Terrain.FaceList, _shadow: ShadowField) -> void:
		pass

	## What it lays over everything the land hides or shows.
	func over(_frame: Frame, _batch: TriBatch) -> void:
		pass


# ---------------------------------------------------------------------------
# What stands on it
# ---------------------------------------------------------------------------

## Something standing on the land: built once from the scene's dice, stepped with the music, and handed to a frame as a
## [Shot]. Its settings are its `ROWS`.
class Thing:
	extends RefCounted

	## What it is told, by name, of its rows.
	var told := {}

	func rows() -> Dictionary:
		return {}

	## The setting [param k], its row's default where it is not told.
	func said(k: String) -> Variant:
		return told[k] if told.has(k) else (rows()[k] as Dictionary)["default"]

	func amount(k: String) -> float:
		return float(said(k))

	## A range drawn between, [lo, hi].
	func span(k: String) -> Vector2:
		var r: Array = said(k)
		return Vector2(float(r[0]), float(r[1]))

	## A color, written [hue, saturation, brightness].
	func _hsv(k: String) -> Color:
		var c: Array = said(k)
		return Color.from_hsv(float(c[0]), float(c[1]), float(c[2]))

	func build(_dice: RandomNumberGenerator, _terrain: Terrain) -> void:
		pass

	func step(_f: AudioFeatures, _dt: float, _life: float) -> void:
		pass

	func shot() -> Shot:
		return Shot.new()

	## The place on the land it draws the camera to; not finite for none.
	func focus() -> Vector3:
		return Vector3.INF

	## How far apart it stands and how tall, in world units; 0 where that says nothing.
	func gap() -> float:
		return 0.0

	func tall() -> float:
		return 0.0


## Haze pooled in the low ground, clearing off the ridges, and a broken cloud layer high over the peaks: soft puffs that face the
## camera and drift, over the land and what stands on it.
class Mist:
	extends Thing

	const ROWS := {
		"tries": {"label": "Mist", "type": "whole", "default": 170,
			"blurb": "How many places it may pool; only the low ones hold any."},
		"clouds": {"label": "Clouds", "type": "list", "default": [26, 40],
			"blurb": "How many puffs the cloud layer has, a range drawn between; [0, 0] for a clear sky."},
		"color": {"label": "Color", "type": "list", "default": [0.611111, 0.15, 0.8],
			"blurb": "What color it is in a fair light, [hue, saturation, brightness] from 0 to 1."},
	}

	var _low := Bank.new()
	var _high := Bank.new()
	var _color := Color.WHITE

	## Puffs that drift as one bank: where each is, how large, how thick and its place in the drift.
	class Bank:
		extends RefCounted
		var at := PackedVector3Array()
		var radius := PackedFloat32Array()
		var thick := PackedFloat32Array()
		var phase := PackedFloat32Array()

		func add(p: Vector3, r: float, alpha: float, turn: float) -> void:
			at.append(p)
			radius.append(r)
			thick.append(alpha)
			phase.append(turn)

	func rows() -> Dictionary:
		return ROWS

	func build(dice: RandomNumberGenerator, terrain: Terrain) -> void:
		var half := terrain.half
		_color = _hsv("color")
		for _i in int(amount("tries")):
			var wx := dice.randf_range(-half * 0.98, half * 0.98)
			var wz := dice.randf_range(-half * 0.98, half * 0.98)
			var ground := terrain.height_at(wx, wz)
			if ground < dice.randf_range(0.14, 0.38):
				var y := ground * terrain.relief + dice.randf_range(0.02, 0.16)
				var r := dice.randf_range(0.35, 0.85)
				var thick := dice.randf_range(0.035, 0.10)
				_low.add(Vector3(wx, y, wz), r, thick, dice.randf() * TAU)
		# The clouds spread wider than the land, so they fill the sky as the camera circles.
		var sky := terrain.relief * 0.5 + dice.randf_range(0.9, 1.7)
		var many := span("clouds")
		for _i in dice.randi_range(int(many.x), int(many.y)):
			var x := dice.randf_range(-half * 1.6, half * 1.6)
			var y := sky + dice.randf_range(-0.25, 0.5)
			var z := dice.randf_range(-half * 1.6, half * 1.6)
			var r := dice.randf_range(0.7, 1.5)
			var thick := dice.randf_range(0.05, 0.12)
			_high.add(Vector3(x, y, z), r, thick, dice.randf() * TAU)

	func shot() -> Shot:
		var out := MistShot.new()
		out.low = _low
		out.high = _high
		out.color = _color
		return out


class MistShot:
	extends Shot
	var low: Mist.Bank
	var high: Mist.Bank
	var color := Color.WHITE

	func over(frame: Frame, batch: TriBatch) -> void:
		batch.mark_run(true, frame.puff)
		var b := clampf(0.55 + 0.5 * frame.lit, 0.4, 1.1)
		_lay(frame, batch, high, Color(color.r * b, color.g * b, color.b * b), 0.12)
		_lay(frame, batch, low, Color(color.r * b * 0.95, color.g * b * 0.95, color.b * b), 0.06)

	## One bank, far to near, each puff swaying [param drift] about its place.
	func _lay(frame: Frame, batch: TriBatch, bank: Mist.Bank, tint: Color, drift: float) -> void:
		var lens := frame.lens
		var keys := PackedInt64Array()
		var mid := PackedVector2Array()
		var wide := PackedFloat32Array()
		var which := PackedInt32Array()
		for i in bank.at.size():
			var turn := bank.phase[i]
			var p := bank.at[i] + Vector3(sin(frame.life * 0.08 + turn) * drift, 0.0, cos(frame.life * 0.06 + turn) * drift)
			var o := lens.project(p)
			if o.z <= lens.near:
				continue
			var e := lens.project(p + frame.right * bank.radius[i])
			var c := Vector2(o.x, o.y) * frame.u
			var r := (Vector2(e.x, e.y) * frame.u - c).length()
			if r < 1.5:
				continue
			keys.append(Terrain.FaceList.key(o.z, which.size()))
			mid.append(c)
			wide.append(r)
			which.append(i)
		keys.sort()
		var uvs := PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)])
		for key in keys:
			var k := Terrain.FaceList.place(key)
			var c := mid[k]
			var r := wide[k]
			var col := Color(tint.r, tint.g, tint.b, clampf(bank.thick[which[k]], 0.0, 0.5))
			batch.quad_textured(
				PackedVector2Array([c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(r, r), c + Vector2(-r, r)]),
				PackedColorArray([col, col, col, col]), uvs)


## A city of plumb blocks on a square plan. Development ([Swarm]) creeps out from a few low cells along the ridges of a hidden
## field, so the plan branches and leaves gaps, and where it has grown a block rises: built low and reaching its tall potential as
## its quarter thickens, its height played by the band of the spectrum its ground stands at. Growth bursts as the scene opens and
## slows to a crawl.
##
## Blocks stand plumb whatever the ground does (a lean after a fractal ground's normal reads as a city falling over), each base
## sunk so the land hides it. What keeps the plan from being one lattice is each block's heading: a ruling grid, a quarter on
## its own, plots a degree or two off true.
class Blocks:
	extends Thing

	const ROWS := {
		"plots": {"label": "Plots", "type": "whole", "default": 30,
			"blurb": "How many plots to a side of the plan; fewer makes bigger blocks in a smaller town."},
		"arms": {"label": "Arms", "type": "list", "default": [1.6, 2.4],
			"blurb": "How fine the ridges are that it builds along, a range drawn between: high for thin ribbons, low for a sprawl."},
		"band": {"label": "Arm edge", "type": "list", "default": [0.46, 0.64],
			"blurb": "How high on a ridge building comes easily: [where it begins to, where it fully does]."},
		"penalty": {"label": "Off the arms", "type": "number", "min": 0.0, "max": 3.0, "default": 0.9,
			"blurb": "How much harder it is to build between the arms."},
		"seeds": {"label": "Seeds", "type": "list", "default": [1, 2],
			"blurb": "How many places it grows out from, a range drawn between."},
		"adrift": {"label": "Adrift", "type": "fraction", "default": 0.1,
			"blurb": "How many of the blocks float a little off the ground."},
		"steep": {"label": "Skyline", "type": "number", "min": 0.2, "max": 12.0, "default": 3.2,
			"blurb": "How rare the tall blocks are: near 1 an even mass, 4 and more a few towers over a low town."},
		"low": {"label": "Lowest", "type": "number", "min": 0.0, "max": 6.0, "default": 0.9,
			"blurb": "How tall the lowest block may grow."},
		"rise": {"label": "Rise", "type": "number", "min": 0.0, "max": 10.0, "default": 2.5,
			"blurb": "How much taller the tallest may."},
		"broad": {"label": "Broad", "type": "number", "min": 0.0, "max": 4.0, "default": 1.0,
			"blurb": "How much broader a tall block stands than a low one."},
		"born_tall": {"label": "Born tall", "type": "fraction", "default": 0.05,
			"blurb": "How many of the blocks are towers from the start."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.1,
			"blurb": "The color of its edge, 0 to 1 around the wheel."},
		"hue_built": {"label": "Hue downtown", "type": "signed", "default": 0.0,
			"blurb": "How far round the wheel the thickest quarters stand from that."},
		"hue_up": {"label": "Hue uphill", "type": "signed", "default": 0.0,
			"blurb": "How far round the wheel the highest ground turns it."},
		"sat": {"label": "Saturation", "type": "fraction", "default": 0.4,
			"blurb": "How colored the blocks are; near 0 is concrete."},
		"val": {"label": "Brightness", "type": "number", "min": 0.0, "max": 2.0, "default": 1.0,
			"blurb": "How bright they are in a full light."},
	}

	var side := 30                          # plots to a side
	var half := 3.0
	# by plot, row by row
	var adrift := PackedFloat32Array()      # how far it floats off the ground, 0 for most
	var foot := PackedFloat32Array()        # its footprint's scale
	var potential := PackedFloat32Array()   # how tall it may grow
	var tower := PackedFloat32Array()       # how much of a tower it is from the start, 0 for most
	var sway := PackedFloat32Array()        # its place in the slow rearranging of the skyline
	var heading := PackedFloat32Array()     # which way its footprint faces, in radians
	var hue := 0.1
	var hue_built := 0.0
	var hue_up := 0.0
	var sat := 0.4
	var val := 1.0

	var _need := PackedFloat32Array()       # how developed a plot must be before it is built on
	var _built := PackedFloat32Array()      # how much of its height stands, 0..1
	var _growth: Swarm
	var _cores: Array[Vector2i] = []        # the cells it grows out from, kept alive
	var _maturity := 0.0                    # 0..1 over the scene: plots need less, and the tall blocks reach their height

	func rows() -> Dictionary:
		return ROWS

	func gap() -> float:
		return 2.0 * half / float(side - 1)

	## The world place of plot [param k] along either side.
	func place(k: int) -> float:
		return (float(k) / float(side - 1) - 0.5) * 2.0 * half

	func build(dice: RandomNumberGenerator, terrain: Terrain) -> void:
		side = maxi(2, int(amount("plots")))
		half = terrain.half
		hue = amount("hue")
		hue_built = amount("hue_built")
		hue_up = amount("hue_up")
		sat = amount("sat")
		val = amount("val")
		_growth = Swarm.new(side, side, Swarm.GROW, dice, 0)
		var seeds := span("seeds")
		for _k in dice.randi_range(int(seeds.x), int(seeds.y)):
			# Each in a valley, where building is easy: the lowest of a few cells near the middle.
			var best := Vector2i(side >> 1, side >> 1)
			var lowest := 1e9
			for _t in 10:
				var cx := dice.randi_range(int(side * 0.28), int(side * 0.72))
				var cy := dice.randi_range(int(side * 0.28), int(side * 0.72))
				var ground := terrain.height_at(place(cx), place(cy))
				if ground < lowest:
					lowest = ground
					best = Vector2i(cx, cy)
			_cores.append(best)
			_growth.inject(best.x, best.y, 1.0)
		_plan(dice, terrain)
		var plots := side * side
		var float_share := amount("adrift")
		adrift.resize(plots)
		for i in plots:
			adrift[i] = dice.randf_range(0.10, 0.30) if dice.randf() < float_share else 0.0

	## Each plot of the plan: what it takes to be built on, and what may stand there.
	func _plan(dice: RandomNumberGenerator, terrain: Terrain) -> void:
		var plots := side * side
		_need.resize(plots)
		_built.resize(plots)
		foot.resize(plots)
		potential.resize(plots)
		tower.resize(plots)
		sway.resize(plots)
		heading.resize(plots)
		var arms := span("arms")
		var band := span("band")
		var penalty := amount("penalty")
		var steep := amount("steep")
		var low := amount("low")
		var rise := amount("rise")
		var broad := amount("broad")
		var born_tall := amount("born_tall")
		# A square repeats every quarter turn, so the second grid is turned by well inside one.
		var grid_a := dice.randf() * TAU
		var grid_b := grid_a + dice.randf_range(0.30, 1.10)
		var slop := dice.randf_range(0.012, 0.045)
		# Which grid a plot is on is smooth over the plan, so the second is a quarter of the city and not salt and pepper.
		var wave := Vector2(dice.randf_range(1.2, 3.0), dice.randf_range(1.2, 3.0))
		var turn := Vector2(dice.randf() * TAU, dice.randf() * TAU)
		var edge := dice.randf_range(0.35, 1.15)
		var ridges := Field.make("ridged", dice.randi(), dice.randf_range(arms.x, arms.y), 3)
		for cy in side:
			for cx in side:
				var i := cy * side + cx
				var p := Vector2(float(cx) / float(side - 1) - 0.5, float(cy) / float(side - 1) - 0.5) * 2.0
				var up := clampf(terrain.height_at(place(cx), place(cy)), 0.0, 1.0)
				# Low ground on an arm is built on first. Between the arms and up the hills takes far more, but is never
				# barred: a bar leaves a rugged map with no city.
				_need[i] = 0.05 + 0.2 * up + (1.0 - smoothstep(band.x, band.y, ridges.at(p))) * penalty \
					+ dice.randf_range(-0.03, 0.05)
				_built[i] = 0.0
				var big := pow(dice.randf(), steep)
				foot[i] = 0.5 + broad * big
				potential[i] = low + rise * big + dice.randf_range(-0.1, 0.3)
				tower[i] = dice.randf_range(0.55, 1.0) if dice.randf() < born_tall else 0.0
				sway[i] = dice.randf() * TAU
				var quarter := sin(p.x * wave.x + turn.x) + sin(p.y * wave.y + turn.y)
				heading[i] = (grid_b if quarter > edge else grid_a) + dice.randf_range(-slop, slop)

	func step(f: AudioFeatures, dt: float, life: float) -> void:
		var burst := 1.0 + 3.5 * exp(-life * 0.7)
		var drive := (1.0 + 1.1 * Nonlinear.apply("spike", clampf(0.7 * f.energy + f.beat, 0.0, 1.0), 2.0)) \
			* (0.7 + 0.3 * burst)
		for core in _cores:
			_growth.inject(core.x, core.y, 1.0)
		_growth.step(drive, dt, 0.015)
		_maturity = minf(1.0, _maturity + dt * 0.05 * burst)
		var rise := dt * 0.35 * burst
		for i in _built.size():
			var need := maxf(0.04, _need[i] - _maturity * 0.1)
			_built[i] = move_toward(_built[i],
				clampf((_growth.f[i] - need) / maxf(0.05, 1.0 - need), 0.0, 1.0), rise)

	func shot() -> Shot:
		var out := BlocksShot.new()
		out.city = self
		out.developed = _growth.f.duplicate()
		out.built = _built.duplicate()
		out.maturity = _maturity
		return out


## One block as a frame has it: its box, its color, and how far it reaches along the light, what its own faces are lifted clear of
## its own shadow by.
class Block:
	extends RefCounted
	var base := Vector3.ZERO
	var bx := Vector3.RIGHT
	var bz := Vector3.BACK
	var w := 0.1
	var h := 1.0
	var hue := 0.0
	var lit := 1.0
	var own := 0.0


class BlocksShot:
	extends Shot
	var city: Blocks
	var developed := PackedFloat32Array()
	var built := PackedFloat32Array()
	var maturity := 0.0
	var _blocks: Array[Block] = []

	func reach() -> float:
		return 3.0

	func cells() -> int:
		return 220

	func cast(frame: Frame, shadow: ShadowField) -> void:
		var terrain := frame.terrain
		var f := frame.f
		var side := city.side
		var w := terrain.half / float(side) * 0.62
		var loud := 0.42 + 0.4 * (0.5 + 0.3 * f.energy)
		var sunk := 0.35 * terrain.relief + 0.14
		for cy in side:
			for cx in side:
				var i := cy * side + cx
				if built[i] < 0.02:
					continue
				var x := city.place(cx)
				var z := city.place(cy)
				var ground := terrain.height_at(x, z)
				var dev := developed[i]
				var react := f.sample(clampf(ground + 0.5, 0.0, 1.0))
				var sway := 0.85 + 0.28 * sin(frame.life * 0.12 + city.sway[i])
				# A quarter past critical mass is where the tall blocks reach their height.
				var mass := clampf(dev * lerpf(0.28, 1.0, maturity), 0.0, 1.0)
				var grown := clampf(maxf(Nonlinear.apply("spike", mass, 2.4), city.tower[i]), 0.0, 1.0)
				var b := Block.new()
				b.h = built[i] * lerpf(0.5, city.potential[i], grown) * (loud + 0.5 * react) * sway + sunk
				b.w = w * city.foot[i]
				b.base = Vector3(x, ground * terrain.relief + city.adrift[i] - sunk, z)
				b.bx = Vector3(cos(city.heading[i]), 0.0, sin(city.heading[i]))
				b.bz = Vector3(-b.bx.z, 0.0, b.bx.x)
				b.hue = fposmod(city.hue + city.hue_up * ground + city.hue_built * dev, 1.0)
				b.lit = clampf(0.18 + 0.5 * dev + 0.5 * react + 0.6 * frame.glow, 0.05, 1.2) * frame.lit \
					* (0.35 + 0.65 * terrain.shadow_at(x, z))
				b.own = shadow.add_box(b.base, Vector3.UP, b.bx, b.bz, b.w, b.h)
				_blocks.append(b)

	func emit(frame: Frame, faces: Terrain.FaceList, shadow: ShadowField) -> void:
		for b in _blocks:
			_box(frame, faces, shadow, b)

	# A box's corners: 0 to 3 round its foot, 4 to 7 over them. The faces are its top and its four sides.
	const FACES: Array[int] = [4, 5, 6, 7, 0, 1, 5, 4, 1, 2, 6, 5, 2, 3, 7, 6, 3, 0, 4, 7]

	## The sides of [param b] that face the camera, shaded at each corner.
	func _box(frame: Frame, faces: Terrain.FaceList, shadow: ShadowField, b: Block) -> void:
		var lens := frame.lens
		var top := b.base + Vector3.UP * b.h
		var wx := b.bx * b.w
		var wz := b.bz * b.w
		var corners := PackedVector3Array([
			b.base - wx - wz, b.base + wx - wz, b.base + wx + wz, b.base - wx + wz,
			top - wx - wz, top + wx - wz, top + wx + wz, top - wx + wz])
		var outward := PackedVector3Array([Vector3.UP, -b.bz, b.bx, b.bz, -b.bx])
		var at := PackedVector2Array()
		var deep := PackedFloat32Array()
		for c in corners:
			var o := lens.project(c)
			at.append(Vector2(o.x, o.y) * frame.u)
			deep.append(o.z)
		for s in 5:
			var i0 := FACES[s * 4]
			var i1 := FACES[s * 4 + 1]
			var i2 := FACES[s * 4 + 2]
			var i3 := FACES[s * 4 + 3]
			var normal := outward[s]
			var mid := (corners[i0] + corners[i1] + corners[i2] + corners[i3]) * 0.25
			if normal.dot(lens.eye - mid) <= 0.0:
				continue
			if deep[i0] <= lens.near or deep[i1] <= lens.near or deep[i2] <= lens.near or deep[i3] <= lens.near:
				continue
			if Terrain.quad_area(at[i0], at[i1], at[i2], at[i3]) < 1.0:
				continue
			var shade := b.lit * (0.34 + 0.72 * clampf(normal.dot(frame.to_sun), 0.0, 1.0)) * city.val
			faces.quad(at[i0], at[i1], at[i2], at[i3],
				_corner(frame, shadow, b, corners[i0], deep[i0], shade), _corner(frame, shadow, b, corners[i1], deep[i1], shade),
				_corner(frame, shadow, b, corners[i2], deep[i2], shade), _corner(frame, shadow, b, corners[i3], deep[i3], shade),
				(deep[i0] + deep[i1] + deep[i2] + deep[i3]) * 0.25)

	func _corner(frame: Frame, shadow: ShadowField, b: Block, p: Vector3, depth: float, shade: float) -> Color:
		var c := Color.from_hsv(b.hue, city.sat, clampf(shade * shadow.factor(p, b.own + 0.06), 0.0, 1.0))
		# (a plot below the waterline is in the lake, not on it)
		c = frame.hazed(frame.terrain.submerged(c, p.y), frame.haze_at(depth))
		c.a = frame.reveal
		return c


## Towers on a square plan, each lofted ring by ring from one shared profile: a short series of cosines up its height, every one
## played by a band of the spectrum, stepped into tiers with a lip to each. A tower has its own strengths and turns of them, so
## they are a family; the series is the town's. They rise from the middle outward as the scene opens, and their windows are lit
## where a face is large enough to read.
class Lofts:
	extends Thing

	const ROWS := {
		"lots": {"label": "Lots", "type": "whole", "default": 10,
			"blurb": "How many lots to a side of the plan."},
		"density": {"label": "Density", "type": "fraction", "default": 0.8,
			"blurb": "How many of the lots hold a tower; the rest are plazas and gaps."},
		"downtown": {"label": "Downtown", "type": "signed", "default": 0.2,
			"blurb": "Where the tall ones stand: above 0 in the middle, below it round the edge, near it evenly."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.1,
			"blurb": "The stone's color, 0 to 1 around the wheel."},
		"spread": {"label": "Hue spread", "type": "fraction", "default": 0.05,
			"blurb": "How far round the wheel a tower may stand from that."},
		"sat": {"label": "Saturation", "type": "signed", "default": 0.0,
			"blurb": "How much more colored than plain stone it is; below 0, less."},
		"window": {"label": "Lit windows", "type": "list", "default": [0.107345, 0.621053, 0.95],
			"blurb": "The color of a lit window, [hue, saturation, brightness] from 0 to 1: the only thing there that lights itself."},
	}
	## The cosines of the shared profile, the sides of a tower and the rings up it.
	const MODES := 4
	const SIDES := 6
	const RINGS := 16

	var towers: Array[Tower] = []
	# the profile every tower shares, a cosine each: half waves up the height, how strong, and the band that plays it
	var waves := PackedFloat32Array()
	var strength := PackedFloat32Array()
	var bands := PackedFloat32Array()
	var window := Color.WHITE
	var sat := 0.0

	var _risen := PackedFloat32Array()      # how much of each tower stands, 0..1
	var _maturity := 0.0
	var _gap := 0.0

	func rows() -> Dictionary:
		return ROWS

	func gap() -> float:
		return _gap

	func build(dice: RandomNumberGenerator, terrain: Terrain) -> void:
		var lots := maxi(2, int(amount("lots")))
		var density := amount("density")
		var downtown := amount("downtown")
		var hue := amount("hue")
		var spread := amount("spread")
		sat = amount("sat")
		window = _hsv("window")
		_gap = 2.0 * terrain.half * 0.92 / float(lots - 1)
		for k in MODES:
			waves.append(float(k + 1) * dice.randf_range(1.1, 1.7))
			strength.append(dice.randf_range(0.16, 0.40) / sqrt(float(k + 1)))
			bands.append(clampf(0.12 + 0.72 * float(k) / float(MODES - 1) + dice.randf_range(-0.05, 0.05), 0.0, 1.0))
		for gy in lots:
			for gx in lots:
				var at := Vector2(float(gx) / float(lots - 1) * 2.0 - 1.0, float(gy) / float(lots - 1) * 2.0 - 1.0)
				var x := at.x * terrain.half * 0.92 + dice.randf_range(-0.06, 0.06)
				var z := at.y * terrain.half * 0.92 + dice.randf_range(-0.06, 0.06)
				var out := clampf(at.length() / 1.415 + dice.randf_range(-0.06, 0.06), 0.0, 1.0)
				if dice.randf() > density:
					continue
				var t := Tower.new()
				t.base = Vector3(x, terrain.height_at(x, z) * terrain.relief, z)
				t.band = out
				var bulk := dice.randf_range(0.4, 1.0)
				t.r = terrain.half / float(lots) * (0.40 + 0.7 * bulk)
				t.height = dice.randf_range(1.0, 2.1) * (1.2 - 0.3 * bulk) \
					* clampf(1.0 + downtown * (0.5 - out) * 1.6, 0.35, 2.0)
				for k in MODES:
					t.strength.append(dice.randf_range(0.5, 1.5))
					t.turn.append(dice.randf() * TAU)
				t.taper = dice.randf_range(0.6, 1.4)
				t.body = dice.randf_range(0.12, 0.68)
				t.tiers = dice.randi_range(3, 6)
				t.twist = dice.randf_range(-0.6, 0.6)
				t.hue = fposmod(hue + dice.randf_range(-spread, spread), 1.0)
				t.late = clampf(out * 0.45 + dice.randf_range(0.0, 0.22), 0.0, 0.62)
				towers.append(t)
		_risen.resize(towers.size())

	func step(_f: AudioFeatures, dt: float, life: float) -> void:
		var burst := 1.0 + 3.5 * exp(-life * 0.7)
		_maturity = minf(1.0, _maturity + dt * 0.05 * burst)
		var ease := 1.0 - exp(-3.0 * dt * burst)
		for i in towers.size():
			_risen[i] = lerpf(_risen[i], clampf((_maturity - towers[i].late) / 0.35, 0.0, 1.0), ease)

	func shot() -> Shot:
		var out := LoftsShot.new()
		out.town = self
		out.risen = _risen.duplicate()
		return out


## One tower, built once.
class Tower:
	extends RefCounted
	var base := Vector3.ZERO
	var band := 0.0                         # the band that plays its height: the bass at the middle of the town, the treble at its rim
	var r := 0.3
	var height := 1.5
	var strength := PackedFloat32Array()    # its own of each shared cosine, and how far that is turned
	var turn := PackedFloat32Array()
	var taper := 1.0
	var body := 0.4                         # the share of it that stays a shaft: small for a needle, large for a fat tower with a cap
	var tiers := 4
	var twist := 0.0
	var hue := 0.0
	var late := 0.0                         # how mature the town is before it begins to rise


class LoftsShot:
	extends Shot
	var town: Lofts
	var risen := PackedFloat32Array()
	var _played := PackedFloat32Array()     # how far the frame's music drives each shared cosine
	var _own := PackedFloat32Array()        # how far each tower reaches along the light, 0 for one that casts nothing

	## The height over which a wall brightens from its foot, and how much of the haze it takes.
	const CLIMB := 3.0
	const HAZED := 0.9

	func reach() -> float:
		return 3.5

	func cells() -> int:
		return 220

	func cast(frame: Frame, shadow: ShadowField) -> void:
		for k in Lofts.MODES:
			_played.append(0.4 + 0.95 * _band(frame, town.bands[k]))
		_own.resize(town.towers.size())
		var sunk := _sunk(frame)
		for i in town.towers.size():
			var t := town.towers[i]
			# Only what stands over the ground casts, so the shadow grows with it.
			var stands := clampf(risen[i], 0.0, 1.0) * _height(frame, t) - sunk
			if stands < 0.05:
				continue
			var third := stands / 3.0
			for k in 3:
				shadow.add_box(t.base + Vector3.UP * (float(k) * third), Vector3.UP, Vector3.FORWARD, Vector3.RIGHT,
					t.r * (1.0 - 0.72 * float(k) / 3.0), third, true)
			_own[i] = absf(shadow.light_depth(t.base + Vector3.UP * stands) - shadow.light_depth(t.base)) + t.r * 1.4

	func emit(frame: Frame, faces: Terrain.FaceList, shadow: ShadowField) -> void:
		for i in town.towers.size():
			if risen[i] >= 0.05:
				_loft(frame, faces, shadow, town.towers[i], clampf(risen[i], 0.0, 1.0), _own[i])

	## How deep a tower's foot is sunk in the ground.
	func _sunk(frame: Frame) -> float:
		return 0.3 * frame.terrain.relief + 0.14

	func _height(frame: Frame, t: Tower) -> float:
		return t.height * (0.78 + 0.34 * Nonlinear.apply("spike", _band(frame, t.band), 1.4))

	## The band at [param at] of the spectrum, or in quiet a slow wave that travels across it, so the town is never still.
	func _band(frame: Frame, at: float) -> float:
		var idle := 0.30 + 0.34 * sin(frame.life * 0.4 + at * 8.0)
		return clampf(maxf(frame.f.sample(at), idle * 0.85), 0.0, 1.0)

	## A tower's radius [param up] of its height, 0..1.
	func _radius(t: Tower, up: float) -> float:
		var shaft := 1.0
		if up > t.body:
			shaft = pow(clampf((1.0 - up) / maxf(1e-3, 1.0 - t.body), 0.0, 1.0), t.taper)
		var m := 1.0
		for k in Lofts.MODES:
			m += town.strength[k] * t.strength[k] * _played[k] * cos(town.waves[k] * up * PI + t.turn[k])
		var tier := up * float(t.tiers)
		var back := 1.0 - 0.14 * floorf(tier) / float(t.tiers)
		var lip := 0.17 * exp(-pow((tier - floorf(tier) - 0.9) / 0.07, 2.0))
		return maxf(t.r * 0.02, t.r * shaft * (clampf(m, 0.2, 1.9) * back + lip))

	## Every wall of one tower, ring by ring as high as it has risen, closed to a point. Every wall is drawn: it is a hollow
	## tube, and the far ones fill first.
	func _loft(frame: Frame, faces: Terrain.FaceList, shadow: ShadowField, t: Tower, g: float, own: float) -> void:
		var lens := frame.lens
		var band := _band(frame, t.band)
		var height := _height(frame, t)
		var lit := frame.lit * (0.42 + 0.58 * frame.terrain.shadow_at(t.base.x, t.base.z))
		var base := t.base - Vector3.UP * _sunk(frame)
		var rings := ceili(g * float(Lofts.RINGS))
		if rings < 1:
			return
		var sides := Lofts.SIDES
		var ring := PackedVector3Array()
		var ups := PackedFloat32Array()
		for l in rings + 1:
			var up := minf(float(l) / float(Lofts.RINGS), g)
			var r := _radius(t, up)
			var turned := t.twist * up * TAU * 0.15
			var c := base + Vector3.UP * (up * height)
			for s in sides:
				var a := turned + float(s) / float(sides) * TAU
				ring.append(c + Vector3.FORWARD * (cos(a) * r) + Vector3.RIGHT * (sin(a) * r))
			ups.append(up)
		var tip := base + Vector3.UP * (g * height + t.r * 0.05)
		for s in sides:
			ring.append(tip)
		ups.append(g)
		var at := PackedVector2Array()
		var deep := PackedFloat32Array()
		var tones := PackedFloat32Array()       # each corner's own light: how far up it stands, and what shades it
		for p in ring:
			var o := lens.project(p)
			at.append(Vector2(o.x, o.y) * frame.u)
			deep.append(o.z)
			tones.append((0.62 + 0.44 * clampf((p.y - base.y) / CLIMB, 0.0, 1.0)) * shadow.factor(p, own + 0.06))
		for l in range(1, ups.size()):
			var up := ups[l]
			var col := Color.from_hsv(fposmod(t.hue + 0.05 * up, 1.0),
				clampf(0.42 + town.sat + 0.14 * sin((t.hue + up) * 12.0) + 0.1 * band, 0.12, 0.78),
				clampf((0.66 + 0.5 * band + 0.5 * frame.glow) * lit, 0.28, 1.5))
			# Windows are on the body, never on the roof or the tip.
			var walled := up < 0.78 and l < ups.size() - 1
			for s in sides:
				var i0 := (l - 1) * sides + s
				var i1 := (l - 1) * sides + (s + 1) % sides
				var i2 := l * sides + (s + 1) % sides
				var i3 := l * sides + s
				var normal := (ring[i3] - ring[i0]).cross(ring[i1] - ring[i0])
				if normal.length_squared() < 1e-12:
					continue
				if deep[i0] <= lens.near or deep[i1] <= lens.near or deep[i2] <= lens.near or deep[i3] <= lens.near:
					continue
				var area := Terrain.quad_area(at[i0], at[i1], at[i2], at[i3])
				if area < 0.5:
					continue
				var shade := 0.40 + 0.66 * clampf(normal.normalized().dot(frame.to_sun), 0.0, 1.0)
				var depth := (deep[i0] + deep[i1] + deep[i2] + deep[i3]) * 0.25
				faces.quad(at[i0], at[i1], at[i2], at[i3],
					_wall(frame, col, shade * tones[i0], deep[i0]), _wall(frame, col, shade * tones[i1], deep[i1]),
					_wall(frame, col, shade * tones[i2], deep[i2]), _wall(frame, col, shade * tones[i3], deep[i3]), depth)
				if walled and area > 60.0:
					var mid := (ring[i0] + ring[i1] + ring[i2] + ring[i3]) * 0.25
					if normal.dot(lens.eye - mid) > 0.0:
						_windows(frame, faces, at[i0], at[i1], at[i2], at[i3], depth, col, band,
							float(l) * 3.31 + float(s) * 1.73 + t.hue * 40.0)

	func _wall(frame: Frame, col: Color, k: float, depth: float) -> Color:
		var c := frame.hazed(Color(col.r * k, col.g * k, col.b * k, 1.0), frame.haze_at(depth) * HAZED)
		c.a = frame.reveal
		return c

	## Two arched windows in a wall, just before it: a pale stone frame round a dark pane, or a lit one in a few. [param lot] is
	## the wall's own number, so a window that is lit stays lit.
	func _windows(frame: Frame, faces: Terrain.FaceList, a: Vector2, b: Vector2, c: Vector2, d: Vector2, depth: float,
			wall: Color, band: float, lot: float) -> void:
		var stone := Color(clampf(wall.r * 1.5 + 0.06, 0.0, 1.0), clampf(wall.g * 1.5 + 0.05, 0.0, 1.0),
			clampf(wall.b * 1.4 + 0.05, 0.0, 1.0), frame.reveal)
		for k in 2:
			var mid := 0.30 + 0.40 * float(k)
			var pane := Color(wall.r * 0.14, wall.g * 0.12, wall.b * 0.18, frame.reveal)
			if fposmod(sin((lot + float(k) * 5.7) * 12.9898) * 43758.5453, 1.0) > 0.78:
				pane = Color(town.window.r, clampf(town.window.g + 0.2 * band, 0.0, 1.0), town.window.b, frame.reveal)
			faces.flat(_arch(a, b, c, d, mid, 0.16, 0.16, 0.60, 0.90), stone, depth - 0.006)
			faces.flat(_arch(a, b, c, d, mid, 0.13, 0.22, 0.58, 0.82), pane, depth - 0.010)

	## An arched outline on the wall a-b-c-d, [param mid] across it and [param wide] to either side: from [param low] up to its
	## shoulders and its point.
	static func _arch(a: Vector2, b: Vector2, c: Vector2, d: Vector2, mid: float, wide: float, low: float, shoulder: float,
			point: float) -> PackedVector2Array:
		return PackedVector2Array([
			_on(a, b, c, d, mid - wide, low), _on(a, b, c, d, mid + wide, low), _on(a, b, c, d, mid + wide, shoulder),
			_on(a, b, c, d, mid, point), _on(a, b, c, d, mid - wide, shoulder)])

	static func _on(a: Vector2, b: Vector2, c: Vector2, d: Vector2, across: float, up: float) -> Vector2:
		return a.lerp(b, across).lerp(d.lerp(c, across), up)

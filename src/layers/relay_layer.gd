extends Layer.Base

## relay - a network hung in depth, sheet behind sheet, lit only where it fires: every link is always there, and one is bright
## while the cells at both its ends are ([Relay], whose word says who fires; [constant Layer.REGISTRY] names it by path).
##
## The eye stands close and to one side, near enough that the first sheet runs out of the frame and the last recedes. IT NEVER
## CROSSES THE MIDDLE, where the sheets would stand one on another and the depth be lost: its angles are told, all on one side,
## and a change in the music turns it slowly from one to the next.
##
## Firing is light, never size. What is still keeps a little of its hue on the dark; what fires burns toward white, and on a beat
## packets set out along the links.
##
## A frame is built away from the main thread ([FrameForge]), far first: a link is cut into parts, so that it goes behind the
## cells it passes behind.
##
## The network is drawn from the scene's own dice as the layer is made; the rest may be told after (`tell`), and draws nothing.
##
## Test: tests/layers/relay_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"glows_by": {"label": "Glows by", "type": "data", "moves": true,
		"default": {"mix": [{"signal": "energy", "times": 0.35}, {"signal": "beat", "times": 0.7}], "min": 0.0, "max": 1.0},
		"blurb": "What lights it."},
	"strikes": {"label": "Strikes", "type": "data", "moves": true, "default": {"signal": "beat"},
		"blurb": "What strikes it: each time it rises past `strikes_at`."},
	"strikes_at": {"label": "Strikes at", "type": "number", "default": 0.55, "blurb": "How loud a strike is."},
	"turns_on": {"label": "Turns on", "type": "data", "moves": true, "default": {"signal": "movement"},
		"blurb": "What turns the eye, past its mark."},
	"sheets": {"label": "Sheets", "type": "whole", "min": 2, "max": 12, "default": 4,
		"blurb": "How many sheets hang one behind another."},
	"rows": {"label": "Rows", "type": "whole", "min": 2, "max": 16, "default": 6,
		"blurb": "How many rows of cells a whole sheet has."},
	"columns": {"label": "Columns", "type": "whole", "min": 2, "max": 16, "default": 6,
		"blurb": "How many columns."},
	"taper": {"label": "Taper", "type": "list", "default": [1.0],
		"blurb": "How much of a whole sheet's rows and columns each has, from the first sheet to the last: one share for all, or several, the sheets between going from each to the next."},
	"strays": {"label": "Strays", "type": "fraction", "default": 0.1,
		"blurb": "How far a cell stands off its place, in shares of the room between two."},
	"apart": {"label": "Apart", "type": "number", "min": 0.05, "max": 5.0, "default": 0.8,
		"blurb": "How far apart the sheets hang, in half widths of one."},
	"links": {"label": "Links", "type": "whole", "min": 1, "max": 12, "default": 3,
		"blurb": "How many cells of the next sheet each is linked to, at most: fewer in a large network, down to two."},
	"among": {"label": "Drawn among", "type": "whole", "min": 1, "max": 64, "default": 6,
		"blurb": "How many cells each link is drawn among, the nearest taken: the more, the straighter back it runs."},
	"even": {"label": "Weights", "type": "number", "min": 0.1, "max": 6.0, "default": 1.4,
		"blurb": "How the links' weights fall: 1 is even, more leaves most of them weak."},
	"against": {"label": "Holding back", "type": "fraction", "default": 0.25,
		"blurb": "How many of the links hold back, drawn in a hue of their own."},
	"routes": {"label": "Routes", "type": "list", "default": [10, 24],
		"blurb": "How many routes are laid for packets to walk: the least and the most."},
	"sparsity": {"label": "Sparsity", "type": "fraction", "default": 0.5,
		"blurb": "How many cells stay still under an ordinary passage."},
	"attack": {"label": "Attack", "type": "number", "min": 0.1, "max": 60.0, "default": 6.0,
		"blurb": "How quickly cells come up, a second."},
	"decay": {"label": "Decay", "type": "number", "min": 0.05, "max": 60.0, "default": 1.2,
		"blurb": "How quickly they go down."},
	"passes": {"label": "Passes on", "type": "list", "default": [0.72, 0.92],
		"blurb": "How much of what a sheet fires the next takes on: the least and the most."},
	"by_band": {"label": "By the spectrum", "type": "number", "min": 0.0, "max": 4.0, "default": 0.8,
		"blurb": "How much the spectrum drives the first sheet, each cell by the part of it over its own place."},
	"by_pitch": {"label": "By the harmony", "type": "number", "min": 0.0, "max": 4.0, "default": 0.8,
		"blurb": "How much the harmony decides who fires."},
	"leak": {"label": "Leak", "type": "fraction", "default": 0.1,
		"blurb": "How much a still cell fires all the same."},
	"remembers": {"label": "Remembers", "type": "seconds", "min": 1.0, "max": 600.0, "default": 25.0,
		"blurb": "How long a stretch of the music the level is judged against."},
	"packets": {"label": "Packets", "type": "whole", "min": 0, "max": 20, "default": 2,
		"blurb": "How many packets a beat sends out."},
	"beats": {"label": "Beats a sheet", "type": "number", "min": 0.1, "max": 16.0, "default": 1.0,
		"blurb": "How many beats a packet takes from one sheet to the next."},
	"parts": {"label": "Parts", "type": "whole", "min": 1, "max": 12, "default": 4,
		"blurb": "How many parts a link is cut into, each sorted by its own depth."},
	"mood": {"label": "Mood", "type": "data", "default": null,
		"blurb": "The scene's mood (a Scheme): the sheets go from its hue to its accent, and the links that hold back stand opposed."},
	"cell_size": {"label": "Cell size", "type": "fraction", "default": 0.1,
		"blurb": "How large a cell's disc is, in shares of the room between two."},
	"cell_sides": {"label": "Cell sides", "type": "whole", "min": 3, "max": 24, "default": 8,
		"blurb": "How many sides the disc has."},
	"link_width": {"label": "Link width", "type": "number", "min": 0.3, "max": 12.0, "default": 1.4,
		"blurb": "How wide a link is drawn, in pixels."},
	"dark": {"label": "Still light", "type": "fraction", "default": 0.12,
		"blurb": "How bright what is still is."},
	"faint": {"label": "Still links", "type": "fraction", "default": 0.2,
		"blurb": "How solid a still link is."},
	"still_sat": {"label": "Still color", "type": "fraction", "default": 0.45,
		"blurb": "How much of the mood's color what is still keeps."},
	"bleach": {"label": "Bleach", "type": "fraction", "default": 0.85,
		"blurb": "How near white what fires outright burns."},
	"link_gamma": {"label": "Link onset", "type": "number", "min": 0.1, "max": 8.0, "default": 1.7,
		"blurb": "How hard its ends must fire before a link lights: more holds most of them down."},
	"cell_gamma": {"label": "Cell onset", "type": "number", "min": 0.1, "max": 8.0, "default": 1.9,
		"blurb": "How hard a cell must fire before it lights."},
	"yaws": {"label": "Angles", "type": "list", "default": [0.65],
		"blurb": "The angles the eye stands at to one side, in radians, in turn."},
	"turn": {"label": "Turns", "type": "list", "default": [0.45, 24.0],
		"blurb": "How great a change in the music turns it to the next, and how many seconds it stays at the least."},
	"eases": {"label": "Eases", "type": "number", "min": 0.001, "max": 10.0, "default": 0.1,
		"blurb": "How quickly it goes there: 0.1 takes half a minute."},
	"sways": {"label": "Sways", "type": "list", "default": [0.07, 0.02, 0.0],
		"blurb": "How far it sways about its angle, in radians, how many times a second, and where in a sway it begins."},
	"distance": {"label": "Distance", "type": "list", "default": [1.7, 0.15],
		"blurb": "How far off the eye stands, where the network reaches 1 from its middle, and how much nearer it comes over its first forty seconds."},
	"pitch": {"label": "Pitch", "type": "number", "min": -1.5, "max": 1.5, "default": 0.1,
		"blurb": "How far over the middle it stands, in radians."},
	"fov": {"label": "Field of view", "type": "number", "min": 20.0, "max": 100.0, "default": 55.0,
		"blurb": "How wide the lens is, in degrees."},
}

## The parts of links a frame is kept to, by giving each cell fewer of them, though never fewer than two: a network of many cells
## goes over it.
const PARTS_MOST := 2600
## The seconds from one sending to the next at the least.
const SENDS_APART := 0.12
## The seconds the eye takes to come as near as it does, and how near that may be.
const COMES_IN := 40.0
const NEAREST := 0.9

## The music's key as Vector2(hue, how tonal), which every hue leans toward: a declaration's `live`.
var tonal := Vector2.ZERO

var _net := Relay.new()
var _clock := SimClock.new(45.0, 3)
var _build := Build.new()                 # what every frame's build takes as it is
var _cell := 1.0                          # the room between two cells, as the network stands
var _lens := Lens3D.new()
var _forge := FrameForge.new()

var _packets := 2
var _beats := 1.0
var _yaws := PackedFloat64Array()
var _turn := Vector2.ZERO
var _eases := 0.1
var _sways := Vector2.ZERO
var _distance := Vector2.ONE
var _pitch := 0.1

var _yaw := 0.0
var _yaw_to := 0.0
var _next_yaw := 1
var _sway := 0.0
var _turned := 0.0                        # when it last turned, and packets last set out
var _sent := -10.0
var _glow := 0.0


## What it hears ([method Layer.Base.listen]).
var _glows_by: Layer.Heard
var _strikes: Layer.Heard
var _turns_on: Layer.Heard
var _strikes_at := 0.55


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	var state := seed_rng.state
	super(seed_rng, c)
	seed_rng.state = state
	t = 0.0
	_hang(seed_rng)
	_settle(cfg)


## More settings, after its making: the network stays as it was drawn.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle(more)


func _hang(dice: RandomNumberGenerator) -> void:
	var sheets := maxi(2, int(num("sheets", 4)))
	var rows := int(num("rows", 6))
	var columns := int(num("columns", 6))
	var taper: Array = cfg.get("taper", [1.0])
	var patch := 2.0 / float(columns)
	for s in sheets:
		var share := _share(taper, float(s) / float(sheets - 1))
		_net.sheet(dice, maxi(2, roundi(float(rows) * share)), maxi(2, roundi(float(columns) * share)),
			Vector2(1.0, float(rows) / float(columns)), (float(sheets - 1) * 0.5 - float(s)) * num("apart", 0.8),
				num("strays", 0.1), patch)
	_cell = patch * _net.fit()
	var parts := maxi(1, int(num("parts", 4)))
	var leave := _net.places.size() - _net.count[sheets - 1]
	var most := int(num("links", 3))
	_net.link(dice, clampi(PARTS_MOST / maxi(1, leave * parts), mini(2, most), most), maxi(1, int(num("among", 6))),
		num("even", 1.4), num("against", 0.25))
	var attack := num("attack", 6.0)
	var decay := num("decay", 1.2)
	var passes: Array = cfg.get("passes", [0.72, 0.92])
	_net.gate(dice, num("sparsity", 0.5), attack, decay, Vector2(float(passes[0]), float(passes[1])))
	# What a cell fires is quicker up than its gate: one says whether it is on in this passage, the other whether it fires now.
	_net.rise = 1.0 - exp(-attack * 1.5 * _clock.dt)
	_net.fall = 1.0 - exp(-decay * _clock.dt)
	var routes: Array = cfg.get("routes", [10, 24])
	_net.route(dice, dice.randi_range(int(routes[0]), int(routes[1])))
	_build.parts = parts
	_build.places = _net.places
	_build.link_from = _net.link_from
	_build.link_to = _net.link_to
	for w in _net.weight:
		_build.heavy.append(minf(absf(w), 1.0))


## How much of a whole sheet one at [param along] of the way from the first to the last has.
static func _share(taper: Array, along: float) -> float:
	var at := along * float(taper.size() - 1)
	var i := mini(int(at), maxi(0, taper.size() - 2))
	return lerpf(float(taper[i]), float(taper[mini(i + 1, taper.size() - 1)]), at - float(i))


func _settle(told: Dictionary) -> void:
	_glows_by = listen("glows_by")
	_strikes = listen("strikes")
	_turns_on = listen("turns_on")
	_strikes_at = num("strikes_at", 0.55)
	_net.by_band = num("by_band", 0.8)
	_net.by_pitch = num("by_pitch", 0.8)
	_net.leak = num("leak", 0.1)
	_net.remembers = num("remembers", 25.0)
	_packets = int(num("packets", 2))
	_beats = num("beats", 1.0)
	_build.sides = maxi(3, int(num("cell_sides", 8)))
	_build.size = num("cell_size", 0.1) * _cell
	_build.link_width = num("link_width", 1.4)
	_build.dark = num("dark", 0.12)
	_build.faint = num("faint", 0.2)
	_build.still_sat = num("still_sat", 0.45)
	_build.bleach = num("bleach", 0.85)
	_build.link_gamma = num("link_gamma", 1.7)
	_build.cell_gamma = num("cell_gamma", 1.9)
	_turn = _two(cfg.get("turn", [0.45, 24.0]))
	_eases = num("eases", 0.1)
	var sways: Array = cfg.get("sways", [0.07, 0.02, 0.0])
	_sways = Vector2(float(sways[0]), float(sways[1]))
	_distance = _two(cfg.get("distance", [1.7, 0.15]))
	_pitch = num("pitch", 0.1)
	_lens.fov = num("fov", 55.0)
	if told.has("sways"):
		_sway = float(sways[2])
	if told.has("yaws") or _yaws.is_empty():
		_yaws = PackedFloat64Array()
		for yaw: Variant in cfg.get("yaws", [0.65]):
			_yaws.append(float(yaw))
		_yaw = _yaws[0]
		_yaw_to = _yaw
		_next_yaw = 1
	if told.has("mood") or _build.cell_hue.is_empty():
		_color(cfg.get("mood", null) as Scheme)


static func _two(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


## The hues: a sheet's own, each cell's a little off it, and a link's between its two sheets', or opposed where it holds back.
func _color(mood: Scheme) -> void:
	var sheets := _net.first.size()
	var hues := PackedFloat64Array()
	for s in sheets:
		hues.append(mood.hue_at(s, sheets) if mood != null else 0.6)
	var spread := mood.spread * 0.5 if mood != null else 0.02
	_build.sat = mood.sat if mood != null else 0.6
	_build.val = mood.val if mood != null else 0.9
	_build.packet_hue = hues[sheets - 1]
	_build.cell_hue = PackedFloat32Array()
	for i in _net.places.size():
		_build.cell_hue.append(hues[_net.sheet_of[i]] + _net.stray[i] * spread)
	_build.link_hue = PackedFloat32Array()
	for k in _net.link_from.size():
		var s := _net.sheet_of[_net.link_from[k]]
		var on := fposmod(hues[s + 1] - hues[s] + 0.5, 1.0) - 0.5
		var back := mood.opposed(hues[s]) if mood != null else hues[s] + 0.5
		_build.link_hue.append(back if _net.weight[k] < 0.0 else fposmod(hues[s] + on * 0.5, 1.0))


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	hear(f, dt)
	_glow = Nonlinear.flare(_glow, _glows_by.now(), dt, 9.0, 1.6)
	var sends := _strikes.rises(_strikes_at)
	if _packets > 0 and sends and t - _sent > SENDS_APART:
		_sent = t
		_net.launch(_packets, clampf(f.beat_period, 0.2, 1.6) * _beats)
	_stand(dt)
	var tones := signature()
	for _i in _clock.ticks(dt):
		_net.step(f, tones, _clock.dt)
	if scene != null:
		var job := _job(scene.unit())
		_forge.kick(job.run, {}, scene, job)


## Where the eye is now.
func _stand(dt: float) -> void:
	if _turns_on.now() > _turn.x and t - _turned > _turn.y:
		_turned = t
		_yaw_to = _yaws[_next_yaw % _yaws.size()]
		_next_yaw += 1
	_yaw = lerpf(_yaw, _yaw_to, 1.0 - exp(-_eases * dt))
	_sway += dt * _sways.y * TAU
	var off := _distance.x - _distance.y * smoothstep(0.0, 1.0, clampf(t / COMES_IN, 0.0, 1.0))
	var leans := 0.02 * scene.mod.value("tilt") if scene != null else 0.0
	_lens.orbit(Vector3.ZERO, maxf(off, NEAREST), _yaw + _sways.x * sin(_sway), _pitch + leans)


## This frame's build: the settings shared, and what moves copied.
func _job(u: float) -> Build:
	var job := _build.like()
	job.u = u
	job.shown = reveal()
	job.lens = Lens3D.new()
	job.lens.eye = _lens.eye
	job.lens.look = _lens.look
	job.lens.fov = _lens.fov
	job.level = _net.level.duplicate()
	job.tonal = tonal
	job.glow = _glow
	job.packets = _net.marks()
	return job


func draw(ci: CanvasItem, _u: float) -> void:
	_forge.submit(ci)


# ---------------------------------------------------------------------------------
# The build
# ---------------------------------------------------------------------------------

## One frame's triangles, far first, worked out away from the main thread: it reads only its own members. A thing's place in the
## sort says what it is: the parts of the links come first, then the cells, then the packets.
class Build:
	extends RefCounted

	## How far every hue is taken toward the music's key, as far again as the moment is tonal.
	const TONAL := 0.35
	## How lit a link is before its edges are feathered, which costs three times as much.
	const SOFT := 0.30
	## The smallest disc drawn, in pixels.
	const LEAST := 0.35

	# The settings, the same in every build.
	var places := PackedVector3Array()
	var link_from := PackedInt32Array()
	var link_to := PackedInt32Array()
	var heavy := PackedFloat32Array()
	var link_hue := PackedFloat32Array()
	var cell_hue := PackedFloat32Array()
	var packet_hue := 0.0
	var sat := 0.6
	var val := 0.9
	var parts := 4
	var sides := 8
	var size := 0.03
	var link_width := 1.4
	var dark := 0.12
	var faint := 0.2
	var still_sat := 0.45
	var bleach := 0.85
	var link_gamma := 1.7
	var cell_gamma := 1.9

	# This frame's.
	var lens: Lens3D
	var u := 1.0
	var shown := 1.0
	var level := PackedFloat32Array()
	var packets := PackedVector3Array()
	var tonal := Vector2.ZERO
	var glow := 0.0

	var _seen := PackedVector2Array()
	var _deep := PackedFloat32Array()
	var _link_col := PackedColorArray()
	var _link_lit := PackedFloat32Array()
	var _keys := PackedInt64Array()
	var _round := PackedVector2Array()        # a disc of 1 about the middle
	var _tb := TriBatch.new()

	## Another with the same settings.
	func like() -> Build:
		var b := Build.new()
		b.places = places
		b.link_from = link_from
		b.link_to = link_to
		b.heavy = heavy
		b.link_hue = link_hue
		b.cell_hue = cell_hue
		b.packet_hue = packet_hue
		b.sat = sat
		b.val = val
		b.parts = parts
		b.sides = sides
		b.size = size
		b.link_width = link_width
		b.dark = dark
		b.faint = faint
		b.still_sat = still_sat
		b.bleach = bleach
		b.link_gamma = link_gamma
		b.cell_gamma = cell_gamma
		return b

	func run(_snapshot: Dictionary) -> Array:
		if shown < 0.02:
			return []
		lens.prepare()
		for p in places:
			_look(p)
		for p in packets:
			_look(p)
		for k in sides:
			_round.append(Vector2(cos(TAU * float(k) / float(sides)), sin(TAU * float(k) / float(sides))))
		_light_links()
		var links := link_from.size() * parts
		for i in _seen.size():
			if _deep[i] > lens.near:
				_keys.append(Terrain.FaceList.key(_deep[i], links + i))
		_keys.sort()
		for key in _keys:
			var at := Terrain.FaceList.place(key)
			if at < links:
				_put_part(at / parts, at % parts)
			elif at < links + places.size():
				_put_cell(at - links)
			else:
				_put_disc(at - links, 1.7, Color.from_hsv(_leant(packet_hue), sat * 0.25, 1.0, shown))
		return _tb.take_chunks()

	func _look(p: Vector3) -> void:
		var at := lens.project(p)
		_seen.append(Vector2(at.x, at.y) * u)
		_deep.append(at.z)

	## Every link's color, and a place in the sort for each of its parts.
	func _light_links() -> void:
		var n := link_from.size()
		_link_col.resize(n)
		_link_lit.resize(n)
		var full := lerpf(val, 1.0, 0.72 + 0.24 * glow)
		for k in n:
			var a := link_from[k]
			var b := link_to[k]
			if _deep[a] <= lens.near or _deep[b] <= lens.near:
				continue
			# A heavy link lights on a modest pair, a light one wants both ends hot, and either may light whole.
			var lit := pow(minf(level[a], level[b]), link_gamma * (1.6 - 0.8 * heavy[k]))
			_link_lit[k] = lit
			_link_col[k] = Color.from_hsv(_leant(link_hue[k]), _sat_at(lit),
				clampf(dark + maxf(0.0, full - dark) * lit, 0.0, 1.0),
				shown * clampf(faint + (1.0 - faint) * lit, 0.0, 1.0))
			for s in parts:
				_keys.append(Terrain.FaceList.key(lerpf(_deep[a], _deep[b], (float(s) + 0.5) / float(parts)), k * parts + s))

	func _put_part(k: int, s: int) -> void:
		var from := _seen[link_from[k]]
		var to := _seen[link_to[k]]
		_tb.line(from.lerp(to, float(s) / float(parts)), from.lerp(to, float(s + 1) / float(parts)), _link_col[k], link_width,
			_link_lit[k] > SOFT)

	func _put_cell(i: int) -> void:
		var lit := pow(level[i], cell_gamma)
		var still := clampf(dark + 0.06, 0.08, 0.34)
		_put_disc(i, 1.0,
			Color.from_hsv(_leant(cell_hue[i]), _sat_at(lit), clampf(still + maxf(0.0, 1.0 - still) * lit, 0.0, 1.0), shown))

	func _put_disc(i: int, times: float, col: Color) -> void:
		var r := size * times / tan(deg_to_rad(lens.fov) * 0.5) / _deep[i] * u
		if r >= LEAST:
			_tb.poly(Transform2D(0.0, Vector2(r, r), 0.0, _seen[i]) * _round, col)

	## How strong the color of a thing [param lit] so far is: it comes up with the light, then burns off toward white.
	func _sat_at(lit: float) -> float:
		return clampf(sat * (still_sat + (1.0 - still_sat) * minf(lit * 3.0, 1.0)) * (1.0 - bleach * lit), 0.0, 1.0)

	func _leant(h: float) -> float:
		var d := tonal.x - h
		return fposmod(h + (d - roundf(d)) * TONAL * tonal.y, 1.0)

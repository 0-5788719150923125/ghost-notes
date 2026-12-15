extends Layer.Base

## strands - paths that grow along a current: the layer of [Filament]s ([constant Layer.REGISTRY] names it by path).
##
## Each strand starts at a place of its own in a box of the frame, heads the way `aim` says (round about, toward a point, along
## one direction, or where lights draw it), and is revealed along a growth front the music surges. Then, by `life`:
##
##   cycle    it holds full, and pulls back part way or fades out, and grows again: every strand at its own pace, so there are
##            no bands. It may start a few and sprout more (`start`, `every`), and one that grows again may sprout off another.
##   strike   dark until the music is heard. A beat or an onset strikes some, the nearest the point first and the rest after it;
##            each floods in, blazes and dies from its tips inward. A `kept` one stays as a faint channel struck again in place.
##            While the music plays, none waits longer than `gap`; in silence nothing strikes but a stray spark, after music.
##   stand    it grows once and stays, swaying and leaning.
##
## `pulls` are soft lights that draw strands aimed by them, `pushes` dark pools of the opposite hue they recoil from, the nearest
## weighing most; both wander with the spectrum, and a strand turns about its root after them.
##
## A declaration may set `lift` as the show plays (`live`): brightness added to every strand.
##
## Test: tests/layers/strands_unit.gd

const LIVES := ["cycle", "strike", "stand"]
const AIMS := ["round", "point", "along", "pull"]

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"form": {"label": "Form", "type": "text", "default": "root",
		"blurb": "How a strand grows, a form of Filament.FORMS: root (forks and droops), tendril (coils), lightning (kinks, forks and frays), thread (one long line down the current) or fur (one line that holds its lean)."},
	"life": {"label": "Life", "type": "text", "default": "cycle",
		"blurb": "What a grown strand does: cycle (hold, pull back or fade, grow again), strike (flood in on the music, blaze and die) or stand (stay, swaying)."},
	"count": {"label": "Strands", "type": "particles", "default": 12,
		"blurb": "How many strands there are."},
	"start": {"label": "At the start", "type": "particles", "default": null,
		"blurb": "How many are there as the scene opens, the rest sprouting one by one. Unset, all of them."},
	"every": {"label": "Sprouting", "type": "seconds", "default": 0.8,
		"blurb": "About how long between one strand sprouting and the next, until all are there."},
	"steps": {"label": "Segments", "type": "list", "default": [12, 20],
		"blurb": "How many segments a strand bends through, lowest and highest: few read as stiff, many as soft, and a form that forks forks more often."},
	"length": {"label": "Length", "type": "list", "default": [0.4, 0.6],
		"blurb": "How long a strand is, lowest and highest, in units of the frame's shorter side."},
	"width": {"label": "Width", "type": "list", "default": [3.0, 6.0],
		"blurb": "How thick a strand is at its root, lowest and highest, in pixels."},
	"across": {"label": "Across", "type": "list", "default": [-0.6, 0.6],
		"blurb": "Where strands start, left to right, in units of the frame's shorter side from its middle."},
	"down": {"label": "Down", "type": "list", "default": [-0.6, 0.6],
		"blurb": "Where strands start, top to bottom, in units of the frame's shorter side from its middle."},
	"aim": {"label": "Aim", "type": "text", "default": "round",
		"blurb": "Which way a strand heads: round (evenly round about), point (toward `at`), along (the one way `heading` says) or pull (where the lights draw it and the dark pools push it)."},
	"at": {"label": "Point", "type": "vec2", "default": [0.0, 0.0],
		"blurb": "The point strands aimed at a point head for, and one from far off too."},
	"heading": {"label": "Heading", "type": "angle", "default": 0.0,
		"blurb": "The way strands aimed along run: 0 to the right, 90 down."},
	"stray": {"label": "Stray", "type": "angle", "default": 20.0,
		"blurb": "How far either side of its aim a strand may set off."},
	"far": {"label": "From far off", "type": "fraction", "default": 0.0,
		"blurb": "How many strands start well outside the frame and reach in."},
	"far_out": {"label": "How far off", "type": "list", "default": [1.4, 2.4],
		"blurb": "How far from the point a strand from far off starts, nearest and farthest."},
	"far_reach": {"label": "Far reach", "type": "list", "default": [1.8, 3.0],
		"blurb": "How many times longer a strand from far off is, lowest and highest."},
	"lateral": {"label": "Laterals", "type": "fraction", "default": 0.0,
		"blurb": "How often a strand that grows again sprouts off one already grown, shorter and finer, instead of from its own place."},
	"cluster": {"label": "Cluster", "type": "fraction", "default": 0.0,
		"blurb": "How much later a fork shows than the strand it leaves, so a strand fills in by regions."},
	"curl": {"label": "Curl", "type": "number", "min": 0.2, "max": 8.0, "default": 2.6,
		"blurb": "How tightly the current swirls."},
	"pace": {"label": "Pace", "type": "number", "min": 0.0, "max": 8.0, "default": 0.2,
		"blurb": "How much of itself a strand grows in a second, before the music surges it; each has its own rate beside it."},
	"twitch": {"label": "Twitch", "type": "fraction", "default": 0.0,
		"blurb": "How unevenly a strand grows: none is one eased run, all creeps and pauses with brief lunges."},
	"opened": {"label": "Opened", "type": "list", "default": [0.0, 1.0],
		"blurb": "How far grown the strands that cycle are as the scene opens, least and most."},
	"wait": {"label": "Wait", "type": "seconds", "default": 0.0,
		"blurb": "The longest a strand waits as the scene opens before it starts."},
	"hold": {"label": "Hold", "type": "list", "default": [1.6, 4.5],
		"blurb": "How long a strand that cycles stays full, in seconds, shortest and longest."},
	"fades": {"label": "Fades", "type": "fraction", "default": 0.12,
		"blurb": "How often a strand that cycles fades out and grows elsewhere, instead of pulling back part way."},
	"gap": {"label": "Strike gap", "type": "seconds", "default": 1.6,
		"blurb": "The longest strands that strike wait between strikes while the music plays."},
	"kept": {"label": "Kept channels", "type": "fraction", "default": 0.45,
		"blurb": "How many strands that strike stay as faint channels, struck again in place."},
	"spark": {"label": "Sparks", "type": "hertz", "default": 0.0,
		"blurb": "How often, in a second, a strand starts of itself with a flash, whatever the music does."},
	"sway": {"label": "Sway", "type": "fraction", "default": 0.0,
		"blurb": "How far a strand rocks about its root, in radians, up to half as far again and more when it is loud."},
	"jitter": {"label": "Tremble", "type": "fraction", "default": 0.0,
		"blurb": "How far a strand's young tips tremble, in units of the frame's shorter side, more when it is loud."},
	"pulls": {"label": "Lights", "type": "count", "default": 0,
		"blurb": "How many soft lights strands aimed by them lean toward."},
	"pushes": {"label": "Dark pools", "type": "count", "default": 0,
		"blurb": "How many pools of the opposite hue strands aimed by them recoil from."},
	"hue": {"label": "Hue", "type": "fraction", "default": 0.3,
		"blurb": "The strands' color, 0 to 1 around the wheel."},
	"accent": {"label": "Accent", "type": "fraction", "default": 0.5,
		"blurb": "The color of the growing tips, the buds and the lights, 0 to 1 around the wheel."},
	"spread": {"label": "Hue spread", "type": "fraction", "default": 0.0,
		"blurb": "How far each strand's own hue strays either way."},
	"hue_depth": {"label": "Hue by branch", "type": "signed", "default": 0.0,
		"blurb": "How far the hue walks at each fork."},
	"hue_along": {"label": "Hue along", "type": "signed", "default": 0.0,
		"blurb": "How far the hue walks from root to tip."},
	"sat": {"label": "Saturation", "type": "fraction", "default": 0.6,
		"blurb": "The strands' color saturation at the root."},
	"pale": {"label": "Pale tips", "type": "fraction", "default": 0.0,
		"blurb": "How much of its saturation a strand has lost at the tip."},
	"val": {"label": "Brightness", "type": "number", "min": 0.0, "max": 2.0, "default": 1.0,
		"blurb": "The mood's brightness, which every color of a strand scales."},
	"base": {"label": "Root brightness", "type": "fraction", "default": 0.45,
		"blurb": "How bright a strand is at the root, a share of the mood's."},
	"rise": {"label": "Tip brightness", "type": "signed", "default": 0.0,
		"blurb": "How much brighter the tip is than the root."},
	"grain": {"label": "Grain", "type": "fraction", "default": 0.08,
		"blurb": "How strong the faint bands along a strand are."},
	"glow": {"label": "Beat glow", "type": "fraction", "default": 0.4,
		"blurb": "How much a beat brightens the strands, flaring fast and easing back."},
	"bud": {"label": "Buds", "type": "toggle", "default": false,
		"blurb": "Whether a soft bud glows where each strand starts."},
}

enum { CYCLE, STRIKE, STAND }
enum { ROUND, POINT, ALONG, PULL }
## A strand's state: not started (struck strands between strikes), growing, full, fading out, pulling back.
enum { DARK, GROW, FULL, FADE, BACK }

const FLOW_DRIFT := 0.06         # how fast the current reshapes
const SOLID := 0.92              # a whole strand's alpha
const HEARD := 0.13              # the loudness, eased, at which the music counts as playing
const ANEW := 0.08               # a strand pulled back this far grows a new path


## One strand: its path, and where it is in its life.
class Strand:
	extends RefCounted
	var path: Filament
	var root := Vector2.ZERO       # where it starts
	var own := Vector2.ZERO        # ...when it grows from its own place
	var aim := 0.0                 # the way it sets off, stray aside
	var base := 0.0                # the way it did set off
	var lean := 0.0                # ...and the way it is drawn now
	var reach := 1.0
	var hue := 0.0
	var state := GROW
	var grown := 0.0
	var life := 1.0
	var rate := 1.0
	var left := 0.0                # seconds until it starts, or of its hold
	var back_to := 0.0             # how far it pulls back
	var rest := 0.0                # the glow a kept channel settles to; 0 for one not kept
	var pulse := 1.0               # its sway's and its twitch's own speed, and their phase
	var phase := 0.0


## A light that draws strands ([member way] 1) or a dark pool that drives them off (-1).
class Lure:
	extends RefCounted
	var at := Vector2.ZERO
	var way := 1.0
	var size := 0.2
	var phase := 0.0
	var band := 0


## Added to every strand's brightness: a declaration's `live`.
var lift := 0.0

var _form: Filament.Form
var _flow: Flow2D
var _strands: Array[Strand] = []
var _lures: Array[Lure] = []
var _shade := Filament.Shade.new()
var _count := 0
var _energy := 0.0
var _loud := 0.0                 # loudness, eased
var _glow := 0.0
var _flash := 0.0                # a spark's flash, dying away
var _drive := 1.0                # how hard the music pushes growth now
var _beat_was := 0.0
var _flux_was := 0.0
var _since := 0.0                # seconds since the last strike, or until the next sprout
var _ever_heard := false

var _life := CYCLE               # told at its making: what a frame reads
var _aim := ROUND
var _every := 0.8
var _steps := Vector2i(12, 20)
var _length := Vector2.ZERO
var _width := Vector2.ZERO
var _across := Vector2.ZERO
var _down := Vector2.ZERO
var _at := Vector2.ZERO
var _heading := 0.0
var _stray := 0.0
var _far := 0.0
var _far_out := Vector2.ZERO
var _far_reach := Vector2.ZERO
var _lateral := 0.0
var _cluster := 0.0
var _pace := 0.2
var _twitch := 0.0
var _hold := Vector2.ZERO
var _fades := 0.12
var _gap := 1.6
var _spark := 0.0
var _sway := 0.0
var _jitter := 0.0
var _hue := 0.3
var _accent := 0.5
var _spread := 0.0
var _sat := 0.6
var _base := 0.45
var _beat_glow := 0.4
var _bud := false


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	super(seed_rng, c)
	_form = Filament.Form.named(txt("form", "root"))
	_life = _one_of(LIVES, txt("life", "cycle"), "life")
	_aim = _one_of(AIMS, txt("aim", "round"), "aim")
	_count = int(num("count", 12))
	_every = num("every", 0.8)
	_steps = Vector2i(_span(cfg.get("steps", [12, 20])))
	_length = _span(cfg.get("length", [0.4, 0.6]))
	_width = _span(cfg.get("width", [3.0, 6.0]))
	_across = _span(cfg.get("across", [-0.6, 0.6]))
	_down = _span(cfg.get("down", [-0.6, 0.6]))
	_at = _span(cfg.get("at", [0.0, 0.0]))
	_heading = deg_to_rad(num("heading", 0.0))
	_stray = deg_to_rad(num("stray", 20.0))
	_far = num("far", 0.0)
	_far_out = _span(cfg.get("far_out", [1.4, 2.4]))
	_far_reach = _span(cfg.get("far_reach", [1.8, 3.0]))
	_lateral = num("lateral", 0.0)
	_cluster = num("cluster", 0.0)
	_pace = num("pace", 0.2)
	_twitch = num("twitch", 0.0)
	_hold = _span(cfg.get("hold", [1.6, 4.5]))
	_fades = num("fades", 0.12)
	_gap = num("gap", 1.6)
	_spark = num("spark", 0.0)
	_sway = num("sway", 0.0)
	_jitter = num("jitter", 0.0)
	_hue = num("hue", 0.3)
	_accent = num("accent", 0.5)
	_spread = num("spread", 0.0)
	_sat = num("sat", 0.6)
	_base = num("base", 0.45)
	_beat_glow = num("glow", 0.4)
	_bud = flag("bud", false)
	_shade.hue_depth = num("hue_depth", 0.0)
	_shade.hue_along = num("hue_along", 0.0)
	_shade.sat = _sat
	_shade.pale = num("pale", 0.0)
	_shade.rise = num("rise", 0.0)
	_shade.grain = num("grain", 0.08)
	_shade.bright = num("val", 1.0)
	_flow = Flow2D.new(rng.randi(), num("curl", 2.6), FLOW_DRIFT)
	_place_lures(int(num("pulls", 0)), 1.0, Vector2(0.12, 0.36))
	_place_lures(int(num("pushes", 0)), -1.0, Vector2(0.16, 0.40))
	var opened := _span(cfg.get("opened", [0.0, 1.0]))
	var wait := num("wait", 0.0)
	var kept := num("kept", 0.45)
	var start := clampi(int(num("start", _count)), 0, _count)
	for i in start:
		var s := _sprout(TAU * float(i) / float(start) - PI * 0.5)
		s.left = rng.randf() * wait
		if _life == CYCLE:
			s.grown = rng.randf_range(opened.x, opened.y)
		elif _life == STRIKE:
			s.state = DARK
			# One channel at least, the first, where any are kept.
			if kept > 0.0 and (rng.randf() < kept or i == 0):
				s.rest = rng.randf_range(0.10, 0.16)
	_since = _every


func _one_of(names: Array, name: String, setting: String) -> int:
	if not names.has(name):
		push_error("ghost: strands - `%s` is one of %s, not '%s'" % [setting, ", ".join(names), name])
	return maxi(0, names.find(name))


static func _span(v: Variant) -> Vector2:
	if v is Vector2:
		return v
	var two: Array = v
	return Vector2(float(two[0]), float(two[1]))


func _between(span: Vector2) -> float:
	return rng.randf_range(span.x, span.y)


func _place_lures(n: int, way: float, size: Vector2) -> void:
	for i in n:
		var d := Lure.new()
		d.at = Vector2(rng.randf_range(-0.55, 0.55), rng.randf_range(-0.5, 0.55))
		d.way = way
		d.size = _between(size)
		d.phase = rng.randf() * TAU
		d.band = rng.randi() % 4
		_lures.append(d)


# ---------------------------------------------------------------------------
# Where a strand starts and which way it goes
# ---------------------------------------------------------------------------

## A strand more, at a place of its own; [param round_about], the way it heads where it heads round about.
func _sprout(round_about: float) -> Strand:
	var s := Strand.new()
	s.own = Vector2(_between(_across), _between(_down))
	var far := rng.randf() < _far
	match _aim:
		ALONG:
			s.aim = _heading
			if far:
				var way := Vector2.from_angle(_heading)
				s.own += way * (-_between(_far_out) - (s.own - _at).dot(way))
		PULL:
			if far:
				s.own = _far_from(s.own)
			s.aim = _drawn_toward(s.own)
		_:
			if far:
				s.own = _far_from(s.own)
			s.aim = (_at - s.own).angle() if far or _aim == POINT else round_about
	if far:
		s.reach = _between(_far_reach)
	s.hue = fposmod(_hue + rng.randf_range(-_spread, _spread), 1.0)
	s.pulse = rng.randf_range(0.5, 1.3)
	s.phase = rng.randf() * TAU
	_grow_anew(s, false)
	_strands.append(s)
	return s


func _far_from(p: Vector2) -> Vector2:
	var out := p - _at
	return _at + (out.normalized() if out.length() > 0.01 else Vector2.UP) * _between(_far_out)


## A new path for [param s], from its own place, or ([param may_branch], as often as told) off a strand already grown.
func _grow_anew(s: Strand, may_branch: bool) -> void:
	s.root = s.own
	var heading := s.aim + rng.randf_range(-_stray, _stray)
	var length := _between(_length) * s.reach
	var width := _between(_width)
	if may_branch and _lateral > 0.0 and rng.randf() < _lateral:
		var off := _site()
		if off.is_finite():
			s.root = Vector2(off.x, off.y)
			heading = off.z + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.5, 1.1)
			length *= rng.randf_range(0.5, 0.8)
			width *= rng.randf_range(0.45, 0.7)
	elif _aim == ROUND:
		s.aim = heading              # it wanders round as it grows again and again
	s.base = heading
	s.lean = heading
	var steps := roundi(float(rng.randi_range(_steps.x, _steps.y)) * clampf(s.reach, 1.0, 3.0))
	s.path = Filament.grow(_form, s.root, heading, length, width, steps, _flow, rng, _cluster,
		heading if _aim == PULL else NAN)
	s.grown = 0.0
	s.life = 1.0
	s.state = GROW
	# Roughly normal, so strands grow at a variety of speeds with few at the ends.
	s.rate = 0.3 + 1.7 * (rng.randf() + rng.randf() + rng.randf()) / 3.0


## A place partway along a strand already grown, toward its base, and the way it runs there ([method Filament.point_on]).
func _site() -> Vector3:
	var n := 0
	var found: Strand = null
	for s in _strands:
		if s.grown > 0.12 and s.path.size() > 0:
			n += 1
			if rng.randi() % n == 0:
				found = s
	return found.path.point_on(minf(found.grown, 0.65), rng) if found != null else Vector3.INF


## The way the lights and the dark pools send a strand rooted at [param p]: the nearest weighs most.
func _drawn_toward(p: Vector2) -> float:
	var acc := Vector2.ZERO
	for d in _lures:
		var to := d.at - p
		var far := maxf(0.05, to.length())
		acc += to * (d.way / (far * far))
	return acc.angle() if acc.length() > 1e-4 else 0.0


# ---------------------------------------------------------------------------
# A frame
# ---------------------------------------------------------------------------

func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	_flow.advance(dt)
	_energy = f.energy
	_loud = lerpf(_loud, f.energy, 1.0 - exp(-5.0 * dt))
	_flash = maxf(0.0, _flash - dt * 1.3)
	var sparked := _spark > 0.0 and rng.randf() < _spark * dt
	if sparked:
		_flash = rng.randf_range(0.55, 1.0)
	_glow = Nonlinear.flare(_glow, clampf(0.3 * f.energy + 0.7 * f.beat + 0.6 * _flash, 0.0, 1.0), dt, 9.0, 1.6)
	_drive = 0.5 + 1.1 * Nonlinear.apply("spike", clampf(0.7 * f.energy + f.beat + _flash, 0.0, 1.0), 2.0)
	_wander(f, dt)
	if _life == STRIKE:
		_strike(f, dt, sparked)
		for s in _strands:
			_burn(s, dt)
		return
	_since -= dt
	if _since <= 0.0 and _strands.size() < _count:
		_since = _every * rng.randf_range(0.7, 1.4)
		_sprout(rng.randf_range(-PI, PI))
	if sparked and not _strands.is_empty():
		var woken := _strands[rng.randi() % _strands.size()]
		if woken.state == FULL or woken.state == FADE:
			woken.state = GROW
	for s in _strands:
		_advance(s, dt)


## The lights and the pools wander round the middle with the spectrum, and each strand leans after them, quicker on a beat.
func _wander(f: AudioFeatures, dt: float) -> void:
	if _lures.is_empty():
		return
	for d in _lures:
		var level := f.bass
		match d.band:
			1: level = f.low_mid
			2: level = f.mid
			3: level = f.high
		d.at = d.at.rotated(dt * 0.032 * d.way * (0.4 + level))
	if _aim != PULL:
		return
	var k := 1.0 - exp(-(1.6 if f.beat > 0.3 else 0.8) * dt)
	for s in _strands:
		s.lean = lerp_angle(s.lean, _drawn_toward(s.root), k)


## One strand's step: it grows, and for one that cycles holds, then fades or pulls back, and grows again.
func _advance(s: Strand, dt: float) -> void:
	match s.state:
		GROW:
			if s.left > 0.0:
				s.left -= dt
				return
			# Twitchy, the front mostly creeps, with brief lunges and near-pauses.
			var gait := lerpf(1.0, 0.25 + 1.6 * pow(0.5 + 0.5 * sin(t * s.pulse * 7.0 + s.phase), 3.0), _twitch)
			s.grown = minf(1.0, s.grown + dt * _pace * s.rate * _drive * gait)
			if s.grown >= 1.0:
				s.state = FULL
				s.left = _between(_hold)
		FULL:
			s.left -= dt
			if s.left <= 0.0 and _life == CYCLE:
				s.state = FADE if rng.randf() < _fades else BACK
				# Almost always a shallow dieback; a deep one is rare, and one to the root starts a new path.
				s.back_to = rng.randf_range(0.0, 0.30) if rng.randf() < 0.10 else rng.randf_range(0.55, 0.88)
		FADE:
			s.life = maxf(0.0, s.life - dt * 0.55)
			if s.life <= 0.0:
				_grow_anew(s, true)
		BACK:
			s.grown = maxf(s.back_to, s.grown - dt * 0.4 * (0.6 + 0.5 * _drive))
			if s.grown <= s.back_to + 0.005:
				if s.back_to < ANEW:
					_grow_anew(s, true)
				else:
					s.state = GROW


# ---------------------------------------------------------------------------
# Strikes
# ---------------------------------------------------------------------------

## Whether the music strikes now, and what it strikes. Loudness decides whether it plays at all: the spectrum's bands are a
## shape that reads high even in near silence.
func _strike(f: AudioFeatures, dt: float, sparked: bool) -> void:
	var heard := _loud > HEARD
	_ever_heard = _ever_heard or heard
	var beat := f.beat > 0.55 and _beat_was <= 0.55
	_beat_was = f.beat
	var onset := heard and f.flux > 0.02 and f.flux > _flux_was * 1.5
	_flux_was = lerpf(_flux_was, f.flux, 0.35)
	_since += dt
	var lit := false
	for s in _strands:
		lit = lit or s.state != DARK
	if not (beat or onset or (sparked and _ever_heard) or (heard and (_since >= _gap or not lit))):
		return
	_since = 0.0
	var struck: Array[Strand] = []
	for s in _strands:
		if _ready_to_strike(s) and rng.randf() < 0.6:
			_light(s)
			struck.append(s)
	if struck.is_empty() and not lit and (heard or sparked):
		for s in _strands:
			if _ready_to_strike(s):
				_light(s)
				return
	_cascade(struck)


func _ready_to_strike(s: Strand) -> bool:
	return s.state == DARK or (s.rest > 0.0 and s.grown >= 1.0 and s.life <= s.rest + 0.04)


## Strike [param s]: a kept channel mostly flares whole where it runs, anything else grows a new path.
func _light(s: Strand) -> void:
	if s.rest > 0.0 and rng.randf() < 0.82:
		s.state = GROW
		s.grown = 1.0
		s.life = 1.0
	else:
		_grow_anew(s, true)
	s.left = 0.0


## Strands struck together light one after another outward from the point, the gaps on a curve of this strike's own, so it
## never ticks; a kept channel flares at once.
func _cascade(struck: Array[Strand]) -> void:
	var fresh: Array[Strand] = []
	for s in struck:
		if s.rest == 0.0:
			fresh.append(s)
	if fresh.size() < 2:
		return
	fresh.sort_custom(_nearer)
	var over := rng.randf_range(0.10, 0.26)
	var bend := rng.randf_range(0.55, 2.2)
	for k in fresh.size():
		fresh[k].left = over * pow(float(k) / float(fresh.size() - 1), bend) + rng.randf_range(0.0, 0.02)


func _nearer(a: Strand, b: Strand) -> bool:
	return a.root.distance_squared_to(_at) < b.root.distance_squared_to(_at)


## A struck strand floods in, then dies down: to its channel's glow, or to nothing.
func _burn(s: Strand, dt: float) -> void:
	if s.state == DARK:
		return
	if s.left > 0.0:
		s.left -= dt
		return
	s.grown = minf(1.0, s.grown + dt * _pace * s.rate * _drive)
	if s.grown >= 1.0:
		s.life = maxf(s.rest, s.life - dt * 1.1)
		if s.life <= 0.02:
			s.state = DARK


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func draw(ci: CanvasItem, u: float) -> void:
	_draw_lures(ci, u)
	_shade.value = _base + lift + _beat_glow * _glow
	var bud_v := clampf(0.25 + 0.7 * _energy + 0.5 * _glow, 0.0, 1.0)
	var tremble := _jitter * (0.6 + 1.2 * _energy)
	for s in _strands:
		if s.state == DARK or s.life <= 0.0 or (s.left > 0.0 and s.state == GROW):
			continue
		var solid := smoothstep(0.0, 1.0, s.life)
		if _bud:
			var bud := Color.from_hsv(_accent, _sat * 0.6, 1.0, 0.5 * bud_v * solid)
			Layer.glow(ci, s.root * u, u * 3.0 * (0.006 + 0.010 * bud_v), bud, 4)
		_fade_by_depth(s, solid)
		_shade.hue = s.hue
		_shade.tip = Color.from_hsv(_accent, _sat * 0.4, 1.0, 0.9 * solid)
		var turn := angle_difference(s.base, s.lean) + sin(t * s.pulse + s.phase) * _sway * (0.5 + 0.9 * _loud)
		var to_px := Transform2D(turn, s.root * u) * Transform2D(0.0, Vector2(u, u), 0.0, -s.root * u)
		s.path.draw_growing(ci, to_px, s.grown if _twitch > 0.0 else smoothstep(0.0, 1.0, s.grown), _shade, tremble, t)


## How solid [param s] is on each branch depth: a strand that strikes dies from its deepest branches inward, the base of a
## kept channel never wholly, and any other fades as one.
func _fade_by_depth(s: Strand, solid: float) -> void:
	var deepest := maxi(1, s.path.max_depth())
	_shade.alphas.resize(deepest + 1)
	if _life != STRIKE:
		_shade.alphas.fill(SOLID * solid)
		return
	for depth in deepest + 1:
		var out := float(depth) / float(deepest)
		var a := smoothstep(0.0, 1.0, clampf((s.life - out * 0.72) / 0.28, 0.0, 1.0))
		if s.rest > 0.0 and out <= 0.34:
			a = maxf(a, 0.5 * (1.0 - out / 0.34))
		_shade.alphas[depth] = SOLID * a


## The lights and the pools themselves, faint, so a lean is seen to have a cause.
func _draw_lures(ci: CanvasItem, u: float) -> void:
	for d in _lures:
		var pulse := 0.55 + 0.45 * sin(t * 0.55 + d.phase)
		var col := Color.from_hsv(_accent, _sat * 0.45, 1.0, 0.10 * pulse) if d.way > 0.0 \
			else Color.from_hsv(fposmod(_hue + 0.5, 1.0), minf(1.0, _sat + 0.15), 0.22, 0.16 * pulse)
		Layer.puff(ci, d.at * u, d.size * u * 1.35, col)

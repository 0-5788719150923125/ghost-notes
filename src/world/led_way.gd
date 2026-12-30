extends RefCounted
class_name LedWay

## LedWay - a way that is a creature's own, the camera going with it ([Passes]' `led`): one of the show's creatures ([Creatures])
## swims or flies the way's `path` over the whole of its turn, lazily - kicking and gliding, lingering where it is told to, never
## quite on its line ([constant SCHEMA]) - and the camera goes beside it from one place to the next, turned toward what is worth
## seeing only as far as leaves the creature in the frame.
##
## THE CAMERA RIDES A RAIL OF ITS OWN: it goes along with where the creature is headed on the whole ([constant EASES]), never with
## a kick, a glide or a drift, so the creature moves in a frame that is steady; and it is under way from the first frame of its
## turn to the last, so a cut into it or out of it begins and stops nothing.
##
## OR IT STANDS APART (`stands`): an onlooker at a place of its own, its frame on the scene (`toward`), the creature crossing it
## and leaving it; it turns after the creature only as far as `follows` says, and then only after where that goes on the whole.
##
## IT IS A BODY IN WATER: its pushes come in bursts of a beat or a few, none like the last, and die away in long glides; it noses
## up as it pushes and sinks as it glides, rolls a little either way, and is carried by the place's own to and fro ([Ebb]), late
## and less than a mote is, leaning on it and working against it.
##
## ONE THAT `noses` GOES ON NO LINE: it goes about within so far of the first of its path, by itself - to a spot, down to it, a
## few pecks, back off, round, to another near by or now and then far, once in a while away from nothing at all ([class Nosed]).
##
## [Led] is all of it, worked out once its turn's length is known ([method of]) and read by all of them: the camera's shot
## ([method Led.shot]), the creature's flight ([method Flights.led]), and how its body goes about it - the
## way it faces, how it bends into a turn, how hard its tail works and how what hangs from it swings ([method Led.gait], [method
## Led.hung], [PropBody]) - so none ever part. A pure function of the turn's time and the way's name: a render, a scrub and the
## live show agree.
##
## THE CAMERA'S OWN WAY IS NOT MOVED OUT OF WHAT STANDS: it keeps where it is told to, so its places are through open water or
## air.
##
## Test: tests/world/led_way_unit.gd.

const POINT := {"type": "list", "of": {"type": "number"}}
const SCHEMA := {"type": "record", "blurb": "The way is a creature's own: it goes along `path` over the whole of the turn, and the camera goes with it, keeping it in the frame or standing apart to watch it go by (`stands`), in place of flying the path itself. Several ways led by one creature, each handing over with a `glide` of 0, are one creature followed from place to place in cuts. A creature that leads any way is seen in those alone.", "fields": {
	"by": {"type": "text", "required": true,
		"blurb": "The creature: its key in the plan (`creature_1`), or its name."},
	"stands": {"type": "list", "length": true, "of": POINT, "default": [],
		"blurb": "In place of `camera`: where the camera stands in the world, [[x, y, z], ...] (m), a neutral onlooker that holds its frame on the scene (`toward`) while the creature comes into it, goes about and leaves. One place is a still shot; two are one slow move from the first to the second over the turn. Most shots of a journey are these, the first of them far off and high with the creature small in it."},
	"follows": {"type": "fraction", "default": 0.0,
		"blurb": "How far a camera that `stands` turns after the creature: 0 it holds still, 0.2 to 0.4 it glances after it, late and lazily, 1 it keeps it in the middle."},
	"camera": {"type": "list", "default": [], "length": true, "of": POINT,
		"blurb": "Where the camera is from the creature, [[right, up, ahead], ...] (m; `ahead` below 0 is behind it), one kept throughout or several gone through in order, evenly over the turn, as smoothly in near as far. One move a shot is steadiest: [[2, 1, -6], [3, 0.5, -3.5]] a slow push in, [[3, 0.5, -4], [4, 6, -40]] a pull far back. Never nearer than three of its lengths, or one and a half where it `floats`."},
	"turns_with": {"type": "toggle", "default": true,
		"blurb": "Whether those places turn as it turns. Off, they are by the compass: x, y and z from it."},
	"toward": {"type": "list", "length": true, "of": POINT, "default": [],
		"blurb": "Places worth seeing, [[x, y, z], ...] (m), gone through in order: the frame is turned toward each as far as `turned` says while the creature stays in it. None: it looks at the creature, or from where it `stands` at the middle of its path."},
	"turned": {"type": "list", "of": {"type": "number"}, "default": [1.0],
		"blurb": "How far the frame is turned toward them, 0 the creature in the middle to 1 the creature near its edge: one throughout, or several gone through in order."},
	"lingers": {"type": "list", "of": POINT, "default": [],
		"blurb": "Where it all but stops to nose at something, [[at, seconds], ...]: `at` how far into its turn, 0 to 1."},
	"floats": {"type": "toggle", "default": false,
		"blurb": "It floats where it is, doing nothing, as such a creature mostly does: its body still, its fins barely sculling, its light hanging, a twitch now and then, and every few seconds a paddle or two that carries it a little on along its `path`, which is then a meter or two long. For a close look at it, the camera one and a half of its lengths off or two."},
	"noses": {"type": "centimeters", "length": true, "min": 0.0, "max": 400.0, "default": 0.0,
		"blurb": "How far round its `path` it goes about by itself (m), as an animal at its supper does: along the floor and the foot of things, nosing at one spot and the next in no order, pecking, backing off, darting from nothing. Its `path` is then the ground it does that over, at the height of the floor there, its two places near each other. For a shot to be held a long while, the camera `stands` or draws slowly back from it. 0: it goes along its path."},
	"kicks": {"type": "fraction", "default": 0.45,
		"blurb": "How unevenly it goes: 0 at one speed, 1 in kicks with long glides between."},
	"wander": {"type": "centimeters", "max": 400.0, "default": 0.25,
		"blurb": "How far off its path it drifts (m)."},
	"shadows": {"type": "toggle", "default": false,
		"blurb": "Whether the light it carries throws shadows on this way: for low light over heaps and among pillars, where shadows are what shape there is. It costs, so only there."},
	"shines": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "How far the light it carries reaches (m), several gone through in order over the turn: a glow that swells until it lights a whole hall. None: as far as its own `reach`."},
	"shown": {"type": "list", "of": {"type": "number"}, "default": [],
		"blurb": "How brightly its own body is lit, times as usual, several gone through in order over the turn: 4 to 12 where a dark animal is to be made out from afar or in a glass. It lights nothing else. None: 1."}}}

## Another creature seen in a shot ([Passes]' `with`): it goes along a way of its own over the turn, and the camera pays it no
## mind.
const CAST := {"type": "record", "fields": {
	"by": SCHEMA["fields"]["by"],
	"path": {"type": "list", "length": true, "of": POINT, "required": true,
		"blurb": "Where it goes over the turn, [[x, y, z], ...] (m), by the same heights as the way's: through the frame, or across the back of it."},
	"floats": SCHEMA["fields"]["floats"], "noses": SCHEMA["fields"]["noses"], "lingers": SCHEMA["fields"]["lingers"],
		"kicks": SCHEMA["fields"]["kicks"],
	"wander": SCHEMA["fields"]["wander"], "shines": SCHEMA["fields"]["shines"]}}

## How often its places are kept (s), and how long before and after its turn it is followed: its body comes after its head, and
## the camera eases over what it is about to do.
const STEP := 0.1
const ROUND := 6.0
## How long the camera takes to go along with a change of its speed and of its heading (s, either side).
const EASES := 4.5
const TURNS := 4.0
## How long the creature itself takes to come round to another way (s, either side), how far ahead and behind along its way it
## takes that from (s, at the speed it goes on the whole), and how much of its drift it turns into.
const COMES_ROUND := 0.8
const LOOKS_ON := 0.7
const INTO_DRIFT := 0.35
## How far it casts about with its head as it lingers (radians, either way), and how level it keeps for how steeply it goes.
const CASTS := 0.2
const LEVEL := 0.7
## How far it bends and banks for how fast it turns (radians for a radian a second), and the most of either.
const BENDS := 0.75
const BENDS_MOST := 0.6
const BANKS := 0.3
const BANKS_MOST := 0.3
## How slowly it goes while it lingers, a share of its speed.
const LINGERS_AT := 0.14
## One that floats: how fast it drifts between its paddles (a share of its fastest), how long after one the next comes and how
## soon what it gave is gone (s), how hard its tail works in between (below 0: stiller than a glide), how far it casts about, and
## how often it twitches (s), how deep (radians bent) and how soon that is over (a second).
const FLOATS_AT := 0.05
const PADDLES := Vector2(3.6, 7.0)
const PADDLED := 1.3
const FLOATS_WORKS := -0.36
const FLOATS_CASTS := 0.13
const TWITCHES := Vector2(2.0, 5.0)
const TWITCH := Vector2(0.16, 0.42)
const TWITCH_ENDS := 5.5
## A burst of beats: how many there may be, how far apart they come (s), how long the glide after it is (s), how soon a push has
## given what it gives (a second), and how soon the water has taken it again (s).
const BURSTS := [1, 1, 2, 2, 3, 5]
const BEATS := Vector2(0.45, 0.85)
const GLIDE := Vector2(0.6, 3.0)
const PUSH_GIVES := 3.0
const DRAGS := 2.0
## How far it noses up as it pushes and down as it glides, and how far it pitches and rolls for no reason (radians).
const NOSES_UP := 0.10
const PITCHES := 0.05
const ROLLS := 0.07
## How far it leans into water going by it (radians for as much a second as that swings), and the most.
const LEANS := 0.22
const LEANS_MOST := 0.3
## How often one going along twitches (s).
const STARTS := Vector2(4.0, 11.0)
## How far off the middle the creature may be put, a share of the half-frame across.
const EDGE := 0.5
## ...and how far it may drift before the frame gives way to keep it, and how softly it does.
const STAYS := 0.78
const GIVES := 0.07
## What hangs from it ([method Led.hung]): how often it swings (Hz), how soon that dies in water (a share of critical), and how
## finely it is worked (s).
const SWINGS := 0.62
const DIES := 0.3
const HUNG_STEP := 1.0 / 40.0


## A creature's way over a turn of [member lasts] seconds, and the camera's beside it.
class Led:
	var lasts := 0.0
	var began := 0.0
	var by := ""
	## Where it is every [constant LedWay.STEP] seconds from [constant LedWay.ROUND] before its turn (m), where the camera takes
	## it to be, and the way it heads there (radians about the vertical, unwound).
	var at := PackedVector3Array()
	var eased := PackedVector3Array()
	var heads := PackedFloat32Array()
	var lens := 60.0
	var mini := 0.0
	var turns_with := true
	var stands := PackedVector3Array()
	var follows := 0.0
	var toward := PackedVector3Array()
	var turned := PackedFloat32Array()
	var shines := PackedFloat32Array()         # logs of meters
	var shown := PackedFloat32Array()          # logs of times
	var shadows := false
	var _ways: Array[PackedFloat32Array] = []   # the camera's places: which way each is (x, y, z) and the log of how far
	## At each step the way it faces, how far it bends into its turn and banks (radians, left above 0), how hard its tail works (0
	## gliding to 1, below 0 floating), and how many beats it has made, for one that beats once a second.
	var faces := PackedVector3Array()
	var bends := PackedFloat32Array()
	var banks := PackedFloat32Array()
	var works := PackedFloat32Array()
	var beaten := PackedFloat32Array()
	## When it twitches as it floats, and how far it bends then (s, radians).
	var twitches := PackedVector2Array()

	## Where it is [param t] seconds into its turn.
	func place(t: float) -> Vector3:
		return _in(at, t)

	func _in(list: PackedVector3Array, t: float) -> Vector3:
		var k := (t + ROUND) / STEP
		var last := list.size() - 1
		var i := clampi(int(floorf(k)), 0, last - 1)
		return list[i].cubic_interpolate(list[i + 1], list[maxi(i - 1, 0)], list[mini(i + 2, last)], clampf(k - i, 0.0, 1.0))

	## Which way it heads then, as the camera takes it.
	func heading(t: float) -> float:
		return _of(heads, t)

	func _of(list: PackedFloat32Array, t: float) -> float:
		var k := (t + ROUND) / STEP
		var last := list.size() - 1
		var i := clampi(int(floorf(k)), 0, last - 1)
		return cubic_interpolate(list[i], list[i + 1], list[maxi(i - 1, 0)], list[mini(i + 2, last)], clampf(k - i, 0.0, 1.0))

	## How its body goes then.
	func gait(t: float) -> Gait:
		var g := Gait.new()
		g.bend = _of(bends, t)
		g.works = clampf(_of(works, t), FLOATS_WORKS, 1.0)
		g.beaten = _of(beaten, t)
		for w in twitches:
			if t > w.x and t < w.x + 1.5:
				g.bend += w.y * exp(-TWITCH_ENDS * (t - w.x)) * sin(17.0 * (t - w.x))
		return g

	## How far what hangs from the front of one [param long] (m) that beats [param beats] times a second lags behind it, all
	## through its turn: a weight on a springy stalk, thrown back by a kick, swung out by a turn and by its own head's going from
	## side to side, and settling. [param sways] (the phase of its beat, how hard its tail works) -> how far aside its head is, a
	## share of its length ([method PropBody.head_sways]). Begun before the turn, so it is already swinging at a cut.
	func hung(long: float, beats: float, sways: Callable) -> Hung:
		var h := Hung.new()
		var w := TAU * SWINGS
		var n := int(ceilf((lasts + ROUND * 2.0) / HUNG_STEP)) + 1
		h.lag.resize(n)
		var before := _hangs_at(-ROUND, long, beats, sways)
		var here := _hangs_at(-ROUND + HUNG_STEP, long, beats, sways)
		var off := Vector3.ZERO
		var goes := Vector3.ZERO
		for i in n:
			h.lag[i] = off
			var next := _hangs_at(-ROUND + HUNG_STEP * (i + 2), long, beats, sways)
			var pull := (next - here * 2.0 + before) / (HUNG_STEP * HUNG_STEP)
			goes += (-off * w * w - goes * 2.0 * DIES * w - pull) * HUNG_STEP
			off += goes * HUNG_STEP
			before = here
			here = next
		return h

	# Where the front of one `long` that it hangs from is `t` seconds into its turn.
	func _hangs_at(t: float, long: float, beats: float, sways: Callable) -> Vector3:
		var on := clampf(t, STEP - ROUND, lasts + ROUND - STEP)
		var face := _in(faces, on).normalized()
		var across := Vector3.UP.cross(face).normalized()
		return _in(at, on) + across * long * float(sways.call(_of(beaten, on) * beats * TAU, _of(works, on)))

	## How far its light reaches then (m), below 0 where the way does not say.
	func shine(t: float) -> float:
		return exp(Passes.through(shines, t / lasts)) if not shines.is_empty() else -1.0

	## How brightly its own body is lit then, times as usual.
	func shows(t: float) -> float:
		return exp(Passes.through(shown, t / lasts)) if not shown.is_empty() else 1.0

	## The camera's shot then.
	func shot(t: float) -> EyeShot:
		var x := clampf(t / lasts, 0.0, 1.0)
		if not stands.is_empty():
			return _stood(t, x)
		var way := Vector3(Passes.through(_ways[0], x), Passes.through(_ways[1], x), Passes.through(_ways[2], x))
		way = way.normalized() * exp(Passes.through(_ways[3], x))
		var near := _in(eased, t)
		if turns_with:
			# (right, up and ahead of it, level however it climbs)
			way = Basis(Vector3.UP, heading(t)) * Vector3(-way.x, way.y, way.z)
		var eye := near + way
		var look := near - eye
		if not toward.is_empty():
			var place_there := Passes.turned_through(toward, x) if toward.size() > 1 else toward[0]
			look = LedWay.turned_to(look, place_there - eye, clampf(Passes.through(turned, x), 0.0, 1.0), lens)
		look = LedWay.kept_in(look, place(t) - eye, lens)
		var s := EyeShot.of(eye, eye + look, lens, mini)
		s.cleared = true
		return s

	# ...from where it stands: its frame on the scene, turned toward where the creature is on the whole as far as it follows.
	func _stood(t: float, x: float) -> EyeShot:
		var eye := Passes.turned_through(stands, x) if stands.size() > 1 else stands[0]
		var on := _in(eased, lasts * 0.5)
		if not toward.is_empty():
			on = Passes.turned_through(toward, x) if toward.size() > 1 else toward[0]
		var look := on - eye
		var after := _in(eased, t) - eye
		var axis := look.cross(after)
		if follows > 0.0 and axis.length() > 1e-9:
			look = look.rotated(axis.normalized(), look.angle_to(after) * follows)
		var s := EyeShot.of(eye, eye + look, lens, mini)
		s.cleared = true
		return s


## How a creature's body goes at a moment of its way: how far it bends into its turn (radians over the whole of it), how hard its
## tail works (0 to 1), and how many beats it has made, for one that beats once a second.
class Gait:
	var bend := 0.0
	var works := 1.0
	var beaten := 0.0


## How far what hangs from it lags behind it (m, the world's axes), all through its turn.
class Hung:
	var lag := PackedVector3Array()

	func at(t: float) -> Vector3:
		var k := (t + ROUND) / HUNG_STEP
		var last := lag.size() - 1
		var i := clampi(int(floorf(k)), 0, last - 1)
		return lag[i].cubic_interpolate(lag[i + 1], lag[maxi(i - 1, 0)], lag[mini(i + 2, last)], clampf(k - i, 0.0, 1.0))


## Look [param look] turned toward [param place] (both from the eye) as far as keeps what was looked at in a frame [param lens]
## degrees across, [param by] (0 to 1) of that.
static func turned_to(look: Vector3, place: Vector3, by: float, lens: float) -> Vector3:
	var apart := look.angle_to(place)
	var axis := look.cross(place)
	if by <= 0.0 or apart < 1e-4 or axis.length() < 1e-9:
		return look
	var most := atan(tan(deg_to_rad(lens) * 0.5) * EDGE)
	# (it slows into the edge, never stops at it)
	return look.rotated(axis.normalized(), most * tanh(apart / most) * by)


## Look [param look] given way toward [param place] (both from the eye) as far as keeps that in a frame [param lens] degrees
## across: not at all while it is well inside, ever more as it nears [constant STAYS] of the half-frame.
static func kept_in(look: Vector3, place: Vector3, lens: float) -> Vector3:
	var apart := look.angle_to(place)
	var axis := look.cross(place)
	if apart < 1e-4 or axis.length() < 1e-9:
		return look
	var most := atan(tan(deg_to_rad(lens) * 0.5) * STAYS)
	var soft := most * GIVES
	var over := (apart - most) / soft
	return look.rotated(axis.normalized(), soft * (log(1.0 + exp(over)) if over < 40.0 else over))


## Way [param led] ([constant SCHEMA], its lengths in m) along [param line] ([method Passes.of]'s, evenly spaced) over a turn of
## [param lasts] seconds, its frame [param lens] degrees across and [param mini] a miniature, drawn by [param salt]; its turn
## begins at show time [param began], which is what the water about it goes by.
static func of(led: Dictionary, line: PackedVector3Array, lasts: float, lens: float, mini: float, salt: int, began := 0.0) -> Led:
	var t := Led.new()
	t.began = began
	t.lasts = maxf(lasts, 0.1)
	t.by = String(led["by"])
	t.lens = lens
	t.mini = mini
	t.turns_with = bool(led["turns_with"])
	t.stands = led["stands"]
	t.follows = float(led["follows"])
	t.shadows = bool(led.get("shadows", false))
	t.toward = led["toward"]
	t.turned = PackedFloat32Array(led["turned"])
	if t.turned.is_empty():
		t.turned = PackedFloat32Array([1.0])
	for m: float in led["shines"]:
		t.shines.append(log(maxf(m, 1e-6)))
	for k: float in led.get("shown", []):
		t.shown.append(log(maxf(k, 1e-3)))
	for k in 4:
		t._ways.append(PackedFloat32Array())
	for p: Vector3 in led["camera"]:
		var far := maxf(p.length(), 1e-6)
		for k in 3:
			t._ways[k].append(p[k] / far)
		t._ways[3].append(log(far))
	var n := int(ceilf((t.lasts + ROUND * 2.0) / STEP)) + 1
	var works := PackedFloat32Array()
	var ebb := led.get("ebb") as Ebb
	if float(led.get("noses", 0.0)) > 0.0:
		_nosed(t, n, line, float(led["noses"]), salt, works)
		_carried(t, ebb, works, salt)
		t.eased = _smooth(_smooth(t.at, EASES), EASES * 0.5)
		t.heads = _headings(t.eased)
		_worked(t, works, 0.25)
		return t
	var floats := bool(led.get("floats", false))
	var gone := _floated(n, t, salt, works) if floats else _gone(n, t.lasts, led, salt, works)
	var drift := float(led["wander"])
	var r := RandomNumberGenerator.new()
	r.seed = salt
	var phases := PackedFloat32Array()
	for k in 6:
		phases.append(r.randf() * TAU)
	var offs := PackedVector3Array()
	for i in n:
		var s := STEP * i - ROUND
		var off := Vector3(sin(s * 0.31 + phases[0]) + 0.5 * sin(s * 0.73 + phases[1]),
			0.6 * sin(s * 0.27 + phases[2]) + 0.3 * sin(s * 0.61 + phases[3]),
			sin(s * 0.36 + phases[4]) + 0.5 * sin(s * 0.67 + phases[5])) * drift / 1.5
		offs.append(off)
		t.at.append(_along(line, gone[i]) + off)
	t.at = _smooth(t.at, STEP * 3.0)
	if not floats:
		_twitches(t, STARTS, TWITCH * 0.5, salt)
	_faced(t, line, gone, offs, led, phases[0])
	_carried(t, ebb, works, salt)
	t.eased = _smooth(_smooth(t.at, EASES), EASES * 0.5)
	t.heads = _headings(t.eased)
	_worked(t, works, 0.3)
	return t


# Its body in the water: up at the nose as it pushes and down as it glides, rolling, and carried by the ebb, late, leaning on what
# goes by it and working against that. (After its ways are worked out: what the water does turns no head.)
static func _carried(t: Led, ebb: Ebb, works: PackedFloat32Array, salt: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([salt, "carried"])
	var ph := PackedFloat32Array()
	for k in 6:
		ph.append(r.randf() * TAU)
	var push := _evened(works, 0.8)
	for i in t.at.size():
		var s := STEP * i - ROUND
		var face := t.faces[i].normalized()
		var side := Vector3.UP.cross(face)
		side = side.normalized() if side.length() > 1e-6 else Vector3.RIGHT
		var up := (push[i] - 0.35) * NOSES_UP + (sin(s * 0.53 + ph[0]) + 0.6 * sin(s * 1.27 + ph[1])) * PITCHES * 0.6
		var roll := (sin(s * 0.41 + ph[2]) + 0.5 * sin(s * 0.97 + ph[3]) + 0.3 * sin(s * 2.1 + ph[4])) * ROLLS * 0.6
		if ebb != null and ebb.far > 0.0:
			var on := t.began + s
			t.at[i] += ebb.taken(on)
			var by := ebb.past(on) / maxf(ebb.far, 1e-6)
			roll += LEANS_MOST * tanh(by.dot(side) * LEANS / LEANS_MOST)
			up += LEANS_MOST * tanh(by.y * LEANS / LEANS_MOST)
			# (head on, it pushes; from behind, it lets itself be taken)
			works[i] = clampf(works[i] - by.dot(face) * 0.35, FLOATS_WORKS, 1.0)
		t.faces[i] = face.rotated(side, -up)
		t.banks[i] += roll


# When it twitches, every `apart` seconds or so, and how far.
static func _twitches(t: Led, apart: Vector2, far: Vector2, salt: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([salt, "starts"])
	var at := r.randf_range(0.8, apart.y) - ROUND
	while at < t.lasts + ROUND:
		t.twitches.append(Vector2(at, r.randf_range(far.x, far.y) * (1.0 if r.randf() < 0.5 else -1.0)))
		at += r.randf_range(apart.x, apart.y)


# One that goes about by itself within `far` (m) of its line, on no line of its own ([Nosed]).
static func _nosed(t: Led, n: int, line: PackedVector3Array, far: float, salt: int, works: PackedFloat32Array) -> void:
	var it := Nosed.new(far, hash([salt, "noses"]), _along(line, 0.0))
	var rates := PackedFloat32Array()
	for i in n:
		t.at.append(it.at)
		var level := cos(it.pitch)
		t.faces.append(Vector3(sin(it.yaw) * level, sin(it.pitch), cos(it.yaw) * level))
		rates.append(it.turns)
		works.append(it.works)
		it.on(STEP, _along(line, clampf((STEP * i - ROUND) / t.lasts, 0.0, 1.0)))
	rates = _evened(rates, 0.4)
	t.faces = _smooth(t.faces, 0.3)
	t.at = _smooth(t.at, 0.3)
	for i in n:
		t.bends.append(BENDS_MOST * tanh(rates[i] * BENDS / BENDS_MOST))
		t.banks.append(-BANKS_MOST * tanh(rates[i] * BANKS / BANKS_MOST))
	_twitches(t, Vector2(2.5, 7.0), TWITCH * 0.7, salt)


## An animal about its own business: what it does next is drawn as it goes, from what it is doing now.
class Nosed:
	enum Doing { GOES, PECKS, BACKS }
	const FINE := 4                       # steps to a [constant LedWay.STEP]
	const NEAR := 0.16                    # how close it comes to a spot (of how far it goes)
	const TURNS_MOST := 1.7               # radians a second
	const DARTS := 0.13

	var at := Vector3.ZERO
	var yaw := 0.0
	var pitch := 0.0
	var turns := 0.0
	var works := 0.0
	var _far := 1.0
	var _goes := 0.0
	var _push := 0.0
	var _doing := Doing.GOES
	var _spot := Vector3.ZERO
	var _left := 0.0                      # how long it goes on doing it (s)
	var _next := 0.0                      # ...and until its next push or peck
	var _hard := 0.5
	var _aside := 0.0                     # what its head is cast to as it noses
	var _t := 0.0
	var _r := RandomNumberGenerator.new()

	func _init(far: float, salt: int, from: Vector3) -> void:
		_far = far
		_r.seed = salt
		yaw = _r.randf() * TAU
		at = from + Vector3(_r.randf_range(-0.4, 0.4), 0.15, _r.randf_range(-0.4, 0.4)) * far
		_pick(from)

	# Where to next: mostly near by and much the way it faces, now and then right across, mostly down at the floor.
	func _pick(about: Vector3) -> void:
		var way := yaw + _r.randfn(0.0, 1.1)
		var off := _far * (0.3 + 1.1 * pow(_r.randf(), 2.2))
		_spot = at + Vector3(sin(way), 0.0, cos(way)) * off
		var from := Vector2(_spot.x - about.x, _spot.z - about.z)
		if from.length() > _far:
			from = from.normalized() * _far * _r.randf_range(0.1, 0.9)
			from = from.rotated(_r.randf_range(-0.8, 0.8))
		_spot = Vector3(about.x + from.x, about.y + _far * (_r.randf_range(0.02, 0.1) if _r.randf() < 0.75
			else _r.randf_range(0.2, 0.55)), about.z + from.y)
		_doing = Doing.GOES
		_hard = 2.4 if _r.randf() < DARTS else _r.randf_range(0.35, 1.0)
		_left = _r.randf_range(4.0, 9.0)
		_next = 0.0

	func on(secs: float, about: Vector3) -> void:
		var dt := secs / FINE
		for _k in FINE:
			_step(dt, about)

	func _step(dt: float, about: Vector3) -> void:
		_t += dt
		_left -= dt
		_next -= dt
		var to := _spot - at
		var want := atan2(to.x, to.z) if Vector2(to.x, to.z).length() > _far * 0.03 else yaw
		var up := asin(clampf(to.y / maxf(to.length(), 1e-6), -0.8, 0.8)) * 0.8
		var goes := 0.0
		match _doing:
			Doing.GOES:
				want += 0.3 * sin(_t * 1.1) + 0.2 * sin(_t * 2.7 + 1.0)
				if _next <= 0.0:
					_push = _hard * _r.randf_range(0.6, 1.2)
					_next = _r.randf_range(0.45, 1.7) / maxf(_hard, 0.6)
				goes = _push * maxf(cos(want - yaw), 0.0) * 1.5
				if to.length() < _far * NEAR or _left <= 0.0:
					_doing = Doing.PECKS if _left > 0.0 else Doing.BACKS
					_left = _r.randf_range(0.8, 4.2) if _doing == Doing.PECKS else 0.4
					_aside = _r.randf_range(-0.5, 0.5)
			Doing.PECKS:
				if _next <= 0.0:
					_push = _r.randf_range(-0.35, 0.45)
					_aside = clampf(_aside + _r.randf_range(-0.6, 0.6), -0.8, 0.8)
					_next = _r.randf_range(0.25, 1.1)
				goes = _push * 0.7
				want = yaw + _aside * 0.6
				up = -0.5 - 0.16 * sin(_t * 1.9)
				if _left <= 0.0:
					_doing = Doing.BACKS
					_left = _r.randf_range(0.35, 1.0)
					_aside = _r.randf_range(0.6, 1.5) * (1.0 if _r.randf() < 0.5 else -1.0)
			Doing.BACKS:
				goes = -0.35
				want = yaw + _aside
				up = 0.12
				if _left <= 0.0:
					_pick(about)
		_push *= exp(-dt * 3.5)
		turns += (wrapf(want - yaw, -PI, PI) * 6.0 - turns * 4.2) * dt
		turns = clampf(turns, -TURNS_MOST, TURNS_MOST)
		yaw += turns * dt
		pitch += (up - pitch) * (1.0 - exp(-dt * 2.6))
		_goes += (goes * _far * 0.55 - _goes * 1.25) * dt
		var level := cos(pitch)
		at += Vector3(sin(yaw) * level, sin(pitch) * 0.8, cos(yaw) * level) * _goes * dt
		at.y = maxf(at.y, about.y + _far * 0.015)
		works = lerpf(works, clampf(absf(goes) * 1.1 - 0.1 + absf(turns) * 0.12, FLOATS_WORKS, 1.0), 1.0 - exp(-dt * 6.0))


# Which way it faces at each step, and how it bends and banks as it comes round: along its way on the whole, a little into its
# drift, casting about as it lingers. (Never the way it happens to be moving: one all but still would spin on its drift.)
static func _faced(t: Led, line: PackedVector3Array, gone: PackedFloat32Array, offs: PackedVector3Array, led: Dictionary,
		phase: float) -> void:
	var n := gone.size()
	var on := LOOKS_ON / t.lasts
	var ways := PackedVector3Array()
	ways.resize(n)
	for i in n:
		var way := (_along(line, gone[i] + on) - _along(line, gone[i] - on)) / (LOOKS_ON * 2.0)
		way += (offs[mini(i + 1, n - 1)] - offs[maxi(i - 1, 0)]) / (STEP * 2.0) * INTO_DRIFT
		way.y *= LEVEL
		way = way.normalized() if way.length() > 1e-9 else (ways[i - 1] if i > 0 else Vector3.BACK)
		var still := 0.0
		for l: Array in led["lingers"]:
			still = maxf(still, 1.0 - smoothstep(float(l[1]) * 0.4, float(l[1]) * 0.5 + 1.2,
				absf(STEP * i - ROUND - float(l[0]) * t.lasts)))
		if bool(led.get("floats", false)):
			ways[i] = way.rotated(Vector3.UP, (sin(STEP * i * 0.37 + phase) + 0.5 * sin(STEP * i * 0.83 + phase * 2.0))
				* FLOATS_CASTS)
			continue
		ways[i] = way.rotated(Vector3.UP, sin(STEP * i * 1.05 + phase) * CASTS * still)
	ways = _smooth(ways, COMES_ROUND)
	var yaws := PackedFloat32Array()
	yaws.resize(n)
	for i in n:
		ways[i] = ways[i].normalized()
		var yaw := atan2(ways[i].x, ways[i].z)
		yaws[i] = yaw if i == 0 else yaws[i - 1] + wrapf(yaw - yaws[i - 1], -PI, PI)
	var rates := PackedFloat32Array()
	rates.resize(n)
	for i in n:
		rates[i] = (yaws[mini(i + 1, n - 1)] - yaws[maxi(i - 1, 0)]) / (STEP * 2.0)
	rates = _evened(rates, COMES_ROUND)
	t.faces = ways
	for i in n:
		t.bends.append(BENDS_MOST * tanh(rates[i] * BENDS / BENDS_MOST))
		t.banks.append(-BANKS_MOST * tanh(rates[i] * BANKS / BANKS_MOST))


# How hard its tail works at each step, and how many beats that makes: quick and deep as it kicks, slow and shallow as it glides,
# never still, and never starting over.
static func _worked(t: Led, works: PackedFloat32Array, over: float) -> void:
	t.works = _evened(works, over)
	var sum := 0.0
	for w in t.works:
		t.beaten.append(sum)
		sum += lerpf(0.5, 1.3, w) * STEP


# `list` with each the mean of those within `secs` of it, nearer ones more.
static func _evened(list: PackedFloat32Array, secs: float) -> PackedFloat32Array:
	var wide := int(secs / STEP)
	var out := PackedFloat32Array()
	out.resize(list.size())
	for i in list.size():
		var sum := 0.0
		var all := 0.0
		for k in range(-wide, wide + 1):
			var w := 1.0 + cos(PI * k / (wide + 1))
			sum += list[clampi(i + k, 0, list.size() - 1)] * w
			all += w
		out[i] = sum / all
	return out


# How far along its line it is at each step (0 to 1 over its turn, and on past either end): its speed the kicks', the lingers' and
# what is left made to come out even. How hard it works for it goes into `works`.
static func _gone(n: int, lasts: float, led: Dictionary, salt: int, works: PackedFloat32Array) -> PackedFloat32Array:
	var kicks := float(led["kicks"])
	var speed := PackedFloat32Array()
	speed.resize(n)
	speed.fill(1.0)
	works.resize(n)
	works.fill(0.5)
	var r := RandomNumberGenerator.new()
	r.seed = hash([salt, "kicks"])
	# (a burst of beats, none as hard as the last, then a glide as long as it pleases; what a push gave dies in the water)
	var given := PackedFloat32Array()
	given.resize(n)
	works.fill(0.0)
	var on := -r.randf() * GLIDE.y
	while on < n * STEP:
		var many: int = BURSTS[r.randi() % BURSTS.size()]
		var hard := r.randf_range(0.35, 1.0)
		for _b in many:
			var push := hard * r.randf_range(0.65, 1.15)
			for k in range(maxi(int(on / STEP), 0), mini(int((on + 3.0) / STEP), n)):
				var past := maxf(STEP * k - on, 0.0)
				given[k] += push * PUSH_GIVES * PUSH_GIVES * past * exp(-PUSH_GIVES * past)
				works[k] = maxf(works[k], push * sin(PI * clampf(past / 1.1, 0.0, 1.0)))
			on += r.randf_range(BEATS.x, BEATS.y)
		on += lerpf(GLIDE.x, GLIDE.y, pow(r.randf(), 1.6))
	var runs := 0.6
	var mean := 0.0
	for k in n:
		runs += (given[k] - runs / DRAGS) * STEP
		speed[k] = runs
		mean += runs / n
	var how := minf(kicks * 1.35, 1.0)
	for k in n:
		speed[k] = lerpf(1.0, maxf(speed[k] / maxf(mean, 1e-6), 0.12), how)
		works[k] = lerpf(0.5, clampf(works[k], 0.0, 1.0), minf(kicks * 2.0, 1.0))
	for l: Array in led["lingers"]:
		var mid := float(l[0]) * lasts + ROUND
		var half := maxf(float(l[1]) * 0.5, 0.1)
		for k in n:
			var off := absf(STEP * k - mid)
			var goes := smoothstep(half * 0.7, half + 1.2, off)
			speed[k] *= lerpf(LINGERS_AT, 1.0, goes)
			works[k] *= lerpf(0.4, 1.0, goes)
	# (a kick is a push through water, never a jerk)
	for _pass in 3:
		var was := speed.duplicate()
		for k in range(1, n - 1):
			speed[k] = was[k] * 0.5 + (was[k - 1] + was[k + 1]) * 0.25
	return _summed(speed, lasts)


# ...and of one that floats: all but still, and a paddle or two now and then whose way dies in the water.
static func _floated(n: int, t: Led, salt: int, works: PackedFloat32Array) -> PackedFloat32Array:
	var speed := PackedFloat32Array()
	speed.resize(n)
	speed.fill(FLOATS_AT)
	works.resize(n)
	works.fill(FLOATS_WORKS)
	var r := RandomNumberGenerator.new()
	r.seed = hash([salt, "floats"])
	var at := r.randf_range(0.5, PADDLES.y)
	while at < n * STEP:
		var hard := r.randf_range(0.5, 1.0)
		var long := r.randf_range(0.7, 1.5)
		for k in range(int(at / STEP), n):
			var past := STEP * k - at
			works[k] = maxf(works[k], lerpf(FLOATS_WORKS, hard, sin(PI * clampf(past / long, 0.0, 1.0))))
			speed[k] += hard * (1.0 - exp(-past * 2.5)) * exp(-past / PADDLED)
		at += r.randf_range(PADDLES.x, PADDLES.y)
	_twitches(t, TWITCHES, TWITCH, salt)
	return _summed(speed, t.lasts)


# How far along its line one going at `speed` is at each step: 0 as its turn begins, 1 as it ends.
static func _summed(speed: PackedFloat32Array, lasts: float) -> PackedFloat32Array:
	var n := speed.size()
	var out := PackedFloat32Array()
	out.resize(n)
	var sum := 0.0
	for k in n:
		out[k] = sum
		sum += speed[k]
	var a := out[int(ROUND / STEP)]
	var end := (lasts + ROUND) / STEP
	var b := lerpf(out[int(end)], out[mini(int(end) + 1, n - 1)], end - int(end))
	for k in n:
		out[k] = (out[k] - a) / maxf(b - a, 1e-6)
	return out


# The place `x` of the way along `line`, straight on past either end.
static func _along(line: PackedVector3Array, x: float) -> Vector3:
	var last := line.size() - 1
	var k := x * last
	if k < 0.0:
		return line[0] + (line[mini(4, last)] - line[0]) * k / minf(4.0, last)
	if k >= last:
		return line[last] + (line[last] - line[maxi(last - 4, 0)]) * (k - last) / minf(4.0, last)
	return line[int(k)].lerp(line[int(k) + 1], k - int(k))


# `list` with each the mean of those within `secs` of it, nearer ones more.
static func _smooth(list: PackedVector3Array, secs: float) -> PackedVector3Array:
	var wide := int(secs / STEP)
	var out := PackedVector3Array()
	out.resize(list.size())
	for i in list.size():
		var sum := Vector3.ZERO
		var all := 0.0
		for k in range(-wide, wide + 1):
			var w := 1.0 + cos(PI * k / (wide + 1))
			var j := i + k
			# (past either end, as straight on as it goes there)
			var p := list[clampi(j, 0, list.size() - 1)]
			if j < 0:
				p += (list[1] - list[0]) * j
			elif j >= list.size():
				p += (list[-1] - list[-2]) * (j - list.size() + 1)
			sum += p * w
			all += w
		out[i] = sum / all
	return out


# Which way it heads at each step, unwound: the way it has gone and is to go, taken over [constant TURNS] either side.
static func _headings(list: PackedVector3Array) -> PackedFloat32Array:
	var n := list.size()
	var wide := int(TURNS / STEP)
	var raw := PackedFloat32Array()
	raw.resize(n)
	var was := 0.0
	for i in n:
		var d := list[mini(i + wide, n - 1)] - list[maxi(i - wide, 0)]
		var yaw := atan2(d.x, d.z) if Vector2(d.x, d.z).length() > 1e-7 else was
		was = yaw if i == 0 else was + wrapf(yaw - was, -PI, PI)
		raw[i] = was
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var sum := 0.0
		var all := 0.0
		for k in range(-wide, wide + 1):
			var w := 1.0 + cos(PI * k / (wide + 1))
			sum += raw[clampi(i + k, 0, n - 1)] * w
			all += w
		out[i] = sum / all
	return out


## What is wrong with a way's [param led] (as written), a line each, at [param at].
static func problems(led: Variant, path: Array, at: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not led is Dictionary:
		return out
	var d: Dictionary = led
	if path.size() < 2:
		out.append("%s: what a creature leads has a `path` of two places or more" % at)
	for k: String in ["camera", "stands", "toward"]:
		for p: Variant in d.get(k, []) if d.get(k) is Array else []:
			if not p is Array or (p as Array).size() != 3 or (p as Array).any(func(v: Variant) -> bool: return not Schema.is_number(v)):
				out.append("%s.%s: each is three numbers" % [at, k])
				break
	if (d.get("camera", []) as Array).is_empty() == (d.get("stands", []) as Array).is_empty():
		out.append("%s: either `camera`, one place or more, each [right, up, ahead], or `stands`, each [x, y, z]" % at)
	for l: Variant in d.get("lingers", []):
		if not l is Array or (l as Array).size() != 2 or not Schema.is_number(l[0]) or float(l[0]) < 0.0 or float(l[0]) > 1.0:
			out.append("%s.lingers: each is [how far into its turn from 0 to 1, seconds]" % at)
			break
	return out


## Creature [param cast] ([constant CAST], filled) as [method of] takes it: a way with no camera.
static func read_cast(cast: Dictionary) -> Dictionary:
	return read(cast.merged({"camera": [], "stands": [], "toward": [], "turned": [], "follows": 0.0, "turns_with": true}),
		Callable())


## Way [param led] as written and filled, its lengths in m and its lists typed: what [method of] takes. [param place] (a written
## place -> m) says where `toward` and `stands` are.
static func read(led: Dictionary, place: Callable) -> Dictionary:
	var out := {"by": String(led["by"]), "follows": float(led["follows"]), "turns_with": bool(led["turns_with"]),
		"turned": led["turned"],
		"lingers": led["lingers"],
		"floats": bool(led["floats"]), "noses": float(led.get("noses", 0.0)) * 0.01, "shadows": bool(led.get("shadows", false)),
			"kicks": float(led["kicks"]),
			"wander": float(led["wander"]) * 0.01}
	var camera := PackedVector3Array()
	for p: Array in led["camera"]:
		camera.append(Vector3(float(p[0]), float(p[1]), float(p[2])) * 0.01)
	out["camera"] = camera
	for k: String in ["toward", "stands"]:
		var places := PackedVector3Array()
		for p: Array in led[k]:
			places.append(place.call(p))
		out[k] = places
	out["shown"] = led.get("shown", [])
	out["shines"] = (led["shines"] as Array).map(func(m: Variant) -> float: return float(m) * 0.01)
	return out

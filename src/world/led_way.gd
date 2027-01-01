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
## and less than a mote is, leaning on it - and where that would carry it off, it swims against it in hard strokes, floating or
## not ([method Ebb.stemmed]).
##
## ONE THAT `noses` GOES ON NO LINE: it goes about within so far of the first of its path, by itself - to a spot, down to it, a
## few pecks, back off, round, to another near by or now and then far, once in a while away from nothing at all ([class Nosed]).
##
## ONE THAT `keeps` HOLDS ITS PLACE, facing what it is told to: the water carries it off by a hand's breadth, and a push puts it
## back, ahead by its tail or BACKWARD, the wave down its body running the other way ([class Kept]).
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
	"rides": {"type": "fraction", "default": 0.0,
		"blurb": "How much of what the water does to it the camera beside it (`camera`) does too: 0 it is swung about the frame as the ebb takes it and brings it back, 1 only its own way crosses the frame. For a shot where it is to cross one way."},
	"noses": {"type": "centimeters", "length": true, "min": 0.0, "max": 400.0, "default": 0.0,
		"blurb": "How far round its `path` it goes about by itself (m), as an animal at its supper does: along the floor and the foot of things, nosing at one spot and the next in no order, pecking, backing off, darting from nothing. Its `path` is then the ground it does that over, at the height of the floor there, its two places near each other. For a shot to be held a long while, the camera `stands` or draws slowly back from it. 0: it goes along its path."},
	"keeps": {"type": "list", "length": true, "of": POINT, "default": [],
		"blurb": "In place of going along its `path`: where it holds still in the water, [[x, y, z], ...] (m), one place, or several gone through in order, evenly over the turn (one said again is stayed at). It floats there facing `faces`, carried off a little (as far as `wander`) and putting itself back with small pushes, forward or backward: an animal that has stopped to look, or one kept out of sight behind the camera."},
	"faces": {"type": "list", "length": true, "of": POINT, "default": [],
		"blurb": "What it faces as it `keeps` its place, [[x, y, z], ...] (m), gone through in order. None: what the camera is turned `toward`."},
	"bars": {"type": "list", "length": true, "of": POINT, "default": [],
		"blurb": "Rails, pipes and wires it goes by so close that a fin would go through them, each from end to end and how thick it is: [[x, y, z, x, y, z, thick], ...] (m). Its fins lay themselves back to clear each, and stand again once they are past."},
	"slows": {"type": "fraction", "default": 0.0,
		"blurb": "How much slower it goes as its turn ends than as it begins, less and less all the way: 0 as fast, 0.7 to 0.9 one that comes up to the camera and is all but still as it gets there. A path that ends at the camera wants it."},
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
	"keeps": SCHEMA["fields"]["keeps"], "faces": SCHEMA["fields"]["faces"],
	"floats": SCHEMA["fields"]["floats"], "noses": SCHEMA["fields"]["noses"], "lingers": SCHEMA["fields"]["lingers"],
		"slows": SCHEMA["fields"]["slows"], "kicks": SCHEMA["fields"]["kicks"],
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
## ...and at the end of a turn it slows over, the least.
const SLOWS_TO := 0.06
## One that floats: how fast it drifts between its paddles (a share of its fastest), how long after one the next comes and how
## soon what it gave is gone (s), how hard its tail works in between (below 0: stiller than a glide), how far it casts about, and
## how often it twitches (s), how deep (radians bent) and how long one takes (s).
const FLOATS_AT := 0.05
const PADDLES := Vector2(3.6, 7.0)
const PADDLED := 1.3
const FLOATS_WORKS := -0.36
const FLOATS_CASTS := 0.13
const TWITCHES := Vector2(2.0, 5.0)
const TWITCH := Vector2(0.16, 0.42)
const TWITCH_LASTS := 1.8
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
## One that works against the water ([method Ebb.stemmed]): how unevenly its strokes come and how often they are at their hardest
## (Hz), how many more beats a second it makes (for one that beats once), and how long it takes, let be, to be where the water
## would have it (s).
const STROKES := 0.22
const STROKES_AT := 0.6
const QUICKENS := 0.8
const SLIPS := 5.0
## How long one may be (true m) and still be rocked by the water as a fish is: longer, it is rocked as much less ([method gives]).
const ROCKED := 6.0
## How often one going along twitches (s).
const STARTS := Vector2(4.0, 11.0)
## How far off the middle the creature may be put, a share of the half-frame across.
const EDGE := 0.5
## ...and how far it may drift before the frame gives way to keep it, and how softly it does.
const STAYS := 0.78
const GIVES := 0.07
## What hangs from it ([method Led.hung]): how often it swings (Hz) and how soon that dies in water (a share of critical) - the
## stalk whole, its limber end, its arch about itself, and the threads at its end; and how finely it is worked (s), and from how
## long before the turn (s).
const SWINGS := Vector2(0.33, 0.15)
const WHIPS := Vector2(1.55, 0.2)
## How far over the stalk goes (its lengths) before it pushes back twice as hard: loose enough that it is never still in calm
## water, and a hard turn does not lay it flat.
const STIFFENS := 0.2
const TWISTS := Vector2(0.85, 0.18)
const TRAILS := Vector2(0.8, 0.42)
const HUNG_FROM := 4.0
## How fast water going by still drags it back the more (its creature's lengths a second), and how many steps it is taken as going
## the same way.
const DRAGGED := 1.2
const WATER_STEPS := 4
## ...and the harder its head jerks it, the less of that it takes (its creature's lengths a second, each second).
const JERKED := 4.0
## How high the stalk's arch stands off the line from its root to its end (its creature's lengths): what a push aside turns it by;
## and how hard an eddy turns it (radians a second, each second).
const ARCH := 0.12
const EDDY_TURNS := 5.0
const HUNG_STEP := 1.0 / 40.0


## A creature's way over a turn of [member lasts] seconds, and the camera's beside it.
class Led:
	var lasts := 0.0
	var began := 0.0
	var by := ""
	var ebb: Ebb = null
	## Where it is every [constant LedWay.STEP] seconds from [constant LedWay.ROUND] before its turn (m), where the camera takes
	## it to be, and the way it heads there (radians about the vertical, unwound).
	var at := PackedVector3Array()
	var eased := PackedVector3Array()
	var heads := PackedFloat32Array()
	var lens := 60.0
	var mini := 0.0
	## How much of the Look's bokeh its shot has ([member EyeShot.bokeh]).
	var bokeh := 1.0
	## ...and how far off all is sharp in it ([member EyeShot.sharp]).
	var sharp := 0.0
	var turns_with := true
	var stands := PackedVector3Array()
	var follows := 0.0
	var toward := PackedVector3Array()
	var turned := PackedFloat32Array()
	var shines := PackedFloat32Array()         # logs of meters
	var shown := PackedFloat32Array()          # logs of times
	var shadows := false
	## What its fins lay themselves back from: from (m), to and half as thick as it is, one after the other.
	var bars: Array[Array] = []
	var _ways: Array[PackedFloat32Array] = []   # the camera's places: which way each is (x, y, z) and the log of how far
	## At each step the way it faces, how far it bends into its turn and banks (radians, left above 0), how hard its tail works (0
	## gliding to 1, below 0 floating), and how many beats it has made, for one that beats once a second.
	var faces := PackedVector3Array()
	var bends := PackedFloat32Array()
	var banks := PackedFloat32Array()
	var works := PackedFloat32Array()
	var beaten := PackedFloat32Array()
	## Where it is, the way it faces and how it banks with none of what the water does to it ([method LedWay._carried]).
	var still_at := PackedVector3Array()
	var still_faces := PackedVector3Array()
	var still_banks := PackedFloat32Array()
	## Which way its tail drives it at each step, 1 ahead to -1 backward; none of it where it only goes ahead.
	var drives := PackedFloat32Array()
	## How hard it works against the water at each step ([method Ebb.stemmed]), and how far that has carried it all the same (m).
	var stems := PackedFloat32Array()
	var taken := PackedVector3Array()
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

	## How its body goes then, one the water moves [param gives] of what it does a fish ([method LedWay.gives]).
	func gait(t: float, gives := 1.0) -> Gait:
		var g := Gait.new()
		g.bend = _of(bends, t)
		g.works = clampf(_of(works, t), FLOATS_WORKS, 1.0)
		g.beaten = _of(beaten, t)
		for w in twitches:
			if t > w.x and t < w.x + TWITCH_LASTS:
				# (one bend to a side and back, eased at both ends: more than one is a shake)
				g.bend += gives * w.y * pow(sin(PI * (t - w.x) / TWITCH_LASTS), 2.0)
		return g

	## How what hangs from the front of one [param long] (m) that beats [param beats] times a second swings, all through its turn:
	## a weight on a springy stalk, its end at rest [param front] from the middle of the body (aside, up, ahead; m). It is thrown
	## by all that its creature's head does - a kick, a turn, a roll, a nod, a twitch, its going from side to side - dragged by
	## the water that goes by, and stirred by the eddies in it. [param sways] (the phase of its beat, how hard its tail works, how
	## far it bends) -> how far aside its head is, a share of its length ([method PropBody.head_sways]). Begun before the turn, so
	## it is already swinging at a cut.
	func hung(long: float, beats: float, sways: Callable, front: Vector3) -> Hung:
		return Hung.new(self, long, beats, sways, front)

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
		s.bokeh = bokeh
		s.sharp = sharp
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
		s.bokeh = bokeh
		s.sharp = sharp
		return s


## How a creature's body goes at a moment of its way: how far it bends into its turn (radians over the whole of it), how hard its
## tail works (0 to 1), and how many beats it has made, for one that beats once a second.
class Gait:
	var bend := 0.0
	var works := 1.0
	var beaten := 0.0


## How what hangs from it is off where it would be at rest, at a moment: its end, its limber end beside that, and what trails from
## there (m, the world's axes), and how far its arch is turned about itself (radians).
class Swing:
	var lag := Vector3.ZERO
	var whip := Vector3.ZERO
	var trails := Vector3.ZERO
	var twist := 0.0


## ...all through its turn ([method Led.hung]), worked as far as it is asked for and kept.
class Hung:
	var _led: Led
	var _ebb: Ebb
	var _long := 0.0
	var _beats := 0.0
	var _sways: Callable
	var _front := Vector3.ZERO
	var _kept: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var _twists := PackedFloat32Array()
	var _goes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]   # how fast each of those goes now (m a second)
	var _turns := 0.0
	var _before := Vector3.ZERO      # where its end would be at rest, a step ago and now
	var _here := Vector3.ZERO
	var _water := Vector4.ZERO       # how the water goes by, and turns it
	var _side := Vector3.RIGHT

	func _init(led: Led, long: float, beats: float, sways: Callable, front: Vector3) -> void:
		_led = led
		_ebb = led.ebb
		_long = long
		_beats = beats
		_sways = sways
		_front = front
		_before = _rests(-HUNG_FROM - HUNG_STEP)
		_here = _rests(-HUNG_FROM)

	func at(t: float) -> Swing:
		var k := clampf((t + HUNG_FROM) / HUNG_STEP, 0.0, (_led.lasts + HUNG_FROM + ROUND) / HUNG_STEP)
		var i := int(k)
		while _twists.size() < i + 2:
			_step()
		var out := Swing.new()
		out.lag = _kept[0][i].lerp(_kept[0][i + 1], k - i)
		out.whip = _kept[1][i].lerp(_kept[1][i + 1], k - i)
		out.trails = _kept[2][i].lerp(_kept[2][i + 1], k - i)
		out.twist = lerpf(_twists[i], _twists[i + 1], k - i)
		return out

	func _step() -> void:
		var n := _twists.size()
		var t := HUNG_STEP * n - HUNG_FROM
		if _ebb != null and n % WATER_STEPS == 0:
			var eddy := _ebb.stirred(_led.began + t)
			var fast := Vector3(eddy.x, eddy.y, eddy.z).limit_length(_long * 0.6)
			var runs := _ebb.runs(_led.began + t) + fast
			_water = Vector4(runs.x, runs.y, runs.z, eddy.w)
		var next := _rests(t + HUNG_STEP)
		var by := (next - _before) / (HUNG_STEP * 2.0) - Vector3(_water.x, _water.y, _water.z)
		by /= sqrt(1.0 + by.length_squared() / (_long * _long * DRAGGED * DRAGGED))
		var pull := (next - _here * 2.0 + _before) / (HUNG_STEP * HUNG_STEP)
		pull /= sqrt(1.0 + pull.length_squared() / (_long * _long * JERKED * JERKED))
		# (each is thrown by what it hangs from: the end by the stalk, the threads by the end)
		var thrown := pull
		for k in 3:
			var how: Vector2 = [SWINGS, WHIPS, TRAILS][k]
			var w := TAU * how.x
			var off := _kept[k][n - 1] if n > 0 else Vector3.ZERO
			var stiff := 1.0 + off.length_squared() / (_long * _long * STIFFENS * STIFFENS) if k == 0 else 1.0
			var gives := -off * w * w * stiff - (_goes[k] + by) * 2.0 * how.y * w * sqrt(stiff) - thrown
			_goes[k] += gives * HUNG_STEP
			_kept[k].append(off + _goes[k] * HUNG_STEP)
			by += _goes[k]
			thrown += gives
		var tw := TAU * TWISTS.x
		var turned := _twists[n - 1] if n > 0 else 0.0
		_turns += (-turned * tw * tw - _turns * 2.0 * TWISTS.y * tw - pull.dot(_side) / (_long * ARCH) + _water.w * EDDY_TURNS) \
			* HUNG_STEP
		_twists.append(turned + _turns * HUNG_STEP)
		_before = _here
		_here = next

	# Where its end would be with nothing swinging, `t` seconds into the turn.
	func _rests(t: float) -> Vector3:
		var on := clampf(t, STEP - ROUND, _led.lasts + ROUND - STEP)
		var g := _led.gait(on)
		var face := _led._in(_led.faces, on).normalized()
		_side = Vector3.UP.cross(face).normalized()
		var held := Basis(_side, face.cross(_side), face).rotated(face, _led._of(_led.banks, on))
		var aside := float(_sways.call(g.beaten * _beats * TAU, g.works, g.bend))
		return _led.place(on) + held * (_front + Vector3(aside * _long, 0.0, 0.0))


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
	t.bars.assign(led.get("bars", []))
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
	t.ebb = ebb
	if not (led.get("keeps", PackedVector3Array()) as PackedVector3Array).is_empty():
		_kept(t, n, led, salt, works)
		_carried(t, ebb, works, salt)
		_worked(t, works, 0.25)
		return t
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
	if not t.taken.is_empty() and float(led.get("rides", 0.0)) > 0.0:
		var slow := _smooth(_smooth(t.taken, EASES), EASES * 0.5)
		for i in t.taken.size():
			t.eased[i] += (t.taken[i] - slow[i]) * float(led["rides"])
	_worked(t, works, 0.3)
	return t


## How much of what the water does to a fish it does to one [param long] (true m) from end to end, 1 all of it: what swings a
## small body about its middle hardly turns a great one, whose ends would go up and down by many times as far.
static func gives(long: float) -> float:
	return minf(ROCKED / maxf(long, 1e-6), 1.0)


# Its body in the water: up at the nose as it pushes and down as it glides, rolling, and carried by the ebb, late, leaning on what
# goes by it and working against that. (After its ways are worked out: what the water does turns no head.)
static func _carried(t: Led, ebb: Ebb, works: PackedFloat32Array, salt: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([salt, "carried"])
	var ph := PackedFloat32Array()
	for k in 6:
		ph.append(r.randf() * TAU)
	var push := _evened(works, 0.8)
	t.still_at = t.at.duplicate()
	t.still_banks = t.banks.duplicate()
	var stems := 0.0
	var off := ebb.taken(t.began - ROUND) if ebb != null else Vector3.ZERO
	for i in t.at.size():
		var s := STEP * i - ROUND
		var face := t.faces[i].normalized()
		t.still_faces.append(face)
		var side := Vector3.UP.cross(face)
		side = side.normalized() if side.length() > 1e-6 else Vector3.RIGHT
		var up := (push[i] - 0.35) * NOSES_UP + (sin(s * 0.53 + ph[0]) + 0.6 * sin(s * 1.27 + ph[1])) * PITCHES * 0.6
		var roll := (sin(s * 0.41 + ph[2]) + 0.5 * sin(s * 0.97 + ph[3]) + 0.3 * sin(s * 2.1 + ph[4])) * ROLLS * 0.6
		if ebb != null and ebb.far > 0.0:
			var on := t.began + s
			# (carried off, it swims against it: late, in hard strokes, and is carried the less for it)
			stems += (ebb.stemmed(on, face) - stems) * (1.0 - exp(-STEP / Ebb.REACTS))
			var hard := stems * (1.0 - STROKES + STROKES * sin(TAU * STROKES_AT * s + ph[5]))
			if i > 0:
				off += (ebb.carries(on) * (1.0 - Ebb.HOLDS * hard) + (ebb.taken(on) - off) / SLIPS) * STEP
			t.at[i] += off
			t.taken.append(off)
			t.stems.append(hard)
			var by := ebb.past(on) / maxf(ebb.far, 1e-6)
			roll += LEANS_MOST * tanh(by.dot(side) * LEANS / LEANS_MOST)
			up += LEANS_MOST * tanh(by.y * LEANS / LEANS_MOST)
			# (head on, it pushes; from behind, it lets itself be taken)
			works[i] = lerpf(clampf(works[i] - by.dot(face) * 0.35, FLOATS_WORKS, 1.0), 1.0, hard)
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


# One that holds its place ([Kept]): the camera goes by that place, never by how it is carried about it.
static func _kept(t: Led, n: int, led: Dictionary, salt: int, works: PackedFloat32Array) -> void:
	var it := Kept.new(led["keeps"], led["faces"] if not (led["faces"] as PackedVector3Array).is_empty() else led["toward"],
		float(led["wander"]), t.lasts, salt)
	var yaws := PackedFloat32Array()
	for i in n:
		it.on(STEP * i - ROUND)
		t.at.append(it.at)
		t.eased.append(it.spot)
		t.faces.append(it.face)
		works.append(it.works)
		t.drives.append(it.drives)
		var yaw := atan2(it.face.x, it.face.z)
		yaws.append(yaw if i == 0 else yaws[i - 1] + wrapf(yaw - yaws[i - 1], -PI, PI))
	t.drives = _evened(t.drives, 0.3)
	t.eased = _smooth(t.eased, 1.0)
	t.heads = _evened(yaws, TURNS)
	for i in n:
		var rate := (yaws[mini(i + 2, n - 1)] - yaws[maxi(i - 2, 0)]) / (STEP * 4.0)
		t.bends.append(BENDS_MOST * tanh(rate * BENDS / BENDS_MOST))
		t.banks.append(-BANKS_MOST * tanh(rate * BANKS / BANKS_MOST))
	_twitches(t, STARTS, TWITCH * 0.5, salt)


## An animal holding its place in the water: carried off it, sinking a little, and every second or two a push that puts it back,
## the one way or the other.
class Kept:
	const FINE := 4                       # steps to a [constant LedWay.STEP]
	# how hard the water takes it, sinks it and holds it, and how hard it pushes (of `wander`)
	const CARRIED := 0.3
	const SINKS := 0.05
	const HELD := 0.45
	const PUSHES := 1.9
	const DRAG := 0.9                     # how soon its way dies, and a push (a second)
	const SPENT := 3.0
	const APART := Vector2(1.0, 2.6)      # from one push to the next (s)
	const LOOKS := 0.09                   # how far it looks about it (radians)
	const SWIMS := 0.012                  # the speed it swims at flat out where its place itself moves on (staged m/s)

	var at := Vector3.ZERO
	var spot := Vector3.ZERO
	var face := Vector3.BACK
	var works := FLOATS_WORKS
	var drives := 1.0
	var _places: PackedVector3Array
	var _toward: PackedVector3Array
	var _wander := 0.0
	var _lasts := 1.0
	var _off := Vector3.ZERO
	var _goes := Vector3.ZERO
	var _push := 0.0
	var _next := 0.0
	var _phases := PackedFloat32Array()
	var _r := RandomNumberGenerator.new()

	func _init(places: PackedVector3Array, toward: PackedVector3Array, wander: float, lasts: float, salt: int) -> void:
		_places = places
		_toward = toward
		_wander = wander
		_lasts = lasts
		_r.seed = hash([salt, "keeps"])
		for k in 9:
			_phases.append(_r.randf() * TAU)

	func _in(list: PackedVector3Array, s: float) -> Vector3:
		return Passes.turned_through(list, clampf(s / _lasts, 0.0, 1.0)) if list.size() > 1 else list[0]

	func on(s: float) -> void:
		spot = _in(_places, s)
		var moves := (_in(_places, s + 0.25) - _in(_places, s - 0.25)) / 0.5
		var way := _in(_toward, s) - spot if not _toward.is_empty() else face
		way.y *= LEVEL
		if way.length() > 1e-6:
			face = way.normalized().rotated(Vector3.UP, LOOKS * (sin(s * 0.43 + _phases[0]) + 0.5 * sin(s * 1.13 + _phases[1])))
		var dt := STEP / FINE
		for _k in FINE:
			_next -= dt
			if _next <= 0.0:
				# (it judges where the water will have it by, and pushes the other way; near enough, it only stirs)
				var by := (_off + _goes * 1.2).dot(face) / maxf(_wander, 1e-9)
				_push = -signf(by) * clampf(absf(by) * 1.3, 0.4, 1.0) if absf(by) > 0.2 else _r.randf_range(-0.2, 0.2)
				_next = _r.randf_range(APART.x, APART.y)
			var water := Vector3(sin(s * 0.37 + _phases[2]) + 0.6 * sin(s * 0.91 + _phases[3]),
				0.6 * sin(s * 0.29 + _phases[4]) + 0.4 * sin(s * 0.77 + _phases[5]),
				sin(s * 0.41 + _phases[6]) + 0.6 * sin(s * 0.83 + _phases[7])) * CARRIED
			var aside := _off - face * _off.dot(face)
			_goes += ((water + Vector3.DOWN * SINKS + face * _push * PUSHES) * _wander - aside * HELD - _goes * DRAG) * dt
			_off += _goes * dt
			_push *= exp(-dt * SPENT)
		at = spot + _off
		var swims := clampf(moves.dot(face) / SWIMS, -1.0, 1.0)
		var hard := _push + swims
		works = lerpf(works, clampf(absf(hard) + moves.length() / SWIMS * 0.4, 0.0, 1.0) * (1.0 - FLOATS_WORKS) + FLOATS_WORKS,
			0.45)
		drives = lerpf(drives, 1.0 if hard >= -0.04 else -1.0, 0.5)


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
# never still, and never starting over; run backward where it backs.
static func _worked(t: Led, works: PackedFloat32Array, over: float) -> void:
	t.works = _evened(works, over)
	var sum := 0.0
	for i in t.works.size():
		t.beaten.append(sum)
		sum += (lerpf(0.5, 1.3, t.works[i]) * (t.drives[i] if not t.drives.is_empty() else 1.0)
			+ (QUICKENS * t.stems[i] if not t.stems.is_empty() else 0.0)) * STEP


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
	var slows := float(led.get("slows", 0.0))
	if slows > 0.0:
		for k in n:
			# (never quite still: it is alive, and what is after its turn goes on from there)
			var left := maxf(1.0 - slows * smoothstep(0.0, 1.0, (STEP * k - ROUND) / lasts), SLOWS_TO)
			speed[k] *= left
			works[k] *= lerpf(0.35, 1.0, left)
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
	for k: String in ["camera", "stands", "toward", "keeps", "faces"]:
		for p: Variant in d.get(k, []) if d.get(k) is Array else []:
			if not p is Array or (p as Array).size() != 3 or (p as Array).any(func(v: Variant) -> bool: return not Schema.is_number(v)):
				out.append("%s.%s: each is three numbers" % [at, k])
				break
	if (d.get("camera", []) as Array).is_empty() == (d.get("stands", []) as Array).is_empty():
		out.append("%s: either `camera`, one place or more, each [right, up, ahead], or `stands`, each [x, y, z]" % at)
	for b: Variant in d.get("bars", []) if d.get("bars") is Array else []:
		if not b is Array or (b as Array).size() != 7 or (b as Array).any(func(v: Variant) -> bool: return not Schema.is_number(v)):
			out.append("%s.bars: each is seven numbers, [x, y, z, x, y, z, how thick]" % at)
			break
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
		"floats": bool(led["floats"]), "rides": float(led.get("rides", 0.0)), "noses": float(led.get("noses", 0.0)) * 0.01,
			"shadows": bool(led.get("shadows", false)),
			"slows": float(led.get("slows", 0.0)), "kicks": float(led["kicks"]),
			"wander": float(led["wander"]) * 0.01}
	var camera := PackedVector3Array()
	for p: Array in led["camera"]:
		camera.append(Vector3(float(p[0]), float(p[1]), float(p[2])) * 0.01)
	out["camera"] = camera
	for k: String in ["toward", "stands", "keeps", "faces"]:
		var places := PackedVector3Array()
		for p: Array in led.get(k, []):
			places.append(place.call(p))
		out[k] = places
	var bars: Array[Array] = []
	for b: Array in led.get("bars", []):
		bars.append([place.call(b.slice(0, 3)), place.call(b.slice(3, 6)), float(b[6]) * 0.005])
	out["bars"] = bars
	out["shown"] = led.get("shown", [])
	out["shines"] = (led["shines"] as Array).map(func(m: Variant) -> float: return float(m) * 0.01)
	return out

extends RefCounted
class_name Flights

## Flights - how a note's small agents fly over what stands ([SmallAgent]), as a pure function of show time, the number they are
## drawn by and their own values: a render, a scrub and the live show see them in one place at one moment.
##
## A ROUTINE IS A CHAIN OF TRACKS, WRITTEN AS DATA. Each kind of routine is a file of data/routines/ ([constant SHAPE], [method
## row]): the tracks its first agent flies one after another ([constant TRACKS] - in from outside the city, a hover round a point,
## a sweep, a spiral, loops, out again), where its way begins ([constant FROM]), and how the others flying it keep with the first
## ([constant KEEPS]: each its own way, in a V, on its path, turning round it). The tracks, keeps and starts are the motion
## primitives, here in code; a new kind is a new file of those already here. A track hands over to the next where it ends,
## heading as it went, so a chain flies as one curve.
##
## A schedule drawn across the show ([method plan]): an appearance every so often - each agent comes about every `often` seconds,
## and the sky is empty a while between - led by an agent drawn by how often it comes, flying a routine drawn by that agent's own
## weights ([method SmallAgent.weights_of], in its kind's order: the draw's) among those it can fly with the agents there are; the
## first is one that says `first` where enough fly to fly it. Where a cloud deck hangs over the city (`cloud_deck`, an AABB), a
## kind marked `deck` is flown up in it, and now and then one marked `high` is flown at its height. Every arrival starts outside
## the city, past where a camera circling it stands, and every leaving ends there.
##
## A world may be wider than any eye sees, so where the shots are known ahead some appearances are a crossing of the frame itself
## ([method before_eye]). None comes into a shot before the eye has had it to itself a while ([method ShownShots.settled]).
##
## A flight ([Flight]) is a curve through waypoints in time - Hermite, its velocity at each waypoint the mean of the chords either
## side weighted by their times, so neither speed nor heading ever jumps - each leg timed by the pace it is flown at; or another's
## flight with a place kept by it. Over it each agent wanders a little at random, as much as its `wander` says: slow drifts drawn
## from its own number, smooth and seeded, so random motion stays on its track. A body follows its head: point i of its spine is
## where the head was a little before ([method spine]), banked into the turn its path makes there.
##
## Over a city, each flight keeps clear of what stands ([method kept_clear], [Skyline]): its head lifted smoothly where its way
## would come near a roof or the ground and swerved away from what rises beside it, so its body, which follows its head, bends
## round and over too.
##
## Use: [method plan] once per number, agents and box (waypoints and their times only), [method kept_clear] over what stands,
## then for each agent each frame [method flying] and [method spine].
##
## Test: tests/world/flights_unit.gd.

## The tracks a routine's chain is made of, each laid where the one before ended and heading as it went.
const TRACKS := {
	"arrive": {"label": "Arrive",
		"blurb": "In from outside the city, coming down from higher and straightening out before where the routine begins."},
	"hover": {"label": "Hover",
		"blurb": "Circles, figure-eights and loops round a point for about as long as the agent stays, bobbing."},
	"glance": {"label": "Glance", "blurb": "A short hover on its way: a loop or a circle or two."},
	"turn": {"label": "Turn away", "blurb": "Part of a circle, rising, turning away from where it was."},
	"sweep": {"label": "Sweep", "blurb": "A wide sweep round over the middle of the city, rising."},
	"spiral": {"label": "Spiral", "blurb": "Round one center, rising, the nearer round more often in the same time."},
	"curve": {"label": "Curve", "blurb": "A lazy curve one way over the city; the next curve goes the other."},
	"tumble": {"label": "Tumble", "blurb": "Two or three loops and turns, each the other way from the one before."},
	"weave": {"label": "Weave", "blurb": "In and out of the cloud deck's floor in turns that climb into it and dip back out under it, now and then a loop up through it."},
	"leave": {"label": "Leave", "blurb": "Out of the city the way it heads, rising, gathering pace."},
}

## How the others flying a routine keep with the first: each laying its own way ([constant FROM] says where each begins), or a
## place kept by the first's flight. `wander` is how much of its own wander each keeps there (a formation holds its places).
const KEEPS := {
	"own": {"label": "Each its own", "wander": 1.0,
		"blurb": "Each flies the chain on its own way, beginning where the routine places it, a little after the one before."},
	"wing": {"label": "In formation", "wander": 0.25, "blurb": "A V on the first, or one behind another."},
	"trail": {"label": "On its path", "wander": 1.0, "blurb": "Each on the first's path, a little after the one before."},
	"twine": {"label": "Twined", "wander": 0.5,
		"blurb": "All turning round a middle flown by none of them, apart by equal turns, the distance between them breathing."},
	"escort": {"label": "Escorted", "wander": 1.0, "blurb": "The next chases the first on its path; the last spirals round it."},
}

## Where a routine's way begins ([method _leg]).
const FROM := {
	"point": {"label": "A point",
		"blurb": "Each beside a point near the middle, coming in from one side, side by side where there are more."},
	"round": {"label": "All round", "blurb": "Each from its own side round one center, at its own distance from it."},
	"sweep": {"label": "A wide circle", "blurb": "On a wide circle round the middle."},
	"across": {"label": "Across", "blurb": "Near the middle, crossing it."},
	"under": {"label": "Under the deck", "blurb": "Under the cloud deck's floor, crossing toward the middle."},
}

## What a routine that is flown says beside its name ([constant Routines.SCHEMA]): the tracks its first flies, how the others keep
## with it and where its way begins, how many fly it and how fast; how often an agent flies it is the agent's own ([SmallAgent]).
const SHAPE := {"type": "record", "fields": {
	"chain": {"type": "list", "required": true, "of": {"type": "ref", "to": "tracks"},
		"blurb": "The tracks its first flies one after another ([constant TRACKS]), arriving first and leaving last."},
	"keep": {"type": "ref", "to": "keeps", "required": true,
		"blurb": "How the others flying it keep with the first ([constant KEEPS])."},
	"from": {"type": "ref", "to": "starts", "required": true, "blurb": "Where its way begins ([constant FROM])."},
	"least": {"type": "count", "required": true, "blurb": "The fewest that fly it."},
	"most": {"type": "count", "required": true, "blurb": "The most that fly it."},
	"pace": {"type": "share", "required": true, "blurb": "Its speed, as a share of theirs."},
	"leaving": {"type": "share", "default": 1.0, "blurb": "Its leaving's speed, as a share of its pace."},
	"stay": {"type": "share", "default": 1.0, "blurb": "How long its hovers last, as a share of each agent's Stay."},
	"first": {"type": "toggle", "default": false, "blurb": "A schedule begins with it where enough fly to fly it."},
	"deck": {"type": "toggle", "default": false, "blurb": "Flown only up in a cloud deck, where one hangs."},
	"high": {"type": "toggle", "default": false, "blurb": "Flown now and then at a cloud deck's height."}}}
## How often a routine marked `high` is flown at a cloud deck's height, and how far into the deck from its floor (a share).
const AT_DECK := 0.3
const DECK_DEPTH := 0.3
## How many points a spine has, head first.
const POINTS := 20
## How far out an arrival starts and a leaving ends: this many of the city's half-widths from its middle, and an agent's length
## more - past the corners of its box, and past where the camera circling it stands ([CirclingPart]: 1.7 half-widths out).
const OUT := 2.3
## How much an agent banks for its path's turn (by the turn's curvature times its length), and the most it banks (radians).
const BANK := 0.9
## How far a flier keeps over roofs and the ground, a share of its length.
const CLEAR := 0.35
const MOST_BANK := 1.1
## How many spine points either side a bank is eased over.
const BANK_EASE := 3
## How many spine points either side a bend is read over.
const BEND_OVER := 3
## The soonest the first appearance starts (s), after the show's name; the least time from one appearance gone to the next, as
## a share of the time between appearances: the sky is empty a while between.
const SOONEST := 6.0
const BETWEEN := 0.3
## The most appearances a plan has.
const MOST_APPEARANCES := 400
## A city's width where nothing stands yet (m), and how tall it is.
const WIDTH := 2.4
const TALL := 0.3
## A wander's slow drifts: their rates (radians a second, each drawn a little faster or slower), how much less it wanders up and
## down than across, and how far it wanders at most (lengths of it, at a wander of 1).
const DRIFT_RATES := [0.53, 1.31, 0.41, 1.07, 0.61, 1.19]
const DRIFT_UP := 0.5
const DRIFT_MOST := 0.8


## One agent as the routines fly it: its length (m), speed (m/s), the height it flies at over the ground (m), about how often it
## comes and how long it hovers (s), how much it wanders (a share of its length), and how often it flies each kind of routine.
class Flier:
	var length := 0.32
	var speed := 0.4
	var height := 0.55
	var often := 120.0
	var stay := 12.0
	var wander := 0.0
	## The largest it is ever seen, a share of the frame's width: never nearer the eye than that. 0: as it comes.
	var seen := 0.0
	## Where in the show it comes, once and no other time, a share of its length ([method once]); 0: as its routines say.
	var once := 0.0
	var weights := {}
	## How much of what the water does to a fish it does to it ([method LedWay.gives]).
	var gives := 1.0
	## What it is known as: its name, and its key in the episode's plan ([method led]).
	var names := PackedStringArray()


## One agent's flight: its own waypoints in time ([member times], [member points], [member vels]), or a place kept by another's
## ([member lead]); with a wander laid over either ([member drift]).
class Flight:
	var times := PackedFloat32Array()
	var points := PackedVector3Array()
	var vels := PackedVector3Array()
	## The flight it keeps a place by (null: its own): [member behind] seconds after it, [member side] to the right of its path
	## and [member lift] over it (m), turning round it [member radius] (m) from [member phase] at [member turn] (radians a
	## second), the radius breathing by [member breath] (a share).
	var lead: Flight = null
	var behind := 0.0
	var side := 0.0
	var lift := 0.0
	var radius := 0.0
	var phase := 0.0
	var turn := 0.0
	var breath := 0.0
	## Where it hovers round, between when (s), and how far from there its coils reach (m): a hover's.
	var held_at := Vector3.ZERO
	var held := Vector2.ZERO
	var held_reach := 0.0
	## The tracks of its own way, in order, and when each begins (s).
	var tracks := PackedStringArray()
	var track_times := PackedFloat32Array()
	## How far it wanders off its track (m), and its drifts' phases and rates.
	var drift := 0.0
	var drift_phase := PackedFloat32Array()
	var drift_rate := PackedFloat32Array()
	## The way it faces and how it banks (radians) at each of [member times], where that is its own affair ([LedWay]); none, the
	## way it goes.
	var faces := PackedVector3Array()
	var banks := PackedFloat32Array()
	## When it is gone (s): past its last waypoint and its body out after it.
	var gone := INF
	## What stands under it, and how far over it it keeps (m): its way bent over and round what stands ([method Skyline.steer]).
	var sky: Skyline = null
	var clear := 0.0

	## Where its head is at show time [param t], wandering, kept clear of what stands: before its first waypoint coming
	## straight on to it, after its last going straight on.
	func at(t: float) -> Vector3:
		var p := on_track(t) + wandered(t)
		return sky.steer(p, clear, track_velocity(t)) if sky != null else p

	## Where its head is at show time [param t] on its track alone.
	func on_track(t: float) -> Vector3:
		if lead != null:
			var tl := t - behind
			var p := lead.at(tl)
			if is_zero_approx(side) and is_zero_approx(lift) and is_zero_approx(radius):
				return p
			var fw := lead.track_velocity(tl)
			fw = fw.normalized() if fw.length() > 1e-5 else Vector3.FORWARD
			var right := fw.cross(Vector3.UP)
			right = right.normalized() if right.length() > 1e-4 else Vector3.RIGHT
			var up := right.cross(fw)
			var a := phase + turn * tl
			var r := radius * (1.0 + breath * sin(tl * 0.9 + phase))
			return p + right * (side + r * cos(a)) + up * (lift + r * sin(a))
		var n := times.size()
		if n == 0:
			return Vector3.ZERO
		if t <= times[0]:
			return points[0] + vels[0] * (t - times[0])
		if t >= times[n - 1]:
			return points[n - 1] + vels[n - 1] * (t - times[n - 1])
		var j := clampi(times.bsearch(t, true) - 1, 0, n - 2)
		var h := times[j + 1] - times[j]
		var s := (t - times[j]) / h
		var s2 := s * s
		var s3 := s2 * s
		return points[j] * (2.0 * s3 - 3.0 * s2 + 1.0) + vels[j] * (h * (s3 - 2.0 * s2 + s)) \
			+ points[j + 1] * (3.0 * s2 - 2.0 * s3) + vels[j + 1] * (h * (s3 - s2))

	## How far off its track it has wandered at show time [param t] (m), never more than [member drift]: slow drifts, two a
	## direction.
	func wandered(t: float) -> Vector3:
		if drift <= 0.0 or drift_phase.size() < 6:
			return Vector3.ZERO
		var w := PackedFloat32Array()
		w.resize(3)
		for k in 3:
			w[k] = sin(t * drift_rate[2 * k] + drift_phase[2 * k]) + 0.6 * sin(t * drift_rate[2 * k + 1] + drift_phase[2 * k + 1])
		return Vector3(w[0], w[1] * DRIFT_UP, w[2]) * (drift / (1.6 * sqrt(2.0 + DRIFT_UP * DRIFT_UP)))

	## Its head's velocity at show time [param t] (m/s).
	func velocity(t: float) -> Vector3:
		if lead != null or drift > 0.0:
			return (at(t + 0.02) - at(t - 0.02)) / 0.04
		return track_velocity(t)

	## Its head's velocity on its track alone at show time [param t] (m/s): where a place is kept by it, the way it heads.
	func track_velocity(t: float) -> Vector3:
		if lead != null:
			return (on_track(t + 0.02) - on_track(t - 0.02)) / 0.04
		var n := times.size()
		if n == 0:
			return Vector3.ZERO
		if t <= times[0]:
			return vels[0]
		if t >= times[n - 1]:
			return vels[n - 1]
		var j := clampi(times.bsearch(t, true) - 1, 0, n - 2)
		var h := times[j + 1] - times[j]
		var s := (t - times[j]) / h
		var s2 := s * s
		return (points[j] * (6.0 * s2 - 6.0 * s) + points[j + 1] * (6.0 * s - 6.0 * s2)) / h \
			+ vels[j] * (3.0 * s2 - 4.0 * s + 1.0) + vels[j + 1] * (3.0 * s2 - 2.0 * s)

	## When it reaches its first waypoint (s).
	func begins() -> float:
		return lead.begins() + behind if lead != null else (times[0] if not times.is_empty() else 0.0)

	## When it reaches its last waypoint (s), outside the city: after that it only goes on straight.
	func ends() -> float:
		return lead.ends() + behind if lead != null else (times[times.size() - 1] if not times.is_empty() else 0.0)


## One appearance: its routine, when it starts and when the last of it is gone (s), and each agent's flight in it (an agent's
## index among those planned -> its [Flight]).
class Appearance:
	var routine := ""
	var high := false   # flown at the cloud deck's height
	var there := false  # there from its shot's first moment, never coming into it
	var start := 0.0
	var end := 0.0
	var flights := {}


## Where an agent flies and how, worked out from the box what stands fills and its own values.
class Over:
	var mid := Vector3.ZERO   # over the middle of what stands, at the height it flies
	var half := WIDTH * 0.5   # half the width of what stands (m)
	var box := AABB()         # what stands (m)
	var size := 0.32          # its length (m)
	var speed := 0.4          # its speed (m/s)
	var stay := 12.0          # how long a hover lasts (s)
	var out := 3.1            # how far from the middle an arrival starts and a leaving ends (m)
	var deck := AABB()        # the band a cloud deck fills (m), empty for none

	## The same, flying at [param y] (m) in place of its own height.
	func at_height(y: float) -> Over:
		var o := Over.new()
		o.mid = Vector3(mid.x, y, mid.z)
		o.half = half
		o.box = box
		o.size = size
		o.speed = speed
		o.stay = stay
		o.out = out
		o.deck = deck
		return o


## What one way is laid from: where it flies ([member over]), drawn by [member r], at [member pace] (its leaving at [member
## leaving] of it); its routine's start and
## heading there ([member start], [member heading]), which way it turns ([member sense]), the point it hovers round or the
## center it spirals round ([member center]), how far round it ([member radius]) and, for a spiral, the routine's own radius
## ([member base]) and turns.
class Leg:
	var over: Over
	var r: RandomNumberGenerator
	var pace := 1.0
	var leaving := 1.0
	var start := Vector3.ZERO
	var heading := Vector3.FORWARD
	var sense := 1.0
	var center := Vector3.ZERO
	var radius := 0.3
	var base := 0.3
	var turns := 2.0


## Waypoints as they are laid: each with the pace it is flown at, the way it heads at the last (level, a unit), and where each
## track began (the index of its first waypoint).
class Way:
	var pts := PackedVector3Array()
	var paces := PackedFloat32Array()
	var fw := Vector3.FORWARD
	var tracks := PackedStringArray()
	var marks := PackedInt32Array()
	var held := Vector2i(-1, -1)

	func at() -> Vector3:
		return pts[pts.size() - 1]

	## A track [param name] begins at the last waypoint laid.
	func mark(name: String) -> void:
		tracks.append(name)
		marks.append(maxi(pts.size() - 1, 0))

	## On to [param p] at [param pace], heading the way it went there.
	func go(p: Vector3, pace: float) -> void:
		if not pts.is_empty():
			var d := p - at()
			d.y = 0.0
			if d.length() > 1e-5:
				fw = d.normalized()
		pts.append(p)
		paces.append(pace)

	## Round a circle of radius [param r] from where it is, to one side ([param sense] 1) or the other (-1), [param turns]
	## times, rising [param rise] (m) over it and bobbing [param bob] (m) twice a turn: a whole turn ends where it began, heading
	## as it did.
	func circle(r: float, sense: float, turns: float, rise: float, bob: float, pace: float) -> void:
		var s := at()
		var e2 := fw
		var e1 := fw.cross(Vector3.UP).normalized() * sense
		var mid := s - e1 * r
		var n := maxi(2, roundi(8.0 * turns))
		var total := TAU * turns
		for k in range(1, n + 1):
			var a := total * float(k) / float(n)
			pts.append(mid + (e1 * cos(a) + e2 * sin(a)) * r + Vector3.UP * (rise * float(k) / float(n) + bob * sin(2.0 * a)))
			paces.append(pace)
		fw = (e2 * cos(total) - e1 * sin(total)).normalized()

	## A loop up and over from where it is, leaning to one side ([param sense] ±1), [param r] its radius: it ends where it began,
	## heading as it did.
	func loop(r: float, sense: float, pace: float) -> void:
		var s := at()
		var w := (Vector3.UP * 0.75 + fw.cross(Vector3.UP).normalized() * sense * 0.66).normalized()
		for k in range(1, 9):
			var a := TAU * float(k) / 8.0
			pts.append(s + (fw * sin(a) + w * (1.0 - cos(a))) * r)
			paces.append(pace)

	## Which way a turn goes from here, as [param sense] would have it (±1) unless it is more than [param near] (m) from
	## [param mid] - then toward it, so turn after turn stays over the city.
	func turning(sense: float, mid: Vector3, near: float) -> float:
		var to := Vector3(mid.x - at().x, 0.0, mid.z - at().z)
		if to.length() <= near:
			return sense
		return 1.0 if fw.cross(to).y > 0.0 else -1.0


# --- the schedule ---------------------------------------------------------------------------------

## Flown routine [param key] ([constant SHAPE]).
static func row(key: String) -> Dictionary:
	return Routines.row(key)


## Every routine there is to fly, by name.
static func kinds() -> PackedStringArray:
	return Routines.keys("fly")


## What an agent's Refine is told of the kinds of routine [param keys], in their order: `{key, label, blurb, chain}` each, its
## chain the tracks it flies in order.
static func told(keys: Array) -> Array:
	var out: Array = []
	for k: String in keys:
		var r := row(k)
		var chain := PackedStringArray()
		for t: Variant in (r["chain"] as Array):
			chain.append(Registry.label(TRACKS, String(t)).to_lower())
		out.append({"key": k, "label": String(r["label"]), "blurb": String(r["blurb"]), "chain": ", ".join(chain)})
	return out


## Every appearance from the show's start to [param until] seconds of [param fliers] drawn by [param seed], over what fills
## [param box] (meters; empty: a city [constant WIDTH] wide at the middle), under the cloud deck filling [param deck] (empty:
## none): each starting about as long after the one before as the agents come between them all, never before it is gone and the
## sky has been empty a while. Each is drawn by its own index, so a later [param until] only adds to the end.
static func plan(seed: int, fliers: Array[Flier], box: AABB, until: float, deck := AABB()) -> Array[Appearance]:
	var out: Array[Appearance] = []
	if fliers.is_empty():
		return out
	var rate := 0.0
	for f in fliers:
		rate += 1.0 / maxf(f.often, 1.0)
	var gap := 1.0 / rate
	var r0 := RandomNumberGenerator.new()
	r0.seed = hash([seed, "small agents first"])
	var t := SOONEST + gap * r0.randf_range(0.1, 0.45)
	var last := ""
	var i := 0
	var decked := deck.size.length() > 0.0
	while t < until and i < MOST_APPEARANCES:
		var r := RandomNumberGenerator.new()
		r.seed = hash([seed, "small agents", i])
		var lead := _leader(r, fliers)
		var routine := _routine(r, fliers, lead, last, i, decked)
		if routine.is_empty():
			t += gap
			i += 1
			continue
		var high := r.randf() < AT_DECK
		var a := appearance(routine, t, _who(r, routine, lead, fliers.size()), r, fliers, box, deck,
			decked and high and bool(row(routine)["high"]))
		out.append(a)
		last = routine
		t = maxf(a.end + gap * BETWEEN, t + gap * r.randf_range(0.7, 1.3))
		i += 1
	return out


## How much of the frame's width a flier is as it crosses it, how far past its sides it comes in and goes out (half widths), and
## how long it takes at least and at most (s).
const SHOWN_SIZE := 0.5
const SHOWN_PAST := 1.9
const SHOWN_TIME := Vector2(5.0, 9.0)
## How many times its own speed one may go to cross in that time: slower, it only drifts through its part of a shot
## ([method _drifting]).
const HURRIES := 2.0
## The most of a shot one flying beside the eye takes up, from the shot's start to its going (s): a long one goes on without it.
const BESIDE_MOST := 21.0
## Once in how many of its comings an agent crosses the frame, and the most times a show.
const SHOWN_ONE_IN := 2.0
const SHOWN_MOST := 8
## How much oftener an agent kept at a distance ([member Flier.seen]) crosses: what it loses by never coming near.
const FAR_OFTENER := 2.0
## How often its size in the frame is asked over an appearance (s), and how far past the frame's sides still counts (half widths).
const SIZED_EVERY := 0.5
const SIZED_PAST := 1.3
## How large in the frame a flier is noticed as it comes into it, and how often that is asked while a shot is new (s).
const NOTICED := 0.06
const NOTICED_EVERY := 0.2
## How many ways a crossing is tried before that stretch of the show goes without.
const SHOWN_TRIES := 160
## One kept far off comes in from this much past the frame's side, its way free to climb, sink and come nearer between these
## shares of how deep it crosses.
const FAR_PAST := 1.3
const FAR_DEEP := Vector2(0.85, 1.9)


## [param plan] with some appearances in place of those they meet: one flier crossing the frame in a shot of [param shots], in at
## one side and out at the other (one too slow for that drifts through its part of a shot, [method _drifting]), as large in it as
## [constant SHOWN_SIZE] says - wherever the eye is, so a world too wide to meet
## anything in by chance still shows what flies over it. At least one a show, and as often as they come ([constant SHOWN_ONE_IN]),
## spread over its [param length] seconds, drawn by [param seed]; never through what stands ([param sky], null for none). One kept
## at a distance ([member Flier.seen]) has no appearance that would bring it nearer, and none has one that comes into a shot still
## new ([method ShownShots.settled]).
static func before_eye(plan: Array[Appearance], fliers: Array[Flier], shots: ShownShots, seed: int, length: float,
		sky: Skyline = null) -> Array[Appearance]:
	var rate := 0.0
	for f in fliers:
		for k: String in f.weights:
			if float(f.weights[k]) > 0.0:
				rate += (FAR_OFTENER if f.seen > 0.0 else 1.0) / maxf(f.often, 1.0)
				break
	if rate <= 0.0 or length < SOONEST + SHOWN_TIME.x:
		return plan
	var many := maxi(clampi(roundi(length * rate / SHOWN_ONE_IN), 1, SHOWN_MOST) - shots.beside.size(), 0)
	var out := plan.filter(func(a: Appearance) -> bool: return not _too_near(a, fliers, shots) and not _through(a, fliers, sky))
	out = out.filter(func(a: Appearance) -> bool: return not too_soon(a, fliers, shots))
	var asked: Array[Appearance] = []
	for row in shots.beside:
		var r := RandomNumberGenerator.new()
		r.seed = hash([seed, "beside the eye", (row["span"] as Vector2).x])
		var lead := _leader(r, fliers)
		asked.append(beside(shots, row, fliers[lead], lead, sky))
	var clear_of := func(a: Appearance) -> bool:
		return not asked.any(func(b: Appearance) -> bool: return a.end > b.start and a.start < b.end)
	out = out.filter(clear_of)
	# (one whose nearest is asked for comes no nearer of itself)
	var most := 0.0
	for row in shots.beside:
		most = maxf(most, float(row["size"]) * 1.2)
	if most > 0.0:
		out = out.filter(func(a: Appearance) -> bool: return _largest(a, fliers, shots) <= most)
	for i in many:
		var r := RandomNumberGenerator.new()
		r.seed = hash([seed, "before the eye", i])
		var part := Vector2(SOONEST + (length - SOONEST) * float(i) / float(many), SOONEST + (length - SOONEST) * float(i + 1)
			/ float(many))
		for _n in SHOWN_TRIES:
			var lead := _leader(r, fliers)
			var a := _crossing(shots, part, fliers[lead], lead, r, sky)
			if a == null or not clear_of.call(a) or too_soon(a, fliers, shots) or most > 0.0 and _largest(a, fliers, shots) \
				> most:
				continue
			out = out.filter(func(b: Appearance) -> bool: return b.end < a.start or b.start > a.end)
			out.append(a)
			break
	out.append_array(asked)
	# (every flier the show lists is seen at least once: one no crossing found room for is lifted over what stands)
	for k in fliers.size():
		if not fliers[k].weights.values().any(func(w: Variant) -> bool: return float(w) > 0.0):
			continue
		if out.any(func(a: Appearance) -> bool: return a.flights.has(k) and a.start < length):
			continue
		var r := RandomNumberGenerator.new()
		r.seed = hash([seed, "seen at least once", k])
		var whole := Vector2(SOONEST, length)
		for n in SHOWN_TRIES:
			var a := _crossing(shots, whole, fliers[k], k, r, sky, n >= SHOWN_TRIES / 2)
			if a == null or not clear_of.call(a):
				continue
			out = out.filter(func(b: Appearance) -> bool: return b.end < a.start or b.start > a.end)
			out.append(a)
			break
		if not out.any(func(a: Appearance) -> bool: return a.flights.has(k)):
			push_warning("Flights: small agent %d never crosses the frame: no settled shot of %.0f s has room for it" % [k,
				SHOWN_TIME.x])
	out.sort_custom(func(a: Appearance, b: Appearance) -> bool: return a.start < b.start)
	return out


## Flier [param f] (the [param k]th) beside the eye of [param shots] through the shot [param row] names ([member
## ShownShots.beside]): in from its side once the shot is settled, held a while where the frame shows it whole, going as the eye
## goes, then down and away toward its place, over what stands ([param sky], null for none).
static func beside(shots: ShownShots, row: Dictionary, f: Flier, k: int, sky: Skyline) -> Appearance:
	const STEPS := 20
	# (in by this much of its way, and gone on from this much; where it is held, in half widths and half heights)
	const HELD := Vector2(0.36, 0.56)
	# (the most of the shot it takes from the frame's side to where it is held, and of what is left of the shot then)
	const COMES := Vector2(0.25, 0.4)
	const HOLDS := Vector2(0.34, 0.3)
	var span: Vector2 = row["span"]
	span.y = minf(span.y, span.x + BESIDE_MOST)
	var side := float(row["side"])
	var to: Vector3 = row["to"]
	var enters := float(row["settled"])
	# (how much of its way in is still out of the frame: its nose at the side at the end of that)
	var hidden := 0.0
	while hidden < HELD.x * 0.9:
		var off := _aside(hidden / HELD.x)
		if HOLDS.x + 1.35 * off - float(row["size"]) / (1.0 + 0.5 * off) <= 1.0:
			break
		hidden += 0.005
	var comes := minf(minf((span.y - span.x) * COMES.x, (span.y - enters) * COMES.y),
		(enters - span.x) * (HELD.x - hidden) / maxf(hidden, 0.01))
	var held := enters + comes
	var begins := held - comes * HELD.x / (HELD.x - hidden)
	var flight := Flight.new()
	for j in STEPS + 1:
		var at := lerpf(begins, span.y, float(j) / STEPS)
		var u := HELD.x * (at - begins) / (held - begins) if at < held else lerpf(HELD.x, 1.0, (at - held) / (span.y - held))
		var s := shots.eye.call(clampf(at, span.x + 0.01, span.y - 0.01)) as EyeShot
		var wide := wide_of(s, shots.aspect)
		var away := _aside(u / HELD.x)
		var deep := f.length / (float(row["size"]) * 2.0 * wide) * (1.0 + 0.5 * away)
		var rocked := (at - span.x) / (span.y - span.x) * TAU
		var rock := sin(rocked * 1.5)
		var p := s.transform() * Vector3(side * (HOLDS.x + 1.35 * away + 0.05 * rock) * wide * deep,
			(HOLDS.y + 0.25 * away + 0.04 * sin(rocked * 2.3)) * wide / shots.aspect * deep, -deep)
		var gone := maxf(u - HELD.y, 0.0) / (1.0 - HELD.y)
		p = p.lerp(to, gone * gone * (2.0 - gone))
		if sky != null:
			p.y = maxf(p.y, sky.top_at(p.x, p.z) + f.length * CLEAR)
		flight.points.append(p)
		flight.times.append(at)
	flight.vels.resize(STEPS + 1)
	for j: int in [0, STEPS]:
		var a := maxi(j - 1, 0)
		var b := mini(j + 1, STEPS)
		flight.vels[j] = (flight.points[b] - flight.points[a]) / (flight.times[b] - flight.times[a])
	_bend_through(flight)
	flight.tracks = PackedStringArray(["beside"])
	flight.track_times = PackedFloat32Array([begins])
	flight.gone = span.y + 3.0
	var out := Appearance.new()
	out.routine = "beside"
	out.start = begins - 1.0
	out.end = flight.gone
	out.flights[k] = flight
	return out


# How far aside of where it is held one beside the eye still is (1 to 0), `x` of its way in gone: easing to it.
static func _aside(x: float) -> float:
	var left := clampf(1.0 - x, 0.0, 1.0)
	return left * left * (1.5 - 0.5 * left)


# The way `way` a creature leads the camera on, as it is flown, its turn begun at show time `since`: one the water moves `gives`
# of what it does a fish ([method LedWay.gives]).
static func _led_flight(way: LedWay.Led, since: float, gives: float) -> Flight:
	var f := Flight.new()
	f.points = way.at
	f.faces = way.faces
	f.banks = way.banks
	if gives < 1.0:
		f.points = way.at.duplicate()
		f.faces = way.faces.duplicate()
		f.banks = way.banks.duplicate()
		for i in way.at.size():
			f.points[i] = way.still_at[i].lerp(way.at[i], gives)
			f.faces[i] = way.still_faces[i].slerp(way.faces[i].normalized(), gives)
			f.banks[i] = lerpf(way.still_banks[i], way.banks[i], gives)
	var n := way.at.size()
	f.times.resize(n)
	f.vels.resize(n)
	for i in n:
		f.times[i] = since - LedWay.ROUND + LedWay.STEP * i
		f.vels[i] = (f.points[mini(i + 1, n - 1)] - f.points[maxi(i - 1, 0)]) \
			/ (LedWay.STEP * (2.0 if i > 0 and i < n - 1 else 1.0))
	f.tracks = PackedStringArray(["led"])
	f.track_times = PackedFloat32Array([since])
	f.gone = since + way.lasts + LedWay.ROUND
	return f


## The ways flier [param f] (the [param k]th) leads the eye of [param shots] ([member ShownShots.led]) in a show [param length]
## seconds long, an appearance each from its shot's start to its end; none where it leads none.
static func led(shots: ShownShots, f: Flier, k: int, length: float) -> Array[Appearance]:
	var out: Array[Appearance] = []
	if shots == null:
		return out
	for lead in shots.led:
		var track := lead.track as LedWay.Led
		if not f.names.has(lead.by):
			continue
		var span := lead.span
		var a := Appearance.new()
		a.routine = "led"
		a.start = span.x
		a.end = minf(span.y, length) if length > 0.0 else span.y
		a.flights[k] = _led_flight(track, span.x, f.gives)
		out.append(a)
	return out


## Whether any of [param fliers] comes into the frame of [param shots] in [param a] while a shot is still new ([method
## ShownShots.settled]), large enough to be noticed; one the eye had in view already only goes on.
static func too_soon(a: Appearance, fliers: Array[Flier], shots: ShownShots) -> bool:
	if a.there:
		return false
	for k: int in a.flights:
		var flight := a.flights[k] as Flight
		var long := fliers[k].length
		for i in shots.spans.size():
			var until := minf(shots.settled(i), minf(flight.gone, a.end))
			var t := maxf(shots.spans[i].x, maxf(a.start, 0.0))
			if t >= until:
				continue
			var was := t > a.start and t > 0.05 and _noticed(flight, long, shots, t - 0.05)
			while t < until:
				var now := _noticed(flight, long, shots, t)
				if now and not was:
					return true
				was = now
				t += NOTICED_EVERY
	return false


# Whether `flight`'s flier, `long` (m), is in the frame at `t` (s) and large enough there to be noticed.
static func _noticed(flight: Flight, long: float, shots: ShownShots, t: float) -> bool:
	var s := shots.eye.call(t) as EyeShot
	var p := flight.at(t)
	if size_seen(p, long, s, shots.aspect) < NOTICED:
		return false
	var q := s.transform().affine_inverse() * p
	var wide := wide_of(s, shots.aspect)
	return q.z >= 0.0 or absf(q.x) < -q.z * wide + long * 0.5 and absf(q.y) < -q.z * wide / shots.aspect + long * 0.5


# Whether any of [param fliers] would fly through the band of a world bent onto one ([method Skyline.meets]) in [param a].
static func _through(a: Appearance, fliers: Array[Flier], sky: Skyline) -> bool:
	if sky == null:
		return false
	for k: int in a.flights:
		var flight := a.flights[k] as Flight
		var t := flight.begins()
		var was := flight.at(t)
		while t < flight.ends():
			t += SIZED_EVERY
			var now := flight.at(t)
			if sky.meets(was, now, fliers[k].length * CLEAR):
				return true
			was = now
	return false


# The most of the frame of [param shots] any of [param fliers] fills in [param a].
static func _largest(a: Appearance, fliers: Array[Flier], shots: ShownShots) -> float:
	var most := 0.0
	for k: int in a.flights:
		var flight := a.flights[k] as Flight
		var t := maxf(flight.begins(), 0.0)
		while t <= flight.ends():
			most = maxf(most, size_seen(flight.at(t), fliers[k].length, shots.eye.call(t) as EyeShot, shots.aspect))
			t += SIZED_EVERY
	return most


# Whether [param a] brings any of [param fliers] larger into the frame of [param shots] than it is to be seen.
static func _too_near(a: Appearance, fliers: Array[Flier], shots: ShownShots) -> bool:
	for k: int in a.flights:
		var f := fliers[k]
		if f.seen <= 0.0:
			continue
		var flight := a.flights[k] as Flight
		var t := maxf(flight.begins(), 0.0)
		while t <= flight.ends():
			if size_seen(flight.at(t), f.length, shots.eye.call(t) as EyeShot, shots.aspect) > f.seen:
				return true
			t += SIZED_EVERY
	return false


## How much of the frame's width what is [param long] (m) at [param p] fills, seen by [param s] in a frame [param aspect] wide by
## tall; 0 out of it.
static func size_seen(p: Vector3, long: float, s: EyeShot, aspect: float) -> float:
	var q := s.transform().affine_inverse() * p
	if q.z >= 0.0:
		return long if q.length() < long else 0.0
	var wide := wide_of(s, aspect)
	if absf(q.x) > -q.z * wide * SIZED_PAST + long or absf(q.y) > -q.z * wide / aspect * SIZED_PAST + long:
		return 0.0
	return long / (-q.z * 2.0 * wide)


## Half of what [param s] sees across at a meter off, in a frame [param aspect] wide by tall.
static func wide_of(s: EyeShot, aspect: float) -> float:
	var half := tan(deg_to_rad(s.fov * 0.5))
	return half if Cameras.keep(aspect) == Camera3D.KEEP_WIDTH else half * aspect


# Flier [param f] (the [param k]th) crossing the frame within [param part] of the show (s), as [param r] draws it; null where the
# shot drawn is too short or what stands is in the way. [param lift]: a point under the roofs is raised over them, and only what
# stands between the eye and it stops it.
static func _crossing(shots: ShownShots, part: Vector2, f: Flier, k: int, r: RandomNumberGenerator, sky: Skyline,
		lift := false) -> Appearance:
	var fits := PackedVector2Array()
	var weights := PackedFloat32Array()
	# (it comes nearest at this share of how deep it crosses)
	const NEAREST := 0.8
	var size := f.seen * NEAREST if f.seen > 0.0 else SHOWN_SIZE
	# (one far off crosses more of the sky, and is let take as much longer)
	var past := FAR_PAST if f.seen > 0.0 else SHOWN_PAST
	var own_time := past * f.length / size / maxf(f.speed, 0.02)
	var least := clampf(own_time * 0.5, SHOWN_TIME.x, SHOWN_TIME.x * SHOWN_SIZE / size) if f.seen > 0.0 else SHOWN_TIME.x
	for i in shots.spans.size():
		var own := Vector2(maxf(shots.settled(i), part.x), minf(shots.spans[i].y, part.y))
		if own.y - own.x >= least:
			fits.append(own)
			weights.append(own.y - own.x)
	if fits.is_empty():
		return null
	var here := fits[r.rand_weighted(weights)]
	var mid_eye := shots.eye.call((here.x + here.y) * 0.5) as EyeShot
	var wide := wide_of(mid_eye, shots.aspect)
	var tall := wide / shots.aspect
	var deep := f.length / (size * 2.0 * wide)
	var took := clampf(own_time, least, minf(SHOWN_TIME.y * maxf(SHOWN_SIZE / size, 1.0), here.y - here.x))
	if own_time > took * HURRIES:
		return _drifting(shots, here, f, k, r, sky, deep, lift)
	var t0 := r.randf_range(here.x, here.y - took)
	var sense := 1.0 if r.randf() < 0.5 else -1.0
	var from_y := r.randf_range(0.1, 0.45)
	var to_y := r.randf_range(0.2, 0.6)
	var from_deep := 1.15
	var to_deep := 1.15
	if f.seen > 0.0:
		from_y = r.randf_range(-0.5, 1.0)
		to_y = r.randf_range(-0.5, 1.0)
		from_deep = r.randf_range(FAR_DEEP.x, FAR_DEEP.y)
		to_deep = r.randf_range(FAR_DEEP.x, FAR_DEEP.y)
	var nearer := r.randf_range(NEAREST, 1.0)
	const STEPS := 8
	var flight := Flight.new()
	for j in STEPS + 1:
		var u := float(j) / STEPS
		var at := t0 + took * u
		var eye := (shots.eye.call(at) as EyeShot).transform()
		var d := deep * lerpf(lerpf(from_deep, to_deep, u), maxf(nearer, minf(from_deep, to_deep) * NEAREST), sin(PI * u))
		var p := eye * Vector3(sense * lerpf(-past, past, u) * wide * d,
			(lerpf(from_y, to_y, u) - 0.12 * sin(PI * u)) * tall * d, -d)
		if sky != null and p.y < sky.top_at(p.x, p.z) + f.length * CLEAR:
			if not lift:
				return null
			p.y = sky.top_at(p.x, p.z) + f.length * CLEAR
		if sky != null and (j > 0 and not lift and sky.meets(flight.points[j - 1], p, f.length * 0.6)
				or j == STEPS / 2 and sky.meets((shots.eye.call(at) as EyeShot).eye, p, 0.0)):
			return null
		flight.points.append(p)
		flight.times.append(at)
	flight.vels.resize(STEPS + 1)
	for j in STEPS + 1:
		var a := maxi(j - 1, 0)
		var b := mini(j + 1, STEPS)
		flight.vels[j] = (flight.points[b] - flight.points[a]) / (flight.times[b] - flight.times[a])
	_bend_through(flight)
	flight.tracks = PackedStringArray(["cross"])
	flight.track_times = PackedFloat32Array([t0])
	flight.gone = t0 + took + f.length / maxf(flight.vels[STEPS].length(), 0.02) + 0.5
	var out := Appearance.new()
	out.routine = "cross"
	out.start = t0 - 1.0
	out.end = flight.gone
	out.flights[k] = flight
	return out


# Flier `f` (the `k`th), too slow to cross in it, drifting through its part of the shot `here` is in, straight on at its own speed
# and `deep` (m) from the eye of its middle: there as the shot begins and as it ends. Null where what stands is in the way.
static func _drifting(shots: ShownShots, here: Vector2, f: Flier, k: int, r: RandomNumberGenerator, sky: Skyline, deep: float,
		lift: bool) -> Appearance:
	var i := 0
	while i < shots.spans.size() - 1 and shots.spans[i].y < here.y:
		i += 1
	var span := shots.spans[i]
	# (seen on while the next shot dissolves over this one)
	span.y += shots.overs[i + 1] if i + 1 < shots.overs.size() else 0.0
	var eye := shots.eye.call((here.x + here.y) * 0.5) as EyeShot
	var seen_by := eye.transform()
	var wide := wide_of(eye, shots.aspect) * deep
	var mid := seen_by * Vector3(r.randf_range(-0.45, 0.45) * wide, r.randf_range(0.1, 0.5) * wide / shots.aspect, -deep)
	var goes := seen_by.basis.x * (1.0 if r.randf() < 0.5 else -1.0) - seen_by.basis.z * r.randf_range(-0.4, 0.4)
	goes.y = 0.0
	goes = goes.normalized() * f.speed
	const STEPS := 8
	var flight := Flight.new()
	for j in STEPS + 1:
		var at := lerpf(span.x, span.y, float(j) / STEPS)
		flight.points.append(mid + goes * (at - (span.x + span.y) * 0.5))
		flight.times.append(at)
		flight.vels.append(goes)
	if sky != null:
		var up := 0.0
		for p in flight.points:
			up = maxf(up, sky.top_at(p.x, p.z) + f.length * CLEAR - p.y)
		if up > 0.0 and not lift:
			return null
		for j in STEPS + 1:
			flight.points[j].y += up
			if j > 0 and not lift and sky.meets(flight.points[j - 1], flight.points[j], f.length * 0.6):
				return null
		if sky.meets(eye.eye, flight.points[STEPS / 2], 0.0):
			return null
	flight.tracks = PackedStringArray(["cross"])
	flight.track_times = PackedFloat32Array([span.x])
	flight.gone = span.y
	var out := Appearance.new()
	out.routine = "cross"
	out.there = true
	out.start = span.x
	out.end = span.y
	out.flights[k] = flight
	return out


## Where an agent [param f] flies over what fills [param box] under the deck [param deck] (see [method plan]).
static func over_of(f: Flier, box: AABB, deck := AABB()) -> Over:
	var o := Over.new()
	o.deck = deck
	o.box = box if box.size.length() > 0.0 else AABB(Vector3(-WIDTH * 0.5, 0.0, -WIDTH * 0.5), Vector3(WIDTH, TALL, WIDTH))
	o.half = maxf(o.box.size.x, o.box.size.z) * 0.5
	o.size = maxf(f.length, 0.02)
	o.speed = maxf(f.speed, 0.02)
	o.stay = maxf(f.stay, 0.0)
	var high := maxf(f.height, o.box.size.y + o.size * 0.6)
	var c := o.box.get_center()
	o.mid = Vector3(c.x, o.box.position.y + high, c.z)
	o.out = o.half * OUT + o.size
	return o


## Every flight of [param plan] kept clear of [param sky] by its flier's share [constant CLEAR] of its length ([param fliers]).
static func kept_clear(plan: Array[Appearance], fliers: Array[Flier], sky: Skyline) -> void:
	for a in plan:
		for k: int in a.flights:
			var f: Flight = a.flights[k]
			f.sky = sky
			f.clear = fliers[k].length * CLEAR if k < fliers.size() else 0.0


## The agent that leads appearance drawn by [param r] among [param fliers]: the more often one comes, the more often it leads.
static func _leader(r: RandomNumberGenerator, fliers: Array[Flier]) -> int:
	var weights := PackedFloat32Array()
	for f in fliers:
		weights.append(1.0 / maxf(f.often, 1.0))
	return r.rand_weighted(weights)


## The routine appearance [param i] flies, drawn by [param r] from agent [param lead]'s weights (in their order) among those the
## agents there are can fly, never [param last] again where another can: the first is a `first` kind where enough fly it and the
## leader flies it at all. A `deck` kind only where [param decked]. "" where the leader flies none.
static func _routine(r: RandomNumberGenerator, fliers: Array[Flier], lead: int, last: String, i: int, decked: bool) -> String:
	var count := fliers.size()
	var own: Dictionary = fliers[lead].weights
	var keys: Array[String] = []
	var weights := PackedFloat32Array()
	for k: String in own:
		var w := float(own[k])
		if w <= 0.0:
			continue
		var kind := row(k)
		if int(kind["least"]) > count or (bool(kind["deck"]) and not decked):
			continue
		if i == 0 and bool(kind["first"]):
			return k
		keys.append(k)
		weights.append(w)
	if keys.size() > 1 and keys.has(last):
		var at := keys.find(last)
		keys.remove_at(at)
		weights.remove_at(at)
	if keys.is_empty():
		return ""
	return keys[r.rand_weighted(weights)]


## Who flies [param routine] led by [param lead], drawn by [param r] from [param count] agents: as many as it takes, the leader
## first and the rest in a drawn order.
static func _who(r: RandomNumberGenerator, routine: String, lead: int, count: int) -> Array[int]:
	var kind := row(routine)
	var n := r.randi_range(mini(int(kind["least"]), count), mini(int(kind["most"]), count))
	var rest: Array[int] = []
	for k in count:
		if k != lead:
			rest.append(k)
	for k in range(rest.size() - 1, 0, -1):
		var j := r.randi_range(0, k)
		var swap := rest[k]
		rest[k] = rest[j]
		rest[j] = swap
	var out: Array[int] = [lead]
	out.append_array(rest.slice(0, n - 1))
	return out


## An appearance of [param routine] starting at [param start] (s), flown by agents [param who] of [param fliers] (the first
## leading), drawn by [param r] over what fills [param box] - at the cloud deck [param deck]'s height where [param high]: gone
## once the last of its flights is past its last waypoint and its body after it.
static func appearance(routine: String, start: float, who: Array[int], r: RandomNumberGenerator, fliers: Array[Flier],
		box: AABB, deck := AABB(), high := false) -> Appearance:
	var kind := row(routine)
	var a := Appearance.new()
	a.routine = routine
	a.start = start
	a.high = high and deck.size.length() > 0.0
	var decked := deck.size.length() > 0.0
	var keep := String(kind["keep"])
	var from := String(kind["from"])
	if bool(kind["deck"]) and not decked:
		keep = "trail"
		from = "across"
	var overs: Array[Over] = []
	for k in who:
		var o := over_of(fliers[k], box, deck)
		if a.high:
			o = o.at_height(deck.position.y + deck.size.y * DECK_DEPTH)
		elif from == "under":
			o = o.at_height(deck.position.y - o.size * 0.4)
		overs.append(o)
	var pace := float(kind["pace"])
	var chain: Array = kind["chain"]
	var legs := _legs(from, overs, r, pace, float(kind["stay"]))
	for l in legs:
		l.leaving = float(kind["leaving"])
	if keep == "own":
		var lag := 0.0
		for k in who.size():
			var f := flown(_laid(chain, legs[k]), start + lag, overs[k].speed)
			f.held_at = legs[k].center
			f.held_reach = legs[k].radius * 3.2 + overs[k].size * 0.4
			a.flights[who[k]] = f
			lag += r.randf_range(1.2, 2.6) if from == "point" else r.randf() * 0.6
	else:
		var lead := flown(_laid(chain, legs[0]), start, overs[0].speed)
		_keep(keep, a, who, lead, overs, r, pace)
	var keeps := float(Registry.field(KEEPS, keep, "wander", 1.0))
	for k: int in a.flights:
		var f: Flight = a.flights[k]
		var o := overs[who.find(k)]
		_wanders(f, fliers[k], hash([start, k, routine]), 1.0 if f.lead == null else keeps)
		f.gone = f.ends() + o.size / (o.speed * 0.5) + 1.0
	var end := start
	for k: int in a.flights:
		end = maxf(end, (a.flights[k] as Flight).gone)
	a.end = end
	return a


## How far below where it flies one that comes [member Flier.once] rises from, in its own lengths at least, and how long it
## lingers at the top at least (s).
const ONCE_RISE := 4.0
const ONCE_STAY := 6.0


## Flier [param f], agent [param k], come once in a show [param length] seconds long ([member Flier.once]): risen from below what
## stands in [param box] at a point near its middle drawn by [param seed], at its height as the moment comes, lingering a while
## as it drifts, and sunk back down out of sight. Never planned with the rest ([method plan]).
static func once(f: Flier, k: int, box: AABB, length: float, seed: int) -> Appearance:
	var o := over_of(f, box)
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, "once", k])
	var top := o.mid + Vector3(r.randf_range(-0.35, 0.35) * o.half, 0.0, r.randf_range(-0.35, 0.35) * o.half)
	var rise := maxf(o.mid.y - o.box.position.y, o.size * ONCE_RISE)
	var drift := _flat(r.randf() * TAU) * o.size * 1.5
	var up := rise / maxf(o.speed * 0.6, 0.01)
	var stay := maxf(f.stay, ONCE_STAY)
	var at := clampf(f.once, 0.0, 1.0) * length
	var fl := Flight.new()
	fl.points = PackedVector3Array([top - Vector3(0.0, rise, 0.0) - drift, top - Vector3(0.0, rise * 0.45, 0.0) - drift * 0.6,
		top, top + drift * 0.5 + Vector3(0.0, o.size * 0.3, 0.0), top + drift - Vector3(0.0, rise * 0.45, 0.0),
		top + drift * 1.4 - Vector3(0.0, rise, 0.0)])
	fl.times = PackedFloat32Array([at - up, at - up * 0.45, at, at + stay, at + stay + up * 0.55, at + stay + up])
	var n := fl.points.size()
	fl.vels.resize(n)
	for j in n:
		var a := maxi(j - 1, 0)
		var b := mini(j + 1, n - 1)
		fl.vels[j] = (fl.points[b] - fl.points[a]) / maxf(fl.times[b] - fl.times[a], 0.01)
	_bend_through(fl)
	_wanders(fl, f, hash([seed, k, "once"]), 1.0)
	fl.gone = fl.ends() + 0.5
	var out := Appearance.new()
	out.routine = "once"
	out.start = fl.times[0]
	out.end = fl.gone
	out.flights[k] = fl
	return out


## The flight agent [param agent] flies at show time [param t] among [param plan]'s appearances, null where it is not up (not in
## the appearance then, or gone from it). An appearance that would not be gone by the end of a show [param length] seconds long
## (0: not known) is never up. One that ends at a cut is gone on the cut itself,
## which is the next shot's; only the show's last moment is its last shot's.
static func flying(plan: Array[Appearance], agent: int, t: float, length := 0.0) -> Flight:
	for a in plan:
		if t < a.start:
			return null
		if t > a.end or t == a.end and t != length or length > 0.0 and a.end > length:
			continue
		# (one that comes once may come while another appearance is up: each agent's own is looked for)
		var f := a.flights.get(agent) as Flight
		if f != null and t <= f.gone:
			return f
	return null


## The flight agent [param agent] of [param plan] was on up to the cut at [param cut] (s), null for none: what it goes on with in
## the shot a dissolve fades away.
static func left(plan: Array[Appearance], agent: int, cut: float) -> Flight:
	for a in plan:
		if a.routine == "led" and absf(a.end - cut) < 0.01 and a.flights.has(agent):
			return a.flights[agent]
	return null


# --- where a way begins ---------------------------------------------------------------------------

## A level way round, [param angle] radians from +x.
static func _flat(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


## The way to the right of heading [param d], level.
static func _side(d: Vector3) -> Vector3:
	return d.cross(Vector3.UP).normalized()


## What each way of a routine beginning from [param from] is laid from, one a flier of [param overs], drawn by [param r] at
## [param pace], its hovers lasting [param stay] of each flier's.
static func _legs(from: String, overs: Array[Over], r: RandomNumberGenerator, pace: float, stay := 1.0) -> Array[Leg]:
	var out: Array[Leg] = []
	var n := overs.size()
	var lead := overs[0]
	var bearing := r.randf() * TAU
	var sense := 1.0 if r.randf() < 0.5 else -1.0
	match from:
		"point":
			var centre := lead.mid + _flat(r.randf() * TAU) * lead.half * 0.25 * sqrt(r.randf())
			var spread := lead.size * 1.3 if n > 1 else 0.0
			var turn0 := r.randf() * TAU
			for k in n:
				var o := overs[k]
				var l := _leg(o, r, pace, sense, stay)
				l.center = Vector3(centre.x, o.mid.y, centre.z) + _flat(turn0 + TAU * float(k) / float(n)) * spread \
					+ Vector3.UP * lead.size * 0.3 * float(k)
				l.heading = -_flat(bearing + (float(k) - float(n - 1) * 0.5) * 0.4)
				l.radius = o.size * r.randf_range(0.6, 1.0)
				l.start = l.center + _side(l.heading) * sense * l.radius
				out.append(l)
		"round":
			var centre := lead.mid + _flat(r.randf() * TAU) * lead.half * 0.15 * r.randf() - Vector3.UP * lead.size * 0.3
			var base := lead.size * r.randf_range(0.9, 1.3)
			var turns := r.randf_range(1.6, 2.4)
			for k in n:
				var l := _leg(overs[k], r, pace, sense, stay)
				l.center = centre
				l.base = base
				l.turns = turns
				l.radius = base * (0.6 + 0.4 * float(k))
				l.heading = -_flat(bearing + TAU * float(k) / float(n))
				l.start = centre + _side(l.heading) * sense * l.radius
				out.append(l)
		"sweep":
			var l := _leg(lead, r, pace, sense, stay)
			l.heading = -_flat(bearing)
			l.radius = lead.half * r.randf_range(0.35, 0.55)
			l.start = lead.mid + _side(l.heading) * sense * l.radius
			l.center = lead.mid
			out.append(l)
		"under":
			var l := _leg(lead, r, pace, sense, stay)
			l.heading = -_flat(bearing)
			l.start = lead.mid - l.heading * lead.half * 0.3 + _flat(r.randf() * TAU) * lead.half * 0.2 * r.randf()
			l.center = lead.mid
			out.append(l)
		_:
			var l := _leg(lead, r, pace, sense, stay)
			l.heading = -_flat(bearing)
			l.start = lead.mid + _flat(r.randf() * TAU) * lead.half * 0.3 * r.randf()
			l.center = lead.mid
			out.append(l)
	while out.size() < n:
		out.append(out[0])
	return out


## A leg over [param over], drawn by [param r], at [param pace], turning [param sense], its hovers lasting [param stay] of the
## flier's.
static func _leg(over: Over, r: RandomNumberGenerator, pace: float, sense: float, stay := 1.0) -> Leg:
	var l := Leg.new()
	l.over = over if stay == 1.0 else _staying(over, over.stay * stay)
	l.r = r
	l.pace = pace
	l.sense = sense
	return l


## [param over] hovering [param stay] seconds.
static func _staying(over: Over, stay: float) -> Over:
	var o := over.at_height(over.mid.y)
	o.stay = stay
	return o


# --- the tracks -----------------------------------------------------------------------------------------

## The way [param chain]'s tracks lay from [param leg], one after another, each marked where it begins. A chain begins with
## `arrive`; one that does not comes in to its start all the same.
static func _laid(chain: Array, leg: Leg) -> Way:
	var w := coming(leg.over, leg.start, leg.heading, leg.pace)
	w.mark("arrive")
	for name: Variant in chain:
		var t := String(name)
		if t == "arrive":
			continue
		w.mark(t)
		track(t, w, leg)
	return w


## Track [param name] laid onto [param w] from where it is, as [param leg] says ([constant TRACKS]). An unknown track is an
## error and lays nothing.
static func track(name: String, w: Way, leg: Leg) -> void:
	var o := leg.over
	var r := leg.r
	match name:
		"hover", "glance":
			var stay := o.stay * r.randf_range(0.8, 1.25) if name == "hover" else o.stay
			var first := w.pts.size() - 1
			var hover := leg.pace * 0.7
			var spent := 0.0
			var once := true
			while spent < stay or once:
				once = false
				var pick := r.randf()
				var round_t := TAU * leg.radius / (o.speed * hover)
				if pick < 0.45:
					w.circle(leg.radius, leg.sense, 1.0, 0.0, o.size * 0.12, hover)
					spent += round_t
				elif pick < 0.75:
					w.circle(leg.radius, leg.sense, 1.0, 0.0, o.size * 0.12, hover)
					w.circle(leg.radius, -leg.sense, 1.0, 0.0, o.size * 0.12, hover)
					spent += round_t * 2.0
				else:
					w.loop(leg.radius * 0.9, leg.sense, hover)
					spent += round_t * 0.9
			if name == "hover":
				w.held = Vector2i(first, w.pts.size() - 1)
		"turn":
			w.circle(o.size * r.randf_range(0.9, 1.4), leg.sense, r.randf_range(0.1, 0.35), o.size * 0.4, 0.0, leg.pace)
		"sweep":
			w.circle(leg.radius, leg.sense, r.randf_range(0.3, 0.6), o.size * 0.4, 0.0, leg.pace)
		"spiral":
			w.circle(leg.radius, leg.sense, leg.turns * leg.base / maxf(leg.radius, 1e-4), o.size * 1.2, 0.0, leg.pace)
		"curve":
			w.circle(o.half * r.randf_range(0.3, 0.45), leg.sense, r.randf_range(0.15, 0.4), o.size * 0.25, 0.0, leg.pace)
			leg.sense = -leg.sense
		"tumble":
			for _i in r.randi_range(2, 3):
				var rad := o.size * r.randf_range(0.8, 1.3)
				leg.sense = w.turning(leg.sense, o.mid, o.half * 0.4)
				if r.randf() < 0.45:
					w.loop(rad, leg.sense, leg.pace)
				else:
					w.circle(rad, leg.sense, r.randf_range(0.5, 1.0), o.size * 0.2, 0.0, leg.pace)
				leg.sense = -leg.sense
		"weave":
			var deep := maxf(o.deck.size.y, o.size)
			for i in r.randi_range(3, 4):
				var rad := o.size * r.randf_range(1.2, 2.0)
				leg.sense = w.turning(leg.sense, o.mid, o.half * 0.4)
				if i % 2 == 1 and r.randf() < 0.35:
					w.loop(rad * 0.8, leg.sense, leg.pace)
				else:
					var rise := deep * r.randf_range(0.35, 0.6) * (1.0 if i % 2 == 0 else -0.85)
					w.circle(rad, leg.sense, r.randf_range(0.4, 0.7), rise, 0.0, leg.pace)
				leg.sense = -leg.sense
		"leave":
			var s := w.at()
			var d := w.fw
			var far := o.out + Vector2(s.x - o.mid.x, s.z - o.mid.z).length()
			var climb := o.half * 0.5
			var pace := leg.pace * leg.leaving
			w.go(s + d * o.size * 1.5 + Vector3.UP * climb * 0.05, pace)
			w.go(s + d * far * 0.5 + Vector3.UP * climb * 0.4, pace * 1.15)
			w.go(s + d * far + Vector3.UP * climb, pace * 1.3)
		_:
			push_error("Flights: \"%s\" is no track (%s)" % [name, ", ".join(PackedStringArray(TRACKS.keys()))])


## The way in to [param s], heading [param d] (level, a unit) there: from outside the city, coming down from higher and
## straightening out a length and a half before it, slowing to [param pace].
static func coming(over: Over, s: Vector3, d: Vector3, pace: float) -> Way:
	var w := Way.new()
	var far := over.out + Vector2(s.x - over.mid.x, s.z - over.mid.z).length()
	var climb := over.half * 0.45
	w.go(s - d * far + Vector3.UP * climb, pace * 1.3)
	w.go(s - d * far * 0.5 + Vector3.UP * climb * 0.4, pace * 1.15)
	w.go(s - d * over.size * 1.5, pace)
	w.go(s, pace)
	w.fw = d
	return w


## [param w]'s waypoints flown from [param t0] at [param speed] (m/s) times each leg's pace: each velocity the mean of the chords
## either side, weighted by their times. Its tracks and its hover kept, in time.
static func flown(w: Way, t0: float, speed: float) -> Flight:
	var f := Flight.new()
	var n := w.pts.size()
	f.points = w.pts
	f.times.resize(n)
	f.vels.resize(n)
	f.times[0] = t0
	for j in range(1, n):
		var v := speed * maxf(0.5 * (w.paces[j - 1] + w.paces[j]), 0.05)
		f.times[j] = f.times[j - 1] + maxf(w.pts[j].distance_to(w.pts[j - 1]) / v, 0.02)
	if n >= 2:
		f.vels[0] = (w.pts[1] - w.pts[0]) / (f.times[1] - f.times[0])
		f.vels[n - 1] = (w.pts[n - 1] - w.pts[n - 2]) / (f.times[n - 1] - f.times[n - 2])
	_bend_through(f)
	f.tracks = w.tracks
	for m in w.marks:
		f.track_times.append(f.times[clampi(m, 0, n - 1)])
	if w.held.x >= 0:
		f.held = Vector2(f.times[w.held.x], f.times[w.held.y])
	return f


## [param f]'s velocities at its waypoints between its first and last (kept) solved so that how sharply it turns runs on across
## each waypoint as well as which way it heads (a spline whose bend is continuous): no turn, and no bank, snaps at a waypoint.
static func _bend_through(f: Flight) -> void:
	var n := f.times.size()
	if n < 3:
		return
	# v[j-1]/h0 + 2 v[j] (1/h0 + 1/h1) + v[j+1]/h1 = 3 ((p[j] - p[j-1]) / h0^2 + (p[j+1] - p[j]) / h1^2), solved down the line
	var diag := PackedFloat32Array()
	var upper := PackedFloat32Array()
	var right := PackedVector3Array()
	diag.resize(n)
	upper.resize(n)
	right.resize(n)
	for j in range(1, n - 1):
		var h0 := f.times[j] - f.times[j - 1]
		var h1 := f.times[j + 1] - f.times[j]
		var lower := 1.0 / h0
		var d := 2.0 * (1.0 / h0 + 1.0 / h1)
		var r := 3.0 * ((f.points[j] - f.points[j - 1]) / (h0 * h0) + (f.points[j + 1] - f.points[j]) / (h1 * h1))
		if j == 1:
			r -= f.vels[0] * lower
		else:
			d -= lower * upper[j - 1]
			r -= right[j - 1] * lower
		upper[j] = (1.0 / h1) / d if j < n - 2 else 0.0
		if j == n - 2:
			r -= f.vels[n - 1] * (1.0 / h1)
		right[j] = r / d
		diag[j] = d
	f.vels[n - 2] = right[n - 2]
	for j in range(n - 3, 0, -1):
		f.vels[j] = right[j] - f.vels[j + 1] * upper[j]


## How the others of [param who] keep with [param lead] by [param keep] ([constant KEEPS]), each over its own of [param overs],
## drawn by [param r] at [param pace]: their flights put in [param a].
static func _keep(keep: String, a: Appearance, who: Array[int], lead: Flight, overs: Array[Over], r: RandomNumberGenerator,
		pace: float) -> void:
	var o := overs[0]
	var n := who.size()
	match keep:
		"wing":
			a.flights[who[0]] = lead
			var v_shape := r.randf() < 0.6
			var gap := o.size * 1.05 / (o.speed * pace)
			for k in range(1, n):
				var f := Flight.new()
				f.lead = lead
				if v_shape:
					f.behind = gap * 0.8
					f.side = o.size * 0.75 * (1.0 if k == 1 else -1.0)
					f.lift = -o.size * 0.08
				else:
					f.behind = gap * float(k)
					f.lift = o.size * 0.1 * float(k)
				a.flights[who[k]] = f
		"twine":
			var spin := r.randf_range(1.8, 2.6) * (1.0 if r.randf() < 0.5 else -1.0)
			for k in n:
				var f := Flight.new()
				f.lead = lead
				f.radius = o.size * (0.22 if n == 2 else 0.28)
				f.phase = TAU * float(k) / float(n)
				f.turn = spin
				f.breath = 0.35
				a.flights[who[k]] = f
		"escort":
			a.flights[who[0]] = lead
			var gap := o.size * 1.3 / (o.speed * pace)
			for k in range(1, n):
				var f := Flight.new()
				f.lead = lead
				if k == 1 and (n == 3 or r.randf() < 0.5):
					f.behind = gap * r.randf_range(0.9, 1.2)
					f.lift = o.size * 0.15
				else:
					f.behind = gap * 0.4
					f.radius = o.size * 0.4
					f.turn = r.randf_range(1.8, 2.4) * (1.0 if r.randf() < 0.5 else -1.0)
					f.phase = r.randf() * TAU
					f.breath = 0.3
				a.flights[who[k]] = f
		_:
			a.flights[who[0]] = lead
			var gap := o.size * 1.3 / (o.speed * pace)
			for k in range(1, n):
				var f := Flight.new()
				f.lead = lead
				f.behind = gap * float(k) * r.randf_range(0.9, 1.15)
				f.lift = o.size * 0.12 * float(k)
				f.side = o.size * 0.15 * (1.0 if k % 2 == 1 else -1.0)
				a.flights[who[k]] = f


## [param f] given [param flier]'s wander, as much of it as [param share], its drifts drawn by [param salt]: as far as its
## `wander` says, never past [constant DRIFT_MOST] of its length.
static func _wanders(f: Flight, flier: Flier, salt: int, share := 1.0) -> void:
	f.drift = clampf(flier.wander, 0.0, 1.0) * DRIFT_MOST * flier.length * share
	if f.drift <= 0.0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash([salt, "wander"])
	for k in DRIFT_RATES.size():
		f.drift_phase.append(r.randf() * TAU)
		f.drift_rate.append(float(DRIFT_RATES[k]) * r.randf_range(0.8, 1.25))


# --- the body -------------------------------------------------------------------------------------------

## The spine of an agent [param length] meters long flying [param f] at show time [param t]: [constant POINTS] points from its
## head back, each where the head was as long before as it takes to fly that far at its speed now - once more with the time
## scaled where the head was slower or faster behind, so the body keeps its length - its w the bank (radians, left down for a
## turn to the left) the path's turn there asks for.
## [param stiff], 0 to 1: how much of that its body has none of - a bird's hardly bends, held straight the way it has been going.
static func spine(f: Flight, t: float, length: float, stiff := 0.0) -> PackedVector4Array:
	if stiff > 0.0:
		return _held(f, t, length, stiff)
	var speed := maxf(f.velocity(t).length(), length * 0.4)
	var lag := length / float(POINTS - 1) / speed
	var pts := PackedVector3Array()
	pts.resize(POINTS)
	for i in POINTS:
		pts[i] = f.at(t - lag * float(i))
	var along := 0.0
	for i in range(1, POINTS):
		along += pts[i].distance_to(pts[i - 1])
	if along > 1e-5 and absf(along - length) > length * 0.04:
		lag *= clampf(length / along, 0.5, 2.0)
		for i in POINTS:
			pts[i] = f.at(t - lag * float(i))
	var bends := PackedFloat32Array()
	bends.resize(POINTS)
	# each bend read over a stretch of the body either side ([constant BEND_OVER] points), so a small kink never rolls it
	for i in range(1, POINTS - 1):
		var a := maxi(i - BEND_OVER, 0)
		var c := mini(i + BEND_OVER, POINTS - 1)
		var h1 := Vector2(pts[i].x - pts[c].x, pts[i].z - pts[c].z)
		var h2 := Vector2(pts[a].x - pts[i].x, pts[a].z - pts[i].z)
		var turned := -h1.angle_to(h2) if h1.length() > 1e-6 and h2.length() > 1e-6 else 0.0
		var curve := turned / maxf(0.5 * (h1.length() + h2.length()), 1e-5)
		bends[i] = clampf(atan(BANK * curve * length), -MOST_BANK, MOST_BANK)
	bends[0] = bends[1]
	bends[POINTS - 1] = bends[POINTS - 2]
	var out := PackedVector4Array()
	out.resize(POINTS)
	for i in POINTS:
		# the bank eased over a stretch of the body, so it rolls into a turn and out of it, never at once
		var b := 0.0
		var sum := 0.0
		for k in range(-BANK_EASE, BANK_EASE + 1):
			var wk := 1.0 - absf(float(k)) / float(BANK_EASE + 1)
			b += bends[clampi(i + k, 0, POINTS - 1)] * wk
			sum += wk
		out[i] = Vector4(pts[i].x, pts[i].y, pts[i].z, b / sum)
	return out


# The spine of one whose body hardly bends ([method spine]): straight the way it goes, taken over [constant EASED] seconds either
# side, and banked as hard as it turns over as long, so neither ever jumps.
static func _held(f: Flight, t: float, length: float, stiff: float) -> PackedVector4Array:
	const EASED := 0.7
	const EACH := 4
	var way := Vector3.ZERO
	if not f.faces.is_empty():
		return _facing(f, t, length)
	var before := Vector2.ZERO
	var after := Vector2.ZERO
	for k in range(-EACH, EACH + 1):
		var v := f.velocity(t + EASED * float(k) / EACH)
		var w := 1.0 + cos(PI * float(k) / (EACH + 1))
		way += v * w
		var flat := Vector2(v.x, v.z) * (float(EACH + 1) - absf(float(k) - signf(float(k)) * EACH * 0.5))
		if k < 0:
			before += flat
		elif k > 0:
			after += flat
	# (it climbs and sinks with its belly more nearly level than its way is)
	way.y *= 0.6
	way = way.normalized() if way.length() > 1e-6 else Vector3.FORWARD
	var turns := before.angle_to(after) / EASED if before.length() > 1e-6 and after.length() > 1e-6 else 0.0
	var bank := MOST_BANK * 0.7 * tanh(turns * 1.1)
	var head := f.at(t)
	var speed := maxf(f.velocity(t).length(), length * 0.4)
	var out := PackedVector4Array()
	out.resize(POINTS)
	for i in POINTS:
		var back := length * float(i) / float(POINTS - 1)
		var p := (f.at(t - back / speed) if stiff < 1.0 and i > 0 else head).lerp(head - way * back, stiff)
		out[i] = Vector4(p.x, p.y, p.z, bank)
	return out


# ...of one that says itself which way it faces and how it banks ([member Flight.faces]).
static func _facing(f: Flight, t: float, length: float) -> PackedVector4Array:
	var last := f.times.size() - 1
	var i := clampi(f.times.bsearch(t, false) - 1, 0, last - 1)
	var u := clampf((t - f.times[i]) / maxf(f.times[i + 1] - f.times[i], 1e-6), 0.0, 1.0)
	var way := f.faces[i].cubic_interpolate(f.faces[i + 1], f.faces[maxi(i - 1, 0)], f.faces[mini(i + 2, last)], u).normalized()
	var bank := cubic_interpolate(f.banks[i], f.banks[i + 1], f.banks[maxi(i - 1, 0)], f.banks[mini(i + 2, last)], u)
	var head := f.at(t)
	var out := PackedVector4Array()
	out.resize(POINTS)
	for k in POINTS:
		var p := head - way * length * float(k) / float(POINTS - 1)
		out[k] = Vector4(p.x, p.y, p.z, bank)
	return out


## How hard an agent [param length] (m) long works its wings flying [param f] at show time [param t], 0 gliding to 1 beating: hard
## as it climbs or hangs nearly still, hardly as it comes down, and between them in spells of its own ([param own]).
static func effort(f: Flight, t: float, length: float, own: float) -> float:
	var v := Vector3.ZERO
	for k in 3:
		v += f.velocity(t + (float(k) - 1.0) * 0.35) / 3.0
	var fast := v.length()
	var climb := v.y / maxf(fast, 0.0001)
	var spell := 0.5 + 0.35 * sin(t * 0.43 + own) + 0.25 * sin(t * 0.71 + own * 1.7)
	var still := 1.0 - smoothstep(0.25, 0.8, fast / maxf(length, 0.001))
	return clampf(smoothstep(0.25, 0.75, spell) + smoothstep(0.02, 0.3, climb) + still - smoothstep(0.08, 0.35, -climb), 0.0, 1.0)


## The box [param spine] fills, grown by what stands off it on an agent [param length] long: what it is drawn within.
static func bounds(spine: PackedVector4Array, length: float) -> AABB:
	if spine.is_empty():
		return AABB()
	var box := AABB(Vector3(spine[0].x, spine[0].y, spine[0].z), Vector3.ZERO)
	for p in spine:
		box = box.expand(Vector3(p.x, p.y, p.z))
	return box.grow(length * 0.8)

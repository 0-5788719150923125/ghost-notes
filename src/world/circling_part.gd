extends FormatPart
class_name CirclingPart

## CirclingPart - the world's eye over what stands, its cameras taking turns over the show ([method Cameras.turns_at]: the Camera
## card's cameras of the format, each from its Starts, taking over by its Transition): circling the city
## lazily from high above (`circle`, round the middle of the box the format's distributions fill, `stood_box`, [DistributedPart]),
## circling one district of it lower and nearer (`aerial`), or drifting down one of its streets a little over the heads of whoever
## walks there (`street`, along the streets the distributions cut, `streets`). Overhead and over a district it rises and falls and
## draws nearer and farther a little as it goes, so it never feels like a turntable. Seen as a tilt-shift photograph of a model
## ([MiniatureSheet]), the sheet hung nearer the lower the eye is, so a street's walls stand behind it.
##
## WHERE THE WORLD GOES ON PAST WHAT STANDS ([method DistributedPart.world_reach], a land of many tiles) a camera over it looks
## out as well as down, as far as its Looks out says ([method outward]): the roofs under it, the land beyond, the sky; and it
## never flies into a hill ([method clear_of]). NOR DOES IT GO INTO ANYTHING STANDING, whatever shot or flight it is in: with the
## show's plan the eye's whole way is led round and over what is near it ([EyeRoom], [method room_of]), never put aside by a
## frame. A lane that winds is gone down looking at the lane ahead, round each bend.
##
## WHERE THE STORY MOVES to other people ([member ShowFeed.story]) the eye takes a turn over their part of the place ([method
## Cameras.story_turns], [method at_place]); a story that stays put is seen by the cameras' own turns alone.
##
## A camera takes over from the one before it by its Transition over its Transition over ([method seen]): dissolving, the shot
## before drawn by a camera of its own in the same world and laid over the stage, fading ([constant OVER_LAYER]; drawn only while
## it shows); flown there in one unbroken move past what stands between ([EyeFlight], [method flown]), taking longer than it says
## where that would rush the picture ([constant FLIGHT_SHARE]), and dissolving after all where there is no time for it between two
## different things ([constant RUSHED]); or through black. Each camera's tilt-shift sheet is on a layer of
## its own, left out of the other's.
##
## A pure function of show time ([method seen]): a render, a scrub and the live show see one shot at one moment. Which
## district and which street, and how far either way a turn is drawn, are the episode's number's - each entry taken once as the
## list, the show's length, the number or the streets change ([method taken]), never by name in a frame.
##
## Test: tests/world/circling_unit.gd.

const FIELDS := {
	"camera": {"label": "Camera", "type": "key", "default": "circle",
		"blurb": "Its row of the Camera card's cameras ([Cameras]), whose numbers it flies by."},
	"band": {"label": "Sharp band", "type": "vec2", "default": [0.22, 0.06],
		"blurb": "How much of the frame's height either side of where it looks is sharp, at no miniature and at the most."},
	"width": {"label": "Width", "type": "meters", "default": 2.6,
		"blurb": "The width it circles before anything stands (m)."},
}

## How far in front of the lens the tilt-shift sheet hangs at most (m), and at what share of the eye's height over what it looks
## at, at least [constant SHEET_LEAST]: a camera low in a street hangs it nearer than the street is wide.
const SHEET := 0.05
const SHEET_SHARE := 0.4
const SHEET_LEAST := 0.002
## ...and never more than this share of how far off what it looks at is, for an eye nearer to it than that.
const SHEET_NEAR := 0.3
## How near a shot with no sheet is drawn from, of what it would be with one.
const BARE := 0.1
## How far ahead of a street's eye it looks (m), and how far from either end of its street it stops (a share of the street).
const AHEAD := 0.3
const ENDS := 0.06

## The pitch a camera looking wholly out looks at (radians: a little under the horizon), and how far over a hill the eye keeps
## (m).
const LEVEL := -0.07
const OVER_LAND := 0.18
## How far off a ribbon's band the eye keeps, flying from one shot to another (m).
const OVER_FLOWN := 0.08
## ...what stands taken as so much taller than its skyline, whose smoothing rounds a spire's top off.
const SPIRES := 1.11
## How far from a torn piece's side it keeps (cm).
const PIECE_ROOM := 60.0
## How far ahead of the eye on a winding lane it looks (m).
const AHEAD_LANE := 0.34
## The highest an eye in a street is, a share of how tall what is framed stands: among low houses it is as low as they are.
const LOW_SHARE := 0.25

## The visual layers of the eye's own tilt-shift sheet and of the one over the shot a dissolve fades away, each left out of the
## other's camera; and the canvas layer that shot and a change's black are laid on: over the world, under all else drawn there.
const SHEET_LAYER := 1 << 8
## How a light carried with the eye is turned from the way it looks: down over its left shoulder.
static var LAMP_FROM := Basis.from_euler(Vector3(deg_to_rad(-38.0), deg_to_rad(-48.0), 0.0))
const AWAY_LAYER := 1 << 9
## What the camera of the shot fading away sees.
const AWAY_SEES := 0xFFFFF & ~(SHEET_LAYER | PropBody.SPARK_LAYER)
const OVER_LAYER := -1
## How a camera takes over from the one before it, by its `transition`.
enum Change { DISSOLVE, FLY, BLACK }
const CHANGES := {"dissolve": Change.DISSOLVE, "fly": Change.FLY, "black": Change.BLACK}
## The most of the turn it flies into that a flight takes to be gentle ([method EyeFlight.needs]), where it says less, and how
## often its time is worked out anew, the shots at either end going on for longer as it does.
const FLIGHT_SHARE := 0.5
const FLIGHT_TRIES := 3
## How fast the picture of a flight between two different things may move before it takes more of that turn than its share
## ([method EyeFlight.rush] a second), the most it then takes, and how fast it may still be: faster, it dissolves.
const HURRIED := 1.1
const HURRIED_SHARE := 0.75
const RUSHED := 1.6
## How many longer times are tried, up to the whole of that turn, for a flight that would turn back ([method _kept_round]).
const FLIGHT_LONGER := 12

var _mini: MiniatureSheet = null
## The shot a dissolve fades away: its viewport (the stage's world, drawn only while it shows), camera and sheet, and where it
## and a change's black are laid over the stage.
var _st: SubViewport = null
var _away: SubViewport = null
var _away_cam: Camera3D = null
var _away_mini: MiniatureSheet = null
var _away_lens := CameraAttributesPractical.new()      # its camera's, through a profile ([CameraProfile])
var _lamp: DirectionalLight3D = null     # what the shot carries with it ([method _carry])
var _over: CanvasLayer = null
var _bookend := 1.0               # the whole show's fade as the Director hands it (1 whole, 0 black)
var _away_rect: TextureRect = null
var _black: ColorRect = null
var _away_on := false
var _drawn_since := NAN          # when the turn drawn last began ([member Seen.since])
var _aspect := 9.0 / 16.0
var _force := Cameras.InForce.new()
## Its settings, read where they change ([method settings_changed]).
var _sort := "circle"
var _width := 2.6
## The answer to `stood_box` (the box what stands fills, [DistributedPart]), found once the parts are made; none, an empty box.
var _stood := Callable()
## The answer to `what_stands` (the place standing), what it last was with its scale, and the list last staged by it.
var _asks_stands := Callable()
var _stands := {}
var _scale := 0.0
var _staged_of: Array = []
var _staged: Array = []
## The answer to `streets` (the streets what stands was laid along), likewise.
var _streets := Callable()
## The episode's number, and the turns' starts as last worked out with what from (the list, the show's length, the number).
var _seed := 0
var _starts: Array = []
var _starts_of: Array = []
var _length := 0.0               # the show's length as the turns have it ([member Cameras.Turns.length])
var _reach := 0.0                # how far off there is something to see (m; 0: what stands alone, [method outward])
var _land: Landform = null      # the land under it all
var _asks_reach := Callable()
var _asks_land := Callable()
var _asks_ribbon := Callable()
var _asks_sky := Callable()
var _asks_passes := Callable()
var _ways_of := {}               # the ways through it as last planned
var _asks_moved := Callable()
var _list: Array = []            # the cameras that see the ground as it lies ([method Cameras.over])
var _shown: ShownShots = null
var _room: EyeRoom = null        # how far aside the eye is led for nothing that stands to be in its way
var _looks := WindowEye.Looks.new()      # how far it has turned, for an eye in another world ([method eye_looks])
var _takes: Array[Taken] = []   # the list's entries as a frame takes them ([method taken])
var _knocks := PackedVector4Array()   # where its shots snap ([method knocks_of])
# the note's camera follow as last read ([method _followed]): its calm and how hard shots snap
var _calm := 0.5
var _hard := 1.0
var _streets_of: Array = []     # ...for these streets and this box


## How an entry is seen: circling the whole, a district or down a street.
enum Way { WHOLE, DISTRICT, STREET, RIDE, PASS }


## A Camera card entry as a frame takes it, worked out once: how it is seen, the street it goes down and what it draws.
class Taken:
	var entry: Dictionary
	## How far it looks out over the land as well as down ([method outward]).
	var out := 0.0
	var way := Way.WHOLE
	var line := PackedVector3Array()
	## Whether that street winds, so it is looked down round its bends.
	var winds := false
	## The ribbon it flies along.
	var ribbon: Ribbon = null
	## Where it looks for its street's beginning (m), where the story has it there ([method at_place]); none, the middle.
	var spot := Vector3.INF
	## How much nearer or farther it circles than it says, so a ribbon's loops are never in its way ([method fitted]).
	var fit := 1.0
	## ...and how far round from where it says it begins (degrees), for the same reason.
	var turned := 0.0
	var draw := 0.0
	var draw2 := 0.0
	## How long its turn is seen, its hand-over with it (s): what a pass goes its whole way in ([method timed]).
	var lasts := 60.0
	var glide := 0.0
	## The longest its hand-over may take, whatever a flight needs (s): where the story moves ([member Cameras.Turns.overs]).
	var over_most := INF
	## A pass that follows the world as it moves ([member WorldMoves]): the moves, and the show's length they are timed in.
	var moved: WorldMoves.Moved = null
	var length := 0.0
	var change := Change.FLY
	## Whether its flight is kept however hurried or wherever it goes, never given up for a dissolve (a pass's `unbroken`).
	var unbroken := false
	## How it flies to the next, where it does ([method flown]).
	var flight: EyeFlight = null
	## Where what it looks at stands in the picture ([Thirds]), and how wide that is for its height.
	var framed := Vector2.ZERO
	var aspect := 1.0
	## The creature's way it goes with ([LedWay]), null for a way of the camera's own.
	var led: LedWay.Led = null


## What the eye sees at a moment ([method seen]): the shot it is flown by, the shot before still showing over it as a dissolve
## fades it (`away`, null none, `away_alpha` of it), and how dark a change through black has the frame (`black`, 0-1).
class Seen:
	var shot: EyeShot
	## Where in the picture what it looks at stands ([Thirds]), the shot fading over it its own, and how wide that picture is.
	var framed := Vector2.ZERO
	var away_framed := Vector2.ZERO
	var aspect := 1.0
	## When its turn began (s of show time).
	var since := 0.0
	var away: EyeShot = null
	var away_alpha := 0.0
	var black := 0.0
	## How far the shot, and the one fading away, have turned since their turns began ([member WindowEye.Looks.turned]).
	var turned := Vector2.ZERO
	var away_turned := Vector2.ZERO


## The shot at show time [param t] of what fills [param box] (meters; empty: a city [param width] wide at the middle), flown by
## Camera card entry [param entry] (`circle`'s numbers, a field unset its row's default).
static func shot(t: float, entry: Dictionary, box: AABB, width := 2.6, since := 0.0, fit := 1.0, round := 0.0) -> EyeShot:
	var e := entry if not entry.is_empty() else {"sort": "circle"}
	var w := _width_of(box, width)
	var mid := box.get_center() if box.size.length() > 0.0 else Vector3.ZERO
	var floor_y := box.position.y if box.size.length() > 0.0 else 0.0
	var at := Vector3(mid.x, floor_y + (box.size.y * 0.15 if box.size.length() > 0.0 else 0.0), mid.z)
	return _round(t, e, at, w * fit, Cameras.value(e, "start") + round, maxf(t - since, 0.0))


## Shot [param s] looking out over the land as well as down, where there is land to see: its look tilted up from what it looks at
## toward the horizon by [param share], its camera's Looks out (0: not at all, 1: to just under it).
static func outward(s: EyeShot, share: float) -> EyeShot:
	var to := s.at - s.eye
	var flat := Vector2(to.x, to.z).length()
	if share <= 0.0 or flat < 0.0001:
		return s
	var pitch := atan2(to.y, flat)
	if pitch >= LEVEL:
		return s
	var now := lerpf(pitch, LEVEL, share)
	s.at = s.eye + Vector3(to.x / flat * cos(now), sin(now), to.z / flat * cos(now)) * to.length()
	return s


## Shot [param s] lifted over [param land] where its eye would be in a hill or just over one, and its look with it: eased in as
## it nears the ground, so it rises over a hill and never jolts.
static func clear_of(s: EyeShot, land: Landform) -> EyeShot:
	if land == null:
		return s
	for t in land.torn:
		_clear_of_piece(s, t)
	var ground := land.height_at(s.eye.x * 100.0, s.eye.z * 100.0) * 0.01 + OVER_LAND
	var over := s.eye.y - ground
	if over < OVER_LAND * 2.0:
		# (a soft maximum: at the ground's margin it rides over it by a little, high over it not at all)
		var up := log(1.0 + exp(-over / (OVER_LAND * 0.5))) * OVER_LAND * 0.5
		s.eye.y += up
		s.at.y += up
	return s


# Shot `s` kept out of the piece of land torn out over a crater: by its side it is moved away from it, its look with it, eased in
# as it nears.
static func _clear_of_piece(s: EyeShot, t: TornLand) -> void:
	if not t.has_piece():
		return
	var eye := s.eye * 100.0
	var edge := t.on_piece(eye.x, eye.z) + PIECE_ROOM
	var top := t.top_at(eye.x, eye.z)
	var tall := t.thick + PIECE_ROOM * 2.0
	# (how much of the way up and down its side the eye is: whole beside it, none a room over its turf or under its point)
	var beside := smoothstep(top + PIECE_ROOM * 2.0, top + PIECE_ROOM, eye.y) * smoothstep(top - tall, top - tall * 0.7, eye.y)
	if edge <= -PIECE_ROOM or beside <= 0.0:
		return
	var way := Vector2(eye.x, eye.z) - t.middle
	way = way.normalized() if way.length() > 0.01 else Vector2.RIGHT
	var by := way * PIECE_ROOM * log(1.0 + exp(edge / PIECE_ROOM * 2.0)) * 0.5 * beside * 0.01
	s.eye += Vector3(by.x, 0.0, by.y)
	s.at += Vector3(by.x, 0.0, by.y)


## How far round a camera at [param speed] (°/s) has gone [param held] seconds into its turn, coming up to that speed from still
## over [param ease] seconds (its speed a smoothstep of the time, so it never jolts): degrees.
static func went(held: float, speed: float, ease: float) -> float:
	if ease <= 0.0:
		return speed * held
	var x := held / ease
	return speed * (ease * (x * x * x - 0.5 * x * x * x * x) if x < 1.0 else ease * 0.5 + held - ease)


## The shot at show time [param t] circling one district of what fills [param box] (`aerial`'s numbers): the district its Off the
## middle widths from the middle, the way [param draw] (0 to 1) points, circled from its far side round.
static func district(t: float, entry: Dictionary, box: AABB, draw: float, width := 2.6, fit := 1.0, round := 0.0) -> EyeShot:
	var w := _width_of(box, width)
	var mid := box.get_center() if box.size.length() > 0.0 else Vector3.ZERO
	var floor_y := box.position.y if box.size.length() > 0.0 else 0.0
	var way := draw * TAU
	var off := Cameras.value(entry, "off") * w
	var at := Vector3(mid.x + cos(way) * off, floor_y + (box.size.y * 0.1 if box.size.length() > 0.0 else 0.0),
		mid.z + sin(way) * off)
	return _round(t, entry, at, w * fit, rad_to_deg(way) + round)


## Round [param at] at show time [param t] by [param e]'s height, distance, speed, wander, lens and miniature, in widths [param
## w], from [param start] degrees. The overhead circle ([method shot]) [param held] seconds into its turn (-1 for any other) eases
## up to its speed and comes nearer and lower over its Comes in over, looking at [param at] all the while, so it tilts up as it
## comes down.
static func _round(t: float, e: Dictionary, at: Vector3, w: float, start: float, held := -1.0) -> EyeShot:
	var wander := Cameras.value(e, "wander")
	var speed := Cameras.value(e, "speed")
	var turn := deg_to_rad(start + speed * t)
	var high := Cameras.value(e, "height") * w * (1.0 + wander * 0.18 * sin(TAU * t / 71.0 + 0.7))
	var out := Cameras.value(e, "reach") * w * (1.0 + wander * 0.14 * sin(TAU * t / 53.0 + 2.1))
	if held >= 0.0:
		turn = deg_to_rad(start + went(held, speed, Cameras.value(e, "ease_in")))
		var k := Hands.smooth(clampf(held / maxf(Cameras.value(e, "over"), 1.0), 0.0, 1.0))
		high *= 1.0 - Cameras.value(e, "lower") * k
		out *= 1.0 - Cameras.value(e, "nearer") * k
	return EyeShot.of(at + Vector3(cos(turn) * out, high, sin(turn) * out), at, Cameras.value(e, "lens"),
		Cameras.value(e, "miniature"))


static func _width_of(box: AABB, width: float) -> float:
	return maxf(box.size.x, box.size.z) if box.size.length() > 0.0 else width


## The street of [param streets] (lines along the ground, meters) a `street` camera [param entry] goes down: one running within
## its Near the middle of half [param box]'s width from its middle, and at least half that width long, the one [param draw] (0
## to 1) picks of them; none where there is none.
static func street_of(entry: Dictionary, box: AABB, streets: Array, draw: float, width := 2.6) -> PackedVector3Array:
	var mid := box.get_center() if box.size.length() > 0.0 else Vector3.ZERO
	var half := _width_of(box, width) * 0.5
	var near := Cameras.value(entry, "core") * half
	var picks := _streets_for(mid, near, half, streets)
	if picks.is_empty():
		return PackedVector3Array()
	return picks[mini(int(draw * picks.size()), picks.size() - 1)]


## ...the one nearest [param spot] (m) of them.
static func street_by(entry: Dictionary, box: AABB, streets: Array, spot: Vector3, width := 2.6) -> PackedVector3Array:
	var half := _width_of(box, width) * 0.5
	var picks := _streets_for(box.get_center() if box.size.length() > 0.0 else Vector3.ZERO,
		Cameras.value(entry, "core") * half, half, streets)
	var out := PackedVector3Array()
	var best := INF
	for line: PackedVector3Array in picks:
		for i in line.size() - 1:
			var p := Vector2(spot.x, spot.z)
			var d := Geometry2D.get_closest_point_to_segment(p, Vector2(line[i].x, line[i].z),
				Vector2(line[i + 1].x, line[i + 1].z)).distance_to(p)
			if d < best:
				best = d
				out = line
	return out


## Those of [param streets] within [param near] of [param mid] and at least half of [param half] long (m).
static func _streets_for(mid: Vector3, near: float, half: float, streets: Array) -> Array:
	var picks: Array = []
	for line: PackedVector3Array in streets:
		if line.size() < 2:
			continue
		# (a lane that winds is as near as the nearest of it, and as long as it is to walk)
		var m := Vector2(mid.x, mid.z)
		var off := INF
		var long := 0.0
		for i in line.size() - 1:
			var a := Vector2(line[i].x, line[i].z)
			var b := Vector2(line[i + 1].x, line[i + 1].z)
			off = minf(off, Geometry2D.get_closest_point_to_segment(m, a, b).distance_to(m))
			long += a.distance_to(b)
		if off <= near and long >= half * 0.5:
			picks.append(line)
	return picks


## The shot [param since] seconds into a `street` camera [param entry]'s turn, down [param line] (a street, [method street_of]):
## from a little before the street's nearest point to [param mid] (by [param draw], 0 to 1), drifting along it at its speed,
## the way [param draw2] says, stopping short of its end; its lens its height over the ground there, looking along it and up by
## its rise.
##
## Never higher than [param highest] (m; 0: as high as it says). Down one that [param winds] it looks at the lane a little ahead
## of it, round its bends, its eye's height eased over its bumps.
static func down_street(since: float, entry: Dictionary, line: PackedVector3Array, mid: Vector3, draw: float, draw2: float,
		winds := false, highest := 0.0) -> EyeShot:
	var eye_height := Cameras.value(entry, "height") * 0.01
	if highest > 0.0:
		eye_height = minf(eye_height, highest)
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		lengths.append(lengths[i - 1] + Vector2(line[i].x - line[i - 1].x, line[i].z - line[i - 1].z).length())
	var total := lengths[lengths.size() - 1]
	var heading := 1.0 if draw2 < 0.5 else -1.0
	var nearest := 0.0
	var best := INF
	for i in line.size():
		var d := Vector2(line[i].x - mid.x, line[i].z - mid.z).length()
		if d < best:
			best = d
			nearest = lengths[i]
	var begin := nearest - heading * lerpf(0.08, 0.22, draw) * total
	var along := clampf(begin + heading * Cameras.value(entry, "speed") * 0.01 * maxf(since, 0.0), total * ENDS,
		total * (1.0 - ENDS))
	if winds:
		var here := _smooth_on(line, lengths, along)
		var then := _smooth_on(line, lengths, along + heading * AHEAD_LANE)
		var high := Vector3.UP * eye_height
		var off := then - here
		var flat := Vector3(off.x, 0.0, off.z)
		return EyeShot.of(here + high, here + high + flat + Vector3.UP * (off.y * 0.5 + tan(deg_to_rad(Cameras.value(entry,
			"rise"))) * flat.length()), Cameras.value(entry, "lens"), Cameras.value(entry, "miniature"))
	var k := 1
	while k < line.size() - 1 and lengths[k] < along:
		k += 1
	var f := (along - lengths[k - 1]) / maxf(lengths[k] - lengths[k - 1], 0.000001)
	var ground := line[k - 1].lerp(line[k], clampf(f, 0.0, 1.0))
	var way := Vector3(line[k].x - line[k - 1].x, 0.0, line[k].z - line[k - 1].z).normalized() * heading
	var eye := ground + Vector3.UP * eye_height
	var aim := eye + way * AHEAD + Vector3.UP * tan(deg_to_rad(Cameras.value(entry, "rise"))) * AHEAD
	return EyeShot.of(eye, aim, Cameras.value(entry, "lens"), Cameras.value(entry, "miniature"))


## The place [param d] (m) along [param line] (its points [param lengths] along it), past either end straight on, averaged over a
## little of it either side, so what follows it turns smoothly.
static func _smooth_on(line: PackedVector3Array, lengths: PackedFloat32Array, d: float) -> Vector3:
	var out := Vector3.ZERO
	var all := 0.0
	for i in range(-4, 5):
		var w := 1.0 - absf(float(i)) / 5.0
		out += _on(line, lengths, d + float(i) * 0.03) * w
		all += w
	return out / all


static func _on(line: PackedVector3Array, lengths: PackedFloat32Array, d: float) -> Vector3:
	var n := line.size()
	var i := clampi(lengths.bsearch(d), 1, n - 1)
	var span := maxf(lengths[i] - lengths[i - 1], 0.000001)
	return line[i - 1] + (line[i] - line[i - 1]) * ((d - lengths[i - 1]) / span)


## The shot of entry [param entry] (the [param index]th of its list) at show time [param t], its turn begun at [param since], over
## what fills [param box] along [param streets], drawn with [param seed]: a street with none to go down circles instead.
static func of_entry(t: float, since: float, entry: Dictionary, index: int, seed: int, box: AABB, streets: Array,
		width := 2.6) -> EyeShot:
	return of_taken(t, since, taken_of(entry, index, seed, box, streets, width), box, width)


## [param gone] seconds into a `ride` by [param entry]'s numbers along [param ribbon]: at its Height over the ground (or out over
## the ribbon's back), rising away from it at its Climbs, drifting aside at its Drifts aside, looking at the ground ahead of it
## the way it Faces, its up the ribbon's.
static func ride(gone: float, entry: Dictionary, ribbon: Ribbon) -> EyeShot:
	var speed := Cameras.value(entry, "speed")
	var s := Cameras.value(entry, "along") + speed * gone
	var high := Cameras.value(entry, "height")
	var side := signf(high) if high != 0.0 else 1.0
	high += side * Cameras.value(entry, "climb") * gone
	var aside := (Cameras.value(entry, "side") + Cameras.value(entry, "drift") * gone) * 0.01
	var looks := (signf(speed) if speed != 0.0 else 1.0) * (-1.0 if Cameras.choice(entry, "faces") == "back" else 1.0)
	var ahead := s + Cameras.value(entry, "ahead") * looks
	var eye := ribbon.point(Vector3(aside, high * 0.01, s * 0.01))
	var out := EyeShot.of(eye, ribbon.point(Vector3(aside * 0.4, 0.0, ahead * 0.01)), Cameras.value(entry, "lens"),
		Cameras.value(entry, "miniature"))
	var under := ribbon.frame(s).basis
	out.up = under.y * side
	# (over its back, the back is the ground: turned over along the way it goes)
	if side < 0.0:
		under = under * Basis(Vector3.BACK, PI)
	var before := Cameras.value(entry, "ahead") * looks
	out.level = Transform3D(under.inverse() * out.transform().basis,
		Vector3(aside * side, absf(high) * 0.01, (speed * gone - before) * 0.01))
	return out


## Entry [param entry] (the [param index]th of its list) as a frame takes it, drawn with [param seed] over [param box] along
## [param streets]: a street with none to go down circles the whole instead.
static func taken_of(entry: Dictionary, index: int, seed: int, box: AABB, streets: Array, width := 2.6,
		ribbon: Ribbon = null) -> Taken:
	var k := Taken.new()
	k.entry = entry
	var fields: Dictionary = Registry.field(Cameras.REGISTRY, String(entry.get("sort", "")), "fields", {})
	k.out = Cameras.value(entry, "out") if fields.has("out") else 0.0
	k.glide = Cameras.value(entry, "glide") if fields.has("glide") else 0.0
	k.change = CHANGES.get(Cameras.choice(entry, "transition"), Change.FLY) if fields.has("transition") else Change.FLY
	k.unbroken = bool(entry.get("unbroken", false))
	match String(entry.get("sort", "")):
		"aerial":
			k.way = Way.DISTRICT
			k.draw = Roll.unit(seed, "district %d" % index)
		"street":
			k.line = street_of(entry, box, streets, Roll.unit(seed, "street %d" % index), width)
			if k.line.size() >= 2:
				k.way = Way.STREET
				k.winds = Geo.winds(k.line)
				k.draw = Roll.unit(seed, "street start %d" % index)
				k.draw2 = Roll.unit(seed, "street way %d" % index)
			else:
				k.entry = {}
		"ride" when ribbon != null:
			k.way = Way.RIDE
			k.ribbon = ribbon
		"ride":
			k.entry = {}
		"pass" when entry.get("line") is PackedVector3Array:
			k.way = Way.PASS
		"pass":
			k.entry = {}
	return k


## How far from the middle the story's places are, in widths of what stands, and how far apart along a ribbon, in its widths.
const PLACE_OFF := 0.2
const PLACE_ALONG := 4.0


## [param k] ([method taken_of], drawn with [param seed] over [param box] along [param streets]) seeing place [param place] of the
## story's [param places] ([member ShowFeed.story]): they lie evenly round the middle, the first the way the episode's number
## points, and a district, a street and a way round are each the place's own, the same whenever it is come back to; along a
## ribbon they lie either side of where the camera says it begins.
static func at_place(k: Taken, place: int, places: int, seed: int, box: AABB, streets: Array, width := 2.6) -> Taken:
	var round := float(place) / float(maxi(places, 1))
	var way := fposmod(Roll.unit(seed, "story place") + round, 1.0)
	match k.way:
		Way.DISTRICT:
			k.draw = way
		Way.STREET:
			var mid := box.get_center() if box.size.length() > 0.0 else Vector3.ZERO
			k.spot = mid + Vector3(cos(way * TAU), 0.0, sin(way * TAU)) * PLACE_OFF * _width_of(box, width)
			k.line = street_by(k.entry, box, streets, k.spot, width)
			k.winds = Geo.winds(k.line)
			# (gone down the way there is more of it)
			var gone := 0.0
			var total := 0.0
			var best := INF
			for i in k.line.size():
				if i > 0:
					total += Vector2(k.line[i].x - k.line[i - 1].x, k.line[i].z - k.line[i - 1].z).length()
				var d := Vector2(k.line[i].x - k.spot.x, k.line[i].z - k.spot.z).length()
				if d < best:
					best = d
					gone = total
			k.draw2 = 0.0 if gone < total * 0.5 else 1.0
		Way.RIDE:
			var off := float((place + 1) / 2) * (1.0 if place % 2 == 1 else -1.0) * PLACE_ALONG * k.ribbon.width
			k.entry = k.entry.merged({"along": clampf(Cameras.value(k.entry, "along") + off, k.ribbon.from, k.ribbon.to)}, true)
		Way.PASS:
			pass
		_:
			if not k.entry.is_empty():
				k.entry = k.entry.merged({"start": Cameras.value(k.entry, "start") + round * 360.0}, true)
	return k


## The cameras of [param turns] as a frame takes them, each at its place of the story's [param places] where it has one, and
## handing over to a place the story moves to no slower than that turn lets it ([member Cameras.Turns.overs]).
static func taken_at(turns: Cameras.Turns, places: int, seed: int, box: AABB, streets: Array, width := 2.6,
		ribbon: Ribbon = null) -> Array[Taken]:
	if turns.of.is_empty():
		return taken(turns.list, seed, box, streets, width, ribbon)
	var out: Array[Taken] = []
	for i in turns.list.size():
		out.append(at_place(taken_of(turns.list[i], turns.of[i], seed, box, streets, width, ribbon), turns.places[i], places,
			seed,
			box, streets, width))
		if i > 0:
			out[i - 1].over_most = turns.overs[i]
			out[i - 1].glide = minf(out[i - 1].glide, turns.overs[i])
	return out


## Each of [param takes] told how long it is seen, its turns beginning as [param starts] says ([method Cameras.turn_starts]) in a
## show [param length] seconds long; and none handing over for longer than the turn after it lasts, whose own change would cut it
## off.
static func timed(takes: Array[Taken], starts: Array, length: float) -> void:
	for i in starts.size():
		var at: Array = starts[i]
		var k := takes[int(at[1])]
		if i + 2 < starts.size():
			k.glide = minf(k.glide, float((starts[i + 2] as Array)[0]) - float((starts[i + 1] as Array)[0]))
		k.lasts = maxf((float((starts[i + 1] as Array)[0]) + k.glide if i + 1 < starts.size() else length) - float(at[0]), 1.0)
		k.length = length
		_led(k, float(at[0]))


# A way a creature leads, worked out for as long as it is seen.
static func _led(k: Taken, began := 0.0) -> void:
	if k.way != Way.PASS or not k.entry.has("led") or k.led != null and k.led.lasts == k.lasts and k.led.began == began:
		return
	k.led = LedWay.of(k.entry["led"], k.entry["line"], k.lasts, float(k.entry["lens"]), float(k.entry["miniature"]),
		int(k.entry["salt"]), began)
	k.led.bokeh = float(k.entry.get("bokeh", 1.0))
	k.led.sharp = float(k.entry.get("sharp", 0.0))


## Each of [param takes] that flies to the next told how ([EyeFlight]) and given the time it needs to be gentle, as far as the
## turn it flies into ([constant FLIGHT_SHARE]) and the story leave it ([method timed] first), never turning back between two that
## go the same way round one thing while there is time not to ([method _kept_round]), over the land [param land] and the
## roofs of [param sky] (either null for none; with [param band] a ribbon's, which is flown round, [method Skyline.meets]); the
## rest as [method seen] takes them. One with too little time for where it goes dissolves ([method _unhurried]), and so does one
## that cannot help going through a ribbon's own slab ([method EyeFlight.goes_through]).
static func flown(takes: Array[Taken], starts: Array, box: AABB, width := 2.6, far := false, land: Landform = null,
		sky: Skyline = null, band := false) -> void:
	for i in range(1, starts.size()):
		var going := takes[int((starts[i - 1] as Array)[1])]
		var next := takes[int((starts[i] as Array)[1])]
		if going.change != Change.FLY or going.glide <= 0.0:
			continue
		var was := float((starts[i - 1] as Array)[0])
		var since := float((starts[i] as Array)[0])
		var blocked := func(_a: Vector3, b: Vector3) -> bool:
			if land != null and b.y < land.height_at(b.x * 100.0, b.z * 100.0) * 0.01 + OVER_LAND:
				return true
			return sky != null and b.y < sky.ground + (sky.top_at(b.x, b.z) - sky.ground) * SPIRES
		# (a ribbon's own slab is gone round, never through: its margin is only kept where it can be)
		var through := Callable()
		if band:
			blocked = func(a: Vector3, b: Vector3) -> bool: return sky != null and sky.meets(a, b, OVER_FLOWN)
			through = func(a: Vector3, b: Vector3) -> bool: return sky != null and sky.meets(a, b, 0.0)
		var leaving := func(u: float) -> EyeShot: return of_taken(since + u * going.glide, was, going, box, width, far, land)
		var coming := func(u: float) -> EyeShot: return of_taken(since + u * going.glide, since, next, box, width, far, land)
		going.flight = EyeFlight.planned(leaving, coming, blocked, 0, through)
		var told := going.glide
		var until := float((starts[i + 1] as Array)[0]) if i + 1 < starts.size() else since + next.lasts
		var room := minf((until - since) * lerpf(FLIGHT_SHARE, 0.85, EyeFlight.calm), going.over_most)
		for _n in FLIGHT_TRIES:
			var longer := minf(going.flight.needs(leaving, coming), room)
			if longer <= going.glide * 1.02:
				break
			_hand_over(going, longer)
			going.flight = EyeFlight.planned(leaving, coming, blocked, 0, through)
		_kept_round(going, leaving, coming, blocked, minf(until - since, going.over_most), through)
		_unhurried(going, leaving, coming, blocked, minf((until - since) * lerpf(HURRIED_SHARE, 0.95, EyeFlight.calm),
			going.over_most), told, through)
		# (a flight that cannot help going through the world's own slab is no flight: it dissolves)
		if going.flight != null and through.is_valid() and not going.unbroken \
			and going.flight.goes_through(leaving, coming, through):
			_hand_over(going, told)
			going.change = Change.DISSOLVE
			going.flight = null
		# (coasting to rest and setting off take their own few seconds however long the flight is drawn out: never a long hold)
		if going.flight != null:
			going.flight.settle = minf(EyeFlight.SETTLE, EyeFlight.SETTLE_SECS / maxf(going.glide, 1e-3))


# The flight of `going` from shot `leaving` to `coming`, where they look at two different things, given up to `most` (s) if it is
# hurried; still rushed, they dissolve over the `told` seconds instead.
static func _unhurried(going: Taken, leaving: Callable, coming: Callable, blocked: Callable, most: float, told: float,
		through := Callable()) -> void:
	# (one [method _kept_round] made a dissolve flies nothing)
	if going.flight == null:
		return
	var rush := going.flight.rush(leaving, coming)
	if rush <= HURRIED * going.glide or EyeFlight.one_thing(leaving.call(0.5), coming.call(0.5)):
		return
	var longer := minf(rush / HURRIED, most)
	if longer > going.glide:
		_hand_over(going, longer)
		going.flight = EyeFlight.planned(leaving, coming, blocked, 0, through)
		rush = going.flight.rush(leaving, coming)
	if rush > RUSHED * going.glide and not going.unbroken:
		_hand_over(going, told)
		going.change = Change.DISSOLVE
		going.flight = null


# Camera `k` handing over in `secs`, seen for as much longer or less.
static func _hand_over(k: Taken, secs: float) -> void:
	k.lasts += secs - k.glide
	k.glide = secs


# The flight of `going` from shot `leaving` to `coming` (each over its hand-over as it then is) kept from turning back where both
# go the same way round one thing: given the least time, up to `most` (s), in which their own going round carries it there; else,
# where `most` is time enough for it, flown on all the way round; else left as it is.
static func _kept_round(going: Taken, leaving: Callable, coming: Callable, blocked: Callable, most: float,
		through := Callable()) -> void:
	var way := EyeFlight.both_round(leaving, coming)
	if way == 0 or going.flight.turned_back(leaving, coming, way) <= EyeFlight.BACK:
		return
	var told := going.glide
	for k: int in range(1, (FLIGHT_LONGER if most > told else 0) + 1):
		_hand_over(going, lerpf(told, most, float(k) / FLIGHT_LONGER))
		if EyeFlight.between(leaving.call(0.5), coming.call(0.5)).turned_back(leaving, coming, way) <= EyeFlight.BACK:
			going.flight = EyeFlight.planned(leaving, coming, blocked, 0, through)
			return
	# (as long as it can be, and sooner where it need not)
	var round := EyeFlight.planned(leaving, coming, Callable(), way)
	var secs := round.needs(leaving, coming) * EyeFlight.GENTLE / EyeFlight.ROUNDING
	if most < told or secs > most or EyeFlight.calm >= 0.5:
		_hand_over(going, told)
		# (calm, it never loops: all the way round or not at all, and not at all is a fade)
		if EyeFlight.calm >= 0.5 and not going.unbroken:
			going.change = Change.DISSOLVE
			going.flight = null
		return
	_hand_over(going, maxf(secs, told))
	going.flight = EyeFlight.planned(leaving, coming, blocked, way, through)


## The cameras of [param list] that see a world with the ways through it [param passes] ([method Passes.of]), hung on a ribbon or
## not: its passes among them, or alone.
static func with_passes(list: Array, passes: Dictionary, ribbon: bool) -> Array:
	var ways: Array = passes.get("list", [])
	return ways if bool(passes.get("only", false)) else Cameras.over(list, ribbon) + ways


## Each of [param list]'s entries as a frame takes it ([method taken_of]).
static func taken(list: Array, seed: int, box: AABB, streets: Array, width := 2.6, ribbon: Ribbon = null) -> Array[Taken]:
	var out: Array[Taken] = []
	for i in list.size():
		out.append(taken_of(list[i], i, seed, box, streets, width, ribbon))
	return out


## The shot of [param k] at show time [param t], its turn begun at [param since], over what fills [param box]; [param far] where
## there is land to see past it ([method outward]), [param land] that land.
static func of_taken(t: float, since: float, k: Taken, box: AABB, width := 2.6, far := false, land: Landform = null) -> EyeShot:
	var s: EyeShot
	match k.way:
		Way.DISTRICT:
			s = district(t, k.entry, box, k.draw, width, k.fit, k.turned)
		Way.STREET:
			return down_street(t - since, k.entry, k.line, k.spot if k.spot.is_finite() else box.get_center(), k.draw, k.draw2,
				k.winds, box.size.y * LOW_SHARE)
		Way.RIDE:
			return ride(t - since, k.entry, k.ribbon)
		Way.PASS:
			if k.led != null:
				return k.led.shot(t - since)
			var p := Passes.on_past((t - since) / maxf(k.lasts, 0.1), maxf(k.lasts, 0.1), k.entry)
			if k.moved != null:
				var by := k.moved.middle_at(t, k.length)
				p.eye += by
				p.at += by
			return p
		_:
			s = shot(t, k.entry, box, width, since, k.fit, k.turned)
	if not far:
		return s
	s.mini *= FAR_MINI
	return clear_of(outward(s, k.out), land)


## How much nearer or farther a circle is tried at where a ribbon is in its way, and how often along its turn it is looked at (s).
const FITS := [1.0, 0.88, 1.14, 0.76, 1.3, 0.64, 1.5, 0.52, 1.75, 0.42, 2.0, 0.34]
const FIT_EVERY := 2.5
## ...how much room it is given round it, a share of the ribbon's width, and how far round it is begun where no fit is clear
## (degrees).
const FIT_ROOM := 0.14
const FIT_WIDE := 0.4
const FIT_ROUND := [0.0, 40.0, -40.0, 85.0, -85.0, 130.0, -130.0, 180.0]


## Every circle of [param takes], over the whole or a district, given the fit and the way round nearest its own numbers at which
## no loop of [param ribbon] comes between it and what it looks at, all through its turn (the one least in the way where none is
## clear). [param starts]: when each turn begins ([method Cameras.turn_starts]), in a show [param length] seconds long; [param
## far] as [method of_taken] takes it.
static func fitted(takes: Array[Taken], ribbon: Ribbon, box: AABB, starts: Array, length: float, width := 2.6, far := false) \
		-> void:
	if ribbon == null or box.size.length() <= 0.0:
		return
	for n in starts.size():
		var k := takes[int((starts[n] as Array)[1])]
		if k.way != Way.WHOLE and k.way != Way.DISTRICT:
			continue
		# (as far off as its eye ever is at the farthest it is tried, and the band's own width more)
		var off := Vector2(Cameras.value(k.entry, "height"), Cameras.value(k.entry, "reach")).length() * 2.5
		if k.way == Way.DISTRICT:
			off += Cameras.value(k.entry, "off")
		var lie := ribbon.boards(box.get_center(), _width_of(box, width) * off + ribbon.width * 0.01)
		var since := float((starts[n] as Array)[0])
		var until := (float((starts[n + 1] as Array)[0]) if n + 1 < starts.size() else maxf(length, since)) + k.glide
		var least := 1 << 30
		k.fit = 1.0
		k.turned = 0.0
		for round: float in FIT_ROUND:
			for fit: float in FITS:
				var missed := 0
				var t := since
				while t <= until and missed < least:
					var s := shot(t, k.entry, box, width, since, fit, round) if k.way == Way.WHOLE \
						else district(t, k.entry, box, k.draw, width, fit, round)
					if far:
						s = outward(s, k.out)
					missed += int(ribbon.in_way(lie, s.eye, s.at, ribbon.width * 0.01 * FIT_ROOM, FIT_WIDE))
					t += FIT_EVERY
				if missed < least:
					least = missed
					k.fit = fit
					k.turned = round
				if least == 0:
					break
			if least == 0:
				break


## How much of its camera's Miniature is left where there is land to see past the place: the country is the picture, not a blur
## round a model.
const FAR_MINI := 0.45


## The shot the eye is flown by at show time [param t] ([method seen]'s `shot`).
static func turned(t: float, list: Array, length: float, seed: int, box: AABB, takes: Array[Taken], width := 2.6,
		starts: Array = []) -> EyeShot:
	return seen(t, list, length, seed, box, takes, width, starts).shot


## What the eye sees at show time [param t] of a show [param length] seconds long (0 while not known), its cameras [param list]
## (the format's in force) taking turns drawn with [param seed], over what fills [param box], each as [param takes] takes it
## ([method taken], in the list's order): the turn's own shot, the one before handing over to it by that one's Transition over
## its Transition over, eased - the shot before dissolving away over it, flown from, or shown until the frame is black and the
## turn's own coming out of it. [param starts] is [method Cameras.turn_starts]' answer where kept, [param far] and [param land] as
## [method of_taken] takes them.
static func seen(t: float, list: Array, length: float, seed: int, box: AABB, takes: Array[Taken], width := 2.6,
		starts: Array = [], far := false, land: Landform = null, knocks := PackedVector4Array(), hard := 1.0,
		room: EyeRoom = null) -> Seen:
	var out := _seen(t, list, length, seed, box, takes, width, starts, far, land)
	if not knocks.is_empty() and hard > 0.0:
		out.shot = Knocked.over(out.shot, t, knocks, hard)
	if room != null:
		_led_aside(out.shot, room.at(t))
		if out.away != null:
			_led_aside(out.away, room.at(t, true))
	Thirds.turned(out.shot, out.framed, out.aspect)
	if out.away != null:
		Thirds.turned(out.away, out.away_framed, out.aspect)
	return out


static func _led_aside(s: EyeShot, by: Vector3) -> void:
	s.eye += by
	s.at += by


## How far aside the eye of the turns [param starts] of [param takes] is led for nothing in [param stands] to be in its way
## ([EyeRoom]), up to show time [param until]; the rest as [method seen] takes them. Null for a show with no length yet.
static func room_of(list: Array, length: float, seed: int, box: AABB, takes: Array[Taken], width: float, starts: Array,
		far: bool, land: Landform, stands: Skyline, until: float) -> EyeRoom:
	if length <= 0.0 or stands == null or starts.is_empty():
		return null
	var ends := PackedFloat32Array([float((starts[0] as Array)[0])])
	ends.append_array(cuts_of(takes, starts))
	ends.append(until)
	var spans := PackedVector2Array()
	for i in ends.size() - 1:
		spans.append(Vector2(ends[i], ends[i + 1]))
	# (a shot goes on under the one it dissolves into)
	for i in range(1, starts.size()):
		var going := takes[int((starts[i - 1] as Array)[1])]
		var at := float((starts[i] as Array)[0])
		if going.change == Change.DISSOLVE and going.glide > 0.0:
			for k in spans.size() - 1:
				if is_equal_approx(spans[k].y, at):
					spans[k].y = minf(at + going.glide, ends[k + 2])
	var shots := func(t: float, i: int) -> EyeShot:
		var v := _seen(t, list, length, seed, box, takes, width, starts, far, land)
		return v.shot if t < ends[i + 1] else v.away
	return EyeRoom.planned(spans, shots, EyeRoom.Boxes.of(stands.lows, stands.highs), land)


## Where the shots of [param takes] snap ([method Knocked.found]) over the whole show, what a fade or black hides left out; the
## rest as [method seen] takes them.
static func knocks_of(list: Array, length: float, seed: int, box: AABB, takes: Array[Taken], width: float, starts: Array,
		far: bool, land: Landform) -> PackedVector4Array:
	var shots := func(at: float) -> EyeShot:
		var v := _seen(at, list, length, seed, box, takes, width, starts, far, land)
		return v.shot if v.away_alpha < 0.5 and v.black < 0.5 else null
	return Knocked.found(shots, 0.0, length, cuts_of(takes, starts)) if length > 0.0 else PackedVector4Array()


## When the shot flown is another at once in the turns [param starts] of [param takes] (s, in order): wherever one is not flown
## to from the one before it - a cut, a dissolve's beginning, the middle of a change through black.
static func cuts_of(takes: Array[Taken], starts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in range(1, starts.size()):
		var going := takes[int((starts[i - 1] as Array)[1])]
		if going.change != Change.FLY or going.glide <= 0.0:
			out.append(float((starts[i] as Array)[0]) + (going.glide * 0.5 if going.change == Change.BLACK else 0.0))
	return out


static func _seen(t: float, list: Array, length: float, seed: int, box: AABB, takes: Array[Taken], width := 2.6,
		starts: Array = [], far := false, land: Landform = null) -> Seen:
	var out := Seen.new()
	var turn := Cameras.turns_at(list, t, length, seed, starts)
	if turn == null or turn.index >= takes.size():
		out.shot = shot(t, {}, box, width)
		return out
	var now := takes[turn.index]
	out.shot = of_taken(t, turn.t0, now, box, width, far, land)
	out.framed = now.framed
	out.aspect = now.aspect
	out.since = turn.t0
	out.turned = WindowEye.turn(WindowEye.facing(of_taken(turn.t0, turn.t0, now, box, width, far, land)),
		WindowEye.facing(out.shot))
	if turn.before.is_empty() or turn.before_index >= takes.size():
		return out
	# the camera handing over says how: its Transition, over its Transition over
	var going := takes[turn.before_index]
	var u := (t - turn.t0) / going.glide if going.glide > 0.0 else 1.0
	if u >= 1.0:
		return out
	var was := of_taken(t, turn.before_t0, going, box, width, far, land)
	var gone := WindowEye.turn(WindowEye.facing(of_taken(turn.before_t0, turn.before_t0, going, box, width, far, land)),
		WindowEye.facing(was))
	match going.change:
		Change.FLY:
			var flight := going.flight if going.flight != null else EyeFlight.between(was, out.shot)
			# (each shot read where the flight has it coast to rest or set off from it)
			was = of_taken(turn.t0 + flight.left(u) * going.glide, turn.before_t0, going, box, width, far, land)
			var come := of_taken(turn.t0 + flight.came(u) * going.glide, turn.t0, now, box, width, far, land)
			out.shot = flight.shot(was, come, u)
			out.turned = gone.lerp(out.turned, Hands.smooth(u))
			out.framed = going.framed.lerp(now.framed, Hands.smooth(u))
		Change.DISSOLVE:
			out.away = was
			out.away_framed = going.framed
			out.away_alpha = 1.0 - Hands.smooth(u)
			out.away_turned = gone
		Change.BLACK:
			if u < 0.5:
				out.shot = was
				out.framed = going.framed
				out.turned = gone
			out.black = 1.0 - Hands.smooth(absf(u * 2.0 - 1.0))
	return out


## How far in front of the lens the tilt-shift sheet hangs for shot [param s] over ground at [param floor_y] (m): a share of the
## eye's height over it, between [constant SHEET_LEAST] and [constant SHEET].
static func sheet_for(s: EyeShot, floor_y: float) -> float:
	return minf(clampf((s.eye.y - floor_y) * SHEET_SHARE, SHEET_LEAST, SHEET), s.eye.distance_to(s.at) * SHEET_NEAR)


## How near shot [param s] is drawn from (m), its sheet hung at [param sheet]: just inside the sheet, or it would be clipped away;
## with none ([MiniatureSheet]), [constant BARE] of that, so what an eye stands among is there to be seen.
static func near_for(s: EyeShot, sheet: float) -> float:
	return sheet * 0.4 * (1.0 if s.mini > MiniatureSheet.LEAST else BARE)


# What stands now, as the eye is led round it: none on a ribbon, whose band is flown round as it is.
func _stands_now() -> Skyline:
	if not _asks_sky.is_valid() or _asks_ribbon.is_valid() and _asks_ribbon.call() != null:
		return null
	return _asks_sky.call() as Skyline


func took_parts() -> void:
	var who: Object = format.answerer("stood_box")
	_stood = Callable(who, "stood_box") if who != null else Callable()
	var stands: Object = format.answerer("what_stands")
	_asks_stands = Callable(stands, "what_stands") if stands != null else Callable()
	var ways: Object = format.answerer("streets")
	_streets = Callable(ways, "streets") if ways != null else Callable()
	var lands: Object = format.answerer("land_under")
	_asks_land = Callable(lands, "land_under") if lands != null else Callable()
	var ribbons: Object = format.answerer("ribbon_under")
	_asks_ribbon = Callable(ribbons, "ribbon_under") if ribbons != null else Callable()
	var skies: Object = format.answerer("skyline")
	_asks_sky = Callable(skies, "skyline") if skies != null else Callable()
	var ways_in: Object = format.answerer("world_passes")
	_asks_passes = Callable(ways_in, "world_passes") if ways_in != null else Callable()
	var moves: Object = format.answerer("world_moved")
	_asks_moved = Callable(moves, "world_moved") if moves != null else Callable()
	_asks_reach = Callable(lands, "world_reach") if lands != null and format.answerer("world_reach") == lands else Callable()


func took_document(doc: Dictionary, _changed: PackedStringArray) -> void:
	var told := DataPath.record(doc.get("table"))
	if told.has("seed"):
		_seed = int(told["seed"])


# The note's camera follow as it now is, read once each time it changes: how calm its flights are and how hard its shots snap.
func _followed() -> void:
	var f := format.camera_follow()
	_calm = float(f["calm"])
	_hard = float(f["knocks"])


func settings_changed() -> void:
	_sort = String(setting("camera"))
	_width = float(setting("width"))


func mount(st: SubViewport) -> void:
	settings_changed()
	_followed()
	if format.feed != null and not format.feed.camera_follow_changed.is_connected(_followed):
		format.feed.camera_follow_changed.connect(_followed)
	var band := vec2("band")
	_mini = MiniatureSheet.new(band, SHEET)
	_mini.name = "Miniature"
	_mini.layers = SHEET_LAYER
	_away_mini = MiniatureSheet.new(band, SHEET)
	_away_mini.name = "MiniatureAway"
	_away_mini.layers = AWAY_LAYER
	if format.world_root != null:
		format.world_root.add_child(_mini)
		format.world_root.add_child(_away_mini)
	_st = st
	_away = SubViewport.new()
	_away.name = "TransitionAway"
	for k: Variant in WorldStage.STAGE:
		_away.set(k, WorldStage.STAGE[k])
	_away.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_away.size = st.size
	_away_cam = Camera3D.new()
	_away_cam.cull_mask = AWAY_SEES
	_away.add_child(_away_cam)
	st.add_child(_away)
	_away_cam.current = true
	_over = CanvasLayer.new()
	_over.name = "Transition"
	_over.layer = OVER_LAYER
	_away_rect = TextureRect.new()
	_away_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_away_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_away_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_away_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_away_rect.texture = _away.get_texture()
	_away_rect.visible = false
	_black = ColorRect.new()
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.visible = false
	_over.add_child(_away_rect)
	_over.add_child(_black)
	st.add_child(_over)


func on_stage_resized(size: Vector2) -> void:
	if size.y > 0.0:
		_aspect = size.x / size.y


## The whole show's fade up from black and down to it at its ends is this part's: laid with a change's black over the world.
func owns_bookend() -> bool:
	return true


func advance(_features: Variant, _delta: float, bookend: float) -> void:
	_bookend = clampf(bookend, 0.0, 1.0)
	picture_light = _bookend


## How far the eye has turned since its shot began, and the one a dissolve still shows: the one record, written each frame.
func eye_looks() -> WindowEye.Looks:
	return _looks


## The shots as they stand, known ahead ([ShownShots]).
func shown_shots() -> ShownShots:
	return _shown


## The cameras [param list] with the lengths set on them as the place standing draws them ([method Cameras.staged]), worked again
## only where the list or the place is another.
func _at_scale(list: Array) -> Array:
	var stands: Dictionary = _asks_stands.call() if _asks_stands.is_valid() else {}
	if not is_same(stands, _stands):
		_stands = stands
		_scale = float(DataPath.at(stands, ["scale"], 0.0))
		_staged_of = []
	if _staged_of.is_empty() or _staged_of[0] != list:
		_staged_of = [list.duplicate(true)]
		_staged = Cameras.staged(list, _scale)
	return _staged


## What a camera plan is worked from ([method plan_of]), every answer asked of the other parts taken on this thread first.
class Asked:
	var list: Array = []
	var length := 0.0
	var whole := 0.0              # how long the show runs, where its last shot goes on past [member length]
	var seed := 0
	var story := PackedVector3Array()
	var places := 0
	var calm := 0.0
	var hard := 1.0
	var box := AABB()
	var streets: Array = []
	var width := 2.6
	var aspect := 1.0
	var ribbon: Ribbon = null
	var passes := {}
	var reach := 0.0
	var land: Landform = null
	var flown_land: Landform = null
	var sky: Skyline = null
	var stands: Skyline = null    # what its eye is led round ([EyeRoom])
	var moved: WorldMoves.Moved = null


## A camera plan for the whole show: its turns, each turn taken, where it snaps, and its shots as others ask them ahead.
class Planned:
	var list: Array = []
	var starts: Array = []
	var length := 0.0
	var reach := 0.0
	var land: Landform = null
	var takes: Array[Taken] = []
	var knocks := PackedVector4Array()
	var shown: ShownShots = null
	var room: EyeRoom = null


## The plan for [param a]: pure but for [member EyeFlight.calm], set as it begins.
static func plan_of(a: Asked) -> Planned:
	var out := Planned.new()
	var alone := bool(a.passes.get("only", false))
	var turns := Cameras.story_turns(with_passes(a.list, a.passes, a.ribbon != null), a.length, a.seed,
		a.story if not alone else PackedVector3Array(), a.places if not alone else 0)
	out.list = turns.list
	out.starts = turns.starts
	out.length = turns.length
	out.reach = a.reach
	out.land = a.land
	out.takes = taken_at(turns, a.places, a.seed, a.box, a.streets, a.width, a.ribbon)
	for k in out.takes:
		k.framed = Thirds.of(k.entry, a.aspect)
		k.aspect = a.aspect
		if k.way == Way.PASS and bool(k.entry.get("follows", false)):
			k.moved = a.moved
	EyeFlight.calm = a.calm
	timed(out.takes, out.starts, out.length)
	fitted(out.takes, a.ribbon, a.box, out.starts, out.length, a.width, a.reach > 0.0)
	flown(out.takes, out.starts, a.box, a.width, a.reach > 0.0, a.flown_land, a.sky, a.ribbon != null)
	for k in out.takes:
		_led(k, k.led.began if k.led != null else 0.0)
	out.knocks = knocks_of(out.list, out.length, a.seed, a.box, out.takes, a.width, out.starts, a.reach > 0.0, a.land)
	if a.length <= 0.0 or a.box.size.length() <= 0.0 or out.starts.is_empty():
		return out
	out.room = room_of(out.list, out.length, a.seed, a.box, out.takes, a.width, out.starts, a.reach > 0.0, a.flown_land, a.stands,
		maxf(a.length, a.whole))
	var spans := PackedVector2Array()
	for i in out.starts.size():
		spans.append(Vector2(float((out.starts[i] as Array)[0]),
			float((out.starts[i + 1] as Array)[0]) if i + 1 < out.starts.size() else maxf(a.length, a.whole)))
	var by := out.list
	var long := out.length
	var takes := out.takes
	var starts := out.starts
	var far := a.reach > 0.0
	var land := out.land
	var knocks := out.knocks
	var room := out.room
	out.shown = ShownShots.new(spans, func(at: float) -> EyeShot:
		return CirclingPart.seen(at, by, long, a.seed, a.box, takes, a.width, starts, far, land, knocks, a.hard, room).shot,
		a.aspect)
	out.shown.fading = func(at: float) -> EyeShot:
		return CirclingPart.seen(at, by, long, a.seed, a.box, takes, a.width, starts, far, land, PackedVector4Array(), 1.0,
			room).away
	for i in out.starts.size():
		out.shown.overs.append(out.takes[int((out.starts[i - 1] as Array)[1])].glide if i > 0 else 0.0)
		var entry := out.takes[int((out.starts[i] as Array)[1])].entry
		var led := out.takes[int((out.starts[i] as Array)[1])].led
		if led != null:
			out.shown.led.append(ShownShots.Lead.of(led.by, spans[i], led))
		for c: Dictionary in entry.get("with", []):
			var goes := LedWay.of(c["led"], c["line"], spans[i].y - spans[i].x, 60.0, 0.0, int(c["salt"]), spans[i].x)
			out.shown.led.append(ShownShots.Lead.of(goes.by, spans[i], goes))
		if entry.has("flown"):
			out.shown.beside.append((entry["flown"] as Dictionary).merged({"span": spans[i], "settled": out.shown.settled(i)}))
	out.shown.cuts = cuts_of(out.takes, out.starts)
	return out


var _plan_task := -1
var _plan_box: Array = []            # what the worker made, handed back
var _plan_next: Asked = null         # asked again while one was being made


func _plan_begun(a: Asked) -> void:
	var box: Array = []
	_plan_box = box
	_plan_task = WorkerThreadPool.add_task(func() -> void: box.append(CirclingPart.plan_of(a)), true, "the camera's plan")


# The plan [param p] taken as the one the frame follows.
func _took(p: Planned) -> void:
	_list = p.list
	_starts = p.starts
	_length = p.length
	_reach = p.reach
	_land = p.land
	_takes = p.takes
	_knocks = p.knocks
	_shown = p.shown
	_room = p.room


func after_advance(_delta: float) -> void:
	# a show stopped lets go of its sheets and its changes' overlay ([method release]) and the format lives on to play again
	if _over == null and format.stage != null:
		mount(format.stage)
	var cam := format.world_camera
	if cam == null:
		return
	var box: AABB = _stood.call() if _stood.is_valid() else AABB()
	var list := _force.list(format.feed.cameras if format.feed != null else [], format.key)
	# (turned across the show's own length, where it is played past it: its last shot goes on to the end)
	var length := format.feed.own_length() if format.feed != null else 0.0
	var whole := format.feed.whole_length() if format.feed != null else 0.0
	var story := format.feed.story if format.feed != null else PackedVector3Array()
	var places := format.feed.story_places if format.feed != null else 0
	list = _at_scale(list)
	var calm := _calm
	var hard := _hard
	# (the frame's shape to a twentieth: a window dragged keeps it but for a pixel)
	var of := [list, length, whole, _seed, story, places, calm, snappedf(_aspect, 0.05)]
	var streets: Array = _streets.call() if _streets.is_valid() else []
	var ways: Dictionary = _asks_passes.call() if _asks_passes.is_valid() else {}
	# (one with none answers another empty map each time)
	var other := not is_same(ways, _ways_of) and not (ways.is_empty() and _ways_of.is_empty())
	var changed: bool = of != _starts_of or other or _streets_of.size() != 2 or not is_same(_streets_of[0], streets) \
		or _streets_of[1] != box
	if changed:
		_starts_of = of
		_ways_of = ways
		_streets_of = [streets, box]
		# the whole show's shots, flights and snaps worked from what is asked now: seconds for a wide city, so a worker's while
		# the show plays (the frame that waited would starve the sound), at once for a render
		var ribbon := _asks_ribbon.call() as Ribbon if _asks_ribbon.is_valid() else null
		var asked := Asked.new()
		asked.list = list
		asked.length = length
		asked.whole = whole
		asked.seed = _seed
		asked.story = story
		asked.places = places
		asked.calm = calm
		asked.hard = hard
		asked.box = box
		asked.streets = streets
		asked.width = _width
		asked.aspect = _aspect
		asked.ribbon = ribbon
		asked.passes = ways
		asked.moved = _asks_moved.call() as WorldMoves.Moved if _asks_moved.is_valid() else null
		asked.reach = float(_asks_reach.call()) if _asks_reach.is_valid() else 0.0
		asked.land = _asks_land.call() as Landform if _asks_land.is_valid() and asked.reach > 0.0 else null
		asked.flown_land = asked.land if asked.land != null or not _asks_land.is_valid() else _asks_land.call() as Landform
		asked.sky = _asks_sky.call() as Skyline if _asks_sky.is_valid() else null
		asked.stands = _stands_now()
		if ShowFeed.render_waits() or not is_inside_tree():
			_took(plan_of(asked))
		elif _plan_task >= 0:
			_plan_next = asked
		else:
			_plan_begun(asked)
	if _plan_task >= 0 and WorkerThreadPool.is_task_completed(_plan_task):
		WorkerThreadPool.wait_for_task_completion(_plan_task)
		_plan_task = -1
		var got: Planned = _plan_box[0] if not _plan_box.is_empty() else null
		_plan_box = []
		if got != null:
			_took(got)
		if _plan_next != null:
			var next := _plan_next
			_plan_next = null
			_plan_begun(next)
	var v: Seen = null
	if not _starts.is_empty():
		v = seen(format.whole_now(), _list, _length, _seed, box, _takes, _width, _starts, _reach > 0.0, _land, _knocks, hard,
			_room)
	else:
		v = Seen.new()
		v.shot = shot(format.whole_now(), _force.entry(format.feed.cameras if format.feed != null else [], format.key, _sort),
			box,
			_width)
	var s := v.shot
	_looks.turned = v.turned
	_looks.away_turned = v.away_turned
	_looks.away = null
	var floor_y := box.position.y if box.size.length() > 0.0 else 0.0
	var sheet := sheet_for(s, floor_y)
	cam.cull_mask = cam.cull_mask & ~AWAY_LAYER
	cam.global_transform = s.transform()
	cam.keep_aspect = Cameras.keep(_aspect)
	cam.fov = s.fov
	format.looks_at = (cam.get_parent() as Node3D).to_global(s.at) if cam.get_parent() is Node3D and cam.is_inside_tree() \
		else s.at
	# (the tilt-shift sheet hangs inside the near plane's reach: nearer than it, the sheet is clipped away)
	cam.near = near_for(s, sheet)
	cam.far = maxf(maxf(s.eye.distance_to(s.at) * 6.0, 10.0), maxf(_reach, box.size.length()) * 1.5)
	cam.set_meta(CameraProfile.SEES, s.eye.distance_to(s.at) + maxf(_reach, box.size.length()))
	cam.set_meta(CameraProfile.SHARE, s.bokeh)
	cam.set_meta(CameraProfile.SHARP, s.sharp)
	_carry(s, cam)
	if _mini != null:
		_mini.far = sheet
		_mini.before(s, _aspect)
	_changes(v, floor_y, cam)


# The light shot `s` carries, over the shoulder of the eye `cam`: far enough aside that what it falls on has a dark side.
func _carry(s: EyeShot, cam: Camera3D) -> void:
	var bright := maxf(maxf(s.lamp.r, s.lamp.g), s.lamp.b)
	if _lamp == null and bright > 0.001:
		_lamp = DirectionalLight3D.new()
		_lamp.name = "Lamp"
		_st.add_child(_lamp)
	if _lamp == null:
		return
	_lamp.visible = bright > 0.001
	if _lamp.visible:
		_lamp.light_color = Color(s.lamp.r / bright, s.lamp.g / bright, s.lamp.b / bright).linear_to_srgb()
		_lamp.light_energy = bright
		_lamp.global_basis = cam.global_basis * LAMP_FROM


## Lays [param v]'s shot dissolving away and its black over the stage, the eye [param cam]'s look kept by the camera that draws
## that shot; nothing drawn where none shows.
func _changes(v: Seen, floor_y: float, cam: Camera3D) -> void:
	if _over == null:
		return
	var away := v.away != null and v.away_alpha > 0.002
	var black := maxf(v.black, 1.0 - _bookend)
	_black.visible = black > 0.002
	_black.color = Color(0.0, 0.0, 0.0, black)
	_away_rect.visible = away
	if v.since != _drawn_since or away and not _away_on:
		_drawn_since = v.since
		Graphics.shot_begins()
	if away != _away_on:
		_away_on = away
		_away.render_target_update_mode = SubViewport.UPDATE_ALWAYS if away else SubViewport.UPDATE_DISABLED
		if away:
			_away.msaa_3d = _st.msaa_3d
			_away.screen_space_aa = _st.screen_space_aa
			_away.use_taa = _st.use_taa
			_away.use_debanding = _st.use_debanding
			_away.scaling_3d_mode = _st.scaling_3d_mode
			_away.scaling_3d_scale = _st.scaling_3d_scale
			_away.mesh_lod_threshold = _st.mesh_lod_threshold
			_away.use_hdr_2d = _st.use_hdr_2d
	if not away:
		_away_mini.visible = false
		return
	if _away.size != _st.size:
		_away.size = _st.size
	_away_cam.environment = cam.environment
	_away_cam.attributes = cam.attributes
	var sheet := sheet_for(v.away, floor_y)
	_away_cam.global_transform = v.away.transform()
	_away_cam.keep_aspect = cam.keep_aspect
	_away_cam.fov = v.away.fov
	_away_cam.near = near_for(v.away, sheet)
	_away_cam.far = maxf(maxf(v.away.eye.distance_to(v.away.at) * 6.0, 10.0), _reach * 1.5)
	_away_cam.set_meta(CameraProfile.SHARE, v.away.bokeh)
	_away_cam.set_meta(CameraProfile.SHARP, v.away.sharp)
	if _away_cam.is_inside_tree():
		CameraProfile.dress(_away_cam, v.away.at, Vector2(_away.size), _away_lens)
	_away_mini.far = sheet
	_away_mini.before(v.away, _aspect)
	_away_rect.modulate = Color(1.0, 1.0, 1.0, v.away_alpha)
	_looks.away = _away_cam


func release() -> void:
	for n: Node in [_mini, _away_mini, _away, _over, _lamp]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_mini = null
	_away_mini = null
	_lamp = null
	_away = null
	_away_cam = null
	_over = null
	_away_rect = null
	_black = null
	_away_on = false

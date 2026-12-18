extends FormatPart
class_name CirclingPart

## CirclingPart - the world's eye over what stands, its cameras taking turns over the show ([method Cameras.turns_at]: the Camera
## card's cameras of the format, each from where its Takes over at puts it, taking over by its Transition): circling the city
## lazily from high above (`circle`, round the middle of the box the format's distributions fill, `stood_box`, [DistributedPart]),
## circling one district of it lower and nearer (`aerial`), or drifting down one of its streets a little over the heads of whoever
## walks there (`street`, along the streets the distributions cut, `streets`). Overhead and over a district it rises and falls and
## draws nearer and farther a little as it goes, so it never feels like a turntable. Seen as a tilt-shift photograph of a model
## ([MiniatureSheet]), the sheet hung nearer the lower the eye is, so a street's walls stand behind it.
##
## WHERE THE WORLD GOES ON PAST WHAT STANDS ([method DistributedPart.world_reach], a land of many tiles) a camera over it looks
## out as well as down, as far as its Looks out says ([method outward]): the roofs under it, the land beyond, the sky; and it
## never flies into a hill ([method clear_of]). A lane that winds is gone down looking at the lane ahead, round each bend.
##
## A camera takes over from the one before it by its Transition over its Transition over ([method seen]): dissolving, the shot
## before drawn by a camera of its own in the same world and laid over the stage, fading ([constant OVER_LAYER]; drawn only while
## it shows); flown there; or through black. Each camera's tilt-shift sheet is on a layer of its own, left out of the other's.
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
## How far ahead of a street's eye it looks (m), and how far from either end of its street it stops (a share of the street).
const AHEAD := 0.3
const ENDS := 0.06

## The pitch a camera looking wholly out looks at (radians: a little under the horizon), and how far over a hill the eye keeps
## (m).
const LEVEL := -0.07
const OVER_LAND := 0.18
## How far ahead of the eye on a winding lane it looks (m), and how far off straight a street is before it winds (m).
const AHEAD_LANE := 0.34
const STRAIGHT := 0.03
## The highest an eye in a street is, a share of how tall what is framed stands: among low houses it is as low as they are.
const LOW_SHARE := 0.25

## The visual layers of the eye's own tilt-shift sheet and of the one over the shot a dissolve fades away, each left out of the
## other's camera; and the canvas layer that shot and a change's black are laid on: over the world, under all else drawn there.
const SHEET_LAYER := 1 << 8
const AWAY_LAYER := 1 << 9
const OVER_LAYER := -1
## How a camera takes over from the one before it, by its `transition`.
enum Change { DISSOLVE, FLY, BLACK }
const CHANGES := {"dissolve": Change.DISSOLVE, "fly": Change.FLY, "black": Change.BLACK}

var _mini: MiniatureSheet = null
## The shot a dissolve fades away: its viewport (the stage's world, drawn only while it shows), camera and sheet, and where it
## and a change's black are laid over the stage.
var _st: SubViewport = null
var _away: SubViewport = null
var _away_cam: Camera3D = null
var _away_mini: MiniatureSheet = null
var _over: CanvasLayer = null
var _bookend := 1.0               # the whole show's fade as the Director hands it (1 whole, 0 black)
var _away_rect: TextureRect = null
var _black: ColorRect = null
var _away_on := false
var _aspect := 9.0 / 16.0
var _force := Cameras.InForce.new()
## Its settings, read where they change ([method settings_changed]).
var _sort := "circle"
var _width := 2.6
## The answer to `stood_box` (the box what stands fills, [DistributedPart]), found once the parts are made; none, an empty box.
var _stood := Callable()
## The answer to `streets` (the streets what stands was laid along), likewise.
var _streets := Callable()
## The episode's number, and the turns' starts as last worked out with what from (the list, the show's length, the number).
var _seed := 0
var _starts: Array = []
var _starts_of: Array = []
var _reach := 0.0                # how far off there is something to see (m; 0: what stands alone, [method outward])
var _land: Landform = null      # the land under it all
var _asks_reach := Callable()
var _asks_land := Callable()
var _takes: Array[Taken] = []   # the list's entries as a frame takes them ([method taken])
var _streets_of: Array = []     # ...for these streets and this box


## How an entry is seen: circling the whole, a district or down a street.
enum Way { WHOLE, DISTRICT, STREET }


## A Camera card entry as a frame takes it, worked out once: how it is seen, the street it goes down and what it draws.
class Taken:
	var entry: Dictionary
	## How far it looks out over the land as well as down ([method outward]).
	var out := 0.0
	var way := Way.WHOLE
	var line := PackedVector3Array()
	## Whether that street winds, so it is looked down round its bends.
	var winds := false
	var draw := 0.0
	var draw2 := 0.0
	var glide := 0.0
	var change := Change.FLY


## What the eye sees at a moment ([method seen]): the shot it is flown by, the shot before still showing over it as a dissolve
## fades it (`away`, null none, `away_alpha` of it), and how dark a change through black has the frame (`black`, 0-1).
class Seen:
	var shot: EyeShot
	var away: EyeShot = null
	var away_alpha := 0.0
	var black := 0.0


## The shot at show time [param t] of what fills [param box] (meters; empty: a city [param width] wide at the middle), flown by
## Camera card entry [param entry] (`circle`'s numbers, a field unset its row's default).
static func shot(t: float, entry: Dictionary, box: AABB, width := 2.6, since := 0.0) -> EyeShot:
	var e := entry if not entry.is_empty() else {"sort": "circle"}
	var w := _width_of(box, width)
	var mid := box.get_center() if box.size.length() > 0.0 else Vector3.ZERO
	var floor_y := box.position.y if box.size.length() > 0.0 else 0.0
	var at := Vector3(mid.x, floor_y + (box.size.y * 0.15 if box.size.length() > 0.0 else 0.0), mid.z)
	return _round(t, e, at, w, Cameras.value(e, "start"), maxf(t - since, 0.0))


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
	var ground := land.height_at(s.eye.x * 100.0, s.eye.z * 100.0) * 0.01 + OVER_LAND
	var over := s.eye.y - ground
	if over < OVER_LAND * 2.0:
		# (a soft maximum: at the ground's margin it rides over it by a little, high over it not at all)
		var up := log(1.0 + exp(-over / (OVER_LAND * 0.5))) * OVER_LAND * 0.5
		s.eye.y += up
		s.at.y += up
	return s


## How far round a camera at [param speed] (°/s) has gone [param held] seconds into its turn, coming up to that speed from still
## over [param ease] seconds (its speed a smoothstep of the time, so it never jolts): degrees.
static func went(held: float, speed: float, ease: float) -> float:
	if ease <= 0.0:
		return speed * held
	var x := held / ease
	return speed * (ease * (x * x * x - 0.5 * x * x * x * x) if x < 1.0 else ease * 0.5 + held - ease)


## The shot at show time [param t] circling one district of what fills [param box] (`aerial`'s numbers): the district its Off the
## middle widths from the middle, the way [param draw] (0 to 1) points, circled from its far side round.
static func district(t: float, entry: Dictionary, box: AABB, draw: float, width := 2.6) -> EyeShot:
	var w := _width_of(box, width)
	var mid := box.get_center() if box.size.length() > 0.0 else Vector3.ZERO
	var floor_y := box.position.y if box.size.length() > 0.0 else 0.0
	var way := draw * TAU
	var off := Cameras.value(entry, "off") * w
	var at := Vector3(mid.x + cos(way) * off, floor_y + (box.size.y * 0.1 if box.size.length() > 0.0 else 0.0),
		mid.z + sin(way) * off)
	return _round(t, entry, at, w, rad_to_deg(way))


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
	if picks.is_empty():
		return PackedVector3Array()
	return picks[mini(int(draw * picks.size()), picks.size() - 1)]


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


## Whether [param line] bends away from the straight between its ends.
static func winding(line: PackedVector3Array) -> bool:
	var a := Vector2(line[0].x, line[0].z)
	var b := Vector2(line[line.size() - 1].x, line[line.size() - 1].z)
	for p in line:
		if Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b).distance_to(Vector2(p.x, p.z)) > STRAIGHT:
			return true
	return false


## The shot of entry [param entry] (the [param index]th of its list) at show time [param t], its turn begun at [param since], over
## what fills [param box] along [param streets], drawn with [param seed]: a street with none to go down circles instead.
static func of_entry(t: float, since: float, entry: Dictionary, index: int, seed: int, box: AABB, streets: Array,
		width := 2.6) -> EyeShot:
	return of_taken(t, since, taken_of(entry, index, seed, box, streets, width), box, width)


## Entry [param entry] (the [param index]th of its list) as a frame takes it, drawn with [param seed] over [param box] along
## [param streets]: a street with none to go down circles the whole instead.
static func taken_of(entry: Dictionary, index: int, seed: int, box: AABB, streets: Array, width := 2.6) -> Taken:
	var k := Taken.new()
	k.entry = entry
	var fields: Dictionary = Registry.field(Cameras.REGISTRY, String(entry.get("sort", "")), "fields", {})
	k.out = Cameras.value(entry, "out") if fields.has("out") else 0.0
	k.glide = Cameras.value(entry, "glide") if fields.has("glide") else 0.0
	k.change = CHANGES.get(Cameras.choice(entry, "transition"), Change.DISSOLVE) if fields.has("transition") else Change.FLY
	match String(entry.get("sort", "")):
		"aerial":
			k.way = Way.DISTRICT
			k.draw = Roll.unit(seed, "district %d" % index)
		"street":
			k.line = street_of(entry, box, streets, Roll.unit(seed, "street %d" % index), width)
			if k.line.size() >= 2:
				k.way = Way.STREET
				k.winds = winding(k.line)
				k.draw = Roll.unit(seed, "street start %d" % index)
				k.draw2 = Roll.unit(seed, "street way %d" % index)
			else:
				k.entry = {}
	return k


## Each of [param list]'s entries as a frame takes it ([method taken_of]).
static func taken(list: Array, seed: int, box: AABB, streets: Array, width := 2.6) -> Array[Taken]:
	var out: Array[Taken] = []
	for i in list.size():
		out.append(taken_of(list[i], i, seed, box, streets, width))
	return out


## The shot of [param k] at show time [param t], its turn begun at [param since], over what fills [param box]; [param far] where
## there is land to see past it ([method outward]), [param land] that land.
static func of_taken(t: float, since: float, k: Taken, box: AABB, width := 2.6, far := false, land: Landform = null) -> EyeShot:
	var s: EyeShot
	match k.way:
		Way.DISTRICT:
			s = district(t, k.entry, box, k.draw, width)
		Way.STREET:
			return down_street(t - since, k.entry, k.line, box.get_center(), k.draw, k.draw2, k.winds, box.size.y * LOW_SHARE)
		_:
			s = shot(t, k.entry, box, width, since)
	if not far:
		return s
	s.mini *= FAR_MINI
	return clear_of(outward(s, k.out), land)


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
		starts: Array = [], far := false, land: Landform = null) -> Seen:
	var out := Seen.new()
	var turn := Cameras.turns_at(list, t, length, seed, starts)
	if turn == null or turn.index >= takes.size():
		out.shot = shot(t, {}, box, width)
		return out
	var now := takes[turn.index]
	out.shot = of_taken(t, turn.t0, now, box, width, far, land)
	if turn.before.is_empty() or turn.before_index >= takes.size():
		return out
	# the camera handing over says how: its Transition, over its Transition over
	var going := takes[turn.before_index]
	var u := (t - turn.t0) / going.glide if going.glide > 0.0 else 1.0
	if u >= 1.0:
		return out
	var was := of_taken(t, turn.before_t0, going, box, width, far, land)
	match going.change:
		Change.FLY:
			out.shot = was.toward(out.shot, Hands.smooth(u), box.get_center())
		Change.DISSOLVE:
			out.away = was
			out.away_alpha = 1.0 - Hands.smooth(u)
		Change.BLACK:
			if u < 0.5:
				out.shot = was
			out.black = 1.0 - Hands.smooth(absf(u * 2.0 - 1.0))
	return out


## How far in front of the lens the tilt-shift sheet hangs for shot [param s] over ground at [param floor_y] (m): a share of the
## eye's height over it, between [constant SHEET_LEAST] and [constant SHEET].
static func sheet_for(s: EyeShot, floor_y: float) -> float:
	return clampf((s.eye.y - floor_y) * SHEET_SHARE, SHEET_LEAST, SHEET)


func took_parts() -> void:
	var who: Object = format.answerer("stood_box")
	_stood = Callable(who, "stood_box") if who != null else Callable()
	var ways: Object = format.answerer("streets")
	_streets = Callable(ways, "streets") if ways != null else Callable()
	var lands: Object = format.answerer("land_under")
	_asks_land = Callable(lands, "land_under") if lands != null else Callable()
	_asks_reach = Callable(lands, "world_reach") if lands != null and format.answerer("world_reach") == lands else Callable()


func took_document(doc: Dictionary, _changed: PackedStringArray) -> void:
	var told := EpisodePlan.handed(doc, "table")
	if told.has("seed"):
		_seed = int(told["seed"])


func settings_changed() -> void:
	_sort = String(setting("camera"))
	_width = float(setting("width"))


func mount(st: SubViewport) -> void:
	settings_changed()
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
	_away_cam.cull_mask = 0xFFFFF & ~SHEET_LAYER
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


func after_advance(_delta: float) -> void:
	# a show stopped lets go of its sheets and its changes' overlay ([method release]) and the format lives on to play again
	if _over == null and format.stage != null:
		mount(format.stage)
	var cam := format.world_camera
	if cam == null:
		return
	var box: AABB = _stood.call() if _stood.is_valid() else AABB()
	var list := _force.list(format.feed.cameras if format.feed != null else [], format.key)
	var length := format.feed.show_length() if format.feed != null else 0.0
	var of := [list, length, _seed]
	var streets: Array = _streets.call() if _streets.is_valid() else []
	var changed: bool = of != _starts_of or _streets_of.size() != 2 or not is_same(_streets_of[0], streets) or _streets_of[1] \
		!= box
	if changed:
		_starts_of = of
		_streets_of = [streets, box]
		_starts = Cameras.turn_starts(list, length, _seed)
		_reach = float(_asks_reach.call()) if _asks_reach.is_valid() else 0.0
		_land = _asks_land.call() as Landform if _asks_land.is_valid() and _reach > 0.0 else null
		_takes = taken(list, _seed, box, streets, _width)
	var v: Seen = null
	if not _starts.is_empty():
		v = seen(format.now(), list, length, _seed, box, _takes, _width, _starts, _reach > 0.0, _land)
	else:
		v = Seen.new()
		v.shot = shot(format.now(), _force.entry(format.feed.cameras if format.feed != null else [], format.key, _sort), box,
			_width)
	var s := v.shot
	var floor_y := box.position.y if box.size.length() > 0.0 else 0.0
	var sheet := sheet_for(s, floor_y)
	cam.cull_mask = cam.cull_mask & ~AWAY_LAYER
	cam.global_transform = s.transform()
	cam.keep_aspect = Cameras.keep(_aspect)
	cam.fov = s.fov
	# (the tilt-shift sheet hangs inside the near plane's reach: nearer than it, the sheet is clipped away)
	cam.near = sheet * 0.4
	cam.far = maxf(maxf(s.eye.distance_to(s.at) * 6.0, 10.0), _reach * 1.5)
	if _mini != null:
		_mini.far = sheet
		_mini.before(s, _aspect)
	_changes(v, floor_y, cam)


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
	_away_cam.near = sheet * 0.4
	_away_cam.far = maxf(maxf(v.away.eye.distance_to(v.away.at) * 6.0, 10.0), _reach * 1.5)
	_away_mini.far = sheet
	_away_mini.before(v.away, _aspect)
	_away_rect.modulate = Color(1.0, 1.0, 1.0, v.away_alpha)


func release() -> void:
	for n: Node in [_mini, _away_mini, _away, _over]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_mini = null
	_away_mini = null
	_away = null
	_away_cam = null
	_over = null
	_away_rect = null
	_black = null
	_away_on = false

extends RefCounted
class_name FilmedTop

## FilmedTop - what happens on a top people sit round ([SatRound]), filmed: a list of cameras in order, each wanting moments of
## what happens, laid over the view from the top's head as a row of `data/films/` ([constant SCHEMA]) says.
##
## What a camera wants is its way (the row's `wants`, by the camera's name; what it is set to is its own, [constant SET]):
## - `rests`: what is thrown, as it comes to rest - from over the shoulder of who threw it, rising while it holds;
## - `turns`: whoever's turn it is, from where they sit, straight on round to the next;
## - `walks`: whoever walks, beside them, all who set off together in one shot;
## - `lulls`: a long time nothing else wants, slowly round the middle.
## Of two that want a moment the one listed first has it. Every change is eased, round the middle rather than across it, and a
## long way takes longer ([constant Cameras.SPEED]).
##
## OVER THEM ALL IS THE OPENING ([method opening_end]): from the head down onto who stands together in the middle, the lowest eye
## that sees them all, still at its end; with nobody there, pushed in on from the head until the frame's foot is on the board.
##
## Its owner says what stands where: [member ground], [member where], [member standing], [member blocked]. Pure over those: the
## shot at a moment ([method shot]) is the same however it is come to. Test: tests/world/filmed_top_unit.gd.

const RESTS := 0
const TURNS := 1
const WALKS := 2
const LULLS := 3
const OPENING := 4
const WAYS := {"rests": RESTS, "turns": TURNS, "walks": WALKS, "lulls": LULLS}
## What a camera of each way is set to (centimeters, degrees, seconds).
const SET := {
	"rests": ["far", "holds", "reach", "rise", "top", "lens", "miniature"],
	"turns": ["height", "back", "lens", "holds", "miniature"],
	"walks": ["low", "back", "side", "lens", "lingers", "miniature"],
	"lulls": ["after", "speed", "reach", "height", "lens", "miniature"]}

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is filmed."},
	"blurb": {"type": "text", "required": true, "blurb": "How, in a sentence."},
	"wants": {"type": "map", "of": {"type": "choice", "options": ["rests", "turns", "walks", "lulls"]}, "required": true,
		"blurb": "What each of its cameras wants moments of."},
	"head": {"type": "fraction", "default": 0.0, "blurb": "How much of a miniature the view from the head is."},
	"band": {"type": "pair", "min": 0.0, "max": 1.0, "default": [0.24, 0.05],
		"blurb": "A miniature's band in focus, either side of where the camera looks, a share of the frame's height: at none and at the most."},
	"sheet": {"type": "number", "min": 0.01, "max": 1.0, "default": 0.1,
		"blurb": "How far in front of the lens its sheet hangs (meters)."},
	"horizon": {"type": "number", "min": 0.0, "max": 45.0, "default": 4.0,
		"blurb": "The least a shot from a seat or round the middle looks down past the top of its frame (degrees): the room's horizon is never seen."},
	"rests": {"type": "record", "default": {}, "blurb": "The camera at what comes to rest.", "fields": {
		"leads": {"type": "number", "min": 0.0, "max": 10.0, "default": 0.5,
			"blurb": "How long before it stops the camera is under way (seconds)."},
		"in": {"type": "number", "min": 0.01, "max": 10.0, "default": 1.5,
			"blurb": "The least one that goes all the way takes (seconds)."},
		"out": {"type": "number", "min": 0.01, "max": 10.0, "default": 3.0, "blurb": "How long it eases (seconds)."},
		"arrives": {"type": "number", "min": 0.0, "max": 10.0, "default": 0.3,
			"blurb": "One that goes all the way is there this long before it stops (seconds)."},
		"travel": {"type": "number", "min": 0.01, "max": 10.0, "default": 1.4,
			"blurb": "The farthest one that goes part of the way goes (meters)."},
		"most": {"type": "count", "default": 4, "blurb": "A throw of more than this many is seen from the head."}}},
	"turns": {"type": "record", "default": {}, "blurb": "The camera at a seat.", "fields": {
		"off": {"type": "number", "min": -90.0, "max": 90.0, "default": 0.0,
			"blurb": "How far round from them it stands: over their shoulder (degrees)."},
		"clear": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.1,
			"blurb": "How far out from the board its `back` is measured (meters)."},
		"toward": {"type": "fraction", "default": 0.1,
			"blurb": "How far off the middle toward them it looks, a share of the board."},
		"look": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.04,
			"blurb": "How high over the top it looks (meters)."}}},
	"walks": {"type": "record", "default": {}, "blurb": "The camera beside who walks.", "fields": {
		"together": {"type": "number", "min": 0.0, "max": 30.0, "default": 1.0,
			"blurb": "Who sets off this soon after the first is in the same shot (seconds)."},
		"lead": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.08,
			"blurb": "How far ahead of them it looks in a landscape frame (meters)."},
		"look": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.015, "blurb": "How high over their ground (meters)."}}},
	"lulls": {"type": "record", "default": {}, "blurb": "The camera round the middle.", "fields": {
		"from": {"type": "number", "min": -360.0, "max": 360.0, "default": 180.0,
			"blurb": "Where it begins (degrees: 0 toward the head)."},
		"deep": {"type": "number", "min": 0.1, "max": 5.0, "default": 1.0, "blurb": "How deep its round is, of how wide."},
		"look": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.03,
			"blurb": "How high over the middle it looks (meters)."}}},
	"opening": {"type": "record", "default": {}, "blurb": "The fall it opens with.", "fields": {
		"sees": {"type": "number", "min": 0.0, "max": 60.0, "default": 1.5,
			"blurb": "How long past the show's opening it lasts (seconds)..."},
		"least": {"type": "number", "min": 0.0, "max": 60.0, "default": 5.0,
			"blurb": "...and the least of the show it takes, so it is never hurried."},
		"still": {"type": "number", "min": 0.0, "max": 10.0, "default": 0.6,
			"blurb": "How much of its end it is still (seconds)."},
		"low": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.05,
			"blurb": "How high over the ground it comes to rest (meters)."},
		"back": {"type": "number", "min": 0.01, "max": 5.0, "default": 0.28, "blurb": "How far back from their middle (meters)."},
		"swing": {"type": "number", "min": 0.0, "max": 180.0, "default": 30.0,
			"blurb": "A step round them from the head's bearing (degrees)."},
		"lens": {"type": "number", "min": 1.0, "max": 120.0, "default": 32.0, "blurb": "Its lens there (degrees)."},
		"mini": {"type": "fraction", "default": 0.0, "blurb": "How much of a miniature it is there."},
		"group": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.12,
			"blurb": "Who stands this near one another is the group it lands on (meters)."},
		"look": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.015,
			"blurb": "How high over their ground it looks (meters)."},
		"clear": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.004,
			"blurb": "How far over the ground between its line of sight passes (meters)."},
		"seen": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.02,
			"blurb": "How high over their ground each of them is seen (meters)."},
		"bearings": {"type": "list", "of": {"type": "number"}, "default": [0],
			"blurb": "The steps round them it tries, in order..."},
		"lifts": {"type": "list", "of": {"type": "number"}, "default": [0.0],
			"blurb": "...and how much higher, each in turn, until one sees them all (meters)."},
		"push": {"type": "pair", "min": 0.0, "max": 1.0, "default": [0.12, 0.6],
			"blurb": "With nobody there, how far in it is pushed at least and most, a share of the way."},
		"margin": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.08,
			"blurb": "How much of the top is seen in front of the board then (meters)."}}}}}

var row := {}
var sat: SatRound
## The view from the head ([method from_head]), and its lens (degrees).
var head := Transform3D.IDENTITY
var head_lens := 40.0
## The frame's width over its height.
var aspect := 16.0 / 9.0
## Where each sits, by name (degrees).
var seats := {}
## What lies in the middle, where that is less than the whole board.
var board := Rect2()
## The ground's height at a point of the top; where one who is named stands at a moment (null for nowhere); where everyone stands
## at a moment (an `Array[Vector3]`); and whether something stands between an eye and a point.
var ground := func(_p: Vector2) -> float: return 0.0
var where := func(_name: String, _t: float) -> Variant: return null
var standing := func(_t: float) -> Array[Vector3]: return []
var blocked := func(_eye: Vector3, _at: Vector3) -> bool: return false
## When the show opened (seconds): INF until it has, -INF for one that never does, which has no opening.
var opened := INF
## Every moment wanted, the first listed camera's laid last.
var wants: Array[Want] = []
var _push := 0.0
var _landing: EyeShot = null
var _t := NAN
var _aspect := 0.0
var _now: EyeShot = null


## A camera of the list: its way and what it is set to ([constant SET]).
class Camera:
	var name := ""
	var way := RESTS
	var set := {}


## A moment a camera wants: when and how it is eased and how far it goes, and what its way frames.
class Want:
	var name := ""
	var way := RESTS
	var rank := 0
	var t0 := 0.0
	var t1 := 0.0
	var ease := Cameras.EASE
	var weight := 1.0
	var set := {}
	var who := ""
	var at := Vector3.ZERO
	var stop := 0.0
	var still: EyeShot = null
	var names := PackedStringArray()
	var from := Vector2.ZERO
	var to := Vector2.ZERO


## What came to rest: where, whose, and when it was thrown and stopped.
class Rested:
	var at := Vector3.ZERO
	var who := ""
	var thrown := 0.0
	var stops := 0.0


## Whose turn it is from when.
class Turn:
	var t := 0.0
	var who := ""

	static func of(when: float, whose: String) -> Turn:
		var n := Turn.new()
		n.t = when
		n.who = whose
		return n


## Who walks, from when, how long, from where to where.
class Walk:
	var t := 0.0
	var takes := 0.0
	var name := ""
	var from := Vector2.ZERO
	var to := Vector2.ZERO


func _init(of_row: Dictionary, round_: SatRound) -> void:
	row = Schema.whole(of_row, SCHEMA)
	sat = round_
	board = Rect2(sat.middle - sat.board * 0.5, sat.board)
	_push = float(row["opening"]["push"][0])


static func of(key: String, round_: SatRound) -> FilmedTop:
	return FilmedTop.new(Data.read("films", key), round_)


## Number [param key] of the row's [param part].
func _n(part: String, key: String) -> float:
	return float(row[part][key])


## The cameras of [param list] (entries `{sort, ...fields}`, [Cameras]) this row has a want for.
func listed(list: Array) -> Array[Camera]:
	var out: Array[Camera] = []
	var ways: Dictionary = row["wants"]
	for e: Dictionary in list:
		if ways.has(String(e["sort"])):
			out.append(camera(String(e["sort"]), func(key: String) -> float: return Cameras.value(e, key)))
	return out


## Camera [param name] of the row, set as [param value] says each of its [constant SET].
func camera(name: String, value: Callable) -> Camera:
	var c := Camera.new()
	var way := String(row["wants"][name])
	c.name = name
	c.way = int(WAYS[way])
	for key: String in SET[way]:
		c.set[key] = float(value.call(key))
	return c


# --- what is wanted


## Every moment [param cams] want of [param rests], [param turns] and [param walks], worked out once all that is known is.
func plan(cams: Array[Camera], rests: Array[Rested], turns: Array[Turn], walks: Array[Walk]) -> void:
	wants = []
	_t = NAN
	for rank in cams.size():
		if cams[rank].way == RESTS:
			_want_rests(cams[rank], rank, rests)
	for rank in cams.size():
		if cams[rank].way == TURNS:
			_want_turns(cams[rank], rank, turns)
	for rank in cams.size():
		if cams[rank].way == WALKS:
			_want_walks(cams[rank], rank, walks)
	for rank in cams.size():
		if cams[rank].way == LULLS:
			_want_lulls(cams[rank], rank)
	_pace()
	# ...the lowest in the list laid first, so the one above it takes what both want
	wants.sort_custom(func(x: Want, y: Want) -> bool: return x.rank > y.rank or (x.rank == y.rank and x.t0 < y.t0))
	_push = _pushed_in()
	_landing = _landed()
	var w := Want.new()
	w.name = "opening"
	w.way = OPENING
	w.rank = -1
	w.t0 = -INF
	w.t1 = opening_end()
	wants.append(w)


func _want(c: Camera, rank: int, t0: float, t1: float) -> Want:
	var w := Want.new()
	w.name = c.name
	w.way = c.way
	w.rank = rank
	w.t0 = t0
	w.t1 = t1
	w.set = c.set
	wants.append(w)
	return w


func _want_rests(c: Camera, rank: int, rests: Array[Rested]) -> void:
	for r in rests:
		var out := _n("rests", "out")
		var w := _want(c, rank, r.stops - _n("rests", "leads") - out * 0.6, r.stops + float(c.set["holds"]))
		w.stop = r.stops
		w.at = r.at
		w.who = r.who
		w.ease = out
		w.weight = float(c.set["reach"])
		# ...one that arrives all the way cuts in: under way as the hand throws, there just before it stops
		if w.weight >= 1.0:
			w.t0 = minf(w.t0, r.thrown - _n("rests", "leads"))
			w.ease = maxf(r.stops - _n("rests", "arrives") - w.t0, _n("rests", "in"))


func _want_turns(c: Camera, rank: int, turns: Array[Turn]) -> void:
	var order := turns.duplicate()
	order.sort_custom(func(x: Turn, y: Turn) -> bool: return x.t < y.t)
	var i := 0
	while i < order.size():
		var j := i + 1
		while j < order.size() and order[j].who == order[i].who:
			j += 1
		var t1: float = order[i].t + float(c.set["holds"])
		if j < order.size() and order[j].t < t1:
			# ...straight on round to the next seat, never back to the head between
			t1 = minf(t1, order[j].t + Cameras.EASE)
		var w := _want(c, rank, order[i].t, t1)
		w.who = order[i].who
		var a := float(seats.get(w.who, 0.0))
		var p := sat.at(a + _n("turns", "off"), sat.board * 0.5 + Vector2.ONE
			* (_n("turns", "clear") + float(c.set["back"]) * 0.01))
		var look := sat.at(a, sat.board * _n("turns", "toward"))
		w.still = EyeShot.of(Vector3(p.x, float(c.set["height"]) * 0.01, p.y), Vector3(look.x, _n("turns", "look"), look.y),
			float(c.set["lens"])).under_horizon(float(row["horizon"]))
		i = j


func _want_walks(c: Camera, rank: int, walks: Array[Walk]) -> void:
	var w: Want = null
	for k in walks:
		if w == null or k.t - w.t0 > _n("walks", "together"):
			w = _want(c, rank, k.t, k.t)
		w.names.append(k.name)
		var n := float(w.names.size())
		w.from = w.from.lerp(k.from, 1.0 / n)
		w.to = w.to.lerp(k.to, 1.0 / n)
		w.t1 = maxf(w.t1, k.t + k.takes + float(c.set["lingers"]))


func _want_lulls(c: Camera, rank: int) -> void:
	var spans := PackedVector2Array()
	for w in wants:
		spans.append(Vector2(w.t0, w.t1))
	spans.sort()
	# ...and what comes after the last is open: what comes next is not placed yet
	spans.append(Vector2(INF, INF))
	var last := 0.0
	for s in spans:
		var t0 := last + float(c.set["after"]) + Cameras.EASE
		if s.x - t0 > Cameras.EASE * 2.0:
			_want(c, rank, t0, s.x - Cameras.EASE)
		last = maxf(last, s.y)


## A long way to go takes longer: none is quicker at its quickest than [constant Cameras.SPEED] (a smoothstep's peak is 1.5 of its
## mean), measured from the shot in force before it or the head. What comes to rest far off is gone only part of the way to, as a
## head turns to look rather than a body walking over - unless its camera goes all the way: a cut in, there in its own time.
func _pace() -> void:
	for w in wants:
		if w.way == WALKS or (w.way == RESTS and w.weight >= 1.0):
			continue
		var from := from_head().eye
		for o in wants:
			if o != w and o.way in [TURNS, WALKS] and o.t0 < w.t0 and w.t0 < o.t1:
				from = _framed(o, w.t0).eye
		var full := from.distance_to(_framed(w, w.t0).eye)
		if w.way == RESTS and full > 0.001:
			w.weight = minf(w.weight, _n("rests", "travel") / full)
		w.ease = maxf(w.ease, full * w.weight * 1.5 / Cameras.SPEED)


# --- the shot


## The shot at [param t]: the head's, with each want laid over it.
func shot(t: float) -> EyeShot:
	if t == _t and aspect == _aspect:
		return _now
	var mid := Vector3(sat.middle.x, 0.0, sat.middle.y)
	var out := from_head()
	for w in wants:
		var by := Hands.smooth(clampf((t - w.t0) / w.ease, 0.0, 1.0)) \
			* (1.0 - Hands.smooth(clampf((t - w.t1) / w.ease, 0.0, 1.0))) * w.weight
		if by > 0.0:
			out = out.toward(_framed(w, t), by, mid)
	_now = out.kept_top(aspect)
	_t = t
	_aspect = aspect
	return _now


func from_head() -> EyeShot:
	return EyeShot.through(head, head_lens, float(row["head"]))


func _framed(w: Want, t: float) -> EyeShot:
	var out: EyeShot
	match w.way:
		RESTS:
			out = _at_rest(w, t)
		TURNS:
			out = w.still.copy()
		WALKS:
			out = _beside(w, t)
		LULLS:
			out = _round(w, t)
		_:
			return opening(t)
	out.mini = float(w.set["miniature"])
	return out


## Over the shoulder of who threw it, from its angle as it lands, rising to its other while it holds.
func _at_rest(w: Want, t: float) -> EyeShot:
	var seat := sat.at(float(seats.get(w.who, 180.0)), sat.reach)
	var toward := Vector3(seat.x - w.at.x, 0.0, seat.y - w.at.y).normalized()
	var up := deg_to_rad(lerpf(float(w.set["rise"]), float(w.set["top"]),
		Hands.smooth(clampf((t - w.stop) / maxf(w.t1 - w.stop, 0.1), 0.0, 1.0))))
	var lens := float(w.set["lens"])
	return EyeShot.of(w.at + (toward * cos(up) + Vector3.UP * sin(up)) * float(w.set["far"]) * 0.01, w.at,
		lens if lens > 0.0 else head_lens)


## Beside who walks: 0 straight behind, 1 square to their right, 2 ahead of them and looking back as they come.
func _beside(w: Want, t: float) -> EyeShot:
	var sum := Vector3.ZERO
	var n := 0
	for who in w.names:
		var p: Variant = where.call(who, t)
		if p != null:
			sum += p as Vector3
			n += 1
	var here := sum / float(n) if n > 0 else Vector3(w.from.x, _ground(w.from), w.from.y)
	var dir := Vector3(w.to.x - w.from.x, 0.0, w.to.y - w.from.y)
	dir = dir.normalized() if dir.length() > 0.001 else Vector3.FORWARD
	var side := float(w.set["side"])
	var turn := atan2(absf(side), 1.0 - absf(side)) if absf(side) <= 1.0 else PI * 0.5 * absf(side)
	var off := (-dir * cos(turn) + dir.cross(Vector3.UP) * signf(side) * sin(turn)) * float(w.set["back"]) * 0.01
	var p := Vector2(here.x + off.x, here.z + off.z)
	# ...looking a little ahead of them, as far as the frame is wide: a portrait one keeps them where a landscape one has them
	var lead := _n("walks", "lead") * Cameras.lens(1.0, aspect).x / Cameras.lens(1.0).x
	return EyeShot.of(Vector3(p.x, maxf(_ground(p), here.y) + float(w.set["low"]) * 0.01, p.y),
		here + dir * lead + Vector3.UP * _n("walks", "look"), float(w.set["lens"]))


## Slowly round the middle.
func _round(w: Want, t: float) -> EyeShot:
	var a := deg_to_rad(_n("lulls", "from") + (t - w.t0) * float(w.set["speed"]))
	var mid := Vector3(sat.middle.x, 0.0, sat.middle.y)
	var r := float(w.set["reach"]) * 0.01
	return EyeShot.of(mid + Vector3(sin(a) * r, float(w.set["height"]) * 0.01, cos(a) * r * _n("lulls", "deep")),
		mid + Vector3.UP * _n("lulls", "look"), float(w.set["lens"])).under_horizon(float(row["horizon"]))


func _ground(p: Vector2) -> float:
	return float(ground.call(p))


# --- the opening


## When the opening is over; INF until the show has opened, -INF for one with none.
func opening_end() -> float:
	return maxf(opened + _n("opening", "sees"), _n("opening", "least")) if is_finite(opened) else opened


## The opening at [param t]. The eye swings round who it falls onto as it closes in, and falls later than it closes, so it comes
## down onto them rather than sliding along the top; it looks at them before it arrives.
func opening(t: float) -> EyeShot:
	var from := from_head()
	var end := opening_end() - _n("opening", "still")
	if not is_finite(end) or end <= 0.0:
		return from
	var u := clampf(t / end, 0.0, 1.0)
	var s := Hands.smooth(u)
	var to := _landing
	if to == null:
		from.eye = from.eye.lerp(from.at, _push * s)
		return from
	var a := Vector2(from.eye.x - to.at.x, from.eye.z - to.at.z)
	var b := Vector2(to.eye.x - to.at.x, to.eye.z - to.at.z)
	var bearing := lerp_angle(a.angle(), b.angle(), s)
	var reach := lerpf(a.length(), b.length(), s)
	var y := lerpf(from.eye.y, to.eye.y, Hands.smooth(pow(u, 1.5)))
	return EyeShot.of(Vector3(to.at.x + cos(bearing) * reach, y, to.at.z + sin(bearing) * reach),
		from.at.lerp(to.at, Hands.smooth(minf(u * 1.6, 1.0))), lerpf(from.fov, to.fov, s), lerpf(from.mini, to.mini, s))


## Where the opening lands: beside the most of those standing that are near one another, from the lowest eye nearest the head's
## bearing that sees every one of them; null where nobody stands.
func _landed() -> EyeShot:
	var at: Array[Vector3] = []
	at.assign(standing.call(opening_end()))
	if at.is_empty():
		return null
	var group: Array[Vector3] = []
	for a in at:
		var near: Array[Vector3] = []
		for b in at:
			if Vector2(a.x - b.x, a.z - b.z).length() <= _n("opening", "group"):
				near.append(b)
		if near.size() > group.size():
			group = near
	var mid := Vector3.ZERO
	for g in group:
		mid += g
	mid /= float(group.size())
	var eye_at := from_head().eye
	var back := Vector2(eye_at.x - mid.x, eye_at.z - mid.z)
	back = back.normalized() if back.length() > 0.001 else Vector2(0.0, 1.0)
	var first: EyeShot = null
	for lift: float in row["opening"]["lifts"]:
		for step: float in row["opening"]["bearings"]:
			var p := Vector2(mid.x, mid.z) + back.rotated(deg_to_rad(_n("opening", "swing") * step)) * _n("opening", "back")
			var s := EyeShot.of(_over_ground(p, group, lift), mid + Vector3.UP * _n("opening", "look"), _n("opening", "lens"),
				_n("opening", "mini"))
			if first == null:
				first = s
			if group.all(func(g: Vector3) -> bool: return not blocked.call(s.eye, g + Vector3.UP * _n("opening", "seen"))):
				return s
	return first


## An eye over [param p], lifted until the ground between it and each of [param group] is under its line of sight.
func _over_ground(p: Vector2, group: Array[Vector3], lift: float) -> Vector3:
	var eye := Vector3(p.x, maxf(_ground(p), group[0].y) + _n("opening", "low") + lift, p.y)
	for g in group:
		for i in range(1, 12):
			var u := float(i) / 12.0
			var clear := _ground(p.lerp(Vector2(g.x, g.z), u)) + _n("opening", "clear")
			var sight := lerpf(eye.y, g.y + _n("opening", "look"), u)
			if sight < clear:
				eye.y += (clear - sight) / maxf(1.0 - u, 0.05)
	return eye


## How far in the opening pushes with nobody there: until the frame's foot falls on the near edge of the board, its margin before
## it.
func _pushed_in() -> float:
	var lo := float(row["opening"]["push"][0])
	var hi := float(row["opening"]["push"][1])
	var near := board.end.y + _n("opening", "margin")
	if _foot(lo) <= near:
		return lo
	if _foot(hi) > near:
		return hi
	for i in 18:
		var mid := (lo + hi) * 0.5
		if _foot(mid) <= near:
			hi = mid
		else:
			lo = mid
	return hi


func _foot(u: float) -> float:
	var s := from_head()
	s.eye = s.eye.lerp(s.at, u)
	return s.kept_top(aspect).foot(aspect).y

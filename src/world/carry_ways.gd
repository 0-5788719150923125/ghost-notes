extends RefCounted
class_name CarryWays

## CarryWays - the ways a thing is carried over a set (next/formats_as_data.md): off where it stands and on to where it goes over
## what lies under its way ([method carry]), up to a mouth in an arc ([method arc]), slid out from under what reaches over it
## ([method slide]), and the searches for the lowest way that keeps clear of the set - each asked of the set through a callable,
## so any set can answer ([method route], [method drawn], [method arc_lift]); and how fast a way goes at its quickest ([method
## rate]). Pure.
##
## A WAY WRITTEN DOWN is a row of `data/ways/` ([constant SCHEMA], [method way]): keys in order, each where the thing is by then,
## measured from a place - where it sets out from, where it goes, or one its mover names for this move. [method keyed] is where it
## is so far along one, its places asked as it goes, so one that moves takes the thing with it. When it is at a key and how high
## it rises on the way may be a formula of how far it goes (`dist`, m) and of what else its mover tells ([constant TOLD]): such a
## way is made for one move ([method Way.fitted]). A way rides on another by its places: the pose of the one under it is a place.
##
## Test: tests/world/carry_ways_unit.gd, tests/world/dealt_unit.gd (the cards' ways), tests/world/stick_poses_unit.gd (a pen's),
## tests/world/dispatch_check.gd (the tablet's and the mug's ways).

## What a key's formula may name: how far it goes (m) and one square of the board it goes over (m).
const TOLD: Array[String] = ["dist", "cell"]
const KEY := {"type": "record", "fields": {
	"at": {"type": "value", "names": TOLD, "required": true,
		"blurb": "When it is there (seconds into the move, at the way's own length)."},
	"on": {"type": "key", "default": "to",
		"blurb": "The place it is measured from: `from`, `to`, or one its mover names (`over`: above a rim; `clear`: out from under what lies on it)."},
	"by": {"type": "vec3", "default": [0.0, 0.0, 0.0],
		"blurb": "How far from that place (m, the set's own across, up and toward the viewer)."},
	"turn": {"type": "vec3", "default": [0.0, 0.0, 0.0],
		"blurb": "Turned about the place's own x, y, z (degrees): as written between two keys on one place, the short way round between two places."},
	"ease": {"type": "key", "default": "smooth", "blurb": "How it gets there ([Ease])."},
	"goes": {"type": "pair", "min": 0.0, "max": 1.0, "default": [0.0, 1.0],
		"blurb": "It is on its way only between these shares of the stretch into this key..."},
	"turns": {"type": "pair", "min": 0.0, "max": 1.0, "default": [0.0, 1.0], "blurb": "...and turning only between these."},
	"circles": {"type": "degrees", "default": 0.0,
		"blurb": "How far round, flat, it goes besides on the way into this key, whole turns and more..."},
	"tumbles": {"type": "degrees", "default": 0.0,
		"blurb": "...and end over end; it comes to the key as the key says it lies all the same."},
	"arc": {"type": "value", "names": TOLD, "default": 0.0, "blurb": "How high it rises on the way into this key (m)..."},
	"high": {"type": "pair", "min": 0.0, "max": 1.0,
		"blurb": "...and between which shares of it it is that high; only halfway where this is not said."},
	"lifts": {"type": "toggle", "default": false, "blurb": "Its mover lifts it over what is under the way into this key."},
	"slips": {"type": "toggle", "default": false, "blurb": "Left out where it is already there."}}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What the way is."},
	"blurb": {"type": "text", "required": true, "blurb": "How a thing goes along it, in a sentence."},
	"grip": {"type": "vec3", "default": [0.0, 0.0, 0.0],
		"blurb": "The point of the thing that goes the way, the rest turning about it (m, its own space)."},
	"keys": {"type": "list", "required": true, "of": KEY,
		"blurb": "Where it is by when, in order; it sets out from `from`. The last is the way's own length."}}}

## A thing carried ([method carry]): the share of its way it spends going straight up out of where it stood (and straight down
## into where it goes).
const RISE := 0.3
## How many steps a way is measured in for how fast it goes at its quickest ([method rate]).
const STEPS := 32


## Where a thing is [param u] of its way from [param a] to [param b] carried over [param by] (its way bends toward `by.x, by.z`,
## at `by.y` over what lies under it): straight up out of where it stood first and straight down into where it goes, turning on
## the way.
static func carry(a: Transform3D, b: Transform3D, u: float, by: Vector3) -> Transform3D:
	var over := by.y
	var up := RISE if a.origin.y < over else 0.0
	var down := RISE if b.origin.y < over else 0.0
	var h := Hands.smooth(clampf((u - up) / maxf(1.0 - up - down, 1e-3), 0.0, 1.0))
	var o := a.origin * ((1.0 - h) * (1.0 - h)) + by * (2.0 * h * (1.0 - h)) + b.origin * (h * h)
	var floor_y := over
	if u < up:
		floor_y = lerpf(a.origin.y, over, Hands.smooth(u / up))
	elif u > 1.0 - down:
		floor_y = lerpf(over, b.origin.y, Hands.smooth((u - (1.0 - down)) / down))
	o.y = maxf(lerpf(a.origin.y, b.origin.y, Hands.smooth(u)), floor_y)
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), h)
	return Transform3D(Basis(q), o)


## How fast the way [param at] (`(u) -> Vector3`, 0 to 1) goes at its quickest (m a unit of its way), over [constant STEPS] steps.
static func rate(at: Callable) -> float:
	var most := 0.0
	var last: Vector3 = at.call(0.0)
	for i in range(1, STEPS + 1):
		var p: Vector3 = at.call(float(i) / float(STEPS))
		most = maxf(most, p.distance_to(last) * float(STEPS))
		last = p
	return most


## Each step of a carry from [param home] to [param held] by [param route] ([method carry]), [param n] of them past its first
## moment (where it still stands in its place).
static func carry_way(home: Transform3D, held: Transform3D, route: Vector3, n := 40) -> Array:
	var out: Array = []
	for i in range(1, n + 1):
		out.append(carry(home, held, float(i) / float(n), route))
	return out


## A thing slid from [param home] to [param out], a step a centimeter or less.
static func slide(home: Transform3D, out: Transform3D) -> Array:
	var way: Array = []
	var n := maxi(int(ceil(home.origin.distance_to(out.origin) / 0.01)), 1)
	for i in range(1, n + 1):
		way.append(home.interpolate_with(out, float(i) / float(n)))
	return way


## A thing at [param at] raised straight up [param high] (m), a step a centimeter.
static func rise(at: Transform3D, high: float) -> Array:
	var way: Array = []
	for i in range(1, int(ceil(high / 0.01)) + 1):
		way.append(at.translated(Vector3.UP * minf(float(i) * 0.01, high)))
	return way


## What a carry from [param home] to [param held] may bend by (x, z), the straightest first: straight; half round; out toward the
## near side as far as the hand, then along; and drawn out [param draw] past the hand first, as a thing is taken from beside what
## stands close in front of it.
static func vias(home: Vector3, held: Vector3, draw: float) -> Array[Vector3]:
	var mid := home.lerp(held, 0.5)
	var corner := Vector3(home.x, mid.y, held.z)
	return [mid, mid.lerp(corner, 0.5), corner, corner + Vector3(0.0, 0.0, draw)]


## The lowest way from [param home] to [param held] that keeps clear ([param clears]: `(via, over) -> bool`): the straightest of
## [param ways] that clears no higher than the hand holds it, as low as it does; else the lowest that clears by any of them, at
## [param over]'s most (its least the lowest tried); straight at the most where nothing does. Its bend `(x, height, z)`.
static func route(home: Transform3D, held: Transform3D, ways: Array[Vector3], over: Vector2, clears: Callable) -> Vector3:
	var hand := held.origin.y - home.origin.y
	for via in ways:
		var o := over.x
		while o < hand + 0.001:
			if clears.call(via, o):
				return Vector3(via.x, home.origin.y + o, via.z)
			o += 0.01
	var o := maxf(hand, over.x) + 0.01
	while o < over.y + 0.001:
		for via in ways:
			if clears.call(via, o):
				return Vector3(via.x, home.origin.y + o, via.z)
		o += 0.01
	return Vector3(ways[0].x, home.origin.y + over.y, ways[0].z)


## Where a thing lying at [param home] is slid out to before it is lifted toward [param held]: where it lies, where it rises clear
## ([param rises]: `(at) -> bool`); else the least way out ([param step] at a time, at most [param most]) from which it rises
## clear, sliding clear ([param slides]: `(home, out) -> bool`), and [param more] further where that is clear too - toward the
## hand first, then toward the near side, then either way across. Where it lies when none is.
static func drawn(home: Transform3D, held: Transform3D, rises: Callable, slides: Callable, step: float, most: float,
		more: float) -> Transform3D:
	if rises.call(home):
		return home
	var toward := Vector3(held.origin.x - home.origin.x, 0.0, held.origin.z - home.origin.z).normalized()
	for dir: Variant in [toward, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var s := step
		while s <= most + 0.0001:
			var out := Transform3D(home.basis, home.origin + (dir as Vector3) * s)
			if rises.call(out) and slides.call(home, out):
				var further := Transform3D(home.basis, out.origin + (dir as Vector3) * more)
				return further if rises.call(further) and slides.call(home, further) else out
			s += step
	return home


## Where a thing is [param s] of its arc from [param home] up to a mouth at [param mouth], lifted [param lift] out of where it
## stood: a cubic curve from there up and over, coming up to the mouth from [param under] below it and [param nearer] nearer the
## near side.
static func arc(home: Vector3, mouth: Vector3, lift: float, s: float, nearer: float, under: float) -> Vector3:
	var flat := Vector3(home.x - mouth.x, 0.0, home.z - mouth.z)
	var back := flat.normalized() * nearer if flat.length() > 1e-4 else Vector3.ZERO
	var p1 := home + Vector3(0.0, lift, 0.0)
	var p2 := mouth + back + Vector3(0.0, -under, 0.0)
	var u := clampf(s, 0.0, 1.0)
	var v := 1.0 - u
	return home * (v * v * v) + p1 * (3.0 * v * v * u) + p2 * (3.0 * v * u * u) + mouth * (u * u * u)


## The arc ([method arc]) sampled in 24 steps.
static func arc_samples(home: Vector3, mouth: Vector3, lift: float, nearer: float, under: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(1, 25):
		out.append(arc(home, mouth, lift, float(i) / 24.0, nearer, under))
	return out


## How far a thing [param radius] round and [param tall] is lifted on its arc ([method arc]): the least of [param lifts] (at its
## most, the tallest) whose way keeps [param gap] clear ([param clears]: `(samples, radius, tall, gap, skip) -> bool`, [method
## StoodOn.way_clear]; none: all do), 2 cm at a time.
static func arc_lift(home: Vector3, mouth: Vector3, lifts: Vector2, nearer: float, under: float, clears: Callable,
		radius: float, tall: float, gap: float, skip: Array) -> float:
	var lift := lifts.x
	while lift < lifts.y and clears.is_valid() \
		and not clears.call(arc_samples(home, mouth, lift, nearer, under), radius, tall, gap, skip):
		lift += 0.02
	return minf(lift, lifts.y)


## The least seconds a way takes at the show audit's pace ([method ShowAudit.least_secs]) with the camera at spot [param spot]
## (`{eye, aim}`): [param way_of] makes the way for that camera (`(camera) -> (u) -> Vector3`, a point for each share of it, eased
## as it is posed); worked out once, kept in [param cache] by [param key] and the spot.
static func least_secs(cache: Dictionary, spot: Dictionary, key: String, way_of: Callable) -> float:
	var k := "%s|%s|%s" % [key, str(spot.get("aim")), str(spot.get("eye"))]
	if not cache.has(k):
		var cam := Transform3D(Basis.looking_at((spot["aim"] as Vector3) - (spot["eye"] as Vector3), Vector3.UP), spot["eye"])
		cache[k] = ShowAudit.least_secs(rate(way_of.call(cam)), 1.0)
	return float(cache[k])


## A thing held at [param local] in the eye's frame, the eye at [param cam_xf]: as far out as it is held where that keeps clear
## ([param clears]: `(xf) -> bool`), else the farthest out along its line from the eye that does, down to [param nearest] of the
## way; where none does, as it is held.
static func held_before(cam_xf: Transform3D, local: Transform3D, clears: Callable, nearest: float) -> Transform3D:
	var full := cam_xf * local
	if clears.call(full):
		return full
	var lo := nearest
	var hi := 1.0
	if not clears.call(cam_xf * Transform3D(local.basis, local.origin * lo)):
		return full
	for i in 8:
		var mid := (lo + hi) * 0.5
		if clears.call(cam_xf * Transform3D(local.basis, local.origin * mid)):
			lo = mid
		else:
			hi = mid
	return cam_xf * Transform3D(local.basis, local.origin * lo)


# --- ways written down --------------------------------------------------------------------------------------------------------

## A row of `data/ways/` read once, its keys as arrays.
class Way extends RefCounted:
	var secs := 0.0
	var grip := Vector3.ZERO
	var at := PackedFloat32Array()
	var on := PackedStringArray()
	var by := PackedVector3Array()
	var turn := PackedVector3Array()       # (radians)
	var ease := PackedInt32Array()
	var goes := PackedVector2Array()
	var turns := PackedVector2Array()
	var arc := PackedFloat32Array()
	var spins := PackedVector2Array()      # (radians: round, flat, and end over end)
	var high := PackedVector2Array()       # (x under nought: highest halfway)
	var lifts := PackedByteArray()
	var slips := PackedByteArray()
	var asks: Array = []                   # [the key, whether its height (else its moment), its formula worked]

	func _init(of_row: Dictionary) -> void:
		if of_row.is_empty():
			return
		var row: Dictionary = Schema.whole(of_row, SCHEMA)
		grip = _vec(row["grip"])
		for key: Dictionary in row["keys"]:
			at.append(_worth(key["at"], at.size(), false))
			on.append(String(key["on"]))
			by.append(_vec(key["by"]))
			turn.append(_vec(key["turn"]) * (PI / 180.0))
			ease.append(Ease.code(StringName(String(key["ease"]))))
			goes.append(Vector2(float(key["goes"][0]), float(key["goes"][1])))
			turns.append(Vector2(float(key["turns"][0]), float(key["turns"][1])))
			arc.append(_worth(key["arc"], arc.size(), true))
			spins.append(Vector2(float(key["circles"]), float(key["tumbles"])) * (PI / 180.0))
			high.append(Vector2(float(key["high"][0]), float(key["high"][1])) if key.has("high") else Vector2(-1.0, -1.0))
			lifts.append(1 if bool(key["lifts"]) else 0)
			slips.append(1 if bool(key["slips"]) else 0)
		secs = at[at.size() - 1]

	func _worth(v: Variant, k: int, of_height: bool) -> float:
		if not v is Dictionary:
			return float(v)
		asks.append([k, of_height, Formula.compile(String((v as Dictionary)["formula"]), PackedStringArray(TOLD))["code"]])
		return 0.0

	## This way for one move, [param told] what its formulas name ([constant TOLD]); itself where none asks.
	func fitted(told: Dictionary) -> Way:
		if asks.is_empty():
			return self
		var out := Way.new({})
		for field: String in ["grip", "on", "by", "turn", "ease", "goes", "turns", "high", "lifts", "slips", "spins"]:
			out.set(field, get(field))
		out.at = at.duplicate()
		out.arc = arc.duplicate()
		for ask: Array in asks:
			(out.arc if bool(ask[1]) else out.at)[int(ask[0])] = Formula.run(ask[2], told)
		out.secs = out.at[out.at.size() - 1]
		return out

	static func _vec(v: Array) -> Vector3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))

	## When it is at its key on place [param place] (its own seconds; the last such key), 0 for none.
	func when(place: String) -> float:
		var k := on.rfind(place)
		return at[k] if k >= 0 else 0.0


static var _written := {}
static var _lock := Mutex.new()


## The way keyed [param key] of `data/ways/`.
static func way(key: String) -> Way:
	_lock.lock()
	if not _written.has(key):
		_written[key] = Way.new(Data.read("ways", key))
	var out: Way = _written[key]
	_lock.unlock()
	return out


## Where a thing is [param secs] into way [param w] (its own seconds). [param places] answers each place its keys are measured
## from (`func(on: String) -> Transform3D`); [param lifts] how much higher one goes on a stretch that lifts (`func(a, b, f, xf) ->
## float`: the stretch's ends, how far along it is and where it would be).
static func keyed(w: Way, secs: float, places: Callable, lifts := Callable()) -> Transform3D:
	var k := 0
	var last := w.at.size() - 1
	while k <= last and secs >= w.at[k]:
		k += 1
	if k > last:
		return _at_key(w, last, places)
	if w.slips[k] == 1 and k < last and _idle(w, k, places):
		k += 1
	var j := k - 1
	if j >= 0 and w.slips[j] == 1 and _idle(w, j, places):
		j -= 1
	var began := w.at[j] if j >= 0 else 0.0
	var f := Ease.by(w.ease[k], clampf((secs - began) / maxf(w.at[k] - began, 1e-4), 0.0, 1.0))
	var go := _within(w.goes[k], f)
	var round := _within(w.turns[k], f)
	var xf: Transform3D
	var a: Transform3D
	var b: Transform3D
	if w.on[k] == (w.on[j] if j >= 0 else "from"):
		var place: Transform3D = places.call(w.on[k])
		var by := w.by[j] if j >= 0 else Vector3.ZERO
		var turn := w.turn[j] if j >= 0 else Vector3.ZERO
		a = _laid_on(place, by, turn)
		b = _laid_on(place, w.by[k], w.turn[k])
		xf = _laid_on(place, by.lerp(w.by[k], go), turn.lerp(w.turn[k], round))
	else:
		a = _at_key(w, j, places)
		b = _at_key(w, k, places)
		if go == f and round == f and w.grip == Vector3.ZERO:
			xf = a.interpolate_with(b, f)
		else:
			var turned := Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), round))
			xf = Transform3D(turned, (a * w.grip).lerp(b * w.grip, go) - turned * w.grip)
	if w.spins[k] != Vector2.ZERO:
		xf.basis = _spun(a.basis, b.basis, w.spins[k], f)
	if w.arc[k] != 0.0:
		var high := w.high[k]
		xf.origin.y += w.arc[k] * (sin(PI * f) if high.x < 0.0
			else smoothstep(0.0, high.x, f) * (1.0 - smoothstep(high.y, 1.0, f)))
	if w.lifts[k] == 1 and lifts.is_valid():
		xf.origin.y += float(lifts.call(a, b, f, xf))
	return xf


## Where a thing is [param u] (0 to 1) of way [param w] from [param from] to [param to].
static func between(w: Way, u: float, from: Transform3D, to: Transform3D) -> Transform3D:
	return keyed(w, u * w.secs, func(on: String) -> Transform3D: return to if on == "to" else from)


## [param f] of the way from lying as [param a] to lying as [param b], gone round flat and end over end by [param spins]
## (radians): the turning alone ends off the way it comes to lie, and what is left over is taken up along the way.
static func _spun(a: Basis, b: Basis, spins: Vector2, f: float) -> Basis:
	var end := Basis(Vector3.UP, spins.x) * a.orthonormalized() * Basis(Vector3.BACK, spins.y)
	var left := Quaternion(b.orthonormalized() * end.orthonormalized().inverse())
	return Basis(Quaternion.IDENTITY.slerp(left, f)) * (Basis(Vector3.UP, spins.x * f) * a * Basis(Vector3.BACK, spins.y * f))


static func _laid_on(place: Transform3D, by: Vector3, turn: Vector3) -> Transform3D:
	return Transform3D(place.basis if turn == Vector3.ZERO else place.basis * Basis.from_euler(turn), place.origin + by)


## Key [param k] of [param w] (-1: where it sets out from).
static func _at_key(w: Way, k: int, places: Callable) -> Transform3D:
	return _laid_on(places.call(w.on[k]), w.by[k], w.turn[k]) if k >= 0 else (places.call("from") as Transform3D)


static func _idle(w: Way, k: int, places: Callable) -> bool:
	return _at_key(w, k, places).is_equal_approx(_at_key(w, k - 1, places))


static func _within(share: Vector2, f: float) -> float:
	return f if share.x <= 0.0 and share.y >= 1.0 else smoothstep(share.x, share.y, f)

extends RefCounted
class_name Foraging

## Foraging - what the small creatures of the ground do all show long, walked through once ahead of time over the place as it
## stands: each goes for food, feeds at its edge, leaves a trail of scent on its way to the next and follows what others left,
## stops, looks about, cleans itself, startles; none walks into what stands ([Footprints]) or over another. One that flies goes
## from food to food in straight legs with sudden turns between them, circles what it comes down on and walks a little there.
##
##   var ask := Foraging.Asked.new()        # how large and fast, how many, the ground it may be seen on, what stands, how high
##   var ways := Foraging.walked(ask)       # [Ways]: a picture a shader reads by the clock (shaders/ground_tracks.gdshaderinc)
##
## NO TWO GO ALIKE, AND NONE ALWAYS ALIKE: a creature is a few hidden numbers drawn from its own, and each of its traits (how
## fast, how restless, how easily startled, how curved its way, how close it keeps to a trail) is a mix of them, so they go
## together as they do in an animal ([class Temper]); slow waves of its own, pooled, carry its pace and its bearing about as it
## goes. A creature turns by walking, and walks only as its legs do: how far it has stepped is kept with where it is, so its feet
## are put down where they are and stay there.
##
## It is walked in steps from a number, so a render, a scrub and a live show see one walk. Pure, and a worker's: tenths of a
## second to seconds. Lengths in cm, times in seconds; "lengths" are the creature's own.
##
## Test: tests/world/foraging_unit.gd.

## The most of one kind walked in one show; a kind there would be more of is placed by its shader alone ([GroundLife]).
const MOST := 260
## How many steps a second, at the least and the most, and of one that flies.
const RATES := Vector2(10.0, 30.0)
const FLYING_RATE := 40.0
## The most steps all of a kind take together: fewer of them go about where it is walked for long.
const STEPS := 100000
## How many steps from one time it smells about it for food to the next.
const SNIFFS := 6
## How long a trail smells (s, to a third), how much one that has fed leaves with each length it goes, and how far to either side
## and ahead it is smelled (lengths, radians).
const TRAIL_LASTS := 45.0
const LAID := 0.5
const FEELS := 1.1
const APART := 0.6
## How near food is smelled, and from how far one that has fed knows of another (lengths).
const SMELLS := 9.0
const KNOWS := 45.0
## How much room it keeps from what stands and from another (lengths, from its middle).
const ROOM := 0.5
const OWN_ROOM := 1.15
## Something lower than this is stepped over, and something hung higher is walked under (lengths).
const OVER := 0.3
const UNDER := 0.7
## The least a thing is across to be food, and as many of them as there is ground for: one to a square this wide (lengths).
const MEAL := 0.6
const MEAL_EVERY := 11.0
## The channels of [Ways]: rows of the picture to a creature.
const ROWS := 2

enum Does { WALK, STOP, FEED, CLEAN, DART, FLY }


## What it is walked from.
class Asked:
	var seed := 1
	var many := 20
	var long := 1.0            # cm
	var pace := 1.0            # cm a second
	var rest := 2.0            # how long it stops, about (s)
	var flies := 0.0           # how fast it flies (cm a second), 0 never
	var from := 0.0            # the time it is seen from and to (s)
	var to := 60.0
	var side := 10.0           # the ground it may be seen on: the middles of squares, `side` wide
	var ground := PackedVector2Array()
	## Where it is looked at, moment by moment (across, along, how far round): when there is ground for more of them than are
	## walked, those there are live where they will be seen, near what is looked at closely.
	var looks := PackedVector3Array()
	var there := 0             # how many there is ground for
	var solid: Footprints = null
	var food := PackedInt32Array()          # which of the solids it eats at; none: whatever suits its size
	var height := Callable()   # (x, z) -> the ground's height
	var dry := Callable()      # (x, z) -> whether one may stand there


## Every one's way: [member image] has two rows of one, a column to a step of [member rate] a second from [member from]: where it
## is (across, along) and how far over the ground, and which way it faces; then how far it has stepped (lengths), how much it is
## on its way (0 to 1; over 1 as it flies), what it does with its head and forelegs (1 feeding, -1 cleaning) and its bank.
class Ways:
	var image: Image = null
	var many := 0
	var from := 0.0
	var rate := 10.0
	var sizes := PackedFloat32Array()


## What one is like, drawn from its number: traits that go together.
class Temper:
	const LATENT := 4
	const VOICES := 7
	var pace := 1.0
	var restless := 1.0        # how soon it stops, and goes again
	var startled := 0.1        # how often a stop ends in a dart
	var winding := 1.0         # how curved its way is
	var keen := 1.0            # how closely it keeps to a trail
	var clean := 0.2
	var size := 1.0
	var rates := PackedFloat32Array()
	var phases := PackedFloat32Array()
	var sways := PackedFloat32Array()
	var moods := PackedFloat32Array()

	func _init(r: RandomNumberGenerator, mix: PackedFloat32Array) -> void:
		var z := PackedFloat32Array()
		for i in LATENT:
			z.append(r.randfn())
		var trait_of := func(k: int) -> float:
			var sum := 0.0
			for i in LATENT:
				sum += z[i] * mix[k * LATENT + i]
			return tanh(sum)
		pace = exp(0.3 * float(trait_of.call(0)))
		restless = exp(0.55 * float(trait_of.call(1)))
		startled = 0.12 + 0.11 * float(trait_of.call(2))
		winding = exp(0.6 * float(trait_of.call(3)))
		keen = exp(0.5 * float(trait_of.call(4)))
		clean = 0.22 + 0.18 * float(trait_of.call(5))
		size = exp(0.13 * float(trait_of.call(6)))
		for i in VOICES:
			rates.append(TAU * 0.03 * pow(14.0, r.randf()))
			phases.append(r.randf() * TAU)
			sways.append(r.randfn() * 0.6)
			moods.append(r.randfn() * 0.45)


## One of them as it goes.
class One:
	var at := Vector2.ZERO
	var yaw := 0.0
	var speed := 0.0
	var turning := 0.0
	var stepped := 0.0
	var does := Does.WALK
	var until := 0.0
	var goal := -1             # the food it goes to
	var fed := 0.0             # how much scent it still has to leave
	var ate := -1              # where it ate last
	var busy := 0.0
	var under := 0.0           # how high what it stands on is over the ground
	var up := 0.0
	var climb := 0.0
	var bank := 0.0
	var way := Vector3.ZERO    # flying: how fast each way
	var legs: Array[Vector3] = []
	var heads := 0.0           # flying: the way it faces is on its way to this
	var last := INF            # how far off its goal it was
	var stuck := 0.0
	var temper: Temper = null


var _ask: Asked = null
var _r := RandomNumberGenerator.new()
var _all: Array[One] = []
var _dt := 0.1
var _scent := PackedFloat32Array()
var _when := PackedFloat32Array()
var _cell := 1.0
var _low := Vector2.ZERO
var _wide := Vector2i.ONE
var _squares := {}                    # the ground it may be on
var _meals := PackedInt32Array()
var _is_meal := {}
var _near := {}                       # who is in each square, this step


## How many steps a second [param ask]'s are walked in.
static func rate_of(ask: Asked) -> float:
	return FLYING_RATE if ask.flies > 0.0 else clampf(12.0 * ask.pace / ask.long, RATES.x, RATES.y)


## Everyone's way ([Ways]) as [param ask] says; null where there is nobody or no ground.
static func walked(ask: Asked) -> Ways:
	if ask.many > 0:
		ask.many = mini(ask.many, maxi(floori(STEPS / maxf((ask.to - ask.from) * rate_of(ask), 1.0)), 1))
	if ask.many < 1 or ask.ground.is_empty() or ask.to <= ask.from:
		return null
	return Foraging.new()._walk(ask)


func _walk(ask: Asked) -> Ways:
	_ask = ask
	_r.seed = hash([ask.seed, "foraging"])
	var out := Ways.new()
	out.rate = rate_of(ask)
	out.from = ask.from
	_dt = 1.0 / out.rate
	var steps := mini(ceili((ask.to - ask.from) * out.rate) + 2, 16000)
	_ground()
	_food()
	_trails()
	_settle()
	out.many = _all.size()
	if _all.is_empty():
		return null
	for one in _all:
		out.sizes.append(one.temper.size)
	var kept := PackedFloat32Array()
	kept.resize(steps * _all.size() * ROWS * 4)
	for i in steps:
		var t := i * _dt
		_near.clear()
		if ask.flies <= 0.0:
			for k in _all.size():
				var c := Vector2i((_all[k].at / (ask.long * 1.5)).floor())
				if _near.has(c):
					(_near[c] as Array).append(k)
				else:
					_near[c] = [k]
		for k in _all.size():
			var one := _all[k]
			_step(one, k, t)
			var a := (k * ROWS * steps + i) * 4
			kept[a] = one.at.x
			kept[a + 1] = one.at.y
			kept[a + 2] = one.under + one.up
			kept[a + 3] = one.yaw
			a += steps * 4
			kept[a] = one.stepped
			kept[a + 1] = 2.0 if one.does == Does.FLY else clampf(one.speed / ask.pace, 0.0, 1.0)
			kept[a + 2] = one.busy
			kept[a + 3] = one.bank
	out.image = Image.create_from_data(steps, _all.size() * ROWS, false, Image.FORMAT_RGBAF, kept.to_byte_array())
	return out


# --- the place -------------------------------------------------------------------------------------------

func _ground() -> void:
	var a := Vector2(INF, INF)
	var b := -a
	for p in _ask.ground:
		_squares[Vector2i((p / _ask.side).floor())] = true
		a = a.min(p)
		b = b.max(p)
	var room := _ask.side * 0.5 + _ask.long * 2.0
	_low = a - Vector2(room, room)
	var size := b - a + Vector2(room, room) * 2.0
	_cell = maxf(_ask.long * 0.7, maxf(size.x, size.y) / 200.0)
	_wide = Vector2i((size / _cell).ceil())
	_scent.resize(_wide.x * _wide.y)
	_when.resize(_scent.size())


func _on(p: Vector2) -> bool:
	return _squares.has(Vector2i((p / _ask.side).floor())) and (not _ask.dry.is_valid() or bool(_ask.dry.call(p.x, p.y)))


# What it eats at: the solids asked for, else as many as there is ground for of those of a size for it.
func _food() -> void:
	var solid := _ask.solid
	if solid == null:
		return
	var free: PackedInt32Array = _ask.food.duplicate()
	if free.is_empty():
		for i in solid.at.size():
			free.append(i)
	var pool: Array = []
	for i: int in free:
		var across := minf(solid.half[i].x, solid.half[i].y) * 2.0
		if across >= _ask.long * MEAL and _on(solid.at[i]):
			# (what is about as large as a few of them is the likeliest)
			pool.append([_r.randf() * (1.0 + absf(log(across / (_ask.long * 3.0)))), i])
	pool.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var most := clampi(ceili(_ask.ground.size() * _ask.side * _ask.side / pow(_ask.long * MEAL_EVERY, 2.0)), 3, 60)
	for row: Array in pool.slice(0, most):
		_meals.append(row[1])
		_is_meal[row[1]] = true


# The trails there are when it is first seen: from each food to the nearest two, wandering a little.
func _trails() -> void:
	if _ask.flies > 0.0:
		return
	for i in _meals:
		var from: Vector2 = _ask.solid.at[i]
		var others: Array = Array(_meals).filter(func(j: int) -> bool: return j != i)
		others.sort_custom(func(a: int, b: int) -> bool:
			return from.distance_squared_to(_ask.solid.at[a]) < from.distance_squared_to(_ask.solid.at[b]))
		for j: int in others.slice(0, 2):
			var to: Vector2 = _ask.solid.at[j]
			var across := (to - from).orthogonal() * _r.randf_range(-0.22, 0.22)
			var n := ceili(from.distance_to(to) / _cell) + 1
			for k in n:
				var u := float(k) / n
				_lay(from.lerp(to, u) + across * sin(u * PI), 0.0, 0.7)


func _settle() -> void:
	var mix := PackedFloat32Array()
	for i in 7 * Temper.LATENT:
		mix.append(_r.randfn() * 0.8)
	var few := _ask.there > mini(_ask.many, MOST) and not _ask.looks.is_empty()
	# (no closer together than there is ground for all of them: a moment looked at closely is not where they all are)
	var least := sqrt(_ask.ground.size() * _ask.side * _ask.side * _ask.many / (PI * maxi(_ask.there, 1)))
	for _k in mini(_ask.many, MOST):
		var one := One.new()
		one.temper = Temper.new(_r, mix)
		one.yaw = _r.randf() * TAU
		var placed := false
		for attempt in 12:
			var p := _ask.ground[_r.randi() % _ask.ground.size()] + Vector2(_r.randf() - 0.5, _r.randf() - 0.5) * _ask.side
			if few:
				var look := _ask.looks[_r.randi() % _ask.looks.size()]
				p = Vector2(look.x, look.y) + Vector2.from_angle(_r.randf() * TAU) * maxf(look.z, least) * sqrt(_r.randf())
			elif not _meals.is_empty() and attempt < 8 and _r.randf() < 0.7:
				var i := _meals[_r.randi() % _meals.size()]
				# (some about it, some on their way)
				var about := _ask.solid.half[i].length() + _ask.long \
					* (ROOM + (_r.randf() * 1.5 if _r.randf() < 0.5 else _r.randf() * 14.0))
				p = _ask.solid.at[i] + Vector2.from_angle(_r.randf() * TAU) * about
				one.goal = i
			p = _clear(p)
			if _on(p) and _free(p) and (_ask.flies > 0.0 or _all.all(func(o: One) -> bool:
					return o.at.distance_squared_to(p) > pow(_ask.long * OWN_ROOM, 2.0))):
				one.at = p
				placed = true
				break
		if not placed:
			continue
		one.does = Does.STOP
		one.until = _r.randf() * _ask.rest
		one.fed = float(_r.randf() < 0.4)
		_all.append(one)


func _clear(p: Vector2) -> Vector2:
	return _ask.solid.out_of(p, _ask.long * ROOM) if _ask.solid != null else p


func _free(p: Vector2) -> bool:
	return _ask.solid == null or _ask.solid.near(p).y > _ask.long * ROOM * 0.9


# --- scent -----------------------------------------------------------------------------------------------

func _place(p: Vector2) -> int:
	var c := Vector2i(((p - _low) / _cell).floor())
	return c.y * _wide.x + c.x if c.x >= 0 and c.y >= 0 and c.x < _wide.x and c.y < _wide.y else -1


func _lay(p: Vector2, t: float, much: float) -> void:
	var k := _place(p)
	if k >= 0:
		_scent[k] = minf(_scent[k] * exp((_when[k] - t) / TRAIL_LASTS) + much, 3.0)
		_when[k] = t


func _smell(p: Vector2, t: float) -> float:
	var k := _place(p)
	return _scent[k] * exp((_when[k] - t) / TRAIL_LASTS) if k >= 0 and _scent[k] > 0.0 else 0.0


# --- a step ---------------------------------------------------------------------------------------------

static func _facing(yaw: float) -> Vector2:
	return Vector2(sin(yaw), cos(yaw))


# How long something lasts that ends at any moment, [param about] s in all.
func _lasts(about: float) -> float:
	return about * clampf(-log(maxf(_r.randf(), 0.001)), 0.15, 2.6)


func _step(one: One, k: int, t: float) -> void:
	if one.does == Does.FLY:
		_fly(one, t)
		return
	var tm := one.temper
	var sway := 0.0
	var mood := 0.0
	for i in Temper.VOICES:
		var s := sin(tm.rates[i] * t + tm.phases[i])
		sway += s * tm.sways[i]
		mood += s * tm.moods[i]
	mood = tanh(mood)
	var want := 0.0                 # how fast it would go, a share of its pace
	var turn := 0.0                 # ...and turn (radians a second)
	var quick := clampf(_ask.pace / _ask.long, 0.4, 6.0)
	var busy := 0.0
	match one.does:
		Does.WALK, Does.DART:
			want = tm.pace * (1.0 + 0.35 * mood) * (3.2 if one.does == Does.DART else 1.0)
			turn = _bearing(one, k, t, tanh(sway) * 1.1 * tm.winding) * quick
			if one.goal >= 0 and one.does == Does.WALK:
				var o := _ask.solid.off(one.goal, one.at)
				if o.z < _ask.long * (ROOM + 0.3) and _crowded(one, k):
					# (there is somebody at it here: it looks elsewhere)
					one.ate = one.goal
					one.goal = -1
					one.last = INF
				elif o.z < _ask.long * (ROOM + 0.3):
					one.does = Does.FEED
					one.until = t + _lasts(3.0 + _ask.rest * 2.5)
					one.last = INF
				elif o.z < one.last - _ask.long * 0.05:
					one.last = o.z
					one.stuck = 0.0
				else:
					# (what is in its way for long is not worth it)
					one.stuck += _dt
					if one.stuck > 9.0:
						one.ate = one.goal
						one.goal = -1
						one.stuck = 0.0
						one.last = INF
			if t > one.until and one.does != Does.FEED:
				one.does = Does.CLEAN if _r.randf() < tm.clean else Does.STOP
				one.until = t + _lasts(_ask.rest * (0.55 if one.does == Does.STOP else 1.2) / tm.restless)
		Does.STOP:
			# (looking about: it turns a little where it stands, and holds still between)
			turn = maxf(absf(sway) - 0.75, 0.0) * signf(sway) * 1.6 * quick
			if t > one.until:
				_go(one, t)
		Does.CLEAN:
			busy = -1.0
			if t > one.until:
				_go(one, t)
		Does.FEED:
			busy = 1.0
			var o := _ask.solid.off(one.goal, one.at)
			var to := wrapf(atan2(-o.x, -o.y) - one.yaw, -PI, PI)
			turn = clampf(to * 3.0, -2.0, 2.0) * quick
			# (it edges along as it eats)
			want = 0.3 * maxf(sway - 0.6, 0.0)
			if t > one.until:
				one.ate = one.goal
				one.goal = -1
				one.fed = 1.0
				if _r.randf() < tm.clean * 1.5:
					one.does = Does.CLEAN
					one.until = t + _lasts(_ask.rest)
				else:
					_go(one, t)
	var ease := 1.0 - exp(-_dt / clampf(0.12 * _ask.long / _ask.pace, 0.03, 0.4))
	one.turning += (turn - one.turning) * ease
	one.speed += (want * _ask.pace - one.speed) * ease
	one.busy += (busy - one.busy) * (1.0 - exp(-_dt / 0.18))
	one.yaw += one.turning * _dt
	var side := 0.0
	if one.does == Does.FEED:
		side = one.speed * (1.0 if k % 2 == 0 else -1.0)
	var step := _facing(one.yaw) * (one.speed if side == 0.0 else 0.0) + _facing(one.yaw).orthogonal() * side
	var next := one.at + step * _dt
	next = _apart(one, k, next, t)
	if next.distance_squared_to(one.at) < _ask.long * _ask.long * 1e-8:
		# (it stands: it is where it was found clear)
		next = one.at
	elif one.under <= 0.0:
		next = _clear(next)
		if not _free(next) or not _on(next):
			next = one.at
			one.yaw += quick * 2.0 * _dt * (1.0 if k % 2 == 0 else -1.0)
	elif one.goal >= 0 and _ask.solid.at[one.goal].distance_to(next) > _top_room(one.goal):
		next = one.at
		one.yaw += quick * 2.5 * _dt
	var went := one.at.distance_to(next)
	one.stepped += (went + absf(one.turning) * _dt * _ask.long * 0.3) / _ask.long
	one.at = next
	if one.fed > 0.0 and went > 0.0:
		_lay(one.at, t, LAID * went / _ask.long)
		one.fed -= went / (_ask.long * KNOWS)


# On its way again: to food it knows of, along whatever trail there is, or anywhere.
func _go(one: One, t: float) -> void:
	if _ask.flies > 0.0 and _r.randf() < 0.45:
		_take_off(one)
		return
	one.does = Does.DART if _r.randf() < one.temper.startled or _ask.flies > 0.0 else Does.WALK
	one.until = t + (_lasts(0.35) if one.does == Does.DART else _lasts(_ask.rest * 1.6 + 5.0 * _ask.long / _ask.pace))
	if one.goal >= 0 or _meals.is_empty() or _ask.flies > 0.0:
		return
	if one.fed > 0.0 or _r.randf() < 0.45:
		var best := INF
		for i in _meals:
			if i == one.ate:
				continue
			var far := one.at.distance_to(_ask.solid.at[i]) * _r.randf_range(0.6, 1.6)
			if far < best and far < _ask.long * KNOWS:
				best = far
				one.goal = i
		one.last = INF
		one.stuck = 0.0


# How it would turn (radians a second at one length a second), wandering by [param sway]: toward its food, along the scent, round
# what is before it.
func _bearing(one: One, k: int, t: float, sway: float) -> float:
	var long := _ask.long
	var turn := sway
	var ahead := _facing(one.yaw)
	if one.does == Does.WALK:
		var left := one.at + _facing(one.yaw + APART) * long * FEELS
		var right := one.at + _facing(one.yaw - APART) * long * FEELS
		var l := _smell(left, t)
		var r := _smell(right, t)
		if l + r > 0.02:
			turn += 2.4 * one.temper.keen * (l - r) / (l + r + 0.15)
		if one.goal >= 0:
			var to := _ask.solid.at[one.goal] - one.at
			turn += 1.5 * sin(clampf(wrapf(atan2(to.x, to.y) - one.yaw, -PI, PI), -PI / 2, PI / 2))
		elif (roundi(t / _dt) + k) % SNIFFS == 0 and _ask.solid != null:
			for i in _ask.solid.by(one.at):
				if _is_meal.has(i) and i != one.ate and _ask.solid.off(i, one.at).z < long * SMELLS:
					one.goal = i
					one.last = INF
					one.stuck = 0.0
					break
	if one.under > 0.0:
		return turn
	# what stands before it: it leans to whichever side is the more open
	if _ask.solid != null:
		for i in _ask.solid.close(one.at):
			if i == one.goal:
				continue
			var o := _ask.solid.off(i, one.at + ahead * long * 0.8)
			if o.z < long * 1.4:
				var out := Vector2(o.x, o.y)
				var against := -out.dot(ahead)
				if against > -0.2:
					var aside := out.dot(ahead.orthogonal())
					turn += (signf(aside) if absf(aside) > 0.05 else (1.0 if k % 2 == 0 else -1.0)) * (0.4 + against) * 3.2 \
						* (1.0 - clampf(o.z / (long * 1.4), 0.0, 1.0))
	if not _on(one.at + ahead * long * 1.6):
		turn += 3.0 * (1.0 if k % 2 == 0 else -1.0)
	return clampf(turn, -4.5, 4.5)


# Whether somebody stands where [param one] would.
func _crowded(one: One, k: int) -> bool:
	var c := Vector2i((one.at / (_ask.long * 1.5)).floor())
	for z in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			for j: int in _near.get(Vector2i(x, z), []):
				if j != k and _all[j].does != Does.WALK and _all[j].at.distance_to(one.at) < _ask.long:
					return true
	return false


# [param p] off whoever is too near: they part, each giving way; meeting head on they stop and feel of one another.
func _apart(one: One, k: int, p: Vector2, t: float) -> Vector2:
	if _ask.flies > 0.0:
		return p
	var room := _ask.long * OWN_ROOM
	var c := Vector2i((one.at / (_ask.long * 1.5)).floor())
	for z in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			for j: int in _near.get(Vector2i(x, z), []):
				if j == k:
					continue
				var d := p - _all[j].at
				var l := d.length()
				if l < room and l > 0.0:
					p += d / l * (room - l) * 0.3
					if one.does == Does.WALK and _r.randf() < 0.6 * _dt:
						one.does = Does.STOP
						one.until = t + _ask.rest * 0.4 * _r.randf()
	return p


# --- in the air ------------------------------------------------------------------------------------------

func _top_room(i: int) -> float:
	return maxf(minf(_ask.solid.half[i].x, _ask.solid.half[i].y) * 0.3, _ask.long * 0.6)


# Up, and the legs of its way: about here a little, off across the open, round what it will come down on, and down.
func _take_off(one: One) -> void:
	var long := _ask.long
	one.does = Does.FLY
	one.legs.clear()
	var to := -1
	var land := one.at + Vector2.from_angle(_r.randf() * TAU) * long * _r.randf_range(10.0, 40.0)
	if not _meals.is_empty() and _r.randf() < 0.75:
		var best := INF
		for i in _meals:
			var far := one.at.distance_to(_ask.solid.at[i]) * _r.randf_range(0.4, 2.2)
			if i != one.goal and far < best:
				best = far
				to = i
	var on := 0.0
	if to >= 0:
		land = _ask.solid.at[to] + Vector2.from_angle(_r.randf() * TAU) * _top_room(to) * 0.6 * _r.randf()
		on = _ask.solid.high[to] - _height(land)
	elif not _on(land) or not _free(land):
		land = one.at
		on = one.under
		to = one.goal if one.under > 0.0 else -1
	var up := long * _r.randf_range(5.0, 16.0)
	var way := land - one.at
	for i in _r.randi_range(1, 3):
		var u := (i + 1.0) / 4.0
		one.legs.append(Vector3(one.at.x + way.x * u, 0.0, one.at.y + way.y * u)
			+ Vector3(_r.randfn(), 0.0, _r.randfn()) * long * 12.0 + Vector3.UP * (one.under + up * _r.randf_range(0.7, 1.3)))
	# it goes round over the place in corners before it comes down
	var corners := _r.randi_range(1, 5)
	var a := _r.randf() * TAU
	var way_round := 1.0 if _r.randf() < 0.5 else -1.0
	for i in corners:
		a += way_round * _r.randf_range(1.5, 2.6)
		var d := Vector2.from_angle(a) * long * _r.randf_range(9.0, 20.0)
		one.legs.append(Vector3(land.x + d.x, on + long * _r.randf_range(3.0, 8.0), land.y + d.y))
	one.legs.append(Vector3(land.x, on, land.y))
	one.goal = to
	one.under += one.up
	one.up = 0.0
	one.way = Vector3(_facing(one.yaw).x, 1.4, _facing(one.yaw).y) * _ask.flies * 0.4
	one.heads = one.yaw


func _height(p: Vector2) -> float:
	return float(_ask.height.call(p.x, p.y)) if _ask.height.is_valid() else 0.0


func _fly(one: One, t: float) -> void:
	var here := Vector3(one.at.x, one.under + one.up, one.at.y)
	var to := one.legs[0] - here
	var far := to.length()
	var final := one.legs.size() == 1
	var fast := _ask.flies * one.temper.pace * (1.0 if not final else clampf(far / (_ask.long * 7.0), 0.08, 1.0))
	if not final and far < fast * _dt * 2.5 or not final and to.dot(one.way) < 0.0 and far < _ask.long * 2.0:
		one.legs.remove_at(0)
		_fly_on(one)
		return
	if final and far < _ask.long * 0.12:
		one.at = Vector2(one.legs[0].x, one.legs[0].z)
		one.under = one.legs[0].y
		one.up = 0.0
		one.bank = 0.0
		one.speed = 0.0
		one.turning = 0.0
		one.does = Does.STOP if _r.randf() < 0.6 else Does.CLEAN
		one.until = t + _lasts(_ask.rest)
		return
	# it goes straight at where it is going at one speed, and has all but turned at once
	one.way = one.way.lerp(to / maxf(far, 1e-6) * fast, 1.0 - exp(-_dt / 0.03))
	var next := here + one.way * _dt
	if _ask.solid != null and not final:
		# (over whatever is on its way, a little ahead of it)
		var on := Vector2(next.x + one.way.x * 0.1, next.z + one.way.z * 0.1)
		var top := _ask.solid.top_at(on, _ask.long * 1.5)
		if top > -INF:
			var least := top - _height(on) + _ask.long * 1.6
			if next.y < least:
				next.y = move_toward(next.y, least, _ask.flies * 1.2 * _dt)
				one.legs[0] = Vector3(one.legs[0].x, maxf(one.legs[0].y, least), one.legs[0].z)
	one.at = Vector2(next.x, next.z)
	one.under = maxf(next.y, 0.0)
	if absf(one.way.x) + absf(one.way.z) > _ask.flies * 0.1:
		one.heads = one.yaw + wrapf(atan2(one.way.x, one.way.z) - one.yaw, -PI, PI)
	var turned := (one.heads - one.yaw) * (1.0 - exp(-_dt / 0.03))
	one.yaw += turned
	one.bank += (clampf(-turned / _dt * 0.06, -0.9, 0.9) - one.bank) * 0.35
	one.busy *= 0.8


func _fly_on(one: One) -> void:
	one.at += Vector2(one.way.x, one.way.z) * _dt
	one.under = maxf(one.under + one.way.y * _dt, 0.0)

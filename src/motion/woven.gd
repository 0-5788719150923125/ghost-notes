extends RefCounted
class_name Woven

## Woven - a sheet of threads in space: points in rows and columns, tied to their neighbors, that hangs from some of them, is
## moved by the air ([Breeze]), and where it is strained too far parts.
##
## Every tie is a length to keep: the threads across and down, which carry it; one diagonal to a cell, which holds it square; and
## ties past every other point, which keep it from folding sharp. A step moves each point on by its own speed and what pulls at
## it, then goes over the ties a few times ([member passes]), each time setting every one nearer its length. MORE POINTS OR FEWER
## PASSES MAKE IT SOFTER: the passes are the cost, and the owner keeps them to what it can pay.
##
## NOTHING SAYS WHEN IT TEARS. A thread stretched past what it holds is damaged at a rate, by how far past; at 1 it parts, and
## takes with it the diagonals and the long tie that would bridge the rip. Its neighbors in the weave are weakened, most the two
## that carry the run on, so a rip runs along the threads; the weakening heals, so one that meets no strain stops. Which way it
## runs is in what the threads across and those down hold.
##
## y is down and z toward the viewer. Make it in order: [method lay], [method ripple], [method pin], [method tie]. The dice it is
## tied with are drawn then, and never after.
##
## Test: tests/motion/woven_unit.gd

## What a tie holds that never parts by itself.
const NEVER := 1000.0
## The most threads looked at for parting in a step.
const STRAINED_MOST := 48
## As far from the middle as a point may go: what has come away is under no tie.
const FARTHEST := Vector3(8.0, 8.0, 8.0)
## How many times the ties are gone over as it is tied, so that what is gathered has folded before it is seen.
const SETTLES := 12

var columns := 0
var rows := 0
var places := PackedVector3Array()
var pins := PackedInt32Array()            # the points it hangs from
## The whole cells, each its row times one less than the columns, and its column: made anew, never changed, where one is lost.
var cells := PackedInt32Array()

var passes := 4
var gravity := 0.8
var keeps := 0.985                        # how much of its speed a point keeps from step to step
var mass := 1.0
var longest := 1.35                       # as far as a tie can be stretched at all, in its own lengths
var sways := 0.0                          # how far the pins move with the air
## A floor what falls comes to rest on: where, and how it grips, 0 to 1. Infinity for none.
var floor_at := INF
var grips := 0.6

## Whether it parts, after how many seconds; how quickly it is damaged; how much a part weakens the next thread along, what share
## of that those beside it, how much of the weakening is left from step to step; and how many threads may part in one.
var tears := true
var tears_after := 2.0
var damage_rate := 6.0
var runs_on := 0.55
var spreads := 0.14
var weak_stays := 0.994
var part_most := 2

var _apart := Vector2.ONE                 # from one point to the next, as it was laid
var _was := PackedVector3Array()
var _loose := PackedFloat32Array()        # 1 for a point that is free to move, 0 for a pin
var _hung := PackedVector3Array()         # where each pin is in still air

# The ties: those that hold, in front, the last moved into the place of one that goes.
var _ties := 0
var _from := PackedInt32Array()
var _to := PackedInt32Array()
var _length := PackedFloat32Array()
var _stiff := PackedFloat32Array()
var _holds := PackedFloat32Array()
var _damage := PackedFloat32Array()
var _name := PackedInt32Array()           # which tie of the weave each is ([method across] and the rest), and where each now is
var _where := PackedInt32Array()

var _first_down := 0                      # the names in order: threads across, threads down, diagonals, long ties across and down
var _first_square := 0
var _first_long := 0
var _first_long_down := 0
var _long_across := 0
var _weak := PackedFloat32Array()         # by a thread's name
var _torn := false
var _strained := PackedInt32Array()


## Lay [param down] rows of [param wide] points flat, [param size] across and down, its top edge at [param top].
func lay(wide: int, down: int, size: Vector2, top: float) -> void:
	columns = wide
	rows = down
	_apart = size / Vector2(float(columns - 1), float(rows - 1))
	for r in rows:
		for c in columns:
			places.append(Vector3(_apart.x * float(c) - size.x * 0.5, top + _apart.y * float(r), 0.0))
	_loose.resize(places.size())
	_loose.fill(1.0)


## Give it [param many] standing waves, deepest at the foot: gathered cloth has to fold somewhere, and flat it would crumple.
func ripple(deep: float, many: float, phase: float) -> void:
	for i in places.size():
		var down := float(i / columns) / float(rows - 1)
		places[i].z += deep * (0.35 + 0.65 * down) * sin(float(i % columns) / float(columns - 1) * TAU * many + phase)


## Hang it from a point, drawn in toward the middle by [param gather] of the way: it then folds between its pins.
func pin(node: int, gather := 0.0) -> void:
	places[node].x *= 1.0 - gather
	pins.append(node)
	_hung.append(places[node])
	_loose[node] = 0.0


## Tie it. [param stiff] is how much of what is wrong a pass sets right for the threads, the diagonals and the long ties; [param
## slack] how much shorter than they were laid they all are; [param holds] how far the threads across and those down can be
## stretched, each thread's own within [param uneven] of it.
func tie(dice: RandomNumberGenerator, stiff: Vector3, slack: float, holds: Vector2, uneven: float) -> void:
	_first_down = rows * (columns - 1)
	_first_square = _first_down + (rows - 1) * columns
	_first_long = _first_square + (rows - 1) * (columns - 1)
	_long_across = maxi(0, (columns - 1) / 2)
	_first_long_down = _first_long + rows * _long_across
	_where.resize(_first_long_down + maxi(0, (rows - 1) / 2) * columns)
	_where.fill(-1)
	_weak.resize(_first_square)
	var short := _apart * (1.0 - slack)
	for r in rows:
		for c in columns - 1:
			_add(r * columns + c, r * columns + c + 1, short.x, stiff.x, holds.x * dice.randf_range(1.0 - uneven, 1.0 + uneven),
				across(r, c))
	for r in rows - 1:
		for c in columns:
			_add(r * columns + c, (r + 1) * columns + c, short.y, stiff.x, holds.y * dice.randf_range(1.0 - uneven, 1.0 + uneven),
				down(r, c))
	# The diagonals go one way and the other in turn, or the whole would lean.
	for r in rows - 1:
		for c in columns - 1:
			var lean := (r + c) % 2
			_add(r * columns + c + lean, (r + 1) * columns + c + 1 - lean, short.length(), stiff.y, NEVER, _square(r, c))
	for r in rows:
		for c in range(0, columns - 2, 2):
			_add(r * columns + c, r * columns + c + 2, short.x * 2.0, stiff.z, NEVER, _long(r, c))
	for r in range(0, rows - 2, 2):
		for c in columns:
			_add(r * columns + c, (r + 2) * columns + c, short.y * 2.0, stiff.z, NEVER, _long_down(r, c))
	for i in SETTLES:
		_pass(0.0, false)
	_was = places.duplicate()
	_find_cells()


func _add(a: int, b: int, length: float, stiff: float, holds: float, named: int) -> void:
	_from.append(a)
	_to.append(b)
	_length.append(length)
	_stiff.append(stiff)
	_holds.append(holds)
	_damage.append(0.0)
	_name.append(named)
	_where[named] = _ties
	_ties += 1


## The thread from the point in row [param r] and column [param c] to the next across, by name; -1 off the sheet.
func across(r: int, c: int) -> int:
	return r * (columns - 1) + c if r >= 0 and r < rows and c >= 0 and c < columns - 1 else -1


## The one to the next down.
func down(r: int, c: int) -> int:
	return _first_down + r * columns + c if r >= 0 and r < rows - 1 and c >= 0 and c < columns else -1


func _square(r: int, c: int) -> int:
	return _first_square + r * (columns - 1) + c if r >= 0 and r < rows - 1 and c >= 0 and c < columns - 1 else -1


## The long tie over the thread across at [param c]; -1 where none is.
func _long(r: int, c: int) -> int:
	return _first_long + r * _long_across + c / 2 if c / 2 < _long_across else -1


func _long_down(r: int, c: int) -> int:
	return _first_long_down + (r / 2) * columns + c if r / 2 < (rows - 1) / 2 else -1


## Whether a thread is whole.
func whole(thread: int) -> bool:
	return thread >= 0 and _where[thread] >= 0


## How many ties hold: what a pass costs.
func ties() -> int:
	return _ties


## One step of [param dt] seconds, always as long ([SimClock]), [param now] seconds in.
func step(now: float, dt: float, air: Breeze) -> void:
	air.step(dt)
	_move(dt, air)
	var judged := tears and now > tears_after
	for i in passes:
		_pass(dt, judged and i == 0)
	_hold_in()
	_sway(now, air)
	if judged:
		_part()
		if _torn:
			for i in _weak.size():
				_weak[i] *= weak_stays


func _move(dt: float, air: Breeze) -> void:
	var down_by := Vector3(0.0, gravity, 0.0)
	for i in places.size():
		if _loose[i] <= 0.0:
			continue
		var p := places[i]
		var to := (p + (p - _was[i]) * keeps + (air.at(p) / mass + down_by) * (dt * dt)).clamp(-FARTHEST, FARTHEST)
		if to.y > floor_at:
			to.y = floor_at
			p = Vector3(lerpf(p.x, to.x, grips), floor_at, p.z)
		_was[i] = p
		places[i] = to


## Go over every tie once. [param judged], each thread is damaged by how far past what it holds it is: the first pass of a step
## sees the strain as the step left it.
func _pass(dt: float, judged: bool) -> void:
	for k in _ties:
		var a := _from[k]
		var b := _to[k]
		var loose := _loose[a] + _loose[b]
		if loose <= 0.0:
			continue
		var off := places[b] - places[a]
		var d := off.length()
		if d < 1e-6:
			continue
		var past := d - _length[k]
		if judged and _holds[k] < NEVER:
			_strain(k, past / _length[k], dt)
		off *= past / d * _stiff[k] / loose
		places[a] += off * _loose[a]
		places[b] -= off * _loose[b]


func _strain(k: int, strain: float, dt: float) -> void:
	var over := strain - _holds[k] * (1.0 - minf(_weak[_name[k]], 0.92))
	if over <= 0.0:
		return
	_damage[k] += over * dt * damage_rate
	if _damage[k] >= 1.0 and _strained.size() < STRAINED_MOST:
		_strained.append(_name[k])


## No tie may be longer than [member longest], whatever the passes left: one pin that carries a whole sheet would stretch it like
## dough.
func _hold_in() -> void:
	for k in _ties:
		var a := _from[k]
		var b := _to[k]
		var most := _length[k] * longest
		var off := places[b] - places[a]
		var d := off.length_squared()
		if d <= most * most:
			continue
		var loose := _loose[a] + _loose[b]
		if loose <= 0.0:
			continue
		d = sqrt(d)
		off *= (d - most) / (d * loose)
		places[a] += off * _loose[a]
		places[b] -= off * _loose[b]


func _sway(now: float, air: Breeze) -> void:
	var far := sways * (0.3 + 1.6 * air.blows)
	for i in pins.size():
		var own := float(i) * 0.7
		var p := _hung[i] + Vector3(sin(now * 1.3 + own) * air.way.x, 0.4 * sin(now * 1.9 + own), 0.8 * sin(now * 1.1 + own)) \
			* far
		places[pins[i]] = p
		_was[pins[i]] = p


## Part the most damaged threads, as many as may at once.
func _part() -> void:
	var lost := false
	for i in part_most:
		var worst := -1
		var most := 1.0
		for thread in _strained:
			if _where[thread] >= 0 and _damage[_where[thread]] >= most:
				most = _damage[_where[thread]]
				worst = thread
		if worst < 0:
			break
		part(worst)
		lost = true
	_strained.clear()
	if lost:
		_find_cells()


## Part a thread: what crossed it goes too, and its neighbors are weakened.
func part(thread: int) -> void:
	_torn = true
	_let_go(thread)
	var beside := runs_on * spreads
	if thread < _first_down:
		var r := thread / (columns - 1)
		var c := thread % (columns - 1)
		_weaken([across(r - 1, c), across(r + 1, c)], runs_on)
		_weaken([across(r, c - 1), across(r, c + 1)], beside)
		# the threads that cross it at its ends, so that a rip can turn
		_weaken([down(r - 1, c), down(r - 1, c + 1), down(r, c), down(r, c + 1)], beside * 0.5)
		_let_go(_square(r, c))
		_let_go(_square(r - 1, c))
		_let_go(_long(r, c))
	else:
		var r := (thread - _first_down) / columns
		var c := (thread - _first_down) % columns
		_weaken([down(r, c - 1), down(r, c + 1)], runs_on)
		_weaken([down(r - 1, c), down(r + 1, c)], beside)
		_weaken([across(r, c - 1), across(r + 1, c - 1), across(r, c), across(r + 1, c)], beside * 0.5)
		_let_go(_square(r, c))
		_let_go(_square(r, c - 1))
		_let_go(_long_down(r, c))


func _weaken(threads: Array[int], by: float) -> void:
	for thread in threads:
		if thread >= 0:
			_weak[thread] = minf(1.0, _weak[thread] + by)


func _let_go(named: int) -> void:
	if named < 0 or _where[named] < 0:
		return
	var k := _where[named]
	_where[named] = -1
	_ties -= 1
	if k == _ties:
		return
	_from[k] = _from[_ties]
	_to[k] = _to[_ties]
	_length[k] = _length[_ties]
	_stiff[k] = _stiff[_ties]
	_holds[k] = _holds[_ties]
	_damage[k] = _damage[_ties]
	_name[k] = _name[_ties]
	_where[_name[k]] = k


## A cell is there while the four threads round it are: a rip is a slit, never a seam.
func _find_cells() -> void:
	cells = PackedInt32Array()
	for r in rows - 1:
		for c in columns - 1:
			if whole(across(r, c)) and whole(across(r + 1, c)) and whole(down(r, c)) and whole(down(r, c + 1)):
				cells.append(r * (columns - 1) + c)

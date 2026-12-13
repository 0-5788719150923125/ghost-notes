extends RefCounted
class_name Handled

## Handled - things a hand moves between named places over show time (its stand, the ear, the table, held up to be read): each
## [Move] one thing from a place to another, as long as it takes. A thing's moves are never two at once: one begun before the one
## before it is done waits for it ([method lay]), and takes with it the one that follows straight on ([member Move.then]). What
## lies somewhere several can lie has a slot there, the first one free ([Slots]).
##
## Whoever has the things writes their moves and says how long each takes; what a place is, and what a thing does there, is
## theirs.
##
## Pure. Test: tests/world/handled_unit.gd.


## One thing carried: `thing` from a place to another, leaving at `t0`, `dur` on its way, `slot` where the place has several (-1
## none).
class Move extends RefCounted:
	var thing := ""
	var from := ""
	var to := ""
	var t0 := 0.0
	var dur := 0.0
	var slot := -1
	var sp := 1.0                  # the speed of what it is part of
	var then: Move = null          # the move straight on from it, which waits as long as it does

	func ends() -> float:
		return t0 + dur

	## Its moments later by [param by] (an owner's kind of move moves its own with them).
	func wait(by: float) -> void:
		t0 += by


## Where several lie open in one place, by slot.
class Slots extends RefCounted:
	var lies := PackedStringArray()

	## [param thing] laid in the first slot free: its slot.
	func take(thing: String) -> int:
		var at := lies.find("")
		if at < 0:
			lies.append(thing)
			return lies.size() - 1
		lies[at] = thing
		return at

	## [param thing] taken up: the slot it lay in, -1 where it lay in none.
	func free_of(thing: String) -> int:
		var at := lies.find(thing)
		if at >= 0:
			lies[at] = ""
		return at


## Where a thing is before its first move.
var home := ""
## Every move, in order ([method lay]).
var moves: Array[Move] = []


func _init(of_home: String) -> void:
	home = of_home


## The moves put in order, one thing's one after another.
func lay() -> void:
	moves.sort_custom(_before)
	var free := {}
	for mv in moves:
		var late := float(free.get(mv.thing, -INF)) - mv.t0
		if late > 0.0:
			mv.wait(late)
			if mv.then != null:
				mv.then.wait(late)
		free[mv.thing] = mv.ends()
	moves.sort_custom(_before)


static func _before(x: Move, y: Move) -> bool:
	return x.t0 < y.t0


## The move [param thing] last began by [param t], null before its first.
func last(thing: String, t: float) -> Move:
	var out: Move = null
	for mv in moves:
		if mv.thing == thing and mv.t0 <= t:
			out = mv
	return out


## Where [param thing] is at [param t]: a place, or "moving".
func place(thing: String, t: float) -> String:
	var mv := last(thing, t)
	if mv == null:
		return home
	return mv.to if t >= mv.ends() else "moving"


## Where [param thing] is or is on its way to at [param t].
func bound(thing: String, t: float) -> String:
	var mv := last(thing, t)
	return home if mv == null else mv.to


## When [param thing] is next taken up from [param t] on, or [param before] where it is not by then.
func taken(thing: String, t: float, before: float) -> float:
	for mv in moves:
		if mv.thing == thing and mv.t0 >= t:
			before = minf(before, mv.t0)
	return before

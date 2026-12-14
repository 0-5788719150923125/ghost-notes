extends RefCounted
class_name Handled

## Handled - things a hand moves between named places over show time (its stand, the ear, the table, held up to be read): each
## [Move] one thing from a place to another, as long as it takes. A thing's moves are never two at once: one begun before the one
## before it is done waits for it ([method lay]), and takes with it the one that follows straight on ([member Move.then]). What
## lies somewhere several can lie has a slot there, the first one free ([Slots]).
##
## Whoever has the things writes their moves and says how long each takes; where a place is, and what a thing does there, is
## theirs. On a set the moves are played by the one act engine: [method work_acts] its acts, [method places] its places.
##
## Test: tests/world/handled_unit.gd.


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
	var lift := 0.0                # how far it rises on its way (m)
	var rests := false             # set down and let go where it goes
	var slide := Vector3.ZERO      # slid this far along what it lies on (m, in the set's space) for `slide_share` of the move:
	var slide_share := 0.0         # ...before it is carried, or after, from the place `via` it is carried to first
	var via := ""
	var act := -1                  # the number its act goes by, which its hand's sway is drawn from (-1 its place in the moves)
	var by_way := ""               # the way it goes (data/ways/): its places `from`, `to` and `over`, over where it goes at the height it left...
	var turn_way := ""             # ...and the way it turns as it does, where that is another

	func ends() -> float:
		return t0 + dur

	## When its own second [param u] is (show time).
	func at(u: float) -> float:
		return t0 + u / sp

	## Its own seconds at show time [param t].
	func now(t: float) -> float:
		return (t - t0) * sp

	## Where it has its thing at [param t] by its way, between [param a] and [param b]: there until it leaves, and once it is done.
	func between(t: float, a: Transform3D, b: Transform3D) -> Transform3D:
		var u := maxf(now(t), 0.0)
		var above := Transform3D(b.basis, Vector3(b.origin.x, a.origin.y, b.origin.z))
		var xf := CarryWays.keyed(CarryWays.way(by_way), u, func(on: String) -> Transform3D:
			return above if on == "over" else (b if on == "to" else a))
		if turn_way.is_empty():
			return xf
		return Transform3D(CarryWays.keyed(CarryWays.way(turn_way), u, func(on: String) -> Transform3D:
			return Transform3D(b.basis if on == "to" else a.basis, Vector3.ZERO)).basis, xf.origin)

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
## The places a hand has a thing at: they move with whoever holds it, so a move from one sets out from wherever it is by then.
var held := PackedStringArray()
## The places several lie in: each slot of one is a place of its own, `PLACE N`.
var slotted := PackedStringArray()
## Every move, in order ([method lay]).
var moves: Array[Move] = []


func _init(of_home: String, of_held := PackedStringArray(), of_slotted := PackedStringArray()) -> void:
	home = of_home
	held = of_held
	slotted = of_slotted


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


## The move [param thing] is on at [param t], or last made; before its first, that one. Null where it has none.
func on(thing: String, t: float) -> Move:
	var mv := last(thing, t)
	for k in moves.size():
		if mv == null and moves[k].thing == thing:
			mv = moves[k]
	return mv


## Where [param thing] is at [param t], each of its moves by its way ([member Move.by_way]): [param place] answers a place by its name.
func pose(thing: String, t: float, place: Callable) -> Transform3D:
	var mv := on(thing, t)
	return place.call(home) if mv == null else mv.between(t, place.call(mv.from), place.call(mv.to))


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


## Whether a hand has what is at [param at] (a [method place]): on its way, or at a place it is [member held].
func in_hand(at: String) -> bool:
	return at == "moving" or at in held


## Whether a hand has [param thing] at [param t].
func holds(thing: String, t: float) -> bool:
	return in_hand(place(thing, t))


## Each move as the act [Work] plays: a `carry` to its place, a `path` for its slide. [param thing_of] answers a thing's place in
## the work (below nought: it is not there), each thing called by [param called] with its name in it.
func work_acts(thing_of: Callable, called := "%s") -> Array:
	var out: Array = []
	for k in moves.size():
		var mv := moves[k]
		var name := called % mv.thing
		var ti := int(thing_of.call(name))
		if ti < 0:
			continue
		var on := {"_ch": "t%d:pose" % ti, "_ti": ti}
		var slid := mv.slide_share if not mv.slide.is_zero_approx() else 0.0
		var after := slid > 0.0 and not mv.via.is_empty()
		var carry := on.merged({"law": "carry", "by": Vector3.ZERO, "lift": mv.lift * 100.0,
			"between": Vector2(0.0, 1.0 - slid) if after else Vector2(slid, 1.0)})
		if mv.from in held:
			carry["from_place"] = mv.from
		if after:
			carry["place"] = mv.via
		elif mv.to != home:
			carry["place"] = "%s %d" % [mv.to, maxi(mv.slot, 0)] if mv.to in slotted else mv.to
		if mv.rests or after:
			carry["rests"] = true
		var tracks: Array = [carry]
		if after:
			tracks.append(on.merged({"law": "path", "keys": [{"at": 1.0 - slid}, {"at": 1.0, "by": mv.slide * 100.0}]}))
		elif slid > 0.0:
			tracks.push_front(on.merged({"law": "path", "keys": [{"at": 0.0}, {"at": slid, "by": mv.slide * 100.0}]}))
		out.append({"name": "%s %d" % [name, mv.act if mv.act >= 0 else k], "tracks": tracks, "t0": mv.t0, "t1": mv.ends()})
	return out


## The places by name as [Work] asks them ([member Work.places]), in the space of the set's root (what [param root] answers):
## [param at] each place in the world, `{name: func(T) -> Transform3D}`.
static func places(root: Callable, at: Dictionary) -> Dictionary:
	var out := {}
	for name: String in at:
		var where: Callable = at[name]
		out[name] = func(T: float) -> Transform3D: return into(root.call()) * (where.call(T) as Transform3D)
	return out


## From the world into the space of [param root]: as it stands where there is none, or it is in no tree.
static func into(root: Node3D) -> Transform3D:
	return root.global_transform.affine_inverse() if root != null and root.is_inside_tree() else Transform3D.IDENTITY

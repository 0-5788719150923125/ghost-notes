extends RefCounted
class_name Detours

## Detours - straight streets led round what already stands in their way: a tower, a great hall. Each street leaves its line a
## little before the thing, passes it on the nearer side and comes back to its line after, and what is to be built beside it
## asks whether the bend runs over its ground ([method meets]).
##
## Centimeters, x across and z toward the viewer. Pure. Test: tests/geometry/detours_unit.gd.

## How much is left between a thing's side and the street's edge (cm), how long a street takes to leave its line for each
## centimeter it goes aside and at the least (cm), and how far apart the places of a bend are (cm).
const ROOM := 0.4
const EASE := 1.0
const EASE_LEAST := 2.5
const PACE := 0.75
const CELL := 4.0
const TRIES := 4


## A thing in the way: its middle, half its sides and its turn (rad, about up).
class Thing:
	var at := Vector2.ZERO
	var half := Vector2.ZERO
	var turn := 0.0

	static func of(at_: Vector2, size: Vector2, turn_: float) -> Thing:
		var t := Thing.new()
		t.at = at_
		t.half = size * 0.5
		t.turn = turn_
		return t


# One thing as a street meets it: where along, how far either way it is in the way, and how far aside the street goes (signed).
class _Pass:
	var s := 0.0
	var long := 0.0
	var aside := 0.0

	func ease() -> float:
		return maxf(absf(aside) * EASE, EASE_LEAST)


## The streets (pairs of ends, a bent one its pieces one after another: [method Layouts.chains]), and the places of the bends.
var streets := PackedVector2Array()
var bends := PackedVector2Array()
var _wide := 0.0
var _cells := {}


## Streets [param lines] (pairs of ends), [param wide] wide, led round [param things].
static func of(lines: PackedVector2Array, wide: float, things: Array[Thing]) -> Detours:
	var out := Detours.new()
	out._wide = wide
	for k in lines.size() / 2:
		out._lead(lines[k * 2], lines[k * 2 + 1], things)
	for p in out.bends:
		var c := Vector2i((p / CELL).floor())
		var here: PackedVector2Array = out._cells.get(c, PackedVector2Array())
		here.append(p)
		out._cells[c] = here
	return out


## Whether a bend runs over the ground [param size] (x, z) about [param at], turned [param turn] (rad).
func meets(at: Vector2, size: Vector2, turn: float) -> bool:
	if bends.is_empty():
		return false
	var grown := size * 0.5 + Vector2.ONE * (_wide * 0.5 + 0.1)
	var far := grown.length()
	var lo := Vector2i(((at - Vector2.ONE * far) / CELL).floor())
	var hi := Vector2i(((at + Vector2.ONE * far) / CELL).floor())
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			for p: Vector2 in _cells.get(Vector2i(x, z), PackedVector2Array()):
				var q := (p - at).rotated(turn)
				if absf(q.x) < grown.x and absf(q.y) < grown.y:
					return true
	return false


func _lead(a: Vector2, b: Vector2, things: Array[Thing]) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var dir := (b - a) / length
	var over := dir.orthogonal()
	var passes: Array[_Pass] = []
	var done := {}
	for pass_no in TRIES:
		var found := false
		for i in things.size():
			if done.has(i):
				continue
			var t := things[i]
			var s := (t.at - a).dot(dir)
			var reach := t.half.length() + _wide + ROOM
			if s < -reach or s > length + reach:
				continue
			var off := (t.at - a).dot(over)
			var x := Vector2(1.0, 0.0).rotated(-t.turn)
			var z := Vector2(0.0, 1.0).rotated(-t.turn)
			var need := absf(x.dot(over)) * t.half.x + absf(z.dot(over)) * t.half.y + _wide * 0.5 + ROOM
			var now := _aside(passes, s)
			if absf(off - now) >= need:
				continue
			var p := _Pass.new()
			p.s = s
			p.long = absf(x.dot(dir)) * t.half.x + absf(z.dot(dir)) * t.half.y + _wide * 0.5
			# (the nearer side, or the side it is on already)
			var side := signf(now) if absf(now) > 0.01 else (-1.0 if off >= 0.0 else 1.0)
			p.aside = off + side * need
			passes.append(p)
			done[i] = true
			found = true
		if not found:
			break
	if passes.is_empty():
		streets.append_array([a, b])
		return
	var last := a + over * _aside(passes, 0.0)
	var bent := false
	for i in range(1, ceili(length / PACE) + 1):
		var s := minf(float(i) * PACE, length)
		var aside := _aside(passes, s)
		var p := a + dir * s + over * aside
		var ended := s >= length
		# (straight where it is on its line: no more places than its bends need)
		if aside == 0.0 and not bent and not ended and _aside(passes, minf(s + PACE, length)) == 0.0:
			continue
		streets.append_array([last, p])
		last = p
		bent = aside != 0.0
		if bent:
			bends.append(p)


static func _aside(passes: Array[_Pass], s: float) -> float:
	var out := 0.0
	for p in passes:
		var off := absf(s - p.s) - p.long
		var ease := p.ease()
		if off >= ease:
			continue
		var d := p.aside * (1.0 - smoothstep(0.0, ease, off))
		if absf(d) > absf(out):
			out = d
	return out

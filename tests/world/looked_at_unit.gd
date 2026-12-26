extends "res://tests/unit_ok_case.gd"

## [LookedAt] and what [Foraging] does with it: nothing is seen to come from nowhere, or to go.
## Group: cities
## - A thing in the picture when the eye passes how near it may be stays away until it is out of it; one beside the picture is
##   there, and in it once the eye has drawn out (control: with no eye known they are all there all along).
## - A cut brings in what the shot before could not.
## - Of creatures walked while an eye draws out, none turns from away to there, or from there to away, in the picture, and some
##   come into it past its edge (control: by how near the eye is alone, some would appear in the middle of it).
## - One that flies comes close by the eye several times, more often late than early, is in and out of the picture past its edge
##   each time, and is large in it; none where its kind is asked for no visits (the control), nor over what stands in the way.

const LONG := 1.0
const SHY := 12.0


func _init() -> void:
	_places()
	_walked()
	_visits()
	quit(1 if _fails > 0 else 0)


# An eye straight over the middle, drawing out from `low` to `high` (cm) in `length` s, turning as it goes.
func _shots(low: float, high: float, length: float) -> ShownShots:
	return ShownShots.new(PackedVector2Array([Vector2(0, length)]), func(t: float) -> EyeShot:
		var up := low * pow(high / low, clampf(t / length, 0.0, 1.0)) * 0.01
		return EyeShot.of(Vector3(sin(t * 0.1) * up * 0.5, up, cos(t * 0.1) * up * 0.5), Vector3.ZERO, 36.0), 9.0 / 16.0)


func _places() -> void:
	var shots := _shots(3.0, 300.0, 60.0)
	var steps := LookedAt.of(shots, 60.0).stepped(0.0, 10.0, 600)
	var mid := PackedVector3Array()
	var aside := PackedVector3Array()
	mid.resize(600)
	for i in 600:
		aside.append(Vector3(9.0, 0.0, 0.0))
	var a := steps.there(mid, 0.2, SHY, 1e6)
	var b := steps.there(aside, 0.2, SHY, 1e6)
	_ok(a.count(1) == 0, "one in the middle as the eye passes how near it may be does not come up there")
	_ok(b[599] == 1 and steps.framed(599, aside[0], 0.2) and not steps.framed(0, aside[0], 0.2),
		"one beside the picture is in it later")
	var first := b.find(1)
	_ok(not steps.framed(first, aside[0], 0.2), "...there from before it is in it (%d)" % first)
	shots.cuts = PackedFloat32Array([40.0])
	a = LookedAt.of(shots, 60.0).stepped(0.0, 10.0, 600).there(mid, 0.2, SHY, 1e6)
	_ok(a[398] == 0 and a[402] == 1, "a cut brings it in")


func _ask(shots: ShownShots, length: float) -> Foraging.Asked:
	var out := Foraging.Asked.new()
	out.seed = 5
	out.many = 40
	out.long = LONG
	out.pace = 1.2
	out.rest = 1.5
	out.to = length
	out.side = 10.0
	out.shy = SHY
	out.out_to = LONG * LookedAt.FAR
	out.eyes = LookedAt.of(shots, length) if shots != null else null
	for z in range(-8, 8):
		for x in range(-8, 8):
			out.ground.append(Vector2(x * 10.0 + 5.0, z * 10.0 + 5.0))
	for i in 60:
		out.looks.append(Vector3(0, 0, 3.0 * pow(30.0, i / 59.0)))
	out.there = 400
	return out


# How often one of `ways` comes or goes in the picture, how often one comes into it past its edge, and how often one would be
# within `SHY` of the eye in it and then not.
func _seen(ways: Foraging.Ways, steps: LookedAt.Steps) -> Vector3i:
	var out := Vector3i.ZERO
	for k in ways.many:
		var was := false
		var was_in := false
		var was_far := false
		for i in ways.image.get_width():
			var c := ways.image.get_pixel(i, k * 2)
			var p := Vector3(c.r, c.b, c.g)
			var there := ways.image.get_pixel(i, k * 2 + 1).g > -1.0
			var framed := steps.framed(i, p, 0.0)
			var far := steps.eyes[i].origin.distance_to(p) > SHY
			if i > 0 and framed and was_in:
				out.x += int(there != was)
				out.z += int(far and not was_far)
			out.y += int(i > 0 and framed and not was_in and there)
			was = there
			was_in = framed
			was_far = far
	return out


func _walked() -> void:
	var shots := _shots(3.0, 100.0, 60.0)
	var ways := Foraging.walked(_ask(shots, 60.0))
	var steps := LookedAt.of(shots, 60.0).stepped(0.0, ways.rate, ways.image.get_width())
	var told := _seen(ways, steps)
	_ok(ways.many >= 20 and told.x == 0, "of %d none comes or goes in the picture (%d)" % [ways.many, told.x])
	_ok(told.y >= 10, "they come into it past its edge (%d times)" % told.y)
	var blind := Foraging.walked(_ask(null, 60.0))
	_ok(_seen(blind, steps).z > 0, "CONTROL: by how near the eye is alone, %d would come up in the middle of it"
		% _seen(blind, steps).z)


func _visits() -> void:
	var length := 120.0
	var shots := _shots(20.0, 400.0, length)
	var ask := _ask(shots, length)
	ask.many = 3
	ask.long = 0.6
	ask.flies = 45.0
	ask.pace = 4.0
	ask.visits = 9.0
	ask.shy = 0.0
	var ways := Foraging.walked(ask)
	var steps := LookedAt.of(shots, length).stepped(0.0, ways.rate, ways.image.get_width())
	var n := ways.image.get_width()
	var came := PackedFloat32Array()
	var clean := true
	var large := 0.0
	var inside := 0
	var here := 0
	for row in [ways.many - 2, ways.many - 1]:
		var was := false
		for i in n:
			var c := ways.image.get_pixel(i, row * 2)
			var p := Vector3(c.r, c.b, c.g)
			var there := ways.image.get_pixel(i, row * 2 + 1).g > -1.0
			if there != was:
				clean = clean and not steps.framed(i if there else i - 1, p if there else was_at, 0.0)
				if there and row == ways.many - 2:
					came.append(i / ways.rate)
			if there:
				here += 1
				inside += int(steps.framed(i, p, 0.0))
				large = maxf(large, ask.long / (2.0 * steps.wide[i].x * steps.eyes[i].origin.distance_to(p)))
				was_at = p
			was = there
	var early := 0
	for t in came:
		early += int(t < length * 0.5)
	print("  came at %s, in the picture %.1f s in all" % [came, inside / ways.rate])
	_ok(came.size() >= 6 and ways.came.size() == came.size() and early < came.size() - early,
		"one comes close by the eye, more often late (%d, %d early)"
		% [came.size(), early])
	_ok(clean, "in and out past the picture's edge, every time")
	_ok(large > 0.03 and inside > here * 0.6, "large in it (%.3f of its width), and most of its way in it" % large)
	ask = _ask(shots, length)
	ask.many = 3
	ask.flies = 45.0
	ask.pace = 4.0
	_ok(Foraging.walked(ask).came.is_empty(), "CONTROL: none where none is asked for")


var was_at := Vector3.ZERO

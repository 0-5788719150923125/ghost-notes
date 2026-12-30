extends "res://tests/unit_ok_case.gd"
## A small agent whose body is a designed prop (src/world/prop_body.gd, its kind data/small_agents/creature.json), a unit of
## tests/world/world_units_check.gd:
##
## - the kind's file is right as its schema says, flies, and draws its values inside their bounds; its `body` is kept as words
##   (control: a number is not);
## - alone it is as long as one; a school is longer the more there are, never past a flock's longest (control: alone, `apart`
##   changes nothing);
## - a school's places are apart and inside the ball (control: alone, its one place is the middle);
## - held, one is as long along its way as its length, its head the way it goes and its middle where it is (control: turned the
##   other way, its head is behind it);
## - along a spine: its head where the spine begins, going toward it;
## - its fins, wings and flippers flap, its tail and arms sweep, by their parts' names (control: its body is still);
## - one that comes once comes once: risen from below to its height at its moment, lingering and sunk away, never in the
##   routines' schedule; an agent up meanwhile is still seen (control: with no moment set, it is planned as any is).

## - one with a tail swims with its whole body: the wave is least behind its head and most at its tail and runs backward (control:
##   run the other way it does not), and what hangs from a stalk swings by its end, never stretched, its root still.


func _init() -> void:
	_kind()
	_swims()
	_dangles()
	_lengths()
	_places()
	_held()
	_along()
	_beats()
	_once()
	_shines()
	_gazes()
	_gapes()
	_lures()
	quit(0 if _fails == 0 else 1)


# Its jaw breathes a little all the time and gapes now and then, never past what it is told (control: most of the time it does not
# gape).
func _gapes() -> void:
	var most := 0.0
	var wide := 0
	var jolts := 0.0
	for i in 6000:
		var a := PropBody.gapes(i * 0.05, 12)
		most = maxf(most, a)
		wide += int(a > float(PropBody.GAPES["breath"]) + 1.0)
		jolts = maxf(jolts, absf(PropBody.gapes(i * 0.05 + 0.016, 12) - a))
	_ok(most > 9.0 and most <= float(PropBody.GAPES["breath"]) + float(PropBody.GAPES["gape"]), "it gapes: %.1f degrees" % most)
	_ok(wide > 300 and wide < 3000, "...now and then: %d of 6000 moments" % wide)
	_ok(jolts < 1.6, "...and never jumps: %.2f degrees in a picture" % jolts)


# A light that reaches far falls off the more slowly, so what is beside it is not burned out (control: a near one falls by the
# distance).
func _shines() -> void:
	var near := PropBody.falls(0.004, 0.02)
	var far := PropBody.falls(0.004, 3.0)
	_ok(is_equal_approx(near, 1.0), "control: a near light falls off by the distance (%f)" % near)
	_ok(far < 0.5 and far >= 0.2 and PropBody.falls(0.004, 0.5) > far, "the farther it goes the more slowly it falls (%f)" % far)


func _of(more := {}) -> Dictionary:
	return SmallAgent.clean({"seed": 5, "maker": "creature"}.merged(more))


func _kind() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/small_agents/creature.json"))
	var wrong := Schema.problems(raw, SmallAgent.SCHEMA, "creature", Data.catalogs())
	var out: Array[String] = []
	for s in 30:
		var v := SmallAgent.values_of(_of({"seed": s}))
		for f: String in SmallAgent.fields("creature"):
			var row := Types.resolve(SmallAgent.fields("creature")[f] as Dictionary)
			if String(row.get("control", "")) == "number" \
					and (float(v[f]) < float(row["min"]) - 1e-4 or float(v[f]) > float(row["max"]) + 1e-4):
				out.append(f)
	_ok(wrong.is_empty() and out.is_empty() and SmallAgent.flies(_of()) and SmallAgent.maker_of(_of()) == PropBody,
		"the creature is a kind as its schema says, flies by a prop, its values inside their bounds (%s %s)" % [wrong, out])
	_ok(String(_of({"body": " giant squid "})["body"]) == "giant squid", "its body is kept as words")
	_ok(not _of({"body": 5}).has("body"), "control: a number is not a body")


func _lengths() -> void:
	var one := {"length": 30.0, "many": 1, "apart": 2.0}
	_ok(is_equal_approx(PropBody.reach(one), 0.3), "alone, it is as long as one (%.3f)" % PropBody.reach(one))
	_ok(is_equal_approx(PropBody.reach(one.merged({"apart": 9.0}, true)), 0.3), "control: alone, apart changes nothing")
	var few := PropBody.reach({"length": 3.0, "many": 8, "apart": 2.0})
	var lots := PropBody.reach({"length": 3.0, "many": 120, "apart": 2.0})
	_ok(lots > few and few > 0.03 and lots <= FlockBody.LONGEST, "a school is longer the more there are (%.3f, %.3f)"
		% [few, lots])
	_ok(PropBody.reach({"length": 100.0, "many": 200, "apart": 12.0}) <= FlockBody.LONGEST + 1e-6, "never past a flock's longest")


func _places() -> void:
	var at: Array[Vector3] = []
	var inside := true
	for i in 60:
		var p := PropBody.place_in(i, 60, 7)
		inside = inside and p.length() <= 1.0 + 1e-5
		at.append(p)
	var nearest := INF
	for i in at.size():
		for j in range(i + 1, at.size()):
			nearest = minf(nearest, at[i].distance_to(at[j]))
	_ok(inside and nearest > 0.02, "a school's places are inside the ball and apart (%.3f)" % nearest)
	_ok(PropBody.place_in(0, 1, 7) == Vector3.ZERO, "control: alone, its one place is the middle")


func _held() -> void:
	var box := AABB(Vector3(-0.02, 0.0, -0.05), Vector3(0.04, 0.03, 0.1))
	var goes := Vector3(1, 0, 0)
	var t := PropBody.held(Vector3(5, 2, 1), goes, 0.0, 0.0, 3.0, box)
	var head := t * Vector3(0, 0.015, 0.05)
	var tail := t * Vector3(0, 0.015, -0.05)
	var middle := t * box.get_center()
	_ok(is_equal_approx(head.distance_to(tail), 0.3) and (head - tail).normalized().is_equal_approx(goes)
		and middle.is_equal_approx(Vector3(5, 2, 1)),
		"held, it is as long as its length, its head the way it goes, its middle where it is (%s %s)" % [head, tail])
	_ok(PropBody.beat_of("tail_frill") == 3 and PropBody.beat_of("side_frill") == 3, "a frill ripples, wherever it is")
	_ok(PropBody.beat_of("tail") == 2 and PropBody.beat_of("fin") == 1 and PropBody.beat_of("frilly") == 0,
		"CONTROL: a tail sweeps, a fin flaps, and what is only like a frill does neither")
	var back := PropBody.held(Vector3(5, 2, 1), -goes, 0.0, 0.0, 3.0, box)
	_ok((back * Vector3(0, 0.015, 0.05)).x < 5.0, "control: turned the other way, its head is behind it")


func _along() -> void:
	var spine := PackedVector4Array()
	for i in 20:
		spine.append(Vector4(10.0 - float(i), 1.0, 0.0, 0.0))
	var head: Array = PropBody.along(spine, 0.0)
	var mid: Array = PropBody.along(spine, 0.5)
	_ok((head[0] as Vector3).is_equal_approx(Vector3(10, 1, 0)) and (mid[1] as Vector3).is_equal_approx(Vector3(1, 0, 0))
		and is_equal_approx((mid[0] as Vector3).x, 10.0 - 9.5),
		"along a spine: its head where it begins, going toward it (%s %s)" % [head, mid])


func _beats() -> void:
	_ok(PropBody.beat_of("fin") == 1 and PropBody.beat_of("wings") == 1 and PropBody.beat_of("flipper") == 1
		and PropBody.beat_of("tail") == 2 and PropBody.beat_of("arms") == 2,
		"its fins, wings and flippers flap, its tail and arms sweep")
	_ok(PropBody.beat_of("body") == 0 and PropBody.beat_of("shell") == 0, "control: its body is still")


func _flier(once := 0.0) -> Flights.Flier:
	var f := Flights.Flier.new()
	f.length = 0.3
	f.speed = 0.4
	f.height = 0.5
	f.often = 20.0
	f.stay = 8.0
	f.once = once
	f.weights = {"pass": 1.0, "visit": 1.0}
	return f


func _once() -> void:
	var box := AABB(Vector3(-1, 0, -1), Vector3(2, 0.4, 2))
	var fliers: Array[Flights.Flier] = [_flier(), _flier(0.8)]
	var plan := SmallAgentsPart.flights_of(7, fliers, box, 200.0, AABB(), null, null, 200.0)
	var mine := plan.filter(func(a: Flights.Appearance) -> bool: return a.flights.has(1))
	var other := plan.filter(func(a: Flights.Appearance) -> bool: return a.flights.has(0))
	var sorted := true
	for i in range(1, plan.size()):
		sorted = sorted and plan[i - 1].start <= plan[i].start
	var f: Flights.Flight = (mine[0] as Flights.Appearance).flights[1] if mine.size() == 1 else null
	_ok(f != null and String((mine[0] as Flights.Appearance).routine) == "once" and sorted,
		"one that comes once comes once, apart from the routines (%d)" % mine.size())
	if f == null:
		return
	var top := f.at(160.0)
	var low := f.at(f.times[0])
	_ok(low.y < top.y - 0.3 and absf(top.y - Flights.over_of(fliers[1], box).mid.y) < 0.2 and f.at(f.ends()).y < top.y - 0.3,
		"it rises from below to its height at its moment and sinks away (%.2f, %.2f)" % [low.y, top.y])
	var during := other.filter(func(a: Flights.Appearance) -> bool:
		return a.start < f.ends() and a.end > f.times[0] and a.end < 200.0)
	var seen := true
	for a: Flights.Appearance in during:
		var t := maxf(a.start, f.times[0]) + 0.1
		if t < (a.flights[0] as Flights.Flight).gone:
			seen = seen and Flights.flying(plan, 0, t, 200.0) != null
	_ok(seen, "an agent up while it comes is still seen (%d meet it)" % during.size())
	var plain: Array[Flights.Flier] = [_flier(), _flier()]
	var both := SmallAgentsPart.flights_of(7, plain, box, 200.0, AABB(), null, null, 200.0)
	_ok(both.filter(func(a: Flights.Appearance) -> bool: return a.flights.has(1)).size() > 1,
		"control: with no moment set, it is planned as any is")


func _swims() -> void:
	var most := func(u: float) -> float:
		var out := 0.0
		for i in 40:
			out = maxf(out, absf(PropBody.sways(u, i * TAU / 40.0)))
		return out
	_ok(most.call(1.0) > 4.0 * most.call(0.3) and most.call(0.3) < most.call(0.0),
		"its tail goes the most, behind its head the least")
	_ok(absf(PropBody.sways(0.7, 1.0) / most.call(0.7) - PropBody.sways(0.8, 1.0 + PropBody.WAVES * TAU * 0.1) / most.call(0.8))
		< 0.02,
		"the wave runs from its head to its tail")
	_ok(absf(PropBody.sways(0.7, 1.0) / most.call(0.7) - PropBody.sways(0.8, 1.0 - PropBody.WAVES * TAU * 0.1) / most.call(0.8))
		> 0.2,
		"CONTROL: not the other way")
	_ok(PropBody.works_at(0.0) > 0.0 and PropBody.works_at(0.0) < 0.5 * PropBody.works_at(1.0),
		"gliding, it still sways a little")
	_ok(PropBody.bent(1.0, 0.4) > 0.0 and PropBody.bent(1.0, -0.4) < 0.0 and PropBody.bent(PropBody.BENDS_ABOUT, 0.4) == 0.0,
		"it bends toward the way it turns")


func _dangles() -> void:
	var root := Vector3(0.0, 1.0, 0.0)
	var tip := Vector3(0.0, 1.5, 2.0)
	var lag := Vector3(0.6, 0.0, -0.3)
	var at := PropBody.dangled(tip, root, tip, lag)
	_ok(PropBody.dangled(root, root, tip, lag).distance_to(root) < 1e-6, "its root stays where it grows")
	_ok(absf(at.distance_to(root) - tip.distance_to(root)) < 1e-5 and (at - tip).dot(lag) > 0.1,
		"its end is left behind, the stalk no longer (%s)" % at)
	_ok(PropBody.dangled(tip, root, tip, Vector3.ZERO).distance_to(tip) < 1e-6,
		"CONTROL: with nothing behind it hangs as designed")


func _gazes() -> void:
	var held := 0
	var went := 0
	var most := 0.0
	var step := 0.0
	for i in 1800:
		var a := PropBody.gazes(i / 60.0, 7)
		var by := a.distance_to(PropBody.gazes((i + 1) / 60.0, 7))
		held += int(by < 1e-6)
		went += int(by > 0.02)
		most = maxf(most, maxf(absf(a.x) / PropBody.GAZES.x, absf(a.y) / PropBody.GAZES.y))
		step = maxf(step, by)
	_ok(held > 1500 and went > 10, "its eyes hold still and then dart: %d frames held, %d going" % [held, went])
	_ok(most <= 1.0 and step < 0.4, "...never out of their sockets: %.2f of the way, %.2f radians a frame" % [most, step])
	_ok(PropBody.gazes(3.0, 7) != PropBody.gazes(3.0, 8), "...each fish its own way")


func _lures() -> void:
	_ok(PropBody.lure_among(PackedStringArray(["skin", "flank_light", "lantern", "flank_light"])) == "lantern",
		"its light is in its lantern, whatever lights are along its flank")
	_ok(PropBody.lure_among(PackedStringArray(["skin", "flank_light"])) == "flank_light",
		"...in one of those where it has no other")
	_ok(PropBody.lure_among(PackedStringArray(["skin", "fin"])) == "", "CONTROL: ...and in none where nothing of it shines")

extends "res://tests/unit_ok_case.gd"

## Small agents flying their routines over a city (src/world/routines.gd): a unit of tests/world/world_units_check.gd
## (`-- --only=routines_unit`)
##
## - THE THREE DRAGONS FLY AS THEY DID: a note's three (their numbers and colors as it keeps them) fly the same routines from
##   the same moments, their heads in the same places at pinned moments, with a cloud deck and without (control: one of them
##   coming a second more often, they do not).
## - A routine is a file (data/routines/): one written beside the tests, chaining tracks there are, is flown as its chain says
##   with no code (control: one naming a track there is not is a problem the loader says).
## - Pure: the same number, agents and box give the same spines at the same moments, a later horizon only adding to the end
##   (control: another number gives others).
## - Every kind of routine is flown across a long show under a cloud deck by three agents, the first a formation; up in the deck,
##   the lead weaves in and out of its floor, and now and then a routine marked high is flown at its height (control: with no
##   deck, none of it).
## - Every spine point is finite, within reach of the city and never in the ground; over the city's box, never down among what
##   stands (control: against a box a meter taller, they are).
## - Each flight arrives from outside the city's box and leaves it (control: a visit's hover point is inside it).
## - A formation keeps its spacing (control: a swirl's agents' distances from one another swing widely).
## - The body follows the head's path, as long as the agent (control: a spine from later lies off the path flown so far).
## - A hover stays near its point a while (control: on its way in, it is far from it).
## - A chain hands over where each track ends: position, speed and heading go on without a jump at every track's start
##   (control: two ways flown apart and switched at a moment jump there).
## - Every kind's chain names tracks there are, a keep and a start there are (control: an unknown track lays nothing and says so).
## - An agent that flies no routine never comes (control: the same agent flying them comes).
## - Each agent wanders off its track, smoothly, no further than its wander says (control: with no wander, none).
##
## ## script errors: 1

const BOX := AABB(Vector3(-1.2, 0.0, -1.2), Vector3(2.4, 0.3, 2.4))
## A cloud deck as one answers `cloud_deck`: a band over the city, a little past its box.
const DECK := AABB(Vector3(-1.5, 1.1, -1.5), Vector3(3.0, 0.7, 3.0))
const SEED := 671212
const LONG := 3600.0
## A note's three dragons, as it keeps them.
const DRAGONS := [{"name": "Dragon", "seed": 638567, "color": "#f2b631", "mane_color": "#d8322b"},
	{"name": "Dragon 2", "seed": 893527, "color": "#d8322b", "mane_color": "#1fae7c"},
	{"name": "Dragon 3", "seed": 819242, "color": "#1fae7c", "mane_color": "#f2b631"}]
## The dragons' first appearances in an episode numbered [constant SEED], with no deck and under [constant DECK]: each routine and
## when it starts (s).
const FIRST := {false: ["formation", 14.6025, "visit", 61.4830, "helix", 128.1849, "visit", 185.9233, "twine", 245.3318, "swirl",
	288.8649, "helix", 335.6715, "swirl", 391.7750],
	true: ["formation", 14.6025, "visit", 61.4830, "helix", 128.1849, "visit", 185.9233, "chase", 245.3318, "clouds", 292.9065,
		"chase", 357.4098, "twine", 399.5880]}
## Where each dragon's head is at moments of those: [show time (s), the dragon, where (m)].
const HEADS := {false: [[27.4, 0, Vector3(-0.007175, 0.563427, 0.242478)], [27.4, 1, Vector3(-0.274809, 0.613305, 0.43387)],
	[27.4, 2, Vector3(-0.012355, 0.560243, 0.707072)], [74.28, 0, Vector3(0.682425, 0.564181, 0.211112)],
	[74.28, 1, Vector3(-0.605861, 0.49582, -0.049091)], [140.98, 1, Vector3(-0.329597, 0.562221, -0.74751)],
	[140.98, 2, Vector3(-0.216961, 0.582125, -0.686701)], [198.72, 0, Vector3(-0.2519, 0.69322, 0.092346)],
	[198.72, 2, Vector3(-0.377139, 0.497696, 0.385084)], [258.13, 0, Vector3(-0.440228, 0.58677, 0.755764)],
	[258.13, 1, Vector3(-0.430316, 0.498587, 0.895581)], [258.13, 2, Vector3(-0.416577, 0.629861, 0.895988)],
	[301.66, 1, Vector3(-0.131906, 0.50601, 0.214334)], [301.66, 2, Vector3(-0.416054, 0.527527, -0.306689)]],
	true: [[27.4, 0, Vector3(-0.007175, 0.563427, 0.242478)], [27.4, 1, Vector3(-0.274809, 0.613305, 0.43387)],
		[27.4, 2, Vector3(-0.012355, 0.560243, 0.707072)], [74.28, 0, Vector3(0.682425, 1.388181, 0.211112)],
		[74.28, 1, Vector3(-0.605861, 1.31682, -0.049091)], [140.98, 1, Vector3(-0.329597, 0.562221, -0.74751)],
		[140.98, 2, Vector3(-0.216961, 0.582125, -0.686701)], [198.72, 0, Vector3(-0.2519, 0.69322, 0.092346)],
		[198.72, 2, Vector3(-0.377139, 0.497696, 0.385084)], [258.13, 0, Vector3(-0.138654, 1.407262, 0.100739)],
		[258.13, 1, Vector3(0.280816, 1.383718, 0.302968)], [258.13, 2, Vector3(-0.524053, 1.409406, 0.299655)],
		[305.71, 1, Vector3(0.45717, 1.126612, -0.512174)], [305.71, 2, Vector3(0.039003, 1.12298, -0.319582)]]}
const FIXTURES := "res://tests/fixtures/routines/"


func _init() -> void:
	_dragons()
	_written()
	var fliers := _three()
	var over := Routines.over_of(fliers[0], BOX)
	var plain := Routines.plan(SEED, fliers, BOX, LONG)
	var decked := Routines.over_of(fliers[0], BOX, DECK)
	var plan := Routines.plan(SEED, fliers, BOX, LONG, DECK)
	_pure(fliers, plain, over)
	_routines(plan)
	_clouds(plan, plain)
	_bounds(plain, over)
	_bounds(plan, decked)
	_ends(plan, decked)
	_formation(plan, decked)
	_follows(plan, decked)
	_hover(plan)
	_chains(plan)
	_rows()
	_idle(fliers)
	_wander(plan, fliers)
	_bend(plan)
	quit(1 if _fails > 0 else 0)


## Three agents as a note keeps them at their defaults, each its own number.
func _three() -> Array[Routines.Flier]:
	var out: Array[Routines.Flier] = []
	for k in 3:
		out.append(SmallAgent.flier(SmallAgent.values_of({"name": "Dragon %d" % k, "seed": 11 + k})))
	return out


## The plan of the note's three dragons ([param specs], [constant DRAGONS] where none are handed) in an episode numbered [constant
## SEED], under [constant DECK] where [param decked]; how it is not as [constant FIRST] and [constant HEADS] pin it, a line each.
func _unpinned(decked: bool, specs: Array = DRAGONS) -> Array:
	var fliers: Array[Routines.Flier] = []
	var kept := SmallAgent.clean_list(specs)
	for spec: Dictionary in kept:
		fliers.append(SmallAgent.flier(SmallAgent.values_of(spec)))
	var plan := Routines.plan(SmallAgent.plan_seed(SEED, kept), fliers, BOX, LONG, DECK if decked else AABB())
	var bad: Array = []
	var first: Array = FIRST[decked]
	for i in first.size() / 2:
		if i >= plan.size() or plan[i].routine != first[2 * i] or absf(plan[i].start - float(first[2 * i + 1])) > 1e-4:
			bad.append("appearance %d: %s" % [i, ("%s@%.4f" % [plan[i].routine, plan[i].start]) if i < plan.size() else "none"])
	for h: Array in HEADS[decked]:
		var f := Routines.flying(plan, int(h[1]), float(h[0]))
		if f == null or f.at(float(h[0])).distance_to(h[2]) > 1e-5:
			bad.append("dragon %d at %.2f: %s" % [int(h[1]), float(h[0]), str(f.at(float(h[0]))) if f != null else "not up"])
	return bad


func _dragons() -> void:
	var plain := _unpinned(false)
	var decked := _unpinned(true)
	_ok(plain.is_empty() and decked.is_empty(),
		"the note's three dragons fly as they did: the same routines from the same moments, their heads where they were, with a deck and without (%s)"
		% str((plain + decked).slice(0, 3)))
	var sooner: Array = DRAGONS.duplicate(true)
	sooner[1]["often"] = float(SmallAgent.values_of(sooner[1])["often"]) - 1.0
	_ok(not _unpinned(false, sooner).is_empty(), "the control: one of them coming a second more often, they do not")


func _written() -> void:
	var path := FIXTURES + "rounds.json"
	var f := SmallAgent.flier(SmallAgent.values_of({"name": "Rounder", "seed": 9}))
	f.weights = {path: 1.0}
	var one: Array[Routines.Flier] = [f]
	var plan := Routines.plan(SEED, one, BOX, 900.0)
	var chain: Array = Routines.row(path)["chain"]
	var flown := not plan.is_empty() and plan.all(func(a: Routines.Appearance) -> bool:
		return a.routine == path and (a.flights[0] as Routines.Flight).tracks == PackedStringArray(chain))
	_ok(flown,
		"a routine written in a file beside the tests is flown as its chain says, with no code (%d appearances)" % plan.size())
	var astray := FIXTURES + "astray.json"
	var said := Schema.problems(Data.parsed(astray, Routines.SCHEMA), Routines.SCHEMA, astray, Data.catalogs(true))
	_ok(said.size() == 1 and said[0].contains("somersault"),
		"the control: one naming a track there is not is a problem the loader says (%s)" % ", ".join(said))


## The first appearance of [param routine] in [param plan], null for none.
func _first(plan: Array[Routines.Appearance], routine: String) -> Routines.Appearance:
	for a in plan:
		if a.routine == routine:
			return a
	return null


func _pure(fliers: Array[Routines.Flier], plan: Array[Routines.Appearance], over: Routines.Over) -> void:
	var again := Routines.plan(SEED, fliers, BOX, 600.0)
	var other := Routines.plan(SEED + 1, fliers, BOX, 600.0)
	var same := true
	var differs := false
	var t := 0.0
	while t < 600.0:
		for k in fliers.size():
			var a := Routines.flying(plan, k, t)
			var b := Routines.flying(again, k, t)
			var c := Routines.flying(other, k, t)
			if (a == null) != (b == null):
				same = false
			elif a != null:
				same = same and Routines.spine(a, t, over.size) == Routines.spine(b, t, over.size)
			if (a == null) != (c == null) or (a != null and c != null and not Routines.spine(a, t, over.size)[0].is_equal_approx(
				Routines.spine(c, t, over.size)[0])):
				differs = true
		t += 0.37
	_ok(same, "the same number, agents and box fly the same, a later horizon only adding to the end")
	_ok(differs, "the control: another number flies otherwise")


func _routines(plan: Array[Routines.Appearance]) -> void:
	var seen := {}
	for a in plan:
		seen[a.routine] = true
	_ok(seen.size() == Routines.kinds().size() and plan[0].routine == "formation",
		"every kind is flown across a long show under a deck, the first a formation (%d appearances: %s)"
		% [plan.size(), str(seen.keys())])
	var apart := true
	for i in range(1, plan.size()):
		apart = apart and plan[i].start >= plan[i - 1].end
	_ok(apart and plan[0].start >= Routines.SOONEST, "one appearance at a time, the first after the show's name")


func _lead(a: Routines.Appearance) -> Routines.Flight:
	for k: int in a.flights:
		if (a.flights[k] as Routines.Flight).lead == null:
			return a.flights[k]
	return null


func _clouds(plan: Array[Routines.Appearance], plain: Array[Routines.Appearance]) -> void:
	var dips := 0
	var weaves := 0
	var n := 0
	for a in plan:
		if a.routine != "clouds":
			continue
		n += 1
		var lead := _lead(a)
		var was_in := false
		var entered := false
		var t := lead.begins()
		while t <= lead.ends():
			var y := lead.at(t).y
			var now_in := y > DECK.position.y and y < DECK.end.y
			if now_in and not was_in:
				if entered:
					dips += 1
				entered = true
			was_in = now_in
			t += 0.1
		weaves += 1 if entered else 0
	var high := 0
	var high_ok := true
	for a in plan:
		if a.high:
			high += 1
			high_ok = high_ok and bool(Routines.row(a.routine)["high"])
			if a.routine == "visit":
				for k: int in a.flights:
					var y := (a.flights[k] as Routines.Flight).held_at.y
					high_ok = high_ok and y > DECK.position.y and y < DECK.end.y
	_ok(n > 0 and weaves == n and dips >= n,
		"up in the deck the lead weaves in and out of its floor (%d times in, %d dips back in)"
		% [n, dips])
	_ok(high > 0 and high_ok, "now and then a routine marked high is flown at the deck's height (%d)" % high)
	_ok(plain.all(func(a: Routines.Appearance) -> bool: return a.routine != "clouds" and not a.high),
		"the control: with no deck, none of it")


## Every spine point of the first appearances, every quarter second: finite, within reach, never in the ground, and over [param
## box] never lower than its top; how many points are lower than [param box]'s top over it.
func _lows(plan: Array[Routines.Appearance], over: Routines.Over, box: AABB, bad: Array) -> int:
	var low := 0
	# (a leaving ends past its turn away, and the head goes on straight till the body is out after it)
	var reach := over.out * 2.0 + over.half * 2.0
	var top := maxf(over.mid.y, over.deck.end.y) + over.half * 2.0
	for a: Routines.Appearance in plan.slice(0, 24):
		var t := a.start
		while t <= a.end:
			for k: int in a.flights:
				var f: Routines.Flight = a.flights[k]
				if t > f.gone:
					continue
				for p: Vector4 in Routines.spine(f, t, over.size):
					var q := Vector3(p.x, p.y, p.z)
					if not q.is_finite() or not is_finite(p.w):
						bad.append("not finite at %.2f" % t)
					elif Vector2(q.x - over.mid.x, q.z - over.mid.z).length() > reach or q.y < box.position.y \
						or q.y > top:
						bad.append("%s out of reach at %.2f (%s)" % [a.routine, t, str(q)])
					elif q.x > box.position.x and q.x < box.end.x and q.z > box.position.z and q.z < box.end.z \
						and q.y < box.end.y:
						low += 1
			t += 0.25
	return low


func _bounds(plan: Array[Routines.Appearance], over: Routines.Over) -> void:
	var bad: Array = []
	var low := _lows(plan, over, BOX, bad)
	_ok(bad.is_empty() and low == 0, "every spine point finite, within reach and over what stands (%d low; %s)"
		% [low, str(bad.slice(0, 3))])
	var taller := AABB(BOX.position, BOX.size + Vector3(0.0, 1.0, 0.0))
	_ok(_lows(plan, over, taller, []) > 0, "the control: against a box a meter taller, they fly down among it")


func _outside(p: Vector3, over: Routines.Over) -> bool:
	var b := BOX.grow(over.size * 0.5)
	return p.x < b.position.x or p.x > b.end.x or p.z < b.position.z or p.z > b.end.z


func _ends(plan: Array[Routines.Appearance], over: Routines.Over) -> void:
	var bad: Array = []
	for a in plan:
		for k: int in a.flights:
			var f: Routines.Flight = a.flights[k]
			if not _outside(f.at(f.begins()), over) or not _outside(f.at(f.ends()), over):
				bad.append("%s agent %d" % [a.routine, k])
	_ok(bad.is_empty(), "every flight arrives from outside the city's box and leaves it (%s)" % str(bad.slice(0, 4)))
	var visit := _first(plan, "visit")
	var held := (visit.flights.values()[0] as Routines.Flight).held_at if visit != null else Vector3(9.0, 0.0, 9.0)
	_ok(not _outside(held, over), "the control: a visit's hover point is inside it")


## How far [param a]'s flights' heads are from one another's between [param t0] and [param t1]: for each pair (or each follower
## and its leader), its nearest and farthest.
func _spacings(a: Routines.Appearance, t0: float, t1: float, lead_only: bool) -> Array[Vector2]:
	var fs: Array[Routines.Flight] = []
	for k: int in a.flights:
		fs.append(a.flights[k] as Routines.Flight)
	var out: Array[Vector2] = []
	for i in fs.size():
		for j in range(i + 1, fs.size()):
			if lead_only and fs[i].lead != fs[j] and fs[j].lead != fs[i]:
				continue
			var near := INF
			var far := 0.0
			var t := t0
			while t <= t1:
				var d := fs[i].at(t).distance_to(fs[j].at(t))
				near = minf(near, d)
				far = maxf(far, d)
				t += 0.1
			out.append(Vector2(near, far))
	return out


func _formation(plan: Array[Routines.Appearance], over: Routines.Over) -> void:
	var a := _first(plan, "formation")
	var lead := _lead(a)
	var held := lead != null and a.flights.size() >= 2
	var said := PackedStringArray()
	if held:
		for s in _spacings(a, lead.begins(), lead.ends(), true):
			said.append("%.2f-%.2f m" % [s.x, s.y])
			held = held and s.x >= over.size * 0.5 and s.y <= s.x * 1.6
	_ok(held, "a formation keeps its spacing, never nearer than half a length (%s)" % ", ".join(said))
	var swirl := _first(plan, "swirl")
	var wide := false
	if swirl != null:
		var t0 := -INF
		var t1 := INF
		for k: int in swirl.flights:
			t0 = maxf(t0, (swirl.flights[k] as Routines.Flight).begins())
			t1 = minf(t1, (swirl.flights[k] as Routines.Flight).ends())
		for s in _spacings(swirl, t0, t1, false):
			wide = wide or s.y > s.x * 2.0
	_ok(wide, "the control: a swirl's agents' distances swing widely")


## The most any of [param spine]'s points is from the path [param f]'s head flew over the [param span] seconds before [param t].
func _off_path(spine: PackedVector4Array, f: Routines.Flight, t: float, span: float) -> float:
	var path := PackedVector3Array()
	var tau := t - span
	while tau <= t + 0.0001:
		path.append(f.at(tau))
		tau += 0.002
	var worst := 0.0
	for p: Vector4 in spine:
		var best := INF
		var q := Vector3(p.x, p.y, p.z)
		for h in path:
			best = minf(best, q.distance_to(h))
		worst = maxf(worst, best)
	return worst


func _follows(plan: Array[Routines.Appearance], over: Routines.Over) -> void:
	var worst := 0.0
	var lengths := Vector2(INF, 0.0)
	var later := INF
	var checked := 0
	for routine: String in Routines.kinds():
		var a := _first(plan, routine)
		if a == null:
			continue
		for k: int in a.flights:
			var f: Routines.Flight = a.flights[k]
			var t := lerpf(f.begins(), f.ends(), 0.5)
			var spine := Routines.spine(f, t, over.size)
			worst = maxf(worst, _off_path(spine, f, t, over.size / over.speed * 4.0))
			var along := 0.0
			for i in range(1, spine.size()):
				along += Vector3(spine[i].x, spine[i].y,
					spine[i].z).distance_to(Vector3(spine[i - 1].x, spine[i - 1].y, spine[i - 1].z))
			lengths = Vector2(minf(lengths.x, along), maxf(lengths.y, along))
			later = minf(later, _off_path(Routines.spine(f, t + 2.0, over.size), f, t, over.size / over.speed * 4.0))
			checked += 1
	_ok(checked >= Routines.kinds().size() and worst < 0.002 and lengths.x > over.size * 0.9 and lengths.y < over.size * 1.1,
		"the body follows the head's path (%d bodies, at most %.4f m off it), as long as the agent (%.3f-%.3f m of %.2f)"
		% [checked, worst, lengths.x, lengths.y, over.size])
	_ok(later > 0.05, "the control: a spine from later lies off the path flown so far (%.3f m)" % later)


func _hover(plan: Array[Routines.Appearance]) -> void:
	var near := true
	var long := true
	var far := true
	var n := 0
	for a in plan:
		if a.routine != "visit":
			continue
		for k: int in a.flights:
			var f: Routines.Flight = a.flights[k]
			var t := f.held.x
			while t <= f.held.y:
				near = near and f.at(t).distance_to(f.held_at) <= f.held_reach
				t += 0.1
			long = long and f.held.y - f.held.x >= 4.0
			far = far and f.at(f.begins()).distance_to(f.held_at) > f.held_reach * 2.0
			n += 1
	_ok(n > 0 and near and long, "a hover stays near its point a while (%d hovers)" % n)
	_ok(far, "the control: on its way in, each is far from it")


## The most a path [param at] (`(t) -> Vector3`) jumps across [param t]: how far it moves in 2 ms beside how far it moves at its
## speed then, the most its speed changes (a share), and the most its heading turns (degrees).
func _handover(at: Callable, t: float) -> Vector3:
	var e := 0.001
	var before: Vector3 = (at.call(t - e) - at.call(t - 3.0 * e)) / (2.0 * e)
	var after: Vector3 = (at.call(t + 3.0 * e) - at.call(t + e)) / (2.0 * e)
	var step: Vector3 = at.call(t + e) - at.call(t - e)
	var speed := maxf((before.length() + after.length()) * 0.5, 1e-4)
	return Vector3(step.length() / (speed * 2.0 * e), absf(after.length() - before.length()) / speed,
		rad_to_deg(before.angle_to(after)) if before.length() > 1e-5 and after.length() > 1e-5 else 0.0)


func _chains(plan: Array[Routines.Appearance]) -> void:
	var worst := Vector3.ZERO
	var handovers := 0
	var kinds := {}
	for a in plan.slice(0, 40):
		for k: int in a.flights:
			var f: Routines.Flight = a.flights[k]
			if f.lead != null:
				continue
			var chain: Array = Routines.row(a.routine)["chain"]
			if f.tracks != PackedStringArray(chain):
				kinds[a.routine + " (its tracks are not its chain)"] = true
			for i in range(1, f.track_times.size()):
				var h := _handover(f.on_track, f.track_times[i])
				worst = Vector3(maxf(worst.x, h.x), maxf(worst.y, h.y), maxf(worst.z, h.z))
				handovers += 1
			kinds[a.routine] = true
	var known := kinds.keys().all(func(k: String) -> bool: return Routines.kinds().has(k))
	_ok(handovers > 20 and worst.x < 1.2 and worst.y < 0.08 and worst.z < 5.0 and known,
		"a chain hands over where each track ends: %d handovers, a step at most %.2f of its speed's, its speed changing at most %.3f, its heading turning at most %.2f degrees (%s)"
		% [handovers, worst.x, worst.y, worst.z, str(kinds.keys())])
	# the control: a way flown to where a sweep begins, and another flown from elsewhere, switched at the moment it gets there
	var o := Routines.over_of(_three()[0], BOX)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var leg := Routines.Leg.new()
	leg.over = o
	leg.r = r
	leg.start = o.mid + Vector3(0.4, 0.0, 0.0)
	leg.heading = Vector3.FORWARD
	leg.radius = 0.5
	var one := Routines.flown(Routines.coming(o, leg.start, leg.heading, 1.0), 0.0, o.speed)
	var two := Routines.flown(Routines.coming(o, o.mid - Vector3(0.4, 0.0, 0.0), Vector3.BACK, 1.0), 0.0, o.speed)
	var at := one.ends()
	var stitched := func(t: float) -> Vector3: return one.at(t) if t < at else two.at(t)
	var jump := _handover(stitched, at)
	_ok(jump.x > 2.0 or jump.z > 30.0,
		"the control: two ways switched at a moment jump there (a step %.1f times its speed's, a turn of %.0f degrees)"
		% [jump.x, jump.z])


func _rows() -> void:
	var bad: Array = []
	for k: String in Routines.kinds():
		var row := Routines.row(k)
		for t: Variant in (row["chain"] as Array):
			if not Routines.TRACKS.has(String(t)):
				bad.append("%s: %s" % [k, t])
		if not Routines.KEEPS.has(String(row["keep"])) or not Routines.FROM.has(String(row["from"])):
			bad.append(k)
		if (row["chain"] as Array).front() != "arrive" or (row["chain"] as Array).back() != "leave":
			bad.append("%s neither arrives nor leaves" % k)
	_ok(bad.is_empty(),
		"every kind's chain names tracks there are, arrives first and leaves last, with a keep and a start there are (%s)"
		% str(bad))
	var w := Routines.coming(Routines.over_of(_three()[0], BOX), Vector3.ZERO, Vector3.FORWARD, 1.0)
	var n := w.pts.size()
	var leg := Routines.Leg.new()
	leg.over = Routines.over_of(_three()[0], BOX)
	leg.r = RandomNumberGenerator.new()
	Routines.track("no such track", w, leg)
	_ok(w.pts.size() == n, "the control: an unknown track lays nothing (and says so, the one script error this unit makes)")


func _idle(fliers: Array[Routines.Flier]) -> void:
	var still := SmallAgent.flier(SmallAgent.values_of({"name": "Still", "seed": 3, "visit": 0.0, "pass": 0.0,
		"formation": 0.0, "swirl": 0.0, "twine": 0.0, "chase": 0.0, "clouds": 0.0, "helix": 0.0, "hang": 0.0, "scatter": 0.0,
		"mirror": 0.0}))
	var alone: Array[Routines.Flier] = [still]
	_ok(Routines.plan(SEED, alone, BOX, LONG, DECK).is_empty(), "an agent that flies no routine never comes")
	var one: Array[Routines.Flier] = [fliers[0]]
	_ok(not Routines.plan(SEED, one, BOX, LONG, DECK).is_empty(), "the control: the same agent flying them comes")


func _wander(plan: Array[Routines.Appearance], fliers: Array[Routines.Flier]) -> void:
	var most := 0.0
	var smooth := true
	var within := true
	for a in plan.slice(0, 12):
		for k: int in a.flights:
			var f: Routines.Flight = a.flights[k]
			within = within and f.drift <= fliers[k].wander * Routines.DRIFT_MOST * fliers[k].length + 1e-6
			if f.drift <= 0.0:
				continue
			var t := f.begins()
			var was := f.wandered(t)
			while t < f.ends():
				var w := f.wandered(t)
				most = maxf(most, w.length() / f.drift)
				smooth = smooth and w.distance_to(was) < fliers[k].length * 0.02
				was = w
				t += 0.05
	_ok(most > 0.2 and most <= 1.0 and smooth and within,
		"each wanders off its track smoothly, never further than its wander says (at most %.2f of it)" % most)
	var calm := SmallAgent.flier(SmallAgent.values_of({"name": "Calm", "seed": 11, "wander": 0.0}))
	var only: Array[Routines.Flier] = [calm]
	var p := Routines.plan(SEED, only, BOX, 600.0)
	var none := p.all(func(a: Routines.Appearance) -> bool:
		return a.flights.values().all(func(f: Routines.Flight) -> bool: return f.wandered(a.start + 5.0) == Vector3.ZERO))
	_ok(not p.is_empty() and none, "the control: with no wander, none")


## Across every waypoint of a flight of its own, how sharply it turns runs on (its path's second derivative either side agrees),
## so no turn and no bank snaps there; the control: velocities taken as the mean of the chords either side, as a plain curve
## takes them, snap.
func _bend(plan: Array[Routines.Appearance]) -> void:
	var worst := 0.0
	var plain := 0.0
	var seen := 0
	for a in plan.slice(0, 6):
		for k: int in a.flights:
			var f: Routines.Flight = a.flights[k]
			if f.lead != null or f.times.size() < 3:
				continue
			worst = maxf(worst, _snap(f))
			var g := Routines.Flight.new()
			g.times = f.times
			g.points = f.points
			g.vels = f.vels.duplicate()
			for j in range(1, f.times.size() - 1):
				var h0 := f.times[j] - f.times[j - 1]
				var h1 := f.times[j + 1] - f.times[j]
				g.vels[j] = ((f.points[j] - f.points[j - 1]) / h0 * h1 + (f.points[j + 1] - f.points[j]) / h1 * h0) / (h0 + h1)
			plain = maxf(plain, _snap(g))
			seen += 1
	_ok(seen > 0 and worst < 0.02 * maxf(plain, 1e-6) + 1e-3,
		"its turn runs on across every waypoint (at most %.4f m/s^2 apart, %d flights)"
		% [worst, seen])
	_ok(plain > 0.05, "the control: velocities as the mean of the chords snap at waypoints (%.3f m/s^2)" % plain)


## How far the second derivative of [param f]'s track jumps across its waypoints at most (m/s^2), from its segments' own cubics.
func _snap(f: Routines.Flight) -> float:
	var most := 0.0
	for j in range(1, f.times.size() - 1):
		var h0 := f.times[j] - f.times[j - 1]
		var h1 := f.times[j + 1] - f.times[j]
		var before := -6.0 * (f.points[j] - f.points[j - 1]) / (h0 * h0) + (2.0 * f.vels[j - 1] + 4.0 * f.vels[j]) / h0
		var after := 6.0 * (f.points[j + 1] - f.points[j]) / (h1 * h1) - (4.0 * f.vels[j] + 2.0 * f.vels[j + 1]) / h1
		most = maxf(most, before.distance_to(after))
	return most
